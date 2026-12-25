;;; dashboard.el --- Startup dashboard -*- lexical-binding: t; -*-

(defconst jb-dashboard-buffer "*dashboard*")

(defconst jb-dashboard-shortcuts
  '(("C-x C-f" . "Find File")
    ("C-x d"   . "Find Directory")
    ("C-c a"   . "Org Agenda")
    ("C-c c"   . "Capture Task")
    ("C-c n r" . "Roam Capture")
    ("C-c n f" . "Roam Find Node")
    ("C-c n i" . "Roam Insert Node")
    ("C-c n g" . "Roam Mode UI")
    ("C-c n b" . "Roam Backlinks Buffer"))
  "Key chords and labels displayed on the startup dashboard.")

(defun jb-dashboard--load-time ()
  (float-time (time-subtract after-init-time before-init-time)))

(defun jb-dashboard--format-shortcuts (width)
  (let* ((max-key (apply #'max (mapcar (lambda (x) (length (car x))) jb-dashboard-shortcuts)))
         (rows (mapcar (lambda (item)
                         (format (format "%%-%ds  %%s" max-key) (car item) (cdr item)))
                       jb-dashboard-shortcuts))
         (col-width (apply #'max (mapcar #'length rows)))
         (pad (make-string (max 0 (/ (- width col-width) 2)) ?\s)))
    (mapcar (lambda (row) (concat pad row)) rows)))

(defun jb-dashboard-render ()
  (let ((buf (get-buffer-create jb-dashboard-buffer)))
    (with-current-buffer buf
      (let* ((inhibit-read-only t)
             (win (get-buffer-window buf t))
             (width (if win (window-body-width win) (frame-width)))
             (height (if win (window-body-height win) (frame-height)))
             (center (lambda (s)
                       (concat (make-string (max 0 (/ (- width (length s)) 2)) ?\s)
                               s)))
             ;; Large title: adjust `title-scale` to taste
             (title-text "Studium Emacs")
             (title-scale 3.5)
             (styled-title (propertize title-text 'face `(:height ,title-scale :weight bold)))
             (title-pad (make-string (max 0 (round (/ (- width (* (length title-text) title-scale)) 2))) ?\s))
             (shortcut-lines (jb-dashboard--format-shortcuts width))
             (lines (append (list (concat title-pad styled-title)
                                  ""
                                  (funcall center (format "Emacs %s" emacs-version))
                                  (funcall center (if (daemonp) "daemon" "standalone"))
                                  ""
                                  (funcall center (format-time-string "%A, %d %B %Y"))
                                  ""
                                  (funcall center (format "Loaded in %.2fs" (jb-dashboard--load-time)))
                                  "")
                            shortcut-lines))
             (top-pad (max 0 (/ (- height (length lines)) 2))))
        (erase-buffer)
        (insert (make-string top-pad ?\n))
        (dolist (line lines)
          (insert line "\n")))
      (special-mode)
      (local-set-key (kbd "g") #'jb-dashboard-render)
      (goto-char (point-min)))))

(setq initial-buffer-choice
      (lambda ()
        (let ((buf (get-buffer-create jb-dashboard-buffer)))
          (run-with-idle-timer 0 nil #'jb-dashboard-render)
          buf)))

(provide 'dashboard)
;;; dashboard.el ends here
