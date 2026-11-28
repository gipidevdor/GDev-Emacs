;;; distribution-corrections.eld --- Correzioni del riesame globale -*- lisp-data -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(:version 1 :title "Correzioni trasversali della distribuzione dopo riesame critico"
 :type bugfix
 :objective "Correggere tutte le anomalie e i limiti operativi individuati nel riesame globale della revisione 4394028 con prove correnti e senza attribuire approvazioni non eseguite."
 :scope "Policy file sensibili; identità e confini stabili dei percorsi locali; console Jupyter; errori Flymake YAML e Perl; annullamento CLI; profili e launcher; worker Tree-sitter; compatibilità test TTY; cache dei progetti annidati ed estrazione LSP tra versioni Emacs; chiusura cooperativa delle procedure; prestazioni avvio e compilazione; copertura, procedure, ricevute e riproducibilità della distribuzione."
 :requirements ("GDEV-P04" "GDEV-P06" "GDEV-P07" "GDEV-P09" "GDEV-P13" "GDEV-Q01" "GDEV-Q03" "GDEV-Q05" "GDEV-Q06" "GDEV-Q07" "GDEV-Q09" "GDEV-Q10" "GDEV-P19" "GDEV-P20" "GDEV-Q11")
 :inputs ("AGENTS.md" "early-init.el" "init.el" ".gdev-assurance/project.eld" ".github/workflows/ci.yml" ".github/workflows/assurance.yml" "lisp/gdev-lib.el" "lisp/gdev-cli.el" "lisp/gdev-native-check.el" "lisp/gdev-install.el" "lisp/gdev-commands.el" "lisp/gdev-procedures.el" "modules/tools/lsp/gdev-lsp-refactor.el" "test/gdev-project-test.el" "test/gdev-core-paths-test.el" "test/gdev-lsp-refactor-test.el" "modules/tools/jupyter/config.el" "modules/lang/data/config.el" "modules/lang/perl/config.el" "modules/tools/tree-sitter/config.el" "bin/gdev-bench-workbench.el" "bin/gdev-bootstrap-macos" "Brewfile" "test/gdev-coverage.el" "test/gdev-gui-startup-check.el" "test/gdev-gui-startup-test.py" "test/gdev-gui-startup-runner-test.py" "test/gdev-distribution-test.py" "test/gdev-distribution-runner-test.py")
 :prerequisites ("Analisi critica trasversale e sei anomalie riprodotte in isolamento; prove conservate sotto .gdev/assurance/reports/distribution-critical-20261128"
                 "Mandato effettivo dell'utente: «Correggi tutti i punti» e «Usa tutti gli agenti». Decisione della persona, esecutore Codex e tre agenti; approvazione finale e versione di riferimento restano decisioni distinte."
                 "Decisione effettiva successiva della persona: Banco Mac dedicato; CI funzionale con tempi riportati. Codex e gli agenti applicano la scelta conservando il tipo agente; nessuna approvazione finale o scelta del firmatario è attribuita alla persona.")
 :owner "Manutentori di GDev e Codex su mandato dell'utente" :priority must :depends-on nil
 :procedure (:id "GDEV-VERIFY" :version 3) :snippets nil
 :acceptance ("Alias locali di file sensibili esclusi da bozze e backup; errori e file remoti trattati senza bloccare la consultazione"
              "Console distinte per radice e kernel; guasti dei checker distinti da risultato pulito con diagnosi accessibile"
              "Annullamento CLI chiude il figlio; profilo di prova non attiva implicitamente launcher globali; worker rispettano directory isolate"
              "Prove di layout portabili e misure di compilazione e avvio ripetibili entro budget espliciti, senza sopprimere controlli; supporto nativo consegnato prima dell'avvio, primo ridisegno Emacs e successiva validazione AUTO misurati separatamente"
              "Soglie 3/5/3 obbligatorie sul banco Mac dedicato; CI condivisa con controlli funzionali obbligatori, tempi e violazioni conservati e prestazioni non qualificate"
              "Procedura formale collega compilazione nativa, GUI e prestazioni; copertura dichiara perimetro e lacune; distribuzione verifica toolchain e revisioni di aggiornamento"
              "Ricevute e decisioni umane conservano identità e ambito reali; ogni limite esterno residuo è esplicito")
 :artifacts (".gdev/assurance/reports/distribution-verification/result.json" "docs/assicurazione/generati/project.md" ".gdev/assurance/reports/reliability.json")
 :revisions ("GT-0011, 28 novembre 2026: richiesta dell'utente «Correggi tutti i punti», poi «Usa tutti gli agenti». Codex esegue l'autorizzazione allo sviluppo per conto della persona; non registra una revisione umana del risultato. Tre agenti correggono policy e integrazioni in parallelo; il coordinatore cura prestazioni, contratti di distribuzione e verifica integrata."))
