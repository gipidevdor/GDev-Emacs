# Audit delle viste e dei tempi di risposta

La lavorazione `GT-0009` parte da tre gesti quotidiani. Aprendo due volte Esplora file il fuoco deve rimanere nell’albero. Se Hit aggiorna lo stato del repository mentre il cursore è su **Aggiorna modifiche**, il cursore deve restare sulla stessa azione. Aprendo Copertura prima di avere un rapporto, si deve poter importare un LCOV per la cartella mostrata. I tre casi hanno prove di regressione.

## Viste e pannelli

| Vista | Entrata e azione disponibile | Riscontro |
| --- | --- | --- |
| Esplora file | Vista › Attività › Esplora file, icona e tavolozza selezionano l’albero. ⌘0 alterna albero ed editor. | Seconda selezione e ritorno all’editor verificati separatamente. L’albero conserva il percorso completo delle righe abbreviate. |
| Cerca | Vista › Attività › Cerca. **Cerca un testo…** avvia la ricerca. | Ricerca reale con ripgrep, apertura del risultato e test su richieste superate, scorrimento, selezione e annullamento. |
| Hit | Vista › Attività › Hit. **Apri Hit** entra nello stato Git. **Aggiorna modifiche** rilegge il repository. | Le due azioni conservano un’identità durante il ridisegno. Le righe dei file usano il percorso. |
| Debug dello spazio | Vista › Attività › Debug dello spazio. La sezione Sessione mostra il profilo e i controlli disponibili. | Apertura della vista e del debugger Perl con un processo reale. Gli adattatori DAP espongono le connessioni dello spazio. |
| Test | Vista › Attività › Test. La cartella e il documento determinano i controlli per rilevare ed eseguire i casi. | Rilevamento, errore, registro, ripetizione e annullamento hanno casi dedicati. |
| Lavorazioni | Vista › Attività › Lavorazioni. **Nuova…** e **Apri…** restano disponibili con elenco vuoto. | Aperta sul checkout. L’assicurazione di GT-0009 usa il motore delle procedure del prodotto. |
| Comandi | Contesto, Progetto, Cerca, Terminali, Strumenti. In una finestra stretta il comando di fuoco apre la ricerca delle azioni. | Il catalogo deriva dal menu. I test controllano testo, raggruppamento, scorciatoie e ramo compatto. |
| Struttura e minimappa | Struttura offre **Apri file…** senza un documento e **Riprova** se Imenu fallisce. La minimappa segue il documento e si chiude con ×. | Simboli letti sul sorgente di GDev. I test coprono chiusura, selezione, destinazione e aspetto. |
| Punti di interruzione e Ispezione | **Aggiungi sulla riga** usa l’editor. Senza sessione l’ispettore propone **Apri Debug**. | Entrambi i pannelli aperti. Il flusso Perl verifica il valore osservato durante una pausa. |
| Copertura e Dipendenze | **Importa rapporto LCOV…** e **Scegli manifesto…** sono disponibili a pannello vuoto. | Importazione reale dalla radice mostrata, con aggiornamento a «1 di 1 righe». Entrambi i pannelli sono stati aperti sul checkout. |
| Operazioni, compilazione e output | **Apri cartella…** oppure **Controlla progetto** quando l’elenco è vuoto. Durante una compilazione è disponibile l’interruzione. Dopo un errore **Apri il registro** porta all’output. | Processo reale, codice d’errore, stop, doppio avvio e isolamento tra spazi. |
| Lavorazione, composizione ed esito | Dall’elenco si apre un piano, si modificano i passi, si verifica il piano e si consulta il risultato. | Contratti del motore, gestione delle bozze e procedure di assicurazione. |
| Navigazione, gerarchie e refactoring LSP | Le posizioni e i simboli arrivano dal server del documento. Il pannello espone esiti vuoti e richieste superate. | Casi di contratto e server locale clangd per il banco di digitazione. |
| Anteprima web, terminali, shell e strumenti ospitati | L’anteprima espone **Apri nel navigatore**. Shell, terminali e processi mantengono i rispettivi controlli. | Il contratto comune di disposizione copre i buffer ospitati, incluso un buffer scelto durante la sessione. |
| Cruscotto, Preferenze, Diagnosi, Assicurazione e Voce | Il primo avvio propone **Primi passi…**. Diagnosi offre **Copia rapporto JSON**. Voce espone il comando in italiano. | Apertura sul checkout. Per interagire con microfono, servizi autenticati o pubblicazione esterna occorrono prove distinte. |

Per ripetere l’audit su un altro checkout, `gdev audit` elenca moduli, voci di menu, tasti e azioni contestuali. Per ogni vista controllare il profilo di `gdev-ui-view-setup`, la × della scheda o del Workbench, la bozza alla chiusura e la selezione dopo un aggiornamento. Ripetere con un nome lungo e un elenco vuoto. Confrontare menu, tastiera, puntatore e tavolozza sullo stesso elemento e verificare documento, cartella e fuoco all’arrivo. I test di contratto misurano un contrasto minimo di 4,5:1 nelle due tavolozze. La misura del carattere e la verifica di sovrapposizioni richiedono anche una finestra nativa.

