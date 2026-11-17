# Lenovo OEM provider — implementation plan, 3 November 2026

Status: official Lenovo.Client.Update dependency/provider choice explicitly approved on 3 November; local detection implementation/tests in progress, first real hardware pilot pending. MT 4.1.3 is published and unchanged. Related open issue: #25; shared restore-point/Dell acceptance remains #29.

## Evidence and chosen direction to approve

The ThinkPad E15 20RD pilot's current GUI listed BIOS Update Utility and Intel Management Engine Firmware, both firmware, not a driver/application installation case. Earlier intended LIST commands did not control the effective System Update action. Do not reuse that probe as an updater or claim zero applicable packages from launcher exit alone.

Propose Lenovo.Client.Update, pinned initially to documented 1.0.6, from Lenovo's official distribution. The vendor documents Windows 10/11 and PowerShell 5.0+. It exposes separate discovery/save/install commands, object results, custom scratch/log paths and signature verification. Acquisition is a new dependency and must be approved before downloading/importing it. First inspect its actual signed source, dependencies, paths, classification and installer behaviour; documentation is not a pilot result. Do not install modules globally or silently acquire package providers.

## Concrete sequence

1. After approval, retrieve the official pinned ZIP to a unique project/date/Rome-time directory in C:\Temp. Verify provenance, signatures and hash, read source without importing. Audit import side effects, detection executables, cache/log writes, dependencies and reboot behaviour. Keep signature checks enabled. Stop if required tools/dependencies or writes exceed authorization.
2. Implement a separate Lenovo provider behind the existing OEM entry point. Reuse verified restore-point and OEM status helpers. Detect manufacturer/model/OS and supported official tool. Do not edit enterprise System Update policy, scheduler or service configuration to force operation.
3. Normalize discovery results using existing OEM fields: BIOS in biosUpdate, other firmware in updates with existing type/status fields. Firmware/BIOS remain action_required with identifying name/ID/version where available, even if target version is missing. Unknown category/reboot behaviour is blocked and reported. Reuse DMT's existing BIOS and action_required update attention paths; test that both firmware findings are visible before introducing any additional public schema or cross-project contract.
4. Automatic application allows only applicable, unattended driver/application/utility packages with documented controllable reboot behaviour. Verify a current restore point before changes; failure blocks installation. Exclude BIOS, firmware, unknown categories and forced restart/shutdown packages. Stop on pending reboot/uncertain installation state. No automatic reboot, forced termination of an installer, or BIOS/firmware application.
5. Use bounded vendor execution and truthful elapsed progress. Capture per-package native result and pending action, then rescan. Exit 0 or an empty/failed scan is insufficient evidence of installation. Preserve failures, still-applicable packages and reboot requirements in the existing report flow consumed by DMT.
6. Verify locally with Windows PowerShell 5.1 fixtures: classification, signature failures, restore-point refusal, forced reboot exclusion, partial/failed detection, deferred installation, post-scan still applicable, firmware warnings, cleanup. Inspect applicable DMT project instructions before changes; validate existing reader behaviour with BIOS and ME firmware fixtures.
7. Produce one domain-PC orchestration command for the real ThinkPad pilot. It stages only under C:\Temp via the administrative share and uses a unique temporary SYSTEM task where needed. No WinRM assumption. Report output must be bounded, saved first, then Set-Clipboard and Get-Clipboard. Read-only discovery first; no installation enabled until the selected packages and restore/reboot conditions are validated. Task removed and exact file ledger returned. Do not bypass Defender if anything is flagged.
8. Pilot actual driver/application application only if an eligible package exists. The two known firmware packages cannot substitute for that test. If none exists, report discovery/classification as passed and actual installation as unverified; seek another suitable Lenovo or a separately authorized test fixture. No manual driver removal/downgrade to manufacture a test.
9. Consolidate sufficient anonymized evidence in the repository, update IT/EN documentation and all runtime language resources needed, clean exact temporary paths after review. Future release number must be above 4.1.3 and must pass final signed MSI/ZIP VM gates before publication. No new release/version/feed changes during this provider development.

## Dependency authorization — approved

Approved by the user on 3 November: downloading/auditing and, after trust/path checks, temporarily importing the official Lenovo.Client.Update module in C:\Temp for provider development and a detection-only ThinkPad pilot. This does not authorize automatic BIOS/firmware installation, global module installation, additional dependencies or arbitrary filesystem output.

## Official references

- [Module requirements/version history](https://docs.lenovocdrt.com/guides/lcu/)
- [Official/manual installation](https://docs.lenovocdrt.com/guides/lcu/getting-started/installation/)
- [Discovery and scratch/log paths](https://docs.lenovocdrt.com/guides/lcu/functions/get-lnvupdate/)
- [Installation results and pending actions](https://docs.lenovocdrt.com/guides/lcu/functions/install-lnvupdate/)
- [System Update CLI and policy behaviour](https://docs.lenovocdrt.com/guides/sus/su_dg/su_dg_ch5/)

## Italiano

Obiettivo: provider Lenovo integrato in MT, driver/utility automatici dopo punto di ripristino verificato; BIOS e firmware soltanto segnalati in DMT, nessun riavvio automatico. Prima scelta da approvare: modulo ufficiale Lenovo.Client.Update, scaricato e verificato senza installazione globale, temporanei solo C:\Temp. Sviluppo e test locali, poi un unico comando dal PC di dominio per la prova sotto SYSTEM sul ThinkPad. I due firmware già osservati validano classificazione/avvisi, non un'installazione driver. Pacchetti pubblicati 4.1.3 immutati.
