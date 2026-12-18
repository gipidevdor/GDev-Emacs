;;; gdev-workbench-operations-test.el --- Verifiche di operazioni e aspetto -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Verifica proprietà delle operazioni, interruzione e preferenze di aspetto.

;;; Code:

(require 'ert)
(require 'gdev-workbench-operations)

(ert-deftest gdev-test-workbench-operations-current-follows-the-owner-and-releases-a-closed-space ()
  (gdev-test--with-layout
    (should-not (gdev-workbench-operation-current nil))
    (let ((operation (gdev-workbench-operation-start "Operazione" nil)))
      (gdev-workbench-operation-report operation 'stopping)
      (tab-bar-new-tab)
      (should (eq 'running (gdev-workbench-operation-state operation)))
      (should (eq 'stopping (gdev-workbench-operation-state (gdev-workbench-operation-current operation))))
      (tab-bar-close-tab 1)
      (should-not (gdev-workbench-operation-current operation)))))

(ert-deftest gdev-test-workbench-operations-ignores-responses-after-completion-or-close ()
  "Gli aggiornamenti seguono lo spazio d'origine e l'esito è definitivo."
  (gdev-test--with-layout
    (let* ((operation (gdev-workbench-operation-start "Prima operazione" nil))
           (owner (gdev-workbench-operation-owner operation)))
      (tab-bar-new-tab)
      (gdev-workbench-operation-report operation 'running "Passo 2")
      (should-not (gdev-workspace-state-get 'gdev-workbench-operations))
      (let* ((tab (gdev-workspace-state-find owner))
             (saved (car (gdev-workspace-state-read 'gdev-workbench-operations tab))))
        (should (equal (gdev-workbench-operation-detail saved) "Passo 2")))
      (gdev-workbench-operation-report operation 'completed "Conclusa")
      (gdev-workbench-operation-report operation 'running "In ritardo")
      (tab-bar-select-tab 1)
      (let ((saved (car (gdev-workspace-state-get 'gdev-workbench-operations))))
        (should (eq (gdev-workbench-operation-state saved) 'completed))
        (should (equal (gdev-workbench-operation-detail saved) "Conclusa")))
      (tab-bar-select-tab 2)
      (tab-bar-close-tab 1)
      (should-not (gdev-workspace-state-find owner))
      (gdev-workbench-operation-report operation 'failed "Fuori tempo")
      (should-not (gdev-workspace-state-get 'gdev-workbench-operations)))))

(ert-deftest gdev-test-workbench-operations-tool-stop-in-the-origin-space ()
  "Uno strumento registra l'operazione nel suo spazio e la ferma con la propria azione."
  (gdev-test--with-layout
    (let ((owner (gdev-workspace-state-ensure-id))
          stopped)
      (tab-bar-new-tab)
      (let ((operation (gdev-workbench-operation-start
                        "Debug · prova" nil (lambda (item) (push item stopped)) owner)))
        (should-not (gdev-workspace-state-get 'gdev-workbench-operations))
        (should-not (gdev-workbench-operation-start "Spazio chiuso" nil nil (make-symbol "altro")))
        (tab-bar-select-tab 1)
        (should (equal (gdev-workspace-state-get 'gdev-workbench-operations) (list operation)))
        ;; Senza indicazione l'interruzione resta riservata ai processi.
        (should-error (gdev-workbench-operation-cancel) :type 'user-error)
        (should-not stopped)
        (with-temp-buffer
          (insert (propertize "Debug · prova" 'gdev-workbench-operation operation))
          (goto-char (point-min))
          (gdev-workbench-operation-cancel))
        (should (= (length stopped) 1))
        ;; Chi rinuncia alla conferma ritrova l'operazione in corso.
        (let ((declined (gdev-workbench-operation-start "Debug · rinuncia" nil #'ignore owner)))
          (with-temp-buffer
            (insert (propertize "Debug · rinuncia" 'gdev-workbench-operation declined))
            (goto-char (point-min))
            (gdev-workbench-operation-cancel))
          (should (eq (gdev-workbench-operation-state
                       (car (gdev-workspace-state-get 'gdev-workbench-operations)))
                      'running))
          (gdev-workbench-operation-finish declined t))
        (gdev-workbench-operation-finish operation nil "Codice 137")
        (let ((saved (car (gdev-workspace-state-get 'gdev-workbench-operations))))
          (should (eq (gdev-workbench-operation-state saved) 'cancelled))
          (should-not (gdev-workbench-operation-detail saved))))
      (let ((failed (gdev-workbench-operation-start "Debug · uscita" nil #'ignore owner)))
        (gdev-workbench-operation-finish failed nil "Codice 3")
        (let ((saved (car (gdev-workspace-state-get 'gdev-workbench-operations))))
          (should (eq (gdev-workbench-operation-state saved) 'failed))
          (should (equal (gdev-workbench-operation-detail saved) "Codice 3")))))))

(ert-deftest gdev-test-workbench-operations-keeps-active-and-recent-completions ()
  "Il limite dei risultati conserva le operazioni attive e l'ultimo esito."
  (gdev-test--with-layout
    (let* ((old (gdev-workbench-operation-start "Lunga" nil))
           (gdev-workbench-operations--recent-limit 2))
      (dotimes (step 4)
        (gdev-workbench-operation-report (gdev-workbench-operation-start (format "Breve %d" step) nil)
                                        'completed))
      (let ((records (gdev-workspace-state-get 'gdev-workbench-operations)))
        (should (= 3 (length records)))
        (should (memq old records)))
      (gdev-workbench-operation-report old 'completed)
      (should (equal (mapcar #'gdev-workbench-operation-label
                             (gdev-workspace-state-get 'gdev-workbench-operations))
                     '("Lunga" "Breve 3"))))))

(ert-deftest gdev-test-workbench-operations-retries-stop-after-error-or-quit ()
  "Errori e annullamenti della conferma non bloccano le interruzioni successive."
  (gdev-test--with-layout
    (dolist (condition '(error quit))
      (let* ((attempts 0)
             (operation (gdev-workbench-operation-start
                         "Stop da riprovare" nil
                         (lambda (_)
                           (when (= (cl-incf attempts) 1)
                             (signal condition '("Interruzione non inviata")))
                           t))))
        (with-temp-buffer
          (insert (propertize "Stop da riprovare" 'gdev-workbench-operation operation))
          (goto-char (point-min))
          (should (eq condition
                      (condition-case err
                          (progn (gdev-workbench-operation-cancel) nil)
                        ((error quit) (car err)))))
          (should (eq 'running (gdev-workbench-operation-state
                                (gdev-workbench-operation-current operation))))
          (gdev-workbench-operation-cancel)
          (should (= attempts 2))
          (should (eq 'stopping (gdev-workbench-operation-state
                                 (gdev-workbench-operation-current operation)))))))))

(ert-deftest gdev-test-workbench-operations-retries-process-stop-after-error ()
  "Un errore nell'invio del segnale conserva disponibile l'operazione."
  (gdev-test--with-layout
    (let* ((output (generate-new-buffer " *gdev-stop-error*"))
           (process (make-pipe-process :name "gdev-stop-error" :buffer output :noquery t))
           (operation (progn
                        (with-current-buffer output (compilation-mode))
                        (gdev-workbench-operation-start "Segnale da riprovare" output t))))
      (unwind-protect
          (with-current-buffer output
            (cl-letf (((symbol-function 'interrupt-process)
                       (lambda (&rest _) (error "Invio del segnale non riuscito"))))
              (should-error (gdev-workbench-operation-cancel)))
            (should (eq 'running (gdev-workbench-operation-state
                                  (gdev-workbench-operation-current operation))))
            (should (eq process (gdev-workbench-operations--process
                                (gdev-workbench-operation-current operation)))))
        (when (process-live-p process) (delete-process process))
        (kill-buffer output)))))

(ert-deftest gdev-test-workbench-operations-keeps-final-result-after-stop-error ()
  "Un esito già pubblicato dallo strumento resta definitivo anche con un errore."
  (gdev-test--with-layout
    (let ((operation (gdev-workbench-operation-start
                      "Stop concluso" nil
                      (lambda (item)
                        (gdev-workbench-operation-finish item nil)
                        (error "Errore dopo l'esito")))))
      (should-error (gdev-workbench-operations--interrupt operation))
      (should (eq 'cancelled (gdev-workbench-operation-state
                              (gdev-workbench-operation-current operation)))))))

(ert-deftest gdev-test-workbench-operations-cancel-real-compilation-in-its-space ()
  "L'interruzione da tastiera si limita allo spazio a cui appartiene il processo."
  (gdev-test--with-layout
    (let ((compilation-start-hook '(gdev-workbench-operation-compilation-start))
          output process)
      (unwind-protect
          (progn
            (setq output (gdev-compile "exec sleep 8" "Prova interruzione")
                  process (get-buffer-process output))
            (should (process-live-p process))
            (should (equal (gdev-workbench-operation-id (process-get process 'gdev-workbench-operation))
                           (gdev-workbench-operation-id (car (gdev-workspace-state-get 'gdev-workbench-operations)))))
            (tab-bar-new-tab)
            (should-error (gdev-workbench-operation-cancel) :type 'user-error)
            (should (process-live-p process))
            (tab-bar-select-tab 1)
            (gdev-workbench-operation-progress output "Avanzamento di prova")
            (should (equal "Avanzamento di prova"
                           (gdev-workbench-operation-detail (car (gdev-workspace-state-get 'gdev-workbench-operations)))))
            (gdev-workbench-operation-cancel)
            (gdev-test-launch--wait
             (lambda () (eq (gdev-workbench-operation-state
                             (car (gdev-workspace-state-get 'gdev-workbench-operations))) 'cancelled)))
            (should-not (process-live-p process)))
        (when (process-live-p process) (delete-process process))
        (when (buffer-live-p output) (kill-buffer output))))))

(ert-deftest gdev-test-workbench-appearance-choice-uses-shared-setter-and-save ()
  "La scelta nelle Preferenze applica l'aspetto e invalida una vecchia richiesta."
  (require 'gdev-preferences)
  (let ((gdev-macos-p t) (gdev-follow-system-appearance t)
        (gdev-ui--appearance-request 'superata) (gdev-ui--appearance 'light)
        saved)
    (cl-letf (((symbol-function 'gdev-ui-apply-appearance)
               (lambda (mode &optional _) (setq gdev-ui--appearance mode)))
              ((symbol-function 'customize-save-variable)
               (lambda (option value) (setq saved (cons option value)))))
      (with-temp-buffer
        (gdev-preferences-mode)
        (setq-local gdev-preferences--scope 'appearance)
        (gdev-preferences--render)
        (goto-char (text-property-any (point-min) (point-max) 'gdev-preferences-entry 'dark))
        (push-button)
        (should (eq gdev-ui--appearance 'dark))
        (should-not gdev-ui--appearance-request)
        (should (equal saved '(gdev-follow-system-appearance)))
        (should (eq 'gdev-ui-action-primary (button-get (button-at (point)) 'face)))))))

(ert-deftest gdev-test-workbench-operations-reports-unexpected-process-signal ()
  "La terminazione anomala del processo compare tra gli errori."
  (gdev-test--with-layout
    (let* ((compilation-start-hook '(gdev-workbench-operation-compilation-start))
           (output (gdev-compile "kill -TERM $$" "Prova segnale")))
      (unwind-protect
          (progn
            (gdev-test-launch--wait
             (lambda () (eq (gdev-workbench-operation-state
                             (car (gdev-workspace-state-get 'gdev-workbench-operations))) 'failed)))
            (should (equal "Segnale 15" (gdev-workbench-operation-detail
                                         (car (gdev-workspace-state-get 'gdev-workbench-operations))))))
        (when (buffer-live-p output) (kill-buffer output))))))

(ert-deftest gdev-test-explorer-activity-and-menu-keep-focus ()
  (require 'gdev-menu)
  (load (gdev-module-file :ui 'sidebar ".el") nil t t)
  (gdev-test--with-layout
    (let ((gdev-modules '((:ui sidebar) (:ui workbench))))
      (gdev-activity-select 'search)
      (let ((menu (cdr (seq-find (lambda (entry) (string-prefix-p "Esplora file · " (car entry)))
                                 (gdev-menu-command-items)))))
        (should (eq menu 'gdev-sidebar-select))
        (call-interactively menu)
        (let ((window (selected-window)))
          (should (window-parameter window 'gdev-sidebar))
          (let* ((button (cadr (gdev-activity--tab-line)))
                 (mouse (lookup-key (get-text-property 0 'keymap button) [tab-line mouse-1])))
            (funcall mouse (list 'mouse-1 (list window 'tab-line '(1 . 1) 0))))
          (should (eq window (selected-window)))
          (gdev-sidebar-focus)
          (should (eq (selected-window) (gdev-layout-editor))))))))

(ert-deftest gdev-test-hit-refresh-preserves-selected-action ()
  (require 'gdev-project-view)
  (with-temp-buffer
    (gdev-project-view-mode)
    (setq-local gdev-activity-kind 'git gdev-project-view--root default-directory)
    (gdev-project-view--render)
    (goto-char (text-property-any (point-min) (point-max) 'gdev-project-view-id 'git-refresh))
    (setq-local gdev-project-view--status "Elenco aggiornato")
    (gdev-project-view--render)
    (should (eq 'git-refresh (button-get (button-at (point)) 'gdev-project-view-id)))))

(ert-deftest gdev-test-coverage-empty-import-uses-displayed-root ()
  (require 'gdev-test-coverage-providers)
  (gdev-test-assurance--with-root root
    (let ((report (expand-file-name "righe.info" root)))
      (with-temp-file report (insert "SF:lib.c\nDA:3,1\nend_of_record\n"))
      (gdev-test--with-layout
        (gdev-test-coverage-show root)
        (cl-letf (((symbol-function 'read-file-name)
                   (lambda (_ directory &rest _)
                     (should (file-equal-p root directory)) report)))
          (push-button (next-button (point-min) t)))
        (should (string-match-p "1 di 1 righe" (buffer-string)))))))

(ert-deftest gdev-test-maintenance-deduplicates-and-reports-errors ()
  (gdev-test--with-layout
    (let* ((compilation-start-hook '(gdev-workbench-operation-compilation-start))
           (gdev-maintenance--process nil)
           (output (gdev-maintenance-run "Manutenzione di prova" "sh" "-c" "read risposta; exit 7"))
           (process (get-buffer-process output))
           (operation (process-get process 'gdev-workbench-operation)))
      (unwind-protect
          (progn
            (should-error (gdev-maintenance-run "Duplicata" "true") :type 'user-error)
            (process-send-string process "fine\n")
            ;; Lo stato exit può precedere la sentinella di compilazione.
            ;; Attendi la registrazione dell'esito della stessa operazione.
            (gdev-test-launch--wait
             (lambda ()
               (when-let* ((current (gdev-workbench-operation-current operation)))
                 (not (gdev-workbench-operations--active-p current)))))
            (should-not (process-live-p process))
            (should (= (process-exit-status process) 7))
            (let ((record (aref (gdev-workbench-operations-log) 0)))
              (should (equal (plist-get record :dettaglio) "Codice 7"))
              (should (equal (plist-get record :livello) "errore"))
              (should (equal (plist-get record :stato) "failed")))
            (gdev-workbench-operations-show)
            (should (search-forward "Apri il registro" nil t)))
        (when (process-live-p process) (delete-process process))
        (when (buffer-live-p output) (kill-buffer output))))))

(ert-deftest gdev-test-dashboard-first-steps-offers-executable-actions ()
  (load (gdev-module-file :ui 'dashboard ".el") nil t t)
  (let (folder offered selected)
    (cl-letf (((symbol-function 'gdev-workspace-roots) (lambda (&rest _) folder))
              ((symbol-function 'gdev-open-folder) (lambda () (interactive) (setq folder '("/cartella/"))))
              ((symbol-function 'gdev-build) (lambda () (interactive) (setq selected 'build)))
              ((symbol-function 'completing-read)
               (lambda (_ choices &rest _)
                 (setq offered (mapcar #'cdr choices))
                 (car (if folder (rassq 'gdev-build choices) (car choices))))))
      (gdev-dashboard-first-steps)
      (should (equal offered '(gdev-open-folder)))
      (gdev-dashboard-first-steps)
      (should (memq 'gdev-build offered))
      (should (eq selected 'build)))))

(provide 'gdev-workbench-operations-test)
;;; gdev-workbench-operations-test.el ends here
