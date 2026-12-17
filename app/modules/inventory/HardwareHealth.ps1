# Read-only optional hardware observations. No diagnostics/self-tests or downloads.
function Get-MTHardwareValue {
    param([object]$Object,[string]$Name)
    if($null -eq $Object){return $null}
    $property=$Object.PSObject.Properties[$Name]
    if($property){return $property.Value}
    return $null
}
function Get-MTHardwareNonnegativeNumber {
    param([object]$Value)
    if($null -eq $Value -or [string]::IsNullOrWhiteSpace([string]$Value)){return $null}
    try {if([double]$Value -ge 0 -and [double]$Value -lt [double]::PositiveInfinity){return [double]$Value}}catch{}
    return $null
}
function Get-MTMemorySlotObservation {
    param([object[]]$Arrays,[int]$PopulatedModules,[bool]$IsVirtual=$false)
    $slots=0L;$maximum=0.0;$capacityKnown=$Arrays.Count -gt 0;$valid=$Arrays.Count -gt 0 -and -not $IsVirtual -and $PopulatedModules -ge 0
    foreach($a in $Arrays){
        $devices=Get-MTHardwareNonnegativeNumber (Get-MTHardwareValue $a 'MemoryDevices')
        if($null -eq $devices -or $devices -le 0 -or $devices -ge 65535){$valid=$false}else{$slots+=[long]$devices}
        $cap=Get-MTHardwareNonnegativeNumber (Get-MTHardwareValue $a 'MaxCapacityEx')
        if($null -eq $cap -or $cap -eq 0){$cap=Get-MTHardwareNonnegativeNumber (Get-MTHardwareValue $a 'MaxCapacity')}
        if($null -eq $cap -or $cap -le 0 -or $cap -eq 2147483648){$capacityKnown=$false}else{$maximum+=$cap*1024}
    }
    if($slots -lt $PopulatedModules){$valid=$false}
    [pscustomobject]@{source='Win32_PhysicalMemoryArray';status=$(if($valid){'ok'}else{'unavailable'});reportedSlots=$(if($valid){$slots}else{$null});populatedModules=$PopulatedModules;freeSlots=$(if($valid){$slots-$PopulatedModules}else{$null});maximumCapacityBytes=$(if($capacityKnown -and $valid){[uint64]$maximum}else{$null});userServiceable=$null;isVirtual=$IsVirtual;reasonCode=$(if($valid){$null}elseif($IsVirtual){'virtual_hardware'}else{'missing_or_inconsistent_smbios'})}
}

function Get-MTHardwareHealthObservation {
    param([object[]]$MemoryModules,[object]$ComputerSystem,[bool]$MemoryKnown=$true,[AllowNull()][object[]]$PhysicalDisks=$null)
    $watch=[Diagnostics.Stopwatch]::StartNew();$errors=[Collections.Generic.List[object]]::new()
    $memory=$null
    try{
        $arrays=@(Get-CimInstance Win32_PhysicalMemoryArray -Filter 'Use=3' -OperationTimeoutSec 10 -ErrorAction Stop)
        $virtual=([string](Get-MTHardwareValue $ComputerSystem 'Model') -match '(?i)virtual machine|vmware|virtualbox|kvm')
        $memory=Get-MTMemorySlotObservation -Arrays $arrays -PopulatedModules $(if($MemoryKnown){$MemoryModules.Count}else{-1}) -IsVirtual $virtual
    }catch{
        $memory=[pscustomobject]@{source='Win32_PhysicalMemoryArray';status='unavailable';reportedSlots=$null;populatedModules=$MemoryModules.Count;freeSlots=$null;maximumCapacityBytes=$null;userServiceable=$null;reasonCode='query_failed'}
        $errors.Add(@{source='memory_slots';code='query_failed'})
    }
    $disks=[Collections.Generic.List[object]]::new();$storageStatus='ok'
    try{
        $observedDisks=@(if($null -ne $PhysicalDisks){$PhysicalDisks}else{Get-PhysicalDisk -ErrorAction Stop})
        foreach($d in @($observedDisks)){
            $metrics=[ordered]@{};$reliabilityStatus='unavailable'
            try {
                $c=$d|Get-StorageReliabilityCounter -ErrorAction Stop
                foreach($name in @('Temperature','Wear','PowerOnHours','ReadErrorsTotal','WriteErrorsTotal','ReadErrorsUncorrected','WriteErrorsUncorrected')){$metrics[$name]=Get-MTHardwareNonnegativeNumber (Get-MTHardwareValue $c $name)}
                if(@($metrics.Values|Where-Object {$null -ne $_}).Count){$reliabilityStatus='ok'}
            }catch{}
            $health=[string](Get-MTHardwareValue $d 'HealthStatus')
            $health=if($health -in @('Healthy','0')){'healthy'}elseif($health -in @('Warning','1')){'warning'}elseif($health -in @('Unhealthy','2')){'unhealthy'}else{'unknown'}
            $disks.Add([pscustomobject]@{deviceId=[string](Get-MTHardwareValue $d 'DeviceId');model=[string](Get-MTHardwareValue $d 'FriendlyName');source='Get-PhysicalDisk';health=$health;operationalStatus=@(Get-MTHardwareValue $d 'OperationalStatus'|ForEach-Object {[string]$_});reliability=[pscustomobject]@{source='Get-StorageReliabilityCounter';status=$reliabilityStatus;metrics=$metrics}})
        }
        if(-not $disks.Count){$storageStatus='unavailable'}
    }catch{$storageStatus='unavailable';$errors.Add(@{source='physical_disk_health';code='query_failed'})}
    $since=(Get-Date).AddDays(-7);$events=@();$eventStatus='ok';$eventTruncated=$false
    try{
        $xpath="*[System[(Provider[@Name='Microsoft-Windows-WHEA-Logger'] or Provider[@Name='disk'] or Provider[@Name='storahci'] or Provider[@Name='stornvme'] or Provider[@Name='Ntfs'] or Provider[@Name='Microsoft-Windows-Ntfs']) and (Level=1 or Level=2 or Level=3) and TimeCreated[@SystemTime >= '"+$since.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ')+"']]]"
        $raw=@(Get-WinEvent -LogName 'System' -FilterXPath $xpath -MaxEvents 101 -ErrorAction Stop)
        $eventTruncated=$raw.Count -gt 100
        $events=@($raw|Select-Object -First 100|ForEach-Object {[pscustomobject]@{provider=[string]$_.ProviderName;id=[int]$_.Id;level=[int]$_.Level;observedAt=([DateTimeOffset]$_.TimeCreated).ToString('o')}})
    }catch{
        if($_.FullyQualifiedErrorId -notmatch 'NoMatchingEventsFound'){$eventStatus='unavailable';$errors.Add(@{source='system_hardware_events';code='query_failed'})}
    }
    $watch.Stop()
    [ordered]@{status=$(if($errors.Count -or $eventTruncated -or $memory.status -ne 'ok' -or $storageStatus -ne 'ok' -or @($disks|Where-Object {$_.health -eq 'unknown' -or $_.reliability.status -ne 'ok'}).Count){'partial'}else{'ok'});durationMs=$watch.ElapsedMilliseconds;errors=$errors.ToArray();data=[ordered]@{schemaVersion='1.0';collectedAt=[DateTimeOffset]::Now.ToString('o');memorySlots=$memory;storage=[pscustomobject]@{status=$storageStatus;disks=$disks.ToArray()};events=[pscustomobject]@{source='System event metadata';status=$eventStatus;since=([DateTimeOffset]$since).ToString('o');maxEvents=100;truncated=$eventTruncated;items=$events}}}
}
