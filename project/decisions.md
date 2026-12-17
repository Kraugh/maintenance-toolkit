# Architectural Decisions
## 2026-11-03 — Approved Lenovo.Client.Update provider development

After publishing and verifying 4.1.3, the user explicitly approved downloading, authenticating and temporarily using the official Lenovo.Client.Update module in C:\Temp and developing the Lenovo provider. Pin the audited official 1.0.6 ZIP (SHA-256 24A30FD94967EE32B4D22C1DE0BA35782EA72CC118F5AC69B6846E313C659D44) and verify all 48 signed script/assembly resources before import. No global module installation or changes to System Update policy/tasks. The first hardware pilot is detection only under SYSTEM, orchestrated from the domain PC through SMB and Task Scheduler RPC; all temporary files remain in C:\Temp, names/cleanup recorded and bounded summary copied with Set-Clipboard/Get-Clipboard.

Reuse the existing OEM report contract: biosUpdate and updates with type/status/action_required, consumed by the existing DMT attention reader. No new remote execution channel or public schema is introduced. Eligible automatic driver/application updates remain the goal behind the existing verified restore-point gate; BIOS/firmware are detection/manual warnings only. The first development integration deliberately enables detection only, with a visible pilot warning. The audit found unconditional vendor installation history under ProgramData: actual installation must not be enabled until this conflicts with neither approved filesystem scope nor operational policy, and the hardware pilot/driver case passes. Do not redirect system paths or patch vendor code to evade that constraint. No version, stable-feed, package, commit/push or release changes are authorized by the module approval alone. See [concrete plan and limits](MT-OEM-LENOVO-PLAN.md).

## 2026-11-03 — Package G/P simplification before OEM expansion

The user authorizes the next public patch, numbered at least 4.1.3, to package the existing G/P simplification before completing the multi-vendor OEM/DMT work. This supersedes the October instruction to leave these UI changes unpackaged until a later release; it does not authorize skipping the final signed MSI/ZIP VM installation gate or replacing published bytes. Canonical build procedures/outputs remain; unused temporary work belongs in C:\Temp and is cleaned at phase completion. Repository writes and canonical build outputs are explicitly authorized for MT/DMT. Existing native launcher bytes may be reused through the canonical `-UseExistingLauncher` procedure when source and signature provenance match. Current website sources and a restorable VM checkpoint remain required. Publication time restrictions apply; the old 16 October waiver is not a new general waiver.

Subsequent OEM goal is automatic eligible driver/application updates behind verified restore-point protection, with BIOS/firmware detection and DMT warnings; it is not implemented or certified by this patch. The Lenovo experiment exposed effective INSTALL/scheduler behavior despite an intended LIST request, so that diagnostic path must not be promoted into an updater without a separate verified provider decision and hardware pilot.

This document records important architectural, organizational and editorial
decisions taken during the development of Maintenance Toolkit.

It is not a changelog. It explains why a decision was made.

Existing decisions are not silently rewritten when the project changes.
A later decision may supersede an earlier one while preserving the history.

---

## 2026-07-18 â€” GitHub becomes the official repository

### Decision

GitHub is the official source repository for Maintenance Toolkit.

The local working copy is stored outside Dropbox.

### Reason

Git provides:

- complete version history;
- change tracking;
- easier collaboration;
- safer development workflow;
- issue, tag and release management.

Dropbox may remain a private backup or distribution channel, but it is no
longer the authoritative development repository.

---

## 2026-07-18 â€” Release workflow

### Decision

Development follows this workflow:

```text
Change
â†“
Test
â†“
Review with git diff and git status
â†“
Commit
â†“
Push
â†“
Tag
â†“
GitHub Release
â†“
Distribution ZIP
```

Commits represent the development history.

Tags identify exact software versions.

Releases represent tested versions distributed to users.

A documentation-only change does not require a new software release number.

### Reason

Separating commits, tags and releases makes each change traceable and avoids
creating unnecessary software versions for repository-only modifications.

---

## 2026-07-18 â€” Atomic changes and releases

### Decision

Each bugfix release introduces one clearly identifiable correction whenever
possible.

New features are developed and tested separately from unrelated bugfixes.

### Reason

Small and isolated changes simplify testing, regression analysis and rollback.

---

## 2026-07-18 â€” Project files in the repository root

### Decision

The following project-governance files are stored in the repository root:

- `README.md`
- `LICENSE`
- `CHANGELOG.md`
- `project/roadmap.md`
- `project/backlog.md`
- `project/decisions.md`

User manuals and instructional material are stored in `docs/`.

### Reason

Project status and governance must be immediately visible from the repository
homepage, while manuals belong to a dedicated documentation tree.

---

## 2026-07-18 â€” Separation of roadmap, backlog and changelog

### Decision

Each planned item has one authoritative location:

- `project/backlog.md` contains ideas not yet scheduled;
- `project/roadmap.md` contains approved objectives;
- `CHANGELOG.md` contains completed and released work.

Items should not be duplicated across these files.

### Reason

A single source of truth prevents contradictory lists and makes project status
easier to understand.

---

## 2026-07-18 â€” Documentation language structure

### Decision

User documentation is organized by language:

```text
docs/
â”œâ”€â”€ ita/
â””â”€â”€ eng/
```

Three-letter language identifiers are used.

### Reason

The folder name `it` could be confused with Information Technology.
Using `ita` and `eng` is explicit and avoids ambiguity for the intended
technical audience.

---

## 2026-07-18 â€” Documentation file naming

### Decision

User documentation files use lowercase names separated by hyphens.

Examples:

- `manuale-tecnico.md`
- `manuale-sistemista.md`
- `field-technician-guide.md`
- `system-administrator-guide.md`

Well-known repository files remain uppercase.

### Reason

This convention is readable, predictable and portable across Windows and
case-sensitive operating systems.

---

## 2026-07-18 â€” Documentation conventions

### Decision

Every user document begins with:

- title;
- document version;
- compatible software version;
- last update date;
- table of contents.

Documentation is developed incrementally. A complete outline is created first,
then sections are written and reviewed.

An unfinished section contains:

```markdown
*Da completare.*
```

The following standard callouts are used:

```markdown
> **Nota**
>
> Testo.
```

```markdown
> **Attenzione**
>
> Testo.
```

```markdown
> **Suggerimento**
>
> Testo.
```

### Reason

A consistent editorial style improves readability, simplifies translation and
makes documents easier to maintain.

---

## 2026-07-18 â€” Update checking architecture

### Decision

Maintenance Toolkit will provide a **Cerca aggiornamenti** menu entry.

The first implementation will check the latest available version and offer to
open the official download page. Automatic replacement of local files is
deferred until the manual process is stable.

A small remote manifest hosted on kraugh.it is preferred over hard-coding
release data in the Toolkit.

### Reason

A remote manifest allows version, release date, download location and advisory
messages to change without modifying the local program.

---

## 2026-07-18 â€” Distribution analytics

