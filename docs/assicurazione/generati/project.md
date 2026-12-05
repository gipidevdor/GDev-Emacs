<!-- Generato da GDev; non modificare. Fonti sha256:68888954b2e2a2e165702534f58bc520c967431b3485ca5e194c2e990ab25c34 -->

# GDev-Emacs

Fornire una postazione Emacs e una piattaforma di sviluppo governato che applica a se stessa requisiti, procedure e controlli.

Stato della definizione: DEFINED. Approvazione umana: NOT_VERIFIED. Nessuna certificazione attribuita.

## Requisiti e verifiche previste

| Requisito | Criterio di accettazione | Metodo | Procedura |
| --- | --- | --- | --- |
| GDEV-P01 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P02 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P03 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P04 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P05 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | model-check | GDEV-VERIFY |
| GDEV-P06 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P07 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P08 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-P09 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q01 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q02 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q03 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q04 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q05 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q06 | Tutti i casi di verifica collegati devono risultare superati sulla revisione corrente. | test | GDEV-VERIFY |
| GDEV-Q07 | Le prove collegate devono verificare limiti strutturali e invarianza dei risultati; il catalogo distingue algoritmo, rendering e I/O. | test | GDEV-VERIFY |
| GDEV-P10 | L'apertura del primo file Swift all'avvio attiva colori e comandi; chiusure annullate conservano il proprietario, processi attivi lo trattengono e il rilascio elimina capacità e callback possedute. | test | GDEV-VERIFY |
| GDEV-P11 | Il profilo macOS predefinito usa build/gdev; la compilazione dal riquadro non chiede nomi di file. I profili personali prevalgono, i prodotti restano nel progetto e un errore interrompe l'avvio. | test | GDEV-VERIFY |
| GDEV-P12 | Valori strutturati, precedenza degli ambiti, impostazioni tardive, cronologie e sessioni sopravvivono alla riapertura. Il progetto attivo determina le preferenze applicate. | test | GDEV-VERIFY |
| GDEV-Q08 | Un profilo vuoto si inizializza senza archivi preesistenti e conserva i valori al secondo avvio, anche con percorsi non ASCII e primi scrittori concorrenti. Articolo legge un profilo precedente dopo la migrazione. Errori SQL, lock, copie corrotte e pubblicazioni interrotte preservano i dati recuperabili. Il ripristino in un nuovo profilo è ripetibile. | test | GDEV-VERIFY |
| GDEV-P13 | La scoperta indica il progetto formale. La CLI funziona senza editor e conserva il tipo agente nell'audit. Un nome utente non concede autorizzazioni. I passaggi su mandato riportano la decisione effettiva della persona e l'esecutore. Cache temporanee rimosse dopo successo ed errore; codici persistiti stabili e nomi italiani condivisi. | test | GDEV-VERIFY |
| GDEV-P14 | Cartelle senza Git e sottocartelle usano la radice corretta. Make conserva il proprio obiettivo predefinito, espone attività e variabili senza riscrivere i sorgenti. Le attività rispettano il contesto esplicito e attendono l'ambiente prima del catalogo. Perl prepara e costruisce prima dei test; Python costruisce pacchetti o bytecode e prepara gli strumenti creando .venv quando manca. Dopo una configurazione riuscita si aggiorna l'ambiente dei documenti della stessa radice. Il controllo comune è passivo e offre recupero; il modello finito rileva falsi successi e fornitori privi di contratto. Il bootstrap sceglie il checkout senza domande sul percorso, conserva le configurazioni Emacs e attende il riscontro della finestra GDev. | test | GDEV-VERIFY |
| GDEV-P15 | Comandi scritti e vocali condividono grammatica e catalogo; sequenze incomplete non applicano effetti parziali. La lettura usa voci di sistema. Risposte superate, cambi di documento e arresti non scrivono altrove e rilasciano l'audio. Il riconoscimento è disattivato per impostazione iniziale; solo l'attivazione esplicita prepara modello e strumenti. Download riprendibile, dimensione, SHA-256, origine e licenza sono verificati. Le prove acustiche reali restano distinte dalle simulazioni senza microfono. | test | GDEV-VERIFY |
| GDEV-P16 | Fonti modificate, aggiunte, rimosse o esterne e record duplicati producono una diagnosi riproducibile. | test | GDEV-AGENT-PROJECT |
| GDEV-P17 | Argv senza shell, radici omonime distinte, ripresa nativa e arresto limitato al progetto corrente. | test | GDEV-AGENT-PROJECT |
| GDEV-P18 | Una versione diversa è rifiutata prima delle modifiche. clangd e disassemblato ricevono il database dell'albero attivo. I comandi per i preset pubblici o locali conservano parallelismo e opzioni CTest. | test | GDEV-AGENT-PROJECT |
| GDEV-Q09 | Banco reale entro tutti i budget; preparazione della cache pubblica di attivazione, del supporto nativo e verifica delle cache hanno durata esplicita. Sul banco Mac dedicato identificato nel rapporto, cache verificata: init <=3 s e primo ridisegno Emacs completato <=5 s; secondo avvio stessa cache <=3 s. Il tempo della successiva validazione AUTO è registrato separatamente e non sostituisce il ridisegno. Le fasi diagnostiche opzionali usano lo stesso riferimento temporale di before-init-time, senza riscrivere i tempi soggetti a soglia. La CI GitHub condivisa esegue gli stessi controlli funzionali e riporta tempi e violazioni senza qualificare le prestazioni; la qualificazione stretta resta predefinita e obbligatoria nella procedura formale. Il primo caricamento non preparato resta una misura separata del loader di sistema. | test | GDEV-VERIFY |
| GDEV-Q10 | Tutti i controlli obbligatori della copia isolata passano; rapporto con impronta sorgenti, tempi e perimetro, senza attribuire copertura globale. La modalità ci-functional della CI condivisa conserva tutti i controlli funzionali e i quattro avvii GUI, con tempi e violazioni dichiarati; FUNCTIONAL_PASSED e performance_qualified falso non sostituiscono il successo della qualificazione stretta sul banco dedicato. | test | GDEV-VERIFY |
| GDEV-P19 | Righe complete, residui, frammentazione e filtri rientranti rispettano lo stesso limite per richiesta. | test | GDEV-VERIFY |
| GDEV-P20 | Riferimenti mancanti, non consolidati o non fidati sono rifiutati prima del merge; solo fast-forward e revisione precedente conservata. I firmatari interni al checkout sono rifiutati anche con alias Unicode e modifiche concorrenti ai metadati della directory. | test | GDEV-VERIFY |
| GDEV-Q11 | Capture e verifica non installano strumenti; --locked richiede un profilo completo e identico, con limiti di ricostruzione dichiarati. | test | GDEV-VERIFY |

