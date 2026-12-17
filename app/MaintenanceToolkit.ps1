###############################################################################
# Maintenance Toolkit 4.1.3
#
# Autore:
#   Luca Miselli
#   https://www.kraugh.it
#
# Sviluppato con l'indispensabile aiuto di una Rubber Duck molto paziente.
###############################################################################

[CmdletBinding()]
param(
    [switch]$RunAll,
    [string[]]$Only,
    [switch]$SelfTest,
    [switch]$CheckUpdates,
    [ValidateSet('auto','en-US','it-IT','fr-FR','es-ES','de-DE','zh-CN','ja-JP','sv-SE')]
    [string]$Language = "auto",
    [string]$InventoryShare,
    [ValidateSet('maintenance','analysis','updates')][string]$ScheduledMode,
    [string]$JsonReportDestination,
    [string]$ResumeTransaction
)

$ErrorActionPreference = "Stop"
$Version = "4.1.3"
$AppDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $AppDir
$ModulesDir = Join-Path $AppDir "modules"
$LogsDir = Join-Path $Root "logs"
$IniPath = Join-Path $Root "config\MaintenanceToolkit.ini"
$UpdateManifestUrl = "https://www.kraugh.it/api/maintenance-toolkit/version.json"

# I log sono separati per computer, così il toolkit può essere eseguito
# anche da una chiavetta USB o da una share senza mescolare le sessioni.
$ComputerLogName = ($env:COMPUTERNAME -replace '[^A-Za-z0-9._-]', '_')
$ComputerLogsDir = Join-Path $LogsDir $ComputerLogName

New-Item -ItemType Directory -Path $ComputerLogsDir -Force | Out-Null

$env:MT_ROOT = $Root
$env:MT_MODULES = $ModulesDir
$env:MT_LOGS = $ComputerLogsDir
$env:MT_COMPUTER_LOG_NAME = $ComputerLogName
$env:MT_INI = $IniPath
$env:MT_VERSION = $Version
$env:MT_INTERACTIVE = if ($RunAll -or ($Only -and $Only.Count -gt 0) -or $ScheduledMode) { "0" } else { "1" }

# Optional DMT publication destination for Inventory snapshots.
# Modules run in the same PowerShell process, so the environment variable is
# used only as a stable runtime hand-off and is not written into the snapshot.
if ([string]::IsNullOrWhiteSpace($InventoryShare)) {
    Remove-Item Env:MT_INVENTORY_SHARE -ErrorAction SilentlyContinue
}
else {
    $env:MT_INVENTORY_SHARE = $InventoryShare
}

. (Join-Path $ModulesDir "00_common.ps1")
. (Join-Path $ModulesDir "inventory\InventorySnapshotWriter.ps1")
. (Join-Path $AppDir "core\PowerManagement.ps1")
$Config = Read-IniFile $IniPath
$MTSystemAwakeEnabled = Enable-MTSystemAwake

# MT4 bilingual application shell.
. (Join-Path $AppDir "core\Bootstrap.ps1")
$MT4Settings = Import-MTSettings -ProjectRoot $Root

if ($Language -ne "auto") {
    $MT4Settings.Language = $Language
}

$MT4Context = Initialize-MT4Foundation `
    -ProjectRoot $Root `
    -Settings $MT4Settings
$LanguageData = $MT4Context.Language
$LanguageResolution = $MT4Context.LanguageResolution
$CurrentLanguage = [string]$LanguageResolution.Language
$env:MT_LANGUAGE = $CurrentLanguage
. (Join-Path $AppDir 'core\UpdateTrust.ps1')
. (Join-Path $AppDir 'core\SelfUpdate.ps1')
. (Join-Path $AppDir 'core\Scheduling.ps1')
. (Join-Path $AppDir 'core\UpdateApplication.ps1')
if ($ScheduledMode -and ($RunAll -or $Only -or $CheckUpdates -or $SelfTest)) { throw 'MT41_MODE_CONFLICT' }
if ($JsonReportDestination) {
    $null=New-MTSchedulePlan -ProjectRoot $Root -JsonDestination $JsonReportDestination
}
if ($ScheduledMode -eq 'maintenance') { $RunAll=$true }
if ($ScheduledMode -eq 'analysis') { $Only=@('Connectivity','Inventory','NetworkReport','DiskHealth','NVIDIA') }
if ($ScheduledMode -eq 'updates') { $CheckUpdates=$true }

# Native Network Diagnostics domain. Engine functions are loaded into the
# current MT process; no standalone NDP launcher or second elevation exists.
. (Join-Path $AppDir "modules\network\NetworkFoundation.ps1")
$null = Import-MTNetworkDiagnosticsFoundation -ProjectRoot $Root
. (Join-Path $AppDir "modules\network\SpeedTest.ps1")
. (Join-Path $AppDir "modules\network\NetworkDiagnostics.ps1")
. (Join-Path $AppDir "modules\network\NetworkReports.ps1")

function T {
    param(
        [Parameter(Mandatory)][string]$Key,
        [object[]]$Arguments = @(),
        [string]$Fallback = $null
    )

    Get-MTText -LanguageData $LanguageData -Key $Key -Arguments $Arguments -Fallback $Fallback
}

if ($LanguageResolution.FallbackUsed) {
    Write-Host (T "LANGUAGE_FALLBACK_NOTICE") -ForegroundColor Yellow
}

$Catalog = @(
    [pscustomobject]@{ Id=1;  Key="Connectivity";     NameKey="MODULE_CONNECTIVITY";       File="01_connectivity.ps1" },
    [pscustomobject]@{ Id=2;  Key="Inventory";        NameKey="MODULE_INVENTORY";          File="02_inventory.ps1" },
    [pscustomobject]@{ Id=3;  Key="NetworkReport";    NameKey="MODULE_NETWORK_REPORT";     File="03_network.ps1" },
    [pscustomobject]@{ Id=4;  Key="RestorePoint";     NameKey="MODULE_RESTORE_POINT";      File="04_restore_point.ps1" },
    [pscustomobject]@{ Id=5;  Key="Winget";           NameKey="MODULE_WINGET";             File="05_winget.ps1" },
    [pscustomobject]@{ Id=6;  Key="MicrosoftUpdate";  NameKey="MODULE_MICROSOFT_UPDATE";   File="06_microsoft_update.ps1" },
    [pscustomobject]@{ Id=7;  Key="Defender";         NameKey="MODULE_DEFENDER";           File="07_defender.ps1" },
    [pscustomobject]@{ Id=8;  Key="OEM";              NameKey="MODULE_OEM";                File="08_oem.ps1" },
    [pscustomobject]@{ Id=9;  Key="DISM";             NameKey="MODULE_DISM";               File="09_dism.ps1" },
    [pscustomobject]@{ Id=10; Key="SFC";              NameKey="MODULE_SFC";                File="10_sfc.ps1" },
    [pscustomobject]@{ Id=11; Key="DiskHealth";       NameKey="MODULE_DISK_HEALTH";        File="11_disk_health.ps1" },
    [pscustomobject]@{ Id=12; Key="TempCleanup";      NameKey="MODULE_TEMP_CLEANUP";       File="13_temp_cleanup.ps1" },
    [pscustomobject]@{ Id=13; Key="ComponentCleanup"; NameKey="MODULE_COMPONENT_CLEANUP";  File="14_component_cleanup.ps1" },
    [pscustomobject]@{ Id=14; Key="NVIDIA"; NameKey="MODULE_NVIDIA"; File="15_nvidia.ps1" }
)

