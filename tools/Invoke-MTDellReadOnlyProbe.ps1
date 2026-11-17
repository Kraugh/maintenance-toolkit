#requires -Version 5.1
<# Developer diagnostic only. Invoked by the companion one-shot SYSTEM task.
   Does not import or start MT maintenance. Native Dell logs remain private. #>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$OutputDirectory,
      [Parameter(Mandatory)][string]$VendorWorkDirectory)
$ErrorActionPreference = 'Stop'

function Get-ProbeScanOutcome {
    param([int]$ProcessCode, [string]$LogText, [Nullable[int]]$ReportCount, [bool]$TimedOut = $false)
    $matches = [regex]::Matches($LogText, 'program exited with return code:\s*(-?\d+)', 'IgnoreCase')
    $native = $null
    if ($matches.Count) { $native = [int]$matches[$matches.Count - 1].Groups[1].Value }
    $effective = $ProcessCode
    if ($null -ne $native -and $ProcessCode -in @(0,1,5,500)) { $effective = $native }
    $status = 'failed'
    if ($TimedOut) { $status = 'timeout' }
    elseif ($effective -eq 500 -and ($null -eq $ReportCount -or $ReportCount -eq 0)) { $status = 'no_applicable_updates' }
    elseif ($effective -eq 5) { $status = 'reboot_pending' }
    elseif ($effective -eq 0 -and $null -ne $ReportCount -and $ReportCount -gt 0) { $status = 'updates_available' }
    elseif ($effective -eq 0 -or $effective -eq 500) { $status = 'incomplete_evidence' }
    [pscustomobject]@{ processCode=$ProcessCode; nativeCode=$native; effectiveCode=$effective; status=$status; reportCount=$ReportCount; timedOut=$TimedOut }
}

function Get-ProbeReportCount {
    param([string]$XmlText)
    $settings = New-Object System.Xml.XmlReaderSettings
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null
    $reader = [System.Xml.XmlReader]::Create((New-Object IO.StringReader($XmlText)), $settings)
    try {
        $doc = New-Object System.Xml.XmlDocument
        $doc.XmlResolver = $null
        $doc.Load($reader)
        if ($doc.DocumentElement.LocalName -ne 'updates') { throw 'UNRECOGNIZED_REPORT_ROOT' }
        return $doc.SelectNodes("/*[local-name()='updates']/*[local-name()='update']").Count
    } finally { $reader.Dispose() }
}

function New-ProbeScanArguments {
    param(
        [ValidateSet('bios','firmware,driver,application,others')][string]$Types,
        [string]$ReportPath, [string]$LogPath
    )
    if ([IO.Path]::GetExtension($ReportPath) -ne '.xml' -or [IO.Path]::GetExtension($LogPath) -ne '.log') { throw 'INVALID_SCAN_OUTPUT_EXTENSION' }
    if ($ReportPath.Contains('"') -or $LogPath.Contains('"')) { throw 'INVALID_SCAN_OUTPUT_QUOTE' }
    return '/scan -updateType={0} -report="{1}" -outputLog="{2}" -silent' -f $Types,$ReportPath,$LogPath
}

function Get-ProbeVendorPaths {
    param([string]$WorkRoot, [ValidateSet('bios','non-bios')][string]$Name)
    $root = [IO.Path]::GetFullPath($WorkRoot)
    if ([IO.Path]::GetDirectoryName($root) -ne 'C:\Kraugh-MT-Work' -or [IO.Path]::GetFileName($root) -notmatch '^Issue29-[a-f0-9]{32}$') { throw 'UNEXPECTED_VENDOR_WORK_DIRECTORY' }
    $folder = Join-Path $root $Name
    return @{folder=$folder; report=(Join-Path $folder 'report.xml'); log=(Join-Path $folder 'dcu.log')}
}

function ConvertTo-ProbeRestorePoints {
    param([object[]]$Points, [datetime]$Now = (Get-Date))
    foreach ($point in $Points) {
        $created = $null
        try {
            $created = if ($point.CreationTime -is [datetime]) { $point.CreationTime }
                else { [Management.ManagementDateTimeConverter]::ToDateTime([string]$point.CreationTime) }
        } catch { }
        [pscustomobject]@{
            sequence=[int]$point.SequenceNumber; eventType=[int]$point.EventType
            createdAt=$(if ($created) { $created.ToString('o') } else { $null })
            reusable24h=($null -ne $created -and [int]$point.EventType -eq 100 -and $created -le $Now -and $created -ge $Now.AddHours(-24))
        }
    }
}

function Read-ProbeRegistryValue {
    param([string]$SubKey, [string]$Name)
    $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($SubKey, $false)
    try {
        if ($null -eq $key -or $Name -notin $key.GetValueNames()) { return @{present=$false; value=$null; kind=$null} }
        return @{present=$true; value=$key.GetValue($Name); kind=[string]$key.GetValueKind($Name)}
    } finally { if ($null -ne $key) { $key.Dispose() } }
}

