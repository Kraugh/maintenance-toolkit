> STORICO: procedura delle prove del 16 ottobre, con percorsi/deroghe propri di quella sessione. Non riutilizzare i percorsi ProgramData o Kraugh-MT-Work come nuova autorizzazione: temporanei attuali solo C:\Temp salvo eccezione esplicita. Risultati in ISSUE-29-PROBE-RESULT-20261016.md; #29 resta aperta.

# Issue #29 — Dell SYSTEM read-only probe

> R03 live checkpoint: user-executed SYSTEM collection completed on 16 October 2026 at 22:21:19 Europe/Rome, task exit 0. Both process/native scan codes 500; non-BIOS XML contains zero updates, BIOS reports no update information without XML. Task and unique vendor work removal recorded. See [results and limits](ISSUE-29-PROBE-RESULT-20261016.md#prova-r03-completata--22172221-europerome). Earlier preparation/pending statements below preserve their checkpoint; no default restore-point or actual update-application validation is implied.

## Italiano

Preparazione del 16 ottobre 2026, successiva alla 4.1.2. [Issue #29](https://github.com/Kraugh/maintenance-toolkit/issues/29) ancora aperta. Nessuna modifica al runtime, versioni, manifest o pacchetti pubblicati. La prova reale sul Dell non è stata eseguita dall'agente; la macchina di sviluppo è una VM Microsoft.

**Revisione corrente R03:** stdout della prova R02 conferma il rifiuto di `-report` in una cartella riservata sotto ProgramData. Ora i soli output nativi DCU usano la base canonica `C:\Kraugh-MT-Work`, con sottocartella protetta univoca `Issue29-<guid>`. Il launcher copia i risultati in `vendor-work` nella cartella diagnostica ProgramData, verifica gli hash e rimuove soltanto la propria sottocartella. Timeout/stato incerto o errore di copia/pulizia conservano il percorso nel ledger. **26 controlli locali** passati; ripetizione reale R03 pendente. [Prove R01/R02](ISSUE-29-PROBE-RESULT-20261016.md).

Checkpoint storico R02: percorso `.xml`, supporto file/directory XML, cattura stdout/stderr, filtro non-BIOS senza `utility` e 23 controlli locali. Questo non risolveva il rifiuto della cartella ProgramData.

### Obiettivo e confini

Raccogliere sotto SID SYSTEM `S-1-5-18`:

- versione/build Windows, modello Dell e versione/hash/firma DCU;
- presenza, tipo e valore di `SystemRestorePointCreationFrequency`, policy di ripristino, punti effettivamente presenti e candidati completati riutilizzabili nelle ultime 24 ore;
- stato dei servizi pertinenti, indicatori di riavvio pendente e conteggi delle sessioni di logon tipo 2/10; questi conteggi non dimostrano sessioni ancora attive né causalità RDP/UserActivity;
- due scansioni DCU distinte, BIOS e non-BIOS: codice processo, ultimo codice nativo del log della singola invocazione, conteggio XML, hash e durata;
- confronto prima/dopo di frequenza, punti, avvio del sistema e hash DCU. Una differenza segnala stato cambiato, non ne attribuisce automaticamente la causa alla sonda.

Nessun avvio di MT, manutenzione, creazione di punti, modifica del registro, bootstrap DCU, applicazione di aggiornamenti, configurazione DCU o riavvio richiesto. Gli unici comandi vendor sono `/scan` con filtri e log/report dedicati. Le opzioni della scansione valgono per l'invocazione secondo la [guida CLI Dell 5.x](https://www.dell.com/support/manuals/es-mx/command-update/dcu_rg/comandos-de-la-cli-de-dell-command-update?guid=guid-92619086-5f7c-4a05-bce2-0d560c15e8ed&lang=es-mx).

La definizione di sola lettura riguarda installazione e configurazione: task diagnostico, file di risultato e cache/cataloghi nativi DCU possono essere scritti. La sonda non disabilita servizi, GPO o automatismi del produttore. Se il log segnala autoaggiornamento DCU, oppure cambia il suo hash, interrompe la sequenza e conserva l'evidenza; non può annullare un'attività autonoma del servizio Dell già iniziata. Eseguire fuori da manutenzioni/aggiornamenti attivi.

### Esecuzione sul Dell

Trasferire ed estrarre lo ZIP diagnostico in una cartella locale del Dell. Non richiede un'installazione MT né dipendenze nuove. Richiede Windows PowerShell 5.1 x64, privilegi amministrativi, Task Scheduler e DCU già installato con firma Dell valida.

Aprire **Windows PowerShell come amministratore nella cartella estratta** ed eseguire:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Start-MTDellReadOnlyProbe.ps1
```

Il Bypass è limitato al processo. Il launcher rifiuta hardware non Dell prima di creare risorse; crea una cartella univoca `C:\ProgramData\MaintenanceToolkit-Issue29-<data-ora-Roma>-<id>` protetta per Administrators/SYSTEM, copia la sonda verificandone l'hash, registra un task omonimo nella radice `\`, senza trigger, e lo avvia una sola volta come SYSTEM. Non tocca task esistenti. Mostra il tempo trascorso senza percentuali inventate. Non chiudere la finestra durante la prova.

Ogni scansione ha un limite di 10 minuti; il task ha un limite di 25 minuti e il launcher attende al massimo 26 minuti. In timeout tenta di terminare soltanto il proprio CLI/task; non arresta servizi Dell né altri processi. La terminazione di eventuale lavoro delegato al servizio non è garantita: il timeout è un esito incompleto, non un successo.

Il launcher tenta sempre di rimuovere il proprio task nel blocco finale e registra l'esito. Arresto forzato della console o del sistema può impedire il blocco finale: in quel caso nome esatto e risorse sono nel ledger. Conserva per la revisione la sola cartella diagnostica, contenente:

```text
resource-ledger.json
summary.json
Invoke-MTDellReadOnlyProbe.ps1
bios/stdout.txt
bios/stderr.txt
non-bios/stdout.txt
non-bios/stderr.txt
vendor-work/bios/dcu.log
vendor-work/bios/report.xml             (oppure report.xml/DCUApplicableUpdates.xml)
vendor-work/non-bios/dcu.log
vendor-work/non-bios/report.xml         (oppure report.xml/DCUApplicableUpdates.xml)
```

Condividere prima `summary.json` e `resource-ledger.json`. I log/XML Dell possono contenere identificativi del dispositivo: non caricarli pubblicamente senza revisione. Se lo script termina prima di creare `summary.json`, riportare l'errore e il ledger, se presente. Dopo aver consolidato il risultato nei documenti, rimuovere cartella diagnostica ed estrazione dello ZIP: il ledger conserva i percorsi esatti. Nessuna pulizia di percorsi operativi.

### Lettura dell'esito

`Completed` indica raccolta riuscita, non aggiornamenti installati. `Warning` indica evidenza incompleta, riavvio già pendente, lettura ripristino fallita o cambiamento di stato. `Stopped` indica precondizione/fallimento/timeout. Il codice task è rispettivamente 0, 20 o 1; errori PowerShell prima del risultato possono produrre 1 senza summary. Assenza DCU o firma non valida bloccano la sonda, senza installare strumenti.

Codice 0 con report vuoto/mancante non dimostra assenza aggiornamenti: resta incompleto. Codice 500 senza aggiornamenti nel report indica nessun aggiornamento applicabile. Codice 5 conserva la segnalazione di riavvio pendente, senza eseguirlo. Un errore processo non è mascherato da un codice nativo positivo nel log. XML non riconosciuto o non valido resta incompleto; DTD ed entità esterne sono vietate.

Questa sonda **non chiude #29**: non esercita realmente creazione/riutilizzo nel flusso OEM e non verifica installazione, rinvio UserActivity o applicabilità dopo riavvio. La comparazione con/senza utenti richiede prove separate concordate; non dedurre causalità dalla presenza RDP.

### Verifiche locali e limiti

`tools/Test-MTDellReadOnlyProbe.ps1` eseguito con Windows PowerShell 5.1: **19 controlli** su fixture pure e AST superati, inclusi precedenza dei codici, timeout, report mancanti/contraddittori, XML con namespace, rifiuto DTD, punti completati/recenti/non futuri e assenza di comandi di installazione/configurazione nel probe. Una prima esecuzione si è fermata per una regex non supportata nel test stesso; corretto il test usando confronto letterale, ripetizione completa riuscita. Nessun vendor process o task creato dalle verifiche. Non costituisce una prova reale dell'API Task Scheduler o di DCU; questi percorsi restano da validare sul Dell. Task e diagnostica non sono stati avviati su questa VM. Nessun commit/push o aggiornamento della issue eseguito da questa fase.

## English

Prepared 16 October 2026 for open issue #29. This standalone developer probe reads restore-point configuration/inventory and runs two DCU scans under SYSTEM, separately for BIOS and non-BIOS. It never starts MT maintenance, requests installation, creates restore points, changes registry/DCU configuration or requests reboot. Existing DCU must have a valid Dell signature; missing tools are not installed.

Current R03 addresses R02 console evidence explicitly rejecting the report's reserved ProgramData location. Native outputs now use a protected unique directory under the runtime's existing `C:\Kraugh-MT-Work` base. After normal task completion the launcher copies them to the diagnostic directory's `vendor-work`, verifies hashes and removes only its own work directory. Uncertain/timeout/copy/cleanup states retain the exact path in the ledger. Twenty-six local fixture/AST checks passed; live R03 execution remains pending. R02 previously added XML paths, both console streams and documented filters but did not resolve the reserved location. The nineteen-check paragraph below records the original preparation checkpoint.

Extract the diagnostic ZIP on the Dell and run the PowerShell command above from an elevated Windows PowerShell console in that folder. The launcher creates a unique Administrators/SYSTEM-only ProgramData directory and an on-demand SYSTEM task without triggers. It reports elapsed time and attempts task removal in its final block; exact resource names and cleanup outcome remain in `resource-ledger.json`. Preserve the evidence directory until results are summarized, then retire that exact directory and extracted bundle. Do not close the console while running.

Read-only means no requested installation/configuration change; diagnostic outputs, the temporary task and native Dell catalog/cache writes are expected. Independent vendor services remain unchanged. Observed DCU self-update or executable hash changes stop further scanning; this cannot undo independent vendor work already begun. Each scan is limited to ten minutes; stopping a CLI/task does not prove delegated service activity stopped. Review incomplete results rather than claiming success.

Share `summary.json` and the ledger first; raw Dell XML/logs may contain device identifiers. `Completed` means collection completed, not installation success. `Warning` retains incomplete evidence/pending reboot/state changes; `Stopped` records a failed precondition or run. Missing/empty XML with code 0 is inconclusive. Restore descriptions, host/domain/user names and private operating configuration are not collected in the summary. Logon counts do not prove active sessions or an RDP cause.

Nineteen pure-fixture/AST checks passed on Windows PowerShell 5.1; no live SYSTEM/DCU or Task Scheduler execution occurred on the development VM. The initial test-only regex error was corrected before the full passing repeat. This probe cannot establish real restore-point creation/reuse, actual updates, UserActivity handling or post-reboot applicability, and cannot alone close #29. Runtime, versions, stable manifests and published packages remain unchanged.