foreach ($Module in $Catalog) {
    $Module | Add-Member -NotePropertyName Name -NotePropertyValue (T $Module.NameKey) -Force
}

function Invoke-MTUpdateCheck {
    [CmdletBinding()]
    param(
        [switch]$Quiet
    )

    if (-not $Quiet) {
        Write-Host ""
        Write-Host (T "UPDATE_CHECKING") -ForegroundColor Cyan
        Write-Host ""
    }

    try {
        $Manifest = Invoke-RestMethod -Uri $UpdateManifestUrl -Method Get -TimeoutSec 10 -ErrorAction Stop

        if (-not $Manifest.latest_version) {
            throw (T "UPDATE_MANIFEST_MISSING")
        }

        $InstalledVersion = [version](([string]$Version -split "-")[0])
        $LatestVersion = [version](([string]$Manifest.latest_version -split "-")[0])
        $MinimumSupported = $null

        if ($Manifest.minimum_supported) {
            $MinimumSupported = [version]([string]$Manifest.minimum_supported)
        }

        if (-not $Quiet) {
            Write-Host ("{0}: {1}" -f (T "UPDATE_INSTALLED"), $InstalledVersion)
            Write-Host ("{0}: {1}" -f (T "UPDATE_AVAILABLE_VERSION"), $LatestVersion)
            Write-Host ""
        }

        if ($InstalledVersion -lt $LatestVersion) {
            if (-not $Quiet) {
                Write-Host (T "UPDATE_FOUND") -ForegroundColor Yellow

                if ($MinimumSupported -and $InstalledVersion -lt $MinimumSupported) {
                    Write-Host (T "UPDATE_UNSUPPORTED") -ForegroundColor Yellow
                }

                if ($Manifest.release_notes) {
                    Write-Host ""
                    Write-Host (T "UPDATE_WHATS_NEW")
                    Write-Host ([string]$Manifest.release_notes)
                }

                if ($Manifest.download_url) {
                    Write-Host ""
                    Write-Host (T "UPDATE_DOWNLOAD")
                    Write-Host ([string]$Manifest.download_url) -ForegroundColor Cyan
                }
            }

            return [pscustomobject]@{
                Status = "UPDATE_AVAILABLE"
                InstalledVersion = $InstalledVersion
                LatestVersion = $LatestVersion
                Manifest = $Manifest
            }
        }

        if ($InstalledVersion -gt $LatestVersion) {
            if (-not $Quiet) {
                Write-Host (T "UPDATE_DEVELOPMENT") -ForegroundColor Yellow
            }

            return [pscustomobject]@{
                Status = "DEVELOPMENT_VERSION"
                InstalledVersion = $InstalledVersion
                LatestVersion = $LatestVersion
                Manifest = $Manifest
            }
        }

        if (-not $Quiet) {
            Write-Host (T "UPDATE_CURRENT") -ForegroundColor Green
        }

        return [pscustomobject]@{
            Status = "CURRENT"
            InstalledVersion = $InstalledVersion
            LatestVersion = $LatestVersion
            Manifest = $Manifest
        }
    }
    catch {
        if (-not $Quiet) {
            Write-Host (T "UPDATE_FAILED") -ForegroundColor Yellow
            Write-Host (T "UPDATE_CAN_CONTINUE")
            Write-Host ""
            Write-Host ("{0}: {1}" -f (T "UPDATE_DETAIL"), $_.Exception.Message) -ForegroundColor DarkGray
        }

        return [pscustomobject]@{
            Status = "ERROR"
            InstalledVersion = [version]($Version.Split('-')[0])
            LatestVersion = $null
            Manifest = $null
            Error = $_.Exception.Message
        }
    }
}

function Invoke-MTSelfTest {
    [CmdletBinding()]
    param()

    $Results = [System.Collections.Generic.List[object]]::new()

    function Add-SelfTestResult {
        param(
            [string]$Test,
            [ValidateSet("OK", "WARN", "ERROR")][string]$Status,
            [string]$Detail
        )

        $Results.Add([pscustomobject]@{
            Test = $Test
            Status = $Status
            Detail = $Detail
        })
    }

    Write-Host "============================================================"
    Write-Host (" {0} {1}" -f (T "SELFTEST_TITLE"), $Version)
    Write-Host "============================================================"
    Write-Host ""
    Write-Host (T "SELFTEST_CHECKING") -ForegroundColor Cyan
    Write-Host ""

    if ($PSVersionTable.PSVersion -ge [version]"5.1") {
        Add-SelfTestResult (T "SELFTEST_PS_VERSION") "OK" ($PSVersionTable.PSVersion.ToString())
    }
    else {
        Add-SelfTestResult (T "SELFTEST_PS_VERSION") "ERROR" (T "SELFTEST_PS_REQUIRED")
    }

    $Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $Principal = New-Object Security.Principal.WindowsPrincipal($Identity)
    if ($Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Add-SelfTestResult (T "SELFTEST_ADMIN") "OK" (T "SELFTEST_ADMIN_OK")
    }
    else {
        Add-SelfTestResult (T "SELFTEST_ADMIN") "WARN" (T "SELFTEST_ADMIN_WARN")
    }

    foreach ($RequiredPath in @(
        $IniPath,
        (Join-Path $Root "Avvia_Manutenzione.bat"),
        (Join-Path $Root "docs\ABOUT.txt"),
        (Join-Path $ModulesDir "00_common.ps1")
    )) {
        if (Test-Path -LiteralPath $RequiredPath -PathType Leaf) {
            Add-SelfTestResult ("File: " + (Split-Path $RequiredPath -Leaf)) "OK" "Presente."
        }
        else {
            Add-SelfTestResult ("File: " + (Split-Path $RequiredPath -Leaf)) "ERROR" "File mancante."
        }
    }

    foreach ($Module in $Catalog) {
        $ModulePath = Join-Path $ModulesDir $Module.File
        if (Test-Path -LiteralPath $ModulePath -PathType Leaf) {
            Add-SelfTestResult ("Modulo: " + $Module.File) "OK" "Presente."
        }
        else {
            Add-SelfTestResult ("Modulo: " + $Module.File) "ERROR" "File mancante."
        }
    }

    $PowerShellFiles = @(
        Get-ChildItem -LiteralPath $AppDir -Filter "*.ps1" -File -Recurse -ErrorAction SilentlyContinue
    )

    foreach ($File in $PowerShellFiles) {
        $Tokens = $null
        $ParseErrors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile(
            $File.FullName,
            [ref]$Tokens,
            [ref]$ParseErrors
        )

        if ($ParseErrors.Count -eq 0) {
            Add-SelfTestResult ("Sintassi: " + $File.Name) "OK" "Nessun errore rilevato."
        }
        else {
            $Detail = ($ParseErrors | ForEach-Object { $_.Message }) -join " | "
            Add-SelfTestResult ("Sintassi: " + $File.Name) "ERROR" $Detail
        }
    }

    try {
        $TestConfig = Read-IniFile $IniPath
        if ($TestConfig.ContainsKey("General") -and $TestConfig.ContainsKey("Modules")) {
            Add-SelfTestResult "Configurazione INI" "OK" "Sezioni General e Modules presenti."
        }
        else {
            Add-SelfTestResult "Configurazione INI" "ERROR" "Mancano le sezioni General o Modules."
        }
    }
    catch {
        Add-SelfTestResult "Configurazione INI" "ERROR" $_.Exception.Message
    }

    $LocalManifestPath = Join-Path $Root "kraugh_it\version.json"
    if (Test-Path -LiteralPath $LocalManifestPath) {
        try {
            $LocalManifest = Get-Content -LiteralPath $LocalManifestPath -Raw | ConvertFrom-Json
            [void][version]([string]$LocalManifest.latest_version)
            Add-SelfTestResult "Manifest locale" "OK" "version.json valido."
        }
        catch {
            Add-SelfTestResult "Manifest locale" "ERROR" $_.Exception.Message
        }
    }
    else {
        Add-SelfTestResult "Manifest locale" "WARN" "kraugh_it\version.json non presente nel pacchetto."
    }

    $UpdateResult = Invoke-MTUpdateCheck -Quiet
    if ($UpdateResult.Status -eq "ERROR") {
        Add-SelfTestResult "Endpoint aggiornamenti" "WARN" "Non raggiungibile: $($UpdateResult.Error)"
    }
    else {
        Add-SelfTestResult "Endpoint aggiornamenti" "OK" ("Risponde; versione pubblicata {0}." -f $UpdateResult.LatestVersion)
    }

    foreach ($Result in $Results) {
        $Colour = switch ($Result.Status) {
            "OK" { "Green" }
            "WARN" { "Yellow" }
            "ERROR" { "Red" }
        }
        Write-Host ("[{0,-5}] {1} - {2}" -f $Result.Status, $Result.Test, $Result.Detail) -ForegroundColor $Colour
    }

    $Errors = @($Results | Where-Object Status -eq "ERROR").Count
    $Warnings = @($Results | Where-Object Status -eq "WARN").Count

    Write-Host ""
    Write-Host "============================================================"
    Write-Host (T "SELFTEST_RESULT_ERRORS_WARNINGS" @($Errors, $Warnings))
    Write-Host "============================================================"

    if ($Errors -gt 0) {
        Write-Host (T "SELFTEST_DUCK_ERROR") -ForegroundColor Red
    }
    elseif ($Warnings -gt 0) {
        Write-Host (T "SELFTEST_DUCK_WARN") -ForegroundColor Yellow
    }
    else {
        Write-Host (T "SELFTEST_DUCK_OK") -ForegroundColor Green
    }

    return [pscustomobject]@{
        Errors = $Errors
        Warnings = $Warnings
        Results = $Results
    }
}


