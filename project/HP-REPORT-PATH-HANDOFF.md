# Passaggio indagine — cartelle Program e report HP

Preparato il 17 novembre 2026 per una chat/Work operante sui PC HP di casa. Questo documento trasferisce contesto e istruzioni per la sola diagnosi; non autorizza manutenzione, installazioni, riavvii o modifiche ai task.

## Obiettivo e ambiente

Individuare perché HP Image Assistant (HPIA), invocato da Maintenance Toolkit 4.1.3, produce report in cartelle nella radice del disco anziché nella sessione MT. Codex originario opera soltanto sulla VM KraughDEV al lavoro; non ha accesso ai due HP di casa. Non assumere che percorsi o allegati della chat originaria siano disponibili nella nuova chat.

L'utente riferisce installazioni MSI fuori dominio, esecuzione pianificata e, al riavvio, una richiesta di rinominare una cartella indicata come C:\Programmi, con successive cartelle numerate. Il nome effettivo osservato nell'archivio è Program1/Program2. Distinguere nome visualizzato localizzato e percorso reale. Non attribuire la causa all'assenza del dominio.

## Evidenze già analizzate

Archivio fornito dall'utente: Program2.zip, conservato sulla VM in C:\Users\KraughDev\Downloads\Program2.zip. Letto direttamente senza estrazione o esecuzione. Contiene due cartelle, Program1 e Program2, ciascuna con HTML, JSON e XML HPIA per HP ProBook 450 15.6 inch G9 Notebook PC; non contiene task XML o log MT.

- HPIA 5.3.7; entrambe le analisi dichiarano Analyze Action List, codice 0, Success.
- 15 novembre, circa 12:02: BIOS osservato 01.18.01, raccomandazione 01.19.01 (sp174098).
- 15 novembre, circa 18:34: BIOS osservato 01.19.01, raccomandazioni vuote.
- La differenza BIOS non prova chi abbia installato l'aggiornamento, né che MT lo abbia fatto automaticamente.
- Questi sono report HPIA, non i normali inventari JSON MT. Non pubblicare hostname, seriali, utenti o altri identificatori presenti nei file grezzi.

## Analisi statica e ipotesi

Sorgenti da confrontare con la release effettivamente installata:

- app/modules/oem/HPImageAssistant.ps1, funzione Invoke-MTHpia: costruisce cartelle Reports/Downloads sotto MT_SESSION_DIR e passa /ReportFolder:<percorso>, /SoftPaqDownloadFolder:<percorso> ed eventualmente /SPList:<percorso>.
- app/core/ProcessRunner.ps1, funzione Invoke-LoggedProcess: usa Start-Process con -ArgumentList $ArgumentList. Gli elementi array contenenti spazi richiedono attenzione: non confondere la separazione degli elementi PowerShell con la conservazione delle virgolette nella riga di comando nativa.
- Nello stesso file esiste anche Invoke-LoggedProcessWithHeartbeat, che usa un diverso percorso di invocazione con Join-WindowsCommandLine. Non presumere che sia quello usato da HPIA.
- app/core/Scheduling.ps1: verificare Execute, Arguments, WorkingDirectory e identità dell'attività realmente registrata; non assumere che il task sia errato solo perché il problema emerge al riavvio.

Ipotesi prioritaria: un percorso C:\Program Files\... passato a HPIA viene troncato a C:\Program per quoting insufficiente. La richiesta di rinomina potrebbe essere di Windows; non è ancora documentato quale componente la mostri. Il log MT stampa gli argomenti uniti con spazi: da solo non prova quali virgolette riceva il processo nativo.

## Prima fase: raccolta in sola lettura

1. Leggere le istruzioni locali del progetto, se esiste una copia sorgente. Non assumere il percorso del repository della VM sulla macchina domestica.
2. Rilevare percorso reale di installazione, versione MT e HPIA, percorsi reali delle cartelle Program/Program1/Program2 e loro contenuti. Non modificarli, rinominarli o cancellarli.
3. Leggere azione, argomenti, directory di lavoro, principal e trigger del solo task MT. Leggere configurazione paths/report e log delle sessioni HP pertinenti, incluse righe comando HPIA ed esiti. Non esportare indiscriminatamente tutti i task o dati aziendali/personali.
4. Se disponibile, acquisire il testo esatto della finestra di rinomina e quale processo la mostra, senza provocarla con un riavvio.
5. Restituire un riepilogo breve con fatti, ipotesi e lacune. Ogni comando di cui si richiede l'output deve terminare con Set-Clipboard e Get-Clipboard; non far scorrere report enormi. Preferire un unico blocco semplice, compatibile con Windows PowerShell 5.1.

## Verifiche successive e limiti

- Prima di una correzione, riprodurre la sola costruzione/trasmissione degli argomenti con uno stub innocuo che registri argv: percorsi con spazi, accenti e slash finale. Non usare HPIA Analyze/Install come test del quoting: anche una scansione vendor può scaricare componenti e scrivere cache fuori dai percorsi consentiti.
- Non avviare opzione 8, RunAll, aggiornamenti, pulizia dischi, BIOS/firmware, servizi o task; nessun riavvio. Nessuna dipendenza aggiuntiva, modifica delle protezioni o esclusione antivirus.
- Temporanei esclusivamente in C:\Temp, in cartella univoca MaintenanceToolkit-HP-<data-ora Roma>-<suffisso>. Registrare i percorsi creati; a fine lavoro rimuovere soltanto quelli propri non più necessari dopo aver salvato il resoconto. Nessuna scrittura in ProgramData o altri percorsi senza autorizzazione specifica.
- Non correggere a mano le installazioni pubblicate, non ricreare task e non cambiare percorsi canonici prima di aver concordato la soluzione. Nessun commit, push o release autorizzato da questo passaggio.
- Se la chat non dispone di accesso al PC, dichiararlo e fornire il minimo comando in sola lettura: non inventare esiti né richiedere copie degli stessi dati già disponibili.

## Risultato da riportare alla chat principale

Un breve Markdown anonimizzato: ambiente/versioni; origine della finestra se verificata; riga di comando e modalità di quoting; task/configurazione pertinenti; percorso previsto e reale; riproduzione innocua e suo esito; correzione proposta e test mancanti; elenco esatto delle risorse temporanee create/rimosse/conservate. Non dichiarare risolto il problema senza prova mirata.

La release pubblica resta 4.1.3. Le modifiche locali Lenovo sulla VM non sono pubblicate e non fanno parte di questa indagine. La futura 4.1.4 dovrà mantenere separazione tra aggiornamenti automatici driver/app e BIOS/firmware manuali, nessun riavvio automatico e avanzamento visibile per operazioni oltre 5 secondi. Non ampliare questo incarico a tali implementazioni.
