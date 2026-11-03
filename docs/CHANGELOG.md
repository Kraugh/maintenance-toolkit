## 4.1.3 — 2026-11-03

- G asks one localized Yes/No question to enable or disable protected standalone automatic-update consent. Returning to G changes the choice; invalid answers leave it unchanged.
- P create/modify asks only execution mode, frequency and required times/weekdays. Enter defaults to full maintenance; missed-run recovery, battery execution and network availability are enabled without redundant confirmations. Existing JSON report destinations are preserved.
- G/P are hidden for GPO-managed installations and typed hidden commands remain blocked. Standalone ownership, machine-policy and foreign-task checks remain enforced; removal still requires confirmation.
- Italian task inspection label is “Vedi attività impostate”. Runtime has seven selectable languages with the existing partial translations and English fallback.
- This patch packages the previously committed G/P simplification. OEM providers, BIOS policy and automatic reboot behaviour are unchanged; Lenovo integration is not included.

Italiano: G usa una sola domanda Sì/No; P richiede soltanto modalità, frequenza e orari/giorni indispensabili. Restano le protezioni GPO e dei task estranei, la conservazione delle destinazioni JSON esistenti e la conferma per rimuovere un task. Nessuna nuova funzionalità OEM o modifica ai pacchetti precedenti.

## 4.1.2 — 2026-10-16

- Ignore malformed uninstall locations belonging to unrelated applications under Windows PowerShell 5.1; malformed MT registrations remain blocked. This fixes MSI/ZIP classification before update preparation.
- Release contents consistently identify 4.1.2 in runtime metadata, read-me, local detection manifest and package information. Earlier private 4.1.2 R01 packages are superseded, not public releases.
- Affected 4.1.1 installations need a verified manual MSI/ZIP upgrade. Machine policy, GPO ownership, protected consent, publisher/signature/catalog checks and no automatic reboot remain unchanged.
- Windows 11 / PowerShell 5.1 is the tested environment; Windows 10, real GPO/corporate SMB and live selective Winget are not certified by this patch. Exact final-package test results and publication status are recorded in repository release evidence and GitHub Releases.

## 4.1.1 — 2026-10-15

- Fix updater HTTP requests rejected by hosting with HTTP 403 when User-Agent is empty. Every request/redirect now identifies only the MT product line; no machine/user identity is sent. URL allowlist, signature/catalog, hash, revocation and consent requirements are unchanged.
- Live Windows PowerShell 5.1 download/verification against the deployed hosting API, plus regression coverage for product identification. Published 4.1.0 artifacts remain immutable.
- Upgrade from affected 4.1.0 installations manually to 4.1.1 using verified MSI/ZIP; the old updater may fail before it can retrieve this fix. No install or maintenance is implied by transport tests.

## 4.1.0 — 2026-10-15

- Confirmed standalone MSI/ZIP updates with authenticated metadata, signed payload catalogs, pinned publisher identity, transactional recovery and one-time maintenance resume. GPO remains detection/reporting only; unknown management cannot install; automatic installation requires protected opt-in.
- P manages standalone SYSTEM schedules (maintenance, analysis or update detection), inspection/removal, power/network conditions and optional JSON destination. Existing enterprise task ownership is preserved.
- H selects seven languages; five additional translations are partial with English fallback. Public documentation remains Italian/English. V replaces U; R is removed from the menu while internal recovery remains.
- 117 regression checks; private Windows 11/PowerShell 5.1 MSI/ZIP, recovery and SYSTEM/loopback UNC pilot. Windows 10 test waived; corporate SMB and live selective Winget installation are not certified by these tests.
- First upgrade from 4.0.6 is manual using verified packages. No automatic reboot, BIOS installation or NVIDIA installation.

## 4.1.0-dev.3 — historical local development checkpoint (2026-10-14)

