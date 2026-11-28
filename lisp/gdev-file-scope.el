;;; gdev-file-scope.el --- Identità e confini dei percorsi -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; I controlli locali usano nomi canonici e identità inode/dispositivo.
;; In Emacs 31.1 `file-equal-p' confronta tutti i file-attributes: una
;; modifica reale della directory tra due stat rende diversa anche la
;; stessa directory.  Date, dimensioni e numero di collegamenti non
;; devono cambiare l'identità né l'esito delle guardie di GDev.
;; I gestori di nomi e i percorsi remoti mantengono il contratto di Emacs.

;;; Code:

(defun gdev-file-scope--handled-p (operation first second)
  "Indica se OPERATION su FIRST o SECOND richiede il gestore di Emacs."
  (or (find-file-name-handler first operation)
      (find-file-name-handler second operation)
      (file-remote-p first)
      (file-remote-p second)))

(defun gdev-file-scope--identity (file)
  "Restituisci l'identità locale di FILE, o nil se FILE non esiste."
  (let ((attributes (file-attributes (file-truename file))))
    (when attributes
      (let ((inode (file-attribute-inode-number attributes))
            (device (file-attribute-device-number attributes)))
        (when (and inode device) (cons inode device))))))

(defun gdev-file-equal-p (first second)
  "Indica se FIRST e SECOND identificano lo stesso file esistente.
Segui collegamenti simbolici e riconosci collegamenti fisici.  Per i
percorsi locali confronta solo inode e dispositivo, non dati modificabili."
  (if (gdev-file-scope--handled-p 'file-equal-p first second)
      (file-equal-p first second)
    (let ((identity (gdev-file-scope--identity first)))
      (and identity (equal identity (gdev-file-scope--identity second))))))

(defun gdev-file-in-directory-p (file directory)
  "Indica se FILE è nella DIRECTORY esistente, compresa DIRECTORY stessa.
Risolvi i collegamenti simbolici anche per un FILE futuro.  I nomi
canonici devono condividere il confine di directory e l'antenato deve
avere la stessa identità fisica di DIRECTORY."
  (if (gdev-file-scope--handled-p 'file-in-directory-p file directory)
      (file-in-directory-p file directory)
    (when (file-directory-p directory)
      (let* ((root (file-name-as-directory (file-truename directory)))
             (candidate (file-name-as-directory (file-truename file)))
             (identity (gdev-file-scope--identity root)))
        ;; Un controllo impossibile non attesta un percorso esterno:
        ;; anche le guardie negative, per esempio sui firmatari, falliscono.
        (unless identity
          (signal 'file-error (list "Identità della directory non disponibile" root)))
        (or (when (string-prefix-p root candidate (file-name-case-insensitive-p root))
              (let ((ancestor (gdev-file-scope--identity
                               (substring candidate 0 (length root)))))
                (unless ancestor
                  (signal 'file-error (list "Identità della directory non disponibile" root)))
                (equal identity ancestor)))
            ;; Su APFS due grafie Unicode possono indicare lo stesso file
            ;; pur restando diverse dopo file-truename. I confini fisici
            ;; degli antenati riconoscono anche questi alias, senza overfold.
            (let ((ancestor (directory-file-name candidate)) found parent)
              (while (and ancestor (not found))
                (setq found (equal identity (gdev-file-scope--identity ancestor))
                      parent (file-name-directory ancestor)
                      ancestor (and parent
                                    (not (equal ancestor (directory-file-name parent)))
                                    (directory-file-name parent))))
              found))))))

(provide 'gdev-file-scope)
;;; gdev-file-scope.el ends here
