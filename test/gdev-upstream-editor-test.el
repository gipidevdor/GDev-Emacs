;;; gdev-upstream-editor-test.el --- Regressioni dei fork dell’editor -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:
;; Copre i flussi delle correzioni a monte con le personalizzazioni locali.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'package)

(ert-deftest gdev-test-forks-editor-multiple-cursors-empty-region ()
  "Rifiuta una selezione attiva ma vuota prima di rimuovere o creare cursori."
  (require 'mc-mark-more)
  (with-temp-buffer
    (insert "uno due uno")
    (let ((transient-mark-mode t) (use-empty-active-region t))
      (goto-char 2)
      (set-mark 2)
      (should (region-active-p))
      ;; Arresta anche la versione difettosa prima della ricerca senza progresso.
      (cl-letf (((symbol-function 'mc/remove-fake-cursors)
                 (lambda () (throw 'changed 'removed))))
        (should (eq (catch 'changed
                      (should-error (mc/mark-all-like-this))
                      'refused)
                    'refused)))
      (goto-char 4)
      (set-mark 1)
      (unwind-protect
          (progn
            (mc/mark-all-like-this)
            (should (= (mc/num-cursors) 2))
            (should (= (region-beginning) 1))
            (should (= (region-end) 4)))
        (multiple-cursors-mode -1)))))

(ert-deftest gdev-test-forks-editor-multiple-cursors-regexp-at-end ()
  "Una corrispondenza vuota alla fine del buffer non lascia cursori orfani."
  (require 'mc-mark-more)
  (dolist (input '("uno" "uno\ndue"))
    (with-temp-buffer
      (insert input)
      (cl-letf (((symbol-function 'read-regexp) (lambda (&rest _) "$")))
        (unwind-protect
            (progn
              (mc/mark-all-in-region-regexp (point-min) (point-max))
              (should (= (mc/num-cursors) (count-lines (point-min) (point-max)))))
          (multiple-cursors-mode -1)))
      (should-not (mc/all-fake-cursors)))))

(ert-deftest gdev-test-forks-editor-jinx-restricted-buffer ()
  "Un ridisegno in ritardo controlla solo la parte ancora accessibile."
  (require 'jinx)
  (with-temp-buffer
    (insert (propertize "uno due tre" 'jinx--pending t))
    (narrow-to-region 5 8)
    (let (ranges)
      (cl-letf (((symbol-function 'jinx--check-region)
                 (lambda (beg end &optional _retry) (push (cons beg end) ranges))))
        (jinx--check-pending 1 12)
        (jinx--check-pending 9 12)
        (jinx--check-pending 1 3))
      (should (equal ranges '((5 . 8)))))))

(ert-deftest gdev-test-forks-editor-vertico-active-miniwindow ()
  "Durante l’anteprima scorrimento e altezza agiscono sul minibuffer."
  (require 'vertico)
  (with-temp-buffer
    (insert (make-string 120 ?x))
    (let ((mini (minibuffer-window)) measured scrolled resized)
      (should-not (eq mini (selected-window)))
      (cl-letf (((symbol-function 'active-minibuffer-window) (lambda () mini))
                ((symbol-function 'vertico--window-width) (lambda () 40))
                ((symbol-function 'window-text-pixel-size)
                 (lambda (&optional win &rest _) (setq measured win) '(10 . 1000)))
                ((symbol-function 'set-window-hscroll)
                 (lambda (win _cols) (setq scrolled win)))
                ((symbol-function 'window-resize)
                 (lambda (win &rest _) (setq resized win))))
        (vertico--resize-window 10))
      (should (eq mini scrolled))
      (should (eq mini measured))
      (should (eq mini resized)))))

(ert-deftest gdev-test-forks-editor-marginalia-dired-offline ()
  "Annotare una cartella Dired non deve invocare un gestore remoto."
  (require 'marginalia)
  (with-temp-buffer
    (setq-local default-directory "/mock:host:/progetto/")
    (let ((file-name-handler-alist
           (list (cons "^/mock:" (lambda (&rest args) (ert-fail args))))))
      (dolist (entry '("src/" ("src/" "main.c")))
        (setq-local dired-directory entry)
        (should (equal (marginalia--buffer-file (current-buffer))
                       "/mock:host:/progetto/src/"))))))

(ert-deftest gdev-test-forks-editor-consult-term-history ()
  "La cronologia del terminale conserva il testo esistente ai lati del punto."
  (require 'consult)
  (with-temp-buffer
    (setq major-mode 'term-mode)
    (setq-local term-input-ring '("pwd" "ls"))
    (setq-local term-input-ring-index nil)
    (insert "$ prima  dopo")
    (goto-char 9)
    (cl-letf (((symbol-function 'consult--read) (lambda (&rest _) "ls"))
              ((symbol-function 'term-bol) (lambda () (ert-fail "term-bol"))))
      (consult-history))
    (should (equal (buffer-string) "$ prima ls dopo"))
    (should (= term-input-ring-index 1))))

(ert-deftest gdev-test-forks-editor-sly-offline-completion ()
  "Il completamento locale funziona anche prima e dopo la connessione SLY."
  (require 'sly)
  (let ((gdev--handlers (make-hash-table :test #'eq))
        (use-package-ensure-function #'ignore)
        (sly-mode-hook (copy-sequence sly-mode-hook))
        (connection (make-pipe-process :name "gdev-test-sly" :noquery t)))
    (unwind-protect
        (cl-letf (((default-value 'completion-at-point-functions) nil))
          (load (gdev-module-file :completion 'corfu ".el") nil t t)
          (load (gdev-module-file :lang 'common-lisp ".el") nil t t)
          (should (commandp 'sly-asdf-load-system))
          (should (commandp 'sly-quickload))
          (with-temp-buffer
            (lisp-mode)
            (sly-mode 1)
            (insert "(defun gdevSpecialValue () t)\ngdevSpec")
            (cl-labels ((completions ()
                          (let ((result (run-hook-with-args-until-success
                                         'completion-at-point-functions)))
                            (should result)
                            (all-completions "gdevSpec" (nth 2 result)))))
              (should (memq #'sly-complete-filename-maybe completion-at-point-functions))
              (should (member "gdevSpecialValue" (completions)))
              (cl-letf (((symbol-function 'sly-current-connection) (lambda () connection))
                        ((symbol-function 'sly-complete-symbol)
                         (lambda () (list (- (point) 8) (point) '("gdevSpecServer")))))
                (should (equal (completions) '("gdevSpecServer")))
                (delete-process connection)
                (should (member "gdevSpecialValue" (completions)))))))
      (when (process-live-p connection) (delete-process connection)))))

(defvar c-ts-base-mode-hook)

(ert-deftest gdev-test-forks-editor-indent-guides-classic-cc ()
  "C e C++ ricevono le guide anche senza una grammatica Tree-sitter."
  (require 'cc-mode)
  (let ((use-package-ensure-function #'ignore)
        (c-mode-hook nil) (c++-mode-hook nil)
        (c-ts-base-mode-hook nil))
    (load (gdev-module-file :ui 'indent-guides ".el") nil t t)
    (should (memq #'indent-bars-mode c-ts-base-mode-hook))
    (dolist (mode '(c-mode c++-mode))
      (with-temp-buffer
        (insert "int main() {\n    return 0;\n}\n")
        (funcall mode)
        (should (eq mode major-mode))
        (should (bound-and-true-p indent-bars-mode))
        (indent-bars-mode -1)
        (should-not (bound-and-true-p indent-bars-mode))))))

(provide 'gdev-upstream-editor-test)
;;; gdev-upstream-editor-test.el ends here