function Read-ProbeSnapshot {
    $os = Get-CimInstance Win32_OperatingSystem
    $restoreError = $null
    $points = @()
    try { $points = @(ConvertTo-ProbeRestorePoints -Points @(Get-ComputerRestorePoint -ErrorAction Stop)) }
    catch { $restoreError = $_.FullyQualifiedErrorId }
    [ordered]@{
        capturedAt=(Get-Date).ToString('o'); osVersion=$os.Version; osBuild=$os.BuildNumber
        osRevision=Read-ProbeRegistryValue 'SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'UBR'
        bootTime=$os.LastBootUpTime.ToString('o')
        frequency=Read-ProbeRegistryValue 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency'
        disableSR=Read-ProbeRegistryValue 'SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' 'DisableSR'
        disableConfig=Read-ProbeRegistryValue 'SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' 'DisableConfig'
        restorePoints=$points; restoreReadError=$restoreError
        services=@(Get-Service -Name 'DellClientManagementService','VSS','swprv','wuauserv','BITS' -ErrorAction SilentlyContinue | Select-Object Name,Status)
        sessionTypes=@(Get-CimInstance Win32_LogonSession | Where-Object LogonType -in @(2,10) | Group-Object LogonType | ForEach-Object { @{type=[int]$_.Name; count=$_.Count} })
        rebootPendingCBS=(Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
        rebootPendingWU=(Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
    }
}

function Invoke-ProbeDcuScan {
    param([string]$Executable, [ValidateSet('bios','firmware,driver,application,others')][string]$Types, [string]$Name)
    $folder = Join-Path $OutputDirectory $Name
    New-Item -ItemType Directory -Path $folder -ErrorAction Stop | Out-Null
    $nativePaths = Get-ProbeVendorPaths -WorkRoot $VendorWorkDirectory -Name $Name
    $nativeFolder = $nativePaths.folder
    New-Item -ItemType Directory -Path $nativeFolder -ErrorAction Stop | Out-Null
    # Dell documents a .xml path. Some versions create a directory at that
    # path containing DCUApplicableUpdates.xml; support both without retrying.
    $reportOutput = $nativePaths.report
    $logPath = $nativePaths.log
    # Only this fixed /scan command may start a vendor process.
    $arguments = New-ProbeScanArguments -Types $Types -ReportPath $reportOutput -LogPath $logPath
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $Executable; $info.Arguments = $arguments
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $info
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $timeout = $false
    try {
        if (-not $process.Start()) { throw 'DCU_START_FAILED' }
        # Drain both streams concurrently to avoid a full-pipe deadlock.
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        while (-not $process.WaitForExit(1000)) {
            if ($clock.Elapsed.TotalSeconds -ge 600) {
                $timeout = $true
                # Only the diagnostic CLI process owned by this invocation.
                $process.Kill(); $process.WaitForExit()
                break
            }
        }
        $code = $process.ExitCode
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $folder 'stdout.txt') -Encoding UTF8
        $stderr.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $folder 'stderr.txt') -Encoding UTF8
    } finally { $clock.Stop(); $process.Dispose() }
    $text = if (Test-Path -LiteralPath $logPath) { [string](Get-Content -LiteralPath $logPath -Raw) } else { '' }
    $count = $null; $reportError = $null
    $reportPath = if (Test-Path -LiteralPath $reportOutput -PathType Leaf) { $reportOutput }
        else { Join-Path $reportOutput 'DCUApplicableUpdates.xml' }
    if (Test-Path -LiteralPath $reportPath) {
        try { $count = Get-ProbeReportCount -XmlText (Get-Content -LiteralPath $reportPath -Raw) }
        catch { $reportError = $_.FullyQualifiedErrorId }
    }
    $outcome = Get-ProbeScanOutcome -ProcessCode $code -LogText $text -ReportCount $count -TimedOut $timeout
    $outcome | Add-Member -NotePropertyMembers @{
        name=$Name; arguments=$arguments.Replace($VendorWorkDirectory,'<vendor-work>'); elapsedSeconds=[math]::Round($clock.Elapsed.TotalSeconds,1)
        reportError=$reportError; selfUpdateObserved=($text -match 'performing a self update|pending self-update installation')
        logHash=$(if (Test-Path -LiteralPath $logPath) { (Get-FileHash -LiteralPath $logPath).Hash } else { $null })
        reportHash=$(if (Test-Path -LiteralPath $reportPath) { (Get-FileHash -LiteralPath $reportPath).Hash } else { $null })
        consoleOutputCaptured=$true
    }
    if ($reportError) { $outcome.status = 'incomplete_evidence' }
    return $outcome
}

