# Lenovo official-provider SYSTEM pilot — 4 November 2026

## Evidence

User-executed domain-PC orchestration; agent inspected the returned ZIP directly in memory. Archive SHA-256 independently verified: `3C8DF3C209449066AB001D6BF92E8CA38060AE98DA19F38EE6C593AFCBB263D6`. It contains result.json, summary.json and the Lenovo detailed log. No corporate hostname, domain or account identifiers are reproduced here.

Device model 20RD001FIX (ThinkPad E15 family from the earlier user inventory). Recorded worker SID `S-1-5-18`, Windows PowerShell 5.1.26100.9818, OS version 10.0.26300.0. Run 09:35:03–09:35:32 Europe/Rome. Official Lenovo.Client.Update 1.0.6, pinned ZIP hash `24A30FD94967EE32B4D22C1DE0BA35782EA72CC118F5AC69B6846E313C659D44`; worker records 48 signed resources verified before import.

## Verified observations

- Complete scan, zero warnings. Native detailed log: 28/28 package definitions evaluated, 2 needed, 18 already installed, 8 not applicable; detection phase 18.8 seconds.
- BIOS `r16uj28w`: installed `R16ET44W (1.30 )`, target `1.31`. Type BIOS, manual review, automatic-install eligibility false. The private candidate summary omitted currentVersion, but the actual OEM biosUpdate report correctly contains the installed version. Development source now also fills the candidate summary baseline.
- ME firmware `r16mu08w`: target `14.1.74.2355`, current version unknown. The vendor log explicitly says the package has no DetectInstall section. Treat this as a firmware candidate/manual investigation, not independently confirmed absence of that installed version. It is excluded from automatic installation.
- Both have vendor reboot type 1 (forced reboot behaviour), independently excluding them from unattended application. Merely detecting them does not mean a reboot is currently pending.
- Restore-point query completed, zero completed points within the last 24 hours; no point creation requested. This does not establish that no older points exist or that creation is broken.
- No System Update policy key observed by this probe. This is not effective GPO/RSoP/MDM certification and does not establish standalone management for MT.
- No maintenance, update installation or reboot requested. Controller records temporary task removal, remote work-directory removal and duplicate local-directory removal. These are returned execution/ledger results, not a fresh independent remote filesystem inspection by the agent.

## DMT and remaining acceptance

The agent fed the actual returned OEM object into the current unmodified DMT MaintenanceReviewReader, compiled with its project settings. It emits BIOS and ME firmware attention findings with the actual target versions. This validates the reader contract; it does not prove a live DMT database import or rendered UI on the user's deployment.

The read-only official-provider hardware pilot passes. Actual Lenovo driver/application installation remains unverified because no eligible driver/application is pending on this device. Do not downgrade/uninstall a working driver or install firmware merely to manufacture that case. No automatic installation has been enabled in the local provider.

The next hardware test was explicitly authorized by the user, including enabling System Protection on C: if needed and the snapshot's normal Windows-managed storage outside C:\Temp. The existing MT Get-MTVerifiedRestorePoint implementation was exercised under SYSTEM; results follow.

Prepared self-contained handoff: `dist/MaintenanceToolkit-Lenovo-Pilot-20261104-094009.ps1`, SHA-256 `541C4A02790FE3968B7C32D9B7DBFD0C76151EA4B1ADD51B5BE76DBD2D5D0CDC`. Requires the explicit `-VerifyRestorePoint` switch; default remains detection only. Four restore-point functions are copied verbatim from the current MT helper by the bundle generator. Parser check under Windows PowerShell 5.1 and Defender custom scan passed (explicit no threats, exit 0). The existing 90 provider checks still pass. Preparation/scan logs: `C:\Temp\MaintenanceToolkit-Lenovo-RestorePrep-20261104-094009`.

No new release, push, package rebuild, version or stable-feed modification. Preserve the sufficient anonymized report; raw vendor logs remain private. Published MT 4.1.3 is unchanged.

## Restore-point hardware pilot — completed at 10:16

User-executed archive SHA-256 independently matched: `1CD09E4740E3B7265BF683193F67ACC3E3B6D3E40919F8BC4FD6AFEEF579812C`. The agent read result.json and the detailed log directly from the archive without extraction. Recorded execution: 10:15:59–10:16:43 Europe/Rome, SID S-1-5-18, Windows PowerShell 5.1.26100.9818, OS 10.0.26300.0.

- **New restore point created and verified**, sequence 1, native creation timestamp `2026-11-04T10:15:59.669027` (native value carries no explicit offset); `createdNow=true`. Subsequent read-only query finds one completed point within 24 hours.
- `frequencyPolicyChanged=false`; no SystemRestorePointCreationFrequency override. The helper can enable System Protection but the returned report does not establish whether protection was already enabled before this run. Preserve the legitimate Windows restore point/System Protection state; do not classify it as disposable probe data.
- The nested `restorePointReadiness.creationRequested=false` describes the later read-only inventory query. The separate `restorePointVerification.createdNow=true` records actual creation in the explicitly authorized stage. The broad maintenanceExecuted=false flag means the full MT maintenance suite was not run; the requested restore-point change did occur.
- A fresh Lenovo scan again evaluated 28/28 definitions: two firmware candidates, 18 already installed and eight not applicable, zero warnings. BIOS current version now also appears correctly in the private candidate summary. ME installed-version uncertainty remains explicit in the vendor log.
- No driver/application/firmware installation or reboot requested. Returned controller records task removal and remote/duplicate-local work-directory removal. Only the consolidated private evidence ZIP remains on the domain PC according to its ledger.

The shared restore-point gate also passed isolated mocked tests for creation, verification, reuse of a recent verified point and propagation of creation failure (`app/tools/Test-MTOemRestoreGate.ps1`). These fixtures did not change native Windows restore state.

This completes the currently available useful hardware cases on this Lenovo: SYSTEM discovery, firmware exclusion, report generation, native restore-point creation/verification and temporary-resource cleanup. The device has no eligible pending driver/application, so retaining it does not by itself allow a real update installation test. It can be handed over without claiming automatic Lenovo installation certified. Remaining work is implementing/validating driver/application application and postcheck, resolving the official tool's operational history path, a suitable real installation case, and live DMT UI/import acceptance. Existing reader-contract checks pass but do not replace those tests. Do not install BIOS/ME firmware or downgrade a driver to manufacture coverage.

## Italiano

Prove reali SYSTEM superate: rilevamento completo e successiva creazione/verifica del punto di ripristino numero 1, senza cambiare la frequenza di Windows. Task e cartelle temporanee rimossi secondo il ledger restituito; nessun aggiornamento o riavvio. Due firmware esclusi dall'automatismo, nessun driver/applicazione pendente. Il lettore DMT riconosce gli avvisi reali; la UI aziendale non è stata verificata. Il portatile può essere consegnato per quanto riguarda questi test: non serve trattenerlo per un caso di installazione driver che non offre. L'installazione automatica Lenovo non è ancora implementata né certificata.
