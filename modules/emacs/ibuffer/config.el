;;; config.el --- :emacs ibuffer: il gestore delle aree di testo -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; C-x C-b (C-c b i) elenca le aree di testo raggruppate per
;; progetto: marcane molte e agisci su tutte insieme (salva, chiudi, cerca,
;; sostituisci). Per i progetti omonimi, il titolo include la parte
;; del percorso che li distingue.
;; C-o mostra tutte le operazioni.

;;; Code:

(require 'gdev-lib)
(require 'gdev-ui)                      ; misura in pixel con il carattere della vista
(eval-when-compile (require 'ibuf-macs))

(defvar ibuffer-filter-groups)
(defvar ibuffer-inline-columns)
(defvar ibuffer-formats)
(defvar ibuffer-header-line-format)
(defvar ibuffer-sorting-mode)
(defvar ibuffer-filtering-qualifiers)
(defvar ibuffer-name-map)
(defvar ibuffer-mode-name-map)
(defvar ibuffer-name-header-map)
(defvar ibuffer-mode-header-map)
(defvar ibuffer-filename/process-header-map)
(declare-function ibuffer-buffer-name-face "ibuffer" (buffer mark))
(declare-function ibuffer-make-column-filename "ibuffer" (buffer mark))
(declare-function ibuffer-format-qualifier "ibuf-ext" (qualifier))
(declare-function ibuffer-unary-operand "ibuf-ext" (filter))
(declare-function project-root "project" (project))

(keymap-global-set "C-x C-b" #'ibuffer)

(defun gdev-ibuffer--project-path (root)
  "Normalizza ROOT senza chiedere il percorso reale a un server remoto."
  (file-name-as-directory (if (file-remote-p root) (expand-file-name root)
                            (file-truename root))))

(defun gdev-ibuffer--project-label (root roots)
  "Distingui ROOT dalle altre ROOTS con la parte finale del percorso."
  (let* ((other (remove root roots))
         (parts (reverse (split-string (directory-file-name root) "/" t))))
    (cl-loop with label = (or (pop parts) root)
             while (seq-some (lambda (candidate) (string-suffix-p (concat "/" label "/") candidate)) other)
             if parts do (setq label (concat (pop parts) "/" label))
             else return (abbreviate-file-name (directory-file-name root))
             finally return label)))

(defun gdev-ibuffer--in-project-p (roots)
  "Verifica se il documento o lo strumento corrente appartiene a ROOTS."
  (let ((path (expand-file-name (or buffer-file-truename default-directory))))
    (seq-some (lambda (root)
                (or (and path (string-prefix-p root (file-name-as-directory path)))
                    (and buffer-file-name (string-prefix-p root buffer-file-name))))
              roots)))

(defun gdev-ibuffer-group-by-project ()
  "Raggruppa per percorso di progetto l'elenco di Ibuffer."
  (interactive)
  (require 'ibuf-ext)
  (let* ((paths (cl-loop for buffer in (buffer-list)
                         for project = (with-current-buffer buffer
                                         (and (or buffer-file-name (derived-mode-p 'dired-mode))
                                              (project-current nil)))
                         when project collect (file-name-as-directory (project-root project))))
         (projects (seq-group-by #'gdev-ibuffer--project-path (delete-dups paths)))
         (roots (mapcar #'car projects)))
    ;; Ibuffer assegna un documento al primo gruppo che lo comprende.
    (setq projects (sort projects (lambda (left right)
                                    (let ((a (car left)) (b (car right)))
                                      (cond ((string-prefix-p a b) nil)
                                            ((string-prefix-p b a) t)
                                            (t (string< a b)))))))
    (setq ibuffer-filter-groups
          (append (mapcar (lambda (project)
                            (cons (gdev-ibuffer--project-label (car project) roots)
                                  `((predicate . (gdev-ibuffer--in-project-p ',project)))))
                          projects)
                  '(("Fuori progetto")))))
  (ibuffer-update nil t))
(declare-function ibuffer-update "ibuffer")
(declare-function ibuffer-redisplay "ibuffer")
(declare-function ibuffer-expand-format-entry "ibuffer")
(defvar-local gdev-ibuffer--pixel-width nil)

(defun gdev-ibuffer--view-width ()
  "Restituisci la larghezza più stretta tra le finestre grafiche della vista."
  (when-let* ((widths (cl-loop for window in (get-buffer-window-list nil nil 'visible)
                              when (display-graphic-p (window-frame window))
                              collect (window-body-width window t))))
    (apply #'min widths)))

(defun gdev-ibuffer--fit-group-header (args)
  "Adatta il titolo nei parametri ARGS, tenendo l'identità del gruppo."
  (pcase (cadr (assoc (car args) ibuffer-filter-groups))
    (`(predicate gdev-ibuffer--in-project-p ',roots)
     (setf (nth 2 args) (car roots))
     (when-let* ((width (gdev-ibuffer--view-width)))
       (let* ((face (or (bound-and-true-p ibuffer-filter-group-name-face) 'bold))
              (suffix (if (equal (car args) (cadr args)) "" " ..."))
              (padding (gdev-ui-string-pixel-width (propertize (concat "[  ]" suffix) 'face face)))
              (label (gdev-ui-fit-text (propertize (car args) 'face face) (- width padding)
                                      #'gdev-ui-string-pixel-width)))
         (setf (nth 1 args) (concat (substring-no-properties label) suffix))))))
  args)

(defun gdev-ibuffer--resize (_window)
  "Adatta i titoli alla nuova larghezza conservando righe e contrassegni."
  (let ((width (gdev-ibuffer--view-width)))
    (unless (equal width gdev-ibuffer--pixel-width)
      (setq gdev-ibuffer--pixel-width width)
      (ibuffer-redisplay t))))

(defun gdev-ibuffer--display-name (args)
  "Usa un nome italiano di Ibuffer salvo quello esplicito in ARGS."
  (if (cadr args) args
    (cons (car args) (cons "*Documenti e strumenti*" (cddr args)))))

(defun gdev-ibuffer--count (number none one many)
  "Mostra NUMBER con la forma NONE, ONE o MANY."
  (pcase number (0 none) (1 one) (_ (format many number))))

(defun gdev-ibuffer--process-summary (strings)
  "Conta i processi nelle righe STRINGS anche nelle colonne allineate."
  (gdev-ibuffer--count
   (cl-count-if (lambda (s) (text-property-not-all 0 (length s) 'ibuffer-process nil s)) strings)
   "nessun processo" "1 processo" "%d processi"))

(defun gdev-ibuffer--process (buffer)
  "Descrivi il processo di BUFFER conservando il suo nome."
  (if-let* ((process (get-buffer-process buffer)))
      (propertize (format "(%s · %s)" (process-name process)
                          (pcase (process-status process)
                            ('run "in esecuzione") ('stop "sospeso") ('exit "terminato")
                            ('signal "interrotto") ('failed "non riuscito") ('open "aperto")
                            ('closed "chiuso") ('connect "connessione") ('listen "in ascolto")
                            (_ "attivo")))
                  'font-lock-face 'italic 'ibuffer-process process)
    ""))

(defun gdev-ibuffer--column (entry)
  "Localizza ENTRY mantenendo ordine, larghezza e colonne personali."
  (let ((column (alist-get (if (consp entry) (car entry) entry)
                           '((name . gdev-name) (mode . gdev-mode) (process . gdev-process)
                             (filename-and-process . gdev-path) (recency . gdev-recency)))))
    (cond ((null column) entry)
          ((consp entry) (cons column (cdr entry)))
          (t column))))

(defun gdev-ibuffer--order ()
  "Restituisci il criterio di ordinamento della vista."
  (pcase ibuffer-sorting-mode
    ('alphabetic "nome") ('size "dimensione") ('filename/process "percorso o processo")
    ((or 'mode-name 'major-mode) "modalità") ((or 'recency 'nil) "ultimo accesso")
    (_ (symbol-name ibuffer-sorting-mode))))

(defun gdev-ibuffer--filter (filter)
  "Mostra in italiano il tipo di FILTER senza cambiare l'espressione dell'utente."
  (pcase (car filter)
    ('not (concat " [Escludi" (gdev-ibuffer--filter (ibuffer-unary-operand filter)) "]"))
    ((or 'and 'or)
     (concat (if (eq (car filter) 'and) " [Tutti" " [Almeno uno")
             (mapconcat #'gdev-ibuffer--filter (cdr filter) "") "]"))
    (kind
     (if-let* ((label (alist-get kind
                                 '((saved . "Filtro") (predicate . "Condizione") (content . "Contenuto")
                                   (visiting-file . "Con file") (modified . "Modificati")
                                   (size-lt . "Meno di") (size-gt . "Più di") (directory . "Cartella")
                                   (file-extension . "Estensione") (basename . "Nome del file")
                                   (filename . "Percorso") (starred-name . "Nome con asterischi")
                                   (process . "Processo") (name . "Nome") (derived-mode . "Modalità derivata")
                                   (used-mode . "Modalità in uso") (mode . "Modalità")))))
         (if (cdr filter) (format " [%s · %s]" label (cdr filter)) (format " [%s]" label))
       (ibuffer-format-qualifier filter)))))

(defun gdev-ibuffer--mode-label ()
  "Imposta l'etichetta della modalità anche nella barra di stato nativa."
  (setq mode-name "Documenti e strumenti"
        gdev-ibuffer--pixel-width (gdev-ibuffer--view-width))
  (setq-local ibuffer-formats
              (mapcar (lambda (columns) (mapcar #'gdev-ibuffer--column columns)) ibuffer-formats))
  (let ((order '(" · Ordine per " (:eval (gdev-ibuffer--order))
                 (ibuffer-sorting-reversep " (inverso)") (ibuffer-auto-mode " · Automatico")))
        (filters '(:eval (mapconcat #'gdev-ibuffer--filter ibuffer-filtering-qualifiers ""))))
    (setq-local mode-line-process (append order `((header-line-format "" ,filters)))
                ibuffer-header-line-format `("" ,mode-name ,@order ,filters)))
  (add-hook 'window-size-change-functions #'gdev-ibuffer--resize nil t))

(declare-function casual-ibuffer-tmenu "casual-ibuffer")

(use-package ibuffer
  :ensure nil
  :hook ((ibuffer . gdev-ibuffer-group-by-project)
         (ibuffer-mode . gdev-ibuffer--mode-label))
  :custom
  (ibuffer-show-empty-filter-groups nil)
  (ibuffer-expert t)                    ; chiude senza conferma i buffer non modificati
  :config
  (advice-add 'ibuffer :filter-args #'gdev-ibuffer--display-name)
  (advice-add 'ibuffer-insert-filter-group :filter-args #'gdev-ibuffer--fit-group-header)
  (keymap-set ibuffer-mode-map "C-o" #'casual-ibuffer-tmenu)
  ;; Le colonne cambiano solo la presentazione. Ibuffer continua ad agire
  ;; sul documento originale, anche se due titoli tradotti coincidono.
  (define-ibuffer-column gdev-name
    (:name "Nome" :header-mouse-map ibuffer-name-header-map
     :props ('mouse-face 'highlight 'keymap ibuffer-name-map 'ibuffer-name-column t
             'help-echo "Clic per contrassegnare, clic centrale per aprire, clic destro per le azioni")
     :summarizer (lambda (strings)
                   (gdev-ibuffer--count (length strings) "Nessuna voce" "1 voce" "%d voci")))
    (propertize (string-replace "\n" "^J" (gdev-ui-buffer-name buffer))
                'font-lock-face (ibuffer-buffer-name-face buffer mark)))
  (define-ibuffer-column gdev-mode
    (:name "Modalità" :header-mouse-map ibuffer-mode-header-map
     :props ('mouse-face 'highlight 'keymap ibuffer-mode-name-map
             'help-echo "Clic centrale per filtrare per modalità"))
    (cond ((eq major-mode 'lisp-interaction-mode) "Emacs Lisp")
          ((eq major-mode 'text-mode) "Testo")
          ((member (buffer-name) '("*Messages*" "*Warnings*" "*Native-compile-Log*"
                                   "*Async-native-compile-log*" "*Compile-Log*")) "Registro")
          ((gdev-ui-tool-title) "Strumento")
          (t (gdev-ui-mode-label buffer))))
  (define-ibuffer-column gdev-recency
    (:name "Ultimo accesso" :header-mouse-map (bound-and-true-p ibuffer-recency-header-map))
    (if buffer-display-time (format-time-string "%d/%m/%Y %H:%M" buffer-display-time) "Mai"))
  (define-ibuffer-column gdev-process (:name "Processo" :summarizer gdev-ibuffer--process-summary)
    (gdev-ibuffer--process buffer))
  (define-ibuffer-column gdev-path
    (:name "Percorso o processo" :header-mouse-map ibuffer-filename/process-header-map
     :summarizer
     (lambda (strings)
       (let ((files (cl-count-if
                     (lambda (s) (text-property-not-all 0 (length s) 'gdev-ibuffer-path nil s))
                     strings)))
         (concat (gdev-ibuffer--count files "Nessun file" "1 file" "%d file") ", "
                 (gdev-ibuffer--process-summary strings)))))
    (string-join (remove "" (list (gdev-ibuffer--process buffer)
                                  (propertize (ibuffer-make-column-filename buffer mark)
                                              'gdev-ibuffer-path t))) " "))
  (put 'ibuffer-make-column-filename 'ibuffer-column-summarizer
       (lambda (strings)
         (gdev-ibuffer--count (cl-count-if-not #'string-blank-p strings)
                              "Nessun file" "1 file" "%d file")))
  (dolist (column '((name . "Nome") (size . "Dim.") (mode . "Modalità")
                    (recency . "Ultimo accesso") (process . "Processo")
                    (filename . "Percorso") (filename-and-process . "Percorso o processo")))
    (let ((function (intern (format "ibuffer-make-column-%s" (car column)))))
      (when (or (fboundp function) (assq function ibuffer-inline-columns))
        (put function 'ibuffer-column-name (cdr column))))))

(use-package casual
  :ensure t
  :defer t)

;;; config.el ends here
