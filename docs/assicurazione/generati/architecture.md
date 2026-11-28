<!-- Generato da GDev; non modificare. Fonti sha256:3b330c0de46282623b4919a53cf6ec348ec1dd29e895fef9e6b472c91f5b5483 -->

# Architettura

## Fonte: docs/architettura.md

# Architettura e criteri di qualità

GDev separa configurazione, servizi del progetto, stato dello spazio e viste.
Il punto d'ingresso è `early-init.el` seguito da `init.el`: prima le cartelle
e i percorsi dei fork, poi il nucleo, i moduli dichiarati e infine le
personalizzazioni private. I moduli pubblicano comandi e capacità nei registri
comuni; menu, Comandi e scorciatoie risolvono quelle dichiarazioni.

```mermaid
flowchart TD
  Entrate[Menu, tasti, Comandi, CLI e agenti] --> Adattatori[Comandi e adattatori]
  Adattatori --> Letture[Facciata di lettura del progetto]
  Adattatori --> Scritture[Facciata delle scritture esplicite]
  Letture --> Dominio[Processo, controlli, prove e tracciabilità]
  Scritture --> Dominio
  Dominio --> Archivio[Archivio SQLite e audit]
  Adattatori --> Stato[Proprietari dello stato dello spazio]
  Stato --> API[gdev-workspace-state]
  Letture --> Viste[Viste e dati memorizzati]
```

## Responsabilità e direzione delle dipendenze

Il nucleo dell'assicurazione in `lisp/` carica senza inizializzare Emacs,
Workbench o i pacchetti personali. Le regole e l'archivio non importano
l'interfaccia. Le dipendenze differite, come le registrazioni delle
lavorazioni, si attivano quando il relativo adattatore è disponibile.

`gdev-assurance-data` possiede le letture elementari; la composizione
`gdev-assurance-project-data` restituisce un modello coerente con una sola
connessione e una sola istantanea SQL. La vista riceve dati, non connessioni.
`gdev-assurance-action-run` possiede l'entrata comune delle scritture di CLI
e Workbench. La conferma di una proposta conserva l'identità di agente e le
regole del nucleo. Il ridisegno usa il modello già ricevuto.

Le azioni dichiarano icone incluse nel repository. Il controllo dei percorsi
funziona anche in batch; se un'icona opzionale non è disponibile, la
primitiva comune conserva il testo alternativo e memorizza l'esito, senza
ripetere accessi al disco durante il ridisegno.

Ogni campo dello spazio ha un proprietario e una regola di vita in
`gdev-workspace-state-fields`. I consumatori leggono attraverso l'API;
le transizioni composte vengono pubblicate insieme. Lo stato del documento
resta nel buffer e quello della finestra nelle sue proprietà.

Le operazioni asincrone conservano identità dello spazio, cartelle e
selezione iniziale. Al completamento cercano lo spazio ancora aperto,
anche se inattivo o spostato. Il registro delle operazioni possiede lo stato
del lavoro: `gdev-workbench-operation-current` legge la registrazione
aggiornata, mentre l'oggetto restituito all'avvio può essere superato.
Un'interruzione impedisce l'attivazione automatica anche se il processo
restituisce un successo tardivo. Il completamento viene pubblicato una volta.

Il lettore dell'ambiente della shell possiede processo, timeout e identità
del profilo; pubblica valori completi dopo una scrittura riuscita. Il
rilevamento dei test conserva separatamente richiesta corrente e registro
diagnostico, rilasciandoli al cambio di progetto o alla chiusura della vista.
La scelta del runtime JavaScript appartiene a `gdev-project-types` e serve
sia i comandi sul documento sia il catalogo dei test.

Il checkpoint confronta revisioni delle bozze e metadati dello spazio.
Legge la disposizione senza ricopiare il testo invariato; movimenti del
cursore e cronologie di navigazione non provocano scritture periodiche.

Le librerie `gdev-ui` e `gdev-layout` sono primitive condivise, conservate
nella cartella Workbench e disponibili al nucleo dei comandi anche quando
il modulo grafico è disattivato. Questa dipendenza intenzionale è distinta
dal nucleo autonomo dell'assicurazione. La dimensione di un file non basta
a giustificarne la suddivisione: i confini seguono dati e responsabilità.