function Show-Menu {
    $ManagementActions=Get-MTManagementMenuAvailability $Root
    Clear-Host
    Write-Host "============================================================"
    Write-Host " Maintenance Toolkit $Version"
    Write-Host (" {0}: {1} ({2})" -f (T "MENU_LANGUAGE"), (T "LANGUAGE_NAME"), $CurrentLanguage)
    Write-Host "============================================================"
    Write-Host ""

    foreach ($Module in $Catalog) {
        $Enabled = Get-IniBool $Config "Modules" $Module.Key $false
        $Flag = if ($Enabled) { T "MODE_AUTOMATIC" } else { T "MODE_MANUAL" }

        Write-Host ("[{0,2}] [{1,-9}] {2}" -f $Module.Id, $Flag, $Module.Name)
    }

    Write-Host ""
    if ([bool]$MT4Settings.NetworkDiagnostics.Enabled) {
        Write-Host ("[N] {0}" -f (T "MENU_NETWORK_DIAGNOSTICS"))
    }
    Write-Host ("[A] {0}" -f (T "MENU_RUN_AUTOMATIC"))
    Write-Host ("[C] {0}" -f (T "MENU_OPEN_CONFIG"))
    Write-Host ("[L] {0}" -f (T "MENU_OPEN_LOGS"))
    Write-Host ("[T] {0}" -f (T "MENU_SELFTEST"))
    if($ManagementActions.Schedule){Write-Host ("[P] {0}" -f (T 'MT41_MENU_SCHEDULE'))}
    Write-Host ("[V] {0}" -f (T 'MT41_MENU_UPDATE'))
    if($ManagementActions.Preferences){Write-Host ("[G] {0}" -f (T 'MT41_MENU_PREFERENCES'))}
    Write-Host ("[H] {0}" -f (T 'MT41_MENU_LANGUAGES'))
    Write-Host ("[F] {0}" -f (T 'OEM_FIRMWARE_MENU'))
    Write-Host ("[I] {0}" -f (T "MENU_INFO"))
    Write-Host ("[Q] {0}" -f (T "MENU_EXIT"))
    Write-Host ""
}

function Show-MTFirmwareMenu {
    $Status = $null
    $Records = Get-ChildItem -LiteralPath $ComputerLogsDir -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending
    foreach ($Record in $Records) {
        $Path = Join-Path $Record.FullName 'oem-status.json'
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { continue }
        try {
            $Status = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            Write-Host (T 'OEM_FIRMWARE_NO_REPORT')
            [void](Read-Host (T 'MENU_PRESS_ENTER'))
            return
        }
        break
    }

    Write-Host (T 'OEM_FIRMWARE_MENU')
    if ($null -eq $Status) {
        Write-Host (T 'OEM_FIRMWARE_NO_REPORT')
        [void](Read-Host (T 'MENU_PRESS_ENTER'))
        return
    }

    $Candidates = @(
        if ($Status.biosUpdate -and $Status.biosUpdate.status -notin @('completed', 'installed')) {
            $Status.biosUpdate
        }
        $Status.updates | Where-Object { $_.type -eq 'firmware' -and $_.status -eq 'action_required' }
    )
    if ($Candidates.Count -eq 0) {
        Write-Host (T 'OEM_FIRMWARE_NO_CANDIDATES')
        [void](Read-Host (T 'MENU_PRESS_ENTER'))
        return
    }

    Write-Host (T 'OEM_FIRMWARE_REPORT_DATE' @($Record.Name))
    $Index = 0
    foreach ($Candidate in $Candidates) {
        $Index++
        $Name = if ($Candidate.name) { $Candidate.name } else { 'BIOS' }
        $Name = $Name -replace '[\x00-\x1f\x7f]', ''
        $VersionText = [string]$Candidate.targetVersion -replace '[\x00-\x1f\x7f]', ''
        Write-Host ("[{0}] {1}  {2}" -f $Index, $Name, $VersionText)
    }
    $SupportUrl = switch -Regex ([string]$Status.manufacturer) {
        'Dell' { 'https://www.dell.com/support/home' }
        'HP|Hewlett' { 'https://support.hp.com/drivers' }
        'Lenovo' { 'https://pcsupport.lenovo.com/' }
    }
    if (-not $SupportUrl) {
        [void](Read-Host (T 'MENU_PRESS_ENTER'))
        return
    }
    Write-Host (T 'OEM_FIRMWARE_VENDOR_MANUAL' @($SupportUrl))
    $Selection = 0
    if ([int]::TryParse((Read-Host (T 'OEM_FIRMWARE_SELECT')), [ref]$Selection) -and
        $Selection -ge 1 -and $Selection -le $Candidates.Count) {
        Start-Process -FilePath $SupportUrl
    }
}

function Show-NetworkDiagnosticsMenu {
    Clear-Host
    Write-Host "============================================================"
    Write-Host (" {0}" -f (T "NETWORK_MENU_TITLE"))
    Write-Host (" {0}: {1} ({2})" -f (T "MENU_LANGUAGE"), (T "LANGUAGE_NAME"), $CurrentLanguage)
    Write-Host "============================================================"
    Write-Host ""
    Write-Host ("[1] {0}" -f (T "NETWORK_QUICK_DIAGNOSIS"))
    Write-Host ("[2] {0}" -f (T "NETWORK_TECHNICAL_REPORT"))
    Write-Host ("[3] {0}" -f (T "NETWORK_QUICK_DIAGNOSIS_SPEEDTEST"))
    Write-Host ("[4] {0}" -f (T "NETWORK_TECHNICAL_REPORT_SPEEDTEST"))
    Write-Host ""
    Write-Host ("[0] {0}" -f (T "NETWORK_MENU_RETURN"))
    Write-Host ""
}

