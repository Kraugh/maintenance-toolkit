#requires -Version 5.1
#requires -RunAsAdministrator
<# Standalone interactive developer probe, not an MT runtime provider.
   Reads Lenovo policy/preferences. Only launches LIST, never INSTALL/DOWNLOAD.
   Refuses unknown/enabled tool self-update and configured AdminCommandLine.
   No registry, service, GPO or scheduled-task changes. #>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

function Get-LnvListArguments {
    return '/CM -search A -action LIST -includerebootpackages 1,3,4,5 -packagetypes 1,2,3,4 -noreboot'
}

function Get-LnvProbeGate {
    param([object[]]$Facts, [string]$ToolView)
    $reasons = @()
    $commands = @($Facts | Where-Object { $_.name -eq 'AdminCommandLine' -and $_.nonempty })
    if ($commands.Count) { $reasons += 'ADMIN_COMMAND_LINE_CONFIGURED' }
    $self = @($Facts | Where-Object {
        $_.hive -eq 'LocalMachine' -and $_.view -eq $ToolView -and
        $_.key -eq 'SOFTWARE\Lenovo\System Update\Preferences\UCSettings\HTTPSHelloSettings' -and $_.name -eq 'ServerName'
    })
    if ($self.Count -ne 1 -or -not $self[0].emptyString -or $self[0].kind -ne 'String') { $reasons += 'TOOL_SELF_UPDATE_NOT_CONFIRMED_DISABLED' }
    # A policy value may override local preferences, including self-update.
    if (@($Facts | Where-Object { $_.policy -and $_.name -eq 'ServerName' }).Count) { $reasons += 'SELF_UPDATE_POLICY_OVERRIDE_PRESENT' }
    if (@($Facts | Where-Object { $_.hive -eq 'CurrentUser' -and $_.key -like '*\HTTPSHelloSettings' -and $_.name -eq 'ServerName' }).Count) { $reasons += 'SELF_UPDATE_USER_OVERRIDE_PRESENT' }
    [pscustomobject]@{allowed=($reasons.Count -eq 0); reasons=$reasons}
}

function Read-LnvRegistryFacts {
    $facts = @()
    foreach ($hive in @('LocalMachine','CurrentUser')) {
        foreach ($view in @('Registry32','Registry64')) {
            $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::$hive,[Microsoft.Win32.RegistryView]::$view)
            try {
                foreach ($root in @('SOFTWARE\Policies\Lenovo\System Update','SOFTWARE\Lenovo\System Update\Preferences')) {
                    $pending = New-Object 'System.Collections.Generic.Stack[string]'
                    $pending.Push($root)
                    while ($pending.Count) {
                        $path = $pending.Pop()
                        $key = $base.OpenSubKey($path,$false)
                        if ($null -eq $key) { continue }
                        try {
                            foreach ($name in $key.GetValueNames()) {
                                $value = $key.GetValue($name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                                $text = [string]($value -join '|')
                                $sha = [Security.Cryptography.SHA256]::Create()
                                try { $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text))).Replace('-','') } finally { $sha.Dispose() }
                                $safeValue = $null
                                if ($name -match '^(SchedulerAbility|DisplayLicenseNotice|DisableSystemUpdate|EnableSystemUpdate)$' -and $text -match '^(YES|NO|TRUE|FALSE|0|1)$') { $safeValue=$text }
                                $facts += [pscustomobject]@{
                                    hive=$hive; view=$view; key=$path; name=$name; kind=[string]$key.GetValueKind($name)
                                    policy=$root.StartsWith('SOFTWARE\Policies\'); nonempty=(-not [string]::IsNullOrWhiteSpace($text))
                                    emptyString=($value -is [string] -and $value.Length -eq 0)
                                    safeValue=$safeValue; valueHash=$hash
                                }
                            }
                            foreach ($child in $key.GetSubKeyNames()) { $pending.Push($path+'\'+$child) }
                        } finally { $key.Dispose() }
                    }
                }
            } finally { $base.Dispose() }
        }
    }
    return $facts
}

