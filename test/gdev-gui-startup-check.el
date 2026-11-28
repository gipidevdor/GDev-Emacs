;;; gdev-gui-startup-check.el --- Riscontro della vera finestra macOS -*- lexical-binding: t; no-byte-compile: t; -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Commentary:
;; Caricato soltanto da gdev-gui-startup-test.py in una nuova istanza isolata.
;; Non sostituisce le primitive grafiche e non inizializza GDev a mano.
;;; Code:

(require 'subr-x)

(defvar gdev-test-gui-startup--stages nil)

(defun gdev-test-gui-startup--stage (name)
  "Registra condizioni e tempo di NAME, senza affermare che il primo paint sia finito."
  (push `((name . ,name)
          (since_before_init_seconds . ,(float-time (time-subtract (current-time) before-init-time)))
          (graphical . ,(if (display-graphic-p) t :false))
          (visible . ,(if (eq t (frame-visible-p (selected-frame))) t :false))
          (workbench . ,(if (bound-and-true-p gdev-layout-mode) t :false))
          (native . ,(if (and (fboundp 'subr-native-elisp-p)
                              (fboundp 'gdev-core--restore-gc)
                              (subrp (symbol-function 'gdev-core--restore-gc))
                              (subr-native-elisp-p (symbol-function 'gdev-core--restore-gc))) t :false)))
        gdev-test-gui-startup--stages))

(defun gdev-test-gui-startup--font-value (value)
  "Rendi VALUE serializzabile senza perdere i nomi dei font."
  (cond ((null value) :null)
        ((or (stringp value) (numberp value)) value)
        (t (format "%s" value))))

(defun gdev-test-gui-startup--face (face)
  "Descrivi il font selezionato per FACE, oppure il solo errore diagnostico."
  (condition-case error
      `((face . ,(symbol-name face))
        (family . ,(gdev-test-gui-startup--font-value (face-attribute face :family nil t)))
        (height . ,(gdev-test-gui-startup--font-value (face-attribute face :height nil t)))
        (font . ,(gdev-test-gui-startup--font-value (face-font face (selected-frame)))))
    (error `((face . ,(symbol-name face)) (error . ,(error-message-string error))))))

(defun gdev-test-gui-startup--diagnostics ()
  "Raccogli dati già disponibili dopo aver fissato il tempo soggetto alla soglia."
  `((emacs_version . ,emacs-version)
    (system_configuration . ,system-configuration)
    (executable . ,(expand-file-name invocation-name invocation-directory))
    (before_init_time_unix . ,(float-time before-init-time))
    (startup_checkpoints . ,(vconcat (reverse (bound-and-true-p gdev-startup-checkpoints))))
    (startup_checkpoints_scope . "Campioni opt-in in ordine cronologico; secondi rispetto a before-init-time, GC cumulativo se presente")
    (gc . ((collections . ,gcs-done) (elapsed_seconds . ,gc-elapsed)))
    (gc_scope . "Contatori cumulativi del processo al riscontro; non differenze del solo init")
    (module_loads . ,(vconcat
                     (mapcar (lambda (entry)
                               `((id . ,(format "%s/%s" (substring (symbol-name (caar entry)) 1)
                                                (cadar entry)))
                                 (seconds . ,(cdr entry))))
                             (bound-and-true-p gdev-module-load-times))))
    (module_timings_scope . "Durate inclusive del caricamento; non una scomposizione completa di init")
    (stages . ,(vconcat (reverse gdev-test-gui-startup--stages)))
    (stage_scope . "Snapshot di condizioni; non attestano il primo paint completato")
    (native_cache_paths . ,(vconcat (bound-and-true-p native-comp-eln-load-path)))
    (frame_font . ,(gdev-test-gui-startup--font-value (frame-parameter nil 'font)))
    (frame . ((columns . ,(frame-width)) (rows . ,(frame-height))
              (pixel_width . ,(frame-pixel-width)) (pixel_height . ,(frame-pixel-height))))
    (font_preferences . ((fixed . ,(vconcat (bound-and-true-p gdev-font-families)))
                         (variable . ,(vconcat (bound-and-true-p gdev-variable-pitch-families)))
                         (height . ,(or (bound-and-true-p gdev-font-height) :null))))
    (faces . ,(vconcat (mapcar #'gdev-test-gui-startup--face '(default fixed-pitch variable-pitch))))))

(defvar gdev-test-gui-startup--phase 'pending)
(defvar gdev-test-gui-startup--poll-timer nil)
(defvar gdev-test-gui-startup--deadline-timer nil)
(defvar gdev-test-gui-startup--ready nil)
(defvar gdev-test-gui-startup--auto-status nil)

(defun gdev-test-gui-startup--cancel-timers ()
  "Rilascia esclusivamente i timer del verificatore."
  (dolist (timer (list gdev-test-gui-startup--poll-timer gdev-test-gui-startup--deadline-timer))
    (when (timerp timer) (cancel-timer timer)))
  (setq gdev-test-gui-startup--poll-timer nil
        gdev-test-gui-startup--deadline-timer nil))

(defun gdev-test-gui-startup--write (name data)
  "Pubblica DATA atomicamente in NAME nella sola cartella della prova."
  (let* ((file (expand-file-name name (getenv "GDEV_STARTUP_CHECK_DIR")))
         (temporary (concat file ".tmp"))
         (coding-system-for-write 'utf-8-unix))
    (with-temp-file temporary
      (insert (json-serialize data :null-object :null :false-object :false) "\n"))
    (rename-file temporary file t)))

(defun gdev-test-gui-startup--native-p ()
  "Indica se il riscontro del nucleo usa il codice nativo."
  (and (fboundp 'subr-native-elisp-p) (fboundp 'gdev-core--restore-gc)
       (subrp (symbol-function 'gdev-core--restore-gc))
       (subr-native-elisp-p (symbol-function 'gdev-core--restore-gc))))

(defun gdev-test-gui-startup--identity ()
  "Descrivi questa istanza anche quando il primo ridisegno fallisce."
  `((schema_version . 1) (pid . ,(emacs-pid)) (token . ,(getenv "GDEV_GUI_TEST_TOKEN"))
    (root . ,(or (bound-and-true-p gdev-config-directory) :null))
    (early_init_file . ,(or (bound-and-true-p early-init-file) :null))
    (user_init_file . ,(or (bound-and-true-p user-init-file) :null))
    (state . ,(or (bound-and-true-p gdev-state-directory) :null))
    (private . ,(or (bound-and-true-p gdev-user-directory) :null))
    (init_seconds . ,(float-time (time-subtract after-init-time before-init-time)))))

(defun gdev-test-gui-startup--finish (&optional reason)
  "Concludi una sola volta, dopo AUTO valido oppure con errore REASON."
  (unless (eq gdev-test-gui-startup--phase 'finished)
    (setq gdev-test-gui-startup--phase 'finished)
    (gdev-test-gui-startup--cancel-timers)
    (let* ((observer-seconds (float-time (time-subtract (current-time) before-init-time)))
           (diagnostics-start (current-time))
           (diagnostics (gdev-test-gui-startup--diagnostics))
           (diagnostics-seconds (float-time (time-subtract (current-time) diagnostics-start)))
           (receipt (append (or gdev-test-gui-startup--ready (gdev-test-gui-startup--identity))
                            `((ok . ,(if reason :false t)) (observer_seconds . ,observer-seconds)
                              (auto_receipt_status . ,(or gdev-test-gui-startup--auto-status :null))
                              (diagnostics . ,diagnostics) (diagnostics_seconds . ,diagnostics-seconds)
                              (reason . ,(or reason :null)))))
           (exit 1))
      (unwind-protect
          (progn
            (gdev-test-gui-startup--write "gui-result.json" receipt)
            (when-let* ((messages (get-buffer "*Messages*")))
              (with-current-buffer messages
                (let ((coding-system-for-write 'utf-8-unix))
                  (write-region (point-min) (point-max)
                                (expand-file-name "messages.log" (getenv "GDEV_STARTUP_CHECK_DIR")) nil 'silent))))
            (setq exit (if reason 1 0)))
        (kill-emacs exit)))))

(defun gdev-test-gui-startup--read-auto ()
  "Leggi solo il riscontro AUTO pubblicato; non eseguirne mai il comando."
  (let ((status (expand-file-name "status" (getenv "GDEV_STARTUP_CHECK_DIR"))))
    (when (file-exists-p status)
      (setq gdev-test-gui-startup--auto-status
            (with-temp-buffer (insert-file-contents status) (string-trim (buffer-string))))
      (unless (member gdev-test-gui-startup--auto-status '("ready" "failed"))
        (error "Stato AUTO non valido"))
      (let ((result (with-temp-buffer
                      (insert-file-contents (expand-file-name "result.json" (getenv "GDEV_STARTUP_CHECK_DIR")))
                      (json-parse-buffer :object-type 'alist :false-object :false :null-object :null))))
        (unless (and (equal gdev-test-gui-startup--auto-status "ready") (eq t (alist-get 'ok result)))
          (error "Avvio AUTO fallito: %s" (alist-get 'reason result)))
        (unless (and (eql (alist-get 'pid result) (emacs-pid))
                     (gdev-file-equal-p (alist-get 'root result) gdev-config-directory)
                     (gdev-file-equal-p (alist-get 'private result) gdev-user-directory)
                     (eq t (alist-get 'graphical result)) (eq t (alist-get 'workbench result)))
          (error "Riscontro AUTO di un'altra istanza, radice, profilo o finestra"))
        t))))

(defun gdev-test-gui-startup--await-auto ()
  "Attendi AUTO con un solo poll; il runner conserva anche una deadline monotona."
  (setq gdev-test-gui-startup--poll-timer nil)
  (when (eq gdev-test-gui-startup--phase 'waiting-auto)
    (condition-case error
        (if (gdev-test-gui-startup--read-auto)
            (gdev-test-gui-startup--finish)
          (setq gdev-test-gui-startup--poll-timer
                (run-with-timer 0.01 nil #'gdev-test-gui-startup--await-auto)))
      (error (gdev-test-gui-startup--finish (error-message-string error)))
      (quit (gdev-test-gui-startup--finish "Attesa AUTO annullata")))))

(defun gdev-test-gui-startup--auto-timeout ()
  "Non attestare successo quando il normale AUTO non arriva entro la deadline."
  (gdev-test-gui-startup--finish "Deadline del riscontro AUTO superata"))

(defun gdev-test-gui-startup--observe ()
  "Misura il ridisegno della prima finestra, poi attendi AUTO senza invocarlo."
  (setq gdev-test-gui-startup--poll-timer nil)
  (when (eq gdev-test-gui-startup--phase 'queued)
    (setq gdev-test-gui-startup--phase 'rendering)
    (condition-case error
        (let ((timeout (string-to-number (or (getenv "GDEV_GUI_AUTO_RECEIPT_TIMEOUT") "0")))
              redisplay-seconds)
          (unless (> timeout 0) (error "Deadline AUTO assente o non positiva"))
          (when (or inhibit-redisplay executing-kbd-macro)
            (error "Ridisegno inibito o macro di tastiera attiva"))
          (gdev-test-gui-startup--stage "observer-timer-fired")
          (let ((start (current-time)))
            (unless (redisplay t) (error "Il primo ridisegno Emacs non è stato eseguito"))
            (setq redisplay-seconds (float-time (time-subtract (current-time) start))))
          (let* ((result (gdev-startup-check-inspect t t))
                 (native (gdev-test-gui-startup--native-p))
                 (visible (eq t (frame-visible-p (selected-frame)))))
            (unless (and (eq t (alist-get 'ok result)) (eq window-system 'ns) visible native)
              (error "Prima finestra non valida: %s" (alist-get 'reason result)))
            ;; Istante qualificato prima di font, scrittura dei riscontri e attesa AUTO.
            (let ((ready-seconds (float-time (time-subtract (current-time) before-init-time))))
              (setq gdev-test-gui-startup--ready
                    (append (gdev-test-gui-startup--identity)
                            `((ready_seconds . ,ready-seconds) (graphical . t) (window_system . "ns")
                              (visible . t) (native . t) (native_function . "gdev-core--restore-gc")
                              (redisplay_performed . t) (redisplay_seconds . ,redisplay-seconds)
                              (inhibit_redisplay . :false) (keyboard_macro_active . :false)
                              (redisplay_scope . "Redisplay Emacs completato; presentazione del compositor non misurata")))))
            (gdev-test-gui-startup--stage "after-redisplay")
            (gdev-test-gui-startup--write "ready-observation.json" gdev-test-gui-startup--ready)
            (setq gdev-test-gui-startup--phase 'waiting-auto
                  gdev-test-gui-startup--deadline-timer
                  (run-with-timer timeout nil #'gdev-test-gui-startup--auto-timeout))
            (gdev-test-gui-startup--await-auto)))
      (error (gdev-test-gui-startup--finish (error-message-string error)))
      (quit (gdev-test-gui-startup--finish "Osservazione GUI annullata")))))

(defun gdev-test-gui-startup--schedule ()
  "Accoda un solo osservatore dopo window-setup, senza forzare fuoco o finestre."
  (when (eq gdev-test-gui-startup--phase 'pending)
    (gdev-test-gui-startup--stage "window-setup-conditions")
    (setq gdev-test-gui-startup--phase 'queued
          gdev-test-gui-startup--poll-timer (run-with-timer 0 nil #'gdev-test-gui-startup--observe))))

(unless (and (getenv "GDEV_GUI_TEST_TOKEN") (getenv "GDEV_STARTUP_CHECK_DIR"))
  (error "Usa test/gdev-gui-startup-test.py per avviare questo verificatore"))

(setq frame-title-format "GDev — verifica GUI isolata")
(add-hook 'window-setup-hook #'gdev-test-gui-startup--schedule 101)
(add-hook 'kill-emacs-hook #'gdev-test-gui-startup--cancel-timers)

;;; gdev-gui-startup-check.el ends here