### Decision

Public download links on kraugh.it may redirect to GitHub release assets while
recording technical download information per version.

The planned private statistics include timestamp, requested version, source IP,
user agent and referrer. Downloads performed for testing by the author must be
identifiable and excludable from aggregate statistics.

### Reason

Version-specific download statistics help evaluate adoption, update continuity
and the effectiveness of documentation and publication channels.
---

## 2026-08-01 â€” Long-running operation status

### Decision

Every long-running operation always displays elapsed time.

When a real progress value is available from the underlying tool, Maintenance
Toolkit may display a progress bar based only on that value.

When real progress is not available, Maintenance Toolkit displays a spinner
instead of an estimated percentage.

The live status is refreshed on the same console line once per second. Periodic
heartbeat entries may still be written to technical logs at a lower frequency.

Maintenance Toolkit never invents percentages or remaining-time estimates.

After 30 minutes, one discreet reminder may suggest notifying anyone waiting for
the user. After one hour, one hydration reminder may be shown.

### Reason

Elapsed time is useful even when completion cannot be predicted. A single live
line keeps the console readable, while honest progress reporting preserves user
trust.


---

## 2026-08-06 â€” MT4 integration baseline

NDP 0.0.19-RC is the immutable network regression baseline. MT4 will integrate its engines as a native domain only after a common bilingual core exists. MT process execution and session logging are retained; NDP localization, profiling, topology, routing, rules and scenario concepts are imported.


---

## 2026-08-06 â€” MT4 compatibility loader

### Decision

`modules/00_common.ps1` becomes a temporary compatibility loader that imports
focused services from `app/core`.

The current module-facing function names remain available during migration.

### Reason

This prevents a simultaneous rewrite of every stable maintenance module while
stopping `00_common.ps1` from becoming the permanent dumping ground for MT4.

New MT4 code must import core services through `Bootstrap.ps1` and must not add
new implementation functions to `modules/00_common.ps1`.


---

## 2026-08-06 â€” Bootstrap core-loading scope

### Decision

`Bootstrap.ps1` loads MT4 core service files at script scope when the bootstrap
itself is dot-sourced.

`Initialize-MT4Foundation` initializes settings, language and theme only.

### Reason

In Windows PowerShell 5.1, dot-sourcing service files inside an initialization
function creates the imported functions in that function's local scope. Those
commands disappear when the function returns.

Loading services at bootstrap script scope keeps them available to the caller
and to the existing compatibility layer.


---

## 2026-08-06 â€” StrictMode isolation during MT4 migration

### Decision

Dot-sourced MT4 runtime core files must not enable `Set-StrictMode` at top
level while MT 3.7.2 modules are still using the compatibility loader.

StrictMode remains enabled in standalone developer and AUTOTEST scripts.

New MT4 functions may be written defensively and tested under StrictMode, but
the compatibility layer must not silently alter the execution semantics of
legacy modules.

### Reason

Windows PowerShell 5.1 propagates top-level StrictMode through dot-sourced
scripts into the caller scope.

MT 3.7.2 contains valid legacy constructs, including scalar `.Count`
behaviour, that become runtime errors when StrictMode is unexpectedly enabled.


---

## 2026-08-06 â€” Legacy scalar Count regression contract

### Decision

The compatibility test reproduces the actual MT 3.7.2 single-selection
expression instead of asserting that a scalar object has `Count == 1`.

### Reason

In Windows PowerShell 5.1 without StrictMode, a missing scalar `.Count`
property evaluates to `$null`. The legacy MT expression
`$Selected.Count -eq 0` therefore evaluates to false and execution continues.

The regression introduced in dev.3 was not a wrong Count value; it was the
`PropertyNotFoundStrict` exception caused by leaked StrictMode.

---

## 2026-08-07 â€” Bilingual shell before module localization

### Decision

MT4 localizes the application shell first while preserving the stable 3.7.2
maintenance module implementations.

The shell owns menu/navigation, module display names, session/report labels,
update-check presentation and application information.

Module-internal activity text and result details may remain Italian during this
transition and will be migrated module by module.

For Windows PowerShell 5.1 compatibility, MT4 runtime `.ps1` files are stored
as UTF-8 with BOM.


---

## 2026-08-07 â€” Foundation settings ownership

### Decision

`Initialize-MT4Foundation` accepts an optional preloaded `Settings` object.

If supplied, that object is authoritative for the initialization cycle and is
not reloaded from disk.

If omitted, the foundation imports `config/settings.json` normally.

### Reason

Runtime overrides such as `-Language en-US` must survive foundation
initialization. Dev.6 modified a settings object in the application shell and
then immediately discarded it because the foundation loaded a second copy from
disk.

This contract also prepares MT4 for future command-line or test overrides
without mutating persistent configuration.


---

## 2026-08-07 â€” Runtime localization contract for maintenance modules

### Decision

The MT4 shell publishes its resolved language in `MT_LANGUAGE`.

Migrated maintenance modules obtain user-facing text through
`Get-MTRuntimeText`; they do not depend on the shell-local `T` helper.

`modules/00_common.ps1` temporarily loads and initializes the shared
Localization service so legacy and migrated modules can coexist.

### Rule for migrated modules

After a maintenance module is marked migrated, user-facing sentences must not
be hardcoded in that module. They belong in `languages/en-US.json` and
`languages/it-IT.json`.

Native program output is not translated or rewritten. For example, Winget may
still display output in the operating system/application language; MT-owned
messages around that output follow the selected MT language.

---

## 2026-08-07 â€” Common process feedback is localized in ProcessRunner

### Decision

All MT-owned long-operation and process completion/failure messages are
localized in `app/core/ProcessRunner.ps1`.

### Reason

These strings are core UI shared by Winget, DISM, SFC and other process-based
modules. They must not be translated independently by each module.

---

## 2026-08-07 â€” Separate repository layout from end-user distribution layout

### Decision

The Git repository remains contributor-friendly and keeps the conventional
`README.md`, `CONTRIBUTING.md` and `LICENSE` files in its root.

The generated end-user ZIP has a stricter contract: its root contains only
`Avvia_Manutenzione.bat`. Runtime code lives under `app`, configuration under
`config`, localization under `languages`, and user documentation under `docs`.

### Reason

A GitHub visitor and a technician extracting a release archive have different
needs. The repository must remain understandable to contributors, while the
release package must make the correct launch action unambiguous.

---

## 2026-08-07 â€” Dot-sourced compatibility loaders must not own generic caller variables

### Decision

`app/modules/00_common.ps1` uses compatibility-specific variable names and
resolves the repository root two levels above `app/modules`.

### Reason

Because the loader is dot-sourced, a generic `$ProjectRoot` assignment mutates
the caller scope. Dev.10 therefore changed the AUTOTEST project root from the
repository root to `app`, producing duplicated paths such as `app/app/tools`
and failed `app/config` / `app/languages` lookups.

---

## 2026-08-07 â€” NDP integration begins with engine primitives, not workflows

