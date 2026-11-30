;;; modusregel-mouse.el --- The mouse commands -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; The commands an element runs when it is clicked.  Every one of them
;; takes the mouse event, because the mode line belongs to a window: what
;; is clicked is not always the window that is selected, and acting on
;; the selected one would edit a buffer the user is not looking at.
;;
;; The keymaps that bind these commands are not here.  Each one belongs
;; next to the element that carries it, and the menus themselves are
;; Emacs' own -- the buffer menu, the major mode menu, the minor mode
;; menu, the VC menu, Eglot's, the input method's -- so that the menu a
;; user knows is the menu a click gives them.

;;; Code:

(require 'modusregel-core)

(declare-function nyan-mode "nyan-mode" (&optional arg))

(defun modusregel-customize ()
  "Customize the elements of this mode line."
  (interactive)
  (customize-group 'modusregel))

(defun modusregel-toggle-modified (event)
  "Toggle the modified flag of the buffer whose mode line was clicked.

EVENT is the click that runs this, and the buffer acted on is the one of
the window it was made on."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (set-buffer-modified-p (not (buffer-modified-p)))))

(defun modusregel-toggle-read-only (event)
  "Toggle `read-only-mode' in the buffer whose mode line was clicked.

EVENT is the click that runs this, and the buffer acted on is the one of
the window it was made on."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (read-only-mode 'toggle)))

(defun modusregel-widen (event)
  "Widen the buffer whose mode line was clicked.

EVENT is the click that runs this, and the buffer acted on is the one of
the window it was made on."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (widen)))

(defun modusregel-browse-directory (event)
  "Open Dired on the directory of the buffer whose mode line was clicked.

EVENT is the click that runs this, and the directory opened is the one
the clicked window's buffer works in, which is a TRAMP one when that
buffer visits a remote file."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (dired default-directory)))

(defun modusregel-bury-buffer (event)
  "Bury the buffer whose mode line was clicked.

EVENT is the click that runs this, and the buffer buried is the one of
the window it was made on."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (bury-buffer)))

(defun modusregel-find-project-file (event)
  "Find a file in the project of the buffer whose mode line was clicked.

EVENT is the click that runs this, and the project asked is the one the
clicked window's buffer belongs to."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (call-interactively #'project-find-file)))

(defun modusregel-project-dired (event)
  "Open Dired on the root of the project of the clicked mode line's buffer.

EVENT is the click that runs this, and the root opened is the one of the
project the clicked window's buffer belongs to."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (call-interactively #'project-dired)))

(defun modusregel-toggle-input-method (event)
  "Toggle the input method of the buffer whose mode line was clicked.

EVENT is the click that runs this, and the buffer toggled is the one of
the window it was made on."
  (interactive "e")
  (with-selected-window (modusregel--clicked-window event)
    (toggle-input-method)))

(defun modusregel-toggle-nyan (event)
  "Toggle `nyan-mode' from its cat in the mode line.

EVENT is the click that runs this.  Nyan is one mode for the whole
session, so EVENT only says where the click was made."
  (interactive "e")
  (ignore event)
  (nyan-mode 'toggle))

(provide 'modusregel-mouse)

;;; modusregel-mouse.el ends here
