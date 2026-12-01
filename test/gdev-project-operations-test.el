;;; gdev-project-operations-test.el --- Contratti del progetto operativo -*- lexical-binding: t; -*-
;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Code:
(require 'ert)
(require 'gdev-project-operations)
(require 'gdev-launch)

(ert-deftest gdev-test-project-operation-fileless-editor-uses-workspace-and-keeps-explicit-context ()
  "La cartella estranea di Appunti non deve scegliere un altro progetto."
  (gdev-make-test--project
    (let ((workspace (expand-file-name "corrente/" root))
          (previous (expand-file-name "precedente/" root)))
      (make-directory (expand-file-name "src/" workspace) t)
      (make-directory previous t)
      (with-temp-file (expand-file-name "Makefile" workspace) (insert "all:\n\t@true\n"))
      (with-temp-file (expand-file-name "Makefile" previous) (insert "all:\n\t@false\n"))
      (gdev-test--with-layout
        (gdev-workspace-set-roots (list workspace))
        (with-temp-buffer
          (setq default-directory previous)
          (should (equal workspace (gdev-default-directory)))
          (should (equal workspace (gdev-build--root)))
          (setq default-directory (expand-file-name "src/" workspace))
          (should (equal default-directory (gdev-default-directory)))
          (should (equal workspace (gdev-build--root)))
          (setq default-directory previous buffer-file-name (expand-file-name "programma.pl" previous))
          (should (equal previous (gdev-default-directory)))
          (should (equal previous (gdev-build--root)))
          (let ((project-current-directory-override workspace))
            (should (equal workspace (gdev-default-directory)))
            (should (equal workspace (gdev-build--root)))))))))

(defun gdev-project-operation-test--execute (action root)
  "Esegui il comando effettivo di ACTION in ROOT, conservandone la diagnosi."
  (let ((default-directory root) (command (gdev-build--command action root)))
    (with-temp-buffer
      (let ((code (call-process shell-file-name nil t nil shell-command-switch command)))
        (ert-info ((format "%s\n%s" command (buffer-string))) (should (equal code 0)))))))

(ert-deftest gdev-test-project-operation-model-detects-false-readiness-and-success ()
  (should (eq t (alist-get 'ok (gdev-project-operation-model-check))))
  (should (= 158 (alist-get 'cases (gdev-project-operation-model-check))))
  (dolist (function '(gdev-project-operation-decision gdev-project-operation-result))
    (cl-letf (((symbol-function function) (lambda (&rest _) (if (eq function 'gdev-project-operation-decision) 'ready 'completed))))
      (let ((result (gdev-project-operation-model-check)))
        (should (eq :false (alist-get 'ok result)))
        (should (> (length (alist-get 'counterexamples result)) 0))
        (should (stringp (json-serialize result)))))))

(ert-deftest gdev-test-project-operation-model-detects-an-unclassified-provider ()
  (let ((gdev-project-build-file-markers (cons '(new-system "new.file") gdev-project-build-file-markers)))
    (should (eq :false (alist-get 'ok (gdev-project-operation-model-check))))))

(ert-deftest gdev-test-project-operation-model-rejects-late-success-after-stop ()
  (let ((original (symbol-function 'gdev-project-operation-result)))
    (cl-letf (((symbol-function 'gdev-project-operation-result)
               (lambda (status code stopping)
                 (if (and (eq status 'exit) (= code 0)) 'completed
                   (funcall original status code stopping)))))
      (let ((report (gdev-project-operation-model-check)))
        (should (eq :false (alist-get 'ok report)))
        (should (seq-find (lambda (row) (equal "late-success-after-stop" (alist-get 'property row)))
                          (alist-get 'counterexamples report)))))))

(ert-deftest gdev-test-project-operation-declarations-are-data-and-atomic ()
  (gdev-make-test--project
   (let ((file (expand-file-name gdev-project-operations-file root)))
     (dolist (data '("(:version 1 :profiles ((\"Uno\" :build (\"echo\" \"ok\"))))"
                     "; commento\n(:version 1 :default \"Uno\" :profiles ((\"Uno\" :build (\"echo\")))) ; fine\n"))
       (with-temp-file file (insert data))
       (should (equal "Uno" (plist-get (gdev-project-operations-read root #'gdev-launch--options) :default))))
     (dolist (data '("(:version 1 :version 1 :profiles ((\"Uno\" :build (\"echo\"))))"
                     "(:version 1 :default \"Assente\" :profiles ((\"Uno\" :build (\"echo\"))))"
                     "(:version 1 :profiles ((\"Uno\" :build (\"echo\")) (\"Uno\" :test (\"echo\"))))"
                     "(:version 1 :profiles ((\"Uno\" :build (\"echo\")))) (error \"non eseguire\")"
                     "(:version 1 :profiles ((\"Uno\" :unknown (\"echo\"))))"
                     "(:version 1 :profiles ("))
       (with-temp-file file (insert data))
       (should-error (gdev-project-operations-read root #'gdev-launch--options) :type 'user-error)))))

(ert-deftest gdev-test-project-operation-declarations-refresh-and-respect-personal-choices ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (let ((gdev-launch--project-profiles (make-hash-table :test #'equal))
         (gdev-launch--native-profiles (make-hash-table :test #'equal))
         (gdev-launch-profiles nil) (gdev-launch--standalone-selections nil)
         (gdev-layout-mode nil) captured)
     (with-temp-file gdev-project-operations-file
       (prin1 '(:version 1 :profiles (("Condiviso" :build ("echo" "prima")))) (current-buffer)))
     (cl-letf (((symbol-function 'gdev-launch--start) (lambda (argv &rest _) (setq captured argv))))
       (should (gdev-launch-dispatch 'build))
       (should (equal captured '("echo" "prima")))
       (with-temp-file gdev-project-operations-file
         (prin1 '(:version 1 :profiles (("Condiviso" :build ("echo" "dopo")))) (current-buffer)))
       (should (gdev-launch-dispatch 'build))
       (should (equal captured '("echo" "dopo")))
       (let ((gdev-launch-profiles `((,root ("Personale" :build ("echo" "privato")))))
             (gdev-launch--standalone-selections `((,root . "Personale"))))
         (should (gdev-launch-dispatch 'build))
         (should (equal captured '("echo" "privato")))))
     (with-temp-file gdev-project-operations-file (insert "(:version 99)"))
     (should-error (gdev-launch-dispatch 'build) :type 'user-error)
     (should-not (gethash root gdev-launch--project-profiles)))))

(ert-deftest gdev-test-project-operation-activates-languages-without-a-document ()
  (gdev-make-test--load)
  (gdev-auto-test--state
   (setq gdev-modules '((:tools build)))
   (dolist (entry (append gdev-project-language-markers '((python gdev-python-project-p))))
     (gdev-make-test--project
      (let ((gdev-project-language-markers (list entry)) active)
        (cl-letf (((symbol-function (cadr entry)) (lambda (_) t)))
          (when (eq (car entry) 'python)
            (with-temp-file "pyproject.toml" (insert "[project]\nname='fixture'\n")))
          (gdev-auto-modules-call-for-project
           root (lambda () (setq active (gdev-module-status :lang (car entry)))))
          (should (eq active 'active))
          (should-not (gdev-module-status :lang (car entry)))))))))

(ert-deftest gdev-test-project-operation-deleted-manifest-cannot-run-a-stale-profile ()
  (gdev-make-test--project
   (let* ((nested (expand-file-name "nested/" root))
          (default-directory nested)
          (gdev-launch-profiles nil) (gdev-launch--standalone-selections nil) (gdev-layout-mode nil)
          (gdev-launch--project-profiles (make-hash-table :test #'equal))
          (gdev-launch--native-profiles (make-hash-table :test #'equal)) ran)
     (make-directory nested t)
     (with-temp-file (expand-file-name gdev-project-operations-file nested)
       (prin1 '(:version 1 :profiles (("Fixture" :build ("echo" "ok")))) (current-buffer)))
     (cl-letf (((symbol-function 'gdev-project-root) (lambda (&rest _) root))
               ((symbol-function 'gdev-launch--start) (lambda (&rest _) (setq ran t))))
       (should (gdev-launch-dispatch 'build))
       (should ran)
       (delete-file (expand-file-name gdev-project-operations-file nested))
       (setq ran nil)
       (should-not (gdev-launch-dispatch 'build))
       (should-not ran)
       (should-not (gethash nested gdev-launch--project-profiles))))))

(ert-deftest gdev-test-project-operation-perl-generates-makefile-builds-and-tests ()
  (skip-unless (and (executable-find "perl") (executable-find "make") (executable-find "prove")))
  (gdev-make-test--load)
  (gdev-make-test--project
   (make-directory "lib" t) (make-directory "t" t)
   (with-temp-file "lib/Fixture.pm" (insert "package Fixture; our $VERSION='0.01'; sub value { 42 } 1;\n"))
   (with-temp-file "Makefile.PL"
     (insert "use ExtUtils::MakeMaker; WriteMakefile(NAME=>'Fixture', VERSION_FROM=>'lib/Fixture.pm');\n"))
   (with-temp-file "t/basic.t"
     (insert "use Test::More tests=>1; use Fixture; is(Fixture::value(),42);\n"))
   (should (eq 'perl-make (gdev-build-system root)))
   (gdev-project-operation-test--execute 'build root)
   (should (file-regular-p "Makefile"))
   (should (file-regular-p "blib/lib/Fixture.pm"))
   (gdev-project-operation-test--execute 'test root)))

(ert-deftest gdev-test-project-operation-python-compiles-sources-and-reports-errors ()
  (skip-unless (executable-find "python3"))
  (gdev-make-test--load)
  (gdev-make-test--project
   (with-temp-file "requirements.txt" (insert "# Solo libreria standard\n"))
   (with-temp-file "programma.py" (insert "print(42)\n"))
   (make-directory ".venv" t)
   (with-temp-file ".venv/non_compilare.py" (insert "sintassi non valida !"))
   (let ((gdev-modules '((:tools build))) (python-shell-interpreter "python3")
         (process-environment (copy-sequence process-environment)))
     (setenv "PYTHONPYCACHEPREFIX" (expand-file-name "bytecode" root))
     (gdev-project-operation-test--execute 'build root)
     (should (directory-files-recursively "bytecode" "programma.*\\.pyc\\'"))
     (should-not (directory-files-recursively "bytecode" "non_compilare.*\\.pyc\\'"))
     (with-temp-file "programma.py" (insert "def errore(:\n"))
     (let ((command (gdev-build--command 'build root)))
       (with-temp-buffer
         (let* ((default-directory root)
                (code (call-process shell-file-name nil t nil shell-command-switch command)))
           (ert-info ((format "%s · %s\n%s" default-directory command (buffer-string))) (should-not (zerop code)))))))))

(ert-deftest gdev-test-project-operation-python-builds-distributable-packages ()
  (skip-unless (getenv "GDEV_TEST_PYTHON_BUILD"))
  (gdev-make-test--load)
  (gdev-make-test--project
   (with-temp-file "pyproject.toml"
     (insert "[build-system]\nrequires=['setuptools','wheel']\nbuild-backend='setuptools.build_meta'\n"
             "[project]\nname='gdev-operation-fixture'\nversion='0.0.1'\n"))
   (with-temp-file "fixture.py" (insert "VALUE = 42\n"))
   (let ((python-shell-interpreter (getenv "GDEV_TEST_PYTHON_BUILD")))
     (gdev-project-operation-test--execute 'build root))
   (should (directory-files "dist" nil "\\.whl\\'"))
   (should (directory-files "dist" nil "\\.tar\\.gz\\'"))))

(ert-deftest gdev-test-project-operation-python-aliases-use-venv-and-preserve-explicit-interpreters ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (load (gdev-module-file :lang 'python ".el") nil t t)
   (make-directory ".venv/bin" t)
   (with-temp-file ".venv/pyvenv.cfg" (insert "# Ambiente della fixture\n"))
   (with-temp-file ".venv/bin/python") (set-file-modes ".venv/bin/python" #o700)
   (with-temp-file "interprete-personale") (set-file-modes "interprete-personale" #o700)
   (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root)))))
     (dolist (name '("python" "python3"))
       (with-temp-buffer
         (let ((python-shell-interpreter name))
           (should (equal (gdev-python--interpreter root) (expand-file-name ".venv/bin/python" root))))))
     (let ((python-shell-interpreter (expand-file-name "interprete-personale" root)))
       (load (gdev-module-file :lang 'python ".el") nil t t)
       (should (equal python-shell-interpreter (expand-file-name "interprete-personale" root)))
       (should (equal (gdev-python--interpreter root) python-shell-interpreter))))))

(ert-deftest gdev-test-project-operation-make-tasks-merge-with-personal-overrides ()
  (skip-unless (executable-find "make"))
  (gdev-make-test--load)
  (gdev-make-test--project
   (with-temp-file "Makefile" (insert "all test:\n\t@echo ok\n"))
   (let* ((gdev-project-tasks `((,root ("test" . "echo personale") ("privato" . "echo privato"))))
          (tasks (gdev-build-project-tasks root)))
     (should (equal "echo personale" (cdr (assoc "test" tasks))))
     (should (assoc "all" tasks)) (should (assoc "privato" tasks)))))

(ert-deftest gdev-test-project-operation-control-is-passive-and-actions-retain-root ()
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-make-test--project
   (with-temp-file "Makefile" (insert "all:\n\t@echo ok\n"))
   (cl-letf (((symbol-function 'make-process) (lambda (&rest _) (error "Processo nel controllo")))
             ((symbol-function 'call-process) (lambda (&rest _) (error "Processo nel controllo")))
             ((symbol-function 'process-file) (lambda (&rest _) (error "Processo nel controllo"))))
     (let ((observation (gdev-project-control-observe root)))
       (should (eq 'make (plist-get observation :system)))
       (with-temp-buffer
         (gdev-project-control-mode)
         (gdev-project-control-render observation root nil)
         (should-not truncate-lines)
         (should (text-property-not-all (point-min) (point-max) 'button nil))
         (goto-char (button-start (next-button (point-min))))
         (gdev-project-control-render observation root nil)
         (should (equal "Compila" (button-label (button-at (point))))))))
   (let (seen)
     (gdev-project-control--call (lambda () (setq seen (gdev-build--root))) root nil)
     (should (equal seen root)))))

(ert-deftest gdev-test-project-operation-environment-refresh-updates-open-documents ()
  (gdev-make-test--project
   (with-temp-file "Makefile" (insert "all:\n"))
   (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
         (gdev-project-environment-refresh-functions nil)
         (buffer (generate-new-buffer " *gdev-ambiente-progetto*")) (calls 0))
     (unwind-protect
         (with-current-buffer buffer
           (setq default-directory root buffer-file-name (expand-file-name "README.md" root))
           (let ((gdev-project-environment-functions
                  (list (lambda (_root)
                          (cl-incf calls)
                          (setq-local process-environment (copy-sequence process-environment))
                          (setenv "GDEV_PROJECT_TEST" "aggiornato")
                          (setq-local gdev-project-environment-status 'ready)))))
             (gdev-use-project-tools root)
             (setq-local gdev-project-environment-status 'failed)
             (gdev-refresh-project-environment root)
             (should (eq gdev-project-environment-status 'ready))
             (should (equal "aggiornato" (getenv "GDEV_PROJECT_TEST")))
             (should (>= calls 2))))
       (kill-buffer buffer)))))

(ert-deftest gdev-test-project-operation-mise-removes-stale-values-without-duplicates ()
  (require 'gdev-mise (gdev-config-file "modules/tools/build/gdev-mise"))
  (with-temp-buffer
    (setq-local process-environment (copy-sequence process-environment))
    (setenv "GDEV_PROJECT_TEST" "originale")
    (gdev-mise--install-env '((GDEV_PROJECT_TEST . "prima")))
    (gdev-mise--install-env '((GDEV_PROJECT_TEST . "dopo")))
    (should (equal "dopo" (getenv "GDEV_PROJECT_TEST")))
    (should (= 1 (length (seq-filter (lambda (entry) (string-prefix-p "GDEV_PROJECT_TEST=" entry)) process-environment))))
    (gdev-mise--install-env nil)
    (should (equal "originale" (getenv "GDEV_PROJECT_TEST")))))

(ert-deftest gdev-test-project-operation-env-clears-explicitly-removed-values ()
  (require 'gdev-env)
  (let ((process-environment (copy-sequence process-environment)) (exec-path (copy-sequence exec-path))
        (gdev-env-variables '("GDEV_PROJECT_TEST")))
    (setenv "GDEV_PROJECT_TEST" "precedente")
    (gdev-env--apply '(("GDEV_PROJECT_TEST" . nil)))
    (should-not (getenv "GDEV_PROJECT_TEST"))))

(defun gdev-project-operation-test--wait (buffer)
  "Attendi il processo di BUFFER e la pubblicazione del suo esito."
  (let ((process (get-buffer-process buffer))
        (deadline (+ (float-time) 30)) done)
    (should process)
    (gdev-compilation-on-finish buffer (lambda (_) (setq done t)))
    (while (and (not done) (< (float-time) deadline))
      (accept-process-output process 0.03))
    (should done)
    (process-exit-status process)))

(ert-deftest gdev-test-project-operation-perl-syntax-failure-is-a-build-failure ()
  (skip-unless (executable-find "perl"))
  (gdev-make-test--load)
  (gdev-make-test--project
   (make-directory "lib")
   (make-directory "t")
   (let ((module "lib/Modulo con spazi.pm")
         (windows (current-window-configuration)) output)
     (unwind-protect
         (let ((gdev-layout-mode nil)
               (compilation-start-hook
                (cons (lambda (process) (setq output (process-buffer process)))
                      compilation-start-hook)))
           (should (eq 'perl-prove (gdev-build-system root)))
           (with-temp-file module (insert "package Fixture; sub valore { = ??? } 1;\n"))
           (gdev-build)
           (should-not (zerop (gdev-project-operation-test--wait output)))
           (with-current-buffer output
             (should (string-match-p "syntax error.*Modulo con spazi\\.pm" (buffer-string))))
           (with-temp-file module (insert "package Fixture; sub valore { 42 } 1;\n"))
           (gdev-build)
           (should (zerop (gdev-project-operation-test--wait output))))
       (when (buffer-live-p output) (kill-buffer output))
       (set-window-configuration windows)))))

(ert-deftest gdev-test-project-operation-perl-uses-one-root-from-a-nested-document ()
  (skip-unless (and (executable-find "perl") (executable-find "prove")))
  (gdev-make-test--load)
  (load (gdev-module-file :lang 'perl ".el") nil t t)
  (gdev-make-test--project
   (dolist (directory '("bin" "lib" "t")) (make-directory directory))
   (with-temp-file "lib/Fixture.pm" (insert "package Fixture; sub valore { 42 } 1;\n"))
   (with-temp-file "bin/prova.pl" (insert "use Fixture; print \"Valore \", Fixture::valore(), \"\\n\";\n"))
   (with-temp-file "t/prova.t" (insert "use Test::More tests => 1; use Fixture; is(Fixture::valore(), 42);\n"))
   (let ((gdev-layout-mode nil)
         (gdev-launch-profiles nil)
         (gdev-launch--native-profiles (make-hash-table :test #'equal))
         (gdev-launch--project-profiles (make-hash-table :test #'equal))
         (gdev-launch--standalone-selections nil)
         (gdev--last-program (make-hash-table :test #'equal))
         (windows (current-window-configuration)) outputs repl)
     (unwind-protect
         (let ((compilation-start-hook
                (cons (lambda (process) (push (process-buffer process) outputs))
                      compilation-start-hook)))
           (with-temp-buffer
             (setq buffer-file-name (expand-file-name "bin/prova.pl" root)
                   default-directory (file-name-directory buffer-file-name))
             (cperl-mode)
             (should (equal root (gdev-build--root)))
             (cl-letf (((symbol-function 'read-string) (lambda (&rest _) "")))
               (gdev-run-dwim))
             (should (zerop (gdev-project-operation-test--wait (car outputs))))
             (with-current-buffer (car outputs)
               (should (string-match-p "Valore 42" (buffer-string))))
             (gdev-test-dwim)
             (should (zerop (gdev-project-operation-test--wait (car outputs))))
             (with-current-buffer (car outputs)
               (should (string-match-p "t/prova\\.t.*ok" (buffer-string))))
             (setq-local process-environment (copy-sequence process-environment))
             (setenv "PERLDB_OPTS" "ReadLine=0 NonStop=0")
             (setenv "GDEV_PERL_REPL_TEST" "ambiente del sorgente")
             (cl-letf (((symbol-function 'gdev-find-executable) #'ignore))
               (setq repl (funcall (gdev-handler :repl)))
               (should (eq repl (gdev-perl-repl))))
             (should (equal root (buffer-local-value 'default-directory repl)))
             (let ((process (get-buffer-process repl))
                   (result "42 ambiente del sorgente")
                   (deadline (+ (float-time) 5)))
               (should (process-live-p process))
               (process-send-string process
                                    "p do { require Fixture; join q{ }, Fixture::valore(), $ENV{GDEV_PERL_REPL_TEST} }\n")
               (with-current-buffer repl
                 (while (and (process-live-p process)
                             (< (float-time) deadline)
                             (not (string-search result (buffer-string))))
                   (accept-process-output process 0.03))
                 (should (string-search result (buffer-string)))))))
       (when (buffer-live-p repl)
         (when-let* ((process (get-buffer-process repl))) (delete-process process))
         (kill-buffer repl))
       (dolist (output outputs)
         (when (buffer-live-p output) (kill-buffer output)))
       (set-window-configuration windows)))))

(ert-deftest gdev-test-project-operation-perl-root-without-build-module ()
  (gdev-make-test--project
   (make-directory "bin")
   (with-temp-file "Build.PL" (insert "# manifesto di prova\n"))
   (with-temp-buffer
     (setq default-directory (expand-file-name "bin/" root))
     (cl-letf (((symbol-function 'gdev-build--root) nil))
       (should (equal root (gdev-project-build-root)))
       (let ((project-current-directory-override default-directory))
         (should (equal default-directory (gdev-project-build-root))))
       (let* ((remote-root "/ssh:prova.invalid:/progetto/")
              (default-directory (concat remote-root "bin/")))
         (cl-letf (((symbol-function 'gdev-project-root)
                    (lambda (directory)
                      (should (equal directory default-directory))
                      remote-root))
                   ((symbol-function 'gdev-project-operation-context-root)
                    (lambda (&rest _) (ert-fail "Scansione operativa su TRAMP"))))
           (should (equal remote-root (gdev-project-build-root)))))))))

(ert-deftest gdev-test-project-operation-task-keeps-the-explicit-project ()
  (skip-unless (executable-find "make"))
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-make-test--project
   (let ((other (expand-file-name "altro/" root)) output
         (windows (current-window-configuration)))
     (make-directory other t)
     (dolist (directory (list root other))
       (with-temp-file (expand-file-name "Makefile" directory)
         (insert "azione:\n\t@pwd > eseguita\n")))
     (unwind-protect
         (cl-letf (((symbol-function 'gdev-workspace-directory) (lambda (&rest _) other))
                   ((symbol-function 'completing-read) (lambda (&rest _) "azione")))
           (gdev-project-control--call (lambda () (setq output (gdev-run-project-task))) root nil)
           (should (zerop (gdev-project-operation-test--wait output)))
           (should (file-regular-p (expand-file-name "eseguita" root)))
           (should-not (file-exists-p (expand-file-name "eseguita" other))))
       (when (buffer-live-p output) (kill-buffer output))
       (set-window-configuration windows)))))

(ert-deftest gdev-test-project-operation-task-waits-before-reading-the-catalog ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (let ((project-current-directory-override root)
         (gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
         (gdev-project-environment-functions
          (list (lambda (_) (setq-local gdev-project-environment-status 'pending)))))
     (cl-letf (((symbol-function 'gdev-build-project-tasks)
                (lambda (_) (ert-fail "Catalogo interrogato prima dell'ambiente"))))
       (should-error (gdev-run-project-task) :type 'user-error)))))

(ert-deftest gdev-test-project-operation-python-prepares-tools-in-one-step ()
  (skip-unless (executable-find "python3"))
  (gdev-make-test--load)
  (load (gdev-module-file :lang 'python ".el") nil t t)
  (gdev-make-test--project
   (with-temp-file "requirements.txt" (insert "# libreria standard\n"))
   ;; Modulo di prova locale: registra l'installazione senza accedere alla rete.
   (with-temp-file "pip.py"
     (insert "import pathlib, sys\n"
             "pathlib.Path('strumenti-preparati').write_text(sys.prefix)\n"))
   (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
         (python-shell-interpreter (executable-find "python3"))
         (process-environment (copy-sequence process-environment))
         (windows (current-window-configuration)) output)
     (setenv "PYTHONPYCACHEPREFIX" (expand-file-name "bytecode" root))
     (unwind-protect
         (progn
           (setq output (gdev-python-install-tools))
           (should (zerop (gdev-project-operation-test--wait output)))
           (should (file-readable-p ".venv/pyvenv.cfg"))
           (should (file-equal-p (string-trim (gdev-read-file-contents "strumenti-preparati"))
                                 (expand-file-name ".venv" root)))
           ;; Il secondo passaggio usa l'ambiente esistente, senza ricrearlo.
           (let ((python-shell-interpreter (expand-file-name "base-non-disponibile" root)))
             (setq output (gdev-python-install-tools))
             (should (zerop (gdev-project-operation-test--wait output)))))
       (when (buffer-live-p output) (kill-buffer output))
       (set-window-configuration windows)))))

(ert-deftest gdev-test-project-operation-configure-refreshes-native-and-declared-projects ()
  (gdev-make-test--load)
  (dolist (declared '(nil t))
    (gdev-make-test--project
     (let ((gdev-layout-mode nil)
           (gdev-launch-profiles nil)
           (gdev-launch--project-profiles (make-hash-table :test #'equal))
           (gdev-launch--native-profiles (make-hash-table :test #'equal))
           (gdev-launch--standalone-selections nil)
           (gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
           (gdev-project-environment-refresh-functions nil)
           (gdev-project-environment-functions
            (list (lambda (directory)
                    (setq-local process-environment (copy-sequence process-environment))
                    (setenv "GDEV_CONFIG_READY" (if (file-exists-p (expand-file-name "configurato" directory)) "sì" "no")))))
           (windows (current-window-configuration)) output)
       (if declared
           (with-temp-file gdev-project-operations-file
             (prin1 '(:version 1 :profiles (("Fixture" :configure ("sh" "-c" "touch configurato")))) (current-buffer)))
         (with-temp-file "CMakeLists.txt" (insert "# fixture\n")))
       (unwind-protect
           (with-temp-buffer
             (setq default-directory root)
             (cl-letf (((symbol-function 'gdev-build--command-scope)
                        (lambda (_action directory)
                          (cons "touch configurato" (gdev-build-scope directory nil)))))
               (let ((compilation-start-hook
                      (cons (lambda (process) (setq output (process-buffer process))) compilation-start-hook)))
                 (gdev-build-configure)))
             (should (zerop (gdev-project-operation-test--wait output)))
             (should (equal "sì" (getenv "GDEV_CONFIG_READY"))))
         (when (buffer-live-p output) (kill-buffer output))
         (set-window-configuration windows))))))

(ert-deftest gdev-test-project-operation-configure-handles-fast-processes-and-empty-starts ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (let ((gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
         (windows (current-window-configuration)) output seen)
     (should (eq :no-process (gdev-compilation-configure root (lambda () :no-process))))
     (unwind-protect
         (cl-letf (((symbol-function 'gdev-refresh-project-environment) (lambda (directory) (push directory seen))))
           (setq output
                 (gdev-compilation-configure
                  root (lambda ()
                         (let* ((buffer (gdev-compile "true" "gdev-configurazione-rapida" root))
                                (process (get-buffer-process buffer))
                                (deadline (+ (float-time) 5)))
                           (while (and (get-buffer-process buffer) (< (float-time) deadline))
                             (accept-process-output process 0.03))
                           buffer))))
           (should (equal seen (list root))))
       (when (buffer-live-p output) (kill-buffer output))
       (set-window-configuration windows)))))

(ert-deftest gdev-test-project-operation-cancellation-prevents-success-followups ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (dolist (state '(running completed stopping cancelled failed nil))
     (let ((gdev-layout-mode nil)
           (gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
           (windows (current-window-configuration)) output refreshed child)
       (unwind-protect
           (cl-letf (((symbol-function 'gdev-workbench-operation-current)
                      (lambda (_) (when state (make-gdev-workbench-operation :state state))))
                     ((symbol-function 'gdev-refresh-project-environment) (lambda (_) (setq refreshed t))))
             (let ((compilation-start-hook
                    (cons (lambda (process) (setq child process) (process-put process 'gdev-workbench-operation 'fixture)) compilation-start-hook)))
               (setq output (gdev-compilation-configure root #'gdev-compile "true" "gdev-configurazione-interruzione" root)))
             (should (zerop (gdev-project-operation-test--wait output)))
             (ert-info ((format "Stato %S, processo %S, proprietà %S, predicato %S"
                                state child (process-get child 'gdev-workbench-operation) (gdev-compilation-succeeded-p child)))
               (should (eq (and refreshed t) (and (memq state '(running completed)) t)))))
         (when (buffer-live-p output) (kill-buffer output))
         (set-window-configuration windows))))))

(ert-deftest gdev-test-project-operation-configure-keeps-failures-and-changed-contexts ()
  (gdev-make-test--load)
  (gdev-make-test--project
   (dolist (kind '(failed signal untrusted refresh-error changed-context))
     (let ((gdev-trusted-projects (unless (eq kind 'untrusted) (list (file-name-as-directory (file-truename root)))))
           (windows (current-window-configuration)) output refreshed)
       (unwind-protect
           (with-temp-buffer
             (setq default-directory root)
             (cl-letf (((symbol-function 'gdev-refresh-project-environment)
                        (lambda (_directory) (setq refreshed t) (error "Fornitore non disponibile"))))
               (setq output (gdev-compilation-configure
                             root #'gdev-compile (pcase kind ('failed "exit 23") ('signal "kill -TERM $$") (_ "true"))
                             "gdev-configurazione-esiti" root))
               (when (eq kind 'changed-context) (setq default-directory temporary-file-directory))
               (let ((code (gdev-project-operation-test--wait output)))
                 (if (memq kind '(failed signal)) (should (> code 0)) (should (zerop code))))
               (should (eq (and refreshed t) (and (memq kind '(refresh-error changed-context)) t)))
               (if (eq kind 'refresh-error)
                   (progn (should (eq 'failed gdev-project-environment-status))
                          (should (equal "Fornitore non disponibile" gdev-project-environment-detail)))
                 (should-not gdev-project-environment-status))))
         (when (buffer-live-p output) (kill-buffer output))
         (set-window-configuration windows))))))

(ert-deftest gdev-test-project-operation-python-preparation-stops-and-preserves-incomplete-environments ()
  (gdev-make-test--load)
  (load (gdev-module-file :lang 'python ".el") nil t t)
  (gdev-make-test--project
   (with-temp-file "requirements.txt" (insert "# fixture\n"))
   (with-temp-file "python-fallisce" (insert "#!/bin/sh\nexit 19\n"))
   (set-file-modes "python-fallisce" #o700)
   (with-temp-file "pip.py" (insert "raise AssertionError('Installazione dopo un errore')\n"))
   (let ((python-shell-interpreter (expand-file-name "python-fallisce" root))
         (gdev-trusted-projects (list (file-name-as-directory (file-truename root))))
         (windows (current-window-configuration)) output)
     (unwind-protect
         (progn
           (setq output (gdev-python-install-tools))
           (should (= 19 (gdev-project-operation-test--wait output)))
           (should-not (file-exists-p ".venv"))
           (make-directory ".venv")
           (with-temp-file ".venv/da-conservare" (insert "personale"))
           (should-error (gdev-python-install-tools) :type 'user-error)
           (should (equal "personale" (gdev-read-file-contents ".venv/da-conservare")))
           (delete-directory ".venv" t)
           (make-symbolic-link "destinazione-assente" ".venv")
           (should-error (gdev-python-install-tools) :type 'user-error)
           (should (file-symlink-p ".venv"))
           (should-not (file-exists-p "destinazione-assente")))
       (when (buffer-live-p output) (kill-buffer output))
       (set-window-configuration windows)))))

(provide 'gdev-project-operations-test)
;;; gdev-project-operations-test.el ends here
