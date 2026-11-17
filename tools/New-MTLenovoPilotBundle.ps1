param([string]$ProjectRoot=(Split-Path -Parent $PSScriptRoot),[switch]$IncludeRestorePointPilot)
$ErrorActionPreference='Stop'
$OutputRoot=Join-Path $ProjectRoot 'dist'
$Stamp=[TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTimeOffset]::UtcNow,'W. Europe Standard Time').ToString('yyyyMMdd-HHmmss')
$OutputPath=Join-Path $OutputRoot ('MaintenanceToolkit-Lenovo-Pilot-'+$Stamp+'.ps1')
if(Test-Path -LiteralPath $OutputPath){throw 'MT_LENOVO_BUNDLE_ALREADY_EXISTS'}
$Header=@'
param([Parameter(Mandatory)][string]$ComputerName,[switch]$VerifyRestorePoint)
$ErrorActionPreference='Stop'
$PayloadDirectory=Join-Path 'C:\Temp' ('MaintenanceToolkit-Lenovo-Input-'+[guid]::NewGuid().ToString('N'))
$Identity=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if(-not $Identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'MT_LENOVO_ADMIN_REQUIRED'}
New-Item -ItemType Directory -Path $PayloadDirectory -ErrorAction Stop|Out-Null
try {
$Acl=New-Object Security.AccessControl.DirectorySecurity
$Acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)')
Set-Acl -LiteralPath $PayloadDirectory -AclObject $Acl -ErrorAction Stop
'@
$Text=$Header+"`r`n"
if(-not $IncludeRestorePointPilot){$Text=$Text.Replace("`$ErrorActionPreference='Stop'","`$ErrorActionPreference='Stop'`r`nif(`$VerifyRestorePoint){throw 'MT_LENOVO_RESTORE_PILOT_NOT_INCLUDED'}")}
foreach($Name in @('LenovoClientUpdate.ps1','Invoke-LenovoDetection.ps1')) {
    $Source=[IO.File]::ReadAllText((Join-Path $ProjectRoot ('app/modules/oem/'+$Name)))
    if($Source -match "(?m)^'@\s*$"){throw 'MT_LENOVO_BUNDLE_LITERAL_CONFLICT'}
    $Text+="@'`r`n"+$Source+"`r`n'@ | Set-Content -LiteralPath (Join-Path `$PayloadDirectory '$Name') -Encoding UTF8`r`n"
}
if($IncludeRestorePointPilot) {
    $Tokens=$null;$Errors=$null
    $Ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $ProjectRoot 'app/modules/oem/HPImageAssistant.ps1'),[ref]$Tokens,[ref]$Errors)
    if($Errors){throw 'MT_LENOVO_RESTORE_SOURCE_INVALID'}
    $Names=@('Get-MTRestorePointDate','Get-MTRecentRestorePoints','Save-MTVerifiedRestorePoint','Get-MTVerifiedRestorePoint')
    $Functions=@($Ast.FindAll({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in $Names},$false))
    if($Functions.Count -ne 4){throw 'MT_LENOVO_RESTORE_SOURCE_INVALID'}
    $Source=($Functions|ForEach-Object {$_.Extent.Text}) -join "`r`n"
    $Text+="@'`r`n"+$Source+"`r`n'@ | Set-Content -LiteralPath (Join-Path `$PayloadDirectory 'RestorePointFunctions.ps1') -Encoding UTF8`r`n"
}
$Controller=[IO.File]::ReadAllText((Join-Path $ProjectRoot 'tools/Start-MTLenovoDetectionPilot.ps1'))
$Controller=[regex]::Replace($Controller,'\Aparam\([^\r\n]+\)\r?\n','')
$Text+=$Controller+"`r`n"
$Footer=@'
} finally {
    try {
        if((Split-Path -Parent ([IO.Path]::GetFullPath($PayloadDirectory))) -ne 'C:\Temp'){throw 'MT_LENOVO_INPUT_CLEANUP_PATH_INVALID'}
        if((Get-Item -LiteralPath $PayloadDirectory -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MT_LENOVO_INPUT_LINK'}
        Remove-Item -LiteralPath $PayloadDirectory -Recurse -Force -ErrorAction Stop
    } catch {Write-Warning ('MT_LENOVO_INPUT_CLEANUP_FAILED: '+$PayloadDirectory)}
}
'@
$Text+=$Footer
$Tokens=$null;$Errors=$null
[Management.Automation.Language.Parser]::ParseInput($Text,[ref]$Tokens,[ref]$Errors)|Out-Null
if($Errors){throw ($Errors|Out-String)}
[IO.File]::WriteAllText($OutputPath,$Text,(New-Object Text.UTF8Encoding($true)))
Get-FileHash -LiteralPath $OutputPath -Algorithm SHA256
