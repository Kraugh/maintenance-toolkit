#requires -Version 5.1
[CmdletBinding()]
param([string]$Root='M:\')
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
# Read-only: never extract archives or publish machine identities/raw inventories.
$snapshots=[Collections.Generic.List[object]]::new()
$sessions=[Collections.Generic.List[object]]::new()
$failures=[Collections.Generic.List[string]]::new()
$script:readCount=0
$sources=[Collections.Generic.List[object]]::new()
$clock=[Diagnostics.Stopwatch]::StartNew();$script:lastNotice=0
function Read-EvidenceJson([string]$Text,[string]$Kind,[string]$Name) {
 $script:readCount++
 if($clock.Elapsed.TotalSeconds-$script:lastNotice -ge 10){Write-Host ('Lettura report centralizzati: {0} JSON, trascorsi {1}s' -f $script:readCount,[int]$clock.Elapsed.TotalSeconds);$script:lastNotice=$clock.Elapsed.TotalSeconds}
 try {
  $j=$Text|ConvertFrom-Json -ErrorAction Stop
  if($j.snapshotId -and $j.device.data.hostname) {
   $winget=$null
   if($j.maintenance.data){$winget=$j.maintenance.data.PSObject.Properties|Where-Object Name -match '^winget$'|Select-Object -First 1}
   $snapshots.Add([pscustomobject]@{Id=[string]$j.snapshotId;Host=[string]$j.device.data.hostname;Date=[DateTimeOffset]::Parse($j.collectedAt,[Globalization.CultureInfo]::InvariantCulture);Version=[string]$j.collector.version;Source=$Kind;HasWinget=($null -ne $winget)})
  } elseif($j.results -and $j.session) {
   $hostKey=if($j.session -match '^\d{8}-\d{6}_(.+)_[0-9a-f]{8}$'){$Matches[1]}else{'unknown'}
   foreach($r in @($j.results|Where-Object Module -match 'winget')) {
    $category=if($r.Detail -match 'No working winget|Nessun winget.exe funzionante'){'discovery_unavailable'}elseif($r.Detail -match 'exception|eccezioni'){'policy_or_exception'}else{'module_'+[string]$r.Status}
    $sessions.Add([pscustomobject]@{Host=$hostKey;Session=[string]$j.session;Started=[string]$j.startedAt;Status=[string]$r.Status;Category=$category;Source=$Kind})
   }
  }
 } catch {$failures.Add($Kind+': '+$Name+': '+$_.Exception.GetType().Name)}
}
foreach($source in @(@{Path=$Root;Kind='current_root'},@{Path=(Join-Path $Root 'archiviati');Kind='archived_loose'})) {
 if(-not(Test-Path -LiteralPath $source.Path)){continue}
 $files=@(Get-ChildItem -LiteralPath $source.Path -File -Filter '*.json')
 $sources.Add([pscustomobject]@{source=$source.Kind;jsonFiles=$files.Count})
 foreach($f in $files){try{Read-EvidenceJson ([IO.File]::ReadAllText($f.FullName)) $source.Kind $f.Name}catch{$failures.Add($source.Kind+': read_failed')}}
}
$zipFiles=@()
foreach($folder in @('archiviati','rep')){if(Test-Path -LiteralPath (Join-Path $Root $folder)){$zipFiles+=Get-ChildItem -LiteralPath (Join-Path $Root $folder) -File -Filter '*.zip'}}
foreach($f in $zipFiles) {
 $z=$null
 try {
  $z=[IO.Compression.ZipFile]::OpenRead($f.FullName)
  $entries=@($z.Entries|Where-Object {$_.Name -like '*.json'})
  $kind=if($f.Directory.Name -eq 'rep'){'support_zip'}else{'monthly_zip'}
  $sources.Add([pscustomobject]@{source=$kind;archive=$f.Name;jsonFiles=$entries.Count;sessionLogs=@($z.Entries|Where-Object Name -eq 'sessione.log').Count})
  foreach($e in $entries){
   if($e.Length -gt 16777216){$failures.Add($kind+': json_size_limit');continue}
   $reader=[IO.StreamReader]::new($e.Open())
   try {Read-EvidenceJson $reader.ReadToEnd() $kind $e.Name}finally{$reader.Dispose()}
  }
 } catch {$failures.Add('zip_read_failed: '+$f.Name)}finally{if($z){$z.Dispose()}}
}
$unique=@($snapshots|Group-Object Id|ForEach-Object {$_.Group|Sort-Object Date -Descending|Select-Object -First 1})
$latest=@($unique|Group-Object Host|ForEach-Object {$_.Group|Sort-Object Date -Descending|Select-Object -First 1})
$current=@($snapshots|Where-Object Source -eq 'current_root')
$ordered=@($unique|Sort-Object Date)
$sessionUnique=@($sessions|Group-Object Session|ForEach-Object {$_.Group|Select-Object -First 1})
[ordered]@{
 schemaVersion=1;analyzedAt=[DateTimeOffset]::Now.ToString('o');source='central MT share, read-only';sources=@($sources)
 jsonRead=$script:readCount;parseOrReadFailures=$failures.Count;failureCategories=@($failures|Group-Object|ForEach-Object {[pscustomobject]@{category=$_.Name;count=$_.Count}})
 inventoryObservations=$snapshots.Count;uniqueSnapshots=$unique.Count;duplicateSnapshotObservations=($snapshots.Count-$unique.Count)
 uniqueInventoryHosts=@($unique.Host|Sort-Object -Unique).Count;currentRootHosts=@($current.Host|Sort-Object -Unique).Count
 oldestSnapshot=$(if($ordered.Count){$ordered[0].Date.ToString('o')});newestSnapshot=$(if($ordered.Count){$ordered[-1].Date.ToString('o')})
 latestInventoryVersions=@($latest|Group-Object Version|ForEach-Object {[pscustomobject]@{version=$_.Name;hosts=$_.Count}})
 snapshotsWithExplicitMaintenanceWinget=@($unique|Where-Object HasWinget).Count
 latestHostsWithExplicitMaintenanceWinget=@($latest|Where-Object HasWinget).Count
 uniqueSessionsWithWingetResult=$sessionUnique.Count;hostsWithSessionWingetEvidence=@($sessionUnique.Host|Sort-Object -Unique).Count
 sessionCategories=@($sessionUnique|Group-Object Category|ForEach-Object {[pscustomobject]@{category=$_.Name;sessions=$_.Count}})
 sessionEvidencePeriod=@($sessionUnique.Started|Sort-Object -Unique)
 limits=@('Inventory overall/maintenance OK is not WinGet module evidence.','Archives may overlap; snapshots are deduplicated by snapshotId, sessions by session ID.','No endpoint contacted and no winget process executed.','No historical failure rate is inferred from missing module evidence.','No SYSTEM context inferred from a snapshot or user name alone.','Only root inventories, archived loose JSON and ZIP JSON under archiviati/rep were read; other directories and unrelated files were not read.')
}|ConvertTo-Json -Depth 7
