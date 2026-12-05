;;; source-cleanup.eld --- Pulizia e affidabilità dei sorgenti GDev -*- lisp-data -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(:version 1
 :title "Pulizia e affidabilità dei sorgenti GDev"
 :type refactor
 :objective "Rimuovere il bytecode accumulato dalla copia di lavoro e semplificare i percorsi interni in cui il riesame rileva difetti o responsabilità duplicate."
 :scope "Nucleo Lisp, moduli, CLI e strumenti di verifica della distribuzione. Conservare le configurazioni e le entrate esistenti."
 :requirements ("GDEV-Q01" "GDEV-Q03" "GDEV-Q05" "GDEV-P14" "GDEV-P18" "GDEV-Q10" "GDEV-Q11")
 :inputs ("AGENTS.md" "docs/configurazione.md"
          "lisp/gdev-auto-modules.el" "lisp/gdev-cli.el" "lisp/gdev-scoped-options.el"
          "lisp/gdev-session-db.el" "modules/editor/format/config.el"
          "modules/lang/cc/config.el" "modules/lang/perl/config.el"
          "modules/tools/build/config.el" "bin/gdev-toolchain-lock.py"
          "test/gdev-auto-modules-test.el" "test/gdev-state-db-test.el"
          "test/gdev-format-test.el" "test/gdev-project-native-tools-test.el"
          "test/gdev-tools-test.el" "test/gdev-cli-contract-test.py"
          "test/gdev-distribution-test.py" "test/gdev-distribution-runner-test.py"
          "test/gdev-reliability-test.py" "test/gdev-toolchain-lock-test.py")
 :prerequisites ("Baseline 1b7eb351, copia di lavoro inizialmente pulita e 1.489 file .elc non tracciati eliminati"
                 "Analisi parallela di nucleo, moduli, CLI e strumenti. Riprodotti capacità residue dopo errore, preferenze di progetto ignorate su profilo freddo, formattatore interrotto da segnale, controllo clang-format con ambiente errato e cache del server Perl condivisa tra progetti."
                 "Riprodotti l’aiuto CLI divergente dalla sintassi, i cambi di tipo dei percorsi nella copia di verifica e la riscrittura del lock non valido durante verify."
                 "Compilazione dai sorgenti in copia isolata, senza ricreare .elc nella copia di lavoro")
 :owner "Manutentori GDev, esecuzione Codex"
 :priority must :depends-on nil
 :procedure (:id "GDEV-VERIFY" :version 3) :snippets nil
 :acceptance ("La copia di lavoro rimane priva di file .elc."
              "I moduli temporanei ritirano le capacità a fronte di errore. Lettura e ripristino conservano la precedenza delle preferenze anche con alias delle cartelle."
              "Il formattatore conserva il testo, riporta il motivo dell’errore e rilascia le risorse dopo un errore in avvio. Il controllo versione C++ e la ricerca del server Perl usano l’ambiente del documento."
              "I comandi di compilazione usano il risolutore comune della radice del progetto."
              "Aiuto e convalida condividono la sintassi dei comandi. La verifica del lock rifiuta input non validi senza modificare il file."
              "La copia di verifica conserva le modifiche correnti, le rimozioni e i collegamenti, con le risoluzioni dei percorsi confinate alla copia."
              "Le regressioni sono riprodotte e verificate con profili temporanei. Gli esiti delle verifiche di distribuzione e i limiti sono registrati.")
 :artifacts ("docs/assicurazione/generati/project.md" ".gdev/assurance/reports/reliability.json"
             ".gdev/assurance/reports/distribution-verification/result.json")
 :revisions ("Per GT-0013 la persona ha chiesto «Pulizia estrema di tutto il codice gdev. Voglio il massimo della pulizia. Il massimo della qualità. Cancella gli elc per ora.» e «Usa tutti gli agenti.» Codex esegue per suo conto il mandato di intervento. Le decisioni sul risultato seguono il ciclo formale."))
