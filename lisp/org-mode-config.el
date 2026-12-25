;;; org-mode-config.el --- Task-capture, visuals, and code blocks -*- lexical-binding: t; -*-

(defvar my/org-directory "~/org"
  "Root Org directory (kept separate from ~/org/roam).")

(defvar my/org-tasks-file (expand-file-name "tasks.org" my/org-directory)
  "Default Org file for tasks.")

(defvar my/org-inbox-file (expand-file-name "inbox.org" my/org-directory)
  "Default Org file for inbox captures.")

(defvar my/org-bookmarks-file (expand-file-name "bookmarks.org" my/org-directory)
  "Default Org file for bookmarks.")

(defvar my/org-babel-lang-aliases
  '(("elisp"      . emacs-lisp)
    ("py"         . python)
    ("sh"         . shell)
    ("bash"       . shell)
    ("zsh"        . shell)
    ("c"          . C)
    ("cpp"        . C)
    ("c++"        . C)
    ("ts"         . typescript)
    ("typescript" . typescript))
  "Map Org source block languages to their `ob-' feature suffix.")

(declare-function org-capture-bookmark-tags "ext:org-capture-bookmark" ())

(defun my/org-ensure-files ()
  "Create the Org directory and default capture files if missing."
  (unless (file-directory-p my/org-directory)
    (make-directory my/org-directory t))
  (dolist (entry `((,my/org-tasks-file     . "Tasks")
                   (,my/org-inbox-file     . "Inbox")
                   (,my/org-bookmarks-file . "Bookmarks")))
    (unless (file-exists-p (car entry))
      (with-temp-file (car entry)
        (insert (format "#+TITLE: %s\n\n* %s\n"
                        (cdr entry)
                        (cdr entry)))))))

(defun my/org-insert-image ()
  "Select and insert an image into the current Org buffer."
  (interactive)
  (let* ((default-dir (if (file-directory-p "~/Pictures/") "~/Pictures/" default-directory))
         (selected-file (read-file-name "Select image: " default-dir nil t))
         (link-path (if (buffer-file-name)
                        (file-relative-name selected-file (file-name-directory (buffer-file-name)))
                      (abbreviate-file-name selected-file))))
    (when (and selected-file (file-exists-p selected-file))
      (let ((start (point)))
        (insert (format "[[file:%s]]\n" link-path))
        (org-display-inline-images nil nil start (point))))))

(defun my/org-babel-lazy-load (&optional _arg info &rest _)
  "Load the `ob-' library for the source block about to execute."
  (let* ((lang (car (or info (org-babel-get-src-block-info t))))
         (mapped (or (cdr (assoc lang my/org-babel-lang-aliases)) lang))
         (feature (intern (format "ob-%s" mapped))))
    (unless (or (fboundp (intern (format "org-babel-execute:%s" lang)))
                (featurep feature)
                (not (locate-library (symbol-name feature))))
      (require feature))))

(defun my/org-set-structure-templates (templates)
  "Set `org-structure-template-alist' keys in TEMPLATES without duplicates."
  (dolist (tmpl templates)
    (setf (alist-get (car tmpl) org-structure-template-alist nil nil #'string=)
          (cdr tmpl)))
  (when (fboundp 'org-tempo-build-keywords)
    (setq org-tempo-keywords-alist nil)
    (org-tempo-build-keywords)))

(use-package org
  :ensure nil ; use built-in Org; remove if pinning an Elpaca org recipe
  :init
  (setq org-directory my/org-directory
        org-agenda-files (list my/org-tasks-file my/org-inbox-file)
        org-log-done 'time
        org-return-follows-link t
        org-startup-folded 'content
        org-startup-with-inline-images t
        org-confirm-babel-evaluate nil
        org-src-fontify-natively t
        org-src-tab-acts-natively t
        org-edit-src-content-indentation 0)
  (my/org-ensure-files)

  :bind (("C-c c" . org-capture)
         ("C-c a" . org-agenda)
         :map org-mode-map
         ("C-c C-i" . my/org-insert-image))

  :config
  (require 'org-tempo)

  (setq org-todo-keywords
        '((sequence "TODO(t)" "WAIT(w)" "|" "DONE(d)"))

        org-capture-templates
        `(("t" "Task" entry
           (file+headline ,my/org-tasks-file "Tasks")
           "* TODO %?\n:PROPERTIES:\n:CREATED: %U\n:END:\n"
           :empty-lines 1)

          ("b" "Bookmark" entry
           (file+headline ,my/org-bookmarks-file "Bookmarks")
           "** [[%^{URL}][%^{Title}]]\n:PROPERTIES:\n:CREATED: %U\n:TAGS: %(if (fboundp 'org-capture-bookmark-tags) (org-capture-bookmark-tags) \"\")\n:END:\n\n"
           :empty-lines 0)))

  (my/org-set-structure-templates
   '(("sh" . "src shell")
     ("el" . "src emacs-lisp")
     ("py" . "src python")
     ("c"  . "src C")
     ("go" . "src go")
     ("ts" . "src typescript")))

  (with-eval-after-load 'org-src
    (dolist (pair '(("c"          . c-ts)
                    ("cpp"        . c++-ts)
                    ("go"         . go-ts)
                    ("ts"         . typescript-ts)
                    ("typescript" . typescript-ts)))
      (setf (alist-get (car pair) org-src-lang-modes nil nil #'string=)
            (cdr pair))))

  (with-eval-after-load 'ob-core
    (advice-add 'org-babel-execute-src-block :before #'my/org-babel-lazy-load)))

(use-package org-modern
  :ensure t
  :hook ((org-mode . org-modern-mode)
         (org-agenda-finalize . org-modern-agenda))
  :config
  (setq org-modern-star '("●" "○" "◆" "◇" "▸")
        org-modern-todo t
        org-modern-progress t
        org-modern-priority t
        org-modern-tag t
        org-modern-hide-stars t
        org-modern-block-fringe t
        org-modern-todo-faces
        '(("TODO" . (:background "#b8c4b8" :foreground "#1a1d21"))
          ("WAIT" . (:background "#d4ccb4" :foreground "#1a1d21"))
          ("DONE" . (:background "#3d424a" :foreground "#8b919a")))))

(use-package ob-go :ensure t :defer t)

(provide 'org-mode-config)
;;; org-mode-config.el ends here
