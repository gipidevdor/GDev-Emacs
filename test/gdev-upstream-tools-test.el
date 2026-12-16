;;; gdev-upstream-tools-test.el --- Regressioni dei fork di sviluppo -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Esercita gli ingressi dei fork con risposte locali di Git, Forge e DAP.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'package)

(defvar which-func-functions)
(defvar dape-display-source-hook)
(defvar forge-post-submit-callback-hook)

(defun gdev-test-forks--tool (package &optional feature)
  "Carica FEATURE e verifica la provenienza dal fork locale di PACKAGE."
  (package-activate-all)
  (setq feature (or feature package))
  (require feature)
  (should (file-in-directory-p (symbol-file feature 'provide)
                               (gdev-bundled-package-directory package))))

(ert-deftest gdev-test-forks-swift-prefix ()
  "Il lettore dei simboli avanza anche su un prefisso ancora senza nome."
  (gdev-test-forks--tool 'swift-mode)
  (dolist (input '("#" "@" "$" "#if" "@main" "$0"))
    (with-temp-buffer
      (swift-mode)
      (insert input)
      (goto-char (point-min))
      ;; Una sola lettura, così una regressione non può bloccare Imenu.
      (let ((token (swift-mode:forward-token-simple)))
        (should (eobp))
        (should (equal (swift-mode:token:text token) input))))))

(ert-deftest gdev-test-forks-swift-imenu ()
  "Un nome in attesa di digitazione conserva i simboli già presenti."
  (gdev-test-forks--tool 'swift-mode)
  (dolist (keyword '("func" "macro"))
    (with-temp-buffer
      (swift-mode)
      (insert "func ready() {}\n" keyword)
      (should (assoc "ready()" (funcall imenu-create-index-function))))))

(ert-deftest gdev-test-forks-swift-local-hook ()
  "La funzione corrente viene calcolata solo nel buffer Swift."
  (gdev-test-forks--tool 'swift-mode)
  (let ((before (default-value 'which-func-functions)))
    (unwind-protect
        (with-temp-buffer
          (swift-mode)
          (should (eq before (default-value 'which-func-functions)))
          (should (memq #'swift-mode:current-defun-name which-func-functions)))
      (set-default 'which-func-functions before))))

(ert-deftest gdev-test-forks-swift-empty-comment ()
  "Il riempimento di un commento ancora vuoto in fondo al file lascia il testo intatto."
  (gdev-test-forks--tool 'swift-mode)
  (dolist (input '("//" "///" "//:  "))
    (with-temp-buffer
      (swift-mode)
      (insert input)
      (fill-paragraph)
      (should (equal (buffer-string) input)))))

(ert-deftest gdev-test-forks-dape-disassemble-focus ()
  "Solo l'apertura esplicita seleziona il disassemblato, il ripristino segue la freccia."
  (gdev-test-forks--tool 'dape)
  (save-window-excursion
    (let ((ignore-window-parameters t))
      (delete-other-windows (when (bound-and-true-p gdev-layout-mode)
                              (gdev-layout-editor))))
    (let ((source (selected-window))
          (view (split-window-below))
          (dape-display-source-hook nil)
          ;; Riusa la finestra predisposta senza instradare la vista nel
          ;; pannello del Workbench. La selezione resta affidata a Dape.
          (display-buffer-overriding-action
           (list (lambda (target alist) (display-buffer-reuse-window target alist))))
          (buffer (generate-new-buffer " *gdev-disassemble*"))
          (create (symbol-function 'get-buffer-create))
          (result '(:instructions [(:address "0x01" :instruction "a")
                                   (:address "0x02" :instruction "b")]))
          callback)
      (unwind-protect
          (cl-letf (((symbol-function 'get-buffer-create)
                     (lambda (name &rest args)
                       (if (equal name "*Debug · Disassemblato*") buffer
                         (apply create name args))))
                    ((symbol-function 'dape--live-connection) (lambda (&rest _) 'test))
                    ((symbol-function 'dape--capable-p) (lambda (&rest _) t))
                    ((symbol-function 'dape--current-stack-frame)
                     (lambda (_) '(:instructionPointerReference "0x02" :line 1)))
                    ((symbol-function 'dape-request)
                     (lambda (_conn _method _args cb) (setq callback cb))))
            (set-window-buffer view buffer)
            (should-not (eq source view))
            (dape-disassemble "0x02" t)
            (funcall callback result nil)
            (should (eq (selected-window) view))
            (should (eq (window-buffer view) buffer))
            (select-window source)
            (setq callback nil)
            (with-current-buffer buffer (revert-buffer nil t))
            (funcall callback result nil)
            (should (eq (selected-window) source))
            (should (eq (window-buffer view) buffer))
            (with-current-buffer buffer
              (goto-char (window-point view))
              (should (equal (buffer-substring-no-properties (point) (point-max)) "0x02:\tb\n"))))
        (kill-buffer buffer)))))

(ert-deftest gdev-test-forks-magit-module-push ()
  "Le sezioni di invio rispettano la destinazione configurata nel sottomodulo."
  (gdev-test-forks--tool 'magit 'magit-submodule)
  (let* ((dir (make-temp-file "gdev-hit-module-" t))
         (default-directory (file-name-as-directory dir))
         remote ranges)
    (unwind-protect
        (progn
          (make-directory ".git")
          (with-temp-buffer
            (cl-letf (((symbol-function 'magit-ignore-submodules-p) (lambda () nil))
                      ((symbol-function 'magit-list-module-paths) (lambda () '(".")))
                      ((symbol-function 'magit-get-push-branch) (lambda () remote))
                      ((symbol-function 'magit-git-lines)
                       (lambda (&rest args) (push (car (last args)) ranges) nil)))
              (magit-insert-modules-unpushed-to-pushremote)
              (should-not ranges)
              (setq remote "fork/main")
              (magit-insert-modules-unpushed-to-pushremote)
              (magit-insert-modules-unpulled-from-pushremote)
              (magit-insert-modules-unpulled-from-upstream)
              (should (equal ranges '("HEAD..@{upstream}" "HEAD..fork/main" "fork/main..HEAD"))))))
      (delete-directory dir t))))

(ert-deftest gdev-test-forks-forge-reply ()
  "La risposta GitHub priva di numero aggiorna il tema già noto a Forge."
  (gdev-test-forks--tool 'forge 'forge-post)
  (let* ((dir (make-temp-file "gdev-forge-" t))
         (file (make-temp-file (expand-file-name "reply" dir)))
         (forge-post-submit-callback-hook nil)
         (delete-by-moving-to-trash nil)
         pulled)
    (unwind-protect
        (with-temp-buffer
          (setq buffer-file-name file)
          (cl-letf (((symbol-function 'forge-get-topic) (lambda (_) 'topic))
                    ((symbol-function 'forge-get-repository) (lambda (_) 'repo))
                    ((symbol-function 'magit-mode-bury-buffer) #'ignore)
                    ((symbol-function 'forge--pull-topic)
                     (lambda (repo topic) (setq pulled (list repo topic)))))
            (funcall (forge--post-submit-callback) '((addComment . ((id . "test")))))
            (should (equal pulled '(repo topic)))))
      (when (file-directory-p dir) (delete-directory dir t)))))

(provide 'gdev-upstream-tools-test)
;;; gdev-upstream-tools-test.el ends here
