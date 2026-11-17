# Revisione issue — 17 novembre 2026

## Esito / Outcome

Riesaminate tutte le **15 issue aperte preesistenti**, leggendo i criteri GitHub correnti e confrontandoli con sorgenti e resoconti disponibili. **Nessuna chiusura giustificata**: non sono stati rimossi criteri per forzare il completamento. Cinque nuove issue e milestone 4.1.4 tracciano il lavoro approvato; la #5 è riutilizzata ed estesa, senza duplicarla. Totale risultante: **20 aperte**. Le #27/#28 già chiuse restano chiuse.

Fonti: GitHub live via gh; main/origin/main inizialmente coincidenti a `4c8da0b17d5225805a8186161ea64d3efad903e3`; [workflow](DEVELOPMENT_WORKFLOW.md), [precedente revisione](ISSUE-REVIEW-20261015.md), [accettazione #28](ISSUE-28-ACCEPTANCE-20261016.md), [4.1.3](MT-4.1.3-RELEASE-VERIFICATION.md), [Lenovo SYSTEM](MT-OEM-LENOVO-SYSTEM-PILOT-20261104.md), analisi dei log restituiti dall'utente il 12/17 novembre e del Program2.zip (lettura in memoria, nessuna esecuzione/estrazione). Nessuna nuova manutenzione o installazione per questa revisione.

## Criteri residui delle issue preesistenti

| Issue | Decisione e lavoro ancora necessario |
|---|---|
| [#5](https://github.com/Kraugh/maintenance-toolkit/issues/5) avanzamento DISM/SFC | Aperta, selezionata 4.1.4 ed estesa a tutte le operazioni oltre 5 secondi. Il runner ordinario usato da HPIA/DCU attende senza stato visibile; il runner heartbeat separato non copre automaticamente tutti i moduli. Mancano copertura nativa, attese interne, errori e validazione del nuovo comportamento. |
| [#9](https://github.com/Kraugh/maintenance-toolkit/issues/9) support ZIP | Aperta: nessun generatore runtime per il solo computer con menu/metadati/privacy validati. ZIP di release e sonde ad hoc non lo sostituiscono. |
| [#11](https://github.com/Kraugh/maintenance-toolkit/issues/11) VPN avanzata | Aperta: fondazione esistente, ma matrice provider/tunnel, DNS, MTU e confronto prima/dopo non completata. |
| [#12](https://github.com/Kraugh/maintenance-toolkit/issues/12) regole rete | Aperta: RulesEngine presente, copertura completa delle espansioni/rimedi elencati non dimostrata. |
| [#17](https://github.com/Kraugh/maintenance-toolkit/issues/17) affidabilità inventario | Aperta: esistono schema, collector e risultati parziali; manca accettazione completa di semantica per sezione/overall e matrice guasti. |
| [#18](https://github.com/Kraugh/maintenance-toolkit/issues/18) benchmark | Aperta: non disponibile una campagna ripetuta MT4/MT5 sullo stesso hardware con tempi per sezione, memoria/size e costo remoto separato. |
| [#19](https://github.com/Kraugh/maintenance-toolkit/issues/19) matrice inventario | Aperta: manca la matrice completa piattaforme/hardware/join, privilegi e pubblicazione remota. L'MSI/autotest Windows 10 riferito dall'utente non copre questi criteri. |
| [#20](https://github.com/Kraugh/maintenance-toolkit/issues/20) lingue | Aperta: selezione/fallback pubblicati; cinque traduzioni storiche ancora parziali e validazione rappresentativa delle lingue non latine incompleta. |
| [#21](https://github.com/Kraugh/maintenance-toolkit/issues/21) documenti 5.0 | Aperta: i gate sito/release 4.1.3 non completano la documentazione di tutta la 5.0 né gli esempi/matrice affidabilità. |
| [#23](https://github.com/Kraugh/maintenance-toolkit/issues/23) Port & Service Analyzer | Aperta: funzione condivisa MT e accettazione TCP/UDP/processi/servizi non implementate. |
| [#24](https://github.com/Kraugh/maintenance-toolkit/issues/24) tre presentazioni | Aperta: il core modulare non equivale all'architettura completa headless/console/GUI con responsabilità separate. |
| [#25](https://github.com/Kraugh/maintenance-toolkit/issues/25) architettura OEM | Aperta: provider Dell/HP e Lenovo detection locale sono avanzamenti, non accettazione di servizi, recovery, reboot/postcheck e interfaccia comune completa. #31/#32/#35 sono lavori mirati collegati. |
| [#26](https://github.com/Kraugh/maintenance-toolkit/issues/26) guida MSI/GPO | Aperta: mancano evidenze di tutti gli screenshot GUI, riproduzione da sola procedura su pilota pulito e validazione iniziale/upgrade GPO completa. |
| [#29](https://github.com/Kraugh/maintenance-toolkit/issues/29) Dell SYSTEM/ripristino/rinvio | Aperta: helper riusa punti recenti e riconosce UserActivity nei test; sonda SYSTEM Dell del 16 ottobre non installa. Prova 12 novembre con utente interattivo: quattro aggiornamenti riusciti e postscan vuoto, non confronto con/senza sessioni sotto SYSTEM o verifica post-riavvio. Creazione punto SYSTEM Lenovo non sostituisce la matrice Dell. |
| [#30](https://github.com/Kraugh/maintenance-toolkit/issues/30) NVIDIA | Aperta: advisory-only e test di fondazione presenti; mancano campagna workstation, modelli desktop/mobile, multi-GPU e validazione CAD/ISV. I vincoli release del vecchio checkpoint sono storici: stabile attuale 4.1.3. |

## Ambito operativo 4.1.4

Milestone [4.1.4](https://github.com/Kraugh/maintenance-toolkit/milestone/2), senza scadenza: #5 e le nuove [#31](https://github.com/Kraugh/maintenance-toolkit/issues/31) firmware manuale, [#32](https://github.com/Kraugh/maintenance-toolkit/issues/32) diagnostica Dell, [#33](https://github.com/Kraugh/maintenance-toolkit/issues/33) TEMP, [#34](https://github.com/Kraugh/maintenance-toolkit/issues/34) percorsi HP, [#35](https://github.com/Kraugh/maintenance-toolkit/issues/35) completamento Lenovo. Nessuna delle nuove issue è risolta dall'apertura o da questo checkpoint. #25/#29 non sono trasferite integralmente nella patch per implicazione.

## Evidenze dei nuovi difetti e limiti

- Dell 12 novembre: prima DCU console code 2 con processo 0 e nessun log nativo/XML; GUI segnala servizio disabilitato. Successivamente codice 6 con altra istanza aperta. MT maschera il primo errore come report mancante: correzione #32, non prova di corruzione dei pacchetti.
- Sessione Dell riuscita: inizio 12:45:14, fine 13:14:39, durata riportata 29m24s. DCU apply 0, quattro aggiornamenti dichiarati installati, verifica 500/nessun applicabile nei filtri. Include firmware SSD: conferma che 4.1.3 non soddisfa il nuovo filtro #31. BIOS solo segnalato; nessun reboot richiesto dai risultati, non un audit indipendente dell'intera macchina.
- TEMP 17 novembre: nel catch di 13_temp_cleanup.ps1 viene letto $_.FullName dove $_ è ErrorRecord. Il file originario e il motivo della cancellazione fallita non sono conservati; non affermare che nessun file sia stato già cancellato.
- HP: Program2.zip contiene HPIA Analyze/List riuscito, BIOS diverso fra le due osservazioni; non prova autore dell'aggiornamento, origine della finestra di rinomina o causa di dominio. Quoting/percorso con spazi è l'ipotesi da riprodurre con stub. [Handoff](HP-REPORT-PATH-HANDOFF.md).

## Recuperabilità e risorse

L'utente autorizza commit/push di sorgenti, test, procedure e resoconti anonimizzati; non una release. Nessun archivio grezzo identificabile viene caricato. Gli asset 4.1.3 sono già recuperabili dalla release GitHub; MSI/ZIP locali confrontati con i digest GitHub, invariati. Il checkout dopo il checkpoint contiene sviluppo Lenovo detection-only non ancora pubblicato in un pacchetto: non presentarlo come stabile pronta.

File corpo issue temporanei creati in `C:\Temp\MaintenanceToolkit-414-IssuePlanning-20261117-01`: firmware.md, dell.md, temp.md, hp.md, lenovo.md, progress.md, architecture.md, dell-review.md, nvidia-review.md. Contenuti salvati nelle issue/commenti GitHub verificati. La rimozione della sola cartella è stata rifiutata dalla revisione automatica (`blocked by policy`): cartella mantenuta, nessun tentativo con strumenti alternativi. I sorgenti delle sonde storiche sono conservati per riproducibilità, con avviso di supersessione e senza autorizzazione a eseguirli. Non copiare raw ZIP o payload vendor nella storia Git.

Verifiche ripetute il 17 novembre prima del checkpoint: 90 controlli provider Lenovo; 139 regressioni MT41 con lettura identità MSI pubblico 4.1.3; gate ripristino con operazioni native simulate; 26 fixture/AST sonda Dell e 11 sonda Lenovo storica. Sintassi di tutti i PowerShell modificati/nuovi e JSON lingue modificati valida. Le fixture MT41 e ripristino sono state rimosse dai test. Nessuna scansione vendor, installazione, modifica task o ripristino nativo eseguita; queste verifiche non certificano i fix 4.1.4, ancora da implementare. Controllo diff e revisione dei nuovi file per identificatori/credenziali prima dell'aggiunta; i dati grezzi non entrano nel commit.

## English summary

All fifteen previously open issues were reviewed against their current acceptance criteria. None can be closed on the available evidence. Five focused issues were opened, and existing progress issue #5 was expanded; milestone 4.1.4 contains these six selected work items. Historical tests, user-reported pilots, static findings and outstanding hardware acceptance remain explicitly distinguished. No runtime fix, package rebuild, installation or release is performed by this documentation/issue-review phase.
