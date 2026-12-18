;;; gdev-auto-modules-test.el --- Ciclo di vita dei moduli automatici -*- lexical-binding: t; -*-
;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Code:
(require 'ert)
(require 'gdev-modules)
(require 'eglot)
(defvar gdev-lsp-auto-start)
(defvar treesit-auto-install-grammar)
(defvar treesit-enabled-modes)
(defvar gdev-auto-test-hook nil)
(defun gdev-auto-test--advice-target () nil)
(define-derived-mode gdev-auto-test-mode fundamental-mode "Prova")

(defmacro gdev-auto-test--state (&rest body)
  (declare (indent 0) (debug t))
  `(let ((gdev-modules nil) (gdev-module-load-times nil) (gdev-failed-modules nil)
         (gdev-auto-modules--entries nil) (gdev-auto-modules--owners (make-hash-table :test #'equal))
         (gdev-auto-modules--registration-owners (make-hash-table :test #'eq))
         (gdev--handlers (make-hash-table :test #'eq)) (gdev-project-languages nil)
         (gdev-doctor-checks nil) (gdev-tool-action-groups nil) (gdev-popup-rules nil)
         (eglot-server-programs (copy-tree eglot-server-programs))
         (gdev-lsp-auto-start nil) (auto-mode-alist (copy-sequence auto-mode-alist)))
     (unwind-protect (progn ,@body)
       (let (leases)
         (maphash (lambda (_ record) (maphash (lambda (_ lease) (push lease leases)) (cadr record)))
                  gdev-auto-modules--owners)
         (dolist (lease leases)
           (let ((owner (aref lease 1)))
             (when (buffer-live-p owner)
               (with-current-buffer owner (setq kill-buffer-query-functions nil))
               (kill-buffer owner))
             (gdev-auto-modules-release lease)))))))

(defun gdev-auto-test--module (root name body)
  (let ((file (expand-file-name (format "modules/lang/%s/config.el" name) root)))
    (make-directory (file-name-directory file) t)
    (with-temp-file file (insert ";;; -*- lexical-binding: t; -*-\n" body))
    file))

(defmacro gdev-auto-test--fixture (&rest body)
  (declare (indent 0) (debug t))
  `(let* ((root (make-temp-file "gdev-auto-module-" t))
          (gdev-config-directory (file-name-as-directory root))
          (gdev-user-directory (expand-file-name "user/" root)))
     (unwind-protect
         (gdev-auto-test--state
           (gdev-auto-test--module root 'fixture
                                  "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n(gdev-doctor-check \"fixture\" #'ignore \"Prova\")\n")
           ,@body)
       (delete-directory root t))))

(ert-deftest gdev-test-auto-modules-swift-files-activate-share-release-and-reopen ()
  "L'apertura normale colora Swift senza dichiararlo nella configurazione."
  (gdev-auto-modules-initialize)
  (gdev-auto-test--state
    (setq gdev-modules '((:tools build)))
    (unless (fboundp 'gdev-run-dwim) (load (gdev-module-file :tools 'build) nil t))
    (let ((directory (make-temp-file "gdev-auto-swift-" t)) first second)
      (unwind-protect
          (progn
            (dolist (name '("uno.swift" "due.swift"))
              (with-temp-file (expand-file-name name directory)
                (insert "import Foundation\nstruct Prova { let nome: String = \"Ciao\" }\n")))
            (should-not (gdev-module-status :lang 'swift))
            (setq first (find-file-noselect (expand-file-name "uno.swift" directory)))
            (with-current-buffer first
              (should (eq 'swift-mode major-mode))
              (should (keymapp (gdev-menu--language-map)))
              (let* ((group (assq 'language (gdev-command-sidebar--group-sources)))
                     (actions (gdev-command-sidebar--resolve group)))
                (should group)
                (should (memq 'gdev-run-dwim (mapcar #'gdev-command-sidebar--action-command actions)))
                (should (eq (key-binding (kbd "C-c l r")) #'gdev-run-dwim)))
              (font-lock-ensure)
              (goto-char (point-min)) (search-forward "import")
              (should (memq 'swift-mode:keyword-face (ensure-list (get-text-property (1- (point)) 'face)))))
            (setq second (find-file-noselect (expand-file-name "due.swift" directory)))
            (should (= 2 (hash-table-count (cadr (gethash '(:lang swift) gdev-auto-modules--owners)))))
            (kill-buffer first)
            (should (eq 'active (gdev-module-status :lang 'swift)))
            (kill-buffer second)
            (should-not (gdev-module-status :lang 'swift))
            (should-not (alist-get 'swift-mode (gethash :format gdev--handlers)))
            (should-not (assq 'swift gdev-project-languages))
            (should-not (assoc "swift" gdev-doctor-checks))
            (setq first (find-file-noselect (expand-file-name "uno.swift" directory)))
            (should (eq 'active (gdev-module-status :lang 'swift)))
            (kill-buffer first)
            (should (zerop (hash-table-count gdev-auto-modules--owners))))
        (dolist (buffer (list first second)) (when (buffer-live-p buffer) (kill-buffer buffer)))
        (delete-directory directory t)))))

(ert-deftest gdev-test-auto-modules-close-cancellation-and-mode-change-preserve-state ()
  (gdev-auto-modules-initialize)
  (gdev-auto-test--fixture
    (let ((buffer (generate-new-buffer " *gdev-auto-close*")))
      (with-current-buffer buffer
        (gdev-auto-modules--call-mode 'fixture #'gdev-auto-test-mode)
        (gdev-auto-modules--call-mode 'fixture #'gdev-auto-test-mode)
        (should (= 1 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners)))))
        (setq-local kill-buffer-query-functions (list (lambda () nil)))
        (should-not (kill-buffer buffer))
        (should (eq 'active (gdev-module-status :lang 'fixture)))
        (setq kill-buffer-query-functions nil)
        (text-mode)
        (should-not gdev-auto-modules--lease)
        (should-not (gdev-module-status :lang 'fixture)))
      (kill-buffer buffer))))

(ert-deftest gdev-test-auto-modules-work-scopes-release-on-error-and-quit ()
  (gdev-auto-test--fixture
    (let ((lease (gdev-auto-modules-acquire :lang 'fixture 'document)))
      (should-error (gdev-with-auto-module (:lang 'fixture) (error "Interruzione")))
      (should (eq 'active (gdev-module-status :lang 'fixture)))
      (should (eq 'quit (condition-case nil
                           (gdev-with-auto-module (:lang 'fixture) (signal 'quit nil))
                         (quit 'quit))))
      (should (= 1 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners)))))
      (gdev-auto-modules-release lease)
      (gdev-auto-modules-release lease)
      (should-not (gdev-module-status :lang 'fixture))
      (should-not (gdev-handler :run 'gdev-auto-test-mode)))))

(ert-deftest gdev-test-auto-modules-configured-choice-and-personal-file-mode-prevail ()
  (gdev-auto-modules-initialize)
  (gdev-auto-test--fixture
    (let ((gdev-modules '((:lang fixture))))
      (should-not (gdev-auto-modules-acquire :lang 'fixture))
      (should-not gdev-auto-modules--entries)
      (should (zerop (hash-table-count gdev-auto-modules--owners))))
    (let ((auto-mode-alist (cons '("\\.swift\\'" . text-mode) auto-mode-alist)))
      (with-temp-buffer
        (setq buffer-file-name "/fixture/personal.swift")
        (set-auto-mode)
        (should (eq 'text-mode major-mode))
        (should-not (gdev-module-status :lang 'swift))))))

(ert-deftest gdev-test-auto-modules-failed-load-rolls-back-and-can-retry ()
  (gdev-auto-test--fixture
    (gdev-auto-test--module root 'fixture
                           "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n(add-to-list 'auto-mode-alist '(\"rotto\" . text-mode))\n(error \"Guasto previsto\")\n")
    (let ((init-file-debug nil)) (should-error (gdev-auto-modules-acquire :lang 'fixture)))
    (should-not (gdev-handler :run 'gdev-auto-test-mode))
    (should-not (assoc "rotto" auto-mode-alist))
    (should-not gdev-auto-modules--entries)
    (should (zerop (hash-table-count gdev-auto-modules--owners)))
    (gdev-auto-test--module root 'fixture "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n")
    (gdev-with-auto-module (:lang 'fixture)
      (should (eq 'active (gdev-module-status :lang 'fixture))))
    (should-not (gdev-module-status :lang 'fixture))))

(ert-deftest gdev-test-auto-modules-release-preserves-other-modules-and-newer-overrides ()
  (gdev-auto-test--fixture
    (gdev-auto-test--module root 'second "(gdev-set-runner 'text-mode :run #'ignore)\n")
    (let ((first (gdev-auto-modules-acquire :lang 'fixture 'one))
          (second (gdev-auto-modules-acquire :lang 'second 'two)))
      (gdev-set-runner 'gdev-auto-test-mode :run #'forward-char)
      (gdev-auto-modules-release first)
      (should (eq #'forward-char (gdev-handler :run 'gdev-auto-test-mode)))
      (should (eq #'ignore (gdev-handler :run 'text-mode)))
      (gdev-auto-modules-release second)
      (should-not (gdev-handler :run 'text-mode)))))

(ert-deftest gdev-test-auto-modules-mode-installation-failure-withdraws-capabilities ()
  (gdev-auto-test--fixture
    (cl-letf (((symbol-function 'gdev-auto-modules--install-modes)
               (lambda (_module) (error "Installazione interrotta"))))
      (should-error (gdev-auto-modules-acquire :lang 'fixture 'documento)))
    (should-not (gdev-module-status :lang 'fixture))
    (should-not (gdev-handler :run 'gdev-auto-test-mode))
    (should-not (assoc "fixture" gdev-doctor-checks))
    (should-not gdev-auto-modules--entries)
    (should (zerop (hash-table-count gdev-auto-modules--owners)))
    (gdev-with-auto-module (:lang 'fixture)
      (should (eq #'ignore (gdev-handler :run 'gdev-auto-test-mode))))
    (should-not (gdev-handler :run 'gdev-auto-test-mode))))

(ert-deftest gdev-test-auto-modules-nested-initialization-keeps-independent-owner ()
  (gdev-auto-test--fixture
    (gdev-auto-test--module root 'second "(gdev-set-runner 'text-mode :run #'ignore)\n")
    (gdev-auto-test--module root 'fixture
                           "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n(gdev-auto-modules-acquire :lang 'second 'nested)\n")
    (let ((first (gdev-auto-modules-acquire :lang 'fixture 'outer)))
      (gdev-auto-modules-release first)
      (should (eq 'active (gdev-module-status :lang 'second)))
      (should (eq #'ignore (gdev-handler :run 'text-mode)))
      (gdev-auto-modules-release (gethash 'nested (cadr (gethash '(:lang second) gdev-auto-modules--owners))))
      (should-not (gdev-handler :run 'text-mode)))))

(ert-deftest gdev-test-auto-modules-cleanup-completes-after-a-failing-callback ()
  (let ((scope (list t)) (done 0))
    (let ((gdev--registration-scope scope))
      (gdev-register-module-cleanup (lambda () (cl-incf done)))
      (gdev-register-module-cleanup (lambda () (error "Rilascio guasto"))))
    (should-error (gdev-module-scope-close scope))
    (should (= 1 done))
    (gdev-module-scope-close scope)
    (should (= 1 done))))

(ert-deftest gdev-test-auto-modules-same-provider-reentrancy-and-mode-failure-are-safe ()
  (gdev-auto-modules-initialize)
  (gdev-auto-test--fixture
    (gdev-auto-test--module root 'fixture
                           "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n(gdev-auto-modules-acquire :lang 'fixture 'nested)\n")
    (let ((outer (gdev-auto-modules-acquire :lang 'fixture 'outer)))
      (should (= 2 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners)))))
      (gdev-auto-modules-release (gethash 'nested (cadr (gethash '(:lang fixture) gdev-auto-modules--owners))))
      (gdev-auto-modules-release outer))
    (gdev-auto-test--module root 'fixture "(gdev-set-runner 'gdev-auto-test-mode :run #'ignore)\n")
    (with-temp-buffer
      (should-error (gdev-auto-modules--call-mode 'fixture (lambda () (gdev-auto-test-mode) (error "Modo guasto"))))
      (should-not gdev-auto-modules--lease)
      (should-not (gdev-module-status :lang 'fixture)))))

(ert-deftest gdev-test-auto-modules-commands-observe-release-after-publication ()
  (gdev-auto-test--fixture
    (gdev-auto-test--module root 'fixture "(gdev-set-tool-actions 'automatic \"Prova\" 'tools [\"Prova\" ignore t])\n")
    (let* (states
           (gdev-tool-actions-change-hook (list (lambda () (push (list (gdev-module-status :lang 'fixture)
                                                                      (and (assq 'automatic gdev-tool-action-groups) t)) states)))))
      (gdev-with-auto-module (:lang 'fixture)
        (should (equal '((active t)) states)))
      (should (equal '((nil nil) (active t)) states)))))

(ert-deftest gdev-test-auto-modules-eglot-deferred-effects-expire-with-their-owner ()
  "Una callback differita non riesuma un modulo già rilasciato."
  (let* ((directory (make-temp-file "gdev-auto-eglot-" t))
         (process-environment (copy-sequence process-environment)))
    (unwind-protect
        (progn
          (setenv "GDEV_STATE_DIR" (expand-file-name "state" directory))
          (setenv "GDEV_USER_DIR" (expand-file-name "user" directory))
          (with-temp-buffer
            (let ((code '(progn
                           (require 'gdev-modules)
                           (cl-assert (not (featurep 'eglot)))
                           (let ((scope (gdev-auto-modules--scoped-load
                                         (lambda () (gdev-set-eglot-server 'gdev-auto-fake '("never-start-this"))))))
                             (gdev-module-scope-close scope))
                           (require 'eglot)
                           (cl-assert (not (assoc '(gdev-auto-fake) eglot-server-programs)))
                           (let ((before (copy-tree eglot-server-programs))
                                 (scope (gdev-auto-modules--scoped-load
                                         (lambda () (gdev-set-eglot-server 'gdev-auto-fake '("never-start-this"))))))
                             (cl-assert (assoc '(gdev-auto-fake) eglot-server-programs))
                             (gdev-module-scope-close scope)
                             (cl-assert (equal before eglot-server-programs))))))
              (ert-info ((buffer-string))
                (should (eql 0 (call-process (expand-file-name invocation-name invocation-directory)
                                             nil t nil "--batch" "-Q" "-l" (gdev-config-file "early-init.el")
                                             "-L" (gdev-config-file "lisp") "--eval" (prin1-to-string code))))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-auto-modules-catalogue-providers-release-all-capability-registries ()
  "Ogni fornitore disponibile esegue davvero attivazione e rilascio."
  (gdev-auto-modules-initialize)
  (gdev-auto-test--state
    (dolist (provider gdev-auto-modules-catalogue)
      (ert-info ((format "Fornitore %s" (car provider)))
        (let ((before (list (copy-hash-table gdev--handlers) gdev-project-languages gdev-doctor-checks
                            gdev-tool-action-groups gdev-writing--project-markers)))
          (gdev-with-auto-module (:lang (car provider))
            (should (eq 'active (gdev-module-status :lang (car provider)))))
          (should-not (gdev-module-status :lang (car provider)))
          (should (equal (nth 1 before) gdev-project-languages))
          (should (equal (nth 2 before) gdev-doctor-checks))
          (should (equal (nth 3 before) gdev-tool-action-groups))
          (should (equal (nth 4 before) gdev-writing--project-markers))
          (should (equal (hash-table-keys (car before)) (hash-table-keys gdev--handlers))))))))

(ert-deftest gdev-test-auto-modules-compilation-outlives-document-and-output-buffer ()
  "Il processo conserva il modulo anche quando la vista viene chiusa."
  (gdev-auto-test--fixture
    (let ((source (generate-new-buffer " *gdev-auto-process-source*")) output process)
      (unwind-protect
          (progn
            (with-current-buffer source
              (gdev-auto-modules--call-mode 'fixture #'gdev-auto-test-mode)
              (setq output
                    (gdev-auto-modules--compile
                     (lambda (&rest _)
                       (let ((buffer (generate-new-buffer " *gdev-auto-process*")))
                         (setq process (make-process :name "gdev-auto-lease-test" :buffer buffer
                                                     :command '("/bin/sh" "-c" "sleep 0.1") :noquery t))
                         buffer))))
              (should (= 2 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners))))))
            (kill-buffer source)
            (should (eq 'active (gdev-module-status :lang 'fixture)))
            ;; Scollega la vista senza arrestare il lavoro in corso.
            (set-process-buffer process nil)
            (kill-buffer output)
            (should (eq 'active (gdev-module-status :lang 'fixture)))
            (gdev-test-launch--wait (lambda () (not (gdev-module-status :lang 'fixture))))
            (should (zerop (process-exit-status process))))
        (when (process-live-p process) (delete-process process))
        (dolist (buffer (list source output)) (when (buffer-live-p buffer) (kill-buffer buffer)))))))

(ert-deftest gdev-test-auto-modules-owned-hooks-and-deferred-advice-expire ()
  (let* ((gdev-auto-test-hook '(ignore))
         (scope (list t))
         (gdev--registration-scope scope))
    (gdev-module-add-hook 'gdev-auto-test-hook #'ignore)
    (gdev-module-add-hook 'gdev-auto-test-hook #'forward-char)
    (gdev-module-advice-add 'gdev-auto-test--advice-target :before #'ignore)
    (should (memq #'forward-char gdev-auto-test-hook))
    (gdev-module-scope-close scope)
    (should (equal '(ignore) gdev-auto-test-hook))
    (should-not (advice-member-p #'ignore 'gdev-auto-test--advice-target))
    (let ((features (cons 'gdev-auto-test-deferred features)) late)
      (gdev-module-after-load 'gdev-auto-test-deferred (setq late t))
      (should-not late))))

(ert-deftest gdev-test-auto-modules-compilation-includes-unconfigured-providers-once ()
  (require 'gdev-cli)
  (gdev-auto-test--state
    (setq gdev-modules '((:lang python)))
    (let ((files (gdev-cli--compile-files)))
      (dolist (provider gdev-auto-modules-catalogue)
        (should (= 1 (cl-count (gdev-module-file :lang (car provider) ".el") files :test #'equal))))
      (should-not gdev-auto-modules--entries)
      (let ((gdev-failed-modules '((:lang python (error "Prova di errore")))))
        (should (equal files (gdev-cli--compile-files))))
      (gdev-with-auto-module (:lang 'emacs-lisp)
        (should (gdev-module-p :lang 'emacs-lisp))
        (should (equal files (gdev-cli--compile-files)))
        (should (equal gdev-auto-modules--entries '((:lang emacs-lisp)))))
      (should-not gdev-auto-modules--entries))))

(ert-deftest gdev-test-auto-modules-special-names-precede-only-generic-extensions ()
  "Anche senza regole native specifiche, conserva gli altri .txt e .mod."
  (gdev-auto-test--state
    ;; Mantieni le vere regole generiche di Emacs 30 anche nella CI su 31.
    (setq auto-mode-alist
          (seq-filter (lambda (item) (memq (cdr item) '(text-mode m2-mode)))
                      auto-mode-alist))
    (push '("/privato/CMakeLists\\.txt\\'" . text-mode) auto-mode-alist)
    (push '("/privato/go\\.mod\\'" . m2-mode) auto-mode-alist)
    (gdev-auto-modules-initialize)
    (pcase-dolist (`(,name ,mode) '(("CMakeLists.txt" cmake-ts-mode)
                                   ("go.mod" go-mod-ts-mode)
                                   ("note.txt" text-mode) ("altro.mod" m2-mode)
                                   ("privato/CMakeLists.txt" text-mode)
                                   ("privato/go.mod" m2-mode)))
      (should (eq mode (assoc-default (concat "/esempio/" name)
                                      auto-mode-alist #'string-match-p))))))

(ert-deftest gdev-test-auto-modules-shared-hooks-last-owner-and-permanent-adoption ()
  (let ((gdev-auto-test-hook nil)
        (gdev-module--owned-effects (make-hash-table :test #'equal)))
    (dolist (permanent '(nil t))
      (let ((first (list t)) (second (list t)))
        (dolist (scope (list first second))
          (let ((gdev--registration-scope scope))
            (gdev-module-add-hook 'gdev-auto-test-hook #'ignore)
            (gdev-module-advice-add 'gdev-auto-test--advice-target :before #'ignore)))
        (gdev-module-scope-close first)
        (should (memq #'ignore gdev-auto-test-hook))
        (should (advice-member-p #'ignore 'gdev-auto-test--advice-target))
        (when permanent
          (let ((gdev--registration-scope nil))
            (gdev-module-add-hook 'gdev-auto-test-hook #'ignore)
            (gdev-module-advice-add 'gdev-auto-test--advice-target :before #'ignore)))
        (gdev-module-scope-close second)
        (should (eq permanent (and (memq #'ignore gdev-auto-test-hook) t)))
        (should (eq permanent (and (advice-member-p #'ignore 'gdev-auto-test--advice-target) t)))
        (should (zerop (hash-table-count gdev-module--owned-effects)))
        (remove-hook 'gdev-auto-test-hook #'ignore)
        (advice-remove 'gdev-auto-test--advice-target #'ignore)))))

(ert-deftest gdev-test-auto-modules-first-file-applies-newly-registered-mode-remapping ()
  "La scelta fatta prima dell'attivazione adotta il modo registrato dal modulo."
  (gdev-auto-modules-initialize)
  (gdev-auto-test--state
    (let ((major-mode-remap-alist nil)
          (auto-mode-alist (cl-remove-if (lambda (entry) (eq (cdr entry) 'gdev-latex--file-mode)) auto-mode-alist)))
      (dolist (entry '(("primo.tex" "\\documentclass{article}\n" gdev-latex-mode latex)
                       ("semplice.tex" "\\hbox{Plain TeX}\n\\bye\n" plain-tex-mode latex)
                       ("primo.pl" "use strict;\n" cperl-mode perl)))
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name (car entry) temporary-file-directory))
          (insert (cadr entry))
          (set-auto-mode)
          (should (eq major-mode (nth 2 entry)))
          (should (eq 'active (gdev-module-status :lang (nth 3 entry)))))
        (should-not (gdev-module-status :lang (nth 3 entry)))))))

(ert-deftest gdev-test-auto-modules-first-file-matches-language-module-associations ()
  "Anche il primo file usa le associazioni e i comandi del modulo temporaneo."
  (gdev-auto-test--state
    ;; Mantieni le regole generiche di Emacs, senza includere i pacchetti
    ;; aggiunti dopo l'avvio da altre prove.
    (setq auto-mode-alist
          (seq-filter (lambda (entry)
                        (memq (cdr entry) '(sql-mode mhtml-mode image-mode makefile-bsdmake-mode
                                           javascript-mode js-mode typescript-ts-mode-maybe
                                           tsx-ts-mode-maybe)))
                      auto-mode-alist))
    (gdev-auto-modules-initialize)
    (pcase-dolist (`(,module ,mode . ,extensions)
                   '((javascript typescript-ts-mode "ts" "mts" "cts")
                     (javascript tsx-ts-mode "tsx" "jsx")
                     (javascript js-mode "js" "mjs" "cjs")
                     (postgresql gdev-database-mode "sql")
                     (postgresql gdev-postgresql-mode "psql" "pgsql")
                     (cc c++-mode "cppm" "ixx" "ipp" "tpp" "inl")
                     (web web-mode "html" "vue" "svelte" "djhtml" "hbs" "mustache" "tmpl")
                     (data conf-mode "cnf")
                     (data makefile-gmake-mode "make" "mk")
                     (xml nxml-mode "xsd" "xslt" "rng" "wsdl" "xaml" "xhtml" "svg")
                     (markdown gfm-mode "md")))
      (dolist (extension extensions)
        (ert-info ((format "File .%s" extension))
          (with-temp-buffer
            (setq buffer-file-name (expand-file-name (concat "primo." extension)
                                                    temporary-file-directory))
            (set-auto-mode)
            (should (derived-mode-p mode))
            (should (eq 'active (gdev-module-status :lang module)))
            (pcase mode
              ('gdev-database-mode
               (should (eq (gdev-handler :run) 'gdev-database-run-file))
               (should (eq (gdev-handler :format) 'gdev-database-format))
               (should (eq (key-binding (kbd "C-c l c")) 'gdev-database-connect)))
              ((or 'js-mode 'typescript-ts-mode 'tsx-ts-mode)
               (should (eq (gdev-handler :run) 'gdev-js-run-file)))))
          (should-not (gdev-module-status :lang module)))))))

(ert-deftest gdev-test-auto-modules-go-retains-commands-without-grammars ()
  "Anche senza grammatica il primo file attiva il proprio linguaggio."
  (gdev-auto-test--state
    (require 'hideshow)
    (unless (fboundp 'gdev-run-dwim) (load (gdev-module-file :tools 'build) nil t))
    (let ((treesit-enabled-modes nil)
          (treesit-auto-install-grammar 'ask)
          (prog-mode-hook '(hs-minor-mode))
          (major-mode-remap-alist nil))
      (gdev-auto-modules-initialize)
      (cl-letf (((symbol-function 'treesit-language-available-p) #'ignore)
                ((symbol-function 'y-or-n-p) (lambda (&rest _) (ert-fail "Domanda in batch"))))
        (pcase-dolist (`(,file ,mode) '(("main.go" go-ts-mode) ("go.mod" go-mod-ts-mode)))
          (ert-info ((format "Documento %s" file))
            (with-temp-buffer
              (setq buffer-file-name (expand-file-name file temporary-file-directory))
              (set-auto-mode)
              (should (eq major-mode mode))
              (should (eq (gdev-module-status :lang 'go) 'active))
              (should (bound-and-true-p hs-minor-mode))
              (insert (if (eq mode 'go-ts-mode)
                          "func f() {\nreturn // func\n}\n"
                        "require (\nexample.org/pkg v1.0.0 // module\n)\n"))
              (font-lock-ensure)
              (should (eq (get-text-property 1 'face) 'font-lock-keyword-face))
              (goto-char (point-min))
              (search-forward "// ")
              (should (eq (get-text-property (point) 'face) 'font-lock-comment-face))
              (indent-according-to-mode)
              (should (> (current-indentation) 0))
              (should (looking-back "// " (line-beginning-position)))
              (forward-line)
              (indent-according-to-mode)
              (should (zerop (current-indentation)))
              (erase-buffer)
              (insert "module esempio")
              (comment-region (point-min) (point-max))
              (should (string-prefix-p "// " (buffer-string)))
              (when (eq mode 'go-ts-mode)
                (should (eq (gdev-handler :project-language) 'go))
                (should (eq (key-binding (kbd "C-c l r")) 'gdev-run-dwim))
                (should (keymapp (gdev-menu--language-map)))))
            (should-not (gdev-module-status :lang 'go)))))
      (should (eq treesit-auto-install-grammar 'ask)))))

(ert-deftest gdev-test-auto-modules-language-prefix-keeps-specific-and-personal-keys ()
  "C-c l completa la mappa locale, rispettando le azioni già assegnate."
  (gdev-auto-test--state
    (unless (fboundp 'gdev-run-dwim) (load (gdev-module-file :tools 'build) nil t))
    (with-temp-buffer
      (let ((original (make-sparse-keymap)))
        (use-local-map original)
        (define-key original (kbd "C-c l t") #'ignore)
        (gdev-set-runner major-mode :run #'ignore :test #'ignore)
        (gdev-language-install-command-map)
        (should (eq (key-binding (kbd "C-c l t")) #'ignore))
        (should (eq (key-binding (kbd "C-c l r")) #'gdev-run-dwim))
        (should-not (lookup-key original (kbd "C-c l r")))
        (let ((map (current-local-map)))
          (gdev-language-install-command-map)
          (should (eq map (current-local-map))))
        (let* ((group (assq 'language (gdev-command-sidebar--group-sources)))
               (actions (gdev-command-sidebar--resolve group)))
          (should (memq 'gdev-run-dwim (mapcar #'gdev-command-sidebar--action-command actions))))
        (use-local-map original)
        (define-key original (kbd "C-c l") #'ignore)
        (gdev-language-install-command-map)
        (should (eq (key-binding (kbd "C-c l")) #'ignore))))))

(ert-deftest gdev-test-auto-modules-cmake-keeps-editing-without-grammar ()
  "CMake conserva blocchi, commenti e documentazione anche senza parser."
  (gdev-auto-test--state
    (require 'hideshow)
    (let ((treesit-enabled-modes nil) (treesit-auto-install-grammar 'ask)
          (prog-mode-hook '(hs-minor-mode)) (major-mode-remap-alist nil))
      (push '("/privato/.*\\.cmake\\'" . text-mode) auto-mode-alist)
      (gdev-auto-modules-initialize)
      (cl-letf (((symbol-function 'treesit-language-available-p) #'ignore)
                ((symbol-function 'y-or-n-p) (lambda (&rest _) (ert-fail "Domanda in batch"))))
        (dolist (name '("CMakeLists.txt" "esempio.cmake"))
          (with-temp-buffer
            (setq buffer-file-name (expand-file-name name temporary-file-directory))
            (set-auto-mode)
            (should (eq major-mode 'cmake-ts-mode))
            (should (eq (gdev-module-status :lang 'cc) 'active))
            (should (equal (gdev-handler :docsets) '("cmake")))
            (should (bound-and-true-p hs-minor-mode))
            (insert "if(BUILD)\nmessage(\nSTATUS \"ok\"\n)\nelse()\n# prova\nadd_executable(test main.c)\nendif()\n")
            (font-lock-ensure)
            (should (eq (get-text-property 1 'face) 'font-lock-function-call-face))
            (indent-region (point-min) (point-max))
            (should (equal (buffer-string)
                           "if(BUILD)\n  message(\n    STATUS \"ok\"\n  )\nelse()\n  # prova\n  add_executable(test main.c)\nendif()\n"))
            (comment-region (point-min) (line-end-position 1))
            (should (string-prefix-p "# " (buffer-string))))
          (should-not (gdev-module-status :lang 'cc)))
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name "privato/mio.cmake" temporary-file-directory))
          (set-auto-mode)
          (should (eq major-mode 'text-mode))
          (should-not (gdev-module-status :lang 'cc)))))))

(ert-deftest gdev-test-auto-modules-yaml-keeps-comments-without-grammar ()
  "Il primo YAML senza parser conserva il modulo, le chiavi e i commenti."
  (gdev-auto-test--state
    (let ((treesit-enabled-modes nil) (treesit-auto-install-grammar 'ask))
      (gdev-auto-modules-initialize)
      (cl-letf (((symbol-function 'treesit-language-available-p) #'ignore)
                ((symbol-function 'y-or-n-p) (lambda (&rest _) (ert-fail "Domanda in batch"))))
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name "prova.yaml" temporary-file-directory))
          (set-auto-mode)
          (should (eq major-mode 'yaml-ts-mode))
          (should (eq (gdev-handler :format) 'gdev-data-format-yaml))
          (insert "nome: prova\n")
          (font-lock-ensure)
          (should (eq (get-text-property 1 'face) 'font-lock-variable-name-face))
          (should-not indent-tabs-mode)
          (comment-region (point-min) (point-max))
          (should (string-prefix-p "# " (buffer-string))))))))

(ert-deftest gdev-test-auto-modules-batch-grammar-respects-explicit-choices ()
  "In batch sospendi solo le richieste di conferma della modalità corrente."
  (pcase-dolist (`(,mode ,grammar ,choice ,expected)
                 '((go-ts-mode go ask never) (go-mod-ts-mode gomod ask-dir never)
                   (go-ts-mode go always always) (go-ts-mode go nil nil)
                   (js-ts-mode javascript ask never) (js-ts-mode jsdoc ask-dir never)
                   (typescript-ts-mode typescript ask never) (tsx-ts-mode tsx never never)
                   (go-ts-mode jsdoc ask ask) (python-ts-mode python ask-dir ask-dir)))
    (let ((major-mode mode) (treesit-auto-install-grammar choice))
      (should (eq (gdev-auto-modules--batch-grammar
                   (lambda (language)
                     (should (eq language grammar))
                     treesit-auto-install-grammar)
                   grammar)
                  expected))
      (should (eq treesit-auto-install-grammar choice)))))

(ert-deftest gdev-test-auto-modules-personal-associations-precede-language-defaults ()
  "Le scelte private prevalgono anche con altri file dello stesso modulo aperti."
  (gdev-auto-test--state
    (push '("privato\\.\\(?:sql\\|js\\|mjs\\|ts\\|jsx\\|vue\\)\\'" . text-mode) auto-mode-alist)
    (push '("classico\\.sql\\'" . sql-mode) auto-mode-alist)
    (push '("/privato/\\(?:main\\.go\\|go\\.mod\\)\\'" . text-mode) auto-mode-alist)
    (gdev-auto-modules-initialize)
    (pcase-dolist (`(,module ,file ,mode) '((postgresql "privato.sql" text-mode)
                                          (postgresql "classico.sql" sql-mode)
                                          (go "privato/main.go" text-mode)
                                          (go "privato/go.mod" text-mode)
                                          (javascript "privato.js" text-mode)
                                          (javascript "privato.mjs" text-mode)
                                          (javascript "privato.ts" text-mode)
                                          (javascript "privato.jsx" text-mode)
                                          (web "privato.vue" text-mode)))
      (gdev-with-auto-module (:lang module)
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name file temporary-file-directory))
          (set-auto-mode)
          (should (eq major-mode mode))))
      (should-not (gdev-module-status :lang module)))))

(ert-deftest gdev-test-auto-modules-first-command-line-file-activates-in-ordinary-startup ()
  "L'avvio ordinario non dipende dall'ordine di altri file già visitati."
  (let* ((directory (make-temp-file "gdev-auto-cold-" t))
         (user (expand-file-name "user/" directory))
         (file (expand-file-name "Primo.swift" directory))
         (process-environment (copy-sequence process-environment)) status)
    (unwind-protect
        (progn
          (make-directory user t)
          (with-temp-file (expand-file-name "init.el" user)
            (insert ";;; -*- lexical-binding: t; -*-\n(gdev! :tools build)\n"))
          (with-temp-file file (insert "struct Prova { let numero = 42 }\n"))
          (setenv "GDEV_USER_DIR" user)
          (setenv "GDEV_STATE_DIR" (expand-file-name "state/" directory))
          (with-temp-buffer
            (setq status
                  (call-process
                     (expand-file-name invocation-name invocation-directory) nil t nil
                     "--batch" "-Q" "-l" (gdev-config-file "early-init.el")
                     "--eval" "(package-activate-all)"
                     "-l" (gdev-config-file "init.el") file "--eval"
                     (prin1-to-string
                      '(progn
                         (cl-assert (eq major-mode 'swift-mode))
                         (cl-assert (not (gdev-module--configured-declaration :lang 'swift)))
                         (cl-assert (eq 'active (gdev-module-status :lang 'swift)))
                         (font-lock-ensure)
                         (goto-char (point-min)) (search-forward "struct")
                         (cl-assert (memq 'swift-mode:keyword-face (ensure-list (get-text-property (1- (point)) 'face))))
                         (cl-assert (eq (key-binding (kbd "C-c l r")) 'gdev-run-dwim))
                         (text-mode)
                         (cl-assert (not (gdev-module-status :lang 'swift)))))))
            (ert-info ((buffer-string)) (should (eql status 0)))))
      (delete-directory directory t))))

(ert-deftest gdev-test-auto-modules-compilation-start-error-and-immediate-exit-release ()
  (gdev-auto-test--fixture
    (with-temp-buffer
      (gdev-auto-modules--call-mode 'fixture #'gdev-auto-test-mode)
      (should-error (gdev-auto-modules--compile (lambda () (error "Avvio fallito"))))
      (should (= 1 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners)))))
      (let ((output (generate-new-buffer " *gdev-auto-finished*")))
        (unwind-protect
            (should (eq output (gdev-auto-modules--compile (lambda () output))))
          (kill-buffer output)))
      (should (= 1 (hash-table-count (cadr (gethash '(:lang fixture) gdev-auto-modules--owners))))))))

(ert-deftest gdev-test-auto-modules-swift-repl-keeps-its-own-lease ()
  (gdev-auto-modules-initialize)
  (gdev-auto-test--state
    (let ((source (generate-new-buffer " *gdev-auto-swift-document*"))
          (repl (generate-new-buffer " *gdev-auto-swift-repl*")))
      (unwind-protect
          (progn
            (with-current-buffer source (swift-mode))
            (with-current-buffer repl (swift-repl-mode))
            (kill-buffer source)
            (should (eq 'active (gdev-module-status :lang 'swift)))
            (kill-buffer repl)
            (should-not (gdev-module-status :lang 'swift)))
        (dolist (buffer (list source repl)) (when (buffer-live-p buffer) (kill-buffer buffer)))))))

(provide 'gdev-auto-modules-test)
;;; gdev-auto-modules-test.el ends here
