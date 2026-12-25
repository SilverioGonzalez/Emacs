;;; compose-everywhere.el --- Write in Emacs, inject into any Hyprland window -*- lexical-binding: t; -*-

;;; Commentary:
;; Trigger from ANY app's text field in Hyprland, write in a real Org buffer,
;; press C-c C-c to refocus the origin window and paste/type the text back.
;; C-c C-k aborts cleanly and injects nothing.
;;
;; Two entry points:
;;   `my/compose-everywhere'         Ephemeral buffer (nothing saved to disk).
;;   `my/compose-everywhere-logged'  Same flow, also appends to `my/compose-log-file'
;;                                   (kept OUTSIDE ~/org/roam).
;;
;; Hyprland keybinds (hyprland.lua):
;;   hl.bind(mainMod .. " + I", hl.dsp.exec_cmd(
;;     "emacsclient -n -c -e '(my/compose-everywhere)' && hyprctl dispatch focuswindow class:emacs"
;;   ))
;;   hl.bind(mainMod .. " + Shift + I", hl.dsp.exec_cmd(
;;     "emacsclient -n -c -e '(my/compose-everywhere-logged)' && hyprctl dispatch focuswindow class:emacs"
;;   ))

;;; Code:

(require 'cl-lib)
(require 'json)
(require 'seq)
(require 'subr-x)

(defgroup my/compose nil
  "Compose in Emacs and inject text into the active Hyprland window."
  :group 'convenience)

(defcustom my/compose-log-file (expand-file-name "captures/compose-log.org" "~/org")
  "Where logged compose-everywhere entries are appended (outside ~/org/roam)."
  :type 'file)

(defcustom my/compose-injection-method 'paste
  "How to inject text back into the origin window:
`paste' uses wl-copy + Ctrl+V (or Ctrl+Shift+V for terminals).
`type'  uses wtype keystrokes with Shift+Return for newlines."
  :type '(choice (const :tag "Clipboard paste (wl-copy + wtype)" paste)
                 (const :tag "Direct typing (wtype)" type)))

(defcustom my/compose-paste-shortcut 'ctrl-v
  "Default paste chord sent by `wtype' after refocusing the origin window."
  :type '(choice (const :tag "Ctrl+V" ctrl-v)
                 (const :tag "Ctrl+Shift+V" ctrl-shift-v)))

(defcustom my/compose-shift-paste-classes
  '("kitty" "Alacritty" "foot" "WezTerm" "org.wezfurlong.wezterm" "com.mitchellh.ghostty")
  "Hyprland window classes that should receive Ctrl+Shift+V instead of Ctrl+V."
  :type '(repeat string))

(defcustom my/compose-paste-delay 0.25
  "Seconds after closing the compose buffer before refocusing the origin window."
  :type 'number)

(defcustom my/compose-focus-settle 0.15
  "Seconds after refocusing the origin window before injecting text."
  :type 'number)

(defcustom my/compose-clipboard-settle 0.15
  "Seconds after setting the clipboard before sending the paste chord."
  :type 'number)

(defcustom my/compose-self-classes '("emacs" "Emacs" "emacs-pgtk")
  "Hyprland window classes identifying Emacs itself, skipped when finding origin."
  :type '(repeat string))

;;;; Hyprland window discovery & focus

(defun my/hypr--clients ()
  "Return Hyprland clients as a list of alists from `hyprctl -j clients'."
  (when (getenv "HYPRLAND_INSTANCE_SIGNATURE")
    (with-temp-buffer
      (when (zerop (call-process "hyprctl" nil t nil "-j" "clients"))
        (goto-char (point-min))
        (ignore-errors
          (json-parse-buffer :object-type 'alist :array-type 'list
                             :null-object nil :false-object nil))))))

(defun my/hypr--emacs-client-p (client)
  "Non-nil if CLIENT is an Emacs window."
  (let ((class (or (alist-get 'class client) ""))
        (title (or (alist-get 'title client) "")))
    (or (member class my/compose-self-classes)
        (string-match-p "\\`[Ee]macs\\b" class)
        (string-equal title "ul-launcher"))))

(defun my/hypr--origin-window ()
  "Return (:address ADDR :class CLASS :title TITLE) for the most recently
focused non-Emacs Hyprland window, or nil.
`focusHistoryID' is 0 for the currently focused window, 1 for previous, etc."
  (let* ((clients (my/hypr--clients))
         (sorted  (sort (copy-sequence clients)
                        (lambda (a b)
                          (< (or (alist-get 'focusHistoryID a) 9999)
                             (or (alist-get 'focusHistoryID b) 9999)))))
         (target  (seq-find (lambda (c)
                              (and (alist-get 'address c)
                                   (not (my/hypr--emacs-client-p c))))
                            sorted)))
    (when target
      (list :address (alist-get 'address target)
            :class   (or (alist-get 'class target) "unknown")
            :title   (or (alist-get 'title target) "")))))

(defun my/hypr--focus-address (address)
  "Focus Hyprland window by ADDRESS (e.g. \"0x55a1...\")."
  (when address
    (call-process "hyprctl" nil nil nil
                  "dispatch" "focuswindow" (format "address:%s" address))))

;;;; Injection

(defun my/compose--run-wtype (&rest args)
  "Run `wtype' with ARGS and log non-zero exit codes or stderr to *Messages*."
  (with-temp-buffer
    (let ((code (apply #'call-process "wtype" nil (list t t) nil args)))
      (unless (zerop code)
        (message "compose-everywhere: wtype %s exited %s: %s"
                 args code (string-trim (buffer-string)))))))

(defun my/compose--send-paste-chord (class)
  "Send Ctrl+Shift+V or Ctrl+V via wtype based on CLASS and config."
  (if (or (eq my/compose-paste-shortcut 'ctrl-shift-v)
          (member class my/compose-shift-paste-classes))
      (my/compose--run-wtype "-M" "ctrl" "-M" "shift" "v" "-m" "shift" "-m" "ctrl")
    (my/compose--run-wtype "-M" "ctrl" "v" "-m" "ctrl")))

(defun my/compose--paste-text (text &optional class)
  "Set Wayland clipboard to TEXT via wl-copy and paste with wtype if available."
  (let ((select-enable-clipboard nil))
    (let ((proc (make-process :name "my/compose-wl-copy"
                              :command '("wl-copy")
                              :connection-type 'pipe
                              :noquery t)))
      (process-send-string proc text)
      (process-send-eof proc))
    (sleep-for my/compose-clipboard-settle)
    (if (executable-find "wtype")
        (my/compose--send-paste-chord class)
      (message "compose-everywhere: wtype not found; text copied to clipboard for manual paste"))))

(defun my/compose--type-text (text)
  "Type TEXT via wtype, using Shift+Return for newlines."
  (let ((lines (split-string text "\n")))
    (cl-loop for line in lines
             for first = t then nil
             do (unless first
                  (my/compose--run-wtype "-M" "shift" "-k" "Return" "-m" "shift"))
             do (unless (string-empty-p line)
                  (my/compose--run-wtype "--" line)))))

(defun my/compose--refocus-and-inject (origin text)
  "Refocus ORIGIN plist and inject TEXT."
  (let ((address (plist-get origin :address))
        (class   (plist-get origin :class)))
    (if (not address)
        (message "compose-everywhere: no origin Hyprland window found")
      (message "compose-everywhere: refocusing %s (%s)" class address)
      (my/hypr--focus-address address)
      (sleep-for my/compose-focus-settle)
      (pcase my/compose-injection-method
        ('type (if (executable-find "wtype")
                   (my/compose--type-text text)
                 (message "compose-everywhere: wtype not found; cannot type text")))
        (_     (my/compose--paste-text text class))))))

;;;; Logging (outside ~/org/roam)

(defun my/compose--log-entry (origin text)
  "Append TEXT with timestamp and ORIGIN metadata to `my/compose-log-file'."
  (let ((dir (file-name-directory my/compose-log-file)))
    (unless (file-directory-p dir)
      (make-directory dir t)))
  (let ((exists (file-exists-p my/compose-log-file))
        (timestamp (format-time-string "[%Y-%m-%d %a %H:%M]"))
        (class (or (plist-get origin :class) "unknown"))
        (title (or (plist-get origin :title) "")))
    (with-temp-buffer
      (unless exists
        (insert "#+title: Compose Everywhere Log\n\n"))
      (insert (format "* %s %s\n:PROPERTIES:\n:CREATED: %s\n:ORIGIN_APP: %s\n:ORIGIN_TITLE: %s\n:END:\n\n%s\n\n"
                      timestamp
                      (if (string-empty-p title) class (truncate-string-to-width title 60 nil nil "…"))
                      timestamp
                      class
                      title
                      text))
      (append-to-file (point-min) (point-max) my/compose-log-file))))

;;;; Compose buffer & minor mode

(defvar-local my/compose--origin nil)
(defvar-local my/compose--log-p nil)

(defvar my/compose-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "C-c C-c") #'my/compose-finish)
    (define-key map (kbd "C-c C-k") #'my/compose-abort)
    map)
  "Keymap for `my/compose-mode'.")

(define-minor-mode my/compose-mode
  "Minor mode for buffers opened by `my/compose-everywhere'."
  :lighter " Compose"
  :keymap my/compose-mode-map)

(defun my/compose--start (log-p)
  "Open a compose Org buffer targeting the most recent Hyprland window."
  (let* ((origin (my/hypr--origin-window))
         (buf    (generate-new-buffer (if log-p "*compose-log*" "*compose*"))))
    (with-current-buffer buf
      (org-mode)
      (my/compose-mode 1)
      (setq my/compose--origin origin
            my/compose--log-p  log-p
            header-line-format
            (format " %s → %s | C-c C-c inject | C-c C-k abort"
                    (if log-p "LOGGED" "EPHEMERAL")
                    (or (plist-get origin :class) "no window"))))
    (pop-to-buffer-same-window buf)
    (message "Compose ready (%s)" (if log-p "will log to compose-log.org" "ephemeral"))))

;;;###autoload
(defun my/compose-everywhere ()
  "Compose in an ephemeral Org buffer and inject back into the origin window."
  (interactive)
  (my/compose--start nil))

;;;###autoload
(defun my/compose-everywhere-logged ()
  "Compose in an Org buffer, log to `my/compose-log-file', and inject back."
  (interactive)
  (my/compose--start t))

(defun my/compose-finish ()
  "Inject buffer text into the origin window (and log if enabled)."
  (interactive)
  (let ((text   (string-trim (buffer-substring-no-properties (point-min) (point-max))))
        (origin my/compose--origin)
        (log-p  my/compose--log-p)
        (frame  (selected-frame)))
    (kill-buffer (current-buffer))
    (when (and (frame-live-p frame)
               (> (length (frame-list)) 1))
      (delete-frame frame))
    (if (string-empty-p text)
        (message "compose-everywhere: empty buffer, nothing injected")
      (when log-p
        (my/compose--log-entry origin text))
      (run-with-timer my/compose-paste-delay nil
                      #'my/compose--refocus-and-inject
                      origin
                      text))))

(defun my/compose-abort ()
  "Abort composition without injecting or logging."
  (interactive)
  (kill-buffer (current-buffer))
  (message "compose-everywhere: aborted"))

(provide 'compose-everywhere)
;;; compose-everywhere.el ends here
