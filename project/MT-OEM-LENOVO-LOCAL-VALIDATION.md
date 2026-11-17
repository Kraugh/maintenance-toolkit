# Lenovo provider — local development checkpoint, 3 November 2026

## Delivered scope

Local detection-only provider and isolated Windows PowerShell 5.1 worker replace the Lenovo SKIP branch in the development source. Published 4.1.3 MSI/ZIP, version files and stable feed are unchanged. Automatic application is deliberately not enabled before the hardware pilot. Driver/application eligibility is diagnostic planning, not an installation authorization or result. BIOS and firmware always require manual review.

The existing oem-status.json and inventory/DMT attention fields are reused. Private probe results additionally contain eligibility, vendor reboot type, read-only restore-point availability and observed System Update policy presence. They do not identify domain membership as GPO management. No DMT source changes or new remote-control channel.

## Verified locally

- Official ZIP: https://download.lenovo.com/cdrt/tools/Lenovo.Client.Update-1.0.6.zip, SHA-256 `24A30FD94967EE32B4D22C1DE0BA35782EA72CC118F5AC69B6846E313C659D44`.
- All 48 executable script/manifest/format/assembly files have valid Authenticode signatures with Lenovo as organization. Pinned archive and signatures checked before import. No Install-Module, package-provider acquisition, global module installation or vendor policy changes.
- Actual isolated module import in Windows PowerShell 5.1 succeeded, version 1.0.6 and twelve exported commands. InspectOnly ran on the development VM, without scanning Lenovo hardware or installing updates. Import is not a Lenovo applicability pilot.
- `app/tools/Test-MTLenovoProvider.ps1`: **90 checks passed** under Windows PowerShell 5.1. Covers BIOS/firmware including misleading utility titles, unknown categories, strict applicability/installed/unattended flags, unknown/forced reboots, unsafe IDs/work paths, missing target version, incomplete empty scan, DMT report shape and all language keys. No vendor scan or installation by these tests.
- `app/tools/Test-MTLenovoDmtContract.ps1`: compiled/read the actual DMT MaintenanceReviewReader with the project's nullable/implicit-using context. Generated MT BIOS and ME firmware fixtures produce both DMT attention findings. No DMT files/build outputs changed. A preliminary isolated compilation omitted project settings and failed; the corrected harness uses the same source unchanged.
- Shared OEM/GPU outcome regressions passed, including mocked actual Dell workflow outcomes. General MT41 regressions **139 passed**, including the public MSI identity fixture. Foundation **0 errors / 0 warnings**. Tests ran from a disposable source copy under C:\Temp. An initial Foundation failure for missing UTF-8 BOM in new PowerShell source was corrected before the passing run.
- Standalone pilot handoff parses under Windows PowerShell 5.1 and Defender custom scan explicitly reports **no threats**, exit 0, without exclusions or protection changes.

## Real ThinkPad pilot — pending user execution

Self-contained script: `dist/MaintenanceToolkit-Lenovo-Pilot-20261103-153859.ps1`.

SHA-256: `F0A2F15FA2173ACF7091A434BDCD78EA4514F7CF196FEB13DC25B456DA31DD8D`.

Generated reproducibly from the provider/worker and `tools/Start-MTLenovoDetectionPilot.ps1` using `tools/New-MTLenovoPilotBundle.ps1`. The handoff contains plain script source, not an encoded command. Transfer only this file to the domain PC's C:\Temp; no RDP/file placement on the Lenovo is required.

