;;; gdev-tools-test.el --- Prove di ambiente, argomenti e strumenti di progetto -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Gli argomenti dei programmi si dividono come in una shell, i comandi
;; aspettano direnv, gli strumenti si cercano sulla macchina del progetto e
;; un buffer riceve un solo server di linguaggio.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'gdev-lib)
(require 'gdev-test-ipc (gdev-config-file "test/gdev-test-ipc"))
(require 'gdev-llvm-coverage)
(require 'gdev-language-modes)
(require 'gdev-doctor)
(require 'gdev-cli)

(defvar envrc--running)

(ert-deftest gdev-test-shell-split-follows-posix-quoting ()
  "Esegui e Debug dividono gli argomenti allo stesso modo, apici singoli compresi."
  (should (equal (gdev-shell-split "--name=\"John Doe\" --p='a b' x\\ y")
                 '("--name=John Doe" "--p=a b" "x y")))
  (should (equal (gdev-shell-split "") nil))
  (should (equal (gdev-shell-split nil) nil)))

(ert-deftest gdev-test-commands-wait-for-a-running-direnv ()
  "Con direnv in esecuzione l'ambiente non è pronto e i comandi non partono."
  (with-temp-buffer
    (should (gdev-project-environment-ready-p))
    (should-not (gdev-require-project-environment))
    (setq-local envrc--running t)
    (should-not (gdev-project-environment-ready-p))
    (should-error (gdev-require-project-environment) :type 'user-error)
    (setq-local envrc--running nil)
    (should (gdev-project-environment-ready-p))
    (setq-local gdev-project-environment-status 'failed)
    (should-error (gdev-require-project-environment) :type 'user-error)))

(ert-deftest gdev-test-executables-are-found-on-the-project-machine ()
  "Per una cartella remota gli strumenti si cercano sulla macchina remota."
  (let (calls)
    (cl-letf (((symbol-function 'executable-find)
               (lambda (program &optional remote)
                 (push (list program default-directory remote) calls)
                 nil)))
      (gdev-executable-in "ninja" "/ssh:host:/progetto/")
      (gdev-executable-in "ccache" "/tmp/locale/"))
    (should (equal (reverse calls)
                   '(("ninja" "/ssh:host:/progetto/" t)
                     ("ccache" "/tmp/locale/" t))))))

(ert-deftest gdev-test-llvm-coverage-links-shared-libraries-with-the-runtime ()
  "Librerie condivise e moduli ricevono i flag della copertura."
  (let ((configure (car (gdev-llvm-coverage-build-commands "/tmp/progetto/" "build-copertura" "4"))))
    (dolist (variable '("CMAKE_EXE_LINKER_FLAGS" "CMAKE_SHARED_LINKER_FLAGS"
                        "CMAKE_MODULE_LINKER_FLAGS"))
      ;; `shell-quote-argument' può proteggere il segno «=» con una barra inversa.
      (should (string-match-p (concat variable "\\\\?=-fprofile-instr-generate") configure)))))

(ert-deftest gdev-test-lsp-starts-one-server-per-buffer ()
  "Il gancio di direnv richiamato durante la preparazione non avvia un secondo server."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :tools 'lsp ".el") nil t t))
  (let ((started 0))
    (with-temp-buffer
      (setq buffer-file-name (expand-file-name "prova.c" temporary-file-directory))
      (cl-letf (((symbol-function 'gdev-handler)
                 (lambda (&rest _) (list :contact '("sh") :when #'always)))
                ((symbol-function 'gdev-use-project-tools)
                 ;; Con il risultato di direnv in cache il gancio gira subito.
                 (lambda () (gdev-lsp-maybe-start)))
                ((symbol-function 'eglot-ensure) (lambda () (cl-incf started))))
        (let ((gdev-lsp-auto-start t))
          (gdev-lsp-maybe-start)))
      (set-buffer-modified-p nil)
      (setq buffer-file-name nil))
    (should (= started 1))))

(ert-deftest gdev-test-corrupt-custom-file-does-not-stop-startup ()
  "Un custom.el troncato diventa un avviso: il nucleo si carica comunque."
  (let ((file (make-temp-file "gdev-custom-" nil ".el" "(setq gdev-test-variabile\n")))
    (unwind-protect
        (let (warned)
          (cl-letf (((symbol-function 'display-warning)
                     (lambda (type message &rest _) (setq warned (list type message)))))
            (should-not (gdev-load-custom-file file)))
          (should (eq (car warned) 'gdev))
          (should (string-search "Preferenze salvate non caricate" (cadr warned)))
          ;; Un file mancante resta un caso normale, senza avvisi.
          (setq warned nil)
          (cl-letf (((symbol-function 'display-warning) (lambda (&rest _) (setq warned t))))
            (gdev-load-custom-file (concat file ".assente")))
          (should-not warned))
      (delete-file file))))

(ert-deftest gdev-test-tree-sitter-remap-entries-are-symbols ()
  "Emacs chiama `fboundp' sul valore del rimappamento: dev'essere un simbolo."
  (let ((major-mode-remap-defaults nil))
    (unwind-protect
        (progn
          (gdev-language-register-tree-sitter 'gdev-test-classic-mode 'gdev-test-native-mode
                                              'gdev-test-grammar)
          (should (symbolp (alist-get 'gdev-test-classic-mode major-mode-remap-defaults)))
          (should (fboundp (major-mode-remap 'gdev-test-classic-mode))))
      (fmakunbound 'gdev-language--open-gdev-test-classic-mode))))

(ert-deftest gdev-test-cli-run-shows-the-output-and-the-status ()
  "Un comando lanciato dalla CLI mostra l'output man mano e riporta lo stato."
  (let (status)
    (should (equal (with-output-to-string
                     (setq status (gdev-cli--run "/bin/sh" "-c" "echo uno; echo due >&2; exit 3")))
                   "uno\ndue\n"))
    (should (= status 3))))

(ert-deftest gdev-test-compile-reuses-finished-output-without-interrupting-its-owner ()
  "Il riuso conserva la conclusione precedente e non segnala un processo terminato."
  (require 'compile)
  (let* ((directory (make-temp-file "gdev-compile-finished-" t))
         (name (make-temp-name "gdev-finished-output-"))
         (buffer (get-buffer-create (format "*%s*" name)))
         (delete-exited-processes nil)
         (gdev-layout-mode nil)
         (compilation-finish-functions nil)
         (compilation-scroll-output nil)
         (display-buffer-alist nil)
         first second completed prior-output interrupted
         (observe (lambda (process &rest _) (when (eq process first) (setq interrupted t)))))
    (unwind-protect
        (save-window-excursion
          (with-current-buffer buffer (compilation-mode))
          ;; La politica di Emacs permette di conservare i processi conclusi:
          ;; la sentinella reale registra il risultato ma non distrugge l'oggetto.
          (setq first
                (make-process :name name :buffer buffer :noquery t :connection-type 'pipe
                              :command '("/bin/sh" "-c" "printf 'pending-output\\n'")
                              :filter #'compilation-filter
                              :sentinel (lambda (process _event)
                                          (when (eq (process-status process) 'exit)
                                            (setq completed (1+ (or completed 0))
                                                  prior-output (with-current-buffer buffer (buffer-string)))))))
          (let ((deadline (+ (float-time) 5)))
            (while (and (not completed) (< (float-time) deadline))
              (accept-process-output first 0.01)))
          (should (= (or completed 0) 1))
          (should (eq first (get-buffer-process buffer)))
          (should (string-match-p "^pending-output$" prior-output))
          (advice-add 'interrupt-process :before observe)
          (let ((compilation-start-hook (list (lambda (process) (setq second process)))))
            (should (eq buffer (gdev-compile "printf 'next-output\\n'" name directory))))
          (should-not interrupted)
          (should-not (memq first (process-list)))
          (should (eq (process-status first) 'exit))
          (should (zerop (process-exit-status first)))
          (let ((deadline (+ (float-time) 5)))
            (while (and (process-live-p second) (< (float-time) deadline))
              (accept-process-output second 0.01)))
          (accept-process-output second 0)
          (should (= completed 1))
          (should (with-current-buffer buffer (string-match-p "^next-output$" (buffer-string)))))
      (advice-remove 'interrupt-process observe)
      (dolist (process (list first second))
        (when (processp process)
          (when (process-live-p process) (ignore-errors (kill-process process)))
          (ignore-errors (delete-process process))))
      (when (buffer-live-p buffer) (kill-buffer buffer))
      (delete-directory directory t))))

(ert-deftest gdev-test-cli-run-reaps-a-resistant-child-on-error-and-quit ()
  "Errore e quit non lasciano il comando in esecuzione in secondo piano."
  (skip-unless (and (executable-find "python3") (not (memq system-type '(windows-nt ms-dos cygwin)))))
  (dolist (failure '(error quit))
    (let* ((directory (make-temp-file "gdev-cli-cancel-" t))
           (ready (expand-file-name "ready" directory))
           (accept (symbol-function 'accept-process-output))
           (start (symbol-function 'make-process))
           (deadline (+ (float-time) 10))
           interrupted child)
      (unwind-protect
          (cl-letf (((symbol-function 'make-process)
                     (lambda (&rest arguments) (setq child (apply start arguments))))
                    ((symbol-function 'accept-process-output)
                     (lambda (&rest arguments)
                       (prog1 (apply accept arguments)
                         (unless interrupted
                           (when (> (float-time) deadline) (error "Il figlio non è partito"))
                           (when (file-exists-p ready)
                             (setq interrupted t)
                             (signal failure '("Interruzione della prova"))))))))
            (let ((caught (condition-case condition
                              (gdev-cli--run
                               (executable-find "python3") "-c"
                               (concat "import signal,time\nfrom pathlib import Path\n"
                                       "signal.signal(signal.SIGINT,signal.SIG_IGN)\n"
                                       "signal.signal(signal.SIGHUP,signal.SIG_IGN)\n"
                                       "Path(" (prin1-to-string ready) ").write_text('ready')\n"
                                       "time.sleep(60)\n"))
                            ((error quit) (car condition)))))
              (should (eq caught failure))
              (should interrupted)
              (should-not (process-live-p child))
              (should-not (process-attributes (process-id child)))))
        (when (and child (process-live-p child)) (delete-process child))
        (delete-directory directory t)))))

(ert-deftest gdev-test-cli-dispatch-reports-cancellation-after-cleanup ()
  "Il normale ingresso CLI distingue l'annullamento dall'errore operativo."
  (let ((command-line-args-left '("help"))
        (process-environment (copy-sequence process-environment)))
    (setenv "GDEV_DEBUG" nil)
    (cl-letf (((symbol-function 'gdev-cli-help) (lambda () (signal 'quit nil))))
      (let (status)
        (should (string-search "gdev help annullato."
                               (with-output-to-string (setq status (gdev-cli-main)))))
        (should (= status 130))))))

(defun gdev-test-tools--bench-output (arguments)
  "Leggi il file del riscontro dalla sonda di avvio in ARGUMENTS."
  (let ((probe (car (last arguments))))
    (cadr (read (substring probe (string-match "(with-temp-file " probe))))))

(ert-deftest gdev-test-cli-bench-requires-a-fresh-valid-sample-for-each-startup ()
  "Un avvio fallito o senza riscontro non riusa la misura precedente."
  (dolist (failure '(exit absent malformed infinite nan))
    (let ((calls 0) output)
      (cl-letf (((symbol-function 'call-process)
                 (lambda (&rest arguments)
                   (setq output (gdev-test-tools--bench-output arguments))
                   (cl-incf calls)
                   (cond ((= calls 1)
                          (with-temp-file output (insert "(0.12 0.15 2 70)"))
                          0)
                         ((eq failure 'exit) 17)
                         ((eq failure 'malformed)
                          (with-temp-file output (insert "(0.12 . 0.15)"))
                          0)
                         ((memq failure '(infinite nan))
                          (with-temp-file output
                            (insert (if (eq failure 'infinite)
                                        "(0.12 1.0e+INF 2 70)"
                                      "(0.12 0.0e+NaN 2 70)")))
                          0)
                         (t 0)))))
        (with-temp-buffer
          (let ((standard-output (current-buffer)))
            (should-error (gdev-cli-bench "2") :type 'user-error))))
      (should (= calls 2))
      (should-not (file-exists-p (file-name-directory output))))))

(ert-deftest gdev-test-cli-bench-reports-only-completed-startups-and-cleans-up ()
  "Due avvii validi contribuiscono entrambi alla misura e non lasciano file."
  (let ((calls 0) output result)
    (cl-letf (((symbol-function 'call-process)
               (lambda (&rest arguments)
                 (setq output (gdev-test-tools--bench-output arguments))
                 (cl-incf calls)
                 (should-not (file-exists-p output))
                 (with-temp-file output
                   (prin1 (list (* calls 0.1) (* calls 0.2) 2 70) (current-buffer)))
                 0)))
      (let ((text (with-output-to-string (setq result (gdev-cli-bench "2")))))
        (should (string-search "mediana 150 ms (min 100, max 200)" text))
        (should (string-search "mediana 300 ms (min 200, max 400)" text))))
    (should (eq result 0))
    (should (= calls 2))
    (should-not (file-exists-p (file-name-directory output)))))

(ert-deftest gdev-test-env-detects-an-emacs-started-from-a-shell ()
  "Con SHLVL l'Emacs ha l'ambiente della shell e non serve quello salvato."
  (load (gdev-config-file "lisp/gdev-env.el") nil t t)
  (let ((process-environment (cons "SHLVL=1" process-environment)))
    (should (gdev-env--from-shell-p)))
  (let ((process-environment (cons "SHLVL" process-environment)))
    (should-not (gdev-env--from-shell-p))))

(ert-deftest gdev-test-env-adds-the-tool-directory-once ()
  "La cartella bin degli strumenti entra una sola volta nel PATH."
  (load (gdev-config-file "lisp/gdev-env.el") nil t t)
  (let* ((bin (make-temp-file "gdev-bin-" t))
         (process-environment (copy-sequence process-environment))
         (exec-path (copy-sequence exec-path)))
    (unwind-protect
        (cl-letf (((symbol-function 'gdev-tools-file) (lambda (&rest _) bin)))
          (setenv "PATH" "/usr/bin:/bin")
          (gdev-env--add-tool-directories)
          (gdev-env--add-tool-directories)
          (should (= 1 (seq-count (lambda (entry) (equal (file-name-as-directory entry)
                                                         (file-name-as-directory bin)))
                                  (split-string (getenv "PATH") path-separator t)))))
      (delete-directory bin t))))

(ert-deftest gdev-test-doctor-reports-a-broken-private-file ()
  "Un init.el privato che non si carica compare tra i problemi della diagnosi."
  (let ((gdev-modules-private-errors '(("/utente/init.el" . "End of file"))))
    (let ((result (seq-find (lambda (entry) (string-prefix-p "configurazione privata /utente" (nth 1 entry)))
                            (gdev-doctor-run))))
      (should result)
      (should (eq (car result) 'warning)))))

(ert-deftest gdev-test-directory-empty-ignores-finder-files ()
  "Una cartella con il solo .DS_Store del Finder conta come vuota."
  (let ((directory (make-temp-file "gdev-vuota-" t)))
    (unwind-protect
        (progn
          (should (gdev-directory-empty-p directory))
          (write-region "" nil (expand-file-name ".DS_Store" directory) nil 'silent)
          (should (gdev-directory-empty-p directory))
          (write-region "" nil (expand-file-name "testo.txt" directory) nil 'silent)
          (should-not (gdev-directory-empty-p directory)))
      (delete-directory directory t))))

(ert-deftest gdev-test-python-coverage-reports-even-when-tests-fail ()
  "Il rapporto di copertura compare anche con un test rosso, e lo stato resta quello dei test."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'python ".el") nil t t))
  (let ((command (gdev-python--run-then-report "sh -c 'echo test; exit 4'" "echo rapporto")))
    (with-temp-buffer
      (let ((status (call-process "/bin/sh" nil t nil "-c" command)))
        (should (= status 4))
        (should (equal (buffer-string) "test\nrapporto\n"))))))

(ert-deftest gdev-test-python-venv-message-names-the-real-cause ()
  "Un .venv esistente ma non autorizzato si distingue da un ambiente mancante."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'python ".el") nil t t))
  (let ((root (file-name-as-directory (make-temp-file "gdev-venv-" t))))
    (unwind-protect
        (cl-letf (((symbol-function 'gdev-python-root) (lambda () root)))
          (let ((gdev-trusted-projects nil))
            ;; L'installazione automatica richiede prima l'autorizzazione.
            (should-not (gdev-python--venv-exists-p root))
            (should (string-search "gdev-trust-project"
                                   (cadr (should-error (gdev-python-install-tools) :type 'user-error))))
            ;; Con l'ambiente ma senza fiducia: il suggerimento è autorizzare la cartella.
            (make-directory (expand-file-name ".venv/bin" root) t)
            (write-region "" nil (expand-file-name ".venv/pyvenv.cfg" root) nil 'silent)
            (should (gdev-python--venv-exists-p root))
            (should-not (gdev-python--venv-bin root))
            (should (string-search "gdev-trust-project"
                                   (cadr (should-error (gdev-python-install-tools) :type 'user-error))))
            ;; Autorizzata, e con un interprete eseguibile, l'ambiente si usa.
            (let ((python (expand-file-name ".venv/bin/python" root)))
              (write-region "#!/bin/sh\n" nil python nil 'silent)
              (set-file-modes python #o755))
            (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root)))))
              (should (gdev-python--venv-bin root)))))
      (delete-directory root t))))

(ert-deftest gdev-test-perl-syntax-check-needs-a-trusted-project ()
  "`perl -c' esegue i blocchi BEGIN: il controllo parte solo in una cartella autorizzata."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'perl ".el") nil t t))
  (let ((root (file-name-as-directory (make-temp-file "gdev-perl-" t))) enabled)
    (unwind-protect
        (with-temp-buffer
          (setq default-directory root)
          (cl-letf (((symbol-function 'gdev-perl-language-server-p) #'ignore)
                    ((symbol-function 'gdev-project-root) (lambda (&rest _) root))
                    ((symbol-function 'flymake-mode) (lambda (&rest _) (setq enabled t))))
            (let ((gdev-trusted-projects nil))
              (gdev-perl-syntax-check-fallback)
              (should-not enabled))
            (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root)))))
              (gdev-perl-syntax-check-fallback)
              (should enabled)
              (should (member (concat "-I" (expand-file-name "lib" root)) perl-flymake-command)))))
      (delete-directory root t))))

(defvar gdev-perl--language-server-cache)

(ert-deftest gdev-test-perl-language-server-follows-project-include-path ()
  "Lo stesso Perl trova librerie diverse secondo ambiente e cartella del buffer."
  (skip-unless (file-executable-p "/bin/sh"))
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'perl ".el") nil t t))
  (let* ((root (file-name-as-directory (make-temp-file "gdev-perl-inc-" t)))
         (program (expand-file-name "perl" root))
         (project (expand-file-name "progetto/" root))
         (library (expand-file-name "librerie/" project))
         (exec-path (list root))
         (gdev-perl--language-server-cache (make-hash-table :test #'equal)))
    (unwind-protect
        (progn
          (make-directory (expand-file-name "Perl" library) t)
          (write-region "" nil (expand-file-name "Perl/LanguageServer.pm" library) nil 'silent)
          (with-temp-file program
            (insert "#!/bin/sh\nlibraries=\"${PERL5LIB:-$PERLLIB}\"\n"
                    "test -n \"$libraries\" && test -f \"$libraries/Perl/LanguageServer.pm\"\n"))
          (set-file-modes program #o700)
          (with-temp-buffer
            (setq default-directory root)
            (setq-local process-environment (copy-sequence process-environment))
            (setenv "PERLLIB" nil)
            (setenv "PERL5LIB" "librerie")
            (should-not (gdev-perl-language-server-p))
            (setq default-directory project)
            (should (gdev-perl-language-server-p))
            (setq default-directory root)
            (should-not (gdev-perl-language-server-p))
            (setenv "PERL5LIB" library)
            (should (gdev-perl-language-server-p))
            (setenv "PERL5LIB" "")
            (setenv "PERLLIB" "librerie")
            (should-not (gdev-perl-language-server-p))
            (setq default-directory project)
            (should (gdev-perl-language-server-p))
            (setq default-directory root)
            (setenv "PERLLIB" library)
            (should (gdev-perl-language-server-p))))
      (delete-directory root t))))

(ert-deftest gdev-test-clangd-is-looked-up-when-the-server-starts ()
  "Il clangd del progetto, nel percorso del buffer, vince su quello globale."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'cc ".el") nil t t))
  (let* ((directory (file-name-as-directory (make-temp-file "gdev-clangd-" t)))
         (clangd (expand-file-name "clangd" directory)))
    (unwind-protect
        (progn
          (write-region "#!/bin/sh\n" nil clangd nil 'silent)
          (set-file-modes clangd #o755)
          (let ((exec-path (cons (directory-file-name directory) exec-path)))
            (should (equal (car (gdev-cc-clangd-server)) clangd))))
      (delete-directory directory t))))

(ert-deftest gdev-test-compilation-annotations-are-in-italian ()
  "L'avvio e la fine di una compilazione non mostrano più «started at» e «duration»."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :tools 'build ".el") nil t t))
  (with-temp-buffer
    (require 'comint)
    (comint-mode)
    (compilation-shell-minor-mode 1)
    (should (equal mode-name "Esecuzione"))
    (should (equal (car (funcall compilation-exit-message-function 'exit 0 "finished\n"))
                   "completata\n"))
    (compilation-insert-annotation "-*- mode: " "compilation" "; default-directory: "
                                   "\"/tmp/p/\"" " -*-\n")
    (should (equal (get-text-property (point-min) 'display) "Cartella · "))
    (should (string-search "default-directory: " (buffer-string)))
    (compilation-insert-annotation "Esecuzione started at Mon Nov 17 12:00:00\n\n" "2.50 s" "\n")
    (should (string-suffix-p "2.50 s\n" (buffer-string))))
  (with-temp-buffer
    (compilation-mode)
    (let ((inhibit-read-only t))
      (compilation-insert-annotation "Compilazione started at Mon Nov 17 12:00:00\n\n" "make\n")
      (compilation-insert-annotation " at " "Mon Nov 17 12:00:05" ", duration " "4.20 s"))
    (let ((text (buffer-string)))
      (should (string-match-p "Compilazione avviata il [a-z]\\{3\\} [0-9]+ [a-z]\\{3\\} [0-9:]\\{8\\}" text))
      (should (string-match-p " il [a-z]\\{3\\} [0-9]+ [a-z]\\{3\\} [0-9:]\\{8\\}, durata 4,20 s" text))
      (should-not (string-match-p "started at\\|duration\\| at [A-Z]" text)))))

(ert-deftest gdev-test-service-buffers-use-italian-navigation ()
  "L'aiuto descrive come tornare indietro e l'interprete si presenta in italiano."
  (let ((directory (make-temp-file "gdev-test-lingua-" t))
        (process-environment (copy-sequence process-environment)))
    (unwind-protect
        (progn
          (setenv "GDEV_STATE_DIR" (expand-file-name "stato" directory))
          (setenv "GDEV_USER_DIR" (expand-file-name "utente" directory))
          (with-temp-buffer
            (let ((status
                   (call-process
                    (expand-file-name invocation-name invocation-directory)
                    nil t nil "--batch" "-Q"
                    "-l" (gdev-config-file "early-init.el")
                    "-L" (gdev-config-file "lisp")
                    "--eval" "(progn (require 'package) (package-activate-all) (require 'gdev-modules))"
                    "-l" (gdev-config-file "lisp/gdev-core.el")
                    "-l" (gdev-module-file :term 'eshell ".el")
                    "--eval"
                    (prin1-to-string
                     '(progn
                        (require 'help-mode)
                        (cl-assert (equal help-back-label "[Indietro]"))
                        (cl-assert (equal help-forward-label "[Avanti]"))
                        (help-window-display-message
                         "Type \\<help-map>\\[help-quit] to restore previous buffer" (selected-window) t)
                        (let ((default-directory (file-name-as-directory (getenv "GDEV_STATE_DIR"))))
                          (gdev-eshell-here)
                          (cl-assert (string-prefix-p "Interprete Lisp di Emacs" (buffer-string))))
                        (kill-emacs 0))))))
              (ert-info ((buffer-string))
                (should (eql status 0))
                (should (string-search "per tornare al documento precedente" (buffer-string)))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-environment-failure-names-its-cause ()
  "Il messaggio di un ambiente non disponibile riporta l'errore di mise."
  (with-temp-buffer
    (setq-local gdev-project-environment-status 'failed)
    (let ((message (cadr (should-error (gdev-require-project-environment) :type 'user-error))))
      (should (string-match-p "non disponibile\\." message)))
    (setq-local gdev-project-environment-detail "mise ERROR config non fidata: esegui mise trust")
    (let ((message (cadr (should-error (gdev-require-project-environment) :type 'user-error))))
      (should (string-search "mise trust" message)))))

(ert-deftest gdev-test-mise-last-line-is-the-cause ()
  "L'ultima riga di stderr di mise diventa la causa, accorciata."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :tools 'build ".el") nil t t))
  (load (expand-file-name "gdev-mise" (file-name-directory (gdev-module-file :tools 'build ".el"))) nil t)
  (with-temp-buffer
    (insert "avviso\n\nmise ERROR errore vero  \n")
    (should (equal (gdev-mise--last-line (current-buffer)) "mise ERROR errore vero")))
  (with-temp-buffer
    (insert (make-string 400 ?x))
    (should (= (length (gdev-mise--last-line (current-buffer))) 160)))
  (with-temp-buffer
    (should-not (gdev-mise--last-line (current-buffer))))
  (should-not (gdev-mise--last-line nil)))

(ert-deftest gdev-test-format-selection-without-a-range-server-asks-first ()
  "Un formattatore che non sa formattare una selezione non riformatta tutto in silenzio."
  (let ((use-package-ensure-function #'ignore) formatted)
    (load (gdev-module-file :editor 'format ".el") nil t t)
    (with-temp-buffer
      (insert "uno due tre")
      (cl-letf (((symbol-function 'gdev-format-buffer) (lambda (&rest _) (setq formatted t))))
        ;; Con la selezione e un rifiuto non si formatta nulla.
        (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) nil)))
          (should-error (gdev-format-dwim 1 4 nil) :type 'user-error))
        (should-not formatted)
        ;; Con il consenso, o senza selezione, si formatta come prima.
        (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) t)))
          (gdev-format-dwim 1 4 nil))
        (should formatted)
        (setq formatted nil)
        (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) (ert-fail "Nessuna domanda"))))
          (gdev-format-dwim nil nil nil))
        (should formatted)))))

(ert-deftest gdev-test-cc-source-header-does-not-wait-for-clangd ()
  "Il passaggio sorgente/intestazione ha un tempo massimo breve e scarta la risposta vuota."
  (let ((use-package-ensure-function #'ignore) call fallback)
    (load (gdev-module-file :lang 'cc ".el") nil t t)
    (with-temp-buffer
      (setq buffer-file-name (expand-file-name "prova.cpp" temporary-file-directory))
      (setq-local eglot--managed-mode t)
      (cl-letf (((symbol-function 'jsonrpc-request) (lambda (&rest arguments) (setq call arguments) ""))
                ((symbol-function 'eglot-current-server) (lambda () 'server))
                ((symbol-function 'eglot-path-to-uri) (lambda (_) "file:///prova.cpp"))
                ((symbol-function 'ff-find-other-file) (lambda (&rest _) (setq fallback t)))
                ((symbol-function 'find-file) (lambda (&rest _) (ert-fail "Nessun file da aprire"))))
        (gdev-cc-switch-source-header))
      (set-buffer-modified-p nil)
      (setq buffer-file-name nil))
    (should (= (plist-get (nthcdr 3 call) :timeout) 2))
    (should fallback)))

(ert-deftest gdev-test-web-serve-refuses-a-busy-port ()
  "Con la porta già occupata il servizio non parte e il navigatore non si apre."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :lang 'web ".el") nil t t))
  (let* ((listener (gdev-test-ipc-listen 'ipv4 :name "gdev-prova-porta" :host "127.0.0.1" :service t))
         (port (process-contact listener :service))
         (gdev-web-server-port port))
    (unwind-protect
        (progn
          (should (gdev-web--port-in-use-p port))
          (cl-letf (((symbol-function 'gdev-compile) (lambda (&rest _) (ert-fail "Il servizio non deve partire")))
                    ((symbol-function 'browse-url) (lambda (&rest _) (ert-fail "Il navigatore non deve aprirsi"))))
            (should-error (gdev-web-serve "/tmp/") :type 'user-error)))
      (delete-process listener))
    (should-not (gdev-web--port-in-use-p port))))

(ert-deftest gdev-test-coverage-refuses-a-huge-report ()
  "Un rapporto LCOV enorme si rifiuta con un messaggio, senza leggerlo."
  (require 'gdev-test-coverage)
  (let ((file (make-temp-file "gdev-lcov-" nil ".info" "SF:a.c\nDA:1,1\nend_of_record\n")))
    (unwind-protect
        (progn
          ;; Un rapporto piccolo si legge.
          (should (gdev-test-coverage--read file "/tmp/"))
          ;; Il limite si abbassa: stubbare `file-attribute-size' non vale per il
          ;; codice compilato, che la espande in linea.
          (let ((gdev-test-coverage--report-limit 10))
            (should-error (gdev-test-coverage--read file "/tmp/") :type 'user-error)))
      (delete-file file))))

(ert-deftest gdev-test-profiles-get-their-own-server-name ()
  "Un profilo ha un server proprio, così emacsclient non raggiunge un'altra istanza."
  (should (equal (gdev-profile-server-name nil) "server"))
  (should (equal (gdev-profile-server-name "") "server"))
  (should (equal (gdev-profile-server-name "prova") "gdev-prova")))

(ert-deftest gdev-test-xcrun-lookups-are-remembered ()
  "Lo stesso strumento di Xcode non lancia xcrun a ogni richiesta."
  (let ((gdev-macos-p t)
        (gdev--xcrun-cache (make-hash-table :test #'equal))
        (calls 0))
    (cl-letf (((symbol-function 'process-lines-ignore-status)
               (lambda (&rest _) (cl-incf calls) (list "/bin/sh")))
              ((symbol-function 'file-executable-p) (lambda (file) (equal file "/bin/sh"))))
      (should (equal (gdev-xcrun-find "sh") "/bin/sh"))
      (should (equal (gdev-xcrun-find "sh") "/bin/sh"))
      (should (= calls 1))
      ;; Uno strumento mancante non si ricorda: potrebbe essere installato dopo.
      (cl-letf (((symbol-function 'process-lines-ignore-status) (lambda (&rest _) (cl-incf calls) nil)))
        (should-not (gdev-xcrun-find "assente"))
        (should-not (gdev-xcrun-find "assente"))
        (should (= calls 3))))))

(ert-deftest gdev-test-project-tools-skip-the-project-lookup-without-trust ()
  "Senza cartelle autorizzate l'apertura di un file non cerca il progetto."
  (with-temp-buffer
    (setq buffer-file-name (expand-file-name "prova.c" temporary-file-directory))
    (let ((gdev-trusted-projects nil))
      (cl-letf (((symbol-function 'gdev-project-root)
                 (lambda (&rest _) (ert-fail "Nessuna ricerca del progetto"))))
        (gdev-use-project-tools)))
    (set-buffer-modified-p nil)
    (setq buffer-file-name nil)))

(ert-deftest gdev-test-sensitive-files-are-recognized ()
  "I file con segreti si riconoscono, gli altri no."
  (dolist (file '("/p/.env" "/p/.env.local" "/p/chiave.pem" "/home/u/.ssh/config"
                  "/home/u/.netrc" "/home/u/.aws/credentials" "/p/segreto.gpg"))
    (should (gdev-sensitive-file-p file)))
  (dolist (file '("/p/src/main.c" "/p/README.md" "/p/environment.el" nil))
    (should-not (gdev-sensitive-file-p file))))

(defvar cape-dabbrev-buffer-function)
(defvar cape-keyword-list)
(defvar corfu-auto-prefix)
(defvar treesit-auto-install-grammar)

(defun gdev-test-corfu--candidates ()
  "Chiedi le proposte attraverso lo stesso percorso della digitazione."
  (let* ((result (run-hook-wrapped 'completion-at-point-functions
                                   #'corfu--capf-wrapper corfu-auto-prefix))
         (state (plist-get (nthcdr 4 result) :corfu--state)))
    (alist-get 'corfu--candidates state)))

(ert-deftest gdev-test-corfu-italian-opening-messages ()
  "Cambia solo le etichette, mai il candidato o un messaggio esterno."
  (require 'cape-keyword)
  (require 'gdev-core)
  (with-temp-buffer
    (delay-mode-hooks (python-mode))
    (insert "retu")
    (let ((result (cape-keyword)))
      (should (member "return" (all-completions "retu" (nth 2 result))))
      (should (equal " Parola chiave"
                     (funcall (plist-get (nthcdr 3 result) :annotation-function) "return")))))
  (should (equal "Rientro impostato per bash"
                 (gdev-core--echo-italian "Indentation setup for shell type bash")))
  (should (equal "Documento analizzato" (gdev-core--echo-italian "Analyzing the buffer...done")))
  (should-not (gdev-core--echo-italian "Git: Nothing to change"))
  (should-not (gdev-core--echo-italian "build.log for help)"))
  (let* ((key (propertize "C-h" 'face 'help-key-binding))
         (result (gdev-core--echo-italian (concat "C-c- (" key " for help)"))))
    (should (equal-including-properties result (concat "C-c- (" key " per la guida)")))))

(ert-deftest gdev-test-corfu-timer-respects-selected-window-during-background-work ()
  "Il timer usa il documento visibile anche durante un processo asincrono."
  (require 'corfu-auto)
  (save-window-excursion
    (with-temp-buffer
      (let* ((source (current-buffer))
             (seen nil)
             (completion-at-point-functions
              (list (lambda () (push (current-buffer) seen) nil))))
        (set-window-buffer (selected-window) source)
        (insert "retu")
        (let ((tick (corfu-auto--tick)))
          (with-temp-buffer
            (corfu-auto--complete-deferred tick)
            (should-not (eq (current-buffer) source)))
          (should (equal seen (list source)))
          (insert "r")
          (with-temp-buffer (corfu-auto--complete-deferred tick))
          (should (equal seen (list source)))
          (let ((tick (corfu-auto--tick)))
            (with-temp-buffer
              (set-window-buffer (selected-window) (current-buffer))
              (with-current-buffer source (corfu-auto--complete-deferred tick))))
          (should (equal seen (list source))))))))

(ert-deftest gdev-test-corfu-completes-new-code-and-preserves-case ()
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'cape)
  (should corfu-auto)
  (should (= corfu-auto-prefix 2))
  (dolist (mode '(python-mode js-mode c++-mode cperl-mode))
    (with-temp-buffer
      (delay-mode-hooks (funcall mode))
      (corfu-mode 1)
      (should (memq 'corfu-auto--post-command post-command-hook))
      (let ((cape-dabbrev-buffer-function #'current-buffer)
            (completion-styles '(basic)))
        (insert "r")
        (should-not (gdev-test-corfu--candidates))
        (insert "etu")
        (should (member "return" (gdev-test-corfu--candidates)))
        (insert "rn returnCode\nretu")
        (let ((candidates (gdev-test-corfu--candidates)))
          (should (= 1 (cl-count "return" candidates :test #'equal)))
          (should (member "returnCode" candidates))))))
  (with-temp-buffer
    (delay-mode-hooks (python-mode))
    (corfu-mode 1)
    (insert "Return = 1\nretu")
    (let* ((cape-dabbrev-buffer-function #'current-buffer)
           (completion-styles '(basic))
           (completion-ignore-case t)
           (candidates (gdev-test-corfu--candidates)))
      (should (member "return" candidates))
      (should (member "Return" candidates))))
  (with-temp-buffer
    (python-mode)
    (let ((cape-dabbrev-buffer-function #'current-buffer))
      (insert "\"retu")
      (should (nth 3 (syntax-ppss)))
      (should-not (member "return" (gdev-test-corfu--candidates))))))

(ert-deftest gdev-test-corfu-fills-language-gaps-locally ()
  "Completa un file nuovo anche senza server, conservando le preferenze di Cape."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'cape-keyword)
  (require 'zig-mode)
  (require 'terraform-mode)
  (require 'typescript-ts-mode)
  (require 'go-ts-mode)
  (let ((treesit-auto-install-grammar 'never)
        (cape-dabbrev-buffer-function #'current-buffer)
        (completion-styles '(basic))
        (before (copy-tree cape-keyword-list)))
    (pcase-dolist (`(,mode ,prefix ,word)
                   '((typescript-ts-mode "retu" "return")
                     (tsx-ts-mode "inte" "interface")
                     (go-mod-ts-mode "req" "require")
                     (zig-mode "comp" "comptime")
                     (zig-mode "retu" "return")
                     (hcl-mode "tru" "true")
                     (terraform-mode "res" "resource")
                     (terraform-mode "prov" "provider")
                     (terraform-mode "fal" "false")))
      (ert-info ((format "%s, prefisso %s" mode prefix))
        (with-temp-buffer
          (delay-mode-hooks (funcall mode))
          (corfu-mode 1)
          (insert prefix)
          (should (member word (gdev-test-corfu--candidates)))
          (let* ((own (concat prefix "Privato"))
                 (cape-keyword-list (cons (list mode own) cape-keyword-list)))
            (should (equal (gdev-test-corfu--candidates) (list own))))
          (let ((cape-keyword-list (cons (list mode) cape-keyword-list)))
            (should-not (gdev-test-corfu--candidates))))))
    (should (equal before cape-keyword-list))))

(ert-deftest gdev-test-corfu-objc-keeps-private-keywords ()
  "Objective-C eredita il vocabolario predefinito, rispettando le scelte private."
  (require 'cape-keyword)
  (with-temp-buffer
    (delay-mode-hooks (objc-mode))
    (insert "retu")
    (let ((standard (nth 2 (cape-keyword))))
      (should (member "return" standard))
      (should (member "@interface" standard)))
    (let ((cape-keyword-list '((objc-mode "@interface" "retuPrivato") (c-mode "return"))))
      (should (equal (nth 2 (cape-keyword)) '("@interface" "retuPrivato"))))))

(ert-deftest gdev-test-corfu-modern-keywords-respect-cape-overrides ()
  "Anche gli alias Tree-sitter completano il codice senza sostituire le scelte private."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'cape-keyword)
  (require 'swift-mode)
  (require 'csharp-mode)
  (let ((treesit-auto-install-grammar 'never)
        (cape-dabbrev-buffer-function #'current-buffer)
        (completion-styles '(basic))
        (before (copy-tree cape-keyword-list)))
    (pcase-dolist (`(,mode ,prefix ,word)
                   (append '((swift-mode "asyn" "async")
                             (csharp-mode "awai" "await")
                             (java-mode "reco" "record")
                             (objc-mode "@prop" "@property"))
                           (when (treesit-ready-p 'c-sharp t)
                             '((csharp-ts-mode "awai" "await")))
                           (when (treesit-ready-p 'java t)
                             '((java-ts-mode "reco" "record")))))
      (ert-info ((format "%s, prefisso %s" mode prefix))
        (with-temp-buffer
          (delay-mode-hooks (funcall mode))
          (corfu-mode 1)
          (insert prefix)
          (should (= 1 (cl-count word (gdev-test-corfu--candidates) :test #'equal)))
          (let* ((own (concat prefix "Privato"))
                 (cape-keyword-list (cons (list mode own) cape-keyword-list)))
            (should (equal (gdev-test-corfu--candidates) (list own))))
          (let ((cape-keyword-list (cons (list mode) cape-keyword-list)))
            (should-not (gdev-test-corfu--candidates))))))
    (should (equal before cape-keyword-list))))

(ert-deftest gdev-test-corfu-sql-keeps-case-as-the-prefix-changes ()
  "Una tabella già aperta segue le maiuscole e minuscole digitate."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'orderless)
  (dolist (styles '((basic) (orderless basic)))
    (with-temp-buffer
      (delay-mode-hooks (sql-mode))
      (corfu-mode 1)
      (let ((completion-styles styles)
            (cape-dabbrev-buffer-function #'current-buffer))
        (insert "Se")
        (let ((table (nth 2 (gdev-corfu-local-completion))))
          (pcase-dolist (`(,letter ,expected) '(("l" "Select") ("L" "SeLECT")))
            (insert letter)
            (should (member expected (all-completions (buffer-string) table)))
            (should (member expected (gdev-test-corfu--candidates)))
            (delete-char -1)))))))

(ert-deftest gdev-test-corfu-uses-embedded-language-in-web-documents ()
  "Dentro HTML e Vue vengono proposte le parole della lingua sotto il cursore."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'web-mode)
  (let ((cape-dabbrev-buffer-function #'current-buffer)
        (completion-styles '(basic)))
    (dolist (file '("indice.html" "componente.vue"))
      (pcase-dolist (`(,before ,prefix ,after ,word)
                     '(("<script>" "funct" "</script>" "function")
                       ("<script lang=\"ts\">" "inte" "</script>" "interface")
                       ("<style>.voce { " "displ" " }</style>" "display")
                       ("<style>.voce { " "background-co" " }</style>" "background-color")
                       ("<script>// " "funct" "\n</script>" nil)
                       ("<script>\"" "funct" "\"</script>" nil)
                       ("<main>" "funct" "</main>" nil)))
        (ert-info ((format "%s, %s%s" file before prefix))
          (with-temp-buffer
            (setq buffer-file-name (expand-file-name file temporary-file-directory))
            (insert before prefix after)
            (delay-mode-hooks (web-mode))
            (corfu-mode 1)
            (web-mode-buffer-scan)
            (goto-char (- (point-max) (length after)))
            (if word
                (should (member word (gdev-test-corfu--candidates)))
              (should-not (member "function" (gdev-test-corfu--candidates))))))))))

(ert-deftest gdev-test-corfu-completes-local-project-and-data-files ()
  "Le parole dei file nuovi sono disponibili anche senza un server."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'cape-keyword)
  (require 'web-mode)
  (let ((treesit-auto-install-grammar 'never)
        (cape-dabbrev-buffer-function #'current-buffer)
        (completion-styles '(basic)))
    (pcase-dolist (`(,mode ,prefix ,word)
                   '((objc-mode "retu" "return")
                     (cmake-ts-mode "add_exe" "add_executable")
                     (lisp-mode "(defu" "defun")
                     (sh-mode "retu" "return")
                     (makefile-gmake-mode "ifne" "ifneq")
                     (sql-mode "SEL" "SELECT")
                     (sql-mode "sel" "select")
                     (web-mode "<arti" "article")
                     (nxml-mode "<!DOC" "DOCTYPE")
                     (toml-ts-mode "key = tru" "true")
                     (yaml-ts-mode "key: tru" "true")
                     (js-json-mode "{\"key\": fal" "false")))
      (ert-info ((format "%s, prefisso %s" mode prefix))
        (with-temp-buffer
          (delay-mode-hooks (funcall mode))
          (corfu-mode 1)
          (insert prefix)
          (should (member word (gdev-test-corfu--candidates))))))))

(ert-deftest gdev-test-corfu-yields-to-server-and-falls-back-on-empty-results ()
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'eglot)
  (require 'cape)
  (with-temp-buffer
    (delay-mode-hooks (python-mode))
    (insert "retu")
    (let* ((cape-dabbrev-buffer-function #'current-buffer)
           (completion-styles '(basic))
           (server (lambda () (list (point-min) (point-max) '("returnType"))))
           (completion-at-point-functions (list server t)))
      (should (advice-member-p #'cape-wrap-nonexclusive 'eglot-completion-at-point))
      (should (equal (gdev-test-corfu--candidates) '("returnType")))
      (setq completion-at-point-functions
            (list (lambda () (cape-wrap-nonexclusive
                              (lambda () (list (point-min) (point-max) '("absent"))))) t))
      (should (member "return" (gdev-test-corfu--candidates))))))

(ert-deftest gdev-test-corfu-falls-back-after-eglot-request-error ()
  "Un errore JSON-RPC differito non deve escludere le fonti locali."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (require 'corfu-auto)
  (require 'eglot)
  (require 'cape)
  (with-temp-buffer
    (delay-mode-hooks (python-mode))
    (insert "retu")
    (let* ((cape-dabbrev-buffer-function #'current-buffer)
           (completion-at-point-functions '(eglot-completion-at-point t))
           (calls 0)
           (table (lambda (_input _pred action)
                    (when (eq action t)
                      (cl-incf calls)
                      (signal 'jsonrpc-error '("ContentModified")))))
           (server (lambda () (list (point-min) (point-max) table))))
      (unwind-protect
          (progn
            (advice-add 'eglot-completion-at-point :override server '((depth . 90)))
            (should (member "return" (gdev-test-corfu--candidates)))
            (should (= calls 1))
            (setq table '("returnType"))
            (should (equal (gdev-test-corfu--candidates) '("returnType"))))
        (advice-remove 'eglot-completion-at-point server)))))

(defvar gdev-corfu-eglot-timeout)
(defvar with-timeout-timers)

(ert-deftest gdev-test-corfu-discards-late-eglot-answer-even-if-timer-did-not-fire ()
  "Una risposta tardiva non rientra tra i candidati se il timer è in ritardo."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (let* ((gdev-corfu-eglot-timeout 0.01)
         (throw-on-input 'input)
         (calls 0)
         (server (lambda (&rest _)
                   (cl-incf calls)
                   ;; Simula una chiamata che non cede il controllo al timer.
                   (cancel-timer (car with-timeout-timers))
                   (sleep-for 0.03)
                   '("returnType")))
         (table (nth 2 (gdev-corfu--eglot-table (list 1 5 server)))))
    (should-not (funcall table "retu" nil t))
    (should-not (funcall table "retur" nil t))
    (should (= calls 1))))

(ert-deftest gdev-test-corfu-bounds-only-interruptible-eglot-queries ()
  "Il server muto cede al completamento locale e i tasti restano all'editor."
  (load (gdev-module-file :completion 'corfu ".el") nil t t)
  (let* ((gdev-corfu-eglot-timeout 0.02)
         (slow (lambda (&rest _) (sleep-for 0.08) '("returnType")))
         (make-table (lambda (fun)
                       (nth 2 (gdev-corfu--eglot-table (list 1 5 fun))))))
    (let ((throw-on-input 'input))
      (should-not (funcall (funcall make-table slow) "retu" nil t))
      (dolist (reply (list #'ignore (lambda (&rest _) (signal 'jsonrpc-error '("ContentModified")))))
        (let ((unread-command-events (list ?x)))
          (should (eq t (catch 'input
                          (funcall (funcall make-table reply) "retu" nil t)
                          'stale)))
          (should (equal unread-command-events (list ?x))))))
    (let ((throw-on-input nil))
      (should (equal (funcall (funcall make-table slow) "retu" nil t)
                     '("returnType"))))))

(ert-deftest gdev-test-completion-table-carries-its-metadata ()
  "La tabella con metadati funziona anche senza `completion-table-with-metadata' di Emacs 31."
  (let ((table (gdev-completion-table-with-metadata
                '(("alfa" . 1) ("beta" . 2)) '((display-sort-function . identity)))))
    (should (eq (completion-metadata-get (completion-metadata "" table nil) 'display-sort-function)
                'identity))
    (should (equal (all-completions "a" table) '("alfa")))
    (should (equal (try-completion "be" table) "beta"))))

(ert-deftest gdev-test-cmake-build-directory-from-dir-locals-stays-in-the-project ()
  "Un .dir-locals.el non può puntare CMake fuori dal progetto."
  (let ((use-package-ensure-function #'ignore))
    (load (gdev-module-file :tools 'build ".el") nil t t))
  (dolist (value '("build" "out/debug" "build-release"))
    (should (gdev-cmake--safe-build-directory-p value)))
  (dolist (value '("" "/tmp/fuori" "~/fuori" "../fuori" "build/../../fuori" nil 3))
    (should-not (gdev-cmake--safe-build-directory-p value))))

(ert-deftest gdev-test-private-directories-are-tightened ()
  "La cartella creata, e una già esistente più larga, restano accessibili solo all'utente."
  (let* ((root (make-temp-file "gdev-privata-" t))
         (nuova (expand-file-name "nuova/dentro" root))
         (esistente (expand-file-name "esistente" root)))
    (unwind-protect
        (progn
          (gdev-make-private-directory nuova)
          (should (= (file-modes nuova) #o700))
          (make-directory esistente)
          (set-file-modes esistente #o755)
          (gdev-make-private-directory esistente)
          (should (= (file-modes esistente) #o700)))
      (delete-directory root t))))

(ert-deftest gdev-test-sidebar-reopens-after-undo-close-on-emacs-30 ()
  "Senza il gancio di Emacs 31 Esplora file si ricostruisce con un consiglio."
  (let ((use-package-ensure-function #'ignore) argument (called nil))
    (load (gdev-module-file :ui 'sidebar ".el") nil t t)
    (cl-letf (((symbol-function 'gdev-sidebar--reopen-tab)
               (lambda (tab) (setq called t argument tab))))
      (gdev-sidebar--after-undo-close-tab 'argomento-ignorato))
    (should called)
    (should-not argument)))

(ert-deftest gdev-test-trust-project-asks-and-saves-the-real-path ()
  "Autorizzare una cartella chiede conferma, rifiuta le remote e salva il percorso reale."
  (let* ((root (file-name-as-directory (make-temp-file "gdev-fiducia-" t)))
         (link (concat (directory-file-name root) "-collegamento"))
         saved)
    (make-symbolic-link (directory-file-name root) link)
    (unwind-protect
        (cl-letf (((symbol-function 'customize-save-variable)
                   (lambda (variable value) (setq saved (cons variable value)) (set variable value)))
                  ((symbol-function 'gdev-use-project-tools) #'ignore)
                  ((symbol-function 'message) #'ignore))
          (let ((gdev-trusted-projects nil))
            ;; Una cartella remota non si autorizza e non si chiede nulla.
            (cl-letf (((symbol-function 'yes-or-no-p) (lambda (&rest _) (ert-fail "Nessuna domanda"))))
              (should-error (gdev-trust-project "/ssh:host:/progetto/") :type 'user-error))
            ;; Con il rifiuto non si salva nulla.
            (cl-letf (((symbol-function 'yes-or-no-p) (lambda (&rest _) nil)))
              (gdev-trust-project link))
            (should-not saved)
            ;; Con il consenso si salva il percorso reale, non quello del collegamento.
            (cl-letf (((symbol-function 'yes-or-no-p) (lambda (&rest _) t)))
              (gdev-trust-project link))
            (should (eq (car saved) 'gdev-trusted-projects))
            (should (equal (cdr saved) (list (file-name-as-directory (file-truename root)))))
            (let ((gdev-trusted-projects (cdr saved)))
              (should (gdev-project-trusted-p root))
              (should-not (gdev-project-trusted-p "/ssh:host:/progetto/")))))
      (delete-file link)
      (delete-directory root t))))

(ert-deftest gdev-test-project-build-root-follows-the-build-module ()
  "Debug, profilo e copertura usano la radice di compilazione, o quella del progetto."
  (cl-letf (((symbol-function 'project-current) (lambda (&rest _) '(transient . "/progetto/"))))
    (cl-letf (((symbol-function 'gdev-build--root) nil))
      (fmakunbound 'gdev-build--root)
      (should (equal (gdev-project-build-root) "/progetto/")))
    (cl-letf (((symbol-function 'gdev-build--root) (lambda () "/progetto/nativo/")))
      (should (equal (gdev-project-build-root) "/progetto/nativo/")))))

(ert-deftest gdev-test-read-process-returns-the-chosen-pid ()
  "Il selettore di processo mostra solo i processi dell'utente e restituisce il PID scelto."
  (let (offered)
    (cl-letf (((symbol-function 'list-system-processes) (lambda () '(10 20 30)))
              ((symbol-function 'process-attributes)
               (lambda (pid)
                 (pcase pid
                   (10 `((user . ,user-login-name) (args . "emacs --daemon")))
                   (20 '((user . "altro") (args . "launchd")))
                   (30 `((user . ,user-login-name) (comm . "zsh"))))))
              ((symbol-function 'completing-read)
               (lambda (_prompt candidates &rest _)
                 (setq offered (mapcar #'car candidates))
                 (car (last offered)))))
      (should (= (gdev-read-process "Processo: ") 30))
      (should (= (length offered) 2))
      (should (string-search "emacs --daemon" (car offered)))
      (should-not (cl-some (lambda (label) (string-search "launchd" label)) offered)))))

;;; gdev-tools-test.el ends here
