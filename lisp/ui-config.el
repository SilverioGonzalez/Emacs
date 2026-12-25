;; ui-config.el --- user interface stack -*- lexical-binding: t; -*-

(setq inhibit-startup-message t)
(tooltip-mode -1)           ; Disable tooltips
(set-fringe-mode 10)        ; Give some breathing room

;; Themes
(add-to-list 'custom-theme-load-path
             (expand-file-name "lisp/themes/" user-emacs-directory))

(use-package doom-themes
  :ensure t
  :demand t
  :config
  ;;(load-theme 'compline t))
  (load-theme 'doom-nord t))
  ;;(load-theme 'doom-palenight t))
  ;;(laod-theme 'lauds-theme t))
  
 
 ;; Apply JetBrainsMono Nerd Font uniformly across all graphical frames
(defun my/apply-fonts (&optional frame)
  "Apply JetBrainsMono Nerd Font uniformly to graphical FRAME."
  (let ((frame (or frame (selected-frame))))
    (when (display-graphic-p frame)
      (with-selected-frame frame
        (dolist (face '(default fixed-pitch variable-pitch))
          (set-face-attribute face frame
                              :family "JetBrainsMono Nerd Font"
                              :height 110))))))

(my/apply-fonts)
(add-hook 'after-make-frame-functions #'my/apply-fonts)

(use-package nerd-icons
  :ensure t
  :demand t)

(use-package doom-modeline
  :ensure t
  :init (doom-modeline-mode 1)
  :custom ((doom-modeline-height 15)))

;; Line numbers: enable in programming buffers instead of forcing them everywhere
(column-number-mode 1)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; Better syntax highlighting for programming
(use-package rainbow-delimiters
  :ensure t
  :hook (prog-mode . rainbow-delimiters-mode))

(provide 'ui-config)
;;; ui-config.el ends here
