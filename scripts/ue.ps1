param([Parameter(Mandatory)][string]$Project,[ValidateSet('check','build','package')][string]$Action='check',[string]$Engine,[string]$Target,[string]$Archive,[string]$Sdk,[ValidateSet('Development','Shipping')]$Config='Development')
$ErrorActionPreference='Stop'
$p=Get-Item -LiteralPath $Project
if($p.Extension -ne '.uproject'){throw 'Expected .uproject'}
if(!$Engine){$Engine=(Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue).'5.9'}
if(!$Engine){$Engine="$env:ProgramFiles\Epic Games\UE_5.9"}
$v=Get-Content "$Engine/Engine/Build/Build.version" -Raw | ConvertFrom-Json
if($v.MajorVersion -ne 5 -or $v.MinorVersion -ne 9){throw 'Expected UE 5.9'}
if($Sdk){$env:UE_SDKS_ROOT=(Get-Item -LiteralPath $Sdk).FullName}
$bin="$Engine/Engine/Build/BatchFiles"
Write-Output "UE 5.9.$($v.PatchVersion) CL $($v.Changelist) $Engine | $($p.FullName)"
if($Action -eq 'check'){return}
$timer=[Diagnostics.Stopwatch]::StartNew()
 $mutex=New-Object System.Threading.Mutex($false,'Local\UE59GameDevUAT')
 $owned=$false
 try{
  try{$owned=$mutex.WaitOne([TimeSpan]::FromMinutes(60))}catch [System.Threading.AbandonedMutexException]{$owned=$true}
  if(!$owned){throw 'Timed out waiting for build slot'}
  Write-Output "Build slot acquired after $($timer.Elapsed.TotalSeconds)s"
if($Action -eq 'build'){
 if(!$Target){$Target=$p.BaseName+'Editor'}
 & "$bin/Build.bat" $Target Win64 Development "-Project=$($p.FullName)" -WaitMutex -NoHotReloadFromIDE
}else{
 if(!$Archive -or !( [IO.Path]::IsPathRooted($Archive)) -or (Test-Path -LiteralPath $Archive)){throw 'Supply a new absolute -Archive directory'}
  & "$bin/RunUAT.bat" BuildCookRun "-project=$($p.FullName)" -nop4 -platform=Win64 "-clientconfig=$Config" -build -cook -stage -pak -archive "-archivedirectory=$Archive" -unattended -utf8output
}
 }finally{if($owned){$mutex.ReleaseMutex()};$mutex.Dispose()}
$code=$LASTEXITCODE
Write-Output "$Action exit=$code elapsed=$($timer.Elapsed.TotalSeconds)s"
if($code -ne 0){throw "$Action failed $code"}
