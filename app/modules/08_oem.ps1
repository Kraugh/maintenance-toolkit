. "$PSScriptRoot\00_common.ps1"
. "$PSScriptRoot\oem\HPImageAssistant.ps1"
. "$PSScriptRoot\oem\DellCommandUpdate.ps1"

$Module = "OEM"
$Manufacturer = (Get-CimInstance Win32_ComputerSystem).Manufacturer.Trim()
$Interactive = $env:MT_INTERACTIVE -eq "1"

Write-Main (Get-MTRuntimeText "OEM_DETECTED" @($Manufacturer))

if ($Manufacturer -match "Dell") {
    $Status = [ordered]@{
        attempted = $true
        manufacturer = "Dell"
        detectedAt = (Get-Date).ToString("o")
        status = "analyzing"
        tool = $null
        biosUpdate = $null
        updates = @()
        rebootRequired = $false
        errorCode = $null
    }

    try {
        $InstalledByMt = $false
        $Tool = Get-MTDellCommandUpdate
        if (-not $Tool) {
            $Status.status = "preparing_tool"
            $Status.tool = [ordered]@{
                name = "Dell Command Update"
                version = $null
                path = $null
                installationStatus = "required"
            }
            $null = Get-MTVerifiedRestorePoint -Manufacturer "Dell"
            $Tool = Install-MTDellCommandUpdate
            $InstalledByMt = $true
        }

        $Status.tool = [ordered]@{
            name = "Dell Command Update"
            version = [string](Get-Item -LiteralPath $Tool).VersionInfo.FileVersion
            path = $Tool
            installationStatus = if ($InstalledByMt) {
                "installed_by_mt"
            }
            else {
                "already_installed"
            }
        }
        $BiosScan = Invoke-MTDcuScan -Executable $Tool -UpdateType "bios" -Purpose "bios"
        $SafeScan = Invoke-MTDcuScan `
            -Executable $Tool `
            -UpdateType "firmware,driver,application,utility,others" `
            -Purpose "safe"

        $Bios = @($BiosScan.Updates) | Select-Object -First 1
        $CurrentBios = (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
        if ($null -ne $Bios) {
            $Status.biosUpdate = [ordered]@{
                status = "urgent_action_required"
                severity = if ([string]::IsNullOrWhiteSpace($Bios.severity)) { "unknown" } else { ([string]$Bios.severity).ToLowerInvariant() }
                currentVersion = [string]$CurrentBios
                targetVersion = [string]$Bios.targetVersion
                releaseId = [string]$Bios.id
                name = [string]$Bios.name
                automaticInstall = $false
                reason = "blocked_by_unattended_bios_policy"
                detectedAt = (Get-Date).ToString("o")
            }
            Write-WarnLog (Get-MTRuntimeText "OEM_DELL_BIOS_URGENT" @($Bios.targetVersion, $CurrentBios)) $Module
        }

        $Installable = @($SafeScan.Updates)
        $ApplyCode = 500
        $ApplyResult = $null
        $Status.updates = @()
        if ($Installable.Count -gt 0) {
            $null = Get-MTVerifiedRestorePoint -Manufacturer "Dell"
            $ApplyResult = Invoke-MTDcuSafeUpdates -Executable $Tool
            $ApplyCode = [int]$ApplyResult.ExitCode
            $Status.apply = [ordered]@{ attempted=$true; exitCode=$ApplyCode; outcome=$ApplyResult.Evidence.Outcome; deferredByUserActivity=[bool]$ApplyResult.Evidence.Deferred; logPath=$ApplyResult.LogPath }
            $Status.rebootRequired = $ApplyCode -in @(1, 5)
            if ($ApplyCode -notin @(0, 1, 5, 500)) {
                throw (Get-MTRuntimeText "OEM_DELL_UPDATES_FAILED" @($ApplyCode))
            }

            try {
                if ($ApplyResult.SelfUpdateStarted) {
                    Write-Main (Get-MTRuntimeText "OEM_DELL_SELF_UPDATE_WAIT")
                    $UpdatedTool = Wait-MTDcuSelfUpdate `
                        -PreviousVersion $ApplyResult.PreviousToolVersion `
                        -TimeoutSeconds 900
                    $Tool = $UpdatedTool.Executable
                    $Status.tool.version = $UpdatedTool.Version
                    $Status.tool.path = $UpdatedTool.Executable
                    Write-Main (
                        Get-MTRuntimeText "OEM_DELL_SELF_UPDATE_COMPLETED" @(
                            $ApplyResult.PreviousToolVersion,
                            $UpdatedTool.Version
                        )
                    )
                }

                if ($Status.rebootRequired) {
                    $Status.updates = @(
                        foreach ($Update in $Installable) {
                            [pscustomobject][ordered]@{
                                id = $Update.id
                                name = $Update.name
                                type = $Update.type
                                currentVersion = $Update.currentVersion
                                targetVersion = $Update.targetVersion
                                severity = $Update.severity
                                status = "restart_required"
                                rebootRequired = $true
                            }
                        }
                    )
                }
                else {
                    $VerificationScan = Invoke-MTDcuScan `
                        -Executable $Tool `
                        -UpdateType "firmware,driver,application,utility,others" `
                        -Purpose "verification"
                    $Status.rebootRequired = [bool]$VerificationScan.RebootRequired
                    $RemainingIds = @(
                        $VerificationScan.Updates |
                            ForEach-Object { [string]$_.id }
                    )
                    $Status.updates = @(
                        foreach ($Update in $Installable) {
                            [pscustomobject][ordered]@{
                                id = $Update.id
                                name = $Update.name
                                type = $Update.type
                                currentVersion = $Update.currentVersion
                                targetVersion = $Update.targetVersion
                                severity = $Update.severity
                                status = if ($VerificationScan.RebootRequired) {
                                    "restart_required"
                                }
                                elseif ($ApplyResult.Evidence.Deferred) {
                                    "deferred_by_user_activity"
                                }
                                elseif ($RemainingIds -contains [string]$Update.id) {
                                    "still_applicable"
                                }
                                elseif ($ApplyCode -eq 500) {
                                    "no_longer_applicable"
                                }
                                else {
                                    "installed"
                                }
                                rebootRequired = [bool]$VerificationScan.RebootRequired
                            }
                        }
                    )
                }
                # Final outcome follows the verified package states, not exit 0 alone.
                $Status.apply.outcome = if ($Status.rebootRequired) { 'restart_required' }
                elseif ($ApplyResult.Evidence.Deferred) { 'deferred_by_user_activity' }
                elseif (@($Status.updates | Where-Object { $_.status -eq 'still_applicable' }).Count -gt 0) { 'still_applicable' }
                elseif ($ApplyCode -eq 500) { 'no_longer_applicable' }
                else { 'installed' }
            }
            catch {
                $Status.apply.outcome = 'verification_failed'
                $Status.updates = @(
                    foreach ($Update in $Installable) {
                        [pscustomobject][ordered]@{
                            id = $Update.id
                            name = $Update.name
                            type = $Update.type
                            currentVersion = $Update.currentVersion
                            targetVersion = $Update.targetVersion
                            severity = $Update.severity
                            status = "verification_failed"
                            rebootRequired = $Update.rebootRequired
                        }
                    }
                )
                throw
            }
        }

        $NeedsReboot = [bool]$Status.rebootRequired
        $StillApplicable = @(
            $Status.updates |
                Where-Object { $_.status -in @("still_applicable", "deferred_by_user_activity") }
        )
        $Status.status = if ($null -ne $Bios) {
            "action_required"
        }
        elseif ($NeedsReboot) {
            "restart_required"
        }
        elseif ($StillApplicable.Count -gt 0) {
            "verification_failed"
        }
        else {
            "ok"
        }
        Save-MTOemStatus -Status $Status

        $Detail = if ($Installable.Count -eq 0) {
            Get-MTRuntimeText "OEM_DELL_NO_UPDATES"
        }
        elseif ($null -ne $ApplyResult -and $ApplyResult.Evidence.Deferred) {
            Get-MTRuntimeText "OEM_DELL_DEFERRED"
        }
        elseif ($ApplyCode -eq 500) {
            Get-MTRuntimeText "OEM_DELL_NO_UPDATES"
        }
        elseif ($StillApplicable.Count -gt 0) {
            Get-MTRuntimeText "OEM_DELL_VERIFICATION_INCOMPLETE" @(
                $Installable.Count,
                $StillApplicable.Count,
                $ApplyCode
            )
        }
        else {
            Get-MTRuntimeText "OEM_DELL_UPDATES_COMPLETED" @($Installable.Count, $ApplyCode)
        }
        $HasWarning = $NeedsReboot -or $StillApplicable.Count -gt 0 -or $null -ne $Bios
        if ($null -ne $Bios) {
            $Detail = (Get-MTRuntimeText "OEM_DELL_BIOS_URGENT" @($Bios.targetVersion, $CurrentBios)) + " | " + $Detail
        }
        Set-ModuleResult `
            (Get-MTRuntimeText "MODULE_OEM") `
            $(if ($HasWarning) { "WARN" } else { "OK" }) `
            $Detail `
            $NeedsReboot
        if ($HasWarning) { exit 20 }
        exit 0
    }
    catch {
        $Status.status = "error"
        $Status.errorCode = $_.Exception.Message
        Save-MTOemStatus -Status $Status
        Write-ErrorLog $_.Exception.Message $Module
        Set-ModuleResult (Get-MTRuntimeText "MODULE_OEM") "ERROR" $_.Exception.Message
        exit 1
    }
}

