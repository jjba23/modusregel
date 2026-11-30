;;; modusregel-context.el --- Where the buffer is -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; The elements that say where the buffer is and what it is doing, as
;; opposed to what state it is in: the project it belongs to, the major
;; mode that owns it, the process it is running, the minor modes that are
;; on, and the input method in force.
;;
;; None of them needs a package to be installed beyond what Emacs ships:
;; `project.el' is asked for the project, and the lighters and the input
;; method are drawn from variables Emacs already keeps per buffer.  Each
;; one draws nothing when there is nothing to say, which is what keeps a
;; mode line of context from becoming a mode line of empty slots.

;;; Code:

(require 'modusregel-core)
(require 'modusregel-mouse)

(declare-function project-name "project" (project))
(declare-function project-root "project" (project))

(defconst modusregel--project-map
  (modusregel--click-map 'mouse-1 #'modusregel-find-project-file
                         'mouse-3 #'modusregel-project-dired)
  "The keymap of the project element: a file of it, and its root.")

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

(defconst modusregel--input-method-map
  (make-composed-keymap
   (list (modusregel--click-map 'mouse-1 #'modusregel-toggle-input-method)
         mode-line-input-method-map))
  "The keymap of the input method element.

The first button, which every other element of this package answers, and
the middle and third buttons that `mode-line-input-method-map' gives the
input method in the built-in mode line.")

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

(provide 'modusregel-context)

;;; modusregel-context.el ends here
