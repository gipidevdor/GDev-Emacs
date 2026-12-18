;;; gdev-project-operations-test.el --- Contratti del progetto operativo -*- lexical-binding: t; -*-
;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Code:
(require 'ert)
(require 'gdev-project-operations)
(require 'gdev-launch)

(ert-deftest gdev-test-project-operation-fileless-editor-uses-workspace-and-keeps-explicit-context ()
  "La cartella estranea di Appunti non deve scegliere un altro progetto."
  (gdev-make-test--load)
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

(ert-deftest gdev-test-project-operation-respects-a-project-at-the-current-directory ()
  "Un marcatore nella cartella corrente limita anche la ricerca senza spazio."
  (gdev-make-test--load)
  (gdev-make-test--project
   (let* ((child (expand-file-name "vuoto/" root))
          (source (expand-file-name "src/" child))
          (unmarked (expand-file-name "libera/" root))
          (project-vc-extra-root-markers '(".project"))
          (gdev-launch--project-profiles (make-hash-table :test #'equal))
          (gdev-launch--native-profiles (make-hash-table :test #'equal)))
     (make-directory source t)
     (make-directory unmarked)
     (with-temp-file (expand-file-name ".project" child))
     (with-temp-file (expand-file-name gdev-project-operations-file root)
       (prin1 '(:version 1 :profiles (("Genitore" :build ("echo" "genitore")))) (current-buffer)))
     (with-temp-buffer
       (dolist (directory (list child source))
         (setq default-directory directory)
         (should (equal child (gdev-project-operation-context-root)))
         (should (equal child (gdev-build--root)))
         (should-not (gdev-launch-refresh-native-profile directory)))
       (setq default-directory unmarked)
       (should (equal root (gdev-project-operation-context-root)))
       (should (equal root (gdev-build--root)))
       (should (equal root (gdev-launch-refresh-native-profile unmarked)))))))

(ert-deftest gdev-test-project-operation-task-stays-in-an-unmarked-workspace ()
  "L'attività scelta senza sorgente parte nella cartella aperta, come Compila."
  (gdev-make-test--load)
  (gdev-make-test--project
   (let* ((workspace (expand-file-name "cartella/" root))
          (gdev-project-tasks `((,root ("Controlla" . "pwd > eseguita"))
                                (,workspace ("Controlla" . "pwd > eseguita"))))
          output)
     (make-directory workspace)
     (with-temp-file (expand-file-name "Makefile" root) (insert "all:\n\t@true\n"))
     (gdev-test--with-layout
       (gdev-workspace-set-roots (list workspace))
       (unwind-protect
           (with-temp-buffer
             (setq default-directory workspace)
             (set-window-buffer (gdev-layout-editor) (current-buffer))
             (should (equal workspace (gdev-build--root)))
             (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "Controlla")))
               (setq output (call-interactively #'gdev-run-project-task)))
             (should (zerop (gdev-project-operation-test--wait output)))
             (should (file-regular-p (expand-file-name "eseguita" workspace)))
             (should-not (file-exists-p (expand-file-name "eseguita" root)))
             (kill-buffer output)
             ;; Un file aperto fuori dallo spazio conserva invece il suo progetto.
             (setq default-directory root buffer-file-name (expand-file-name "README" root))
             (select-window (gdev-layout-editor))
             (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "Controlla")))
               (setq output (call-interactively #'gdev-run-project-task)))
             (should (zerop (gdev-project-operation-test--wait output)))
             (should (file-regular-p (expand-file-name "eseguita" root))))
         (when (buffer-live-p output) (kill-buffer output)))))))

(ert-deftest gdev-test-project-operation-fileless-task-in-subproject ()
  "Appunti nella sottocartella usa per l'attività la stessa radice di Compila."
  (gdev-make-test--load)
  (gdev-make-test--project
   (let* ((child (expand-file-name "figlio/" root))
          (project-vc-extra-root-markers '(".project"))
          (gdev-project-tasks `((,root ("Dove" . "pwd > eseguita"))
                                (,child ("Dove" . "pwd > eseguita"))))
          view output)
     (make-directory child)
     (with-temp-file (expand-file-name ".project" child))
     (with-temp-file (expand-file-name "Makefile" root) (insert "all:\n\t@true\n"))
     (gdev-test--with-layout
       (gdev-workspace-set-roots (list root))
       (unwind-protect
           (with-temp-buffer
             (setq default-directory child)
             (set-window-buffer (gdev-layout-editor) (current-buffer))
             (gdev-project-view-run)
             (setq view (current-buffer))
             (should (equal child gdev-project-view--root))
             (select-window (gdev-layout-editor))
             (should (equal child (gdev-build--root)))
             (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "Dove")))
               (setq output (call-interactively #'gdev-run-project-task)))
             (should (zerop (gdev-project-operation-test--wait output)))
             (should (file-regular-p (expand-file-name "eseguita" child)))
             (should-not (file-exists-p (expand-file-name "eseguita" root))))
         (when (buffer-live-p view) (kill-buffer view))
         (when (buffer-live-p output) (kill-buffer output)))))))

(ert-deftest gdev-test-project-operation-nested-project-debug-and-codex ()
  "La vista usa il confine osservato nel documento, anche senza un suo profilo."
  (gdev-make-test--load)
  (require 'gdev-codex)
  (gdev-make-test--project
   (let* ((child (expand-file-name "figlio/" root))
          (src (expand-file-name "src/" child))
          (project-vc-extra-root-markers '(".project"))
          (gdev-launch-profiles (list (list root '("Padre" :run ("true")))))
          (gdev-launch--project-profiles (make-hash-table :test #'equal))
          (gdev-launch--native-profiles (make-hash-table :test #'equal))
          view)
     (make-directory src t)
     (with-temp-file (expand-file-name ".project" child))
     (gdev-test--with-layout
       (gdev-workspace-set-roots (list root))
       (unwind-protect
           (with-temp-buffer
             (setq default-directory src buffer-file-name (expand-file-name "README" src))
             (set-window-buffer (gdev-layout-editor) (current-buffer))
             (should (equal (file-truename child) (gdev-codex--root)))
             (gdev-launch-refresh-native-profile)
             (should (equal child (gdev-build--root)))
             (cl-letf (((symbol-function 'project-current)
                        (lambda (&rest _) (ert-fail "Ricerca di progetto nel ridisegno")))
                       ((symbol-function 'gdev-project-build-marked-p)
                        (lambda (&rest _) (ert-fail "Scansione nel ridisegno"))))
               (should-not (gdev-launch-profile-root))
               (setq view (gdev-project-view-buffer 'run))
               (should (equal child (buffer-local-value 'gdev-project-view--root view)))
               (should-not (gdev-project-view-sync view))
               (setq default-directory root)
               (gdev-project-view-sync view)
               (should (equal root (buffer-local-value 'gdev-project-view--root view)))))
         (when (buffer-live-p view) (kill-buffer view)))))))

(ert-deftest gdev-test-project-operation-nested-project-keeps-parent-profiles-separate ()
  "Un profilo personale o già letto resta disponibile solo al progetto di origine."
  (gdev-make-test--load)
  (gdev-make-test--project
   (let ((child (expand-file-name "figlio/" root))
         (project-vc-extra-root-markers '(".project"))
         (gdev-launch-profiles nil)
         (gdev-launch--project-profiles (make-hash-table :test #'equal))
         (gdev-launch--native-profiles (make-hash-table :test #'equal)))
     (make-directory child)
     (with-temp-file (expand-file-name ".project" child))
     (with-temp-file (expand-file-name gdev-project-operations-file root)
       (prin1 '(:version 1 :profiles (("Genitore" :build ("echo" "genitore")))) (current-buffer)))
     (gdev-test--with-layout
       (gdev-workspace-set-roots (list root))
       (gdev-launch-refresh-native-profile root)
       (with-temp-buffer
         (setq default-directory child buffer-file-name (expand-file-name "README" child))
         (cl-letf (((symbol-function 'gdev-launch--start)
                    (lambda (&rest _) (ert-fail "Avvio del profilo del genitore")))
                   ((symbol-function 'completing-read)
                    (lambda (&rest _) (ert-fail "Scelta del profilo del genitore"))))
           (should (equal child (gdev-build--root)))
           (should-not (gdev-launch-dispatch 'build))
           (should (gdev-launch-profiles-for root))
           (setq gdev-launch-profiles (list (list root '("Personale" :build ("echo" "personale")))))
           (should-not (gdev-launch-dispatch 'build))
           (gdev-workspace-set-roots (list child))
           (should-not (gdev-launch-profile-root))
           (should-not (gdev-launch-dispatch 'build))))))))

(ert-deftest gdev-test-project-operation-external-document-and-control-keep-their-project ()
  "Il profilo dello spazio resta disponibile per Appunti, senza prevalere su un file o una scelta."
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-make-test--project
   (let ((workspace (expand-file-name "corrente/" root))
         (external (expand-file-name "esterno/" root))
         (gdev-launch-profiles nil)
         (gdev-launch--project-profiles (make-hash-table :test #'equal))
         (gdev-launch--native-profiles (make-hash-table :test #'equal)))
     (make-directory workspace)
     (make-directory external)
     (with-temp-file (expand-file-name gdev-project-operations-file workspace)
       (prin1 '(:version 1 :profiles (("Corrente" :build ("echo" "corrente")))) (current-buffer)))
     (with-temp-file (expand-file-name "Makefile" external) (insert "all:\n\t@true\n"))
     (gdev-test--with-layout
       (gdev-workspace-set-roots (list workspace))
       (gdev-launch-refresh-native-profile workspace)
       (with-temp-buffer
         (setq default-directory external)
         (should (equal workspace (gdev-launch-profile-root)))
         (cl-letf (((symbol-function 'gdev-launch--start)
                    (lambda (&rest _) (ert-fail "Avvio del profilo di un altro progetto"))))
           (gdev-project-control--call (lambda () (should-not (gdev-launch-dispatch 'build))) external nil)
           (setq buffer-file-name (expand-file-name "README" external))
           (should (equal external (gdev-build--root)))
           (should-not (gdev-launch-dispatch 'build))))))))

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
          ;; Il catalogo delle preferenze include anche i moduli facoltativi.
          (should (eq active (unless (eq (car entry) 'rust) 'active)))
          (should-not (gdev-module-status :lang (car entry)))))))))

(ert-deftest gdev-test-project-operation-distribution-keeps-rust-opt-in ()
  "Un file Cargo non devia Compila, il pannello o l'attivazione automatica."
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-auto-test--state
   (let ((load-path (copy-sequence load-path)))
     (load (gdev-config-file "templates/init.el") nil t t))
   (should-not (gdev-module-p :lang 'rust))
   (should-not (assq 'rust gdev-auto-modules-catalogue))
   (gdev-make-test--project
    (with-temp-file "Cargo.toml" (insert "[package]\nname='fixture'\n"))
    (should-not (gdev-project-build-marked-p root))
    (should-not (plist-get (gdev-project-control-observe root) :system))
    (gdev-auto-modules-call-for-project
     root (lambda () (should-not (gdev-module-status :lang 'rust))))
    (let ((gdev-project-languages '((rust gdev-rust-project-p . gdev-rust-command))))
      (should (gdev-project-build-marked-p root))
      (should (eq 'rust (plist-get (gdev-project-control-observe root) :system))))
    (with-temp-file "go.mod" (insert "module example.org/fixture\n"))
    (should (eq 'go (plist-get (gdev-project-control-observe root) :system)))
    (setq gdev-modules '((:tools build)))
    (gdev-auto-modules-call-for-project
     root (lambda ()
            (should (eq 'active (gdev-module-status :lang 'go)))
            (should-not (gdev-module-status :lang 'rust)))))))

(ert-deftest gdev-test-project-operation-control-follows-language-dispatch ()
  "Il pannello e F7 scelgono lo stesso strumento anche con più manifesti."
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-auto-test--state
   (gdev-make-test--project
    (with-temp-file "go.mod" (insert "module example.org/fixture\n"))
    (with-temp-file "Package.swift")
    (gdev-set-project-language 'go '(gdev-fixture-go-mode) #'gdev-go-project-p
                               (lambda (_action _root) '("go" "build" "./...")))
    (gdev-set-project-language 'swift '(gdev-fixture-swift-mode) #'gdev-swift-project-p
                               (lambda (_action _root) '("swift" "build")))
    (with-temp-buffer
      (should (eq 'swift (plist-get (gdev-project-control-observe root) :system)))
      (should (equal "swift build" (gdev-build--command 'build root)))
      (with-temp-file "Makefile" (insert "all:\n"))
      (should (eq 'make (plist-get (gdev-project-control-observe root) :system)))
      (let ((major-mode 'gdev-fixture-go-mode))
        (should (eq 'go (plist-get (gdev-project-control-observe root) :system)))
        (should (equal "go build ./..." (gdev-build--command 'build root))))))))

(ert-deftest gdev-test-project-operation-deleted-manifest-cannot-run-a-stale-profile ()
  (gdev-make-test--project
   (let* ((nested (expand-file-name "nested/" root))
          (default-directory nested)
          (project-vc-extra-root-markers '(".project"))
          (gdev-launch-profiles nil) (gdev-launch--standalone-selections nil) (gdev-layout-mode nil)
          (gdev-launch--project-profiles (make-hash-table :test #'equal))
          (gdev-launch--native-profiles (make-hash-table :test #'equal)) ran)
     (make-directory nested t)
     (with-temp-file (expand-file-name ".project" root))
     (with-temp-file (expand-file-name gdev-project-operations-file nested)
       (prin1 '(:version 1 :profiles (("Fixture" :build ("echo" "ok")))) (current-buffer)))
     (cl-letf (((symbol-function 'gdev-launch--start) (lambda (&rest _) (setq ran t))))
       (should (gdev-launch-dispatch 'build))
       (should ran)
       (delete-file (expand-file-name gdev-project-operations-file nested))
       (should (equal root (gdev-project-operation-context-root nested)))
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

(ert-deftest gdev-test-project-operation-parity-keeps-language-inside-workspace ()
  "Il linguaggio non deve imporre il manifesto della cartella superiore."
  (gdev-make-test--load)
  (gdev-auto-test--state
   (gdev-make-test--project
    (let ((child (expand-file-name "figlio/" root)))
      (make-directory (expand-file-name "src/" child) t)
      (with-temp-file "go.mod" (insert "module example.org/genitore\n"))
      (with-temp-file "pyproject.toml")
      (with-temp-file (expand-file-name "Makefile" child)
        (insert "all:\n\t@echo ok > compilato\ntest:\n\t@echo ok > testato\n"))
      (load (gdev-module-file :lang 'python ".el") nil t t)
      (gdev-set-project-language 'go '(gdev-fixture-go-mode) #'gdev-go-project-p
                                 (lambda (action _) (list "go" (symbol-name action))))
      (cl-letf (((symbol-function 'gdev-workspace-directory) (lambda (&rest _) child)))
        (with-temp-buffer
          (setq default-directory (expand-file-name "src/" child)
                buffer-file-name (expand-file-name "main.go" default-directory)
                major-mode 'gdev-fixture-go-mode)
          (should (equal (gdev-build--root) child))
          (should (equal (gdev-python-root) child))
          (gdev-project-operation-test--execute 'build child)
          (should (file-regular-p (expand-file-name "compilato" child)))
          (let ((output (gdev-test-dwim)))
            (unwind-protect
                (progn
                  (should (zerop (gdev-project-operation-test--wait output)))
                  (should (file-regular-p (expand-file-name "testato" child))))
              (when (buffer-live-p output) (kill-buffer output))))
          ;; Anche un alias esterno della cartella resta entro lo spazio.
          (let* ((link (expand-file-name "alias" root))
                 (alias (file-name-as-directory link))
                 (nested (expand-file-name "src/" alias)))
            (make-symbolic-link (directory-file-name child) link)
            (should (equal alias (gdev-project-operation-context-root nested)))
            (should (equal alias (gdev-project-language-root nested #'gdev-go-project-p)))
            (should (equal alias (gdev-project-language-root alias #'gdev-go-project-p))))
          ;; Il manifesto specifico più vicino, invece, resta prioritario.
          (with-temp-file "go.mod" (insert "module example.org/figlio\n"))
          (with-temp-file "pyproject.toml")
          (should (equal (gdev-build--root) default-directory))
          (should (equal (gdev-python-root) default-directory))))))))

(ert-deftest gdev-test-project-operation-parity-java-observes-resolved-tool ()
  "Il controllo passivo di Maven e Gradle deve riconoscere anche i wrapper."
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-auto-test--state
   (load (gdev-module-file :lang 'java ".el") nil t t)
   (dolist (entry '(("pom.xml" "mvn" "mvnw") ("settings.gradle.kts" "gradle" "gradlew")))
     (gdev-make-test--project
      (with-temp-file (car entry))
      (let ((exec-path nil))
        (let ((missing (gdev-project-control-observe root)))
          (should (equal (plist-get missing :tool) (cadr entry)))
          (should (eq (plist-get missing :state) 'missing-tool)))
        (let ((wrapper (nth 2 entry)))
          (with-temp-file wrapper (insert "#!/bin/sh\nexit 0\n"))
          (set-file-modes wrapper #o700)
          (let ((ready (gdev-project-control-observe root)))
            (should (eq (plist-get ready :state) 'ready))
            (should (equal (plist-get ready :tool) (car (gdev-java-command 'build root)))))))))))

(ert-deftest gdev-test-project-operation-control-is-passive-and-actions-retain-root ()
  (gdev-make-test--load)
  (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
  (gdev-make-test--project
   (with-temp-file "Makefile" (insert "all:\n\t@echo ok\ntest:\n\t@echo ok > testato\n"))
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
     (should (equal seen root)))
   ;; Il documento di supporto non cambia il motore indicato nel pannello.
   (gdev-auto-test--state
    (load (gdev-module-file :lang 'python ".el") nil t t)
    (with-temp-buffer
      (setq major-mode 'python-mode buffer-file-name (expand-file-name "helper.py" root))
      (should (eq 'make (plist-get (gdev-project-control-observe root) :system)))
      (cl-letf (((symbol-function 'gdev-python-test-project) (lambda () 'python)))
        (let ((output (gdev-project-control--call #'gdev-build-test root (current-buffer))))
          (should (bufferp output))
          (unwind-protect
              (progn
                (should (zerop (gdev-project-operation-test--wait output)))
                (should (file-regular-p (expand-file-name "testato" root))))
            (when (buffer-live-p output) (kill-buffer output))))
        (delete-file (expand-file-name "Makefile" root))
        (should (eq 'python (gdev-project-control--call #'gdev-build-test root (current-buffer)))))))))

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

(defmacro gdev-project-operation-test--launch (&rest body)
  "Isola i profili e i comandi avviati da BODY."
  (declare (indent 0) (debug t))
  `(progn
     (gdev-make-test--load)
     (require 'gdev-project-control (gdev-config-file "modules/tools/build/gdev-project-control"))
     (gdev-make-test--project
      (let* ((gdev-launch--project-profiles (make-hash-table :test #'equal))
             (gdev-launch--native-profiles (make-hash-table :test #'equal))
             (gdev-launch-profiles nil)
             (gdev-launch--standalone-selections nil)
             (gdev-build--standalone-plans nil)
             outputs
             (compilation-start-hook
              (cons (lambda (process) (push (process-buffer process) outputs))
                    compilation-start-hook)))
        (unwind-protect (save-window-excursion ,@body)
          (dolist (output outputs)
            (when (buffer-live-p output)
              (when-let* ((process (get-buffer-process output))) (delete-process process))
              (kill-buffer output))))))))

(ert-deftest gdev-test-project-operation-launch-java-child-from-key-and-panel ()
  "Il profilo e il risultato della compilazione coincidono nei due ingressi."
  (gdev-project-operation-test--launch
   (gdev-auto-test--state
    (load (gdev-module-file :lang 'java ".el") nil t t)
    (let* ((child (expand-file-name "figlio/" root))
           (src (expand-file-name "src/" child))
           (result (expand-file-name "esito" child))
           control)
      (make-directory src t)
      (with-temp-file (expand-file-name "pom.xml" child))
      (dolist (pair (list (cons root "Genitore") (cons child "Figlio")))
        (with-temp-file (expand-file-name gdev-project-operations-file (car pair))
          (prin1 `(:version 1 :profiles ((,(cdr pair) :build ("/bin/sh" "-c" ,(format "echo %s >> esito" (cdr pair))))))
                 (current-buffer))))
      (gdev-test--with-layout
        (gdev-workspace-set-roots (list root))
        (gdev-launch-refresh-native-profile root)
        (unwind-protect
            (with-temp-buffer
              (setq default-directory src buffer-file-name (expand-file-name "Esempio.java" src)
                    major-mode 'java-mode)
              (set-window-buffer (gdev-layout-editor) (current-buffer))
              (select-window (gdev-layout-editor))
              (call-interactively #'gdev-build)
              (should (zerop (gdev-project-operation-test--wait (car outputs))))
              (should (file-exists-p result))
              (should-not (file-exists-p (expand-file-name "esito" root)))
              (select-window (gdev-layout-editor))
              (call-interactively #'gdev-project-control-show)
              (setq control (current-buffer))
              (should (equal gdev-project-control--root child))
              (should (search-forward "Profilo: Figlio" nil t))
              (let ((button (next-button (point))))
                (should (equal (button-label button) "Compila"))
                (button-activate button))
              (should (zerop (gdev-project-operation-test--wait (car outputs))))
              (should (equal (with-temp-buffer (insert-file-contents result) (buffer-string))
                             "Figlio\nFiglio\n"))
              (should (gdev-launch-profiles-for root))
              (select-window (gdev-layout-editor))
              (let ((project-current-directory-override root))
                (call-interactively #'gdev-build)
                (should (zerop (gdev-project-operation-test--wait (car outputs))))
                (should (file-regular-p (expand-file-name "esito" root)))))
          (when (buffer-live-p control) (kill-buffer control))))))))

(ert-deftest gdev-test-project-operation-launch-parent-personal-profile-stays-in-parent ()
  "Una scelta personale del padre non scavalca il manifesto del sottoprogetto."
  (gdev-project-operation-test--launch
   (gdev-auto-test--state
    (load (gdev-module-file :lang 'java ".el") nil t t)
    (let* ((child (expand-file-name "figlio/" root))
           (gdev-launch-profiles `((,root ("Personale" :build ("/bin/sh" "-c" "exit 7")))))
           (gdev-layout-mode nil)
           (gdev-launch--standalone-selections `((,root . "Personale"))))
      (make-directory child)
      (with-temp-file (expand-file-name "pom.xml" child))
      (with-temp-file (expand-file-name gdev-project-operations-file child)
        (prin1 '(:version 1 :profiles (("Figlio" :build ("/bin/sh" "-c" "echo ok > esito"))))
               (current-buffer)))
      (with-temp-buffer
        (setq default-directory child buffer-file-name (expand-file-name "Esempio.java" child)
              major-mode 'java-mode)
        (gdev-build)
        (should (zerop (gdev-project-operation-test--wait (car outputs))))
        (should (file-regular-p (expand-file-name "esito" child)))
        (delete-file (expand-file-name gdev-project-operations-file child))
        (should-not (gdev-launch-dispatch 'build))
        (should-not (gdev-launch-profile-root))
        (should (equal "Personale" (car (gdev-launch-selected root)))))))))

(ert-deftest gdev-test-project-operation-launch-automatic-keeps-the-makefile ()
  "Automatico ignora il profilo dichiarato finché si sceglie un altro profilo."
  (skip-unless (executable-find "make"))
  (gdev-project-operation-test--launch
   (with-temp-file "Makefile" (insert "all:\n\t@echo make > esito\n"))
   (with-temp-file gdev-project-operations-file
     (prin1 '(:version 1 :default "Dichiarato"
              :profiles (("Dichiarato" :build ("/bin/sh" "-c" "echo profilo > esito"))))
            (current-buffer)))
   (gdev-test--with-layout
     (gdev-workspace-set-roots (list root))
     (with-temp-buffer
       (setq default-directory root)
       (set-window-buffer (gdev-layout-editor) (current-buffer))
       (select-window (gdev-layout-editor))
       (gdev-launch-refresh-native-profile root)
       (should (equal (car (gdev-launch-selected root)) "Dichiarato"))
       (cl-letf (((symbol-function 'completing-read) (lambda (_ choices &rest _) (car choices))))
         (call-interactively #'gdev-launch-select-profile))
       (should-not (gdev-launch-selected root))
       (gdev-session-db-save (gdev-workspaces--session (tab-bar-tabs)) "automatico")
       (gdev-workspace-state-set 'gdev-launch-selections nil)
       (should (equal (car (gdev-launch-selected root)) "Dichiarato"))
       (let* ((saved (gdev-session-db-read "automatico"))
              (tab (car (plist-get saved :tabs))))
         (gdev-workspace-state-set 'gdev-launch-selections (plist-get tab :launch-selections)))
       (should-not (gdev-launch-selected root))
       (cl-letf (((symbol-function 'completing-read)
                  (lambda (&rest _) (ert-fail "Scelta già registrata"))))
         (call-interactively #'gdev-build))
       (should (zerop (gdev-project-operation-test--wait (car outputs))))
       (should (equal (with-temp-buffer
                        (insert-file-contents (expand-file-name "esito" root)) (buffer-string))
                      "make\n"))
       (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "Dichiarato")))
         (gdev-launch-select-profile root))
       (should (equal (car (gdev-launch-selected root)) "Dichiarato"))))))

(ert-deftest gdev-test-project-operation-launch-control-validates-each-command ()
  "Il controllo osserva cartella e PATH effettivi per ogni operazione."
  (gdev-project-operation-test--launch
   (let* ((gdev-layout-mode nil)
          (tools (expand-file-name "strumenti/" root))
          (directory (expand-file-name "uscita/" root))
          (program (expand-file-name "compila-locale" tools))
          (gdev-launch-profiles
           `((,root ("Prova" :cwd "uscita" :env (,(concat "PATH=" tools))
                     :build ("compila-locale") :test ("./test-locale")))))
          (gdev-launch--standalone-selections `((,root . "Prova"))))
     (make-directory tools)
     (with-temp-file program (insert "#!/bin/sh\necho ok > compilato\n"))
     (set-file-modes program #o700)
     (should (eq (plist-get (gdev-project-control-observe root) :state) 'needs-configuration))
     (should-error (gdev-build) :type 'user-error)
     (make-directory directory)
     (let* ((observation (gdev-project-control-observe root))
            (actions (plist-get observation :operations)))
       (should (eq (plist-get observation :state) 'missing-tool))
       (should (eq (plist-get (alist-get 'test actions) :state) 'missing-tool))
       (should (eq (plist-get (alist-get 'build actions) :state) 'ready))
       (should (equal (plist-get (alist-get 'build actions) :executable) program))
       (with-temp-buffer
         (gdev-project-control-mode)
         (gdev-project-control-render observation root nil)
         (should (search-forward "Esegui tutti i test" nil t))
         (should (search-forward "./test-locale" (line-end-position) t))))
     (gdev-build)
     (should (zerop (gdev-project-operation-test--wait (car outputs))))
     (should (file-regular-p (expand-file-name "compilato" directory)))
     (should-error (gdev-build-test) :type 'user-error)
     (copy-file program (expand-file-name "test-locale" directory))
     (should (eq (plist-get (gdev-project-control-observe root) :state) 'ready)))))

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
