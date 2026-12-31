param([string]$Engine,[string]$Sdk,[switch]$Media,[string]$Cache,[string]$Project)
$ErrorActionPreference='Stop'
$hint='UE 5.9 is required. Install or repair it yourself, or specify its existing root with -Engine. No engine will be downloaded.'
if(!$Engine){
 $registered=(Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue).'5.9'
 $launcher=(Get-ItemProperty 'HKLM:\Software\EpicGames\Unreal Engine\5.9' -ErrorAction SilentlyContinue).InstalledDirectory
 foreach($dir in $registered,$launcher,"$env:ProgramFiles\Epic Games\UE_5.9"){
  if($dir -and (Test-Path -LiteralPath "$dir/Engine/Build/Build.version" -PathType Leaf)){$Engine=$dir;break}
 }
}
if(!$Engine -or !(Test-Path -LiteralPath "$Engine/Engine/Build/Build.version" -PathType Leaf)){throw $hint}
$Engine=(Get-Item -LiteralPath $Engine).FullName
try{$v=Get-Content -LiteralPath "$Engine/Engine/Build/Build.version" -Raw | ConvertFrom-Json}catch{throw "Unreadable Build.version. $hint"}
if($v.MajorVersion -ne 5 -or $v.MinorVersion -ne 9){throw "Found UE $($v.MajorVersion).$($v.MinorVersion). $hint"}
foreach($rel in 'Build/BatchFiles/Build.bat','Build/BatchFiles/RunUAT.bat','Binaries/Win64/UnrealEditor-Cmd.exe'){
 if(!(Test-Path -LiteralPath "$Engine/Engine/$rel" -PathType Leaf)){throw "Missing $rel. $hint"}
}
if($Project){
 $projectFile=Get-Item -LiteralPath $Project
 if($projectFile.Extension -ne '.uproject'){throw 'Expected .uproject'}
 $association=(Get-Content -LiteralPath $projectFile.FullName -Raw -Encoding UTF8 | ConvertFrom-Json).EngineAssociation
 if($association -match '^\d+\.\d+' -and $association -notmatch '^5\.9(\.\d+)?$'){throw "Incompatible project association $association. No conversion performed."}
}
if($Media){
 $combined=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+$env:Path+';'+[Environment]::GetEnvironmentVariable('Path','User')
 $env:Path=($combined.Split(';') | Where-Object {$_} | Select-Object -Unique) -join ';'
 $need=@{}
 foreach($name in 'blender','ffmpeg','ffprobe'){
  $exe=Get-Command "$name.exe" -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  $package=if($name -eq 'blender'){'blender'}else{'ffmpeg'}
  if(!$exe){$need[$package]=$true;continue}
  $arg=if($name -eq 'blender'){'--version'}else{'-version'}
  $ver=@(& $exe.Source $arg)[0]
  $pattern=if($name -eq 'blender'){'^Blender 5\.3\.1\b'}else{"^$name version 9\.1(?:-|\s)"}
  if($LASTEXITCODE -or $ver -notmatch $pattern){$need[$package]=$true;continue}
  Write-Host $ver
 }
 if($need.Count){
  $options=@{Packages=[string[]]$need.Keys}
  if($Cache){$options.Cache=$Cache}
  & "$PSScriptRoot/tools.ps1" @options
 }
}
if(!$Sdk){$Sdk=$env:UE_SDKS_ROOT}
if(!$Sdk -and (Test-Path "$env:LOCALAPPDATA/MapleSDK/HostWin64/Win64")){$Sdk="$env:LOCALAPPDATA/MapleSDK"}
if($Sdk){$env:UE_SDKS_ROOT=(Get-Item -LiteralPath $Sdk).FullName}
$skillVersion=(& "$PSScriptRoot/version.ps1").Installed
[pscustomobject]@{SkillVersion=$skillVersion;Engine=$Engine;Version="5.9.$($v.PatchVersion)";CL=$v.Changelist;AutoSDK=$Sdk}
