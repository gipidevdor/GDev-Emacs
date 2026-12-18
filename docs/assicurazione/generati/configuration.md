<!-- Generato da GDev; non modificare. Fonti sha256:dba645c5a951f72e6067dd3cb0a1260a940d4ef8b1012cdd90e776a768d06ecf -->

# Configurazione

## Fonte: docs/dipendenze.md

# Dipendenze e licenze

Provenienza, versioni e licenze dei componenti distribuiti con GDev-Emacs.
Per l'installazione e la configurazione, torna alla [guida introduttiva](../../../README.md).

Per i fork con un nome GDev, la guida del modulo e il catalogo riportano
anche il nome originale. Le etichette dell'interfaccia usano il nome GDev.

| Nome GDev | Nome e versione originali | Licenza e modifiche |
| --- | --- | --- |
| [Voce GDev](../../voce.md) | [Earwig 0.2.0](../../../vendor/elpa/earwig-0.2.0/GDEV.md), revisione ecfb12505ec72ffb8e45d25390092c0988c3e583 | GPL-3.0-or-later. Grammatica e catalogo italiani, sessioni contestuali, annullamento completo e virgolette Unicode compatibili. Contratti originali inclusi nel corpus. Nessun nuovo pacchetto Lisp esterno. |
| [Cronologia degli annullamenti](../../../modules/emacs/undo/config.el) | [undo-fu-session 0.8](../../../vendor/elpa/undo-fu-session-0.8/undo-fu-session.el) | GPL-3.0-or-later. Il fork permette al profilo di conservare gli annullamenti in SQLite. Verifica dimensione e impronta del documento prima del ripristino. |
| [Hit](../../../modules/tools/git/config.el) | [Magit 4.7.2](https://github.com/magit/magit/tree/602760478f6d4a67e7064f5bcd2e294aa3f38f8e) | [GPL-3.0-or-later](../../../vendor/elpa/magit-4.7.2/LICENSE). Fork per il controllo versione in GDev-Emacs, con stato, cronologia, differenze, riferimenti e sottomoduli in italiano. Le azioni e le selezioni seguono il tema di GDev. I nomi Git e i messaggi dei commit restano originali. Sorgenti, attribuzioni e manuale inclusi. |
| Sezioni Hit | [Magit-Section 4.7.2](https://github.com/magit/magit/blob/602760478f6d4a67e7064f5bcd2e294aa3f38f8e/lisp/magit-section.el) | [GPL-3.0-or-later](../../../vendor/elpa/magit-section-4.7.2/LICENSE). Nomi delle viste e azioni delle sezioni in italiano. |
| [Org GDev](../../../modules/lang/org/config.el) | [Org 9.8.10](https://elpa.gnu.org/packages/org-9.8.10.tar) | [GPL-3.0-or-later](../../../vendor/elpa/org-9.8.10/COPYING), GNU FDL per i manuali e [CC BY-SA 3.0 Unported](https://creativecommons.org/licenses/by-sa/3.0/) per i dati CSL. [Modifiche e attribuzioni](../../../vendor/elpa/org-9.8.10/GDEV.md). |
| [LaTeX GDev](../../../modules/lang/latex/config.el) | [GNU Emacs TeX mode 30.1](https://github.com/emacs-mirror/emacs/blob/8ac894e2246f25d2a2a97d866b10e6e0b0fede5a/lisp/textmodes/tex-mode.el) | [GPL-3.0-or-later](../../../vendor/elpa/gdev-tex-mode-30.1/COPYING). Fork dell'inizializzazione della modalità LaTeX, con nomi separati e riuso del motore TeX di Emacs. |
| [Lettore PDF](../../../modules/tools/pdf/README.md) | [GNU Emacs DocView 30.1](https://github.com/emacs-mirror/emacs/blob/8ac894e2246f25d2a2a97d866b10e6e0b0fede5a/lisp/doc-view.el) | [GPL-3.0-or-later](../../../vendor/elpa/gdev-doc-view-30.1/COPYING). Fork della vista paginata e della navigazione. Per i PDF su macOS usa PDFKit, fornito dal sistema. |
| [Debug dello spazio](../../../modules/tools/debugger/config.el) (Dape GDev) | [Dape 0.28.0](https://github.com/svaante/dape/tree/1d45904b40bfdbdbe0e29546a13d7859a478f710) | [GPL-3.0-or-later](../../../vendor/elpa/dape-0.28.0/dape.el). Interfaccia italiana, filtri delle eccezioni per sessione, avvio in base al codice di uscita della compilazione, [controlli del margine](../../../vendor/elpa/dape-0.28.0/dape-breakpoint-mode.el) caricabili in modo indipendente, aggiornamento dei punti nello stesso oggetto, errori di lettura delle variabili, riavvio che azzera i valori in linea, riga di stato in italiano e mappa bidirezionale dei sorgenti. |
| [Sposta testo](../../../modules/editor/motion/config.el) | [move-text 2.0.10](https://github.com/emacsfodder/move-text/blob/142890cfb46d9c374113b4b49021a4202033147b/move-text.el), di Jason Milkins | [GPL-3.0-or-later](../../../vendor/elpa/gdev-sposta-testo-2.0.10/COPYING). Nomi e guida in italiano. Gestione dei prefissi numerici, dell'ultima riga e della selezione. |
| [Cape GDev](../../../modules/completion/corfu/config.el) | [Cape 2.10](https://github.com/minad/cape/tree/50bc6187daf9af9df1a802fcbbd91fe4b952fc69) | [GPL-3.0-or-later](../../../vendor/elpa/cape-2.10/cape-keyword.el). Le parole del C sono incluse nel vocabolario predefinito di Objective-C. Le liste personali hanno la precedenza. Le annotazioni distinguono in italiano parole chiave, testo, cartelle e voci di dizionario. |
| [Consult GDev](../../../modules/completion/vertico/config.el) | [Consult 3.10](https://github.com/minad/consult/tree/3c64214db5cd61a8f8186e4dce89c0e04be1652c) | [GPL-3.0-or-later](../../../vendor/elpa/consult-3.10/consult.el). Interfaccia in italiano, [riferimenti distinti per colonna](../../../vendor/elpa/consult-3.10/consult-xref.el) e [visita iterativa dei simboli](../../../vendor/elpa/consult-3.10/consult-imenu.el), con prefissi costruiti su richiesta. |
| [Breadcrumb GDev](../../../modules/ui/breadcrumb/config.el) | [Breadcrumb 1.0.1](https://elpa.gnu.org/packages/breadcrumb.html) | [GPL-3.0-or-later](../../../vendor/elpa/breadcrumb-1.0.1/breadcrumb.el). Espone i segmenti dei simboli per la navigazione, conserva nomi e posizioni Imenu e aggiorna percorso e salto quando si sposta un simbolo ancorato a un overlay. |
| [Convertitore regex GDev](../../../modules/tools/git/config.el) | [pcre2el 1.12](../../../vendor/elpa/pcre2el-1.12/pcre2el.el) | GPL-3.0-or-later, con attribuzione BSD incorporata. Usato dai Promemoria di Hit; aggiorna i flag del minibuffer con l'API delle regioni, conservando testo, prompt e comportamento del cursore. |
| [BDD Elisp GDev](../../../test/gdev-bdd.el) | [Buttercup 1.41](../../../vendor/elpa/buttercup-1.41/GDEV.md) | GPL-3.0-or-later. Fork locale del motore BDD, con segnali falliti e pendenti intercettabili anche da ERT. |
| [Gherkin GDev](../../../test/behavior/README.md) | [Parser Ecukes 0.7.0](../../../vendor/elpa/gdev-gherkin-0.7.0/GDEV.md) | GPL-3.0-or-later. Parser italiano/inglese, esempi validati e distinti, scansione iterativa e controllo dei passi ignorati; riusa F, S e Dash già inclusi. |
| [Cursori multipli GDev](../../../modules/editor/multiple-cursors/config.el) | [multiple-cursors 1.5.0](../../../vendor/elpa/multiple-cursors-1.5.0/multiple-cursors-core.el) | GPL-3.0-or-later. Numero di riga corretto anche in batch e colonna coerente per il primo cursore aggiunto dalla selezione. |
| Certificati GDev | [x509-mode 20261112.729](../../../vendor/elpa/x509-mode-20261112.729/x509-mode.el) | MIT. Il caricamento a freddo durante la compilazione di un altro modulo trova i dati nella cartella del fork. |

Hit si attiva con `:tools git`. I simboli Lisp `magit-…` restano disponibili
alle integrazioni come Forge e alla configurazione, mentre in `M-x` gli stessi
comandi compaiono come `hit-…`. Quando il modulo è attivo, `gdev compile` compila anche
il sorgente del fork incluso nella distribuzione.

## Registro dei fork locali

Il riconoscimento vocale è facoltativo. [Whisper Small di OpenAI](https://github.com/openai/whisper#license)
usa codice e pesi MIT; il modello GGML viene dal repository `ggerganov/whisper.cpp`,
revisione `5359861c739e955e79d9a303bcbc70fb988958b1`. Dimensione e SHA-256
sono nel [catalogo verificato](../../../bin/gdev-voice-models.json), l'avviso MIT
in [vendor/licenze/Whisper-MIT.txt](../../../vendor/licenze/Whisper-MIT.txt).
**Whisper GDev (originale whisper.cpp)** usa il
[fork gipidevdor/whisper.cpp](https://github.com/gipidevdor/whisper.cpp),
revisione `5eaee0cc9024eb9e9a99469199920c8b7f5cb9ec`, con licenza MIT.
Il motore si costruisce con CMake solo su attivazione esplicita; il riscontro
conserva origine, revisione e impronta del binario effettivo. Sox o FFmpeg e curl sono
riusati se disponibili. Il preparatore usa la libreria standard di Python.
La lettura macOS usa le voci di sistema, senza modelli aggiuntivi distribuiti.

Il [corpus dei comportamenti](../../../test/behavior/README.md) conserva separatamente
fixture da Tree-sitter, GNU Emacs, TypeScript/Fourslash, TypeScript-TmLanguage,
CodeMirror e Monaco/VS Code. Il suo [registro](../../../test/behavior/sources.json)
riporta revisioni e impronte di ogni originale e collega le licenze complete:
MIT, Apache-2.0 e GPL-3.0-or-later. Gli adattatori sono GPL-3.0-or-later.
I fixture sono dati di prova; i due moduli BDD eseguibili sono anche nel
registro dei pacchetti seguente.

Il [registro delle versioni](../../../vendor/pacchetti.el) elenca i pacchetti Lisp distribuiti,
con licenza, indirizzo del progetto originale e revisione. Ogni versione è in
[`vendor/elpa`](../../../vendor/elpa), con i sorgenti e le attribuzioni distribuite dal
pacchetto. Per i pacchetti con più licenze valgono anche le note dei singoli file.
Il test del registro confronta tutte le directory con i descrittori, verifica i
riferimenti alle revisioni e controlla la presenza di sorgenti e autoload.

- [GPL-3.0](../../../LICENSE), [GPL-2.0](../../../vendor/licenze/GPL-2.0.txt),
  [GNU FDL 1.3](../../../vendor/licenze/GFDL-1.3.txt) e [Unlicense](../../../vendor/licenze/Unlicense.txt).
- La licenza MIT di `x509-mode` è nel [sorgente](../../../vendor/elpa/x509-mode-20261112.729/x509-mode.el).
- I manuali di [Compat](../../../vendor/elpa/compat-31.1.0.0/compat.texi),
  [Dash](../../../vendor/elpa/dash-2.20.0/dash.texi) ed [Eat](../../../vendor/elpa/eat-0.9.4)
  includono i sorgenti e conservano gli avvisi GNU FDL.
- `pcre2el` conserva l’attribuzione BSD del codice incorporato.
- [Dati di `datetime`](../../../vendor/elpa/datetime-0.10.2/NOTICE.md) con le
  versioni di OpenJDK usate dal progetto originale e gli avvisi Unicode CLDR e TZDB.
- Elfeed include il [sorgente di `xml-query.el`](https://github.com/skeeto/elfeed/blob/d76d43699a1348077bada2c4a313f256f8b377c3/xml-query.el) della stessa revisione, con la sua dichiarazione di pubblico dominio.

Per i pacchetti registrati Emacs attiva soltanto il fork in questo repository,
anche quando una copia con la stessa versione è già installata. `gdev compile`
compila i sorgenti locali e rigenera il file di attivazione. I moduli GDev
usano questi fork e le librerie fornite da Emacs. Gli archivi ELPA restano
disponibili per i pacchetti aggiunti nella configurazione personale.
`gdev compile --native` compila anche il nucleo e i moduli attivi in codice nativo.

Swift, Zig, Terraform, direnv e i feed usano i fork locali di
Swift Mode, Zig Mode, Terraform Mode, Envrc ed Elfeed. HCL Mode,
Reformatter e InheritEnv sono le rispettive dipendenze Lisp incluse.
Le modalità di Go, Java e C# usano le librerie distribuite con Emacs.

## Integrare una nuova versione in un fork

Gli aggiornamenti da ELPA e `gdev sync -u` mantengono le copie in
`vendor/elpa`. `gdev upgrade` sceglie una Versione di riferimento firmata;
`gdev upgrade --development` segue esplicitamente il ramo di sviluppo. Per
integrare un nuovo rilascio del progetto originale, recupera la base esatta
indicata nel [registro](../../../vendor/pacchetti.el) e il nuovo rilascio. Prepara
due cartelle con la stessa struttura del pacchetto distribuito.

```sh
./bin/gdev fork-merge dape /percorso/base-a-monte /percorso/nuovo-rilascio
```

Il comando usa la base originale, la copia GDev presente in `vendor/elpa`
e la nuova versione. Il risultato è un repository temporaneo. `git status`
elenca i conflitti e `git diff --cached HEAD` mostra i cambiamenti già
integrati. In presenza di conflitti, il comando restituisce codice `1` e
lascia disponibile l'anteprima. Risolvi ciascun conflitto lì e usa `git add`
per registrare la risoluzione. Verifica le personalizzazioni visibili
anche dopo un merge pulito.

Porta in GDev il risultato verificato insieme al descrittore, agli autoload
e agli avvisi pertinenti. Aggiorna la revisione in `vendor/pacchetti.el`
nello stesso commit. Se cambia la versione, aggiorna il numero nel registro
e nel nome della cartella del pacchetto. Esegui la compilazione, le prove del
modulo e il controllo del caricamento locale.
Elimina il repository temporaneo quando hai finito.

## Interfaccia italiana

Le descrizioni dei pacchetti nel catalogo sono in italiano. Sono localizzati anche
la ricerca, la selezione delle cartelle, la modifica dei risultati della ricerca nel testo,
la scelta degli spazi di lavoro, le azioni Git aggiornate, i messaggi dell'esecuzione passo passo,
la consultazione della documentazione, alcuni avvisi di annullamento e la
compilazione di Jinx. Le note datate nei file modificati indicano gli interventi
di localizzazione. Il manuale italiano di Hit è stato adattato da quello di
Magit il 15 novembre 2026. Il [sorgente Texinfo](../../../vendor/elpa/magit-4.7.2/magit.texi)
conserva l'attribuzione originale e accompagna il manuale Info.

## Icone

Le icone in [`icons/`](../../../icons) sono disegnate per GDev-Emacs e seguono la
licenza del progetto, GPL-3.0-or-later. Sono SVG di 24×24 punti a tratto
continuo, spesso 1,75, con estremità arrotondate e colore `currentColor`:
`gdev-ui-icon` le colora con la faccia del contesto e, nel terminale, mostra
il carattere di riserva. Un'icona di terzi può entrare solo con una licenza
compatibile con la GPL-3.0, per esempio MIT, Apache-2.0 o ISC, con
l'attribuzione richiesta. Registrala in questa guida con origine, versione e
licenza. Le licenze Creative Commons si valutano caso per caso: verifica
l'elenco delle licenze compatibili della Free Software Foundation prima di
includerle. SF Symbols resta
escluso perché la sua licenza ne limita l'uso alle app per piattaforme Apple.

## Avvisi e condizioni di distribuzione

Le copie locali conservano gli avvisi originali. Le modifiche riportano una nota
datata. Per i fork GPLv3, una nota come `Modificato per GDev-Emacs il
AAAA-MM-GG: breve descrizione` indica l'intervento. Si può aggiungere il nome
dell'autore effettivo delle modifiche. Conserva copyright, licenze e
attribuzioni originali. Includi i sorgenti corrispondenti e gli avvisi richiesti
quando prepari una distribuzione compilata. [GNU GPL v3, sezioni 4–6](https://www.gnu.org/licenses/gpl-3.0.html)

I sorgenti di Dash sono inclusi senza l’illustrazione `rainbow-dash.png`, i cui
diritti di redistribuzione non sono documentati. [Segnalazione Debian](https://www.mail-archive.com/debian-bugs-rc%40lists.debian.org/msg456731.html)

Il [fork di SLY 1.0.43](../../../vendor/elpa/sly-1.0.43/) include Slynk e il
manuale. GDev usa SBCL, Clozure CL ed ECL. La copia esclude il backend
CLISP e il suo file `slynk/xref.lisp`, che contiene condizioni proprie
sui compensi per l'accesso e la distribuzione. Il backend Clozure CL mantiene
la [LLGPL](../../../vendor/licenze/LLGPL.txt) e la [GNU LGPL 2.1](../../../vendor/licenze/LGPL-2.1.txt).
I [riferimenti HyperSpec](../../../vendor/elpa/sly-1.0.43/lib/hyperspec.el) e i
[test di SLY](../../../vendor/elpa/sly-1.0.43/lib/sly-tests.el) conservano gli avvisi
[GNU GPL 2.0 o successiva](../../../vendor/licenze/GPL-2.0.txt).
I file Common Lisp mantengono i rispettivi avvisi e le dichiarazioni di pubblico dominio.
Il REPL si avvia anche senza Quicklisp. Il [fork di sly-quicklisp](../../../vendor/elpa/sly-quicklisp-20211206.948/)
attiva l'integrazione quando si usa il comando per caricare un sistema.

I programmi di sistema come Git e i server di linguaggio, Enchant e le grammatiche
tree-sitter seguono il proprio percorso di installazione.

L'assicurazione usa SQLite e JSON integrati in Emacs, senza pacchetti Lisp nuovi.
La verifica esterna delle ricevute Git usa Python 3.9 o successivo (sola libreria
standard), Git e OpenSSH con `ssh-keygen -Y sign/verify`. Il processo esterno è
necessario perché la CI possa verificare gli oggetti senza caricare il codice
della proposta. Le chiavi private restano nella gestione di OpenSSH/ssh-agent;
il verificatore riceve solo il file dei firmatari pubblici. Nessun fork già
usato dal progetto governa questi contratti, quindi questa integrazione non
modifica i pacchetti Lisp di terze parti.

## Manutenzione dei fork del 19 novembre 2026

Le versioni e revisioni nel registro identificano la base originale. Le
modifiche locali restano nel repository e sono indicate con un avviso datato
nei sorgenti interessati; nessuna licenza o attribuzione originale è rimossa.
I nomi seguenti affiancano la denominazione GDev all’identificatore originale.

| Fork GDev | Originale | Intervento locale |
| --- | --- | --- |
| ace-window GDev | `ace-window` | Conservazione dei collegamenti dinamici del selettore di finestre. |
| apache-mode GDev | `apache-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| avy GDev | `avy` | Conservazione dei collegamenti dinamici del selettore e dichiarazioni esplicite. |
| casual GDev | `casual` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| consult-dir GDev | `consult-dir` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| [Corfu GDev](../../../modules/completion/corfu/config.el) | [corfu 2.16](https://github.com/minad/corfu/tree/b468efac023dda39332acc943edc9895c80b5a6f) | Compatibilità con Emacs 30.1. Il [timer del completamento](../../../vendor/elpa/corfu-2.16/corfu-auto.el) verifica il documento visibile anche durante la compilazione. Scarta le richieste superate. |
| csv-mode GDev | `csv-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| dash GDev | `dash` | Shim storico escluso dalla compilazione intenzionalmente; semantica e avviso runtime conservati. |
| diff-hl GDev | `diff-hl` | Opzioni Mercurial dichiarate dinamicamente prima del caricamento del backend. |
| difftastic GDev | `difftastic` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| dired-hacks-utils GDev | `dired-hacks-utils` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| dired-subtree GDev | `dired-subtree` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| dtrt-indent GDev | `dtrt-indent` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| emmet-mode GDev | `emmet-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| envrc GDev | `envrc` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| gdev-doc-view GDev | `gdev-doc-view` | Dichiarazioni esplicite e pulizia delle immagini compatibile con i backend disponibili. |
| git-timemachine GDev | `git-timemachine` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| gptel GDev | `gptel` | Firma aggiornata dell’assistente per le anteprime in linea. |
| gptel-agent GDev | `gptel-agent` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| hcl-mode GDev | `hcl-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| indent-bars GDev | `indent-bars` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| magit-todos GDev | `magit-todos` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| multiple-cursors GDev | `multiple-cursors` | Conservazione della semantica dinamica; importazione degli appunti senza invertire distruttivamente i dati condivisi. |
| nginx-mode GDev | `nginx-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| org GDev | `org` | Dichiarazioni delle dipendenze opzionali e gestione coerente della cache. |
| paredit GDev | `paredit` | Conservazione dei collegamenti dinamici negli adattatori storici. |
| pcre2el GDev | `pcre2el` | Consigli moderni e sostituzione del minibuffer con ripristino esplicito del cursore, anche su Emacs 30.1. |
| popup GDev | `popup` | Conservazione della semantica dinamica nei percorsi storici della tendina. |
| rmsbolt GDev | `rmsbolt` | Configurazione delle lingue compatibile con le versioni 30 e 31. Legge il database CMake attivo per C/C++, conserva directory e argomenti e produce l'assembly nella cartella temporanea. |
| seq GDev | `seq` | Compatibilità con Emacs 30 senza ridefinire le primitive già disponibili. |
| sly GDev | `sly` | Consigli moderni e completamento nella finestra mostrata prima del ridimensionamento. Se chiudi il documento prima della risposta di Lisp, il comando di stampa scarta il risultato e preserva il buffer di comunicazione. |
| sly-asdf GDev | `sly-asdf` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| sly-macrostep GDev | `sly-macrostep` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| ssh-config-mode GDev | `ssh-config-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| terraform-mode GDev | `terraform-mode` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| tramp-hlo GDev | `tramp-hlo` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| verb GDev | `verb` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| vundo GDev | `vundo` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |
| web-mode GDev | `web-mode` | Variabili locali inizializzate senza alterare i valori globali. |
| web-server GDev | `web-server` | Chiusure lessicali e API cl-lib esplicite per le risposte asincrone. |
| [YAML GDev](../../../vendor/elpa/yaml-1.2.4/yaml.el) | [yaml.el 1.2.4](https://github.com/zkry/yaml.el/tree/5546f36bde24a9a8c1934e0f6ce205cd41d72537) | Selezione delle regole della grammatica con `cl-case`. Su Emacs 30.1 il caricamento dai sorgenti rispetta il limite di valutazione predefinito anche quando Hit carica Forge. |
| yasnippet GDev | `yasnippet` | Filtro degli avvisi dichiarato dinamicamente anche su Emacs 30.1. Esito del caricamento in italiano. |
| yasnippet-snippets GDev | `yasnippet-snippets` | API e dichiarazioni aggiornate; compatibilità con Emacs 30.1 e compilazione senza avvisi obsoleti. |

Le prove dedicate coprono ordine degli appunti, conversione delle espressioni
regolari, posizione del cursore nel minibuffer, completamento SLY nella finestra
visualizzata, isolamento delle variabili di Web Mode e caricamento locale. La
compilazione completa controlla anche i file meno frequentemente caricati.

## Correzioni integrate il 15 dicembre 2026

Il registro conserva la revisione da cui deriva ciascun fork. I collegamenti
indicano le modifiche successive applicate a quella base per GT-0014.
Per Eat il confronto usa la replica di Emacsmirror della cronologia di Codeberg.

| Nome GDev | Pacchetto originale | Correzioni e revisioni degli autori |
| --- | --- | --- |
| ace-window GDev | `ace-window` | [c7cb315c](https://github.com/abo-abo/ace-window/commit/c7cb315c14e36fded5ac4096e158497ae974bec9) Mantiene punto e scorrimento copiando la finestra. |
| breadcrumb GDev | `breadcrumb` | [7444e391](https://github.com/joaotavora/breadcrumb/commit/7444e391c86265bea76649b2bcfe40fe3a2ecbd0) Indicizza i simboli Imenu ancorati a un overlay. [a0a45a38](https://github.com/joaotavora/breadcrumb/commit/a0a45a3873124ab49ff8b2b30e7c7189b9ce1fea) Dà precedenza alla regione Imenu del simbolo. |
| consult GDev | `consult` | [a64569f3](https://github.com/minad/consult/commit/a64569f377b8bc0f62e1d2ae0f3ee48ba4a7cc1c) La cronologia di term-mode inserisce il comando al punto senza chiamare term-bol. |
| Debug dello spazio | `dape` | [1951daef](https://github.com/svaante/dape/commit/1951daef650f61b29019428a83ecd84315c5ba97) Preserva il fuoco durante gli aggiornamenti del disassemblato. |
| dash GDev | `dash` | [d3a84021](https://github.com/magnars/dash.el/commit/d3a84021dbe48dba63b52ef7665651e0cf02e915) Evita di condividere liste circolari in bytecode. |
| DevDocs GDev | `devdocs` | [fca4dbdc](https://github.com/astoff/devdocs.el/commit/fca4dbdcafc08522dce5b9863b3f1c7361507a69) Accetta più raccolte di documentazione nella personalizzazione. |
| Margine delle modifiche | `diff-hl` | [768b8f16](https://github.com/dgutov/diff-hl/commit/768b8f16943a85e096930ac0b5982ef681fcef30) Nomi temporanei di lunghezza limitata anche per percorsi profondi. |
| Confronto strutturale | `difftastic` | [fe28c6ef](https://github.com/pkryger/difftastic.el/commit/fe28c6efc6a6ad5ec7ddbccce747694e4b11ba27) Riconoscimento della posizione del primo errore nel confronto. |
| Terminale | `eat` | [2708a00e](https://github.com/emacsmirror/eat/commit/2708a00ecbf0b7b2f7314a9a97fb36496ccccc2f) Incolla nella riga senza inviare il comando al terminale. |
| Hit, discussioni | `forge` | [ff7cc2d0](https://github.com/magit/forge/commit/ff7cc2d089209fbaafa67adf0d6de3131243e21f) Aggiorna la discussione dopo una risposta priva di numero. |
| HCL GDev | `hcl-mode` | [ff4fb080](https://github.com/hcl-emacs/hcl-mode/commit/ff4fb080454144f700ed371ded96fa53d8b98b08) Arresto della navigazione alla fine di un blocco incompleto. [014782bd](https://github.com/hcl-emacs/hcl-mode/commit/014782bd3e7145501dcb638130566ddb3da8684d) Numero di blocchi predefinito per il comando di navigazione. |
| indent-bars GDev | `indent-bars` | [9e5d39d2](https://github.com/jdtsmith/indent-bars/commit/9e5d39d2e05920905c9b20a46ea05dc00cf795f0) Limita le opzioni locali al buffer e aggiorna le finestre interessate. |
| jinx GDev | `jinx` | [8ec6f474](https://github.com/minad/jinx/commit/8ec6f474c9917dab435a06cf29429742556318be) Limita il controllo differito alla porzione ancora accessibile del buffer. |
| Hit | `magit` | [07f637e1](https://github.com/magit/magit/commit/07f637e1b474a263b57a1c628e5973ef7ff7db9d) Rispetta il remoto di invio configurato per ogni sottomodulo. |
| marginalia GDev | `marginalia` | [381af583](https://github.com/minad/marginalia/commit/381af583d2530796b9955ff2fe0cba3ad3119943) Evita chiamate a TRAMP per espandere il nome di una cartella Dired nelle annotazioni. |
| Markdown GDev | `markdown-mode` | [3cd9caee](https://github.com/jrblevin/markdown-mode/commit/3cd9caee5c31fa8f2277d3e339dcc0d530b7e862) Gestisce i blocchi di codice non chiusi a fine documento. [28ca816f](https://github.com/jrblevin/markdown-mode/commit/28ca816f8ac59b81fe6426154bbadfd36cb5a113) Riusa il pulsante di ciascuna casella di attività. [80460e28](https://github.com/jrblevin/markdown-mode/commit/80460e2818c3b1a420a96c26df42dc821e93f865) Limita la ricerca del codice in linea alla riga della tabella. [63321854](https://github.com/jrblevin/markdown-mode/commit/63321854d5da938fcf4867d39f77c90718dc7199) Evita l’inserimento automatico di modelli durante l’esportazione HTML. [311cd207](https://github.com/jrblevin/markdown-mode/commit/311cd207a9954337510e9353eacf0bbb49807a39) Inserisce il collegamento al file trascinato con la scelta predefinita. |
| Cursori multipli GDev | `multiple-cursors` | [2aedcc97](https://github.com/magnars/multiple-cursors.el/commit/2aedcc9791ec744177fb6eb5db58b4cc221b05ac) Rifiuta la selezione vuota prima di creare cursori ed evita messaggi per ogni corrispondenza. |
| Org GDev | `org` | [f7d22528](https://github.com/bzg/org-mode/commit/f7d225282283923eb41c90c9d03faf91b7abf425) Scadenza dei blocchi di sessione della cache. [e83e1722](https://github.com/bzg/org-mode/commit/e83e1722baca93243a6ef8e6dff0d1a52c3dd34a) Percorso del documento prima della prima intestazione. |
| Common Lisp | `sly` | [d4e6547e](https://github.com/joaotavora/sly/commit/d4e6547ea2f51ec54a3b6d4a2bb3b0ea1ae8dc9a) Controllo del buffer di origine quando arriva la risposta asincrona. |
| Swift GDev | `swift-mode` | [5ee70779](https://github.com/swift-emacs/swift-mode/commit/5ee70779cd6d4f643016d6d0f4d5ed7d33766334) Avanza anche sui prefissi isolati `#`, `@` e `$`. [f48ca7a9](https://github.com/swift-emacs/swift-mode/commit/f48ca7a92e70d7ea20ed53ccb41b045ebfbf6ddc) Evita l’errore Imenu su func o macro senza nome. [05dd504a](https://github.com/swift-emacs/swift-mode/commit/05dd504ab047853e278ae05fcf16ccff70a838b7) Limita il calcolo della funzione corrente al buffer Swift. [05333634](https://github.com/swift-emacs/swift-mode/commit/053336346073e6e2849c19cadd6c6e3e79985c2d) Conserva i commenti vuoti a fine file durante il riempimento. |
| transient GDev | `transient` | [93423bb0](https://github.com/magit/transient/commit/93423bb0c97aea87d49c50676ee63d1e5817c787) Conserva i tasti del menu durante la modifica della ricerca incrementale. |
| vertico GDev | `vertico` | [6976caba](https://github.com/minad/vertico/commit/6976caba3c83799e54d3e2647f6dee79f18869b2) Misura e ridimensiona il minibuffer attivo anche se il fuoco è altrove. |
| Certificati GDev | `x509-mode` | [fb313313](https://github.com/jobbflykt/x509-mode/commit/fb3133130ba4303df037cd86231865b1fdf668a0) Password PKCS#12 esclusa dagli argomenti del processo. [ed6b2a06](https://github.com/jobbflykt/x509-mode/commit/ed6b2a06007f6b2b6ad75373b0278be86c4aae5a) Ricerca del primo blocco PEM riconosciuto. [ca219757](https://github.com/jobbflykt/x509-mode/commit/ca2197578c5d4e3aa1888e9a1369ceebe6860992) Conservazione dei percorsi con spazi e degli argomenti vuoti. [b617f338](https://github.com/jobbflykt/x509-mode/commit/b617f33879e5d4d5600b5b7ccf89827848c15393) Posizione del blocco PEM conservata durante le modifiche. [77b703fc](https://github.com/jobbflykt/x509-mode/commit/77b703fc14c76ed3c189b2a04399e5d62e4f5a0c) Scorciatoie della vista multipla isolate dalle singole viste. [7e737679](https://github.com/jobbflykt/x509-mode/commit/7e737679ace1426b85097c9e7b2aae07fa4a1693) Posizioni ASN.1 corrette alternando le modalità di navigazione. [6183dc01](https://github.com/jobbflykt/x509-mode/commit/6183dc010f4e482eec10445c0b59441bb340d698) Riconoscimento degli identificatori nelle righe indentate. [40ac5e5c](https://github.com/jobbflykt/x509-mode/commit/40ac5e5c459f954d03a3b760779bd39d0cbba94b) Visibilità della selezione iniziale nel buffer esadecimale. |

Gli adattamenti locali proteggono inoltre la selezione a fine buffer nei
cursori multipli, la navigazione HCL senza graffa iniziale e il separatore
del percorso in Org. Il lettore PKCS#12 elimina il buffer parziale in caso
di errore. La password passa a OpenSSL nell’ambiente temporaneo del figlio
e viene cancellata dalla stringa di ingresso anche se il processo non parte.