- P: standalone SYSTEM scheduling with three explicit modes; G: protected management/opt-in; V: MT update detection and confirmation; H: persistent language selection. U/R removed from the menu; internal recovery retained.
- Seven menu languages; five new resources have partial coverage and English fallback. Public documentation/announcements remain Italian and English only.
- 72 isolated checks passed. Local EXE/MSI/payload catalog signatures and timestamps verified; H/G/P success reported by the user. Real MSI/ZIP self-update and unattended SYSTEM/UNC scheduling still require pilot validation. See [validation](../project/MT-4.1-LOCAL-VALIDATION.md) and [open issue criteria](../project/ISSUE-REVIEW-20261014.md).
- Stable 4.0.6 manifest and published artifacts unchanged.

## 4.0.6 — 2026-10-13 (published)

- Machine-local Winget exception file: exact ID exclusions or complete Winget-module blocking.
- Invalid policy or failed JSON export prevents Winget installation; selective commands disable Winget-managed dependency processing.
- Exclusions and execution evidence are retained in inventory; IT/EN guides and JSON example included.
- Canonical test names and package-name guard; build outputs remain packaging/msi/out and dist.
- Windows regression suites passed. Live SYSTEM policy/plan diagnostics passed without installation. Final ZIP SelfTest passed with the expected non-elevation warning. Launcher/MSI signed and timestamped. User-reported remote MSI upgrade under SYSTEM completed with exit code 0; version 4.0.6 verified, the eight-exception file unchanged and GPO task configuration preserved. A live selective Winget pass remains unverified.

## 4.0.5 — 2026-10-13 (published)

- Locate and validate App Installer Winget when no SYSTEM PATH alias exists; no PATH changes or new dependencies.
- Finalize Dell apply.outcome from actual verification states, retaining deferred, remaining, restart and failure outcomes.
- Regression/Foundation tests, live SYSTEM discovery and extracted ZIP SelfTest passed.

## 4.0.4 - 2026-10-09 (published)

- Verify recent completed Windows restore points before OEM changes; revalidate saved markers without changing restore-point frequency.
- Preserve native Dell reboot/failure outcomes and distinguish process termination from verified update completion.
- Report deferred and remaining Dell updates alongside BIOS guidance.
- Check professional NVIDIA driver availability without downloading or installing drivers; preserve results in inventory.
- Windows regressions passed; launcher and MSI signatures/timestamps verified; portable and installed SelfTests passed with zero errors/warnings; MSI installation and uninstall returned 0. GitHub release published on 9 October 2026; website manifest deployment is separate.

## 4.0.4-dev.9 - Release blocker corrections (2026-10-09)

- Verify existing session restore-point markers against actual completed points. Reuse any completed point no older than 24 hours, including Windows/vendor points, without changing the registry frequency.
- Distinguish DCU process termination from native exit evidence and installation verification. A native success cannot hide a failed/timed-out process.
- Add isolated restore-point and DCU evidence tests. Windows PowerShell 5.1 and live default-frequency verification remain required before signing.
- Release build outputs use repository folders: MSI in packaging/msi/out, portable ZIP/checksum in dist, staging in dist/staging. Public filenames contain product/version only; work handover ZIPs use date/time and revision. Public update manifest remains 4.0.3 until publication.

## 4.0.4-dev.8 — 2026-10-05 (development sources)

- NVIDIA advisory results are included in `maintenance.data.gpuDrivers` when Inventory and NVIDIA run in the same session. Availability is true/false/null; null means verification incomplete, never "current".
- Dell apply logs identify deferred UserActivity even with exit 0. Exit 500 means no applicable updates, not successful installation. Verification remains required after apply.
- BIOS warnings no longer hide the non-BIOS result. Preserved logs support diagnosis without interpreting another application's shared service history as this invocation.
- Anonymized office GPU regression cases and DMT integration contract documented. Stable downloadable release remains 4.0.3.

# Changelog

All notable released changes to Maintenance Toolkit are documented here.

Repository-only documentation changes may be committed without changing the
software version.

## 4.0.4-dev.7-NVDOK — 4 October 2026 (development sources only)

