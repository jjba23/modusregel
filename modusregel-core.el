;;; modusregel-core.el --- Group and plumbing -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; What every other file of modusregel needs, and nothing that needs
;; anything else: the customization group every element and face belongs
;; to, and the two helpers that let an element answer the mouse.
;;
;; The helpers are here rather than with the elements because an element
;; file, the commands file and the integrations all build keymaps, and a
;; keymap is only useful if the window it belongs to is known: the mode
;; line is drawn for a window, and the window clicked is not always the
;; selected one.

;;; Code:

(defgroup modusregel ()
  "Simple and effective mode line customizations for your Emacs."
  :group 'tools)

(defun modusregel--click-map (&rest bindings)
  "Return a mode line keymap made from BINDINGS.

BINDINGS alternate a mouse event, a symbol such as `mouse-1', and what
that event runs.  The `local-map' property of an element points at what
this returns."
  (let ((map (make-sparse-keymap)))
    (while bindings
      (define-key map (vector 'mode-line (pop bindings)) (pop bindings)))
    map))

(defun modusregel--clicked-window (event)
  "Return the window whose mode line was clicked to give EVENT.

An element of a mode line carries a click for the window that mode line
belongs to, which is not necessarily the window that is selected."
  (or (posn-window (event-start event)) (selected-window)))

(provide 'modusregel-core)

;;; modusregel-core.el ends here
