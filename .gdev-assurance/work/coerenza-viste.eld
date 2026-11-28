;;; coerenza-viste.eld --- Audit delle viste e dei tempi del Workbench -*- lisp-data -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(:version 1
 :title "Coerenza delle viste e tempi di risposta del Workbench"
 :type refactor
 :objective "Verificare il percorso visibile da tastiera, menu e puntatore, il recupero delle operazioni lunghe e la reattività delle azioni frequenti."
 :scope "Attività laterali, Comandi, viste ausiliarie e strumenti. Misure, feedback, primo avvio, flusso progetto-compilazione-debug, ripristino, diagnosi, API e rilascio. Usare GDev sul proprio checkout e su progetti isolati per provare i flussi; segnalare le integrazioni che richiedono un servizio reale."
 :requirements ("GDEV-P07" "GDEV-P13" "GDEV-Q01" "GDEV-Q03" "GDEV-Q04" "GDEV-Q05" "GDEV-Q06")
 :inputs ("AGENTS.md" "docs/interfaccia.md" "docs/ergonomia.md"
          "docs/audit-viste.md" "bin/gdev-bench-workbench.el" "test/behavior/project.feature"
          "lisp/gdev-doctor.el" "test/gdev-workbench-operations-test.el" "test/gdev-cli-contract-test.py"
          "modules/ui/workbench/gdev-activity.el" "modules/ui/workbench/gdev-layout.el"
          "modules/ui/workbench/gdev-workbench-operations.el" "lisp/gdev-cli.el"
          "lisp/gdev-commands.el" "lisp/gdev-workspace-roots.el" "modules/ui/sidebar/config.el" "test/gdev-test.el"
          "vendor/elpa/org-9.8.10/org-persist.el" "test/gdev-writing-test.el"
          "test/gdev-ui-contract-test.el" "lisp/gdev-core.el" "lisp/gdev-drafts.el"
          "lisp/gdev-mcp-server.el" "test/gdev-core-paths-test.el"
          "test/gdev-mcp-test.el" "test/gdev-tools-test.el"
          "bin/gdev-agent-entry.el" "bin/gdev-cli-entry.el"
          "docs/assicurazione/progetto-formale.md"
          ".agents/skills/gdev-develop/references/extensions/sviluppo-formale.md")
 :prerequisites ("Usare un profilo, uno stato e progetti di prova isolati"
                 "Prima delle modifiche di produzione verificare l'autorizzazione riferita alla lavorazione")
 :owner "Manutentori di GDev" :priority must :depends-on nil
 :procedure (:id "GDEV-VERIFY" :version 1) :snippets nil
 :acceptance ("Quando Emacs espone l'API SIGINT cooperativa, le due entrate batch registrano CANCELLED, chiudono il figlio e rilasciano il blocco; l'assenza dell'API conserva il comportamento compatibile e il limite documentato"
              "File sensibili e remoti non producono copie di sicurezza o bozze persistenti; documenti ordinari e senza nome conservano il recupero"
              "Un errore o C-g nell'interruzione permette un nuovo tentativo senza sovrascrivere un esito già pubblicato"
              "Il benchmark rifiuta avvii falliti e campioni superati o non finiti e calcola correttamente la mediana anche per serie pari"
              "Il limite per richiesta MCP vale per byte UTF-8, righe complete, residui e filtri rientranti; la frammentazione conserva il prefisso valido"
              "Esplorare una cartella già nello spazio conserva tutte le radici, rivela la scelta esplicita e in Dired segue il documento attivo"
              "Articolo apre il manoscritto in modalità Articolo con la cache Org nel profilo anche quando la cache XDG comune è inaccessibile"
              "Identificare per ciascuna vista entrata, stato vuoto e azione, chiusura, selezione e prove ancora mancanti"
              "Verificare errore, annullamento e accesso alla diagnosi per compilazione, sincronizzazione e installazione"
              "Misurare la riapertura a caldo di Vai a qualsiasi cosa rispetto a 50 ms e il cambio di attività rispetto a 100 ms; distinguere il tempo di risposta da quello del processo esterno"
              "Riprendere la bozza in una seconda istanza dopo un arresto forzato e completare la compilazione e il debug di un progetto reale"
              "Registrare condizioni e limiti delle prove di ricerca, digitazione e compilazione, distinguendo esecuzione in batch e finestra nativa")
 :artifacts ("docs/assicurazione/generati/project.md")
 :revisions ("GT-0009, 21 novembre 2026. Decisione della persona: «Sì devi migliorare tutto.» e «Sì hai mandato di risolvere e gestire tutto il flusso rispettando l'assicurazione del prodotto. Poi voglio che usi tutto il prodotto, per migliorare il prodotto stesso.» Esecutore per conto della persona: Codex. Autorizzazione all'esecuzione; la decisione sulla revisione riguarda i risultati finali."
             "GT-0009, 28 novembre 2026. Richiesta della persona: «Ri analizza tutto e perfeziona e correggi ogni percorso. Codice e struttura da 10/10. Le prestazioni anche. Usa tutti gli agenti.» Riesame parallelo di nucleo e stato, viste e operazioni, CLI e strumenti. Analisi iniziale: il filtro backup perde l'esclusione dei file sensibili; un errore nell'interruzione può lasciare un'operazione bloccata; il benchmark grafico può riusare una misura precedente dopo un avvio fallito. Riprodurre ogni difetto, correggere il proprietario del comportamento, verificare regressioni, compilazione nativa, avvio e costi misurati. Conservare le modifiche presenti. Prosegue il mandato di esecuzione già autorizzato; nessuna revisione umana del risultato viene attribuita dalla verifica automatica."
             "GT-0009, 28 novembre 2026, seconda iterazione. Analisi: SIGINT in batch terminava le due entrate con codice zero, senza esito JSON né chiusura del figlio; il giornale restava RUNNING. La ripresa controllata ha concluso RUN-281bad1f2ef85c14ebb6ec19. Una preview isolata e una revisione indipendente confermano che kill-emacs-on-sigint, quando disponibile da Emacs 31, consente al motore esistente di registrare CANCELLED e ripulire i figli. Applicare la guardia alle sole entrate batch, mantenere Emacs 30.1 compatibile e documentarne il recupero dopo arresto esterno. Mandato di esecuzione già registrato; nessuna approvazione umana aggiunta."))
