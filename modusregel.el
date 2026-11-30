;;; modusregel.el --- Mode line customizations -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;; Version: 0.10.0
;; Author: Josep Bigorra <jjbigorra@gmail.com>
;; Maintainer: Josep Bigorra <jjbigorra@gmail.com>
;; URL: https://github.com/jjba23/modusregel
;; Keywords: faces
;; Package: modusregel
;; Package-Requires: ((emacs "29.1"))

;;; Commentary:

;; modusregel draws the Emacs mode line (the bottom bar) out of the
;; elements this package defines.  Each element is a variable, so you can
;; change it, reorder it or leave it out.
;;
;; Install it either way:
;;
;;   ;; 1. Let the mode do it: `mode-line-format' is a per-window
;;   ;;    variable, and this sets its default, which every window that
;;   ;;    does not override it follows.
;;   (modusregel-mode 1)
;;
;;   ;; 2. Or by hand, which is the same thing spelled out.
;;   (setq-default mode-line-format modusregel-format)
;;
;; `modusregel-format' is a list of the symbols of the element
;; variables, exactly as the mode line Emacs starts with is a list of
;; symbols like `mode-line-buffer-identification'.  The mode line
;; resolves them when it draws, so setting one of them -- from Lisp or
;; from Customize -- is visible at the next redisplay, with no need to
;; reload anything.
;;
;; An element that a click can act on says so: hovering over it tells
;; you what it is and what a click does, and clicking it acts on the
;; buffer -- the ● toggles the modified flag, the ☡ toggles read-only,
;; [narrow] widens, the buffer name opens the buffer menu, the branch
;; opens the VC menu, the prettified mode opens the major mode menu.
;; The menus are Emacs' own, reused rather than rebuilt, so the menu
;; you know is the menu you get.
;;
;; The package is six files, each of which says at its top what it holds:
;;
;;   modusregel-core.el          the group, and the two mouse helpers
;;   modusregel-mouse.el         the commands behind the clicks
;;   modusregel-elements.el      the line itself: lead, name, state, position
;;   modusregel-context.el       project, major mode, process, minor modes,
;;                               input method
;;   modusregel-integrations.el  version control, Eglot, Flymake, Nyan
;;   modusregel.el               this file: the format, and the mode
;;
;; Only this file is needed to load the package: it requires the others,
;; and each element file requires the two it draws on.  Nothing in the
;; package requires anything outside Emacs.
;;
;; Two rules of `mode-line-format' are worth knowing before editing the
;; list, because both fail quietly:
;;
;; - A list whose car is a *symbol* is not a list of things to draw; it
;;   is the conditional form (SYMBOL THEN ELSE...).  `modusregel-format'
;;   therefore begins with a string, as Emacs's own format begins with
;;   "%e", and it must keep beginning with something that is not a
;;   symbol.
;;
;; - The mode line ignores the `:eval' forms and the text properties
;;   held by a symbol's value unless that symbol is marked as a
;;   `risky-local-variable'.  Every element is marked, and
;;   `modusregel--format-elements' is what does the marking.
;;
;; Performance: every `:eval' runs on each redisplay, so each one is kept
;; to a couple of calls, the ones whose package may be absent -- eglot,
;; flymake, nyan -- check for it rather than signal, and the one that
;; would walk the directory tree, the project, keeps its answer until the
;; buffer works somewhere else.

;;; Code:

(require 'modusregel-core)
(require 'modusregel-mouse)
(require 'modusregel-elements)
(require 'modusregel-context)
(require 'modusregel-integrations)

(defvar modusregel--format-elements
  '(modusregel-leading-expr
    modusregel-remote-expr
    modusregel-project-expr
    modusregel-buffer-name-expr
    modusregel-buffer-modified-str
    modusregel-buffer-read-only-str
    modusregel-narrowed-expr
    modusregel-spacer-str
    modusregel-line-number-str
    modusregel-column-number-str
    modusregel-spacer-str
    modusregel-buffer-position-expr
    modusregel-spacer-str
    modusregel-vc-expr
    modusregel-major-mode-expr
    modusregel-process-expr
    modusregel-eglot-expr
    modusregel-minor-modes-expr
    modusregel-input-method-expr
    modusregel-spacer-str
    modusregel-flymake-expr)
  "The elements of `modusregel-format', in the order they are drawn.

Every symbol here names a variable of this package, and every one of
them is marked below as a `risky-local-variable', which is what the
mode line asks of a symbol whose value holds `:eval' forms or text
properties before it will process them.")

