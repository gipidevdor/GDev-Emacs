;;; gdev-native-check.el --- Verifica del codice nativo prodotto -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs. I termini completi sono in LICENSE.

;;; Commentary:

;; Un nuovo processo carica early-init.el e init.el con i moduli distribuiti
;; selezionati. Le estensioni private restano compilate, ma non vengono
;; caricate senza le definizioni della loro configurazione personale.
;; Una preparazione esplicita persiste il supporto delle chiamate native.
;; La verifica successiva legge gli oggetti dai percorsi appena compilati;
;; i suoi eventuali oggetti nuovi restano nel profilo temporaneo.
;; Nessuna fase copia gli input o sostituisce le verifiche del loader.

;;; Code:

(require 'gdev-lib)
(require 'gdev-modules)

(defvar package-user-dir)
(defvar native-comp-eln-load-path)
(defvar gdev-user-directory)
(defvar gdev-state-directory)
(defvar gdev-native-check--timeout 60
  "Durata massima, in secondi, di ogni processo di preparazione o verifica.")

(defun gdev-native-check--selection ()
  "Separa i moduli distribuiti effettivi dalle estensioni private selezionate."
  (let (public private)
    (dolist (entry gdev-modules)
      (let ((source (gdev-module-file (car entry) (cadr entry) ".el")))
        (unless (file-regular-p source)
          (error "Modulo selezionato non disponibile: %s/%s" (car entry) (cadr entry)))
        (if (and (not (gdev-private-module-file-p source))
                 (gdev-file-in-directory-p source (gdev-config-file "modules/")))
            (push entry public)
          (push (format "%s/%s" (string-remove-prefix ":" (symbol-name (car entry)))
                        (cadr entry)) private))))
    (list :public (nreverse public) :private (nreverse private))))

(defun gdev-native-prepare-run (runner)
  "Prepara il supporto nativo dell'inizializzatore pubblico con RUNNER.
Un processo nuovo usa le cache effettive del compilatore come destinazioni
scrivibili. Il profilo è isolato; configurazione e moduli privati non si
eseguono. RUNNER ha lo stesso contratto di `gdev-native-check-run'.
Restituisce esito, durata e percorsi, distinti dalla verifica in sola lettura."
  (let* ((selection (gdev-native-check--selection))
         (directory (make-temp-file "gdev-native-prepare-" t))
         (private (expand-file-name "configurazione/" directory))
         (state (expand-file-name "stato/" directory))
         (receipt (expand-file-name "riscontro.json" directory))
         (cache-paths (copy-sequence (bound-and-true-p native-comp-eln-load-path)))
         (options (cl-loop for name in '(native-comp-enable-subr-trampolines
                                        native-comp-never-optimize-functions
                                        native-comp-compiler-options native-comp-driver-options
                                        native-comp-speed native-comp-debug native-comp-safety)
                           when (boundp name) collect (cons name (symbol-value name))))
         (process-environment (copy-sequence process-environment))
         (start (float-time))
         status result)
    (unwind-protect
        (progn
          (make-directory private t)
          (setenv "GDEV_PROFILE" nil)
          (setenv "GDEV_STATE_DIR" state)
          (setenv "GDEV_USER_DIR" private)
          (setenv "GDEV_NATIVE_PREPARE_RESULT" receipt)
          (setq status
                (with-timeout (gdev-native-check--timeout
                               (error "Tempo scaduto durante la preparazione del supporto nativo"))
                  (funcall
                   runner (expand-file-name invocation-name invocation-directory)
                   "--batch" "-Q" "-l" (gdev-config-file "early-init.el")
                   "--eval"
                   (prin1-to-string
                    `(let (report)
                       (condition-case err
                           (progn
                             ;; Nessuna cache temporanea davanti agli input:
                             ;; il supporto prodotto deve restare consegnabile.
                             (setq native-comp-eln-load-path ',cache-paths
                                   gdev-modules ',(plist-get selection :public))
                             (require 'seq)
                             (dolist (option ',options) (set (car option) (cdr option)))
                             (unless native-comp-enable-subr-trampolines
                               (error "I trampolini nativi sono disabilitati nella configurazione"))
                             (let ((destinations
                                    (if (stringp native-comp-enable-subr-trampolines)
                                        (let ((path (expand-file-name native-comp-enable-subr-trampolines
                                                                      invocation-directory)))
                                          (make-directory path t)
                                          (list path))
                                      native-comp-eln-load-path)))
                               (unless (seq-some (lambda (path)
                                                   (file-writable-p (expand-file-name path invocation-directory)))
                                                 destinations)
                                 (error "Nessuna cache nativa consegnata è scrivibile")))
                             (push ,package-user-dir package-directory-list)
                             (require 'package)
                             (package-initialize)
                             (require 'gdev-modules)
                             ;; È il percorso applicativo reale: l'advice di
                             ;; kill-buffer fa generare il supporto a Emacs.
                             (gdev-auto-modules-initialize)
                             (let* ((roots
                                     (if (stringp native-comp-enable-subr-trampolines)
                                         (list (expand-file-name native-comp-enable-subr-trampolines
                                                                 invocation-directory))
                                       (mapcar (lambda (path)
                                                 (expand-file-name comp-native-version-dir
                                                                   (expand-file-name path invocation-directory)))
                                               native-comp-eln-load-path)))
                                    ;; Formato ELN di Emacs 30+: solo l'ABI
                                    ;; corrente, mai oggetti di versioni vecchie.
                                    (support
                                     (cl-loop for root in roots
                                              when (file-directory-p root)
                                              append (seq-filter
                                                      #'file-regular-p
                                                      (directory-files
                                                       root t
                                                       "\\`subr--trampoline-[[:xdigit:]]+_kill_buffer_[0-9]+\\.eln\\'")))))
                               (unless (and support (advice-member-p #'gdev-auto-modules--kill 'kill-buffer))
                                 (error "Il supporto nativo di kill-buffer non è persistito nella cache consegnata"))
                               (setq report (list :ok t :support_files (vconcat support)))))
                         (error (setq report (list :ok :false :reason (error-message-string err)))))
                       (let ((coding-system-for-write 'utf-8-unix))
                         (with-temp-file (getenv "GDEV_NATIVE_PREPARE_RESULT")
                           (insert (decode-coding-string
                                    (json-serialize report :false-object :false :null-object :null)
                                    'utf-8-unix) "\n")))
                       (kill-emacs (if (eq t (plist-get report :ok)) 0 1)))))))
          (setq result
                (when (file-regular-p receipt)
                  (with-temp-buffer
                    (insert-file-contents receipt)
                    (json-parse-buffer :object-type 'plist :false-object nil :null-object nil))))
          (list :ok (and (eql status 0) (eq t (plist-get result :ok))
                         (> (length (plist-get result :support_files)) 0)
                         (seq-every-p (lambda (file)
                                        (and (file-regular-p file)
                                             (not (gdev-file-in-directory-p file directory))))
                                      (plist-get result :support_files)))
                :scope "public-runtime-support" :cache_paths (vconcat cache-paths)
                :support_files (vconcat (plist-get result :support_files))
                :seconds (- (float-time) start) :status status
                :reason (or (plist-get result :reason)
                            (unless result "Il processo non ha prodotto un riscontro di preparazione"))))
      (delete-directory directory t))))

(defun gdev-native-check-run (runner)
  "Verifica la distribuzione pubblica attraverso RUNNER in un processo isolato.
RUNNER riceve eseguibile e argomenti e restituisce lo stato di uscita;
deve interrompere il figlio quando un errore o un annullamento lo richiede.
Restituisce esito, durata, perimetro ed estensioni private non verificate.
Non carica la configurazione personale né attribuisce una prova alle estensioni."
  (let* ((selection (gdev-native-check--selection))
         (directory (make-temp-file "gdev-native-check-" t))
         (private (expand-file-name "configurazione/" directory))
         (state (expand-file-name "stato/" directory))
         (receipt (expand-file-name "riscontro.json" directory))
         (cache-paths (copy-sequence (bound-and-true-p native-comp-eln-load-path)))
         (packages package-user-dir)
         (process-environment (copy-sequence process-environment))
         (start (float-time))
         status result)
    (unwind-protect
        (progn
          (make-directory (expand-file-name "snippets/" private) t)
          (with-temp-file (expand-file-name "init.el" private)
            (insert ";;; -*- lexical-binding: t; -*-\n")
            (prin1 (list 'setq 'gdev-modules (list 'quote (plist-get selection :public)))
                   (current-buffer)))
          (dolist (name '("packages.el" "config.el"))
            (with-temp-file (expand-file-name name private)
              (insert ";;; -*- lexical-binding: t; -*-\n;; Profilo di verifica isolato.\n")))
          (setenv "GDEV_PROFILE" nil)
          (setenv "GDEV_STATE_DIR" state)
          (setenv "GDEV_USER_DIR" private)
          (setenv "GDEV_NATIVE_CHECK_CACHES"
                  (decode-coding-string (json-serialize (vconcat cache-paths)) 'utf-8-unix))
          (setenv "GDEV_NATIVE_CHECK_PACKAGES" packages)
          (setenv "GDEV_NATIVE_CHECK_RESULT" receipt)
          (setq status
                (with-timeout (gdev-native-check--timeout
                               (error "Tempo scaduto durante la verifica del codice nativo"))
                  (funcall
                   runner (expand-file-name invocation-name invocation-directory)
                   "--batch" "-Q" "-l" (gdev-config-file "early-init.el")
                   "--eval"
                   (prin1-to-string
                    `(let (report)
                       (condition-case err
                           (progn
                             ;; La prima cache appartiene al figlio: eventuali
                             ;; JIT e trampolini non riscrivono gli oggetti appena
                             ;; compilati. Il loader legge poi i percorsi effettivi
                             ;; del compilatore, anche quando sono personalizzati.
                             (setq native-comp-eln-load-path
                                   (delete-dups
                                    (append
                                     (list (expand-file-name "eln-cache/" user-emacs-directory))
                                     (json-parse-string (getenv "GDEV_NATIVE_CHECK_CACHES")
                                                        :array-type 'list)
                                     (bound-and-true-p native-comp-eln-load-path))))
                             (push (getenv "GDEV_NATIVE_CHECK_PACKAGES") package-directory-list)
                             (require 'package)
                             (package-initialize)
                             (load ,(gdev-config-file "init.el") nil t t)
                             (load ,(gdev-config-file "bin/gdev-startup-check.el") nil t t)
                             (let* ((startup (gdev-startup-check-inspect))
                                    (native (and (subrp (symbol-function 'gdev-core--restore-gc))
                                                 (subr-native-elisp-p (symbol-function 'gdev-core--restore-gc)))))
                               (setq report
                                     (list :ok (if (and native (eq t (alist-get 'ok startup))) t :false)
                                           :native (if native t :false)
                                           :modules (length gdev-module-load-times)
                                           :reason (if (not (eq t (alist-get 'ok startup)))
                                                       (alist-get 'reason startup)
                                                     (if native :null
                                                       "Il nucleo non è stato caricato dalla cache nativa"))))))
                         (error (setq report (list :ok :false :reason (error-message-string err)))))
                       (let ((coding-system-for-write 'utf-8-unix))
                         (with-temp-file (getenv "GDEV_NATIVE_CHECK_RESULT")
                           (insert (decode-coding-string
                                    (json-serialize report :false-object :false :null-object :null)
                                    'utf-8-unix) "\n")))
                       (kill-emacs (if (eq t (plist-get report :ok)) 0 1)))))))
          (setq result
                (when (file-regular-p receipt)
                  (with-temp-buffer
                    (insert-file-contents receipt)
                    (json-parse-buffer :object-type 'plist :false-object nil :null-object nil))))
          (list :ok (and (eql status 0) (eq t (plist-get result :ok))
                         (eq t (plist-get result :native)))
                :native (eq t (plist-get result :native))
                :scope "public-distribution"
                :cache_paths (vconcat cache-paths)
                :private_modules (vconcat (plist-get selection :private))
                :seconds (- (float-time) start) :status status
                :modules (plist-get result :modules)
                :reason (or (plist-get result :reason)
                            (unless result "Il processo non ha prodotto un riscontro nativo"))))
      (delete-directory directory t))))

(provide 'gdev-native-check)
;;; gdev-native-check.el ends here
