#requires -Version 5.1
# Pure policy fixtures and AST only. Does not run the probe or Lenovo tools.
$ErrorActionPreference='Stop'
$path=Join-Path $PSScriptRoot 'Invoke-MTLenovoReadOnlyProbe.ps1'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors|Out-String)}
foreach($name in @('Get-LnvListArguments','Get-LnvProbeGate')){
 $node=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
 . ([scriptblock]::Create($node.Extent.Text))
}
$script:checks=0
function Check([bool]$Condition,[string]$Name){if(-not $Condition){throw "FAIL: $Name"};$script:checks++;"PASS: $Name"}
$self=[pscustomobject]@{hive='LocalMachine';view='Registry32';key='SOFTWARE\Lenovo\System Update\Preferences\UCSettings\HTTPSHelloSettings';name='ServerName';kind='String';nonempty=$false;emptyString=$true;policy=$false}
Check (Get-LnvProbeGate @($self) Registry32).allowed 'explicit disabled self-update permits LIST'
Check (-not (Get-LnvProbeGate @() Registry32).allowed) 'absent self-update setting blocks launch'
Check (-not (Get-LnvProbeGate @($self) Registry64).allowed) 'wrong registry view cannot establish safety'
$enabled=$self.PSObject.Copy();$enabled.nonempty=$true;$enabled.emptyString=$false
Check (-not (Get-LnvProbeGate @($enabled) Registry32).allowed) 'enabled tool self-update blocks launch'
$command=[pscustomobject]@{hive='LocalMachine';view='Registry64';key='SOFTWARE\Policies\Lenovo\System Update\UserSettings\General';name='AdminCommandLine';nonempty=$true;policy=$true}
Check (-not (Get-LnvProbeGate @($self,$command) Registry32).allowed) 'policy command line blocks launch regardless of view'
$user=$self.PSObject.Copy();$user.hive='CurrentUser'
Check (-not (Get-LnvProbeGate @($self,$user) Registry32).allowed) 'user override blocks launch'
$policy=$self.PSObject.Copy();$policy.policy=$true;$policy.key='SOFTWARE\Policies\Lenovo\System Update\UCSettings\HTTPSHelloSettings'
Check (-not (Get-LnvProbeGate @($self,$policy) Registry32).allowed) 'self-update policy override blocks launch'
$args=Get-LnvListArguments
Check ($args -match '-action LIST(?: |$)' -and $args -notmatch '\bINSTALL\b|\bDOWNLOAD\b|SCAN|exporttowmi') 'only documented interactive LIST action'
Check ($args -match '-includerebootpackages 1,3,4,5' -and $args -match '-packagetypes 1,2,3,4') 'listing includes BIOS firmware and all reboot categories'
$commands=@($ast.FindAll({param($n)$n -is [Management.Automation.Language.CommandAst]},$true)|ForEach-Object {$_.GetCommandName()})
$forbidden=@('Set-ItemProperty','New-ItemProperty','Remove-ItemProperty','Register-ScheduledTask','Start-ScheduledTask','Restart-Computer','Stop-Computer','Invoke-WebRequest','Invoke-RestMethod','Install-Module','Set-Service')
Check (@($commands|Where-Object {$_ -in $forbidden}).Count -eq 0) 'no install/download registry service task or restart cmdlets'
$text=Get-Content -LiteralPath $path -Raw
Check ($text.Contains('OpenSubKey($path,$false)') -and -not $text.Contains('.SetValue(')) 'registry opened read only'
"Checks passed: $script:checks. No Lenovo process or OS configuration changed."