function Invoke-MTNetworkDiagnosticsMenu {
    while ($true) {
        Show-NetworkDiagnosticsMenu
        $NetworkChoice = Read-Host (T "MENU_SELECTION")

        switch ($NetworkChoice) {
            "1" {
                $null = Invoke-MTNetworkQuickDiagnosis `
                    -ProjectRoot $Root `
                    -LanguageData $LanguageData

                Write-Host ""
                Write-Host (T "MENU_PRESS_ENTER")
                [void](Read-Host)
            }

            "2" {
                Clear-Host
                Write-Host (T "NETWORK_REPORT_GENERATING") -ForegroundColor Cyan
                Write-Host ""

                try {
                    $ReportResult = Invoke-MTNetworkTechnicalReport `
                        -ProjectRoot $Root `
                        -LanguageData $LanguageData `
                        -Version $Version

                    if ($ReportResult.Succeeded) {
                        Write-Host (
                            "[OK] {0}: {1}" -f
                            (T "NETWORK_REPORT_SAVED"),
                            $ReportResult.ReportPath
                        ) -ForegroundColor Green

                        if ($ReportResult.TopologyPath) {
                            Write-Host (
                                "[OK] {0}: {1}" -f
                                (T "NETWORK_TOPOLOGY_SAVED"),
                                $ReportResult.TopologyPath
                            ) -ForegroundColor Green
                        }

                        if ($ReportResult.RulesPath) {
                            Write-Host (
                                "[OK] {0}: {1}" -f
                                (T "NETWORK_RULES_SAVED"),
                                $ReportResult.RulesPath
                            ) -ForegroundColor Green
                        }
                    }
                    else {
                        Write-Host (
                            "[WARN] {0}: {1}" -f
                            (T "NETWORK_REPORT_SAVED"),
                            $ReportResult.ReportPath
                        ) -ForegroundColor Yellow
                    }
                }
                catch {
                    Write-Host (
                        "[ERROR] {0}: {1}" -f `
                        (T "NETWORK_REPORT_FAILED"),
                        $_.Exception.Message
                    ) -ForegroundColor Red

                    if (
                        $null -ne $_.InvocationInfo -and
                        -not [string]::IsNullOrWhiteSpace(
                            [string]$_.InvocationInfo.PositionMessage
                        )
                    ) {
                        Write-Host $_.InvocationInfo.PositionMessage -ForegroundColor DarkGray
                    }
                }

                Write-Host ""
                Write-Host (T "MENU_PRESS_ENTER")
                [void](Read-Host)
            }

            "3" {
                $null = Invoke-MTNetworkQuickDiagnosis `
                    -ProjectRoot $Root `
                    -LanguageData $LanguageData `
                    -SpeedTest

                Write-Host ""
                Write-Host (T "MENU_PRESS_ENTER")
                [void](Read-Host)
            }

            "4" {
                Clear-Host
                Write-Host (T "NETWORK_REPORT_GENERATING") -ForegroundColor Cyan
                Write-Host ""

                try {
                    $ReportResult = Invoke-MTNetworkTechnicalReport `
                        -ProjectRoot $Root `
                        -LanguageData $LanguageData `
                        -Version $Version `
                        -SpeedTest `
                        -OptionCode 'N4' `
                        -ReportType 'Technical-SpeedTest'

                    if ($ReportResult.Succeeded) {
                        Write-Host (
                            "[OK] {0}: {1}" -f
                            (T "NETWORK_REPORT_SAVED"),
                            $ReportResult.ReportPath
                        ) -ForegroundColor Green

                        if ($ReportResult.TopologyPath) {
                            Write-Host (
                                "[OK] {0}: {1}" -f
                                (T "NETWORK_TOPOLOGY_SAVED"),
                                $ReportResult.TopologyPath
                            ) -ForegroundColor Green
                        }

                        if ($ReportResult.RulesPath) {
                            Write-Host (
                                "[OK] {0}: {1}" -f
                                (T "NETWORK_RULES_SAVED"),
                                $ReportResult.RulesPath
                            ) -ForegroundColor Green
                        }

                        if ($ReportResult.SpeedTestPath) {
                            Write-Host (
                                "[OK] {0}: {1}" -f
                                (T "NETWORK_SPEEDTEST_SAVED"),
                                $ReportResult.SpeedTestPath
                            ) -ForegroundColor Green
                        }
                        elseif (
                            $null -ne $ReportResult.SpeedTest -and
                            $ReportResult.SpeedTest.Status -eq 'WARN'
                        ) {
                            Write-Host (
                                "[WARN] {0}" -f
                                $ReportResult.SpeedTest.ErrorMessage
                            ) -ForegroundColor Yellow
                        }
                    }
                }
                catch {
                    Write-Host (
                        "[ERROR] {0}: {1}" -f `
                        (T "NETWORK_REPORT_FAILED"),
                        $_.Exception.Message
                    ) -ForegroundColor Red

                    if (
                        $null -ne $_.InvocationInfo -and
                        -not [string]::IsNullOrWhiteSpace(
                            [string]$_.InvocationInfo.PositionMessage
                        )
                    ) {
                        Write-Host $_.InvocationInfo.PositionMessage -ForegroundColor DarkGray
                    }
                }

                Write-Host ""
                Write-Host (T "MENU_PRESS_ENTER")
                [void](Read-Host)
            }

            "0" {
                return
            }
        }
    }
}

function Invoke-MTLanguageMenu {
    try {
        $LanguageIds=@('en-US','it-IT','fr-FR','es-ES','de-DE','zh-CN','ja-JP')
        Write-Host ('[0] '+(T 'MT41_LANGUAGE_AUTO'))
        for($Index=0;$Index -lt $LanguageIds.Count;$Index++){
            $Resource=Get-Content -LiteralPath (Join-Path $Root ('languages/'+$LanguageIds[$Index]+'.json')) -Raw -Encoding UTF8 | ConvertFrom-Json
            Write-Host ('['+($Index+1)+'] '+$Resource.LANGUAGE_NAME)
        }
        $Selection=Read-Host (T 'MT41_LANGUAGE_PROMPT')
        if($Selection -notmatch '^[0-7]$'){return}
        $NewLanguage=if($Selection -eq '0'){'auto'}else{$LanguageIds[[int]$Selection-1]}
        Set-MTLanguagePreference -ProjectRoot $Root -Language $NewLanguage
        $script:MT4Settings.Language=$NewLanguage
        $Context=Import-MTLanguage -ProjectRoot $Root -Settings $script:MT4Settings
        $script:LanguageData=$Context.Data
        $script:LanguageResolution=$Context.Resolution
        $script:CurrentLanguage=$Context.Resolution.Language
        $env:MT_LANGUAGE=$script:CurrentLanguage
        foreach($Module in $Catalog){$Module.Name=T $Module.NameKey}
        $null=Initialize-MTRuntimeLocalization -ProjectRoot $Root -Language $script:CurrentLanguage
    }catch{
        Write-Host (T 'MT41_LANGUAGE_SAVE_FAILED') -ForegroundColor Yellow
        [void](Read-Host (T 'MENU_PRESS_ENTER'))
    }
}