### Decision

MT4 dev.12 imports the NDP 0.0.19-RC topology, routing and rules engines as
engine primitives under `app/modules/network`.

The NDP standalone entry point, `.cmd` launchers, `QuickDiagnosis.ps1` and
`TechnicalReport.ps1` are not copied into the MT runtime.

### Regression bridge

Original `ND` engine function names are temporarily preserved. This is
intentional: it minimizes behavioural changes while MT output is compared
against the immutable NDP 0.0.19-RC oracle.

NDP profiler and privilege helpers are generalized immediately to MT names
because they are common-platform services rather than network-domain identity.

### Execution boundary

Network Diagnostics remains disabled in the MT menu in dev.12. The foundation
loader only dot-sources callable functions into the existing MT process. It
does not elevate, open a nested menu, or launch another PowerShell process.


---

## 2026-08-07 â€” Network Diagnostics first appears as a native MT submenu

### Decision

MT4 dev.13 exposes Network Diagnostics through `[N]` in the existing
Maintenance Toolkit menu.

The first action, Quick diagnosis, calls the imported NDP topology, routing and
rules engines directly in the current MT PowerShell process.

### Boundaries

- no NDP standalone menu;
- no `Start.ps1`;
- no `.cmd` launcher;
- no second PowerShell process;
- no internal UAC/elevation request;
- no report generation yet.

The original NDP engine model is preserved while MT owns orchestration,
localization and presentation.


---

## 2026-08-07 â€” MT presentation must not invent host-visible physical hardware

### Decision

When the NDP topology model returns the same virtual adapter as both the
logical interface and the physical backend, MT treats the physical backend as
not visible from the Hyper-V guest rather than displaying that virtual adapter
as a physical NIC.

### Reason

A guest VM cannot reliably identify the host's real network adapter unless the
Hyper-V binding information is actually available. MT therefore keeps the
engine model unchanged for regression parity but applies a conservative
presentation rule at the MT orchestration layer.


---

## 2026-08-07 â€” Native Network Technical Report owns report identity, not engines

### Decision

MT4 dev.14 introduces `NetworkReports.ps1` as the Network Diagnostics report
composition layer.

Topology, routing and rules engines remain independent and return models. The
report layer consumes those models and writes the user-facing TXT plus
correlated JSON artifacts.

### Report contract

The first eight lines identify the report before any decorative heading:

1. Maintenance Toolkit version;
2. menu option/action;
3. report type;
4. SpeedTest state;
5. scope;
6. RunId;
7. computer;
8. timestamp.

All related artifacts use the same RunId and an ASCII-safe descriptive prefix.

SpeedTest is deliberately not part of dev.14; the report states that explicitly.


---

## 2026-08-07 â€” Parenthesize command expressions used as .NET method arguments

### Decision

When a PowerShell command invocation is passed as an argument to a .NET method
such as `.Add(...)`, MT4 wraps the command invocation in parentheses.

### Reason

Windows PowerShell 5.1 rejects constructs such as
`$List.Add(Get-MTText ...)`, producing a parser cascade. The compatible form is
`$List.Add((Get-MTText ...))`.


---

## 2026-08-07 â€” Report line buffers use a behavioural contract

### Decision

Report helper functions accept the line buffer as an object and verify that it
exposes a mutable `.Add()` method instead of relying on PowerShell parameter
binding to a generic `List[string]`.

### Reason

Windows PowerShell 5.1 parameter binding can enumerate or reject collection
arguments in ways that are undesirable for an intentionally mutable buffer,
especially while the collection is empty. The report helpers need object
identity and mutation semantics, not collection coercion.


---

## 2026-08-07 â€” Multiline format operators require explicit continuation

### Decision

When an MT PowerShell format expression (`-f`) spans multiple physical lines,
the line containing `-f` ends with an explicit continuation character.

### Reason

Windows PowerShell 5.1 may otherwise bind only part of the intended argument
list when the expression is nested in another call. The resulting runtime
exception reports a format index outside the supplied argument list.

This is treated as a PowerShell 5.1 compatibility rule and is covered by
AUTOTEST.


---

## 2026-08-07 â€” Network report composition does not use PowerShell -f

### Decision

Network Technical Report composition uses a dedicated
`Format-MTNetworkReportText` helper backed by .NET `String.Format`.

### Reason

Three successive Windows PowerShell 5.1 runtime failures showed that the `-f`
operator is too easy to make ambiguous when combined with multiline syntax,
method calls and argument lists.

The report layer now passes an explicit object array to a single formatter.
Formatting failures also include the template and argument count, so a future
mismatch can be located immediately.


---

## 2026-08-07 â€” Runtime paths are read from the structured Paths object

### Decision

Network report output uses `config/settings.json -> Paths.Reports`.

### Reason

The MT4 structured settings schema stores runtime directories under `Paths`.
Dev.14d incorrectly looked for a top-level `ReportDirectory` property. In
PowerShell this evaluated to an empty value, so `Join-Path` resolved to the
project root and the report artifacts were written beside the launcher.


---

## 2026-08-07 â€” SpeedTest remains an optional local dependency

### Decision

MT4 never downloads or installs Ookla SpeedTest automatically.

Network Diagnostics searches `external/speedtest.exe` first and then PATH.
Options 3 and 4 request SpeedTest explicitly. Missing executable is a warning
and does not fail Quick Diagnosis or the Technical Report.

### Artifacts

When SpeedTest succeeds during a Technical Report, the raw parsed result is
stored as a correlated `-SpeedTest.json` artifact using the same RunId as the
TXT, Topology and Rules files.


---

## 2026-08-07 â€” Optional report sections obey the report formatter contract

### Decision

Any future section added to `NetworkReports.ps1`, including SpeedTest, must use
`Format-MTNetworkReportText` for formatted report values.

### Reason

Dev.15 accidentally reintroduced five PowerShell `-f` expressions in the new
SpeedTest section. The pre-existing dev.14d AUTOTEST correctly rejected them
before runtime. The safe formatter contract therefore applies to the whole
report composer, not only the original sections.


---

## 2026-08-07 â€” Public release packages contain no runtime artifacts or external binaries

### Decision

`create-release.ps1` excludes the following directories completely:

- `external/`
- `logs/`
- `reports/`

The builder validates both the staging tree and the generated ZIP and fails if
any excluded directory is present.

### Reason

The repository is a development workspace; the release archive is a clean
end-user distribution. Logs and reports may contain environment-specific data,
and external binaries have independent redistribution terms.

The same increment also applies presentation-only polish: virtual adapters take
precedence over the Windows `HardwareInterface` flag in human output, while raw
engine data remains unchanged.


---

## 2026-08-07 â€” Multiline source assertions must enable regex Singleline mode

### Decision

AUTOTEST regex assertions that span multiple physical lines use `(?s)` or a
non-regex ordering check.

### Reason

