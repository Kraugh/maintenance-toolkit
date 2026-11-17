#requires -Version 5.1
# Pure fixtures and AST inspection only: no vendor process, task or OS mutation.
$ErrorActionPreference = 'Stop'
$probe = Join-Path $PSScriptRoot 'Invoke-MTDellReadOnlyProbe.ps1'
$launcher = Join-Path $PSScriptRoot 'Start-MTDellReadOnlyProbe.ps1'
$asts = @{}
foreach ($path in @($probe,$launcher)) {
    $tokens=$null; $errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ($errors | Out-String) }
    $asts[$path]=$ast
}
$functions = @('Get-ProbeScanOutcome','Get-ProbeReportCount','ConvertTo-ProbeRestorePoints','New-ProbeScanArguments','Get-ProbeVendorPaths')
foreach ($name in $functions) {
    $node = $asts[$probe].Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    if (-not $node) { throw "Missing fixture function: $name" }
    . ([scriptblock]::Create($node.Extent.Text))
}
$script:checks=0
function Check([bool]$Condition,[string]$Name) {
    if (-not $Condition) { throw "FAIL: $Name" }
    $script:checks++
    Write-Output "PASS: $Name"
}
$arguments=New-ProbeScanArguments -Types bios -ReportPath 'C:\Probe Folder\report.xml' -LogPath 'C:\Probe Folder\dcu.log'
Check ($arguments -eq '/scan -updateType=bios -report="C:\Probe Folder\report.xml" -outputLog="C:\Probe Folder\dcu.log" -silent') 'XML file argument and quoted paths'
$rejected=$false
try { New-ProbeScanArguments -Types bios -ReportPath 'C:\Probe\report' -LogPath 'C:\Probe\dcu.log' | Out-Null } catch { $rejected=$true }
Check $rejected 'extensionless report rejected before starting DCU'
$rejected=$false
try { New-ProbeScanArguments -Types 'firmware,driver,application,utility,others' -ReportPath 'C:\Probe\report.xml' -LogPath 'C:\Probe\dcu.log' | Out-Null } catch { $rejected=$true }
Check $rejected 'undocumented utility filter rejected'
Check ((New-ProbeScanArguments -Types 'firmware,driver,application,others' -ReportPath 'C:\Probe\report.xml' -LogPath 'C:\Probe\dcu.log') -match '-updateType=firmware,driver,application,others ') 'documented non-BIOS filter'
$work='C:\Kraugh-MT-Work\Issue29-0123456789abcdef0123456789abcdef'
$paths=Get-ProbeVendorPaths -WorkRoot $work -Name bios
Check ($paths.report -eq ($work+'\bios\report.xml') -and $paths.log -eq ($work+'\bios\dcu.log')) 'vendor outputs use canonical DCU work area'
$rejected=$false
try { Get-ProbeVendorPaths -WorkRoot 'C:\ProgramData\MaintenanceToolkit-Issue29-20261016-215729-959e0ecc' -Name bios | Out-Null } catch { $rejected=$true }
Check $rejected 'actual R02 rejected ProgramData report path cannot recur'
$rejected=$false
try { Get-ProbeVendorPaths -WorkRoot ($work+'\..\unrelated') -Name bios | Out-Null } catch { $rejected=$true }
Check $rejected 'work path traversal rejected'
Check ((Get-ProbeScanOutcome 0 'program exited with return code: 500' $null).status -eq 'no_applicable_updates') 'native no-applicable evidence'
Check ((Get-ProbeScanOutcome 1603 'program exited with return code: 0' 2).effectiveCode -eq 1603) 'native log cannot mask process failure'
Check ((Get-ProbeScanOutcome 0 '' 0).status -eq 'incomplete_evidence') 'empty successful report is not proof of no updates'
Check ((Get-ProbeScanOutcome 0 '' $null).status -eq 'incomplete_evidence') 'missing successful report is incomplete'
Check ((Get-ProbeScanOutcome 0 '' 3).status -eq 'updates_available') 'available updates do not imply installation'
Check ((Get-ProbeScanOutcome 5 '' $null).status -eq 'reboot_pending') 'pending reboot is recorded without reboot request'
Check ((Get-ProbeScanOutcome 0 'program exited with return code: 0' 2 $true).status -eq 'timeout') 'timeout cannot become success'
Check ((Get-ProbeScanOutcome 0 "program exited with return code: 500`nprogram exited with return code: 0" 2).effectiveCode -eq 0) 'last native code in invocation log'
Check ((Get-ProbeScanOutcome 500 '' 2).status -eq 'incomplete_evidence') 'contradictory report and code'
Check ((Get-ProbeReportCount '<updates><update/><update/></updates>') -eq 2) 'safe report count'
Check ((Get-ProbeReportCount '<updates xmlns="urn:fixture"><update/></updates>') -eq 1) 'namespaced report'
$rejected=$false
try { Get-ProbeReportCount '<!DOCTYPE updates [<!ENTITY x SYSTEM "file:///C:/Windows/win.ini">]><updates>&x;</updates>' | Out-Null } catch { $rejected=$true }
Check $rejected 'DTD/external entity rejected without file access'
$rejected=$false
try { Get-ProbeReportCount '<unrelated/>' | Out-Null } catch { $rejected=$true }
Check $rejected 'unrecognized report schema rejected'
$now = [datetime]'2026-10-16T12:00:00'
$points=@(
    [pscustomobject]@{SequenceNumber=1;EventType=100;CreationTime=$now.AddHours(-1)},
    [pscustomobject]@{SequenceNumber=2;EventType=101;CreationTime=$now.AddHours(-1)},
    [pscustomobject]@{SequenceNumber=3;EventType=100;CreationTime=$now.AddHours(-25)},
    [pscustomobject]@{SequenceNumber=4;EventType=100;CreationTime=$now.AddHours(1)},
    [pscustomobject]@{SequenceNumber=5;EventType=100;CreationTime='invalid'}
)
$converted=@(ConvertTo-ProbeRestorePoints -Points $points -Now $now)
Check (@($converted|Where-Object reusable24h).Count -eq 1 -and $converted[0].reusable24h) 'only actual completed nonfuture 24h point reusable'
Check (-not $converted[4].reusable24h) 'invalid date cannot establish restore protection'
$commands=@($asts[$probe].FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true)|ForEach-Object {$_.GetCommandName()})
$forbidden=@('Checkpoint-Computer','Enable-ComputerRestore','Disable-ComputerRestore','Restart-Computer','Stop-Computer','Set-ItemProperty','New-ItemProperty','Remove-ItemProperty','Set-Service','Start-Service','Stop-Service','Invoke-WebRequest','Invoke-RestMethod','Start-ScheduledTask')
Check (@($commands|Where-Object {$_ -in $forbidden}).Count -eq 0) 'probe has no OS mutation/bootstrap cmdlets'
$text=Get-Content -LiteralPath $probe -Raw
Check ($text -notmatch '/applyUpdates|/configure|/driverInstall|msiexec\.exe|winget\.exe') 'no vendor installation/configuration commands'
Check ($text.Contains("'/scan -updateType=") -and $text -notmatch 'Import-Module|\.\s+.*Bootstrap') 'fixed scan invocation and no MT runtime bootstrap'
$launcherText=Get-Content -LiteralPath $launcher -Raw
Check ($launcherText -notmatch 'New-ScheduledTaskTrigger|Add-Computer|Set-ExecutionPolicy') 'no permanent trigger or machine policy change'
Write-Output "Checks passed: $script:checks. Pure fixtures/AST only; no SYSTEM/DCU live test."
