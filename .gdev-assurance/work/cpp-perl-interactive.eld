;;; cpp-perl-interactive.eld --- Sviluppo interattivo in C++ e Perl -*- lisp-data -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(:version 1 :title "Comandi nativi e sviluppo interattivo per C++ e Perl"
 :type bugfix
 :objective "Correggere i flussi riprodotti in C++ e Perl e rendere coerente la valutazione interattiva in Common Lisp."
 :scope "Azioni sul simbolo e sul documento, interoperabilità con Emacs, operazioni di progetto C++ e Perl, valutazione Common Lisp."
 :requirements ("GDEV-P07" "GDEV-P14" "GDEV-P18")
 :inputs ("docs/workflows.md" "docs/operazioni-progetto.md" "docs/interfaccia.md"
          "lisp/gdev-lib.el" "lisp/gdev-commands.el" "lisp/gdev-handlers.el" "modules/lang/cc/config.el"
          "modules/lang/perl/config.el" "modules/lang/common-lisp/config.el"
          "modules/tools/build/config.el" "modules/tools/debugger/config.el" "modules/tools/eval/config.el"
          "modules/completion/vertico/config.el" "modules/ui/workbench/gdev-command-sidebar.el"
          "modules/ui/workbench/gdev-context.el" "modules/ui/workbench/gdev-layout.el"
          "vendor/elpa/rmsbolt-20250325.50/rmsbolt.el"
          "test/gdev-test.el" "test/gdev-ui-contract-test.el" "test/gdev-perl-gud-test.el"
          "test/gdev-command-sidebar-test.el"
          "test/gdev-cmake-test.el"
          "test/gdev-project-operations-test.el" "test/gdev-project-native-tools-test.el")
 :prerequisites ("Prove su progetti e profili isolati con gli strumenti installati"
                 "Analisi iniziale: azioni sul simbolo con ingressi divergenti, azione esplicita di display-buffer ignorata dal Workbench e valutazione Lisp più ampia di quella dichiarata"
                 "Perl: riprodotto il falso successo del controllo sintattico dei moduli senza Makefile e la radice errata dai sorgenti annidati"
                 "C++: riprodotto il mancato uso del database CMake, anche con preset dichiarato nel profilo di GlifiStore")
 :owner "Manutentori GDev, esecuzione Codex" :priority must :depends-on nil
 :procedure (:id "GDEV-VERIFY" :version 3) :snippets nil
 :acceptance ("Azioni contestuali con bersaglio e disponibilità coerenti, rispettando le API native"
              "Le operazioni applicano radice e strumenti del progetto e propagano gli errori effettivi"
              "clangd e disassemblato leggono il database CMake attivo. Un aggiornamento incrementale con Bear conserva le voci dei sorgenti invariati"
              "I preset CMake pubblici o locali determinano parallelismo e opzioni CTest anche in modalità automatica"
              "La valutazione interattiva in Common Lisp segue l'unità dichiarata e rispetta la selezione"
              "Il manifesto di GlifiStore è provato con configurazione, compilazione, CTest, clangd e LLDB-DAP in copia isolata"
              "Le regressioni sono esercitate da entrate reali e i limiti delle prove sono registrati")
 :artifacts ("docs/assicurazione/generati/project.md" ".gdev/assurance/reports/reliability.json"
             ".gdev/assurance/reports/distribution-verification/result.json")
 :revisions ("GT-0012: «Correggi tutto» sul perimetro C++ e Perl indicato dalla persona; Common Lisp per la valutazione. Codex registra ed esegue il mandato di sviluppo. Le decisioni successive seguono il ciclo formale."
             "La persona indica GlifiStore per la prova e chiede il file di progetto. Codex consegna il manifesto operativo nel progetto esterno e lo prova su una copia isolata."
             "La persona precisa di rispettare le configurazioni esistenti. Codex allinea il manifesto ai preset e agli script di GlifiStore e corregge le opzioni aggiunte dal percorso automatico."))
