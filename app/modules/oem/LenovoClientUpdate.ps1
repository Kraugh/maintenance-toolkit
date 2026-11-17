# Lenovo provider: authenticated tool staging and detection. No firmware application.
function Get-MTLenovoToolIdentity {
    [pscustomobject]@{
        Version='1.0.6'
        Url='https://download.lenovo.com/cdrt/tools/Lenovo.Client.Update-1.0.6.zip'
        Sha256='24A30FD94967EE32B4D22C1DE0BA35782EA72CC118F5AC69B6846E313C659D44'
    }
}

function Assert-MTLenovoWorkPath {
    param([Parameter(Mandatory)][string]$Path)
    $Full=[IO.Path]::GetFullPath($Path).TrimEnd('\')
    if(-not [IO.Path]::IsPathRooted($Path) -or -not $Full.StartsWith('C:\Temp\',[StringComparison]::OrdinalIgnoreCase)) {
        throw 'MT_LENOVO_WORK_PATH_INVALID'
    }
    $Node=$Full
    while($Node) {
        if(Test-Path -LiteralPath $Node) {
            if((Get-Item -LiteralPath $Node -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MT_LENOVO_WORK_PATH_INVALID'}
        }
        $Node=Split-Path -Parent $Node
    }
    $Full
}

function Initialize-MTLenovoTool {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$WorkRoot)
    $Root=Assert-MTLenovoWorkPath $WorkRoot
    New-Item -ItemType Directory -Path $Root -Force -ErrorAction Stop | Out-Null
    $Identity=Get-MTLenovoToolIdentity
    $Archive=Join-Path $Root 'Lenovo.Client.Update-1.0.6.zip'
    if(-not(Test-Path -LiteralPath $Archive)) {
        [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri $Identity.Url -OutFile $Archive -TimeoutSec 120 -ErrorAction Stop
    }
    if((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -cne $Identity.Sha256){throw 'MT_LENOVO_TOOL_HASH_INVALID'}
    $Extracted=Join-Path $Root 'vendor'
    # Never reuse a previously mutable extracted module; the original archive is pinned.
    if(Test-Path -LiteralPath $Extracted){throw 'MT_LENOVO_WORK_ALREADY_USED'}
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip=[IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        $Names=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        $Total=0L
        foreach($Entry in $Zip.Entries) {
            $Name=$Entry.FullName.Replace('\','/')
            if($Name -notlike 'Lenovo.Client.Update/1.0.6/*' -and $Name -notin @('Lenovo.Client.Update/','Lenovo.Client.Update/1.0.6/')){throw 'MT_LENOVO_ARCHIVE_INVALID'}
            if($Name -match '(^|/)\.\.?(/|$)|[:\x00-\x1f]' -or -not $Names.Add($Name) -or (($Entry.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000){throw 'MT_LENOVO_ARCHIVE_INVALID'}
            $Total+=$Entry.Length
            if($Total -gt 67108864 -or $Zip.Entries.Count -gt 500){throw 'MT_LENOVO_ARCHIVE_INVALID'}
        }
        [IO.Compression.ZipFile]::ExtractToDirectory($Archive,$Extracted)
    } finally {$Zip.Dispose()}
    $ModuleRoot=Join-Path $Extracted 'Lenovo.Client.Update\1.0.6'
    $Checked=0
    foreach($File in @(Get-ChildItem -LiteralPath $ModuleRoot -Recurse -File)) {
        if($File.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MT_LENOVO_ARCHIVE_INVALID'}
        if($File.Extension -in @('.ps1','.psm1','.psd1','.ps1xml','.dll','.exe')) {
            $Signature=Get-AuthenticodeSignature -LiteralPath $File.FullName -ErrorAction Stop
            if($Signature.Status -ne 'Valid' -or -not $Signature.SignerCertificate -or $Signature.SignerCertificate.Subject -notmatch '(?:^|,\s*)O=Lenovo(?:,|$)') {
                throw 'MT_LENOVO_TOOL_SIGNATURE_INVALID'
            }
            $Checked++
        }
    }
    if($Checked -ne 48){throw 'MT_LENOVO_TOOL_LAYOUT_INVALID'}
    $Manifest=Join-Path $ModuleRoot 'Lenovo.Client.Update.psd1'
    if((Import-PowerShellDataFile -LiteralPath $Manifest).ModuleVersion -ne $Identity.Version){throw 'MT_LENOVO_TOOL_VERSION_INVALID'}
    [pscustomobject]@{Name='Lenovo.Client.Update';Version=$Identity.Version;Manifest=$Manifest;SignedFiles=$Checked;ArchiveHash=$Identity.Sha256}
}

function Get-MTLenovoValue {
    param($Object,[string]$Name)
    if($null -ne $Object -and $null -ne $Object.PSObject.Properties[$Name]){$Object.$Name}
}

function ConvertTo-MTLenovoUpdate {
    param([Parameter(Mandatory)]$Package)
    $Id=[string](Get-MTLenovoValue $Package 'ID')
    if($Id -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$' -or $Id -in @('.','..')){throw 'MT_LENOVO_PACKAGE_ID_INVALID'}
    $Title=[string](Get-MTLenovoValue $Package 'Title')
    $RawType=[string](Get-MTLenovoValue $Package 'Type')
    $Type=switch -Regex ($RawType) {
        '^(1|Application)$' {'application';break}
        '^(2|Driver)$' {'driver';break}
        '^(3|BIOS)$' {'bios';break}
        '^(4|Firmware)$' {'firmware';break}
        default {'unknown'}
    }
    # A misleading "utility" title must never turn a BIOS/firmware package into software.
    $Labels=$Title+' '+[string](Get-MTLenovoValue $Package 'Category')
    if($Labels -match '\bBIOS\b|\bUEFI\b'){$Type='bios'}
    elseif($Labels -match '\bfirmware\b'){$Type='firmware'}
    $Reboot=Get-MTLenovoValue $Package 'RebootType'
    $Applicable=Get-MTLenovoValue $Package 'IsApplicable'
    $Installed=Get-MTLenovoValue $Package 'IsInstalled'
    $Installer=Get-MTLenovoValue $Package 'Installer'
    $Unattended=Get-MTLenovoValue $Installer 'Unattended'
    $Reason='pilot_validation_required';$Eligible=$false
    if($Type -in @('bios','firmware')){$Reason='manual_firmware_required'}
    elseif($Type -eq 'unknown'){$Reason='unknown_package_type'}
    elseif($Applicable -isnot [bool] -or -not $Applicable -or $Installed -isnot [bool] -or $Installed){$Reason='applicability_not_confirmed'}
    elseif($Unattended -isnot [bool] -or -not $Unattended){$Reason='interactive_package'}
    elseif($Reboot -isnot [int] -or $Reboot -notin @(0,3)){$Reason='uncontrolled_reboot_or_unknown'}
    else{$Eligible=$true}
    $Version=[string](Get-MTLenovoValue $Package 'Version')
    if(-not $Version -or $Version -eq '0.0.0.0'){$Version=$null;$Eligible=$false;if($Type -notin @('bios','firmware')){$Reason='target_version_unknown'}}
    [pscustomobject]@{
        id=$Id;name=$Title;type=$Type;currentVersion=$null;targetVersion=$Version
        status='action_required';reason=$Reason;rebootRequired=$false
        # This means a candidate passed static eligibility, NOT that installation is enabled.
        eligibleForAutomaticInstall=$Eligible;vendorRebootType=$Reboot
    }
}

function Invoke-MTLenovoDetection {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Tool,[Parameter(Mandatory)][string]$WorkRoot)
    $Root=Assert-MTLenovoWorkPath $WorkRoot
    $Loaded=Get-Module Lenovo.Client.Update
    if($Loaded -and $Loaded.Path -ne (Join-Path (Split-Path -Parent $Tool.Manifest) 'Lenovo.Client.Update.psm1')){throw 'MT_LENOVO_MODULE_CONFLICT'}
    $ImportWarnings=@()
    $Module=Import-Module -Name $Tool.Manifest -PassThru -WarningVariable ImportWarnings -ErrorAction Stop
    $Scratch=Join-Path $Root 'scratch';$Logs=Join-Path $Root 'vendor-logs'
    New-Item -ItemType Directory -Path $Scratch,$Logs -Force -ErrorAction Stop | Out-Null
    $Config=Get-Command Get-LnvUpdateConfiguration -Module $Module.Name -ErrorAction Stop
    $SetConfig=Get-Command Set-LnvUpdateConfiguration -Module $Module.Name -ErrorAction Stop
    $Original=& $Config
    $OldDetection=$Original.MaxExternalDetectionRuntime
    $OldExtract=$Original.MaxExtractRuntime
    try {
        # In-memory per-process settings only. No registry/policy/scheduler changes.
        & $SetConfig -MaxExternalDetectionRuntime ([timespan]::FromMinutes(2)) -MaxExtractRuntime ([timespan]::FromMinutes(2))
        $Warnings=@($ImportWarnings)
        $Scan=Get-Command Get-LnvUpdate -Module $Module.Name -ErrorAction Stop
        $Packages=@(& $Scan -ScratchDirectory $Scratch -DetailedLog -LogPath $Logs -FailUnsupportedDependencies -ExplainDependencies -WarningVariable +Warnings -WarningAction Continue -ErrorAction Stop)
        $Ids=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        $Updates=@(foreach($Package in $Packages){$Row=ConvertTo-MTLenovoUpdate $Package;if(-not $Ids.Add($Row.id)){throw 'MT_LENOVO_DUPLICATE_PACKAGE'};$Row})
        [pscustomobject]@{Updates=$Updates;Warnings=@($Warnings|ForEach-Object ToString);Complete=(@($Warnings).Count -eq 0)}
    } finally {& $SetConfig -MaxExternalDetectionRuntime $OldDetection -MaxExtractRuntime $OldExtract}
}

function New-MTLenovoStatus {
    param([Parameter(Mandatory)]$Detection,$Tool,[string]$CurrentBios)
    # Keep eligibility planning fields in the private probe, not the inventory contract.
    $Rows=@($Detection.Updates | Select-Object id,name,type,currentVersion,targetVersion,status,reason,rebootRequired)
    $Bios=@($Rows | Where-Object type -eq 'bios')
    $BiosUpdate=$null
    if($Bios.Count){$BiosUpdate=$Bios[0];$BiosUpdate.currentVersion=$CurrentBios}
    $Other=@($Rows | Where-Object type -ne 'bios')
    if($Bios.Count -gt 1){$Other+=@($Bios|Select-Object -Skip 1)}
    [ordered]@{
        attempted=$true;manufacturer='Lenovo';detectedAt=[DateTimeOffset]::Now.ToString('o')
        status=$(if(-not $Detection.Complete){'incomplete'}elseif(@($Detection.Updates).Count){'action_required'}else{'completed'})
        tool=$Tool;biosUpdate=$BiosUpdate;updates=$Other;rebootRequired=$false
        errorCode=$(if(-not $Detection.Complete){'MT_LENOVO_SCAN_INCOMPLETE'}else{$null})
        # No vendor Install-LnvUpdate call is enabled before the real detection pilot.
        apply=[ordered]@{outcome='not_attempted';reason='pilot_validation_required'}
    }
}
