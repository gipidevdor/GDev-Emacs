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
    (setq-local process-environment (copy-sequence process-environment))
    (setenv "GDEV_TEST_JUPYTER_ENV" "progetto")
    (gdev-test-module-processes--program
     root "jupyter" "printf 'ambiente=%s!\\n' \"$GDEV_TEST_JUPYTER_ENV\"\nexec cat")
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
                (gdev-test-module-processes--wait
                 (lambda () (with-current-buffer first (string-match-p "ambiente=.*!" (buffer-string)))))
                (should (string-match-p "ambiente=progetto!" (buffer-string)))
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

(defvar gdev-kubernetes-context)

(ert-deftest gdev-test-module-processes-tools-check-before-prompt ()
  "Senza strumenti, azioni e menu indicano il rimedio prima di chiedere dati."
  (gdev-test-module-processes--with-root
    (dolist (module '(kubernetes terraform))
      (load (gdev-module-file :tools module ".el") nil t t))
    (with-temp-file "main.tf" (insert "# prova\n"))
    (let ((gdev-kubernetes-context "originale"))
      (cl-letf (((symbol-function 'gdev-executable-in) (lambda (_program _directory) nil))
                ((symbol-function 'gdev-project-root) (lambda () root))
                ((symbol-function 'gdev-compile) (lambda (&rest _) (ert-fail "Avvio inatteso")))
                ((symbol-function 'read-string) (lambda (&rest _) (ert-fail "Domanda inattesa")))
                ((symbol-function 'read-file-name) (lambda (&rest _) (ert-fail "Richiesta di file inattesa")))
                ((symbol-function 'completing-read) (lambda (&rest _) (ert-fail "Scelta inattesa"))))
        (dolist (group '(("kubectl" gdev-kubernetes-select-context
                          gdev-kubernetes-resources gdev-kubernetes-logs)
                         ("jupyter" gdev-jupyter-console)
                         ("terraform" gdev-terraform-validate gdev-terraform-plan)))
          (dolist (command (cdr group))
            (ert-info ((symbol-name command))
              (let ((failure (should-error (call-interactively command) :type 'user-error)))
                (should (string-match-p (car group) (error-message-string failure)))
                (should (string-match-p "Installa" (error-message-string failure)))))))
        (should (equal "originale" gdev-kubernetes-context))))
    ;; `read-file-name' deve precedere la verifica del programma sulla macchina
    ;; di origine. Se manca, la richiesta della destinazione è superflua.
    (let ((source "/ssh:esempio.invalid:/dati/prova.ipynb") requested checked)
      (cl-letf (((symbol-function 'read-file-name)
                 (lambda (&rest _) (should-not requested) (setq requested source)))
                ((symbol-function 'gdev-executable-in)
                 (lambda (_program directory) (setq checked directory) nil)))
        (let ((failure (should-error (call-interactively #'gdev-jupyter-execute-notebook)
                                     :type 'user-error)))
          (should (equal requested source))
          (should (equal checked (file-name-directory source)))
          (should (string-match-p "Installa Jupyter" (error-message-string failure))))))))

(ert-deftest gdev-test-module-processes-kubernetes-keeps-context-until-selection ()
  "Un elenco vuoto, un errore e una scelta vuota lasciano il contesto intatto."
  (gdev-test-module-processes--with-root
    (load (gdev-module-file :tools 'kubernetes ".el") nil t t)
    (let ((gdev-kubernetes-context "originale"))
      (dolist (body '("exit 0" "exit 1"))
        (gdev-test-module-processes--program root "kubectl" body)
        (should-error (call-interactively #'gdev-kubernetes-select-context) :type 'user-error)
        (should (equal "originale" gdev-kubernetes-context)))
      (setq-local process-environment (copy-sequence process-environment))
      (setenv "KUBECONFIG" "config-del-progetto")
      (gdev-test-module-processes--program
       root "kubectl" "test \"$KUBECONFIG\" = config-del-progetto || exit 1\nprintf 'primo\\nsecondo\\n'")
      (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "")))
        (should-error (call-interactively #'gdev-kubernetes-select-context) :type 'user-error)
        (should (equal "originale" gdev-kubernetes-context)))
      (cl-letf (((symbol-function 'completing-read)
                 (lambda (_prompt collection &rest _)
                   (should (equal collection '("primo" "secondo")))
                   "secondo")))
        (call-interactively #'gdev-kubernetes-select-context)
        (should (equal "secondo" gdev-kubernetes-context))))))

(ert-deftest gdev-test-module-processes-jupyter-rejects-invalid-copy-before-running ()
  "Rifiuta input estranei, alias dell’originale e destinazioni su un altro host."
  (gdev-test-module-processes--with-root
    (gdev-test-module-processes--program root "jupyter" "exit 1")
    (with-temp-file "source.ipynb" (insert "{}"))
    (with-temp-file "note.txt" (insert "testo"))
    (make-symbolic-link "source.ipynb" "alias.ipynb")
    (cl-letf (((symbol-function 'gdev-compile) (lambda (&rest _) (ert-fail "Avvio inatteso"))))
      (should-error (gdev-jupyter-execute-notebook "note.txt" "out.ipynb") :type 'user-error)
      (should-error (gdev-jupyter-execute-notebook "source.ipynb" "alias.ipynb") :type 'user-error)
      (should-error (gdev-jupyter-execute-notebook "source.ipynb" "/ssh:esempio.invalid:/out.ipynb")
                    :type 'user-error))))

(provide 'gdev-module-processes-test)
;;; gdev-module-processes-test.el ends here