## Dieci criteri verificabili

Le visite condivise dei grafi appartengono a `gdev-graph`, indipendente da
interfaccia e archivio. I moduli del dominio conservano regole e messaggi;
il [catalogo degli algoritmi](../../algoritmi-e-visualizzazione.md) ne dichiara
complessità, condizioni e verifiche. La stessa politica delle sorgenti
alimenta inventario e confronto con l'albero Git.
La [ricognizione della base](../../razionalizzazione-verifica.md) documenta
perimetro, modifiche, misure e controlli sui fork.

| Criterio | Riscontro eseguibile |
| --- | --- |
| Un proprietario per ogni feature | `gdev-test-architecture-features-have-one-owner`. |
| Nessun ciclo nelle dipendenze di caricamento | `gdev-test-architecture-load-dependencies-have-no-cycles`; il controllo distingue require immediati, condizionali e differiti. |
| Dominio indipendente dall'editor | Controllo delle dipendenze del dominio e `gdev-test-assurance-kernel-loads-alone`. |
| Viste separate dalla persistenza | `gdev-test-architecture-assurance-views-do-not-handle-sql-connections` e prova di una sola apertura per il modello del progetto. |
| Stato condiviso attraverso proprietari e API | Test di accesso, ciclo di vita e copertura completa di stato e flussi. |
| Risultati asincroni associati al contesto valido | Test su cambio di progetto, selezione, spazio chiuso, interruzione, duplicazione dell'esito e conservazione del fuoco. |
| Contratti d'ingresso stabili | Test ERT, contratti Python di CLI/MCP e Git, inventario `gdev audit`. |
| Caricamento e compilazione a freddo | Bytecode, compilazione nativa con avvisi e avvio ordinario isolato. Gli avvisi del codice GDev e quelli dei fork si valutano dalla loro origine. |
| Costo delle operazioni frequenti sotto controllo | Suite di latenza, barra di stato senza SQL, ridisegno da dati memorizzati e misure sulle stesse condizioni prima e dopo. |
| Verifiche ripetibili e consegna pulita | CI, `git diff --check`, documenti confrontati con le fonti e rimozione delle copie temporanee. |

I criteri definiscono cosa controllare; il loro esito va riferito alla
revisione e all'ambiente effettivamente provati. La copertura delle righe
richiesta dalla CI si affianca alle prove degli esiti e delle transizioni.
Le verifiche statiche delle dipendenze non pretendono di risolvere tutte le
chiamate Lisp dinamiche. Gli avvii ordinari e i test dei percorsi completano
quel controllo.