From an elevated PowerShell on the domain PC:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Temp\MaintenanceToolkit-Lenovo-Pilot-20261103-153859.ps1" -ComputerName <Lenovo-hostname>
```

The controller uses administrative SMB plus Task Scheduler COM/RPC, not WinRM. It creates a unique protected C:\Temp work directory and one no-trigger on-demand SYSTEM task on the target; verifies copied source hashes; downloads/pins/verifies the official module there; discovers only; reads existing restore points without creating/enabling them; returns explicit scalar/array fields. No System Update launch, install/download-installer action, BIOS application or reboot. Applicability discovery may download signed external detection components and execute Lenovo's applicability checks; this is not a zero-network or zero-process inventory.

It shows elapsed time, waits for task completion, and removes only its exact owned task via COM DeleteTask (no unsupported DCOM Confirm argument). Results/logs are consolidated into one uniquely named private evidence ZIP under C:\Temp on the domain PC. Completed remote work and duplicate local result/input directories are removed after evidence preservation; uncertain running/no-result cases are retained with exact paths/errors. The bounded JSON is copied with Set-Clipboard and returned with Get-Clipboard. Do not publish raw vendor logs containing machine identifiers.

The controller has local AST/parse checks and source review, not a real domain RPC/SMB execution result. A task/connection/policy failure must be returned honestly and does not establish no available updates. The two known GUI firmware updates are not a substitute for a later actual driver/application installation case.

## Remaining before installation

1. Real SYSTEM discovery on the ThinkPad, compare BIOS/ME package IDs/versions with the visible vendor list, inspect warnings and restore-point query.
2. Resolve vendor installation history: Install-LnvUpdate unconditionally targets ProgramData history; no alternate history path is exposed. Do not write outside the user's filesystem scope, patch vendor code or redirect ProgramData silently. Agree the operational history location before actual application.
3. Implement/validate application behind the existing verified restore-point gate, strict unattended/non-firmware/reboot policy, per-package native results and a post-scan. No automatic restart and no success inferred from exit 0 alone. An eligible driver/application hardware case is still needed.
4. Validate the common HP/Dell/Lenovo policy and live DMT presentation before any future release; existing HP/Dell firmware behaviour is not changed or certified by this detection-only checkpoint. Next published version must advance beyond 4.1.3 and repeat the final signed MSI/ZIP VM gates.

## Resources and cleanup

Development work: `C:\Temp\MaintenanceToolkit-Lenovo-Development-20261103-150917`, pointer `C:\Temp\MaintenanceToolkit-current-lenovo.txt`. It holds the pinned official ZIP, original inspected vendor source, inspect-import fixture, source-test copy, signature inventory and test logs. Sufficient results are recorded here. Superseded private handoff scripts 152020, 152105, 152220 and 152316 were removed from dist; only the final 153859 handoff is retained for the pending hardware test. Older blocked cleanup targets were not retried. No new permanent tasks on the development VM.

Automatic approval review rejected removal of the completed `test-source` and `import-test` subdirectories (`blocked by policy`). Both remain under the development work root; no retry or alternative deletion mechanism was used. The original vendor source/cache remains useful for the open provider/application audit.

## Italiano

Provider locale solo rilevamento pronto per la prima prova SYSTEM sul ThinkPad: 90 controlli Lenovo, 139 regressioni, Foundation senza errori/avvisi, import reale del modulo ufficiale firmato e prova del lettore DMT superati. Non è ancora una prova reale sul Lenovo né un aggiornamento driver riuscito. Lo script unico si esegue dal PC di dominio, non richiede WinRM o RDP, usa solo C:\Temp, raccoglie un archivio unico e restituisce il riepilogo negli appunti. Nessuna installazione o riavvio; pacchetti pubblicati 4.1.3 immutati. Sviluppo locale non committato né pubblicato.

## Subsequent real hardware result — 4 November 2026

The user-executed official-provider SYSTEM detection completed successfully on the ThinkPad: 28 packages evaluated, two firmware candidates, 18 installed and eight not applicable, zero warnings. Actual returned OEM data passes the existing DMT reader contract. No eligible driver/application installation case; restore-point creation and live DMT UI remain separate acceptance. [Full evidence and limits](MT-OEM-LENOVO-SYSTEM-PILOT-20261104.md).

The separately authorized 4 November 10:16 SYSTEM pilot created and verified a new restore point, sequence 1; no frequency override, updates or reboot. Ledger records task/work cleanup. Hardware cases available on this device are complete; actual driver/application application remains unimplemented/unverified. See the hardware report for exact evidence and residual scope.
