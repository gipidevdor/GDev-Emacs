<!-- Generato da GDev; non modificare. Fonti sha256:c213c5a4d4a86c0c65c5941b3e9907c6a333ea17b7004c1c2673da6e96e3d42d -->

# Requisiti

## Fonte: AGENTS.md

# Metodo di sviluppo di GDev-Emacs

Per sviluppare GDev usa [gdev-develop](../../../.agents/skills/gdev-develop/SKILL.md).
Per operare nell’editor usa [gdev-use](../../../.agents/skills/gdev-use/SKILL.md).
La [guida agli agenti](../../agenti.md) descrive il catalogo del checkout
e il collegamento locale a una sessione Emacs.

## Dalla richiesta alla verifica

Lo sviluppo di GDev usa il progetto formale in `.gdev-assurance/project.eld`.
Prima di modificare codice di produzione seleziona o apri una lavorazione,
collega scheda e progetto, registra l'analisi e verifica l'autorizzazione.
Usa `gdev agente sviluppo` per la scoperta e `gdev agente assicurazione`
per operare senza editor conservando l'identità dell'agente. La sola
presenza del manifesto e un risultato CI positivo non attestano la
conclusione della lavorazione.

Gli agenti possono usare il profilo dell'utente nei limiti del suo mandato.
Quando la persona chiede esplicitamente di eseguire un suo passaggio, registra
la decisione effettiva, il riferimento alla lavorazione e chi la esegue per
suo conto. Non attribuire alla persona revisioni che non ha svolto. Un nome
utente da solo non cambia il tipo dell'attore e un agente non si concede
autorizzazioni. Per le normali operazioni conserva il canale agente.

A sorgenti stabilizzati aggiorna l'istantanea, passa a **In verifica** ed
esegui le procedure collegate. Registra prove, esiti e limiti nell'archivio;
le evidenze esterne vanno collegate al ciclo corrente. Prima della consegna
riporta identificativo, stato, controlli eseguiti e decisioni ancora dovute.
Usa **Consolidata** per lo stato conclusivo e **Versione di riferimento**
per la versione fissata e verificata.

1. Ricostruisci il flusso dalla sua normale entrata. Individua il comando, la scorciatoia, il menu e il modulo che lo governa. Registra il comportamento osservato e quello atteso in termini visibili a chi usa Emacs.
2. Controlla lo stato della copia di lavoro e conserva le modifiche già presenti. Limita le modifiche al comportamento richiesto e alle sue dipendenze dirette.
3. Per effetti visivi o interazioni con più soluzioni plausibili, riproduci il caso e realizza prototipi isolati prima di cambiare l'implementazione. Confrontali sugli stessi dati e alla stessa dimensione. Scegli in base a leggibilità, facilità d'uso, costo di manutenzione e prestazioni. Conserva le catture essenziali quando servono a mostrare la differenza.
4. Trasforma la soluzione scelta in una modifica verificabile. Conserva un solo punto di verità per ogni comportamento. Riusa i comandi, le facce e le primitive di Emacs già presenti. Documenta il motivo di ogni nuova dipendenza.
5. Prima di chiudere il lavoro, confronta il risultato con il flusso iniziale e controlla i casi limite pertinenti. Riporta le verifiche eseguite sul codice finale, con i limiti effettivi e le decisioni di interazione prese durante il lavoro.

