;;; config.el --- :tools git: stato, richieste di integrazione e differenze -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;;   C-c g g  C-x g    stato del repository in Hit: prepara
;;                     i blocchi con s, registra le modifiche con c c.
;;                     Il titolo riunisce repository e ramo. I conteggi
;;                     restano separati dalle azioni. In caso di conflitto
;;                     Hit evidenzia Differenze. Quando i rami divergono
;;                     e il lavoro è pronto, evidenzia Cronologia.
;;   C-c g d / f       tutti i comandi di Hit / i comandi su questo file
;;   Hit > Guida di Hit  manuale in italiano, disponibile anche in Info
;;   C-c g B           autori riga per riga, senza lasciare l'area
;;                     di testo
;;   C-c g L           cronologia di questo file
;;   C-c g F           Forge: richieste di integrazione e
;;                     segnalazioni dentro Hit
;;   C-c g D           differenze strutturali (difftastic) della modifica
;;                     sotto il cursore
;;   C-c p l           elenco dei TODO/FIXME dell'archivio Git
;;
;; Forge richiede una chiave d'accesso di GitHub, salvata una
;; volta sola nel Portachiavi:
;;   security add-internet-password -a "UTENTE^forge" -s api.github.com -w
;; `git commit' digitato in un interprete dei comandi locale di GDev apre il
;; messaggio in questo Emacs.
;; Il Convertitore regex GDev (pcre2el), usato dai Promemoria di Hit,
;; mantiene le espressioni PCRE e i flag del minibuffer nel fork locale.

;;; Code:

(require 'gdev-lib)
(require 'gdev-layout)
(require 'gdev-ui)
(require 'button)
(require 'cl-lib)
(require 'map)

(require 'gdev-keys)

(declare-function magit-git-lines "magit-git" (&rest args))
(declare-function magit-list-untracked-files "magit-git" (&optional files))
(declare-function magit-refresh-buffer "magit-mode" (&rest args))
(defvar magit-buffer-diff-files)

(eval-and-compile
  ;; Il quickstart può ancora conoscere una vecchia installazione ELPA.
  (dolist (name '(magit magit-section))
    (let ((directory (gdev-bundled-package-directory name)))
      (setq load-path (cons directory (delete directory load-path))))))

;; Le dipendenze del fork vengono conservate da gdev sync.
(use-package compat :ensure t)
(use-package cond-let :ensure t)
(use-package llama :ensure t)
(use-package seq :ensure t)
(use-package transient :ensure t)

(declare-function magit-display-buffer-same-window-except-diff-v1 "magit-mode")
(declare-function magit-restore-window-configuration "magit-mode")
;; Serve alla macro di with-editor, che la espande: nessun uso esplicito.
(declare-function with-editor--setup "with-editor" ())
(declare-function gdev-merge-conflict-file "../../ui/workbench/gdev-merge" (file))
(defvar magit-ediff-preview-conflicts-function)
(defvar with-editor-previous-winconf)

(with-eval-after-load 'magit-ediff
  (when (gdev-module-p :ui 'workbench)
    (autoload 'gdev-merge-conflict-file "gdev-merge")
    (setq magit-ediff-preview-conflicts-function #'gdev-merge-conflict-file)))

(defun gdev-git--display-buffer (buffer)
  "Mostra BUFFER secondo le regole dei riquadri attive."
  (if gdev-layout-mode
      (display-buffer buffer)
    (magit-display-buffer-same-window-except-diff-v1 buffer)))

(defun gdev-git--bury-buffer (kill-buffer)
  "Chiude la vista di Hit corrente, eliminandone l'area di testo con KILL-BUFFER."
  (if gdev-layout-mode
      (quit-window kill-buffer)
    (magit-restore-window-configuration kill-buffer)))

(defun gdev-git--keep-layout-after-edit ()
  "Conserva la disposizione corrente quando si conclude una modifica Git."
  (when gdev-layout-mode
    (setq with-editor-previous-winconf nil)))

(defun gdev-git--restore-layout (restore configuration)
  "Delega a RESTORE il ripristino di CONFIGURATION fuori dal layout gestito."
  (unless gdev-layout-mode
    (funcall restore configuration)))

;;;; Nomi dei comandi

(defconst gdev-git--command-labels
  '((gdev-git-status . "Stato Git")
    (magit-status . "Apri Hit")
    (magit-status-here . "Mostra il file in Hit")
    (magit-dispatch . "Comandi di Hit")
    (magit-file-dispatch . "Comandi di Hit sul file")
    (magit-log-buffer-file . "Cronologia del file")
    (magit-blame-addition . "Autori riga per riga")
    (magit-branch-checkout . "Cambia ramo")
    (magit-clone . "Clona il repository")
    (magit-init . "Inizializza il repository")
    (magit-stage-file . "Prepara il file")
    (magit-unstage-file . "Rimuovi il file dall’indice")
    (magit-refresh . "Aggiorna lo stato")
    (magit-refresh-all . "Aggiorna tutte le viste")
    (magit-diff . "Differenze")
    (magit-log . "Cronologia")
    (magit-commit . "Registra")
    (magit-commit-create . "Registra le modifiche")
    (magit-fetch . "Aggiorna i riferimenti remoti")
    (magit-pull . "Scarica e integra")
    (magit-push . "Invia")
    (magit-branch . "Rami")
    (magit-info . "Guida di Hit")
    (magit-edit-thing . "Modifica l'elemento")
    (magit-browse-thing . "Apri l'elemento nel navigatore")
    (magit-copy-thing . "Copia l'elemento")
    (magit-copy-buffer-revision . "Copia la revisione mostrata")
    (magit-next-reference . "Riferimento successivo")
    (magit-previous-reference . "Riferimento precedente")
    (magit-go-backward . "Vista precedente")
    (magit-go-forward . "Vista successiva")
    (magit-section-forward-sibling . "Sezione successiva, stesso livello")
    (magit-section-backward-sibling . "Sezione precedente, stesso livello")
    (magit-section-show-level-1-all . "Tutte le sezioni al livello 1")
    (magit-section-show-level-2-all . "Tutte le sezioni al livello 2")
    (magit-section-show-level-3-all . "Tutte le sezioni al livello 3")
    (magit-section-show-level-4-all . "Tutte le sezioni al livello 4")
    (magit-add-change-log-entry . "Voce nel ChangeLog")
    (magit-add-change-log-entry-other-window . "Voce nel ChangeLog, altro riquadro")
    (magit-diff-edit-hunk-commit . "Modifica il commit del blocco")
    (magit-diff-trace-definition . "Cronologia della definizione")
    (magit-diff-visit-file-other-window . "Apri il file in un altro riquadro")
    (magit-diff-visit-file-other-frame . "Apri il file in un'altra finestra")
    (magit-diff-while-committing . "Differenze del commit in corso")
    (magit-dired-jump . "Apri la cartella del file")
    (magit-log-move-to-parent . "Vai al commit padre"))
  "Etichette dei comandi di Hit mostrati senza menu, come in which-key.")

;; which-key e i menu mostrano «Hit» e queste etichette, mai il nome del fork;
;; in M-x i comandi si chiamano hit-…
(gdev-keys-register-commands "magit-" "Hit" :labels gdev-git--command-labels :alias "hit-")

(defun gdev-git--summary (lines)
  "Riassume LINES, l'uscita di git status --porcelain=v2 --branch.
Restituisce una lista di proprietà con :branch, :upstream, :ahead,
:behind, :staged, :unstaged, :untracked e :conflicts. Senza risposta
imposta :unavailable, perché --branch produce dati anche senza modifiche."
  (let ((summary (list :ahead 0 :behind 0 :staged 0 :unstaged 0 :untracked 0 :conflicts 0)))
    (unless lines (setq summary (plist-put summary :unavailable t)))
    (dolist (line lines)
      (cond
       ((string-prefix-p "# branch.head " line)
        (let ((branch (substring line 14)))
          (setq summary (plist-put summary :branch (unless (equal branch "(detached)") branch)))))
       ((string-prefix-p "# branch.upstream " line)
        (setq summary (plist-put summary :upstream (substring line 18))))
       ((string-match "\\`# branch\\.ab \\+\\([0-9]+\\) -\\([0-9]+\\)" line)
        (setq summary (plist-put summary :ahead (string-to-number (match-string 1 line))))
        (setq summary (plist-put summary :behind (string-to-number (match-string 2 line)))))
       ((string-match "\\`[12] \\(.\\)\\(.\\) " line)
        (unless (equal (match-string 1 line) ".")
          (cl-incf (plist-get summary :staged)))
        (unless (equal (match-string 2 line) ".")
          (cl-incf (plist-get summary :unstaged))))
       ((string-prefix-p "u " line) (cl-incf (plist-get summary :conflicts)))
       ((string-prefix-p "? " line) (cl-incf (plist-get summary :untracked)))))
    summary))

