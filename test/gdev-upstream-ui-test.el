;;; gdev-upstream-ui-test.el --- Regressioni dei fork di navigazione e documenti -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Verifica i casi corretti a monte mantenendo le personalizzazioni locali.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'imenu)
(require 'package)

(defvar markdown-yank-dnd-method)
(defvar markdown-gfm-used-languages)
(defvar transient--window)

(defun gdev-test-forks--load (feature)
  "Carica FEATURE e controlla che provenga dal fork del checkout."
  (package-activate-all)
  (require feature)
  (should (file-in-directory-p (symbol-file feature 'provide)
                               (gdev-bundled-package-directory feature))))

(ert-deftest gdev-test-forks-gfm-last-fence ()
  "Un file .md ancora in scrittura può finire con il nome del linguaggio."
  (gdev-test-forks--load 'markdown-mode)
  (with-temp-buffer
    (insert "```ruby\n1\n```\n\n```python")
    (gfm-mode)
    (should (member "ruby" markdown-gfm-used-languages))
    (should (member "python" markdown-gfm-used-languages))))

(ert-deftest gdev-test-forks-markdown-drop-file ()
  "Trascinare un file e scegliere il collegamento hanno lo stesso esito."
  (gdev-test-forks--load 'markdown-mode)
  (let ((file (make-temp-file "gdev-link-" nil ".txt")))
    (unwind-protect
        (dolist (method '(file-link ask insert insert-link))
          (with-temp-buffer
            (markdown-mode)
            (let ((default-directory (file-name-directory file))
                  (markdown-yank-dnd-method method))
              (cl-letf (((symbol-function 'read-multiple-choice)
                         (lambda (&rest _) '(?i "insert link"))))
                (markdown--dnd-local-file-handler (concat "file://" file) 'copy)))
            (should (string-search (concat "](" (file-name-nondirectory file) ")")
                                   (buffer-string)))))
      (delete-file file))))

(ert-deftest gdev-test-forks-markdown-one-button-per-checkbox ()
  "Una casella mantiene un solo pulsante anche dopo scansioni e modifiche."
  (gdev-test-forks--load 'markdown-mode)
  (with-temp-buffer
    (gfm-mode)
    (insert "- [ ] Attività")
    (dotimes (_ 4)
      (insert ".")
      (markdown-make-gfm-checkboxes-buttons (point-min) (point-max)))
    (font-lock-ensure)
    (let ((buttons (cl-remove-if-not
                    (lambda (ov) (eq (overlay-get ov 'type) 'markdown-gfm-checkbox-button))
                    (overlays-in (point-min) (point-max)))))
      (should (length= buttons 1))
      (button-activate (car buttons) t)
      (should (string-match-p "\\[[xX]\\]" (buffer-string))))))

(ert-deftest gdev-test-forks-markdown-table-scan ()
  "La ricerca del codice resta nella riga e lascia il documento accessibile."
  (gdev-test-forks--load 'markdown-mode)
  (with-temp-buffer
    (insert "| A | B |\n|---|---|\n| 1 | `x` |\n| 2 | `y` |\n")
    (markdown-mode)
    (goto-char (point-min))
    (search-forward "1")
    (let ((end (line-end-position))
          (match-code (symbol-function 'markdown-match-code)))
      (cl-letf (((symbol-function 'markdown-match-code)
                 (lambda (limit)
                   (should (<= limit end))
                   (funcall match-code limit))))
        (should-not (markdown-inline-code-at-point-p))
        (search-forward "`")
        (should (markdown-inline-code-at-point-p))))
    (should (search-forward "y" nil t))))

(ert-deftest gdev-test-forks-markdown-export-suppresses-template ()
  "Creare il file HTML di esportazione non inserisce un modello personale."
  (gdev-test-forks--load 'markdown-mode)
  (require 'autoinsert)
  (with-temp-buffer
    (let ((auto-insert t))
      (cl-letf (((symbol-function 'find-file-noselect)
                 (lambda (&rest _)
                   (should-not auto-insert)
                   (throw 'output-opened t))))
        (should (catch 'output-opened (markdown-export "pagina.html")))))))

(ert-deftest gdev-test-forks-ace-window-position ()
  "Il comando di copia di M-o conserva punto, scorrimento e finestra scelta."
  (gdev-test-forks--load 'ace-window)
  (save-window-excursion
    (let ((ignore-window-parameters t))
      (delete-other-windows (when (bound-and-true-p gdev-layout-mode)
                              (gdev-layout-editor))))
    (with-temp-buffer
      ;; Il Workbench instraderebbe il buffer temporaneo in un pannello.
      (set-window-buffer (selected-window) (current-buffer))
      (dotimes (n 200) (insert (format "%03d\n" n)))
      (goto-char 405)
      (let ((dest (split-window-right))
            (source (current-buffer))
            (switch-to-buffer-obey-display-actions nil))
        (set-window-buffer dest (get-buffer-create "*scratch*"))
        (set-window-start (selected-window) 401)
        (should-not (eq (selected-window) dest))
        (aw-copy-window dest)
        (should (eq (selected-window) dest))
        (should (eq (window-buffer dest) source))
        (should (= (window-start dest) 401))
        (should (= (window-point dest) 405))))))

(ert-deftest gdev-test-forks-devdocs-multiple-docsets ()
  "La personalizzazione ammette zero, una o più raccolte di documentazione."
  (gdev-test-forks--load 'devdocs)
  (require 'wid-edit)
  (let ((widget (widget-convert (get 'devdocs-current-docs 'custom-type))))
    (dolist (docs '(nil ("html") ("html" "css")))
      (should (widget-apply widget :match docs)))
    (should-not (widget-apply widget :match '("html" 3)))))

(ert-deftest gdev-test-forks-dash-cycle-fresh-list ()
  "La compilazione non condivide una lista circolare fra due chiamate."
  (gdev-test-forks--load 'dash)
  (let* ((builder (byte-compile '(lambda () (-cycle '(1 2)))))
         (first (funcall builder)))
    (should (eq first (cddr first)))
    (should-not (eq first (funcall builder)))))

(ert-deftest gdev-test-forks-indent-bars-buffer-local ()
  "La personalizzazione locale delle guide non cambia il valore predefinito."
  (gdev-test-forks--load 'indent-bars)
  (with-temp-buffer
    (let ((default (default-value 'indent-bars-width-frac)))
      (indent-bars--custom-set 'indent-bars-width-frac 0.375 t)
      (should (local-variable-p 'indent-bars-width-frac))
      (should (equal (symbol-value 'indent-bars-width-frac) 0.375))
      (should (equal (default-value 'indent-bars-width-frac) default)))))

(ert-deftest gdev-test-forks-transient-isearch-return ()
  "La mappa di ricerca resta nel menu mentre si modifica il testo cercato."
  (gdev-test-forks--load 'transient)
  (save-window-excursion
    (with-temp-buffer
      (switch-to-buffer (current-buffer))
      (let ((transient--window (selected-window)))
        (cl-letf (((symbol-function 'transient--suspend-override) #'ignore)
                  ((symbol-function 'isearch-mode) #'ignore))
          (transient-isearch-forward))
        (should (eq (lookup-key isearch-mode-map [remap isearch-exit])
                    'transient-isearch-exit))))))

(ert-deftest gdev-test-forks-breadcrumb-imenu-region ()
  "La regione di Imenu prevale su quella storica e termina al limite indicato."
  (gdev-test-forks--load 'breadcrumb)
  (with-temp-buffer
    (let ((index (list imenu--rescan-item
                       (cons (propertize "Metodo" 'imenu-region '(3 . 8)
                                         'breadcrumb-region '(1 . 20)) 3))))
      (should (equal (breadcrumb-ipath index 5) '("Metodo")))
      (should-not (breadcrumb-ipath index 12)))))

(ert-deftest gdev-test-forks-breadcrumb-overlay ()
  "Un segnalibro di Imenu può essere un overlay attivo o già rimosso."
  (gdev-test-forks--load 'breadcrumb)
  (with-temp-buffer
    (insert "corpo")
    (let* ((item (make-overlay 2 4))
           (index (list (cons "Simbolo" item))))
      (should (equal (breadcrumb-ipath index 3) '("Simbolo")))
      (move-overlay item 4 5)
      (should-not (breadcrumb-ipath index 3))
      (should (equal (breadcrumb-ipath index 4) '("Simbolo")))
      (delete-overlay item)
      (should-not (breadcrumb-ipath index 4)))))

(ert-deftest gdev-test-forks-breadcrumb-jump-overlay ()
  "Il salto usa la posizione dell’overlay ed esclude la voce di aggiornamento."
  (gdev-test-forks--load 'breadcrumb)
  (with-temp-buffer
    (insert "corpo")
    (let ((imenu--index-alist
           (list imenu--rescan-item (cons "Simbolo" (make-overlay 2 4))
                 (list "Speciale" 4 #'ignore)))
          target)
      (cl-letf (((symbol-function 'imenu--make-index-alist) (lambda (&rest _) imenu--index-alist))
                ((symbol-function 'completing-read)
                 (lambda (_ choices &rest _)
                   (should (= (length choices) 2))
                   (should (equal (assoc "Speciale" choices) '("Speciale" . 4)))
                   "Simbolo"))
                ((symbol-function 'breadcrumb--goto) (lambda (_ pos) (setq target pos))))
        (breadcrumb-jump)
        (should (= target 2))))))

(provide 'gdev-upstream-ui-test)
;;; gdev-upstream-ui-test.el ends here
