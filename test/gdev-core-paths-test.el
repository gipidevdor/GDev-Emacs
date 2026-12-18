;;; gdev-core-paths-test.el --- Protezioni dei file dopo l'avvio -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs. I termini completi sono in LICENSE.

;;; Commentary:

;; Il caricamento completo del nucleo deve conservare insieme le esclusioni
;; delle copie di sicurezza. Una verifica del solo riconoscitore dei segreti
;; non rileva una successiva sostituzione del predicato di Emacs.

;;; Code:

(require 'ert)
(require 'compile)
(require 'gdev-lib)

;; Può non essere predefinita nelle build senza compilazione nativa.
;; Le fixture devono comunque passare il binding dinamico al verificatore.
(defvar native-comp-eln-load-path)
(defvar native-comp-enable-subr-trampolines)
(defvar native-comp-compiler-options)
(defvar comp-files-queue)
(defvar comp-async-compilations)
(defvar gdev-startup-checkpoints)
(defvar before-make-frame-hook)
(defvar after-make-frame-functions)

(defun gdev-test-startup-checkpoints--load ()
  "Valuta il solo preludio diagnostico reale, senza attivare frame o pacchetti."
  (with-temp-buffer
    (insert-file-contents (gdev-config-file "early-init.el"))
    (goto-char (point-min))
    (re-search-forward "^(defvar gdev-startup-checkpoints")
    (let ((start (match-beginning 0)))
      (re-search-forward "^;;;; Gestori dei nomi di file")
      (narrow-to-region start (match-beginning 0))
      (goto-char (point-min))
      (condition-case nil
          (while t (eval (read (current-buffer)) t))
        (end-of-file nil)))))

(ert-deftest gdev-test-startup-checkpoints-are-opt-in-and-batch-safe ()
  "Flag, token e contesto GUI sono tutti necessari; OFF conserva gli osservatori."
  (let ((process-environment (copy-sequence process-environment)))
    (dolist (configuration '((nil "token" nil) ("0" "token" nil)
                             ("1" nil nil) ("1" "" nil) ("1" "token" t)))
      (setenv "GDEV_STARTUP_TELEMETRY" (nth 0 configuration))
      (setenv "GDEV_GUI_TEST_TOKEN" (nth 1 configuration))
      (let ((noninteractive (nth 2 configuration))
            (before-make-frame-hook '(ignore))
            (after-make-frame-functions '(ignore))
            (after-init-hook '(ignore))
            (gdev-startup-checkpoints '(stale)))
        (let ((activation (symbol-function 'package-activate-all)))
          (gdev-test-startup-checkpoints--load)
          (gdev-startup--checkpoint "ignored")
          (should-not gdev-startup-checkpoints)
          (should (eq activation (symbol-function 'package-activate-all)))
          (should-not (advice-member-p #'gdev-startup--package-activation 'package-activate-all))
          (should (equal before-make-frame-hook '(ignore)))
          (should (equal after-make-frame-functions '(ignore)))
          (should (equal after-init-hook '(ignore))))))))

(ert-deftest gdev-test-startup-checkpoints-order-serialize-and-remove-owned-observers ()
  "Gli eventi reali restano ordinati e serializzabili; pulizia ed errori sono trasparenti."
  (let ((process-environment (copy-sequence process-environment))
        (noninteractive nil)
        (before-init-time (time-subtract (current-time) 1))
        (before-make-frame-hook '(ignore))
        (after-make-frame-functions '(ignore))
        (after-init-hook '(ignore))
        (gdev-startup-checkpoints nil))
    (setenv "GDEV_STARTUP_TELEMETRY" "1")
    (setenv "GDEV_GUI_TEST_TOKEN" "fixture")
    (unwind-protect
          (progn
            (gdev-test-startup-checkpoints--load)
            (should (advice-member-p #'gdev-startup--package-activation 'package-activate-all))
            (gdev-startup--checkpoint "early-init-exit")
            (should (eq (gdev-startup--package-activation (lambda () 'activated)) 'activated))
            (should-error (gdev-startup--package-activation (lambda () (error "fixture activation"))) :type 'error)
            (run-hooks 'before-make-frame-hook)
            (run-hooks 'before-make-frame-hook)
            (run-hook-with-args 'after-make-frame-functions nil)
            (run-hook-with-args 'after-make-frame-functions nil)
            (gdev-startup--checkpoint "init-enter")
            (gdev-startup--checkpoint "init-exit")
            (run-hooks 'after-init-hook)
            (let* ((ordered (reverse gdev-startup-checkpoints))
                   (phases (mapcar (lambda (row) (alist-get 'phase row)) ordered))
                   (previous 0))
              (should (equal phases '("early-init-enter" "early-init-exit"
                                      "package-activation-enter" "package-activation-exit"
                                      "package-activation-enter" "package-activation-exit"
                                      "frame-before-make-hook" "frame-after-make-hook"
                                      "init-enter" "init-exit" "after-init-hook")))
              (dolist (row ordered)
                (should (>= (alist-get 'seconds row) previous))
                (should (integerp (alist-get 'gcs_done row)))
                (should (numberp (alist-get 'gc_elapsed row)))
                (setq previous (alist-get 'seconds row)))
              (should (= (length ordered)
                         (length (json-parse-string (json-serialize (vconcat ordered)))))))
            ;; La pulizia dipende dagli osservatori, non dai dati già raccolti.
            (gdev-test-startup-checkpoints--load)
            (setq gdev-startup-checkpoints nil)
            (run-hooks 'after-init-hook))
      (gdev-startup--finish-checkpoints))
      (should-not (advice-member-p #'gdev-startup--package-activation 'package-activate-all))
      (should (equal before-make-frame-hook '(ignore)))
      (should (equal after-make-frame-functions '(ignore)))
      (should (equal after-init-hook '(ignore)))))

(ert-deftest gdev-test-sensitive-files-follow-local-aliases-and-current-rules ()
  "Nome e destinazione proteggono anche collegamenti rotti e cartelle alias."
  (let* ((directory (make-temp-file "gdev-test-sensitive-alias-" t))
         (secret (expand-file-name ".env" directory))
         (ordinary (expand-file-name "normale.txt" directory))
         (alias (expand-file-name "configurazione" directory))
         (ssh (expand-file-name ".ssh" directory))
         (ssh-alias (expand-file-name "impostazioni" directory))
         (named-secret (expand-file-name "chiave.pem" directory)))
    (unwind-protect
        (progn
          (write-region "Token fittizio" nil secret nil 'silent)
          (write-region "Testo ordinario" nil ordinary nil 'silent)
          (make-directory ssh)
          (make-symbolic-link secret alias)
          (make-symbolic-link ssh ssh-alias)
          (make-symbolic-link ordinary named-secret)
          (should (gdev-sensitive-file-p alias))
          (should (gdev-sensitive-file-p named-secret))
          (should (gdev-sensitive-file-p (expand-file-name "config" ssh-alias)))
          (should-not (gdev-sensitive-file-p ordinary))
          (should-not (gdev-sensitive-file-p (expand-file-name "nuovo.txt" directory)))
          ;; Anche un collegamento a un segreto ancora inesistente resta escluso.
          (delete-file secret)
          (should (gdev-sensitive-file-p alias))
          ;; Non memorizzare l'esito: destinazione e regole possono cambiare.
          (delete-file alias)
          (make-symbolic-link ordinary alias)
          (should-not (gdev-sensitive-file-p alias))
          (let ((gdev-sensitive-file-regexps '("/normale\\.txt\\'")))
            (should (gdev-sensitive-file-p alias)))
          (should-not (gdev-sensitive-file-p alias)))
      (delete-directory directory t))))

(ert-deftest gdev-test-sensitive-files-avoid-remote-io-and-protect-unresolved-paths ()
  "Il riconoscitore non contatta gestori remoti e gestisce gli errori locali."
  ;; L'autoload di TRAMP interroga le proprie librerie locali: inizializzalo
  ;; prima di osservare le sole operazioni sui percorsi della prova.
  (require 'tramp)
  (cl-letf (((symbol-function 'file-name-case-insensitive-p)
             (lambda (&rest _) (ert-fail "Nessuna interrogazione remota o delegata")))
            ((symbol-function 'file-truename)
             (lambda (&rest _) (ert-fail "Nessuna risoluzione remota o delegata"))))
    (should (gdev-sensitive-file-p "/ssh:host:/progetto/.env"))
    (should-not (gdev-sensitive-file-p "/ssh:host:/progetto/main.el"))
    (let ((file-name-handler-alist
           (cons '("/gdev-delegato/" . ignore) file-name-handler-alist)))
      (should-not (gdev-sensitive-file-p "/gdev-delegato/main.el")))
    (should-not (gdev-sensitive-file-p "/progetto/.env" nil))
    (should-not (gdev-sensitive-file-p nil)))
  (cl-letf (((symbol-function 'file-truename)
             (lambda (&rest _) (signal 'file-error '("Identità non verificabile")))))
    ;; Non duplicare un file di cui non è possibile verificare l'identità.
    (should (gdev-sensitive-file-p "/progetto/configurazione"))))

(ert-deftest gdev-test-sensitive-files-recognize-physical-case-aliases ()
  "Le varianti fisiche del nome seguono la distinzione del filesystem."
  (let* ((directory (make-temp-file "gdev-sensitive-case-" t))
         (secret (expand-file-name ".env" directory))
         (alias (expand-file-name ".ENV" directory))
         (key (expand-file-name "PRIVATE.PEM" directory))
         (custom (expand-file-name "RISERVATO" directory)))
    (unwind-protect
        (progn
          (write-region "FAKE_TOKEN=demo\n" nil secret nil 'silent)
          (write-region "FAKE_CASE=demo\n" nil alias nil 'silent)
          (write-region "Chiave fittizia\n" nil key nil 'silent)
          (write-region "Testo fittizio\n" nil custom nil 'silent)
          (should (gdev-sensitive-file-p secret))
          (if (file-name-case-insensitive-p directory)
              (progn
                (should (file-equal-p secret alias))
                (should (gdev-sensitive-file-p alias))
                (should (gdev-sensitive-file-p key))
                (should (gdev-sensitive-file-p (expand-file-name "NEW.PEM" directory)))
                (let ((gdev-sensitive-file-regexps '("/riservato\\'")))
                  (should (gdev-sensitive-file-p custom))))
            (should-not (file-equal-p secret alias))
            (should-not (gdev-sensitive-file-p alias))
            (should-not (gdev-sensitive-file-p key))
            (should-not (gdev-sensitive-file-p (expand-file-name "NEW.PEM" directory)))
            (let ((gdev-sensitive-file-regexps '("/riservato\\'")))
              (should-not (gdev-sensitive-file-p custom)))))
      (delete-directory directory t))))

(ert-deftest gdev-test-sensitive-files-preserve-case-sensitive-filesystem-rules ()
  "Il filesystem sensibile al caso mantiene distinte .env e .ENV."
  (let ((case-fold-search t))
    (cl-letf (((symbol-function 'file-name-case-insensitive-p) (lambda (_) nil))
              ((symbol-function 'file-truename) #'identity))
      (should (gdev-sensitive-file-p "/progetto/.env"))
      (should-not (gdev-sensitive-file-p "/progetto/.ENV"))
      (should-not (gdev-sensitive-file-p "/progetto/PRIVATE.PEM"))
      (let ((gdev-sensitive-file-regexps '("/riservato\\'")))
        (should (gdev-sensitive-file-p "/progetto/riservato"))
        (should-not (gdev-sensitive-file-p "/progetto/RISERVATO"))))))

(ert-deftest gdev-test-core-sensitive-aliases-skip-real-backups-and-undo-storage ()
  "Salvare un alias di .env non conserva copie; un file ordinario sì."
  ;; Emacs esclude sempre i nomi sotto /tmp, anche se il processo figlio
  ;; ha una propria cartella temporanea. Usa il percorso reale su macOS
  ;; e scegli una base ammessa anche quando /tmp è una cartella su Linux.
  (let* ((base (seq-find
                (lambda (path)
                  (let ((temporary-file-directory (expand-file-name "altro-temporaneo/" path))
                        (small-temporary-file-directory nil))
                    (and (file-directory-p path) (file-writable-p path)
                         (normal-backup-enable-predicate (expand-file-name "normale.txt" path)))))
                (list (file-truename temporary-file-directory) gdev-state-directory "/var/tmp/")))
         (directory (make-temp-file (expand-file-name "gdev-test-secret-storage-" (should base)) t))
         (process-environment (copy-sequence process-environment)))
    (unwind-protect
        (progn
          (setenv "GDEV_STATE_DIR" (expand-file-name "stato" directory))
          (setenv "GDEV_USER_DIR" (expand-file-name "utente" directory))
          (setenv "GDEV_TEST_SECRET_PROJECT" directory)
          (with-temp-buffer
            (let ((status
                   (call-process
                    (expand-file-name invocation-name invocation-directory)
                    nil t nil "--batch" "-Q"
                    "-l" (gdev-config-file "early-init.el")
                    "-L" (gdev-config-file "lisp")
                    "--eval" "(setq load-prefer-newer t)"
                    "--eval" "(progn (require 'package) (package-activate-all))"
                    "-l" "gdev-core"
                    "--eval"
                    (prin1-to-string
                     '(progn
                        (let ((use-package-ensure-function #'ignore))
                          (load (gdev-config-file "modules/emacs/undo/config.el") nil t t))
                        (require 'undo-fu-session)
                        (let* ((directory (getenv "GDEV_TEST_SECRET_PROJECT"))
                               (temporary-file-directory (expand-file-name "altro-temporaneo/" directory))
                               (small-temporary-file-directory nil)
                               (undo-fu-session-ignore-temp-files nil)
                               (secret (expand-file-name ".env" directory))
                               (case-alias (expand-file-name ".ENV" directory))
                               (alias (expand-file-name "configurazione" directory))
                               (normal (expand-file-name "normale.txt" directory))
                               (backup-dir (gdev-state-file "backups/"))
                               (undo-saved nil)
                               (undo-fu-session-storage-write-functions
                                (list (lambda (file &rest _) (push file undo-saved) t))))
                          (write-region "FAKE_TOKEN=demo\n" nil secret nil 'silent)
                          (write-region "Testo ordinario\n" nil normal nil 'silent)
                          (make-symbolic-link secret alias)
                          (dolist (file (append (when (file-name-case-insensitive-p secret)
                                                 (list case-alias))
                                               (list alias normal)))
                            (with-current-buffer (find-file-noselect file)
                              (cl-assert (equal buffer-file-name file))
                              (buffer-enable-undo)
                              (erase-buffer) (insert "Contenuto aggiornato\n")
                              (save-buffer)
                              (undo-fu-session--save-impl)
                              (kill-buffer (current-buffer))))
                          (cl-assert (equal undo-saved (list normal)))
                          (let ((copies (directory-files backup-dir t directory-files-no-dot-files-regexp)))
                            (cl-assert (= (length copies) 1))
                            (cl-assert (equal (gdev-read-file-contents (car copies)) "Testo ordinario\n"))))
                        (kill-emacs 0))))))
              (ert-info ((buffer-string))
                (should (eql status 0))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-core-backups-keep-all-file-protections-after-load ()
  "Il nucleo esclude segreti e file remoti, mantenendo i backup ordinari."
  (let* ((directory (make-temp-file "gdev-test-backup-" t))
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
                    "--eval" "(setq load-prefer-newer t)"
                    "--eval" "(progn (require 'package) (package-activate-all))"
                    "-l" "gdev-core"
                    "--eval"
                    (prin1-to-string
                     '(progn
                        ;; Non usare /tmp: Emacs esclude già i file temporanei.
                        (cl-assert (funcall backup-enable-predicate "/progetto/main.el"))
                        (dolist (file '("/progetto/.env" "/progetto/.env.local"
                                        "/progetto/private.pem" "/progetto/.ssh/config"
                                        "/progetto/.netrc" "/progetto/.aws/credentials"
                                        "/ssh:host:/progetto/main.el"
                                        "/sudo::/etc/shadow"))
                          (cl-assert (not (funcall backup-enable-predicate file))))
                        (let ((gdev-sensitive-file-regexps '("/riservato\\'")))
                          (cl-assert (not (funcall backup-enable-predicate "/progetto/riservato"))))
                        (kill-emacs 0))))))
              (ert-info ((buffer-string))
                (should (eql status 0))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-core-compile-keeps-interactive-remote-and-unrelated-transport ()
  "Solo il comando locale non interattivo di GDev usa la pipe su macOS."
  (let ((process-connection-type t)
        (directory temporary-file-directory)
        observed)
    (with-temp-buffer
      (cl-letf (((symbol-function 'gdev-require-project-environment) #'ignore)
                ((symbol-function 'compilation-start)
                 (lambda (&rest args)
                   (apply #'gdev--compilation-inherit-environment
                          (lambda (&rest _)
                            (push process-connection-type observed)
                            (current-buffer))
                          args))))
        (gdev-compile "true" "GDev prova locale" directory)
        (compilation-start "true")
        (gdev-compile "true" "GDev prova interattiva" directory t)
        (gdev-compile "true" "GDev prova remota" "/ssh:esempio.invalid:/tmp/")
        (should (equal (nreverse observed) (list (not gdev-macos-p) t t t)))))))

(ert-deftest gdev-test-core-recompile-preserves-an-exec-path-only-override ()
  "Il percorso locale resta nel pannello e nella ripetizione della compilazione."
  (let* ((name (generate-new-buffer-name " *gdev-test-recompile-path*"))
         (expected (cons "/progetto/strumenti" exec-path))
         (compilation-scroll-output nil)
         (compilation-ask-about-save nil)
         starts output)
    (unwind-protect
        (save-window-excursion
          (let ((compilation-start-hook
                 (list (lambda (_process) (push (copy-sequence exec-path) starts)))))
            (with-temp-buffer
              ;; Il caso regressivo non rende locale process-environment.
              (setq-local exec-path expected)
              (should-not (local-variable-p 'process-environment))
              (setq output (compilation-start "exit 0" nil (lambda (_) name))))
            (dotimes (attempt 2)
              (with-current-buffer output
                (should (local-variable-p 'exec-path))
                (should (equal exec-path expected))
                (let ((deadline (+ (float-time) 5)))
                  (while (and (get-buffer-process output) (< (float-time) deadline))
                    (accept-process-output nil 0.02)))
                (should-not (get-buffer-process output))
                (when (zerop attempt) (recompile)))))
          (should (= (length starts) 2))
          (should (equal starts (list expected expected))))
      (when (buffer-live-p output)
        (when-let* ((process (get-buffer-process output))) (delete-process process))
        (kill-buffer output)))))

(ert-deftest gdev-test-core-session-drafts-respect-sensitive-files-and-updated-rules ()
  "Checkpoint, cache e uscita proteggono i segreti senza perdere le altre bozze."
  (require 'gdev-workspaces)
  (require 'gdev-commands)
  (let* ((gdev-state-directory (file-name-as-directory (make-temp-file "gdev-test-segreti-" t)))
         (gdev-workspaces--session-active nil)
         (gdev-workspaces--generation nil)
         (gdev-workspaces--checkpoint-signature nil)
         (gdev-workspaces--checkpoint-file nil)
         (gdev-workspaces--checkpoint-cache nil)
         (gdev-sensitive-file-regexps (copy-sequence gdev-sensitive-file-regexps))
         (gdev-drafts-hot-exit t)
         (kill-emacs-query-functions nil)
         (save-some-buffers-functions nil)
         (confirm-kill-processes nil)
         (normal (expand-file-name "normale.txt" gdev-state-directory))
         (secret (expand-file-name ".env" gdev-state-directory))
         (custom (expand-file-name "riservato" gdev-state-directory))
         buffers secret-buffer custom-buffer untitled untitled-key offered)
    (unwind-protect
        (gdev-test--with-layout
          (dolist (file (list normal secret custom))
            (with-temp-file file (insert "Dal disco\n"))
            (gdev-open-file file)
            (push (current-buffer) buffers)
            (insert "Modifica fittizia\n")
            (cond ((equal file secret) (setq secret-buffer (current-buffer)))
                  ((equal file custom) (setq custom-buffer (current-buffer)))))
          (gdev-new-buffer)
          (setq untitled (current-buffer)
                untitled-key (list 'bozza (buffer-name)))
          (push untitled buffers)
          (insert "Bozza senza nome")
          (gdev-workspaces-checkpoint)
          (let ((drafts (plist-get (gdev-workspaces--read) :drafts)))
            (should-not (assoc secret drafts))
            (should (assoc normal drafts))
            (should (assoc custom drafts))
            (should (assoc untitled-key drafts)))
          (should (gethash custom-buffer gdev-workspaces--checkpoint-cache))
          ;; Una regola aggiunta dopo il primo checkpoint invalida anche la cache.
          (push "/riservato\\'" gdev-sensitive-file-regexps)
          (gdev-workspaces-checkpoint)
          (should-not (gethash secret-buffer gdev-workspaces--checkpoint-cache))
          (should-not (gethash custom-buffer gdev-workspaces--checkpoint-cache))
          (gdev-workspaces-save)
          (let ((drafts (plist-get (gdev-workspaces--read) :drafts)))
            (should-not (assoc secret drafts))
            (should-not (assoc custom drafts))
            (should (equal (plist-get (cdr (assoc normal drafts)) :text)
                           "Modifica fittizia\nDal disco\n"))
            (should (equal (plist-get (cdr (assoc untitled-key drafts)) :text)
                           "Bozza senza nome")))
          ;; Il testo escluso resta modificato e viene offerto al salvataggio.
          (cl-letf (((symbol-function 'save-some-buffers)
                     (lambda (_ predicate)
                       (setq offered (with-current-buffer secret-buffer (funcall predicate)))))
                    ((symbol-function 'yes-or-no-p) (lambda (_) nil))
                    ((symbol-function 'kill-emacs)
                     (lambda (&rest _) (ert-fail "L'uscita è annullata"))))
            (gdev-workspaces-quit nil))
          (should offered)
          (should (buffer-modified-p secret-buffer))
          (should (buffer-modified-p custom-buffer)))
      (dolist (buffer buffers)
        (when (buffer-live-p buffer)
          (with-current-buffer buffer (set-buffer-modified-p nil))
          (kill-buffer buffer)))
      (delete-directory gdev-state-directory t))))

(ert-deftest gdev-test-core-session-drafts-exclude-sensitive-aliases ()
  "L'apertura normale di un alias di .env non porta il testo nell'archivio."
  (require 'gdev-workspaces)
  (require 'gdev-commands)
  (let* ((gdev-state-directory (file-name-as-directory (make-temp-file "gdev-test-alias-drafts-" t)))
         (gdev-workspaces--session-active nil)
         (gdev-workspaces--generation nil)
         (gdev-workspaces--checkpoint-signature nil)
         (gdev-workspaces--checkpoint-file nil)
         (gdev-workspaces--checkpoint-cache nil)
         (gdev-drafts-hot-exit t)
         (find-file-visit-truename nil)
         (secret (expand-file-name ".env" gdev-state-directory))
         (alias (expand-file-name "configurazione" gdev-state-directory))
         (normal (expand-file-name "normale.txt" gdev-state-directory))
         buffers secret-buffer)
    (unwind-protect
        (gdev-test--with-layout
          (write-region "FAKE_TOKEN=demo\n" nil secret nil 'silent)
          (write-region "Testo ordinario\n" nil normal nil 'silent)
          (make-symbolic-link secret alias)
          (dolist (file (list alias normal))
            (gdev-open-file file)
            (push (current-buffer) buffers)
            (should (equal buffer-file-name file))
            (insert "Modifica\n")
            (when (equal file alias) (setq secret-buffer (current-buffer))))
          (gdev-workspaces-checkpoint)
          (should-not (gethash secret-buffer gdev-workspaces--checkpoint-cache))
          (gdev-workspaces-save)
          (let ((drafts (plist-get (gdev-workspaces--read) :drafts)))
            (should-not (assoc alias drafts))
            (should-not (assoc secret drafts))
            (should (assoc normal drafts)))
          (should (buffer-modified-p secret-buffer))
          (when (file-name-case-insensitive-p secret)
            ;; Chiudi il primo nome: l'apertura di .ENV deve visitare il suo
            ;; percorso, senza riusare un buffer già classificato come segreto.
            (with-current-buffer secret-buffer (set-buffer-modified-p nil))
            (kill-buffer secret-buffer)
            (let ((case-alias (expand-file-name ".ENV" gdev-state-directory)))
              (gdev-open-file case-alias)
              (push (current-buffer) buffers)
              (should (equal buffer-file-name case-alias))
              (insert "Modifica tramite alias maiuscolo\n")
              (gdev-workspaces-checkpoint)
              (should-not (assoc case-alias (plist-get (gdev-workspaces--read) :drafts)))
              (should (buffer-modified-p)))))
      (dolist (buffer buffers)
        (when (buffer-live-p buffer)
          (with-current-buffer buffer (set-buffer-modified-p nil))
          (kill-buffer buffer)))
      (delete-directory gdev-state-directory t))))

(ert-deftest gdev-test-native-check-isolates-profile-and-requires-positive-native-receipt ()
  "Un figlio con uscita zero non basta se il nucleo non risulta nativo."
  (require 'gdev-native-check)
  (let ((original-state gdev-state-directory)
        (original-private gdev-user-directory)
        (original-caches (copy-sequence (bound-and-true-p native-comp-eln-load-path)))
        (gdev-modules '((:emacs undo)))
        temporary-state)
    (let ((result
           (gdev-native-check-run
            (lambda (_program &rest _arguments)
              (setq temporary-state (getenv "GDEV_STATE_DIR"))
              (should-not (equal temporary-state original-state))
              (should-not (equal (getenv "GDEV_USER_DIR") original-private))
              (should-not (getenv "GDEV_PROFILE"))
              (should (equal (json-parse-string (getenv "GDEV_NATIVE_CHECK_CACHES") :array-type 'list)
                             original-caches))
              (let ((selection (read (gdev-read-file-contents
                                      (expand-file-name "init.el" (getenv "GDEV_USER_DIR"))))))
                (should (equal selection '(setq gdev-modules '((:emacs undo))))))
              (with-temp-file (getenv "GDEV_NATIVE_CHECK_RESULT")
                (insert "{\"ok\":true,\"native\":false,\"modules\":1}"))
              0))))
      (should-not (plist-get result :ok))
      (should (eql (plist-get result :status) 0))
      (should (numberp (plist-get result :seconds)))
      (should-not (file-exists-p temporary-state))
      (should (equal gdev-state-directory original-state))
      (should (equal (bound-and-true-p native-comp-eln-load-path) original-caches))
      (should (equal gdev-user-directory original-private)))))

(ert-deftest gdev-test-native-check-preserves-public-flags-and-excludes-private-initialization ()
  "Moduli privati validi non vengono caricati senza il loro init personale."
  (require 'gdev-native-check)
  (let* ((directory (make-temp-file "gdev-native-private-" t))
         (gdev-user-directory (expand-file-name "utente/" directory))
         (module (expand-file-name "modules/tools/reviewfixture/config.el" gdev-user-directory))
         (public '(:editor format +onsave))
         (private '(:tools reviewfixture)))
    (unwind-protect
        (progn
          (make-directory (file-name-directory module) t)
          (with-temp-file (expand-file-name "init.el" gdev-user-directory)
            (insert "(defun reviewfixture-init-command () t)\n"))
          (with-temp-file module (insert "(reviewfixture-init-command)\n"))
          (dolist (entries (list (list public private) (list private)))
            (let* ((gdev-modules entries)
                   (expected (when (member public entries) (list public)))
                   (result
                    (gdev-native-check-run
                     (lambda (&rest _)
                       (let* ((profile (getenv "GDEV_USER_DIR"))
                              (selection (read (gdev-read-file-contents (expand-file-name "init.el" profile)))))
                         (should (equal selection (list 'setq 'gdev-modules (list 'quote expected))))
                         (should-not (file-exists-p (expand-file-name "modules" profile))))
                       (with-temp-file (getenv "GDEV_NATIVE_CHECK_RESULT")
                         (insert (format "{\"ok\":true,\"native\":true,\"modules\":%d}" (length expected))))
                       0))))
              (should (plist-get result :ok))
              (should (equal (plist-get result :scope) "public-distribution"))
              (should (equal (append (plist-get result :private_modules) nil) '("tools/reviewfixture")))
              (should (= (plist-get result :modules) (length expected))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-excludes-effective-private-overrides-and-rejects-missing-modules ()
  "Conta il sorgente effettivo; un nome pubblico non rende pubblico un override."
  (require 'gdev-native-check)
  (let* ((directory (make-temp-file "gdev-native-override-" t))
         (source (expand-file-name "outside-format.el" directory))
         (resolver (symbol-function 'gdev-module-file))
         (gdev-modules '((:editor format +onsave)))
         called)
    (unwind-protect
        (progn
          (with-temp-file source (insert "(private-init-function)\n"))
          (cl-letf (((symbol-function 'gdev-module-file)
                     (lambda (category module &optional extension)
                       (if (eq module 'format) source
                         (funcall resolver category module extension)))))
            (let ((selection (gdev-native-check--selection)))
              (should-not (plist-get selection :public))
              (should (equal (plist-get selection :private) '("editor/format")))))
          (let ((gdev-modules '((:tools missing-native-review-fixture))))
            (should-error (gdev-native-check-run (lambda (&rest _) (setq called t) 0)))
            (should-not called)))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-rejects-real-bytecode-fallback ()
  "L'avvio batch vero fallisce la verifica se la cache consegnata è vuota."
  (require 'gdev-native-check)
  (let* ((gdev-state-directory (file-name-as-directory (make-temp-file "gdev-native-empty-" t)))
         ;; Il verificatore usa i percorsi effettivi del compilatore. Una
         ;; cartella di stato diversa non svuota una cache già consegnata.
         (native-comp-eln-load-path (list (expand-file-name "eln-cache/" gdev-state-directory)))
         (gdev-modules nil))
    (unwind-protect
        (with-temp-buffer
          (let ((result (gdev-native-check-run
                         (lambda (program &rest arguments)
                           (apply #'call-process program nil t nil arguments)))))
            (ert-info ((format "%s\n%S" (buffer-string) result))
              (should (equal (append (plist-get result :cache_paths) nil) native-comp-eln-load-path))
              (should-not (plist-get result :ok))
              (should (eql (plist-get result :status) 1))
              (should (equal (plist-get result :reason)
                             "Il nucleo non è stato caricato dalla cache nativa")))))
      (delete-directory gdev-state-directory t))))

(defun gdev-test-native-check--cache-files (directory)
  "Descrivi contenuti e inode ELN di DIRECTORY, senza leggere le cache esterne."
  (when (file-directory-p directory)
    (mapcar (lambda (file)
              (let ((attributes (file-attributes file)))
                (list file (file-attribute-inode-number attributes)
                      (file-attribute-modification-time attributes)
                      (with-temp-buffer
                        (insert-file-contents-literally file)
                        (secure-hash 'sha256 (current-buffer))))))
            (sort (directory-files-recursively directory "\\.eln\\'") #'string<))))

(ert-deftest gdev-test-native-check-uses-effective-caches-and-keeps-child-writes-isolated ()
  "Il nucleo ELN reale si carica da cache personalizzate senza riscrivere gli input."
  (skip-unless (and (fboundp 'native-comp-available-p) (native-comp-available-p)))
  (require 'gdev-native-check)
  (let* ((directory (make-temp-file "gdev-native-cache-paths-" t))
         (checkout (expand-file-name "checkout/" directory))
         (original-root gdev-config-directory)
         (original-paths (copy-sequence native-comp-eln-load-path))
         (default-state (expand-file-name "state/" directory))
         (gdev-modules nil)
         (native-comp-always-compile t))
    (unwind-protect
        (progn
          (make-directory (expand-file-name "lisp/" checkout) t)
          (make-directory (expand-file-name "bin/" checkout))
          (dolist (file '("early-init.el" "init.el" "bin/gdev-startup-check.el"))
            (copy-file (expand-file-name file original-root) (expand-file-name file checkout)))
          (dolist (file (directory-files (expand-file-name "lisp/" original-root) t "\\.el\\'"))
            (copy-file file (expand-file-name (file-name-nondirectory file)
                                             (expand-file-name "lisp/" checkout))))
          ;; Solo i sorgenti che si compilano sono copie scrivibili. Moduli,
          ;; dipendenze e risorse restano gli input locali della distribuzione.
          (dolist (name '("modules" "vendor" "icons" "templates"))
            (make-symbolic-link (expand-file-name name original-root) (expand-file-name name checkout)))
          (let* ((gdev-config-directory checkout)
                 (gdev-state-directory default-state)
                 (core (expand-file-name "lisp/gdev-core.el" checkout)))
            (should (byte-compile-file core))
            ;; La prima prova deve riuscire senza avere già un ELN nella cache
            ;; predefinita: altrimenti il fallback nasconderebbe il difetto.
            (dolist (kind '(custom default))
              (let* ((cache (expand-file-name (if (eq kind 'custom) "cache personalizzata è/" "state/eln-cache/") directory))
                     (native-comp-eln-load-path (cons cache original-paths))
                     (paths-before (copy-sequence native-comp-eln-load-path))
                     (compiled (native-compile core))
                     (before (gdev-test-native-check--cache-files cache))
                     (probe (expand-file-name (format "probe-%s.eld" kind) directory))
                     temporary-state)
                (should (file-in-directory-p compiled cache))
                (with-temp-buffer
                  (let* ((result
                          (gdev-native-check-run
                           (lambda (program &rest arguments)
                             (setq temporary-state (getenv "GDEV_STATE_DIR"))
                             (let* ((position (cl-position "--eval" arguments :test #'equal))
                                    (observe
                                     `(progn
                                        (defvar gdev-native-cache-test-observed nil)
                                        (add-hook
                                         'after-load-functions
                                         (lambda (_file)
                                           (when (and (not gdev-native-cache-test-observed)
                                                      (featurep 'gdev-core))
                                             (setq gdev-native-cache-test-observed t)
                                             (let ((source (expand-file-name "child-cache-probe.el" user-emacs-directory)))
                                               (with-temp-file source
                                                 (insert ";;; -*- lexical-binding: t; -*-\n(defun gdev-native-child-cache-probe () t)\n"))
                                               (let ((written (native-compile source)))
                                                 ;; Il percorso mantiene attivi anche i
                                                 ;; trampolini richiesti dall'advice.
                                                 (advice-add 'abs :before #'ignore)
                                                 (with-temp-file ,probe
                                                   (prin1 (list :paths native-comp-eln-load-path :written written
                                                                :written_exists (file-regular-p written))
                                                          (current-buffer)))))))))))
                               (apply #'call-process program nil (list t t) nil
                                      (append (cl-subseq arguments 0 position)
                                              (list "--eval" (prin1-to-string observe))
                                              (nthcdr position arguments)))))))
                         (observed (with-temp-buffer (insert-file-contents probe) (read (current-buffer))))
                         (temporary-cache (car (plist-get observed :paths))))
                    (ert-info ((format "%s\n%S" (buffer-string) result))
                      (should (plist-get result :ok))
                      (should (plist-get result :native)))
                    (should (equal (append (plist-get result :cache_paths) nil) paths-before))
                    (should (equal native-comp-eln-load-path paths-before))
                    (should (equal temporary-cache (expand-file-name "eln-cache/" temporary-state)))
                    (should (equal cache (cadr (plist-get observed :paths))))
                    (should (plist-get observed :written_exists))
                    (should (string-prefix-p (file-name-as-directory (file-truename temporary-cache))
                                             (file-truename (plist-get observed :written))))
                    (should-not (file-exists-p temporary-state))
                    (should-not (file-exists-p (plist-get observed :written)))
                    (should (equal before (gdev-test-native-check--cache-files cache)))))))
            ;; Una cache effettiva vuota deve fallire anche se quella
            ;; predefinita contiene ancora il precedente ELN valido.
            (let ((native-comp-eln-load-path (cons (expand-file-name "missing/" directory) original-paths)))
              (with-temp-buffer
                (let ((result (gdev-native-check-run
                               (lambda (program &rest arguments)
                                 (apply #'call-process program nil (list t t) nil arguments)))))
                  (ert-info ((format "%s\n%S" (buffer-string) result))
                    (should-not (plist-get result :ok))
                    (should-not (plist-get result :native))
                    (should (eql (plist-get result :status) 1))))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-rejects-missing-receipts-and-failed-children ()
  "L'uscita e il riscontro devono entrambi attestare una verifica riuscita."
  (require 'gdev-native-check)
  (let ((gdev-modules nil) temporary-state)
    (dolist (scenario '(missing failed))
      (let ((result
             (gdev-native-check-run
              (lambda (&rest _)
                (setq temporary-state (getenv "GDEV_STATE_DIR"))
                (if (eq scenario 'missing) 0
                  (with-temp-file (getenv "GDEV_NATIVE_CHECK_RESULT")
                    (insert "{\"ok\":true,\"native\":true,\"modules\":0}"))
                  7)))))
        (should-not (plist-get result :ok))
        (should-not (file-exists-p temporary-state))))
    (should-error
     (gdev-native-check-run
      (lambda (&rest _)
        (setq temporary-state (getenv "GDEV_STATE_DIR"))
        (error "Errore prima del riscontro"))))
    (should-not (file-exists-p temporary-state))))

(ert-deftest gdev-test-native-check-timeout-stops-the-child-and-cleans-profile ()
  "Il limite della verifica chiude il figlio prima di rimuovere lo stato."
  (require 'gdev-native-check)
  (require 'gdev-cli)
  (skip-unless (executable-find "sh"))
  (let* ((directory (make-temp-file "gdev-native-timeout-" t))
         (executable (expand-file-name "emacs-fake" directory))
         (pid-file (expand-file-name "pid" directory))
         (invocation-directory directory)
         (invocation-name "emacs-fake")
         (process-environment (copy-sequence process-environment))
         ;; Il primo avvio della shell può superare 200 ms sotto carico.
         (gdev-native-check--timeout 1.5)
         (gdev-modules nil)
         temporary-state)
    (unwind-protect
        (progn
          (with-temp-file executable
            (insert "#!/bin/sh\nprintf '%s' $$ > \"$GDEV_NATIVE_TEST_PID_FILE\"\nsleep 60\n"))
          (set-file-modes executable #o700)
          (setenv "GDEV_NATIVE_TEST_PID_FILE" pid-file)
          (dolist (function '(gdev-native-check-run gdev-native-prepare-run))
            ;; Ogni figlio deve lasciare una prova di avvio distinta.
            (when (file-exists-p pid-file) (delete-file pid-file))
            (with-temp-buffer
              (should-error
               (funcall function
                        (lambda (program &rest arguments)
                          (setq temporary-state (getenv "GDEV_STATE_DIR"))
                          (apply #'gdev-cli--run program arguments)))))
            (should (file-regular-p pid-file))
            (should-not (process-attributes (string-to-number (gdev-read-file-contents pid-file))))
            (should-not (file-exists-p temporary-state))))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-preparation-persists-support-and-protects-native-calls ()
  "Il supporto consegnato evita compilazione all'avvio e protegge chiamate ELN."
  (skip-unless (and (fboundp 'native-comp-available-p) (native-comp-available-p)))
  (require 'gdev-native-check)
  (let* ((directory (make-temp-file "gdev-native-support-" t))
         (checkout (expand-file-name "checkout/" directory))
         (original-root gdev-config-directory)
         (cache (expand-file-name "cache consegnata è/" directory))
         ;; Il caso deve generare il supporto, senza riusare un ponte
         ;; legittimamente disponibile nelle cache ereditate dal processo.
         (native-comp-eln-load-path (list cache))
         (native-comp-enable-subr-trampolines t)
         (native-comp-compiler-options '("-fno-fast-math"))
         (process-environment (copy-sequence process-environment))
         (gdev-modules nil)
         (probe (expand-file-name "lisp/gdev-native-support-probe.el" checkout))
         (observed (expand-file-name "observed.eld" directory)))
    (unwind-protect
        (progn
          (dolist (name '("lisp" "bin" "user/modules/lang/fixture" "user/snippets" "state"))
            (make-directory (expand-file-name name checkout) t))
          (dolist (file '("early-init.el" "init.el" "bin/gdev-startup-check.el"))
            (copy-file (expand-file-name file original-root) (expand-file-name file checkout)))
          (dolist (file (directory-files (expand-file-name "lisp/" original-root) t "\\.el\\'"))
            (copy-file file (expand-file-name (file-name-nondirectory file)
                                             (expand-file-name "lisp/" checkout))))
          (dolist (name '("modules" "vendor" "icons" "templates"))
            (make-symbolic-link (expand-file-name name original-root) (expand-file-name name checkout)))
          (with-temp-file probe
            (insert ";;; -*- lexical-binding: t; -*-\n(defun gdev-native-support-probe (buffer) (kill-buffer buffer))\n"))
          (with-temp-file (expand-file-name "user/modules/lang/fixture/config.el" checkout)
            (insert ";;; -*- lexical-binding: t; -*-\n"))
          (with-temp-file (expand-file-name "user/init.el" checkout) (insert "(setq gdev-modules nil)\n"))
          (setenv "GDEV_STATE_DIR" (expand-file-name "state/" checkout))
          (setenv "GDEV_USER_DIR" (expand-file-name "user/" checkout))
          (setenv "GDEV_PROFILE" nil)
          (let* ((gdev-config-directory checkout)
                 (core (expand-file-name "lisp/gdev-core.el" checkout))
                 (program (expand-file-name invocation-name invocation-directory)))
            ;; Compila prima la chiamata diretta in un processo senza advice:
            ;; compilarla dopo la preparazione potrebbe nasconderne l'assenza.
            (with-temp-buffer
              (should
               (zerop
                (call-process
                 program nil (list t t) nil "--batch" "-Q" "-l" (expand-file-name "early-init.el" checkout)
                 "--eval"
                 (prin1-to-string
                  `(progn
                     (setq native-comp-eln-load-path ',native-comp-eln-load-path)
                     (require 'package) (package-initialize)
                     (require 'gdev-modules) (require 'comp)
                     (when (advice-member-p #'gdev-auto-modules--kill 'kill-buffer)
                       (error "Il compilatore non è isolato"))
                     (unless (byte-compile-file ,core) (error "Compilazione bytecode fallita"))
                     (unless (byte-compile-file ,probe) (error "Compilazione chiamante fallita"))
                     (native-compile ,core) (native-compile ,probe)))))))
            (should-not (directory-files-recursively cache "kill_buffer.*\\.eln\\'"))
            (let* ((result (gdev-native-prepare-run
                            (lambda (executable &rest arguments)
                              (apply #'call-process executable nil (list t t) nil arguments))))
                   (support (directory-files-recursively cache "kill_buffer.*\\.eln\\'"))
                   (before (mapcar (lambda (file) (assoc file (gdev-test-native-check--cache-files cache))) support)))
              (should (plist-get result :ok))
              (should (equal (append (plist-get result :cache_paths) nil) native-comp-eln-load-path))
              (should (equal (append (plist-get result :support_files) nil) support))
              (should (= (length support) 1))
              ;; L'avvio ordinario deve consumare il supporto senza ricompilarlo.
              (with-temp-buffer
                (let ((status
                       (call-process
                        program nil (list t t) nil "--batch" "-Q" "-l" (expand-file-name "early-init.el" checkout)
                        "--eval"
                        (prin1-to-string
                         `(progn
                            (setq native-comp-eln-load-path ',native-comp-eln-load-path)
                            (require 'package) (package-initialize)
                            (require 'comp)
                            (advice-add 'comp-trampoline-compile :around
                                        (lambda (original target)
                                          (when (eq target 'kill-buffer)
                                            (error "Ricompilazione sincrona di kill-buffer"))
                                          (funcall original target)))))
                        "-l" (expand-file-name "init.el" checkout)
                        "--eval"
                        (prin1-to-string
                         `(progn
                            (load ,(file-name-sans-extension probe) nil t)
                            (unless (and (subr-native-elisp-p (symbol-function 'gdev-core--restore-gc))
                                         (subr-native-elisp-p (symbol-function 'gdev-native-support-probe)))
                              (error "Il codice osservato non è nativo"))
                            (let* ((buffer (generate-new-buffer " *native support*"))
                                   (lease (gdev-auto-modules-acquire :lang 'fixture buffer)))
                              (with-current-buffer buffer
                                (setq gdev-auto-modules--lease lease
                                      kill-buffer-query-functions (list (lambda () nil))))
                              (when (gdev-native-support-probe buffer) (error "Annullamento ignorato"))
                              (unless (and (buffer-live-p buffer) (aref lease 3))
                                (error "La concessione è stata ritirata prematuramente"))
                              (with-current-buffer buffer (setq kill-buffer-query-functions nil))
                              (unless (gdev-native-support-probe buffer) (error "Chiusura fallita"))
                              (when (or (buffer-live-p buffer) (aref lease 3))
                                (error "L'advice non ha rilasciato il documento")))
                            (with-temp-file ,observed (insert "ok\n")))))))
                  (ert-info ((buffer-string)) (should (zerop status)))))
              (should (equal (gdev-read-file-contents observed) "ok\n"))
              (should (equal before
                             (mapcar (lambda (file) (assoc file (gdev-test-native-check--cache-files cache))) support))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-preparation-rejects-absent-failed-and-invalid-receipts ()
  "La preparazione fallisce se figlio e riscontro non concordano sul successo."
  (require 'gdev-native-check)
  (let ((gdev-modules nil) temporary-state)
    (dolist (scenario '(missing failed negative unsupported disappeared malformed))
      (if (eq scenario 'malformed)
          (should-error
           (gdev-native-prepare-run
            (lambda (&rest _)
              (setq temporary-state (getenv "GDEV_STATE_DIR"))
              (with-temp-file (getenv "GDEV_NATIVE_PREPARE_RESULT") (insert "invalid json"))
              0)))
        (let ((result
               (gdev-native-prepare-run
                (lambda (&rest _)
                  (setq temporary-state (getenv "GDEV_STATE_DIR"))
                  (unless (eq scenario 'missing)
                    (with-temp-file (getenv "GDEV_NATIVE_PREPARE_RESULT")
                      (insert (pcase scenario
                                ('negative "{\"ok\":false,\"reason\":\"rifiutato\"}")
                                ('disappeared "{\"ok\":true,\"support_files\":[\"/missing/native-support.eln\"]}")
                                (_ "{\"ok\":true,\"support_files\":[]}")))))
                  (if (eq scenario 'failed) 7 0)))))
          (should-not (plist-get result :ok))
          (should (numberp (plist-get result :seconds)))))
      (should-not (file-exists-p temporary-state)))
    (should
     (eq 'quit
         (condition-case nil
             (gdev-native-prepare-run
              (lambda (&rest _) (setq temporary-state (getenv "GDEV_STATE_DIR")) (signal 'quit nil)))
           (quit 'quit))))
    (should-not (file-exists-p temporary-state))))

(ert-deftest gdev-test-native-check-preparation-requires-a-delivered-writable-cache ()
  "Il worker non può ripiegare su una cache temporanea che andrebbe perduta."
  (skip-unless (and (fboundp 'native-comp-available-p) (native-comp-available-p)))
  (require 'gdev-native-check)
  (let ((native-comp-eln-load-path nil) (gdev-modules nil))
    (with-temp-buffer
      (let ((result (gdev-native-prepare-run
                     (lambda (program &rest arguments)
                       (apply #'call-process program nil (list t t) nil arguments)))))
        (ert-info ((buffer-string))
          (should-not (plist-get result :ok))
          (should (equal (plist-get result :reason) "Nessuna cache nativa consegnata è scrivibile")))))))

(ert-deftest gdev-test-native-check-preparation-preserves-custom-target-and-rejects-disabled-support ()
  "Destinazione esplicita e opzioni sopravvivono al worker senza init privato."
  (skip-unless (and (fboundp 'native-comp-available-p) (native-comp-available-p)))
  (require 'gdev-native-check)
  (let* ((directory (make-temp-file "gdev-native-custom-support-" t))
         (target (expand-file-name "supporto/consegnato è/" directory))
         (gdev-user-directory (expand-file-name "private/" directory))
         (native-comp-eln-load-path nil)
         (native-comp-compiler-options '("-fno-fast-math"))
         (gdev-modules nil)
         temporary-state)
    (unwind-protect
        (progn
          (make-directory gdev-user-directory t)
          (with-temp-file (expand-file-name "init.el" gdev-user-directory)
            (insert "(error \"La preparazione non deve eseguire init privato\")\n"))
          (let* ((native-comp-enable-subr-trampolines target)
                 (result
                  (with-temp-buffer
                    (gdev-native-prepare-run
                     (lambda (program &rest arguments)
                       (setq temporary-state (getenv "GDEV_STATE_DIR"))
                       (let ((position (cl-position "--eval" arguments :test #'equal)))
                         (apply #'call-process program nil (list t t) nil
                                (append
                                 (cl-subseq arguments 0 position)
                                 (list "--eval"
                                       (prin1-to-string
                                        `(add-hook 'after-load-functions
                                                   (lambda (_)
                                                     (when (featurep 'gdev-auto-modules)
                                                       (unless (and (equal native-comp-enable-subr-trampolines ,target)
                                                                    (equal native-comp-compiler-options '("-fno-fast-math"))
                                                                    (null native-comp-eln-load-path))
                                                         (error "Opzioni del compilatore perse")))))))
                                 (nthcdr position arguments)))))))))
            (should (plist-get result :ok))
            (should-not (file-exists-p temporary-state))
            (should (= 1 (length (plist-get result :support_files))))
            (dolist (file (append (plist-get result :support_files) nil))
              (should (file-regular-p file))
              (should (gdev-file-equal-p (file-name-directory file) target))))
          (let ((native-comp-enable-subr-trampolines nil))
            (with-temp-buffer
              (let ((result (gdev-native-prepare-run
                             (lambda (program &rest arguments)
                               (apply #'call-process program nil (list t t) nil arguments)))))
                (should-not (plist-get result :ok))
                (should (equal (plist-get result :reason)
                               "I trampolini nativi sono disabilitati nella configurazione"))))))
      (delete-directory directory t))))

(ert-deftest gdev-test-native-check-cli-prepares-before-verification-and-stops-on-failure ()
  "La CLI pubblica tre fasi ordinate e non verifica un supporto fallito."
  (skip-unless (and (fboundp 'native-comp-available-p) (native-comp-available-p)))
  (require 'gdev-cli)
  (require 'gdev-native-check)
  (require 'comp)
  (let ((comp-files-queue nil)
        (comp-async-compilations (make-hash-table :test #'equal))
        phases success)
    (cl-letf (((symbol-function 'gdev-cli--compile-files) (lambda (&rest _) nil))
              ((symbol-function 'native-compile-async) (lambda (&rest _) (push 'compile phases)))
              ((symbol-function 'gdev-native-prepare-run)
               (lambda (_) (push 'prepare phases) (list :ok success :seconds 0.01)))
              ((symbol-function 'gdev-native-check-run)
               (lambda (_) (push 'verify phases) '(:ok t :seconds 0.01 :modules 0)))
              ((symbol-function 'gdev-cli--say) #'ignore)
              ((symbol-function 'gdev-cli--step) #'ignore))
      (should (= 1 (gdev-cli--native nil 1)))
      (should (equal (reverse phases) '(compile prepare)))
      (setq phases nil success t)
      (should (= 0 (gdev-cli--native nil 1)))
      (should (equal (reverse phases) '(compile prepare verify))))))

(provide 'gdev-core-paths-test)
;;; gdev-core-paths-test.el ends here
