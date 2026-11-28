<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

# Compilazione Emacs Lisp negli audit

Per un controllo architetturale o delle convenzioni Lisp, esegui
`./bin/gdev compile --native -w` in una copia isolata con i moduli da
verificare. Leggi gli avvisi del bytecode e quelli dei processi di
compilazione nativa. I processi separati rivelano dipendenze e legami
dinamici che gli altri moduli possono aver già dichiarato nel processo
che compila il bytecode.

Usa percorsi assoluti per `GDEV_STATE_DIR` e `GDEV_USER_DIR`: un processo
di compilazione nativa può partire da una cartella diversa dal chiamante.

Un `require` nel corpo di una funzione non rende disponibili le macro durante
la compilazione a freddo. Se il ponte usa una macro SQL definita nel nucleo,
sposta quell'ambito in una funzione pubblica del modulo proprietario e dichiara
la funzione nel ponte. Controlla anche l'oggetto nativo: un bytecode compilato
dopo aver caricato tutti i moduli può nascondere questo errore. Esegui una
richiesta reale al ponte dopo l'avvio ordinario per osservare l'esito.

Risali al sorgente di ogni avviso pertinente, anche quando deriva
dall'espansione di una macro di un pacchetto incluso. Conferma le firme
delle API nella versione minima supportata. Dopo una correzione ripeti
la compilazione e verifica il caricamento con l'avvio ordinario.

Nella copia isolata escludi gli artefatti per percorso, non tutti gli elementi
con lo stesso nome. Per esempio, la cartella di stato `tree-sitter/` è
rigenerabile, ma `modules/tools/tree-sitter/` contiene sorgenti necessari.
Confronta tutti i percorsi restituiti da `git ls-files` con la copia, comprese
le modifiche e i file nuovi. Se manca un modulo, ripristinalo e ripeti la
compilazione prima di interpretare gli avvisi o verificare l'avvio.

Un sottoprocesso `--batch -Q -L lisp` non eredita `load-prefer-newer` dal
processo di prova: può caricare bytecode vecchio anche dopo una modifica.
Per una prova sui sorgenti imposta quella variabile prima dei `require`;
per il codice nativo usa una copia compilata aggiornata e l'avvio ordinario.
Tieni distinti i due riscontri quando interpreti un errore di caricamento.

Su macOS pubblica una cache nativa preparata altrove con una sostituzione
atomica: copia ogni oggetto `.eln` in un file temporaneo nella cartella
di destinazione, poi rinominalo sul nome finale. Non riscrivere l'inode
di un oggetto firmato già caricato: la verifica delle pagine di macOS può
terminare un nuovo processo con `Code Signature Invalid`. Conserva i tempi
dei file e verifica il caricamento da quella cache in un processo batch
separato. Una finestra già aperta mantiene il codice che aveva caricato.

Per la persistenza SQLite, prova anche una cartella di stato assente e due
processi consecutivi, registrando sia la versione di Emacs sia
`sqlite-version`. La stessa versione di Emacs può usare librerie SQLite
diverse. Una copia con `VACUUM INTO` deve poter creare un file ancora
assente: riserva una cartella temporanea privata e pubblica il database
soltanto dopo la verifica. Inietta un errore dopo la copia per verificare
che non venga pubblicato un risultato incompleto. Per le API con firme
diverse tra versioni, il compilatore controlla anche i rami non eseguiti:
costruisci gli argomenti compatibili prima di invocare la funzione.

Per confrontare versioni maggiori o minori di Emacs, usa copie dei sorgenti
prive di `.elc` e `.eln` compilati con l’altra versione. Anche un bytecode
più recente del sorgente può cambiare la diagnosi. Compila ciascuna copia
con il proprio eseguibile e verifica quale libreria viene effettivamente
caricata prima di correggere un presunto difetto di compatibilità.

