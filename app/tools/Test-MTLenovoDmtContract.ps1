#Requires -Version 7.0
param([Parameter(Mandatory)][string]$WorkRoot,[string]$DmtRoot='C:\Projects\Open-Source\DMT')
$ErrorActionPreference='Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'modules/oem/LenovoClientUpdate.ps1')
$Root=Assert-MTLenovoWorkPath $WorkRoot
$env:TEMP=$Root;$env:TMP=$Root
$Source=[IO.File]::ReadAllText((Join-Path $DmtRoot 'src/DMT.Inventory/MaintenanceReview.cs'))
# Match the project's nullable and implicit using settings without editing DMT.
Add-Type -TypeDefinition ("#nullable enable`nusing System; using System.Collections.Generic; using System.Linq;`n"+$Source)
$Firmware=[pscustomobject]@{ID='me01';Title='Intel Management Engine Firmware';Type='Firmware';Category='Chipset';Version='1.2';RebootType=5;IsApplicable=$true;IsInstalled=$false;Installer=[pscustomobject]@{Unattended=$true}}
$Bios=$Firmware.PSObject.Copy();$Bios.ID='bios01';$Bios.Title='BIOS Update Utility';$Bios.Type='BIOS'
$Detection=[pscustomobject]@{Updates=@((ConvertTo-MTLenovoUpdate $Firmware),(ConvertTo-MTLenovoUpdate $Bios));Complete=$true;Warnings=@()}
$Json=@{maintenance=@{data=@{oem=(New-MTLenovoStatus $Detection $null '1.0')}}}|ConvertTo-Json -Depth 8
$Result=[DMT.Inventory.MaintenanceReviewReader]::Read('fixture','fixture','anonymized','2026-11-03T00:00:00Z',$Json)
if(-not $Result.NeedsReview -or @($Result.Findings|Where-Object Name -eq 'Intel Management Engine Firmware').Count -ne 1 -or @($Result.Findings|Where-Object Kind -eq bios).Count -ne 1){throw 'DMT_LENOVO_WARNING_CONTRACT_FAILED'}
'PASS: actual DMT reader emits BIOS and ME firmware attention findings.'
