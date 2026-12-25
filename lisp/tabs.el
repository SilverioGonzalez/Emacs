;;; tabs.el --- Working-buffer tabs isolated by bufferlo -*- lexical-binding: t; -*-

(require 'seq)
(require 'subr-x)

;;;; Buffer visibility policy

(defvar my/tabs-included-modes
  '(eshell-mode
    ghostel-mode
    term-mode
    vterm-mode
    dired-mode)
  "Major modes explicitly included in the tab bar.

Dired-derived buffers include Dirvish.")

(defvar my/tabs-excluded-modes
  '(help-mode
    helpful-mode
    calendar-mode
    dashboard-mode
    completion-list-mode)
  "Major modes excluded from the tab bar by default.")

(defvar-local my/tabs-buffer-visibility nil
  "Override tab visibility for the current buffer.

Nil     Use the default visibility rules.
include Always show this buffer.
exclude Never show this buffer.")

(defun my/tabs-working-buffer-p (buffer)
  "Return non-nil if BUFFER belongs in the working-buffer tabs."
  (when (buffer-live-p buffer)
    (with-current-buffer buffer
      (let ((name (buffer-name)))
        (cond
         ;; Explicit exclusions always take precedence.
         ((eq my/tabs-buffer-visibility 'exclude)
          nil)

         ;; Explicit inclusions override default exclusions.
         ((eq my/tabs-buffer-visibility 'include)
          t)

         ;; Explicitly included working environments.
         ((apply #'derived-mode-p my/tabs-included-modes)
          t)

         ;; Exclude transient utility modes.
         ((apply #'derived-mode-p my/tabs-excluded-modes)
          nil)

         ;; Include all ordinary file-visiting buffers.
         (buffer-file-name
          t)

         ;; Exclude internal and temporary buffers.
         ((or (string-empty-p name)
              (string-prefix-p " " name)
              (string-prefix-p "*" name))
          nil)

         ;; Everything else is excluded by default.
         (t nil))))))

(defun my/tabs-buffer-list ()
  "Return working buffers belonging strictly to the current bufferlo workspace."
  (let* ((raw-buffers (if (and (bound-and-true-p bufferlo-mode)
                               (fboundp 'bufferlo-buffer-list))
                          (bufferlo-buffer-list)
                        (buffer-list)))
         (working (seq-filter #'my/tabs-working-buffer-p raw-buffers)))
    ;; Keep current buffer in the list if it's a valid working buffer
    ;; so centaur-tabs never loses focus and blanks the bar.
    (if (and (my/tabs-working-buffer-p (current-buffer))
             (not (memq (current-buffer) working)))
        (cons (current-buffer) working)
      working)))

(defun my/tabs-hide-tab (buffer)
  "Hide BUFFER from the tab bar if it does not match the working policy."
  (not (my/tabs-working-buffer-p buffer)))

;;;; Explicit visibility controls

(defun my/tabs-include-current-buffer ()
  "Always include the current buffer in the tab bar."
  (interactive)
  (setq-local my/tabs-buffer-visibility 'include)
  (when (fboundp 'centaur-tabs-display-update)
    (centaur-tabs-display-update)))

(defun my/tabs-exclude-current-buffer ()
  "Always exclude the current buffer from the tab bar."
  (interactive)
  (setq-local my/tabs-buffer-visibility 'exclude)
  (when (fboundp 'centaur-tabs-display-update)
    (centaur-tabs-display-update)))

(defun my/tabs-reset-current-buffer-visibility ()
  "Restore the default visibility policy for the current buffer."
  (interactive)
  (kill-local-variable 'my/tabs-buffer-visibility)
  (when (fboundp 'centaur-tabs-display-update)
    (centaur-tabs-display-update)))

;;;; Tab grouping

(defun my/tabs-buffer-groups ()
  "Put all working buffers in the active workspace into one tab group."
  (list "Working"))

;;;; Workspace & Daemon Synchronization

(defun my/tabs-refresh (&rest _)
  "Force Centaur Tabs to recompute tabs after a workspace change."
  (when (bound-and-true-p centaur-tabs-mode)
    (setq centaur-tabs--buffers nil)
    (centaur-tabs-display-update)))

(defun my/tabs-enable-in-frame (&optional frame)
  "Initialize Centaur Tabs once a graphical FRAME is ready."
  (with-selected-frame (or frame (selected-frame))
    (when (display-graphic-p)
      (unless (bound-and-true-p centaur-tabs-mode)
        (centaur-tabs-mode 1))
      (centaur-tabs-headline-match)
      (my/tabs-refresh))))

;;;; Centaur Tabs

(use-package centaur-tabs
  :ensure t
  :bind
  (("C-<prior>" . centaur-tabs-backward)
   ("C-<next>" . centaur-tabs-forward))

  :init
  (setq centaur-tabs-set-icons t
        centaur-tabs-gray-out-icons 'buffer
        centaur-tabs-set-bar 'over
        centaur-tabs-set-modified-marker t
        centaur-tabs-close-button "✕"
        centaur-tabs-modified-marker "•"
        centaur-tabs-icon-type 'nerd-icons
        centaur-tabs-cycle-scope 'tabs
        centaur-tabs-style "bar"
        centaur-tabs-height 32)

  (if (daemonp)
      (add-hook 'after-make-frame-functions #'my/tabs-enable-in-frame)
    (add-hook 'after-init-hook #'my/tabs-enable-in-frame))

  :config
  (setq centaur-tabs-buffer-list-function #'my/tabs-buffer-list
        centaur-tabs-buffer-groups-function #'my/tabs-buffer-groups
        centaur-tabs-hide-tab-function #'my/tabs-hide-tab)

  ;; Recompute tabs whenever tab-bar switches/creates/closes a workspace
  (dolist (fn '(tab-bar-new-tab
                tab-bar-close-tab
                tab-bar-switch-to-tab
                tab-bar-select-tab))
    (advice-add fn :after #'my/tabs-refresh)))

(provide 'tabs)
;;; tabs.el ends here