`gdev compile --native` termina verificando un avvio ordinario in un processo
con stato e configurazione isolati, leggendo gli ELN dagli stessi percorsi
appena compilati. Conserva durata e riscontro del passo «Verifica del codice
nativo»; un bytecode di ripiego o un errore del nucleo deve farlo fallire.
Controlla `scope` e `private_modules`: la qualificazione isolata riguarda il
nucleo e i moduli distribuiti effettivi. Le estensioni private sono ancora
compilate, ma richiedono una prova separata con la loro configurazione reale;
il profilo sintetico non ne carica definizioni o sostituzioni personali.
La validazione iniziale delle librerie da parte di dyld può essere costosa: va
misurata come preparazione esplicita, senza attribuirla al compilatore o
spostarla dopo il riscontro di disponibilità. Distingui cache nuova non
preparata, cache verificata e secondo avvio della stessa cache. Nelle prove
JSON imposta UTF-8 esplicito anche nei processi figli, per evitare prompt di
codifica in batch durante la registrazione di un errore italiano.

### Supporto nativo delle primitive con advice

Una verifica batch può generare un adattatore nativo nella propria cache
temporanea e poi eliminarlo. Non considerarlo preparato per l'istanza grafica:
verifica l'artefatto nella cache consegnata e l'assenza della stessa
compilazione sincrona durante l'avvio ordinario. Prepara il supporto con il
vero inizializzatore in un worker nuovo, con profilo isolato e destinazione
esplicita, poi esegui la verifica in sola lettura. Registra separatamente
durata ed esito. Non disabilitare gli advice o i trampolini per migliorare
una misura: il codice nativo potrebbe ignorare il comportamento richiesto.

Le fixture che richiedono un compilatore nativo reale devono verificare
anche `(native-comp-available-p)`, non soltanto la presenza delle funzioni.
Nelle build senza supporto, alcune variabili del compilatore non esistono:
prova il salto esplicito prima di creare il figlio e conserva separatamente
il contratto della CLI che rifiuta l'opzione non disponibile.

Per dimostrare la generazione di un oggetto nuovo, usa soltanto la cache
fresca della fixture: una cache ereditata può già fornire l'oggetto corretto.
Riproduci anche quel caso prima di attribuire l'assenza nella prima cache al
prodotto. Nei contratti indipendenti dal compilatore, proteggi soltanto le
operazioni native facoltative e continua a eseguire gli altri scenari.

Se un costo rimane fuori dai tempi dei moduli, usa i checkpoint opt-in
`GDEV_STARTUP_TELEMETRY=1` nella prova GUI. Un `--eval` eseguito dopo l'init
non può ricostruire quelle fasi. Conserva il clock e le soglie originali,
serializza la diagnosi dopo la misura e confronta anche OFF/ON sugli stessi
dati. Le durate inclusive e i contatori GC non sono un profilo CPU.

Un profilo che copia solo ELN e grammatiche non riproduce tutto lo stato
preparato da `sync`: controlla anche la cache di attivazione. Nelle prove
pubbliche generala fresca dal vendor nella destinazione e verifica pacchetti,
provenienza e autoload; non copiare riferimenti a ELPA o configurazioni
private. Conserva separati costo della preparazione e latenza della finestra.

La qualificazione predefinita di `test/gdev-distribution-test.py` conserva
le soglie 3/5/3 obbligatorie sul banco Mac dedicato, identificato nel rapporto.
Riserva il banco durante la misura. La CI condivisa usa esplicitamente
`--mode ci-functional`, che passa `--timing-policy report` alla prova GUI:
tutti i controlli funzionali restano obbligatori e i tempi conservano limiti
e violazioni. Controlla separatamente `functional_ok`, `performance_ok` e
`performance_qualified`; un successo funzionale in CI non qualifica le
prestazioni, neppure quando i campioni rispettano le soglie. Non usare questa
modalità al posto della qualificazione richiesta da `GDEV-VERIFY` e non
riclassificare i fallimenti già archiviati.