function Select-Modules {
    while ($true) {
        Show-Menu
        $Choice = Read-Host (T "MENU_SELECTION")

        if ($Choice -match '^[Qq]$') {
            return $null
        }

        if ($Choice -match '^[Nn]$') {
            if ([bool]$MT4Settings.NetworkDiagnostics.Enabled) {
                Invoke-MTNetworkDiagnosticsMenu
            }
            continue
        }

        if ($Choice -match '^[Cc]$') {
            Start-Process notepad.exe $IniPath
            continue
        }

        if ($Choice -match '^[Ll]$') {
            Start-Process explorer.exe $ComputerLogsDir
            continue
        }

        if ($Choice -match '^[Tt]$') {
            Clear-Host
            $null = Invoke-MTSelfTest
            Write-Host ""
            Write-Host (T "MENU_PRESS_ENTER")
            [void](Read-Host)
            continue
        }

        if ($Choice -match '^[Pp]$') {
            if(-not (Get-MTManagementMenuAvailability $Root).Schedule){continue}
            Invoke-MTScheduleWizard -ProjectRoot $Root
            [void](Read-Host (T 'MENU_PRESS_ENTER'))
            continue
        }
        if ($Choice -match '^[Vv]$') {
            Invoke-MTUpdateMenu -ProjectRoot $Root -InstalledVersion $Version
            [void](Read-Host (T 'MENU_PRESS_ENTER'))
            continue
        }
        if ($Choice -match '^[Gg]$') {
            if(-not (Get-MTManagementMenuAvailability $Root).Preferences){continue}
            Invoke-MTPreferenceWizard -ProjectRoot $Root
            continue
        }
        if ($Choice -match '^[Hh]$') {
            Invoke-MTLanguageMenu
            continue
        }
        if ($Choice -match '^[Ff]$') {
            Show-MTFirmwareMenu
            continue
        }
if ($Choice -match '^[Ii]$') {
    Clear-Host
    Write-Host "============================================================"
    Write-Host " Maintenance Toolkit $Version"
    Write-Host "============================================================"
    Write-Host ""
    Write-Host ("{0}:" -f (T "INFO_AUTHOR"))
    Write-Host "    Luca Miselli"
    Write-Host "    https://www.kraugh.it"
    Write-Host ""
    Write-Host (T "INFO_DEVELOPED_WITH")
    Write-Host (T "INFO_DUCK")
    Write-Host ""
    Write-Host (T "INFO_THANKS")
    Write-Host ""
    Write-Host (T "MENU_PRESS_ENTER")
    [void](Read-Host)
    continue
}

        if ($Choice -match '^[Aa]$') {
            return @(
                $Catalog |
                Where-Object {
                    Get-IniBool $Config "Modules" $_.Key $false
                }
            )
        }

        $Ids = $Choice -split '[,; ]+' |
            Where-Object { $_ -match '^\d+$' } |
            ForEach-Object { [int]$_ }

        if (@($Ids).Count -gt 0) {
            $Selected = @($Catalog | Where-Object Id -in $Ids)

            if (@($Selected).Count -gt 0) {
                return $Selected
            }
        }
    }
}

