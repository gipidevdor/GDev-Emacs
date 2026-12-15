;;; gdev-key-guide-test.el --- Promemoria delle scorciatoie -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Code:

(require 'ert)
(require 'gdev-key-guide)

(defvar gdev-test-key-guide-fixture-mode-map)
(defvar gdev-preferences-keybindings)

(ert-deftest gdev-test-key-guide-documents-active-assignments-and-local-maps ()
  (let* ((root (make-temp-file "gdev-guida-tasti-" t))
         (gdev-config-directory (file-name-as-directory root))
         (global-map (make-sparse-keymap))
         (gdev-test-key-guide-fixture-mode-map (make-sparse-keymap))
         (parent (make-sparse-keymap)))
    (unwind-protect
        (progn
          (make-directory (expand-file-name "lisp" root))
          (make-directory (expand-file-name "modules" root))
          (with-temp-file (expand-file-name "modules/config.el" root)
            (prin1 '(progn
                      (keymap-global-set "C-x k" #'kill-current-buffer)
                      (keymap-global-set "C-x k" #'other-window)
                      (when t (keymap-global-set "C-x k" 'kill-current-buffer))
                      (keymap-global-set "<f8>" #'next-error)
                      (keymap-global-set "<f15>" #'forward-char)
                      (defvar-keymap gdev-test-key-guide-deferred-mode-map
                        :parent special-mode-map
                        "<backtab>" #'backward-button
                        "<mouse-1>" #'ignore
                        "<remap> <ignore>" #'forward-char
                        "X" '(menu-item "Action" other-window :filter identity))
                      (keymap-set gdev-test-key-guide-fixture-mode-map "g" #'ignore))
                   (current-buffer))
            (prin1 '(define-derived-mode gdev-test-key-guide-fixture-mode fundamental-mode "Prova")
                   (current-buffer)))
          (keymap-set global-map "C-x k" #'kill-current-buffer)
          (keymap-set global-map "<f8>" #'next-error)
          (keymap-set global-map "<f15>" #'forward-char)
          (keymap-set parent "z" #'other-window)
          (set-keymap-parent gdev-test-key-guide-fixture-mode-map parent)
          (keymap-set gdev-test-key-guide-fixture-mode-map "g" #'ignore)
          (keymap-set gdev-test-key-guide-fixture-mode-map "v" #'view-file)
          (should (equal (gdev-key-guide--rows '("<f8>"))
                         '(("Globale" "<f15>" "forward-char")
                           ("Globale" "C-x k" "kill-current-buffer")
                           ("gdev-test-key-guide-deferred-mode (condizionale)" "X" "other-window")
                           ("gdev-test-key-guide-deferred-mode (dichiarata)" "<backtab>" "backward-button")
                           ("gdev-test-key-guide-fixture-mode" "g" "ignore")
                           ("gdev-test-key-guide-fixture-mode" "v" "view-file")))))
      (delete-directory root t))))

(ert-deftest gdev-test-key-guide-personal-bindings-use-origin-and-escape-markdown ()
  (with-temp-buffer
    (let ((source (current-buffer)))
      (setq-local gdev-preferences-keybindings '(("C-c |" . other-window) ("C-c a" . ignore)))
      (use-local-map (make-sparse-keymap))
      (keymap-local-set "C-c |" #'forward-char)
      (with-temp-buffer
        (gdev-key-guide-insert-personal-bindings source)
        (let ((reference (buffer-string)))
          (should (string-search "<code>C-c &#124;</code> | `other-window` | `forward-char`" reference))
          (should (< (string-search "`C-c a`" reference) (string-search "&#124;" reference)))))
      (should (equal (caar gdev-preferences-keybindings) "C-c |")))))

(ert-deftest gdev-test-key-guide-empty-personal-bindings ()
  (let (gdev-preferences-keybindings)
    (with-temp-buffer
      (gdev-key-guide-insert-personal-bindings)
      (should (string-search "Nessuna scorciatoia" (buffer-string))))))

(provide 'gdev-key-guide-test)
;;; gdev-key-guide-test.el ends here
