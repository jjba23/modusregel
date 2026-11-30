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
;; elements defined below.  Each element is a variable of this package,
;; so you can change it, reorder it or leave it out.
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
;;   `risky-local-variable'.  Every element below is marked, and
;;   `modusregel--format-elements' is what does the marking.
;;
;; Performance: every `:eval' here runs on each redisplay, so each one
;; is kept to a couple of calls, and the ones whose package may be
;; absent -- eglot, flymake, nyan -- check for it rather than signal.

;;; Code:

(defgroup modusregel ()
  "Simple and effective mode line customizations for your Emacs."
  :group 'tools)

;;; Reacting to the mouse
;;
;; An element that a click can act on carries the three text properties
;; Emacs' own mode line carries for the same purpose: `mouse-face', so
;; the text says it can be clicked, `help-echo', so hovering says what
;; the click does, and `local-map', the keymap that does it.  Keymaps
;; Emacs already has -- the buffer menu, the major mode menu, the VC
;; menu, Eglot's -- are used as they are.  Only the commands below are
;; this package's own, and they exist because the mode line belongs to a
;; window: what is clicked is not always the selected window.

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

(declare-function nyan-mode "nyan-mode" (&optional arg))
(declare-function project-name "project" (project))
(declare-function project-root "project" (project))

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

(defun modusregel-toggle-nyan (event)
  "Toggle `nyan-mode' from its cat in the mode line.

EVENT is the click that runs this.  Nyan is one mode for the whole
session, so EVENT only says where the click was made."
  (interactive "e")
  (ignore event)
  (nyan-mode 'toggle))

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

(defconst modusregel--customize-map
  (modusregel--click-map 'mouse-1 #'modusregel-customize)
  "The keymap of the leading element: a click customizes the package.")

(defconst modusregel--modified-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-modified)
  "The keymap of the element that says the buffer has unsaved changes.")

(defconst modusregel--read-only-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-read-only)
  "The keymap of the element that says the buffer is read-only.")

(defconst modusregel--widen-map
  (modusregel--click-map 'mouse-1 #'modusregel-widen)
  "The keymap of the element that says the buffer is narrowed.")

(defconst modusregel--buffer-name-map
  (modusregel--click-map 'down-mouse-1 #'mouse-buffer-menu
                         'mouse-3 #'modusregel-bury-buffer)
  "The keymap of the buffer name element: the buffer menu, and burying.")

(defconst modusregel--remote-map
  (modusregel--click-map 'mouse-1 #'modusregel-browse-directory)
  "The keymap of the element that says the file is remote.")

(defconst modusregel--nyan-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-nyan)
  "The keymap of the Nyan Cat element.")

(defconst modusregel--project-map
  (modusregel--click-map 'mouse-1 #'modusregel-find-project-file
                         'mouse-3 #'modusregel-project-dired)
  "The keymap of the project element: a file of it, and its root.")