Per le operazioni di progetto usa il [contratto tematico](../../operazioni-progetto.md#contratto-tematico-e-modello-finito): radice comune, manifesti e scelte esplicite, preparazione, processo reale, esito e recupero. Registra ogni nuovo fornitore in `gdev-project-operation-contracts` e verifica anche l'uso dalla cartella senza un sorgente aperto. Un catalogo di capacità non sostituisce una prova di esecuzione.

## Criteri per interfaccia e interazione

- Ogni buffer visibile deve avere un pulsante × per chiuderlo, incluse le viste future e quelle senza schede. Usa la X della scheda o quella comune del Workbench. Il clic deve agire sulla vista indicata e rispettare le protezioni per le modifiche non salvate. Il minibuffer mantiene il normale comando di annullamento.

- Ogni modalità aggiunta da un modulo deve dichiarare un profilo con `gdev-ui-view-setup`. Per una vista nuova usa il [modello Lisp](../../../templates/vista.el) e le facce semantiche della [guida dell'interfaccia](../../interfaccia.md). La suite obbligatoria in CI verifica la dichiarazione del profilo, la compatibilità con la modalità padre e il contrasto delle superfici comuni.
- Per il lavoro grafico usa la finestra nativa di Emacs su macOS quando è disponibile. Un prototipo, una prova in terminale e una cattura dalla finestra nativa attestano aspetti diversi. Identifica la provenienza di ogni evidenza condivisa.
- Controlla tema chiaro e scuro, dimensione normale e ridotta, nomi lunghi e contenuto vuoto quando incidono sulla modifica. Per ciascuna variante verifica testo leggibile, contrasto, assenza di sovrapposizioni e accesso alle azioni per cui la vista esiste.
- Verifica tastiera, puntatore, conferma e annullamento nei flussi che li offrono. Selezione, fuoco e apertura devono corrispondere all'elemento visibile. Durante aggiornamenti, cambi di tema o ridimensionamenti, conserva l'identità dell'elemento selezionato quando è ancora presente.
- Applica le [Human Interface Guidelines di Apple](https://developer.apple.com/design/human-interface-guidelines/) pertinenti al componente. Usa il carattere di sistema per l'interfaccia, etichette concise in italiano e simboli affiancati a informazioni leggibili. Per il testo piccolo nelle tavolozze personalizzate verifica un contrasto di almeno 4,5:1 sulle superfici effettive.
- Misura il testo con il carattere mostrato. Mantieni accessibili i dati completi dei nomi abbreviati. Dimostra con un caso stretto che selezione e indicatori restano entro la colonna prevista.
- Per gli elementi senza uno stile dedicato usa le facce semantiche di Emacs e le regole del riquadro. Verifica una vista nuova con intestazione, selezione, testo secondario e azioni. Conserva le colonne a spaziatura fissa per tabelle, codice e terminali.

## Stato della personalizzazione

- Per ogni azione visibile identifica lo stato di partenza, la transizione e l'esito. Assegna a un solo modulo la responsabilità di ogni dato condiviso. Distingui lo stato del documento, del riquadro, dello spazio di lavoro e dell'applicazione.
- Fai passare lo stato condiviso dello spazio attraverso `gdev-workspace-state`. Registra ogni campo e il suo ciclo di vita. Pubblica insieme i campi che descrivono la stessa transizione. Per i risultati asincroni conserva l'identità dello spazio di origine e verifica che sia ancora aperto prima di applicarli. La suite ERT verifica l'accesso attraverso l'API.
- Collega clic, menu, tastiera e scorciatoie allo stesso comando quando rappresentano la stessa azione. Verifica che producano lo stesso stato osservabile, compresi fuoco, cartella attiva e disposizione dei riquadri quando pertinenti.
- Distingui lo stato da salvare dalle viste temporanee. Al ripristino ricostruisci l'interfaccia a partire dallo stato salvato. Valida le precondizioni prima di aggiornare lo stato condiviso e verifica che annullamenti ed errori lascino uno stato coerente.

## Criteri per il codice e la consegna

- Mantieni i moduli e i pacchetti Lisp di terze parti usati da GDev come fork nel repository. Registra ogni fork in `vendor/pacchetti.el` con versione, licenza, origine e revisione. Conserva gli avvisi e verifica che Emacs carichi la copia locale anche in presenza di una versione ELPA omonima.
- A ogni intervento valuta le correzioni e le ottimizzazioni pertinenti nei fork già usati. Se la modifica riguarda un comportamento comune, intervieni nel fork e verifica che i contratti esistenti continuino a funzionare.
- Affianca il nome scelto da GDev al nome originale del fork nella guida del modulo e nel catalogo delle dipendenze. Usa il nome GDev nelle etichette dell'interfaccia e conserva gli identificatori Lisp necessari alle integrazioni.
- Mantieni la compatibilità con la versione minima dichiarata nel progetto. Verifica le firme delle API quando differiscono tra versioni. Conserva i percorsi di avvio, l'uso da terminale e le configurazioni private pertinenti al lavoro richiesto.
- Mantieni reattivi digitazione e ridisegno. Misura il costo delle operazioni frequenti quando introduci scansioni, processi o operazioni temporizzate. Sfrutta indici, dati memorizzati per consultazioni successive e processi asincroni già disponibili.
- Copri le regressioni specifiche con prove mirate. Esegui i test ERT e la prova di avvio quando la modifica attraversa l'inizializzazione o più moduli. Per le modifiche a Emacs Lisp che devono essere native, esegui la compilazione e verifica il caricamento attraverso l'avvio ordinario.
- Esegui `git diff --check`. Ispeziona la modifica finale, il suo effetto sulle entrate utente e le eventuali modifiche concorrenti. Aggiorna documentazione e indicazioni a schermo quando cambia un flusso.
- A fine lavoro rimuovi prototipi temporanei, download ridondanti e risultati di compilazioni o prove rigenerabili che hanno esaurito il loro scopo. Conserva consegne, prove utili, dipendenze attive e file dell'utente. Riporta il risparmio di spazio quando lo hai misurato.

## Comandi di verifica dalla radice

```sh
./bin/gdev compile --native
GDEV_TEST_SMOKE=1 emacs --batch -Q -l early-init.el -l test/gdev-test.el -f ert-run-tests-batch-and-exit
git diff --check
```

Per una diagnosi mirata seleziona i test pertinenti con ERT. Quando cambiano i tasti documentati, rigenera la mappa con `./bin/gdev docs` e controlla le differenze.

Per non toccare la cartella di stato e la configurazione privata reali, esegui le prove con `GDEV_STATE_DIR` e `GDEV_USER_DIR` su cartelle temporanee. Il contratto della CLI e del server MCP si verifica con `python3 test/gdev-cli-contract-test.py`.

La CI richiede anche la copertura completa dei flussi di stato: dopo il comando seguente per `gdev-coverage-workspace-state` esegui lo stesso con `-f gdev-coverage-state-flows`.

La verifica di copertura dello stato condiviso richiede tutte le righe strumentabili di `lisp/gdev-workspace-state.el`. Eseguila con `emacs --batch -Q -l early-init.el -l test/gdev-test.el -l test/gdev-coverage.el -f gdev-coverage-workspace-state`. I test ERT coprono anche gli esiti diversi di una stessa riga e le transizioni tra più moduli.


## Fonte: .gdev-assurance/project.eld

```eld
;;; project.eld --- Definizione versionata -*- lisp-data -*-
;; SPDX-License-Identifier: GPL-3.0-or-later
(:version 1 :id "GDEV-EMACS" :name "GDev-Emacs" :profile quality
	  :criticality normal :standards
	  ((:id "nist-sp-800-218" :edition "1.1" :applicability
		applicable :decision accepted :scope indexed :reason
		"Pratiche e compiti della tabella SSDF acquisita; applicazione tecnica, senza certificazione")
	   (:id "nist-ir-8397" :edition "2021" :applicability
		applicable :decision accepted :scope indexed :reason
		"Strategia di verifica; l’indice è completo nel perimetro numerato, la scomposizione degli obblighi resta da integrare")
	   (:id "iso-iec-ieee-29148" :edition "2018" :applicability
		applicable :decision accepted :scope bibliographic
		:reason
		"Riferimento per requisiti; tassonomia integrale non disponibile localmente")
	   (:id "iso-iec-ieee-42010" :edition "2022" :applicability
		applicable :decision accepted :scope bibliographic
		:reason
		"Riferimento architetturale, senza clausole inventate")
	   (:id "iso-iec-25010" :edition "2023" :applicability
		applicable :decision accepted :scope bibliographic
		:reason
		"Riferimento delle caratteristiche di qualità; da integrare la tassonomia normativa")
	   (:id "iso-iec-ieee-12207" :edition "2026" :applicability
		applicable :decision accepted :scope bibliographic
		:reason
		"Riferimento del ciclo di vita; attuazione GDev distinta dalla conformità integrale"))
	  :requirements
	  ((:id "GDEV-P01" :version 1 :statement
		"Ogni progetto deve dichiarare requisiti tipizzati, responsabilità e criteri di accettazione verificabili."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category process :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources ("lisp/gdev-project.el") :tests
		("gdev-test-project-schema-rejects-duplicates-and-unresolved-references"
		 "gdev-test-project-drafts-explain-missing-fields-and-keep-defaults-proposed")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P02" :version 1 :statement
		"Le tassonomie devono conservare gerarchia, fonte, edizione, impronte e lacune senza attribuire conformità implicita."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category data :priority must :criticality high :owner
		"Manutentori di GDev" :status accepted :applicability
		applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-taxonomy.el" "bin/gdev-taxonomy-import.py"
		 "docs/assicurazione/standard/indici-fonti.json")
		:tests
		("gdev-test-project-taxonomies-preserve-hierarchy-source-and-incompleteness")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P03" :version 2 :statement
		"I modelli parametrizzati devono offrire anteprima letterale e proteggere i file esistenti dai conflitti e archiviare versione, parametri e impronte."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category functional :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-project-templates.el"
		 "templates/assurance/catalog.eld" "lisp/gdev-project-store.el")
		:tests
		("gdev-test-project-snippet-preview-is-literal-and-conflicts-preserve-user-files"
 "gdev-test-project-manual-snippet-retains-values-after-reopening-the-archive"
 "gdev-test-project-manual-snippet-refusal-precedes-any-file-effect"
 "gdev-test-project-manual-snippet-sql-failure-can-be-reconciled-without-overwriting")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P04" :version 2 :statement
		"Le procedure devono conservare tentativi, errori, annullamenti e punti di ripresa senza duplicare effetti già confermati."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category functional :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-procedures.el" "test/gdev-project-test.el"
		 "modules/ui/workbench/gdev-lavorazione.el")
		:tests
		("gdev-test-project-runs-preserve-failures-and-resume-without-repeating-completed-effects"
                 "gdev-test-project-python-cancel-and-timeout-reap-their-own-child"
                 "gdev-test-project-python-stop-allows-cooperative-evidence-and-cleanup")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P05" :version 1 :statement
		"I controlli critici devono essere esplorati su un modello finito con assunzioni, limiti e controesempi riproducibili."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category process :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method model-check :sources
		("lisp/gdev-formal.el" "lisp/gdev-project-store.el")
		:tests
		("model"
		 "gdev-test-project-finite-model-finds-unsafe-guards")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P06" :version 1 :statement
		"Gli artefatti derivati devono essere riproducibili e le prove devono scadere al cambiamento delle fonti pertinenti."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category quality :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-project-report.el"
		 "lisp/gdev-documents.el" "lisp/gdev-project-store.el")
		:tests
		("project-report"
		 "gdev-test-project-real-lifecycle-requires-current-runs-and-invalidates-changes")
		:procedure "GDEV-VERIFY")
   (:id "GDEV-P07" :version 8 :statement
		"Tasti, pulsanti, menu, CLI e MCP devono usare gli stessi servizi e preservare il contesto dello spazio. La consultazione evita scansioni di verifica superflue e mantiene navigazione, filtri e azioni accessibili nelle finestre strette. La selezione di un risultato di ricerca aggiorna solo il suo controllo e il riepilogo; le frecce, Invio e Spazio mantengono distinte navigazione, apertura e selezione per la sostituzione. Il rilevamento dei test conserva la diagnosi dei comandi falliti e offre apertura del registro, ripetizione e annullamento; comandi sul documento e catalogo condividono radice e runtime JavaScript e TypeScript. La scelta ripetuta di una vista mantiene il fuoco. I pannelli vuoti propongono il passo disponibile. Errori e annullamenti nell’interruzione consentono un nuovo tentativo e conservano gli esiti già pubblicati."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category usability :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-flymake.el" "modules/tools/jupyter/config.el" "modules/lang/data/config.el" "modules/lang/perl/config.el" "test/gdev-module-processes-test.el" "modules/ui/workbench/gdev-project-workbench.el"
		 "modules/ui/workbench/gdev-assurance-workbench.el"
		 "modules/ui/workbench/gdev-context.el"
		 "modules/ui/workbench/gdev-search.el"
		 "lisp/gdev-assurance.el"
		 "lisp/gdev-cli.el"
		 "lisp/gdev-assurance-actions.el"
		 "lisp/gdev-assurance-api.el"
                "lisp/gdev-project-types.el"
                "modules/lang/javascript/config.el"
                "modules/ui/workbench/gdev-project-view.el"
                "modules/ui/workbench/gdev-test-catalog.el"
                "bin/gdev-bench-workbench.el" "modules/ui/workbench/gdev-activity.el"
                "modules/ui/workbench/gdev-test-coverage.el" "test/gdev-workbench-operations-test.el"
                "test/gdev-test-discovery-recovery-test.el"
                "lisp/gdev-commands.el" "lisp/gdev-workspace-roots.el" "modules/ui/sidebar/config.el"
                "vendor/elpa/org-9.8.10/org-persist.el" "test/gdev-writing-test.el"
                "modules/completion/vertico/config.el" "modules/ui/workbench/gdev-command-sidebar.el"
                "modules/ui/workbench/gdev-layout.el" "modules/tools/eval/config.el"
                "modules/lang/common-lisp/config.el" "test/gdev-ui-contract-test.el" "test/gdev-test.el"
                "test/gdev-command-sidebar-test.el"
                "lisp/gdev-mcp-server.el" "test/gdev-mcp-test.el" "test/gdev-tools-test.el")
		:tests
		("gdev-test-install-launcher-keeps-checkout-profile-and-arguments"
                 "gdev-test-install-standard-entry-resolves-relative-profile-paths"
                 "gdev-test-install-startup-receipt-rejects-errors-and-missing-interface"
                 "gdev-test-project-explorer-keeps-member-roots-and-target"
                 "gdev-test-command-sidebar-minibuffer-does-not-open-nested-search"
                 "gdev-test-command-sidebar-starts-on-wide-dashboard-and-respects-hide"
                 "gdev-test-command-sidebar-warning-does-not-split-the-editor"
                 "gdev-test-context-shortcuts-respect-availability-and-recheck-selection"
                 "gdev-test-ui-contract-actions-fit-a-single-long-command"
                 "gdev-test-ui-contract-close-button-for-the-current-tab"
                 "gdev-test-launch-recompile-output-preserves-or-widens-resource-as-needed"
                 "gdev-test-project-python-arguments-stay-literal-and-failures-remain-auditable"
                 "gdev-test-project-explorer-dired-follows-active-root"
                 "gdev-test-project-explorer-outside-file-keeps-search"
                 "gdev-test-writing-templates-open-from-a-cold-workbench"
                 "gdev-test-assurance-ui-all-sections-render-and-official-source-is-an-explicit-action"
		 "gdev-test-assurance-view-keeps-informational-reads-small"
		 "gdev-test-assurance-ui-actions-use-unverified-choice-metadata"
		 "gdev-test-assurance-view-controls-and-full-data-recheck-sources"
		 "gdev-test-assurance-ui-compact-navigation-and-filter-reset"
		 "gdev-test-assurance-ui-page-focus-follows-visible-data"
		 "gdev-test-assurance-ui-reader-handles-immediate-result-and-startup-error"
         "gdev-test-assurance-ui-reader-drains-terminal-output-once"
		 "gdev-test-project-workbench-reader-is-asynchronous-and-ignores-an-old-section"
		 "gdev-test-cli-bench-refuses-invalid-counts-before-starting"
		 "gdev-test-search-selection-updates-only-its-control-and-summary"
		 "gdev-test-search-selection-keeps-both-viewports-and-invalidates-preview"
		 "gdev-test-search-selection-rebuilds-after-geometry-or-component-change"
		 "gdev-test-search-arrows-open-and-selection-share-visible-target"
		 "gdev-test-search-selection-keeps-button-role-with-font-padding"
		 "test/gdev-cli-contract-test.py"
                "gdev-test-explorer-activity-and-menu-keep-focus"
                "gdev-test-hit-refresh-preserves-selected-action"
                "gdev-test-coverage-empty-import-uses-displayed-root"
                "gdev-test-maintenance-deduplicates-and-reports-errors"
                "gdev-test-dashboard-first-steps-offers-executable-actions"
                "gdev-test-workbench-operations-retries-stop-after-error-or-quit"
                "gdev-test-workbench-operations-retries-process-stop-after-error"
                "gdev-test-workbench-operations-keeps-final-result-after-stop-error"
                "gdev-test-cli-bench-requires-a-fresh-valid-sample-for-each-startup"
                "gdev-test-cli-bench-reports-only-completed-startups-and-cleans-up"
                "gdev-mcp-server-enforces-the-limit-on-complete-lines-and-residual-bytes"
                "gdev-mcp-server-limits-each-line-and-preserves-valid-aggregate-input"
                "gdev-mcp-server-rejects-oversize-input-while-an-action-is-running"
                "gdev-test-behavior-project-dalla-cartella-perl-alla-chiusura-dello-spazio-dopo-il-debug"
                "gdev-test-code-symbol-actions-use-the-captured-document"
                "gdev-test-code-symbol-actions-preserve-embark-prompts"
                "gdev-test-command-sidebar-updates-symbol-actions-with-cursor"
                "gdev-test-ui-contract-display-runs-explicit-extension-actions"
                "gdev-test-eval-common-lisp-uses-the-form-or-explicit-region"
                "gdev-test-eval-derived-mode-prefers-its-own-handler"
                "gdev-test-discovery-retains-stderr-and-opens-the-log"
                "gdev-test-discovery-retry-replaces-the-failed-request"
                "gdev-test-discovery-cancel-discards-a-late-notification"
                "gdev-test-discovery-replacement-rejects-an-old-result"
                "gdev-test-discovery-log-is-released-when-the-view-closes"
                "gdev-test-discovery-changing-project-releases-the-old-log"
                "gdev-test-discovery-immediate-completion-keeps-the-result"
                "gdev-test-discovery-javascript-runtime-follows-the-same-manifests"
                "gdev-test-discovery-javascript-document-and-catalog-follow-the-nested-package"
                "gdev-test-discovery-javascript-repl-does-not-substitute-a-missing-runtime")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P08" :version 1 :statement
		"La simulazione deve validare tutto il piano senza scritture o creazione implicita di un archivio."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category functional :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources ("lisp/gdev-procedures.el")
		:tests
		("gdev-test-project-simulation-and-source-reads-do-not-create-an-archive")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-P09" :version 1 :statement
		"GDev deve usare realmente la definizione di progetto e mantenere distinte le approvazioni umane dalle prove automatiche."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category process :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		(".gdev-assurance/project.eld"
		 "lisp/gdev-project-store.el"
		 ".gdev-assurance/self-check.eld")
		:tests
		("gdev-test-project-distribution-has-a-complete-live-definition")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-Q01" :version 1 :statement
		"Il dominio deve caricare autonomamente, avere proprietari univoci e non dipendere dalle viste."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category quality :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-assurance.el" "docs/architettura.md")
		:tests
		("gdev-test-architecture-load-dependencies-have-no-cycles"
		 "gdev-test-architecture-assurance-domain-does-not-load-the-editor")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-Q02" :version 1 :statement
		"Migrazioni e scritture devono rimanere atomiche in presenza di guasti singoli, persistenti e arresti improvvisi."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category quality :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-assurance-db.el" "lisp/gdev-process.el"
		 "lisp/gdev-evidence.el"
		 "test/gdev-reliability-test.py")
		:tests ("test/gdev-reliability-test.py") :procedure
		"GDEV-VERIFY")
	   (:id "GDEV-Q03" :version 5 :statement
		"Gli spazi devono conservare stato coerente e isolato attraverso aggiornamenti, errori e ripristini. Il checkpoint comprende schede, cartelle e disposizione anche senza nuove modifiche al testo. L'ambiente della shell viene pubblicato completo, con attesa limitata e senza accettare richieste annullate o superate. La compilazione ripetuta conserva il percorso degli eseguibili locale al documento. File sensibili e remoti restano esclusi dalle copie di sicurezza e dalle bozze persistenti."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category quality :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-workspace-state.el"
		 "test/gdev-reliability-worker.el"
                "lisp/gdev-workspaces.el"
                "lisp/gdev-env.el"
                "lisp/gdev-core.el"
                "lisp/gdev-drafts.el" "lisp/gdev-lib.el" "lisp/gdev-file-scope.el" "test/gdev-core-paths-test.el"
                "test/gdev-operational-recovery-test.el")
		:tests ("gdev-test-workspaces-restore-preserves-unrelated-tabs-and-drafts"
                 "gdev-test-workspaces-restore-does-not-match-a-renamed-draft-tab-twice"
                 "gdev-test-workspaces-restore-recovers-unlinked-drafts"
                 "gdev-test-workspaces-restore-reopens-only-missing-drafts"
                 "gdev-test-workspaces-save-restore-keeps-draft-identities"
                 "gdev-test-workspaces-legacy-import-keeps-draft-identities"
                 "gdev-test-state-db-enable-defaults-preserves-user-choices"
                 "gdev-test-state-db-enable-defaults-keeps-template-order"
                 "gdev-test-module-report-follows-effective-status"
                 "gdev-test-template-matches-disk"
                 "gdev-test-state-db-disabled-language-stays-off-in-files-and-projects"
                 "gdev-test-state-db-enable-defaults-rolls-back-as-a-group"
                 "gdev-test-sensitive-files-follow-local-aliases-and-current-rules" "gdev-test-sensitive-files-avoid-remote-io-and-protect-unresolved-paths" "gdev-test-sensitive-files-recognize-physical-case-aliases" "gdev-test-sensitive-files-preserve-case-sensitive-filesystem-rules" "gdev-test-core-sensitive-aliases-skip-real-backups-and-undo-storage" "gdev-test-core-session-drafts-exclude-sensitive-aliases" "test/gdev-reliability-test.py"
                "gdev-test-core-backups-keep-all-file-protections-after-load"
                "gdev-test-core-recompile-preserves-an-exec-path-only-override"
                "gdev-test-core-compile-keeps-interactive-remote-and-unrelated-transport"
                "gdev-test-core-session-drafts-respect-sensitive-files-and-updated-rules"
                "gdev-test-operational-environment-refresh-keeps-the-editor-responsive"
                "gdev-test-operational-environment-timeout-preserves-the-cache"
                "gdev-test-operational-environment-cancel-and-supersede"
                "gdev-test-operational-environment-invalid-output-and-profile-change"
                "gdev-test-operational-environment-immediate-completion-keeps-request-identity"
                "gdev-test-operational-environment-synchronous-reader-is-bounded"
                "gdev-test-operational-environment-failed-shell-and-write-are-atomic"
                "gdev-test-operational-environment-keeps-project-overrides"
                "gdev-test-operational-environment-refreshes-automatic-xref-only"
                "gdev-test-operational-checkpoint-keeps-workspace-changes-without-edits"
                "gdev-test-operational-checkpoint-ignores-cursor-motion") :procedure
		"GDEV-VERIFY")
	   (:id "GDEV-Q04" :version 1 :statement
		"Le letture non devono scrivere dati e l’audit deve rilevare alterazioni anche quando i trigger vengono ripristinati."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category security :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-assurance-db.el" "lisp/gdev-assurance.el")
		:tests
		("test/gdev-reliability-test.py"
		 "test/gdev-assurance-git-test.py")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-Q05" :version 3 :statement
		"I fork devono conservare i contratti di integrazione e la distribuzione deve mantenere la compatibilità dichiarata."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category compatibility :priority must :criticality
		high :owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("vendor/pacchetti.el"
		 "modules/emacs/ibuffer/config.el"
		 "lisp/gdev-commands.el" "test/gdev-project-test.el"
                 "modules/tools/lsp/gdev-lsp-refactor.el" "test/gdev-lsp-refactor-test.el"
                "lisp/gdev-voice-audio.el"
                "lisp/gdev-voice-backend.el"
                "test/gdev-voice-audio-test.el")
		:tests
		("gdev-fork-diff-hl-keeps-long-revision-names-within-name-max"
                 "gdev-fork-difftastic-navigates-parse-errors-with-and-without-position"
                 "gdev-test-bundled-autoloads-find-package-libraries"
                 "gdev-test-bundled-package-provenance"
                 "gdev-test-fork-hcl-end-stops-at-incomplete-block"
                 "gdev-test-fork-hcl-end-without-opening-brace"
                 "gdev-test-fork-hcl-marks-a-complete-block-without-count"
                 "gdev-test-fork-takes-precedence-over-an-installed-copy"
                 "gdev-test-forks-ace-window-position"
                 "gdev-test-forks-breadcrumb-imenu-region"
                 "gdev-test-forks-breadcrumb-overlay"
                 "gdev-test-forks-breadcrumb-jump-overlay"
                 "gdev-test-forks-dape-disassemble-focus"
                 "gdev-test-forks-dash-cycle-fresh-list"
                 "gdev-test-forks-devdocs-multiple-docsets"
                 "gdev-test-forks-eat-paste-edits-line-without-sending"
                 "gdev-test-forks-editor-consult-term-history"
                 "gdev-test-forks-editor-jinx-restricted-buffer"
                 "gdev-test-forks-editor-marginalia-dired-offline"
                 "gdev-test-forks-editor-multiple-cursors-empty-region"
                 "gdev-test-forks-editor-multiple-cursors-regexp-at-end"
                 "gdev-test-forks-editor-vertico-active-miniwindow"
                 "gdev-test-forks-forge-reply"
                 "gdev-test-forks-gfm-last-fence"
                 "gdev-test-forks-indent-bars-buffer-local"
                 "gdev-test-forks-magit-module-push"
                 "gdev-test-forks-markdown-drop-file"
                 "gdev-test-forks-markdown-export-suppresses-template"
                 "gdev-test-forks-markdown-one-button-per-checkbox"
                 "gdev-test-forks-markdown-table-scan"
                 "gdev-test-forks-sly-eval-tolerates-closed-source"
                 "gdev-test-forks-sly-print-stays-in-source"
                 "gdev-test-forks-swift-empty-comment"
                 "gdev-test-forks-swift-imenu"
                 "gdev-test-forks-swift-local-hook"
                 "gdev-test-forks-swift-prefix"
                 "gdev-test-forks-transient-isearch-return"
                 "gdev-test-forks-x509-arguments-preserve-values"
                 "gdev-test-forks-x509-asn1-mixed-offsets"
                 "gdev-test-forks-x509-dwim-finds-first-recognized-block"
                 "gdev-test-forks-x509-p12-cleans-up-after-start-error"
                 "gdev-test-forks-x509-swoop-preserves-view-map"
                 "gdev-test-org-gc-lock-keeps-only-active-sessions"
                 "gdev-test-org-outline-path-includes-preamble-and-heading"
                 "gdev-test-new-project-invalidates-cached-parent-and-alias-before-opening"
                 "gdev-test-new-project-refreshes-the-installed-backend-cache"
                 "gdev-test-new-project-initialization-failure-preserves-context-and-cache"
                 "gdev-test-lsp-refactor-bounds-prefers-the-active-region"
                 "gdev-test-lsp-refactor-bounds-spans-real-flymake-diagnostics"
                 "gdev-test-lsp-refactor-bounds-keeps-current-eglot-diagnostics-only"
                 "gdev-test-lsp-refactor-bounds-uses-expression-or-empty-point"
                 "gdev-test-lsp-refactor-extraction-survives-removed-eglot-bounds-helper"
                 "gdev-test-forks-multiple-cursors-imports-the-same-clipboard-order"
		 "gdev-test-forks-rebuilder-roundtrips-pcre-and-rx"
		 "gdev-test-forks-sly-completion-fills-a-displayed-window-before-resizing"
                "gdev-test-voice-transcription-after-cancel-does-not-deliver"
                "gdev-test-voice-transcription-immediate-result-does-not-retain-request"
                "gdev-test-voice-transcription-releases-request-and-tracks-applied-text"
                "gdev-test-voice-upstream-selection-preserves-transient-mark-mode")
		:procedure "GDEV-VERIFY")
	   (:id "GDEV-Q06" :version 1 :statement
		"Il motore di assicurazione deve essere verificato sulle stesse fonti distribuite, distinguendo fixture e approvazioni reali."
		:origin "Mandato dell’utente e AGENTS.md" :rationale
		"Rendere lo sviluppo controllato e dimostrabile"
		:category process :priority must :criticality high
		:owner "Manutentori di GDev" :status accepted
		:applicability applicable :acceptance
		"Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente."
		:method test :sources
		("lisp/gdev-standard-assessment.el"
		 "lisp/gdev-trace.el"
		 "test/gdev-self-assurance-test.el")
		:tests
		("gdev-test-self-assurance-applies-its-engine-to-distributed-sources")
		:procedure "GDEV-VERIFY")
   (:id "GDEV-Q07" :version 1 :statement
        "Gli algoritmi delle viste e delle analisi devono dichiarare costo in tempo e memoria, con aggregazione dei marcatori ordinati lineare e visita dei grafi indicizzata e priva di ricorsione. La visualizzazione conserva priorità, conteggi, destinazioni e contesto durante gli aggiornamenti."
        :origin "Richiesta dell’utente su algoritmi, complessità e visualizzazione dell’informazione"
        :rationale "Rendere scalabilità e leggibilità verificabili con limiti dichiarati"
        :category performance :priority must :criticality normal
        :owner "Manutentori di GDev" :status accepted :applicability applicable
        :acceptance "Le prove collegate devono verificare limiti strutturali e invarianza dei risultati; il catalogo distingue algoritmo, rendering e I/O."
        :method test
        :sources ("modules/ui/workbench/gdev-minimap.el" "modules/ui/workbench/gdev-search.el"
                  "lisp/gdev-graph.el" "lisp/gdev-project.el" "lisp/gdev-taxonomy.el"
                  "lisp/gdev-trace.el" "lisp/gdev-capability.el" "lisp/gdev-assurance-git.el"
                  "vendor/elpa/consult-3.10/consult-imenu.el"
                  "docs/algoritmi-e-visualizzazione.md")
        :tests ("gdev-test-minimap-ordered-binning-avoids-per-mark-search"
                "gdev-test-minimap-binning-preserves-salience-under-permutations"
                "gdev-test-minimap-empty-bins-and-boundaries-are-safe"
                "gdev-test-assurance-trace-indexes-large-changed-path-sets"
                "gdev-test-assurance-trace-reachability-is-stable-with-diamonds-and-duplicate-edges"
                "gdev-test-search-selection-updates-only-its-control-and-summary"
                "gdev-test-project-graph-deep-chains-and-cycle-witness"
                "gdev-test-project-graph-matches-independent-transitive-closure"
                "gdev-test-project-graph-empty-duplicate-and-nil-nodes"
                "gdev-test-project-validates-deep-dependencies-without-recursion"
                "gdev-test-project-imported-taxonomy-validates-deep-parent-chains-once"
                "gdev-test-project-source-inventory-shares-one-output-index"
                "gdev-test-project-source-collections-do-not-mutate-definition"
                "gdev-test-forks-consult-imenu-preserves-types-faces-and-targets"
                "gdev-test-forks-consult-imenu-handles-deep-prefixes-with-a-bounded-stack"
                "gdev-test-capability-dynamic-controls-preserve-first-seen-order")
        :procedure "GDEV-VERIFY")
   (:id "GDEV-P10" :version 1
        :statement "I linguaggi distribuiti non dichiarati permanenti devono attivarsi quando un documento ne richiede la modalità. Le capacità temporanee sono condivise dai documenti e dalle operazioni; l'ultimo proprietario le rilascia. Errori, annullamenti e callback tardive non devono lasciare registrazioni attive né alterare le preferenze personali."
        :origin "Richiesta dell’utente sull’attivazione e disattivazione automatica"
        :rationale "Aprire un documento deve rendere disponibili colorazione e comandi senza modificare init.el"
        :category functional :priority must :criticality high
        :owner "Manutentori di GDev" :status accepted :applicability applicable
        :acceptance "L'apertura del primo file Swift all'avvio attiva colori e comandi; chiusure annullate conservano il proprietario, processi attivi lo trattengono e il rilascio elimina capacità e callback possedute."
        :method test
        :sources ("lisp/gdev-auto-modules.el" "lisp/gdev-modules.el" "lisp/gdev-handlers.el"
                  "lisp/gdev-language-modes.el" "lisp/gdev-cli.el" "modules/lang/swift/config.el")
        :tests ("gdev-test-auto-modules-swift-files-activate-share-release-and-reopen"
                "gdev-test-auto-modules-first-command-line-file-activates-in-ordinary-startup"
                "gdev-test-auto-modules-first-file-applies-newly-registered-mode-remapping"
                "gdev-test-auto-modules-close-cancellation-and-mode-change-preserve-state"
                "gdev-test-auto-modules-compilation-outlives-document-and-output-buffer"
                "gdev-test-auto-modules-work-scopes-release-on-error-and-quit"
                "gdev-test-auto-modules-eglot-deferred-effects-expire-with-their-owner"
                "gdev-test-auto-modules-owned-hooks-and-deferred-advice-expire"
                "gdev-test-auto-modules-catalogue-providers-release-all-capability-registries")
        :procedure "GDEV-VERIFY")
   (:id "GDEV-P11" :version 1
        :statement "Le operazioni di un progetto Xcode locale devono usare un profilo ricavato dai suoi metadati. Compilazione, test, avvio e debug condividono radice, schema e cartella di build del progetto; l'avvio dipendente da una compilazione procede solo dopo un esito positivo. Menu e riquadri usano il documento attivo anche se il fuoco è altrove."
        :origin "Segnalazione dell’utente sulla compilazione e sul contesto frammentato"
        :rationale "Evitare richieste di salvataggio del buffer o scelta manuale del programma per le operazioni già definite dal progetto"
        :category usability :priority must :criticality high
        :owner "Manutentori di GDev" :status accepted :applicability applicable
        :acceptance "Il profilo macOS predefinito usa build/gdev; la compilazione dal riquadro non chiede nomi di file. I profili personali prevalgono, i prodotti restano nel progetto e un errore interrompe l'avvio."
        :method test
        :sources ("lisp/gdev-xcode.el" "lisp/gdev-launch.el" "modules/tools/build/config.el"
                  "modules/ui/workbench/gdev-command-sidebar.el")
        :tests ("gdev-test-xcode-profile-reads-product-and-keeps-products-in-project"
                "gdev-test-xcode-build-from-pane-uses-document-project-without-save-dialogue"
                "gdev-test-xcode-run-builds-first-and-does-not-launch-after-failure"
                "gdev-test-xcode-private-profile-prevails-and-view-reads-have-no-io"
                "gdev-test-xcode-rejects-products-and-directories-outside-project"
                "gdev-test-command-sidebar-menu-opens-search-when-the-pane-cannot-fit")
        :procedure "GDEV-VERIFY")
   (:id "GDEV-P12" :version 1
        :statement "Il profilo deve conservare in SQLite lo stato durevole e le scelte personali, di sessione, di tipo di progetto e di progetto. Il catalogo deve seguire le opzioni dichiarate dai moduli. Lo schema applicativo deve essere in terza forma normale, con tabelle, colonne e indici in italiano."
        :origin "Richiesta di persistenza di GDev-Emacs"
        :rationale "Riprendere il lavoro attraverso lo stesso modello di dati in ogni tipo di progetto"
        :category data :priority must :criticality high :owner "Manutentori di GDev"
        :status accepted :applicability applicable
        :acceptance "Valori strutturati, precedenza degli ambiti, impostazioni tardive, cronologie e sessioni sopravvivono alla riapertura. Il progetto attivo determina le preferenze applicate."
        :method test :procedure "GDEV-VERIFY"
        :sources ("lisp/gdev-state-db.el" "lisp/gdev-custom-db.el" "lisp/gdev-scoped-options.el" "lisp/gdev-session-db.el" "lisp/gdev-native-state.el" "lisp/gdev-project-types.el" "modules/ui/workbench/gdev-preferences.el")
        :tests ("gdev-test-state-db-values-and-rollback" "gdev-test-state-db-catalog-preserves-other-instances" "gdev-test-state-db-custom-migration-and-late-option" "gdev-test-preferences-sqlite-project-type-precedence" "gdev-test-preferences-sqlite-scopes-are-live-and-resettable" "gdev-test-preferences-review-external-project" "gdev-test-db-review-ordinary-restore-settings" "gdev-test-state-db-native-histories-round-trip" "gdev-test-db-review-shell-services" "gdev-test-state-db-undo-reopens-and-checks-document" "gdev-test-db-review-child-order" "gdev-test-state-db-project-types-without-active-module" "gdev-test-state-db-project-symlink-and-emacs31-service-files"))
   (:id "GDEV-Q08" :version 2
        :statement "La creazione, migrazione, concorrenza, diagnosi, copia e ripresa del database del profilo devono preservare le transazioni confermate e consentire il recupero da una copia verificata."
        :origin "Segnalazione id_ambito aprendo Articolo e richiesta di robustezza del database"
        :rationale "Proteggere il lavoro già salvato e rendere recuperabili i profili precedenti"
        :category quality :priority must :criticality high :owner "Manutentori di GDev"
        :status accepted :applicability applicable
        :acceptance "Un profilo vuoto si inizializza senza archivi preesistenti e conserva i valori al secondo avvio, anche con percorsi non ASCII e primi scrittori concorrenti. Articolo legge un profilo precedente dopo la migrazione. Errori SQL, lock, copie corrotte e pubblicazioni interrotte preservano i dati recuperabili. Il ripristino in un nuovo profilo è ripetibile."
        :method test :procedure "GDEV-VERIFY"
        :sources ("lisp/gdev-state-db.el" "lisp/gdev-state-db-maintenance.el" "lisp/gdev-session-db.el" "lisp/gdev-workspaces.el")
        :tests ("gdev-test-state-db-migrates-on-article-session-read" "gdev-test-state-db-migration-is-retryable-after-failure" "gdev-test-state-db-corruption-recovery-and-missing-primary" "gdev-test-state-db-refuses-foreign-future-and-altered-archives" "gdev-test-state-db-busy-and-full-rollback" "gdev-test-db-review-corrupt-daily-copy" "gdev-test-db-review-concurrent-clean-workspace" "gdev-test-db-review-profile-boundary" "gdev-test-db-review-owner-integrity" "gdev-test-db-review-recovery-publication" "gdev-test-state-db-copy-dates-survive-file-copies" "gdev-test-state-db-backup-directory-ownership" "gdev-test-state-db-native-writers-detect-conflicts" "gdev-test-workspaces-historical-collision-remains-recoverable" "gdev-test-state-db-engine-resource-errors" "gdev-test-state-db-copy-supports-strict-sqlite-and-cleans-failures"))
   (:id "GDEV-P13" :version 2
        :statement "Lo sviluppo agentico deve usare lavorazioni formali, identità esplicite, istantanee aggiornate e prove registrate. Gli strumenti senza editor devono isolare le cache prima di caricare librerie. Il profilo personale può essere usato sul mandato espresso della persona, conservando chi decide e chi esegue. CLI e viste condividono le etichette italiane. Quando Emacs espone il controllo SIGINT cooperativo, entrambe le entrate batch devono consegnare il segnale al motore, registrare l’annullamento, chiudere i figli e restituire un esito non riuscito; il recupero dopo arresto esterno resta distinto."
        :origin "Richiesta dell'utente sullo sviluppo governato, l'uso del suo profilo e i testi italiani"
        :rationale "Applicare alla distribuzione e agli agenti lo stesso processo verificabile"
        :category process :priority must :criticality high :owner "Manutentori di GDev"
        :status accepted :applicability applicable
        :acceptance "La scoperta indica il progetto formale. La CLI funziona senza editor e conserva il tipo agente nell'audit. Un nome utente non concede autorizzazioni. I passaggi su mandato riportano la decisione effettiva della persona e l'esecutore. Cache temporanee rimosse dopo successo ed errore; codici persistiti stabili e nomi italiani condivisi."
        :method test :procedure "GDEV-VERIFY"
        :sources ("AGENTS.md" ".agents/skills/gdev-develop/SKILL.md" "bin/gdev"
                  "bin/gdev-agent-entry.el" "bin/gdev-cli-entry.el" "lisp/gdev-agent-interface.el"
                  "lisp/gdev-assurance-actions.el" "lisp/gdev-assurance-labels.el"
                  "lisp/gdev-process.el" "lisp/gdev-assurance.el"
                  "modules/ui/workbench/gdev-assurance-workbench.el"
                  "modules/ui/workbench/gdev-lavorazione.el" "docs/agenti.md")
        :tests ("gdev-agent-interface-formal-discovery-does-not-evaluate-manifest"
                "gdev-agent-interface-headless-assurance-preserves-identity"
                "gdev-agent-interface-headless-assurance-rejects-unsupported-actions"
                "gdev-agent-interface-headless-procedure-failure-is-an-error"
                "gdev-agent-interface-process-labels-are-italian-and-codes-stable"
                "test/gdev-cli-contract-test.py"))
   (:id "GDEV-P14" :version 5
        :statement "Le operazioni di progetto devono riconoscere il contesto dai manifesti, attivare gli adattatori necessari e preparare gli artefatti richiesti prima dell'esecuzione effettiva. Le scelte esplicite prevalgono sulle deduzioni; errori, annullamenti e risposte superate non producono un successo. L'installazione instrada anche l'icona Emacs ordinaria verso GDev, conserva in un backup privato gli ingressi personali precedenti e ripristina gli spostamenti se la pubblicazione fallisce. La verifica nativa distingue i due ingressi e conserva avvisi e riscontri."
        :origin "Mandato dell'utente sull'ergonomia e l'autoconfigurazione per ogni tipo di progetto, inclusi Cpp, Perl e Python"
        :rationale "Governare l'integrazione automatica con un contratto tematico comune ed esiti osservabili"
        :category functional :priority must :criticality high :owner "Manutentori di GDev"
        :status accepted :applicability applicable :method test :procedure "GDEV-VERIFY"
        :acceptance "Cartelle senza Git e sottocartelle usano la radice corretta. Make conserva il proprio obiettivo predefinito, espone attività e variabili senza riscrivere i sorgenti. Le attività rispettano il contesto esplicito e attendono l'ambiente prima del catalogo. Perl prepara e costruisce prima dei test; Python costruisce pacchetti o bytecode e prepara gli strumenti creando .venv quando manca. Dopo una configurazione riuscita si aggiorna l'ambiente dei documenti della stessa radice. Il controllo comune è passivo e offre recupero; il modello finito rileva falsi successi e fornitori privi di contratto. Il bootstrap sceglie il checkout senza domande sul percorso, conserva le configurazioni Emacs e attende il riscontro della finestra GDev."
        :sources ("lisp/gdev-project-types.el" "lisp/gdev-project-operations.el"
                  "lisp/gdev-auto-modules.el" "lisp/gdev-launch.el" "lisp/gdev-lib.el" "lisp/gdev-compilation.el"
                  "modules/ui/workbench/gdev-workbench-operations.el"
                  "lisp/gdev-cli.el" "bin/gdev-cli-entry.el"
                  "bin/gdev" "bin/gdev-bootstrap-macos" "bin/gdev-startup-check.el" "lisp/gdev-install.el"
                  "modules/tools/build/config.el" "modules/tools/build/gdev-make.el"
                  "modules/tools/build/gdev-project-control.el" "modules/tools/build/gdev-mise.el"
                  "modules/lang/python/config.el" ".gdev-project.eld"
                  "test/behavior/project.feature" "test/gdev-project-bdd-test.el" "test/requirements-project-build.txt"
                  "docs/operazioni-progetto.md"
                ".github/workflows/ci.yml"
                "test/gdev-gui-startup-test.py"
                "test/gdev-gui-startup-check.el"
                "test/gdev-gui-startup-runner-test.py"
                "test/gdev-install-test.el"
                ".gdev-assurance/procedures/cli.lavorazione")
        :tests ("gdev-test-project-operation-external-document-and-control-keep-their-project"
                 "gdev-test-project-operation-fileless-task-in-subproject"
                 "gdev-test-project-operation-nested-project-debug-and-codex"
                 "gdev-test-project-build-root-follows-the-build-module"
                 "gdev-test-auto-modules-first-file-matches-language-module-associations"
                 "gdev-test-project-operation-distribution-keeps-rust-opt-in"
                 "gdev-test-project-operation-control-follows-language-dispatch"
                 "gdev-test-project-operation-parity-keeps-language-inside-workspace"
                 "gdev-test-auto-modules-language-prefix-keeps-specific-and-personal-keys"
                 "gdev-test-corfu-completes-local-project-and-data-files"
                 "gdev-test-corfu-falls-back-after-eglot-request-error"
                 "gdev-test-corfu-bounds-only-interruptible-eglot-queries"
                 "gdev-test-auto-modules-go-retains-commands-without-grammars"
                 "gdev-test-auto-modules-batch-grammar-respects-explicit-choices"
                 "gdev-test-corfu-fills-language-gaps-locally"
                 "gdev-test-auto-modules-personal-associations-precede-language-defaults"
                 "gdev-test-behavior-lsp-javascript-without-manifest"
                 "gdev-test-behavior-lsp-typescript-without-grammar"
                 "gdev-test-behavior-lsp-deno-respects-workspace-settings"
                 "gdev-test-corfu-timer-respects-selected-window-during-background-work"
                 "gdev-test-corfu-completes-new-code-and-preserves-case"
                 "gdev-test-corfu-yields-to-server-and-falls-back-on-empty-results"
                 "gdev-test-forks-editor-sly-offline-completion"
                 "gdev-test-forks-editor-indent-guides-classic-cc"
                 "gdev-test-project-operation-nested-project-keeps-parent-profiles-separate"
                 "gdev-test-project-operation-respects-a-project-at-the-current-directory"
                 "gdev-test-project-operation-task-stays-in-an-unmarked-workspace"
                 "gdev-test-make-recognizes-folders-without-git-for-every-marker"
                "gdev-test-project-operation-fileless-editor-uses-workspace-and-keeps-explicit-context"
                "gdev-test-make-default-build-produces-a-real-executable"
                "gdev-test-make-variables-are-data-and-persist-per-project"
                "gdev-test-project-operation-declarations-refresh-and-respect-personal-choices"
                "gdev-test-project-operation-activates-languages-without-a-document"
                "gdev-test-project-operation-perl-generates-makefile-builds-and-tests"
                "gdev-test-project-operation-perl-syntax-failure-is-a-build-failure"
                "gdev-test-project-operation-perl-uses-one-root-from-a-nested-document"
                "gdev-test-project-operation-perl-root-without-build-module"
                "gdev-test-project-operation-python-compiles-sources-and-reports-errors"
                "gdev-test-project-operation-python-builds-distributable-packages"
                "gdev-test-project-operation-model-detects-false-readiness-and-success"
                "gdev-test-project-operation-model-detects-an-unclassified-provider"
                "gdev-test-project-operation-control-is-passive-and-actions-retain-root"
                "gdev-test-project-operation-task-keeps-the-explicit-project"
                "gdev-test-project-operation-task-waits-before-reading-the-catalog"
                "gdev-test-project-operation-python-prepares-tools-in-one-step"
                "gdev-test-project-operation-python-preparation-stops-and-preserves-incomplete-environments"
                "gdev-test-project-operation-configure-refreshes-native-and-declared-projects"
                "gdev-test-project-operation-configure-handles-fast-processes-and-empty-starts"
                "gdev-test-project-operation-configure-keeps-failures-and-changed-contexts"
                "gdev-test-project-operation-cancellation-prevents-success-followups"
                "gdev-test-project-operation-model-rejects-late-success-after-stop"
                "gdev-test-install-launcher-keeps-checkout-profile-and-arguments"
                "gdev-test-install-launcher-preserves-unrelated-apps-and-links"
                "gdev-test-install-startup-receipt-rejects-errors-and-missing-interface"
                "test/gdev-cli-contract-test.py"
                "gdev-test-behavior-project-compilazione-cpp-senza-git-e-con-obiettivo-predefinito"
                "gdev-test-behavior-project-preparazione-automatica-dei-test-perl"
                "gdev-test-behavior-project-compilazione-dei-sorgenti-python"
                "gdev-test-behavior-project-test-python-dalla-cartella-senza-un-documento-aperto"
                "gdev-test-behavior-project-un-errore-di-compilazione-conserva-il-percorso-di-recupero"
                "gdev-test-behavior-project-configurazione-condivisa-dalla-sottocartella"
                "gdev-test-behavior-project-preparazione-python-senza-ambiente-preliminare"
                "gdev-test-install-standard-entry-preserves-originals-and-is-idempotent"
                "gdev-test-install-standard-entry-preserves-directory-and-broken-links"
                "gdev-test-install-standard-entry-rolls-back-before-publication"
                "gdev-test-install-standard-entry-backs-up-shadowing-bytecode"
                "test/gdev-gui-startup-runner-test.py"))
   (:id "GDEV-P15" :version 2
        :statement "Comandi scritti, dettatura e lettura italiana devono integrarsi con le azioni e il contesto dell'editor, senza dipendenze vocali obbligatorie. Il riconoscitore facoltativo deve essere costruito dal fork gipidevdor/whisper.cpp alla revisione dichiarata e verificare origine, revisione e impronta dell'eseguibile, distintamente dai pesi GGML."
        :origin "Mandato dell'utente: integrazione italiana, licenze compatibili, Whisper facoltativo, dipendenze minime"
        :rationale "Usare l'editor con testo e voce senza perdere il controllo del documento o scaricare modelli implicitamente"
        :category functional :priority must :criticality normal :owner "Manutentori di GDev"
        :status accepted :applicability applicable :method test :procedure "GDEV-VERIFY"
        :acceptance "Comandi scritti e vocali condividono grammatica e catalogo; sequenze incomplete non applicano effetti parziali. La lettura usa voci di sistema. Risposte superate, cambi di documento e arresti non scrivono altrove e rilasciano l'audio. Il riconoscimento è disattivato per impostazione iniziale; solo l'attivazione esplicita prepara modello e strumenti. Download riprendibile, dimensione, SHA-256, origine e licenza sono verificati. Le prove acustiche reali restano distinte dalle simulazioni senza microfono."
        :sources ("lisp/gdev-voice.el" "lisp/gdev-voice-italian.el" "lisp/gdev-voice-audio.el"
                  "lisp/gdev-voice-backend.el" "lisp/gdev-voice-view.el"
                  "lisp/gdev-keys.el" "lisp/gdev-commands.el" "modules/config/default/config.el"
                  "modules/ui/workbench/gdev-menu.el" "bin/gdev-voice-prepare.py"
                  "bin/gdev-voice-models.json" "vendor/pacchetti.el" "vendor/elpa/earwig-0.2.0/GDEV.md"
                  "vendor/licenze/Whisper-MIT.txt" "test/behavior/voice.feature" "docs/voce.md")
        :tests ("gdev-test-voice-command-edits-the-real-document-and-can-undo"
                "gdev-test-voice-upstream-contracts-have-verified-provenance"
                "gdev-test-voice-loads-the-local-fork-before-an-elpa-namesake"
                "gdev-test-voice-canceled-preparation-can-be-started-again"
                "gdev-test-voice-preparation-completion-does-not-stop-reading-or-enable-after-cancel"
                "gdev-test-voice-readiness-requires-a-real-health-response"
                "gdev-test-voice-command-keeps-literals-and-validates-the-whole-chain"
                "gdev-test-voice-disabled-does-not-install-start-or-download"
                "gdev-test-voice-context-and-human-edit-invalidate-pending-text"
                "gdev-test-voice-late-result-cannot-affect-a-new-session"
                "gdev-test-voice-cancel-releases-recorders-requests-files-and-hooks"
                "gdev-test-voice-italian-dictation-keeps-punctuation-and-literal-words"
                "gdev-test-voice-reading-uses-stdin-selection-and-native-controls"
                "gdev-test-voice-view-opens-without-audio-and-preserves-document"
                "gdev-test-behavior-voice-selezione-strutturale-e-modifica-annullabile"
                "gdev-test-behavior-voice-sequenza-incompleta-senza-effetti-parziali"
                "test/gdev-voice-contract-test.py" "test/gdev-cli-contract-test.py"))
   (:id "GDEV-P16" :version 1 :statement "I cataloghi esterni conservano autorità, stati e provenienza e rifiutano viste superate o record ambigui."
    :origin "Mandato utente, integrazione di GlifiStore" :rationale "Ogni errore generale produce una regressione riutilizzabile."
    :category data :priority must :criticality high :owner "Manutentori GDev" :status accepted :applicability applicable
    :acceptance "Fonti modificate, aggiunte, rimosse o esterne e record duplicati producono una diagnosi riproducibile."
    :method test :sources ("lisp/gdev-project-catalog.el" "lisp/gdev-project.el" "lisp/gdev-project-store.el" "lisp/gdev-work.el" "lisp/gdev-assurance.el" "lisp/gdev-assurance-api.el")
    :tests ("gdev-test-project-catalog-preserves-source-status-and-no-approval"
            "gdev-test-project-catalog-invalidates-change-add-delete-and-snapshot"
            "gdev-test-project-catalog-rejects-duplicate-ids-paths-and-escaping-symlinks"
            "gdev-test-project-catalog-malformed-missing-and-future-versions-fail-closed"
            "gdev-test-project-catalog-json-order-and-agent-query-are-stable"
            "gdev-test-project-catalog-workbench-keeps-source-identity-and-opening"
            "gdev-test-project-catalog-work-procedure-refusal-names-the-contract"
            "test/gdev-cli-contract-test.py") :procedure "GDEV-AGENT-PROJECT")
   (:id "GDEV-P17" :version 1 :statement "Codex usa sessioni isolate per radice e il server MCP della distribuzione, conservando le protezioni configurate dalla persona."
    :origin "Mandato utente, integrazione Codex" :rationale "Stesse operazioni di progetto per persone e agenti."
    :category interface :priority must :criticality high :owner "Manutentori GDev" :status accepted :applicability applicable
    :acceptance "Argv senza shell, radici omonime distinte, ripresa nativa e arresto limitato al progetto corrente."
    :method test :sources ("lisp/gdev-codex.el" "modules/tools/agent/config.el")
    :tests ("gdev-test-codex-mcp-is-independent-of-the-external-project"
            "gdev-test-codex-missing-tools-and-stop-without-session-are-actionable"
            "gdev-test-codex-stop-targets-only-the-current-project"
            "gdev-test-codex-preserves-a-buffer-with-the-same-display-name") :procedure "GDEV-AGENT-PROJECT")

   (:id "GDEV-P18" :version 3 :statement "Gli strumenti C++ rispettano il formatter fissato dal progetto, il database CMake attivo e le opzioni dei preset di compilazione e test."
    :origin "Integrazione GlifiStore" :rationale "Evitare formattazioni divergenti e diagnosi basate su un'altra configurazione."
    :category compatibility :priority must :criticality high :owner "Manutentori GDev" :status accepted :applicability applicable
    :acceptance "Una versione diversa è rifiutata prima delle modifiche. clangd e disassemblato ricevono il database dell'albero attivo. I comandi per i preset pubblici o locali conservano parallelismo e opzioni CTest."
    :method test :sources ("modules/lang/cc/config.el" "modules/tools/build/config.el"
                          "vendor/elpa/rmsbolt-20250325.50/rmsbolt.el" "test/gdev-project-native-tools-test.el")
    :tests ("gdev-test-project-native-tools-formatter-pin-fails-before-edits"
            "gdev-test-project-native-tools-clangd-follows-selected-database"
            "gdev-test-project-native-tools-clangd-follows-cmake-without-preset"
            "gdev-test-project-native-tools-clangd-follows-declared-cmake-preset"
            "gdev-test-project-native-tools-cmake-keeps-preset-options"
            "gdev-test-project-native-tools-rmsbolt-follows-cmake-database") :procedure "GDEV-AGENT-PROJECT")
   (:id "GDEV-Q09" :version 4 :statement "Su 30.000 percorsi la mediana a caldo rispetta budget espliciti: tavolozza <50 ms, attività e avvio compilazione <100 ms, ricerca fino al risultato <1000 ms, inserimento <16 ms. Campioni nuovi e finiti, mediana aritmetica per serie pari."
    :origin "Mandato utente: correggere tutti i punti del riesame globale" :rationale "Contratti separati con prove operative obbligatorie"
    :category quality :priority must :criticality high :owner "Manutentori di GDev" :status accepted :applicability applicable
    :acceptance "Banco reale entro tutti i budget; preparazione della cache pubblica di attivazione, del supporto nativo e verifica delle cache hanno durata esplicita. Sul banco Mac dedicato identificato nel rapporto, cache verificata: init <=3 s e primo ridisegno Emacs completato <=5 s; secondo avvio stessa cache <=3 s. Il tempo della successiva validazione AUTO è registrato separatamente e non sostituisce il ridisegno. Le fasi diagnostiche opzionali usano lo stesso riferimento temporale di before-init-time, senza riscrivere i tempi soggetti a soglia. La CI GitHub condivisa esegue gli stessi controlli funzionali e riporta tempi e violazioni senza qualificare le prestazioni; la qualificazione stretta resta predefinita e obbligatoria nella procedura formale. Il primo caricamento non preparato resta una misura separata del loader di sistema." :method test :sources ("early-init.el" "init.el" "lisp/gdev-native-check.el" "lisp/gdev-cli.el" "bin/gdev-bench-workbench.el" "test/gdev-distribution-test.py" "test/gdev-gui-startup-test.py" "test/gdev-gui-startup-check.el")
    :tests ("gdev-test-compile-reuses-finished-output-without-interrupting-its-owner" "gdev-test-native-check-preparation-persists-support-and-protects-native-calls" "gdev-test-startup-checkpoints-are-opt-in-and-batch-safe" "gdev-test-startup-checkpoints-order-serialize-and-remove-owned-observers" "test/gdev-gui-startup-runner-test.py" "test/gdev-distribution-test.py") :procedure "GDEV-VERIFY")
   (:id "GDEV-Q10" :version 3 :statement "La qualificazione esegue compilazione nativa, coperture dichiarate e ingresso grafico reale su macOS; dichiara file non strumentati e applicabilità GUI sulle altre piattaforme."
    :origin "Mandato utente: correggere tutti i punti del riesame globale" :rationale "Contratti separati con prove operative obbligatorie"
    :category quality :priority must :criticality high :owner "Manutentori di GDev" :status accepted :applicability applicable
    :acceptance "Tutti i controlli obbligatori della copia isolata passano; rapporto con impronta sorgenti, tempi e perimetro, senza attribuire copertura globale. La modalità ci-functional della CI condivisa conserva tutti i controlli funzionali e i quattro avvii GUI, con tempi e violazioni dichiarati; FUNCTIONAL_PASSED e performance_qualified falso non sostituiscono il successo della qualificazione stretta sul banco dedicato." :method test :sources ("lisp/gdev-native-check.el" "test/gdev-core-paths-test.el" "test/gdev-gui-startup-runner-test.py" "test/gdev-distribution-runner-test.py" "test/gdev-distribution-test.py" "test/gdev-coverage.el" ".github/workflows/ci.yml")
    :tests ("gdev-test-native-check-uses-effective-caches-and-keeps-child-writes-isolated" "gdev-test-native-check-isolates-profile-and-requires-positive-native-receipt" "gdev-test-native-check-preserves-public-flags-and-excludes-private-initialization" "gdev-test-native-check-excludes-effective-private-overrides-and-rejects-missing-modules" "gdev-test-native-check-rejects-real-bytecode-fallback" "gdev-test-native-check-rejects-missing-receipts-and-failed-children" "gdev-test-native-check-timeout-stops-the-child-and-cleans-profile" "gdev-test-native-check-preparation-persists-support-and-protects-native-calls" "gdev-test-native-check-preparation-rejects-absent-failed-and-invalid-receipts" "gdev-test-native-check-preparation-requires-a-delivered-writable-cache" "gdev-test-native-check-preparation-preserves-custom-target-and-rejects-disabled-support" "gdev-test-native-check-cli-prepares-before-verification-and-stops-on-failure" "test/gdev-gui-startup-runner-test.py" "test/gdev-distribution-runner-test.py" "test/gdev-distribution-test.py") :procedure "GDEV-VERIFY")
   (:id "GDEV-P19" :version 1 :statement "MCP applica il limite in byte UTF-8 a ogni richiesta anche durante un’azione in corso, indipendentemente dalla frammentazione."
    :origin "Mandato utente: correggere tutti i punti del riesame globale" :rationale "Contratti separati con prove operative obbligatorie"
    :category functional :priority must :criticality high :owner "Manutentori di GDev" :status accepted :applicability applicable
    :acceptance "Righe complete, residui, frammentazione e filtri rientranti rispettano lo stesso limite per richiesta." :method test :sources ("lisp/gdev-mcp-server.el" "test/gdev-mcp-test.el")
    :tests ("gdev-mcp-server-enforces-the-limit-on-complete-lines-and-residual-bytes" "gdev-mcp-server-limits-each-line-and-preserves-valid-aggregate-input" "gdev-mcp-server-rejects-oversize-input-while-an-action-is-running") :procedure "GDEV-VERIFY")
   (:id "GDEV-P20" :version 1 :statement "L’aggiornamento ordinario accetta solo una Versione di riferimento consolidata con ricevuta firmata da un firmatario esterno configurato. Seguire il ramo richiede la scelta esplicita di sviluppo."
    :origin "Mandato utente: correggere tutti i punti del riesame globale" :rationale "Contratti separati con prove operative obbligatorie"
    :category functional :priority must :criticality high :owner "Manutentori di GDev" :status accepted :applicability applicable
    :acceptance "Riferimenti mancanti, non consolidati o non fidati sono rifiutati prima del merge; solo fast-forward e revisione precedente conservata. I firmatari interni al checkout sono rifiutati anche con alias Unicode e modifiche concorrenti ai metadati della directory." :method test :sources ("lisp/gdev-cli.el" "lisp/gdev-file-scope.el" "bin/gdev-assurance-check" "test/gdev-assurance-git-test.py" "test/gdev-file-scope-test.el")
    :tests ("gdev-test-file-scope-boundaries-and-future-files" "gdev-test-file-scope-symlinks-and-hardlinks" "gdev-test-file-scope-case-aliases-use-real-filesystem-identity" "gdev-test-file-scope-real-metadata-churn-keeps-directory-identity" "gdev-test-file-scope-unicode-aliases-preserve-physical-boundaries" "gdev-test-file-scope-cannot-mistake-missing-identity-for-outside" "gdev-test-file-scope-delegates-file-handlers" "gdev-test-file-scope-delegates-remote-operations" "gdev-test-file-scope-reference-signers-remain-external-during-churn" "gdev-test-file-scope-startup-check-loads-without-core-or-search-path" "test/gdev-assurance-git-test.py" "test/gdev-cli-contract-test.py") :procedure "GDEV-VERIFY")
   (:id "GDEV-Q11" :version 1 :statement "Il profilo toolchain registra versioni e impronte Homebrew, Perl e Quicklisp per sistema e architettura. La preparazione vincolata rifiuta lacune e divergenze prima degli effetti."
    :origin "Mandato utente: correggere tutti i punti del riesame globale" :rationale "Contratti separati con prove operative obbligatorie"
    :category quality :priority must :criticality high :owner "Manutentori di GDev" :status accepted :applicability applicable
    :acceptance "Capture e verifica non installano strumenti; --locked richiede un profilo completo e identico, con limiti di ricostruzione dichiarati." :method test :sources ("bin/gdev-toolchain-lock.py" "bin/gdev-bootstrap-macos" "bin/gdev-bootstrap-pins.json" "Brewfile" "cpanfile")
    :tests ("test/gdev-toolchain-lock-test.py") :procedure "GDEV-VERIFY")
)
	  :procedures
	  ((:id "GDEV-AGENT-PROJECT" :version 1 :title "Cataloghi esterni e Codex" :mode verification :types ("feature" "bugfix" "refactor" "docs")
      :requirements ("GDEV-P16" "GDEV-P17" "GDEV-P18")
      :steps ((:id "agents" :plan ".gdev-assurance/procedures/agent-project.lavorazione" :timeout 180 :replay safe :required t
               :outputs nil :inputs ("test/gdev-project-catalog-test.el" "test/gdev-codex-test.el" "test/gdev-project-native-tools-test.el"))))
     (:id "PROC-FEATURE" :version 1 :title "Feature" :types
		("feature") :requirements nil :snippets nil :outputs
		("docs/assicurazione/generati/project.md") :steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "verify" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "PROC-BUGFIX" :version 1 :title "Bugfix" :types
		("bugfix") :requirements nil :snippets nil :outputs
		("docs/assicurazione/generati/project.md") :steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "verify" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "PROC-REFACTOR" :version 1 :title "Refactor" :types
		("refactor") :requirements nil :snippets nil :outputs
		("docs/assicurazione/generati/project.md") :steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "verify" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "PROC-DOCS" :version 1 :title "Docs" :types ("docs")
		:requirements nil :snippets nil :outputs
		("docs/assicurazione/generati/project.md") :steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "documents" :plan
		      ".gdev-assurance/procedures/documents.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "PROC-DEPENDENCY" :version 1 :title "Dependency"
		:types ("dependency") :requirements nil :snippets nil
		:outputs ("docs/assicurazione/generati/project.md")
		:steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "verify" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "PROC-RELEASE" :version 1 :title "Release" :types
		("release") :requirements nil :snippets nil :outputs
		("docs/assicurazione/generati/project.md") :steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "verify" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification)
	   (:id "GDEV-VERIFY" :version 3 :title
		"Verifica completa della distribuzione" :types
		("feature" "bugfix" "refactor" "release")
		:requirements
		("GDEV-P01" "GDEV-P02" "GDEV-P03" "GDEV-P04"
		 "GDEV-P05" "GDEV-P06" "GDEV-P07" "GDEV-P08"
		 "GDEV-P09" "GDEV-Q01" "GDEV-Q02" "GDEV-Q03"
		 "GDEV-Q04" "GDEV-Q05" "GDEV-Q06" "GDEV-Q07" "GDEV-P10" "GDEV-P11" "GDEV-P12" "GDEV-Q08" "GDEV-P13" "GDEV-P14" "GDEV-P15" "GDEV-Q09" "GDEV-Q10" "GDEV-P19" "GDEV-P20" "GDEV-Q11")
		:outputs
		("docs/assicurazione/generati/project.md"
		 ".gdev/assurance/reports/reliability.json" ".gdev/assurance/reports/distribution-verification/result.json")
		:steps
		((:id "preflight" :plan
		      ".gdev-assurance/procedures/preflight.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "model" :plan
		      ".gdev-assurance/procedures/verify.lavorazione"
		      :timeout 60 :replay safe :required t)
		 (:id "reliability" :plan
		      ".gdev-assurance/procedures/reliability.lavorazione"
		      :timeout 900 :replay safe :required t)
		 (:id "ert" :plan
		      ".gdev-assurance/procedures/ert.lavorazione"
		      :timeout 900 :replay safe :required t)
		 (:id "cli" :plan
		      ".gdev-assurance/procedures/cli.lavorazione"
		      :timeout 300 :replay safe :required t)
		 (:id "git" :plan
		      ".gdev-assurance/procedures/git.lavorazione"
		      :timeout 300 :replay safe :required t)
		 (:id "distribution" :plan ".gdev-assurance/procedures/distribution.lavorazione"
                  :timeout 1800 :replay safe :required t :outputs
                  (".gdev/assurance/reports/distribution-verification/result.json"))
             (:id "report" :plan
		      ".gdev-assurance/procedures/report.lavorazione"
		      :timeout 60 :replay safe :required t :outputs
		      ("docs/assicurazione/generati/project.md")))
		:purpose
		"Guidare il lavoro dichiarato e produrre controlli tracciati"
		:preconditions
		"Progetto compilato, requisiti risolti e input dei passi disponibili"
		:permissions
		"Effetti limitati alle azioni dichiarate; approvazioni riservate al nucleo"
		:success
		"Tutti i passi obbligatori riusciti e uscite dichiarate presenti"
		:failure
		"Giornale conservato; primo errore obbligatorio interrompe la procedura"
		:interruption
		"Annullamento cooperativo e arresto dei figli; esiti precedenti conservati"
		:recovery
		"Riprendere solo con contesto invariato e uscite coerenti; riconciliare gli effetti manuali"
		:mode verification))
	  :snippets
	  ((:id "SNIP-PROJECT" :version 1 :description "Progetto"
		:language "markdown" :template
		".gdev-assurance/snippets/project.tmpl" :parameters
		((:name "name" :required t :reason "Nome")
		 (:name "id" :required t :reason "Identificativo")
		 (:name "owner" :required t :reason "Responsabile")
		 (:name "purpose" :required t :reason "Scopo"))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("markdown" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-PROJECT, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-REQUIREMENT" :version 1 :description "Requisito"
		:language "markdown" :template
		".gdev-assurance/snippets/requirement.tmpl"
		:parameters
		((:name "id" :required t :reason "Identificativo")
		 (:name "title" :required t :reason "Titolo")
		 (:name "statement" :required t :reason "Requisito")
		 (:name "acceptance" :required t :reason
			"Criterio di accettazione")
		 (:name "owner" :required t :reason "Responsabile"))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("markdown" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-REQUIREMENT, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-WORK" :version 1 :description "Lavorazione"
		:language "markdown" :template
		".gdev-assurance/snippets/work.tmpl" :parameters
		((:name "id" :required t :reason "Identificativo")
		 (:name "title" :required t :reason "Titolo")
		 (:name "purpose" :required t :reason "Scopo")
		 (:name "requirement" :required t :reason
			"Requisito di origine")
		 (:name "procedure" :required t :reason "Procedura"))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("markdown" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-WORK, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-PROCEDURE" :version 1 :description "Procedura"
		:language "markdown" :template
		".gdev-assurance/snippets/procedure.tmpl" :parameters
		((:name "id" :required t :reason "Identificativo")
		 (:name "title" :required t :reason "Titolo")
		 (:name "purpose" :required t :reason "Scopo")
		 (:name "preconditions" :required t :reason
			"Prerequisiti")
		 (:name "acceptance" :required t :reason
			"Criterio di accettazione"))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("markdown" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-PROCEDURE, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-FUNCTION" :version 1 :description
		"Funzione Emacs Lisp" :language "emacs-lisp" :template
		".gdev-assurance/snippets/function.tmpl" :parameters
		((:name "name" :required t :reason "Nome" :type symbol)
		 (:name "purpose" :required t :reason "Scopo" :type
			string))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("emacs-lisp" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-FUNCTION, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-TEST" :version 1 :description
		"Test ERT da completare" :language "emacs-lisp"
		:template ".gdev-assurance/snippets/test.tmpl"
		:parameters
		((:name "name" :required t :reason "Nome" :type symbol)
		 (:name "purpose" :required t :reason "Scopo" :type
			string)
		 (:name "requirement" :required t :reason
			"Requisito di origine" :type string))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("emacs-lisp" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-TEST, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-DOCUMENTATION" :version 1 :description
		"Documentazione" :language "markdown" :template
		".gdev-assurance/snippets/documentation.tmpl"
		:parameters
		((:name "title" :required t :reason "Titolo")
		 (:name "content" :required t :reason "Contenuto")
		 (:name "status" :required nil :default "Bozza"
			:reason "Stato del documento" :type text))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("markdown" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-DOCUMENTATION, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-CONFIGURATION" :version 1 :description
		"Configurazione dati" :language "emacs-lisp" :template
		".gdev-assurance/snippets/configuration.tmpl"
		:parameters
		((:name "purpose" :required t :reason "Scopo" :type
			string)
		 (:name "id" :required t :reason "Identificativo"
			:type string))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("emacs-lisp" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-CONFIGURATION, compila i parametri, esamina l'anteprima e crea un file nuovo")
	   (:id "SNIP-ERROR" :version 1 :description
		"Gestione degli errori" :language "emacs-lisp"
		:template ".gdev-assurance/snippets/error.tmpl"
		:parameters
		((:name "name" :required t :reason "Nome" :type string))
		:scope
		"Progetto formale; inserimento letterale senza esecuzione"
		:tags ("emacs-lisp" "assurance") :prerequisites
		("Parametri richiesti compilati e file di destinazione libero")
		:checks
		("Anteprima prima della scrittura"
		 "Conflitti e percorsi verificati")
		:example
		"Scegli SNIP-ERROR, compila i parametri, esamina l'anteprima e crea un file nuovo"))
	  :artifacts
	  ((:id "PROJECT-REPORT" :type report :path
		"docs/assicurazione/generati/project.md" :sources
		(".gdev-assurance/project.eld") :required t))
	  :purpose
	  "Fornire una postazione Emacs e una piattaforma di sviluppo governato che applica a se stessa requisiti, procedure e controlli."
	  :scope
	  "Nucleo Lisp, moduli distribuiti, fork inclusi, CLI, MCP, documentazione e automazioni del repository. Le tassonomie protette senza fonti complete restano esplicitamente da integrare."
	  :owner "Manutentori di GDev" :context
	  "Emacs 30.1 e successivi; macOS con finestra nativa e uso da terminale; CI Linux e macOS. Stato e configurazione privata esterni al checkout."
	  :verification
	  "ERT, contratti Python di CLI/MCP/Git, modello finito, guasti SQL, crash DELETE/WAL, generazione di sequenze, mutazioni, compilazione e avvio isolati."
	  :validation
	  "Percorsi reali da tastiera, puntatore, menu, CLI e MCP. Verifica nativa di temi chiaro/scuro, spazio ristretto, chiusura, conferma e annullamento; eventuali prove impedite sono registrate come mancanti."
	  :configuration
	  "Sorgenti versionati in Git, registro dei fork, manifesti .eld letti come dati, migrazioni append-only e impronte di ogni contesto verificato."
	  :release
	  "Controlli obbligatori superati sulla revisione candidata; rapporto ed evidenze correnti; approvazioni umane e configurazione remota richieste restano separate e visibili."
	  :maintenance
	  "Correggere regressioni con prove riproducibili, migrare esplicitamente schemi e standard, conservare la storia e ripetere le verifiche invalidate."
	  :stakeholders
	  ("Utilizzatori di GDev" "Manutentori" "Agenti e CI")
	  :constraints
	  ("Compatibilità minima Emacs 30.1"
	   "Nessuna dipendenza da modelli linguistici nel nucleo"
	   "Nessuna approvazione umana sintetica nel progetto reale")
	  :risks
	  ((:id "RISK-01" :description
		"Prove o indici incompleti possono produrre attestazioni indebite"
		:mitigation
		"Copertura esplicita, gate e invalidazione tramite impronte"
		:owner "Manutentori di GDev")
	   (:id "RISK-02" :description
		"Un agente con eval condivide il processo e può alterare le regole locali"
		:mitigation
		"Verificatore esterno e ricevute; configurazione remota ancora esplicita"
		:owner "Manutentori di GDev"))
	  :source-roots
	  ("lisp" "modules" "vendor" "test" "bin" "templates" "docs"
	   ".github" ".gdev-assurance" ".agents")
	  :source-files
	  ("AGENTS.md" "README.md" "early-init.el" "init.el"
	   ".gitignore" "LICENSE"))
```