- Add an advisory-only NVIDIA professional driver check: installed model/version, compatible WHQL Enterprise Production catalogue candidate and official details link.
- Enable the check in the default RunAll configuration; no NVIDIA GPU produces SKIP, incomplete/ambiguous checks produce WARN.
- Match exact catalogue models and distinguish desktop/mobile configurations; retain per-GPU JSON and raw responses.
- Remove experimental NVIDIA package download, extraction, installer invocation and install CLI switches. Existing cached packages/logs are left untouched.
- Keep user-facing NVIDIA text localized through EN/IT/SV JSON files and add model-mapping/advisory-only regression contracts.
- Preserve the public stable release and download manifest at 4.0.3. Dell stabilization remains pending under issue #29.

## 4.0.4-dev.7 — 29 September 2026

### Dell restart-required completion

- recognizes Dell Command Update exit code 5 as a successful operation that requires a Windows restart;
- skips the post-install verification scan when the apply operation already reports that a restart is required;
- stops verification immediately when a scan reports exit code 5 instead of retrying for 15 minutes while waiting for an XML report that cannot be generated before restart;
- records attempted updates as `restart_required` rather than `verification_failed`;
- propagates the required restart to the session summary while preserving the strict no-automatic-restart policy.

## 4.0.4-dev.6 — 29 September 2026

### Dell report workspace compatibility

- runs DCU scans and apply operations in a transient `C:\Kraugh-MT-Work` workspace because DCU 5.7.2 rejects report paths below reserved Windows folders;
- assigns a unique directory to every DCU operation to keep concurrent sessions isolated;
- copies DCU reports and logs into the permanent Maintenance Toolkit session before removing the transient workspace;
- removes the shared workspace root when no operation directories remain;
- preserves exit code 500 as a successful scan with no applicable updates and no required XML report.

## 4.0.4-dev.5 — 29 September 2026

### Dell CDN compatibility under SYSTEM

- sends an explicit Dell Command Update user agent when downloading the pinned DCU 5.7.2 installer;
- avoids the HTTP 403 response returned by the Dell Akamai endpoint to the default Windows PowerShell user agent;
- preserves the pinned URL, SHA-256 validation and Dell Authenticode verification before execution;
- adds a regression contract for the verified unattended download request.

## 4.0.4-dev.4 — 29 September 2026

### SYSTEM bootstrap registry compatibility

- reads the optional `DisplayName` and `DisplayVersion` uninstall-registry values through the PowerShell property collection;
- skips incomplete uninstall entries instead of failing under strict mode when running as `SYSTEM`;
- adds a regression contract for safe .NET Desktop Runtime detection before the signed DCU bootstrap.

## 4.0.4-dev.3 — 28 September 2026

### Dell OEM reliability corrections

- passes a dedicated directory to the Dell Command Update `-report` option and reads the `DCUApplicableUpdates.xml` file that DCU 5.7 creates inside it;
- reuses a verified Maintenance Toolkit restore point created within the last 24 hours, matching Windows restore-point throttling;
- waits up to 90 seconds for a newly created restore point to become visible before blocking OEM maintenance;
- added a verified DCU 5.7.2 bootstrap for scheduled and GPO executions running as `SYSTEM`, where the WinGet CLI is unsupported;
- installed the signed Microsoft .NET Desktop Runtime 10 prerequisite when version 10.0.8 or later is not already available;
- verified the fallback installer against both the published SHA-256 value and Dell Authenticode signature before execution;
- retained the interactive WinGet bootstrap when the CLI is available outside the `SYSTEM` account;
- propagated Windows Update and OEM failures into `maintenance.status`, `maintenance.errors` and the overall collection status;
- marked BIOS action, restart and verification states as partial maintenance instead of reporting a completely healthy snapshot;
- added regression checks for the DCU report path, signed fallback bootstrap and inventory-status propagation.

## 4.0.3 — 22 September 2026

### Stable release

- promoted the production-tested `4.0.3-rc.3` codebase without functional changes;
- finalized the signed portable and MSI distribution paths and stable-channel documentation;
- documented the System Restore GPO prerequisite and the Dell/HP OEM safety model in Italian and English;
- retained structured OEM status for DMT, mandatory restore-point verification, unattended BIOS blocking and the no-automatic-restart policy.