if ($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess) { throw 'WINDOWS_POWERSHELL_51_X64_REQUIRED' }
if ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -ne 'S-1-5-18') { throw 'SYSTEM_REQUIRED' }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
if ([IO.Path]::GetDirectoryName($OutputDirectory) -ne 'C:\ProgramData' -or [IO.Path]::GetFileName($OutputDirectory) -notmatch '^MaintenanceToolkit-Issue29-\d{8}-\d{6}-[a-f0-9]{8}$') { throw 'UNEXPECTED_OUTPUT_DIRECTORY' }
$VendorWorkDirectory = [IO.Path]::GetFullPath($VendorWorkDirectory)
if ([IO.Path]::GetDirectoryName($VendorWorkDirectory) -ne 'C:\Kraugh-MT-Work' -or [IO.Path]::GetFileName($VendorWorkDirectory) -notmatch '^Issue29-[a-f0-9]{32}$') { throw 'UNEXPECTED_VENDOR_WORK_DIRECTORY' }
$result = [ordered]@{ schemaVersion=1; status='Started'; identitySid='S-1-5-18'; maintenanceExecuted=$false; installationRequested=$false; rebootRequested=$false; scans=@(); error=$null }
$resultPath = Join-Path $OutputDirectory 'summary.json'
try {
    $machine = Get-CimInstance Win32_ComputerSystem
    if ($machine.Manufacturer -notmatch '^Dell\b') { throw 'DELL_REQUIRED' }
    $result.model = $machine.Model
    $result.biosVersion = (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
    $result.before = Read-ProbeSnapshot
    $executables = @("$env:ProgramFiles\Dell\CommandUpdate\dcu-cli.exe", "${env:ProgramFiles(x86)}\Dell\CommandUpdate\dcu-cli.exe")
    $exe = $executables | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $exe) { throw 'DCU_NOT_INSTALLED_NO_BOOTSTRAP' }
    $signature = Get-AuthenticodeSignature -LiteralPath $exe
    if ($signature.Status -ne 'Valid' -or $null -eq $signature.SignerCertificate -or $signature.SignerCertificate.Subject -notmatch '(?:^|,\s*)O=Dell Technologies Inc\.(?:,|$)') { throw 'DELL_SIGNATURE_INVALID' }
    $result.dcu = @{version=(Get-Item -LiteralPath $exe).VersionInfo.FileVersion; hash=(Get-FileHash -LiteralPath $exe).Hash; signerThumbprint=$signature.SignerCertificate.Thumbprint}
    if (@(Get-Process -Name 'dcu-cli','DellCommandUpdate','DellCommandUpdateApp_Setup','msiexec' -ErrorAction SilentlyContinue).Count) { throw 'CONCURRENT_UPDATE_PROCESS' }
    if (@(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'MaintenanceToolkit.exe' -or $_.CommandLine -match '(?i)MaintenanceToolkit\.ps1' }).Count) { throw 'MT_PROCESS_RUNNING' }
    foreach ($scan in @(@{Name='bios'; Types='bios'}, @{Name='non-bios'; Types='firmware,driver,application,others'})) {
        $outcome = Invoke-ProbeDcuScan -Executable $exe -Types $scan.Types -Name $scan.Name
        $result.scans += $outcome
        $result | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $resultPath -Encoding UTF8
        if ($outcome.timedOut -or $outcome.selfUpdateObserved) { throw 'SCAN_STOPPED_TIMEOUT_OR_VENDOR_SELF_UPDATE' }
        if ($outcome.status -eq 'failed') { throw 'DCU_SCAN_FAILED_NO_FURTHER_SCAN' }
        if ((Get-FileHash -LiteralPath $exe).Hash -ne $result.dcu.hash) { throw 'DCU_CHANGED_DURING_SCAN' }
    }
    $result.after = Read-ProbeSnapshot
    $result.dcuHashAfter = (Get-FileHash -LiteralPath $exe).Hash
    $result.stateChanged = (($result.before.frequency | ConvertTo-Json -Compress) -ne ($result.after.frequency | ConvertTo-Json -Compress) -or ($result.before.restorePoints | ConvertTo-Json -Compress) -ne ($result.after.restorePoints | ConvertTo-Json -Compress) -or $result.before.bootTime -ne $result.after.bootTime -or $result.dcu.hash -ne $result.dcuHashAfter)
    $result.status = if ($result.stateChanged -or $result.before.restoreReadError -or $result.after.restoreReadError -or @($result.scans | Where-Object status -notin @('updates_available','no_applicable_updates')).Count) { 'Warning' } else { 'Completed' }
} catch {
    $result.status = 'Stopped'; $result.error = $_.FullyQualifiedErrorId
} finally {
    if ($result.Contains('before') -and -not $result.Contains('after')) {
        try { $result.after = Read-ProbeSnapshot }
        catch { $result['afterReadError'] = $_.FullyQualifiedErrorId }
    }
    $result.endedAt = (Get-Date).ToString('o')
    $result | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $resultPath -Encoding UTF8
}
if ($result.status -eq 'Stopped') { exit 1 }
if ($result.status -eq 'Warning') { exit 20 }
exit 0
