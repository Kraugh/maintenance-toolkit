# Passaggio di consegne MT 4.1.4

17 novembre 2026, Europe/Rome. Questo ramo parte da `5092294` e contiene il lavoro svolto sul PC HP di casa. Confrontarlo con [il piano 4.1.4](MT-4.1.4-PLAN.md) e con le issue prima di integrare su `main`.

## Evidenza sul PC HP

- HP ProBook 450 G9, installazione MSI MT **4.1.3 stable** in `C:\Program Files\Kraugh\Maintenance Toolkit`. HPIA 5.3.7, versione file 5.3.7.802, sotto `C:\ProgramData\Kraugh\MaintenanceToolkit\Tools\HPIA\5.3.7`. Task Standalone Managed configurato ogni giorno alle 08:00 come SYSTEM, con `-ScheduledMode maintenance`.
- Quattro sessioni MT riportavano otto analisi HPIA List riuscite. Le rispettive directory Reports e Downloads della sessione erano vuote. In `C:\Program1` e `C:\Program2` i report HTML, JSON e XML avevano timestamp coincidenti con il completamento delle due scansioni BIOS del 15 novembre. Per `C:\Program` il timestamp del 17 novembre precedeva il completamento di un secondo.
- Uno stub nativo ha riprodotto la separazione del percorso al primo spazio. La riga registrata dalla 4.1.3 risultava da un join con spazi. Origine della finestra di rinomina e autore dell'aggiornamento BIOS restano indeterminati.
- Su autorizzazione, le tre directory sono state rimosse dopo aver verificato che contenessero soltanto i report attesi. Nessun report originale o identificatore del dispositivo è incluso qui. La 4.1.3 installata e il task sono rimasti operativi con la configurazione iniziale.

## Modifiche nel ramo

| Issue | Implementazione locale | Verifica e lavoro residuo |
| --- | --- | --- |
| #34 HPIA | `Invoke-MTHpia` abilita il quoting Windows del runner per gli argomenti nativi, inclusi Reports, Downloads e SPList. | Prima/dopo con stub su Windows PowerShell 5.1, spazi e Unicode, slash finale e test diretto del quoting del backslash. Da provare su HPIA reale. |
| #33 TEMP | Il modulo cattura il percorso prima del try/catch e conserva l'errore originale nel dettaglio. | Simulati un file bloccato e un successo successivo. Esito WARN e conteggi verificati. |
| #32 Dell | Controllo di sola lettura per servizio Dell Client Management disabilitato e processi DCU attivi. Se manca il log Dell, recupero del codice dalla console della stessa invocazione, con precedenza dei fallimenti del runner. | Fixture per 2, 6, 500, timeout e conflitti. Da provare su Dell, anche in SYSTEM e durante l'autoaggiornamento DCU. |
| #5 Avanzamento | Stato live dopo cinque secondi nei runner nativi interattivi, tempo trascorso e tempo senza nuovo output nello spinner. Le esecuzioni headless producono heartbeat nei log. | Simulati runner interattivo e headless. Restano audit e copertura delle attese PowerShell/COM, prova di output frammentato, dettaglio da stderr, indicatori nativi e messaggio durante le installazioni. |
| #31 BIOS e firmware | HP e Dell hanno scansioni dedicate BIOS/firmware. HP applica solo categorie Drivers/Software e scarta gli ID rilevati come BIOS/firmware. Dell limita la CLI a driver/application e disabilita il riavvio. Il menu F mostra i candidati dell'ultimo report OEM e apre il sito del produttore. | Fixture Dell per classificazione e firmware in attesa. Mancano prove end-to-end HP e del menu, installazione manuale integrata con verifiche vendor, e validazione Dell delle eccezioni ai filtri, inclusi i dock. Verificare i report DMT e mantenere Lenovo separato. |
| #35 Lenovo | Resta la base di rilevamento presente nel commit iniziale. | Implementare e provare il flusso driver/app secondo il piano, compresa la decisione sulla cronologia vendor in ProgramData. |

La guida [Dell DCU 5.x](https://www.dell.com/support/manuals/en-us/command-update/dcu_rg/dell-command-%7C-update-cli-commands?guid=guid-92619086-5f7c-4a05-bce2-0d560c15e8ed&lang=en-us) documenta i filtri driver e application e segnala che i filtri non si applicano agli aggiornamenti Dell Docking Solution. La [guida HPIA](https://ftp.ext.hp.com/pub/caps-softpaq/cmit/whitepapers/HPIAUserGuide.pdf) documenta le categorie Drivers, Software, BIOS e Firmware. Prima di abilitare installazioni manuali da MT, verificare identità e firma del pacchetto, compatibilità, alimentazione, BitLocker quando pertinente e assenza di riavvio imposto.

## Verifiche, artefatti e ripresa

- Passati su PowerShell 5.1 i test mirati `Test-MTHpiaArguments.ps1`, `Test-MTReleaseBlockers.ps1` e `Test-MTOemAndGpuOutcomes.ps1`, più le simulazioni di pulizia TEMP, filtro Dell e avanzamento. La policy locale di PowerShell impediva l'invocazione diretta dei file .ps1. I test pertinenti sono stati valutati in memoria senza cambiare la policy. La suite Foundation completa resta da eseguire.
- La build canonica del launcher x64 è riuscita sul PC di casa con VS Build Tools 2022 17.14.45/MSVC 19.44.35230 e Windows SDK 10.0.26100.9457. Sono disponibili .NET SDK 8.0.428, WiX 5.0.2 e Util 5.0.2 locali al repository. SimplySign espone il certificato nello store dell'utente. La firma effettiva resta da verificare. Toolchain, launcher compilato, certificati e log diagnostici restano locali.
- Versione sorgente e installazione restano 4.1.3. Nessun MSI candidato, firma, tag, release, pubblicazione o aggiornamento dell'installazione è stato eseguito. Sulla VM verificare branch e stato di lavoro, integrare il ramo, completare le verifiche mancanti e produrre il candidato con le procedure canoniche. Il gate sui pacchetti finali firmati MSI e ZIP è descritto in [Development Workflow](DEVELOPMENT_WORKFLOW.md).
