# WinGet discovery — indagine 17 dicembre 2026

## Ambito

Segnalazione utente da un Dell: App Installer 1.30.320.0 presente/OK, Installed per un utente e Staged per altri, winget.exe presente in WindowsApps ma non nel PATH; avvio WinRM con altro amministratore rifiutato. Risultati riferiti, non verificati direttamente dall'agente. Identificatori aziendali omessi. Non dedurre da questo che SYSTEM non possa eseguire WinGet.

Baseline locale main `50922948d8dae5af850844db8cd9cbef096b1c64`, checkout inizialmente pulito. Nessuna modifica runtime/versione/feed o pacchetto. Issue correnti riesaminate: nessuna delle venti aperte riguarda specificamente questa segnalazione; non viene aperta/chiusa una issue in questa prima fase.

## Fase 1: SYSTEM --version

Il codice WingetDiscovery.ps1 già prova PATH e candidati firmati Microsoft sotto WindowsApps tramite --version. Esistenza del pacchetto e stato per altri utenti non provano eseguibilità sotto l'identità di manutenzione. Gli errori delle sonde sono catturati senza dettaglio; il modulo restituisce SKIP quando nessun candidato supera il test. PATH assente, da solo, non è causa sufficiente.

Preparato tools/Start-MTWingetSystemProbe.ps1: controller WinRM da PC di dominio autorizzato, task temporaneo SYSTEM senza trigger, esecuzione dei soli --version per candidati con firma Microsoft valida. Registra SID, bitness, versioni/stati Appx senza nomi utenti, percorso, firma, exit code/stdout/stderr, errori Win32 e timeout. Non esegue scansione/lista sorgenti/upgrade né correzioni ACL, registrazione Appx o bootstrap. La prova non certifica aggiornamenti reali sotto SYSTEM.

Risorse create soltanto quando l'utente esegue la sonda: directory remota C:\Temp\MaintenanceToolkit-Winget-System-<data-ora-Roma>-<guid> con Probe.ps1/result.json; task MT-Winget-Version-<guid>. Dopo completamento/lettura risultato: rimozione task e directory, esiti nel report. Se stato incerto/timeout, lascia risorse identificate nel report per recupero, senza eliminare mentre attive. Controller conserva un solo JSON C:\Temp\MaintenanceToolkit-Winget-System-<data-ora-Roma>-<guid>.json e invia risultato agli appunti con Get-Clipboard. Windows può produrre normale telemetria operativa nei propri percorsi; non vengono cambiati TEMP o protezioni di sistema globali.

Verificata sintassi PowerShell della sonda e diff; sonda non eseguita. La VM non raggiunge il target su 5985 e non ha M: mappata: usare il PC di dominio per la prova. Non confondere WinRM funzionante da quel PC con connettività da questa VM.

## Fasi successive, una alla volta

1. Leggere il risultato SYSTEM e stabilire quale candidato funzioni o perché fallisca. Nessuna correzione prima della causa.
2. Partire dai report/log già centralizzati prima di richiedere copie a tutte le macchine. Servono percorso e copertura temporale effettivi. Se insufficienti, raccolta remota in sola lettura dei soli log MT pertinenti, senza avviare MT o aggiornamenti.
3. Distinguere host osservati, host con modulo WinGet realmente eseguito, SKIP per discovery, blocco da policy/eccezioni, errori di sorgente/upgrade e assenza aggiornamenti. Usare l'ultima esecuzione pertinente per host per lo stato corrente; mantenere lo storico per frequenza/recidiva e data di eventuale recupero. Nessun log equivale a sconosciuto, non a sano. Separare SYSTEM da interattivo e MT/versione/Windows quando l'evidenza lo consente; mai inventare il contesto mancante.
4. Proporre correzione/priorità sulla base di impatto ed evidenze, quindi regressioni e prova pilota prima di qualsiasi distribuzione. Nessuna ACL WindowsApps alterata, reinstallazione, PATH globale o release distribuita modificata in questa indagine.

Conservare nel progetto solo resoconti anonimizzati. Dati grezzi privati, niente upload pubblico di nomi utenti/host/domain o inventari completi. L'analisi di diffusione non è ancora stata eseguita.

## Aggiornamento del 17 dicembre

M: è stata resa nuovamente accessibile. L'inventario iniziale della share ha rilevato 91 JSON correnti, 1.260 JSON sciolti archiviati, quattro ZIP storici di inventario e un archivio di log riferito a un solo client. I JSON di inventario esaminati non riportano l'esito ordinario WinGet: non provano manutenzione software riuscita. La scansione completa è stata interrotta immediatamente su richiesta dell'utente; il contatore di avanzamento riportava 2.921 JSON, senza resoconto finale né percentuale di diffusione valida. Non è stata ripresa. La nuova osservabilità MT/DMT è un lavoro separato, non la soluzione già verificata della causa sul Dell.