## 4.0.3-rc.3 — 21 September 2026

### Dell self-update and restart-state correction

- retried the post-install verification scan while Dell Command Update still returned its internal self-update state without producing an XML report;
- preserved the effective DCU apply code and exposed `rebootRequired` at the top level of `oem-status.json`, including when final verification fails;
- corrected Winget output decoding and the Italian bootstrap operation label;
- retained the strict prohibition on unattended BIOS installation and automatic Windows restart.

## 4.0.3-rc.2 — 21 September 2026

### Dell production-pilot hardening

- detected Dell hardware independently of Dell Command Update availability;
- automatically installed Dell Command Update from the Winget source when absent, only after creating and verifying the mandatory restore point;
- re-detected the installed CLI and validated its Dell Authenticode signature before any scan;
- recorded whether DCU was already present or installed by MT in structured OEM status;
- generated `oem-status.json` also for Lenovo and unsupported-manufacturer `SKIP` outcomes;
- extended the foundation autotest with Dell bootstrap and structured-status safeguards.

## 4.0.3-rc.1 — 21 September 2026

### Release candidate

- promoted the validated Dell OEM implementation to a portable release candidate for production-pilot testing;
- added complete English and Italian OEM operating guidance, including the required System Restore Group Policy setting;
- prevented editor backups and other disposable files from entering release archives;
- kept the public stable update channel on 4.0.2 until the release candidate completes its production pilot.

### OEM update safety and guided HP BIOS workflow

- integrated signed HP Image Assistant acquisition and silent analysis for supported HP systems;
- separated BIOS recommendations from unattended driver, firmware and software installation;
- reported critical BIOS recommendations as urgent structured OEM maintenance data for DMT;
- added signed Dell Command Update integration with separate BIOS and non-BIOS scans;
- excluded BIOS explicitly from unattended Dell installation while reporting it as urgent structured data for DMT;
- required a verified timestamped restore point before Dell driver, firmware, application or utility updates;
- disabled Dell-initiated restarts unconditionally and treated DCU code 500 as a successful no-updates result;
- waited for Dell Command Update self-updates to finish without terminating installers or restarting Windows;
- verified every attempted Dell update with a fresh non-BIOS scan and recorded installed, still-applicable or verification-failed status;
- added a strongly guided, explicitly confirmed BIOS update path for interactive sessions;
- blocked automatic BIOS installation during scheduled, GPO and other unattended runs;
- required a verified, timestamped restore point before Dell or HP updates;
- added OEM process timeouts and preserved the no-automatic-reboot policy;
- cached HP SoftPaq results reported as already installed to avoid repeated downgrade attempts.

## 4.0.2 — 18 September 2026

### Patch release

- finalized the corrected portable and MSI payloads under a new immutable release version;
- reserved 4.0.1 as an internal validation build that was not publicly released;
- established that any distributed artifact whose content and hash change must receive a new version number.

## 4.0.1 — 18 September 2026

### Internal validation build — not publicly released

- embedded the MSI cabinet so the MSI is self-contained for fresh and GPO deployment;
- cleaned disposable MSI output before each build and failed the build if an external cabinet was produced;
- added ARP install-location metadata for the per-machine MSI;
- bounded unattended Winget snapshots, source updates and upgrade execution with configurable timeouts;
- terminated the process tree of a timed-out native operation so a hung third-party installer cannot block the remaining maintenance modules indefinitely;
- removed the unconditional second Winget pass after any non-zero exit code;
- reported a Winget upgrade timeout as `WARN` so the maintenance session can continue;
- corrected inventory collector metadata from the development placeholder `5.0.0-dev` to `4.0.1`;
- collected hardware and software inventory once, then finalized its maintenance section after the maintenance run;
- recorded the real Microsoft Update attempt, status and failure code in the final Inventory Schema 1.0 snapshot;
- updated both the local and remotely published inventory snapshot during finalization;
- removed the temporary `module_result.json` compatibility hand-off after each module result was acquired;
- aligned portable and MSI self-test payloads by including the compatibility launcher, runtime About file and local release manifest where required.

## 4.0.0 — 17 August 2026

