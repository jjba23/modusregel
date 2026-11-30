;;; modusregel-checkdoc.el --- Fail when checkdoc reports findings -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; Run by maak's `lint' task, from the project root:
;;
;;   emacs -Q --batch -l test/modusregel-checkdoc.el
;;
;; Plain `checkdoc-file' only *reports* findings and always exits 0, so
;; the gate would never bite.  Here we count findings ourselves and exit
;; non-zero when there is at least one, turning checkdoc into a real
;; quality gate.  The warnings are still printed, through the original
;; reporting function.
;;
;; The package is six files, so every one of them is checked: a file that
;; is never checked is a file whose docstrings drift.

;;; Code:

(require 'checkdoc)

(defvar modusregel-checkdoc--files
  '("modusregel.el"
    "modusregel-core.el"
    "modusregel-mouse.el"
    "modusregel-elements.el"
    "modusregel-context.el"
    "modusregel-integrations.el")
  "The files of the package, each of which is checked.")

(let ((count 0)
      (original checkdoc-create-error-function))
  (setq checkdoc-create-error-function
        (lambda (text start end &optional unfixable)
          (setq count (1+ count))
          (funcall original text start end unfixable)))
  (dolist (file modusregel-checkdoc--files)
    (checkdoc-file file))
  (if (> count 0)
      (progn
        (message "checkdoc: %d finding(s) in the package" count)
        (kill-emacs 1))
    (message "checkdoc: clean")))

;;; modusregel-checkdoc.el ends here
