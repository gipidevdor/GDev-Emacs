;;; gdev-key-guide.el --- Scorciatoie della distribuzione e del profilo -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; La guida distribuita raccoglie le assegnazioni di GDev. Le preferenze
;; personali si leggono solo quando la persona consulta la guida dal vivo.

;;; Code:

(require 'cl-lib)
(require 'subr-x)
(require 'gdev-lib)
(require 'xml)

(defvar gdev-preferences-keybindings)
(defvar gdev-language--common-commands)
(declare-function gdev-agent-interface--read "gdev-agent-interface" (file visit &optional needle))
(declare-function gdev-audit--mode-routes "gdev-audit" (declarations))

(defun gdev-key-guide--declaration (map key definition visit)
  "Passa a VISIT il comando letterale di MAP per KEY, se presente."
  (when (and (symbolp map) (stringp key))
    (pcase definition
      (`(,(or 'quote 'function) ,(and command (pred symbolp)))
       (funcall visit map key command nil))
      (`(quote (menu-item ,_ ,(and command (pred symbolp)) . ,properties))
       (funcall visit map key command (plist-member properties :filter))))))

(defun gdev-key-guide--visit-assignments (form visit)
  "Passa a VISIT le assegnazioni letterali di tasti presenti in FORM."
  (when (consp form)
    (pcase form
      (`(keymap-global-set ,key ,definition)
       (gdev-key-guide--declaration 'global-map key definition visit))
      (`(keymap-set ,map ,key ,definition)
       (gdev-key-guide--declaration map key definition visit))
      (`(defvar-keymap ,map . ,pairs)
       ;; Anche le opzioni come :parent e :repeat occupano una coppia.
       (while pairs
         (gdev-key-guide--declaration map (pop pairs) (pop pairs) visit)))
      (`(quote . ,_) nil)
      (_
       (while (consp form)
         (gdev-key-guide--visit-assignments (pop form) visit))))))

(defun gdev-key-guide--binding-row (map key command conditional documented-globals)
  "Descrive KEY in MAP tenendo conto delle mappe caricate e dei relativi filtri."
  (let* ((name (symbol-name map))
         (global (eq map 'global-map))
         (loaded (and (boundp map) (keymapp (symbol-value map))))
         (events (kbd key)))
    (when (and (not (and global (member key documented-globals)))
               (not (seq-some #'mouse-event-p events))
               (not (seq-intersection events [menu-bar tool-bar tab-bar tab-line header-line
                                                       mode-line remap follow-link]))
               (or (and loaded (or conditional (eq (keymap-lookup (symbol-value map) key) command)))
                   ;; Una mappa che sarà creata da una libreria differita è documentabile
                   ;; anche senza attivare i relativi modi, processi o interfacce.
                   (and (not loaded) (string-suffix-p "-map" name))))
      (list (concat (cond (global "Globale")
                          ((string-suffix-p "-mode-map" name) (string-remove-suffix "-map" name))
                          (t name))
                    (cond (conditional " (condizionale)") ((not loaded) " (dichiarata)") (t "")))
            (key-description events) (symbol-name command)))))

(defun gdev-key-guide--rows (&optional documented-globals)
  "Raccoglie le assegnazioni GDev omettendo i tasti globali già documentati."
  (require 'gdev-agent-interface)
  (require 'gdev-audit)
  (let (rows modes)
    (dolist (directory '("lisp" "modules"))
      (dolist (file (directory-files-recursively (gdev-config-file directory) "\\.el\\'"))
        (gdev-agent-interface--read
         file
         (lambda (form _line)
           (when (eq (car-safe form) 'define-derived-mode)
             (push `((kind . "define-derived-mode") (name . ,(symbol-name (cadr form)))) modes))
           (gdev-key-guide--visit-assignments
            form
            (lambda (map key command conditional)
              (when-let* ((row (gdev-key-guide--binding-row map key command conditional documented-globals)))
                (push row rows))))))))
    (dolist (route (gdev-audit--mode-routes modes))
      (push (list (alist-get 'scope route) (alist-get 'key route) (alist-get 'command route)) rows))
    (sort (delete-dups rows) :key (lambda (row) (string-join row "\0")) :lessp #'string<)))

(defun gdev-key-guide--code (value)
  "Rendi VALUE come codice su una riga di una tabella Markdown."
  (let ((text (replace-regexp-in-string "[\r\n]+" " " value)))
    (if (string-match-p "[`|\\\\]" text)
        (let ((escaped (xml-escape-string text)))
          (dolist (entry '(("|" . "&#124;") ("`" . "&#96;") ("\\" . "&#92;")))
            (setq escaped (string-replace (car entry) (cdr entry) escaped)))
          (concat "<code>" escaped "</code>"))
      (concat "`" text "`"))))

(defun gdev-key-guide-insert-bindings (&optional documented-globals)
  "Inserisce le scorciatoie globali e delle modalità nel riferimento distribuito.
DOCUMENTED-GLOBALS elenca i tasti globali già mostrati nella guida."
  (require 'gdev-language-modes)
  (insert "\n### Comandi disponibili secondo il documento\n\n"
          "Per le operazioni disponibili GDev assegna i tasti liberi del prefisso "
          "`C-c l`. Le scorciatoie personali e quelle della modalità hanno la precedenza.\n\n"
          "| Scorciatoia | Azione | Comando Emacs |\n| --- | --- | --- |\n")
  (pcase-dolist (`(,key ,label ,command ,_) gdev-language--common-commands)
    (insert (format "| %s | %s | %s |\n" (gdev-key-guide--code (concat "C-c l " key))
                    label (gdev-key-guide--code (symbol-name command)))))
  (insert "\n## Altre scorciatoie globali e delle modalità\n\n"
          "Le combinazioni locali valgono nella mappa indicata. Una voce dichiarata appartiene"
          " a una mappa caricata su richiesta. Una voce condizionale dipende dal contesto.\n\n"
          "| Contesto | Scorciatoia | Comando Emacs |\n| --- | --- | --- |\n")
  (pcase-dolist (`(,scope ,key ,command) (gdev-key-guide--rows documented-globals))
    (insert (format "| %s | %s | %s |\n" scope (gdev-key-guide--code key)
                    (gdev-key-guide--code command)))))

(defun gdev-key-guide--command (command)
  "Descrive COMMAND, anche quando il tasto è libero o associato a un prefisso."
  (cond ((null command) "Nessun comando")
        ((keymapp command) "Prefisso")
        ((symbolp command) (gdev-key-guide--code (symbol-name command)))
        ((commandp command) "Comando personalizzato")
        (t "Non disponibile")))

(defun gdev-key-guide-insert-personal-bindings (&optional source-buffer)
  "Inserisce le scorciatoie personali e i comandi effettivi in SOURCE-BUFFER."
  (let* ((source (or source-buffer (current-buffer)))
         (bindings (with-current-buffer source (bound-and-true-p gdev-preferences-keybindings))))
    (insert "\n## Scorciatoie personali\n\n")
    (if (not bindings)
        (insert "Nessuna scorciatoia assegnata nelle Preferenze.\n")
      (insert "| Scorciatoia | Comando assegnato | Comando nel buffer di origine |\n| --- | --- | --- |\n")
      (pcase-dolist (`(,key . ,command) (sort (copy-sequence bindings) :lessp #'string< :key #'car))
        (let ((effective (with-current-buffer source
                           (when (key-valid-p key) (key-binding (kbd key))))))
          (insert (format "| %s | %s | %s |\n" (gdev-key-guide--code key)
                          (gdev-key-guide--command command)
                          (gdev-key-guide--command effective))))))))

(provide 'gdev-key-guide)
;;; gdev-key-guide.el ends here