if ($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess) { throw 'WINDOWS_POWERSHELL_51_X64_REQUIRED' }
if (-not [Environment]::UserInteractive -or [Security.Principal.WindowsIdentity]::GetCurrent().IsSystem) { throw 'INTERACTIVE_ADMIN_SESSION_REQUIRED' }
$machine = Get-CimInstance Win32_ComputerSystem
if ($machine.Manufacturer -notmatch '^LENOVO\b') { throw 'LENOVO_REQUIRED_NO_OUTPUT_CREATED' }
$stamp = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([datetime]::UtcNow,'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
$folder = Join-Path 'C:\ProgramData' ('MaintenanceToolkit-LenovoProbe-'+$stamp+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
if ((Get-Item -LiteralPath 'C:\ProgramData' -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'PROGRAMDATA_REPARSE_POINT' }
New-Item -ItemType Directory -Path $folder -ErrorAction Stop | Out-Null
$acl = New-Object Security.AccessControl.DirectorySecurity
$acl.SetAccessRuleProtection($true,$false)
$admin = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
$acl.SetOwner($admin)
foreach ($sid in @('S-1-5-32-544','S-1-5-18')) {
    $rule = New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier($sid)),'FullControl','ContainerInherit,ObjectInherit','None','Allow')
    $acl.AddAccessRule($rule)
}
Set-Acl -LiteralPath $folder -AclObject $acl
$summaryPath = Join-Path $folder 'summary.json'
$result = [ordered]@{schemaVersion=1; status='Started'; outputDirectory=$folder; installationRequested=$false; packageDownloadRequested=$false; rebootRequested=$false; taskCreated=$false; scanStarted=$false; availableUpdates='not_assessed'; error=$null}
try {
    $product = Get-CimInstance Win32_ComputerSystemProduct
    $os = Get-CimInstance Win32_OperatingSystem
    $result.machine = @{manufacturer=$machine.Manufacturer; modelCode=$machine.Model; productFamily=$product.Version; domainJoined=$machine.PartOfDomain; os=$os.Caption; osVersion=$os.Version; build=$os.BuildNumber; bios=(Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion}
    $result.policyBefore = @(Read-LnvRegistryFacts)
    $result.policyInterpretation = 'Observed registry settings only; AD account status and effective enterprise management are not inferred from domain membership.'
    $candidates = @(
        @{path="${env:ProgramFiles(x86)}\Lenovo\System Update\tvsu.exe"; view='Registry32'},
        @{path="$env:ProgramFiles\Lenovo\System Update\tvsu.exe"; view='Registry64'}
    )
    $tool = $candidates | Where-Object { Test-Path -LiteralPath $_.path -PathType Leaf } | Select-Object -First 1
    if (-not $tool) { throw 'SYSTEM_UPDATE_NOT_FOUND_NO_INSTALLATION' }
    $sig = Get-AuthenticodeSignature -LiteralPath $tool.path
    if ($sig.Status -ne 'Valid' -or $null -eq $sig.SignerCertificate -or $sig.SignerCertificate.Subject -notmatch '(?:^|,\s*)O="?Lenovo\b') { throw 'LENOVO_SIGNATURE_INVALID' }
    $result.tool = @{version=(Get-Item -LiteralPath $tool.path).VersionInfo.FileVersion; sha256=(Get-FileHash -LiteralPath $tool.path).Hash; signatureStatus=[string]$sig.Status; signerThumbprint=$sig.SignerCertificate.Thumbprint; registryView=$tool.view}
    $result.gate = Get-LnvProbeGate -Facts $result.policyBefore -ToolView $tool.view
    if (-not $result.gate.allowed) { $result.status='Blocked'; return }
    if (@(Get-Process -Name 'tvsu*','ThinInstaller','msiexec','MaintenanceToolkit' -ErrorAction SilentlyContinue).Count) { throw 'UPDATE_OR_MT_PROCESS_ALREADY_RUNNING' }
    # Re-read immediately before launch: never rewrite an unsafe policy.
    $current = @(Read-LnvRegistryFacts)
    if (($current | ConvertTo-Json -Depth 5 -Compress) -ne ($result.policyBefore | ConvertTo-Json -Depth 5 -Compress)) { throw 'SETTINGS_CHANGED_BEFORE_LAUNCH' }
    $result.arguments = Get-LnvListArguments
    $result | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
    Write-Host 'LIST ONLY: wait for the available-updates list; do not select/download/install anything. Close System Update when recorded.'
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName=$tool.path; $info.Arguments=$result.arguments; $info.WorkingDirectory=Split-Path -Parent $tool.path
    $info.UseShellExecute=$false
    $process = New-Object Diagnostics.Process
    $process.StartInfo=$info
    $clock=[Diagnostics.Stopwatch]::StartNew()
    try {
        if (-not $process.Start()) { throw 'SYSTEM_UPDATE_START_FAILED' }
        $result.scanStarted=$true
        while (-not $process.WaitForExit(1000)) {
            Write-Progress -Activity 'Lenovo System Update: LIST only' -Status ('Elapsed: {0:hh\:mm\:ss}' -f $clock.Elapsed) -PercentComplete -1
            if ($clock.Elapsed.TotalMinutes -ge 20) {
                $result.status='WaitTimedOut'; $result['processId']=$process.Id
                Write-Warning 'Wait limit reached. Close the existing Lenovo window manually; no second instance will be started.'
                break
            }
        }
        if ($process.HasExited) { $result['processCode']=$process.ExitCode; $result.status='ListRequestedResultsNeedReview' }
    } finally { $clock.Stop(); $process.Dispose(); Write-Progress -Activity 'Lenovo System Update: LIST only' -Completed }
    $result['elapsedSeconds']=[math]::Round($clock.Elapsed.TotalSeconds,1)
    # LIST is interactive. Exit code or cached update history is not a fresh inventory.
    $result.availableUpdates='review_current_Lenovo_list_do_not_infer_from_exit_code'
    $result['toolHashAfter']=(Get-FileHash -LiteralPath $tool.path).Hash
    $result['policyAfter']=@(Read-LnvRegistryFacts)
    $result['toolChanged']=($result.tool.sha256 -ne $result.toolHashAfter)
    $result['policyChanged']=(($result.policyBefore|ConvertTo-Json -Depth 5 -Compress) -ne ($result.policyAfter|ConvertTo-Json -Depth 5 -Compress))
} catch {
    $result.status='Stopped'; $result.error=$_.FullyQualifiedErrorId
} finally {
    $result['endedAt']=(Get-Date).ToString('o')
    $result | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
    $result | Select-Object status,scanStarted,installationRequested,packageDownloadRequested,rebootRequested | Format-List
    if ($result.Contains('gate')) { $result.gate | Format-List }
    Write-Host "Evidence: $folder"
    Write-Host 'Return summary.json and the visible update list. Keep this folder until the anonymized result is saved.'
}
