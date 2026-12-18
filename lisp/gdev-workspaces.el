;;; gdev-workspaces.el --- Salvataggio degli spazi di lavoro -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Tab Bar conserva i riquadri in memoria.  Su disco salviamo soltanto gli
;; editor, associando i documenti ai percorsi e ricreando Esplora file su richiesta.

;;; Code:

(require 'cl-lib)
(require 'gdev-lib)
(require 'gdev-layout)
(require 'gdev-workspace-state)
(require 'gdev-session-db)
(require 'gdev-scoped-options)
(require 'gdev-drafts)
(require 'gdev-workspace-roots)

(defvar tabspaces-project-tab-map)
(defvar tabspaces-session-file)
(defvar gdev-session--restarting)
(declare-function gdev-sidebar-show "../modules/ui/sidebar/config")
(declare-function gdev-editor-preview-buffer-p "../modules/ui/workbench/gdev-editor-tabs")
(declare-function gdev-session--mark-restore "gdev-commands")
(declare-function files--buffers-needing-to-be-saved "files")

(defvar gdev-workspaces--session-active nil
  "Non nil dopo aver salvato o ripreso la sessione.")

(defvar gdev-workspaces--generation nil
  "Identità del database e della sessione letta o scritta da questa istanza.")

(defconst gdev-workspaces--geometry
  '(last total-width total-height normal-width normal-height combination-limit)
  "Campi che descrivono le proporzioni di un riquadro nello stato nativo.")

(defconst gdev-workspaces--stored-fields
  '((:activity . gdev-activity-view)
    (:explorer-hidden . gdev-layout-explorer-hidden)
    (:commands-visibility . gdev-layout-commands-visibility)
    (:commands-width . gdev-layout-commands-width)
    (:commands-category . gdev-command-sidebar-category)
    (:launch-selections . gdev-launch-selections)
    (:minimap . gdev-layout-minimap-visible)
    (:panel . gdev-layout-panel-session))
  "Corrispondenza fra proprietà della sessione v1 e campi dello spazio vivo.
Si salva e si ripristina solo un campo che `gdev-workspace-state-fields'
dichiara `clone' o `persist'.  Radici, larghezza di Esplora file e
disposizione hanno una forma propria: vedi `gdev-workspaces--context-fields'.")

(defconst gdev-workspaces--context-fields
  '(gdev-workspace-roots gdev-layout-folder gdev-layout-explorer-root
    gdev-layout-explorer-width gdev-workspaces-layout)
  "Campi salvati nella sessione con una forma che dipende dal contesto.")

(defun gdev-workspaces--local-path (value)
  "Restituisce VALUE se è un percorso assoluto locale."
  (and (stringp value) (file-name-absolute-p value) (not (file-remote-p value)) value))

(defun gdev-workspaces--buffer-file (buffer)
  "Restituisce il percorso locale del file visitato da BUFFER."
  (when (buffer-live-p buffer)
    (gdev-workspaces--local-path (buffer-file-name buffer))))

(defun gdev-workspaces--panel-session (value)
  "Convalida VALUE, il pannello salvato di uno spazio.
Conserva gli strumenti nella forma (TIPO . PROPRIETÀ); il modulo che ha
registrato TIPO convalida le proprietà quando ricrea lo strumento."
  (when (plistp value)
    (when-let* ((tools (seq-filter (lambda (tool)
                                     (and (consp tool) (symbolp (car tool)) (car tool)
                                          (plistp (cdr tool))))
                                   (plist-get value :tools))))
      (let ((active (plist-get value :active))
            (height (plist-get value :height)))
        (list :tools tools
              :active (and (natnump active) (< active (length tools)) active)
              :height (and (natnump height) (> height 0) height)
              :visible (and (plist-get value :visible) t))))))

(defun gdev-workspaces--launch-selections (entries)
  "Restituisci le scelte di profilo locali presenti in ENTRIES."
  (cl-loop for entry in entries
           when (and (consp entry) (gdev-workspaces--local-path (car entry))
                     (or (stringp (cdr entry)) (eq (cdr entry) :automatic)))
           collect (cons (file-name-as-directory (car entry)) (cdr entry))))

(defun gdev-workspaces--position (value)
  "Converte il marcatore o la posizione VALUE in un numero salvabile."
  (or (if (markerp value) (marker-position value) value) 1))

(defun gdev-workspaces--map-tree (node resolve &optional home)
  "Trasforma NODE usando RESOLVE per i documenti e HOME per i gruppi vuoti."
  (let* ((entries (cdr node))
         (parameters (alist-get 'parameters entries))
         (geometry (seq-filter (lambda (entry) (memq (car entry) gdev-workspaces--geometry))
                               entries)))
    (pcase (car node)
      ('leaf
       (unless (alist-get 'window-side parameters)
         (let* ((view (alist-get 'buffer entries))
                (file (funcall resolve (car view)))
                (previous (cl-loop for (buffer start point) in (alist-get 'prev-buffers entries)
                                   for ref = (funcall resolve buffer)
                                   when ref collect (list ref (gdev-workspaces--position start)
                                                          (gdev-workspaces--position point)))))
           `(leaf ,@geometry
                  (buffer ,(or file (caar previous) home "*scratch*")
                          (selected . ,(alist-get 'selected (cdr view)))
                          (point . ,(if file (gdev-workspaces--position (alist-get 'point (cdr view)))
                                      (or (caddar previous) 1)))
                          (start . ,(if file (gdev-workspaces--position (alist-get 'start (cdr view)))
                                      (or (cadar previous) 1)))
                          (hscroll . ,(if file (or (alist-get 'hscroll (cdr view)) 0) 0))
                          (fringes nil nil)
                          (vscroll . 0))
                  (prev-buffers . ,previous)
                  (next-buffers . ,(delq nil (mapcar resolve (alist-get 'next-buffers entries))))
                  (parameters
                   (gdev-layout-editor-id . ,(alist-get 'gdev-layout-editor-id parameters))
                   (gdev-layout-document-source . ,(alist-get 'gdev-layout-document-source parameters))
                   (tab-line-buffers . ,(delq nil (mapcar resolve (alist-get 'tab-line-buffers parameters)))))))))
      ((or 'hc 'vc)
       (let ((children (cl-loop for entry in entries
                                for child = (when (memq (car entry) '(leaf hc vc))
                                              (gdev-workspaces--map-tree entry resolve home))
                                when child collect child)))
         (when children
           (let ((last-child (car (last children))))
             (dolist (child children)
               (setf (alist-get 'last (cdr child) nil 'remove) (eq child last-child))))
           (if (cdr children) (append (list (car node)) geometry children) (car children))))))))

(defun gdev-workspaces--replace-focused (node editor)
  "Aggiorna il riquadro selezionato di NODE con il documento di EDITOR."
  (cond
   ((and (eq (car node) 'leaf) (alist-get 'selected (cddr (assq 'buffer (cdr node)))))
    (cons 'leaf
          (append (seq-filter (lambda (entry) (memq (car entry) gdev-workspaces--geometry)) (cdr node))
                  (seq-filter (lambda (entry)
                                (memq (car entry) '(buffer prev-buffers next-buffers parameters)))
                              (cdr editor)))))
   ((memq (car node) '(hc vc))
    (cons (car node) (mapcar (lambda (entry) (gdev-workspaces--replace-focused entry editor)) (cdr node))))
   (t node)))

(defun gdev-workspaces--capture ()
  "Legge la disposizione degli editor e la larghezza di Esplora file."
  (with-selected-window (gdev-layout-editor)
    (let* ((focus (frame-parameter nil 'gdev-layout-focus))
           (normal-state (plist-get focus :editor-state))
           (sidebar (or (window-with-parameter 'gdev-sidebar t)
                        (window-with-parameter 'gdev-activity t)))
           (width (if sidebar (gdev-layout-explorer-preferred-width sidebar)
                    (plist-get focus :explorer-width))))
      (list :windows (if normal-state
                         (cons (car normal-state)
                               (gdev-workspaces--replace-focused
                                (cdr normal-state) (cdr (window-state-get (selected-window)))))
                       (window-state-get (window-main-window)))
            :explorer-visible (and width t)
            :explorer-width (or width (gdev-workspace-state-get 'gdev-layout-explorer-width))))))

(defun gdev-workspaces--remember-layout (make-tab &optional frame)
  "Aggiunge a MAKE-TAB lo stato degli editor prima di lasciare FRAME."
  (let ((tab (funcall make-tab frame)))
    (with-selected-frame (or frame (selected-frame))
      (gdev-workspace-state-set 'gdev-workspaces-layout (gdev-workspaces--capture) tab))
    tab))

(defun gdev-workspaces--index-drafts (drafts test)
  "Indicizza DRAFTS con TEST, conservando la prima voce per ogni chiave."
  (when drafts
    (let ((index (make-hash-table :test test :size (length drafts))))
      (dolist (entry drafts index)
        (unless (gethash (car entry) index)
          (puthash (car entry) (cdr entry) index))))))

(defun gdev-workspaces--record (tab &optional draft-index)
  "Crea il record salvabile per TAB, usando l'indice DRAFT-INDEX per le bozze."
  (let* ((active (eq (car tab) 'current-tab))
         (name (alist-get 'name (cdr tab)))
         (layout (if active (gdev-workspaces--capture)
                   (gdev-workspace-state-read 'gdev-workspaces-layout tab)))
         (buffers (if active
                      (append (frame-parameter nil 'buffer-list) (frame-parameter nil 'buried-buffer-list))
                    (append (alist-get 'wc-bl tab) (alist-get 'wc-bbl tab))))
         (reference (lambda (buffer)
                      (unless (and (fboundp 'gdev-editor-preview-buffer-p)
                                   (gdev-editor-preview-buffer-p buffer))
                        (or (and draft-index (gethash buffer draft-index))
                            (gdev-workspaces--buffer-file buffer)))))
         (files (delq nil (mapcar reference buffers)))
         (state (plist-get layout :windows))
         (tree (gdev-workspaces--map-tree
                (cdr state)
                (lambda (buffer)
                  (when-let* ((path (funcall reference buffer)))
                    (cl-pushnew path files :test #'equal)
                    path)))))
    (append
     (list :name name
           :project (gdev-workspaces--local-path
                     (car (rassoc name (bound-and-true-p tabspaces-project-tab-map))))
           :root (gdev-workspaces--local-path (gdev-workspace-state-read 'gdev-layout-explorer-root tab))
           :folder (gdev-workspaces--local-path (gdev-workspace-state-read 'gdev-layout-folder tab))
           :folders (delq nil (mapcar #'gdev-workspaces--local-path
                                      (gdev-workspace-state-read 'gdev-workspace-roots tab)))
           :explorer-visible (plist-get layout :explorer-visible)
           :explorer-width (plist-get layout :explorer-width))
     (cl-loop for (property . field) in gdev-workspaces--stored-fields
              for value = (gdev-workspace-state-read field tab)
              when (gdev-workspace-state-saved-p field)
              append (list property
                           (pcase property
                             (:launch-selections (gdev-workspaces--launch-selections value))
                             ;; Gli strumenti vivi prevalgono sul pannello non ancora ripreso.
                             (:panel (gdev-workspaces--panel-session
                                      (gdev-layout-panel-snapshot tab value)))
                             (_ value))))
     (list :files (delete-dups files)
           :windows (when tree (cons (car state) tree))))))

(defun gdev-workspaces--referenced-files (records)
  "Indicizza i riferimenti ai documenti raccolti in RECORDS."
  (let ((references (make-hash-table :test #'equal)))
    (dolist (record records references)
      (dolist (file (plist-get record :files))
        (puthash file t references)))))

(defun gdev-workspaces--session (tabs &optional drafts snapshot-entry)
  "Raccoglie lo stato di TABS e i documenti indicati in DRAFTS.
SNAPSHOT-ENTRY, se fornita, costruisce la voce di una bozza dai suoi buffer
e chiave."
  (let* ((active (seq-position tabs 'current-tab (lambda (tab tag) (eq (car tab) tag))))
         (draft-index (gdev-workspaces--index-drafts drafts #'eq))
         (records (mapcar (lambda (tab) (gdev-workspaces--record tab draft-index)) tabs))
         (references (gdev-workspaces--referenced-files records)))
    (list :version 1 :active (or active 0) :tabs records
          :drafts (cl-loop for (buffer . key) in drafts
                           when (gethash key references)
                           collect (if snapshot-entry
                                       (funcall snapshot-entry buffer key)
                                     (cons key (gdev-drafts--snapshot buffer)))))))

(defun gdev-workspaces--drafts ()
  "Raccoglie i riferimenti univoci alle bozze dei buffer aperti."
  (cl-loop for buffer in (buffer-list)
           for key = (gdev-drafts--key buffer)
           when key collect (cons buffer key)))

(defvar gdev-workspaces--checkpoint-signature nil
  "Revisioni delle bozze e metadati dell'ultimo salvataggio periodico.")

(defvar gdev-workspaces--checkpoint-file nil
  "File dell'ultimo salvataggio periodico completato.")

(defvar gdev-workspaces--checkpoint-cache nil
  "Rappresentazioni Lisp delle bozze riutilizzabili al prossimo salvataggio.")

(defconst gdev-workspaces--checkpoint-cache-limit (* 8 1024 1024)
  "Limite in byte della memoria occupata dalle bozze serializzate.")

(defun gdev-workspaces--draft-revision (buffer key)
  "Identifica testo e metadati da conservare per KEY nel BUFFER."
  (with-current-buffer buffer
    (list key (buffer-chars-modified-tick) (buffer-name) major-mode default-directory
          buffer-file-name (visited-file-modtime) (gdev-drafts--base-hash)
          enable-multibyte-characters)))

(defun gdev-workspaces--interrupted-file (file)
  "File in cui si conserva la sessione di FILE non ripresa."
  (concat file ".interrotta"))

(defun gdev-workspaces--interrupted-files ()
  (directory-files gdev-state-directory t
                   "\\`gdev-workspaces\\.eld\\.interrotta\\(?:-[A-Za-z0-9]+\\)?\\'" t))

(defun gdev-workspaces--keep-unrestored (file)
  "Conserva ogni sessione storica non ripresa che potrebbe contenere bozze."
  (when (and (not gdev-workspaces--session-active) (file-regular-p file))
    (let ((session (condition-case nil (gdev-workspaces--read) (error 'unreadable)))
          (backup (gdev-workspaces--interrupted-file file)))
      (when (or (eq session 'unreadable) (plist-get session :drafts))
        (condition-case nil (copy-file file backup)
          (file-already-exists
           (let ((extra (make-temp-file (concat backup "-"))))
             (condition-case err (copy-file file extra t)
               (file-error (delete-file extra) (signal (car err) (cdr err)))))))
        (message "Le bozze della sessione precedente sono conservate: riprendile con C-c q L")))))

(defun gdev-workspaces-restore-interrupted ()
  "Scegli e riprendi una sessione interrotta del profilo."
  (interactive)
  (let* ((rows (gdev-state-db-with (db)
                 (sqlite-select db "SELECT s.id,(SELECT group_concat(nome, ' · ') FROM spazio WHERE id_sessione=s.id) FROM sessione s WHERE s.nome='interrotta' OR s.nome LIKE 'recupero-%' ORDER BY s.id DESC")))
         (choices (append (mapcar (lambda (row)
                                    (cons (format "%s · %s" (car row) (or (cadr row) "Sessione")) (car row)))
                                  rows)
                          (mapcar (lambda (file) (cons (file-name-nondirectory file) file))
                                  (gdev-workspaces--interrupted-files))))
         (source (cond ((null choices) (user-error "Nessuna sessione interrotta da riprendere"))
                       ((cdr choices) (cdr (assoc (completing-read "Sessione da recuperare: " choices nil t) choices)))
                       (t (cdar choices)))))
    (gdev-workspaces-restore source)
    (when (stringp source) (delete-file source))))

(defun gdev-workspaces--checkpoint-window-key (node)
  "Descrivi la disposizione NODE senza movimenti del cursore o cronologie."
  (when node
    (cons (car node)
          (cl-loop for entry in (cdr node)
                   unless (memq (car entry) '(prev-buffers next-buffers))
                   collect (pcase (car entry)
                             ('buffer (list 'buffer (cadr entry)
                                            (assq 'selected (cddr entry))))
                             ((or 'leaf 'hc 'vc) (gdev-workspaces--checkpoint-window-key entry))
                             (_ entry))))))

(defun gdev-workspaces--checkpoint-metadata (session)
  "Descrivi gli spazi di SESSION senza leggere o conservare il testo delle bozze."
  (list (plist-get session :active)
        (mapcar (lambda (record)
                  (let ((copy (copy-tree record))
                        (windows (plist-get record :windows)))
                    (plist-put copy :windows
                               (when windows
                                 (cons (car windows)
                                       (gdev-workspaces--checkpoint-window-key (cdr windows)))))))
                (plist-get session :tabs))
        (copy-tree (gdev-scoped-options-session))))

(defun gdev-workspaces--session-populated-p (session)
  "Indica se SESSION contiene uno spazio da conservare anche senza bozze."
  (let ((records (plist-get session :tabs)))
    (or (cdr records) (plist-get (car records) :files)
        (plist-get (car records) :root) (plist-get (car records) :folder)
        (plist-get (car records) :folders) (plist-get (car records) :project))))

(defun gdev-workspaces--write-checkpoint (_file drafts revisions session)
  "Salva la sessione e riusa le bozze già raccolte alla stessa revisione."
  (let* ((next (make-hash-table :test #'eq))
         (remaining gdev-workspaces--checkpoint-cache-limit))
    (setf (plist-get session :drafts)
          (mapcar (pcase-lambda (`(,key . ,buffer))
                    (let* ((revision (gethash buffer revisions))
                           (old (and gdev-workspaces--checkpoint-cache
                                     (gethash buffer gdev-workspaces--checkpoint-cache)))
                           (entry (if (equal (car old) revision) old
                                    (cons revision (cons key (gdev-drafts--snapshot buffer)))))
                           (bytes (string-bytes (plist-get (cddr entry) :text))))
                      (when (<= bytes remaining)
                        (puthash buffer entry next)
                        (cl-decf remaining bytes))
                      (cdr entry)))
                  (plist-get session :drafts)))
    (gdev-workspaces--write session drafts)
    next))

(defvar gdev-workspaces--checkpoint-timer nil
  "Salvataggio dello spazio in attesa della prossima pausa nella scrittura.")

(defconst gdev-workspaces--checkpoint-pause 2
  "Secondi di inattività prima di scrivere le bozze dovute.")

(defun gdev-workspaces-schedule-checkpoint ()
  "Rimanda il salvataggio delle bozze alla prossima pausa nella scrittura.
Copiare e scrivere un documento lungo richiede tempo: durante la
digitazione il salvataggio attende, se Emacs è già inattivo parte subito."
  (unless (memq gdev-workspaces--checkpoint-timer timer-idle-list)
    (setq gdev-workspaces--checkpoint-timer
          (run-with-idle-timer gdev-workspaces--checkpoint-pause nil
                               #'gdev-workspaces-checkpoint))))

(defun gdev-workspaces-checkpoint ()
  "Conserva periodicamente bozze, cartelle e disposizione degli spazi."
  (let* ((drafts (when gdev-drafts-hot-exit
                   (sort (gdev-workspaces--drafts)
                         :key (lambda (entry) (buffer-name (car entry)))
                         :lessp #'string-lessp)))
         (file (gdev-state-db-file))
         (revisions (make-hash-table :test #'eq))
         (session (gdev-workspaces--session
                   (tab-bar-tabs) drafts (lambda (buffer key) (cons key buffer))))
         ;; Solo le bozze riferite dagli spazi di questa finestra fanno
         ;; parte della sessione. Le altre non devono provocare scritture.
         (signature (cons (mapcar (pcase-lambda (`(,key . ,buffer))
                                   (cons buffer (puthash buffer
                                                         (gdev-workspaces--draft-revision buffer key)
                                                         revisions)))
                                 (plist-get session :drafts))
                          (gdev-workspaces--checkpoint-metadata session))))
    (when (and (or gdev-workspaces--session-active
                   (gdev-workspaces--session-populated-p session))
               (or (not (equal signature gdev-workspaces--checkpoint-signature))
                   (not (equal file gdev-workspaces--checkpoint-file))))
      (with-demoted-errors "Salvataggio delle bozze: %S"
        (setq gdev-workspaces--checkpoint-cache
              (gdev-workspaces--write-checkpoint file drafts revisions session)
              gdev-workspaces--checkpoint-file file
              gdev-workspaces--checkpoint-signature signature
              gdev-workspaces--session-active t)))))

(defun gdev-workspaces-save (&optional on-exit)
  "Salva gli spazi di lavoro senza cambiare scheda o gruppo editor.
Con ON-EXIT conserva il salvataggio precedente se l'avvio è rimasto vuoto.
Le bozze si includono quando `gdev-drafts-hot-exit' è attivo."
  (let* ((drafts (when gdev-drafts-hot-exit (gdev-workspaces--drafts)))
         (session (gdev-workspaces--session (tab-bar-tabs) drafts))
         (populated (gdev-workspaces--session-populated-p session)))
    (when (or (not on-exit) gdev-workspaces--session-active populated)
      (gdev-workspaces--write session drafts))))

(defun gdev-workspaces--link-tabs (records buffers &optional restored)
  "Collega le schede ai RECORDS della generazione SQLite confermata.
BUFFERS associa le chiavi delle bozze ai documenti vivi. RESTORED indica
il numero di scheda di ciascun record se l'ordine è diverso da quello salvato."
  (let ((tabs (vconcat (tab-bar-tabs))))
    (cl-loop for record in records for position from 0
             for index = (if restored (1- (pop restored)) position)
             for opened = (cl-loop for key in (plist-get record :files)
                                   for buffer = (and buffers (gethash key buffers))
                                   when buffer collect (cons key buffer))
             do (gdev-workspace-state-set
                 'gdev-workspaces-restored-drafts
                 ;; Anche una scheda senza bozze può cambiare nome e non
                 ;; deve essere identificata due volte alla prossima ripresa.
                 (cons gdev-workspaces--generation (cons position opened))
                 (aref tabs index)))))

(defun gdev-workspaces--set-generation (file id)
  "Allinea la cache alla generazione ID appena confermata in FILE.
Il salvataggio periodico la ripopola solo al termine della propria scrittura."
  (setq gdev-workspaces--generation (cons file id)
        gdev-workspaces--checkpoint-signature nil
        gdev-workspaces--checkpoint-file nil
        gdev-workspaces--checkpoint-cache nil))

(defun gdev-workspaces--write (session &optional drafts)
  "Sostituisci il salvataggio con SESSION e collega i buffer di DRAFTS."
  (unless (gdev-session-db-exists-p)
    (gdev-workspaces--keep-unrestored (gdev-state-file "gdev-workspaces.eld")))
  (let* ((file (gdev-state-db-file))
         (expected (and (equal file (car gdev-workspaces--generation)) (cdr gdev-workspaces--generation)))
         (id (gdev-session-db-save session "corrente" (not gdev-workspaces--session-active) expected)))
    (gdev-workspaces--set-generation file id)
    (gdev-workspaces--link-tabs
     (plist-get session :tabs)
     (gdev-workspaces--index-drafts
      (mapcar (pcase-lambda (`(,buffer . ,key)) (cons key buffer)) drafts) #'equal)))
  (setq gdev-workspaces--session-active t))

(defun gdev-workspaces-quit (restart)
  "Esci conservando le bozze.  Con RESTART riavvia e ripristina."
  (let* ((tabs (tab-bar-tabs))
         (draft-index (gdev-workspaces--index-drafts (gdev-workspaces--drafts) #'eq))
         (records (mapcar (lambda (tab) (gdev-workspaces--record tab draft-index)) tabs))
         (references (gdev-workspaces--referenced-files records))
         (other (lambda ()
                  (not (and draft-index (gethash (gethash (current-buffer) draft-index) references)))))
         (verb (if restart "riavviare" "uscire")))
    (when (or (files--buffers-needing-to-be-saved other)
              (run-hook-with-args-until-success 'save-some-buffers-functions 'query))
      (save-some-buffers nil other))
    (when (run-hook-with-args-until-failure 'kill-emacs-query-functions)
      (let* ((remaining (files--buffers-needing-to-be-saved other))
             (processes (and confirm-kill-processes
                             (seq-filter (lambda (process)
                                           (and (process-live-p process) (process-query-on-exit-flag process)))
                                         (process-list)))))
        (when (cond (remaining
                     (yes-or-no-p (format "Restano %d documenti da salvare%s. Vuoi %s comunque? "
                                          (length remaining)
                                          (if processes " e ci sono processi attivi" "") verb)))
                    (processes
                     (yes-or-no-p (format "Ci sono %d processi attivi. Vuoi interromperli e %s? "
                                          (length processes) verb)))
                    (confirm-kill-emacs (funcall confirm-kill-emacs (format "Vuoi %s da GDev? " verb)))
                    (t t))
          (let* ((gdev-session--restarting t)
                 (session (gdev-workspaces--session (tab-bar-tabs) (gdev-workspaces--drafts))))
            (if (or restart (plist-get session :drafts))
                (gdev-state-db-with (_db t)
                  (gdev-workspaces--write session)
                  (gdev-session--mark-restore))
              (gdev-workspaces-save t))
            (kill-emacs nil restart)))))))

(defun gdev-workspaces-save-on-exit ()
  "Salva la sessione dopo una chiusura confermata."
  (unless (or noninteractive gdev-session--restarting)
    (with-demoted-errors "Salvataggio della sessione: %S"
      (gdev-workspaces-save t))))

(defun gdev-workspaces--legacy-path (name files)
  "Cerca il nome di buffer NAME tra i percorsi FILES di una vecchia sessione."
  (when (stringp name)
    (let ((matches (seq-filter (lambda (file) (string-suffix-p (concat "/" name) file)) files)))
      (if (member name files) name (and (consp matches) (null (cdr matches)) (car matches))))))

(defun gdev-workspaces--read-legacy (file)
  "Legge i dati della sessione Tabspaces FILE."
  (with-temp-buffer
    (insert-file-contents file)
    (let (tabs projects (read-circle nil))
      (condition-case nil
          (while t
            (pcase (read (current-buffer))
              (`(setq tabspaces--session-list ',value) (setq tabs value))
              (`(setq tabspaces-project-tab-map ',value) (setq projects value))))
        (end-of-file nil))
      (list :active 0
            :tabs (cl-loop for (buffers name state) in tabs
                           for files = (delq nil (mapcar #'gdev-workspaces--local-path buffers))
                           for tree = (gdev-workspaces--map-tree
                                       (cdr state)
                                       (lambda (ref) (gdev-workspaces--legacy-path ref files)))
                           collect (list :name name :files files :project (car (rassoc name projects))
                                         :windows (when tree (cons (car state) tree))))))))

(defun gdev-workspaces--validate-session (session)
  "Verifica i record di SESSION prima di modificare schede o buffer."
  (let ((tabs (plist-get session :tabs))
        (drafts (plist-get session :drafts)))
    (unless (and (proper-list-p tabs)
                 (cl-every (lambda (record)
                             (and (plistp record)
                                  (stringp (plist-get record :name))
                                  (proper-list-p (plist-get record :files))
                                  (proper-list-p (plist-get record :folders))
                                  (proper-list-p (plist-get record :launch-selections))))
                           tabs)
                 (proper-list-p drafts)
                 (cl-every (lambda (entry)
                             (and (consp entry) (gdev-drafts--record-p (cdr entry))))
                           drafts))
      (error "Schede o bozze della sessione non valide")))
  session)

(defun gdev-workspaces--read-file (&optional only-file)
  "Legge la sessione corrente o, al primo avvio, la precedente sessione Tabspaces.
Con ONLY-FILE legge quel file e nessun altro."
  (let ((file (or only-file (gdev-state-file "gdev-workspaces.eld")))
        (legacy (and (not only-file)
                     (or (bound-and-true-p tabspaces-session-file)
                         (gdev-state-file "workspaces.eld")))))
    (condition-case err
        (cond ((file-exists-p file)
               (with-temp-buffer
                 (insert-file-contents file)
                 (let ((session (let ((read-circle nil)) (read (current-buffer)))))
                   (unless (eql (plist-get session :version) 1)
                     (error "Formato di sessione sconosciuto"))
                   (gdev-workspaces--validate-session session))))
              ((and legacy (file-exists-p legacy))
               (gdev-workspaces--validate-session (gdev-workspaces--read-legacy legacy))))
      (error (user-error "Impossibile leggere la sessione. %s" (error-message-string err))))))

(defun gdev-workspaces--read (&optional source)
  (cond ((integerp source) (gdev-session-db-read source))
        (source (gdev-workspaces--read-file source))
        (t (or (gdev-session-db-read "corrente") (gdev-workspaces--read-file)))))

(cl-defstruct gdev-workspaces--restore-transaction existing opened changes drafts)

(defun gdev-workspaces--remember-restore-buffer (transaction buffer)
  "Registra BUFFER se è stato creato durante TRANSACTION."
  (when (and transaction (buffer-live-p buffer)
             (not (memq buffer (gdev-workspaces--restore-transaction-existing transaction))))
    (cl-pushnew buffer (gdev-workspaces--restore-transaction-opened transaction)))
  buffer)

(defun gdev-workspaces--track-restored-buffer (transaction buffer)
  "Registra BUFFER in TRANSACTION. Restituisci t se ne serve l'annullamento."
  (if (memq buffer (gdev-workspaces--restore-transaction-existing transaction))
      (let ((changes (gdev-workspaces--restore-transaction-changes transaction)))
        (unless (assq buffer changes)
          (let ((group (prepare-change-group buffer)))
            (activate-change-group group)
            (setf (gdev-workspaces--restore-transaction-changes transaction)
                  (nconc group changes))))
        t)
    (gdev-workspaces--remember-restore-buffer transaction buffer)
    nil))

(defun gdev-workspaces--visit-restored-file (file transaction)
  "Visita FILE e registra in TRANSACTION un buffer aperto con successo."
  (or (find-buffer-visiting file)
      (gdev-workspaces--remember-restore-buffer
       transaction (gdev-drafts--visit-unopened-file file))))

(defun gdev-workspaces--restore-editor-layout (record buffers home)
  "Ripristina gli editor di RECORD usando BUFFERS e la vista iniziale HOME."
  (let ((state (plist-get record :windows))
        (before (current-window-configuration))
        (fallback (or (cdar buffers) home)))
    (condition-case err
        (if-let* ((tree (gdev-workspaces--map-tree
                         (cdr state)
                         (lambda (path) (cdr (assoc path buffers)))
                         (buffer-name home))))
            (progn
              (let ((ignore-window-parameters t))
                (gdev-window-state-put (cons (car state) tree) (window-main-window) 'safe))
              (gdev-layout-limit-restored-editors))
          (set-window-buffer (gdev-layout-editor) fallback))
      (error
       (set-window-configuration before)
       (set-window-buffer (gdev-layout-editor) fallback)
       (message "Disposizione di %s ridotta a un gruppo. %s"
                (plist-get record :name) (error-message-string err))))))

(defun gdev-workspaces--restore-draft (key draft recovered decoded transaction)
  "Riprendi DRAFT una sola volta per KEY, anche se compare in più spazi.
RECOVERED conserva i buffer aperti, DECODED le bozze binarie e TRANSACTION
le modifiche da annullare in caso di errore."
  (or (gethash key recovered)
      (let ((buffer (gdev-drafts--restore
                     draft (and decoded (gethash key decoded))
                     (when transaction
                       (lambda (buffer)
                         (gdev-workspaces--track-restored-buffer transaction buffer))))))
        (when transaction
          (push (cons buffer draft) (gdev-workspaces--restore-transaction-drafts transaction)))
        (puthash key buffer recovered))))

(defun gdev-workspaces--restore-tab (record draft-index recovered &optional decoded transaction)
  "Ripristina RECORD usando DRAFT-INDEX e riutilizzando i buffer RECOVERED.
DECODED contiene le bozze binarie già convalidate. TRANSACTION registra
i buffer aperti o modificati durante il ripristino."
  (tab-bar-rename-tab (plist-get record :name))
  (when-let* ((project (gdev-workspaces--local-path (plist-get record :project)))
              ((boundp 'tabspaces-project-tab-map)))
    (setf (alist-get project tabspaces-project-tab-map nil nil #'equal) (plist-get record :name)))
  (let* ((root (gdev-workspaces--local-path (plist-get record :root)))
         (folder (gdev-workspaces--local-path (plist-get record :folder)))
         (roots (cl-loop for path in (plist-get record :folders)
                         for local = (gdev-workspaces--local-path path)
                         when (and local (file-directory-p local))
                         collect (file-name-as-directory local)))
         (buffers (cl-loop for path in (plist-get record :files)
                           for draft = (and draft-index (gethash path draft-index))
                           for buffer = (cond (draft (gdev-workspaces--restore-draft
                                                      path draft recovered decoded transaction))
                                             ((and (gdev-workspaces--local-path path) (file-regular-p path))
                                              (with-demoted-errors "Documento della sessione: %S"
                                                (gdev-workspaces--visit-restored-file path transaction))))
                           when buffer collect (cons path buffer)))
         (home (gdev-workspaces--remember-restore-buffer transaction (gdev-layout-home-buffer))))
    (set-frame-parameter nil 'buffer-list (mapcar #'cdr buffers))
    (gdev-workspace-state-update
     (append
      (if roots
          (gdev-workspace-root-fields (delete-dups roots))
        (append (when (and root (file-directory-p root))
                  (list (cons 'gdev-layout-explorer-root root)))
                (when (and folder (file-directory-p folder))
                  (list (cons 'gdev-layout-folder folder)))))
      `((gdev-layout-explorer-width . ,(plist-get record :explorer-width)))
      (cl-loop for (property . field) in gdev-workspaces--stored-fields
               for value = (plist-get record property)
               when (gdev-workspace-state-saved-p field)
               collect (cons field
                             (pcase property
                               (:commands-visibility (and (memq value '(shown hidden)) value))
                               (:commands-width (and (natnump value) value))
                               (:launch-selections (gdev-workspaces--launch-selections value))
                               (:panel (gdev-workspaces--panel-session value))
                               (_ value))))))
    (when (and (not (plist-get record :activity))
               (gdev-workspace-state-get 'gdev-layout-explorer-root)
               (plist-get record :explorer-visible)
               (fboundp 'gdev-sidebar-show))
      (unwind-protect
          (with-demoted-errors "Esplora file: %S" (gdev-sidebar-show (or (car roots) root) t))
        (gdev-workspaces--remember-restore-buffer
         transaction (gdev-workspace-state-get 'gdev-layout-explorer-buffer))))
    (gdev-workspaces--restore-editor-layout record buffers home)))

(defun gdev-workspaces--initial-tab-p (tabs)
  "Restituisce non nil se TABS contiene soltanto la schermata d'avvio."
  (and (null (cdr tabs))
       (not (gdev-layout-split-p))
       (with-current-buffer (window-buffer (gdev-layout-editor))
         (or (derived-mode-p 'gdev-dashboard-mode)
             (and (equal (buffer-name) "*scratch*") (not (buffer-modified-p)))))
       (not (plist-get (gdev-workspaces--record (car tabs)) :files))
       (not (gdev-workspace-state-get 'gdev-layout-explorer-root))
       (not (gdev-workspace-state-get 'gdev-layout-folder))
       (seq-every-p (lambda (buffer) (equal (buffer-name buffer) "*Warnings*"))
                    (gdev-layout--panel-buffers))))

(defun gdev-workspaces--apply-session (tabs apply-session)
  "Esegui APPLY-SESSION con un ripristino delle risorse GDev in caso di errore.
TABS è l'elenco delle schede prima dell'operazione."
  (let* ((frame (selected-frame))
         (windows (current-window-configuration frame))
         (parameters (mapcar (lambda (key) (cons key (frame-parameter frame key)))
                             '(buffer-list buried-buffer-list gdev-layout-focus tab-bar-lines)))
         (original-tabs (copy-sequence tabs))
         (tab-entries (mapcar #'gdev-workspace-state-snapshot tabs))
         (projects (when (boundp 'tabspaces-project-tab-map)
                     (cons t (copy-alist tabspaces-project-tab-map))))
         (tabs-visible tab-bar-mode)
         (history-back (gethash frame tab-bar-history-back))
         (history-forward (gethash frame tab-bar-history-forward))
         (history-omit tab-bar-history-omit)
         (transaction (make-gdev-workspaces--restore-transaction :existing (buffer-list)))
         committed)
    (unwind-protect
        (progn
          (funcall apply-session transaction)
          (accept-change-group (gdev-workspaces--restore-transaction-changes transaction))
          (setq committed t)
          (pcase-dolist (`(,buffer . ,draft) (gdev-workspaces--restore-transaction-drafts transaction))
            (gdev-drafts--protect-restored buffer draft)))
      (unless committed
        (let ((inhibit-quit t))
          (dolist (change (gdev-workspaces--restore-transaction-changes transaction))
            (when (buffer-live-p (car change))
              (with-demoted-errors "Ripristino di un documento: %S"
                (cancel-change-group (list change))
                (with-current-buffer (car change)
                  (set-buffer-modified-p nil)))))
          (when projects (setq tabspaces-project-tab-map (cdr projects)))
          (when (frame-live-p frame)
            (mapc #'gdev-workspace-state-restore tab-entries)
            (tab-bar-tabs-set original-tabs frame)
            (puthash frame history-back tab-bar-history-back)
            (puthash frame history-forward tab-bar-history-forward)
            (setq tab-bar-history-omit history-omit)
            (with-demoted-errors "Ripristino delle finestre: %S"
              (unless (eq tabs-visible tab-bar-mode)
                (tab-bar-mode (if tabs-visible 1 -1)))
              (set-window-configuration windows)
              (modify-frame-parameters frame parameters)
              (force-mode-line-update t)))
          (dolist (buffer (gdev-workspaces--restore-transaction-opened transaction))
            (when (buffer-live-p buffer)
              (with-demoted-errors "Chiusura di un documento del ripristino: %S"
                (with-current-buffer buffer (set-buffer-modified-p nil))
                (kill-buffer buffer)))))))))

(defun gdev-workspaces--restored-name (record existing draft-index)
  "Scegli un nome libero se una scheda omonima nasconderebbe RECORD.
EXISTING elenca i nomi occupati e DRAFT-INDEX associa i percorsi alle bozze."
  (let* ((name (plist-get record :name))
         (draft (and draft-index
                     (seq-some (lambda (path) (gethash path draft-index)) (plist-get record :files)))))
    (if (member name existing)
        (cl-loop for n from 1
                 for candidate = (cond ((not draft) (format "%s (%d)" name (1+ n)))
                                       ((= n 1) (concat name " (bozze)"))
                                       (t (format "%s (bozze %d)" name n)))
                 unless (member candidate existing) return candidate)
      name)))

(defun gdev-workspaces--restore-records (session drafts)
  "Aggiungi in memoria uno spazio per le DRAFTS rimaste senza scheda in SESSION."
  (let* ((records (plist-get session :tabs))
         (references (and drafts (gdev-workspaces--referenced-files records)))
         (missing (cl-loop for (key . _) in drafts
                           unless (gethash key references) collect key)))
    (if missing
        (append records (list (list :name "Bozze recuperate" :files (delete-dups missing))))
      records)))

(defun gdev-workspaces--resumed-tabs (tabs generation recovered)
  "Ritrova le schede di GENERATION e le bozze ancora aperte in TABS.
Popola RECOVERED anche per le schede riprese solo in parte, così le
modifiche ai documenti ancora in uso restano intatte."
  (cl-loop for tab in tabs for index from 0
           for origin = (gdev-workspace-state-read 'gdev-workspaces-restored-drafts tab)
           when (equal generation (car origin))
           collect (progn
                     (pcase-dolist (`(,key . ,buffer) (cddr origin))
                       (when (buffer-live-p buffer) (puthash key buffer recovered)))
                     (cons (cadr origin) index))))

(defun gdev-workspaces--reopen-documents (index tab record draft-index recovered decoded transaction)
  "Riprendi i documenti di RECORD chiusi nella scheda TAB alla posizione INDEX.
Usa DRAFT-INDEX, RECOVERED, DECODED e TRANSACTION come per una scheda nuova.
Conserva i riquadri e gli altri documenti dello spazio già aperto."
  (let* ((origin (gdev-workspace-state-read 'gdev-workspaces-restored-drafts tab))
         (missing (cl-loop for (key . buffer) in (cddr origin)
                           unless (buffer-live-p buffer) collect key))
         (files (cl-loop for path in (plist-get record :files)
                         when (and (gdev-workspaces--local-path path)
                                   (not (and draft-index (gethash path draft-index)))
                                   (not (find-buffer-visiting path)) (file-regular-p path))
                         collect path)))
    (when (or missing files)
      (tab-bar-select-tab (1+ index))
      (let ((editor (gdev-layout-editor))
            (buffers (append
                      (cl-loop for key in missing
                               collect (gdev-workspaces--restore-draft
                                        key (gethash key draft-index) recovered decoded transaction))
                      (cl-loop for file in files
                               for buffer = (with-demoted-errors "Documento della sessione: %S"
                                              (gdev-workspaces--visit-restored-file file transaction))
                               when buffer collect buffer))))
        (when buffers
          (set-frame-parameter nil 'buffer-list
                               (append (frame-parameter nil 'buffer-list) buffers))
          (when (with-current-buffer (window-buffer editor)
                  (derived-mode-p 'gdev-layout-empty-mode 'gdev-dashboard-mode))
            (set-window-buffer editor (car buffers))))))))

(defun gdev-workspaces-restore (&optional file)
  "Riprende la sessione lasciando intatti gli spazi di lavoro già in uso.
Con FILE legge quel salvataggio al posto di quello corrente."
  (let* ((session (gdev-workspaces--read file))
         ;; Le viste si riaprono dal loro stato, non dal testo salvato.
         (drafts (seq-remove (lambda (entry) (gdev-drafts--view-p (cdr entry)))
                             (plist-get session :drafts)))
         (records (or (gdev-workspaces--restore-records session drafts)
                      (user-error "Nessuna sessione da riprendere")))
         (draft-index (gdev-workspaces--index-drafts drafts #'equal))
         (decoded (gdev-drafts--decode-binary-records drafts))
         (recovered (make-hash-table :test #'equal))
         (tabs (tab-bar-tabs))
         (generation (and (plist-get session :generazione)
                          (cons (gdev-state-db-file) (plist-get session :generazione))))
         (resumed (and generation (gdev-workspaces--resumed-tabs tabs generation recovered)))
         (reuse (and (not resumed) (gdev-workspaces--initial-tab-p tabs)))
         (reserved (and (not reuse) (mapcar (lambda (tab) (alist-get 'name (cdr tab))) tabs)))
         (count (length tabs))
         (active (plist-get session :active))
         (gdev-layout--displaying t)
         (switch-to-buffer-obey-display-actions nil)
         (tab-bar-new-tab-choice #'gdev-layout-home-buffer)
         restored)
    (gdev-workspaces--apply-session
     tabs
     (lambda (transaction)
       ;; Generazione e posizione salvata identificano uno spazio anche
       ;; quando non ha bozze oppure è stato rinominato.
       (cl-loop for record in records for position from 0 do
         (let ((index (alist-get position resumed)))
           (if index
               (gdev-workspaces--reopen-documents
                index (nth index tabs) record draft-index recovered decoded transaction)
             (if reuse
                 (progn
                   (setq reuse nil index 0)
                   (let ((ignore-window-parameters t))
                     (delete-other-windows (gdev-layout-editor)))
                   (tab-bar-tabs-set nil))
               (tab-bar-new-tab-to -1)
               (setq index count count (1+ count)))
             (let ((name (gdev-workspaces--restored-name record reserved draft-index)))
               (push name reserved)
               (gdev-workspaces--restore-tab (plist-put (copy-sequence record) :name name)
                                             draft-index recovered decoded transaction)))
           (push (1+ index) restored)))
       (setq restored (nreverse restored))
       (tab-bar-select-tab (or (and (natnump active) (nth active restored)) (car restored)))
       ;; La sostituzione del contenuto di una finestra senza geometria
       ;; salvata lascia il buffer corrente sulla schermata iniziale.
       (select-window (selected-window) 'norecord)
       (let ((id (cond ((plist-get session :generazione) (gdev-session-db-resume session (integerp file)))
                       ((not file)
                        (gdev-state-db-with (db t)
                          (or (car (gdev-session-db--row db "corrente"))
                              (gdev-session-db-save session "corrente"))))
                       ((member file (gdev-workspaces--interrupted-files))
                        (gdev-session-db-save session "corrente" t)))))
         (when id
           (gdev-workspaces--set-generation (gdev-state-db-file) id)
           (gdev-workspaces--link-tabs records recovered restored)))))
    (when (plist-get session :generazione) (gdev-scoped-options-update-buffers))
    (setq gdev-workspaces--session-active t)
    (message "Sessione ripresa")))

(provide 'gdev-workspaces)
;;; gdev-workspaces.el ends here
