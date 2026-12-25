;;; completion.el --- completion stack -*- lexical-binding: t; -*-

(use-package vertico
  :ensure t
  :init
  (vertico-mode 1)
  :custom
  (vertico-cycle t))

(use-package marginalia
  :ensure t
  :init
  (marginalia-mode 1))

(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion)))))

(use-package consult
  :ensure t
  :defer t
  :init
  (setq xref-show-xrefs-function       #'consult-xref
        xref-show-definitions-function #'consult-xref)
  :bind
  (("M-g g"   . consult-goto-line)
   ("M-s r"   . consult-ripgrep)
   ("M-s l"   . consult-line)
   ("M-s f"   . consult-fd)
   ("M-y"     . consult-yank-pop))
  :config
  (consult-customize
   consult-ripgrep consult-git-grep consult-grep
   consult-bookmark consult-recent-file consult-xref
   :preview-key '(:debounce 0.4 any)))

(use-package embark
  :ensure t
  :bind
  (("C-." . embark-act)))

(use-package embark-consult
  :ensure t
  :after (embark consult)
  :hook
  (embark-collect-mode . consult-preview-at-point-mode))

(use-package nerd-icons-completion
  :ensure t
  :after (nerd-icons marginalia)
  :config
  (nerd-icons-completion-mode)
  (add-hook 'marginalia-mode-hook #'nerd-icons-completion-marginalia-setup))

(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.15)
  (corfu-auto-prefix 2)
  (corfu-preview-current t)
  (corfu-cycle t)
  (corfu-quit-no-match 'separator)
  ;; Exclude prose/text modes from global Corfu activation
  (corfu-global-modes '(not text-mode markdown-mode org-mode fundamental-mode))
  :config
  (corfu-popupinfo-mode 1)
  (global-corfu-mode 1))

(setq text-mode-ispell-word-completion nil)

(use-package cape
  :ensure t
  :hook ((prog-mode . my/setup-prog-capfs)
         (org-mode  . my/setup-org-capfs))
  :init
  (defun my/setup-prog-capfs ()
    (add-hook 'completion-at-point-functions #'cape-file nil t)
    (add-hook 'completion-at-point-functions #'cape-keyword nil t))
  (defun my/setup-org-capfs ()
    (add-hook 'completion-at-point-functions #'cape-elisp-block nil t)))

(provide 'completion)
