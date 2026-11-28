;;; gdev-file-scope-test.el --- Identità dei file e confini stabili -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'gdev-file-scope)

(defmacro gdev-test-file-scope--with-root (&rest body)
  "Esegui BODY con una directory temporanea canonica in `root'."
  (declare (indent 0) (debug t))
  `(let ((root (file-name-as-directory (file-truename (make-temp-file "gdev-file-scope-" t)))))
     (unwind-protect (progn ,@body) (delete-directory root t))))

(ert-deftest gdev-test-file-scope-boundaries-and-future-files ()
  (gdev-test-file-scope--with-root
    (let ((inside (expand-file-name "project/" root))
          (collision (expand-file-name "project-other/" root)))
      (make-directory inside)
      (make-directory collision)
      (should (gdev-file-in-directory-p inside inside))
      (should (gdev-file-in-directory-p (directory-file-name inside) inside))
      (should (gdev-file-in-directory-p (expand-file-name "future/leaf.el" inside) inside))
      (should-not (gdev-file-in-directory-p collision inside))
      (should-not (gdev-file-in-directory-p (expand-file-name "../outside.el" inside) inside))
      (should-not (gdev-file-in-directory-p inside (expand-file-name "missing/" root)))
      (write-region "file" nil (expand-file-name "regular" root) nil 'silent)
      (should-not (gdev-file-in-directory-p inside (expand-file-name "regular" root))))))

(ert-deftest gdev-test-file-scope-symlinks-and-hardlinks ()
  (gdev-test-file-scope--with-root
    (let* ((inside (expand-file-name "inside/" root))
           (outside (expand-file-name "outside/" root))
           (file (expand-file-name "original" inside))
           (hardlink (expand-file-name "hardlink" outside))
           (alias (expand-file-name "alias" root)))
      (make-directory inside)
      (make-directory outside)
      (write-region "data" nil file nil 'silent)
      (add-name-to-file file hardlink)
      (make-symbolic-link inside alias)
      (make-symbolic-link outside (expand-file-name "escape" inside))
      (make-symbolic-link (expand-file-name "missing/" outside) (expand-file-name "broken" inside))
      (should (gdev-file-equal-p file hardlink))
      (should (gdev-file-equal-p inside alias))
      (should (gdev-file-in-directory-p (expand-file-name "future/leaf" alias) inside))
      (should (gdev-file-in-directory-p file alias))
      (should-not (gdev-file-in-directory-p hardlink inside))
      (should-not (gdev-file-in-directory-p (expand-file-name "escape/future" inside) inside))
      (should-not (gdev-file-in-directory-p (expand-file-name "broken/future" inside) inside))
      (should-not (gdev-file-equal-p file (expand-file-name "missing" inside)))
      (should-not (gdev-file-equal-p (expand-file-name "missing" inside)
                                     (expand-file-name "missing" inside))))))

(ert-deftest gdev-test-file-scope-case-aliases-use-real-filesystem-identity ()
  (gdev-test-file-scope--with-root
    (let ((directory (expand-file-name "MixedCase/" root))
          (alias (expand-file-name "mixedcase/" root)))
      (make-directory directory)
      (if (file-name-case-insensitive-p directory)
          (progn
            (should (gdev-file-equal-p directory alias))
            (should (gdev-file-in-directory-p (expand-file-name "new" alias) directory)))
        (make-directory alias)
        (should-not (gdev-file-equal-p directory alias))
        (should-not (gdev-file-in-directory-p (expand-file-name "new" alias) directory))))))

(ert-deftest gdev-test-file-scope-real-metadata-churn-keeps-directory-identity ()
  "La creazione reale di una voce tra i due stat conserva l'identità."
  (gdev-test-file-scope--with-root
    (dolist (operation '(gdev-file-equal-p gdev-file-in-directory-p))
      (let ((original (symbol-function 'gdev-file-scope--identity))
            (before (file-attributes root))
            (entry (make-temp-name (expand-file-name "new-entry-" root)))
            changed)
        (cl-letf (((symbol-function 'gdev-file-scope--identity)
                   (lambda (file)
                     (let ((identity (funcall original file)))
                       (unless changed
                         (setq changed t)
                         (write-region "real directory mutation" nil entry nil 'silent))
                       identity))))
          (should (funcall operation root root)))
        (should changed)
        (let ((after (file-attributes root)))
          (should-not (equal before after))
          (should (equal (file-attribute-inode-number before) (file-attribute-inode-number after)))
          (should (equal (file-attribute-device-number before) (file-attribute-device-number after))))))))

(ert-deftest gdev-test-file-scope-unicode-aliases-preserve-physical-boundaries ()
  (gdev-test-file-scope--with-root
    (let* ((nfc (expand-file-name "caf\u00e9/" root))
           (nfd (expand-file-name "cafe\u0301/" root))
           (signers (expand-file-name "allowed_signers" nfd)))
      (make-directory nfc)
      (if (file-directory-p nfd)
          (progn
            (should (gdev-file-equal-p nfc nfd))
            (should (gdev-file-in-directory-p nfd nfc))
            (should (gdev-file-in-directory-p (expand-file-name "future/deep" nfd) nfc))
            (require 'gdev-cli)
            (write-region "fake signer" nil signers nil 'silent)
            (let ((gdev-config-directory nfc))
              (cl-letf (((symbol-function 'gdev-cli--git-setting)
                         (lambda (name) (pcase name
                                          ("gdev.assuranceSigners" signers)
                                          ("gdev.assuranceRepository" "fixture")))))
                (should-error (gdev-cli--reference-trust) :type 'user-error))))
        (make-directory nfd)
        (should-not (gdev-file-equal-p nfc nfd))
        (should-not (gdev-file-in-directory-p (expand-file-name "future" nfd) nfc))))))

(ert-deftest gdev-test-file-scope-cannot-mistake-missing-identity-for-outside ()
  (gdev-test-file-scope--with-root
    (cl-letf (((symbol-function 'gdev-file-scope--identity) (lambda (_) nil)))
      (should-not (gdev-file-equal-p root root))
      (should-error (gdev-file-in-directory-p (expand-file-name "future" root) root) :type 'file-error))
    (cl-letf (((symbol-function 'gdev-file-scope--identity)
               (lambda (_) (signal 'file-error '("I/O indisponibile")))))
      (should-error (gdev-file-in-directory-p root root) :type 'file-error))))

(defun gdev-test-file-scope--handler (operation &rest arguments)
  "Restituisci OPERATION e ARGUMENTS per verificare il protocollo gestori."
  (cons operation arguments))

(ert-deftest gdev-test-file-scope-delegates-file-handlers ()
  (let* ((file-name-handler-alist '(("\\`/gdev-scope-handler:" . gdev-test-file-scope--handler)))
         (first "/gdev-scope-handler:first") (second "/gdev-scope-handler:second"))
    (should (equal (gdev-file-equal-p first second) (list 'file-equal-p first second)))
    (should (equal (gdev-file-in-directory-p first second) (list 'file-in-directory-p first second)))
    (should (equal (gdev-file-equal-p "/local" second) (list 'file-equal-p "/local" second)))))

(ert-deftest gdev-test-file-scope-delegates-remote-operations ()
  (cl-letf (((symbol-function 'file-remote-p) (lambda (file) (and (equal file "/remote") "remote")))
            ((symbol-function 'file-equal-p) (lambda (&rest args) (cons 'equal args)))
            ((symbol-function 'file-in-directory-p) (lambda (&rest args) (cons 'inside args))))
    (should (equal (gdev-file-equal-p "/remote" "/local") '(equal "/remote" "/local")))
    (should (equal (gdev-file-in-directory-p "/local" "/remote") '(inside "/local" "/remote")))))

(ert-deftest gdev-test-file-scope-reference-signers-remain-external-during-churn ()
  (require 'gdev-cli)
  (gdev-test-file-scope--with-root
    (let* ((gdev-config-directory root)
           (signers (expand-file-name "allowed_signers" root))
           (original (symbol-function 'gdev-file-scope--identity))
           changed)
      (write-region "fake signer" nil signers nil 'silent)
      (cl-letf (((symbol-function 'gdev-cli--git-setting)
                 (lambda (name) (pcase name
                                  ("gdev.assuranceSigners" signers)
                                  ("gdev.assuranceRepository" "fixture"))))
                ((symbol-function 'gdev-file-scope--identity)
                 (lambda (file)
                   (let ((identity (funcall original file)))
                     (unless changed
                       (setq changed t)
                       (write-region "churn" nil (expand-file-name "new-entry" root) nil 'silent))
                     identity))))
        (should-error (gdev-cli--reference-trust) :type 'user-error)
        (should changed)))))

(ert-deftest gdev-test-file-scope-startup-check-loads-without-core-or-search-path ()
  "L'ingresso puro distingue la radice corretta senza richiedere l'UI."
  (gdev-test-file-scope--with-root
    (let* ((checkout (file-truename gdev-config-directory))
           (program (expand-file-name invocation-name invocation-directory))
           (form
            `(progn
               (load ,(expand-file-name "bin/gdev-startup-check.el" checkout) nil t t)
               (unless (and (featurep 'gdev-file-scope) (not (featurep 'gdev-lib)))
                 (error "Il controllo puro richiede altri moduli"))
               (setq gdev-config-directory ,checkout)
               (unless (equal (alist-get 'reason (gdev-startup-check-inspect))
                              "Il nucleo GDev non è attivo")
                 (error "Radice valida rifiutata: %S" (gdev-startup-check-inspect)))
               (setq gdev-config-directory ,root)
               (unless (equal (alist-get 'reason (gdev-startup-check-inspect))
                              "Emacs non ha caricato il checkout GDev richiesto")
                 (error "Radice diversa accettata")))))
      (with-temp-buffer
        (let ((status (call-process program nil t nil "--batch" "-Q"
                                    (concat "--init-directory=" root)
                                    "--eval" (prin1-to-string form))))
          (ert-info ((buffer-string)) (should (eql status 0))))))))

;;; gdev-file-scope-test.el ends here
