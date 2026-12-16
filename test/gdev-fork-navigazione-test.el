;;; gdev-fork-navigazione-test.el --- Regressioni di ricerca e navigazione -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Conserva l'associazione delle modifiche ai risultati di ricerca e la
;; precedenza degli stati Git ricevuti in più blocchi da Dired.

;;; Code:

(require 'cl-lib)
(require 'ert)

(defvar diff-hl-dired-extra-indicators)
(defvar diff-hl-dired-process-buffer)

(ert-deftest gdev-fork-wgrep-keeps-order-and-reports-each-rejected-edit ()
  "Le modifiche divise fra più gruppi conservano ordine e segnalazioni."
  (require 'wgrep (expand-file-name "wgrep" (gdev-bundled-package-directory 'wgrep)))
  (with-temp-buffer
    (let* ((first-error (make-overlay (point) (point)))
           (second-error (make-overlay (point) (point)))
           (first '(1 "prima" "nuova prima"))
           (second '(3 "seconda" "nuova seconda"))
           (other '(2 "altra" "nuova altra"))
           (editors (list (list "fonte.txt" first)
                          (list "mancante.txt" (list 1 "x" "y" first-error))
                          (list "altro.txt" other)
                          (list (copy-sequence "fonte.txt") second)
                          (list (copy-sequence "mancante.txt")
                                (list 4 "p" "q" second-error)))))
      (cl-letf (((symbol-function 'wgrep-gather-editor) (lambda () editors))
                ((symbol-function 'wgrep-check-file)
                 (lambda (file)
                   (when (equal file "mancante.txt")
                     (signal 'wgrep-error '("File mancante"))))))
        (let ((transaction (wgrep-compute-transaction)))
          (should (equal transaction (list (list "fonte.txt" first second)
                                           (list "altro.txt" other))))
          (should (eq (nth 1 (car transaction)) first))
          (should (eq (nth 2 (car transaction)) second))))
      (dolist (overlay (list first-error second-error))
        (should (eq (overlay-get overlay 'face) 'wgrep-reject-face))
        (should (equal (overlay-get overlay 'wgrep-reject-message) "File mancante"))))))

(ert-deftest gdev-fork-wgrep-keeps-line-positions-with-narrowing ()
  "Righe duplicate, fuori ordine o oltre l'ultima mantengono la posizione."
  (require 'wgrep (expand-file-name "wgrep" (gdev-bundled-package-directory 'wgrep)))
  (with-temp-buffer
    (insert "xxprima\n\nterza\nultimaZZ")
    (narrow-to-region (+ (point-min) 2) (- (point-max) 2))
    (let* ((lines '(1 2 2 4 5 9 3 1 0 2 4))
           (edits (mapcar #'list lines))
           (expected (mapcar (lambda (line) (wgrep-goto-line line) (point)) lines)))
      (wgrep-compute-linum-to-marker edits)
      (should (equal (mapcar (lambda (edit) (marker-position (car edit))) edits)
                     expected)))))

(ert-deftest gdev-fork-diff-hl-merges-partial-dired-statuses ()
  "Dired pubblica gli stati una volta sola e conserva la precedenza."
  (let ((load-path (cons (gdev-bundled-package-directory 'diff-hl) load-path)))
    (require 'diff-hl-dired))
  (with-temp-buffer
    (let ((directory-buffer (current-buffer))
          (diff-hl-dired-extra-indicators nil)
          callback updates)
      (setq-local diff-hl-dired-process-buffer nil)
      (cl-letf (((symbol-function 'vc-responsible-backend) (lambda (&rest _) 'Git))
                ((symbol-function 'diff-hl-dired-status-files)
                 (lambda (_backend _directory _files update) (setq callback update)))
                ((symbol-function 'diff-hl-dired-highlight-items)
                 (lambda (statuses)
                   (should (eq (current-buffer) directory-buffer))
                   (push statuses updates))))
        (unwind-protect
            (progn
              (diff-hl-dired-update)
              (with-current-buffer diff-hl-dired-process-buffer
                (funcall callback '(("fonte/sotto/ignorato" ignored) ("sola/inserito" added)) t)
                (funcall callback '(("fonte/sotto/modificato" edited) ("sola/ignorato" ignored)) t)
                (should-not updates)
                (funcall callback '(("fonte/sotto/aggiunto" added)) nil))
              (should (equal updates
                             '((("sola" . insert) ("fonte/sotto" . change) ("fonte" . change)
                                ("fonte/sotto/aggiunto" . insert) ("sola/ignorato" . ignored)
                                ("fonte/sotto/modificato" . change) ("sola/inserito" . insert)
                                ("fonte/sotto/ignorato" . ignored)))))
              (should-not (buffer-live-p diff-hl-dired-process-buffer)))
          (when (buffer-live-p diff-hl-dired-process-buffer)
            (kill-buffer diff-hl-dired-process-buffer)))))))

(ert-deftest gdev-fork-diff-hl-keeps-long-revision-names-within-name-max ()
  "Una revisione di un file annidato ha un nome breve e distinto dalle altre."
  (require 'diff-hl (expand-file-name "diff-hl" (gdev-bundled-package-directory 'diff-hl)))
  (let* ((temporary-file-directory (file-name-as-directory (make-temp-file "gdev-diff-hl-" t)))
         (prefix (apply #'concat (make-list 4 (concat (make-string 80 ?a) "/"))))
         (path (expand-file-name (concat prefix "prova.el") temporary-file-directory))
         (name (diff-hl-make-temp-file-name path "HEAD")))
    (unwind-protect
        (progn
          (should (<= (string-bytes (file-name-nondirectory name)) 255))
          (should (equal name (diff-hl-make-temp-file-name path "HEAD")))
          (should-not (equal name (diff-hl-make-temp-file-name path "HEAD" 'manual)))
          (should-not (equal name (diff-hl-make-temp-file-name path "HEAD~1")))
          (should-not (equal name (diff-hl-make-temp-file-name (concat path ".in") "HEAD")))
          (with-temp-file name (insert "revisione"))
          (should (file-regular-p name)))
      (delete-directory temporary-file-directory t))))

(ert-deftest gdev-fork-difftastic-navigates-parse-errors-with-and-without-position ()
  "La navigazione accetta le intestazioni di difft vecchie e nuove, solo se complete."
  (package-activate-all)
  (require 'difftastic)
  (with-temp-buffer
    (insert "prima.scm --- Text (1 Scheme parse error, exceeded DFT_PARSE_ERROR_LIMIT)\n"
            "seconda.scm --- 1/2 --- Text (114 Scheme parse errors, exceeded DFT_PARSE_ERROR_LIMIT, first at 83:17)\n"
            "seconda.scm --- 2/2 --- Text (1 Scheme parse error, exceeded DFT_PARSE_ERROR_LIMIT, first at 1:0)\n"
            "incompleta.scm --- Text (1 Scheme parse error, exceeded DFT_PARSE_ERROR_LIMIT, first at 1:)\n"
            "ultima.scm --- Scheme\n")
    (difftastic-mode)
    (goto-char (point-min))
    (cl-letf (((symbol-function 'difftastic--get-languages) (lambda () '("Text" "Scheme"))))
      (dolist (step '(("N" 2) ("n" 3) ("n" 5) ("P" 2) ("p" 1)))
        (call-interactively (key-binding (car step)))
        (should (= (line-number-at-pos) (cadr step)))))))

(provide 'gdev-fork-navigazione-test)
;;; gdev-fork-navigazione-test.el ends here
