# Optional execution contract 1.0; no maintenance or network operations on import.
function Protect-MTEvidenceText {
    param([AllowEmptyString()][string]$Text)
    $Text=[regex]::Replace($Text,'(?i)(authorization\s*[:=]\s*(?:bearer|basic)\s+)\S+','$1[REDACTED]')
    $Text=[regex]::Replace($Text,'(?i)((?:password|passwd|pwd|token|secret|api[_-]?key|recoverypassword)\s*[:=]\s*)(?:"[^"]*"|''[^'']*''|\S+)','$1[REDACTED]')
    $Text=[regex]::Replace($Text,'(?i)((?:--?|/)(?:password|passwd|pwd|token|secret|api-key)\s+)(?:"[^"]*"|''[^'']*''|\S+)','$1[REDACTED]')
    $Text=[regex]::Replace($Text,'(?s)-----BEGIN [^-]*PRIVATE KEY-----.*?-----END [^-]*PRIVATE KEY-----','[PRIVATE-KEY-REDACTED]')
    $Text=[regex]::Replace($Text,'\b\d{6}(?:-\d{6}){7}\b','[RECOVERY-KEY-REDACTED]')
    [regex]::Replace($Text,'(?i)[a-z]:\\Users\\[^\\\s]+','C:\Users\[USER]')
}

function Add-MTNativeProcessEvidence {
    param([string]$Module,[string]$FilePath,[int]$ExitCode,[bool]$TimedOut=$false)
    # No arguments, credentials, account names or localized labels in this contract.
    $events=Get-Variable -Name MTNativeProcessEvents -Scope Global -ErrorAction SilentlyContinue
    if($null -ne $events -and $events.Value.Count -lt 256){
        $events.Value.Add([pscustomobject]@{module=$Module;executable=[IO.Path]::GetFileName($FilePath);exitCode=$ExitCode;timedOut=$TimedOut;observedAt=[DateTimeOffset]::Now.ToString('o')})
    }
}