PowerShell/.NET regex `.` does not match newline by default. Dev.16 correctly
implemented the virtual-first report presentation, but its test falsely failed
because the assertion expected `.*?` to cross line boundaries.


---

## 2026-08-07 â€” MT health rules extend, rather than rewrite, the NDP baseline

### Decision

The original NDP 0.0.19-RC `RulesEngine.ps1` remains unchanged. MT-specific
health collection and new rules are implemented in `NetworkHealth.ps1`, and
`Invoke-MTNetworkRules` combines baseline and MT extension results.

### Reason

This preserves the regression oracle while allowing MT4 to expand diagnostic
coverage. Gateway ICMP non-response is deliberately a Warning: lack of echo
reply is evidence, not proof that the gateway is unavailable, because network
devices may intentionally block ICMP.


---

## 2026-08-07 â€” Health batch 2 evaluates DNS/DHCP on the effective interface

### Decision

DNS and DHCP health are evaluated against the interface selected by the
effective/default route rather than across every Windows adapter.

### Reason

Windows systems contain many disconnected miniports, VPN adapters and virtual
interfaces. Treating all of them as health-critical would create false
positives.

NET005/NET006 therefore inspect DNS only on the effective interface. NET007
uses the same effective interface and triggers only when DHCP is known to be
disabled and no usable non-APIPA IPv4 address exists.

CIM/WMI collection failure is not itself a network fault: DHCP state becomes
Unknown and the rule stays clear.


---

## 2026-08-07 â€” Repository EOL policy is explicit and versioned

### Decision

Maintenance Toolkit stores normal text files as LF through `.gitattributes`.
Native Windows `.bat` and `.cmd` launchers are stored as CRLF.

### Reason

Developer machines may use `core.autocrlf=true`. Without a repository policy,
replacing the development tree from generated ZIP files caused Git to emit
line-ending conversion warnings for nearly every source file. The repository
must define its own deterministic EOL contract instead of depending on local
Git configuration.

---

## 2026-08-07 â€” Network Health batch 3 remains conservative

### Decision

NET008 warns only for MTU below 1280 on the effective non-VPN IPv4 interface.
NET009 warns only when multiple default routes share the same best total metric.
NET010 warns only when the effective adapter is physical, non-virtual, non-VPN
and reports 10 Mbps or less.

### Reason

MT4 Health rules should identify suspicious evidence without flagging common
VPN and virtualization configurations as faults.


---

## 2026-08-07 â€” Health AUTOTEST fixtures track the complete Health context contract

### Decision

Synthetic `Health` fixtures used by earlier Network Health batches include
neutral values for fields introduced by later batches.

### Reason

`Invoke-MTNetworkRules` evaluates the complete enabled rule set. Under
`Set-StrictMode -Version Latest`, an older fixture that omits a newly introduced
Health property can fail before the intended rule assertion is reached.

This is a test-fixture compatibility issue; dev.20 batch-3 runtime behaviour is
unchanged.


---

## 2026-08-07 â€” Advanced VPN Diagnostics starts with deterministic tunnel state

### Decision

The first VPN diagnostics batch reports only evidence already available from
Windows: active VPN adapter, tunnel IPv4, assigned DNS, routes, MTU, metric and
routing mode.

VPN005 warns when an active VPN has no usable tunnel IPv4. VPN006 is
informational rather than an error when no DNS is assigned.

### Reason

Not every VPN is expected to push DNS, while an active adapter without a usable
tunnel address is substantially more suspicious. Vendor-specific assumptions
are deferred to later rule packs.


---

## 2026-08-07 â€” Synthetic Health fixtures use the complete enabled-rule contract

### Decision

Every synthetic `Health` object used by Rules Engine tests carries neutral
values for all fields read by the complete enabled rule set.

### Reason

`Invoke-MTNetworkRules` evaluates all enabled rules, not only the rule under
test. Under StrictMode, missing evidence properties such as `VPN` or
`ActiveApipaAddresses` cause fixture failures even when the corresponding rule
is expected to remain clear.

Dev.21a changes AUTOTEST fixtures only; runtime VPN diagnostics are unchanged.


---

## 2026-08-07 â€” VPN route duplication is a warning; public VPN DNS is informational

### Decision

VPN007 warns only when the same destination prefix appears more than once on
the same active VPN interface.

VPN008 is informational when an active VPN receives public DNS servers.

### Reason

Duplicate routes can create ambiguous or metric-dependent routing behaviour and
deserve operator attention.

Public DNS on a VPN is not inherently wrong: consumer VPNs and some corporate
deployments intentionally use public resolvers. MT therefore reports the
evidence without treating it as a fault.


---

## 2026-08-07 â€” VPN technology classification is evidence-based and non-fatal

### Decision

MT4 classifies VPN technology only from adapter name and description using a
small deterministic signature set.

Unknown technology is informational (`VPN009`), not an error.

### Reason

Adapter naming is useful for common products but cannot prove protocol details
in every environment. MT should show what it can identify without inventing
vendor/protocol certainty.

---

## 2026-08-07 â€” Development snapshots obey `.gitattributes`

### Decision

Development ZIP snapshots are normalized to LF for normal text and CRLF for
BAT/CMD launchers before distribution. `tools/normalize-eol.ps1` provides the
same operation locally.

### Reason

Replacing the entire working tree from a ZIP is an intentional development
workflow. Snapshot line endings therefore need to match the repository contract
or every `git add -A` emits conversion warnings even when content is unchanged.


---

## 2026-08-07 â€” EOL normalizer resolves its path after parameter binding

### Decision

`tools/normalize-eol.ps1` accepts an optional `-ProjectRoot`. When omitted, the
script derives the repository root from `$MyInvocation.MyCommand.Path` after the
`param()` block.

Extensionless `LICENSE` and `*.ps1.disabled` are explicit text edge cases.

### Reason

On Windows PowerShell 5.1, relying on `$PSScriptRoot` inside a parameter default
proved unreliable in this execution path. File classification based only on the
last extension also missed repository text files without a normal extension.


---

## 2026-08-07 â€” Dev.24 starts release convergence

### Decision

No broad new subsystem is introduced after dev.23a.

Dev.24 adds one missing generic health signal â€” DNS resolution â€” and closes
known VPN detection gaps between the classifier and the topology pattern list.

The default DNS probe target is `www.msftconnecttest.com`; only DNS resolution
is performed.

### Reason

Before RC, MT4 should distinguish "IP path works but DNS does not" without
expanding into another large diagnostics feature. VPN technology recognition
also needs matching adapter-detection patterns or recognized products such as
Tailscale can be missed before classification even runs.

---

## 2026-08-07 â€” Dev.25 is presentation-only release convergence

No new diagnostic subsystem is introduced. Dev.25 exposes a compact final
severity summary in Quick Diagnosis and the Technical Report. New feature work
remains deferred while MT4 converges toward RC1.

---

## 2026-08-07 â€” Dev.26 freezes feature scope before RC1

