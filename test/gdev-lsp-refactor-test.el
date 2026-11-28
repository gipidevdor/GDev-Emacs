;;; gdev-lsp-refactor-test.el --- Prove di rinomina ed estrazione -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs. I termini completi sono in LICENSE.

;;; Code:

(require 'ert)
(defvar eglot--docver)

(defun gdev-lsp-refactor-test--edit (start end text &optional line)
  "Crea una modifica tra START ed END sulla LINEA LSP con TEXT."
  (list :range (list :start (list :line (or line 0) :character start)
                     :end (list :line (or line 0) :character end))
        :newText text))

(defmacro gdev-lsp-refactor-test--with-files (&rest body)
  "Esegui BODY con `first', `second', `source' e uno spazio di prova."
  (declare (indent 0))
  `(let* ((load-path (cons (gdev-module-directory :tools 'lsp) load-path))
          (_library (require 'gdev-lsp-refactor))
          (root (make-temp-file "gdev-lsp-rinomina-" t))
          (first (expand-file-name "una.go" root))
          (second (expand-file-name "due.go" root))
          (gdev-lsp-auto-start nil)
          source)
     (unwind-protect
         (gdev-test--with-layout
           (write-region "😀acqua\n" nil first nil 'silent)
           (write-region "acqua\n" nil second nil 'silent)
           (setq source (find-file-noselect first))
           (with-current-buffer source
             (cl-letf (((symbol-function 'eglot-current-server)
                        (lambda () (and (eq (current-buffer) source) 'adapter)))
                       ((symbol-function 'eglot-uri-to-path) #'identity))
               ,@body)))
       (dolist (buffer (list (find-buffer-visiting first) (find-buffer-visiting second)))
         (when (buffer-live-p buffer)
           (with-current-buffer buffer (set-buffer-modified-p nil))
           (kill-buffer buffer)))
       (delete-directory root t))))

(ert-deftest gdev-test-lsp-refactor-bounds-prefers-the-active-region ()
  "La selezione precede diagnostiche ed espressione senza spostare il punto."
  (let ((load-path (cons (gdev-module-directory :tools 'lsp) load-path)))
    (require 'gdev-lsp-refactor))
  (with-temp-buffer
    (insert "alpha beta")
    (goto-char 3)
    (set-mark 8)
    (let ((transient-mark-mode t) (mark-active t))
      (cl-letf (((symbol-function 'flymake-diagnostics)
                 (lambda (&rest _) (ert-fail "La selezione deve precedere le diagnostiche"))))
        (should (equal (gdev-lsp-refactor--bounds) '(3 8)))
        (should (= (point) 3))
        (should (= (mark) 8))))))

(ert-deftest gdev-test-lsp-refactor-bounds-spans-real-flymake-diagnostics ()
  "Un backend Flymake reale fornisce gli estremi delle diagnostiche al punto."
  (let ((load-path (cons (gdev-module-directory :tools 'lsp) load-path)))
    (require 'gdev-lsp-refactor))
  (with-temp-buffer
    (insert "alpha beta")
    (goto-char 4)
    (let* ((backend (make-symbol "gdev-test-flymake-bounds"))
           (diagnostics (list (flymake-make-diagnostic (current-buffer) 2 5 :error "prima"
                                                    '((eglot-lsp-diag . (:message "prima"))))
                             (flymake-make-diagnostic (current-buffer) 3 8 :warning "seconda"
                                                     '((eglot-lsp-diag . (:message "seconda")))))))
      (fset backend (lambda (report &rest _) (funcall report diagnostics)))
      (put backend 'flymake-always-safe t)
      (setq-local trusted-content nil
                  flymake-diagnostic-functions (list backend))
      (unwind-protect
          (progn
            (should-not (trusted-content-p))
            (flymake-mode 1)
            (flymake-start nil t)
            (should (= (length (flymake-diagnostics (point))) 2))
            (should (equal (gdev-lsp-refactor--bounds) '(2 8)))
            (should (= (point) 4)))
        (flymake-mode -1)
        (fmakunbound backend)))))

(ert-deftest gdev-test-lsp-refactor-bounds-keeps-current-eglot-diagnostics-only ()
  "I bounds di Eglot31+ ignorano backend estranei e revisioni LSP superate."
  (let ((load-path (cons (gdev-module-directory :tools 'lsp) load-path)))
    (require 'gdev-lsp-refactor))
  (with-temp-buffer
    (insert "alpha beta")
    (goto-char 4)
    (let* ((eglot--docver 9)
           (backend (make-symbol "gdev-test-flymake-current-bounds"))
           (diagnostics
            (list (flymake-make-diagnostic (current-buffer) 3 5 :error "corrente"
                                           '((eglot-lsp-diag . (:message "corrente")) (eglot--doc-version . 9)))
                  (flymake-make-diagnostic (current-buffer) 4 6 :warning "senza versione"
                                           '((eglot-lsp-diag . (:message "senza versione"))))
                  (flymake-make-diagnostic (current-buffer) 1 10 :error "obsoleta"
                                           '((eglot-lsp-diag . (:message "obsoleta")) (eglot--doc-version . 8)))
                  (flymake-make-diagnostic (current-buffer) 2 9 :warning "altro backend"))))
      (fset backend (lambda (report &rest _) (funcall report diagnostics)))
      (put backend 'flymake-always-safe t)
      (setq-local trusted-content nil
                  flymake-diagnostic-functions (list backend))
      (unwind-protect
          (progn
            (should-not (trusted-content-p))
            (flymake-mode 1)
            (flymake-start nil t)
            (should (= (length (flymake-diagnostics (point))) 4))
            (should (equal (gdev-lsp-refactor--bounds) '(3 6))))
        (flymake-mode -1)
        (fmakunbound backend)))))

(ert-deftest gdev-test-lsp-refactor-bounds-uses-expression-or-empty-point ()
  "Una marca inattiva non seleziona testo; un buffer vuoto usa il punto."
  (let ((load-path (cons (gdev-module-directory :tools 'lsp) load-path)))
    (require 'gdev-lsp-refactor))
  (with-temp-buffer
    (emacs-lisp-mode)
    (insert "alpha beta")
    (goto-char 3)
    (set-mark 8)
    (setq mark-active nil)
    (should (equal (gdev-lsp-refactor--bounds) '(1 6)))
    (erase-buffer)
    (should (equal (gdev-lsp-refactor--bounds) '(1 1)))))

(ert-deftest gdev-test-lsp-refactor-multi-file-undo-and-insertion-order ()
  "Un solo annullamento ripristina entrambi i file e rispetta l'ordine LSP."
  (gdev-lsp-refactor-test--with-files
    (let* ((request (gdev-lsp-refactor--capture))
           (edit (list :changes
                       (list first (vector (gdev-lsp-refactor-test--edit 2 2 "☕")
                                           (gdev-lsp-refactor-test--edit 2 2 " ")
                                           (gdev-lsp-refactor-test--edit 2 7 "caffè"))
                             second (vector (gdev-lsp-refactor-test--edit 0 5 "caffè")))))
           (files (gdev-lsp-refactor--prepare edit request))
           (preview (make-gdev-lsp-refactor--preview :request request :files files :label "Rinomina")))
      (should-not (find-buffer-visiting second))
      (gdev-lsp-refactor--change preview)
      (should (equal (gdev-operation-undo-label) "Rinomina"))
      (should (equal (buffer-string) "😀☕ caffè\n"))
      (should (equal (with-current-buffer (find-buffer-visiting second) (buffer-string)) "caffè\n"))
      (should (buffer-modified-p source))
      (with-temp-buffer
        (insert-file-contents second)
        (should (equal (buffer-string) "acqua\n")))
      (gdev-operation-undo)
      (should (equal (buffer-string) "😀acqua\n"))
      (should (equal (with-current-buffer (find-buffer-visiting second) (buffer-string)) "acqua\n"))
      (gdev-operation-redo)
      (should (equal (buffer-string) "😀☕ caffè\n"))
      (should (equal (with-current-buffer (find-buffer-visiting second) (buffer-string)) "caffè\n")))))

(ert-deftest gdev-test-lsp-refactor-rejects-stale-and-closes-unmodified-new-visits ()
  "Un documento cambiato invalida il gruppo e chiude le nuove visite."
  (gdev-lsp-refactor-test--with-files
    (let* ((request (gdev-lsp-refactor--capture))
           (edit (list :changes (list first (vector (gdev-lsp-refactor-test--edit 2 7 "nuovo"))
                                     second (vector (gdev-lsp-refactor-test--edit 0 5 "nuovo")))))
           (files (gdev-lsp-refactor--prepare edit request))
           (preview (make-gdev-lsp-refactor--preview :request request :files files)))
      (with-current-buffer source (setq buffer-read-only t))
      (should-error (gdev-lsp-refactor--change preview) :type 'user-error)
      (should-not (find-buffer-visiting second))
      (should (equal (buffer-string) "😀acqua\n"))
      (setq buffer-read-only nil)
      (goto-char (point-max))
      (insert "cambiato\n")
      (should-error (gdev-lsp-refactor--change preview) :type 'user-error)
      (should-not (find-buffer-visiting second))
      (should-not (gdev-operation-undo-label)))))

(ert-deftest gdev-test-lsp-refactor-checks-version-range-and-workspace ()
  "Il server deve indirizzare il documento, la versione e l'intervallo corretti."
  (gdev-lsp-refactor-test--with-files
    (let* ((request (gdev-lsp-refactor--capture))
           (edit (gdev-lsp-refactor-test--edit 2 7 "nuovo"))
           (group (lambda (version edits)
                    (list :documentChanges (vector (list :textDocument
                                                         (list :uri first :version version)
                                                         :edits edits))))))
      (cl-letf (((symbol-function 'gdev-lsp-refactor--version) (lambda () 10)))
        (should (gdev-lsp-refactor--prepare (funcall group 10 (vector edit)) request))
        (should-error (gdev-lsp-refactor--prepare (funcall group 9 (vector edit)) request) :type 'user-error)
        (should-error (gdev-lsp-refactor--prepare (funcall group 10 (vector edit edit)) request) :type 'user-error)
        (should-error (gdev-lsp-refactor--prepare
                       (funcall group 10 (vector (gdev-lsp-refactor-test--edit 1 7 "nuovo"))) request)
                      :type 'user-error)
        (should-error (gdev-lsp-refactor--prepare
                       (funcall group 10 (vector (gdev-lsp-refactor-test--edit 0 0 "testo" 12))) request)
                      :type 'user-error))
      (tab-bar-new-tab)
      (should-error (gdev-lsp-refactor--prepare (funcall group 10 (vector edit)) request) :type 'user-error))))

(ert-deftest gdev-test-lsp-refactor-extraction-resolves-and-previews-before-executing ()
  "L'estrazione risolta passa all'anteprima e resta annullabile."
  (gdev-lsp-refactor-test--with-files
    (let* ((action '(:title "Estrai funzione" :kind "refactor.extract.function" :data (:token "1")))
           (edit (list :changes (list first (vector (gdev-lsp-refactor-test--edit 2 7 "nuovo")))))
           (view nil))
      (unwind-protect
          (cl-letf (((symbol-function 'eglot--TextDocumentIdentifier) (lambda () (list :uri first)))
                    ((symbol-function 'eglot-server-capable) (lambda (&rest _) t))
                    ((symbol-function 'eglot--request)
                     (lambda (server method value &rest _)
                       (should (eq server 'adapter))
                       (pcase method
                         (:textDocument/codeAction
                          (should (equal (plist-get (plist-get value :context) :only) ["refactor.extract"]))
                          (vector action '(:title "Ripara" :kind "quickfix")))
                         (:codeAction/resolve
                          (should (equal value action))
                          (append action (list :edit edit)))
                         (_ (ert-fail method))))))
            (gdev-lsp-refactor-extract)
            (setq view (window-buffer))
            (with-current-buffer view
              (should (derived-mode-p 'gdev-lsp-refactor-preview-mode))
              (should (string-search "Applica modifiche" (buffer-string)))
              (should (string-search "− acqua\n+ nuovo" (buffer-string)))
              (cl-letf (((symbol-function 'yes-or-no-p) (lambda (&rest _) nil)))
                (gdev-lsp-refactor-apply))
              (gdev-lsp-refactor-cancel))
            (should (equal (with-current-buffer source (buffer-string)) "😀acqua\n"))
            (should-not (gdev-operation-undo-label)))
        (when (buffer-live-p view) (kill-buffer view))))))

(ert-deftest gdev-test-lsp-refactor-extraction-with-command-requires-explicit-confirmation ()
  "Un comando opaco richiesto al server richiede la conferma prima dell'esecuzione."
  (gdev-lsp-refactor-test--with-files
    (let ((action '(:title "Estrai funzione" :command "extract.function" :arguments [1]))
          answer executed)
      (cl-letf (((symbol-function 'eglot--TextDocumentIdentifier) (lambda () (list :uri first)))
                ((symbol-function 'eglot--request) (lambda (&rest _) (vector action)))
                ((symbol-function 'yes-or-no-p) (lambda (&rest _) answer))
                ((symbol-function 'eglot-execute)
                 (lambda (server command)
                   (should (eq server 'adapter))
                   (setq executed command))))
        (gdev-lsp-refactor-extract)
        (should-not executed)
        (setq answer t)
        (gdev-lsp-refactor-extract)
        (should (equal executed action))
        (should-not (gdev-operation-undo-label))))))

(ert-deftest gdev-test-lsp-refactor-extraction-survives-removed-eglot-bounds-helper ()
  "Senza l'API rimossa in Eglot32, la regione Unicode raggiunge l'anteprima."
  (gdev-lsp-refactor-test--with-files
    (let ((original (and (fboundp 'eglot--code-action-bounds)
                         (symbol-function 'eglot--code-action-bounds)))
          (edit (list :changes (list first (vector (gdev-lsp-refactor-test--edit 2 7 "nuovo")))))
          requested view)
      (unwind-protect
          (progn
            (fmakunbound 'eglot--code-action-bounds)
            (goto-char 2)
            (set-mark 7)
            (let ((transient-mark-mode t) (mark-active t)
                  (eglot-current-linepos-function #'eglot-utf-16-linepos))
              (cl-letf (((symbol-function 'eglot--TextDocumentIdentifier) (lambda () (list :uri first)))
                        ((symbol-function 'eglot--request)
                         (lambda (_server method params &rest _)
                           (should (eq method :textDocument/codeAction))
                           (setq requested t)
                           (should (equal (plist-get params :range)
                                          '(:start (:line 0 :character 2) :end (:line 0 :character 7))))
                           (vector (list :title "Estrai funzione" :kind "refactor.extract" :edit edit)))))
                (call-interactively #'gdev-lsp-refactor-extract)))
            (should requested)
            (setq view (window-buffer))
            (with-current-buffer view
              (should (derived-mode-p 'gdev-lsp-refactor-preview-mode))
              (should (eq source (gdev-lsp-refactor--request-source
                                 (gdev-lsp-refactor--preview-request gdev-lsp-refactor--preview))))
              (gdev-lsp-refactor-cancel))
            (should (equal (with-current-buffer source (buffer-string)) "😀acqua\n")))
        (if original (fset 'eglot--code-action-bounds original)
          (fmakunbound 'eglot--code-action-bounds))
        (when (buffer-live-p view) (kill-buffer view))))))

(ert-deftest gdev-test-lsp-refactor-replacement-retains-existing-history-label ()
  "Le sostituzioni di Cerca conservano l'etichetta predefinita."
  (require 'gdev-operation-history)
  (gdev-test--with-layout
    (with-temp-buffer
      (insert "nuovo")
      (gdev-operation-record-replacement
       (list (cons (current-buffer) '((1 1 7 "prima" "nuovo")))))
      (should (equal (gdev-operation-undo-label) "sostituzione in 1 file")))))

(ert-deftest gdev-test-lsp-refactor-oversized-transaction-leaves-all-buffers-untouched ()
  "Se manca spazio per l'annullamento, il piano non apre i file né scrive."
  (gdev-lsp-refactor-test--with-files
    (let* ((request (gdev-lsp-refactor--capture))
           (edit (list :changes (list first (vector (gdev-lsp-refactor-test--edit 2 7 "nuovo"))
                                     second (vector (gdev-lsp-refactor-test--edit 0 5 "nuovo")))))
           (files (gdev-lsp-refactor--prepare edit request))
           (preview (make-gdev-lsp-refactor--preview :request request :files files))
           (gdev-operation-text-budget 16))
      (should-error (gdev-lsp-refactor--change preview) :type 'user-error)
      (should-not (find-buffer-visiting second))
      (should (equal (buffer-string) "😀acqua\n"))
      (should-not (gdev-operation-undo-label)))))

(provide 'gdev-lsp-refactor-test)
;;; gdev-lsp-refactor-test.el ends here
