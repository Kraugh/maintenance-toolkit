#requires -Version 5.1
param([string]$ProjectRoot=(Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$ErrorActionPreference='Stop'
. (Join-Path $ProjectRoot 'app/core/SessionEvidence.ps1')
. (Join-Path $ProjectRoot 'app/core/ProcessRunner.ps1')
. (Join-Path $ProjectRoot 'app/modules/inventory/InventorySnapshotWriter.ps1')
. (Join-Path $ProjectRoot 'app/modules/inventory/HardwareHealth.ps1')
function Check([bool]$Value,[string]$Name){if(-not $Value){throw ('FAIL: '+$Name)};$script:checks++}
function Write-Main {param($Message)}
function Get-MTRuntimeText {param($Key,$Arguments) $Key}
$script:checks=0
$root=Join-Path 'C:\Temp' ('MaintenanceToolkit-Evidence-Test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root|Out-Null
'Temporary fixture: '+$root
try {
    $session=Join-Path $root 'session with spaces';New-Item -ItemType Directory -Path $session|Out-Null
    'password=secret Authorization: Bearer abc C:\Users\someone\a 123456-123456-123456-123456-123456-123456-123456-123456'|Set-Content (Join-Path $session 'sessione.log')
    'PRIVATE_CONFIG'|Set-Content (Join-Path $session 'settings.json')
    ('x'*70000)|Set-Content (Join-Path $session 'WINGET_large.out.log')
    $logs=Get-MTSessionLogEvidence $session
    Check ($logs.files.Count -eq 2) 'strict log allowlist excludes configuration'
    $text=($logs.files|Where-Object source -eq 'sessione.log').text
    Check ($text -notmatch 'secret|Bearer abc|someone|123456') 'credentials recovery material and profile paths redacted'
    Check (($logs.files|Where-Object source -eq 'WINGET_large.out.log').truncated) 'oversized native output marked truncated'
    Check ((Get-MTSessionLogEvidence $session $false).files.Count -eq 0) 'log opt-out'
    for($i=0;$i -lt 14;$i++){'native'|Set-Content (Join-Path $session ('X'+$i+'.out.log'))}
    $logs=Get-MTSessionLogEvidence $session
    Check ($logs.files.Count -eq 12 -and $logs.omittedFiles -eq 4) 'attachment count bound and omitted count'
    $catalog=@([pscustomobject]@{Key='Winget'},[pscustomobject]@{Key='OEM'},[pscustomobject]@{Key='SFC'})
    $results=@([pscustomobject]@{ModuleKey='Winget';Status='SKIP';ReasonCode='executable_unavailable';ExitCode=10;DurationMs=30;RebootRequired=$false;Detail='not executable'})
    $global:MTNativeProcessEvents=[Collections.Generic.List[object]]::new()
    Add-MTNativeProcessEvidence -Module 'WINGET' -FilePath 'C:\path\winget.exe' -ExitCode 2
    $e=New-MTSessionExecutionEvidence -SessionId 'fixture' -Started ([DateTimeOffset]::Now.AddSeconds(-1)) -Ended ([DateTimeOffset]::Now) -Catalog $catalog -Selected $catalog[0..1] -Results $results -SessionPath $session -IsSystem $true
    Check ($e.status -eq 'partial' -and $e.identity -eq 'system') 'requested skip is incomplete maintenance'
    Check ($e.modules[0].reasonCode -eq 'executable_unavailable') 'stable WinGet failure reason'
    Check ($e.modules[1].reasonCode -eq 'execution_stopped' -and -not $e.modules[1].attempted) 'requested but unexecuted module'
    Check ($e.modules[2].reasonCode -eq 'not_selected' -and -not $e.modules[2].requested) 'not selected is distinct'
    Check ($e.processEvents[0].exitCode -eq 2 -and $e.processEvents[0].executable -eq 'winget.exe') 'native code recorded without command arguments'
    Check ((($e|ConvertTo-Json -Depth 20|ConvertFrom-Json).processEvents -is [array])) 'one native event remains a JSON array'
    Check ((Protect-MTEvidenceText '--password "fake credential"') -notmatch 'fake credential') 'command-style credential redaction'
    $path=Join-Path $root 'fixture.json'
    @{maintenance=@{status='ok';errors=@();data=@{windowsUpdate=@{status='ok'};oem=$null}}}|ConvertTo-Json -Depth 8|Set-Content $path
    Update-MTInventoryExecutionEvidence $path $e
    $saved=Get-Content $path -Raw|ConvertFrom-Json
    Check ($saved.maintenance.status -eq 'partial' -and $saved.maintenance.data.execution.sessionId -eq 'fixture') 'execution cannot be hidden by other successes'
    $share=Join-Path $root 'share';New-Item -ItemType Directory -Path $share|Out-Null
    $publish=Publish-MTFinalInventoryEvidence -LocalPath $path -Destination $share -SessionPath $session
    Check ($publish.status -eq 'ok' -and (Get-FileHash $path).Hash -eq (Get-FileHash (Join-Path $share 'fixture.json')).Hash) 'final publication exact bytes and paths with spaces'
    $publish=Publish-MTFinalInventoryEvidence -LocalPath $path -Destination (Join-Path $root 'missing') -SessionPath $session
    Check ($publish.status -eq 'warning' -and (Test-Path $path)) 'unavailable destination preserves local evidence'
    $publish=Publish-MTFinalInventoryEvidence -LocalPath $path -Destination $share -SessionPath $session
    Check ($publish.status -eq 'warning') 'existing remote snapshot not silently replaced'
    $slots=Get-MTMemorySlotObservation -Arrays @([pscustomobject]@{MemoryDevices=4;MaxCapacityEx=67108864}) -PopulatedModules 2
    Check ($slots.freeSlots -eq 2 -and $slots.maximumCapacityBytes -eq 68719476736) 'SMBIOS slot and KiB capacity conversion'
    $slots=Get-MTMemorySlotObservation -Arrays @([pscustomobject]@{MemoryDevices=1}) -PopulatedModules 2
    Check ($null -eq $slots.freeSlots -and $slots.status -eq 'unavailable') 'inconsistent SMBIOS never negative slots'
    $slots=Get-MTMemorySlotObservation -Arrays @([pscustomobject]@{MemoryDevices=65535}) -PopulatedModules 1
    Check ($null -eq $slots.freeSlots) 'SMBIOS unknown sentinel'
    $slots=Get-MTMemorySlotObservation -Arrays @([pscustomobject]@{MemoryDevices=4}) -PopulatedModules -1
    Check ($null -eq $slots.freeSlots) 'missing DIMM enumeration never becomes all slots free'
    $slots=Get-MTMemorySlotObservation -Arrays @([pscustomobject]@{MemoryDevices=4}) -PopulatedModules 1 -IsVirtual $true
    Check ($null -eq $slots.freeSlots -and $slots.reasonCode -eq 'virtual_hardware') 'virtual slots not physical upgrade promise'
    Check ($null -eq (Get-MTHardwareNonnegativeNumber -1) -and $null -eq (Get-MTHardwareNonnegativeNumber $null)) 'missing counters not zero'
    function Get-CimInstance {param($ClassName,$OperationTimeoutSec,$ErrorAction) throw 'fixture denied'}
    function Get-PhysicalDisk {param($ErrorAction) throw 'fixture unavailable'}
    function Get-WinEvent {param($FilterHashtable,$MaxEvents,$ErrorAction) throw 'fixture unavailable'}
    $health=Get-MTHardwareHealthObservation -MemoryModules @() -ComputerSystem $null
    Check ($health.status -eq 'partial' -and $health.data.storage.status -eq 'unavailable' -and $health.data.events.status -eq 'unavailable') 'isolated unavailable hardware sources preserve a partial result'
    'PASS: '+$script:checks+' session/hardware evidence checks; no maintenance or endpoint operations.'
} finally {
    if([IO.Path]::GetFullPath($root).StartsWith('C:\Temp\MaintenanceToolkit-Evidence-Test-',[StringComparison]::OrdinalIgnoreCase)){
        Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction Stop
        'Temporary fixture removed: '+$root
    }
}
