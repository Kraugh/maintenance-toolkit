# MT 4.1.3 — final signed package VM verification

## Result — 3 November 2026

Executed on the checkpoint-backed authorized Windows 11 Pro VM, build 26200.9711, Windows PowerShell 5.1.26100.9711. Final package source: `2ef8b267b8e95a2983c916704ac7afc3769e4f02`. Source regressions: 139 passed; Foundation: zero errors/warnings. Package signatures, RFC 3161 timestamps, Certum signer identity and catalog coverage verified before installation. The unchanged signed launcher from 4.1.2 was reused; MSI and catalogs were newly signed.

- Fresh final MSI install and uninstall: native codes 0; packaged SelfTest 0, zero errors/warnings.
- Public MSI 4.1.2 restored, then production preparation/application path upgraded to final 4.1.3: native code 0, installed identity/version and payload verified, SelfTest 0. All five native installer operations returned 0.
- Public ZIP 4.1.2 upgraded to final 4.1.3: payload verified, SelfTest 0. Independent fresh final ZIP deployment/catalog verification and SelfTest also passed with 0.
- Actual locked-file ZIP failure blocked continuation; recovery verified the previous bytes. Modified script rejected by the signed catalog without executing it. Verified resume consumed once; replay rejected for MSI and ZIP; payload work cleaned.
- Settings, INI, existing logs/reports, protected consent bytes/ACL, InventoryShare and original task XML preserved. A temporary canonical MSI task without triggers proved XML preservation and was removed. No maintenance and no automatic reboot; boot time unchanged.
- The machine exception file was absent before and after. This does not prove preservation of the historical eight-entry file.

The final signed metadata (sequence 8) and exact package files were supplied by a local allowlisted transport fixture. Production signature, publisher, hash, catalog, version and MSI identity checks were retained; the stable feed was not deployed. These results do not establish Windows 10, corporate GPO/SMB, OEM updates or live selective Winget execution for 4.1.3.

## Commands and harness boundaries

Canonical packaging: `packaging/msi/Build-MSI.ps1 -Version 4.1.3`, `tools/create-release.ps1 -Version 4.1.3 -UseExistingLauncher`; signing with existing SignTool `/fd SHA256 /tr http://time.certum.pl /td SHA256`; catalog/metadata via `tools/New-MTUpdateMetadata.ps1`, sequence 8. Candidate test harness ran in elevated Windows PowerShell 5.1 with `-NoProfile -NonInteractive -ExecutionPolicy Bypass`, importing the exact packaged trust/application functions and invoking native `msiexec /qn /norestart REBOOT=ReallySuppress`. Packaged startup check: `app/MaintenanceToolkit.ps1 -SelfTest -Language en-US`; upgrade resume also exercised `-ResumeTransaction`.

The first bootstrap failed before copying payload or changing installation because Windows PowerShell 5.1 returned the JSON array as a single pipeline object. The harness enumeration was corrected; packages were unchanged. Passing run: 10:07:33–10:09:02 Europe/Rome. No product fix or rebuild followed the passing gate.

## Frozen artifacts

| Artifact | SHA-256 |
|---|---|
| MSI | 3AD22E0D13BEB860966B44360CE0076C5043E8EE9887202C5100628C7A47A0F5 |
| ZIP | D71ED50EB7A88068F00392B644F6FA084D9397B2CD0F94B79DB39AA0D05F65EE |
| ZIP payload catalog | E31AF4B0ADBC75A66C599A24AC515627F7B0CA82220D11482CAF95EA05D8B790 |
| update-v1.json | F7E153426199E214B26A7036213B719760E2FC21AD6F27446A8D12869A54A7EE |
| update-v1.cat | 642AD0C3C9DD0719EB8823BA5BF4454DA6378036494F4B455632BD0AE8C667D7 |

Detailed anonymized checks, native codes, sizes and paths are in the release verification JSON. Publish these exact bytes; do not rebuild or re-sign. GitHub publication, public download hash verification and website deployment remain separate pending gates.

## Cleanup

Removed after successful fresh ZIP verification: `C:\MT-413-ZipPilot`, its dedicated protected state `C:\ProgramData\Kraugh\MaintenanceToolkit\self-update\F3220BE81832531930265A85`, and the uninstalled fresh-MSI fixture under `C:\Temp\MaintenanceToolkit-413-20261103-092828\pilot-elevated-r02\fresh-msi`. No sibling ZIP backup/next payload remains. The temporary `\Kraugh\Maintenance Toolkit - MSI Managed` task was removed. The operational MSI remains installed at 4.1.3 with original preferences and task.

Other phase work stays only while needed for final publication/web preparation; remove it after preserving these results. Published 4.1.2 assets are unchanged. Do not delete operational state or unrelated data.

## Italiano