Nel frame nativo di prova su macOS abbiamo aperto tutte e sei le attività nei temi chiaro e scuro a 118 e 82 colonne. In tutte le 24 combinazioni il fuoco era nel riquadro sinistro. In chiaro le azioni usavano `#164781` su `#f4f5f7`, in scuro `#b9d7ff` su `#25262a`. L’ispezione visiva del cruscotto ha verificato etichette, prima azione e ×. Il riscontro delle 24 combinazioni viene dalla lettura del frame dopo il ridisegno. Restano da ispezionare visivamente le sovrapposizioni e il puntatore su ogni pannello ausiliario.

## Prestazioni riproducibili

Eseguire `./bin/gdev bench flussi`. Il comando crea un repository Git temporaneo con 30.000 file, riscalda il percorso e misura cinque invocazioni. La CLI restituisce un codice di errore quando una mediana raggiunge o supera il limite. Il rapporto conserva anche i cinque campioni e la modalità Emacs usata. La CI macOS esegue il banco dopo la sincronizzazione delle grammatiche.

| Azione | Budget della mediana | Fine della misura |
| --- | ---: | --- |
| ⌘P a caldo | 50 ms | Il percorso cercato è disponibile nella tabella di completamento. |
| Cambio di attività | 100 ms | La vista richiesta ha il fuoco a sinistra. |
| Ricerca nel progetto | 1.000 ms | ripgrep ha concluso e la vista contiene il risultato atteso. |
| Inserimento di un carattere | 16 ms | Testo inserito, evidenziazione della riga e chiamata di formattazione della modeline. Con clangd disponibile il banco prova anche un documento C e usa Tree-sitter se installato. |
| Avvio compilazione | 100 ms | Il comando ha restituito il controllo. Fuori dal cronometro la prova attende Make, il codice di uscita e il file prodotto. |

Nel campione locale su Emacs 31.1, ⌘P ha richiesto 1,37 ms, il cambio più lento 7,77 ms (Esplora file), la ricerca 308,13 ms e l’avvio di Make 10,87 ms. L’inserimento con clangd e `c-ts-mode` ha richiesto 0,02 ms. La grammatica C proveniva da una copia dell’installazione locale. I valori sono mediane su questa macchina.

I tempi batch descrivono il lavoro di Emacs e dei processi. La latenza fisica tra un tasto e il ridisegno AppKit richiede una misura grafica separata. La CLI conserva l’ultima misura nell’archivio del profilo che ha chiesto il banco. Si rilegge con `gdev doctor` o `gdev doctor --json`.

## Primo progetto e manutenzione

Dal cruscotto vuoto, **Primi passi…** presenta **Apri una cartella…**. Dopo l’apertura, **Aiuto › Primi passi…** consente di compilare o aprire Debug nello stesso spazio. Il confronto su 32 e 80 colonne ha portato a una sola riga di accesso alla guida. Le tre azioni in linea occupavano spazio anche quando compilazione e debug richiedevano ancora una cartella.

**Strumenti › Sincronizza il profilo GDev** e l’installazione interattiva delle grammatiche usano il pannello di compilazione. La CLI mantiene l’esito sincrono per script e CI. Diagnosi mostra i rimedi per i controlli falliti, la connessione LSP del documento e il numero di connessioni di debug nello spazio. Il rapporto JSON dell’editor include gli esiti recenti delle operazioni con contesto, livello e stato.

Un profilo leggero può usare l’avvio normale con `gdev --profile leggero emacs`. In **Preferenze › Personali › Moduli del profilo…** si scelgono i moduli desiderati. Il monitor di sistema parte su richiesta. Per evitare avvii automatici dei server si può impostare `(setq gdev-lsp-auto-start nil)` nella configurazione privata del profilo. **Avvia Eglot** resta disponibile. `gdev-tree-sitter-auto-max-bytes` e `gdev-tree-sitter-auto-classic-modes` controllano la scelta del modo di editing.

## Contratti per chi estende GDev

| Interfaccia pubblica | Contratto da conservare |
| --- | --- |
| `gdev-workspace-state-get`, `-read`, `-set`, `-update` | Registrare il ciclo di vita di ogni campo. Pubblicare i campi correlati con un unico aggiornamento. Conservare l’identità dello spazio per ogni risposta asincrona. |
| `gdev-ui-view-setup`, `gdev-activity-select` | Il modo dichiara il profilo. La selezione ripetuta della stessa attività mantiene il fuoco. Menu e barra richiamano il comando registrato. |
| `gdev-launch-profile-root`, `gdev-launch-selected` | Risolvere il profilo sulla radice del progetto. Trasmettere la stessa scelta alle fasi successive. |
| `gdev-project-operation-context-root`, `gdev-project-operation-contracts` | Registrare il fornitore e verificarlo dalla cartella. Preparazione, processo, esito, annullamento e recupero devono essere osservabili. |
| `gdev doctor --json` | La versione 1 espone profilo, contesto, controlli, rimedi e misure. I valori di sessione assenti dalla CLI sono `null`. |

