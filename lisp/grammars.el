;;; grammars.el --- treesit, eglot, snippets -*- lexical-binding: t; -*-

;; 1. TREE-SITTER (Compiles and installs grammars automatically)
(use-package treesit-auto
  :ensure t
  :custom
  (treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode))

(use-package zig-mode
  :ensure t
  :mode "\\.zig\\'")

(use-package haskell-mode
  :ensure t
  :mode "\\.hs\\'")

(use-package nix-ts-mode
  :ensure t
  :mode "\\.nix\\'")

(use-package terraform-mode
  :ensure t
  :mode ("\\.tf\\'" "\\.tfvars\\'"))

(use-package just-ts-mode
  :ensure t
  :mode "[Jj]ustfile\\'")

(use-package templ-ts-mode
  :ensure (:host github :repo "joshuablais/templ-ts-mode"
                 :branch "emacs-31-compat")
  :mode "\\.templ\\'"
  :custom
  (templ-ts-mode-grammar-install nil))   ; Nix provides the grammar

(use-package templ-ts-web-mode
  :ensure (:host github :repo "ekenberg/templ-ts-web-mode"
                 :files ("templ-ts-web-mode.el"))   ; skip byte-compiling the test suite
  :after templ-ts-mode
  :hook (templ-ts-mode . templ-ts-web-mode))

(use-package yasnippet
  :ensure t
  :hook ((prog-mode text-mode) . yas-minor-mode)
  :init
  (setq yas-snippet-dirs (list (expand-file-name "snippets" user-emacs-directory))
        yas-verbosity 0)
  :config
  (yas-reload-all))

(use-package yasnippet-snippets
  :ensure t
  :after yasnippet)

(use-package yasnippet-capf
  :ensure t
  :after (yasnippet cape)
  :config
  (setq yasnippet-capf-lookup-by 'key))

;; Map *-ts-mode buffers to classic yasnippet-snippets directories
(dolist (pair '((go-ts-mode         . go-mode)
                (python-ts-mode     . python-mode)
                (c-ts-mode          . c-mode)
                (c++-ts-mode        . c++-mode)
                (rust-ts-mode       . rust-mode)
                (typescript-ts-mode . typescript-mode)
                (tsx-ts-mode        . typescript-mode)
                (js-ts-mode         . js-mode)
                (css-ts-mode        . css-mode)
                (html-ts-mode       . html-mode)))
  (add-hook (intern (format "%s-hook" (car pair)))
            (let ((mode (cdr pair)))
              (lambda () (yas-activate-extra-mode mode)))))

;; 4. EGLOT (Built-in LSP client)
(use-package eglot
  :ensure nil
  :hook ((js-ts-mode         . eglot-ensure)
         (typescript-ts-mode . eglot-ensure)
         (tsx-ts-mode        . eglot-ensure)
         (html-ts-mode       . eglot-ensure)
         (css-ts-mode        . eglot-ensure)
         (python-ts-mode     . eglot-ensure)
         (go-ts-mode         . eglot-ensure)
         (templ-ts-mode      . eglot-ensure)
         (c-ts-mode          . eglot-ensure)
         (c++-ts-mode        . eglot-ensure)
         (rust-ts-mode       . eglot-ensure)
         (zig-mode           . eglot-ensure)
         (haskell-mode       . eglot-ensure)
         (nix-ts-mode        . eglot-ensure)
         (terraform-mode     . eglot-ensure)
         (just-ts-mode       . eglot-ensure))
  :custom
  (eglot-autoshutdown t)
  (eglot-events-buffer-config '(:size 0 :format short))
  (eglot-sync-connect nil)
  (eglot-extend-to-xref t)
  :config
  (add-to-list 'eglot-server-programs
               '(templ-ts-mode . ("templ" "lsp"))))

;; 5. HOVER DOCS & CORFU CAPF WIRING
(use-package eldoc-box
  :ensure t
  :hook (eglot-managed-mode . eldoc-box-hover-at-point-mode)
  :custom
  (eldoc-echo-area-use-multiline-p nil)
  (eldoc-box-max-pixel-width 400)
  (eldoc-box-max-pixel-height 300)
  (eldoc-box-only-multi-line t)
  (eldoc-box-cleanup-interval 0.5)
  (eldoc-box-fringe-use-same-bg t))

(defun my/eglot-capf ()
  "Merge Eglot and Yasnippet completions inside Corfu."
  (require 'cape)
  (setq-local completion-at-point-functions
              (list (if (fboundp 'yasnippet-capf)
                        (cape-capf-super #'eglot-completion-at-point
                                         #'yasnippet-capf)
                      #'eglot-completion-at-point)
                    #'cape-file
                    #'cape-dabbrev)))

(add-hook 'eglot-managed-mode-hook #'my/eglot-capf)

;; 6. CORFU ICONS
(use-package nerd-icons-corfu
  :ensure t
  :after corfu
  :config
  (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))

(provide 'grammars)
;;; grammars.el ends here
