;;; gdev-behavior-lsp-test.el --- Fourslash con Eglot e Deno reali -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs. I termini completi sono in LICENSE.

;;; Commentary:

;; Input e marcatori provengono da TypeScript 5.7.3. Il server è quello
;; configurato dal modulo JavaScript GDev, senza risposte simulate.
;; Nessun import remoto, npm o collegamento a servizi esterni.

;;; Code:

(require 'eglot)
(require 'xref)

(defun gdev-behavior-with-lsp (file function)
  "Esegui FUNCTION con codice e marcatori Fourslash di FILE e un server vero."
  (gdev-behavior-grammar 'typescript)
  (require 'typescript-ts-mode)
  (pcase-let ((`(,code ,markers)
               (gdev-behavior-fourslash
                (gdev-behavior-read (concat "upstream/fourslash/tests/cases/fourslash/" file ".ts")))))
    (gdev-behavior--with-deno code #'typescript-ts-mode
                              (lambda () (funcall function code markers)))))

(defun gdev-behavior--with-deno (code mode function &optional without-manifest)
  "Esegui FUNCTION su CODE in MODE con Deno.
Usa deno.json solo per i casi TypeScript senza WITHOUT-MANIFEST."
  (gdev-behavior-prerequisite (executable-find "deno") "deno lsp")
  (let* ((root (file-name-as-directory (make-temp-file "gdev-fourslash-" t)))
         (typescript (eq mode 'typescript-ts-mode))
         (path (expand-file-name (cond (typescript "documento.ts")
                                       ((eq mode 'tsx-ts-mode) "documento.tsx")
                                       (t "documento.js")) root))
         (default-directory root)
         (process-environment (copy-sequence process-environment))
         (auto-mode-alist (copy-tree auto-mode-alist))
         (interpreter-mode-alist (copy-tree interpreter-mode-alist))
         (eglot-server-programs (copy-tree eglot-server-programs))
         (eglot-sync-connect t)
         (eglot-connect-timeout 10)
         (eglot-autoshutdown t)
         (eglot-events-buffer-size 0)
         (eglot-stay-out-of '(flymake eldoc))
         (gdev-lsp-auto-start nil)
         (project-find-functions (list (lambda (_) (cons 'transient root))))
         (buffer nil) (server nil))
    (unwind-protect
        (progn
          (setenv "DENO_DIR" (expand-file-name "deno-cache" root))
          (setenv "DENO_NO_UPDATE_CHECK" "1")
          (when (and typescript (not without-manifest))
            (with-temp-file (expand-file-name "deno.json" root)
              (insert "{\"lock\":false,\"compilerOptions\":{\"lib\":[\"esnext\"]}}\n")))
          (with-temp-file path (insert code))
          (load (gdev-module-file :lang 'javascript ".el") nil t t)
          (setq buffer (find-file-noselect path))
          (with-current-buffer buffer
            (unless (eq major-mode mode) (funcall mode))
            (apply #'eglot (eglot--guess-contact))
            (setq server (eglot-current-server))
            (should server)
            (should (eglot-managed-p))
            (funcall function)
            ;; Completamenti, navigazione e rinomina non salvano da soli.
            (should (equal code (with-temp-buffer (insert-file-contents path) (buffer-string))))))
      (unwind-protect
          (when (and server (jsonrpc-running-p server))
            ;; Concludi le richieste di configurazione di Deno prima che la
            ;; chiusura del canale impedisca a JSON-RPC di rispondere.
            (let ((deadline (+ (float-time) 0.5)))
              (while (and (< (float-time) deadline) (accept-process-output nil 0.05))))
            ;; Eglot 30 sincronizza le modifiche locali prima di ogni
            ;; richiesta, compresa la chiusura. Serve il documento gestito,
            ;; non il buffer di ERT che ha richiamato la prova.
            (if (buffer-live-p buffer)
                (with-current-buffer buffer
                  (condition-case nil
                      (eglot-shutdown server nil 1)
                    ;; Deno può rifiutare shutdown con params:null.
                    (jsonrpc-error
                     (when (jsonrpc-running-p server) (jsonrpc-shutdown server)))))
              (jsonrpc-shutdown server))
            (should-not (jsonrpc-running-p server)))
        (unwind-protect
            (when (buffer-live-p buffer)
              (with-current-buffer buffer (set-buffer-modified-p nil))
              (kill-buffer buffer))
          (delete-directory root t))))))

(ert-deftest gdev-test-behavior-lsp-javascript-without-manifest ()
  "Anche un file .js isolato riceve dal server i membri del proprio oggetto."
  (gdev-behavior--with-deno
   "const demo = { count: 1, cost: 2 }; demo.co" #'js-mode
   (lambda ()
     (goto-char (point-max))
     (let* ((capf (eglot-completion-at-point))
            (words (all-completions "co" (nth 2 capf))))
       (should (member "count" words))
       (should (member "cost" words))))))

(ert-deftest gdev-test-behavior-lsp-typescript-without-grammar ()
  "Senza grammatica TS e TSX mantengono i tipi, i commenti e il rientro."
  (require 'typescript-ts-mode)
  (cl-letf (((symbol-function 'treesit-available-p) #'ignore))
    (dolist (mode '(typescript-ts-mode tsx-ts-mode))
      (gdev-behavior--with-deno
       "function area(box: {width: number}) {\nreturn box.wi" mode
       (lambda ()
         (should (eq major-mode mode))
         (should (derived-mode-p 'typescript-ts-base-mode))
         (should (eq (gdev-handler :format) 'gdev-js-deno-fmt))
         (font-lock-ensure)
         (should (eq (get-text-property (point-min) 'face) 'font-lock-keyword-face))
         (goto-char (point-max))
         (should (member "width" (all-completions "wi" (nth 2 (eglot-completion-at-point)))))
         (indent-according-to-mode)
         (should (> (current-indentation) 0))
         (comment-region (line-beginning-position) (line-end-position))
         (back-to-indentation)
         (should (looking-at "//")))
       t))))

(ert-deftest gdev-test-behavior-lsp-deno-respects-workspace-settings ()
  "Una richiesta mista mantiene le preferenze personali e le eccezioni locali."
  (gdev-behavior--with-deno
   "const demo = { width: 1 }; demo.wi" #'js-mode
   (lambda ()
     ;; Attendi lo scambio iniziale di configurazione prima di cambiare
     ;; le preferenze che Eglot legge per ciascuna cartella.
     (goto-char (point-max))
     (should (member "width" (all-completions "wi" (nth 2 (eglot-completion-at-point)))))
     (let* ((server (eglot-current-server))
            (child (expand-file-name "figlio/" default-directory))
            (items (vector '(:section "deno") '(:section "javascript")
                           '(:section "typescript")
                           (list :section "deno" :scopeUri (eglot-path-to-uri child)))))
       (make-directory child)
       (with-temp-file (expand-file-name ".dir-locals.el" child)
         (prin1 '((nil . ((eglot-workspace-configuration . (:deno (:enable :json-false))))))
                (current-buffer)))
       (cl-letf (((default-value 'eglot-workspace-configuration)
                  '(:javascript (:suggest t))))
         (should (equal (eglot-handle-request server 'workspace/configuration :items items)
                        [(:enable t :lint t) (:suggest t) nil (:enable :json-false)]))
         (should (equal (default-value 'eglot-workspace-configuration)
                        '(:javascript (:suggest t)))))
       (cl-letf (((default-value 'eglot-workspace-configuration)
                  (lambda (connection)
                    (should (eq connection server))
                    '(:deno (:enable t :lint :json-false)))))
         (should (equal (eglot-handle-request server 'workspace/configuration :items items)
                        [(:enable t :lint :json-false) nil nil (:enable :json-false)])))))))

(dolist (entry '(("completionListOnParam" "Blah")
                 ("completionListOnFunctionCallWithOptionalArgument" "q")
                 ("completionListOnMethodParameterName" nil)))
  (let ((file (car entry)) (expected (cadr entry)))
    (gdev-behavior-register
     (intern (concat "gdev-test-behavior-lsp-" file))
     (format "Fourslash %s: completamenti Eglot/Deno al marcatore." file)
     (lambda ()
       (gdev-behavior-with-lsp
        file
        (lambda (code markers)
          (goto-char (cdr (assoc "" markers)))
          (let* ((capf (eglot-completion-at-point))
                 (prefix (when capf (buffer-substring-no-properties (nth 0 capf) (point))))
                 (candidates (when capf (all-completions prefix (nth 2 capf)))))
            (should (equal (mapcar #'substring-no-properties candidates) (when expected (list expected)))))
          (should (equal (buffer-string) code))))) 'lsp)))

(dolist (file '("goToDefinitionSameFile" "goToDefinitionShadowVariable"))
  (gdev-behavior-register
   (intern (concat "gdev-test-behavior-lsp-" file))
   (format "Fourslash %s: xref raggiunge la dichiarazione, anche con nomi oscurati." file)
   (lambda ()
     (gdev-behavior-with-lsp
      file
      (lambda (code markers)
        (let ((references (cl-remove-if-not (lambda (entry) (string-suffix-p "Reference" (car entry))) markers)))
          (should references)
          (dolist (reference references)
            (let ((target (cdr (assoc (string-replace "Reference" "Definition" (car reference)) markers))))
              (should target)
              (goto-char (cdr reference))
              (let* ((definitions (xref-backend-definitions 'eglot (thing-at-point 'symbol t)))
                     (marker (xref-location-marker (xref-item-location (car definitions)))))
                (should (= (length definitions) 1))
                (should (eq (marker-buffer marker) (current-buffer)))
                (should (= (marker-position marker) target))))))
        (should (equal (buffer-string) code))))) 'lsp))

(ert-deftest gdev-test-behavior-lsp-rename-function-parameter ()
  "La rinomina aggiorna parametro, uso e JSDoc, senza salvare il file."
  (gdev-behavior-with-lsp
   "renameFunctionParameter1"
   (lambda (code markers)
     (goto-char (cdr (assoc "" markers)))
     ;; Il comando interattivo risolve anche il backend delle nuove
     ;; versioni di Eglot. Solo il nome digitato viene fornito dalla prova.
     (cl-letf (((symbol-function 'read-from-minibuffer) (lambda (&rest _) "renamed")))
       (let ((this-command 'eglot-rename))
         (call-interactively #'eglot-rename)))
     (let ((expected (replace-regexp-in-string "\\_<p\\_>" "renamed" code)))
       (should-not (equal expected code))
       (should (equal (buffer-string) expected))
       (should (buffer-modified-p))))))

(provide 'gdev-behavior-lsp-test)
;;; gdev-behavior-lsp-test.el ends here