Per un cambio incompatibile, conservare il vecchio comando come alias obsoleto con il nome sostitutivo e la versione di deprecazione. Per i formati persistenti usare una versione e una migrazione verificata su dati precedenti. Per le note di rilascio `gdev novita` genera Markdown dai commit successivi all’ultimo tag raggiungibile della forma `vN…`. In assenza di tag considera la cronologia raggiungibile. Un tag di rilascio si associa alla **Versione di riferimento** dopo il consolidamento.

Il flusso di progetto esegue Make, avvia il debugger Perl, legge il valore 42 e chiude lo spazio tornando a quello precedente. La prova di arresto forzato salva il checkpoint, termina il solo Emacs di prova con SIGKILL e recupera la bozza in una seconda istanza, confrontandola anche con il file su disco.

## Esplora file negli spazi con più cartelle

Nella riproduzione del 26 novembre, uno spazio conteneva due progetti, Alfa e Beta. Scegliendo Beta da **Esplora file** attraverso un collegamento simbolico, lo spazio perdeva Alfa. In un profilo con Dired, il comando sul documento di Beta apriva Alfa. Inoltre **Mostra il file aperto nell’albero** sostituiva Cerca con Esplora file prima di segnalare che il documento era esterno.

Le tre regressioni verificano la riga selezionata, le radici, il documento, le notifiche e il fuoco. Coprono anche la rimozione tramite collegamento simbolico, l’apertura di un progetto esterno e la selezione riuscita di un documento interno dopo il rifiuto.

## Riesame trasversale del 28 novembre 2026

La lavorazione GT-0009 comprende il riesame parallelo di nucleo e stato,
viste e operazioni, CLI e trasporto MCP, seguito da revisione incrociata.
Le modifiche già presenti nel checkout sono parte della base verificata.

| Percorso | Difetto riprodotto e comportamento corretto |
| --- | --- |
| Avvio e copie di sicurezza | Una seconda assegnazione cancellava l’esclusione dei file sensibili. Un solo predicato conserva insieme i vincoli nativi di Emacs, quelli sui file remoti e quelli sui nomi sensibili. |
| Checkpoint e uscita | Le bozze persistenti includevano i file sensibili. Il riconoscitore comune ora li esclude anche dopo un cambio delle regole; l’uscita continua a chiederne il salvataggio esplicito. I documenti ordinari e senza nome conservano il recupero. |
| Interrompi operazione | Un errore o C-g durante l’invio dello stop lasciava l’operazione in attesa. Un’uscita non riuscita ripristina la possibilità di riprovare, conservando gli esiti definitivi già pubblicati dallo strumento. |
| Misura dell’avvio | Un avvio fallito poteva riusare il riscontro precedente. Ogni campione ora richiede uscita zero, un nuovo riscontro valido e tempi finiti. Per un numero pari di campioni si calcola la media dei due valori centrali. Gli errori rilasciano i temporanei. |
| Richieste MCP | Una riga completa nello stesso blocco aggirava il limite. Il controllo ora conta byte UTF-8 per riga, compresi residui e ingressi durante un’azione. I test dividono lo stesso flusso a ogni confine di byte, anche all’interno di un carattere. Un prefisso valido conserva lo stesso esito nelle diverse frammentazioni. |
| Interruzione delle procedure da terminale | Emacs batch poteva uscire con codice zero lasciando un figlio attivo e il giornale `RUNNING`. Quando l’API è disponibile, le entrate batch convertono SIGINT nel normale annullamento del motore: esito `CANCELLED`, figlio terminato e blocco rilasciato. La prova reale copre entrambe le entrate; il limite di Emacs 30 e la ripresa dopo arresto esterno sono descritti nella guida del progetto formale. |

La compilazione ripetuta con il solo `exec-path` locale è stata provata con
due processi reali. Emacs conserva già il valore: il riesame ha mantenuto
questa verifica d’integrazione senza aggiungere codice ridondante.

Il banco batch indipendente su 30.000 percorsi ha misurato mediane di
1,65 ms per la tavolozza, 7,36 ms per Esplora, 280,27 ms per la ricerca e
12,22 ms per l’avvio della compilazione. Tutti i budget sono rispettati.
Questo campione usa Emacs 31.1 e `c-mode` con clangd, senza grammatica C nel
profilo isolato; non misura il ridisegno AppKit. Il costo aggiunto della
validazione MCP su righe complete è nell’ordine di due microsecondi per
chiamata al filtro nel microbanco locale: non si attribuisce una
velocizzazione globale al trasporto.

Log, campioni e limiti della campagna finale sono conservati nell’archivio
locale `.gdev/assurance/reports/review-20261128/` e collegati al ciclo di
verifica corrente. L’esclusione dei file sensibili impedisce nuove bozze;
non bonifica copie o archivi preesistenti e non elimina dati personali.
