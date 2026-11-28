;;; gdev-flymake.el --- Processi dei controlli Flymake locali -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; I moduli definiscono comando, codici di uscita e lettura delle segnalazioni.
;; Qui si conservano identità del controllo, errori dello strumento e risorse.

;;; Code:

(require 'cl-lib)
(require 'flymake)
(require 'subr-x)

(defun gdev-flymake-start (variable command report-fn parser exits)
  "Controlla il buffer con COMMAND e conserva il processo locale in VARIABLE.
Chiama PARSER nel buffer di uscita con il buffer sorgente come argomento.
PARSER restituisce le segnalazioni o segnala un formato illeggibile.
EXITS elenca i codici validi; un codice non nullo richiede segnalazioni.
Gli altri esiti chiamano REPORT-FN con :panic e il messaggio dello strumento."
  (let ((source (current-buffer))
        (previous (symbol-value variable))
        (output (generate-new-buffer (format " *%s*" (car command))))
        process finished)
    ;; Il risultato annullato non deve più appartenere al buffer.
    (set variable nil)
    (when (process-live-p previous) (delete-process previous))
    (cl-labels
        ((cleanup ()
           (when (buffer-live-p source)
             (with-current-buffer source
               (when (eq (symbol-value variable) process) (set variable nil))
               (remove-hook 'kill-buffer-hook #'stop t)))
           (when (buffer-live-p output) (kill-buffer output)))
         (stop ()
           (when (buffer-live-p source)
             (with-current-buffer source
               (when (eq (symbol-value variable) process) (set variable nil))))
           (when (process-live-p process) (delete-process process))
           (cleanup))
         (finish (child _event)
           (when (and (not finished) (memq (process-status child) '(exit signal failed)))
             (setq finished t)
             (unwind-protect
                 (when (and (buffer-live-p source)
                            (eq child (buffer-local-value variable source)))
                   (let ((failure
                          (unless (and (eq (process-status child) 'exit)
                                       (memq (process-exit-status child) exits))
                            (format "%s: %s %s. %s" (car command) (process-status child)
                                    (process-exit-status child)
                                    (with-current-buffer output (string-trim (buffer-string))))))
                         diagnostics)
                     (unless failure
                       (condition-case err
                           (progn
                             (setq diagnostics (with-current-buffer output (funcall parser source)))
                             (when (and (not (zerop (process-exit-status child))) (not diagnostics))
                               (error "Uscita senza segnalazioni: %s"
                                      (with-current-buffer output (string-trim (buffer-string))))))
                         (error (setq failure (format "%s: %s" (car command) (error-message-string err))))))
                     (with-current-buffer source
                       (if failure (funcall report-fn :panic :explanation failure)
                         (funcall report-fn diagnostics)))))
               (cleanup)))))
      (condition-case err
          (progn
            (setq process (make-process :name (car command) :noquery t :connection-type 'pipe
                                        :buffer output :command command :sentinel #'ignore))
            (set variable process)
            (add-hook 'kill-buffer-hook #'stop nil t)
            (set-process-sentinel process #'finish)
            (save-restriction
              (widen)
              (process-send-region process (point-min) (point-max))
              (process-send-eof process))
            ;; Un processo molto breve può essere già uscito prima del sentinel.
            (finish process ""))
        (error
         (unless finished
           (setq finished t)
           (stop)
           (funcall report-fn :panic :explanation
                    (format "%s: %s" (car command) (error-message-string err)))))))))

(provide 'gdev-flymake)
;;; gdev-flymake.el ends here