I [comandi di verifica](../../../AGENTS.md#comandi-di-verifica-dalla-radice), la
[guida dell'interfaccia](../../interfaccia.md) e le
[dipendenze incluse](../../dipendenze.md) descrivono gli altri contratti del progetto.

## Progetti formali e procedure

`gdev-project` possiede la definizione versionata; `gdev-taxonomy` ricostruisce
le gerarchie con provenienza e lacune. `gdev-project-store` registra istantanee
e controlla i passaggi. `gdev-work` collega le schede operative alle transazioni
esistenti, che restano le sole proprietarie del ciclo di vita.
`gdev-project-templates` espande modelli letterali e controlla le scritture.
`gdev-procedures` fissa i piani, registra avvii ed esiti e richiama il motore
`.lavorazione`; le esecuzioni non sostituiscono lo stato della lavorazione.
`gdev-formal` esplora invarianti finiti del nucleo. `gdev-project-report`
produce un rapporto deterministico dalle fonti. Le dipendenze verso procedure
e schede nei validatori sono differite per evitare cicli di caricamento.

La migrazione 7 estende `assurance_record` con `project` e `run`. Le scritture
restano in transazioni con audit; le letture della vista usano la facciata.
I ridisegni non leggono SQL. Le scansioni di progetti formali si svolgono in
un processo di lettura separato e i risultati vengono applicati soltanto alla
richiesta e allo spazio ancora validi. I figli delle procedure usano cartelle
di stato isolate e si arrestano attraverso il registro delle Operazioni.

## Perimetro della qualificazione

`gdev-file-scope` governa identità e confini dei percorsi locali usati da GDev.
Confronta inode e dispositivo senza attribuire identità a date, dimensioni o
numero di collegamenti, che possono cambiare tra due letture reali. Risolve
i collegamenti e riconosce gli alias Unicode del filesystem attraverso gli
antenati fisici. Un file collegato fisicamente fuori dalla cartella resta
esterno. Se l'identità della radice non è verificabile, il controllo segnala
l'errore anche ai chiamanti che richiedono un percorso esterno. I gestori di
nomi e i percorsi remoti mantengono il comportamento delle primitive Emacs.
Il modulo non modifica globalmente queste primitive e non aggiunge dipendenze.

`test/gdev-distribution-test.py` verifica una copia isolata delle sorgenti
correnti: compilazione nativa, coperture configurate, banco di 30.000 percorsi
e ingresso grafico effettivo su macOS. Il suo rapporto è un'uscita obbligatoria
di `GDEV-VERIFY` versione 3. Un fallimento impedisce il successo della procedura.
La prova di affidabilità precede ERT, che può così verificarne la freschezza
sulla stessa istantanea senza un rapporto preparato da una campagna precedente.
La GUI AppKit è dichiarata non applicabile sulle altre piattaforme, senza
attribuire loro una verifica grafica.

La modalità predefinita `--mode qualification` mantiene obbligatorie le
soglie di avvio sul banco Mac dedicato. La CI GitHub condivisa esegue
esplicitamente `--mode ci-functional`: conserva compilazione nativa,
integrazioni, coperture, banco operativo e tutti e quattro gli avvii GUI,
ma riporta i superamenti delle soglie senza trasformarli in errori funzionali.
Errori di caricamento, ricevute mancanti, identità errate e guasti AUTO
continuano a far fallire la CI. Il rapporto distingue `functional_ok`,
`performance_ok` e `performance_qualified`: quest'ultimo resta falso in CI,
anche con tempi entro soglia. `FUNCTIONAL_PASSED` attesta soltanto la verifica
funzionale; `GDEV-VERIFY` continua a usare la qualificazione stretta.
Il rapporto identifica host e piattaforma del banco; chi esegue la
qualificazione deve riservare il Mac durante le misure. I precedenti tentativi
falliti conservano il loro esito.

Il rapporto elenca separatamente tutti i file Lisp del progetto, quelli
strumentati e quelli non strumentati. Il 100% delle righe dei file selezionati
non è una percentuale globale, né una prova di tutti i rami o delle combinazioni
di moduli. I test funzionali, i guasti e i controlli statici restano evidenze
distinte. Preferenze richiede ora tutte le righe strumentabili come gli altri
gruppi. Requisiti di latenza, trasporto MCP e qualificazione hanno criteri
separati da quelli dell'interazione generale.

La compilazione nativa termina con una verifica esplicita dell'avvio in un
processo isolato, usando gli stessi ELN consegnati. Durata ed esito sono
visibili: un errore di caricamento fa fallire la compilazione. Il caricatore
macOS può impiegare diversi secondi nella prima validazione di librerie
native nuove; quel costo resta registrato nella preparazione. La prova GUI
verifica la cache pubblicata prima di aprire la finestra, registra anche il
costo della preparazione. Sul banco Mac dedicato richiede init entro
3 secondi, primo riscontro entro 5 e secondo avvio della stessa cache entro 3;
sul runner condiviso registra gli stessi tempi e le violazioni. La misura non promette
che la cache del kernel persista dopo un riavvio del sistema.

Le nuove misure comprendono il coordinatore della verifica nativa e il
ciclo dei processi Flymake. Per quest'ultimo Edebug riporta 56/57 righe:
l'offset residuo indica la lista degli argomenti di un callback locale, il
cui corpo è esercitato. Il rapporto conserva il dato senza correggere
artificialmente la percentuale; tutti i casi funzionali devono passare.
Il codice Lisp quotato eseguito dal verificatore figlio non è coperto dalla
strumentazione del coordinatore: lo verificano processi reali e ingressi GUI.
La verifica nativa carica i moduli distribuiti effettivamente selezionati,
conservandone le opzioni, e il nucleo, con configurazione temporanea. Le
estensioni e le sostituzioni private restano compilate, ma sono elencate
nel riscontro come non verificate: possono dipendere da definizioni personali
assenti dal profilo isolato. Un modulo selezionato inesistente resta un errore.
Il controllo non attesta ogni personalizzazione o ogni funzione caricata da ELN.

La verifica nativa legge la lista delle cache effettivamente usata dal
compilatore, incluse quelle personalizzate, e mantiene eventuali nuove
compilazioni del figlio in una cache temporanea. La compilazione delle
estensioni private resta invariata; la qualificazione isolata dichiara
`public-distribution` e ne elenca le esclusioni, senza simulare un init
personale incompleto.

Prima della verifica in sola lettura, la compilazione prepara esplicitamente
anche il supporto nativo degli advice sulle primitive. Un worker nuovo usa
la cache consegnata come destinazione e il profilo isolato, richiamando il
vero inizializzatore dei fornitori automatici. Questo conserva l'advice di
`kill-buffer` ed evita di compilarne l'adattatore durante il primo avvio GUI.
Durata ed esito della preparazione sono distinti dalla successiva verifica;
la cache temporanea del verificatore resta separata dagli oggetti consegnati.

La prova GUI registra il primo ridisegno completato da Emacs dopo la
preparazione della finestra. Attende poi la ricevuta AUTO dell'avvio normale,
con un limite monotono, e ne registra separatamente il tempo di osservazione.
Questa misura non attesta la presentazione dei pixel da parte del compositor
di macOS. Inizializzazione, ridisegno e controlli funzionali restano vincoli
indipendenti; i quattro campioni dei due ingressi, a freddo e a caldo,
conservano tempi e violazioni anche quando un budget viene superato.

Con `GDEV_STARTUP_TELEMETRY=1` e il token della prova GUI, l'avvio raccoglie
checkpoint diagnostici nello stesso clock di `before-init-time`.
`early-init.el` possiede questo stato applicativo, limitato al processo e
non salvato. Nell'uso normale non installa gli agganci diagnostici. La
ricevuta serializza i campioni dopo aver fissato i tempi sottoposti alle
soglie: le differenze fra fasi sono tempi trascorsi inclusivi, non misure
di CPU né attribuzioni automatiche a font, toolkit o singoli moduli.

Il profilo GUI preparato comprende anche la cache di attivazione che il
normale `sync` o `compile` produce. La prova la genera nella destinazione
dal solo catalogo vendor pubblico corrente, verificandone completezza e
provenienza. Non riusa il quickstart del profilo originale, che può contenere
percorsi o pacchetti personali. La preparazione dei file Lisp e bytecode ha
costo e impronte dichiarati prima della verifica nativa; nessuna finestra
aggiuntiva viene aperta per preparare l'avvio misurato.

Ogni tentativo di qualificazione conserva una cartella univoca con log e
riscontri e un manifesto delle loro impronte; il rapporto fisso indica
soltanto l'ultimo tentativo. Timeout e annullamenti arrestano la discendenza
del processo creato prima di archiviare o rimuovere la copia di prova. Un
comando che esce con successo lasciando processi attivi viene rifiutato.

L'arresto della procedura concede al figlio fino a dieci secondi per chiudere
i propri worker, pubblicare le prove e rimuovere le cartelle temporanee;
poi forza la terminazione se il figlio non risponde. Il timeout del passo
è sospeso soltanto durante questa chiusura, che mantiene il proprio limite:
un annullamento resta distinto da un timeout anche durante la pulizia.

La creazione di un progetto invalida le proprietà VC della sola cartella
logica e canonica dopo l'inizializzazione riuscita. Questo evita radici
obsolete nelle cache positive di Emacs 30.1 e in quelle negative successive.
L'estrazione LSP calcola i propri intervalli con le primitive Emacs e conserva
il filtro delle diagnostiche Eglot della revisione corrente nelle versioni
che lo applicano, senza chiamare
l'helper interno rimosso in Emacs 32.