Dev.26 is the final planned development increment before `4.0.0-rc.1`.
No new feature subsystem is accepted after this point unless required to fix a
release-blocking defect. RC promotion is controlled by
`project/RC1-CHECKLIST.md`.

The release packager now refuses version mismatches and validates the minimum
runtime/documentation payload before compression.


---

## 2026-08-07 â€” UTF8Encoding(true).GetBytes does not prepend a BOM

### Decision

The EOL normalizer now prepends the UTF-8 BOM bytes `EF BB BF` explicitly for
PowerShell source files.

### Reason

`System.Text.UTF8Encoding($true)` controls the encoder preamble, but calling
`GetBytes()` returns only the encoded payload. The previous normalizer therefore
removed BOMs from PowerShell files on disk, which breaks reliable non-ASCII
parsing/localization under Windows PowerShell 5.1.

Dev.26a is a release-blocking compatibility fix; no functional feature changes
are included.


---

## 2026-08-07 â€” RC preparation tests validate consistency, not a fixed dev number

### Decision

The RC1 preparation AUTOTEST no longer hardcodes a specific development
increment. It extracts `$Version` from `app/MaintenanceToolkit.ps1` and compares
it with `config/version.json`, while validating the MT4 pre-release version
format.

### Reason

A release-gate test that expects `4.0.0-dev.26` becomes invalid as soon as a
release-blocking fix requires `dev.26a`, `dev.26b` or the eventual `rc.1`.
The invariant is version consistency, not a particular development suffix.


---

## 2026-08-07 â€” Promote 4.0.0-rc.1

### Decision

`4.0.0-rc.1` is the first complete Maintenance Toolkit 4.0 release candidate.

Feature scope is frozen. Only defects that block release quality, compatibility,
packaging or documentation may change the candidate line before stable 4.0.0.

### Evidence

The pre-RC line has passed Foundation AUTOTEST and Network Diagnostics runtime
validation on Windows 11 physical hardware, Windows 10 / Windows PowerShell 5.1,
and a Windows 11 Hyper-V guest. Technical Network Report generation has also
been validated on Windows 10 and Windows 11.

---

## 2026-08-30 â€” Documentation, website and release information must remain aligned

### Decision

Every public release has a mandatory documentation gate covering repository documentation, configuration/defaults, CLI behaviour, logs/reports, public schemas, release manifests and the published Maintenance Toolkit material under `kraugh.it/software/`.

The deployed website is verified from a current source archive downloaded from the hosting environment. Cached/crawled web content is not accepted as proof of the deployed source state.

Historical sprint and decision documents are preserved as historical records and are not rewritten merely because the current implementation has moved on.

### Reason

A technically correct release can still mislead users if documentation or the public website describes obsolete behaviour. Release quality therefore includes consistency between code, package, repository documentation and deployed public documentation.

---

## 2026-08-30 â€” Localization is a cross-project architectural contract

### Decision

MT-generated user-facing text is resolved from external JSON language resources rather than hard-coded in application logic.

The official target language set is Italian, English, German, French, Japanese and Simplified Chinese. Automatic language selection follows the operating-system/user language where supported; English is the fallback. An explicit language override remains available.

Adding a new supported language should require a conforming language JSON resource, not application-logic changes.

Machine-readable identifiers, CLI parameter names, exit codes, rule identifiers and versioned interchange-schema field names remain language-independent.

### Reason

Localization must scale without duplicating or branching application logic. Keeping presentation resources external also prevents translated UI from changing machine-to-machine contracts.

MT 4.0 already provides the EN/IT JSON localization foundation; the complete six-language set is future work and must not be documented as already released until implementation and validation are complete.

---

## 2026-08-30 â€” MT Inventory and DMT are separated by a versioned data contract

### Decision

Maintenance Toolkit 5.x will introduce a stable Inventory Schema, versioned independently from the MT application version.

MT observes and exports machine facts. Dashboard Maintenance Toolkit (DMT) consumes, stores and interprets those facts. DMT-specific management concepts such as tenant, site, department, assignee, contract, warranty and DMT AssetId remain outside MT.

Every inventory collection produces a new snapshot with its own identifier and timestamp. A valid snapshot is always written locally. Optional remote publication is best-effort and uses a strategy that prevents consumers from importing incomplete files.

The Inventory JSON is a report/output artifact, not an execution log.

### Reason

A stable boundary allows MT and DMT to evolve independently, keeps MT useful as a standalone maintenance tool and avoids turning MT into an RMM agent or embedding dashboard-specific business logic in the endpoint collector.

---

## 2026-08-30 â€” Roadmap, backlog and GitHub Issues have distinct roles

### Decision

The roadmap contains approved project goals. The backlog contains unscheduled ideas. GitHub Issues represent concrete, reviewable and closable work items.

Completed work is removed from active roadmap/backlog checklists or marked complete where historical context is useful. Existing issues are reused or updated rather than duplicated when a roadmap goal is already tracked.

### Reason

Keeping these roles separate prevents stale checklists from presenting already released functionality as unfinished and makes the repository a reliable description of both current state and future work.

---

## 2026-08-30 â€” MT 5.0.0 scope is tracked by a dedicated GitHub milestone

### Decision

GitHub Milestone **5.0.0** groups the concrete work selected for the next major release. The initial milestone scope is represented by issues **#14â€“#21**: Inventory Schema 1.0, Windows inventory collection, snapshot persistence/optional remote publication, reliability/status semantics, profiling/benchmarking, validation, six-language JSON localization, and documentation/public-release alignment.

Existing issues **#5**, **#9**, **#11** and **#12** remain valid future enhancements but are intentionally outside the 5.0.0 milestone. They are not prerequisites for the Inventory/DMT interoperability release unless a later explicit planning decision changes that scope.

### Reason

A milestone should describe what a release is actually expected to deliver rather than becoming a container for every open enhancement. Keeping unrelated DISM/SFC UX, Support Package, Advanced VPN Diagnostics and Rules Engine expansion outside 5.0.0 gives the major release a clear architectural purpose and prevents uncontrolled scope growth.


---

## 2026-09-10 — Enterprise MSI/GPO deployment is a supported distribution architecture

### Decision

Maintenance Toolkit keeps its portable ZIP distribution and adds a per-machine MSI channel for centrally managed Windows environments. The MSI installs the same runtime locally. Standalone installations may opt into the MSI-owned Scheduled Task with `CREATE_TASK=1`; Active Directory/GPO deployments use `CREATE_TASK=0`, and Group Policy owns scheduling and runtime arguments.

For DMT interoperability, the GPO-managed task may pass `-InventoryShare` to publish Inventory JSON snapshots to an authorized UNC destination. Share permissions are an enterprise deployment concern and must allow the executing computer account or an appropriate domain computer group to write.

The MSI source is reproducibly built with pinned WiX Toolset 5.0.2. Public enterprise release requires the final launcher and MSI artifacts to be digitally signed and verified, and GitHub/kraugh.it documentation to pass the normal release-alignment gate.

