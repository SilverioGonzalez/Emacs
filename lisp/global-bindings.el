;;; global-bindings.el --- Global keybindings -*- lexical-binding: t; -*-

;; Buffers
(keymap-global-set "C-x k" #'kill-current-buffer)

;; Org & org-roam
(keymap-global-set "C-c a"     #'org-agenda)
(keymap-global-set "C-c c"     #'org-capture)
(keymap-global-set "C-c n r i" #'org-roam-capture)
(keymap-global-set "C-c n r f" #'org-roam-node-find)
(keymap-global-set "C-c n r j" #'org-roam-dailies-capture-today)

;; Views & toggles
(keymap-global-set "C-c o d" #'dirvish)
(keymap-global-set "C-c t z" #'my/zen-mode)

;; Ghostel terminals
(keymap-global-set "C-c t t" #'jb/ghostel)
(keymap-global-set "C-c t T" #'jb/ghostel-here)

(provide 'global-bindings)
;;; global-bindings.el ends here


