;;; gdev-project-types.el --- Riconoscimento dei progetti distribuiti -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Giacomo Picchiarelli
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Le preferenze e i comandi dei linguaggi riconoscono gli stessi manifesti
;; anche prima di aprire il primo documento di quel linguaggio.

;;; Code:

(require 'gdev-lib)
(require 'gdev-handlers)
(autoload 'gdev-xcode-container "gdev-xcode")
(declare-function gdev-workspace-directory "gdev-workspace-roots" (&optional directory frame))
(defvar gdev-project-language-markers)
(defvar gdev-auto-modules-catalogue)

(defun gdev-go-project-p (root)
  "Indica se ROOT contiene go.mod."
  (gdev-project-file-exists-p root "go.mod"))

(defun gdev-rust-project-p (root)
  "Indica se ROOT contiene Cargo.toml."
  (gdev-project-file-exists-p root "Cargo.toml"))

(defconst gdev-java-gradle-files '("build.gradle" "build.gradle.kts" "settings.gradle" "settings.gradle.kts"))

(defun gdev-java-build-program (root)
  "Restituisci il programma Maven o Gradle scelto per ROOT, senza avviarlo."
  (let* ((maven (gdev-project-file-exists-p root "pom.xml"))
         (wrapper (if maven "mvnw" "gradlew"))
         (path (expand-file-name wrapper root)))
    (cond ((and (file-regular-p path) (file-executable-p path)) (concat "./" wrapper))
          (maven "mvn")
          (t "gradle"))))

(defun gdev-java-project-p (root)
  "Indica se ROOT contiene un progetto Maven o Gradle."
  (apply #'gdev-project-file-exists-p root "pom.xml" gdev-java-gradle-files))

(defun gdev-csharp--files (root suffix)
  "Elenca i file con SUFFIX per i progetti .NET in ROOT."
  (directory-files root nil (concat "\\." suffix "\\'")))

(defun gdev-csharp-project-p (root)
  "Indica se ROOT contiene una soluzione o un progetto .NET."
  (gdev-csharp--files root "\\(?:slnx?\\|csproj\\)"))

(defun gdev-zig-project-p (root)
  "Indica se ROOT contiene build.zig."
  (gdev-project-file-exists-p root "build.zig"))

(defun gdev-swift-project-p (root)
  "Indica se ROOT contiene Package.swift."
  (gdev-project-file-exists-p root "Package.swift"))

(defconst gdev-python-project-files
  '("pyproject.toml" "setup.py" "setup.cfg" "pytest.ini" "requirements.txt" "Pipfile")
  "File che identificano la cartella di un progetto Python.")

(defconst gdev-article--marker ".gdev-article")
(defconst gdev-latex--marker ".gdev-latex")
(defconst gdev-project-operations-file ".gdev-project.eld"
  "File di dati con le operazioni condivise del progetto.")

(defconst gdev-project-build-file-markers
  `((cmake "CMakeLists.txt") (meson "meson.build")
    (perl-build "Build.PL") (perl-make "Makefile.PL")
    (deno "deno.json" "deno.jsonc")
    (make "GNUmakefile" "Makefile" "makefile")
    (ninja "build.ninja") (node "package.json")
    (python ,@gdev-python-project-files))
  "Manifesti dei motori distribuiti, in ordine di precedenza.
Il catalogo è condiviso dal riconoscimento e dalla ricerca delle radici.")

(defun gdev-project-javascript-runtime (root)
  "Restituisci il motore JavaScript dichiarato in ROOT, oppure nil.
I manifesti Deno prevalgono su package.json. La scelta non dipende dagli
eseguibili installati: un motore mancante va preparato, non sostituito."
  (cond ((gdev-project-file-exists-p root "deno.json" "deno.jsonc") 'deno)
        ((gdev-project-file-exists-p root "package.json") 'node)))

(defun gdev-project-javascript-root (directory boundary)
  "Trova il pacchetto JavaScript sopra DIRECTORY, entro BOUNDARY.
Senza un manifesto annidato conserva BOUNDARY. Non interroga host remoti."
  (let ((candidate
         (unless (or (file-remote-p directory) (file-remote-p boundary))
           (locate-dominating-file directory #'gdev-project-javascript-runtime))))
    (if (and candidate (or (equal candidate boundary) (gdev-file-in-directory-p candidate boundary)))
        (file-name-as-directory (expand-file-name candidate))
      boundary)))

(defun gdev-project-language-provider (root)
  "Restituisci il linguaggio operativo di ROOT, registrato o automatico.
I marcatori delle preferenze possono riguardare anche moduli non attivati.
Radice, pannello e avvio devono scegliere lo stesso fornitore."
  (require 'gdev-auto-modules)
  (or (car (gdev-language-entry root))
      (cl-loop for (name marker) in gdev-project-language-markers
               when (and (assq name gdev-auto-modules-catalogue)
                         (not (assq name gdev-project-languages))
                         (funcall marker root))
               return name)))

(defun gdev-project-build-provider (root)
  "Riconosci il motore operativo di ROOT rispettando le scelte del profilo."
  (require 'gdev-auto-modules)
  (gdev-project-build-system root (assq 'python gdev-auto-modules-catalogue)))

(defun gdev-project-build-marked-p (root)
  "Indica se ROOT dichiara un sistema di progetto conosciuto.
Non richiede un repository Git o il caricamento del linguaggio."
  (and (file-directory-p root)
       (or (file-regular-p (expand-file-name gdev-project-operations-file root))
           (gdev-project-build-provider root)
           (gdev-project-language-provider root))))

(defun gdev-project-operation-root (directory &optional boundary)
  "Trova il progetto operativo di DIRECTORY nel limite BOUNDARY.
Una radice dichiarata prevale sui sottoalberi. Dentro un repository il
primo sottoprogetto completo racchiude i file di supporto del suo motore.
Senza repository cerca il manifesto più vicino, come una cartella aperta."
  (let* ((directory (file-name-as-directory (expand-file-name directory)))
         (boundary (and boundary (file-name-as-directory (expand-file-name boundary)))))
    (if (and boundary (string-prefix-p boundary directory)
             (gdev-project-build-marked-p boundary))
        boundary
      (let ((current directory) found)
        (while (and current (or (not boundary) (string-prefix-p boundary current)))
          (when (gdev-project-build-marked-p current)
            (setq found current)
            (unless boundary (setq current nil)))
          (when current
            (setq current (unless (or (equal current boundary)
                                     (equal current (file-name-directory (directory-file-name current))))
                            (file-name-directory (directory-file-name current))))))
        (or found boundary directory)))))

(defvar-local gdev-project--observation nil
  "Ultima osservazione del documento (DIRECTORY SPAZIO CONFINE RADICE).")

(defun gdev-project-operation-observation (directory workspace)
  "Leggi (CONFINE RADICE) di DIRECTORY solo se lo spazio WORKSPACE coincide."
  (when (and (equal directory (car gdev-project--observation))
             (equal workspace (cadr gdev-project--observation)))
    (cddr gdev-project--observation)))

(defun gdev-project--workspace-limit (directory workspace)
  "Trova il confine di WORKSPACE usando lo stesso percorso di DIRECTORY."
  (cond
   ((not workspace) nil)
   ((string-prefix-p workspace directory) workspace)
   ((not (file-remote-p directory))
    ;; Una cartella aperta è registrata con il nome canonico. Conserva
    ;; invece il percorso del documento durante la risalita dei manifesti.
    (let* ((real (file-truename directory))
           (root (gdev-workspace-directory real))
           (current directory)
           parent)
      (when (and root (not (file-remote-p root))
                 (string-prefix-p (setq root (file-truename root)) real))
        (while (and (not (equal real root))
                    (setq parent (file-name-directory (directory-file-name current)))
                    (not (equal current parent))
                    (string-prefix-p root (setq real (file-truename parent))))
          (setq current parent))
        current)))))

(defun gdev-project-operation-boundary (directory &optional cached)
  "Trova il confine più vicino a DIRECTORY fra progetto e spazio.
Con CACHED consulta solo il documento e lo spazio, senza interrogare project.el."
  (let* ((override (bound-and-true-p project-current-directory-override))
         (workspace (and (fboundp 'gdev-workspace-directory)
                         (gdev-workspace-directory directory))))
    (cond ((and override (equal directory (file-name-as-directory (expand-file-name override)))) directory)
          ((equal workspace directory) workspace)
          (cached (or (car (gdev-project-operation-observation directory workspace))
                      (and workspace (string-prefix-p workspace directory) workspace)))
          (t
           (let ((limit (gdev-project--workspace-limit directory workspace))
                 (project (gdev-project-detected-root directory)))
             (if (and limit (or (not project) (string-prefix-p project limit)
                                (not (string-prefix-p project directory))))
                 limit
               project))))))

(defvar gdev-project--resolving-language nil
  "Coppia (DIRECTORY . CONFINE) durante la risoluzione della radice del linguaggio.")

(defun gdev-project-operation-context-root (&optional directory boundary personal)
  "Risolvi il contesto operativo di DIRECTORY rispettando BOUNDARY.
Per il documento corrente, il manifesto del linguaggio può individuare
un sottoprogetto. Una cartella scelta esplicitamente resta prioritaria.
Ammetti la cartella personale PERSONAL entro il progetto rilevato o in
assenza di un progetto riconoscibile."
  (let* ((directory (file-name-as-directory (expand-file-name (or directory (gdev-default-directory)))))
         (limit (or boundary (gdev-project-operation-boundary directory)))
         (resolver (and (not boundary) (not gdev-project--resolving-language)
                        (not (bound-and-true-p project-current-directory-override))
                        (equal directory default-directory)
                        (gdev-handler :build-root)))
         (detected (or (when resolver
                         (let ((gdev-project--resolving-language (cons directory limit)))
                           (funcall resolver)))
                       (gdev-project-operation-root directory limit)))
         (root (if (and personal (string-prefix-p personal directory)
                        (or (string-prefix-p detected personal)
                            (and (not limit) (equal directory detected)
                                 (not (gdev-project-build-marked-p directory)))))
                   personal
                 detected)))
    (when (and (equal directory default-directory) (not boundary)
               (not (bound-and-true-p project-current-directory-override)))
      (setq gdev-project--observation
            (list directory (and (fboundp 'gdev-workspace-directory)
                                 (gdev-workspace-directory directory))
                  limit root)))
    root))

(defun gdev-project-language-root (directory marker)
  "Cerca MARKER da DIRECTORY entro i confini del progetto o dello spazio."
  (let* ((directory (file-name-as-directory (expand-file-name directory)))
         (boundary (if (equal directory (car gdev-project--resolving-language))
                       (cdr gdev-project--resolving-language)
                     (gdev-project-operation-boundary directory)))
         (candidate directory))
    (while (and marker candidate (not (funcall marker candidate)))
      (setq candidate (unless (or (equal candidate boundary)
                                  (equal candidate (file-name-directory (directory-file-name candidate))))
                        (file-name-directory (directory-file-name candidate)))))
    (or (and marker candidate)
        (and (file-remote-p directory) (or boundary directory))
        (gdev-project-operation-root directory boundary))))

(defvar gdev-writing--project-markers
  `((gdev-article . ,gdev-article--marker) (gdev-latex . ,gdev-latex--marker))
  "Associa il tipo di progetto di scrittura al file che ne indica la radice.")

(defun gdev-project-build-system (root python)
  "Riconosci il sistema in ROOT, incluso Python quando PYTHON è attivo."
  (let ((entry (seq-find (lambda (candidate)
                           (and (or python (not (eq (car candidate) 'python)))
                                (apply #'gdev-project-file-exists-p root (cdr candidate))))
                         gdev-project-build-file-markers)))
    (cond ((memq (car entry) '(cmake meson)) (car entry))
        ((gdev-xcode-container root) 'xcode)
        ((and entry (not (eq (car entry) 'python))) (car entry))
        ((directory-files root nil "\\.asd\\'" t 1) 'asdf)
        ((and (file-directory-p (expand-file-name "t" root))
              (file-directory-p (expand-file-name "lib" root)))
         'perl-prove)
        ((and python entry) 'python))))

(defconst gdev-project-language-markers
  '((rust gdev-rust-project-p) (go gdev-go-project-p) (swift gdev-swift-project-p)
    (zig gdev-zig-project-p) (java gdev-java-project-p) (csharp gdev-csharp-project-p)))

(provide 'gdev-project-types)
;;; gdev-project-types.el ends here
