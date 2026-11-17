param([Parameter(Mandatory)][string]$ComputerName,[string]$PayloadDirectory=$PSScriptRoot,[switch]$VerifyRestorePoint)
$ErrorActionPreference='Stop'
if($ComputerName -notmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,62}$'){throw 'MT_LENOVO_HOSTNAME_INVALID'}
$Principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if(-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'MT_LENOVO_ADMIN_REQUIRED'}
$Id=[guid]::NewGuid().ToString('N')
$Remote='C:\Temp\MaintenanceToolkit-Lenovo-Pilot-'+$Id
$Share='\\'+$ComputerName+'\C$\Temp\MaintenanceToolkit-Lenovo-Pilot-'+$Id
$Local=Join-Path 'C:\Temp' ('MaintenanceToolkit-Lenovo-Result-'+$Id)
$TaskName='MT-Lenovo-Detection-'+$Id
$R=[ordered]@{status='Preparing';computer=$ComputerName;remoteDirectory=$Remote;localDirectory=$Local;taskName=$TaskName;taskRemoved=$false;remoteDirectoryRemoved=$false;installationRequested=$false;rebootRequested=$false}
$Registered=$false;$SafeToRemove=$false;$Archive=$null;$Folder=$null
New-Item -ItemType Directory -Path $Local -ErrorAction Stop|Out-Null
try {
    if(Test-Path -LiteralPath $Share){throw 'MT_LENOVO_REMOTE_PATH_EXISTS'}
    New-Item -ItemType Directory -Path $Share -ErrorAction Stop|Out-Null
    $Acl=New-Object Security.AccessControl.DirectorySecurity
    $Acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)')
    Set-Acl -LiteralPath $Share -AclObject $Acl -ErrorAction Stop
    foreach($Name in @('LenovoClientUpdate.ps1','Invoke-LenovoDetection.ps1')) {
        $Source=Join-Path $PayloadDirectory $Name
        $Target=Join-Path $Share $Name
        Copy-Item -LiteralPath $Source -Destination $Target -ErrorAction Stop
        if((Get-FileHash $Source).Hash -ne (Get-FileHash $Target).Hash){throw 'MT_LENOVO_PROBE_COPY_MISMATCH'}
    }
    if($VerifyRestorePoint) {
        $Source=Join-Path $PayloadDirectory 'RestorePointFunctions.ps1'
        $Target=Join-Path $Share 'RestorePointFunctions.ps1'
        Copy-Item -LiteralPath $Source -Destination $Target -ErrorAction Stop
        if((Get-FileHash $Source).Hash -ne (Get-FileHash $Target).Hash){throw 'MT_LENOVO_PROBE_COPY_MISMATCH'}
    }
    $R|ConvertTo-Json|Set-Content (Join-Path $Share 'resource-ledger.json') -Encoding UTF8
    # Task Scheduler COM/RPC works without enabling WinRM or changing its configuration.
    $Service=New-Object -ComObject Schedule.Service
    $Service.Connect($ComputerName)
    $Folder=$Service.GetFolder('\')
    $Existing=$null
    try{$Existing=$Folder.GetTask($TaskName)}catch{
        $Cause=$_.Exception
        while($Cause.InnerException){$Cause=$Cause.InnerException}
        if($Cause.HResult -notin @(-2147024894,-2147024893)){throw}
    }
    if($null -ne $Existing){throw 'MT_LENOVO_TASK_ALREADY_EXISTS'}
    $Definition=$Service.NewTask(0)
    $Definition.RegistrationInfo.Description='MT Lenovo detection only; '+$Remote
    $Definition.Principal.UserId='SYSTEM';$Definition.Principal.LogonType=5;$Definition.Principal.RunLevel=1
    $Definition.Settings.Enabled=$true;$Definition.Settings.AllowDemandStart=$true
    $Definition.Settings.DisallowStartIfOnBatteries=$false;$Definition.Settings.StopIfGoingOnBatteries=$false
    $Definition.Settings.MultipleInstances=2;$Definition.Settings.ExecutionTimeLimit='PT30M'
    $Action=$Definition.Actions.Create(0)
    $Action.Path='C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
    $Action.Arguments='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$Remote+'\Invoke-LenovoDetection.ps1" -WorkRoot "'+$Remote+'\execution"'
    if($VerifyRestorePoint){$Action.Arguments+=' -VerifyRestorePoint'}
    $Task=$Folder.RegisterTaskDefinition($TaskName,$Definition,2,'SYSTEM',$null,5,'D:P(A;;FA;;;SY)(A;;FA;;;BA)')
    $Registered=$true
    $null=$Task.Run($null)
    $R.status='Running'
    $Clock=[Diagnostics.Stopwatch]::StartNew()
    do {
        Start-Sleep -Seconds 3
        $State=$Folder.GetTask($TaskName).State
        Write-Progress -Activity 'Lenovo OEM detection' -Status $Clock.Elapsed.ToString('hh\:mm\:ss')
        if($Clock.Elapsed.TotalMinutes -gt 31){throw 'MT_LENOVO_PROBE_TIMEOUT'}
    } while($State -eq 4 -or $State -eq 2)
    $ResultPath=Join-Path $Share 'execution\result.json'
    if(-not(Test-Path -LiteralPath $ResultPath)){throw 'MT_LENOVO_NO_RESULT'}
    Copy-Item -LiteralPath $ResultPath -Destination (Join-Path $Local 'result.json')
    if(Test-Path (Join-Path $Share 'execution\vendor-logs')){Copy-Item (Join-Path $Share 'execution\vendor-logs') $Local -Recurse}
    $Result=Get-Content -LiteralPath (Join-Path $Local 'result.json') -Raw -Encoding UTF8|ConvertFrom-Json
    $SafeToRemove=($Result.status -in @('Completed','Failed') -and $Result.installationRequested -eq $false -and $Result.rebootRequested -eq $false)
    if($Result.status -ne 'Completed'){throw ([string]$Result.errorCode)}
    if($Result.identitySid -ne 'S-1-5-18' -or $Result.installationRequested -ne $false -or $Result.rebootRequested -ne $false){throw 'MT_LENOVO_PROBE_CONTRACT_INVALID'}
    $Rows=@($Result.candidates)
    $R.status=if($Result.scanComplete){'Completed'}else{'Incomplete'}
    $R.model=$Result.model;$R.identitySid=$Result.identitySid;$R.warningCount=$Result.warningCount
    $R.restorePointReadiness=$Result.restorePointReadiness;$R.systemUpdatePolicyPresent=$Result.systemUpdatePolicyPresent
    if($VerifyRestorePoint){$R.restorePointVerification=$Result.restorePointVerification}
    $R.updates=@($Rows|Select-Object id,name,type,currentVersion,targetVersion,status,reason,eligibleForAutomaticInstall,vendorRebootType)
} catch {$R.status='Failed';$R.errorCode=$_.Exception.Message}
finally {
    Write-Progress -Activity 'Lenovo OEM detection' -Completed
    if($Registered -and $Folder) {
        try {
            $Owned=$Folder.GetTask($TaskName)
            if($Owned.Definition.RegistrationInfo.Description -ne ('MT Lenovo detection only; '+$Remote)){throw 'MT_LENOVO_TASK_OWNERSHIP_MISMATCH'}
            if($Owned.State -in @(2,4)){throw 'MT_LENOVO_TASK_STILL_RUNNING'}
            $Folder.DeleteTask($TaskName,0);$R.taskRemoved=$true
        } catch {$R.taskCleanupError=$_.Exception.Message}
    }
    $R|ConvertTo-Json -Depth 7|Set-Content (Join-Path $Local 'summary.json') -Encoding UTF8
    try {
        $Stamp=[TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTimeOffset]::UtcNow,'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
        $Archive=Join-Path 'C:\Temp' ('MaintenanceToolkit-Lenovo-Evidence-'+$Stamp+'-'+$Id+'.zip')
        Compress-Archive -LiteralPath $Local -DestinationPath $Archive -ErrorAction Stop
        $R.archive=$Archive
        # Only retired, uniquely owned work with a preserved evidence archive is disposable.
        if($SafeToRemove -and $R.taskRemoved -and $Share -eq ('\\'+$ComputerName+'\C$\Temp\MaintenanceToolkit-Lenovo-Pilot-'+$Id)) {
            if((Get-Item -LiteralPath $Share -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MT_LENOVO_CLEANUP_LINK'}
            Remove-Item -LiteralPath $Share -Recurse -Force -ErrorAction Stop
            $R.remoteDirectoryRemoved=$true
        }
    } catch {$R.fileCleanupError=$_.Exception.Message}
    $R|ConvertTo-Json -Depth 7|Set-Content (Join-Path $Local 'summary.json') -Encoding UTF8
    if($Archive -and (Test-Path -LiteralPath $Archive)) {
        try {
            # Finalize the still-private handoff with the actual cleanup outcome.
            Compress-Archive -LiteralPath $Local -DestinationPath $Archive -Force -ErrorAction Stop
            $R.archiveSha256=(Get-FileHash $Archive).Hash
            if((Split-Path -Parent ([IO.Path]::GetFullPath($Local))) -ne 'C:\Temp'){throw 'MT_LENOVO_LOCAL_CLEANUP_PATH_INVALID'}
            Remove-Item -LiteralPath $Local -Recurse -Force -ErrorAction Stop
            $R.localDirectoryRemoved=$true
        } catch {$R.localCleanupError=$_.Exception.Message}
    }
    # Copy only the bounded, explicit summary; never serialize raw COM/CIM objects.
    $Text=$R|ConvertTo-Json -Depth 7
    $Text|Set-Clipboard
    Get-Clipboard
}
