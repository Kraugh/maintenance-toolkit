param([Parameter(Mandatory)][string]$WorkRoot,[switch]$InspectOnly,[switch]$VerifyRestorePoint)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\LenovoClientUpdate.ps1"
$Root=Assert-MTLenovoWorkPath $WorkRoot
$Result=[ordered]@{status='Running';maintenanceExecuted=$false;installationRequested=$false;rebootRequested=$false;startedAt=[DateTimeOffset]::Now.ToString('o')}
try {
    if($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess){throw 'MT_LENOVO_HOST_INVALID'}
    New-Item -ItemType Directory -Path $Root -Force -ErrorAction Stop | Out-Null
    $env:TEMP=$Root;$env:TMP=$Root
    $Identity=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if($Identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        $Acl=New-Object Security.AccessControl.DirectorySecurity
        $Acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)')
        Set-Acl -LiteralPath $Root -AclObject $Acl -ErrorAction Stop
    } elseif(-not $InspectOnly){throw 'MT_LENOVO_ADMIN_REQUIRED'}
    if(-not $InspectOnly) {
        $System=Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        if($System.Manufacturer -notmatch '^LENOVO$'){throw 'MT_LENOVO_MANUFACTURER_INVALID'}
    }
    if($VerifyRestorePoint) {
        if($InspectOnly){throw 'MT_LENOVO_PROBE_MODE_INVALID'}
        # Explicit hardware-pilot switch only: normal OEM detection never requests this.
        . "$PSScriptRoot\RestorePointFunctions.ps1"
        function Get-MTRuntimeText {param($Key,$Arguments) $Key+' '+($Arguments -join ',')}
        function Write-Ok {param($Text,$Module) Write-Verbose $Text}
        $env:MT_SESSION_DIR=$Root
        $env:MT_VERSION='Lenovo-restore-pilot'
        $Before=@(Get-ComputerRestorePoint -ErrorAction Stop | Select-Object -ExpandProperty SequenceNumber)
        $Point=Get-MTVerifiedRestorePoint -Manufacturer 'Lenovo'
        $Result.restorePointVerification=[ordered]@{status='verified';sequenceNumber=$Point.sequenceNumber;createdAt=$Point.createdAt;createdNow=($Point.sequenceNumber -notin $Before);frequencyPolicyChanged=$false}
    }
    $Tool=Initialize-MTLenovoTool -WorkRoot $Root
    if($InspectOnly) {
        $Module=Import-Module -Name $Tool.Manifest -PassThru -ErrorAction Stop
        $Result.tool=$Tool;$Result.moduleVersion=$Module.Version.ToString()
        $Result.commands=@(Get-Command -Module $Module.Name | Select-Object -ExpandProperty Name)
    } else {
        $Result.model=[string]$System.Model
        $Result.identitySid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
        # Inventory only: never enable protection, create a point or alter frequency here.
        try {
            $Points=@(Get-ComputerRestorePoint -ErrorAction Stop)
            $Recent=@($Points|Where-Object {
                try {
                    $Created=if($_.CreationTime -is [datetime]){$_.CreationTime}else{[Management.ManagementDateTimeConverter]::ToDateTime([string]$_.CreationTime)}
                    [int]$_.EventType -eq 100 -and $Created -ge (Get-Date).AddHours(-24) -and $Created -le (Get-Date)
                } catch {$false}
            })
            $Result.restorePointReadiness=[ordered]@{queryStatus='completed';recentCompletedCount=$Recent.Count;creationRequested=$false}
        } catch {$Result.restorePointReadiness=[ordered]@{queryStatus='unavailable';recentCompletedCount=$null;creationRequested=$false}}
        $Result.systemUpdatePolicyPresent=(Test-Path 'HKLM:\SOFTWARE\Policies\Lenovo\System Update')
        $Detection=Invoke-MTLenovoDetection -Tool $Tool -WorkRoot $Root
        $CurrentBios=[string](Get-CimInstance Win32_BIOS -ErrorAction Stop).SMBIOSBIOSVersion
        foreach($Update in @($Detection.Updates|Where-Object type -eq 'bios')){$Update.currentVersion=$CurrentBios}
        $Result.oem=New-MTLenovoStatus -Detection $Detection -Tool $Tool -CurrentBios $CurrentBios
        $Result.candidates=@($Detection.Updates)
        $Result.scanComplete=$Detection.Complete
        $Result.warningCount=@($Detection.Warnings).Count
        $Result.powershell=$PSVersionTable.PSVersion.ToString()
        $Result.osVersion=[Environment]::OSVersion.Version.ToString()
    }
    $Result.status='Completed'
} catch {$Result.status='Failed';$Result.errorCode=$_.Exception.Message}
finally {
    $Result.finishedAt=[DateTimeOffset]::Now.ToString('o')
    $Result | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $Root 'result.json') -Encoding UTF8
}
if($Result.status -eq 'Failed'){exit 1}
exit 0
