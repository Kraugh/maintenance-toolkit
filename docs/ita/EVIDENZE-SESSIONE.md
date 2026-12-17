# Evidenze della sessione e hardware — sviluppo locale

Implementazione solo nel ramo di sviluppo; pacchetti/feed 4.1.3 invariati. Mantenere Inventario attivo: a fine sessione normale il report include selezione/esito/motivo/durata/riavvio di ogni modulo. WinGet richiesto ma saltato significa copertura incompleta; non selezionato non significa fallito. Senza Inventario resta execution.json locale, senza inventare identità hardware o snapshot importabile da DMT.

Riutilizzare `-InventoryShare "\\server\MT"`; preferire UNC perché M: potrebbe non esistere sotto SYSTEM. L'invio iniziale è rinviato fino alla finalizzazione degli esiti. L'invio finale usa un processo separato con limite di 15 secondi. Un errore produce WARN e conserva il report locale. Nessuna coda permanente di ritentativi; un timeout SMB può lasciare un file `.partial`, ignorato. I test locali non modificano la share operativa.

`[Reporting] IncludeSessionLogs=1` allega al massimo dodici log testuali approvati, limitati agli ultimi 64 KiB ciascuno; con 0 gli allegati sono disabilitati. Troncamento, sanificazione, errori di lettura e limiti di ricerca sono dichiarati. Le credenziali/chiavi riconoscibili vengono rimosse, senza promettere il riconoscimento di ogni segreto vendor: proteggere la share e non pubblicare report grezzi. I log originali seguono la conservazione locale; gli allegati seguono gli inventari DMT, senza scadenza separata.

L'hardware riusa CPU/RAM/dischi e aggiunge slot SMBIOS disponibili, salute/affidabilità storage Windows e metadati degli eventi WHEA/storage di sette giorni. SMART/NVMe/RAID/VM non esposti restano sconosciuti; gli slot dichiarati non certificano la possibilità fisica di espansione. Nessun test SMART attivo, stress test, riparazione o installazione driver.

Aggiornare prima DMT al [lettore schema 1.1](../INVENTORY-SCHEMA-1.1.md). Il dettaglio computer mostra esecuzione/log, fonti e segnalazioni hardware, differenze di configurazione. Il testo storico dei log non sostituisce gli esiti strutturati finali.

Anteprima sintetica: eseguire `tools/New-MTTelemetryDemo.ps1`, poi in DMT `scripts/Start-DmtTelemetryPreview.ps1 -DemoRoot <radice stampata>`. Database separato in C:\Temp, solo localhost. Ctrl+C arresta l'anteprima. Conservare la cartella sintetica indicata fino a fine revisione, poi rimuovere soltanto quella. Nessuna firma, installazione, servizio o dato operativo.