### Distribution update — 10 September 2026

- added the signed per-machine Windows x64 MSI as an official 4.0.0 release
  artifact alongside the existing portable ZIP;
- added reproducible MSI packaging based on pinned WiX Toolset 5.0.2;
- added optional MSI-owned scheduling through `CREATE_TASK=1`;
- documented centrally managed Active Directory/GPO deployment with
  `CREATE_TASK=0`, keeping Scheduled Task ownership separate from the MSI;
- validated `SYSTEM` execution and graceful Winget `SKIP` behaviour when the
  dependency is unavailable;
- fixed UTF-8 handling of captured Winget snapshots to prevent mojibake in
  native Winget output;
- validated the final signed MSI after signing with silent install and
  uninstall tests, including clean removal and no MSI-managed task when
  installed with `CREATE_TASK=0`.

### Stable release

- promoted Maintenance Toolkit 4.0.0 from release candidate to stable;
- added the Maintenance Toolkit application icon to the native launcher;
- digitally signed `MaintenanceToolkit.exe` using an Authenticode code-signing certificate issued by Certum;
- added a trusted RFC 3161 timestamp to the signed executable;
- verified the final signed executable against the Windows Authenticode trust chain;
- retained the 4.0.0-rc.2 functionality and validated release layout without introducing new feature subsystems.

## 4.0.0-rc.2 — 10 August 2026

### Release candidate 2

- added the native `MaintenanceToolkit.exe` launcher as the recommended entry point;
- retained `Avvia_Manutenzione.bat` as a compatibility fallback for restricted environments;
- added a bilingual EN/IT startup guide in the distribution root;
- prevents system sleep while Maintenance Toolkit is running without forcing the display to remain on;
- validated Network Diagnostics with no VPN, OpenVPN DCO, FortiClient, and both VPNs active behind an external Hyper-V vSwitch;
- refined VPN DNS wording so detected DNS servers are not over-attributed to a specific VPN client;
- kept `external`, `logs`, and `reports` out of public release packages;
- prepared the release layout for Authenticode code signing.

## 4.0.0-rc.1 — 7 August 2026

### First Maintenance Toolkit 4.0 release candidate

- integrated the bilingual MT4 runtime while retaining validated legacy
  maintenance modules;
- integrated native Network Diagnostics into the MT menu;
- added topology-aware physical/virtual interface analysis;
- added route, gateway, DNS, DHCP, APIPA, MTU, metric and link-speed health
  diagnostics;
- added configurable DNS resolution probing;
- added automatic network-health rules with concise severity summaries;
- added Advanced VPN Diagnostics for active tunnel addresses, DNS, routes,
  split/full-tunnel classification and common VPN technology identification;
- added TXT technical network reports with correlated JSON topology and rule
  artifacts;
- retained optional Ookla Speedtest integration without bundling the external
  executable in the public package;
- added Foundation AUTOTEST and legacy-compatibility validation;
- normalized repository line endings and preserved UTF-8 BOM requirements for
  Windows PowerShell 5.1;
- strengthened release packaging with version-consistency, required-file and
  excluded-directory validation;
- added an explicit RC1 release gate.
- refreshed public documentation for MT4 RC1, including Smart App Control and long-operation notes.

### Validation completed before RC1

- Windows 11 physical system: Network Quick Diagnosis and Technical Report;
- Windows 10 22H2 / PowerShell 5.1 physical system: Network Quick Diagnosis,
  DNS health and Technical Report;
- Hyper-V Windows 11 guest: virtual-first topology handling;
- no-VPN systems: clean informational VPN state;
- Foundation AUTOTEST: 0 errors / 0 warnings on validated builds.

### RC validation still required

- complete Toolkit smoke test from the extracted candidate package;
- representative legacy maintenance module on Windows 10 and Windows 11;
- real connected VPN validation when an appropriate test environment is
  available.

No new feature subsystem is accepted during RC validation. Only
release-blocking fixes are allowed.

## 3.7.2 — 1 August 2026

### Highlights