(defconst modusregel--input-method-map
  (make-composed-keymap
   (list (modusregel--click-map 'mouse-1 #'modusregel-toggle-input-method)
         mode-line-input-method-map))
  "The keymap of the input method element.

The first button, which every other element of this package answers, and
the middle and third buttons that `mode-line-input-method-map' gives the
input method in the built-in mode line.")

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

(defcustom modusregel-leading-str " 𝝺  "
  "String to use at the very start of the mode line.

It is drawn by `modusregel-leading-expr', which is what makes hovering
over it name the package and clicking it open the customization group."
  :type 'string
  :group 'modusregel)

(defcustom modusregel-leading-expr
  '(:eval (when modusregel-leading-str
            (propertize modusregel-leading-str
                        'mouse-face 'mode-line-highlight
                        'help-echo (concat "modusregel: this mode line"
                                           "\nmouse-1: Customize it")
                        'local-map modusregel--customize-map)))
  "Expression drawing `modusregel-leading-str' for the mouse.

The opening string is drawn as one of this package's elements rather
than as a plain string, so that hovering over it says what it is and
clicking it opens the group its elements are customized in."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-spacer-str "  "
  "String to use as spacer between mode line items."
  :type 'string
  :group 'modusregel)

(defcustom modusregel-line-number-str '("%l")
  "List containing the line number format construct."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-column-number-str '(":%c")
  "List containing the column number format construct."
  :type 'sexp
  :group 'modusregel)

(defface modusregel-buffer-position-face
  '((t :height 0.80))
  "Face for the buffer position in the modusregel mode line.

Only the height is set here, so the text keeps the colors of the mode
line it is drawn on, which are those of the selected window's mode line
or of an unselected one."
  :group 'modusregel)

(defcustom modusregel-buffer-position-expr
  '(:eval (list (propertize "%o" 'face 'modusregel-buffer-position-face)))
  "Expression showing how much of the buffer is above the window.

`%o' is the percentage of the buffer the window has travelled through,
or Top, Bot or All."
  :type 'sexp
  :group 'modusregel)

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

(defcustom modusregel-buffer-name-expr
  '(:eval (list (propertize "%b" 'face 'bold
                            'mouse-face 'mode-line-highlight
                            'help-echo (concat (or (buffer-file-name)
                                                   "No file visited")
                                               "\nmouse-1: Buffer menu"
                                               "\nmouse-3: Bury buffer")
                            'local-map modusregel--buffer-name-map)))
  "Expression showing the name of the buffer.

The name is shown in bold, and hovering over it tells the file it is
visiting, for the buffer on screen when it draws.  Clicking it opens the
menu of buffers, and the third button buries this one."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-buffer-modified-str
  '(:eval (when (buffer-modified-p)
            (propertize
             " ●"
             'mouse-face 'mode-line-highlight
             'help-echo "Unsaved changes\nmouse-1: Toggle the modified flag"
             'local-map modusregel--modified-map)))
  "Expression showing that the buffer has been changed and not saved.

Clicking the ● toggles the modified flag, so that a buffer that was
changed and put back can stop claiming to be unsaved."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-buffer-read-only-str
  '(:eval (when buffer-read-only
            (propertize " ☡"
                        'mouse-face 'mode-line-highlight
                        'help-echo (concat "Buffer is read-only"
                                           "\nmouse-1: Make it writable")
                        'local-map modusregel--read-only-map)))
  "Expression showing that the buffer is read-only.

Clicking the ☡ toggles `read-only-mode' in the buffer."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-narrowed-expr
  '(:eval (when (buffer-narrowed-p)
            (propertize " [narrow]"
                        'mouse-face 'mode-line-highlight
                        'help-echo "Buffer is narrowed\nmouse-1: Widen it"
                        'local-map modusregel--widen-map)))
  "Expression showing that the buffer is narrowed to a part of itself.

Clicking it widens the buffer again."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-remote-expr
  '(:eval (when (file-remote-p default-directory)
            (list modusregel-spacer-str
                  (propertize "☍"
                              'mouse-face 'mode-line-highlight
                              'help-echo (concat "Remote directory: "
                                                 default-directory
                                                 "\nmouse-1: Browse it")
                              'local-map modusregel--remote-map)
                  modusregel-spacer-str)))
  "Expression showing that the buffer visits a remote file.

The indication is surrounded by the spacer, so that it reads as a word
of its own.  Hovering over it gives the TRAMP name of the directory, and
clicking it opens that directory in Dired."
  :type 'sexp
  :group 'modusregel)

(defvar modusregel--project-cache nil
  "The directory last asked about and the project found in it.

`project-current' is not cheap -- it walks up the directory tree looking
for the root of a project -- and every `:eval' runs on each redisplay, so
the answer is kept until the buffer works somewhere else.

shortcut: the cache compares the directory only, so a project root that
appears inside a directory already asked about is not noticed until the
buffer changes directory or the package is reloaded; upgrade to listening
on `project-list-change-hook' when someone reports it.")

(defun modusregel--project ()
  "Return the name and the root of the project of this buffer, or nil.

The value is a cons of the name and the root, so that one question
answers both, and neither is asked again while the buffer works in the
same directory."
  (let ((directory default-directory))
    (unless (equal directory (car modusregel--project-cache))
      (setq modusregel--project-cache
            (cons directory
                  (when-let* ((project (ignore-errors (project-current))))
                    (cons (project-name project)
                          (project-root project))))))
    (cdr modusregel--project-cache)))

(defcustom modusregel-project-expr
  '(:eval (when-let* ((project (modusregel--project)))
            (list (propertize (car project)
                              'mouse-face 'mode-line-highlight
                              'help-echo (concat "Project: " (car project)
                                                 "\n" (cdr project)
                                                 "\nmouse-1: Find a file in it"
                                                 "\nmouse-3: Dired its root")
                              'local-map modusregel--project-map)
                  modusregel-spacer-str)))
  "Expression showing the name of the project the buffer belongs to.

Nothing is drawn in a buffer that is not in a project.  Hovering over the
name gives the directory the project is rooted in; clicking it looks for
a file in the project, and the third button opens the root in Dired."
  :type 'sexp
  :group 'modusregel)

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

(defcustom modusregel-process-expr
  '(:eval mode-line-process)
  "Expression showing the process that runs in the buffer.

Nothing is drawn in a buffer with no process.  The value is the buffer's
`mode-line-process', which the mode that runs the process writes: a
compilation puts the state of the command in it, with its own face and
its own hover text, and both are drawn as they are rather than as this
package would say them."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-minor-modes-expr
  '(:eval (list :propertize (list "" 'minor-mode-alist)
                'mouse-face 'mode-line-highlight
                'help-echo (concat "Minor modes"
                                   "\nmouse-1: Display the minor mode menu"
                                   "\nmouse-2: Show help for the minor mode")
                'local-map mode-line-minor-mode-keymap))
  "Expression showing the lighters of the minor modes that are on.

The lighters are not gathered here but handed to `minor-mode-alist', as
the built-in mode line hands them, so an entry draws its own lighter and
says nothing when its mode is off.  The menu is Emacs' own as well: the
first button asks which mode was clicked and offers to turn it off, and
the middle one describes it."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-input-method-expr
  '(:eval (when current-input-method
            (propertize (concat " " current-input-method-title)
                        'mouse-face 'mode-line-highlight
                        'help-echo (concat "Input method: "
                                           current-input-method
                                           "\nmouse-1: Toggle it"
                                           "\nmouse-3: Describe it")
                        'local-map modusregel--input-method-map)))
  "Expression showing the input method in force in the buffer.

Nothing is drawn while no input method is on.  Clicking the indicator
toggles it, and the third button describes it."
  :type 'sexp
  :group 'modusregel)

(defcustom modusregel-major-mode-alist
  '((bash-mode . "Shell")
    (sh-mode . "Shell")
    (shell-mode . "Shell")
    (shell-command-mode . "Shell")
    (bibtex-mode . "BibTeX")
    (c++-mode . "C++")
    (cmake-mode . "CMake")
    (compilation-mode . "Compile")
    (conf-javaprop-mode . "Props (Java)")
    (css-mode . "CSS")
    (custom-mode . "Customize")
    (deadgrep-mode . "Grep")
    (doc-view-mode . "Document")
    (dockerfile-mode . "Containerfile")
    (emacs-lisp-mode . "ELisp")
    (elpaca-log-mode . "Elpaca")
    (eshell-mode . "EShell")
    (gitattributes-mode . "Git Attributes")
    (gitconfig-mode . "Git Config")
    (gitignore-mode . "Git Ignore")
    (graphql-mode . "GraphQL")
    (html-mode . "HTML")
    (ielm-mode . "IELM")
    (js-json-mode . "JSON")
    (json-mode . "JSON")
    (kubernetes-display-thing-mode . "K8s")
    (kubernetes-logs-mode . "K8s logs")
    (kubernetes-overview-mode . "K8s overview")
    (latex-mode . "LaTeX")
    (lisp-interaction-mode . "ELisp")
    (magit-diff-mode . "Git Diff")
    (magit-log-mode . "Git Log")
    (magit-status-mode . "Git Status")
    (makefile-gmake-mode . "Make")
    (org-agenda-mode . "Org Agenda")
    (package-menu-mode . "Packages")
    (pdf-view-mode . "PDF")
    (php-mode . "PHP")
    (po-mode . "PO")
    (sql-mode . "SQL")
    (term-mode . "Terminal")
    (toml-mode . "TOML")
    (typescript-mode . "TypeScript")
    (vterm-mode . "VTerm")
    (wdired-mode . "WDired")
    (yaml-mode . "YAML"))
  "A mapping of major-mode names to more readable versions.

Every key is a symbol of a major mode, and every value is the string to
show in its place."
  :type '(alist :key-type symbol :value-type string)
  :group 'modusregel)

(defun modusregel-major-mode-name (raw-name)
  "Convert a RAW-NAME of a major mode into a prettier more readable version.

A mode that `modusregel-major-mode-alist' speaks for is named as the
alist names it, be it a tree-sitter mode or not.  Any other mode is
named by dropping the \"-mode\" or \"-ts-mode\" it ends with, and
capitalizing what is left, so that `rust-ts-mode' reads as \"Rust\"."
  (let* ((name-str (symbol-name raw-name))
         (base (replace-regexp-in-string "-\\(ts-\\)?mode$" "" name-str))
         (mapped-name (cdr (assoc (intern (concat base "-mode"))
                                  modusregel-major-mode-alist))))
    (or mapped-name
        (capitalize base))))

(defcustom modusregel-major-mode-expr
  '(:eval (let ((name (modusregel-major-mode-name major-mode)))
            (propertize name
                        'mouse-face 'mode-line-highlight
                        'help-echo (format
                                    (concat "Major mode: %s (%s)"
                                            "\nmouse-1: Major mode menu"
                                            "\nmouse-2: Describe the mode"
                                            "\nmouse-3: Minor modes")
                                    name major-mode)
                        'local-map mode-line-major-mode-keymap)))
  "Representation of the major mode in the mode line.

The name is the prettified one, and hovering over it gives the mode it
stands for, so that \"ELisp\" still says `emacs-lisp-mode'.  Clicking it
opens the menu of major modes, the middle button describes the mode, and
the third button opens the minor modes."
  :type 'sexp
  :group 'modusregel)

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

(dolist (element modusregel--format-elements)
  (put element 'risky-local-variable t))
(put 'modusregel-format 'risky-local-variable t)

(defcustom modusregel-format
  (append '("") modusregel--format-elements)
  "The list of elements the mode line is drawn from.

The elements are the symbols of the variables defined in this file, so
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
