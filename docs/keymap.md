# Mappa dei tasti e dei comandi italiani

[Scorciatoie](#tasti-funzione) · [Frasi con argomenti](#frasi-con-argomenti-e-sequenze) · [Frasi del catalogo](#frasi-del-catalogo)

Premi `C-h d k` per consultare questa mappa in Emacs. Dopo aver digitato un
prefisso, attendi un istante per vedere le scorciatoie del gruppo.
Nelle scorciatoie, `C` indica Controllo, `M` indica Meta e `S` indica Maiuscole.
Per gli esempi d'uso, consulta i [flussi di lavoro](workflows.md).

Per le scorciatoie personali e le frasi disponibili nel documento corrente,
premi `C-u C-h d k` oppure scegli **Aiuto → Comandi del documento in italiano**.
Rigenera la guida della distribuzione con `./bin/gdev docs`.

## Tasti funzione

| Scorciatoia | Azione | Comando Emacs |
| --- | --- | --- |
| `<f5>` | Avvia o riprendi l'esecuzione passo passo | `gdev-debug-dwim` |
| `S-<f5>` | Termina la sessione di esecuzione passo passo | `gdev-debug-terminate` |
| `C-S-<f5>` | Riavvia la sessione di esecuzione passo passo | `gdev-debug-restart` |
| `C-<f5>` | Esegui il programma | `gdev-run-dwim` |
| `<f6>` | Esegui i test | `gdev-test-dwim` |
| `<f7>` | Compila il progetto | `gdev-build` |
| `S-<f7>` | Configura la compilazione | `gdev-build-configure` |
| `<f8>` | Vai al problema successivo | `next-error` |
| `S-<f8>` | Vai al problema precedente | `previous-error` |
| `<f9>` | Attiva o disattiva il punto di interruzione | `dape-breakpoint-toggle` |
| `<f10>` | Avanza di un passo senza entrare nella funzione | `gdev-debug-next` |
| `<f11>` | Entra nella funzione | `gdev-debug-step-in` |
| `S-<f11>` | Esci dalla funzione | `gdev-debug-step-out` |
| `<f12>` | Vai alla definizione | `gdev-find-definition` |
| `S-<f12>` | Cerca i riferimenti | `gdev-find-references` |

## C-c a — agenti

| Scorciatoia | Azione |
| --- | --- |
| `C-c a C` | menu di Claude Code |
| `C-c a O` | riprendi Codex |
| `C-c a Q` | ferma Codex |
| `C-c a a` | conversazione |
| `C-c a c` | Claude Code |
| `C-c a d` | rivedi modifiche del progetto |
| `C-c a f` | aggiungi file al contesto |
| `C-c a g` | agente |
| `C-c a k` | interrompi |
| `C-c a m` | menu |
| `C-c a o` | Codex |
| `C-c a q` | ferma una sessione di Claude Code… |
| `C-c a r` | riscrivi selezione |
| `C-c a s` | invia |
| `C-c a x` | aggiungi al contesto |

## C-c b — aree di testo

| Scorciatoia | Azione |
| --- | --- |
| `C-c b <left>` | sposta scheda a sinistra |
| `C-c b <right>` | sposta scheda a destra |
| `C-c b K` | chiudi gli altri del progetto |
| `C-c b M` | elimina segnalibro |
| `C-c b R` | rinomina |
| `C-c b S` | salva tutti i file |
| `C-c b [` | precedente |
| `C-c b ]` | successivo |
| `C-c b b` | scegli un'area di testo |
| `C-c b i` | elenca le aree di testo |
| `C-c b k` | chiudi l'area di testo |
| `C-c b m` | imposta segnalibro |
| `C-c b n` | nuova area di testo |
| `C-c b o` | documenti aperti |
| `C-c b r` | ricarica dal disco |
| `C-c b s` | salva |
| `C-c b t` | riapri l’ultima scheda chiusa |
| `C-c b x` | apri Appunti |
| `C-c b y` | copia tutto il testo |
| `C-c b z` | manda in fondo all'elenco |

## C-c c — codice

| Scorciatoia | Azione |
| --- | --- |
| `C-c c .` | area di testo della guida |
| `C-c c ;` | commenta riga |
| `C-c c D` | riferimenti |
| `C-c c E` | anteprima di estrazione |
| `C-c c H` | gerarchia dei tipi |
| `C-c c L` | cursori sulle righe selezionate |
| `C-c c M` | cursori su tutte le occorrenze |
| `C-c c R` | riconnetti server di linguaggio |
| `C-c c S` | ferma server di linguaggio |
| `C-c c Z` | piega/espandi tutto |
| `C-c c a` | azioni sul codice |
| `C-c c c` | compila |
| `C-c c d` | definizione |
| `C-c c e` | valuta |
| `C-c c f` | formatta |
| `C-c c h` | gerarchia delle chiamate |
| `C-c c i` | vai all'implementazione |
| `C-c c j` | altro file (intestazione/sorgente) |
| `C-c c k` | documentazione |
| `C-c c o` | riordina importazioni |
| `C-c c q` | correzione rapida |
| `C-c c r` | rinomina simbolo |
| `C-c c s` | avvia server di linguaggio |
| `C-c c t` | vai alla definizione del tipo |
| `C-c c w` | togli gli spazi a fine riga |
| `C-c c z` | piega o espandi |

## C-c d — esecuzione passo passo

| Scorciatoia | Azione |
| --- | --- |
| `C-c d <` | livello superiore della pila |
| `C-c d >` | livello inferiore della pila |
| `C-c d B` | togli tutti i punti di interruzione |
| `C-c d C` | immagine della memoria |
| `C-c d I` | ispeziona la sessione |
| `C-c d M` | disassembla |
| `C-c d P` | gestisci i punti di interruzione |
| `C-c d R` | interprete interattivo |
| `C-c d W` | debug dello spazio |
| `C-c d a` | collegati a un processo |
| `C-c d b` | punto di interruzione |
| `C-c d c` | continua |
| `C-c d d` | avvia (scegli configurazione) |
| `C-c d e` | punto di interruzione condizionale |
| `C-c d f` | livello della pila delle chiamate |
| `C-c d g` | GDB (GUD) |
| `C-c d h` | interruzione dopo N passaggi |
| `C-c d i` | pannelli informativi |
| `C-c d k` | termina il processo |
| `C-c d l` | punto di registrazione |
| `C-c d m` | memoria |
| `C-c d n` | passo successivo |
| `C-c d o` | esci |
| `C-c d p` | pausa |
| `C-c d q` | termina la sessione |
| `C-c d r` | riavvia |
| `C-c d s` | entra |
| `C-c d t` | scegli il flusso di esecuzione |
| `C-c d u` | fino al cursore |
| `C-c d w` | osserva espressione |
| `C-c d x` | valuta espressione |

## C-c f — file

| Scorciatoia | Azione |
| --- | --- |
| `C-c f C` | copia |
| `C-c f D` | elimina |
| `C-c f P` | file di GDev-Emacs |
| `C-c f R` | rinomina |
| `C-c f S` | salva con nome |
| `C-c f U` | riapri come root |
| `C-c f d` | cartella |
| `C-c f e` | .dir-locals.el del progetto |
| `C-c f f` | apri |
| `C-c f h` | cronologia del file |
| `C-c f l` | copia file:riga |
| `C-c f p` | configurazione privata |
| `C-c f r` | recenti |
| `C-c f s` | salva |
| `C-c f u` | apri come root |
| `C-c f y` | copia nome |

## C-c g — Hit e HitHub

| Scorciatoia | Azione |
| --- | --- |
| `C-c g !` | risolvi i conflitti |
| `C-c g 3` | unisci tre file |
| `C-c g =` | mostra blocco |
| `C-c g B` | autori riga per riga |
| `C-c g D` | differenze strutturali (difftastic) |
| `C-c g F` | richieste e segnalazioni (Forge) |
| `C-c g L` | cronologia del file |
| `C-c g [` | blocco di modifiche precedente |
| `C-c g ]` | blocco successivo |
| `C-c g b` | cambia ramo |
| `C-c g c` | clona |
| `C-c g d` | comandi di Hit |
| `C-c g f` | comandi di Hit per il file |
| `C-c g g` | apri Hit |
| `C-c g h` | HitHub › |
| `C-c g h A` | Account › |
| `C-c g h A a` | accedi a GitHub |
| `C-c g h A c` | cambia account |
| `C-c g h A s` | stato degli account |
| `C-c g h R` | nuova bozza di versione |
| `C-c g h S` | nuova segnalazione |
| `C-c g h a` | esecuzioni (GitHub Actions) |
| `C-c g h b` | apri nel navigatore |
| `C-c g h c` | clona un archivio Git |
| `C-c g h d` | Archivi Git › |
| `C-c g h d d` | scegli l'archivio predefinito |
| `C-c g h d f` | crea un fork |
| `C-c g h d o` | apri le discussioni nel navigatore |
| `C-c g h d p` | apri i progetti nel navigatore |
| `C-c g h d s` | sincronizza il fork |
| `C-c g h g` | pubblica un frammento di codice |
| `C-c g h h` | panoramica dell'archivio |
| `C-c g h i` | identità dell'archivio Git |
| `C-c g h k` | controlli della richiesta |
| `C-c g h l` | esplora richieste di integrazione |
| `C-c g h n` | crea l'archivio su GitHub |
| `C-c g h o` | notifiche |
| `C-c g h p` | nuova richiesta di integrazione |
| `C-c g h r` | esplora versioni pubblicate |
| `C-c g h s` | esplora segnalazioni |
| `C-c g h u` | avvia un flusso automatico |
| `C-c g h w` | segui l'ultima esecuzione |
| `C-c g h y` | copia il collegamento permanente |
| `C-c g o` | collegamento alla riga |
| `C-c g r` | annulla blocco |
| `C-c g s` | prepara il blocco di modifiche |
| `C-c g t` | macchina del tempo |
| `C-c g v` | controllo di versione |

## C-c i — inserisci

| Scorciatoia | Azione |
| --- | --- |
| `C-c i S` | nuovo frammento |
| `C-c i d` | duplica riga/selezione |
| `C-c i e` | emoji |
| `C-c i s` | frammento di codice |
| `C-c i u` | carattere Unicode |
| `C-c i y` | dalla cronologia degli appunti |

## C-c n — note e procedure

| Scorciatoia | Azione |
| --- | --- |
| `C-c n A` | comandi dell’Agenda Org |
| `C-c n a` | agenda |
| `C-c n b` | inserisci una citazione |
| `C-c n c` | aggiungi una nota rapida |
| `C-c n e` | esporta le slide PDF |
| `C-c n l` | memorizza collegamento |
| `C-c n n` | file delle note |
| `C-c n p` | annota la pagina del PDF |
| `C-c n r` | procedura operativa |
| `C-c n s` | cerca nelle note |

## C-c o — apri

| Scorciatoia | Azione |
| --- | --- |
| `C-c o -` | cartella di questo file |
| `C-c o E` | interprete Lisp qui |
| `C-c o M` | risorse del Mac (CPU, RAM, rete) |
| `C-c o O` | apri nel programma predefinito |
| `C-c o P` | processi |
| `C-c o T` | terminale qui |
| `C-c o W` | anteprima web affiancata |
| `C-c o ]` | vai al terminale affiancato |
| `C-c o b` | database SQL |
| `C-c o c` | calcolatrice |
| `C-c o e` | interprete Lisp del progetto |
| `C-c o h` | cruscotto |
| `C-c o m` | pagina di manuale |
| `C-c o n` | nuovo terminale del progetto |
| `C-c o o` | mostra nel Finder |
| `C-c o p` | nuovo terminale con profilo |
| `C-c o r` | interprete interattivo |
| `C-c o s` | affianca un terminale |
| `C-c o t` | terminale (progetto) |
| `C-c o w` | navigatore web |

## C-c p — progetto

| Scorciatoia | Azione |
| --- | --- |
| `C-c p !` | comando nella cartella principale |
| `C-c p &` | comando in secondo piano |
| `C-c p A` | ripeti ultima attività |
| `C-c p C` | configura |
| `C-c p D` | modifica .dir-locals.el |
| `C-c p F` | azzera impostazioni di compilazione |
| `C-c p I` | catalogo degli standard |
| `C-c p K` | interrompi l'operazione |
| `C-c p Q` | riesegui i test falliti |
| `C-c p T` | tutti i test |
| `C-c p V` | rapporto di copertura |
| `C-c p a` | esegui attività… |
| `C-c p b` | aree di testo del progetto |
| `C-c p c` | compila |
| `C-c p d` | apri in Esplora file |
| `C-c p e` | dipendenze del progetto |
| `C-c p f` | apri file |
| `C-c p g` | ripeti l'ultima compilazione |
| `C-c p i` | assicurazione del progetto |
| `C-c p k` | chiudi le aree di testo del progetto |
| `C-c p l` | elenca i promemoria del progetto |
| `C-c p n` | nuovo progetto… |
| `C-c p p` | cambia progetto |
| `C-c p q` | esegui test al cursore |
| `C-c p r` | esegui |
| `C-c p s` | simbolo nel progetto |
| `C-c p t` | test del file o tutti i test |
| `C-c p v` | misura copertura |
| `C-c p x` | pulisci |
| `C-c p y` | tipo di compilazione |

## C-c P — profilazione

| Scorciatoia | Azione |
| --- | --- |
| `C-c P P` | profila secondo il contesto |
| `C-c P a` | errori di memoria (ASan) |
| `C-c P b` | misura l'avvio di Emacs |
| `C-c P c` | copertura dei test |
| `C-c P e` | profila Emacs |
| `C-c P f` | grafico a fiamma di un processo |
| `C-c P h` | misura prestazioni (hyperfine) |
| `C-c P i` | profilatore di Xcode (Instruments) |
| `C-c P k` | perdite di memoria (leaks) |
| `C-c P s` | profilo CPU (samply) |
| `C-c P t` | accessi concorrenti (TSan) |
| `C-c P u` | comportamento indefinito (UBSan) |

## C-c q — esci e sessioni

| Scorciatoia | Azione |
| --- | --- |
| `C-c q L` | riprendi la sessione interrotta |
| `C-c q Q` | esci senza salvare |
| `C-c q R` | riavvia e ripristina |
| `C-c q f` | chiudi la finestra di Emacs |
| `C-c q l` | ripristina sessione |
| `C-c q q` | esci |
| `C-c q r` | riavvia |
| `C-c q s` | salva sessione |

## C-c r — macchine remote

| Scorciatoia | Azione |
| --- | --- |
| `C-c r c` | chiudi le connessioni |
| `C-c r d` | interrogazione DNS (dig) |
| `C-c r h` | modifica ~/.ssh/config |
| `C-c r l` | registro di sistema |
| `C-c r n` | raggiungibilità (ping) |
| `C-c r o` | apri cartella via SSH |
| `C-c r p` | processi |
| `C-c r r` | macchina remota in Dired |
| `C-c r s` | apri come amministratore |
| `C-c r t` | terminale sulla macchina remota |
| `C-c r u` | servizi di sistema (systemctl) |
| `C-c r x` | comando sulla macchina remota |

## C-c s — cerca

| Scorciatoia | Azione |
| --- | --- |
| `C-c s *` | simbolo nel progetto |
| `C-c s .` | simbolo sotto il cursore |
| `C-c s I` | indice di tutte le aree di testo |
| `C-c s K` | installa documentazione |
| `C-c s O` | righe corrispondenti |
| `C-c s P` | in un altro progetto |
| `C-c s S` | nelle aree di testo aperte |
| `C-c s b` | segnalibri |
| `C-c s d` | in una cartella |
| `C-c s f` | file per nome |
| `C-c s g` | cerca nei file tracciati da Git |
| `C-c s h` | titoli |
| `C-c s i` | indice dell'area di testo |
| `C-c s k` | documentazione locale |
| `C-c s m` | posizioni segnate |
| `C-c s o` | cerca in rete |
| `C-c s p` | nel progetto |
| `C-c s r` | sostituisci nel progetto |
| `C-c s s` | nell'area di testo |
| `C-c s t` | promemoria nell'area di testo |
| `C-c s y` | simbolo nello spazio di lavoro |
| `C-c s z` | ripeti l'ultima ricerca |

## C-c t — attiva/disattiva

| Scorciatoia | Azione |
| --- | --- |
| `C-c t A` | preferenze di aspetto |
| `C-c t F` | schermo intero |
| `C-c t L` | numeri di riga relativi |
| `C-c t M` | statistiche della macchina |
| `C-c t W` | spazi visibili |
| `C-c t b` | carattere grande |
| `C-c t c` | margine destro |
| `C-c t d` | segnalazioni in linea |
| `C-c t e` | esplora file e stato Git |
| `C-c t f` | formatta al salvataggio |
| `C-c t h` | suggerimenti in linea |
| `C-c t i` | guide di rientro |
| `C-c t l` | numeri di riga |
| `C-c t m` | minimappa |
| `C-c t r` | sola lettura |
| `C-c t s` | controllo ortografico |
| `C-c t t` | tema chiaro/scuro |
| `C-c t w` | a capo automatico |
| `C-c t x` | controllo della sintassi |
| `C-c t z` | modalità concentrazione |

## C-c v — voce

| Scorciatoia | Azione |
| --- | --- |
| `C-c v a` | attiva riconoscimento locale |
| `C-c v c` | comando vocale |
| `C-c v d` | dettatura |
| `C-c v i` | scegli voce italiana |
| `C-c v l` | leggi testo |
| `C-c v p` | pausa o riprendi lettura |
| `C-c v r` | memorizza correzione vocale |
| `C-c v s` | interrompi voce |
| `C-c v v` | pannello voce |
| `C-c v x` | comando in italiano |

## C-c w — finestre e spazi di lavoro

| Scorciatoia | Azione |
| --- | --- |
| `C-c w 1` | scheda 1 |
| `C-c w 2` | scheda 2 |
| `C-c w 3` | scheda 3 |
| `C-c w 4` | scheda 4 |
| `C-c w 5` | scheda 5 |
| `C-c w 6` | scheda 6 |
| `C-c w 7` | scheda 7 |
| `C-c w 8` | scheda 8 |
| `C-c w 9` | scheda 9 |
| `C-c w <down>` | dividi in basso |
| `C-c w <right>` | dividi a destra |
| `C-c w =` | uniforma le finestre |
| `C-c w A` | apri documento in basso |
| `C-c w J` | scegli lo strumento aperto |
| `C-c w L` | pannello Lavorazioni |
| `C-c w M` | sposta documento in un altro gruppo |
| `C-c w N` | operazioni dello spazio |
| `C-c w O` | struttura del documento |
| `C-c w R` | rinomina spazio di lavoro |
| `C-c w T` | passa tra Comandi ed editor |
| `C-c w U` | ripeti disposizione |
| `C-c w W` | strumenti di scrittura |
| `C-c w Z` | ripeti operazione dello spazio |
| `C-c w [` | spazio di lavoro precedente |
| `C-c w ]` | spazio di lavoro successivo |
| `C-c w a` | affianca documento |
| `C-c w b` | rimuovi area di testo dallo spazio |
| `C-c w c` | chiudi spazio di lavoro |
| `C-c w d` | chiudi finestra |
| `C-c w g` | griglia 2×2 |
| `C-c w j` | mostra o nascondi il pannello |
| `C-c w k` | chiudi spazio e aree di testo |
| `C-c w m` | massimizza / ripristina |
| `C-c w n` | nuovo spazio di lavoro |
| `C-c w o` | passa al gruppo editor successivo |
| `C-c w p` | apri spazio di lavoro del progetto |
| `C-c w r` | sposta strumento nell'area di modifica |
| `C-c w s` | cambia spazio di lavoro |
| `C-c w t` | mostra o nascondi Comandi |
| `C-c w u` | annulla disposizione |
| `C-c w v` | scegli vista laterale |
| `C-c w w` | scegli finestra |
| `C-c w x` | scambia finestre |
| `C-c w z` | annulla operazione dello spazio |

## C-c ! — segnalazioni

| Scorciatoia | Azione |
| --- | --- |
| `C-c ! D` | problemi del progetto |
| `C-c ! P` | pannello Problemi |
| `C-c ! S` | lingua del controllo ortografico |
| `C-c ! d` | problemi del documento |
| `C-c ! l` | segnalazioni dell'area di testo |
| `C-c ! n` | problema successivo |
| `C-c ! p` | problema precedente |
| `C-c ! s` | correggi parola |

## C-h d — aiuto di GDev

| Scorciatoia | Azione |
| --- | --- |
| `C-h d a` | cerca nella documentazione |
| `C-h d c` | configurazione privata |
| `C-h d d` | diagnosi dell'ambiente |
| `C-h d e` | aggiorna l'ambiente dei comandi |
| `C-h d f` | file di GDev-Emacs |
| `C-h d g` | guida a Emacs in italiano |
| `C-h d i` | esercitazione di Emacs in italiano |
| `C-h d k` | promemoria dei tasti |
| `C-h d m` | descrivi modulo |
| `C-h d t` | tempi di caricamento dei moduli |

## C-c l — comandi del linguaggio corrente

### C e C++

| Scorciatoia | Azione |
| --- | --- |
| `C-c l a` | disassemblato |
| `C-c l b` | genera compile_commands.json con Bear |
| `C-c l o` | intestazione/sorgente |

### Common Lisp

| Scorciatoia | Azione |
| --- | --- |
| `C-c l P` | profila allocazioni |
| `C-c l h` | cerca nella HyperSpec |
| `C-c l i` | ispeziona |
| `C-c l l` | carica sistema ASDF |
| `C-c l m` | espandi macro |
| `C-c l p` | profila la CPU |
| `C-c l q` | carica una libreria con Quicklisp |
| `C-c l t` | misura il tempo |

### Emacs Lisp

| Scorciatoia | Azione |
| --- | --- |
| `C-c l b` | valuta l'intera area di testo |
| `C-c l c` | compila in codice intermedio |
| `C-c l d` | controlla documentazione (checkdoc) |
| `C-c l m` | espandi macro |
| `C-c l t` | esegui test |
| `C-c l x` | esegui funzione passo passo (edebug) |

### Perl

| Scorciatoia | Azione |
| --- | --- |
| `C-c l c` | controllo Perl::Critic del progetto |
| `C-c l d` | esegui passo passo con perldb |
| `C-c l k` | perldoc |
| `C-c l n` | profila (NYTProf) |
| `C-c l v` | copertura dei test |

### Python

| Scorciatoia | Azione |
| --- | --- |
| `C-c l T` | esegui i test del progetto |
| `C-c l a` | applica le correzioni sicure |
| `C-c l b` | genera i pacchetti distribuibili |
| `C-c l i` | riordina le importazioni |
| `C-c l s` | installa gli strumenti Python |
| `C-c l t` | esegui il test sotto il cursore |
| `C-c l v` | crea l'ambiente virtuale |

### SQL

| Scorciatoia | Azione |
| --- | --- |
| `C-c l a` | esegui file SQL |
| `C-c l b` | database SQL |
| `C-c l c` | scegli motore e connessione |
| `C-c l e` | esegui selezione SQL |
| `C-c l k` | manuale del motore |
| `C-c l t` | elenca tabelle |

### PostgreSQL

| Scorciatoia | Azione |
| --- | --- |
| `C-c l a` | esegui file SQL |
| `C-c l b` | database SQL per PostgreSQL |
| `C-c l c` | scegli connessione PostgreSQL |
| `C-c l e` | esegui selezione SQL |
| `C-c l k` | manuale di PostgreSQL |
| `C-c l t` | elenca tabelle |

### XML

| Scorciatoia | Azione |
| --- | --- |
| `C-c l c` | chiudi elemento |
| `C-c l d` | inserisci dichiarazione XML |
| `C-c l e` | segnalazione successiva |
| `C-c l k` | guida XML |
| `C-c l p` | segnalazione precedente |
| `C-c l s` | scegli schema RELAX NG |
| `C-c l x` | convalida con XSD |

### HTML e modelli di pagina

| Scorciatoia | Azione |
| --- | --- |
| `C-c l b` | apri nel navigatore |
| `C-c l p` | affianca anteprima web |
| `C-c l s` | servi una cartella |

### CSS

| Scorciatoia | Azione |
| --- | --- |
| `C-c l s` | servi una cartella |

### JavaScript

| Scorciatoia | Azione |
| --- | --- |
| `C-c l d` | esegui passo passo (node inspect) |

### Comandi disponibili secondo il documento

Per le operazioni disponibili GDev assegna i tasti liberi del prefisso `C-c l`. Le scorciatoie personali e quelle della modalità hanno la precedenza.

| Scorciatoia | Azione | Comando Emacs |
| --- | --- | --- |
| `C-c l b` | Compila | `gdev-build` |
| `C-c l t` | Esegui i test | `gdev-test-dwim` |
| `C-c l r` | Esegui | `gdev-run-dwim` |
| `C-c l f` | Formatta | `gdev-format-dwim` |
| `C-c l e` | Valuta il codice | `gdev-eval-dwim` |
| `C-c l z` | Apri interprete | `gdev-open-repl` |

## Altre scorciatoie globali e delle modalità

Le combinazioni locali valgono nella mappa indicata. Una voce dichiarata appartiene a una mappa caricata su richiesta. Una voce condizionale dipende dal contesto.

| Contesto | Scorciatoia | Comando Emacs |
| --- | --- | --- |
| Globale | `<ns-power-off>` | `gdev-quit` |
| Globale | `<ns-show-prefs>` | `gdev-preferences-open` |
| Globale | `C-'` | `gdev-popup-toggle` |
| Globale | <code>C-&#96;</code> | `gdev-popup-toggle` |
| Globale | `C-x C-b` | `ibuffer` |
| Globale | `C-x C-c` | `gdev-quit` |
| Globale | `C-x C-z` | `ignore` |
| Globale | `C-x g` | `gdev-git-status` |
| Globale | `C-x k` | `kill-current-buffer` |
| Globale | `M-.` | `gdev-find-definition` |
| Globale | `M-/` | `hippie-expand` |
| Globale | `M-?` | `gdev-find-references` |
| Globale | `M-c` | `capitalize-dwim` |
| Globale | `M-l` | `downcase-dwim` |
| Globale | `M-s-<left>` | `gdev-workspaces-previous-document` |
| Globale | `M-s-<right>` | `gdev-workspaces-next-document` |
| Globale | `M-s-b` | `gdev-command-sidebar-toggle` |
| Globale | `M-s-s` | `gdev-save-all-documents` |
| Globale | `M-u` | `upcase-dwim` |
| Globale | `M-z` | `zap-up-to-char` |
| Globale | `s-'` | `gdev-focus-other-editor` |
| Globale | `s-+` | `global-text-scale-adjust` |
| Globale | `s-,` | `gdev-preferences-open` |
| Globale | `s--` | `global-text-scale-adjust` |
| Globale | `s-.` | `gdev-workbench-operation-cancel` |
| Globale | `s-/` | `comment-line` |
| Globale | `s-0` | `gdev-sidebar-focus` |
| Globale | `s-<backspace>` | `gdev-kill-to-line-start` |
| Globale | `s-<down>` | `end-of-buffer` |
| Globale | `s-<left>` | `move-beginning-of-line` |
| Globale | `s-<right>` | `move-end-of-line` |
| Globale | `s-<up>` | `beginning-of-buffer` |
| Globale | `s-=` | `global-text-scale-adjust` |
| Globale | `s-B` | `gdev-build` |
| Globale | `s-D` | `duplicate-dwim` |
| Globale | `s-F` | `gdev-search-query` |
| Globale | `s-G` | `gdev-find-previous` |
| Globale | `s-J` | `gdev-layout-choose-panel` |
| Globale | `s-M` | `gdev-checkers-toggle-problems` |
| Globale | `s-O` | `gdev-open-folder` |
| Globale | `s-P` | `gdev-command-palette` |
| Globale | `s-S` | `gdev-save-document-as` |
| Globale | `s-T` | `gdev-layout-reopen-document` |
| Globale | `s-W` | `gdev-close-editor-group` |
| Globale | `s-Z` | `gdev-redo` |
| Globale | `s-[` | `gdev-indent-left` |
| Globale | <code>s-&#92;</code> | `gdev-split-editor-right` |
| Globale | `s-]` | `gdev-indent-right` |
| Globale | `s-a` | `mark-whole-buffer` |
| Globale | `s-b` | `gdev-activity-toggle` |
| Globale | `s-c` | `gdev-copy-dwim` |
| Globale | `s-d` | `mc/mark-next-like-this-word` |
| Globale | `s-f` | `isearch-forward` |
| Globale | `s-g` | `gdev-find-next` |
| Globale | `s-j` | `gdev-popup-toggle` |
| Globale | `s-l` | `goto-line` |
| Globale | `s-n` | `gdev-new-buffer` |
| Globale | `s-o` | `gdev-open-file` |
| Globale | `s-p` | `gdev-quick-open` |
| Globale | `s-q` | `gdev-quit` |
| Globale | `s-r` | `gdev-run-dwim` |
| Globale | `s-s` | `gdev-save-document` |
| Globale | `s-t` | `tab-bar-new-tab` |
| Globale | `s-u` | `gdev-test-dwim` |
| Globale | `s-v` | `yank` |
| Globale | `s-w` | `gdev-close-document` |
| Globale | `s-x` | `gdev-cut-dwim` |
| Globale | `s-y` | `gdev-redo` |
| Globale | `s-z` | `gdev-undo` |
| Info-mode (dichiarata) | `C-o` | `casual-info-tmenu` |
| dired-mode (dichiarata) | `C-o` | `casual-dired-tmenu` |
| flymake-diagnostics-buffer-mode | `e` | `gdev-checkers-toggle-errors` |
| flymake-diagnostics-buffer-mode | `n` | `gdev-checkers-next` |
| flymake-diagnostics-buffer-mode | `p` | `gdev-checkers-previous` |
| gdev-article-mode | `C-c j` | `gdev-article-open-project` |
| gdev-article-project-mode | `<backtab>` | `backward-button` |
| gdev-article-project-mode | `TAB` | `forward-button` |
| gdev-article-review-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-article-review-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-assurance-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-assurance-mode (dichiarata) | `F` | `gdev-assurance-clear-filter` |
| gdev-assurance-mode (dichiarata) | `RET` | `push-button` |
| gdev-assurance-mode (dichiarata) | `S` | `gdev-assurance-section` |
| gdev-assurance-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-assurance-mode (dichiarata) | `[` | `gdev-assurance-previous` |
| gdev-assurance-mode (dichiarata) | `]` | `gdev-assurance-next` |
| gdev-assurance-mode (dichiarata) | `a` | `gdev-assurance-advance` |
| gdev-assurance-mode (dichiarata) | `c` | `gdev-assurance-new` |
| gdev-assurance-mode (dichiarata) | `d` | `gdev-assurance-decision` |
| gdev-assurance-mode (dichiarata) | `e` | `gdev-assurance-evidence` |
| gdev-assurance-mode (dichiarata) | `f` | `gdev-assurance-filter` |
| gdev-assurance-mode (dichiarata) | `g` | `gdev-assurance-refresh` |
| gdev-assurance-mode (dichiarata) | `n` | `forward-button` |
| gdev-assurance-mode (dichiarata) | `p` | `backward-button` |
| gdev-assurance-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-assurance-mode (dichiarata) | `r` | `gdev-assurance-record` |
| gdev-assurance-mode (dichiarata) | `s` | `gdev-assurance-select-standards` |
| gdev-assurance-mode (dichiarata) | `t` | `gdev-assurance-select` |
| gdev-assurance-mode (dichiarata) | `v` | `gdev-assurance-proof` |
| gdev-checkers-repeat-map | `n` | `gdev-checkers-next` |
| gdev-checkers-repeat-map | `p` | `gdev-checkers-previous` |
| gdev-command-sidebar-mode | `/` | `gdev-command-sidebar-find` |
| gdev-command-sidebar-mode | `<backtab>` | `backward-button` |
| gdev-command-sidebar-mode | `<down>` | `forward-button` |
| gdev-command-sidebar-mode | `<left>` | `gdev-command-sidebar-previous-category` |
| gdev-command-sidebar-mode | `<right>` | `gdev-command-sidebar-next-category` |
| gdev-command-sidebar-mode | `<up>` | `backward-button` |
| gdev-command-sidebar-mode | `RET` | `gdev-command-sidebar-activate` |
| gdev-command-sidebar-mode | `TAB` | `forward-button` |
| gdev-command-sidebar-mode | `g` | `gdev-command-sidebar-refresh` |
| gdev-command-sidebar-mode | `q` | `gdev-focus-editor` |
| gdev-composizione-esito-mode (dichiarata) | `C-c C-e` | `gdev-composizione-sorgente` |
| gdev-composizione-esito-mode (dichiarata) | `b` | `gdev-composizione-riprendi` |
| gdev-composizione-esito-mode (dichiarata) | `p` | `gdev-composizione-vai-al-passo` |
| gdev-composizione-esito-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-composizione-mode (dichiarata) | `<down>` | `gdev-composizione-successivo` |
| gdev-composizione-mode (dichiarata) | `<up>` | `gdev-composizione-precedente` |
| gdev-composizione-mode (dichiarata) | `?` | `gdev-composizione-esito` |
| gdev-composizione-mode (dichiarata) | `C-c C-c` | `gdev-composizione-esegui` |
| gdev-composizione-mode (dichiarata) | `C-c C-e` | `gdev-composizione-sorgente` |
| gdev-composizione-mode (dichiarata) | `C-c C-v` | `gdev-composizione-verifica` |
| gdev-composizione-mode (dichiarata) | `C-x C-s` | `gdev-composizione-salva` |
| gdev-composizione-mode (dichiarata) | `M-<down>` | `gdev-composizione-giu` |
| gdev-composizione-mode (dichiarata) | `M-<up>` | `gdev-composizione-su` |
| gdev-composizione-mode (dichiarata) | `a` | `gdev-composizione-aggiungi` |
| gdev-composizione-mode (dichiarata) | `c` | `gdev-lavorazione-catalogo` |
| gdev-composizione-mode (dichiarata) | `d` | `gdev-composizione-rimuovi` |
| gdev-composizione-mode (dichiarata) | `e` | `gdev-composizione-modifica` |
| gdev-composizione-mode (dichiarata) | `g` | `gdev-composizione-aggiorna` |
| gdev-composizione-mode (dichiarata) | `n` | `gdev-composizione-successivo` |
| gdev-composizione-mode (dichiarata) | `p` | `gdev-composizione-precedente` |
| gdev-composizione-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-composizione-mode (dichiarata) | `s-s` | `gdev-composizione-salva` |
| gdev-composizione-mode (dichiarata) | `v` | `gdev-composizione-verifica` |
| gdev-dashboard-mode | `<backtab>` | `backward-button` |
| gdev-dashboard-mode | `<down>` | `forward-button` |
| gdev-dashboard-mode | `<up>` | `backward-button` |
| gdev-dashboard-mode | `TAB` | `forward-button` |
| gdev-dashboard-mode | `g` | `gdev-dashboard-refresh` |
| gdev-dashboard-mode | `n` | `forward-button` |
| gdev-dashboard-mode | `p` | `backward-button` |
| gdev-dashboard-mode | `q` | `quit-window` |
| gdev-database-browser-mode (dichiarata) | `C-c C-k` | `gdev-database-browser-cancel` |
| gdev-database-browser-mode (dichiarata) | `RET` | `gdev-database-browser-open` |
| gdev-database-browser-mode (dichiarata) | `^` | `gdev-database-browser-up` |
| gdev-database-browser-mode (dichiarata) | `c` | `gdev-database-browser-switch` |
| gdev-database-browser-mode (dichiarata) | `g` | `gdev-database-browser-refresh` |
| gdev-database-browser-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-database-browser-mode (dichiarata) | `v` | `gdev-database-browser-preview` |
| gdev-database-mode | `C-c C-b` | `gdev-database-run-file` |
| gdev-database-mode | `C-c C-r` | `gdev-database-send-region` |
| gdev-database-mode | `C-c C-z` | `gdev-database-show-console` |
| gdev-database-mode | `C-c TAB` | `gdev-database-connect` |
| gdev-database-mode | `C-c l a` | `gdev-database-run-file` |
| gdev-database-mode | `C-c l b` | `gdev-database-browse` |
| gdev-database-mode | `C-c l c` | `gdev-database-connect` |
| gdev-database-mode | `C-c l e` | `gdev-database-send-region` |
| gdev-database-mode | `C-c l k` | `gdev-database-docs` |
| gdev-database-mode | `C-c l t` | `gdev-database-list-tables` |
| gdev-database-sqlite-console-mode | `C-c l b` | `gdev-database-browse` |
| gdev-debug-breakpoints-mode (dichiarata) | `RET` | `gdev-debug-breakpoints--visit` |
| gdev-debug-breakpoints-mode (dichiarata) | `SPC` | `gdev-debug-breakpoints--toggle` |
| gdev-debug-breakpoints-mode (dichiarata) | `a` | `gdev-debug-breakpoints--add` |
| gdev-debug-breakpoints-mode (dichiarata) | `d` | `gdev-debug-breakpoints--delete` |
| gdev-debug-breakpoints-mode (dichiarata) | `e` | `gdev-debug-breakpoints--edit` |
| gdev-debug-breakpoints-mode (dichiarata) | `g` | `gdev-debug-breakpoints--refresh` |
| gdev-debug-breakpoints-mode (dichiarata) | `n` | `gdev-debug-breakpoints--next` |
| gdev-debug-breakpoints-mode (dichiarata) | `p` | `gdev-debug-breakpoints--previous` |
| gdev-debug-breakpoints-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-debug-inspector-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-debug-inspector-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-debug-inspector-mode (dichiarata) | `c` | `gdev-debug-inspector-copy` |
| gdev-debug-inspector-mode (dichiarata) | `g` | `gdev-debug-inspector-refresh` |
| gdev-debug-inspector-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-default--close-buffer-map (condizionale) | `X` | `gdev-close-document` |
| gdev-github-draft-mode | `C-c C-c` | `gdev-github-draft-send` |
| gdev-github-draft-mode | `C-c C-k` | `gdev-github-draft-cancel` |
| gdev-github-topic-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-github-topic-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-github-topic-mode (dichiarata) | `a` | `gdev-github-topic-actions` |
| gdev-github-topic-mode (dichiarata) | `g` | `gdev-github-topic-refresh` |
| gdev-github-view-mode (dichiarata) | `/` | `gdev-github-view-search` |
| gdev-github-view-mode (dichiarata) | `1` | `gdev-github-view-show-section` |
| gdev-github-view-mode (dichiarata) | `2` | `gdev-github-view-show-section` |
| gdev-github-view-mode (dichiarata) | `3` | `gdev-github-view-show-section` |
| gdev-github-view-mode (dichiarata) | `4` | `gdev-github-view-show-section` |
| gdev-github-view-mode (dichiarata) | `5` | `gdev-github-view-show-section` |
| gdev-github-view-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-github-view-mode (dichiarata) | `<down>` | `gdev-github-view-next` |
| gdev-github-view-mode (dichiarata) | `<up>` | `gdev-github-view-previous` |
| gdev-github-view-mode (dichiarata) | `RET` | `gdev-github-view-open` |
| gdev-github-view-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-github-view-mode (dichiarata) | `[` | `gdev-github-view-previous-section` |
| gdev-github-view-mode (dichiarata) | `]` | `gdev-github-view-next-section` |
| gdev-github-view-mode (dichiarata) | `a` | `gdev-github-view-actions` |
| gdev-github-view-mode (dichiarata) | `b` | `gdev-github-view-browse` |
| gdev-github-view-mode (dichiarata) | `c` | `gdev-github-view-create` |
| gdev-github-view-mode (dichiarata) | `f` | `gdev-github-view-toggle-filter` |
| gdev-github-view-mode (dichiarata) | `g` | `gdev-github-view-refresh` |
| gdev-github-view-mode (dichiarata) | `n` | `gdev-github-view-next` |
| gdev-github-view-mode (dichiarata) | `p` | `gdev-github-view-previous` |
| gdev-latex-mode | `C-c C-c` | `gdev-latex-compile` |
| gdev-latex-mode | `C-c C-v` | `gdev-latex-open-pdf` |
| gdev-lavorazione-catalogo-mode (dichiarata) | `g` | `gdev-lavorazione-catalogo` |
| gdev-lavorazione-catalogo-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-lavorazione-mode (dichiarata) | `C-c C-a` | `gdev-lavorazione-aggiungi-passo` |
| gdev-lavorazione-mode (dichiarata) | `C-c C-c` | `gdev-lavorazione-esegui` |
| gdev-lavorazione-mode (dichiarata) | `C-c C-e` | `gdev-lavorazione-composizione` |
| gdev-lavorazione-mode (dichiarata) | `C-c C-v` | `gdev-lavorazione-verifica` |
| gdev-lavorazioni-mode (dichiarata) | `/` | `gdev-lavorazioni-cerca` |
| gdev-lavorazioni-mode (dichiarata) | `RET` | `gdev-lavorazioni-apri-file` |
| gdev-lavorazioni-mode (dichiarata) | `[` | `gdev-lavorazioni-indietro` |
| gdev-lavorazioni-mode (dichiarata) | `]` | `gdev-lavorazioni-avanti` |
| gdev-lavorazioni-mode (dichiarata) | `a` | `gdev-lavorazioni-scegli-file` |
| gdev-lavorazioni-mode (dichiarata) | `c` | `gdev-lavorazione-catalogo` |
| gdev-lavorazioni-mode (dichiarata) | `g` | `gdev-lavorazioni-aggiorna` |
| gdev-lavorazioni-mode (dichiarata) | `n` | `gdev-lavorazioni-nuova` |
| gdev-lavorazioni-mode (dichiarata) | `q` | `gdev-quit-view` |
| gdev-layout--new-terminal-map | `RET` | `gdev-term-new` |
| gdev-layout--split-terminal-map | `RET` | `gdev-term-split` |
| gdev-layout--terminal-profile-map | `RET` | `gdev-term-new-profile` |
| gdev-lsp-hierarchy-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-lsp-hierarchy-mode (dichiarata) | `SPC` | `gdev-lsp-hierarchy-toggle` |
| gdev-lsp-hierarchy-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-lsp-hierarchy-mode (dichiarata) | `q` | `gdev-lsp-hierarchy-close` |
| gdev-lsp-navigation-mode (dichiarata) | `n` | `forward-button` |
| gdev-lsp-navigation-mode (dichiarata) | `p` | `backward-button` |
| gdev-lsp-navigation-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-lsp-refactor-preview-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-lsp-refactor-preview-mode (dichiarata) | `C-c C-a` | `gdev-lsp-refactor-apply` |
| gdev-lsp-refactor-preview-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-lsp-refactor-preview-mode (dichiarata) | `q` | `gdev-lsp-refactor-cancel` |
| gdev-merge-preview-mode (dichiarata) | `C-c C-e` | `gdev-merge-choose` |
| gdev-merge-preview-mode (dichiarata) | `C-c C-n` | `gdev-merge-next` |
| gdev-merge-preview-mode (dichiarata) | `C-c C-p` | `gdev-merge-previous` |
| gdev-merge-preview-mode (dichiarata) | `C-c C-s` | `gdev-merge-finish` |
| gdev-minimap-mode | `q` | `gdev-minimap-toggle` |
| gdev-org-calendar-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-org-calendar-mode (dichiarata) | `<left>` | `gdev-org-calendar-previous` |
| gdev-org-calendar-mode (dichiarata) | `<right>` | `gdev-org-calendar-next` |
| gdev-org-calendar-mode (dichiarata) | `<tab>` | `forward-button` |
| gdev-org-calendar-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-org-calendar-mode (dichiarata) | `g` | `gdev-org-calendar-refresh` |
| gdev-org-calendar-mode (dichiarata) | `j` | `gdev-org-calendar-jump` |
| gdev-org-calendar-mode (dichiarata) | `r` | `gdev-org-calendar-refresh` |
| gdev-org-calendar-mode (dichiarata) | `t` | `gdev-org-calendar-today` |
| gdev-org-calendar-mode (dichiarata) | `v d` | `gdev-org-calendar-day` |
| gdev-org-calendar-mode (dichiarata) | `v l` | `gdev-org-calendar-workweek` |
| gdev-org-calendar-mode (dichiarata) | `v w` | `gdev-org-calendar-week` |
| gdev-outline-mode (dichiarata) | `RET` | `gdev-outline-activate` |
| gdev-outline-mode (dichiarata) | `SPC` | `gdev-outline-toggle` |
| gdev-outline-mode (dichiarata) | `g` | `gdev-outline-refresh` |
| gdev-outline-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-pdf-mode (dichiarata) | `C-c C-t` | `gdev-pdf-open-text` |
| gdev-pdf-mode (dichiarata) | `C-r` | `gdev-pdf-search-backward` |
| gdev-pdf-mode (dichiarata) | `C-s` | `gdev-pdf-search-forward` |
| gdev-pdf-mode (dichiarata) | `r` | `revert-buffer` |
| gdev-pdf-mode (dichiarata) | `u` | `gdev-pdf-unlock` |
| gdev-postgresql-console-mode | `C-c l b` | `gdev-postgresql-browse` |
| gdev-postgresql-mode | `C-c C-b` | `gdev-postgresql-run-file` |
| gdev-postgresql-mode | `C-c C-r` | `gdev-postgresql-send-region` |
| gdev-postgresql-mode | `C-c C-z` | `gdev-postgresql-show-console` |
| gdev-postgresql-mode | `C-c TAB` | `gdev-postgresql-connect` |
| gdev-postgresql-mode | `C-c l a` | `gdev-postgresql-run-file` |
| gdev-postgresql-mode | `C-c l b` | `gdev-postgresql-browse` |
| gdev-postgresql-mode | `C-c l c` | `gdev-postgresql-connect` |
| gdev-postgresql-mode | `C-c l e` | `gdev-postgresql-send-region` |
| gdev-postgresql-mode | `C-c l k` | `gdev-postgresql-docs` |
| gdev-postgresql-mode | `C-c l t` | `gdev-postgresql-list-tables` |
| gdev-preferences-mode | `<backtab>` | `backward-button` |
| gdev-preferences-mode | `TAB` | `forward-button` |
| gdev-preferences-mode | `k` | `gdev-preferences-edit-shortcut` |
| gdev-preferences-mode | `s` | `gdev-preferences-filter` |
| gdev-profile-report-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-profile-report-mode (dichiarata) | `<tab>` | `forward-button` |
| gdev-profile-report-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-project-dependencies-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-project-dependencies-mode (dichiarata) | `RET` | `push-button` |
| gdev-project-dependencies-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-project-dependencies-mode (dichiarata) | `e` | `gdev-project-dependencies-edit` |
| gdev-project-dependencies-mode (dichiarata) | `f` | `gdev-project-dependencies-filter` |
| gdev-project-dependencies-mode (dichiarata) | `g` | `gdev-project-dependencies-refresh` |
| gdev-project-dependencies-mode (dichiarata) | `m` | `gdev-project-dependencies-choose` |
| gdev-project-dependencies-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-quick-open-map | `<escape>` | `abort-recursive-edit` |
| gdev-search--query-map | `<escape>` | `abort-recursive-edit` |
| gdev-search-mode | `<backtab>` | `backward-button` |
| gdev-search-mode | `<down>` | `gdev-search-next-hit` |
| gdev-search-mode | `<up>` | `gdev-search-previous-hit` |
| gdev-search-mode | `RET` | `gdev-search-visit` |
| gdev-search-mode | `SPC` | `gdev-search-toggle-hit` |
| gdev-search-mode | `TAB` | `forward-button` |
| gdev-search-mode | `a` | `gdev-search-apply` |
| gdev-search-mode | `c` | `gdev-search-toggle-case` |
| gdev-search-mode | `f` | `gdev-search-filters` |
| gdev-search-mode | `g` | `gdev-search-repeat` |
| gdev-search-mode | `i` | `gdev-search-toggle-ignored` |
| gdev-search-mode | `m` | `gdev-search-toggle-all` |
| gdev-search-mode | `n` | `gdev-search-next-hit` |
| gdev-search-mode | `p` | `gdev-search-previous-hit` |
| gdev-search-mode | `r` | `gdev-search-toggle-regexp` |
| gdev-search-mode | `s` | `gdev-search-query` |
| gdev-search-mode | `v` | `gdev-search-preview` |
| gdev-search-mode | `w` | `gdev-search-toggle-word` |
| gdev-sidebar-entry-map | `RET` | `gdev-sidebar-open` |
| gdev-sidebar-mode | `/` | `gdev-sidebar-find-entry` |
| gdev-sidebar-mode | `<escape>` | `gdev-sidebar-clear-selection` |
| gdev-sidebar-mode | `<left>` | `gdev-sidebar-left` |
| gdev-sidebar-mode | `<right>` | `gdev-sidebar-right` |
| gdev-sidebar-mode | `?` | `gdev-sidebar-git-legend` |
| gdev-sidebar-mode | `M-s-f` | `gdev-sidebar-find-entry` |
| gdev-sidebar-mode | `RET` | `gdev-sidebar-open` |
| gdev-sidebar-mode | `S-<down>` | `gdev-sidebar-select-next` |
| gdev-sidebar-mode | `S-<up>` | `gdev-sidebar-select-previous` |
| gdev-sidebar-mode | `SPC` | `gdev-sidebar-preview` |
| gdev-sidebar-mode | `a` | `gdev-sidebar-actions` |
| gdev-sidebar-mode | `c` | `gdev-sidebar-copy-paths` |
| gdev-sidebar-mode | `g` | `gdev-sidebar-refresh` |
| gdev-sidebar-mode | `m` | `gdev-sidebar-toggle-selection` |
| gdev-sidebar-mode | `q` | `gdev-focus-editor` |
| gdev-sidebar-mode | `r` | `gdev-sidebar-reveal-current-file` |
| gdev-sidebar-mode | `s-a` | `gdev-sidebar-select-all` |
| gdev-sidebar-mode | `s-c` | `gdev-sidebar-copy-paths` |
| gdev-sidebar-mode | `t` | `gdev-sidebar-terminal` |
| gdev-sidebar-mode | `w` | `gdev-sidebar-web` |
| gdev-test-coverage-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-test-coverage-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-test-coverage-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-timeline-mode (dichiarata) | `RET` | `gdev-timeline-compare` |
| gdev-timeline-mode (dichiarata) | `c` | `gdev-timeline-compare-versions` |
| gdev-timeline-mode (dichiarata) | `f` | `gdev-timeline-filter` |
| gdev-timeline-mode (dichiarata) | `g` | `gdev-timeline-refresh` |
| gdev-timeline-mode (dichiarata) | `r` | `gdev-timeline-restore` |
| gdev-timeline-mode (dichiarata) | `v` | `gdev-timeline-visit` |
| gdev-undo-shortcut-map | `s-Z` | `gdev-redo` |
| gdev-undo-shortcut-map | `s-y` | `gdev-redo` |
| gdev-undo-shortcut-map | `s-z` | `gdev-undo` |
| gdev-web-preview-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-web-preview-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-web-preview-mode (dichiarata) | `g` | `gdev-web-preview-refresh` |
| gdev-web-preview-mode (dichiarata) | `q` | `gdev-close-document` |
| gdev-workbench-operations-mode (dichiarata) | `<backtab>` | `backward-button` |
| gdev-workbench-operations-mode (dichiarata) | `TAB` | `forward-button` |
| gdev-workbench-operations-mode (dichiarata) | `q` | `gdev-close-document` |
| ibuffer-mode (dichiarata) | `C-o` | `casual-ibuffer-tmenu` |
| isearch-mode | `C-o` | `casual-isearch-tmenu` |
| isearch-mode | `s-G` | `gdev-find-previous` |
| isearch-mode | `s-g` | `gdev-find-next` |
| isearch-mode | `s-v` | `isearch-yank-kill` |
| paredit-mode (dichiarata) | `C-c ( c` | `paredit-convolute-sexp` |
| paredit-mode (dichiarata) | `C-c ( s` | `paredit-splice-sexp` |
| vertico-map (dichiarata) | `C-x C-d` | `consult-dir` |
| vertico-map (dichiarata) | `C-x C-j` | `consult-dir-jump-file` |

## Comandi vocali e testuali in italiano

Scrivi la frase con `M-x gdev-voice-execute` oppure pronunciala con `M-x gdev-voice-start-command`. Il documento e i moduli attivi determinano le azioni disponibili. La forma breve è utilizzabile quando identifica un solo comando.

### Frasi con argomenti e sequenze

Puoi agire sulla selezione, sull’intero documento o su parole, righe, frasi e paragrafi. Le virgolette indicano il testo letterale. Per altri esempi consulta [Comandi e dettatura](voce.md#comandi-e-dettatura).

| Azione | Esempio |
| --- | --- |
| Vai a una riga per numero | vai alla riga ventitré |
| Seleziona un bersaglio | seleziona le ultime due parole |
| Cancella o elimina | elimina la selezione |
| Taglia o copia | copia questo paragrafo |
| Maiuscolo, minuscolo o iniziale maiuscola | maiuscolo la selezione |
| Sostituisci un testo, anche ovunque | sostituisci gatto con cane ovunque |
| Cerca nel documento | cerca "titolo breve" |
| Apri un file | apri file "note di lavoro.org" |
| Apri una cartella | apri cartella bozze |
| Annulla l’intera sequenza | lascia perdere |
| Concatena azioni con «e poi» o «quindi» | vai alla riga due e poi copia questa riga |

### Frasi del catalogo

| Frase | Forma breve | Comando Emacs |
| --- | --- | --- |
| .dir-locals.el del progetto · file › gestione file | .dir-locals.el del progetto | gdev-edit-dir-locals |
| a capo automatico · vista | a capo automatico | visual-line-mode |
| accedi a github · hithub › account | accedi a github | gdev-github-auth-login |
| accessi concorrenti (tsan) · strumenti › profilazione | accessi concorrenti (tsan) | gdev-profile-tsan |
| adotta progetto esistente · strumenti › moduli › assicurazione | adotta progetto esistente | gdev-assurance-adopt |
| affianca documento · finestra | affianca documento | gdev-workspaces-open-beside |
| affianca un terminale · vista | affianca un terminale | gdev-term-split |
| agenda · strumenti › note e procedure | agenda | gdev-org-calendar |
| agente · strumenti › agenti | agente | gptel-agent |
| aggiorna ambiente del progetto · progetto | aggiorna ambiente del progetto | gdev-refresh-project-environment |
| aggiorna dalla shell di login · aiuto › ambiente della shell | aggiorna dalla shell di login | gdev-env-refresh |
| aggiorna il cruscotto · vista | aggiorna il cruscotto | gdev-dashboard-refresh |
| aggiorna · vista › comandi di esplora file | aggiorna | gdev-sidebar-refresh |
| aggiungi al contesto · strumenti › agenti | aggiungi al contesto | gptel-add |
| aggiungi cartella allo spazio · progetto | aggiungi cartella allo spazio | gdev-workspace-add-folder |
| aggiungi feed · strumenti › moduli › comunicazioni | aggiungi feed | elfeed-add-feed |
| aggiungi file al contesto · strumenti › agenti | aggiungi file al contesto | gptel-add-file |
| aggiungi occorrenza successiva · selezione | aggiungi occorrenza successiva | mc/mark-next-like-this-word |
| aggiungi una nota rapida · strumenti › note e procedure | aggiungi una nota rapida | org-capture |
| altro file (intestazione/sorgente) · codice › azioni sul codice | altro file (intestazione/sorgente) | gdev-find-other-file |
| annota la pagina del pdf · strumenti › note e procedure | annota la pagina del pdf | gdev-org-pdf-note |
| annulla blocco · git (hit) › azioni di controllo versione | annulla blocco | diff-hl-revert-hunk |
| annulla disposizione · finestra › disposizione e spazi di lavoro | annulla disposizione | winner-undo |
| annulla operazione dello spazio · modifica | annulla operazione dello spazio | gdev-operation-undo |
| annulla ultima modifica | — | gdev-undo |
| annulla · modifica | annulla | gdev-undo |
| anteprima sostituzioni · cerca › comandi di cerca | anteprima sostituzioni | gdev-search-preview |
| anteprima web affiancata · strumenti | anteprima web affiancata | gdev-web-preview |
| applica sostituzioni · cerca › comandi di cerca | applica sostituzioni | gdev-search-apply |
| appunti · file | appunti | gdev-scratch |
| apri cartella via ssh · strumenti › connessioni remote | apri cartella via ssh | gdev-remote-open-folder |
| apri cartella · file | apri cartella | gdev-open-folder |
| apri come amministratore · strumenti › connessioni remote | apri come amministratore | gdev-remote-sudo-dired |
| apri come root · file › gestione file | apri come root | gdev-sudo-find-file |
| apri console del kernel · strumenti › moduli › jupyter | apri console del kernel | gdev-jupyter-console |
| apri documento in basso · finestra | apri documento in basso | gdev-workspaces-open-below |
| apri file del progetto · progetto | apri file del progetto | project-find-file |
| apri file di lavorazione · strumenti › moduli › lavorazioni | apri file di lavorazione | gdev-lavorazioni-scegli-file |
| apri file · file | apri file | gdev-open-file |
| apri hit · git (hit) | apri hit | hit-status |
| apri i progetti nel navigatore · hithub › archivi git | apri i progetti nel navigatore | gdev-github-repository-projects |
| apri in esplora file · progetto › gestione del progetto | apri in esplora file | gdev-project-open-folder |
| apri le discussioni nel navigatore · hithub › archivi git | apri le discussioni nel navigatore | gdev-github-repository-discussions |
| apri navigatore web · strumenti | apri navigatore web | gdev-web-browser |
| apri nel navigatore · hithub | apri nel navigatore | gdev-github-browse |
| apri nel programma predefinito · strumenti › terminali e altre utilità | apri nel programma predefinito | gdev-macos-open-externally |
| apri recenti · file | apri recenti | consult-recent-file |
| apri risultato · cerca › comandi di cerca | apri risultato | gdev-search-visit |
| apri spazio di lavoro · progetto | apri spazio di lavoro | tabspaces-open-or-create-project-and-workspace |
| apri sul web · vista › comandi di esplora file | apri sul web | gdev-sidebar-web |
| apri terminale del progetto · vista | apri terminale del progetto | gdev-term-project |
| apri terminale qui · vista › comandi di esplora file | apri terminale qui | gdev-sidebar-terminal |
| apri voce selezionata · vista › comandi di esplora file | apri voce selezionata | gdev-sidebar-open |
| area di testo della guida · codice › azioni sul codice | area di testo della guida | eldoc-doc-buffer |
| aree di testo del progetto · progetto › gestione del progetto | aree di testo del progetto | consult-project-buffer |
| articolo · progetto › nuovo progetto | articolo | gdev-article-new-project |
| aspetto · vista | aspetto | gdev-preferences-open-appearance |
| assegna scorciatoia · strumenti | assegna scorciatoia | gdev-preferences-edit-shortcut |
| assicurazione del progetto · progetto | assicurazione del progetto | gdev-assurance-show |
| attiva o disattiva punto di interruzione · strumenti | attiva o disattiva punto di interruzione | dape-breakpoint-toggle |
| attiva riconoscimento locale · strumenti › voce | attiva riconoscimento locale | gdev-voice-prepare |
| aumenta rientro · modifica | aumenta rientro | gdev-indent-right |
| autori riga per riga · git (hit) › azioni di controllo versione | autori riga per riga | magit-blame-addition |
| autorizza .envrc · strumenti › moduli › ambiente del progetto | autorizza .envrc | envrc-allow |
| avvia (scegli configurazione) · strumenti › debug | avvia (scegli configurazione) | dape |
| avvia debug del profilo selezionato · progetto | avvia debug del profilo selezionato | gdev-project-view-debug |
| avvia o continua debug · strumenti | avvia o continua debug | gdev-debug-dwim |
| avvia procedura · strumenti › moduli › assicurazione | avvia procedura | gdev-assurance-procedure-run |
| avvia server di linguaggio · codice › azioni sul codice | avvia server di linguaggio | gdev-lsp-start |
| avvia un flusso automatico · hithub | avvia un flusso automatico | gdev-github-workflow-run |
| azioni sul codice · codice | azioni sul codice | gdev-lsp-code-actions |
| azzera filtri · cerca › comandi di cerca | azzera filtri | gdev-search-clear-filters |
| azzera impostazioni di compilazione · progetto › gestione del progetto | azzera impostazioni di compilazione | gdev-build-forget |
| blocco di modifiche precedente · git (hit) › azioni di controllo versione | blocco di modifiche precedente | diff-hl-previous-hunk |
| blocco successivo · git (hit) › azioni di controllo versione | blocco successivo | diff-hl-next-hunk |
| calcolatrice · strumenti › terminali e altre utilità | calcolatrice | calc |
| cambia account · hithub › account | cambia account | gdev-github-auth-switch |
| cambia progetto · progetto | cambia progetto | project-switch-project |
| cambia ramo · git (hit) › azioni di controllo versione | cambia ramo | magit-branch-checkout |
| cambia spazio di lavoro · finestra › disposizione e spazi di lavoro | cambia spazio di lavoro | tabspaces-switch-or-create-workspace |
| cambia tema · vista | cambia tema | gdev-ui-toggle-theme |
| carattere grande · vista | carattere grande | gdev-big-font-mode |
| carattere unicode · modifica › inserisci | carattere unicode | insert-char |
| cartella di questo file · strumenti › terminali e altre utilità | cartella di questo file | dired-jump |
| cartella · file › gestione file | cartella | dired |
| catalogo degli standard · progetto | catalogo degli standard | gdev-assurance-catalog |
| catalogo delle azioni · strumenti › moduli › lavorazioni | catalogo delle azioni | gdev-lavorazione-catalogo |
| cerca comandi del contesto · vista | cerca comandi del contesto | gdev-command-sidebar-find |
| cerca in rete · cerca › altre ricerche | cerca in rete | gdev-lookup-online |
| cerca nei file tracciati da git · cerca › altre ricerche | cerca nei file tracciati da git | consult-git-grep |
| cerca nei file · cerca | cerca nei file | gdev-search-query |
| cerca nella documentazione · aiuto | cerca nella documentazione | apropos-documentation |
| cerca nelle note · strumenti › note e procedure | cerca nelle note | gdev-org-search-notes |
| cerca · vista › attività | cerca | gdev-search-show |
| chiudi finestra · finestra › disposizione e spazi di lavoro | chiudi finestra | delete-window |
| chiudi gli altri del progetto · file › documenti aperti | chiudi gli altri del progetto | project-kill-buffers |
| chiudi gruppo editor · finestra | chiudi gruppo editor | gdev-close-editor-group |
| chiudi l'area di testo · file › documenti aperti | chiudi l'area di testo | kill-current-buffer |
| chiudi la finestra di emacs · file › sessione | chiudi la finestra di emacs | gdev-close-frame |
| chiudi le connessioni · strumenti › connessioni remote | chiudi le connessioni | tramp-cleanup-all-connections |
| chiudi lo spazio corrente · finestra | chiudi lo spazio corrente | tab-bar-close-tab |
| chiudi spazio di lavoro · finestra › disposizione e spazi di lavoro | chiudi spazio di lavoro | tabspaces-close-workspace |
| chiudi spazio e aree di testo · finestra › disposizione e spazi di lavoro | chiudi spazio e aree di testo | tabspaces-kill-buffers-close-workspace |
| chiudi vista · file | chiudi vista | gdev-close-document |
| claude code · strumenti › agenti | claude code | claude-code-ide |
| clona un archivio git · hithub | clona un archivio git | gdev-github-clone |
| clona · git (hit) › azioni di controllo versione | clona | magit-clone |
| codex · strumenti › agenti | codex | gdev-codex |
| collega artefatti · strumenti › moduli › assicurazione | collega artefatti | gdev-assurance-link |
| collega definizione alla transazione · strumenti › moduli › assicurazione | collega definizione alla transazione | gdev-assurance-project-bind |
| collega scheda lavorazione · strumenti › moduli › assicurazione | collega scheda lavorazione | gdev-assurance-work-bind |
| collegamento alla riga · git (hit) › azioni di controllo versione | collegamento alla riga | git-link |
| collegati a un processo · strumenti › debug | collegati a un processo | gdev-debug-attach |
| comandi a destra · vista | comandi a destra | gdev-command-sidebar-toggle |
| comandi del documento in italiano · aiuto | comandi del documento in italiano | gdev-document-command-guide |
| comandi dell’agenda org · strumenti › note e procedure | comandi dell’agenda org | org-agenda |
| comandi di hit per il file · git (hit) › azioni di controllo versione | comandi di hit per il file | hit-comandi-file |
| comandi di hit · git (hit) › azioni di controllo versione | comandi di hit | hit-comandi |
| comando in italiano · strumenti › voce | comando in italiano | gdev-voice-execute |
| comando in secondo piano · progetto › gestione del progetto | comando in secondo piano | project-async-shell-command |
| comando nella cartella principale · progetto › gestione del progetto | comando nella cartella principale | project-shell-command |
| comando sulla macchina remota · strumenti › connessioni remote | comando sulla macchina remota | gdev-remote-shell-command |
| comando vocale · strumenti › voce | comando vocale | gdev-voice-start-command |
| commenta riga o selezione · codice | commenta riga o selezione | comment-line |
| compila campo del progetto · strumenti › moduli › assicurazione | compila campo del progetto | gdev-assurance-project-fill |
| compila · codice › azioni sul codice | — | compile |
| compila · progetto | — | gdev-build |
| comportamento indefinito (ubsan) · strumenti › profilazione | comportamento indefinito (ubsan) | gdev-profile-ubsan |
| configura compilazione · progetto | configura compilazione | gdev-build-configure |
| configurazione privata · file › gestione file | configurazione privata | gdev-open-private-config |
| confronta con il file salvato · file | confronta con il file salvato | gdev-compare-with-saved |
| confronta due file · file | confronta due file | gdev-compare-files |
| connetti a irc · strumenti › moduli › comunicazioni | connetti a irc | gdev-irc |
| conserva anteprima · finestra | conserva anteprima | gdev-editor-pin-preview |
| conserva le bozze · file | conserva le bozze | gdev-drafts-toggle-hot-exit |
| continua · strumenti › debug | continua | gdev-debug-continue |
| controlla documenti · strumenti › moduli › assicurazione | controlla documenti | gdev-assurance-check-documents |
| controlla piano · strumenti › moduli › assicurazione | controlla piano | gdev-assurance-procedure-plan |
| controlla progetto · progetto | controlla progetto | gdev-project-control-show |
| controlli della richiesta · hithub | controlli della richiesta | gdev-github-pull-request-checks |
| controllo della sintassi · vista › opzioni di visualizzazione | controllo della sintassi | flymake-mode |
| controllo di versione · git (hit) › azioni di controllo versione | controllo di versione | vc-next-action |
| controllo ortografico · vista › opzioni di visualizzazione | controllo ortografico | jinx-mode |
| conversazione · strumenti › agenti | conversazione | gptel |
| copertura dei test · strumenti › profilazione | copertura dei test | gdev-profile-coverage |
| copia file:riga · file › gestione file | copia file:riga | gdev-copy-file-location |
| copia il collegamento permanente · hithub | copia il collegamento permanente | gdev-github-copy-permalink |
| copia nome · file › gestione file | copia nome | gdev-copy-file-name |
| copia tutto il testo · file › documenti aperti | copia tutto il testo | gdev-copy-buffer |
| copia · file › gestione file | — | copy-file |
| copia · modifica | — | gdev-copy-dwim |
| correggi parola · codice › problemi e ortografia | correggi parola | jinx-correct |
| correzione rapida · codice › azioni sul codice | correzione rapida | gdev-lsp-quick-fix |
| crea l'archivio su github · hithub | crea l'archivio su github | gdev-github-create-repository |
| crea un fork · hithub › archivi git | crea un fork | gdev-github-repository-fork |
| cronologia appunti · modifica | cronologia appunti | consult-yank-pop |
| cronologia del file · file | — | gdev-timeline-open |
| cronologia del file · git (hit) › azioni di controllo versione | — | magit-log-buffer-file |
| cruscotto · vista | cruscotto | gdev-dashboard |
| cursori sulle righe selezionate · selezione | cursori sulle righe selezionate | mc/edit-lines |
| database sql · strumenti › terminali e altre utilità | database sql | gdev-database-browse |
| debug dello spazio · vista › attività | debug dello spazio | gdev-project-view-run |
| decisione sul controllo · strumenti › moduli › assicurazione | decisione sul controllo | gdev-assurance-control-decision |
| decisione sullo standard · strumenti › moduli › assicurazione | decisione sullo standard | gdev-assurance-standard-decision |
| definisci progetto · strumenti › moduli › assicurazione | definisci progetto | gdev-assurance-project-new |
| definizione · vai a | definizione | gdev-find-definition |
| descrivi modulo · aiuto | descrivi modulo | gdev-describe-module |
| dettatura · strumenti › voce | dettatura | gdev-voice-start-dictation |
| diagnosi del motore vocale · strumenti › voce | diagnosi del motore vocale | gdev-voice-diagnostics |
| diagnosi dell’ambiente · aiuto | diagnosi dell’ambiente | gdev-doctor |
| differenze strutturali (difftastic) · git (hit) › azioni di controllo versione | differenze strutturali (difftastic) | difftastic-magit-diff |
| dipendenze del progetto · progetto | dipendenze del progetto | gdev-project-dependencies-show |
| disassembla · strumenti › debug | disassembla | dape-disassemble |
| distingui maiuscole e minuscole · cerca › comandi di cerca | distingui maiuscole e minuscole | gdev-search-toggle-case |
| dividi a destra · finestra | dividi a destra | gdev-split-editor-right |
| dividi in basso · finestra | dividi in basso | gdev-split-editor-below |
| documentazione locale · cerca › altre ricerche | documentazione locale | devdocs-lookup |
| documentazione · codice › azioni sul codice | documentazione | gdev-lookup-documentation |
| documenti aperti · file › documenti aperti | documenti aperti | gdev-workspaces-switch-document |
| documento aperto · vai a | documento aperto | gdev-modeline-switch-buffer |
| duplica riga o selezione · modifica | duplica riga o selezione | duplicate-dwim |
| eccezioni · strumenti | eccezioni | gdev-debug-exceptions |
| elenca i promemoria del progetto · progetto › gestione del progetto | elenca i promemoria del progetto | magit-todos-list |
| elenca le aree di testo · file › documenti aperti | elenca le aree di testo | ibuffer |
| elimina fino a inizio riga · modifica | elimina fino a inizio riga | gdev-kill-to-line-start |
| elimina segnalibro · file › documenti aperti | elimina segnalibro | bookmark-delete |
| elimina · file › gestione file | elimina | gdev-delete-visited-file |
| emoji · modifica › inserisci | emoji | emoji-search |
| entra · strumenti › debug | entra | gdev-debug-step-in |
| errori di memoria (asan) · strumenti › profilazione | errori di memoria (asan) | gdev-profile-asan |
| esci senza salvare · file › sessione | esci senza salvare | gdev-quit-without-saving |
| esci · file › sessione | — | gdev-quit |
| esci · strumenti › debug | — | gdev-debug-step-out |
| esecuzioni (github actions) · hithub | esecuzioni (github actions) | gdev-github-runs |
| esegui attività · progetto | esegui attività | gdev-run-project-task |
| esegui notebook in una copia · strumenti › moduli › jupyter | esegui notebook in una copia | gdev-jupyter-execute-notebook |
| esegui profilo selezionato · progetto | esegui profilo selezionato | gdev-project-view-launch |
| esegui test al cursore · progetto › test e copertura | esegui test al cursore | gdev-project-view-test-at-point |
| esegui test · progetto | esegui test | gdev-test-dwim |
| esegui tutti · progetto › test e copertura | esegui tutti | gdev-project-view-test-all |
| esegui un programma compilato · progetto | esegui un programma compilato | gdev-build-run |
| esegui · progetto | esegui | gdev-run-dwim |
| esercitazione di emacs in italiano · aiuto | esercitazione di emacs in italiano | gdev-emacs-tutorial-italian |
| espandi selezione · selezione | espandi selezione | expreg-expand |
| esplora file · vista › attività | esplora file | gdev-sidebar-select |
| esplora richieste di integrazione · hithub | esplora richieste di integrazione | gdev-github-pull-requests |
| esplora segnalazioni · hithub | esplora segnalazioni | gdev-github-issues |
| esplora versioni pubblicate · hithub | esplora versioni pubblicate | gdev-github-releases |
| esporta le slide pdf · strumenti › note e procedure | esporta le slide pdf | gdev-org-export-slides |
| espressione regolare · cerca › comandi di cerca | espressione regolare | gdev-search-toggle-regexp |
| estrai selezione · codice | estrai selezione | gdev-lsp-extract |
| feed rss e atom · strumenti › moduli › comunicazioni | feed rss e atom | gdev-rss |
| ferma codex · strumenti › agenti | ferma codex | gdev-codex-stop |
| ferma lettura | — | gdev-voice-stop |
| ferma server di linguaggio · codice › azioni sul codice | ferma server di linguaggio | eglot-shutdown |
| ferma una sessione di claude code · strumenti › agenti | ferma una sessione di claude code | claude-code-ide-stop |
| fidati di questa cartella · progetto | fidati di questa cartella | gdev-trust-project |
| file delle note · strumenti › note e procedure | file delle note | gdev-org-find-note |
| file di gdev-emacs · file › gestione file | file di gdev-emacs | gdev-find-framework-file |
| file per nome · cerca › altre ricerche | file per nome | consult-find |
| filtra percorsi · cerca › comandi di cerca | filtra percorsi | gdev-search-filters |
| filtra preferenze · strumenti | filtra preferenze | gdev-preferences-filter |
| fino al cursore · strumenti › debug | fino al cursore | gdev-debug-until |
| firma amend · strumenti › moduli › assicurazione | firma amend | gdev-assurance-sign-amend |
| firma indice · strumenti › moduli › assicurazione | firma indice | gdev-assurance-sign |
| formale · progetto › nuovo progetto | formale | gdev-assurance-create-project |
| formatta al salvataggio · vista › opzioni di visualizzazione | formatta al salvataggio | gdev-format-toggle-on-save |
| formatta tutto il documento · codice | formatta tutto il documento | gdev-format-buffer |
| formatta · codice | formatta | gdev-format-dwim |
| frammento di codice · modifica › inserisci | frammento di codice | yas-insert-snippet |
| gdb (gud) · strumenti › debug | gdb (gud) | gdb |
| genera documenti · strumenti › moduli › assicurazione | genera documenti | gdev-assurance-generate-documents |
| gerarchia dei tipi · codice › azioni sul codice | gerarchia dei tipi | gdev-lsp-type-hierarchy |
| gerarchia delle chiamate · codice › azioni sul codice | gerarchia delle chiamate | gdev-lsp-call-hierarchy |
| gestisci i punti di interruzione · strumenti › debug | gestisci i punti di interruzione | gdev-debug-breakpoints-show |
| grafico a fiamma di un processo · strumenti › profilazione | grafico a fiamma di un processo | gdev-profile-flamegraph |
| griglia 2×2 · finestra | griglia 2×2 | gdev-split-editor-grid |
| guida a emacs in italiano · aiuto | guida a emacs in italiano | gdev-emacs-guide |
| guida dell'assicurazione · strumenti › moduli › assicurazione | guida dell'assicurazione | gdev-assurance-help |
| guida di hit · git (hit) | guida di hit | hit-guida |
| guida di hithub · hithub | guida di hithub | hithub-guida |
| guide di rientro · vista › opzioni di visualizzazione | guide di rientro | indent-bars-mode |
| hit · vista › attività | hit | gdev-project-view-git |
| identità dell'archivio git · hithub | identità dell'archivio git | gdev-github-set-identity |
| immagine della memoria · strumenti › debug | immagine della memoria | gdev-debug-core |
| importa rapporto lcov · progetto › test e copertura | importa rapporto lcov | gdev-test-coverage-import |
| imposta segnalibro · file › documenti aperti | imposta segnalibro | bookmark-set |
| in un altro progetto · cerca › altre ricerche | in un altro progetto | gdev-search-other-project |
| in una cartella · cerca › altre ricerche | in una cartella | gdev-search-directory |
| includi file ignorati · cerca › comandi di cerca | includi file ignorati | gdev-search-toggle-ignored |
| incolla · modifica | incolla | yank |
| indice dell'area di testo · cerca › altre ricerche | indice dell'area di testo | consult-imenu |
| indice di tutte le aree di testo · cerca › altre ricerche | indice di tutte le aree di testo | consult-imenu-multi |
| informazioni su emacs · aiuto | informazioni su emacs | about-emacs |
| ingrandisci o ripristina riquadro · finestra | ingrandisci o ripristina riquadro | gdev-toggle-maximize-window |
| inserisci una citazione · strumenti › note e procedure | inserisci una citazione | gdev-org-insert-citation |
| installa documentazione · cerca › altre ricerche | installa documentazione | devdocs-install |
| installa ganci git · strumenti › moduli › assicurazione | installa ganci git | gdev-assurance-install-hooks |
| installa grammatiche dei linguaggi · strumenti | installa grammatiche dei linguaggi | gdev-treesit-install-grammars |
| interprete interattivo · strumenti › debug | — | dape-repl |
| interprete interattivo · strumenti › terminali e altre utilità | — | gdev-open-repl |
| interprete lisp del progetto · strumenti › terminali e altre utilità | interprete lisp del progetto | gdev-eshell-project |
| interprete lisp qui · strumenti › terminali e altre utilità | interprete lisp qui | gdev-eshell-here |
| interrogazione dns (dig) · strumenti › connessioni remote | interrogazione dns (dig) | dig |
| interrompi l’operazione · progetto | interrompi l’operazione | gdev-workbench-operation-cancel |
| interrompi voce · strumenti › voce | interrompi voce | gdev-voice-stop |
| interrompi · strumenti › agenti | interrompi | gptel-abort |
| interruzione dopo n passaggi · strumenti › debug | interruzione dopo n passaggi | dape-breakpoint-hits |
| invia · strumenti › agenti | invia | gptel-send |
| ispeziona la sessione · strumenti › debug | ispeziona la sessione | gdev-debug-inspector-show |
| latex · progetto › nuovo progetto | latex | gdev-latex-new-project |
| lavorazioni · vista › attività | lavorazioni | gdev-lavorazioni-pannello |
| legenda git · vista › comandi di esplora file | legenda git | gdev-sidebar-git-legend |
| leggi | — | gdev-voice-read |
| leggi testo · strumenti › voce | leggi testo | gdev-voice-read |
| lingua del controllo ortografico · codice › problemi e ortografia | lingua del controllo ortografico | jinx-languages |
| livello della pila delle chiamate · strumenti › debug | livello della pila delle chiamate | dape-select-stack |
| livello inferiore della pila · strumenti › debug | livello inferiore della pila | dape-stack-select-down |
| livello superiore della pila · strumenti › debug | livello superiore della pila | dape-stack-select-up |
| macchina del tempo · git (hit) › azioni di controllo versione | macchina del tempo | git-timemachine-toggle |
| macchina remota in dired · strumenti › connessioni remote | macchina remota in dired | gdev-remote-dired |
| manda in fondo all'elenco · file › documenti aperti | manda in fondo all'elenco | bury-buffer |
| manuale gnu di emacs · aiuto | manuale gnu di emacs | info-emacs-manual |
| margine destro · vista › opzioni di visualizzazione | margine destro | display-fill-column-indicator-mode |
| memoria · strumenti › debug | memoria | dape-memory |
| memorizza collegamento · strumenti › note e procedure | memorizza collegamento | org-store-link |
| memorizza correzione vocale · strumenti › voce | memorizza correzione vocale | gdev-voice-learn-correction |
| menu di claude code · strumenti › agenti | menu di claude code | claude-code-ide-menu |
| menu · strumenti › agenti | menu | gptel-menu |
| minimappa · vista | minimappa | gdev-minimap-toggle |
| misura copertura · progetto › test e copertura | misura copertura | gdev-test-coverage-run |
| misura l'avvio di emacs · strumenti › profilazione | misura l'avvio di emacs | gdev-profile-emacs-startup |
| misura prestazioni (hyperfine) · strumenti › profilazione | misura prestazioni (hyperfine) | gdev-profile-hyperfine |
| modalità concentrazione · vista | modalità concentrazione | gdev-layout-toggle-focus |
| modelli · strumenti › moduli › assicurazione | modelli | gdev-assurance-snippet |
| modifica selezione come rettangolo · selezione | modifica selezione come rettangolo | rectangle-mark-mode |
| modifica &#126;/.ssh/config · strumenti › connessioni remote | modifica &#126;/.ssh/config | gdev-remote-ssh-config |
| mostra anteprima della voce selezionata · vista › comandi di esplora file | mostra anteprima della voce selezionata | gdev-sidebar-preview |
| mostra blocco · git (hit) › azioni di controllo versione | mostra blocco | diff-hl-show-hunk |
| mostra il file aperto nell’albero · vista › comandi di esplora file | mostra il file aperto nell’albero | gdev-sidebar-reveal-current-file |
| mostra il piano · strumenti › moduli › terraform | mostra il piano | gdev-terraform-plan |
| mostra il registro di direnv · strumenti › moduli › ambiente del progetto | mostra il registro di direnv | envrc-show-log |
| mostra nel finder · file | mostra nel finder | gdev-macos-reveal-in-finder |
| nel progetto · cerca › altre ricerche | nel progetto | consult-ripgrep |
| nell'area di testo · cerca › altre ricerche | nell'area di testo | consult-line |
| nelle aree di testo aperte · cerca › altre ricerche | nelle aree di testo aperte | consult-line-multi |
| notifiche · hithub | notifiche | gdev-github-notifications |
| numeri di riga relativi · vista › opzioni di visualizzazione | numeri di riga relativi | gdev-ui-toggle-relative-line-numbers |
| numeri di riga · vista | numeri di riga | display-line-numbers-mode |
| nuova bozza di versione · hithub | nuova bozza di versione | gdev-github-release-create |
| nuova finestra · finestra | nuova finestra | make-frame-command |
| nuova lavorazione · strumenti › moduli › lavorazioni | nuova lavorazione | gdev-lavorazione-nuova |
| nuova richiesta di integrazione · hithub | nuova richiesta di integrazione | gdev-github-pull-request-create |
| nuova segnalazione · hithub | nuova segnalazione | gdev-github-issue-create |
| nuova transazione · strumenti › moduli › assicurazione | nuova transazione | gdev-assurance-new |
| nuovo documento · file | nuovo documento | gdev-new-buffer |
| nuovo frammento · modifica › inserisci | nuovo frammento | yas-new-snippet |
| nuovo progetto · file | nuovo progetto | gdev-new-project |
| nuovo requisito · strumenti › moduli › assicurazione | nuovo requisito | gdev-assurance-requirement-new |
| nuovo spazio di lavoro · finestra | nuovo spazio di lavoro | tab-bar-new-tab |
| nuovo terminale con profilo · vista | nuovo terminale con profilo | gdev-term-new-profile |
| nuovo terminale del progetto · vista | nuovo terminale del progetto | gdev-term-new |
| operazioni dello spazio · progetto | operazioni dello spazio | gdev-workbench-operations-show |
| osserva espressione · strumenti › debug | osserva espressione | dape-watch-dwim |
| pagina di manuale · strumenti › terminali e altre utilità | pagina di manuale | man |
| pannelli informativi · strumenti › debug | pannelli informativi | dape-info |
| pannello degli strumenti · vista | pannello degli strumenti | gdev-popup-toggle |
| pannello voce · strumenti › voce | pannello voce | gdev-voice-open |
| panoramica dell'archivio · hithub | panoramica dell'archivio | gdev-github-overview |
| parola intera · cerca › comandi di cerca | parola intera | gdev-search-toggle-word |
| passa al gruppo di modifica successivo · finestra | passa al gruppo di modifica successivo | gdev-focus-other-editor |
| passa tra comandi ed editor · vista | passa tra comandi ed editor | gdev-command-sidebar-focus |
| passa tra esplora file ed editor · vista | passa tra esplora file ed editor | gdev-sidebar-focus |
| passaggio di stato · strumenti › moduli › assicurazione | passaggio di stato | gdev-assurance-advance |
| passo successivo · strumenti › debug | passo successivo | gdev-debug-next |
| pausa o riprendi lettura · strumenti › voce | pausa o riprendi lettura | gdev-voice-pause |
| pausa · strumenti › debug | pausa | gdev-debug-pause |
| perdite di memoria (leaks) · strumenti › profilazione | perdite di memoria (leaks) | gdev-profile-leaks |
| personalizza il menu · strumenti | personalizza il menu | gdev-menu-customize |
| piega o espandi · codice › azioni sul codice | piega o espandi | hs-toggle-hiding |
| piega/espandi tutto · codice › azioni sul codice | piega/espandi tutto | gdev-fold-toggle-all |
| posizioni segnate · cerca › altre ricerche | posizioni segnate | consult-mark |
| posta e gruppi · strumenti › moduli › comunicazioni | posta e gruppi | gdev-mail |
| precedente · file › documenti aperti | precedente | previous-buffer |
| preferenze · strumenti | preferenze | gdev-preferences-open |
| prepara il blocco di modifiche · git (hit) › azioni di controllo versione | prepara il blocco di modifiche | diff-hl-stage-current-hunk |
| primi passi con gdev · aiuto | primi passi con gdev | gdev-dashboard-first-steps |
| problema precedente · codice › problemi e ortografia | — | gdev-checkers-previous |
| problema precedente · vai a | — | previous-error |
| problema successivo · codice › problemi e ortografia | — | gdev-checkers-next |
| problema successivo · vai a | — | next-error |
| problemi del documento · vista | problemi del documento | gdev-checkers-document-problems |
| problemi del progetto · vista | problemi del progetto | gdev-checkers-project-problems |
| problemi · vista | problemi | gdev-checkers-toggle-problems |
| procedura operativa · strumenti › note e procedure | procedura operativa | gdev-org-open-runbook |
| procedure del progetto · strumenti › moduli › assicurazione | procedure del progetto | gdev-assurance-procedures |
| processi · strumenti › terminali e altre utilità | processi | proced |
| profila emacs · strumenti › profilazione | profila emacs | gdev-profile-emacs |
| profila secondo il contesto · strumenti › profilazione | profila secondo il contesto | gdev-profile-dwim |
| profilatore di xcode (instruments) · strumenti › profilazione | profilatore di xcode (instruments) | gdev-profile-instruments |
| profilo cpu (samply) · strumenti › profilazione | profilo cpu (samply) | gdev-profile-samply |
| programma compilato con lldb · strumenti › avvia con un debugger | programma compilato con lldb | gdev-debug-program |
| promemoria nell'area di testo · cerca › altre ricerche | promemoria nell'area di testo | hl-todo-occur |
| pubblica un frammento di codice · hithub | pubblica un frammento di codice | gdev-github-gist |
| pulisci · progetto › gestione del progetto | pulisci | gdev-build-clean |
| punto di interruzione condizionale · strumenti › debug | punto di interruzione condizionale | dape-breakpoint-expression |
| punto di registrazione · strumenti › debug | punto di registrazione | dape-breakpoint-log |
| raccogli prova · strumenti › moduli › assicurazione | raccogli prova | gdev-assurance-evidence |
| raggiungibilità (ping) · strumenti › connessioni remote | raggiungibilità (ping) | ping |
| rapporto di copertura · progetto › test e copertura | rapporto di copertura | gdev-test-coverage-show |
| registra artefatto · strumenti › moduli › assicurazione | registra artefatto | gdev-assurance-artifact |
| registra prova specifica · strumenti › moduli › assicurazione | registra prova specifica | gdev-assurance-proof |
| registra valutazione · strumenti › moduli › assicurazione | registra valutazione | gdev-assurance-record |
| registro di sistema · strumenti › connessioni remote | registro di sistema | gdev-remote-journal |
| registro di un pod · strumenti › moduli › kubernetes | registro di un pod | gdev-kubernetes-logs |
| requisiti del progetto · strumenti › moduli › assicurazione | requisiti del progetto | gdev-assurance-project |
| revoca autorizzazione .envrc · strumenti › moduli › ambiente del progetto | revoca autorizzazione .envrc | envrc-deny |
| riapri come root · file › gestione file | riapri come root | gdev-sudo-this-file |
| riapri l’ultima scheda chiusa · file | riapri l’ultima scheda chiusa | gdev-layout-reopen-document |
| riavvia e ripristina · file › sessione | riavvia e ripristina | gdev-restart-and-restore |
| riavvia · file › sessione | — | restart-emacs |
| riavvia · strumenti › debug | — | gdev-debug-restart |
| ricarica .envrc · strumenti › moduli › ambiente del progetto | ricarica .envrc | envrc-reload |
| ricarica dal disco · file | ricarica dal disco | gdev-reload-document |
| richieste e segnalazioni (forge) · git (hit) › azioni di controllo versione | richieste e segnalazioni (forge) | forge-dispatch |
| riconnetti server di linguaggio · codice › azioni sul codice | riconnetti server di linguaggio | eglot-reconnect |
| riduci rientro · modifica | riduci rientro | gdev-indent-left |
| riesegui i falliti · progetto › test e copertura | riesegui i falliti | gdev-project-view-test-failed |
| righe corrispondenti · cerca › altre ricerche | righe corrispondenti | occur |
| rileva test · progetto › test e copertura | rileva test | gdev-project-view-refresh |
| rimuovi area di testo dallo spazio · finestra › disposizione e spazi di lavoro | rimuovi area di testo dallo spazio | tabspaces-remove-current-buffer |
| rimuovi cartella dallo spazio · progetto | rimuovi cartella dallo spazio | gdev-workspace-remove-folder |
| rinomina simbolo · codice | rinomina simbolo | gdev-lsp-rename |
| rinomina spazio di lavoro · finestra › disposizione e spazi di lavoro | rinomina spazio di lavoro | tab-bar-rename-tab |
| rinomina · file › documenti aperti | — | rename-buffer |
| rinomina · file › gestione file | — | rename-visited-file |
| riordina importazioni · codice › azioni sul codice | riordina importazioni | gdev-organize-imports |
| ripeti disposizione · finestra › disposizione e spazi di lavoro | ripeti disposizione | winner-redo |
| ripeti l'ultima compilazione · progetto › gestione del progetto | ripeti l'ultima compilazione | gdev-build-recompile |
| ripeti l'ultima ricerca · cerca › altre ricerche | ripeti l'ultima ricerca | vertico-repeat |
| ripeti l’ultima attività · progetto | ripeti l’ultima attività | gdev-repeat-project-task |
| ripeti operazione dello spazio · modifica | ripeti operazione dello spazio | gdev-operation-redo |
| ripeti ricerca · cerca › comandi di cerca | ripeti ricerca | gdev-search-repeat |
| ripeti · modifica | ripeti | gdev-redo |
| riprendi codex · strumenti › agenti | riprendi codex | gdev-codex-resume |
| riprendi la sessione interrotta · file › sessione | riprendi la sessione interrotta | gdev-workspaces-restore-interrupted |
| riprendi l’unione · file | riprendi l’unione | gdev-merge-resume |
| ripristina sessione · file › sessione | ripristina sessione | gdev-session-load |
| riquadro laterale · vista | riquadro laterale | gdev-activity-toggle |
| riscrivi selezione · strumenti › agenti | riscrivi selezione | gptel-rewrite |
| risolvi i conflitti · file | risolvi i conflitti | gdev-merge-conflict |
| risorse del cluster · strumenti › moduli › kubernetes | risorse del cluster | gdev-kubernetes-resources |
| risorse del mac (cpu, ram, rete) · strumenti › terminali e altre utilità | risorse del mac (cpu, ram, rete) | gdev-system-monitor-show |
| risultato precedente · cerca › comandi di cerca | risultato precedente | gdev-search-previous-hit |
| risultato successivo · cerca › comandi di cerca | risultato successivo | gdev-search-next-hit |
| rivedi modifiche del progetto · strumenti › agenti | rivedi modifiche del progetto | gdev-codex-diff |
| ruota i due gruppi · finestra | ruota i due gruppi | gdev-rotate-editor-pair |
| salva con nome · file | salva con nome | gdev-save-document-as |
| salva documento | — | gdev-save-document |
| salva il file | — | gdev-save-document |
| salva l’ambiente corrente · aiuto › ambiente della shell | salva l’ambiente corrente | gdev-env-save-current |
| salva sessione · file › sessione | salva sessione | gdev-session-save |
| salva tutti i file · file | salva tutti i file | gdev-save-all-documents |
| salva · file | salva | gdev-save-document |
| scambia finestre · finestra › disposizione e spazi di lavoro | scambia finestre | ace-swap-window |
| scegli categoria di comandi · vista | scegli categoria di comandi | gdev-command-sidebar-select |
| scegli contesto · strumenti › moduli › kubernetes | scegli contesto | gdev-kubernetes-select-context |
| scegli finestra · finestra › disposizione e spazi di lavoro | scegli finestra | ace-window |
| scegli il flusso di esecuzione · strumenti › debug | scegli il flusso di esecuzione | dape-select-thread |
| scegli l'archivio predefinito · hithub › archivi git | scegli l'archivio predefinito | gdev-github-repository-default |
| scegli profilo di avvio · progetto | scegli profilo di avvio | gdev-launch-select-profile |
| scegli standard · strumenti › moduli › assicurazione | scegli standard | gdev-assurance-select-standards |
| scegli transazione · strumenti › moduli › assicurazione | scegli transazione | gdev-assurance-select |
| scegli un'area di testo · file › documenti aperti | scegli un'area di testo | switch-to-buffer |
| scegli vista laterale · vista | scegli vista laterale | gdev-activity-select |
| scegli voce italiana · strumenti › voce | scegli voce italiana | gdev-voice-select-voice |
| scheda 1 · finestra › disposizione e spazi di lavoro | scheda 1 | tab-bar-select-tab |
| scheda di documento precedente · finestra | scheda di documento precedente | gdev-workspaces-previous-document |
| scheda di documento successiva · finestra | scheda di documento successiva | gdev-workspaces-next-document |
| schermo intero · vista | schermo intero | toggle-frame-fullscreen |
| scorciatoie di gdev · aiuto | scorciatoie di gdev | gdev-cheat-sheet |
| scorciatoie · strumenti | scorciatoie | gdev-preferences-open-shortcuts |
| segnalazioni dell'area di testo · codice › problemi e ortografia | segnalazioni dell'area di testo | consult-flymake |
| segnalazioni in linea · vista › opzioni di visualizzazione | segnalazioni in linea | gdev-checkers-toggle-inline |
| segnalibri · cerca › altre ricerche | segnalibri | consult-bookmark |
| segui l'ultima esecuzione · hithub | segui l'ultima esecuzione | gdev-github-run-watch |
| seleziona blocco · selezione | seleziona blocco | mark-paragraph |
| seleziona o deseleziona riga · cerca › comandi di cerca | seleziona o deseleziona riga | gdev-search-toggle-hit |
| seleziona o deseleziona tutti · cerca › comandi di cerca | seleziona o deseleziona tutti | gdev-search-toggle-all |
| seleziona tutte le occorrenze · selezione | seleziona tutte le occorrenze | mc/mark-all-dwim |
| seleziona tutto · selezione | seleziona tutto | mark-whole-buffer |
| servizi di sistema (systemctl) · strumenti › connessioni remote | servizi di sistema (systemctl) | gdev-remote-systemctl |
| simbolo nel documento · vai a | simbolo nel documento | gdev-breadcrumb-symbols |
| simbolo nel progetto · cerca › altre ricerche | — | gdev-search-project-for-symbol-at-point |
| simbolo nel progetto · vai a | — | gdev-find-project-symbol |
| simbolo nello spazio di lavoro · cerca › altre ricerche | simbolo nello spazio di lavoro | xref-find-apropos |
| simbolo sotto il cursore · cerca › altre ricerche | simbolo sotto il cursore | gdev-search-symbol-at-point |
| sincronizza il fork · hithub › archivi git | sincronizza il fork | gdev-github-repository-sync |
| sincronizza il profilo gdev · strumenti | sincronizza il profilo gdev | gdev-sync |
| smetti di ascoltare | — | gdev-voice-stop |
| sola lettura · vista › opzioni di visualizzazione | sola lettura | read-only-mode |
| sostituisci nel progetto · cerca | sostituisci nel progetto | project-query-replace-regexp |
| sostituisci · cerca | sostituisci | query-replace |
| spazi visibili · vista › opzioni di visualizzazione | spazi visibili | whitespace-mode |
| spazio di lavoro precedente · finestra | spazio di lavoro precedente | tab-bar-switch-to-prev-tab |
| spazio di lavoro successivo · finestra | spazio di lavoro successivo | tab-bar-switch-to-next-tab |
| sposta documento in un altro gruppo · finestra | sposta documento in un altro gruppo | gdev-editor-move-to-group |
| sposta scheda a destra · file › documenti aperti | sposta scheda a destra | gdev-workspaces-move-document-right |
| sposta scheda a sinistra · file › documenti aperti | sposta scheda a sinistra | gdev-workspaces-move-document-left |
| sposta strumento nell'area di modifica · finestra › disposizione e spazi di lavoro | sposta strumento nell'area di modifica | gdev-popup-raise |
| stampa · file | stampa | gdev-print-document |
| statistiche della macchina · vista › opzioni di visualizzazione | statistiche della macchina | gdev-system-monitor-mode |
| stato degli account · hithub › account | stato degli account | gdev-github-auth-status |
| strumenti di scrittura · vista | strumenti di scrittura | gdev-writing-open |
| struttura del documento · vai a | struttura del documento | gdev-outline-show |
| successivo · file › documenti aperti | successivo | next-buffer |
| suggerimenti in linea · vista › opzioni di visualizzazione | suggerimenti in linea | eglot-inlay-hints-mode |
| taglia · modifica | taglia | gdev-cut-dwim |
| tassonomie e copertura · strumenti › moduli › assicurazione | tassonomie e copertura | gdev-assurance-taxonomy |
| tempi di caricamento dei moduli · aiuto › aiuto gdev | tempi di caricamento dei moduli | gdev-module-load-report |
| termina il processo · strumenti › debug | termina il processo | gdev-debug-kill-process |
| termina la sessione · strumenti › debug | termina la sessione | gdev-debug-terminate |
| terminale qui · strumenti › terminali e altre utilità | terminale qui | gdev-term-here |
| terminale sulla macchina remota · strumenti › connessioni remote | terminale sulla macchina remota | gdev-remote-terminal |
| test · vista › attività | test | gdev-project-view-tests |
| tipo di compilazione · progetto › gestione del progetto | tipo di compilazione | gdev-build-set-type |
| titoli · cerca › altre ricerche | titoli | consult-outline |
| togli gli spazi a fine riga · codice › azioni sul codice | togli gli spazi a fine riga | delete-trailing-whitespace |
| togli tutti i punti di interruzione · strumenti › debug | togli tutti i punti di interruzione | dape-breakpoint-remove-all |
| torna alla posizione precedente · vai a | torna alla posizione precedente | xref-go-back |
| torna all’editor · vista › comandi di esplora file | torna all’editor | gdev-focus-editor |
| trova precedente · cerca | trova precedente | gdev-find-previous |
| trova successivo · cerca | trova successivo | gdev-find-next |
| trova · cerca | trova | isearch-forward |
| tutti i riferimenti · vai a | tutti i riferimenti | gdev-find-references |
| tutti i test · progetto › gestione del progetto | tutti i test | gdev-build-test |
| uniforma le finestre · finestra › disposizione e spazi di lavoro | uniforma le finestre | balance-windows |
| unisci tre file · file | unisci tre file | gdev-merge-files |
| usa l’aspetto di sistema · vista | usa l’aspetto di sistema | gdev-ui-sync-appearance |
| vai a qualsiasi cosa · vai a | vai a qualsiasi cosa | gdev-quick-open |
| vai a uno strumento aperto · vista | vai a uno strumento aperto | gdev-layout-choose-panel |
| vai al terminale affiancato · vista | vai al terminale affiancato | gdev-term-focus-other |
| vai alla definizione del tipo · vai a | vai alla definizione del tipo | gdev-lsp-find-type-definition |
| vai alla posizione successiva · vai a | vai alla posizione successiva | xref-go-forward |
| vai alla riga · vai a | vai alla riga | goto-line |
| vai all’implementazione · vai a | vai all’implementazione | gdev-lsp-find-implementation |
| valida il modulo · strumenti › moduli › terraform | valida il modulo | gdev-terraform-validate |
| valuta espressione · strumenti › debug | valuta espressione | dape-evaluate-expression |
| valuta · codice | valuta | gdev-eval-dwim |
| vuoto · progetto › nuovo progetto | vuoto | gdev-new-empty-project |
