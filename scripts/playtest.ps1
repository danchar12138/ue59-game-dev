[CmdletBinding(DefaultParameterSetName='Package')]
param(
 [Parameter(Mandatory,ParameterSetName='Package')][string]$Executable,
 [Parameter(Mandatory,ParameterSetName='Editor')][string]$Project,
 [Parameter(ParameterSetName='Editor')][string]$Engine,
 [Parameter(Mandatory)][string]$Work,
 [Parameter(Mandatory)][ValidatePattern('^-[A-Za-z][A-Za-z0-9_]*(=[A-Za-z0-9_-]+)?$')][string]$Scenario,
 [Parameter(Mandatory)][ValidatePattern('^[A-Za-z][A-Za-z0-9_]*$')][string]$Event,
 [Parameter(Mandatory)][ValidatePattern('^[A-Za-z][A-Za-z0-9_]*$')][string]$Complete,
 [Parameter(Mandatory)][string[]]$Expected,
 [string[]]$Artifacts=@(),[ValidateRange(320,8192)][int]$Width=1280,[ValidateRange(180,8192)][int]$Height=720,
 [ValidateRange(5,3600)][int]$Timeout=180,[switch]$Sound)
$ErrorActionPreference='Stop'
if(!$Expected.Count -or $Event -eq $Complete){throw 'Supply distinct markers and expected events'}
if($PSCmdlet.ParameterSetName -eq 'Editor'){
 $tools=& "$PSScriptRoot/ready.ps1" -Project $Project -Engine $Engine
 $Executable="$($tools.Engine)/Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
 $prefix='"'+(Get-Item -LiteralPath $Project).FullName+'" -game'
}else{$prefix=''}
$bin=Get-Item -LiteralPath $Executable
if($bin.Extension -ne '.exe'){throw 'Expected an executable'}
$out=(New-Item -ItemType Directory -Path $Work).FullName
$log=Join-Path $out 'play.log'
$mute=if(!$Sound){'-NoSound'}else{''}
$arguments="$prefix $Scenario -RenderOffscreen -windowed -ResX=$Width -ResY=$Height -ForceRes -NoSplash -NoP4 -Unattended -NoLiveCoding -NoPause $mute -abslog=`"$log`""
$begin=[DateTime]::UtcNow
$proc=Start-Process -FilePath $bin.FullName -WorkingDirectory $bin.DirectoryName -ArgumentList $arguments -WindowStyle Hidden -PassThru
if(!$proc.WaitForExit($Timeout*1000)){throw "Timeout, inspect PID $($proc.Id) and $log"}
if($proc.ExitCode -ne 0){throw "Exit $($proc.ExitCode), see $log"}
$lines=Get-Content -LiteralPath $log -Encoding utf8
$index=0;$done=$false
foreach($line in $lines){
 if($line -match ': Error:|Fatal error|Ensure condition failed|Assertion failed|Unhandled Exception'){throw "Runtime failure in $log : $line"}
 if($line -cmatch ": (?:Display: )?${Event} (.+)$"){
  if($done -or $index -ge $Expected.Count -or $Matches[1] -cne $Expected[$index]){throw "Unexpected event $index in $log : $line"}
  $index++
 }
 if($line -cmatch ": (?:Display: )?${Complete}$"){
  if($done -or $index -ne $Expected.Count){throw "Out-of-order completion in $log"}
  $done=$true
 }
}
if(!$done){throw "Missing completion in $log"}
if($Artifacts.Count){& "$PSScriptRoot/check-materials.ps1" -Log $log}
foreach($path in $Artifacts){
 $item=Get-Item -LiteralPath $path
 if($item.PSIsContainer -or !$item.Length -or $item.LastWriteTimeUtc -lt $begin){throw "Stale or empty artifact: $path"}
 $copy=Join-Path $out $item.Name
 if(Test-Path -LiteralPath $copy){throw "Duplicate artifact name: $copy"}
 Copy-Item -LiteralPath $path -Destination $copy
}
$result=[pscustomobject]@{Skill=(& "$PSScriptRoot/version.ps1").Installed;Binary=$bin.FullName;StartedUTC=$begin.ToString('o');Scenario=$Scenario;Events=$index;Log=$log;ResolutionRequested="${Width}x$Height";Artifacts=$Artifacts.Count}
$result | ConvertTo-Json | Set-Content -LiteralPath "$out/result.json" -Encoding utf8
$result
