;;; gdev-language-modes.el --- Scelta della modalità dei documenti -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Sceglie Tree-sitter durante l'apertura quando esiste un modo classico
;; utilizzabile per lo stesso linguaggio.

;;; Code:

(require 'gdev-lib)
(require 'gdev-handlers)

(defconst gdev-language--common-commands
  '(("b" "Compila" gdev-build :build-root)
    ("t" "Esegui i test" gdev-test-dwim :test)
    ("r" "Esegui" gdev-run-dwim :run)
    ("f" "Formatta" gdev-format-dwim :format)
    ("e" "Valuta il codice" gdev-eval-dwim :eval)
    ("z" "Apri interprete" gdev-open-repl :repl))
  "Azioni comuni risolte dalle capacità effettive del documento.")

(defun gdev-language-install-command-map ()
  "Rendi disponibili menu, Comandi e C-c l per le capacità del documento.
Conserva i prefissi personali. Una mappa locale leggera eredita le altre
scorciatoie dalla modalità, senza copiare né modificare la sua mappa."
  (let* ((map (current-local-map))
         (prefix (kbd "C-c l"))
         (active (key-binding prefix)))
    (when (and map (or (not active) (keymapp active)))
      (let ((commands (make-sparse-keymap)) (inherited (lookup-key map prefix)) available)
        (pcase-dolist (`(,key ,label ,command ,kind) gdev-language--common-commands)
          (when (and (gdev-handler kind) (commandp command)
                     (not (key-binding (vconcat prefix (kbd key)))))
            (setq available t)
            (define-key commands (kbd key) (cons label command))))
        (when available
          ;; Una mappa minore temporanea non deve restare attiva dopo
          ;; la sua disattivazione. Eredita solo il prefisso della modalità.
          (when (keymapp inherited) (set-keymap-parent commands inherited))
          (let ((local (make-sparse-keymap)))
            (set-keymap-parent local map)
            (define-key local prefix (cons "linguaggio" commands))
            (use-local-map local))
          (run-hooks 'gdev-tool-actions-change-hook))))))

(autoload 'so-long-statistics-excessive-p "so-long")
(autoload 'treesit-ready-p "treesit")

(defvaralias 'gdev-js-tree-sitter-max-bytes 'gdev-tree-sitter-auto-max-bytes)

(defcustom gdev-tree-sitter-auto-max-bytes (* 16 1024)
  "Dimensione massima per scegliere Tree-sitter se esiste un modo classico.
La scelta automatica richiede una grammatica disponibile e righe di
lunghezza normale. Le modalità scelte esplicitamente restano disponibili."
  :type 'natnum
  :group 'gdev)

(defcustom gdev-tree-sitter-auto-classic-modes
  '(c-mode c++-mode python-mode sh-mode java-mode csharp-mode)
  "Modi classici preferiti per ridurre il lavoro all'apertura.
Rimuovi un modo dall'elenco per scegliere automaticamente Tree-sitter
anche per quel linguaggio quando la grammatica è pronta e il file è piccolo."
  :type '(repeat symbol)
  :group 'gdev)

(defconst gdev-language--native-libraries
  '((java-ts-mode . java-mode) (toml-ts-mode . conf-toml-mode) (json-ts-mode . js-json-mode))
  "Librerie di Emacs 30 che assegnano estensioni al caricamento.")

(defun gdev-language--watch-native-files (_name value operation _where)
  "Ritira soltanto le regole pubblicate dalle librerie native di Emacs 30.
Riconoscile durante il caricamento per identità. Una regola personale
con la stessa espressione e lo stesso modo deve restare intatta."
  (when (and (eq operation 'set) load-file-name
             (consp value) (eq (cdr value) auto-mode-alist))
    (let* ((rule (car value)) (native (cdr-safe rule))
           (classic (alist-get native gdev-language--native-libraries)))
      (when (and classic
                 (eq (alist-get classic major-mode-remap-defaults)
                     (intern (format "gdev-language--open-%s" classic)))
                 (string-prefix-p (concat (symbol-name native) ".")
                                  (file-name-nondirectory load-file-name)))
        (eval-after-load native
          (lambda () (setq auto-mode-alist (remq rule auto-mode-alist))))))))

(defconst gdev-language--native-rules
  '(("\\.py[iw]?\\'" . python-ts-mode) ("python[0-9.]*" . python-ts-mode)
    ("\\(\\.js[mx]\\|\\.har\\)\\'" . js-ts-mode)
    ("\\.css\\'" . css-ts-mode) ("\\.cs\\'" . csharp-ts-mode))
  "Regole aggiunte durante l'attivazione esplicita di un modo di Emacs 30.")

(defun gdev-language--preserve-rules (current before)
  "Conserva le regole preesistenti di BEFORE e quelle personali di CURRENT."
  (cond ((eq current before) current)
        ((and (eq (cdr current) before) (member (car current) gdev-language--native-rules)) before)
        (t (cl-remove-if (lambda (item) (and (member item gdev-language--native-rules)
                                             (not (memq item before))))
                         current))))

(defun gdev-language--keep-file-rules (function &rest arguments)
  "Impedisci che FUNCTION imponga il modo nativo ai documenti successivi."
  (let ((files auto-mode-alist) (interpreters interpreter-mode-alist))
    (unwind-protect
        (apply function arguments)
      (setq auto-mode-alist (gdev-language--preserve-rules auto-mode-alist files)
            interpreter-mode-alist (gdev-language--preserve-rules interpreter-mode-alist interpreters)))))

(defun gdev-language--restore-c-dispatcher (classic native dispatcher)
  "Ripristina DISPATCHER se c-ts-mode ha imposto NATIVE a CLASSIC."
  (dolist (entry (list (cons classic native) '(c-or-c++-mode . c-or-c++-ts-mode)))
    (when (eq (alist-get (car entry) major-mode-remap-defaults) (cdr entry))
      (setq major-mode-remap-defaults (remove entry major-mode-remap-defaults))))
  (unless (assq classic major-mode-remap-defaults)
    (push (cons classic dispatcher) major-mode-remap-defaults)))

(defun gdev-language-register-tree-sitter (classic native grammar &optional eligible)
  "Apri con NATIVE i file di CLASSIC quando GRAMMAR è pronta entro la soglia.
ELIGIBLE, se presente, decide se NATIVE è adatta al documento corrente.
Le associazioni personali in `major-mode-remap-alist' hanno precedenza."
  (when (or (not (assq classic major-mode-remap-defaults))
            (and (< emacs-major-version 31) (memq classic '(c-mode c++-mode))
                 (eq (alist-get classic major-mode-remap-defaults) native)))
    ;; La voce deve essere un simbolo: per `mode: …' nelle variabili locali
    ;; Emacs chiama `fboundp' sul valore, e una funzione anonima segnala errore.
    (let ((dispatcher (intern (format "gdev-language--open-%s" classic))))
      (defalias dispatcher
        (lambda ()
          (if (and (not (memq classic gdev-tree-sitter-auto-classic-modes))
                   (<= (1- (position-bytes (point-max)))
                       gdev-tree-sitter-auto-max-bytes)
                   (or (not eligible) (funcall eligible))
                   (not (so-long-statistics-excessive-p))
                   (treesit-ready-p grammar t))
              (funcall native)
            (funcall classic)))
        (format "Apre un file di `%s' con `%s' se la grammatica è pronta, altrimenti con `%s'."
                classic native classic))
      (unless (assq classic major-mode-remap-defaults)
        (push (cons classic dispatcher) major-mode-remap-defaults))
      (when (< emacs-major-version 31)
        (cond ((and (alist-get native gdev-language--native-libraries)
                    (not (featurep native)))
               (gdev-module--own-effect
                '(watcher auto-mode-alist gdev-language--watch-native-files)
                (memq #'gdev-language--watch-native-files (get-variable-watchers 'auto-mode-alist))
                (lambda () (add-variable-watcher 'auto-mode-alist #'gdev-language--watch-native-files))
                (lambda () (remove-variable-watcher 'auto-mode-alist #'gdev-language--watch-native-files))))
              ((memq native '(python-ts-mode js-ts-mode css-ts-mode csharp-ts-mode))
               (gdev-module-advice-add native :around #'gdev-language--keep-file-rules))
              ((memq classic '(c-mode c++-mode))
               (gdev-module-after-load 'c-ts-mode
                 (gdev-language--restore-c-dispatcher classic native dispatcher))))))))

(provide 'gdev-language-modes)
;;; gdev-language-modes.el ends here
