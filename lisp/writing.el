;;; writing.el --- Distraction-free drafting and writer utilities -*- lexical-binding: t; -*-

(use-package olivetti
  :ensure t
  :defer t
  :custom
  (olivetti-body-width 100))

(defvar-local my/zen--saved-cursor-type nil
  "Cursor type before zen mode was activated in this buffer.")

(define-minor-mode my/zen-mode
  "Minor mode for a distraction-free writing environment."
  :lighter " Zen"
  (require 'olivetti)
  (if my/zen-mode
      (progn
        (setq my/zen--saved-cursor-type cursor-type)
        (variable-pitch-mode 1)
        (olivetti-mode 1)
        (visual-line-mode 1)
        (display-line-numbers-mode -1)
        (hl-line-mode -1)
        (setq-local cursor-type 'bar))
    (olivetti-mode -1)
    (variable-pitch-mode -1)
    (when my/zen--saved-cursor-type
      (setq-local cursor-type my/zen--saved-cursor-type)
      (setq my/zen--saved-cursor-type nil))))

;; Automatically enable in Org, Markdown, plain text, etc. (never prog-mode)
(add-hook 'text-mode-hook #'my/zen-mode)

;; Dictionary - built-in
(use-package dictionary
  :ensure nil
  :defer t
  :custom
  (dictionary-server "dict.org"))

;; Synonyms via powerthesaurus
(use-package powerthesaurus
  :ensure t
  :defer t)

(global-set-key (kbd "C-c w z") #'my/zen-mode)
(global-set-key (kbd "C-c w d") #'dictionary-lookup-definition)
(global-set-key (kbd "C-c w s") #'powerthesaurus-lookup-synonyms-dwim)

(provide 'writing)
;;; writing.el ends here
