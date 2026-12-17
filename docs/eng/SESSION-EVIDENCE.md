# Session evidence and hardware — local development

Implemented on the development branch only; public 4.1.3 packages/feed are unchanged. Keep Inventory enabled: a normal MT session finalizes its snapshot with every module's selection/result/reason/duration/reboot indication. Requested-but-skipped WinGet is incomplete coverage; not selected is distinct from failure. Without Inventory, local execution.json is retained but no hardware identity/snapshot is fabricated for DMT.

Reuse `-InventoryShare "\\server\MT"`; prefer UNC because M: may not exist under SYSTEM. Within MT sessions, initial remote publication is deferred until results are finalized. Final publication uses a separate worker bounded to 15 seconds. Failure warns and preserves local evidence. No permanent retry queue is implemented; a stalled SMB copy may leave an ignored `.partial` file. No production share is changed by local tests.

`[Reporting] IncludeSessionLogs=1` attaches at most twelve approved text logs, each limited to its final 64 KiB. Set 0 to disable log attachments. Truncation, redaction, read failures and search limits are explicit. Recognizable credentials/recovery material are removed, without promising that every vendor secret can be recognized: protect the share and do not publish raw fleet reports. Original logs keep existing local retention; embedded attachments follow DMT snapshot retention, with no separate time-based purge.

Hardware reuses CPU/RAM/disks and adds available SMBIOS slots, Windows storage health/reliability and seven days of WHEA/storage event metadata. Missing SMART/NVMe/RAID/VM data remains unknown; reported slots do not certify serviceability. No stress/SMART self-test, repair or driver installation.

Update DMT to the [Schema 1.1 reader](../INVENTORY-SCHEMA-1.1.md) first. Its computer detail shows execution/logs, source-aware hardware findings and configuration differences. Historical native error text does not override final structured results.

Synthetic preview: run `tools/New-MTTelemetryDemo.ps1`, then DMT `scripts/Start-DmtTelemetryPreview.ps1 -DemoRoot <printed root>`. This uses a separate C:\Temp database and localhost only. Ctrl+C stops it. Keep the printed synthetic directory until review ends, then remove only that directory. No signing, installer, service or production data is involved.