Prove reali MSI/ZIP 4.1.3 superate sulla VM Windows 11 indicata: installazione pulita, upgrade da 4.1.2, autotest senza errori/avvisi, recupero ZIP e conservazione dei dati verificati. Nessuna manutenzione o riavvio. Cartella ZIP autorizzata, relativo stato e fixture MSI pulita rimossi. Limiti: nessuna nuova prova Windows 10, GPO reale, OEM o Winget selettivo; il file eccezioni era assente. Pubblicare soltanto gli stessi pacchetti verificati; pubblicazione e hosting non sono ancora completati.
## GitHub publication / Pubblicazione

Published 2026-11-03 14:42:23 +01:00 under the user's explicit 3 November session waiver of publication windows. Release/tag source: b0003f85579d1814e23b24ba4b00b9ed8a30def0; runtime/package source remains 2ef8b267b8e95a2983c916704ac7afc3769e4f02. All nine public assets downloaded and SHA-256 matched against the approved local inventory, including the complete website upload ZIP (SHA-256 63FAA305268B159A370361AC81EEAD7DEF028BE89DED8DA30E34167D2504D529). No rebuild or re-sign after VM acceptance.

Current hosting inputs reviewed before packaging: software.zip SHA-256 736977591918263F1F10DB54463ACF261D94994DCDE1472E95CE728FE619E226; api.zip SHA-256 C1D77EB185FEFB1AB3D6673803A88793FE65042B9C755203E8E65E3B58B43177. Eighteen MT/index pages updated; unrelated project pages unchanged; all 83 web bundle files checked after compression, no missing relative links. Website/API upload and live verification await the user's upload; GitHub publication alone does not establish deployed hosting alignment.

[Release and recoverable artifacts](https://github.com/Kraugh/maintenance-toolkit/releases/tag/v4.1.3).

## End-of-phase cleanup — 3 November, 14:43 Europe/Rome

Removed the full C:\Temp\MaintenanceToolkit-413-20261103-092828 work tree, including input/extracted copies, native logs, private snapshots, scripts, hosting staging and duplicate downloads; removed C:\Temp\MaintenanceToolkit-current-413.txt. Sufficient anonymized results and all distributed bytes are recoverable from GitHub. Removed the new 4.1.3 WiX PDB and redundant generic checksum. Final packages/catalogs, named MSI/ZIP checksums, authenticated metadata and full web ZIP remain unchanged.

The user's explicit Downloads cleanup removed 20 immediate entries and their contents; only Windows desktop.ini remains. The elevated cleanup reported no failed targets. The authorized ZIP root and dedicated state had already been removed.

Retained for the open OEM phase: C:\Temp\MaintenanceToolkit-Lenovo-Evidenze-20261103-091937.zip, C:\Temp\MaintenanceToolkit-Lenovo-ListReview-20261103-091913.md, C:\Temp\MT-Lenovo-ReadVisibleList-20261103.ps1. Retained unrelated C:\Temp\wetransfer_cd-con-rm_2026-10-26_1624 because its disposal was not verified. Older repository output and previously blocked targets were not retried. Operational MSI configuration/tasks remain intact. Automatic approval review blocked a subsequent compound command including removal of launcher/build/MaintenanceToolkit-413-cleanup.json; the local cleanup ledger remains, with no deletion bypass attempted.

## Live hosting acceptance — 3 November 2026, 14:53 Europe/Rome

After the user reported upload, all eighteen relevant public IT/EN pages and all three API files downloaded from kraugh.it matched the delivered web ZIP byte for byte. Detection latest_version is 4.1.3; authenticated manifest sequence 8, expiry 3 December 2026 at 09:40 Europe/Rome. The production MT downloader under Windows PowerShell 5.1.26100.9711 retrieved the real manifest/catalog and linked GitHub MSI, ZIP and payload catalog. Manifest authentication, signer identity/timestamp, artifact size/SHA-256, MSI identity/version, ZIP catalog coverage and launcher signature all passed. No installation or maintenance was performed in this hosting check; the earlier VM gate is separate evidence.

The preliminary verification harness queried the nonexistent detection property Version instead of latest_version; all three API byte comparisons had already passed. Corrected only the harness, then completed the independent passing Windows PowerShell 5.1 run. A prior publication-report date formatting error was corrected above; actual GitHub publication remains 3 November at 14:42:23 Europe/Rome. Package/manifest bytes are unchanged.

Hosting-check work directory: C:\Temp\MaintenanceToolkit-413-Hosting-20261103-145200; pointer: C:\Temp\MaintenanceToolkit-current-hosting.txt. These copies are disposable after this record is committed.

Cleanup attempt after pushing evidence was rejected by automatic approval review (blocked by policy). No deletion bypass attempted: C:\Temp\MaintenanceToolkit-413-Hosting-20261103-145200 and C:\Temp\MaintenanceToolkit-current-hosting.txt remain disposable and contain only this hosting check's copies/script/results.
