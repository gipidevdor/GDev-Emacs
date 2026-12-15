;;; gdev-command-guide.el --- Catalogo italiano di comandi e scorciatoie -*- lexical-binding: t; -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Commentary:
;; La guida legge le stesse etichette e gli stessi sinonimi accettati da Voce.
;;; Code:

(require 'gdev-voice)

(defconst gdev-command-guide--grammar-examples
  '(("Vai a una riga per numero" . "vai alla riga ventitré")
    ("Seleziona un bersaglio" . "seleziona le ultime due parole")
    ("Cancella o elimina" . "elimina la selezione")
    ("Taglia o copia" . "copia questo paragrafo")
    ("Maiuscolo, minuscolo o iniziale maiuscola" . "maiuscolo la selezione")
    ("Sostituisci un testo, anche ovunque" . "sostituisci gatto con cane ovunque")
    ("Cerca nel documento" . "cerca \"titolo breve\"")
    ("Apri un file" . "apri file \"note di lavoro.org\"")
    ("Apri una cartella" . "apri cartella bozze")
    ("Annulla l’intera sequenza" . "lascia perdere")
    ("Concatena azioni con «e poi» o «quindi»" . "vai alla riga due e poi copia questa riga"))
  "Esempi dei costrutti con argomenti della grammatica italiana.")

(defun gdev-command-guide--cell (text)
  "Proteggi TEXT in una cella Markdown, anche per le etichette personali."
  (replace-regexp-in-string
   "[][|\\\\`*_<>~&]" (lambda (match) (format "&#%d;" (aref match 0)))
   (replace-regexp-in-string "[\n\r\t]+" " " text) t t))

(defun gdev-command-guide--voice-rows (catalog)
  "Ricava da CATALOG le frasi e le forme brevi univoche."
  (let ((candidates (make-hash-table :test #'equal))
        (seen (make-hash-table :test #'equal))
        rows)
    ;; Indicizza entrambe le forme per sottoporre al risolutore solo le voci
    ;; pertinenti, anche quando un alias coincide con l'etichetta di un menu.
    (dolist (entry catalog)
      (let ((phrase (gdev-voice-italian-key (car entry)))
            (short (gdev-voice-italian-key (car (split-string (car entry) " · ")))))
        (push entry (gethash phrase candidates))
        (unless (equal phrase short) (push entry (gethash short candidates)))))
    (pcase-dolist (`(,label . ,command) catalog)
      (let* ((phrase (gdev-voice-italian-key label))
             (short (gdev-voice-italian-key (car (split-string label " · "))))
             (intent (list (list :kind 'command :command command)))
             (brief (and (not (equal phrase short)) (not (string-empty-p short))
                         (equal (gdev-voice-italian-parse short (gethash short candidates)) intent)
                         short))
             (full (and (not (string-empty-p phrase))
                        (equal (gdev-voice-italian-parse phrase (gethash phrase candidates)) intent)
                        phrase))
             (name (or full brief)))
        (when (and name (not (gethash name seen)))
          (puthash name t seen)
          (push (list name (or (and full brief) "—") command) rows))))
    (sort rows (lambda (a b) (string< (car a) (car b))))))

(defun gdev-command-guide-insert-voice (&optional source-buffer)
  "Inserisci in Markdown le frasi italiane riconosciute in SOURCE-BUFFER.
Se omesso, usa il buffer corrente. La disponibilità dipende dai moduli,
dal documento e dai sinonimi del profilo."
  (let ((rows (with-current-buffer (or source-buffer (current-buffer))
                (gdev-command-guide--voice-rows (gdev-voice-catalog)))))
    (insert "\n## Comandi vocali e testuali in italiano\n\n"
            "Scrivi la frase con `M-x gdev-voice-execute` oppure pronunciala "
            "con `M-x gdev-voice-start-command`. "
            "Il documento e i moduli attivi determinano le azioni disponibili. "
            "La forma breve è utilizzabile quando identifica un solo comando.\n\n"
            "### Frasi con argomenti e sequenze\n\n"
            "Puoi agire sulla selezione, sull’intero documento o su parole, righe, "
            "frasi e paragrafi. Le virgolette indicano il testo letterale. "
            "Per altri esempi consulta [Comandi e dettatura](voce.md#comandi-e-dettatura).\n\n"
            "| Azione | Esempio |\n| --- | --- |\n")
    (pcase-dolist (`(,action . ,example) gdev-command-guide--grammar-examples)
      (insert "| " action " | " example " |\n"))
    (insert "\n### Frasi del catalogo\n")
    (if rows
        (progn
          (insert "\n| Frase | Forma breve | Comando Emacs |\n| --- | --- | --- |\n")
          (pcase-dolist (`(,phrase ,short ,command) rows)
            (insert "| " (gdev-command-guide--cell phrase)
                    " | " (gdev-command-guide--cell short)
                    " | " (if (symbolp command)
                              (gdev-command-guide--cell (symbol-name command))
                            "Comando senza nome")
                    " |\n")))
      (insert "\nNessuna azione del catalogo disponibile in questo contesto.\n"))))

(provide 'gdev-command-guide)
;;; gdev-command-guide.el ends here