### Reason

Separating installation from scheduling lets administrators update MT independently from task policy, avoids competing Scheduled Tasks and provides a conventional AD/GPO deployment model without changing the portable technician workflow.

---

## 2026-09-10 — Future MT uses one engine with three presentation modes

### Decision

Future Maintenance Toolkit development preserves a single maintenance/diagnostic core with three presentation modes: headless automation, the existing console/semi-textual technician interface, and a future graphical interactive interface.

The headless mode remains fully non-interactive and suitable for Scheduled Task, GPO and `SYSTEM`. The console interface remains a supported technical interface rather than a temporary UI to be discarded. The future GUI renders the same structured results and invokes the same underlying modules; diagnostic or maintenance logic must not be independently reimplemented in the GUI.

### Reason

A single engine prevents behavioural divergence between enterprise automation, technician use and less technical interactive use. Structured module results also allow the same evidence to feed JSON, reports and graphical presentation.

---

## 2026-09-10 — Local Port & Service Analyzer belongs in MT, but not in the current release gate

### Decision

A future MT release will add local analysis of listening TCP/UDP endpoints, with process/service correlation where reliable and structured/exportable output. The implementation may reuse design lessons from DMT's pre-installation port/service conflict checker, but MT remains independently usable and does not depend on DMT runtime components.

This feature is explicitly deferred from the current enterprise MSI publication so that an already validated release is not delayed by new diagnostic scope.

### Reason

The information is valuable both for unattended inventory/diagnostics and for the future GUI, but introducing it while closing the enterprise distribution release would mix stabilization with feature expansion.

---

## 2026-10-13 — MT 4.1 self-update ownership and consent

### Approved decision

Standalone ZIP and unmanaged MSI installations offer an explicit "Aggiorna MT" command with confirmation. Automatic installation is available only after explicit enablement. GPO-managed installations detect and report updates; installation remains owned by Group Policy. Unknown management never permits automatic installation. Domain membership alone does not establish GPO management.

This decision defines future 4.1 behaviour; it does not implement it or change the stable manifest. It extends the original manual update-check decision while preserving the existing MSI/GPO task ownership boundary. No automatic reboot is allowed.

### Reason and next design step

Explicit ownership and consent prevent MT from competing with enterprise deployment policy. The proposed configuration, defaults, precedence and failure behaviour are recorded in [MT 4.1 self-update plan](MT-4.1-SELF-UPDATE-PLAN.md). That configuration contract remains a proposal requiring agreement before implementation.

### Approved refinement — 2026-10-14

Machine policy takes precedence over local JSON, then defaults. Unknown management permits detection only; explicit standalone configuration is required before installation. The opt-in must be protected and preserved across upgrades.

Standalone automatic update runs at the start of an existing scheduled execution, before maintenance, without an additional permanent task. After a verified update, the new version resumes the requested maintenance exactly once, without another update cycle.

If download or verification fails before installation changes, the current version continues maintenance with WARN. Once application has started and installation state is uncertain, maintenance must stop: run the planned recovery and report its outcome. GPO remains detection/reporting only, with no installation by MT. No automatic reboot is allowed.

The concrete configuration storage, validation and signing contracts remain design proposals; this refinement does not implement runtime changes.

### Local development contract — 2026-10-14

Development implements issue #27 with three explicit scheduled modes: maintenance (existing enabled-module RunAll semantics), analysis (Connectivity, Inventory, NetworkReport, DiskHealth and NVIDIA advisory only), and update detection. All JSON generated in a session is retained locally and optionally copied atomically to a configured local/UNC destination; remote failure warns without discarding the local result. Schedule creation uses the existing MSI-owned task name only when its action targets this installation, with explicit replacement confirmation; otherwise it uses a standalone-owned name. GPO tasks are never edited.

For issue #28, the user authorized development of application/recovery on simulated installations, leaving real installation tests for a separate agreed phase. Signed catalogs authenticate metadata and the complete ZIP baseline; MSI additionally requires embedded signature and product/UpgradeCode verification. The initial allowed certificate SHA-256 is derived from the user-specified Certum certificate, not from downloaded metadata. Public binaries and stable manifest remain unchanged; the source identifies itself as 4.1.0-dev.1. No new permanent updater task is introduced.

Machine policy remains authoritative. Protected local preferences are an installation-specific overlay under `%ProgramData%\Kraugh\MaintenanceToolkit\self-update\<installation-id>\preferences.json`, ahead of packaged JSON defaults, outside MSI-owned files. This prevents upgrade resets of consent. Transaction data uses the same protected installation-specific directory, owned/writable only by Administrators/SYSTEM. Automatic MT update applies before both scheduled maintenance and scheduled analysis when explicitly enabled; update-only mode remains detection-only. Normal process startup does not imply opt-in.

ZIP payload catalog is an external release sidecar, so neither the catalog nor the manifest catalog is included in the files it catalogs. Metadata preparation extends the existing dist outputs with immutable version-specific metadata; it never signs or publishes automatically. MSI major-upgrade removal is scheduled after InstallInitialize so Windows Installer can roll back removal; custom task/data restoration still requires live validation. Uncertain MSI state, including restart-pending, blocks maintenance even if mutable-state restoration succeeds.

### Menu and language refinement — 2026-10-14

User-approved simplification: V (Update MT) replaces the U detection entry and checks availability before offering standalone installation. The CLI CheckUpdates and update-only scheduled mode remain detection-only. R is removed from the user menu; automatic transactional rollback remains internal, and uncertain installations require a verified reinstall/administrator validation. The machine under test is explicitly described by its owner as standalone; this does not authorize privileged execution from a writable development directory.

Languages is a short menu entry selecting English, Italian, French, Spanish, German, Simplified Chinese and Japanese, persisting the choice in existing settings.json. English is the fallback for unsupported system languages and missing individual translations. Swedish remains a compatibility resource. New resources translate menus and 4.1 workflows; historical diagnostic translations remain partial and are not claimed complete. Simplified Chinese is not substituted for an explicitly Traditional Chinese system locale.

### Signed local development packages — 2026-10-14

The user authorized preparation/signing of local test packages after reporting G/P working. Runtime version remains 4.1.0-dev.3. For this private MSI, ProductVersion is 4.0.9003: greater than 4.0.6 and lower than final 4.1.0, using MSI's three-field ordering without relying on an ignored fourth component. This is an explicitly recorded development mapping, not the public runtime version or stable update manifest.

Use the same pinned WiX 5.0.2/Util extension and Product.wxs build invocation with a frozen source snapshot and MTVersion=4.0.9003. Output stays in a unique private directory under packaging/msi/out. ZIP uses the canonical create-release.ps1 copied into that same snapshot with UseExistingLauncher, output under a unique dist directory. Sign only the new snapshot launcher, new MSI and payload catalog, with the approved Certum certificate and SHA-256 RFC 3161 timestamp. Existing published artifacts and the active protected test copy remain unchanged. No updater manifest for this development version is generated or deployed, and no installation is authorized by package signing alone.

