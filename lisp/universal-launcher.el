;;; universal-launcher.el --- Unified app, file, buffer, Dirvish, Org, web, terminal, and workspace launcher -*- lexical-binding: t; -*-

(require 'xdg)
(require 'subr-x)
(require 'cl-lib)
(require 'url-util)
(require 'browse-url)
(require 'seq)

(defgroup universal-launcher nil
  "Unified Emacs launcher."
  :group 'convenience)

(defcustom universal-launcher-tasks-file "~/org/tasks.org"
  "Org file containing tasks."
  :type 'file
  :group 'universal-launcher)

(defcustom universal-launcher-inbox-file "~/org/inbox.org"
  "Org file containing inbox items."
  :type 'file
  :group 'universal-launcher)

(defcustom universal-launcher-bookmarks-file "~/org/bookmarks.org"
  "Org file containing bookmarks."
  :type 'file
  :group 'universal-launcher)

(defcustom universal-launcher-desktop-dirs
  (list (expand-file-name "applications/" (xdg-data-home))
        "/usr/share/applications"
        "/usr/local/share/applications")
  "Directories scanned for XDG .desktop entries."
  :type '(repeat directory)
  :group 'universal-launcher)

(defcustom universal-launcher-browser-function #'browse-url-default-browser
  "Function used to open web searches and bookmark links.
Defaults to `browse-url-default-browser' (respects Hyprland/XDG default)."
  :type 'function
  :group 'universal-launcher)

;;; 1. Linux XDG Desktop App Launcher

(defun universal-launcher--parse-desktop-file (file)
  "Return (NAME . EXEC) for desktop FILE if it is a launchable app, else nil."
  (when (file-readable-p file)
    (with-temp-buffer
      (insert-file-contents file)
      (goto-char (point-min))
      (when (re-search-forward "^\\[Desktop Entry\\]" nil t)
        (let ((limit (save-excursion
                       (if (re-search-forward "^\\[" nil t)
                           (line-beginning-position)
                         (point-max))))
              type no-display name exec)
          (save-restriction
            (narrow-to-region (point) limit)
            (goto-char (point-min))
            (when (re-search-forward "^Type=\\(.+\\)$" nil t)
              (setq type (string-trim (match-string 1))))
            (goto-char (point-min))
            (when (re-search-forward "^NoDisplay=\\(.+\\)$" nil t)
              (setq no-display
                    (string-equal-ignore-case (string-trim (match-string 1)) "true")))
            (goto-char (point-min))
            (when (re-search-forward "^Name=\\(.+\\)$" nil t)
              (setq name (string-trim (match-string 1))))
            (goto-char (point-min))
            (when (re-search-forward "^Exec=\\(.+\\)$" nil t)
              (setq exec (replace-regexp-in-string
                          " ?%[fFuUdDnNickvm]" ""
                          (string-trim (match-string 1))))))
          (when (and (string= type "Application")
                     (not no-display)
                     name exec (not (string-empty-p exec)))
            (cons name exec)))))))

(defun universal-launcher--desktop-entries ()
  "Return an alist of (DISPLAY-LABEL . EXEC-STRING) from desktop dirs."
  (let (entries seen)
    (dolist (dir universal-launcher-desktop-dirs)
      (when (file-directory-p dir)
        (dolist (file (directory-files-recursively dir "\\.desktop\\'" nil))
          (when-let* ((parsed (universal-launcher--parse-desktop-file file))
                      (name (car parsed))
                      (exec (cdr parsed)))
            (unless (member name seen)
              (push name seen)
              (push (cons (format "%-32s  %s" name (file-name-nondirectory file)) exec)
                    entries))))))
    (nreverse entries)))

;;;###autoload
(defun universal-launcher-run-app ()
  "Launch a Linux desktop application via XDG .desktop entries."
  (interactive)
  (let* ((entries (universal-launcher--desktop-entries))
         (choice (completing-read "Launch app: " entries nil t))
         (cmd (cdr (assoc choice entries))))
    (when cmd
      (let ((argv (split-string-shell-command cmd)))
        (apply #'start-process (car argv) nil argv)
        (message "Launched %s" (car (split-string choice "  ")))))))

;;; 2. Files, Buffers, and Dirvish Navigation

;;;###autoload
(defun universal-launcher-find-files (&optional dir)
  "Open Emacs's built-in `find-file' starting in DIR (or project root).
With prefix arg, prompt for a starting directory first."
  (interactive
   (list (when current-prefix-arg
           (read-directory-name "Search directory: " default-directory nil t))))
  (let ((default-directory (expand-file-name
                            (or dir
                                (when-let* ((proj (project-current nil)))
                                  (project-root proj))
                                default-directory))))
    (call-interactively #'find-file)))

;;;###autoload
(defun universal-launcher-switch-buffer ()
  "Switch buffers using Emacs's built-in `switch-to-buffer' (`C-x b')."
  (interactive)
  (call-interactively #'switch-to-buffer))

;;;###autoload
(defun universal-launcher-open-dirvish (&optional dir)
  "Open `dirvish' in DIR (or project root / `default-directory') to browse files.
With prefix arg, prompt for a starting directory first."
  (interactive
   (list (when current-prefix-arg
           (read-directory-name "Dirvish directory: " default-directory nil t))))
  (let ((target (expand-file-name
                 (or dir
                     (when-let* ((proj (project-current nil)))
                       (project-root proj))
                     default-directory))))
    (unless (featurep 'dirvish)
      (require 'dirvish nil t))
    (cond
     ((fboundp 'dirvish) (dirvish target))
     ((fboundp 'dirvish-dwim) (dirvish-dwim target))
     (t (dired target)))))

;;; 3. Org Queries (Tasks, Inbox, and Bookmarks)

(defun universal-launcher--collect-headings (file label-prefix)
  "Return a list of (DISPLAY FILE POS) for Org headings in FILE."
  (let ((path (expand-file-name file))
        candidates)
    (when (file-readable-p path)
      (with-current-buffer (find-file-noselect path)
        (save-excursion
          (goto-char (point-min))
          (while (re-search-forward "^\\*+ +\\(.+\\)$" nil t)
            (let* ((raw (match-string-no-properties 1))
                   (pos (line-beginning-position))
                   (clean (replace-regexp-in-string "\\[\\[[^]]+\\]\\[\\([^]]+\\)\\]\\]" "\\1" raw))
                   (display (format "[%s] %s" label-prefix clean)))
              (push (list display path pos) candidates))))))
    (nreverse candidates)))

(defun universal-launcher--collect-bookmarks (file)
  "Return a list of (DISPLAY . URL) for links inside Org FILE without opening it."
  (let ((path (expand-file-name file))
        bookmarks seen)
    (when (file-readable-p path)
      (with-temp-buffer
        (insert-file-contents path)
        (goto-char (point-min))
        ;; Match [[url][description]] first
        (while (re-search-forward "\\[\\[\\(https?://[^]]+\\)\\]\\[\\([^]]+\\)\\]\\]" nil t)
          (let* ((url (match-string-no-properties 1))
                 (title (match-string-no-properties 2))
                 (display (format "%s  —  %s" title url)))
            (unless (member url seen)
              (push url seen)
              (push (cons display url) bookmarks))))
        ;; Also match bare http(s) URLs not already captured
        (goto-char (point-min))
        (while (re-search-forward "\\(?:^\\|[^[]\\)\\(https?://[^] \t\n<>]+\\)" nil t)
          (let ((url (match-string-no-properties 1)))
            (unless (member url seen)
              (push url seen)
              (push (cons url url) bookmarks))))))
    (nreverse bookmarks)))

(defun universal-launcher--select-and-jump (prompt candidates)
  "Prompt with PROMPT over CANDIDATES of (DISPLAY FILE POS) and jump to match."
  (if (null candidates)
      (user-error "No items found for %s" prompt)
    (let* ((choice (completing-read prompt (mapcar #'car candidates) nil t))
           (match (assoc choice candidates)))
      (when match
        (pcase-let ((`(,_ ,file ,pos) match))
          (find-file file)
          (goto-char pos)
          (when (fboundp 'org-show-context)
            (org-show-context)))))))

;;;###autoload
(defun universal-launcher-tasks ()
  "Query tasks from `universal-launcher-tasks-file' and jump to the selected one."
  (interactive)
  (universal-launcher--select-and-jump
   "Tasks: "
   (universal-launcher--collect-headings universal-launcher-tasks-file "Task")))

;;;###autoload
(defun universal-launcher-inbox ()
  "Query inbox items from `universal-launcher-inbox-file' and jump to the selected one."
  (interactive)
  (universal-launcher--select-and-jump
   "Inbox: "
   (universal-launcher--collect-headings universal-launcher-inbox-file "Inbox")))

;;;###autoload
(defun universal-launcher-bookmarks ()
  "Query bookmarks from `universal-launcher-bookmarks-file' and open in browser."
  (interactive)
  (let ((bookmarks (universal-launcher--collect-bookmarks universal-launcher-bookmarks-file)))
    (if (null bookmarks)
        (user-error "No bookmarks found in %s" universal-launcher-bookmarks-file)
      (let* ((choice (completing-read "Bookmarks: " (mapcar #'car bookmarks) nil t))
             (url (cdr (assoc choice bookmarks))))
        (when url
          (let ((browse-url-browser-function universal-launcher-browser-function))
            (funcall browse-url-browser-function url))
          (message "Opening %s" url))))))

;;; 4. Web Search (Google & YouTube via default browser / Hyprland Firefox)

(defun universal-launcher--search-web (provider query)
  "Open QUERY on PROVIDER (`google' or `youtube') in the browser."
  (let* ((trimmed (string-trim query))
         (encoded (url-hexify-string trimmed))
         (url (pcase provider
                ('google  (format "https://www.google.com/search?q=%s" encoded))
                ('youtube (format "https://www.youtube.com/results?search_query=%s" encoded))
                (_ (user-error "Unknown search provider: %S" provider)))))
    (unless (string-empty-p trimmed)
      (let ((browse-url-browser-function universal-launcher-browser-function))
        (funcall browse-url-browser-function url)))))

;;;###autoload
(defun universal-launcher-search-google (query)
  "Search Google for QUERY in the default browser."
  (interactive "sSearch Google: ")
  (universal-launcher--search-web 'google query))

;;;###autoload
(defun universal-launcher-search-youtube (query)
  "Search YouTube for QUERY in the default browser."
  (interactive "sSearch YouTube: ")
  (universal-launcher--search-web 'youtube query))

;;; 5. Terminal Launchers (eshell & ghostel)

;;;###autoload
(defun universal-launcher-open-eshell (&optional per-project)
  "Open `eshell'. With prefix arg PER-PROJECT, scope to the current project."
  (interactive "P")
  (if (and per-project (fboundp 'project-eshell) (project-current nil))
      (project-eshell)
    (eshell 'new)))

;;;###autoload
(defun universal-launcher-open-ghostel ()
  "Open a `ghostel' terminal buffer in Emacs."
  (interactive)
  (unless (featurep 'ghostel)
    (require 'ghostel nil t))
  (cond
   ((fboundp 'ghostel) (call-interactively #'ghostel))
   ((fboundp 'ghostel-run) (call-interactively #'ghostel-run))
   (t (user-error "Ghostel is not available; check your ghostel-config module"))))

;;; 6. Bufferlo Workspaces (switch, create, rename, delete)

(defun universal-launcher--workspace-names ()
  "Return active tab/workspace names, or frame name if `tab-bar' is unavailable."
  (if (fboundp 'tab-bar-tabs)
      (mapcar (lambda (tab) (alist-get 'name tab)) (tab-bar-tabs))
    (list (frame-parameter nil 'name))))

;;;###autoload
(defun universal-launcher-workspace-switch ()
  "Switch to an existing workspace (tab-bar + bufferlo local set if present)."
  (interactive)
  (let* ((names (universal-launcher--workspace-names))
         (target (completing-read "Switch workspace: " names nil t)))
    (when (fboundp 'tab-bar-switch-to-tab)
      (tab-bar-switch-to-tab target))
    (when (and (fboundp 'bufferlo-set-list)
               (member target (funcall #'bufferlo-set-list)))
      (bufferlo-set-load target))))

;;;###autoload
(defun universal-launcher-workspace-create (name)
  "Create a new workspace named NAME."
  (interactive "sNew workspace name: ")
  (if (fboundp 'tab-bar-new-tab)
      (progn
        (tab-bar-new-tab)
        (tab-bar-rename-tab name))
    (modify-frame-parameters nil `((name . ,name))))
  (when (fboundp 'bufferlo-clear)
    (bufferlo-clear)))

;;;###autoload
(defun universal-launcher-workspace-rename (old-name new-name)
  "Rename workspace OLD-NAME to NEW-NAME."
  (interactive
   (let* ((names (universal-launcher--workspace-names))
          (old (completing-read "Rename workspace: " names nil t))
          (new (read-string (format "Rename '%s' to: " old))))
     (list old new)))
  (when (and (fboundp 'tab-bar-tabs) (fboundp 'tab-bar-rename-tab-by-name))
    (let ((idx (cl-position old-name (tab-bar-tabs)
                            :key (lambda (tab) (alist-get 'name tab))
                            :test #'string=)))
      (when idx
        (tab-bar-rename-tab-by-name old-name new-name)))))

;;;###autoload
(defun universal-launcher-workspace-delete (name)
  "Delete workspace NAME (and close its bufferlo local buffers if available)."
  (interactive
   (list (completing-read "Delete workspace: " (universal-launcher--workspace-names) nil t)))
  (when (and (fboundp 'bufferlo-kill-buffers)
             (fboundp 'tab-bar-select-tab-by-name))
    (save-window-excursion
      (when (ignore-errors (tab-bar-select-tab-by-name name))
        (bufferlo-kill-buffers))))
  (when (fboundp 'tab-bar-close-tab-by-name)
    (tab-bar-close-tab-by-name name)))

;;; 7. Hyprland Popup Capture & Client Helpers

(defun universal-launcher--graphical-frame ()
  "Return an existing graphical Emacs frame, or nil if none exists."
  (seq-find (lambda (frame)
              (and (frame-live-p frame)
                   (display-graphic-p frame)))
            (frame-list)))

;;;###autoload
(defun universal-launcher-client ()
  "Focus an existing graphical frame or create one, then open `universal-launcher'."
  (interactive)
  (let ((frame (or (universal-launcher--graphical-frame)
                   (make-frame))))
    (select-frame-set-input-focus frame)
    (with-selected-frame frame
      (run-at-time 0 nil #'universal-launcher))))

(defun universal-launcher--delete-capture-frame (&rest _)
  "Delete the current frame if it was spawned as a capture popup."
  (when (frame-parameter nil 'universal-launcher-capture-frame)
    (delete-frame)))

(add-hook 'org-capture-after-finalize-hook #'universal-launcher--delete-capture-frame)

;;;###autoload
(defun universal-launcher-org-capture-frame (&optional key)
  "Open `org-capture' (optionally for template KEY) in a popup frame.
The frame is automatically deleted when the capture is finalized or aborted."
  (interactive)
  (set-frame-parameter nil 'universal-launcher-capture-frame t)
  (delete-other-windows)
  (org-capture nil key))

;;;###autoload
(defun universal-launcher-org-roam-capture-frame ()
  "Open `org-roam-capture' in a popup frame.
The frame is automatically deleted when the capture is finalized or aborted."
  (interactive)
  (set-frame-parameter nil 'universal-launcher-capture-frame t)
  (delete-other-windows)
  (org-roam-capture))

;;; 8. Unified Launcher Entrypoint

;;;###autoload
(defun universal-launcher ()
  "Open the Universal Launcher menu."
  (interactive)
  (let* ((actions '(("Find Files (C-x C-f)"             . universal-launcher-find-files)
                    ("Switch Buffer (C-x b)"           . universal-launcher-switch-buffer)
                    ("Open Dirvish"                    . universal-launcher-open-dirvish)
                    ("Org Capture"                     . org-capture)
                    ("Org-roam Capture"                . org-roam-capture)
                    ("Tasks (query ~/org/tasks.org)"   . universal-launcher-tasks)
                    ("Inbox (query ~/org/inbox.org)"   . universal-launcher-inbox)
                    ("Bookmarks (open URL in browser)" . universal-launcher-bookmarks)
                    ("Apps (XDG .desktop)"            . universal-launcher-run-app)
                    ("Search Google"                   . universal-launcher-search-google)
                    ("Search YouTube"                  . universal-launcher-search-youtube)
                    ("Terminal: eshell"                . universal-launcher-open-eshell)
                    ("Terminal: ghostel"               . universal-launcher-open-ghostel)
                    ("Workspace: Switch"               . universal-launcher-workspace-switch)
                    ("Workspace: Create"               . universal-launcher-workspace-create)
                    ("Workspace: Rename"               . universal-launcher-workspace-rename)
                    ("Workspace: Delete"               . universal-launcher-workspace-delete)))
         (choice (completing-read "Universal Launcher: " (mapcar #'car actions) nil t))
         (fn (cdr (assoc choice actions))))
    (when fn (call-interactively fn))))

(provide 'universal-launcher)
;;; universal-launcher.el ends here
