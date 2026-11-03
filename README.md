<p align="center">
  <img src="https://www.kraugh.it/software/maintenance-toolkit/images/papera.png" alt="Maintenance Toolkit" width="180">
</p>

# Maintenance Toolkit 4.1.2

Maintenance Toolkit is a free and open-source PowerShell toolkit for Windows
maintenance, diagnostics and technical reporting.

**Release package:** 4.1.3. Publication status and downloads: [GitHub Releases](https://github.com/Kraugh/maintenance-toolkit/releases).

Package date: 3 November 2026. The website update manifest is deployed separately; GitHub Releases is authoritative for the downloadable version.

Version 4.0.6 adds machine-local Winget exceptions, inheriting SYSTEM Winget discovery and final Dell outcome verification from 4.0.5. Guarded Dell/HP OEM updates, verified restore points, advisory-only NVIDIA checks and no automatic restart remain in place.

Maintenance Toolkit 4.0 introduces a multilingual application core, integrated
Network Diagnostics, automatic health rules, Advanced VPN Diagnostics,
technical network reports, a native Windows launcher and Authenticode code
signing, while retaining the validated maintenance modules from the 3.7.x line.

## 4.1.3 simpler automatic updates and scheduling

G asks one Yes/No question; return to G to change the choice. P create/modify asks only mode, frequency and necessary times/weekdays, with full maintenance as the default. Missed-run recovery, battery execution and network availability are enabled without further questions; an existing JSON destination is preserved. G/P are hidden under GPO management, and policy/ownership protections remain enforced. Task removal still requires confirmation. This patch does not add Lenovo OEM support or change BIOS/reboot policy.

## 4.1.2 installation detection fix

An unrelated malformed uninstall location no longer blocks MSI/ZIP detection on Windows PowerShell 5.1. Malformed MT registrations still block installation. Affected 4.1.1 installations require a verified manual MSI/ZIP upgrade. Package read-me, runtime channel and local detection metadata identify 4.1.2 consistently. See [upgrade instructions](docs/eng/UPGRADING-MT.md) / [istruzioni di aggiornamento](docs/ita/AGGIORNAMENTO-MT.md). Final package results are recorded separately in the repository; local candidates are not public releases.

## 4.1.1 hosting compatibility patch

The updater now sends a product-only User-Agent required by the hosting service. **4.1.0 has been withdrawn from public releases; use the verified current release.** The normal initial path is a manual upgrade from 4.0.6 with verified MSI/ZIP. Historical 4.1.0 test copies can receive HTTP 403 and also require a manual upgrade; their original assets/tag are preserved privately as a draft/source history. See [patch verification](project/MT-4.1.1-RELEASE-VERIFICATION.md) and [issue closure review](project/ISSUE-REVIEW-20261015.md).

## MT 4.1 updates and scheduling

V checks and offers confirmed MT updates for explicitly standalone installations. G controls management and protected automatic-update opt-in (default off). GPO/unknown management detect/report only. P configures SYSTEM schedules for maintenance (suggested), analysis or update detection; H selects the language. Automatic updates run before opted-in scheduled maintenance/analysis and resume it once, without another updater task or automatic reboot.

The first upgrade from 4.0.6 is manual: [English instructions](docs/eng/UPGRADING-MT.md) / [istruzioni italiane](docs/ita/AGGIORNAMENTO-MT.md). Signed update-v1 metadata authenticates download hashes and the ZIP payload catalog; version.json remains detection-only.

## Main features

- connectivity checks;
- hardware and software inventory;
- application updates through Winget;
- Microsoft Update;
- Microsoft Defender updates;
- restore point creation;
- DISM and SFC diagnostic/repair actions;
- disk health information;
- optional TEMP and Windows component cleanup;
- Network Diagnostics with topology, route, gateway, DNS, DHCP, APIPA, MTU,
  interface metric and link-speed analysis;
- automatic network-health rules with severity summaries;
- Advanced VPN Diagnostics for active tunnel addresses, DNS, routes,
  split/full-tunnel classification and common VPN technologies;
- TXT technical network reports with correlated JSON topology and rule data;
- optional Ookla Speedtest CLI integration;
- per-computer session logs and summaries;
- validated Italian/English localization foundation; Swedish compatibility resources;
- native `MaintenanceToolkit.exe` launcher;
- Authenticode digital signature with trusted timestamp;
- automatic prevention of system sleep while Maintenance Toolkit is running,
  without forcing the display to remain on.
- guarded Dell and HP OEM updates with separate BIOS handling, mandatory
  restore-point verification and no automatic reboot.

## Download

Download the current stable release from the GitHub **Releases** page:

**Maintenance Toolkit 4.1.2**

Two official distribution formats are available:

- `MaintenanceToolkit-4_1_1.zip` — portable package for manual and field use;
- `MaintenanceToolkit-4_1_1.msi` — signed per-machine Windows x64 installer
  for standalone or centrally managed deployment.

Both artifacts are accompanied by distinct checksum files: `MaintenanceToolkit-4_1_1-msi.sha256` and `MaintenanceToolkit-4_1_1-zip.sha256`. The MSI is digitally
signed and timestamped and supports silent installation. For Active Directory
and Group Policy deployment, use `CREATE_TASK=0` and let Group Policy own the
Scheduled Task and runtime arguments. See the
[Enterprise MSI/GPO deployment guide](docs/enterprise/MSI-GPO-DEPLOYMENT.md).

Release packages contain the runtime and selected validation scripts under app/tools. Repository build tools, project notes, generated logs/reports and optional third-party executables are not bundled.

## First run

### Portable ZIP

1. Download `MaintenanceToolkit-4_1_1.zip` from the official GitHub release.
2. Verify the SHA-256 checksum and signed payload catalog, including scripts/resources; verify the expected publisher and launcher signature before execution.
3. If Windows marks the downloaded ZIP as coming from the Internet, verify that
   it came from the official project release and use **Properties → Unblock**
   on the ZIP before extracting it.
4. Extract the complete archive.
5. Run `MaintenanceToolkit.exe`.
6. Accept the administrative elevation request.

### MSI installer

For a normal per-machine installation, run
`MaintenanceToolkit-4_1_1.msi` with administrative privileges. Silent and
centrally managed deployment options are documented in the
[Enterprise MSI/GPO deployment guide](docs/enterprise/MSI-GPO-DEPLOYMENT.md).

`MaintenanceToolkit.exe` is digitally signed with an Authenticode code-signing
certificate issued by Certum and includes a trusted RFC 3161 timestamp.

`Avvia_Manutenzione.bat` remains available as a compatibility fallback for
environments in which application-control or endpoint-security policies prevent
the native launcher from running.

> Do not launch individual scripts from `app/modules` directly.

### Windows Smart App Control / Mark of the Web

On some Windows 11 systems, files extracted from an Internet-downloaded ZIP may
still be affected by Smart App Control, Mark of the Web or other Windows
security controls.

Do **not** disable Smart App Control globally. If you downloaded the archive
from the official project release and have verified its origin, unblock the ZIP
before extracting it. From PowerShell you may also use:

```powershell
Unblock-File .\MaintenanceToolkit-4_1_1.zip
```

Then extract the archive again.

## Conservative defaults

Potentially invasive operations remain disabled by default, including:

- automatic restore point creation;
- DISM RestoreHealth;
- SFC Scannow;
- driver installation through Microsoft Update;
- TEMP cleanup;
- Windows component cleanup.

No module intentionally reboots the computer automatically.

## Network Diagnostics

From the MT4 network submenu:

- `N1` — Quick Diagnosis;
- `N2` — Technical Report;
- `N3` — Quick Diagnosis + optional SpeedTest;
- `N4` — Technical Report + optional SpeedTest.

Reports are written under `reports/`. SpeedTest support is optional: place the
Ookla CLI executable at `external\speedtest.exe` or make it available in
`PATH`. Maintenance Toolkit does not download or bundle SpeedTest.

## Logs

Operational logs are kept under:

```text
logs/
└── COMPUTER-NAME/
    └── YYYYMMDD-HHMMSS_COMPUTER-NAME/
```

Generated Network Diagnostics reports are intentionally separated under
`reports/`.

The final session summary is normally available as:

```text
logs\COMPUTER-NAME\YYYYMMDD-HHMMSS_COMPUTER-NAME\riepilogo.txt
```

Read the summary first to distinguish successful modules, warnings, skipped
operations and errors; use the detailed logs and reports when more context is
needed.

## Command-line options

The signed launcher forwards command-line arguments to the PowerShell runtime.

| Option | Purpose |
|---|---|
| `-RunAll` | Run the automatic modules enabled under `[Modules]` in `config\MaintenanceToolkit.ini`, then exit. |
| `-Only <Key>` | Run only the specified module key, then exit. |
| `-SelfTest` | Run the built-in Toolkit self-test and exit. |
| `-CheckUpdates` | Check the public update manifest and exit. |
| `-Language auto|en-US|it-IT|fr-FR|es-ES|de-DE|zh-CN|ja-JP` | Override automatic language selection for the current run. |

Valid module keys for `-Only` are `Connectivity`, `Inventory`,
`NetworkReport`, `RestorePoint`, `Winget`, `MicrosoftUpdate`, `Defender`,
`OEM`, `DISM`, `SFC`, `DiskHealth`, `TempCleanup` and `ComponentCleanup`.

Examples:

```powershell
.\MaintenanceToolkit.exe -RunAll
.\MaintenanceToolkit.exe -Only Connectivity
.\MaintenanceToolkit.exe -SelfTest
.\MaintenanceToolkit.exe -CheckUpdates
.\MaintenanceToolkit.exe -Language en-US
```

For `-RunAll`, `-Only` and `-SelfTest`, exit code `0` means no warnings/errors,
`20` means warnings without errors, and `1` means one or more errors.
`-CheckUpdates` returns `10` when an update is available, `0` when no update is
available, and `20` if the update check itself cannot be completed normally.

For unattended execution and Task Scheduler, see the
[System Administrator Guide](docs/eng/System-Administrator-Guide.md).

For vendor-update safety, the required System Restore GPO and pilot procedure,
see [OEM updates](docs/eng/OEM-UPDATES.md).

## Languages

GitHub and website documentation are published in **Italian and English only**. The 4.1 Languages menu offers English, Italian, French, Spanish, German, Simplified Chinese and Japanese. The five new translations cover the menu and 4.1 workflows; historical diagnostics may fall back to English. The five additional languages have partial coverage; seven complete translations are not claimed. See [coverage and fallback](docs/LOCALIZATION.md) and [prepared bilingual announcement](docs/PUBLICATION-NOTES-4.1.md).

## Release validation

4.1.1 final preparation follows 117 regression checks and private R04/4.0.9006 Windows 11/PowerShell 5.1 pilots for MSI/ZIP application, controlled recovery, one-time resume and SYSTEM/loopback UNC. Windows 10 testing was explicitly waived. Corporate SMB authorization and live selective Winget installation remain environment-specific/unverified. See [pilot evidence](project/MT-4.1-VM-PILOT-20261015.md) and [release verification](project/MT-4.1-RELEASE-VERIFICATION.md).

4.0.6: regression tests and Foundation autotest passed on Windows PowerShell 5.1. Read-only SYSTEM diagnostics verified policy access and all eight excluded IDs on a pilot. The final ZIP passed filename, documentation, hash, signature and SelfTest checks; the only SelfTest warning was the non-elevated session. Launcher and MSI signatures/timestamps were verified. The user reported a remote MSI upgrade under SYSTEM completed with exit code 0: version 4.0.6 was verified, the eight-exception file was unchanged and GPO task configuration was preserved. A live selective Winget pass remains unverified. The installation/uninstall tests performed for 4.0.4 remain historical evidence, separate from this 4.0.6 upgrade test.

The 4.0 release line has been exercised on:

- Windows 11 physical hardware;
- Windows 10 22H2 with Windows PowerShell 5.1;
- a Windows 11 Hyper-V guest;
- physical Ethernet and Wi-Fi interfaces;
- systems with no active VPN;
- OpenVPN DCO and FortiClient VPN scenarios;
- Network Quick Diagnosis and Technical Report workflows.

The native launcher is digitally signed and the final release executable has
been verified against the Windows Authenticode trust chain.

Long-running maintenance operations inhibit system sleep while Maintenance
Toolkit is active. The display is still allowed to turn off normally.

## Self-test and update check

The main menu provides Toolkit self-test and update-check functions.

Development/Foundation validation can be run with:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
    -File .\app\tools\Invoke-MT4FoundationAutotest.ps1
```

The public update endpoint advertises the stable release channel. Pre-release
builds, when available, remain opt-in through GitHub Releases.

## Documentation

- [Italian documentation](docs/ita/README.md)
- [Italian technical guide](docs/ita/manuale-tecnico.md)
- [English field technician guide](docs/eng/field-technician-guide.md)
- [English system administrator guide](docs/eng/System-Administrator-Guide.md)
- [English OEM update guide](docs/eng/OEM-UPDATES.md)
- [Italian OEM update guide](docs/ita/AGGIORNAMENTI-OEM.md)
- [Local Winget exceptions (English)](docs/eng/WINGET-EXCEPTIONS.md)
- [Eccezioni Winget locali (italiano)](docs/ita/ECCEZIONI-WINGET.md)
- [Enterprise MSI/GPO deployment guide](docs/enterprise/MSI-GPO-DEPLOYMENT.md)
- [Guida enterprise MSI/GPO in italiano](docs/enterprise/MSI-GPO-DEPLOYMENT.it.md)
- [Enterprise diagnostic commands](docs/enterprise/DIAGNOSTIC-COMMANDS.md)
- [Changelog](docs/CHANGELOG.md)
- [About](docs/ABOUT.txt)
- [Contributing](CONTRIBUTING.md)

Development history and architecture notes are under `project/`.

## License

Maintenance Toolkit is distributed under the **MIT License**.

See [LICENSE](LICENSE).

The software is provided as-is, without warranty. Test it before using it on
critical or centrally managed systems and follow your organization's policies.

## Author

**Luca Miselli**  
<https://www.kraugh.it>

Developed with the indispensable help of a very patient Rubber Duck.

## 4.0.5 patch

Winget discovery validates the PATH command and falls back to Microsoft-signed App Installer executables in WindowsApps, including under SYSTEM. Dell apply.outcome now reflects the post-installation verification, remaining updates, deferral, restart or verification failure. Build output paths remain unchanged.

## 4.0.6: local Winget exceptions

Optional machine-local exception policy; see [English guide](docs/eng/WINGET-EXCEPTIONS.md) and [guida italiana](docs/ita/ECCEZIONI-WINGET.md). No Windows Update or OEM exclusions are implemented.