- improved long-running operation feedback with a single live status line;
- always displayed elapsed time and used real progress values only;
- added real SFC and Winget progress when available;
- used a spinner when progress could not be measured honestly;
- removed the persistent PowerShell connectivity progress bar;
- made the HTTPS test destination and purpose explicit;
- improved Microsoft Update activity feedback;
- fixed native process exit-code handling on Windows PowerShell 5.1;
- fixed Winget argument preservation and partial-failure classification;
- fixed DISM and SFC output handling;
- fixed SFC clean-result recognition on Windows 10;
- restored reliable return to the interactive menu;
- reorganized project documentation under `project/`;
- added the documented development workflow;
- renamed menu states to `Automatico` and `Manuale`;
- renamed `Pulizia TEMP` to `Pulizia file temporanei`;
- added automatic release-package generation tooling.

### Validation

Validated on Windows 11 and Windows 10.

## 3.7.2-rc.6 — 1 August 2026

### Final candidate integration

- integrated the validated connectivity module patch;
- fixed formatting of the visible HTTPS destination message;
- integrated the validated Microsoft Update status-script patch;
- fixed SFC clean-result recognition on Windows 10 by reading native output as Unicode;
- added `project/DEVELOPMENT_WORKFLOW.md`;
- retained `kraugh_it/version.json` on stable version 3.7.1 until final promotion;
- performed additional static checks for version consistency, unsafe host/port
  interpolation, literal format placeholders and obsolete `Test-NetConnection` usage.

## 3.7.2-rc.5 — 1 August 2026

### Connectivity and Microsoft Update debugging

- fixed ambiguous PowerShell interpolation in connectivity messages;
- replaced the inline Microsoft Update status command with a temporary script
  launched through `-File` for Windows PowerShell 5.1 compatibility.

## 3.7.2-rc.4 — 1 August 2026

### User-interface refinements

- refreshed long-running operation status once per second on a single console line;
- always displayed elapsed time during long operations;
- displayed real SFC or Winget progress when available;
- used an honest spinner when real progress was unavailable;
- avoided invented percentages and estimated remaining times;
- reduced repetitive heartbeat entries in technical logs;
- added discreet reminders for exceptionally long operations;
- made the HTTPS connectivity-test destination and purpose visible.

## 3.7.2-rc.3 — 31 July 2026

### Critical regression fixes

- removed unsafe PowerShell event handlers from the process wrapper;
- restored reliable module completion and return to the interactive menu;
- replaced `Test-NetConnection` with an explicit TCP connectivity test;
- eliminated the persistent blue PowerShell progress bar.

## 3.7.2-rc.2 — 31 July 2026

### Process-wrapper fixes

- improved native exit-code handling;
- preserved Winget arguments;
- prevented unreadable DISM output from flooding the console;
- retained readable SFC progress;
- restored full `Automatico` and `Manuale` menu labels;
- renamed `Pulizia TEMP` to `Pulizia file temporanei`.

## 3.7.2-rc.1 — 31 July 2026

### Repository, documentation and initial UX work

- moved project-management documents under `project/`;
- added the sprint document;
- made English the primary repository language;
- preserved Italian documentation;
- removed duplicated TXT documentation from the repository;
- added release-package generation tooling;
- introduced improved feedback for long-running operations.

## 3.7.1 — 18 luglio 2026

### Miglioramenti di usabilità

- aggiunti messaggi chiari prima dell'installazione degli aggiornamenti Winget;
- indicato che l'operazione può richiedere diversi minuti sui computer non aggiornati da tempo;
- indicato che la comparsa delle finestre dei singoli installer è normale;
- aggiunto un messaggio al termine di ogni passaggio Winget;
- nessuna modifica alla logica di installazione degli aggiornamenti.

## 3.7.0 — 18 luglio 2026

### Nuove funzionalità

