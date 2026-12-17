[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$AppRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $AppRoot 'core\ProcessRunner.ps1')
. (Join-Path $AppRoot 'modules\oem\HPImageAssistant.ps1')

function Add-Log { param($Level, $Text, $Module) }
function Get-MTRuntimeText { param($Key, $Arguments) $Key }
function Write-Ok { param($Text, $Module) }
function Write-ErrorLog { param($Text, $Module) throw $Text }

# Prefix the stub script while still passing through the real Start-Process.
function Start-Process {
    param(
        [string]$FilePath,
        [string[]]$ArgumentList,
        [switch]$PassThru,
        [switch]$NoNewWindow,
        [string]$RedirectStandardOutput,
        [string]$RedirectStandardError
    )

    $StubArguments = @('//Nologo', '//U', '"{0}"' -f $Stub) + $ArgumentList
    Microsoft.PowerShell.Management\Start-Process -FilePath $FilePath -ArgumentList $StubArguments `
        -PassThru:$PassThru -NoNewWindow:$NoNewWindow `
        -RedirectStandardOutput $RedirectStandardOutput -RedirectStandardError $RedirectStandardError
}

$HostExecutable = Join-Path $env:WINDIR 'System32\cscript.exe'
$TempRoot = 'C:\Temp'
$Rome = [TimeZoneInfo]::FindSystemTimeZoneById('W. Europe Standard Time')
$Stamp = [TimeZoneInfo]::ConvertTimeFromUtc([datetime]::UtcNow, $Rome).ToString('yyyyMMdd-HHmmss')
$Temp = Join-Path $TempRoot ("MaintenanceToolkit-HP-$Stamp-" + [guid]::NewGuid().ToString('N'))
$PreviousSession = $env:MT_SESSION_DIR
New-Item -ItemType Directory -Path $Temp | Out-Null
try {
    $Stub = Join-Path $Temp 'Argv.js'
    @'
for (var i = 0; i < WScript.Arguments.length; i++) {
    WScript.Echo(WScript.Arguments(i));
}
'@ | Set-Content -LiteralPath $Stub -Encoding ASCII

    $env:MT_SESSION_DIR = Join-Path $Temp ('Sessione con spazi e citt' + [char]0x00E0)
    $SPList = Join-Path $env:MT_SESSION_DIR 'Lista SoftPaq.txt'
    # Windows Script Host uses its own backslash parsing. Check the Windows
    # quoting rule separately and exercise a trailing forward slash in the stub.
    if ((ConvertTo-WindowsCommandLineArgument 'C:\Path With Spaces\') -cne '"C:\Path With Spaces\\"') {
        throw 'Incorrect Windows quoting for an argument with a trailing backslash.'
    }
    foreach ($List in @('', $SPList, ($SPList + '/'))) {
        $PreviousLogs = @(Get-ChildItem -LiteralPath $env:MT_SESSION_DIR -Filter 'OEM_*.out.log' -File -ErrorAction SilentlyContinue)
        $Result = Invoke-MTHpia -Executable $HostExecutable -Action List -SPListPath $List -TimeoutSeconds 15
        if ($Result.ExitCode -ne 0) { throw "Stub exit code: $($Result.ExitCode)" }

        $Log = Get-ChildItem -LiteralPath $env:MT_SESSION_DIR -Filter 'OEM_*.out.log' -File |
            Where-Object { $_.Name -notin $PreviousLogs.Name }
        $Actual = @(Get-Content -LiteralPath $Log.FullName -Encoding Unicode)
        $DownloadFolder = Join-Path $Result.Root 'Downloads'
        $Expected = @(
            '/Operation:Analyze', '/Action:List', '/Category:All', '/Selection:All', '/Silent',
            "/ReportFolder:$($Result.ReportFolder)", "/SoftPaqDownloadFolder:$DownloadFolder"
        )
        if ($List) {
            $Expected += @('/InstallType:AutoInstallable', "/SPList:$List", '/AutoCleanup')
        }
        if (($Actual -join "`n") -cne ($Expected -join "`n")) {
            throw ("Incorrect argv. Expected [{0}], received [{1}]." -f ($Expected -join ' | '), ($Actual -join ' | '))
        }
    }
    'PASS: HPIA argv preserves spaces, Unicode and a trailing slash. Windows backslash escaping verified.'
}
finally {
    $env:MT_SESSION_DIR = $PreviousSession
    $Resolved = (Resolve-Path -LiteralPath $Temp).ProviderPath
    if ($Resolved -ne $Temp -or (Split-Path -Parent $Resolved) -ne $TempRoot) {
        throw "Unexpected temporary path: $Resolved"
    }
    Remove-Item -LiteralPath $Resolved -Recurse -Force
    "Removed temporary directory: $Resolved"
}
