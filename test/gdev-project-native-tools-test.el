;;; gdev-project-native-tools-test.el --- Strumenti fissati e preset -*- lexical-binding: t; -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(require 'ert)
(require 'gdev-modules)
(defvar gdev-cmake-build-directory)
(defvar rmsbolt--default-variables)
(defvar rmsbolt--temp-dir)
(defvar rmsbolt-default-directory)

(defun gdev-test-project-native-tools--load ()
  "Carica il modulo senza installare dipendenze della prova."
  (unless (fboundp 'gdev-cc-check-format-version)
    (let ((use-package-ensure-function #'ignore))
      (load (gdev-module-file :lang 'cc ".el") nil t t))))

(defun gdev-test-project-native-tools--load-build ()
  "Carica il modulo che governa la radice e il contesto CMake."
  (unless (fboundp 'gdev-cmake-compilation-database)
    (load (gdev-module-file :tools 'build ".el") nil t t)))

(ert-deftest gdev-test-project-native-tools-formatter-pin-fails-before-edits ()
  (gdev-test-project-native-tools--load)
  (let* ((root (file-name-as-directory (make-temp-file "gdev-format-pin-" t)))
         (default-directory root) called)
    (unwind-protect
        (progn
          (with-temp-file (expand-file-name ".clang-format-version" root) (insert "21.1.8\n"))
          (cl-letf (((symbol-function 'executable-find) (lambda (_) "/fake/clang-format"))
                    ((symbol-function 'process-file) (lambda (&rest _) (insert "clang-format version 20.1.0") 0))
                    ((symbol-function 'gdev-format-with-program) (lambda (&rest _) (setq called t))))
            (should-error (gdev-cc-clang-format) :type 'user-error)
            (should-not called))
          (cl-letf (((symbol-function 'process-file) (lambda (&rest _) (insert "clang-format version 21.1.8") 0)))
            (should-not (gdev-cc-check-format-version "/fake/formatter"))))
      (delete-directory root t))))

(ert-deftest gdev-test-project-native-tools-formatter-pin-uses-buffer-environment ()
  "Anche il controllo di versione usa l'ambiente del documento."
  (skip-unless (file-executable-p "/bin/sh"))
  (gdev-test-project-native-tools--load)
  (let* ((root (file-name-as-directory (make-temp-file "gdev-format-pin-" t)))
         (program (expand-file-name "clang-format" root)))
    (unwind-protect
        (progn
          (with-temp-file (expand-file-name ".clang-format-version" root)
            (insert "21.1.8\n"))
          (with-temp-file program
            (insert "#!/bin/sh\nprintf 'clang-format version %s\\n' \"${GDEV_TEST_FORMAT_VERSION:-20.1.0}\"\n"))
          (set-file-modes program #o700)
          (with-temp-buffer
            (setq default-directory root)
            (setq-local process-environment (copy-sequence process-environment))
            (setenv "GDEV_TEST_FORMAT_VERSION" "20.1.0")
            (should-error (gdev-cc-check-format-version program) :type 'user-error)
            (setenv "GDEV_TEST_FORMAT_VERSION" "21.1.8")
            (should-not (gdev-cc-check-format-version program))))
      (delete-directory root t))))

(ert-deftest gdev-test-project-native-tools-clangd-follows-selected-database ()
  (skip-unless (executable-find "cmake"))
  (gdev-test-project-native-tools--load)
  (gdev-test-project-native-tools--load-build)
  (let* ((root (file-name-as-directory (make-temp-file "gdev-database-" t)))
         (default-directory root)
         (directory (expand-file-name "build/selected preset/" root)))
    (unwind-protect
        (progn
          (with-temp-file (expand-file-name "CMakeLists.txt" root)
            (insert "cmake_minimum_required(VERSION 3.20)\nproject(Test LANGUAGES NONE)\n"))
          (with-temp-file (expand-file-name "CMakeUserPresets.json" root)
            (insert "{\"version\":3,\"configurePresets\":[{\"name\":\"local\","
                    "\"generator\":\"Unix Makefiles\","
                    "\"binaryDir\":\"${sourceDir}/build/selected preset\"}]}"))
          (should-not (gdev-cc-compilation-database))
          (make-directory directory t)
          (with-temp-file (expand-file-name "compile_commands.json" directory)
            (insert "[]"))
          (should (file-equal-p directory (gdev-cc-compilation-database)))
          (should (member (concat "--compile-commands-dir=" directory) (gdev-cc-clangd-command))))
      (delete-directory root t))))

(ert-deftest gdev-test-project-native-tools-clangd-follows-cmake-without-preset ()
  (skip-unless (executable-find "cmake"))
  (skip-unless (executable-find "c++"))
  (gdev-test-project-native-tools--load)
  (gdev-test-project-native-tools--load-build)
  (let* ((root (file-name-as-directory (file-truename (make-temp-file "gdev-database-" t))))
         (default-directory root)
         (gdev-cmake-build-directory "build con spazi")
         (directory (file-name-as-directory (expand-file-name gdev-cmake-build-directory root)))
         (source (expand-file-name "src/main.cpp" root))
         (process-environment (copy-sequence process-environment))
         buffer)
    (unwind-protect
        (progn
          (setenv "CCACHE_DIR" (expand-file-name "ccache" root))
          (setenv "CCACHE_TEMPDIR" (expand-file-name "ccache/tmp" root))
          (make-directory (expand-file-name "headers" root) t)
          (make-directory (file-name-directory source) t)
          (with-temp-file (expand-file-name "CMakeLists.txt" root)
            (insert "cmake_minimum_required(VERSION 3.20)\nproject(Test LANGUAGES CXX)\n"
                    "enable_testing()\nadd_subdirectory(src)\n"))
          (with-temp-file (expand-file-name "src/CMakeLists.txt" root)
            (insert "add_executable(sample main.cpp)\n"
                    "target_include_directories(sample PRIVATE ../headers)\n"
                    "add_test(NAME sample COMMAND sample)\n"))
          (with-temp-file (expand-file-name "headers/answer.hpp" root)
            (insert "const int answer = 42;\n"))
          (with-temp-file source
            (insert "#include \"answer.hpp\"\nint main() { return answer == 42 ? 0 : 1; }\n"))
          (with-temp-buffer
            (let ((status (call-process-shell-command (gdev-build--command 'test root) nil t)))
              (ert-info ((buffer-string))
                (should (eql status 0))))
            (should (string-match-p "100% tests passed" (buffer-string))))
          (setq buffer (find-file-noselect source))
          (cl-letf (((symbol-function 'gdev-workspace-directory) (lambda (&rest _) root)))
            (with-current-buffer buffer
              (let ((flag (concat "--compile-commands-dir=" directory)))
                (should (equal (gdev-cc-compilation-database) directory))
                (should (member flag (gdev-cc-clangd-command)))
                (when (gdev-cc-clangd-available-p)
                  (with-temp-buffer
                    (let ((status (call-process (gdev-cc-clangd-executable) nil '(t t) nil
                                                (concat "--check=" source) "--log=error" flag)))
                      (ert-info ((buffer-string))
                        (should (eql status 0))))))))))
      (when (buffer-live-p buffer)
        (kill-buffer buffer))
      (delete-directory root t))))

(ert-deftest gdev-test-project-native-tools-clangd-follows-declared-cmake-preset ()
  "Il profilo dichiarato sceglie l'albero anche con più preset disponibili."
  (skip-unless (executable-find "cmake"))
  (gdev-test-project-native-tools--load)
  (gdev-test-project-native-tools--load-build)
  (let* ((root (file-name-as-directory (file-truename (make-temp-file "gdev-preset-profile-" t))))
         (default-directory root)
         (gdev-launch--project-profiles (make-hash-table :test #'equal))
         (gdev-launch--native-profiles (make-hash-table :test #'equal))
         (selected (expand-file-name "build/profile/" root))
         (other (expand-file-name "build/other/" root)))
    (unwind-protect
        (progn
          (with-temp-file (expand-file-name "CMakeLists.txt" root)
            (insert "cmake_minimum_required(VERSION 3.20)\nproject(Test LANGUAGES NONE)\n"))
          (with-temp-file (expand-file-name "CMakePresets.json" root)
            (insert "{\"version\":3,\"configurePresets\":["
                    "{\"name\":\"other\",\"generator\":\"Unix Makefiles\","
                    "\"binaryDir\":\"${sourceDir}/build/other\"},"
                    "{\"name\":\"profile\",\"generator\":\"Unix Makefiles\","
                    "\"binaryDir\":\"${sourceDir}/build/profile\"}]}"))
          (make-directory other t)
          (with-temp-file (expand-file-name "compile_commands.json" other) (insert "[]"))
          (gdev-build--put :configure-preset "other" root)
          (dolist (argv '(("cmake" "--preset" "profile") ("cmake" "--preset=profile")))
            (with-temp-file (expand-file-name ".gdev-project.eld" root)
              (prin1 `(:version 1 :default "Prova" :profiles (("Prova" :configure ,argv)))
                     (current-buffer)))
            (should (equal (gdev-launch-refresh-native-profile root) root))
            (should-not (gdev-cc-compilation-database)))
          (make-directory selected t)
          (with-temp-file (expand-file-name "compile_commands.json" selected) (insert "[]"))
          (should (equal (gdev-cc-compilation-database) selected))
          (should (member (concat "--compile-commands-dir=" selected) (gdev-cc-clangd-command))))
      (delete-directory root t))))

(ert-deftest gdev-test-project-native-tools-cmake-keeps-preset-options ()
  "CMake e CTest applicano le opzioni pubbliche o locali del preset scelto."
  (gdev-test-project-native-tools--load-build)
  (cl-letf (((symbol-function 'num-processors) (lambda () 8)))
    (let ((context '(:directory "/tmp/albero locale/" :build "locale" :test "locale"
                     :test-configuration "Debug")))
      (should (equal (gdev-cmake-build-command nil context) "cmake --build --preset locale"))
      (should (equal (gdev-cmake-test-command context) "ctest --preset locale")))
    (let ((context '(:directory "/tmp/albero locale/" :type "Debug")))
      (should (string-suffix-p "--config Debug --parallel 8" (gdev-cmake-build-command nil context)))
      (should (string-prefix-p "ctest --output-on-failure -j 8 --test-dir "
                               (gdev-cmake-test-command context))))))

(ert-deftest gdev-test-project-native-tools-bear-preserves-up-to-date-commands ()
  (dolist (tool '("bear" "make" "c++"))
    (skip-unless (executable-find tool)))
  (gdev-test-project-native-tools--load)
  (gdev-test-project-native-tools--load-build)
  (let* ((outer (file-name-as-directory (make-temp-file "gdev-bear-" t)))
         (root (file-name-as-directory (expand-file-name "cpp" outer)))
         (default-directory root)
         (database (expand-file-name "compile_commands.json" root))
         source output process initial)
    (unwind-protect
        (progn
          (make-directory (expand-file-name "src" root) t)
          (with-temp-file (expand-file-name "Makefile" root)
            (insert "main: src/main.cpp\n\tc++ src/main.cpp -o main\n"))
          (with-temp-file (expand-file-name "src/main.cpp" root)
            (insert "int main() { return 0; }\n"))
          (setq source (find-file-noselect (expand-file-name "src/main.cpp" root)))
          (cl-letf (((symbol-function 'gdev-workspace-directory) (lambda (&rest _) outer)))
            (dotimes (_ 2)
              (setq process nil)
              (with-current-buffer source
                (let ((compilation-start-hook
                       (cons (lambda (started) (setq process started)) compilation-start-hook)))
                  (setq output (call-interactively #'gdev-cc-generate-compile-commands))))
              (should (processp process))
              (let ((deadline (+ (float-time) 20)))
                (while (and (process-live-p process) (< (float-time) deadline))
                  (accept-process-output process 0.1)))
              (ert-info ((with-current-buffer output (buffer-string)))
                (should (eq (process-status process) 'exit))
                (should (zerop (process-exit-status process))))
              (with-temp-buffer
                (insert-file-contents database)
                (let ((entries (json-parse-buffer :array-type 'list :object-type 'alist)))
                  (should (equal (mapcar (lambda (entry) (file-name-nondirectory (alist-get 'file entry)))
                                         entries)
                                 '("main.cpp")))
                  (if initial
                      (should (equal entries initial))
                    (setq initial entries)))))))
      (when (and process (process-live-p process))
        (delete-process process))
      (dolist (buffer (list source output))
        (when (buffer-live-p buffer)
          (kill-buffer buffer)))
      (delete-directory outer t))))

(ert-deftest gdev-test-project-native-tools-rmsbolt-follows-cmake-database ()
  (skip-unless (executable-find "c++"))
  (gdev-test-project-native-tools--load)
  (gdev-test-project-native-tools--load-build)
  (require 'rmsbolt)
  (let* ((root (file-name-as-directory (make-temp-file "gdev-rmsbolt-cmake-" t)))
         (default-directory root)
         (gdev-cmake-build-directory "build con spazi")
         (directory (file-name-as-directory (expand-file-name gdev-cmake-build-directory root)))
         (database (expand-file-name "compile_commands.json" directory))
         (source (expand-file-name "file con spazi.cpp" root))
         (rmsbolt--temp-dir (expand-file-name "assembly" root))
         (relative-source "../file con spazi.cpp")
         (arguments (list (executable-find "c++") "-I" "../header con spazi" "-Werror"
                          "-MD" "-MF" "dipendenze originali.d"
                          "-c" relative-source "-o" "oggetto originale.o"))
         buffer)
    (unwind-protect
        (progn
          (dolist (folder (list directory rmsbolt--temp-dir (expand-file-name "header con spazi" root)))
            (make-directory folder t))
          (with-temp-file (expand-file-name "CMakeLists.txt" root)
            (insert "project(GDev LANGUAGES CXX)\n"))
          (with-temp-file (expand-file-name "header con spazi/answer.hpp" root)
            (insert "const int answer = 42;\n"))
          (with-temp-file source
            (insert "#include \"answer.hpp\"\nint main() { return answer; }\n"))
          (setq buffer (find-file-noselect source))
          (dolist (form (list (cons :arguments (vconcat arguments))
                              (cons :command (mapconcat #'shell-quote-argument arguments " "))))
            (with-temp-file database
              (insert (json-serialize
                       (vector (list :directory directory :file relative-source (car form) (cdr form))))))
            (with-current-buffer buffer
              (rmsbolt--parse-options)
              (let ((command (rmsbolt--c-compile-cmd :src-buffer buffer))
                    (output (rmsbolt-output-filename buffer)))
                (should (file-equal-p rmsbolt-default-directory directory))
                (should (string-prefix-p (file-name-as-directory rmsbolt--temp-dir) output))
                (let ((default-directory rmsbolt-default-directory))
                  (with-temp-buffer
                    (let ((status (call-process-shell-command command nil '(t t))))
                      (ert-info ((buffer-string))
                        (should (eql status 0))))))
                (should (file-regular-p output))
                (delete-file output))
              (dolist (variable rmsbolt--default-variables)
                (set variable nil))
              (setq rmsbolt--default-variables nil)))
          (should-not (file-exists-p (expand-file-name "dipendenze originali.d" directory)))
          (should-not (file-exists-p (expand-file-name "oggetto originale.o" directory))))
      (when (buffer-live-p buffer)
        (kill-buffer buffer))
      (delete-directory root t))))

(provide 'gdev-project-native-tools-test)
