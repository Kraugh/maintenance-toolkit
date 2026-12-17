# MT/DMT telemetry — local verification, 17 December 2026

## Source and authorization

User approved roadmap/issues, then local development; signing and release must wait for local review. MT branch `codex/mt-dmt-telemetry` starts from the GitHub home-handoff `45a773f` (main baseline `5092294`); DMT branch `codex/mt-telemetry-hardware` starts from synchronized server-preview `53910f3`. Existing local WinGet investigation/probes were preserved. No production service, endpoint maintenance, WindowsApps ACL, App Installer registration, M: content, release asset or stable feed changed.

Tracked work: MT [#36](https://github.com/Kraugh/maintenance-toolkit/issues/36), [#37](https://github.com/Kraugh/maintenance-toolkit/issues/37), DMT [#3](https://github.com/Kraugh/DMT/issues/3). [Contract](SESSION-TELEMETRY-AND-HARDWARE.md). These issues remain open; source implementation is not deployment acceptance.

## Verified locally

- Windows PowerShell 5.1: **23** session/hardware evidence checks. Strict attachment allowlist, file/count bounds, credentials/profile/recovery-material redaction, command-style password redaction, JSON-array preservation, requested skip versus not selected versus not run, native code evidence, incomplete maintenance propagation, exact-byte local publication with spaces, missing destination and existing-file refusal, slot sentinel/inconsistency/VM/missing-DIMM behavior, unavailable hardware sources. Native hardware operations in these tests are mocked; publication uses only disposable local folders, not SMB or corporate endpoints.
- **139 MT41 regression checks**, including read-only identity check of the unchanged public 4.1.3 MSI. Test task/update/installation mutations use fixtures. Temporary fixture reports removed themselves.
- MT4 Foundation **0 errors / 0 warnings** and legacy compatibility. HPIA argv regression passed; discovery fixtures passed for SYSTEM, broken alias, broken newest candidate and absence; Winget exception tests ran without updating software. Home-handoff BOM and new fallback-key alignment corrected without claiming full historical translations.
- DMT: **204 assertions**, including six cross-project checks reading actual MT-generated synthetic JSON; both 1.0 and 1.1 ingestion, idempotent storage/history, unknown evidence, WinGet skip visibility, redacted logs, native-code highlighting versus generic error words, hostile text as data, source bounds, hardware findings/configuration change and tenant/asset isolation. Complete existing inventory/server/archive tests also run in their disposable fixture database, without operating on production data.
- DMT.Web Debug build: **0 errors / 0 warnings**. Node syntax check and PowerShell preview-helper parsing passed. NuGet restore was offline against already cached dependencies; no new dependencies acquired. Initial no-restore build exposed stale Web assets references; offline restore corrected that build state.
- The unchanged schema-1.0 example validates against unchanged schema 1.0. Two reports produced by New-MTTelemetryDemo validate against separate schema 1.1. DMT imports them and detects RAM 8 -> 16 GiB, requested WinGet skip and hardware warnings; logs stay in snapshot evidence while the general history list omits their bodies.

Native read-only smoke on this VM (Windows PowerShell 5.1): hardware collection returned partial in 3,769 ms; RAM slots unavailable with virtual_hardware, one disk OS-health source ok, reliability counters unavailable, System event query ok with zero matching events and no truncation. No source errors, stress test, updates or repairs. This validates VM source access/XPath and honest missing-data handling, not physical hardware SMART/slot coverage.

## Pending / not established

- Automated HTTP preview start/stop was **rejected by automatic approval review (`blocked by policy`)** before executing. No server was started and no alternate launch method was used to bypass it. APIs compile and store/read paths pass integration tests; browser layout, HTTP behavior and manual visual review remain unverified. Run the provided preview manually.
- Real SYSTEM WinGet version probe on the reported Dell is still pending. The user's interruption of the central-share analysis was honored; it was not restarted. No definitive fleet failure percentage exists.
- Native hardware sources across physical RAM/SSD/NVMe/RAID/VM configurations, real SMB outage/timeouts/service identities and true signed-candidate MSI/ZIP installation acceptance remain pending. A local missing-directory test is not a stalled-network test.
- Full 4.1.4 scope is not complete: earlier firmware/manual-provider/OEM hardware acceptance remains in its own issues. No claim of release readiness. New MT inventory 1.1 requires the updated DMT reader first; schema/reader changes are independently versioned from the application packages.
- Embedded log attachments follow DMT snapshot retention. No independent time-based pruning of immutable snapshot attachments is implemented. Storage/retention policy needs operational review before broad rollout.

## Local visual test

Synthetic fixture already prepared at:

`C:\Temp\MaintenanceToolkit-Telemetry-Demo-20261217-173428-2c030862`

It contains two synthetic reports in `input` and a synthetic source log in `session`; no real machine data. To reproduce it elsewhere, run MT `tools/New-MTTelemetryDemo.ps1` and use the newly printed root. DMT debug application is `C:\Projects\Open-Source\DMT\src\DMT.Web\bin\Debug\net10.0\DMT.Web.dll` (and apphost exe in the same folder). Use the helper rather than launching without an explicit disposable database:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Projects\Open-Source\DMT\scripts\Start-DmtTelemetryPreview.ps1" -DemoRoot "C:\Temp\MaintenanceToolkit-Telemetry-Demo-20261217-173428-2c030862"
```

Open http://127.0.0.1:19414 and select TELEMETRY-DEMO. Check hardware/RAM differences, missing slot availability, WinGet execution reason and expandable sanitized log. Ctrl+C stops the preview. It imports only the two marked synthetic fixtures; Installed, Control, acquisition and archive modes are explicitly disabled. No Windows service/install/signature or production DB/share is involved.

## Resource ledger

- Synthetic demo root above retained for the requested review. Its prospective `demo.sqlite` belongs only to the preview; it was not created by the blocked server command.
- `C:\Temp\MaintenanceToolkit-DMT-Development-20261217-125800`: isolated SDK/restore/test work, empty offline feed, SDK/NuGet temporary material and demo-root.txt. No dependencies or certificate keys are copied to GitHub. Test databases under it were removed by the test harness; the removal attempt of this exact directory was rejected by automatic approval review (`blocked by policy`). It is retained; no alternate deletion method was attempted.
- MT test roots `C:\Temp\MaintenanceToolkit-Evidence-Test-<guid>` and MT41 canonical launcher/build fixtures report successful self-removal. No temporary task was created.
- Canonical DMT `src/*/bin/Debug` and `obj` contain the built local preview and build state, retained for review; they are ignored in Git. Original public MT MSI/ZIP remain immutable and recoverable from GitHub release assets. No new signed packages are produced.

## Italiano

Sviluppo locale verificato con test sintetici MT/DMT, schema 1.1 separato e vecchi report ancora importabili. Nessuna manutenzione dei client o scrittura alla share. La prova visiva e hardware/SMB reali restano da fare. Il comando automatico di avvio/arresto HTTP è stato bloccato dalla revisione; nessun tentativo alternativo. Firma e nuova release attendono la revisione locale dell'utente.
