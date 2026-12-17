#requires -Version 5.1
[CmdletBinding()]
param([string]$ProjectRoot=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
. (Join-Path $ProjectRoot 'app/core/SessionEvidence.ps1')
. (Join-Path $ProjectRoot 'app/modules/inventory/InventorySnapshotWriter.ps1')
$stamp=[TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTimeOffset]::UtcNow,'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
$root=Join-Path 'C:\Temp' ('MaintenanceToolkit-Telemetry-Demo-'+$stamp+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $root -ErrorAction Stop|Out-Null
$inputDirectory=Join-Path $root 'input';$session=Join-Path $root 'session'
New-Item -ItemType Directory -Path $inputDirectory,$session|Out-Null
$catalog=@([pscustomobject]@{Key='Inventory'},[pscustomobject]@{Key='Winget'},[pscustomobject]@{Key='SFC'})
$global:MTNativeProcessEvents=[Collections.Generic.List[object]]::new()
foreach($index in @(0,1)){
    $snapshot=Get-Content (Join-Path $ProjectRoot 'docs/inventory-example-1.0.json') -Raw -Encoding UTF8|ConvertFrom-Json
    $at=[DateTimeOffset]::Now.AddDays($index-1)
    $snapshot.snapshotId=[guid]::NewGuid().ToString('D');$snapshot.collectedAt=$at.ToString('o')
    $snapshot.schemaVersion='1.1'
    $snapshot.collector.version='4.1.4-dev-telemetry-demo'
    $snapshot.device.data.hostname='TELEMETRY-DEMO'
    $snapshot.device.data.systemUuid='eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee'
    $snapshot.device.data.biosSerialNumber='SYNTHETIC-DEMO'
    $ram=[long](8GB*($index+1));$snapshot.memory.data.installedBytes=$ram;$snapshot.memory.data.systemVisibleBytes=$ram
    $snapshot.memory.data.modules[0].capacityBytes=$ram
    $results=@(
        [pscustomobject]@{ModuleKey='Inventory';Status='OK';ReasonCode='completed';ExitCode=0;DurationMs=400;RebootRequired=$false;Detail='synthetic inventory'},
        [pscustomobject]@{ModuleKey='Winget';Status=$(if($index){'SKIP'}else{'OK'});ReasonCode=$(if($index){'executable_unavailable'}else{'completed'});ExitCode=$(if($index){10}else{0});DurationMs=20;RebootRequired=$false;Detail='synthetic evidence; no winget executed'}
    )
    "DEMO ONLY. No maintenance performed. password=DEMO-SECRET`r`nThe program exited with return code: 2`r`n"|Set-Content (Join-Path $session 'sessione.log') -Encoding UTF8
    $execution=New-MTSessionExecutionEvidence -SessionId ('synthetic-'+$snapshot.snapshotId) -Started $at.AddSeconds(-1) -Ended $at -Catalog $catalog -Selected $catalog[0..1] -Results $results -SessionPath $session -IsSystem $true
    $health=[ordered]@{status='partial';durationMs=10;errors=@();data=@{schemaVersion='1.0';collectedAt=$at.ToString('o');memorySlots=@{source='SMBIOS demo';status='unavailable';freeSlots=$null;reportedSlots=$null;maximumCapacityBytes=$null};storage=@{status='ok';disks=@(@{model='Synthetic SSD';health='warning';reliability=@{source='synthetic';status='ok';metrics=@{Wear=0;ReadErrorsUncorrected=1}}})};events=@{source='synthetic';status='ok';since=$at.AddDays(-7).ToString('o');truncated=$false;items=@()}}}
    $snapshot|Add-Member -NotePropertyName hardwareHealth -NotePropertyValue $health -Force
    $path=Join-Path $inputDirectory ($snapshot.snapshotId+'.json')
    [IO.File]::WriteAllText($path,($snapshot|ConvertTo-Json -Depth 24),[Text.UTF8Encoding]::new($false))
    Update-MTInventoryExecutionEvidence -Path $path -Execution $execution
}
[pscustomobject]@{synthetic=$true;root=$root;inputDirectory=$inputDirectory;database=(Join-Path $root 'demo.sqlite');files=@(Get-ChildItem $inputDirectory -Filter '*.json'|ForEach-Object FullName);retainedFor='local MT/DMT review; no endpoint/share changes'}