## 2026-10-14 — Lingue della comunicazione pubblica

Decisione approvata dall’utente: GitHub e sito pubblicano documentazione, istruzioni e annunci solo in italiano e inglese, comunicando il supporto multilingue del runtime. Distinguere release stabile e candidato locale, copertura completa e parziale/fallback; non creare ulteriori varianti pubbliche. Non autorizza push, chiusure issue o pubblicazione. Contratto: [LOCALIZATION](../docs/LOCALIZATION.md); [testi preparati](../docs/PUBLICATION-NOTES-4.1.md).

## 2026-10-15 — Completion of standalone task management (#27)

Within the user-authorized 4.1 completion phase, P manages create/update, inspect and confirmed removal of the canonical MT task for the explicitly standalone installation. The machine policy and protected-path checks apply to every mutation. GPO/unknown installations cannot mutate tasks; foreign actions are rejected. No new permanent task is introduced.

The existing protected installation state directory records diagnostic task-management events in `schedule-events.jsonl`. Inspection reports the native Task Scheduler state, last run, last result and next run without changing a task. The wizard explicitly offers missed-run recovery (default on), execution on battery (default off) and network-required (default off); network availability does not prove access to a UNC share. No automatic reboot, credential storage or UAC prompt in headless execution. Task-management Windows APIs are mocked for local regression; real SYSTEM validation remains a separate pilot.

## 2026-10-15 — Private VM pilot version mapping

The authorized VM pilot uses version 4.0.9004 consistently in its frozen runtime/ZIP/MSI copy, above stable 4.0.6 and below future stable 4.1.0. The working tree remains 4.1.0-dev.3, and the stable manifest is unchanged. New output directories use a unique MaintenanceToolkit-Pilot project/date/time identifier under launcher/build, dist and packaging/msi/out. The canonical launcher and ZIP procedures run from the frozen copy; WiX uses the existing pinned 5.0.2/Util invocation. This private numbering enables genuine identity/version verification without publishing development payloads or weakening trust. A harness may stage authenticated local test metadata instead of the live stable feed; this transport fixture is not shipped as runtime configuration. Real application/rollback tests must be labelled separately from network retrieval and the unsupported 4.0.6 update UI.

Private pilot follow-up: version 4.0.9005/R03 replaces the test candidate after the real COM identity reader exposed null pipeline outputs. Previous 4.0.9004 files remain immutable; only the newly frozen copy changes version. The unchanged signed native launcher is reused; MSI, payload catalog and metadata are newly built/signed.

## 2026-10-15 — Atomic ZIP directory transitions

The authorized real locked-file pilot showed PowerShell Move-Item can partially relocate directory contents before failing. ZIP apply and recovery therefore use System.IO.Directory.Move for same-volume sibling directory renames, never provider fallback or directory merging. Existing full-byte verification, protected sibling paths and recovery journal remain mandatory. Failed partial-move pilot trees are retained as diagnostic evidence; they are not treated as recovered installations. A new immutable candidate is required because R03 contains the old implementation.

Private R04 pilot mapping: 4.0.9006 contains atomic ZIP directory transitions and the locked-file regression. Rebuild/sign only new MSI/catalogs/metadata; reuse the unchanged signed launcher. Previous R03/4.0.9005 outputs remain immutable and the installed MSI pilot is retained until an explicit next test.

## 2026-10-15 — Isolated intentional MSI rollback fixture

Within the authorized checkpoint-backed VM tests, a private 4.0.9007 MSI fixture adds a deferred failing WixQuietExec action after InstallFiles. Only its frozen Product.wxs copy changes; production MSI source and R04/4.0.9006 remain unchanged. The new MSI, ZIP/catalog and private metadata are signed normally, kept under an INTENTIONAL-FAILURE output directory and never published or treated as a usable candidate. This verifies real Windows Installer rollback and updater uncertain-state handling after actual changes, instead of claiming the inconclusive mutex experiment as a failure test. Source runtime remains 4.1.0-dev.3.

## 2026-10-15 — Deroga esplicita al test Windows 10

L’utente autorizza di saltare il controllo reale su Windows 10 per questa fase 4.1 e proseguire con gli altri gate. Registrare il limite nella documentazione di rilascio: i risultati reali di questa fase riguardano Windows 11 Pro build 26200 / Windows PowerShell 5.1. Non dichiarare Windows 10 verificato per la 4.1; le evidenze precedenti rimangono storiche. La deroga non autorizza pubblicazione, modifica del feed stabile o rimozione delle altre verifiche.

## 2026-10-15 — Final 4.1.0 release authorization and metadata lifecycle

The user subsequently authorized final 4.1 packages, signatures and checks, followed by GitHub publication if all checks pass and delivery of the full website upload ZIP. This supersedes the earlier no-publication restriction; Rome publication windows still apply. Final metadata uses sequence 4 (above private pilot sequence 3) and 30-day validity. Refresh requires explicit maintainer action, incremented sequence, fresh timestamps and re-signing/verifying the JSON/catalog pair; immutable packages remain unchanged. No new task/service is introduced for refresh. Full web bundle uses the existing dist outputs with software/ and api/maintenance-toolkit/ paths. See [release verification](MT-4.1-RELEASE-VERIFICATION.md).

## 2026-10-15 — Withdraw superseded 4.1.0 without replacing bytes

The user requested removing 4.1.0 after 4.1.1 deployment and reported no end-user adoption. Withdraw the old GitHub release reversibly to a non-public draft, preserving its tag, source history and all eight original asset bytes/digests; 4.1.1 remains Latest. Technical verification downloads explain nonzero counters, which cannot independently prove or exclude external users. No binary replacement, force push or destructive release/tag deletion. Current acceptance and issue closure are documented in [the issue review](ISSUE-REVIEW-20261015.md).

## 2026-10-16 — Corrected 4.1.2 contents and publication gate

The user authorized publication after passing checks and explicitly waived publication time windows for this session on 16 October 2026. They rejected the proposed exception for preliminary R01 package labels and requested correction plus repeated VM tests before publication. Preserve R01 privately; build a new unpublished R02 of the same 4.1.2 with consistent package/runtime/detection documentation and newly signed catalogs/metadata sequence 7. Only final R02 bytes passing the full MSI/ZIP VM gate may be published. This does not authorize replacing any previously public asset or closing #28 without complete acceptance evidence. See [final verification and exact hashes](MT-4.1.2-RELEASE-VERIFICATION.md). No operational architecture or dependency change.

## 2026-10-16 — Simplify standalone schedule creation