(defun modusregel--element-draws (element)
  "Return what ELEMENT draws in the current buffer, as a line of the report.

The mode line itself is asked, through `format-mode-line', so the answer
is what the buffer really draws rather than what its variable holds.
`format-mode-line' draws for a window, not for the buffer that is
current, so both are passed: the selected window and this buffer.

A batch Emacs cannot draw, so there every element answers \"nothing\":
the report is for a session with a frame."
  (let ((drawn (format-mode-line (list "" element)
                                 nil (selected-window) (current-buffer))))
    (if (string= "" drawn)
        "nothing"
      (format "%S" (substring-no-properties drawn)))))

(defun modusregel--describe-lines ()
  "Return the lines of the report, one for each element of the mode line.

The lines are computed in the buffer that is current, and only then put
into the report: describing the report buffer would describe a buffer
that is being written to, and every element in it would say nothing."
  (let ((lines nil)
        (element modusregel--format-elements))
    (while element
      (push (format "%-34s %s"
                    (car element)
                    (modusregel--element-draws (car element)))
            lines)
      (setq element (cdr element)))
    (nreverse lines)))

(defun modusregel-describe ()
  "Show what each element of the mode line draws in this buffer.

The report is a buffer named after the package, one line per element of
`modusregel-format', in the order the line is drawn: the element, and
either what it draws here or \"nothing\".  An element that draws nothing
is one whose condition does not hold in this buffer -- no project, no
process, no unsaved changes -- and the report is the shortest way to
find out which one that is.  `C-h v' on the element says what it is for.

`format-mode-line' needs a frame to draw on, so a batch Emacs gets
\"nothing\" for every element.  Returns the buffer it filled."
  (interactive)
  (let ((report (get-buffer-create "*modusregel*"))
        (name (buffer-name))
        (lines (modusregel--describe-lines)))
    (with-current-buffer report
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (format "Elements of `modusregel-format' in %s\n\n" name))
        (dolist (line lines)
          (insert line "\n"))
        (insert "\nAn element that draws nothing is one whose condition does
not hold in this buffer.  `C-h v' on an element says what it is for, and
`M-x customize-group RET modusregel RET' changes it.\n")
        (goto-char (point-min))
        (special-mode)))
    (display-buffer report)
    report))

(dolist (element modusregel--format-elements)
  (put element 'risky-local-variable t))
(put 'modusregel-format 'risky-local-variable t)

(defcustom modusregel-format
  (append '("") modusregel--format-elements)
  "The list of elements the mode line is drawn from.

The elements are the symbols of the variables the package defines, so
that changing one of them is visible at the next redisplay.  Add to it,
take from it or reorder it as any other list; a literal construct, such
as the `(\"\" keycast-mode-line)' that `keycast' needs, is understood
here as well.

The list begins with a string because a list whose car is a symbol is
the conditional form of the mode line -- (SYMBOL THEN ELSE...) -- and
not a list of things to draw."
  :type 'sexp
  :group 'modusregel)

(defvar modusregel--saved-mode-line-format nil
  "The value `mode-line-format' had before `modusregel-mode' was enabled.")

(defvar modusregel--mode-line-format-saved nil
  "Non-nil when there is a `mode-line-format' to put back.

A separate flag, rather than the saved value being non-nil, because nil
is a value `mode-line-format' can have: it is how a mode line is asked
not to be drawn at all.")

;;;###autoload
(define-minor-mode modusregel-mode
  "Draw the modusregel mode line in every window.

When the mode is enabled, `mode-line-format' defaults to
`modusregel-format'; when it is disabled, the value it had before is
put back.

This is a global mode because the mode line belongs to a window and not
to any one buffer.  A window that has been given a `mode-line-format'
of its own keeps it, as does a buffer whose value was set with `setq'
rather than `setq-default'."
  :global t
  :lighter nil
  :group 'modusregel
  (if modusregel-mode
      (progn
        ;; What was there is remembered once: enabling a mode that is
        ;; already on must not remember the format it installed itself.
        (unless modusregel--mode-line-format-saved
          (setq modusregel--saved-mode-line-format
                (default-value 'mode-line-format)
                modusregel--mode-line-format-saved t))
        (setq-default mode-line-format modusregel-format))
    (when modusregel--mode-line-format-saved
      (setq-default mode-line-format modusregel--saved-mode-line-format)
      (setq modusregel--mode-line-format-saved nil))))

(provide 'modusregel)

;;; modusregel.el ends here
