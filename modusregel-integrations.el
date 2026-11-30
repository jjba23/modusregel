;;; modusregel-integrations.el --- Optional packages -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; Version control, Eglot, Flymake and Nyan.  Each of them may be absent
;; from a session, and each is asked whether it is there rather than
;; assumed: an error while drawing an element is an error in the mode
;; line, and a mode line that fails to draw is worse than one that says
;; nothing about a package the user never loaded.
;;
;; The keymaps behind the clicks are Emacs' own where Emacs has one --
;; the VC menu, Eglot's menu -- and the menus are only reached on a click,
;; never while drawing.

;;; Code:

(require 'modusregel-core)
(require 'modusregel-mouse)

(defface modusregel-vc-face
  '((t :height 0.80))
  "Face for version control information in the modusregel mode line.

Only the height is set here, so the text keeps the colors of the mode
line it is drawn on, which are those of the selected window's mode line
or of an unselected one."
  :group 'modusregel)

(defun modusregel--vc-name (vc)
  "Return the branch or revision that VC reports in VC.

VC is the value of `vc-mode', which puts the name of the backend in
front of the branch or revision, as in \" Git-master\" or \" SVN:1234\".
A value that carries no branch, such as \"Git\", is returned as it is.

The backend name is matched as a run of letters without hyphens, so
that a branch which has one -- \" Git-feature-x\" -- keeps all of it."
  (if (string-match "^ ?[A-Za-z]+[-:]" vc)
      (substring vc (match-end 0))
    vc))

(defun modusregel--vc-mode-line (vc)
  "Return what the mode line draws for the VC string VC.

The branch or revision keeps the face VC put on it, the one that says
whether the file is edited, conflicted or up to date, and is drawn in
`modusregel-vc-face' over it.  That face sets a height and no colour, so
the state keeps the colour the theme gives it.

The hover text VC wrote is kept as well, with the click added: the VC
menu, where this Emacs has one, and nothing where it does not."
  (let* ((name (modusregel--vc-name vc))
         (state-face (get-text-property 0 'face name))
         (state-help (get-text-property 0 'help-echo name))
         (menu (and (boundp 'vc-mode-line-map)
                    (symbol-value 'vc-mode-line-map))))
    (propertize name
                'face (if state-face
                          (cons 'modusregel-vc-face
                                (if (listp state-face)
                                    state-face
                                  (list state-face)))
                        'modusregel-vc-face)
                'mouse-face (and menu 'mode-line-highlight)
                'help-echo (concat (or state-help
                                       "File under version control")
                                   (if menu
                                       "\nmouse-1: Version Control menu"
                                     ""))
                'local-map menu)))

(defcustom modusregel-vc-expr
  '(:eval (when-let* ((vc (bound-and-true-p vc-mode)))
            (list (modusregel--vc-mode-line vc)
                  modusregel-spacer-str)))
  "Expression showing the version control branch or revision.

Nothing is drawn in a buffer that is not under version control, or in
one where `vc-mode' is nil.  Whether VC has been loaded at all is asked
before its variable is, so that a session that never loads it draws no
version control rather than failing to draw a mode line.

The state VC reports colours the branch, under the height this package
adds; clicking it opens the VC menu."
  :type 'sexp
  :group 'modusregel)

(defvar modusregel--eglot-map nil
  "Keymap of the Eglot element, made once Eglot is there to supply its menu.")

(defun modusregel--eglot-keymap ()
  "Return the keymap of the Eglot element, or nil when Eglot has no menu.

The map is made when the element is first drawn rather than when this
file is loaded, because a session may never load Eglot, and it is kept
because the element is drawn on every redisplay."
  (when (boundp 'eglot-menu)
    (or modusregel--eglot-map
        (setq modusregel--eglot-map
              (modusregel--click-map 'down-mouse-1
                                     (symbol-value 'eglot-menu))))))

(defun modusregel--eglot-active-p ()
  "Return non-nil when Eglot manages the current buffer.

`eglot-managed-p' is asked first, as it is the supported way to know;
older Eglot, which has only the `eglot--managed-mode' variable, is
still understood."
  (or (and (fboundp 'eglot-managed-p) (eglot-managed-p))
      (bound-and-true-p eglot--managed-mode)))

(defcustom modusregel-eglot-expr
  '(:eval (when (modusregel--eglot-active-p)
            (propertize " 𝌤 "
                        'mouse-face 'mode-line-highlight
                        'help-echo (concat "Eglot manages this buffer"
                                           "\nmouse-1: Eglot menu")
                        'local-map (modusregel--eglot-keymap))))
  "Expression showing that an Eglot language server manages the buffer.

Nothing is drawn when Eglot is not loaded, or does not manage the
buffer.  Clicking the indicator opens Eglot's menu."
  :type 'sexp
  :group 'modusregel)

(defun modusregel--flymake-status ()
  "Return the Flymake counters for the current buffer, or nil.

Nil also when Flymake is not loaded, or is loaded but offers no
counters to draw, which keeps a mode line out of the internals of a
package that is free to change them."
  (when (fboundp 'flymake--mode-line-counters)
    (ignore-errors (flymake--mode-line-counters))))

(defcustom modusregel-flymake-expr
  '(:eval (modusregel--flymake-status))
  "Expression showing the Flymake counters of the buffer.

Nothing is drawn when Flymake has no diagnostics to report."
  :type 'sexp
  :group 'modusregel)

(defconst modusregel--nyan-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-nyan)
  "The keymap of the Nyan Cat element.")

(defun modusregel--nyan-cat ()
  "Return the Nyan Cat of `nyan-mode', ready for the mouse, or nil.

Nil unless `nyan-mode' is on and its package is there.  The cat is a
string that carries an image on a graphical frame, and only a string can
carry the click that turns Nyan off again, so a cat of another shape is
returned as it comes."
  (when (and (bound-and-true-p nyan-mode)
             (fboundp 'nyan-create))
    (let ((cat (nyan-create)))
      (if (stringp cat)
          (propertize cat
                      'mouse-face 'mode-line-highlight
                      'help-echo "Nyan Cat\nmouse-1: Toggle nyan-mode"
                      'local-map modusregel--nyan-map)
        cat))))

(defcustom modusregel-nyan-expr
  '(:eval (when-let* ((cat (modusregel--nyan-cat)))
            (list cat)))
  "Nyan Cat indicator (needs nyan mode).

Nothing is drawn unless `nyan-mode' is on, so that a mode line that
does not use it cannot be broken by it.  Clicking the cat toggles
`nyan-mode'."
  :type 'sexp
  :group 'modusregel)

(provide 'modusregel-integrations)

;;; modusregel-integrations.el ends here