The user explicitly requested removing redundant scheduling confirmations and accepting all three conditions automatically. Local P create/modify now asks only mode (Enter defaults to full maintenance), frequency and necessary times/weekdays; no destination, missed-run, battery, network or final/replacement questionnaire. Selecting create/modify authorizes creation or replacement of this installation's own task. Wizard conditions are missed-run recovery, battery execution/continuation and required network all true. This supersedes the earlier wizard defaults; the low-level scheduling API defaults remain compatible and independently configurable. Existing JSON destinations are preserved, new tasks default to local reports. Foreign tasks and GPO/unknown management still cannot be modified, policy is rechecked at mutation and removal retains its explicit confirmation. Existing protected automatic-update opt-in is not silently enabled or changed. Italian action label becomes “Vedi attività impostate”; all language prompts disclose the maintenance default.

No package/version/manifest publication or real task/maintenance execution is authorized by this UI change. Evidence directory is recorded in `launcher/build/current-schedule-simplicity.txt`; tests mock Task Scheduler mutations, use disposable local fixtures and clean them afterward. Final 4.1.2 assets remain immutable; packaging requires a subsequent authorized release and its full gate.

The user further required G to ask exactly one Yes/No question and allow later changes by returning to G, without standalone or second confirmation prompts. Yes is explicit standalone/automatic-update consent; No preserves current ownership (including unknown) and saves automation disabled. Empty/invalid answers leave settings unchanged. Current status is included in the localized question, with localized affirmative/negative responses accepted. Policy/GPO configuration is checked before display: G/P hidden for GPO, G hidden for machine-owned policy, P shown only where CanInstall permits standalone task management; typed hidden commands are rejected without entering the wizard. No domain/MSI heuristic is introduced. Task mutation and protected-preference writes retain policy/ownership/path checks. User explicitly deferred these minor changes to the next release; do not create another release or rebuild existing packages for them.

Local Windows PowerShell 5.1 verification: 139 regressions passed, including single-question G enable/disable/unknown handling, real menu rendering with GPO G/P hidden, typed hidden commands, simplified daily/weekly/startup P, existing JSON destination preservation and unchanged ownership protections. Task APIs/preference writes in the new UI tests are mocked; no real task, opt-in or maintenance changed. Foundation zero errors/warnings; test fixture removed. Logs remain in the directory named by `launcher/build/current-schedule-simplicity.txt`. This is source-only evidence, not validation of a new signed package.

## 2026-11-17 — MT 4.1.4: OEM manuale e avanzamento

Decisioni approvate dall'utente il 12 novembre, consolidate il 17 novembre. [Piano e criteri](MT-4.1.4-PLAN.md). Queste decisioni supersedono, per la prossima implementazione, qualsiasi precedente classificazione di firmware non-BIOS come aggiornamento automatico sicuro. Non descrivono il comportamento già pubblicato della 4.1.3.

- OEM automatico HP/Dell/Lenovo: solo driver, applicazioni e utility idonei tramite motori ufficiali, dopo verifica del punto di ripristino; BIOS e tutti i firmware esclusi. Tipo ambiguo non abilita installazione; NVIDIA resta solo analisi.
- Menu interattivo separato per BIOS/firmware: la selezione esplicita del comando di installazione è l'autorizzazione, senza YES o ulteriore conferma. Nessun avvio tramite RunAll, pianificazioni, headless, SYSTEM o GPO. UAC e verifiche tecniche non sono sostituiti da questa semplificazione.
- Prima dell'applicazione restano controlli vendor di firma/identità, compatibilità, alimentazione e condizioni pertinenti di batteria/BitLocker. Nessun riavvio automatico: pacchetti con reboot forzato/non sopprimibile non eseguiti da MT, con indicazioni per il flusso vendor. Non modificare automaticamente protezioni/BitLocker senza contratto specifico. Il ripristino Windows non garantisce rollback firmware.
- DMT mantiene avvisi per candidati manuali e risultati basati sull'evidenza, senza assumere installato da solo exit 0. Contratti pubblici e confine MT/DMT restano stabili; estensioni richiedono decisione separata.
- Ogni operazione che supera cinque secondi deve mostrare fase, dettagli disponibili e tempo trascorso aggiornato. Vale anche per attese interne, non solo processi nativi. Percentuali/conteggi solo reali; altrimenti spinner. Esplicitare assenza di nuovi dettagli senza inventare avanzamento, errore o tempo residuo. Durante installazione mostrare di non chiudere/riavviare. Nessuna conferma aggiuntiva; headless resta non interattivo con diagnostica nei log.

Correzioni selezionate: #5 avanzamento comune; #31 separazione firmware/menu manuale; #32 diagnostica DCU; #33 gestione errori TEMP; #34 percorsi HPIA; #35 completamento Lenovo. La #25 mantiene l'architettura OEM complessiva; la #29 mantiene la validazione Dell SYSTEM/deferred/riavvio. Le prove già svolte non soddisfano da sole questi criteri residui. La prima applicazione Lenovo richiede risoluzione esplicita del percorso cronologia vendor ProgramData rispetto al vincolo dei temporanei C:\Temp.

G/P semplificati sono già nella release 4.1.3. Nessuna modifica a versioni, manifest o pacchetti è autorizzata dalla presente fase documentale. Il 17 novembre l'utente autorizza il checkpoint e push di sorgenti, test, procedure ed evidenze anonimizzate per recuperabilità su GitHub; non autorizza una nuova release o upload di dati grezzi sensibili. I gate di firma, test MSI/ZIP e sito restano obbligatori per una successiva pubblicazione autorizzata.

## 2026-12-17 — Evidenze di sessione e hardware MT/DMT

L'utente approva roadmap, issue e sviluppo locale delle evidenze/log MT e del quadro hardware in DMT. Firma e nuova release devono attendere la prova locale. Contratto completo: [SESSION-TELEMETRY-AND-HARDWARE](SESSION-TELEMETRY-AND-HARDWARE.md).

Decisione: introdurre Inventory Schema 1.1, mantenendo lo schema 1.0 immutato; estensioni execution e hardwareHealth con versione interna 1.0. DMT accetta entrambi, senza migrazione del database. Vecchi DMT/validatori rigidi 1.0 potrebbero rifiutare 1.1: aggiornare e validare prima il lettore, poi MT. Usare il JSON come unità atomica, includendo esiti strutturati e log testuali selezionati, limitati e sanificati; non introdurre cartelle/ZIP su share o riferimenti arbitrari a file. Riutilizzare InventoryShare UNC. Nelle sessioni MT l'invio remoto è differito alla finalizzazione, con processo separato e limite di 15 secondi; conservare sempre la copia locale e distinguere fallimento di pubblicazione da risultato della manutenzione. Non viene introdotta una coda di ritentativi.

Le osservazioni hardware restano passive: slot SMBIOS non garantiscono espandibilità fisica; SMART/NVMe/RAID/VM non disponibili restano sconosciuti. DMT interpreta gli esiti prima del testo dei log e confronta configurazioni dello stesso tenant/asset. Nessuna esecuzione remota, riparazione automatica, modifica di ACL/servizi, aggiornamento software o riavvio è autorizzata da questa raccolta. Gli allegati seguono la conservazione degli inventari DMT; non dichiarare implementata una scadenza separata dei log.
