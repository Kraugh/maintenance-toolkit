# MT 4.1.3 — Defender investigation, 3 November 2026

## Scope and observed trigger

Read-only Defender history/event review and static scans of public release copies; no replay of the flagged commands, restoration, exclusion addition, protection changes, package rebuild or installation.

Two detections at 14:51:47 and 14:52:02 Europe/Rome: `Trojan:Win32/FileFix.HHG!MTB`, threat ID 2147950448, security intelligence 1.463.104.0, engine 1.1.26100.4, platform 4.18.26100.4. Resources are exclusively `CmdLine:` referring to the Codex bundled PowerShell process with the inline hosting verification command. Defender events 1116/1117 report successful removal/action error 0; threat state inactive and DidThreatExecute false. No file/container resource identifies an MT package or runtime file.

The command text combined archive extraction, downloads, hash/signature checks and local script/report generation. Its intended purpose was release-hosting verification. The logs do not expose the matching signature rule or offending substring: they establish command-line detection, not the exact internal cause. No controlled replay or fragment testing was attempted. A false positive is plausible but not confirmed by Microsoft. The command-line blocks were initially misinterpreted as execution access errors; the agent should have investigated before retrying a different form.

## Separate examination of published files

- All nine v4.1.3 release assets freshly downloaded through GitHub CLI into `C:\Temp\MaintenanceToolkit-Defender-20261103-145611`; each SHA-256 matches the GitHub asset digest. MSI/ZIP/web bundle also match the previously frozen local hashes.
- Runtime ZIP and full website ZIP extracted as data only under `scan-inputs`. A copy of the Codex bundled pwsh.exe was included; its Authenticode signature is valid, signer Microsoft Corporation. Launcher/MSI signatures remain valid. Signature validity and matching hashes do not independently prove absence of malware.
- Native Defender custom scan: `MpCmdRun.exe -Scan -ScanType 3 -File <scan-inputs>`, platform 4.18.26100.4, no weakening options. Output explicitly states **found no threats**; exit code 0. No new threat detections after the scan. The conclusion uses both the output and detection history, since exit 0 alone can also mean successful remediation.
- Inputs include all nine public assets, unpacked runtime scripts/resources, unpacked public web content, and the bundled PowerShell binary. No downloaded script or application was executed. MSI coverage is the native scanner's package parsing, not a new installer execution.
- Archive/script scanning and real-time antivirus remained enabled. Elevated read-only Get-MpPreference returned zero path, extension and process exclusions. A non-elevated CheckExclusion call was denied; it did not change policy. A preliminary elevated script wrapper produced no result and is not counted as scan evidence; the successful scan was the direct native scanner invocation.

## Conclusion and limits

Available evidence confines this incident to the two hosting-verification command lines. The published packages and extracted content produced no Defender detections with the stated engine/intelligence, and no package hash changed. This is not a universal guarantee or a Microsoft false-positive adjudication; pinpointing the internal rule would require vendor analysis. The agent made no manual sample/private-log submission; existing Defender cloud settings were not changed.

Public MSI SHA-256: `3AD22E0D13BEB860966B44360CE0076C5043E8EE9887202C5100628C7A47A0F5`.

Public ZIP SHA-256: `D71ED50EB7A88068F00392B644F6FA084D9397B2CD0F94B79DB39AA0D05F65EE`.

Web ZIP SHA-256: `63FAA305268B159A370361AC81EEAD7DEF028BE89DED8DA30E34167D2504D529`.

Temporary investigation root: `C:\Temp\MaintenanceToolkit-Defender-20261103-145611`; pointer `C:\Temp\MaintenanceToolkit-current-defender.txt`. Sufficient anonymized evidence is preserved here before cleanup; copies and local scan logs are disposable. The previous hosting-check paths were already blocked from cleanup and were not retried.

Cleanup of this new investigation root/pointer was also rejected by automatic approval review (`blocked by policy`); both remain. No alternate deletion mechanism or retry was used. This report is a local uncommitted document; no new release or public package modification.

## Italiano

I due rilevamenti riguardano le righe di comando della verifica hosting, senza riferimenti a file MSI/ZIP/runtime come risorse infette. I nove asset pubblicati riscaricati hanno hash corretti; la scansione Defender di pacchetti, ZIP estratti e PowerShell incluso non ha trovato minacce. Protezioni attive e nessuna esclusione configurata. L'esatta regola interna non è ricavabile dai log: possibile falso positivo, non confermato dal produttore. Nessuna modifica ai pacchetti pubblicati o alle protezioni.

Reference: [Microsoft MpCmdRun documentation](https://learn.microsoft.com/en-us/defender-endpoint/command-line-arguments-microsoft-defender-antivirus).
