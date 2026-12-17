# MT 4.1.4 — piano approvato / approved plan

Checkpoint documentale: 17 novembre 2026. La release pubblica resta **4.1.3**; questo piano non dichiara implementata o verificata la 4.1.4 e non autorizza build, firma, installazioni, push o pubblicazione. Decisioni: [registro architetturale](decisions.md#2026-11-17--mt-414-oem-manuale-e-avanzamento). [Revisione issue](ISSUE-REVIEW-20261117.md).

## Obiettivo

Rendere comprensibili le operazioni lunghe, correggere i difetti segnalati su Dell/HP e pulizia TEMP, completare l'ambito OEM approvato per HP, Dell e Lenovo. Preservare l'uso autonomo di MT, i confini con DMT e la gestione GPO. Le semplificazioni G/P sono già pubblicate nella 4.1.3: non sono una nuova funzionalità da realizzare.

## Decisioni vincolanti

1. **OEM automatico:** solo driver, applicazioni e utility idonei tramite strumenti ufficiali, dopo un punto di ripristino creato o recente verificato. BIOS e tutti i firmware, compresi SSD e Intel ME, esclusi da maintenance, RunAll, headless, pianificazioni, SYSTEM e GPO. Tipo sconosciuto/ambiguo non autorizza l'installazione. NVIDIA rimane solo analisi.
2. **Menu manuale BIOS/firmware:** rilevare e mostrare i candidati, consentire selezione esplicita e comando di installazione interattivo. Selezionare il comando autorizza l'operazione: nessun YES, seconda conferma o riepilogo da approvare. L'elevazione UAC nativa resta distinta dal consenso applicativo. Non fare domande ridondanti; le scelte tecniche indispensabili non diventano conferme ripetute.
3. **Sicurezza manuale:** verificare provenienza/firma/identità vendor, compatibilità, alimentazione/batteria e requisiti vendor, stato BitLocker quando pertinente. Nessun riavvio automatico, neppure nell'installer vendor. Un pacchetto che forza il reboot o non offre una modalità verificata per impedirlo non è eseguito da MT: motivazione e percorso manuale del produttore. Non disabilitare protezioni o alterare BitLocker automaticamente senza un contratto specifico. Il punto di ripristino non promette rollback BIOS/firmware.
4. **DMT:** mantenere avvisi strutturati per BIOS/firmware in attesa e distinguere rilevato, applicazione iniziata, installato, da verificare e riavvio richiesto. MT resta il produttore dell'evidenza; DMT la interpreta. Nessun nuovo schema pubblico o interfaccia tra progetti viene inventato da questo piano: eventuali estensioni richiedono una decisione esplicita.
5. **Qualunque operazione oltre 5 secondi:** mostrare fase/dettagli disponibili e tempo trascorso aggiornato, compresi processi nativi e attese interne PowerShell/COM. Percentuali/conteggi solo se forniti realmente; altrimenti spinner. Mostrare da quanto manca un nuovo dettaglio senza dichiarare progresso o blocco non dimostrati. Durante installazione, indicare di non chiudere MT e non riavviare. Nessuna nuova domanda. Headless resta non interattivo, con stato utile nei log e senza flooding/spinner ANSI nei JSON.
6. **Conservazione e pulizia:** mantenere configurazioni, eccezioni, task e policy operative; temporanei di sviluppo solo C:\Temp, oltre a repository/output canonici già autorizzati. Registrare risorse proprie, conservare un resoconto sufficiente, rimuovere il lavoro esaurito dopo verifica. Non cancellare cartelle condivise o aggirare blocchi. I percorsi operativi vendor fuori dall'ambito autorizzato richiedono decisione/autorizzazione specifica.

## Lavori selezionati e criteri

### Avanzamento comune — issue #5

Estendere la richiesta DISM/SFC già esistente a tutte le operazioni oltre 5 secondi. Un solo servizio/rendering condiviso, utilizzabile dai provider e dagli altri moduli, senza cambiare contratti pubblici. Verificare processi silenziosi, output frammentato, percentuali native, Unicode, assenza prolungata di output, errore/timeout, uscita normale e headless; audit dei moduli per trovare attese non coperte. La sessione Dell del 12 novembre è durata 29m24s; SupportAssist è rimasto circa 16 minuti senza nuovi dettagli. Non confondere un test con sleep con validazione di ogni modulo.

### Separazione automatico/manuale BIOS e firmware

Applicare il filtro sia alla pianificazione sia alla reale invocazione vendor per tutti e tre gli OEM; test negativi provano che nessun firmware entra nell'apply automatico. Aggiungere menu manuale senza ulteriori conferme, protezioni e risultati verificabili. La 4.1.3 Dell include firmware nel filtro automatico: il log restituito del 12 novembre conferma installazione firmware SSD, quindi il nuovo requisito non è già soddisfatto. Prove reali firmware solo su hardware e operazione specificamente autorizzati; nessuna installazione autorizzata da questo documento.

### Dell: prerequisiti e diagnosi

Controllare servizio vendor e istanza DCU già aperta, senza riattivare servizi disabilitati o terminare processi automaticamente. Riportare motivi comprensibili. Considerare il codice nativo dell'output console della stessa invocazione quando manca il log vendor, preservando precedenza di timeout/errori del runner. Test caso processo 0 con console 2 e nessun XML; codice 6 occupato; 500 senza aggiornamenti; conflitti fra fonti. Le prove interattive del 12 novembre non chiudono la #29 (SYSTEM/UserActivity/riavvio).

### Pulizia TEMP: errore FullName

Conservare l'identità del file prima del try/catch: nel catch $_ è ErrorRecord. Registrare percorso ed errore originale, continuare sugli altri elementi ed emettere WARN per elementi non eliminati. Non estendere la pulizia o cambiarne le soglie/perimetro. Test con rimozione simulata fallita, successo successivo e lista non eliminati; nessuna pulizia reale sulla VM. Fonte: segnalazione e reports.zip del 17 novembre; il file che ha originato il primo errore non è noto.

### HP: percorsi report e quoting

Indagare prima di correggere: Program2.zip contiene report HPIA 5.3.7 sotto Program1/Program2, non inventari MT. Ipotesi prioritaria: percorso con spazi troncato a C:\Program. Invoke-MTHpia passa argomenti a Start-Process; verificare argv effettivo con stub innocuo, non con analisi/installazione vendor. Verificare anche task e configurazione reali quando disponibili. Non attribuire a MT la finestra di rinomina o l'aggiornamento BIOS senza evidenza. [Handoff per la chat domestica](HP-REPORT-PATH-HANDOFF.md). Integrare il report restituito prima della validazione hardware; preservare i percorsi canonici salvo decisione concordata.

### Lenovo: completare il provider approvato

Riusare Lenovo.Client.Update ufficiale già autorizzato e verificato. Rilevazione sotto SYSTEM e creazione/verifica del ripristino sono provate sul modello pilota; applicazione automatica driver/app non implementata né verificata. Servono implementazione con separazione firmware, validazione installazione/rinvio/reboot/postcheck e hardware con candidato idoneo; non trattenere il ThinkPad senza driver pendenti e non fare downgrade per fabbricare il caso. L'API vendor scrive la cronologia in ProgramData: l'eccezione operativa o alternativa architetturale va concordata prima della prova applicativa, senza modificare il vendor per aggirare i vincoli. [Evidenza pilota](MT-OEM-LENOVO-SYSTEM-PILOT-20261104.md).

## Ordine e gate

1. Documenti e issue (questa fase); acquisire report HP dalla chat domestica.
2. Correzioni mirate TEMP/quoting/diagnostica e servizio comune avanzamento; regressioni sicure senza manutenzione reale.
3. Filtri automatici, menu manuale e completamento Lenovo; test di policy/localizzazione/report e compatibilità DMT. Nessun firmware applicato come test implicito.
4. Prove hardware mirate autorizzate; registrare piattaforma, identità, tool, risultati, hash ed eventuali limiti. #29 e #25 mantengono criteri più ampi, non automaticamente soddisfatti dalla patch.
5. Documentazione IT/EN, risorse JSON delle lingue supportate con fallback inglese; allineamento sito da sorgenti hosting correnti. Poi, solo con autorizzazione, candidato 4.1.4, firma e gate MSI/ZIP finale su VM con checkpoint. Pubblicare gli stessi byte verificati, solo dopo autorizzazione e nel rispetto delle fasce Europe/Rome. Nessuna scadenza o release implicita.

## English summary

Approved 4.1.4 scope: automatic OEM updates are limited to eligible drivers/apps/utilities after a verified restore point. BIOS and all firmware require a separate interactive menu command with no redundant confirmation, verified vendor safety checks and no automatic reboot. DMT keeps pending-action evidence. Every operation exceeding five seconds must expose real phase/details and elapsed time; percentages require native evidence. Targeted work also covers Dell prerequisite/native-code diagnostics, TEMP error handling, HP report-path investigation and completing the approved Lenovo provider. Local development and hardware pilots do not establish released behavior. Final signed MSI/ZIP VM acceptance, localization, IT/EN website alignment and explicit publication authorization remain mandatory.

## Estensione approvata — 17 dicembre 2026

Issue #36/#37 e DMT #3 aggiungono esiti/log e hardware: [contratto e limiti](SESSION-TELEMETRY-AND-HARDWARE.md), [test e prova locale](SESSION-TELEMETRY-LOCAL-VALIDATION.md). Lo schema 1.1 richiede aggiornamento preventivo del lettore DMT. Questa estensione non chiude i precedenti criteri né autorizza firma/release: prima la prova locale.
