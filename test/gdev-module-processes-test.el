;;; gdev-module-processes-test.el --- Processi di console e controlli locali -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Eseguibili isolati verificano identità delle console, codici dello
;; strumento, cancellazione e rilascio dei buffer attraverso processi reali.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'gdev-lib)
(require 'gdev-doctor)
(defvar gdev-test-module-processes--loaded nil)

(defun gdev-test-module-processes--load ()
  "Carica i moduli quando una prova li esercita, senza anticipare l'avvio."
  (unless gdev-test-module-processes--loaded
    (load (gdev-module-file :tools 'jupyter ".el") nil t t)
    (load (gdev-module-file :lang 'data ".el") nil t t)
    (load (gdev-module-file :lang 'perl ".el") nil t t)
    (setq gdev-test-module-processes--loaded t)))

(defconst gdev-test-module-processes--checkers
  '(("yamllint" gdev-data-flymake-yamllint gdev-data--yamllint-process
     "stdin:1:1: [error] YAML errato" 1 (2 255))
    ("perlcritic" gdev-perl-flymake-perlcritic gdev-perl--critic-process
     "1:1:4:Regola violata [Prova]" 2 (1 3)))
  "Comando, fonte, processo, segnalazione e codici di ciascun controllo.")

(defun gdev-test-module-processes--program (root name body)
  "Crea in ROOT l'eseguibile NAME con BODY."
  (let ((path (expand-file-name name root)))
    (with-temp-file path (insert "#!/bin/sh\n" body "\n"))
    (set-file-modes path #o700)))

(defmacro gdev-test-module-processes--with-root (&rest body)
  "Esegui BODY con strumenti, progetto e buffer temporanei."
  (declare (indent 0))
  `(progn
     (gdev-test-module-processes--load)
     (let* ((root (make-temp-file "gdev-module-processes-" t))
          (exec-path (cons root exec-path))
          (process-environment (copy-sequence process-environment)))
     (unwind-protect
         (progn
           (setenv "PATH" (concat root path-separator (getenv "PATH")))
           (with-temp-file (expand-file-name ".perlcriticrc" root) (insert "severity = 4\n"))
           (with-temp-buffer
             (setq default-directory (file-name-as-directory root))
             (insert "contenuto non salvato\n")
             ,@body))
       (delete-directory root t)))))

(defun gdev-test-module-processes--wait (predicate)
  "Attendi PREDICATE per dieci secondi elaborando i processi."
  (let ((deadline (+ (float-time) 10)))
    (while (and (not (funcall predicate)) (< (float-time) deadline))
      (accept-process-output nil 0.01))
    (should (funcall predicate))))

(defun gdev-test-module-processes--check (root spec body)
  "Esegui in ROOT il controllo SPEC con BODY e restituisci le chiamate Flymake."
  (gdev-test-module-processes--program root (nth 0 spec) body)
  (let (reports)
    (funcall (nth 1 spec) (lambda (&rest report) (push report reports)))
    (let* ((process (symbol-value (nth 2 spec)))
           (output (and process (process-buffer process))))
      (gdev-test-module-processes--wait (lambda () reports))
      (should-not (symbol-value (nth 2 spec)))
      (should-not (process-live-p process))
      (should-not (buffer-live-p output)))
    (should (= 1 (length reports)))
    (car reports)))

(ert-deftest gdev-test-module-processes-checkers-report-clean-and-violations ()
  "Un controllo pulito e le violazioni mantengono distinti i codici validi."
  (dolist (spec gdev-test-module-processes--checkers)
    (gdev-test-module-processes--with-root
      (should (equal '(nil) (gdev-test-module-processes--check root spec "cat >/dev/null\nexit 0")))
      (let* ((report (gdev-test-module-processes--check
                      root spec (format "cat >/dev/null\nprintf '%%s\\n' '%s'\nexit %d" (nth 3 spec) (nth 4 spec))))
             (diagnostics (car report)))
        (should (= 1 (length diagnostics)))
        (should (eq (flymake-diagnostic-buffer (car diagnostics)) (current-buffer)))
        (should (= 1 (flymake-diagnostic-beg (car diagnostics))))
        (should (string-match-p (if (equal (car spec) "yamllint") "YAML errato" "Regola violata")
                                (flymake-diagnostic-text (car diagnostics))))))))

(ert-deftest gdev-test-module-processes-checkers-expose-tool-errors ()
  "Gli errori di configurazione diventano :panic conservando stderr."
  (dolist (spec gdev-test-module-processes--checkers)
    (dolist (code (nth 5 spec))
      (gdev-test-module-processes--with-root
        (let ((report (gdev-test-module-processes--check
                       root spec (format "cat >/dev/null\nprintf 'configurazione non valida\\n' >&2\nexit %d" code))))
          (should (eq :panic (car report)))
          (should (string-match-p "configurazione non valida" (plist-get (cdr report) :explanation))))))))

(ert-deftest gdev-test-module-processes-checkers-reject-unreadable-results ()
  "Un formato inatteso e un codice di violazione senza dati non risultano puliti."
  (dolist (spec gdev-test-module-processes--checkers)
    (gdev-test-module-processes--with-root
      (dolist (body (list "cat >/dev/null\nprintf 'risposta inattesa\\n'\nexit 0"
                         (format "cat >/dev/null\nexit %d" (nth 4 spec))))
        (should (eq :panic (car (gdev-test-module-processes--check root spec body))))))))

(ert-deftest gdev-test-module-processes-checkers-clean-up-launch-and-send-errors ()
  "Un avvio fallito o una pipe chiusa rilascia processo e buffer."
  (dolist (spec gdev-test-module-processes--checkers)
    (gdev-test-module-processes--with-root
      (let (reports)
        (gdev-flymake-start (nth 2 spec) (list (expand-file-name "absent" root))
                            (lambda (&rest report) (push report reports)) #'ignore '(0))
        (should (eq :panic (caar reports)))
        (should-not (symbol-value (nth 2 spec)))
        (should-not (get-buffer (format " *%s*" (expand-file-name "absent" root)))))
      (cl-letf (((symbol-function 'process-send-region) (lambda (&rest _) (error "Pipe chiusa"))))
        (let ((report (gdev-test-module-processes--check root spec "cat >/dev/null")))
          (should (eq :panic (car report)))
          (should (string-match-p "Pipe chiusa" (plist-get (cdr report) :explanation)))))
      (should-not (get-buffer (format " *%s*" (car spec)))))))

(ert-deftest gdev-test-module-processes-checkers-ignore-replaced-checks ()
  "Sostituire un controllo annulla soltanto il vecchio risultato."
  (dolist (spec gdev-test-module-processes--checkers)
    (gdev-test-module-processes--with-root
      (gdev-test-module-processes--program root (car spec) "cat >/dev/null\nexec sleep 10")
      (let (old-reports)
        (funcall (nth 1 spec) (lambda (&rest report) (push report old-reports)))
        (let* ((old (symbol-value (nth 2 spec)))
               (output (process-buffer old)))
          (should (equal '(nil) (gdev-test-module-processes--check root spec "cat >/dev/null\nexit 0")))
          (should-not (process-live-p old))
          (should-not (buffer-live-p output))
          (should-not old-reports))))))

(ert-deftest gdev-test-module-processes-checkers-handle-signals-and-source-close ()
  "Un segnale espone il guasto; chiudere il sorgente cancella senza risultato."
  (dolist (spec gdev-test-module-processes--checkers)
    (gdev-test-module-processes--with-root
      (gdev-test-module-processes--program root (car spec) "cat >/dev/null\nexec sleep 10")
      (let (reports)
        (funcall (nth 1 spec) (lambda (&rest report) (push report reports)))
        (let* ((process (symbol-value (nth 2 spec))) (output (process-buffer process)))
          (delete-process process)
          (gdev-test-module-processes--wait (lambda () reports))
          (should (eq :panic (caar reports)))
          (should-not (buffer-live-p output)))
        (setq reports nil)
        (let ((source (generate-new-buffer " *sorgente controllo*")) process output)
          (unwind-protect
              (progn
                (with-current-buffer source
                  (setq default-directory (file-name-as-directory root))
                  (insert "contenuto\n")
                  (funcall (nth 1 spec) (lambda (&rest report) (push report reports)))
                  (setq process (symbol-value (nth 2 spec)) output (process-buffer process)))
                (kill-buffer source)
                (should-not (process-live-p process))
                (should-not (buffer-live-p output))
                (should-not reports))
            (when (buffer-live-p source) (kill-buffer source))))))))

(ert-deftest gdev-test-module-processes-jupyter-keeps-project-and-kernel-identity ()
  "Progetti omonimi e kernel diversi hanno console distinte; la radice si riusa."
  (gdev-test-module-processes--with-root
    (gdev-test-module-processes--program root "jupyter" "exec cat")
    (let ((first-root (expand-file-name "a/stesso/" root))
          (second-root (expand-file-name "b/stesso/" root))
          buffers project)
      (make-directory first-root t)
      (make-directory second-root t)
      (unwind-protect
          (save-window-excursion
            (cl-letf (((symbol-function 'gdev-project-root) (lambda () project)))
              (setq project first-root)
              (gdev-jupyter-console "python3")
              (let ((first (current-buffer)) (process (get-buffer-process (current-buffer))))
                (push first buffers)
                (should (process-live-p process))
                (setq project second-root)
                (gdev-jupyter-console "python3")
                (push (current-buffer) buffers)
                (should-not (eq first (current-buffer)))
                (should (equal default-directory (file-truename second-root)))
                (setq project first-root)
                (gdev-jupyter-console "python3")
                (should (eq first (current-buffer)))
                (should (eq process (get-buffer-process first)))
                (gdev-jupyter-console "ir")
                (push (current-buffer) buffers)
                (should-not (eq first (current-buffer))))))
        (dolist (buffer buffers)
          (when-let* ((process (get-buffer-process buffer))) (delete-process process))
          (when (buffer-live-p buffer) (kill-buffer buffer)))))))

(provide 'gdev-module-processes-test)
;;; gdev-module-processes-test.el ends here
