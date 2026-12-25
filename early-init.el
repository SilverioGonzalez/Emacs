;; -*- lexical-binding: t; -*-

;; Disable package.el so Elpaca handles everything
(setq package-enable-at-startup nil)

;; Prevent the white flash at startup
(push '(background-color . "#292d3e") default-frame-alist)
(push '(foreground-color . "#a6accd") default-frame-alist)

;;UI defaults
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
