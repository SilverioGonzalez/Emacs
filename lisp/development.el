;;; development.el --- Core dev utilities -*- lexical-binding: t; -*-

;; 1. CODE FOLDING (Built-in)
(use-package hideshow
  :ensure nil
  :hook (prog-mode . hs-minor-mode))

;; 2. HIGHLIGHT TODO / FIXME / NOTE KEYWORDS
(use-package hl-todo
  :ensure t
  :hook (prog-mode . hl-todo-mode))

;; 3. DIRENV INTEGRATION (Requires `sudo pacman -S direnv`)
(use-package envrc
  :ensure t
  :if (executable-find "direnv")
  :hook (after-init . envrc-global-mode))

;; 4. OFFLINE API DOCS INSIDE EMACS (C-h D)
(use-package devdocs
  :ensure t
  :bind ("C-h D" . devdocs-lookup))

(provide 'development)
;;; development.el ends here
