;;; modusregel-elements.el --- The line itself -*- lexical-binding: t -*-

;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;; SPDX-License-Identifier: MIT

;;; Commentary:

;; The elements that draw what the line has always drawn, which need no
;; other package to say it: the leading string, the spacers, the name of
;; the buffer, whether it is changed or read-only or narrowed or remote,
;; the line and the column, and how far through the buffer the window has
;; travelled.
;;
;; Each element is a variable the mode line resolves when it draws, and
;; each one that a click can act on carries the three text properties
;; Emacs' own mode line carries for the same purpose: `mouse-face', so the
;; text says it can be clicked, `help-echo', so hovering says what the
;; click does, and `local-map', the keymap that does it.  The keymap sits
;; next to the element that carries it.

;;; Code:

(require 'modusregel-core)
(require 'modusregel-mouse)

(defconst modusregel--customize-map
  (modusregel--click-map 'mouse-1 #'modusregel-customize)
  "The keymap of the leading element: a click customizes the package.")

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

(defconst modusregel--buffer-name-map
  (modusregel--click-map 'down-mouse-1 #'mouse-buffer-menu
                         'mouse-3 #'modusregel-bury-buffer)
  "The keymap of the buffer name element: the buffer menu, and burying.")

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

(defconst modusregel--modified-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-modified)
  "The keymap of the element that says the buffer has unsaved changes.")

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

(defconst modusregel--read-only-map
  (modusregel--click-map 'mouse-1 #'modusregel-toggle-read-only)
  "The keymap of the element that says the buffer is read-only.")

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

(defconst modusregel--widen-map
  (modusregel--click-map 'mouse-1 #'modusregel-widen)
  "The keymap of the element that says the buffer is narrowed.")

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

(defconst modusregel--remote-map
  (modusregel--click-map 'mouse-1 #'modusregel-browse-directory)
  "The keymap of the element that says the file is remote.")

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

(provide 'modusregel-elements)

;;; modusregel-elements.el ends here
