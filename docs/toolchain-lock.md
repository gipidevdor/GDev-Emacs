# Profilo della catena di strumenti

`Brewfile` descrive i pacchetti richiesti. Homebrew risolve i rilasci disponibili
per il sistema e l'architettura correnti: il file non garantisce una ricostruzione
binaria identica su Mac diversi. Il `cpanfile` fissa le versioni dei cinque moduli
Perl obbligatori; le dipendenze transitive continuano a essere risolte da CPAN.

Per conservare e confrontare un ambiente già preparato:

```sh
python3 bin/gdev-toolchain-lock.py capture /percorso/profilo-toolchain.json
python3 bin/gdev-toolchain-lock.py verify /percorso/profilo-toolchain.json
./bin/gdev-bootstrap-macos --locked /percorso/profilo-toolchain.json --no-launch
```

La cattura legge i file installati senza installare, aggiornare o interrogare
cataloghi remoti. Registra sistema operativo, architettura, prefissi, versioni,
permessi, collegamenti e SHA256 dei contenuti. Comprende gli alberi dei keg
Homebrew installati, i metadati dei cask e le applicazioni `.app` collegate;
per Perl comprende interprete, moduli caricati, librerie XS e file elencati nei
`.packlist` delle distribuzioni dirette; per Quicklisp comprende client,
distribuzioni, archivi e sorgenti installati. Esclude `tmp` e `local-projects`
di Quicklisp, che contengono dati temporanei e progetti dell'utente.

Il JSON è specifico del profilo e contiene percorsi locali: conservalo con le
prove dell'ambiente a cui appartiene. La cattura registra anche pacchetti o file
mancanti e può quindi descrivere un ambiente incompleto. `verify` controlla che
quel profilo sia invariato; `verify --require-complete` richiede anche tutte le
dipendenze obbligatorie e i rilasci Quicklisp fissati.

`--locked` applica quest'ultimo controllo prima di installazioni, copie di
caratteri e collegamenti. Un errore, una dipendenza assente o un contenuto
diverso interrompono il bootstrap. Le opzioni `--skip-*` non aggirano la verifica.
Dopo una verifica riuscita non vengono eseguiti risolutori Homebrew, CPAN o
Quicklisp. Il bootstrap prosegue con i collegamenti e con `gdev install`.

La verifica confronta il contenuto di un ambiente esistente; non scarica
automaticamente vecchie bottiglie Homebrew né promette portabilità del lock fra
prefissi, versioni di macOS o architetture diverse. Non è un inventario completo
del sistema: librerie di macOS, file Perl caricati solo da altre funzioni e
artefatti esterni ai cask diversi dalle applicazioni non sono attestati.

L'installazione ordinaria di Quicklisp usa l'installatore con SHA256 fissato,
il client `2021-02-13` e la distribuzione `2026-01-01`. URL e impronte sono in
[`gdev-bootstrap-pins.json`](../bin/gdev-bootstrap-pins.json). Lo script verifica
via HTTPS installatore e descrittore della distribuzione prima di eseguire Lisp;
il client Quicklisp usa ancora HTTP per i suoi successivi scaricamenti.
Questi vincoli non attestano l'intera acquisizione delle dipendenze. Il percorso
`--locked` evita completamente quegli scaricamenti e verifica i contenuti locali.

Le modifiche alla toolchain richiedono una nuova cattura e una nuova verifica.
Le prove isolate con eseguibili simulati, senza rete, si eseguono con:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 test/gdev-toolchain-lock-test.py
```
