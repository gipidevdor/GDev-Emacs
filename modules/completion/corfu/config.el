;;; config.el --- :completion corfu: completamento a comparsa nelle aree di testo -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Questo file fa parte di GDev-Emacs.  I termini completi sono in LICENSE.

;;; Commentary:

;; Mentre scrivi, una finestra a comparsa mostra i completamenti forniti
;; da Eglot, SLY o dalla modalità principale, per esempio in Emacs Lisp
;; o nelle proprietà CSS. Cape aggiunge nomi di file, parole chiave e
;; identificatori delle aree di testo aperte quando non ci sono altre proposte.
;; Corfu GDev (Corfu) mantiene i suggerimenti sul documento visibile
;; anche quando un processo in background sta aggiornando un registro.
;; Cape GDev (Cape) include le parole C nel vocabolario Objective-C.
;; TAB rientra la riga, oppure completa se la riga è già rientrata.

;;; Code:

(require 'gdev-lib)

(defvar savehist-additional-variables)

(defvar dabbrev-case-replace)
(defvar cape-keyword-list)
(defvar outline-heading-alist)
(defvar typescript-ts-mode--keywords)
(defvar go-mod-ts-mode--keywords)
(defvar web-mode-tag-list)
(defvar css-property-ids)
(defvar makefile-statements)
(defvar makefile-gmake-statements)
(defvar makefile-automake-statements)
(declare-function cape-dabbrev "cape" (&optional interactive))
(declare-function cape-keyword "cape-keyword" (&optional interactive))
(declare-function cape-wrap-inside-code "cape" (capf))
(declare-function cape-wrap-predicate "cape" (capf predicate))
(declare-function cape-wrap-super "cape" (&rest capfs))
(declare-function web-mode-language-at-pos "web-mode" (&optional pos))

(defun gdev-corfu--identifiers ()
  "Conserva maiuscole e minuscole degli identificatori proposti da Cape."
  ;; Cape raccoglie le parole quando Corfu interroga la tabella, dopo
  ;; la verifica della lunghezza del prefisso. Non modificare M-/.
  (pcase-let ((`(,beg ,end ,table . ,props) (cape-dabbrev)))
    (cl-list* beg end
              (lambda (input pred action)
                (let ((dabbrev-case-replace nil))
                  (complete-with-action action table input pred)))
              props)))

(defconst gdev-corfu--sql-words
  '("ALL" "ALTER" "AND" "AS" "ASC" "BEGIN" "BETWEEN" "BY" "CASE" "CAST" "CHECK"
    "COALESCE" "COLUMN" "COMMIT" "CONFLICT" "CONSTRAINT" "COUNT" "CREATE" "CROSS"
    "DATABASE" "DEFAULT" "DELETE" "DESC" "DISTINCT" "DROP" "ELSE" "END" "EXISTS"
    "FALSE" "FOREIGN" "FROM" "FULL" "GROUP" "HAVING" "IN" "INDEX" "INNER" "INSERT"
    "INTO" "IS" "JOIN" "KEY" "LEFT" "LIKE" "LIMIT" "NOT" "NULL" "OFFSET" "ON"
    "OR" "ORDER" "OUTER" "PRIMARY" "REFERENCES" "RETURNING" "RIGHT" "ROLLBACK"
    "SELECT" "SET" "TABLE" "THEN" "TRANSACTION" "TRUE" "UNION" "UNIQUE" "UPDATE"
    "VALUES" "VIEW" "WHEN" "WHERE" "WITH")
  "Parole SQL comuni disponibili senza connessione.")

(defconst gdev-corfu--sql-lower (mapcar #'downcase gdev-corfu--sql-words))

(defun gdev-corfu--sql-keywords (input)
  "Rispetta il prefisso SQL INPUT e continua con il registro dell'ultima lettera."
  ;; Corfu riusa la tabella durante la digitazione. Orderless può chiederle
  ;; l'intero elenco con una stringa vuota e filtrarlo in seguito.
  (let* ((prefix (if (string-empty-p input) (or (thing-at-point 'symbol t) "") input))
         (size (length prefix)))
    (cond
     ((equal prefix (upcase prefix)) gdev-corfu--sql-words)
     ((equal prefix (downcase prefix)) gdev-corfu--sql-lower)
     (t
      (cl-loop for word in (if (<= ?a (aref prefix (1- size)) ?z)
                               gdev-corfu--sql-lower gdev-corfu--sql-words)
               when (string-prefix-p prefix word t)
               collect (concat prefix (substring word size)))))))

(defconst gdev-corfu--supplements
  '((swift-mode "actor" "any" "async" "await" "borrowing" "consuming"
                "distributed" "isolated" "macro" "nonisolated" "package" "some")
    (csharp-mode "async" "await" "dynamic" "file" "init" "nameof" "notnull"
                 "record" "required" "scoped" "unmanaged" "when" "with")
    (java-mode "exports" "false" "module" "null" "opens" "permits"
               "provides" "record" "requires" "sealed" "true" "var" "yield")
    (objc-mode "@autoreleasepool" "@available" "@dynamic" "@optional"
               "@package" "@property" "@required" "@synthesize"))
  "Parole da aggiungere ai soli vocabolari standard di Cape.")

(defvar gdev-corfu--cape-defaults nil)
(with-eval-after-load 'cape-keyword
  (setq gdev-corfu--cape-defaults (custom--standard-value 'cape-keyword-list)))

(defun gdev-corfu--supplement (result)
  "Integra RESULT senza modificare Cape o i vocabolari scelti dall'utente."
  (let* ((mode (pcase major-mode
                 ('csharp-ts-mode 'csharp-mode)
                 ('java-ts-mode 'java-mode)
                 (_ major-mode)))
         (extra (alist-get mode gdev-corfu--supplements))
         (words (nth 2 result)))
    (when (and extra (equal words (alist-get mode gdev-corfu--cape-defaults)))
      (setf (nth 2 result) (append (cl-set-difference extra words :test #'equal) words)))
    result))

(defun gdev-corfu--before-symbol (char)
  "Indica se CHAR precede il simbolo da completare."
  (when-let* ((bounds (bounds-of-thing-at-point 'symbol)))
    (eq (char-before (car bounds)) char)))

(defun gdev-corfu--web-keywords ()
  "Segue la lingua del prefisso, anche subito prima di un tag di chiusura."
  (let ((pos (max (point-min) (1- (point)))))
    (unless (memq (get-text-property pos 'part-token) '(comment string))
      (pcase (web-mode-language-at-pos pos)
        ((or "javascript" "jsx") (alist-get 'javascript-mode cape-keyword-list))
        ("typescript"
         (require 'typescript-ts-mode)
         (or (bound-and-true-p typescript-ts-mode--keywords)
             (alist-get 'javascript-mode cape-keyword-list)))
        ((or "css" "scss" "less")
         (require 'css-mode)
         css-property-ids)
        (_ (and (gdev-corfu--before-symbol ?<) (bound-and-true-p web-mode-tag-list)))))))

(defun gdev-corfu--extra-keywords ()
  "Recupera le parole della modalità che Cape non conosce."
  (pcase major-mode
    ((or 'js-json-mode 'json-ts-mode 'yaml-mode 'yaml-ts-mode)
     '("true" "false" "null"))
    ((or 'toml-mode 'toml-ts-mode 'conf-toml-mode) '("true" "false"))
    ((or 'sql-mode 'gdev-postgresql-mode 'gdev-database-mode) gdev-corfu--sql-words)
    ((or 'cmake-mode 'cmake-ts-mode)
     '("add_compile_definitions" "add_compile_options" "add_custom_command"
       "add_custom_target" "add_executable" "add_library" "add_subdirectory"
       "add_test" "cmake_minimum_required" "configure_file" "else" "elseif"
       "enable_testing" "endforeach" "endfunction" "endif" "endmacro" "endwhile"
       "file" "find_package" "foreach" "function" "if" "include" "install" "macro"
       "message" "option" "project" "set" "target_compile_definitions"
       "target_compile_features" "target_compile_options" "target_include_directories"
       "target_link_libraries" "target_sources" "while"))
    ('lisp-mode
     '("and" "block" "case" "catch" "cond" "defclass" "defconstant" "defgeneric"
       "defmacro" "defmethod" "defpackage" "defparameter" "defstruct" "defun"
       "defvar" "destructuring-bind" "do" "dolist" "dotimes" "error" "flet"
       "format" "funcall" "function" "handler-case" "if" "in-package" "labels"
       "lambda" "let" "loop" "mapcar" "multiple-value-bind" "or" "progn" "quote"
       "return" "return-from" "setf" "setq" "unless" "unwind-protect" "when"))
    ('web-mode (gdev-corfu--web-keywords))
    ('nxml-mode (and (gdev-corfu--before-symbol ?!) '("DOCTYPE" "ELEMENT" "ENTITY" "ATTLIST")))
    ((or 'gdev-latex-mode 'latex-mode)
     (and (gdev-corfu--before-symbol ?\\)
          '("begin" "chapter" "cite" "documentclass" "end" "footnote" "include"
            "item" "label" "maketitle" "paragraph" "ref" "section" "subsection"
            "textbf" "textit" "title" "usepackage")))
    ('makefile-gmake-mode (bound-and-true-p makefile-gmake-statements))
    ('makefile-automake-mode (bound-and-true-p makefile-automake-statements))
    ((or 'makefile-mode 'makefile-bsdmake-mode) (bound-and-true-p makefile-statements))
    ((or 'typescript-ts-mode 'tsx-ts-mode)
     (or (bound-and-true-p typescript-ts-mode--keywords)
         (alist-get 'javascript-mode cape-keyword-list)))
    ('go-mod-ts-mode (bound-and-true-p go-mod-ts-mode--keywords))
    ((or 'hcl-mode 'terraform-mode)
     ;; Terraform elenca i blocchi nell'indice locale del documento.
     (append (when (eq major-mode 'terraform-mode)
               (mapcar #'car outline-heading-alist))
             '("true" "false" "null" "for" "in" "if")))
    ;; Il fork zig-mode espone le parole di zig-font-lock-keywords
    ;; soltanto come espressione regolare compilata.
    ('zig-mode
     '("addrspace" "align" "allowzero" "and" "asm" "async" "await" "break"
       "callconv" "catch" "comptime" "const" "continue" "defer" "else" "enum"
       "errdefer" "error" "export" "extern" "false" "fn" "for" "if" "inline"
       "linksection" "noalias" "noinline" "nosuspend" "null" "opaque" "or"
       "orelse" "packed" "pub" "resume" "return" "struct" "suspend" "switch"
       "test" "threadlocal" "true" "try" "undefined" "union" "unreachable"
       "usingnamespace" "var" "volatile" "while"))))

(defun gdev-corfu--keywords ()
  "Integra Cape solo in assenza di una scelta esplicita per la modalità."
  (or (when-let* ((result (cape-keyword))) (gdev-corfu--supplement result))
      (when-let* ((cape-keyword-list)
                  ((not (assq major-mode cape-keyword-list)))
                  (words (gdev-corfu--extra-keywords)))
        (let* ((cape-keyword-list (list (cons major-mode words)))
               (result (cape-keyword)))
          (when (eq words gdev-corfu--sql-words)
            (setf (nth 2 result) (completion-table-dynamic #'gdev-corfu--sql-keywords)))
          result))))

(defvar gdev-corfu-eglot-timeout 1.5
  "Secondi di attesa per i suggerimenti automatici di Eglot.")

(defun gdev-corfu--eglot-table (result)
  "Lascia spazio alle fonti locali se la richiesta differita di Eglot fallisce."
  (pcase result
    (`(,beg ,end ,(and table (pred functionp)) . ,props)
     (let (failed)
       (cl-list* beg end
                 (lambda (input pred action)
                   (unless failed
                     (let ((interrupt (and (eq action t) throw-on-input)))
                       ;; Eglot sospende l'interruzione di `while-no-input'.
                       ;; Anche dopo un errore il testo può essere già cambiato.
                       (prog1
                           (condition-case nil
                               (if interrupt
                                   ;; Il processo può restituire il controllo dopo
                                   ;; la scadenza senza aver eseguito il timer.
                                   (let ((deadline (time-add (current-time)
                                                             gdev-corfu-eglot-timeout)))
                                     (with-timeout (gdev-corfu-eglot-timeout (setq failed t) nil)
                                       (let ((reply (funcall table input pred action)))
                                         (if (time-less-p (current-time) deadline)
                                             reply
                                           (setq failed t) nil))))
                                 (funcall table input pred action))
                             (jsonrpc-error (setq failed t) nil))
                         (when (and interrupt (input-pending-p))
                           (throw interrupt t))))))
                 props)))
    (_ result)))

(defun gdev-corfu-local-completion ()
  "Completa il codice senza server anche in un documento appena aperto."
  (if (not (derived-mode-p 'prog-mode 'yaml-mode 'yaml-ts-mode 'toml-mode 'toml-ts-mode
                           'conf-toml-mode 'latex-mode 'gdev-latex-mode 'nxml-mode))
      (cape-dabbrev)
    (if-let* ((keywords
               ;; nXML tratta anche la dichiarazione <!DOCTYPE come stringa.
               (if (and (eq major-mode 'nxml-mode)
                        (eq (nth 8 (syntax-ppss))
                            (save-excursion (skip-syntax-backward "w_") (- (point) 2)))
                        (gdev-corfu--before-symbol ?!))
                   (gdev-corfu--keywords)
                 (cape-wrap-inside-code #'gdev-corfu--keywords))))
        (cape-wrap-super
         (lambda () keywords)
         (lambda ()
           (cape-wrap-predicate
            #'gdev-corfu--identifiers
            (lambda (word)
              ;; Per gli elenchi confrontare il testo esatto. Return può
              ;; essere un identificatore distinto dalla parola return.
              (let ((table (nth 2 keywords)))
                (not (if (functionp table) (test-completion word table)
                       (member word table))))))))
      (gdev-corfu--identifiers))))

(defun gdev-corfu--nonexclusive (result)
  "Lascia proseguire il completamento nei sorgenti shell e Make."
  (if (and (consp result) (derived-mode-p 'sh-mode 'makefile-mode)
           (not (gdev-corfu--before-symbol ?$)))
      (append (take 3 result) '(:exclusive no) (nthcdr 3 result))
    result))

(setq tab-always-indent 'complete
      completion-cycle-threshold 3)

(use-package corfu
  :ensure t
  :hook (emacs-startup . global-corfu-mode)
  :custom
  (corfu-auto t)                        ; compare mentre scrivi
  (corfu-auto-delay 0.15)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  (corfu-preselect 'prompt)             ; RET non inserisce mai per sbaglio
  (corfu-quit-no-match 'separator)
  (corfu-popupinfo-delay '(0.6 . 0.2))
  :config
  (corfu-popupinfo-mode 1)              ; documentazione accanto al riquadro
  (corfu-history-mode 1)                ; prima le scelte frequenti
  (with-eval-after-load 'savehist
    (add-to-list 'savehist-additional-variables 'corfu-history)))

(use-package cape
  :ensure t
  :init
  ;; In coda: le fonti della modalità (Eglot, SLY) vengono sempre prima.
  (add-hook 'completion-at-point-functions #'cape-file 90)
  ;; Le fonti native possono bloccare le parole locali con una lista vuota.
  (with-eval-after-load 'sh-script
    (advice-add 'sh-completion-at-point-function :filter-return #'gdev-corfu--nonexclusive)
    (advice-add 'comint-completion-at-point :filter-return #'gdev-corfu--nonexclusive))
  (with-eval-after-load 'make-mode
    (advice-add 'makefile-completions-at-point :filter-return #'gdev-corfu--nonexclusive))
  ;; Se il server non ha candidati, lascia provare anche le fonti locali.
  (with-eval-after-load 'eglot
    (advice-add 'eglot-completion-at-point :around #'cape-wrap-nonexclusive)
    (advice-add 'eglot-completion-at-point :filter-return #'gdev-corfu--eglot-table))
  ;; Eglot filtra in locale l'elenco che il server dichiara completo e lo
  ;; richiede di nuovo quando è parziale.  `cape-wrap-buster' lo
  ;; svuoterebbe a ogni tasto, con una richiesta sincrona per carattere.
  (add-hook 'completion-at-point-functions #'gdev-corfu-local-completion 95))

;;; config.el ends here
