# Issue #29 — first remote probe result, 16 October 2026

> Latest checkpoint: R03 user-executed read-only SYSTEM collection completed at 22:21:19 Europe/Rome. See the final section. Earlier R01/R02 failures remain historical. This is not a live MT 4.1.2 maintenance/installation test and does not close #29.

## Italiano

Prova eseguita dall'utente sul Dell; analisi dell'agente limitata all'archivio restituito, letto senza estrazione né esecuzione degli script contenuti. Fonte: `MaintenanceToolkit-Issue29-20261016-214440-dafd2b67.zip`. Nessun hostname, dominio o utente aziendale riportato qui.

### Risultati verificati nell'evidenza

- Identità registrata `S-1-5-18` (SYSTEM). Task registrato e rimosso, `taskRemoved=true`, codice diagnostica 1 e stato `Stopped`.
- Modello Latitude 3520, BIOS 1.49.0, Windows build 26300.9711; DCU 5.7.2.42. Controllo firma superato prima dell'invocazione. Hash eseguibile DCU `9EAB014F200B81932712ACDBB47AF108359315C0755AC8A3B6722016B9C5290C`.
- Prima scansione, solo BIOS: processo 107 dopo 2,3 secondi. Nessun log nativo, XML o codice nativo disponibile nell'archivio; seconda scansione non eseguita. La versione originale non raccoglieva stdout/stderr.
- Ripristino leggibile sotto SYSTEM: punto sequenza 16, evento completato 100, creato alle 15:58:38 del 16 ottobre, candidato riutilizzabile nella finestra di 24 ore al momento della lettura. Non è stato realmente riutilizzato dal flusso OEM né creato dalla sonda.
- `SystemRestorePointCreationFrequency` presente, DWORD 0, identico prima/dopo. `DisableSR` presente a 0, `DisableConfig` assente. Punto e orario di avvio del sistema invariati; nessun indicatore CBS/WU di riavvio pendente nelle letture. Non è una prova della configurazione predefinita con frequenza assente.
- `maintenanceExecuted=false`, `installationRequested=false`, `rebootRequested=false`. Descrivono le operazioni richieste dalla sonda, non un audit completo di attività autonome di altri servizi.

### Diagnosi e correzione del solo strumento diagnostico

