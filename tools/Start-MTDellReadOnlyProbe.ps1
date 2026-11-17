#requires -Version 5.1
#requires -RunAsAdministrator
<# Developer diagnostic. Run on the Dell only, not on the development VM.
   Creates one protected evidence directory and one on-demand SYSTEM task.
   The task is removed on exit; the evidence directory is kept for review. #>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess) { throw 'WINDOWS_POWERSHELL_51_X64_REQUIRED' }
$machine = Get-CimInstance Win32_ComputerSystem
if ($machine.Manufacturer -notmatch '^Dell\b') { throw 'DELL_REQUIRED_NO_RESOURCES_CREATED' }
foreach ($name in @('Register-ScheduledTask','Start-ScheduledTask','Get-ScheduledTask','Get-ScheduledTaskInfo','Unregister-ScheduledTask','Get-ComputerRestorePoint')) {
    Get-Command $name -ErrorAction Stop | Out-Null
}
$source = Join-Path $PSScriptRoot 'Invoke-MTDellReadOnlyProbe.ps1'
$sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
$programData = Get-Item -LiteralPath 'C:\ProgramData' -Force
if ($programData.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'PROGRAMDATA_REPARSE_POINT' }
$stamp = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, 'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
$name = 'MaintenanceToolkit-Issue29-' + $stamp + '-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$stage = Join-Path 'C:\ProgramData' $name
$workBase = 'C:\Kraugh-MT-Work'
$vendorWork = Join-Path $workBase ('Issue29-' + [guid]::NewGuid().ToString('N'))
$payload = Join-Path $stage 'Invoke-MTDellReadOnlyProbe.ps1'
$ledgerPath = Join-Path $stage 'resource-ledger.json'
$registered = $false; $taskStopped = $false
$summary = $null
$workBaseCreated = $false
New-Item -ItemType Directory -Path $stage -ErrorAction Stop | Out-Null
$acl = New-Object Security.AccessControl.DirectorySecurity
$acl.SetAccessRuleProtection($true, $false)
$admin = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
$system = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
$acl.SetOwner($admin)
foreach ($sid in @($admin,$system)) {
    $rule = New-Object Security.AccessControl.FileSystemAccessRule($sid,'FullControl','ContainerInherit,ObjectInherit','None','Allow')
    $acl.AddAccessRule($rule)
}
Set-Acl -LiteralPath $stage -AclObject $acl
$ledger = [ordered]@{
    stage=$stage; taskName=$name; taskPath='\'; payload=$payload; sourceSha256=$sourceHash
    vendorWork=$vendorWork; vendorWorkRemoved=$false; vendorEvidenceCopied=$false
    taskRegistered=$false; taskRemoved=$false; diagnosticExitCode=$null; status='Preparing'
    retained='Protected diagnostic outputs for review; no operational configuration copied'
}
try {
    $ledger | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ledgerPath -Encoding UTF8
    if (-not (Test-Path -LiteralPath $workBase)) {
        New-Item -ItemType Directory -Path $workBase -ErrorAction Stop | Out-Null
        $workBaseCreated = $true
        $ledger['workBaseCreated'] = $workBase
        $ledger | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ledgerPath -Encoding UTF8
    }
    if ((Get-Item -LiteralPath $workBase -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'VENDOR_WORK_BASE_REPARSE_POINT' }
    New-Item -ItemType Directory -Path $vendorWork -ErrorAction Stop | Out-Null
    Set-Acl -LiteralPath $vendorWork -AclObject $acl
    Copy-Item -LiteralPath $source -Destination $payload -ErrorAction Stop
    if ((Get-FileHash -LiteralPath $payload).Hash -ne $sourceHash) { throw 'PROBE_COPY_HASH_MISMATCH' }
    if (Get-ScheduledTask -TaskName $name -TaskPath '\' -ErrorAction SilentlyContinue) { throw 'TASK_COLLISION' }
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}" -OutputDirectory "{1}" -VendorWorkDirectory "{2}"' -f $payload,$stage,$vendorWork
    $action = New-ScheduledTaskAction -Execute $powershell -Argument $arguments -WorkingDirectory $stage
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 25) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
    # No trigger and no credentials; no permanent maintenance task.
    Register-ScheduledTask -TaskName $name -TaskPath '\' -Action $action -Principal $principal -Settings $settings -Description 'MT issue 29: restore-point inventory and DCU scan only' -ErrorAction Stop | Out-Null
    $registered = $true; $ledger.taskRegistered = $true; $ledger.status = 'Running'
    $ledger | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ledgerPath -Encoding UTF8
    $started = Get-Date
    Start-ScheduledTask -TaskName $name -TaskPath '\'
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        Start-Sleep -Seconds 2
        $task = Get-ScheduledTask -TaskName $name -TaskPath '\' -ErrorAction Stop
        $info = Get-ScheduledTaskInfo -TaskName $name -TaskPath '\' -ErrorAction Stop
        Write-Progress -Activity 'MT issue 29: SYSTEM diagnostic scan' -Status ('Elapsed: {0:hh\:mm\:ss}' -f $clock.Elapsed) -PercentComplete -1
        if ($info.LastRunTime -ge $started.AddSeconds(-5) -and $task.State -notin @('Running','Queued')) {
            $taskStopped = $true; break
        }
        if ($clock.Elapsed.TotalMinutes -ge 26) { throw 'TASK_WAIT_TIMEOUT_EVIDENCE_RETAINED' }
    } while ($true)
    $ledger.diagnosticExitCode = $info.LastTaskResult
    $summaryPath = Join-Path $stage 'summary.json'
    if (-not (Test-Path -LiteralPath $summaryPath)) { throw 'NO_DIAGNOSTIC_SUMMARY' }
    $summary = Get-Content -LiteralPath $summaryPath -Raw | ConvertFrom-Json
    $ledger.status = $summary.status
    $summary | Select-Object status,identitySid,maintenanceExecuted,installationRequested,rebootRequested | Format-List
    $summary.scans | Select-Object name,status,processCode,nativeCode,effectiveCode,reportCount,elapsedSeconds | Format-Table -AutoSize
} catch {
    $ledger.status = 'Stopped'
    $ledger['error'] = $_.Exception.Message
    throw
} finally {
    Write-Progress -Activity 'MT issue 29: SYSTEM diagnostic scan' -Completed
    if ($registered) {
        try {
            $task = Get-ScheduledTask -TaskName $name -TaskPath '\' -ErrorAction Stop
            if ($task.State -in @('Running','Queued')) {
                # Stop only the task created by this invocation, never OEM services.
                Stop-ScheduledTask -TaskName $name -TaskPath '\' -ErrorAction Stop
                $taskStopped = $false
                $ledger['timeoutCleanupLimit'] = 'Task stopped; vendor child/service completion not established; retain stage'
            }
            Unregister-ScheduledTask -TaskName $name -TaskPath '\' -Confirm:$false -ErrorAction Stop
            $ledger.taskRemoved = $true
        } catch { $ledger['taskCleanupError'] = $_.Exception.Message }
    }
    # Only clean the invocation's own vendor directory after the task exited.
    if ($taskStopped -and $summary -and -not @($summary.scans | Where-Object { $_.timedOut -or $_.selfUpdateObserved }).Count -and (Test-Path -LiteralPath $vendorWork)) {
        try {
            $resolved = (Resolve-Path -LiteralPath $vendorWork).Path
            if ([IO.Path]::GetDirectoryName($resolved) -ne $workBase -or [IO.Path]::GetFileName($resolved) -notmatch '^Issue29-[a-f0-9]{32}$') { throw 'UNEXPECTED_CLEANUP_PATH' }
            $pending = New-Object 'System.Collections.Generic.Stack[string]'
            $pending.Push($resolved)
            $files = @()
            while ($pending.Count) {
                $directory = $pending.Pop()
                if ((Get-Item -LiteralPath $directory -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'VENDOR_WORK_LINK' }
                foreach ($item in Get-ChildItem -LiteralPath $directory -Force) {
                    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'VENDOR_WORK_LINK' }
                    if ($item.PSIsContainer) { $pending.Push($item.FullName) } else { $files += $item }
                }
            }
            $copy = Join-Path $stage 'vendor-work'
            if (Test-Path -LiteralPath $copy) { throw 'VENDOR_EVIDENCE_COPY_COLLISION' }
            Copy-Item -LiteralPath $resolved -Destination $copy -Recurse -ErrorAction Stop
            foreach ($file in $files) {
                $relative = $file.FullName.Substring($resolved.Length + 1)
                if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath (Join-Path $copy $relative)).Hash) { throw 'VENDOR_EVIDENCE_COPY_HASH_MISMATCH' }
            }
            $ledger.vendorEvidenceCopied = $true
            Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction Stop
            $ledger.vendorWorkRemoved = -not (Test-Path -LiteralPath $resolved)
            if ($ledger.vendorWorkRemoved -and $workBaseCreated -and @(Get-ChildItem -LiteralPath $workBase -Force).Count -eq 0) {
                if ((Get-Item -LiteralPath $workBase -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'WORK_BASE_CLEANUP_LINK' }
                Remove-Item -LiteralPath $workBase -ErrorAction Stop
            }
        } catch { $ledger['vendorCleanupError'] = $_.Exception.Message }
    }
    $ledger | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ledgerPath -Encoding UTF8
    Write-Host "Evidence: $stage"
    Write-Host "Task removed: $($ledger.taskRemoved)"
    Write-Host "Vendor work removed: $($ledger.vendorWorkRemoved)"
    Write-Host 'Share summary.json and resource-ledger.json first. Raw Dell logs may contain device identifiers.'
}
