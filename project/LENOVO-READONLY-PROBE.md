> STORICO / SUPERSEDED: sonda TVSU precedente al provider Lenovo.Client.Update. Non eseguire come procedura attuale: la semantica vendor effettiva LIST/INSTALL non era sufficientemente garantita. I test fixture non validano una scansione innocua. Vedere MT-OEM-LENOVO-PLAN.md e MT-OEM-LENOVO-SYSTEM-PILOT-20261104.md; temporanei attuali solo C:\Temp.

# Lenovo pilot — inventory and interactive update listing

## Italiano

Preparazione del 19 ottobre 2026, ambito esplorativo della #25 e del supporto Lenovo ancora aperto in roadmap. Pilot riferito dall'utente: ThinkPad E15 tipo 20RD, Windows 11 Pro 25H2 build 26200.8655, System Update già installato; account computer riabilitato in AD e MT previsto al prossimo riavvio. Nessuno di questi dati è una prova di integrazione Lenovo in MT. Non vengono modificati runtime, versioni, manifest o pacchetti. La sonda è indipendente da MT e non richiede riavvio.

### Utilizzo

Estrarre lo ZIP sul Lenovo. Aprire **Windows PowerShell come amministratore nella cartella estratta**:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-MTLenovoReadOnlyProbe.ps1
```

Richiede PowerShell 5.1 x64 e sessione interattiva; non è una prova SYSTEM. Lo script riconosce Lenovo, legge modello/famiglia, Windows, BIOS e sola appartenenza al dominio (senza hostname, seriale, UUID, nome dominio o nome utente). Cerca `tvsu.exe` nei percorsi canonici x86/x64 e verifica firma Authenticode valida e organizzazione Lenovo. Non installa né scarica strumenti.

Legge HKLM/HKCU, viste 32/64 bit, nei soli rami Lenovo System Update Preferences e Policies. Nel JSON salva nomi/tipi, presenza e hash dei valori, senza valori di server/repository/proxy/comandi o credenziali in chiaro. Le poche opzioni booleane riconosciute possono essere riportate in chiaro. È osservazione dei valori presenti, non audit RSoP/GPO/MDM completo. AD riabilitato o dominio presente non dimostrano quali policy siano effettivamente applicate. Non esegue gpupdate né modifica policy, task, registro, servizi o log configuration.

### Perché la ricerca può fermarsi

Secondo la [guida CLI Lenovo](https://docs.lenovocdrt.com/guides/sus/su_dg/su_dg_ch5/), System Update offre `LIST`, `DOWNLOAD` e `INSTALL`; `SCAN` è previsto per Thin Installer. Qui viene richiesto soltanto LIST, con tutte le severità, tipi di pacchetto e categorie di riavvio per non nascondere BIOS/firmware dalla lista. I filtri di riavvio selezionano cosa elencare, non autorizzano applicazioni o riavvii. Non vengono usati DOWNLOAD, INSTALL, export WMI o parametri di pianificazione. Non cliccare installazione/download nella finestra Lenovo; quando hai annotato/fotografato la lista, chiudila. LIST non trasforma il programma Lenovo in un visualizzatore incapace di installare se l'utente continua manualmente.

System Update può aggiornare sé stesso all'avvio. La [configurazione documentata Lenovo](https://docs.lenovocdrt.com/guides/sus/su_dg/su_dg_ch6/) permette di impedirlo mediante `HTTPSHelloSettings\ServerName` vuoto. Poiché non sono autorizzate installazioni né modifiche alla configurazione, la sonda **legge soltanto** tale impostazione e non l'imposta: se non è esplicitamente stringa vuota nella vista locale dello strumento, non avvia System Update. Si ferma anche con AdminCommandLine non vuota, oppure override self-update di policy/utente: non tenta di riscriverli per aggirare la gestione aziendale.

- `TOOL_SELF_UPDATE_NOT_CONFIRMED_DISABLED`: autoaggiornamento dello strumento non confermato disabilitato; catalogo non interrogato.
- `ADMIN_COMMAND_LINE_CONFIGURED`: comando amministrativo configurato; nessun tentativo di eseguirlo o sostituirlo.
- Altri override/errori: indicati nel riepilogo. Non modificare impostazioni alla cieca: restituire il file per concordare il passo successivo.

Questo blocco è deliberato per rispettare «senza installare nulla». Non significa che Lenovo non sia supportato o che non ci siano aggiornamenti. Non si usa lo storico aggiornamenti o un exit code come falsa prova di disponibilità corrente. Logging Lenovo può essere disabilitato per default; la sonda non lo abilita e non promette un inventario strutturato di pacchetti dalla GUI.

### Risultati e pulizia

Unica risorsa creata dal probe: cartella protetta Administrators/SYSTEM `C:\ProgramData\MaintenanceToolkit-LenovoProbe-<data-ora-Roma>-<id>`, contenente `summary.json`. Il percorso esatto è mostrato e registrato nel JSON. Nessun task o file temporaneo in altri percorsi creato dal probe. System Update, se avviato, può aggiornare cache/cataloghi e propri dati d'interfaccia; la sonda non rimuove dati operativi Lenovo.

Condividere `summary.json`. Se LIST è stato avviato, aggiungere la schermata della lista o i nomi/versioni visualizzati, evitando dati aziendali. `ListRequestedResultsNeedReview` indica solo che LIST è stato richiesto: il processo può passare il controllo a un'altra finestra, e il suo termine non dimostra successo della ricerca. Il limite di attesa è 20 minuti; se scade, viene conservato il PID e va chiusa manualmente la finestra già aperta, senza avviare seconde istanze. Eventuali operazioni aziendali indipendenti non sono disabilitate o attribuite alla sonda.

Conservare output fino alla lettura e al checkpoint del resoconto anonimizzato; poi eliminare esattamente la cartella registrata e la copia estratta dello ZIP. Nessuna pulizia per wildcard di ProgramData. Sorgente canonico in `tools/Invoke-MTLenovoReadOnlyProbe.ps1`; test in `tools/Test-MTLenovoReadOnlyProbe.ps1`. Artefatto di scambio univoco in `dist`, senza staging intermedio.

### Verifiche svolte

11 controlli puri/AST eseguiti con Windows PowerShell 5.1: gate configurazione assente/abilitata/disabilitata, vista registro errata, comando amministrativo, override utente/policy, LIST e filtri, assenza di comandi di installazione/configurazione e registro aperto in lettura. Nessun System Update o task avviato sul computer di sviluppo. Prova reale Lenovo e API/GUI vendor ancora da verificare. Nessun commit, push, release o acquisizione di dipendenze.

## English

Standalone exploratory Lenovo pilot, separate from MT runtime and the existing Dell #29 work. From an elevated Windows PowerShell 5.1 x64 console in the extracted folder, run the command above. It inventories the Lenovo model, BIOS, OS, installed System Update signature/version and observed registry policy/preferences without changing them. Domain membership is not proof of effective enterprise management. No tasks or tools are installed.

System Update has an interactive LIST action, not Thin Installer's SCAN action. The probe requests only LIST and does not download/install update payloads or request reboot. Stop at the available-update list and close Lenovo's window after recording it; do not select/download/install packages. A process exit is not fresh applicability evidence. Existing vendor cache/catalog writes may occur.

To honor the no-installation scope, launch is blocked if tool self-update is not explicitly disabled by an existing empty ServerName setting, or administrative/policy overrides make execution uncertain. The probe never rewrites those settings. Return the generated summary instead of changing policy blindly. A blocked run has not assessed available updates.

The only probe output is a unique protected ProgramData directory containing summary.json. Share it and, if LIST ran, the visible current update list. Retire that exact directory and extracted bundle after results are anonymized and checkpointed. Eleven local fixture/AST checks passed without Lenovo execution; live validation remains pending. No runtime/public artifact changes, new dependencies, commit or push.
