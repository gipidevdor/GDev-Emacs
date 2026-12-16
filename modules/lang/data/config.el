;;; config.el --- :lang data: YAML, TOML, JSON, file di configurazione -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; I formati che accompagnano il codice e i servizi in rete, tutti
;; con modalità integrate in Emacs: YAML, TOML, JSON, .ini/.conf, .env,
;; Makefile.
;;
;;   C-c c f    formatta: JSON con rientro leggibile (deno fmt se
;;              installato), YAML con deno fmt, TOML con taplo
;;
;; Lo YAML viene controllato con yamllint, se installato; il TOML usa il
;; server di linguaggio taplo, con completamento e
;; validazione dagli schemi.

;;; Code:

(require 'gdev-lib)
(require 'gdev-handlers)
(require 'gdev-language-modes)
(require 'gdev-flymake)

(add-to-list 'auto-mode-alist '("\\.ya?ml\\'" . yaml-ts-mode))
(add-to-list 'auto-mode-alist '("\\.toml\\'" . conf-toml-mode))
(add-to-list 'auto-mode-alist '("\\.jsonc?\\'" . js-json-mode))
(gdev-language-register-tree-sitter 'conf-toml-mode 'toml-ts-mode 'toml)
(gdev-language-register-tree-sitter 'js-json-mode 'json-ts-mode 'json)
(add-to-list 'auto-mode-alist '("\\.\\(ini\\|cfg\\|conf\\|cnf\\)\\'" . conf-mode))
(add-to-list 'auto-mode-alist '("\\.env\\(\\..*\\)?\\'" . conf-unix-mode))
(add-to-list 'auto-mode-alist '("\\.\\(mk\\|make\\)\\'" . makefile-gmake-mode))

(declare-function gdev-format-with-program "../../editor/format/config")

(defun gdev-data-format-json ()
  "Formatta il JSON con deno fmt; senza Deno usa il formattatore di Emacs."
  (if (executable-find "deno")
      (gdev-format-with-program "deno" "fmt" "--quiet" "--ext=json" "-")
    (json-pretty-print-buffer)))

(defun gdev-data-format-yaml ()
  "Formatta lo YAML con deno fmt."
  (unless (executable-find "deno") (user-error "deno non è installato (brew install deno)"))
  (gdev-format-with-program "deno" "fmt" "--quiet" "--ext=yaml" "-"))

(defun gdev-data-format-toml ()
  "Formatta il TOML con taplo."
  (unless (executable-find "taplo") (user-error "taplo non è installato (brew install taplo)"))
  (gdev-format-with-program "taplo" "format" "-"))

(gdev-set-formatter '(json-ts-mode js-json-mode) #'gdev-data-format-json)
(gdev-set-formatter 'yaml-ts-mode #'gdev-data-format-yaml)
(gdev-set-formatter '(toml-ts-mode conf-toml-mode) #'gdev-data-format-toml)
(gdev-set-eglot-server '((toml-ts-mode :language-id "toml")
                         (conf-toml-mode :language-id "toml"))
                       '("taplo" "lsp" "stdio"))
(gdev-set-docsets 'makefile-mode "gnu_make")

;; TOML non è una modalità di programmazione: il suo server di linguaggio
;; si avvia qui.
(declare-function gdev-lsp-maybe-start "../../tools/lsp/config")
(defun gdev-data-maybe-start-lsp ()
  "Avvia taplo in quest'area di testo se tools/lsp è attivo e taplo è installato."
  (when (fboundp 'gdev-lsp-maybe-start)
    (gdev-lsp-maybe-start)))
(gdev-module-add-hook 'toml-ts-mode-hook #'gdev-data-maybe-start-lsp)
(gdev-module-add-hook 'conf-toml-mode-hook #'gdev-data-maybe-start-lsp)

(defun gdev-data--yaml-fallback ()
  "Conserva i commenti e la colorazione delle chiavi YAML senza parser."
  (unless (or (bound-and-true-p treesit-primary-parser) font-lock-defaults)
    (setq-local indent-tabs-mode nil
                font-lock-defaults
                '((("^ *\\(?:- +\\)?\\([^# \t\n:][^#\n:]*\\):\\(?:[ \t]\\|$\\)"
                    1 font-lock-variable-name-face))))
    (unless comment-start
      (setq-local comment-start "# " comment-end "" comment-start-skip "#+ *"))))

(gdev-module-add-hook 'yaml-ts-mode-hook #'gdev-data--yaml-fallback -90)

;;;; yamllint tramite Flymake

(defvar-local gdev-data--yamllint-process nil
  "Il controllo yamllint in corso, se c'è.")

(defun gdev-data--yamllint-diagnostics (source)
  "Leggi l'uscita parsable di yamllint per SOURCE."
  (goto-char (point-min))
  (let (diagnostics)
    (while (not (eobp))
      (unless (looking-at "^[^:]*:\\([0-9]+\\):\\([0-9]+\\): \\[\\(error\\|warning\\)\\] \\(.*\\)$")
        (error "Risposta illeggibile: %s" (buffer-substring-no-properties (line-beginning-position) (line-end-position))))
      (let* ((line (string-to-number (match-string 1)))
             (column (string-to-number (match-string 2)))
             (type (if (equal (match-string 3) "error") :error :warning))
             (message (match-string 4))
             (region (flymake-diag-region source line column)))
        (unless region (error "Posizione yamllint non valida: %s:%s" line column))
        (push (flymake-make-diagnostic source (car region) (cdr region) type message) diagnostics))
      (forward-line 1))
    (nreverse diagnostics)))

(defun gdev-data-flymake-yamllint (report-fn &rest _)
  "Fonte Flymake: esegue yamllint sull'area di testo e chiama REPORT-FN.
Vale la configurazione .yamllint del progetto."
  (gdev-flymake-start 'gdev-data--yamllint-process '("yamllint" "--format" "parsable" "-")
                      report-fn #'gdev-data--yamllint-diagnostics '(0 1)))

(defun gdev-data-enable-yamllint ()
  "Controlla quest'area di testo YAML con yamllint, se installato."
  (when (and (not (file-remote-p default-directory)) (executable-find "yamllint"))
    (add-hook 'flymake-diagnostic-functions #'gdev-data-flymake-yamllint nil t)
    (flymake-mode 1)))

(gdev-module-add-hook 'yaml-ts-mode-hook #'gdev-data-enable-yamllint)

(gdev-doctor-executable "yamllint" "brew install yamllint" 'note)
(gdev-doctor-executable "taplo" "brew install taplo" 'note)

;;; config.el ends here
