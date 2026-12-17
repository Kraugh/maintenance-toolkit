#requires -Version 5.1
[CmdletBinding()]
param([Parameter(Mandatory)][string]$ComputerName)
$ErrorActionPreference='Stop'
# Run this controller from an authorized domain administrator PC. Only --version
# is invoked on the target, through one temporary SYSTEM task. No MT maintenance.
$Worker=@'
param([string]$Work)
$ErrorActionPreference='Stop'
$env:TEMP=$Work;$env:TMP=$Work
$r=[ordered]@{status='Running';identitySid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value;is64Bit=[Environment]::Is64BitProcess;startedAt=[DateTimeOffset]::Now.ToString('o');packages=@();candidates=@();errors=@();installationRequested=$false;upgradeRequested=$false;rebootRequested=$false}
try {
 if($r.identitySid -ne 'S-1-5-18'){throw 'Expected SYSTEM'}
 $root=Join-Path $env:ProgramFiles 'WindowsApps'
 $paths=@()
 try {
  foreach($p in @(Get-AppxPackage -AllUsers -Name Microsoft.DesktopAppInstaller -ErrorAction Stop)) {
   $r.packages+=@{version=[string]$p.Version;architecture=[string]$p.Architecture;status=[string]$p.Status;location=[string]$p.InstallLocation;userStates=@($p.PackageUserInformation|ForEach-Object {[string]$_.InstallState})}
   if($p.InstallLocation){$paths+=Join-Path $p.InstallLocation 'winget.exe'}
  }
 } catch {$r.errors+=('Appx: '+$_.Exception.Message)}
 try {
  $paths+=@(Get-ChildItem -LiteralPath $root -Directory -ErrorAction Stop | Where-Object Name -like 'Microsoft.DesktopAppInstaller_*__8wekyb3d8bbwe' | ForEach-Object {Join-Path $_.FullName 'winget.exe'})
 } catch {$r.errors+=('WindowsApps enumeration: '+$_.Exception.Message)}
 $cmd=Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1
 $r.pathCommand=if($cmd){$cmd.Source}else{$null}
 foreach($path in @($paths|Sort-Object -Unique|Select-Object -First 8)) {
  $x=[ordered]@{path=$path;signature=$null;publisher=$null;exitCode=$null;output=$null;stderr=$null;error=$null;nativeError=$null;timedOut=$false;usable=$false}
  $proc=$null
  try {
   if(-not $path.StartsWith($root.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Outside WindowsApps'}
   $sig=Get-AuthenticodeSignature -LiteralPath $path -ErrorAction Stop
   $x.signature=[string]$sig.Status
   if($sig.SignerCertificate){$x.publisher=$sig.SignerCertificate.Subject}
   if($sig.Status -ne 'Valid' -or $x.publisher -notmatch 'O=Microsoft Corporation(?:,|$)'){throw 'Microsoft signature not verified; execution skipped'}
   $proc=New-Object Diagnostics.Process
   $proc.StartInfo.FileName=$path;$proc.StartInfo.Arguments='--version'
   $proc.StartInfo.WorkingDirectory=$Work
   $proc.StartInfo.UseShellExecute=$false;$proc.StartInfo.CreateNoWindow=$true
   $proc.StartInfo.RedirectStandardOutput=$true;$proc.StartInfo.RedirectStandardError=$true
   if(-not $proc.Start()){throw 'Process start returned false'}
   $out=$proc.StandardOutput.ReadToEndAsync();$err=$proc.StandardError.ReadToEndAsync()
   if(-not $proc.WaitForExit(15000)){$x.timedOut=$true;$proc.Kill();$null=$proc.WaitForExit(5000)}
   if($proc.HasExited){$x.exitCode=$proc.ExitCode}
   if($out.IsCompleted){$x.output=$out.Result.Substring(0,[Math]::Min(1500,$out.Result.Length))}
   if($err.IsCompleted){$x.stderr=$err.Result.Substring(0,[Math]::Min(1500,$err.Result.Length))}
   $x.usable=($x.exitCode -eq 0 -and $x.output -match '^\s*v?\d+\.\d+' -and -not $x.timedOut)
  } catch {$x.error=$_.Exception.Message;$e=$_.Exception;while($e.InnerException){$e=$e.InnerException};if($e -is [ComponentModel.Win32Exception]){$x.nativeError=$e.NativeErrorCode}}
  finally {if($proc){$proc.Dispose()}}
  $r.candidates+=$x
 }
 $r.status='Completed'
} catch {$r.status='Failed';$r.errors+=$_.Exception.Message}
$r.finishedAt=[DateTimeOffset]::Now.ToString('o')
$r|ConvertTo-Json -Depth 9|Set-Content -LiteralPath (Join-Path $Work 'result.json') -Encoding UTF8
'@
$id=[guid]::NewGuid().ToString('N')
$stamp=[TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTimeOffset]::UtcNow,'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
$directory='C:\Temp\MaintenanceToolkit-Winget-System-'+$stamp+'-'+$id
$taskName='MT-Winget-Version-'+$id
$localResult=$directory+'.json'
$remoteResult=Invoke-Command -ComputerName $ComputerName -ArgumentList $directory,$taskName,$Worker -ScriptBlock {
 param($directory,$taskName,$worker)
 $ErrorActionPreference='Stop'
 if(Test-Path -LiteralPath $directory){throw 'Diagnostic directory already exists'}
 $taskCreated=$false;$completed=$false;$evidenceRead=$false
 $result=[ordered]@{directory=$directory;taskName=$taskName;taskRemoved=$false;remoteDirectoryRemoved=$false;probe=$null;error=$null}
 try {
  New-Item -ItemType Directory -Path $directory -ErrorAction Stop|Out-Null
  $acl=New-Object Security.AccessControl.DirectorySecurity
  $acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)')
  Set-Acl -LiteralPath $directory -AclObject $acl
  $script=Join-Path $directory 'Probe.ps1'
  $worker|Set-Content -LiteralPath $script -Encoding UTF8
  $action=New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$script+'" -Work "'+$directory+'"') -WorkingDirectory $directory
  $principal=New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
  $settings=New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
  Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Settings $settings -ErrorAction Stop|Out-Null
  $taskCreated=$true
  Start-ScheduledTask -TaskName $taskName
  $clock=[Diagnostics.Stopwatch]::StartNew();$lastNotice=0
  do {
   Start-Sleep -Seconds 2
   $task=Get-ScheduledTask -TaskName $taskName -ErrorAction Stop
   $file=Join-Path $directory 'result.json'
   if((Test-Path -LiteralPath $file) -and $task.State -notin @('Running','Queued')){$completed=$true;break}
   if($clock.Elapsed.TotalSeconds-$lastNotice -ge 10){Write-Host ('WinGet --version SYSTEM: attesa risultato, trascorsi {0}s' -f [int]$clock.Elapsed.TotalSeconds);$lastNotice=$clock.Elapsed.TotalSeconds}
  } while($clock.Elapsed.TotalSeconds -lt 240)
  if(-not $completed){throw 'SYSTEM probe timed out; leave task to its configured execution limit, inspect recorded paths'}
  $result.probe=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
  $evidenceRead=$true
 } catch {$result.error=$_.Exception.Message}
 finally {
  if($taskCreated -and $completed){
   try {Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction Stop;$result.taskRemoved=$true}catch{$result.cleanupError=$_.Exception.Message}
  }
  if($completed -and $evidenceRead -and $result.taskRemoved){
   try {
    $resolved=(Resolve-Path -LiteralPath $directory).Path
    if($resolved -ne $directory -or -not $resolved.StartsWith('C:\Temp\MaintenanceToolkit-Winget-System-')){throw 'Unexpected cleanup path'}
    Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction Stop
    $result.remoteDirectoryRemoved=$true
   }catch{$result.cleanupError=$_.Exception.Message}
  }
 }
 $result|ConvertTo-Json -Depth 12
}
if(-not $remoteResult){throw 'No remote evidence returned'}
# Only a single result is kept on the controller; no raw archive or extracted tree.
if(-not(Test-Path -LiteralPath 'C:\Temp')){New-Item -ItemType Directory -Path 'C:\Temp'|Out-Null}
$remoteResult|Set-Content -LiteralPath $localResult -Encoding UTF8
$report="FILE: $localResult`r`n"+($remoteResult -join "`r`n")
$report|Set-Clipboard
Get-Clipboard