- aggiunta la voce di menu **Cerca aggiornamenti**;
- aggiunto il controllo della versione tramite `kraugh_it/version.json` pubblicato su kraugh.it;
- aggiunti messaggi della papera in italiano per esiti e anomalie del controllo aggiornamenti;
- aggiunta la voce di menu **Autotest del Toolkit**;
- aggiunti i parametri da riga di comando `-SelfTest` e `-CheckUpdates`;
- l'autotest verifica file richiesti, moduli, sintassi PowerShell, configurazione INI, manifest ed endpoint remoto;
- il mancato accesso al server degli aggiornamenti non impedisce l'uso del Toolkit.

## 3.0.6.2 — 18 luglio 2026

### Correzioni

- corretto l'errore di formattazione del modulo **Pulizia TEMP**;
- aggiunto `temp_non_eliminati.txt` con percorso e motivo degli elementi
  non eliminati;
- nessun'altra modifica alla logica del Toolkit.

## 3.0.6.1 — 17 luglio 2026

### Correzioni

- corretto il lock di `rete.txt` durante l'esecuzione da Dropbox o share;
- il report rete viene costruito interamente in memoria;
- `rete.txt` viene scritto una sola volta mediante il logger robusto;
- nessun'altra modifica alla logica del Toolkit.

## 3.0.6 — 17 luglio 2026

### Robustezza e usabilità

- introdotto un logger con retry e condivisione `ReadWrite`;
- i lock temporanei dei log cumulativi non interrompono il Toolkit;
- aggiunto heartbeat durante DISM e SFC;
- migliorata la classificazione degli esiti SFC;
- uniformata la dicitura **Crea punto di ripristino**;
- aggiunto il dettaglio degli elementi TEMP non eliminati;
- aggiunto il riepilogo dei controlli eseguiti e non eseguiti.

## 3.0.5.1 — 17 luglio 2026

### Correzioni

- corretta l'inizializzazione anticipata dei percorsi di log;
- i log vengono inizializzati dopo la creazione della sessione;
- il BAT mantiene aperta la finestra in caso di errore iniziale;
- nessuna modifica alla logica operativa dei moduli.

## 3.0.5 — 17 luglio 2026

### Gestione dei log

- aggiunta una cartella log distinta per ogni computer;
- adottato il formato `YYYYMMDD-HHMMSS_NOME-PC` per le sessioni;
- separati per macchina i log cumulativi;
- la voce **Apri cartella log** apre i log del computer corrente;
- la rotazione agisce soltanto sulle sessioni del computer corrente.

## 3.0.4.1 — 17 luglio 2026

### Pubblicazione

- aggiunta la licenza MIT;
- aggiunti `ABOUT.txt`, `README.md`, `project/roadmap.md` e `project/backlog.md`;
- aggiunta la voce **Informazioni** nel menu;
- aggiornata la documentazione della versione;
- nessuna modifica alla logica operativa della 3.0.4.

## 3.0.4 — 17 luglio 2026

### Correzioni e usabilità

- corretto `Test-Path` nel modulo Pulizia TEMP;
- rinominato **Punto di ripristino** in **Crea punto di ripristino**;
- corretto l'elenco dei moduli selezionati nei log;
- aggiunto il ritorno al menu dopo ogni esecuzione;
- rimossa la pausa obbligatoria dal normale flusso del BAT;
- ogni operazione avviata dal menu crea una sessione di log distinta.

## 3.0.3 — 17 luglio 2026

### Configurazione e correzioni

- DISM RestoreHealth e SFC Scannow disattivati per impostazione predefinita;
- entrambi i moduli restano disponibili per l'esecuzione manuale;
- corretto Winget quando aggiorna sé stesso o App Installer;
- aggiunto un secondo passaggio automatico di Winget;
- riscritto il modulo Microsoft Update;
- eliminata la collisione tra la collection `$I` e l'indice `$i`;
- corretto `Test-Path` nei moduli OEM;
- SIW escluso temporaneamente dal menu e dalla configurazione;
- migliorata la gestione della codifica SFC;
- migliorato il report dei dischi interni e rimovibili;
- aggiunta la firma del progetto.

## 3.0.1

### Correzioni

- rimosso il BOM da `Avvia_Manutenzione.bat`;
- corretta l'interpolazione della variabile `Label` in `00_common.ps1`.

## 3.0.0

- prima versione interattiva e modulare.
