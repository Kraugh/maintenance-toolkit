param([string]$ProjectRoot=(Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$ErrorActionPreference='Stop'
. (Join-Path $ProjectRoot 'app/modules/oem/HPImageAssistant.ps1')
$Root=Join-Path 'C:\Temp' ('MaintenanceToolkit-RestoreFixture-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Root|Out-Null
$env:MT_SESSION_DIR=$Root;$env:MT_VERSION='fixture'
$script:Points=@();$script:EnableCalls=0;$script:CreateCalls=0;$script:FailCreation=$false
function Get-ComputerRestorePoint {[CmdletBinding()]param() $script:Points}
function Enable-ComputerRestore {[CmdletBinding()]param($Drive) $script:EnableCalls++}
function Checkpoint-Computer {
    [CmdletBinding()]param($Description,$RestorePointType)
    $script:CreateCalls++
    if($script:FailCreation){throw 'FIXTURE_CREATION_DENIED'}
    $script:Points=@([pscustomobject]@{Description=$Description;CreationTime=(Get-Date);EventType=100;SequenceNumber=987})
}
function Get-MTRuntimeText {param($Key,$Arguments) $Key+' '+($Arguments -join ',')}
function Write-Ok {param($Text,$Module)}
try {
    $First=Get-MTVerifiedRestorePoint -Manufacturer 'Lenovo'
    if($First.sequenceNumber -ne 987 -or $script:EnableCalls -ne 1 -or $script:CreateCalls -ne 1){throw 'Restore creation/verification gate failed'}
    $Second=Get-MTVerifiedRestorePoint -Manufacturer 'Lenovo'
    if($Second.sequenceNumber -ne 987 -or $script:EnableCalls -ne 1 -or $script:CreateCalls -ne 1){throw 'Verified recent point not reused'}
    $script:Points=@();$script:FailCreation=$true;$Rejected=$false
    try{Get-MTVerifiedRestorePoint -Manufacturer 'Lenovo'|Out-Null}catch{$Rejected=$_.Exception.Message -like '*FIXTURE_CREATION_DENIED*'}
    if(-not $Rejected){throw 'Restore creation failure was not propagated'}
    'PASS: shared OEM restore gate creation, verification, reuse and failure; native operations mocked.'
} finally {
    if((Split-Path -Parent ([IO.Path]::GetFullPath($Root))) -ne 'C:\Temp'){throw 'Fixture cleanup path invalid'}
    Remove-Item -LiteralPath $Root -Recurse -Force -ErrorAction Stop
}
