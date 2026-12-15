;;; gdev-command-guide-test.el --- Verifiche della guida ai comandi -*- lexical-binding: t; -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Code:

(require 'ert)
(require 'gdev-command-guide)

(ert-deftest gdev-test-command-guide-voice-grammar-examples ()
  (should (equal
           (mapcar (lambda (entry)
                     (mapcar (lambda (intent) (plist-get intent :kind))
                             (gdev-voice-italian-parse (cdr entry) nil)))
                   gdev-command-guide--grammar-examples)
           '((line) (edit) (edit) (edit) (edit) (replace)
             (search) (file) (folder) (cancel) (line edit)))))

(ert-deftest gdev-test-command-guide-voice-phrases-match-the-parser ()
  (let* ((catalog '(("Apri… · File" . find-file) ("Apri · Progetto" . project-find-file)
                    ("Salva… · File" . save-buffer) ("Salva il file" . save-buffer)
                    ("SALVA IL FILE" . save-buffer) ("Lascia perdere" . ignore)
                    ("Ciao e poi salva" . ignore)
                    ("Errore · File" . ignore) ("Errore\t·\tFile" . forward-char)
                    ("conflitto" . forward-char) ("CONFLITTO" . backward-char)))
         (rows (gdev-command-guide--voice-rows catalog)))
    (should (equal rows '(("apri · file" "—" find-file)
                          ("apri · progetto" "—" project-find-file)
                          ("errore" "—" ignore)
                          ("lascia perdere" "—" ignore)
                          ("salva il file" "—" save-buffer)
                          ("salva · file" "salva" save-buffer))))
    (pcase-dolist (`(,phrase ,short ,command) rows)
      (dolist (name (if (equal short "—") (list phrase) (list phrase short)))
        (should (equal (gdev-voice-italian-parse name catalog)
                       (list (list :kind 'command :command command))))))))

(ert-deftest gdev-test-command-guide-voice-uses-document-and-personal-aliases ()
  (require 'gdev-menu)
  (with-temp-buffer
    (let ((document (current-buffer)))
      (setq-local gdev-voice-command-aliases '(("archivia | <qui>" . "salva")))
      (with-temp-buffer
        (cl-letf (((symbol-function 'gdev-menu-command-items)
                   (lambda (include-disabled)
                     (should include-disabled)
                     (should (eq (current-buffer) document))
                     `(("Salva · File" . save-buffer)
                       ("Azione privata · Strumenti" . ,(lambda () (interactive)))))))
          (gdev-command-guide-insert-voice document))
        (let ((guide (buffer-string)))
          (should (string-search "| archivia &#124; &#60;qui&#62; | — | save-buffer |" guide))
          (should (string-search "| salva · file | salva | save-buffer |" guide))
          (should (string-search "| azione privata · strumenti | azione privata | Comando senza nome |" guide))
          (should (string-search "voce.md#comandi-e-dettatura" guide)))))))

(ert-deftest gdev-test-command-guide-help-uses-origin-for-active-bindings ()
  (require 'gdev-commands)
  (let ((guide-name "*Comandi del documento*"))
    (save-window-excursion
      (with-temp-buffer
        (let ((source (current-buffer)) seen)
          (use-local-map (make-sparse-keymap))
          (keymap-local-set "C-c 8" #'forward-char)
          (unwind-protect
              (progn
                (gdev-cheat-sheet t)
                (with-current-buffer guide-name
                  (should buffer-read-only)
                  (cl-letf (((symbol-function 'describe-bindings)
                             (lambda (_prefix buffer)
                               (setq seen buffer)
                               (with-current-buffer buffer
                                 (should (eq (key-binding (kbd "C-c 8")) 'forward-char))))))
                    (button-activate (button-at (point-min)))))
                (should (eq source seen)))
            (when-let* ((guide (get-buffer guide-name))) (kill-buffer guide))))))))

(provide 'gdev-command-guide-test)
;;; gdev-command-guide-test.el ends here