La [tabella Dell 5.x](https://www.dell.com/support/manuals/en-ca/command-update/dcu_rg/command-line-interface-error-codes?guid=guid-fbb96b06-4603-423a-baec-cbf5963d8948) definisce 107 come valore non valido di una o più opzioni. Non identifica da sola quale opzione. Il comando originale passava `-report` a una directory priva di estensione; la [guida CLI Dell](https://www.dell.com/support/manuals/en-us/command-update/dcu_rg/dell-command-%7C-update-cli-commands?guid=guid-92619086-5f7c-4a05-bce2-0d560c15e8ed&lang=en-us) specifica un percorso XML. È un problema di compatibilità candidato nella sonda, non una causa già provata dal log. La firma valida e l'avvio del processo non dimostrano una scansione riuscita.

R02 passa `report.xml` e supporta sia il file diretto sia la directory con XML interna creata da alcune versioni DCU. Cattura stdout/stderr concorrenti e conserva i due file privati. Il filtro non-BIOS usa solo firmware, driver, application e others: `utility`, non documentato nella guida, è stato rimosso dalla sonda; questo filtro non era ancora stato eseguito nella prova fallita, quindi non spiega il 107 BIOS. Nessuna modifica al runtime MT o alla configurazione del Dell. Nessun cambio di directory operativa: risultati sempre nella cartella protetta univoca ProgramData già prevista. Nessun tentativo automatico con parametri alternativi.

23 fixture/controlli AST superati in Windows PowerShell 5.1, inclusi estensione XML, quoting dei percorsi e rifiuto del filtro non documentato. Questi test non eseguono DCU o Task Scheduler. La ripetizione R02 sul Dell è pendente. Nessuna prova di creazione ripristino con default, applicazione aggiornamenti o causalità UserActivity; #29 resta aperta. Nessun commit, push o pubblicazione in questa fase.

### Integrità delle fonti e conservazione

| Fonte | SHA-256 |
| --- | --- |
| ZIP restituito | `29F8AB4E665F8964137AEDE93F7B1BB059B4D5B5264B7805CA20CBB1ED849582` |
| summary.json | `7FC45BF22AB95480C508C92B799DE4BEDD48E3531522BB118F9FA5DA985231DF` |
| resource-ledger.json | `F34B509C663AA4828DB5F1B059D992B55DD8D9F9824BD649DC03D670289E0C0F` |
| Sonda inclusa / hash nel ledger | `5A187B18BAAA9B41ADA11667ED0B915209E72F0C51C38DCC1A0EA53F837419EE` |

Cartella remota della prova: `C:\ProgramData\MaintenanceToolkit-Issue29-20261016-214440-dafd2b67`. Il ledger attesta task rimosso; il contenuto non è stato eliminato dall'agente. Archivio restituito conservato nella cartella locale `Desktop\test` dell'utente, senza copie estratte create dall'agente. Conservare fino al checkpoint del presente resoconto; dopo il salvataggio autorizzato su GitHub, archivio e cartella diagnostica R01 possono essere ritirati senza conservare duplicati. Il nuovo ZIP R02 resta necessario alla ripetizione. I dati grezzi non vanno pubblicati senza revisione.

## English

The user ran the probe on a Dell; the agent inspected the returned ZIP without extracting or executing its script. Evidence confirms SYSTEM, task removal, a failed BIOS scan with process code 107 and no native log/XML. The non-BIOS scan never ran. DCU is 5.7.2.42; the machine is a Latitude 3520, BIOS 1.49.0, Windows build 26300.9711. Restore-point reading succeeded: an actual completed recent point was present, but it was neither created nor reused by the OEM flow. Frequency was already DWORD 0 and remained unchanged, so this does not validate the default/absent-value scenario. No maintenance, installation or reboot was requested.

Dell defines 107 as an invalid option value. The exact rejected option is not established because R01 did not capture console output. R02 supplies a documented XML report path, supports both output layouts, captures both console streams and removes undocumented `utility` from the not-yet-executed non-BIOS filter. Twenty-three pure-fixture/AST checks passed; live R02 execution is pending. No MT runtime/public package changes, issue closure, commit or push. Source hashes above preserve attribution; retire raw R01 duplicates after this anonymized report is checkpointed to GitHub through a separately authorized action.

## Successiva prova R02 — 21:57 Europe/Rome

Le sezioni precedenti conservano il checkpoint R01. L'utente ha restituito `MaintenanceToolkit-Issue29-20261016-215729-959e0ecc.zip`: lettura diretta senza estrazione/esecuzione. SYSTEM confermato, task rimosso, stato Stopped; BIOS processo 107 dopo 5,5 secondi, non-BIOS non eseguito. stdout contiene:

```text
The path provided for option '-report' is a reserved folder that may not be used.
The program exited with return code: 107
```

Questo identifica il rifiuto del percorso report sotto la cartella diagnostica ProgramData: l'estensione XML non era sufficiente. Nessun log DCU/XML generato; stderr vuoto. Frequenza DWORD 0, punto sequenza 16 e orario di avvio invariati, nessuna manutenzione/installazione/riavvio richiesti. Il caso default/assente resta non coperto.

Correzione R03 del solo strumento: utilizzare per gli output nativi la base `C:\Kraugh-MT-Work` già usata da `New-MTDcuWorkDirectory` nel runtime esistente, con propria sottocartella protetta univoca. Percorso registrato nel ledger; dopo termine normale del task, copia in `vendor-work` sotto la cartella diagnostica, confronto SHA-256 e rimozione della sola sottocartella creata. Base rimossa soltanto se creata dalla prova e rimasta vuota. Timeout, mancato summary o autoaggiornamento vendor osservato impediscono la pulizia automatica del lavoro nativo. Errori di copia/pulizia restano nel ledger, senza cancellare altre cartelle. Non viene cambiata la procedura produttiva MT. 26 fixture/controlli AST locali passati; scansione reale R03 ancora pendente. Nessun nuovo task/DCU eseguito dalla VM di sviluppo.

| Fonte R02 | SHA-256 |
| --- | --- |
| ZIP | `BB32940F624C4EDA10C3DF7B9FC8902192356512790A6B23F000D1A344A20090` |
| summary.json | `629755ADE49B188C9D8A306D7E8D47BD6B549F7B8DCAABD7FD6D3D72EDA994F0` |
| resource-ledger.json | `DB762D1BD3030207C9ED6A524B398454293AAA5E5A504EAFA58CD117A1DC126A` |
| stdout.txt | `970B46053341261EB70B6987CDC38188E14A6C51C20D870149D1A8AFE834B255` |

Cartella remota R02 `C:\ProgramData\MaintenanceToolkit-Issue29-20261016-215729-959e0ecc`; archivio conservato nella cartella locale Desktop\test senza nuove estrazioni. Stessa regola di ritiro R01: eliminabili dopo checkpoint autorizzato del presente resoconto su GitHub. ZIP diagnostici R01/R02 superati, conservati per ora per identificare le prove fallite; nessuna cancellazione aggirando i blocchi precedenti.

### English — R02 follow-up / R03 preparation

The user-executed R02 attempt confirms SYSTEM and task cleanup but stops at BIOS code 107. Captured stdout explicitly rejects the report path as a reserved folder; XML extension alone did not resolve the ProgramData restriction. No non-BIOS scan, maintenance, installation or reboot was requested. Restore-point frequency remains 0 and the same completed point remains present.

R03 moves native outputs to a protected unique subdirectory under the existing runtime DCU work base, copies evidence back with hash verification and removes only its own work directory after normal task exit. Uncertain or failed cleanup is recorded and retained. Twenty-six local fixture/AST checks passed; live R03 validation is pending. This supersedes the earlier pending-R02 statement without relabelling failed attempts. Source hashes and retirement boundaries are recorded above. Public runtime/packages and issue state remain unchanged.

## Prova R03 completata — 22:17–22:21 Europe/Rome

Esecuzione dell'utente; l'agente ha letto senza estrazione/esecuzione l'archivio restituito `MaintenanceToolkit-Issue29-20261016-221704-3d87cb06.zip`. Summary, ledger, log nativi e XML verificati direttamente nell'archivio. Il file della sonda corrisponde all'hash nel ledger.

| Verifica | Evidenza osservata |
| --- | --- |
| Contesto | SYSTEM `S-1-5-18`, Latitude 3520, Windows build 26300.9711, DCU 5.7.2.42, BIOS 1.49.0 |
| Esito raccolta | Completed, codice task 0, termine 22:21:19 |
| BIOS | 239,4 s, codici processo/nativo/effettivo 500; stdout «No update information found. Please check the update filter settings.»; nessun XML prodotto |
| Non-BIOS | 7,4 s, codici processo/nativo/effettivo 500; log con zero aggiornamenti applicabili, XML valido senza elementi update |
| Ripristino | Punto completato sequenza 16, candidato riutilizzabile 24h; lettura riuscita prima/dopo, nessuna creazione o reale riutilizzo OEM |
| Configurazione | Frequenza DWORD 0 presente prima/dopo; policy DisableSR 0, DisableConfig assente; invariati i punti osservati |
| Stabilità osservata | stateChanged=false; stesso hash DCU e orario di avvio; indicatori CBS/WU di riavvio pendente assenti nelle letture |
| Operazioni richieste | Nessuna manutenzione, applicazione aggiornamenti o riavvio |
| Pulizia | taskRemoved=true, vendorEvidenceCopied=true, vendorWorkRemoved=true; hash dei log/XML copiati coerenti con il summary |

La classificazione diagnostica `no_applicable_updates` segue il codice 500. Per BIOS, il messaggio nativo e l'assenza XML non dimostrano completezza/aggiornamento del firmware o disponibilità generale sul sito Dell: l'evidenza resta limitata a quella scansione e ai suoi filtri. Per non-BIOS, log e XML concordano sull'assenza di aggiornamenti applicabili in quella esecuzione. Nessuna installazione è stata provata.

La #29 resta aperta: frequenza già a 0, quindi nessuna prova reale del caso predefinito/assente; nessuna creazione o riutilizzo nel flusso OEM corrente, applicazione/rinvio UserActivity o verifica dopo riavvio. Le sessioni di logon osservate non dimostrano una causa RDP. L'utente aveva indicato una vecchia installazione MT sul Dell: la sonda autonoma non valida il runtime MT 4.1.2. Nessun cambiamento a pacchetti pubblicati, registro, runtime o stato della issue effettuato dall'agente.

| Fonte R03 | SHA-256 |
| --- | --- |
| ZIP restituito | `B39E3EE63F019401618C37270E8815F22712B22E57446FADA6527C02018BD925` |
| summary.json | `1A45B74463D284568B7D50CC578B11AA414888573B46BDCF15F4013A70614A31` |
| resource-ledger.json | `CA1782A2842B3B12E732A8ADA3C36D568E76906C7AD7BAF9AE2C95B66F49567D` |
| Sonda / hash nel ledger | `AEB3502D6BBFAC77877190B5023B0D538538CB11A072154BC109A0D3F92A3BFB` |
| Log BIOS | `0FEDE67B939BB0096EBCB508B5B3A75F1AAD55CC7E8E65D6C1C95008D940838E` |
| Log non-BIOS | `1872397E4EBD3B9C61C4A9A098BAD0139467D9984027E25B237BFA7F13FC6FEA` |
| XML non-BIOS | `21AA880D267B5445184550722CA04DD56F6F0B8872B3C99B671BF4FC4D605BD0` |

Cartella remota conservata per revisione: `C:\ProgramData\MaintenanceToolkit-Issue29-20261016-221704-3d87cb06`. Task omonimo rimosso secondo ledger. Lavoro nativo `C:\Kraugh-MT-Work\Issue29-93773aae03a440859dd0e3776575ba71` rimosso secondo ledger dopo copia; il ledger indica base creata, ma non registra separatamente la sua eventuale rimozione. Non dichiarare verificata l'assenza della base sul Dell remoto. ZIP restituito conservato nella cartella locale `Desktop\web`; nessuna estrazione dell'agente. Dopo checkpoint autorizzato di questi documenti su GitHub, archivio grezzo e cartella remota sono ritirabili. Sorgenti diagnostici R03 restano utili per eventuali prove di sola lettura su altri ambienti. Nessun nuovo ZIP, task, file fuori repository o pulizia creati da questa analisi; nessun commit/push.

### English — completed R03 collection

User-executed R03 SYSTEM collection completed at 22:21:19, exit 0. The agent directly inspected the returned archive. Process/native/effective codes agree at 500 for both scans. Non-BIOS has a valid empty XML and a native zero-applicable-update count. BIOS has no XML and reports no update information/check filter settings: this does not independently prove current firmware or complete catalog coverage. Task and unique vendor work removal are recorded, with copied evidence hashes matching the summary. Restore inventory, frequency DWORD 0, DCU hash and boot time are unchanged. No maintenance, update application or reboot was requested.

This is a standalone diagnostic, not a runtime MT 4.1.2 installation/maintenance test. Default restore-point behavior, actual OEM reuse/creation, update application/deferral and post-reboot verification remain unproven; #29 stays open. Exact evidence hashes and resource retirement boundaries are above. Documents remain local until a separately authorized commit/push.
