;;; gdev-fork-linguaggi-test.el --- Regressioni dei fork per i linguaggi -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Verifica l'ordine delle sequenze YAML, il rientro e la navigazione HCL e la
;; colorazione dei nomi delle librerie di Swift.

;;; Code:

(require 'cl-lib)
(require 'ert)

(defvar swift-mode:highlight-symbols-in-standard-library)
(defvar swift-mode:highlight-symbols-in-foundation-framework)
(defvar terraform-indent-level)

(ert-deftest gdev-test-fork-hcl-recognizes-first-document ()
  "Le associazioni del modulo funzionano prima del primo caricamento di HCL."
  (let ((auto-mode-alist nil)
        (use-package-ensure-function #'ignore))
    (load (gdev-module-file :tools 'terraform ".el") nil t t)
    (pcase-dolist (`(,name ,mode) '(("infra.hcl" hcl-mode) ("app.nomad" hcl-mode)
                                   ("base.tofu" terraform-mode) ("checks.tftest.hcl" terraform-mode)
                                   ("main.tf" terraform-mode) ("env.tfvars" terraform-mode)))
      (ert-info (name)
        (should (eq (assoc-default name auto-mode-alist #'string-match) mode))
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name name temporary-file-directory))
          (delay-mode-hooks (set-auto-mode))
          (should (eq major-mode mode)))))))

(ert-deftest gdev-test-fork-yaml-loads-source-with-standard-eval-depth ()
  "Forge può caricare il sorgente YAML a freddo anche con Emacs 30.1."
  (let ((source (expand-file-name "yaml.el" (gdev-bundled-package-directory 'yaml))))
    (with-temp-buffer
      (let ((status
             (call-process
              (expand-file-name invocation-name invocation-directory) nil t nil
              "--batch" "-Q" "-l" (gdev-config-file "early-init.el")
              "--eval" "(setq max-lisp-eval-depth 1600)"
              "-l" source "--eval"
              "(unless (and (= max-lisp-eval-depth 1600)
                            (equal (gethash 'items (yaml-parse-string \"items: [1, 2]\")) [1 2]))
                 (error \"Caricamento YAML incompleto\"))")))
        (ert-info ((buffer-string)) (should (equal status 0)))))))

(ert-deftest gdev-test-fork-yaml-preserves-sequence-order-across-aliases ()
  "Le sequenze miste conservano l'ordine anche dopo la risoluzione degli alias."
  (package-activate-all)
  (require 'yaml)
  (let* ((source "base: &base [x, y, z]
refs:
  - *base
  - - one
    - two
  - fin
")
         (as-lists (yaml-parse-string source :sequence-type 'list))
         (as-arrays (yaml-parse-string source :sequence-type 'array)))
    (should (equal (gethash 'base as-lists) '("x" "y" "z")))
    (should (equal (gethash 'refs as-lists) '(("x" "y" "z") ("one" "two") "fin")))
    (should (equal (gethash 'base as-arrays) ["x" "y" "z"]))
    (should (equal (gethash 'refs as-arrays) [["x" "y" "z"] ["one" "two"] "fin"]))))

(ert-deftest gdev-test-fork-terraform-indents-relative-to-enclosing-line ()
  "Il comando di rientro usa la riga del delimitatore e conserva il testo dei blocchi letterali."
  (package-activate-all)
  (require 'terraform-mode)
  (with-temp-buffer
    (insert "resource \"type\" \"name\" {
values = [
1,
]
object = { inline = true }
text = <<EOT
{ inside literal }
EOT
}
")
    (let ((terraform-indent-level 2))
      (terraform-mode))
    (let ((inhibit-message t))
      (indent-region (point-min) (point-max)))
    (should (equal (buffer-string)
                   "resource \"type\" \"name\" {
  values = [
    1,
  ]
  object = { inline = true }
  text = <<EOT
{ inside literal }
EOT
}
"))
    (goto-char (point-min))
    (search-forward "inline")
    (let ((original-point (point)))
      (save-restriction
        (narrow-to-region (1+ (line-beginning-position)) (point-max))
        (put-text-property (- (point) (length "inline")) (line-end-position)
                           'field 'gdev-fixture)
        (should-not (hcl--block-indentation))
        (should (= (point) original-point)))))
  (with-temp-buffer
    (hcl-mode)
    (insert "  outer {\rvalue\r}")
    (goto-char (point-min))
    (search-forward "value")
    (should-not (hcl--block-indentation))
    (let ((selective-display t))
      (should (= (hcl--block-indentation) 2)))))

(ert-deftest gdev-test-fork-hcl-marks-a-complete-block-without-count ()
  "La selezione da tastiera usa la fine della definizione anche senza prefisso."
  (package-activate-all)
  (require 'terraform-mode)
  (dolist (mode '(hcl-mode terraform-mode))
    (with-temp-buffer
      (funcall mode)
      (let ((block "  nested {\n    value = true\n  }\n"))
        (insert "resource \"type\" \"name\" {\n" block "}\nother {\n}\n")
        (goto-char (point-min))
        (search-forward "value")
        (should (eq end-of-defun-function #'hcl-end-of-defun))
        (call-interactively #'mark-defun)
        (should (equal (buffer-substring-no-properties (region-beginning) (region-end))
                       block))))))

(defun gdev-test-fork-hcl--go-to-end ()
  "Premi C-M-e interrompendo un'eventuale scansione ripetuta a fine buffer."
  (should (eq (key-binding (kbd "C-M-e")) #'hcl-end-of-defun))
  ;; hcl--paren-level può essere espansa in linea dal compilatore.
  (let ((parse (symbol-function 'syntax-ppss))
        (visits 0))
    (cl-letf (((symbol-function 'syntax-ppss)
               (lambda (&rest args)
                 (when (and (eobp) (> (cl-incf visits) 12))
                   (ert-fail "Scansione HCL bloccata alla fine del buffer"))
                 (apply parse args))))
      (call-interactively (key-binding (kbd "C-M-e"))))))

(ert-deftest gdev-test-fork-hcl-end-stops-at-incomplete-block ()
  "C-M-e termina anche se mancano la graffa finale o la fine del testo letterale."
  (package-activate-all)
  (require 'terraform-mode)
  (dolist (mode '(hcl-mode terraform-mode))
    (dolist (text '("resource {\n  value = true\n" "resource {\n  text = <<EOT\nesempio\n}\n"))
      (with-temp-buffer
        (funcall mode)
        (insert text)
        (goto-char (point-min))
        (search-forward "= ")
        (when (looking-at-p "<<EOT")
          (search-forward "esempio")
          (should (nth 3 (syntax-ppss))))
        (gdev-test-fork-hcl--go-to-end)
        (should (eobp))
        (should (equal (buffer-string) text))))))

(ert-deftest gdev-test-fork-hcl-end-without-opening-brace ()
  "Senza alcun blocco il cursore si ferma alla fine del testo disponibile."
  (package-activate-all)
  (require 'hcl-mode)
  (dolist (text '("value = true\n" ""))
    (with-temp-buffer
      (hcl-mode)
      (insert text)
      (goto-char (point-min))
      (gdev-test-fork-hcl--go-to-end)
      (should (eobp)))))

(ert-deftest gdev-test-fork-swift-fontifies-configured-libraries ()
  "Le due opzioni di Swift governano anche le ricerche con una sola libreria."
  (package-activate-all)
  (require 'swift-mode)
  (dolist (standard '(nil t))
    (dolist (foundation '(nil t))
      (with-temp-buffer
        (insert "let a: Never\nlet b: UUID\nlet c: String\n// String UUID\n")
        (let ((swift-mode:highlight-symbols-in-standard-library standard)
              (swift-mode:highlight-symbols-in-foundation-framework foundation))
          (swift-mode)
          (font-lock-ensure (point-min) (point-max)))
        (goto-char (point-min))
        (search-forward "Never")
        (should (eq (eq (get-text-property (1- (point)) 'face)
                        'swift-mode:builtin-type-face)
                    standard))
        (search-forward "UUID")
        (should (eq (eq (get-text-property (1- (point)) 'face)
                        'swift-mode:builtin-type-face)
                    foundation))
        (search-forward "String")
        (should (eq (eq (get-text-property (1- (point)) 'face)
                        'swift-mode:builtin-type-face)
                    (or standard foundation)))
        (search-forward "String")
        (should-not (eq (get-text-property (1- (point)) 'face)
                        'swift-mode:builtin-type-face))))))

(provide 'gdev-fork-linguaggi-test)
;;; gdev-fork-linguaggi-test.el ends here