## Standard e copertura

| Standard | Edizione | Applicabilità | Perimetro | Indice |
| --- | --- | --- | --- | --- |
| nist-sp-800-218 | 1.1 | applicable | indexed | COMPLETE_WITHIN_SCOPE |
| nist-ir-8397 | 2021 | applicable | indexed | COMPLETE_WITHIN_SCOPE |
| iso-iec-ieee-29148 | 2018 | applicable | bibliographic | BIBLIOGRAPHIC |
| iso-iec-ieee-42010 | 2022 | applicable | bibliographic | BIBLIOGRAPHIC |
| iso-iec-25010 | 2023 | applicable | bibliographic | BIBLIOGRAPHIC |
| iso-iec-ieee-12207 | 2026 | applicable | bibliographic | BIBLIOGRAPHIC |

## Compilazione ancora necessaria

I campi dovuti sono compilati. Questo non attesta l'esecuzione delle verifiche.

## Impronte delle sorgenti

| Percorso | SHA-256 |
| --- | --- |
| .agents/skills/gdev-develop/SKILL.md | 870f3fc61cc55db746cbe17d4ab3c499675f7bef6f100ac21f6f2e2fe26bfc32 |
| .gdev-assurance/procedures/agent-project.lavorazione | 852ef2fe72cbf7b6185f90fdc40e1b49ee956c7db3e835a7da9a0c343cc0e38d |
| .gdev-assurance/procedures/cli.lavorazione | e95ea6bab1ff8bf58be2c2718cfe6d797114dd28bee44184cc25daaf83536990 |
| .gdev-assurance/procedures/distribution.lavorazione | 6d4737367605c5c80aae19cdeb9f0790e0cc46cb37ae63beca7416eec946afe3 |
| .gdev-assurance/procedures/documents.lavorazione | 7ac50b0a01123bc399290677166db1fd419ddb38a9e084bd899cb8e39a9b9718 |
| .gdev-assurance/procedures/ert.lavorazione | 94389ead1782cb19dc10b898699930df3949b8c82d29d6c03b5b511834593984 |
| .gdev-assurance/procedures/git.lavorazione | 899f1e82c19bf5c5dab07372dd6697d63001312a70d88bf7096873b46fb80d73 |
| .gdev-assurance/procedures/preflight.lavorazione | 74c380d9287bd250704d23ae0b812af350c004ad3a1453fa2c4ce5f6ae4f8ef5 |
| .gdev-assurance/procedures/reliability.lavorazione | a27c887bb8a0d031ceec8aad16d599de819bcef8c7d46d81cb59f144d12cd87d |
| .gdev-assurance/procedures/report.lavorazione | 94e25f7ca453bd2e3ab0d8c521ee5533cbd9e61091b94182e1f19809586996ef |
| .gdev-assurance/procedures/verify.lavorazione | bf32cbe2d2dadf344adeaf4618449a7af7fea78056d296f3e369ec9b0e5990a8 |
| .gdev-assurance/project.eld | bdd79d2d6c72b1e74c244b51ef9cdf79a14340e11fc119ae560679099a6268c3 |
| .gdev-assurance/self-check.eld | cbedc3b3cb1854e9c4658a628e9c428bc19bfc3151607957407ea7a065519512 |
| .gdev-assurance/snippets/configuration.tmpl | 4c215718ce36097f4c0babfd4b6953f76e4548a2d72a34e2a738182874ffc495 |
| .gdev-assurance/snippets/documentation.tmpl | e7dad1613b67b1be991a666e5b111e9a6b1a0f318129143d491f1d2d09522695 |
| .gdev-assurance/snippets/error.tmpl | 5ecd5cfdef12baf30ff6a21b9638bbd850c0f648ce00e1741bc7c4bae0ca2a7c |
| .gdev-assurance/snippets/function.tmpl | 6ee73791c5555c4d3a9598a1084ab41830fbf1353b9dbfb4158e8fe53879f9af |
| .gdev-assurance/snippets/procedure.tmpl | 785dd2bbe929e7f2f459247313df00cdefc21a5053e61a17d0e86df3ccf24d7e |
| .gdev-assurance/snippets/project.tmpl | 790e73ac5d3e257887572c300ac98291df313b8e0999b23cb8e40716b699e8d0 |
| .gdev-assurance/snippets/requirement.tmpl | dc96985e521cc6f41b1073bcfe37dbe47f0f2b6f3bea3833f9117697b5e83de2 |
| .gdev-assurance/snippets/test.tmpl | bc6a205fb3a20828a83dda364bfe0457d47cc6622cd009656030af131b525968 |
| .gdev-assurance/snippets/work.tmpl | 13909b847a937dd245e2ee01d837689b67190c1ba88ecb80ad65c2bf0d6d9384 |
| .gdev-project.eld | 4b4a669015321eed92a7bc480d4fcba3ab19e9653404bbd4c1fa855fcc9da035 |
| .github/workflows/ci.yml | e26db9c2a7c8bf45db3975a63849fdccccc089500e83b6c89ad81b78cebdc71b |
| .gitignore | 95192534151a39de99da6f66dee72e82142ad7bb46c0fc3d4314574aafadf416 |
| AGENTS.md | 9c1661033c9d17da360dc670ba3dab74f0ff20bb79d5d679e36975539e6c41b2 |
| Brewfile | 89ff17a0b070847fd9939d61100ca72b293e3c54c6d094f16ece3f0facd76b49 |
| LICENSE | 3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986 |
| README.md | 6babcd839d095018b2a826fc63587711f364881664678ed509ffd8639ae4ba63 |
| bin/gdev | 9f31aeb95151c06e9c361281722c74cb6faeb4b0ff57ae0388d2de6d0683c054 |
| bin/gdev-agent-entry.el | 5cfb27e624670db9b129430bba49ebfd4f64922b16fda8f4a01133c5112e3af9 |
| bin/gdev-assurance-check | e42e170e89879d31aba1541c24ba52ddeaaafbe1af8603002ea64bb483318d1c |
| bin/gdev-bench-workbench.el | d402f938a9910d1ea637154ccf28efb123a9cec2a5bb6b3d1401c5857f7ab9e0 |
| bin/gdev-bootstrap-macos | b38166ac313acaa689131ab4a7bf737e34e1076a20db3126137e2a31dde91f79 |
| bin/gdev-bootstrap-pins.json | 2642d5ade865b8f14210a1cba69a2d074c562cc2510cc027aff97f7030e00d9b |
| bin/gdev-cli-entry.el | 49192b8d217d1c95129e5f3a455728af4a3b274c2319ea1ce493dbd1c4df9993 |
| bin/gdev-startup-check.el | 8c3c4a3ae52402ee93fdac11c6dc00cc35656c459a76cfa8bddc63146a661639 |
| bin/gdev-taxonomy-import.py | e873866d1ec6acd6860ebb7eb647713182f771e2dcd064e8f35b87baae2edfbb |
| bin/gdev-toolchain-lock.py | 05e40a025f772f5f631d245b4ba1619be4875bf790e86a5433447049e76ea984 |
| bin/gdev-voice-models.json | e8cfc21f43c90e6743480bfaa4026a15d776f98a171e75aed4f439836cec119b |
| bin/gdev-voice-prepare.py | b565078e1339d3c5644b86061811eddf2294468838b4aae3da96ddbe674be2f1 |
| cpanfile | 332ff16996f2520ab705dcd630d3f8739f2badafdbe793efd86347c4853bcfbd |
| docs/agenti.md | 7feba35e9c1dbec19434501641b8dae38caf9bc3251a5e9211ccddd591b6770d |
| docs/algoritmi-e-visualizzazione.md | 40b38a4e89a13db4c3cf8b8935274ef74ea66e8f9db24f928755874933c32bbd |
| docs/architettura.md | 1dc833eb9ef185f1924b1f9221a23244daf4656693822897188280dde86d3d53 |
| docs/assicurazione/standard/indici-fonti.json | fe79879f1fac46479adef672e8407d0b41fded47c0d888d51549d8432d373446 |
| docs/operazioni-progetto.md | 52378b7e6e390308ef87d4d5842c7617af616f6a1a8271ec312282bb855b5739 |
| docs/voce.md | 1de9e3de9d717d7c1e25881de68196fad1fc6325976cf8f565901e9ff3dedc85 |
| early-init.el | 6537e139ff44abe0952b63d8f645e24486aeadf757c6a169d146311e8a09a829 |
| init.el | 840a40c3dcdb631f1ce535564d2d22baf69ab468f0f82b113853b6e92a900cba |
| lisp/gdev-agent-interface.el | 4b0bb693d194856ff9487e3cb01bf0bbe86f57f01933b79ddd6b40304d57898a |
| lisp/gdev-assurance-actions.el | dc7943ac9793b3f557d79a5d3d0b59a6cf8642f30efee613f6a08d123bfa79e9 |
| lisp/gdev-assurance-api.el | 4bc47f3ceaa67d6dad59a17fc200c10bebfb6e7b356b24ab62533beac795fa01 |
| lisp/gdev-assurance-db.el | f5d825072ef03ac29e2543418674be0de41b7ba3b9fc99e4d1466ff8ccf08b16 |
| lisp/gdev-assurance-git.el | 39e78798f7434a56504c636d5c475f431278da5506398203d800f92b17c8669b |
| lisp/gdev-assurance-labels.el | be1a4bf1a47e9308fff7ad6de6012242704099bbf42d8f37d3ffd3e7bebdbe6d |
| lisp/gdev-assurance.el | 37316a89932c8b9b191095857f232e989972f0fbb818d7e86441b3c0a2239902 |
| lisp/gdev-auto-modules.el | c29e650a1564c82416d97c7f17fa65b7681eb1b634bbd67fad1053a5f96085ef |
| lisp/gdev-capability.el | aeee58454258091d21b8ed49c37b25195cf97bb79f88eec3159caf89b83689ba |
| lisp/gdev-cli.el | ee69438cc75bd8874799e1c5cefbe97c67ff28763302e954e6fb26b7d0ea05d5 |
| lisp/gdev-codex.el | 03aad6902fa026f852d85f81ef94d906c5cc06f8aae0cb1acd2aa8b17e494983 |
| lisp/gdev-commands.el | 18d6ab74fd864b1289488515245e4cc267d5a17737ee17169b321546351a3468 |
| lisp/gdev-compilation.el | 59c428c3b74438e5380336e98ef14c07cd16f26110322886b63c47ad73913cd3 |
| lisp/gdev-core.el | a436ca4209611578a57a4b8954db963cdfe37b995d4c6aa51aee83b769d8d545 |
| lisp/gdev-custom-db.el | 2b14e9553a8c0f91d9729a79e488e4c1280a351e94966a8f3132efc934f1b88e |
| lisp/gdev-documents.el | 02f1b17fb9b0cc2f24cd4bacec2fabcd56fc2251126b0c996242ffba9b6e0bb6 |
| lisp/gdev-drafts.el | 2015d44b168369dc876ce2ddd6c3119990d82145162f0594a328c24778f2d1c6 |
| lisp/gdev-env.el | c7748f5ce81960a7a48fbfe1d51536891fc7bfe1e91f40a68bbcf9df472bcec5 |
| lisp/gdev-evidence.el | 8b629159cedd0922c0b918f2e6c7f9ab5d20cfed8b1011099a08a124ebc661ba |
| lisp/gdev-file-scope.el | 77050bd2c18a54aabc0300d008084cc364bcb6feb6b792b350aabc7135509d12 |
| lisp/gdev-flymake.el | 0ac03acd18684420bbcae669324c73db0b1087e8612abf2693cfded54551a0e5 |
| lisp/gdev-formal.el | ac02087c8f5eecf7bcfcf5686500410438a2b4d98a290769e7df814ead0bdd6d |
| lisp/gdev-graph.el | 6c2d6348c545020ee07d5324dcb1310d77da782989464b5d1d40e8f97bdef6fd |
| lisp/gdev-handlers.el | 9df28fb7d00fa63d3f0b2be251b5f2562f80262fa935c0f9bf3a443a6d6aa145 |
| lisp/gdev-install.el | 9d6a3a60e5c7288ecb360c40285f4f4ebd36d3c07c8967eddd38c5fb4e18d4db |
| lisp/gdev-keys.el | 114d7777f9f291b030177a1ab917dfc170ad605608210db84349f3ff70cab72a |
| lisp/gdev-language-modes.el | ef6697764721789f2cccb5a301291756ff1b1ee56089ab78f82c1762433c9737 |
| lisp/gdev-launch.el | ea08d3ea9ba59933fbdba5c0da8242de137bc795fd4858282ad62526fc678c4f |
| lisp/gdev-lib.el | 1321f650ddedc6a07d3cf232cf5c7b3a4f652d73d44a08a8bd3084e43d77c75c |
| lisp/gdev-mcp-server.el | 274fb33e0cca3ccb879f4c8f9032fcbfd9b2bcac68871a248192c2db6ff9feca |
| lisp/gdev-modules.el | 1f6c1e852f8953d889f0f28a1c90614855c4731e04382f57ca7ef1c4bd36f203 |
| lisp/gdev-native-check.el | 418647544e4d91d00bdc9124c62816906ddaee30c84a51fdec58d67386f64d80 |
| lisp/gdev-native-state.el | 96d23002263f0004fc3da1cb2a4d12d4ef0a8ea8cb8dc4cb84324ddc6f733928 |
| lisp/gdev-procedures.el | a567df94f96d635504f047911c9eaacb7857e9882111d76df00caf51f08efca1 |
| lisp/gdev-process.el | 8a1cadc7a453f78a7137d40e6d0a62b75581f30ad1134910b961fb1aced25492 |
| lisp/gdev-project-catalog.el | c31eb7e30fd5ee8734e71ea9e4bf7046ac005e078d3988fb82bf976bddabf2ea |
| lisp/gdev-project-operations.el | af1e6b8464b99cbe6903421caa77e348ae086ce1f24291faf54fac7eaa5d1368 |
| lisp/gdev-project-report.el | 534de66da534cfd83efa20baccf1ecab91661d9eb9189136d65dbe175cfef671 |
| lisp/gdev-project-store.el | 4e4b0546cb6588dfeaf172bfae2d70726ef0302147a572c62de9ecae833a292a |
| lisp/gdev-project-templates.el | 1d17957f16dcb98462097d10e890a0457e90beb894c445c12a18402d2629536f |
| lisp/gdev-project-types.el | 8f819ac1371650b188aa0266493e81de93926dc0dad1930cc4efff29bdf1f74e |
| lisp/gdev-project.el | 2ab54610a71013c71d31e7ae75917d88ef2ebb2e6c370ef154b3407b8ee759fa |
| lisp/gdev-scoped-options.el | df0a42062d9a2fe674f0fc6dafae667c42842c82e465c12ac84466f193284b33 |
| lisp/gdev-session-db.el | d953af6a9ebc04556b9604fae8beba6e0e0cdaea35281d86cd5b3da11992eed8 |
| lisp/gdev-standard-assessment.el | 948aaeb0f9c63dd81ac3126502521b0d0aa9bf05986e81a0d07855da3dac5785 |
| lisp/gdev-state-db-maintenance.el | a5e64e096cfe29bec2261842d45f8a4ea42cedafd8b0a43066e1703e0a57aacb |
| lisp/gdev-state-db.el | 83ad5c72d73aa8f2a259b70a8c31c2d2d20acd6cfe5ee44dfc03fc2b2e33142c |
| lisp/gdev-taxonomy.el | d8ddd4eb5769abb6b02255832b08b9bafafd01f98003a2ecea803be7dfbef54e |
| lisp/gdev-trace.el | 5f1a5596ac41815954a8f60c68c7c24504e330417ff4a01cedd9b678b2d72a71 |
| lisp/gdev-voice-audio.el | 356de55852e2c75d3c575a25423b864e1d4258aab72ccd34cb6b3ab5de1da1a2 |
| lisp/gdev-voice-backend.el | 56f38459ca2a76e1d4d4eecac2925182c8b5afb5bc8a85d21e4c36973c86fe94 |
| lisp/gdev-voice-italian.el | 71ec05e348a2c5f8f12452ce12cd0a5e138b7f084aea53bc86877ba6136a972c |
| lisp/gdev-voice-view.el | f2ce7afe8b9b5b97f2bdc323f1821d0ab23c655c784ca15142f99589729745e6 |
| lisp/gdev-voice.el | 821fc61bf54138a09ec7052a7b586c0761cf8607b82cee6271f49423b67566a5 |
| lisp/gdev-work.el | 41ea1ccf1500e6af9f69eeae7a41120aefe031289a0c1fa1dd34721f43d5ca78 |
| lisp/gdev-workspace-roots.el | 7c86f8438f3fa88757e53619fc72c7d94161095ee13b5772bb0f2ad5a4abfac7 |
| lisp/gdev-workspace-state.el | 51814b04bc20efc7661665d9b8fbe1bc323f5e869ced81740c2166a47b513ab1 |
| lisp/gdev-workspaces.el | 897b21ce6cc65a46fada3c900a3a23729cb193513c672c333024851a366c8b29 |
| lisp/gdev-xcode.el | 5beac6118853cfa26bc476d5107aea8e87221602772704ec23c8794b31db1a1a |
| modules/completion/vertico/config.el | 7a7b1e5777e3d0f4396b7ac8178907e6ee21820348f2a36177c669c4a2224301 |
| modules/config/default/config.el | 0ace7b67a0ddac4933a06e1d456c3fe6a9df671f833a710de3535059fc6d7241 |
| modules/emacs/ibuffer/config.el | 1850b66d2cd7e635d30dbf8233d2952b05afaffc36f18a79279b056048f96b2f |
| modules/lang/cc/config.el | e3c3b005058a887c013b5e201cc0e0cee11a6b8c18a587b59628c74c63fbee3c |
| modules/lang/common-lisp/config.el | f27312ef899c9c7de9b72f236fa441bacdcfd0e2aef82e4b692811efeca0f014 |
| modules/lang/data/config.el | 40a6d93390dd7190fce598592c82c4a00b31688226850ac2ba72d21054133f25 |
| modules/lang/javascript/config.el | ed23ef532d94b43c6536b5f4512318f905e1c0588e11d62605981555814f65d5 |
| modules/lang/perl/config.el | ef2f44957142a48d114b6bd889a3986848aa2ba02d9ab5f8e7ec37aba9efd2c0 |
| modules/lang/python/config.el | b456ae00d0326ce30e594552ae64ffffc7e61baba91f753c4e8d75cbb12ec10a |
| modules/lang/swift/config.el | 459629313911aef6008b33b93782c26c0a0e3d4e77986cc9dd14ac4222064b6e |
| modules/tools/agent/config.el | c9fb47adcf6fffe522117782f892515c5dbcb1e9e3fe719865156764d3e9e048 |
| modules/tools/build/config.el | 77c7f9a10ffc60c1ecf7dbb76c0e5984989861a209e46262531687c871c02f99 |
| modules/tools/build/gdev-make.el | 6ae2078fb6628c42892ffcfaf322c797b8077cfbb4beee78ec6b87346e6de40f |
| modules/tools/build/gdev-mise.el | bdbe85a0ab7aee703d0b8e4fe267023ceec7b2b3130d9302dc82a348dbcbfdbb |
| modules/tools/build/gdev-project-control.el | 7fd7e13c6fdb40258bc475955ed7e2daade2e9228a8545340ff7835c39f03305 |
| modules/tools/eval/config.el | 39d7259cd14896be2f37473fc39e7586028f6fdb0e6fe17d7dd766ef2101fa9c |
| modules/tools/jupyter/config.el | 8ad0df62fc0d5f1e71d863292e3594a3ebc46dc7d710f317f7bcaee68e67c317 |
| modules/tools/lsp/gdev-lsp-refactor.el | 35ddb1524a307d6d0a5877d48c5a72fd5022a3db623420ddc60fe849d34d6253 |
| modules/ui/sidebar/config.el | 35bd8b57504afde0a4d7e510027ece7262a0f8fa8230a63258aabfe7ba08d08c |
| modules/ui/workbench/gdev-activity.el | ef359d2aaf7307c530588d493eb3677652276a19d7015714600fb776eac9dbd6 |
| modules/ui/workbench/gdev-assurance-workbench.el | d64c698b48acb3012b22bc1a73d30b7d603593df292463153f23b8660402696a |
| modules/ui/workbench/gdev-command-sidebar.el | 6d24ac676e80a3b3f5e77c10bd3500206cb00032e1248a3f2d7924b454903c57 |
| modules/ui/workbench/gdev-context.el | d38ba64b00a854b62ad02dbd8e7104071ae1008d4bdf435050e4de863959fa4b |
| modules/ui/workbench/gdev-lavorazione.el | f395d5e7c6eea6020ff34e59c6a6cfa700935bd94ddcf2a2ff54e2c366eaf2dd |
| modules/ui/workbench/gdev-layout.el | d86f02f1fcf09ec38a360a628b7c4ce7e38f172a1d14c533f2e86e943d9f7d1d |
| modules/ui/workbench/gdev-menu.el | 62c6331bd4f1b6a7821442f751d8a99ab55c7e63ef3b60538f9137ba4dc0edf2 |
| modules/ui/workbench/gdev-minimap.el | 4129141375e12e454a93c01332e66367ff3a2a2dcc801573edad4ae4cdb04add |
| modules/ui/workbench/gdev-preferences.el | c3b02b2d75ce4811812349c5f62f15a5fb9762fbcfefa740b2f45dae6cd4e2c0 |
| modules/ui/workbench/gdev-project-view.el | 8ebd741b5a816c6876a23435d15d276cfe1250a86cc23b1ef30073ce7d4947f0 |
| modules/ui/workbench/gdev-project-workbench.el | 560d2f914567f81051f3cc72c05933ebb8fac53bfeecd91dc4d8820d40508c79 |
| modules/ui/workbench/gdev-search.el | d258f452e41e92ed27e96da5a0d445f9b36d735624d83127a23338e16fd8caa5 |
| modules/ui/workbench/gdev-test-catalog.el | 34df87ba07459c1ae1876612342493cc8e94a150677c7d42ae7f6467a16c44c0 |
| modules/ui/workbench/gdev-test-coverage.el | 7fc9a64b7b6f7d1c708994249d01dec1980b50c0855e0f20da9d6f734e0b26a5 |
| modules/ui/workbench/gdev-workbench-operations.el | ee10982e0fde55cdf6ad06a1a9bf7f9a76b5860a9c754dc4a3be6f8f25815d2f |
| templates/assurance/catalog.eld | 755eb786cf469f677074359db2cc59a91f5ac185f98301d1312921ac05c979a2 |
| test/behavior/project.feature | aff20e2119f54e4d2ae0cd2f045168c40c5849b528b311e93277b8361e80255c |
| test/behavior/voice.feature | d7a30f5878f0c25bd9c51ba0cb2b1f07aa60f5160843ce55d171b886fef88e22 |
| test/gdev-assurance-git-test.py | 28d57673391000f003eeb1bb13d5227e1b105a231ffe40bb255900a3ab5ea341 |
| test/gdev-codex-test.el | d344fbf790d9820421ef2cc4ad3adf349a0f6149396e2ea7d8f1118d1057cdf0 |
| test/gdev-command-sidebar-test.el | 1bc756cdb45aa9061c6498b8b8ae27e7f21e40829c65a531365f83946b58b4a6 |
| test/gdev-core-paths-test.el | c3ddd47295f098f7c0ca57e72ecce4ab940f795b4c6f4133f6bff4e89de59f3d |
| test/gdev-coverage.el | 03d99186c22db35a61476cd8ae17ce2ed80ecdc5491c1105315823c482602f8e |
| test/gdev-distribution-runner-test.py | 9b07816634d0694a44be4a4dfc12534defeeb7aba1d390f659cf2e028867a1da |
| test/gdev-distribution-test.py | 9eca9fe32daff321741e2a03870d21e79be67e0ffe48e2f7255cc332fdf9dd2c |
| test/gdev-file-scope-test.el | 5b805ac61838c2cad71183dbf26f6f16349ac76731e8bcfe78e79b36ced6bd76 |
| test/gdev-gui-startup-check.el | a36c10dceba09476e5a9df62e6b065e6e5911fb388b73ac7a7db1b46c2e06e7b |
| test/gdev-gui-startup-runner-test.py | 32cfa12725130ebe49329735bfadc1bbd4703a2690acddd6639ef7a143d8ca02 |
| test/gdev-gui-startup-test.py | f60887377d8e5e59d8810f03de56fc9e416501d98a3299ea173a789c6229b909 |
| test/gdev-install-test.el | a15f108a4c2a44c66cc7d4f0351a78132bdb1f309e5954654c9f556dae79d8aa |
| test/gdev-lsp-refactor-test.el | c16a7ec2aad15433960d907e8245e0344e7e7497428a9471def74afc045ae6fe |
| test/gdev-mcp-test.el | fd583f554183a7150ac4cbd8dac4220aff6a5ff3c8ae4db318d5c83d48b34039 |
| test/gdev-module-processes-test.el | c4cba5edd7d879667b8851038ff6302b082ee43d3b39996c9ac426146b5e8421 |
| test/gdev-operational-recovery-test.el | 56466b9d0f4ec067e46e9565d7d09986e563e76cdf8ed94ac6aa98b76d55a5d5 |
| test/gdev-project-bdd-test.el | f0f1dce3bbe3537c2dd782d2ee89f6fb007b363660d06026acdb2408f5780ba6 |
| test/gdev-project-catalog-test.el | c00da6dc9f14ca13085e406da26dd427055abe9a14115e22acf85d220f5eb628 |
| test/gdev-project-native-tools-test.el | d9188423c743f0626a235b32df94519f767bbff96ac2996fadf434246435c349 |
| test/gdev-project-test.el | 84ddf90b415cc5c0c79ed36aaa6d5e583f1bc574cbd0ef7b8f143a1d166d4832 |
| test/gdev-reliability-test.py | 1858742d359ea02f21fbb47eae804de0d7b642d6231c0b721bbfa308395fe2b4 |
| test/gdev-reliability-worker.el | 9abc5583b4e4a3496ed2b5da42ac7654c1dc005e7b5f0b40062b31dc2b439907 |
| test/gdev-self-assurance-test.el | 683a8b099a392fe2a65f973c1fb70973cea5b74b3699b3c61eb9a7e6588707a1 |
| test/gdev-test-discovery-recovery-test.el | af1a7ba7f788a248bef2461ddbc25e06f54dbdc108ff07cc29d02f2a804649b5 |
| test/gdev-test.el | 9a592079b0777a45c70160b40c4a789eb952e794c356c26a6a5680970b62e635 |
| test/gdev-tools-test.el | 9ac9fa0340331457d8341cec551a30d959a3cdc42b2b76c01d4aa8cd07278e45 |
| test/gdev-ui-contract-test.el | 288df0295dfcd3cddbda1f15489740dda1435114a48a03b047c87e60c123aa88 |
| test/gdev-voice-audio-test.el | 38eb7b37c93d2280ec93dd601ef2e7ad49ca82f2e9c928547e6cc0d184c772cc |
| test/gdev-workbench-operations-test.el | 6ddf2b190f7a9e18ec2d2d1b294b659ff1635694596adc24d46d5da7bc817132 |
| test/gdev-writing-test.el | 0ebc41ee648d5146302da79d21872861ec253ada018e2ded2bae3631251663c4 |
| test/requirements-project-build.txt | 4c06121ce11e45bd57ded71af974982c8d8c2d211689b37b6a4d0bd23646c7be |
| vendor/elpa/consult-3.10/consult-imenu.el | b517dca651e85dbe493b952f372785cc84d4b12d0dd8045f861790c1526fa653 |
| vendor/elpa/earwig-0.2.0/GDEV.md | 9a9581a95878d670c1db27dd72c262af09e9b94d5388fba6f1c938e873501f44 |
| vendor/elpa/org-9.8.10/org-persist.el | 79b861f6ab3c1dca5027c702cee29dfe749bd28128ff68692a838edbb0636b2d |
| vendor/elpa/rmsbolt-20250325.50/rmsbolt.el | 65b83a6ef41a5ba7893e394ed132fc0101bed3ffb19089ea49e6dea4d2a694e9 |
| vendor/licenze/Whisper-MIT.txt | b5d65a59060e68c4ff940e1eddfa6f94b2d68fdf58ed7f4dd57721c997e35e9d |
| vendor/pacchetti.el | 299de4d9de320d8b63c56838440f46c30f28969425b015a362f04ab81c22eb5a |
