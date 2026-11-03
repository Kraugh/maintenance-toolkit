# MT 4.1.3 — release preparation

## Scope / Ambito

On 3 November 2026 the user authorized a new patch release, at least 4.1.3, packaging the already committed G/P simplification before completing OEM work. Latest public release checked: v4.1.2. Source baseline: `bfec482`, with G/P implementation in `7f79830`. No new OEM implementation, firmware policy, DMT contract, stable-feed deployment or change to published 4.1.2 bytes is part of this patch preparation.

G asks one localized Yes/No question. P create/modify asks execution mode, frequency and required times/weekdays; full maintenance is the Enter default. Missed runs, battery and network conditions are enabled without the previous questionnaire; existing JSON destinations remain. G/P stay hidden for GPO management and typed hidden commands are rejected. Policy, explicit ownership, safe paths and foreign-task safeguards remain; task removal still requires confirmation.

User authorizes MT/DMT repository writes and canonical build outputs; temporary files must remain in `C:\Temp`. Downloads and unused C:\Temp work files are to be cleaned at phase completion after preserving required evidence. No corporate identifiers or private snapshots belong in public reports.

## Verified preparation checkpoint

- Windows PowerShell 5.1 source regressions: 137 checks passed on the baseline; **139 checks passed** after adding real public 4.1.2 MSI identity validation against the 4.1.3 preparation source. Task/preference mutations in the regression suite are mocked or isolated fixtures; no installed task/consent or maintenance changed.
- Foundation baseline and 4.1.3 preparation source: **0 errors / 0 warnings**. These are source checks, not installation results.
- Tests used a tracked-source copy under C:\Temp, with TEMP/TMP redirected there; disposable test fixtures were removed by the suite. Pre-existing untracked Dell/Lenovo diagnostics are preserved separately, excluded from the release changes and excluded by the canonical runtime package lists.
- Existing native launcher is unchanged from public 4.1.2, SHA-256 `23433D08EDB7B08D29386BC8A7A35E083AB48A13357E0197DA1DA88CE9B89234`, with valid Authenticode signer `B5228D5E9A1CB84C10838146C10CA6C490C1A571`. The canonical ZIP procedure supports reusing it with `-UseExistingLauncher`; reusing these identical signed bytes does not imply a fresh launcher signature.
- Version-bearing runtime/config/read-me/about/changelog/detection sources are being aligned to 4.1.3. Source detection metadata is not deployment of the live stable API.

## Gates still open — do not publish yet

- Current hosting-source review completed: user supplied new Downloads software.zip/api.zip on 3 November. They identify deployed 4.1.2, authenticated sequence 7; eighteen relevant MT/index pages reviewed and prepared for 4.1.3, including simplified G/P and corrected power/network defaults. Unrelated project files remain byte-identical. Old TGZ inputs identify 4.1.1 and were not used as current evidence. Final checksum fields and authenticated API artifacts staged; complete web ZIP validated (83 files, no missing relative links). No website deployment or gate waiver applied.
- Current restorable Hyper-V checkpoint confirmed available by the user before installation tests.
- Final MSI/ZIP built and authenticated; signed metadata sequence 8. Frozen SHA-256 inventory and passing real VM results: [4.1.3 verification](MT-4.1.3-RELEASE-VERIFICATION.md).
- Mandatory real VM installation gate passed: fresh MSI/ZIP and upgrade from public 4.1.2; four packaged SelfTests exit 0, five native MSI operations exit 0; preservation, ZIP locked-file recovery, signed tamper rejection and single resume/replay checks passed. Windows 11 / Windows PowerShell 5.1 only, exception file absent; no maintenance or reboot. Authorized ZIP root/state and fresh MSI fixture removed.
- Source and publication review: only the release files committed; no unrelated diagnostic work included. Publish the exact verified package bytes, verify downloaded public assets and prepare the complete website ZIP. Website upload remains a separate action unless explicitly authorized.
- Europe/Rome publication window: the 16 October waiver was session/date-specific. On 3 November the 09:27 preparation checkpoint was within the prohibited workday interval. Check the actual time immediately before any publication; no generic release authorization overrides the schedule rule.

## Italiano

Release autorizzata per distribuire le semplificazioni G/P già presenti nei sorgenti, con nuovo numero 4.1.3 e pacchetti precedenti immutati. Prove sorgente, firme, pacchetti finali, installazioni MSI/ZIP e confronto con sorgenti hosting attuali sono verificati; pubblicazione GitHub, verifica download pubblici e caricamento sito restano da completare. Nessun risultato del pilota 4.1.2 o della sonda Lenovo viene attribuito alla 4.1.3. Completare e documentare i gate prima di pubblicare; poi riprendere OEM come fase distinta.