(defun gdev-git--count (count one many)
  "Descrive COUNT con ONE al singolare o con il formato MANY."
  (if (= count 1) one (format many count)))

(defun gdev-git--badges (summary)
  "Restituisce gli stati da mostrare per SUMMARY, ciascuno con icona e testo."
  (pcase-let (((map :ahead :behind :staged :unstaged :untracked :conflicts) summary))
    (or (delq nil
              (list (when (> conflicts 0)
                      (list "status-failure" 'gdev-ui-status-error
                            (gdev-git--count conflicts "1 conflitto" "%d conflitti")))
                    (when (> staged 0)
                      (list "status-success" 'gdev-ui-status-success
                            (gdev-git--count staged "1 nell'indice" "%d nell'indice")))
                    (when (> unstaged 0)
                      (list "git-diff" 'gdev-ui-status-warning
                            (gdev-git--count unstaged "1 da preparare" "%d da preparare")))
                    (when (> untracked 0)
                      (list "file" 'gdev-ui-secondary
                            (gdev-git--count untracked "1 non tracciato" "%d non tracciati")))
                    (when (> ahead 0)
                      (list "push" 'gdev-ui-action
                            (gdev-git--count ahead "1 da inviare" "%d da inviare")))
                    (when (> behind 0)
                      (list "pull" 'gdev-ui-action
                            (gdev-git--count behind "1 da scaricare" "%d da scaricare")))))
        (if (plist-get summary :unavailable)
            (list (list "status-pending" 'gdev-ui-status-warning "Stato non disponibile"))
          (list (list "status-success" 'gdev-ui-status-success "Albero di lavoro pulito"))))))

(defun gdev-git--actions (summary)
  "Azioni dell'intestazione di Hit, con la principale scelta da SUMMARY."
  (pcase-let* (((map :ahead :behind :staged :unstaged :conflicts) summary)
               (primary (cond ((> conflicts 0) 'diff)
                              ((> staged 0) 'commit)
                              ((> unstaged 0) 'diff)
                              ((and (> ahead 0) (> behind 0)) 'log)
                              ((> ahead 0) 'push)
                              ((> behind 0) 'pull))))
    (delq nil
          (list (list "git-commit" "●" "Registra" #'magit-commit :primary (eq primary 'commit)
                      :help "Registra le modifiche nell’indice · c")
                (list "push" "↑" "Invia" #'magit-push :primary (eq primary 'push)
                      :help "Invia le registrazioni al ramo remoto · P")
                (list "pull" "↓" "Scarica" #'magit-pull :primary (eq primary 'pull)
                      :help "Scarica e integra le modifiche remote · F")
                (list "git-diff" "±" "Differenze" #'magit-diff :primary (eq primary 'diff)
                      :help "Differenze · d")
                (list "git-history" "↶" "Cronologia" #'magit-log :primary (eq primary 'log)
                      :help "Cronologia · l")
                (list "git" "⑂" "Rami" #'magit-branch :help "Rami · b")
                (when (fboundp 'gdev-github-overview)
                  (list "repository" "▣" "HitHub" #'gdev-github-overview
                        :help "Richieste, segnalazioni ed esecuzioni su GitHub · C-c g h h"))))))

(defvar-local gdev-git--header nil
  "Riassunto e larghezza in pixel dell'intestazione mostrata: (SUMMARY . WIDTH).")

(defun gdev-git--header-width ()
  "Larghezza in pixel disponibile per l'intestazione di Hit.
Prima della comparsa usa l'editor, dove lo stato si aprirà."
  (or (gdev-ui-buffer-pixel-width)
      (let ((window (and (bound-and-true-p gdev-layout-mode) (gdev-layout-editor))))
        (and (window-live-p window) (window-body-width window t)))
      (* 80 (frame-char-width))))

(defun gdev-git--insert-header-row (items width)
  "Inserisci gli elementi di ITEMS entro WIDTH, tenendo intere le etichette."
  (let ((used 0)
        (gap (gdev-ui-string-pixel-width "   ")))
    (dolist (item items)
      (let* ((text (gdev-ui-fit-text item width #'gdev-ui-string-pixel-width))
             (size (gdev-ui-string-pixel-width text)))
        (unless (eq item text)
          (put-text-property 0 (length text) 'help-echo (get-text-property 0 'help-echo item) text))
        (unless (zerop used)
          (if (> (+ used gap size) width)
              (progn (insert "\n") (setq used 0))
            (insert "   ") (setq used (+ used gap))))
        (insert text)
        (setq used (+ used size))))
    (insert "\n")))

(defun gdev-git--move-action (direction)
  "Percorri le azioni dell’intestazione in DIRECTION, annunciandone l’aiuto."
  (when-let* ((start (text-property-any (point-min) (point-max) 'gdev-git-header t)))
    (save-restriction
      (narrow-to-region start (or (next-single-property-change start 'gdev-git-header) (point-max)))
      (forward-button direction t t t))))

(defvar-keymap gdev-git--header-map
  :doc "Raggiungi le azioni anche dal titolo senza richiudere la sezione radice."
  "TAB" (lambda () (interactive) (gdev-git--move-action 1))
  "<tab>" (lambda () (interactive) (gdev-git--move-action 1))
  "<backtab>" (lambda () (interactive) (gdev-git--move-action -1)))

;; La faccia della categoria avrebbe precedenza su font-lock-face e
;; annullerebbe il carattere di sistema alla prima colorazione di Magit.
(define-button-type 'gdev-git-action :supertype 'gdev-ui-action 'face nil
  'keymap (make-composed-keymap gdev-git--header-map gdev-ui-action-map))

(defun gdev-git--style-header (start end)
  "Conserva i caratteri dei controlli tra START ed END dopo il ridisegno."
  ;; Font Lock ricostruisce la proprietà face a ogni aggiornamento di Hit.
  ;; Copia soltanto i tratti dell’intestazione, mai il contenuto del diff.
  (let ((pos start) next)
    (while (< pos end)
      (setq next (next-single-property-change pos 'face nil end))
      (when-let* ((face (get-text-property pos 'face)))
        (put-text-property pos next 'font-lock-face (list face 'variable-pitch)))
      (setq pos next)))
  (let ((pos start) next)
    (while (< pos end)
      (setq next (next-single-property-change pos 'button nil end))
      (unless (get-text-property pos 'button)
        (put-text-property pos next 'keymap gdev-git--header-map))
      (setq pos next)))
  (save-excursion
    (goto-char start)
    (while (search-forward "\n" end t)
      (put-text-property (1- (point)) (point) 'line-height
                         (if (eq (char-before (1- (point))) ?\n) 0.6 1.4)))))

(defun gdev-git--insert-header-text (summary width)
  "Inserisci l'intestazione di Hit per SUMMARY disposta in WIDTH pixel."
  (let* ((start (point))
         ;; Misura con lo stesso carattere di sistema usato per la resa.
         (face-remapping-alist (copy-sequence face-remapping-alist))
         (branch (plist-get summary :branch))
         (upstream (plist-get summary :upstream))
         (path (abbreviate-file-name default-directory))
         (name (file-name-nondirectory (directory-file-name default-directory)))
         (title (gdev-ui-badge "repository" "▣" 'gdev-ui-view-title
                               (if (string-empty-p name) path name) path))
         (ref (cond ((plist-get summary :unavailable) nil)
                    (branch
                     (let ((suffix (if upstream (concat " → " upstream) " · senza ramo remoto")))
                       (propertize (concat (gdev-ui-badge "git" "⑂" 'gdev-ui-view-heading branch)
                                           (propertize suffix 'face 'gdev-ui-secondary))
                                   'help-echo (concat branch suffix))))
                    (t (gdev-ui-badge "git" "⑂" 'gdev-ui-status-warning "HEAD scollegata"
                                      "HEAD scollegata")))))
    (dolist (face '(gdev-ui-action gdev-ui-action-primary gdev-ui-view-heading
                    gdev-ui-status-warning gdev-ui-status-error gdev-ui-status-success
                    gdev-ui-secondary))
      (face-remap-add-relative face 'variable-pitch))
    ;; L'identità occupa una sola riga se c'è spazio. I conteggi iniziano
    ;; insieme su una nuova riga e hanno precedenza le anomalie.
    (gdev-git--insert-header-row (delq nil (list title ref)) width)
    (gdev-git--insert-header-row
     (mapcar (pcase-lambda (`(,icon ,face ,label)) (gdev-ui-badge icon "•" face label label))
             (gdev-git--badges summary)) width)
    (insert "\n")
    (gdev-ui-insert-actions (gdev-git--actions summary) width 'gdev-git-action)
    (insert "\n")
    (gdev-git--style-header start (point))))

(defvar gdev-git--untracked nil
  "Durante un aggiornamento di Hit, buffer e prima lettura dei file non tracciati.")

(defun gdev-git--list-untracked (list-files &optional filter)
  "Condividi tra intestazione e sezione il risultato di LIST-FILES per FILTER."
  (cond ((not (eq (car gdev-git--untracked) (current-buffer))) (funcall list-files filter))
        ((null (cdr gdev-git--untracked))
         (let ((files (funcall list-files filter)))
           (setcdr gdev-git--untracked (cons filter files))
           files))
        ((equal (cadr gdev-git--untracked) filter) (cddr gdev-git--untracked))
        (t (funcall list-files filter))))

(defun gdev-git--insert-header ()
  "Mostra in cima allo stato di Hit archivio, ramo, modifiche e azioni."
  ;; Hit privilegia le impostazioni del buffer e del repository rispetto
  ;; alla configurazione globale di Git. Evita una seconda scansione.
  (let* ((shared (eq (car gdev-git--untracked) (current-buffer)))
         (filter (and shared magit-buffer-diff-files (cons "--" magit-buffer-diff-files)))
         (summary (gdev-git--summary
                   (magit-git-lines "status" "--porcelain=v2" "--branch"
                                    (and shared "--untracked-files=no") filter)))
         (width (gdev-git--header-width))
         (start (point)))
    (when shared
      (setf (plist-get summary :untracked) (length (magit-list-untracked-files filter))))
    (gdev-git--insert-header-text summary width)
    (put-text-property start (point) 'gdev-git-header t)
    (setq gdev-git--header (cons summary width))))

(defun gdev-git--keep-actions (render &rest args)
  "Ridisegna con RENDER e ARGS e ritrova il comando in ciascuna finestra."
  (let (targets)
    (dolist (window (or (get-buffer-window-list nil 'nomini t) '(nil)))
      (let ((pos (if window (window-point window) (point))))
        (when-let* ((pos)
                    ((<= (point-min) pos (point-max)))
                    ((get-text-property pos 'gdev-git-header))
                    (command (get-text-property pos 'gdev-ui-command))
                    (button (button-at pos)))
          (push (list window command (- pos (button-start button))) targets))))
    (prog1 (apply render args)
      (when-let* ((targets)
                  (start (text-property-any (point-min) (point-max) 'gdev-git-header t))
                  (end (or (next-single-property-change start 'gdev-git-header) (point-max))))
        (pcase-dolist (`(,window ,command ,offset) targets)
          (when-let* ((start (text-property-any start end 'gdev-ui-command command))
                      (button (button-at start))
                      (pos (min (+ start offset) (1- (button-end button)))))
            (cond ((null window) (goto-char pos))
                  ((and (window-live-p window) (eq (window-buffer window) (current-buffer)))
                   (set-window-point window pos)))))))))

(defun gdev-git--refresh-status (refresh &rest args)
  "Conserva la selezione di Hit durante REFRESH con ARGS."
  (if (not (derived-mode-p 'magit-status-mode))
      (apply refresh args)
    (let ((gdev-git--untracked (list (current-buffer))))
      ;; Se il chiamante chiede un file specifico, rispetta la sua selezione.
      (if (or (car args) (plist-get (cdr args) :select-section))
          (apply refresh args)
        (apply #'gdev-git--keep-actions refresh args)))))

(defun gdev-git--rewrap-header (window)
  "Ridispone l'intestazione di Hit quando cambia la larghezza di WINDOW.
Usa la finestra più stretta che mostra lo stato e il riassunto già letto,
quindi non esegue git."
  (with-current-buffer (window-buffer window)
    (pcase-let ((`(,summary . ,width) gdev-git--header)
                (current (gdev-git--header-width)))
      (when-let* (((and summary (/= width current)))
                  (start (text-property-any (point-min) (point-max) 'gdev-git-header t))
                  (end (or (next-single-property-change start 'gdev-git-header) (point-max))))
        (let ((inhibit-read-only t)
              (buffer-undo-list t)
              (section (get-text-property start 'magit-section)))
          (let ((modified (buffer-modified-p)))
            (unwind-protect
                (gdev-git--keep-actions
                 (lambda ()
                   (save-excursion
                     ;; Inserire prima dei segni delle sezioni ne conserva le posizioni.
                     (goto-char start)
                     (gdev-git--insert-header-text summary current)
                     (add-text-properties start (point) (list 'gdev-git-header t 'magit-section section))
                     (delete-region (point) (+ (point) (- end start))))))
              (restore-buffer-modified-p modified))))
        (setq gdev-git--header (cons summary current))))))

(defvar-local gdev-git--theme-stale nil
  "Non nil se il tema è cambiato mentre questo stato di Hit non era visibile.")

(defun gdev-git--refresh-stale (buffer)
  "Ridisegna lo stato di Hit in BUFFER se il tema è cambiato in sua assenza."
  (when (buffer-live-p buffer)
    (with-current-buffer buffer
      (when gdev-git--theme-stale
        (setq gdev-git--theme-stale nil)
        ;; Una cartella sparita non deve produrre un errore a ogni visita.
        (with-demoted-errors "Hit: %S"
          (gdev-git--keep-actions #'magit-refresh-buffer))))))

(defun gdev-git--on-display (&optional _window)
  "Quando lo stato di Hit torna visibile, ridisegna le icone se il tema è cambiato."
  (when gdev-git--theme-stale
    (run-at-time 0 nil #'gdev-git--refresh-stale (current-buffer))))

(defun gdev-git--follow-width ()
  "Collega l'intestazione di Hit alla larghezza della finestra che la mostra."
  (add-hook 'window-size-change-functions #'gdev-git--rewrap-header nil t)
  (add-hook 'window-buffer-change-functions #'gdev-git--rewrap-header nil t)
  (add-hook 'window-buffer-change-functions #'gdev-git--on-display nil t))

(add-hook 'magit-status-mode-hook #'gdev-git--follow-width)

(defun gdev-git--refresh-after-theme ()
  "Ridisegna gli stati di Hit visibili, perché le icone seguano il tema.
Gli altri si ridisegnano quando tornano visibili."
  (let ((visible (delete-dups (mapcar #'window-buffer (window-list-1 nil 'nomini t)))))
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (derived-mode-p 'magit-status-mode)
          (if (memq buffer visible)
              ;; Una cartella sparita non deve fermare il cambio di tema.
              (with-demoted-errors "Hit: %S"
                (gdev-git--keep-actions #'magit-refresh-buffer))
            (setq gdev-git--theme-stale t)))))))

(add-hook 'gdev-ui-after-theme-hook #'gdev-git--refresh-after-theme)

(defun gdev-git--style-headings ()
  "Coordina titoli, riferimenti e selezione di Hit con il tema del Workbench.
Le facce restano locali alla vista. Le righe di codice e le differenze
tra parole conservano i colori e il carattere della modalità."
  (dolist (entry '((magit-section-heading (:inherit (variable-pitch gdev-ui-view-heading)))
                   (magit-section-child-count variable-pitch gdev-ui-secondary)
                   (magit-section-highlight gdev-ui-side-current)
                   (magit-diff-file-heading gdev-ui-action)
                   (magit-diff-file-heading-highlight gdev-ui-action gdev-ui-side-current)
                   (magit-diff-hunk-heading gdev-ui-side-surface)
                   (magit-diff-hunk-heading-highlight gdev-ui-side-current)
                   (magit-section-heading-selection gdev-ui-side-selection)
                   (magit-diff-file-heading-selection gdev-ui-side-selection)
                   (magit-diff-hunk-heading-selection gdev-ui-side-selection)
                   (magit-head gdev-ui-action)
                   (magit-branch-local gdev-ui-action)
                   (magit-branch-remote gdev-ui-status-accent)
                   (magit-branch-warning gdev-ui-status-warning)
                   (magit-hash gdev-ui-secondary)
                   (magit-log-author gdev-ui-secondary)
                   (magit-log-date gdev-ui-secondary)
                   (magit-diffstat-added gdev-ui-status-success)
                   (magit-diffstat-removed gdev-ui-status-error)))
    (apply #'face-remap-add-relative entry)))

(dolist (hook '(magit-status-mode-hook magit-refs-mode-hook magit-repolist-mode-hook
                git-commit-setup-hook git-rebase-mode-hook
                forge-topic-mode-hook forge-topics-mode-hook
                forge-repository-list-mode-hook forge-post-mode-hook))
  (add-hook hook #'gdev-layout-mark-document))

(gdev-set-popup-rule '(derived-mode . (magit-diff-mode magit-log-mode magit-shortlog-mode
                                       magit-cherry-mode magit-reflog-mode
                                       magit-process-mode difftastic-mode)))

(use-package magit
  :ensure t
  :commands (magit-status magit-status-here magit-dispatch magit-file-dispatch magit-info magit-blame-addition
             magit-diff magit-log magit-commit
             magit-log-buffer-file magit-clone magit-init magit-stage-file
             magit-unstage-file magit-branch-checkout magit-commit-create magit-fetch)
  :custom
  (magit-display-buffer-function #'gdev-git--display-buffer)
  (magit-bury-buffer-function #'gdev-git--bury-buffer)
  (magit-save-repository-buffers nil)
  ;; Evidenzia le singole parole cambiate in ogni blocco modificato.
  (magit-diff-refine-hunk 'all)
  (magit-diff-refine-ignore-whitespace t)
  ;; I repository sotto queste radici compaiono in magit-list-repositories.
  (magit-repository-directories '(("~/Documents" . 1)))
  ;; Repository remoti via TRAMP: un pty tiene in vita le domande di git.
  (magit-tramp-pipe-stty-settings 'pty)
  :config
  (advice-add 'magit-refresh-buffer :around #'gdev-git--refresh-status)
  (advice-add 'magit-list-untracked-files :around #'gdev-git--list-untracked)
  (add-hook 'magit-status-sections-hook #'gdev-git--insert-header -25)
  (add-hook 'magit-mode-hook #'gdev-git--style-headings)
  (setq git-commit-summary-max-length 72
        git-commit-style-convention-checks '(non-empty-second-line overlong-summary-line)))

(keymap-global-set "C-x g" #'gdev-git-status)
(declare-function gdev-git-status "gdev-commands")
(defalias 'hit-status #'gdev-git-status)
(defalias 'hit-comandi #'magit-dispatch)
(defalias 'hit-comandi-file #'magit-file-dispatch)
(defalias 'hit-guida #'magit-info)

(defvar magit-commit-restore-window-configuration-function)
(with-eval-after-load 'magit-commit
  (setq magit-commit-restore-window-configuration-function
        (apply-partially #'gdev-git--restore-layout #'set-window-configuration)))

(use-package with-editor
  :ensure t
  :hook ((eshell-mode . with-editor-export-editor)
         ((with-editor-pre-finish with-editor-pre-cancel) . gdev-git--keep-layout-after-edit)))

(eval-when-compile (require 'with-editor))

(defun gdev-git--local-terminal-editor (open &rest args)
  "Usa Emacs come editor del terminale locale avviato da OPEN con ARGS."
  (if (and (not (file-remote-p default-directory))
           (require 'with-editor nil t)
           with-editor-emacsclient-executable)
      (with-editor (apply open args))
    (apply open args)))

(defun gdev-git--terminal-editor (open &optional program arg)
  "Configura l'editor della shell predefinita avviata da OPEN con PROGRAM e ARG."
  (if program
      (funcall open program arg)
    (gdev-git--local-terminal-editor open program arg)))

(with-eval-after-load 'eat
  (advice-add 'eat-other-window :around #'gdev-git--terminal-editor))

(advice-add 'gdev-term--make-profile-session :around #'gdev-git--local-terminal-editor)

(use-package forge
  :ensure t
  :after magit
  :commands forge-dispatch
  :custom (forge-database-file (gdev-state-file "forge-database.sqlite")))

(defvar transient--prefix)
(defvar transient-force-single-column)
(defvar-local gdev-git--forge-truncation nil)

(defun gdev-git--layout-forge-menu (insert-menu setup)
  "Adatta ogni ridisegno di una tavolozza Forge alla finestra di origine."
  (let* ((compact (and (< (frame-width) 132)
                       (string-prefix-p "forge-" (symbol-name (oref transient--prefix command)))))
         (transient-force-single-column (or transient-force-single-column compact)))
    (cond (compact
           (unless gdev-git--forge-truncation
             (setq gdev-git--forge-truncation (cons (local-variable-p 'truncate-lines) truncate-lines)))
           (setq-local truncate-lines nil))
          (gdev-git--forge-truncation
           (if (car gdev-git--forge-truncation)
               (setq-local truncate-lines (cdr gdev-git--forge-truncation))
             (kill-local-variable 'truncate-lines))
           (setq gdev-git--forge-truncation nil)))
    (funcall insert-menu setup)))

(with-eval-after-load 'forge-commands
  ;; Il buffer di Transient può essere riutilizzato durante i passaggi di menu.
  (advice-add 'transient--insert-menu :around #'gdev-git--layout-forge-menu))

(with-eval-after-load 'forge-post
  (advice-add 'forge--maybe-restore-winconf :around #'gdev-git--restore-layout))

(use-package magit-todos
  :ensure t
  :commands magit-todos-list
  :custom (magit-todos-exclude-globs '(".git/" "build*/" "node_modules/" "*.min.js")))

;; Differenze sull'albero sintattico: codice spostato o riformattato non è
;; rumore.
(use-package difftastic
  :if (gdev-find-executable "difft")
  :ensure t
  :commands (difftastic-magit-diff difftastic-magit-show difftastic-dired-diff)
  :config
  (with-eval-after-load 'magit-diff
    (transient-append-suffix 'magit-diff '(-1 -1)
      [("D" "Differenze strutturali (difftastic)" difftastic-magit-diff)
       ("S" "Mostra con difftastic" difftastic-magit-show)])))

;;; config.el ends here
