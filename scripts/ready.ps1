param([string]$Engine,[string]$Sdk,[switch]$Media,[string]$Cache)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine=(Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue).'5.9'}
if(!$Engine){$Engine="$env:ProgramFiles\Epic Games\UE_5.9"}
if($Media){
 $env:Path=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+$env:Path+';'+[Environment]::GetEnvironmentVariable('Path','User')
 $ok=$true
 foreach($name in 'blender','ffmpeg','ffprobe'){
  $exe=Get-Command "$name.exe" -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if(!$exe){$ok=$false;break}
  $arg=if($name -eq 'blender'){'--version'}else{'-version'}
  $ver=(& $exe.Source $arg)[0]
  if($LASTEXITCODE -or $ver -notmatch '^(Blender 5\.3\.1\b|ff(mpeg|probe) version 9\.1(-|\s))'){$ok=$false;break}
  Write-Host $ver
 }
 if(!$ok){
  if($Cache){& "$PSScriptRoot/tools.ps1" -Cache $Cache}else{& "$PSScriptRoot/tools.ps1"}
 }
}
foreach($rel in 'Build/Build.version','Build/BatchFiles/Build.bat','Build/BatchFiles/RunUAT.bat','Binaries/Win64/UnrealEditor-Cmd.exe'){
 if(!(Test-Path -LiteralPath "$Engine/Engine/$rel")){throw "UE 5.9 component missing: $Engine/Engine/$rel"}
}
$v=Get-Content "$Engine/Engine/Build/Build.version" -Raw | ConvertFrom-Json
if($v.MajorVersion -ne 5 -or $v.MinorVersion -ne 9){throw 'Expected UE 5.9'}
if(!$Sdk){$Sdk=$env:UE_SDKS_ROOT}
if(!$Sdk -and (Test-Path "$env:LOCALAPPDATA/MapleSDK/HostWin64/Win64")){$Sdk="$env:LOCALAPPDATA/MapleSDK"}
if($Sdk){$env:UE_SDKS_ROOT=(Get-Item -LiteralPath $Sdk).FullName}
[pscustomobject]@{Engine=$Engine;Version="5.9.$($v.PatchVersion)";CL=$v.Changelist;AutoSDK=$Sdk}