if ($Manufacturer -match "HP|Hewlett") {
    $Status = [ordered]@{
        attempted = $true
        manufacturer = "HP"
        detectedAt = (Get-Date).ToString("o")
        status = "analyzing"
        tool = $null
        biosUpdate = $null
        updates = @()
        errorCode = $null
    }

    try {
        $Tool = Get-MTHpImageAssistant
        $Status.tool = [ordered]@{
            name = "HP Image Assistant"
            version = (Get-Item -LiteralPath $Tool).VersionInfo.FileVersion
            path = $Tool
        }

        $AllAnalysis = Invoke-MTHpia `
            -Executable $Tool `
            -Action "List" `
            -Category "All" `
            -TimeoutSeconds 1800
        $BiosAnalysis = Invoke-MTHpia `
            -Executable $Tool `
            -Action "List" `
            -Category "BIOS" `
            -TimeoutSeconds 1800

        if ($AllAnalysis.ExitCode -notin @(0, 256, 257)) {
            throw (Get-MTRuntimeText "OEM_HP_ANALYSIS_FAILED" @($AllAnalysis.ExitCode))
        }
        if ($BiosAnalysis.ExitCode -notin @(0, 256, 257)) {
            throw (Get-MTRuntimeText "OEM_HP_ANALYSIS_FAILED" @($BiosAnalysis.ExitCode))
        }

        $AllRecommendations = @(Get-MTHpiaRecommendations -Operation $AllAnalysis)
        $BiosRecommendations = @(Get-MTHpiaRecommendations -Operation $BiosAnalysis)
        $BiosIds = @($BiosRecommendations | ForEach-Object { [string]$_.SoftPaqID })

        $CachePath = Join-Path `
            $env:ProgramData `
            "Kraugh\MaintenanceToolkit\Tools\HPIA\suppressed-softpaqs.json"
        $Cache = @(Read-MTHpiaSuppressionCache -Path $CachePath)

        $Installable = @(
            $AllRecommendations |
                Where-Object {
                    [string]$_.SSMCompliant -eq "True" -and
                    [string]$_.SoftPaqID -notin $BiosIds
                } |
                Where-Object {
                    $Recommendation = $_
                    @(
                        $Cache |
                            Where-Object {
                                $_.softPaqId -eq [string]$Recommendation.SoftPaqID -and
                                $_.targetVersion -eq [string]$Recommendation.RecommendationValue
                            }
                    ).Count -eq 0
                }
        )

        foreach ($Suppressed in $Cache) {
            if (@($AllRecommendations | Where-Object {
                $_.SoftPaqID -eq $Suppressed.softPaqId -and
                $_.RecommendationValue -eq $Suppressed.targetVersion
            }).Count -gt 0) {
                Write-WarnLog `
                    (Get-MTRuntimeText "OEM_HP_ALREADY_INSTALLED" @($Suppressed.softPaqId)) `
                    $Module
            }
        }

        if ($Installable.Count -gt 0) {
            $null = Get-MTVerifiedRestorePoint -Manufacturer "HP"
            $SPListPath = Join-Path $env:MT_SESSION_DIR "hp-approved-softpaqs.txt"
            $SoftPaqNumbers = @(
                $Installable |
                    ForEach-Object { ([string]$_.SoftPaqID) -replace '^sp', '' }
            )
            [IO.File]::WriteAllLines(
                $SPListPath,
                $SoftPaqNumbers,
                [Text.Encoding]::ASCII
            )

            $Install = Invoke-MTHpia `
                -Executable $Tool `
                -Action "Install" `
                -Category "All" `
                -SPListPath $SPListPath `
                -TimeoutSeconds 7200

            $InstalledRecommendations = @(Get-MTHpiaRecommendations -Operation $Install)
            $UpdateResults = foreach ($Recommendation in $InstalledRecommendations) {
                $Remediation = $Recommendation.Remediation
                [pscustomobject][ordered]@{
                    softPaqId = [string]$Recommendation.SoftPaqID
                    name = [string]$Recommendation.Name
                    targetVersion = [string]$Recommendation.RecommendationValue
                    severity = [string]$Recommendation.Severity
                    status = [string]$Remediation.Status
                    returnCode = [string]$Remediation.ReturnCode
                    returnDescription = [string]$Remediation.ReturnDescription
                }
            }
            $Status.updates = @($UpdateResults)

            $NewSuppressions = @(
                $UpdateResults |
                    Where-Object {
                        $_.returnCode -eq "259" -or
                        $_.returnDescription -match "installed already"
                    } |
                    ForEach-Object {
                        [pscustomobject][ordered]@{
                            softPaqId = $_.softPaqId
                            targetVersion = $_.targetVersion
                            reason = "already_installed_or_newer"
                            detectedAt = (Get-Date).ToString("o")
                        }
                    }
            )
            if ($NewSuppressions.Count -gt 0) {
                $Cache = @($Cache) + @($NewSuppressions)
                $Cache = @(
                    $Cache |
                        Sort-Object softPaqId,targetVersion -Unique
                )
                Write-MTHpiaSuppressionCache -Path $CachePath -Entries $Cache
            }

            if ($Install.ExitCode -notin @(0, 256, 257, 3010, 3011)) {
                throw (Get-MTRuntimeText "OEM_HP_UPDATES_FAILED" @($Install.ExitCode))
            }
        }

        $CurrentBios = (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
        $Bios = $BiosRecommendations | Select-Object -First 1
        $BiosNeedsReboot = $false
        $BiosFailure = $false

        if ($null -ne $Bios) {
            $Status.biosUpdate = [ordered]@{
                status = "urgent_action_required"
                severity = ([string]$Bios.Severity).ToLowerInvariant()
                currentVersion = [string]$CurrentBios
                targetVersion = [string]$Bios.RecommendationValue
                softPaqId = [string]$Bios.SoftPaqID
                releaseNotesUrl = "https://$([string]$Bios.ReleaseNotesUrl)"
                automaticInstall = $false
                reason = "blocked_by_unattended_bios_policy"
                detectedAt = (Get-Date).ToString("o")
            }

            $UrgentDetail = Get-MTRuntimeText "OEM_HP_BIOS_URGENT" @(
                [string]$Bios.RecommendationValue,
                [string]$CurrentBios
            )
            Write-WarnLog $UrgentDetail $Module

            if ($Interactive) {
                Write-Host ""
                Write-Host "============================================================" -ForegroundColor Red
                Write-Host (Get-MTRuntimeText "OEM_HP_BIOS_INTERACTIVE_TITLE") -ForegroundColor Red
                Write-Host "============================================================" -ForegroundColor Red
                Write-Host (Get-MTRuntimeText "OEM_HP_BIOS_INTERACTIVE_WARNING") -ForegroundColor Yellow
                Write-Host (Get-MTRuntimeText "OEM_HP_BIOS_CURRENT" @($CurrentBios))
                Write-Host (Get-MTRuntimeText "OEM_HP_BIOS_AVAILABLE" @(
                    [string]$Bios.RecommendationValue,
                    [string]$Bios.SoftPaqID
                ))
                Write-Host ""

                $Token = Get-MTRuntimeText "OEM_HP_BIOS_CONFIRM_TOKEN"
                $Choice = Read-Host (Get-MTRuntimeText "OEM_HP_BIOS_CONFIRM" @($Token))
                if ($Choice -ceq $Token) {
                    if (Test-MTPendingReboot) {
                        $Status.biosUpdate.status = "blocked_pending_reboot"
                        $Status.biosUpdate.reason = "pending_reboot"
                        Write-WarnLog `
                            (Get-MTRuntimeText "OEM_HP_BIOS_PENDING_REBOOT") `
                            $Module
                    }
                    else {
                        $null = Get-MTVerifiedRestorePoint -Manufacturer "HP"
                        Suspend-MTBitLockerForBiosUpdate
                        $BiosListPath = Join-Path $env:MT_SESSION_DIR "hp-approved-bios.txt"
                        [IO.File]::WriteAllLines(
                            $BiosListPath,
                            @(([string]$Bios.SoftPaqID -replace '^sp', '')),
                            [Text.Encoding]::ASCII
                        )

                        Write-WarnLog `
                            (Get-MTRuntimeText "OEM_HP_BIOS_STARTING") `
                            $Module
                        $BiosInstall = Invoke-MTHpia `
                            -Executable $Tool `
                            -Action "Install" `
                            -Category "BIOS" `
                            -SPListPath $BiosListPath `
                            -TimeoutSeconds 3600

                        if ($BiosInstall.ExitCode -eq 3010) {
                            $Status.biosUpdate.status = "restart_required"
                            $Status.biosUpdate.reason = $null
                            $BiosNeedsReboot = $true
                            Write-WarnLog `
                                (Get-MTRuntimeText "OEM_HP_BIOS_PREPARED") `
                                $Module
                        }
                        elseif ($BiosInstall.ExitCode -eq 0) {
                            $Status.biosUpdate.status = "completed"
                            $Status.biosUpdate.reason = $null
                            Write-Ok `
                                (Get-MTRuntimeText "OEM_HP_BIOS_COMPLETED") `
                                $Module
                        }
                        else {
                            $Status.biosUpdate.status = "error"
                            $Status.biosUpdate.reason = "hpia_exit_code_$($BiosInstall.ExitCode)"
                            $BiosFailure = $true
                            Write-ErrorLog `
                                (Get-MTRuntimeText "OEM_HP_BIOS_FAILED" @($BiosInstall.ExitCode)) `
                                $Module
                        }
                    }
                }
                else {
                    $Status.biosUpdate.status = "deferred_by_user"
                    $Status.biosUpdate.reason = "deferred_by_user"
                    Write-WarnLog (Get-MTRuntimeText "OEM_HP_BIOS_DEFERRED") $Module
                }
            }
        }

        $Status.status = if ($BiosFailure) {
            "error"
        }
        elseif ($null -ne $Bios -and $Status.biosUpdate.status -ne "completed") {
            "action_required"
        }
        else {
            "ok"
        }
        Save-MTOemStatus -Status $Status

        if ($BiosFailure) {
            $Detail = Get-MTRuntimeText "OEM_HP_BIOS_FAILED" @("see_report")
            Set-ModuleResult (Get-MTRuntimeText "MODULE_OEM") "ERROR" $Detail
            exit 1
        }

        if ($null -ne $Bios -and $Status.biosUpdate.status -ne "completed") {
            $Detail = Get-MTRuntimeText "OEM_HP_BIOS_URGENT" @(
                [string]$Bios.RecommendationValue,
                [string]$CurrentBios
            )
            Set-ModuleResult `
                (Get-MTRuntimeText "MODULE_OEM") `
                "WARN" `
                $Detail `
                $BiosNeedsReboot
            exit 20
        }

        $CompletedCount = @($Status.updates | Where-Object status -eq "INSTALL_COMPLETED").Count
        $SkippedCount = @($Cache).Count
        $Detail = if ($Installable.Count -eq 0) {
            Get-MTRuntimeText "OEM_HP_NO_UPDATES"
        }
        else {
            Get-MTRuntimeText "OEM_HP_UPDATES_COMPLETED" @($CompletedCount, $SkippedCount)
        }
        Set-ModuleResult `
            (Get-MTRuntimeText "MODULE_OEM") `
            $(if ($BiosNeedsReboot) { "WARN" } else { "OK" }) `
            $Detail `
            $BiosNeedsReboot
        if ($BiosNeedsReboot) { exit 20 }
        exit 0
    }
    catch {
        $Status.status = "error"
        $Status.errorCode = $_.Exception.Message
        Save-MTOemStatus -Status $Status
        Write-ErrorLog $_.Exception.Message $Module
        Set-ModuleResult `
            (Get-MTRuntimeText "MODULE_OEM") `
            "ERROR" `
            $_.Exception.Message
        exit 1
    }
}

if ($Manufacturer -match "Lenovo") {
    . "$PSScriptRoot\oem\LenovoClientUpdate.ps1"
    $WorkRoot=Join-Path 'C:\Temp' ('MaintenanceToolkit-Lenovo-'+[guid]::NewGuid().ToString('N'))
    try {
        $null=Assert-MTLenovoWorkPath $WorkRoot
        $Code=Invoke-LoggedProcessWithHeartbeat `
            -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
            -ArgumentList @('-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-File',"$PSScriptRoot\oem\Invoke-LenovoDetection.ps1",'-WorkRoot',$WorkRoot) `
            -Label (Get-MTRuntimeText 'OEM_LENOVO_SCAN') -Module 'OEM' -TimeoutSeconds 1800
        $ResultPath=Join-Path $WorkRoot 'result.json'
        if($Code -ne 0 -or -not(Test-Path -LiteralPath $ResultPath)){throw 'MT_LENOVO_SCAN_FAILED'}
        $Result=Get-Content -LiteralPath $ResultPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if($Result.status -ne 'Completed' -or $Result.installationRequested -ne $false -or $Result.rebootRequested -ne $false){throw 'MT_LENOVO_SCAN_FAILED'}
        Save-MTOemStatus -Status $Result.oem
        if($Result.oem.status -eq 'completed') {
            Set-ModuleResult (Get-MTRuntimeText 'MODULE_OEM') 'OK' (Get-MTRuntimeText 'OEM_LENOVO_NO_UPDATES')
            exit 0
        }
        $Count=@($Result.oem.updates).Count+$(if($null -ne $Result.oem.biosUpdate){1}else{0})
        $Detail=if($Result.oem.status -eq 'incomplete'){Get-MTRuntimeText 'OEM_LENOVO_SCAN_INCOMPLETE'}else{Get-MTRuntimeText 'OEM_LENOVO_REVIEW' @($Count)}
        Set-ModuleResult (Get-MTRuntimeText 'MODULE_OEM') 'WARN' $Detail
        exit 20
    } catch {
        Save-MTOemStatus -Status ([ordered]@{attempted=$true;manufacturer='Lenovo';status='error';biosUpdate=$null;updates=@();errorCode=$_.Exception.Message})
        Set-ModuleResult (Get-MTRuntimeText 'MODULE_OEM') 'ERROR' (Get-MTRuntimeText 'OEM_LENOVO_FAILED' @($_.Exception.Message))
        exit 1
    } finally {
        # Child process has exited: imported vendor DLLs no longer lock their files.
        if(Test-Path -LiteralPath $WorkRoot) {
            $Ledger=[ordered]@{workRoot=$WorkRoot;removed=$false}
            try {
                $null=Assert-MTLenovoWorkPath $WorkRoot
                if(Test-Path (Join-Path $WorkRoot 'result.json')){Copy-Item (Join-Path $WorkRoot 'result.json') (Join-Path $env:MT_SESSION_DIR 'oem-lenovo-detection.json') -ErrorAction Stop}
                if(Test-Path (Join-Path $WorkRoot 'vendor-logs')){Copy-Item (Join-Path $WorkRoot 'vendor-logs') (Join-Path $env:MT_SESSION_DIR 'oem-lenovo-logs') -Recurse -ErrorAction Stop}
                Remove-Item -LiteralPath $WorkRoot -Recurse -Force -ErrorAction Stop
                $Ledger.removed=$true
            } catch {$Ledger.errorCode=$_.Exception.Message}
            $Ledger|ConvertTo-Json|Set-Content (Join-Path $env:MT_SESSION_DIR 'oem-lenovo-resources.json') -Encoding UTF8
        }
    }
}

$Detail = Get-MTRuntimeText "OEM_UNSUPPORTED" @($Manufacturer)
Save-MTOemStatus -Status ([ordered]@{
    attempted = $true
    manufacturer = $Manufacturer
    detectedAt = (Get-Date).ToString("o")
    status = "skipped"
    reason = "unsupported_manufacturer"
    tool = $null
    biosUpdate = $null
    updates = @()
    errorCode = $null
})
Write-Skip $Detail $Module
Set-ModuleResult (Get-MTRuntimeText "MODULE_OEM") "SKIP" $Detail
exit 10
