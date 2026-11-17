param([string]$ProjectRoot=(Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$ErrorActionPreference='Stop'
. (Join-Path $ProjectRoot 'app/modules/oem/LenovoClientUpdate.ps1')
$script:Checks=0
function Check([bool]$Value,[string]$Message){if(-not $Value){throw $Message};$script:Checks++}
function Reject([scriptblock]$Action,[string]$Message){$Failed=$false;try{& $Action|Out-Null}catch{$Failed=$true};Check $Failed $Message}
function Package {
    [pscustomobject]@{ID='driver01';Title='Audio Driver';Type='Driver';Category='Audio';Version='1.2.3';RebootType=0;IsApplicable=$true;IsInstalled=$false;Installer=[pscustomobject]@{Unattended=$true}}
}
$p=Package;$u=ConvertTo-MTLenovoUpdate $p
Check ($u.type -eq 'driver' -and $u.eligibleForAutomaticInstall) 'Eligible driver was not recognized'
Check ($u.status -eq 'action_required' -and -not $u.rebootRequired) 'Candidate falsely installed or reboot pending'
foreach($type in @('Application','1','2')){$p=Package;$p.Type=$type;Check (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall 'Official numeric/enum type rejected'}
foreach($type in @('BIOS','Firmware','3','4')){$p=Package;$p.Type=$type;$u=ConvertTo-MTLenovoUpdate $p;Check (-not $u.eligibleForAutomaticInstall -and $u.reason -eq 'manual_firmware_required') 'Firmware eligible for automatic installation'}
foreach($title in @('BIOS Update Utility - 10/11','Intel Management Engine Firmware - 10/11','UEFI Update')){$p=Package;$p.Type='Application';$p.Title=$title;Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Misleading utility title allowed firmware'}
foreach($reboot in @(1,4,5,9,$null,'0')){$p=Package;$p.RebootType=$reboot;Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Unknown/forced reboot accepted'}
$p=Package;$p.RebootType=3;Check (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall 'Non-forced reboot-required driver rejected'
foreach($applicable in @($null,$false,'True')){$p=Package;$p.IsApplicable=$applicable;Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Applicability not strictly checked'}
foreach($installed in @($null,$true,'False')){$p=Package;$p.IsInstalled=$installed;Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Installed state not strictly checked'}
$p=Package;$p.Installer.Unattended=$false;Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Interactive installer accepted'
$p=Package;$p.Type='Unknown';Check ((ConvertTo-MTLenovoUpdate $p).type -eq 'unknown') 'Unknown type became software'
$p=Package;$p.Version='0.0.0.0';Check (-not (ConvertTo-MTLenovoUpdate $p).eligibleForAutomaticInstall) 'Vendor placeholder version trusted'
foreach($id in @('../escape','..','C:\evil','a/b','')){$p=Package;$p.ID=$id;Reject {ConvertTo-MTLenovoUpdate $p} 'Unsafe package identifier accepted'}
foreach($path in @('C:\ProgramData\test','C:\Temp','C:\Temp\..\outside','relative')){Reject {Assert-MTLenovoWorkPath $path} 'Work escaped C:\Temp'}
Check ((Assert-MTLenovoWorkPath 'C:\Temp\MT-Lenovo-test') -eq 'C:\Temp\MT-Lenovo-test') 'Valid work path rejected'
$bios=Package;$bios.Type='BIOS';$bios.Title='BIOS Update Utility';$bios.ID='bios01'
$fw=Package;$fw.Type='Firmware';$fw.Title='Intel Management Engine Firmware';$fw.ID='firmware01'
$d=[pscustomobject]@{Updates=@((ConvertTo-MTLenovoUpdate $bios),(ConvertTo-MTLenovoUpdate $fw));Complete=$true;Warnings=@()}
$status=New-MTLenovoStatus $d $null '1.30'
Check ($status.biosUpdate.currentVersion -eq '1.30' -and $status.biosUpdate.status -eq 'action_required') 'BIOS DMT warning contract missing'
Check ($status.updates.Count -eq 1 -and $status.updates[0].status -eq 'action_required' -and $status.updates[0].type -eq 'firmware') 'Firmware DMT warning contract missing'
Check ($status.apply.outcome -eq 'not_attempted' -and -not $status.rebootRequired) 'Detection claimed installation or reboot'
$d.Updates=@();$d.Complete=$false;$status=New-MTLenovoStatus $d $null ''
Check ($status.status -eq 'incomplete' -and $status.errorCode) 'Incomplete empty scan reported success'
$d.Complete=$true;$status=New-MTLenovoStatus $d $null '';Check ($status.status -eq 'completed') 'Known complete empty scan rejected'
foreach($file in @(Get-ChildItem (Join-Path $ProjectRoot 'languages') -Filter *.json)){
    $j=Get-Content $file.FullName -Raw -Encoding UTF8|ConvertFrom-Json
    foreach($key in @('OEM_LENOVO_SCAN','OEM_LENOVO_NO_UPDATES','OEM_LENOVO_REVIEW','OEM_LENOVO_SCAN_INCOMPLETE','OEM_LENOVO_FAILED')){Check ([bool]$j.PSObject.Properties[$key]) ('Missing localization '+$key)}
}
$tokens=$null;$errors=$null
$worker=Join-Path $ProjectRoot 'app/modules/oem/Invoke-LenovoDetection.ps1'
$ast=[Management.Automation.Language.Parser]::ParseFile($worker,[ref]$tokens,[ref]$errors)
Check (-not $errors) 'Worker parse failed'
$commands=@($ast.FindAll({param($n)$n -is [Management.Automation.Language.CommandAst]},$true)|ForEach-Object GetCommandName)
foreach($forbidden in @('Install-LnvUpdate','Save-LnvUpdate','Restart-Computer','Stop-Computer','Set-ItemProperty','Register-ScheduledTask')){Check ($forbidden -notin $commands) ('Detection worker mutates system: '+$forbidden)}
"PASS: $script:Checks Lenovo provider checks; no vendor scan, maintenance or installer executed."