function Get-MTSessionLogEvidence {
    param([Parameter(Mandatory)][string]$SessionPath,[bool]$IncludeLogs=$true)
    $logs=[Collections.Generic.List[object]]::new();$omitted=0;$readErrors=0;$visited=0;$enumerationTruncated=$false
    if($IncludeLogs){
        $base=[IO.Path]::GetFullPath($SessionPath).TrimEnd('\')
        $node=$base
        while($node){
            if((Get-Item -LiteralPath $node -Force -ErrorAction Stop).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'session_evidence_reparse_path'}
            $node=Split-Path -Parent $node
        }
        # Walk explicitly; never descend through reparse points.
        $queue=[Collections.Generic.Queue[string]]::new();$queue.Enqueue($base)
        while($queue.Count){
            $dir=$queue.Dequeue()
            try{$items=@(Get-ChildItem -LiteralPath $dir -Force -ErrorAction Stop)}catch{$readErrors++;continue}
            foreach($item in @($items|Sort-Object @{Expression={if($_.Name -eq 'sessione.log'){0}else{1}}},Name)){
                $visited++;if($visited -gt 1024){$enumerationTruncated=$true;break}
                if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){continue}
                if($item.PSIsContainer){$queue.Enqueue($item.FullName);continue}
                if($item.Name -notmatch '^(sessione\.log|.+\.out\.log(?:\.err)?|dcu-.+\.log)$'){continue}
                if($logs.Count -ge 12){$omitted++;continue}
                try{
                    $stream=[IO.File]::Open($item.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
                    try{
                        $truncated=$stream.Length -gt 65536
                        if($truncated){$null=$stream.Seek(-65536,[IO.SeekOrigin]::End)}
                        $reader=[IO.StreamReader]::new($stream,[Text.Encoding]::UTF8,$true)
                        try{$text=$reader.ReadToEnd()}finally{$reader.Dispose()}
                    }finally{$stream.Dispose()}
                    $safe=Protect-MTEvidenceText $text
                    $logs.Add([pscustomobject]@{source=$item.FullName.Substring($base.Length+1).Replace('\','/');truncated=$truncated;redacted=($safe -cne $text);text=$safe})
                }catch{$readErrors++}
            }
            if($enumerationTruncated){break}
        }
    }
    [pscustomobject]@{included=$IncludeLogs;maxFiles=12;maxBytesPerFile=65536;omittedFiles=$omitted;readErrors=$readErrors;enumerationTruncated=$enumerationTruncated;files=$logs.ToArray()}
}

function New-MTSessionExecutionEvidence {
    param([string]$SessionId,[DateTimeOffset]$Started,[DateTimeOffset]$Ended,[object[]]$Catalog,[object[]]$Selected,[object[]]$Results,[string]$SessionPath,[bool]$IncludeLogs=$true,[bool]$IsSystem=$false,[bool]$IsElevated=$false)
    $modules=@(foreach($entry in $Catalog){
        $r=$Results|Where-Object ModuleKey -eq $entry.Key|Select-Object -First 1
        [pscustomobject]@{key=$entry.Key;requested=($entry.Key -in @($Selected.Key));attempted=($null -ne $r);status=$(if($r){$r.Status.ToLowerInvariant()}else{'not_run'});reasonCode=$(if($r){$r.ReasonCode}elseif($entry.Key -in @($Selected.Key)){'execution_stopped'}else{'not_selected'});exitCode=$(if($r){$r.ExitCode}else{$null});durationMs=$(if($r){$r.DurationMs}else{$null});rebootRequired=$(if($r){[bool]$r.RebootRequired}else{$false});detail=$(if($r){Protect-MTEvidenceText ([string]$r.Detail)}else{$null})}
    })
    $state=if(@($modules|Where-Object status -eq 'error').Count){'error'}elseif(@($modules|Where-Object {$_.requested -and $_.status -in @('warn','skip','not_run')}).Count){'partial'}else{'ok'}
    $events=Get-Variable -Name MTNativeProcessEvents -Scope Global -ErrorAction SilentlyContinue
    $nativeEvents=@();if($events){$nativeEvents=$events.Value.ToArray()}
    [pscustomobject]@{schemaVersion='1.0';sessionId=$SessionId;startedAt=$Started.ToString('o');endedAt=$Ended.ToString('o');status=$state;identity=$(if($IsSystem){'system'}elseif($IsElevated){'elevated'}else{'user'});modules=$modules;processEvents=$nativeEvents;logs=(Get-MTSessionLogEvidence $SessionPath $IncludeLogs)}
}

function Update-MTInventoryExecutionEvidence {
    param([string]$Path,[object]$Execution)
    $snapshot=Get-Content -LiteralPath $Path -Raw -Encoding UTF8|ConvertFrom-Json
    $snapshot.maintenance.data|Add-Member -NotePropertyName execution -NotePropertyValue $Execution -Force
    Update-MTInventoryMaintenanceSummary -Snapshot $snapshot
    # Do not let successful OEM/WU observations hide a skipped requested module.
    if($Execution.status -eq 'error'){$snapshot.maintenance.status='error'}elseif($Execution.status -eq 'partial' -and $snapshot.maintenance.status -eq 'ok'){$snapshot.maintenance.status='partial'}
    $temporary=$Path+'.'+[guid]::NewGuid().ToString('N')+'.partial'
    try{
        [IO.File]::WriteAllText($temporary,($snapshot|ConvertTo-Json -Depth 24),[Text.UTF8Encoding]::new($false))
        [IO.File]::Replace($temporary,$Path,[System.Management.Automation.Language.NullString]::Value)
    }finally{if(Test-Path -LiteralPath $temporary){Remove-Item -LiteralPath $temporary -Force}}
}

function Publish-MTFinalInventoryEvidence {
    param([string]$LocalPath,[string]$Destination,[string]$SessionPath,[int]$TimeoutSeconds=15)
    if([string]::IsNullOrWhiteSpace($Destination)){return [pscustomobject]@{status='not_requested'}}
    # Work in an isolated child: an unavailable SMB server cannot indefinitely
    # block this final publication. The local snapshot is never removed.
    $helper=Join-Path $SessionPath 'publish-final-inventory.ps1'
    $body=@'
param([string]$Source,[string]$Destination)
$ErrorActionPreference='Stop'
$partial=$null
try {
 if(-not(Test-Path -LiteralPath $Destination -PathType Container)){throw 'destination_unavailable'}
 $final=Join-Path $Destination ([IO.Path]::GetFileName($Source))
 $partial=$final+'.'+[guid]::NewGuid().ToString('N')+'.partial'
 [IO.File]::Copy($Source,$partial,$false)
 if(Test-Path -LiteralPath $final){throw 'destination_already_exists'}
 [IO.File]::Move($partial,$final)
 exit 0
}catch{exit 1}finally{if($partial -and (Test-Path -LiteralPath $partial)){Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue}}
'@
    $body|Set-Content -LiteralPath $helper -Encoding UTF8
    $p=[Diagnostics.Process]::new()
    try{
        $p.StartInfo.FileName="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $p.StartInfo.Arguments='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File '+(ConvertTo-WindowsCommandLineArgument $helper)+' -Source '+(ConvertTo-WindowsCommandLineArgument $LocalPath)+' -Destination '+(ConvertTo-WindowsCommandLineArgument $Destination)
        $p.StartInfo.UseShellExecute=$false;$p.StartInfo.CreateNoWindow=$true
        $null=$p.Start();$clock=[Diagnostics.Stopwatch]::StartNew();$lastNotice=0
        while(-not $p.WaitForExit(1000)){
            if($clock.Elapsed.TotalSeconds -ge $TimeoutSeconds){$p.Kill();$null=$p.WaitForExit(5000);return [pscustomobject]@{status='warning';errorCode='session_publication_timeout'}}
            if($clock.Elapsed.TotalSeconds-$lastNotice -ge 5){Write-Main (Get-MTRuntimeText 'EVIDENCE_PUBLICATION_WAIT' @([int]$clock.Elapsed.TotalSeconds));$lastNotice=$clock.Elapsed.TotalSeconds}
        }
        if($p.ExitCode -ne 0){return [pscustomobject]@{status='warning';errorCode='session_publication_failed'}}
        [pscustomobject]@{status='ok'}
    }catch{[pscustomobject]@{status='warning';errorCode='session_publication_failed'}}finally{
        $p.Dispose()
        if(Test-Path -LiteralPath $helper){Remove-Item -LiteralPath $helper -Force -ErrorAction SilentlyContinue}
    }
}
