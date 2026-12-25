;; dired-config.el --- Dired and Dirvish stack -*- lexical-binding: t; -*-

(use-package dired
  :ensure nil
  :custom
  (dired-listing-switches "-lAh --group-directories-first")
  (dired-dwim-target t)
  (dired-auto-revert-buffer t)
  (dired-kill-when-opening-new-dired-buffer t)
  (dired-recursive-copies 'always)
  (dired-recursive-deletes 'top)
  (delete-by-moving-to-trash t))

(use-package dirvish
  :ensure t
  :init
  (dirvish-override-dired-mode)
  :custom
  (dirvish-attributes '(nerd-icons file-size subtree-state))
  :config
  (add-hook 'dired-mode-hook (lambda () (variable-pitch-mode -1)))
  :bind
  (:map dirvish-mode-map
        ("TAB" . dirvish-subtree-toggle)))

(provide 'dired-config)
;;; dired-config.el ends here