function Invoke-MTToolkitSessionCore {
    param(
        [Parameter(Mandatory)]
        [array]$Selected
    )

    $SessionTimestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $SessionId = "${SessionTimestamp}_${ComputerLogName}_" + [guid]::NewGuid().ToString('N').Substring(0,8)
    $SessionDir = Join-Path $ComputerLogsDir $SessionId
    New-Item -ItemType Directory -Path $SessionDir -Force | Out-Null

    $env:MT_SESSION = $SessionId
    $env:MT_SESSION_DIR = $SessionDir
    $env:MT_RESULT = Join-Path $SessionDir "module_result.json"
    $env:MT_DEFER_INVENTORY_PUBLICATION='1'
    $global:MTNativeProcessEvents=[Collections.Generic.List[object]]::new()

    Remove-Item Env:MT_INVENTORY_LOCAL_PATH -ErrorAction SilentlyContinue
    Remove-Item Env:MT_INVENTORY_REMOTE_PATH -ErrorAction SilentlyContinue
    $env:MT_WINDOWS_UPDATE_ATTEMPTED = "0"
    $env:MT_WINDOWS_UPDATE_STATUS = "not_run"
    Remove-Item Env:MT_WINDOWS_UPDATE_ERROR_CODE -ErrorAction SilentlyContinue
    Remove-Item Env:MT_OEM_STATUS_PATH -ErrorAction SilentlyContinue
    Remove-Item Env:MT_NVIDIA_STATUS_PATH -ErrorAction SilentlyContinue
    Remove-Item Env:MT_WINGET_EXCEPTION_STATUS_PATH -ErrorAction SilentlyContinue

    # Inizializza i percorsi dei log solo dopo aver creato la sessione.
    Initialize-LogPaths

    $Results = [System.Collections.Generic.List[object]]::new()
    $Start = Get-Date

    Write-Main "============================================================"
    Write-Main ("MAINTENANCE TOOLKIT {0} - {1} {2}" -f $Version, (T "SESSION_LABEL"), $SessionId)
    Write-Main ("{0}: {1}" -f (T "SESSION_COMPUTER"), $env:COMPUTERNAME)
    Write-Main ("{0}: {1}" -f (T "SESSION_USER"), $env:USERNAME)
    Write-Main ("{0}:" -f (T "SESSION_SELECTED_MODULES"))

    foreach ($SelectedModule in $Selected) {
        Write-Main " - $($SelectedModule.Name)"
    }

    Write-Main "============================================================"

    foreach ($Module in $Selected) {
        Remove-Item $env:MT_RESULT -Force -ErrorAction SilentlyContinue
        Remove-Item Env:MT_MODULE_REASON -ErrorAction SilentlyContinue
        $Code=9001
        $ModuleStart = Get-Date

        Write-Main ("{0}: {1}" -f (T "SESSION_START_MODULE"), $Module.Name)

        try {
            & (Join-Path $ModulesDir $Module.File)

            $Code = $LASTEXITCODE
            if ($null -eq $Code) {
                $Code = 0
            }

            if (Test-Path $env:MT_RESULT) {
                $Result = Get-Content $env:MT_RESULT -Raw | ConvertFrom-Json
            }
            else {
                $Status = switch ($Code) {
                    0       { "OK" }
                    10      { "SKIP" }
                    20      { "WARN" }
                    default { "ERROR" }
                }

                $Result = [pscustomobject]@{
                    Module = $Module.Name
                    Status = $Status
                    Detail = "Exit code $Code"
                    RebootRequired = $false
                }
            }
        }
        catch {
            $Code=9001
            Write-ErrorLog "$($Module.Name): $($_.Exception.Message)"
            Write-ErrorLog $_.InvocationInfo.PositionMessage

            $Result = [pscustomobject]@{
                Module = $Module.Name
                Status = "ERROR"
                Detail = $_.Exception.Message
                RebootRequired = $false
            }
        }

        # module_result.json is a compatibility hand-off, not a session artifact.
        Remove-Item $env:MT_RESULT -Force -ErrorAction SilentlyContinue

        $Results.Add([pscustomobject]@{
            Module = $Module.Name
            ModuleKey = $Module.Key
            Status = $Result.Status
            ReasonCode = $(if($env:MT_MODULE_REASON){$env:MT_MODULE_REASON}elseif($Result.Status -eq 'ERROR'){'module_failed'}elseif($Result.Status -eq 'SKIP'){'module_skipped'}elseif($Result.Status -eq 'WARN'){'module_warning'}else{'completed'})
            ExitCode = $Code
            DurationMs = [long]((Get-Date)-$ModuleStart).TotalMilliseconds
            Duration = ((Get-Date) - $ModuleStart).ToString("hh\:mm\:ss")
            Detail = $Result.Detail
            RebootRequired = [bool]$Result.RebootRequired
        })

        if (
            $Result.Status -eq "ERROR" -and
            -not (Get-IniBool $Config "General" "ContinueOnError" $true)
        ) {
            break
        }
    }

    # Finalize the maintenance section of the already collected inventory
    # without repeating the expensive hardware/software collection.
    if (-not [string]::IsNullOrWhiteSpace($env:MT_INVENTORY_LOCAL_PATH)) {
        $WuAttempted = $env:MT_WINDOWS_UPDATE_ATTEMPTED -eq "1"
        $WuStatus = if ($env:MT_WINDOWS_UPDATE_STATUS -in @("ok", "error", "not_run")) {
            $env:MT_WINDOWS_UPDATE_STATUS
        }
        else {
            "not_run"
        }
        $WuErrorCode = if ([string]::IsNullOrWhiteSpace($env:MT_WINDOWS_UPDATE_ERROR_CODE)) {
            $null
        }
        else {
            $env:MT_WINDOWS_UPDATE_ERROR_CODE
        }

        $InventoryFinalizeWarnings = [System.Collections.Generic.List[string]]::new()
        foreach ($InventoryPath in @($env:MT_INVENTORY_LOCAL_PATH, $env:MT_INVENTORY_REMOTE_PATH)) {
            if ([string]::IsNullOrWhiteSpace($InventoryPath)) {
                continue
            }

            try {
                Update-MTInventoryWindowsUpdateStatus `
                    -Path $InventoryPath `
                    -Attempted $WuAttempted `
                    -Status $WuStatus `
                    -ErrorCode $WuErrorCode
            }
            catch {
                $InventoryFinalizeWarnings.Add($_.Exception.Message)
                Write-WarnLog ("Inventory finalization failed: {0}" -f $_.Exception.Message) "INVENTORY"
            }
        }

        if ($InventoryFinalizeWarnings.Count -gt 0) {
            $InventoryModuleName = ($Catalog | Where-Object Key -eq "Inventory" | Select-Object -First 1).Name
            $InventoryResult = $Results | Where-Object Module -eq $InventoryModuleName | Select-Object -First 1
            if ($null -ne $InventoryResult) {
                if ($InventoryResult.Status -ne "ERROR") {
                    $InventoryResult.Status = "WARN"
                }
                $InventoryResult.Detail = "{0} | inventory_finalization_failed" -f $InventoryResult.Detail
            }
        }

        if (
            -not [string]::IsNullOrWhiteSpace($env:MT_OEM_STATUS_PATH) -and
            (Test-Path -LiteralPath $env:MT_OEM_STATUS_PATH -PathType Leaf)
        ) {
            try {
                $OemStatus = Get-Content `
                    -LiteralPath $env:MT_OEM_STATUS_PATH `
                    -Raw `
                    -Encoding UTF8 |
                    ConvertFrom-Json

                foreach ($InventoryPath in @($env:MT_INVENTORY_LOCAL_PATH, $env:MT_INVENTORY_REMOTE_PATH)) {
                    if (-not [string]::IsNullOrWhiteSpace($InventoryPath)) {
                        Update-MTInventoryOemStatus `
                            -Path $InventoryPath `
                            -OemStatus $OemStatus
                    }
                }
            }
            catch {
                Write-WarnLog `
                    ("OEM inventory finalization failed: {0}" -f $_.Exception.Message) `
                    "OEM"
            }
        }
        if (-not [string]::IsNullOrWhiteSpace($env:MT_WINGET_EXCEPTION_STATUS_PATH) -and (Test-Path -LiteralPath $env:MT_WINGET_EXCEPTION_STATUS_PATH)) {
            try {
                $WingetExceptions=Get-Content -LiteralPath $env:MT_WINGET_EXCEPTION_STATUS_PATH -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($InventoryPath in @($env:MT_INVENTORY_LOCAL_PATH,$env:MT_INVENTORY_REMOTE_PATH)) {
                    if (-not [string]::IsNullOrWhiteSpace($InventoryPath)) {
                        Update-MTInventoryWingetExceptionsStatus -Path $InventoryPath -WingetExceptionsStatus $WingetExceptions
                    }
                }
            }
            catch { Write-WarnLog (Get-MTRuntimeText 'WINGET_EXCEPTION_FINALIZE' @($_.Exception.Message)) 'WINGET' }
        }
        if (
            -not [string]::IsNullOrWhiteSpace($env:MT_NVIDIA_STATUS_PATH) -and
            (Test-Path -LiteralPath $env:MT_NVIDIA_STATUS_PATH -PathType Leaf)
        ) {
            try {
                $GpuDriverStatus = Get-Content `
                    -LiteralPath $env:MT_NVIDIA_STATUS_PATH `
                    -Raw `
                    -Encoding UTF8 |
                    ConvertFrom-Json

                foreach ($InventoryPath in @($env:MT_INVENTORY_LOCAL_PATH, $env:MT_INVENTORY_REMOTE_PATH)) {
                    if (-not [string]::IsNullOrWhiteSpace($InventoryPath)) {
                        Update-MTInventoryGpuDriverStatus `
                            -Path $InventoryPath `
                            -GpuDriverStatus $GpuDriverStatus
                    }
                }
            }
            catch {
                Write-WarnLog `
                    ("NVIDIA inventory finalization failed: {0}" -f $_.Exception.Message) `
                    "NVIDIA"
                $InventoryModuleName = ($Catalog | Where-Object Key -eq "Inventory" | Select-Object -First 1).Name
                $InventoryResult = $Results | Where-Object Module -eq $InventoryModuleName | Select-Object -First 1
                if ($null -ne $InventoryResult) {
                    if ($InventoryResult.Status -ne "ERROR") { $InventoryResult.Status = "WARN" }
                    $InventoryResult.Detail = "{0} | nvidia_inventory_finalization_failed" -f $InventoryResult.Detail
                }
            }
        }
    }

    $End = Get-Date
    $Reboot = @($Results | Where-Object RebootRequired).Count -gt 0
    $Errors = @($Results | Where-Object Status -eq "ERROR").Count
    $Warnings = @($Results | Where-Object Status -eq "WARN").Count
    if($MT41UpdateWarning){$Warnings++;Write-WarnLog (T 'MT41_UPDATE_WARN') 'MTUpdate'}

    $Txt = Join-Path $SessionDir "riepilogo.txt"
    $Csv = Join-Path $SessionDir "riepilogo.csv"
    $Html = Join-Path $SessionDir "riepilogo.html"

    $Signature = @(
        "============================================================",
        "                 Maintenance Toolkit $Version",
        "============================================================",
        "",
        ("{0}:" -f (T "INFO_AUTHOR")),
        "    Luca Miselli",
        "    https://www.kraugh.it",
        "",
        (T "INFO_DEVELOPED_WITH"),
        (T "INFO_DUCK"),
        "",
        (T "INFO_THANKS"),
        "",
        "============================================================"
    )

    $Lines = @(
        "MAINTENANCE TOOLKIT $Version",
        ("{0}: {1}" -f (T "SESSION_LABEL"), $SessionId),
        ("{0}: {1}" -f (T "SESSION_COMPUTER"), $env:COMPUTERNAME),
        ("{0}: {1}" -f (T "SESSION_START"), $Start.ToString('yyyy-MM-dd HH:mm:ss')),
        ("{0}: {1}" -f (T "SESSION_END"), $End.ToString('yyyy-MM-dd HH:mm:ss')),
        ("{0}: {1}" -f (T "SESSION_DURATION"), ($End-$Start).ToString('hh\:mm\:ss')),
        "",
        ("{0,-30} {1,-9} {2,-10} {3}" -f (T "TABLE_MODULE"), (T "TABLE_STATUS"), (T "TABLE_DURATION"), (T "TABLE_DETAIL")),
        ("-" * 110)
    )

    foreach ($Result in $Results) {
        $Lines += (
            "{0,-30} {1,-7} {2,-10} {3}" -f
            $Result.Module,
            $Result.Status,
            $Result.Duration,
            $Result.Detail
        )
    }

    $Lines += @(
        "",
        ("{0}: {1}" -f (T "SESSION_ERRORS"), $Errors),
        ("{0}: {1}" -f (T "SESSION_WARNINGS"), $Warnings),
        ("{0}: {1}" -f (T "SESSION_REBOOT_REQUIRED"), $(if($Reboot){T "YES"}else{T "NO"})),
        ("{0}: {1}" -f (T "SESSION_AUTO_REBOOT"), (T "NEVER")),
        ""
    )

    $Lines += $Signature

    $Lines | Set-Content -LiteralPath $Txt -Encoding UTF8
    $Results | Export-Csv -LiteralPath $Csv -NoTypeInformation -Encoding UTF8
    [pscustomobject]@{schemaVersion='1.0';version=$Version;session=$SessionId;startedAt=$Start.ToString('o');endedAt=$End.ToString('o');results=@($Results.ToArray());rebootRequired=$Reboot;updatePreparationWarning=[bool]$MT41UpdateWarning} |
        ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $SessionDir 'maintenance-summary.json') -Encoding UTF8

    if (Get-IniBool $Config "General" "GenerateHtmlReport" $true) {
        Add-Type -AssemblyName System.Web

        $Rows = foreach ($Result in $Results) {
            $Class = $Result.Status.ToLower()
            $ModuleText = [System.Web.HttpUtility]::HtmlEncode([string]$Result.Module)
            $StatusText = [System.Web.HttpUtility]::HtmlEncode([string]$Result.Status)
            $DurationText = [System.Web.HttpUtility]::HtmlEncode([string]$Result.Duration)
            $DetailText = [System.Web.HttpUtility]::HtmlEncode([string]$Result.Detail)

            "<tr class='$Class'><td>$ModuleText</td><td>$StatusText</td><td>$DurationText</td><td>$DetailText</td></tr>"
        }

        @"
<!doctype html>
<html lang="$CurrentLanguage">
<head>
<meta charset="utf-8">
<title>Maintenance Toolkit $Version - $SessionId</title>
<style>
body{font-family:Segoe UI,Arial;margin:32px;background:#f5f5f5;color:#222}
main{background:white;padding:24px;border-radius:10px;max-width:1200px;margin:auto}
table{border-collapse:collapse;width:100%}
th,td{padding:9px;border:1px solid #ccc;text-align:left;vertical-align:top}
.ok{background:#e7f6e7}
.warn{background:#fff4cc}
.error{background:#ffdede}
.skip{background:#eee}
footer{margin-top:28px;padding-top:18px;border-top:1px solid #bbb;text-align:center;line-height:1.5}
</style>
</head>
<body>
<main>
<h1>Maintenance Toolkit $Version</h1>
<p>
<b>$(T "SESSION_COMPUTER"):</b> $env:COMPUTERNAME<br>
<b>$(T "SESSION_LABEL"):</b> $SessionId<br>
<b>$(T "SESSION_DURATION"):</b> $(($End-$Start).ToString('hh\:mm\:ss'))<br>
<b>$(T "SESSION_REBOOT_REQUIRED"):</b> $(if($Reboot){T "YES"}else{T "NO"})<br>
<b>$(T "SESSION_AUTO_REBOOT"):</b> $(T "NEVER")
</p>
<table>
<thead>
<tr><th>$(T "TABLE_MODULE")</th><th>$(T "TABLE_STATUS")</th><th>$(T "TABLE_DURATION")</th><th>$(T "TABLE_DETAIL")</th></tr>
</thead>
<tbody>
$($Rows -join "`n")
</tbody>
</table>
<footer>
<strong>Maintenance Toolkit $Version</strong><br>
$(T "INFO_AUTHOR"): Luca Miselli —
<a href="https://www.kraugh.it">www.kraugh.it</a><br>
$(T "INFO_DEVELOPED_WITH") $(T "INFO_DUCK")<br>
$(T "INFO_THANKS")
</footer>
</main>
</body>
</html>
"@ | Set-Content -LiteralPath $Html -Encoding UTF8
    }

    Write-Host ""
    $Lines | ForEach-Object { Write-Host $_ }

    Write-Host ""
    Write-Host "============================================================"
    Write-Host (T "SESSION_QUICK_SUMMARY")
    Write-Host "============================================================"
    Write-Host ""
    Write-Host ("{0}:" -f (T "SESSION_EXECUTED"))

    foreach ($Result in $Results) {
        $Marker = switch ($Result.Status) {
            "OK"    { "[OK]  " }
            "WARN"  { "[WARN]" }
            "ERROR" { "[ERR] " }
            "SKIP"  { "[SKIP]" }
            default { "[?]   " }
        }
        Write-Host ("  {0} {1}" -f $Marker, $Result.Module)
    }

    $ExecutedNames = @($Results | ForEach-Object Module)
    $NotExecuted = @($Catalog | Where-Object { $_.Name -notin $ExecutedNames })

    Write-Host ""
    Write-Host ("{0}:" -f (T "SESSION_NOT_EXECUTED"))
    if (@($NotExecuted).Count -eq 0) { Write-Host ("  {0}" -f (T "SESSION_NONE")) }
    else { foreach ($Missing in $NotExecuted) { Write-Host "  [ ] $($Missing.Name)" } }

    Write-Host ""
    Write-Host ("{0}: {1}" -f (T "SESSION_ERRORS"), $Errors)
    Write-Host ("{0}: {1}" -f (T "SESSION_WARNINGS"), $Warnings)
    Write-Host ("{0}: {1}" -f (T "SESSION_REBOOT_REQUIRED"), $(if($Reboot){T "YES"}else{T "NO"}))
    Write-Host ("{0}: {1}" -f (T "SESSION_DURATION"), ($End-$Start).ToString('hh\:mm\:ss'))
    Write-Host "============================================================"

    Write-Main ("{0}: {1}" -f (T "SESSION_TXT_SUMMARY"), $Txt)
    Write-Main ("{0}: {1}" -f (T "SESSION_HTML_SUMMARY"), $Html)

    $Retention = [int](Get-IniValue $Config "General" "LogRetentionDays" 90)

    Get-ChildItem $ComputerLogsDir -Directory -ErrorAction SilentlyContinue |
        Where-Object LastWriteTime -lt (Get-Date).AddDays(-$Retention) |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

    try {
        $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
        $principal=[Security.Principal.WindowsPrincipal]::new($identity)
        $execution=New-MTSessionExecutionEvidence -SessionId $SessionId -Started $Start -Ended $End -Catalog $Catalog -Selected $Selected -Results $Results.ToArray() -SessionPath $SessionDir -IncludeLogs (Get-IniBool $Config 'Reporting' 'IncludeSessionLogs' $true) -IsSystem $identity.IsSystem -IsElevated ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
        $execution|ConvertTo-Json -Depth 20|Set-Content -LiteralPath (Join-Path $SessionDir 'execution.json') -Encoding UTF8
        if($env:MT_INVENTORY_LOCAL_PATH){
            Update-MTInventoryExecutionEvidence -Path $env:MT_INVENTORY_LOCAL_PATH -Execution $execution
            $published=Publish-MTFinalInventoryEvidence -LocalPath $env:MT_INVENTORY_LOCAL_PATH -Destination $env:MT_INVENTORY_SHARE -SessionPath $SessionDir
            if($published.status -eq 'warning'){throw $published.errorCode}
        }
    } catch {
        $Warnings++
        Write-WarnLog (T 'EVIDENCE_PUBLICATION_FAILED') 'JSON'
    }
    Remove-Item Env:MT_DEFER_INVENTORY_PUBLICATION -ErrorAction SilentlyContinue
    $Publication=Publish-MTSessionJson -SessionPath $SessionDir -Destination $JsonReportDestination
    if ($Publication.Status -eq 'WARN') {
        $Warnings++
        Write-WarnLog (T 'MT41_PUBLICATION_FAILED') 'JSON'
    }
    return [pscustomobject]@{
        Errors = $Errors
        Warnings = $Warnings
    }
}

# Autotest e controllo aggiornamenti da riga di comando.
function Invoke-ToolkitSession {
    param($Selected)
    $SessionMutex=$null
    try {
        if(-not $script:MT41Lock){$SessionMutex=Enter-MTInstallationLock $Root}
        Assert-MTNoPendingRecovery $Root
        Invoke-MTToolkitSessionCore -Selected $Selected
    }finally{Exit-MTInstallationLock $SessionMutex}
}

$script:MT41Lock=$null
$MT41Resume=$null
$MT41UpdateWarning=$false
try {
if($ResumeTransaction) {
    $script:MT41Lock=Enter-MTInstallationLock $Root 120
    $MT41Resume=Receive-MTResume $Root $ResumeTransaction
    $ResumeArgs=@($MT41Resume.resumeArguments)
    if($ResumeArgs.Count){
        if($ResumeArgs[0] -notin @('maintenance','analysis')){throw 'MT41_STATE_INVALID'}
        $ScheduledMode=$ResumeArgs[0]
        $JsonReportDestination=if($ResumeArgs.Count -gt 1){$ResumeArgs[1]}else{''}
        if($ScheduledMode -eq 'maintenance'){$RunAll=$true}else{$Only=@('Connectivity','Inventory','NetworkReport','DiskHealth','NVIDIA')}
        $env:MT_INTERACTIVE='0'
    }
    if($MT41Resume.errorCode){$MT41UpdateWarning=$true;Write-Host (T 'MT41_UPDATE_WARN') -ForegroundColor Yellow}
}
if($ScheduledMode -and $ScheduledMode -ne 'updates' -and -not $ResumeTransaction){
    $script:MT41Lock=Enter-MTInstallationLock $Root
    Assert-MTNoPendingRecovery $Root
    $UpdatePolicy=Get-MTSelfUpdateConfiguration $Root
    if($UpdatePolicy.Status -ne 'Valid'){$MT41UpdateWarning=$true;Write-Host (T 'MT41_CONFIG_INVALID') -ForegroundColor Yellow}
    if($UpdatePolicy.CanInstall -and $UpdatePolicy.AutomaticInstallEnabled){
        try {
            $Transaction=New-MTPreparedUpdate $Root $Version @($ScheduledMode,$JsonReportDestination)
            Start-MTPreparedHelper $Transaction
            exit 0
        }catch{
            if($_.Exception.Message -ne 'MT41_NO_NEW_VERSION'){
                $MT41UpdateWarning=$true
                Write-Host (T 'MT41_UPDATE_WARN') -ForegroundColor Yellow
            }
        }
    } else {
        $Detection=Invoke-MTUpdateCheck
        if($Detection.Status -eq 'ERROR'){$MT41UpdateWarning=$true}
    }
}
if ($SelfTest) {
    $SelfTestOutcome = Invoke-MTSelfTest

    if ($SelfTestOutcome.Errors -gt 0) {
        exit 1
    }

    if ($SelfTestOutcome.Warnings -gt 0) {
        exit 20
    }

    exit 0
}

if ($CheckUpdates) {
    $UpdateOutcome = Invoke-MTUpdateCheck

    if ($ScheduledMode -eq 'updates') {
        $UpdateSession=Join-Path $ComputerLogsDir ((Get-Date -Format 'yyyyMMdd-HHmmss') + '_updates_' + [guid]::NewGuid().ToString('N').Substring(0,8))
        New-Item -ItemType Directory -Path $UpdateSession -Force | Out-Null
        $UpdateOutcome | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $UpdateSession 'update-check.json') -Encoding UTF8
        $Publication=Publish-MTSessionJson -SessionPath $UpdateSession -Destination $JsonReportDestination
        if ($Publication.Status -eq 'WARN') { Write-Host (T 'MT41_PUBLICATION_FAILED'); exit 20 }
    }

    if ($UpdateOutcome.Status -eq "ERROR") {
        exit 20
    }

    if ($UpdateOutcome.Status -eq "UPDATE_AVAILABLE") {
        exit 10
    }

    exit 0
}

# Modalità non interattiva tramite parametri.
if ($RunAll -or ($Only -and $Only.Count -gt 0)) {
    $Selected = if ($RunAll) {
        @(
            $Catalog |
            Where-Object {
                Get-IniBool $Config "Modules" $_.Key $false
            }
        )
    }
    else {
        @($Catalog | Where-Object Key -in $Only)
    }

    if (@($Selected).Count -eq 0) {
        exit 0
    }

    $Outcome = Invoke-ToolkitSession -Selected $Selected

    if ($Outcome.Errors -gt 0) {
        exit 1
    }

    if ($Outcome.Warnings -gt 0) {
        exit 20
    }

    if($MT41UpdateWarning){exit 20}

    exit 0
}
# Modalità interattiva: dopo ogni esecuzione torna al menu oppure esce.
while ($true) {
    $Selected = Select-Modules

    if ($null -eq $Selected) {
        exit 0
    }

    if (@($Selected).Count -eq 0) {
        continue
    }

    $null = Invoke-ToolkitSession -Selected $Selected

    Write-Host ""
    Write-Host "============================================================"
    Write-Host ("[M] {0}" -f (T "MENU_RETURN"))
    Write-Host ("[Q] {0}" -f (T "MENU_EXIT"))
    Write-Host "============================================================"
    Write-Host ""

    while ($true) {
        $NextAction = Read-Host (T "MENU_SELECTION")

        if ($NextAction -match '^[Mm]$') {
            break
        }

        if ($NextAction -match '^[Qq]$') {
            exit 0
        }
    }
}
} catch {
    $Code=$_.Exception.Message
    if($Code -notmatch '^MT41_[A-Z_]+$'){$Code='MT41_TASK_FAILED'}
    Write-Host (T $Code) -ForegroundColor Red
    exit 1
} finally {
    Exit-MTInstallationLock $script:MT41Lock
    if($MT41Resume -and $MT41Resume.phase -eq 'Consumed'){
        Remove-MTUpdateWork (Get-MTUpdateStatePath $Root) $MT41Resume.id
    }
}
