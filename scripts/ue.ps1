param([Parameter(Mandatory)][string]$Project,[ValidateSet('check','build','package')][string]$Action='check',[string]$Engine,[string]$Target,[string]$Archive,[string]$Sdk,[ValidateSet('Development','Shipping')]$Config='Development')
$ErrorActionPreference='Stop'
$p=Get-Item -LiteralPath $Project
if($p.Extension -ne '.uproject'){throw 'Expected .uproject'}
$tools=& "$PSScriptRoot/ready.ps1" -Engine $Engine -Project $Project -Sdk $Sdk
$Engine=$tools.Engine
$v=Get-Content -LiteralPath "$Engine/Engine/Build/Build.version" -Raw | ConvertFrom-Json
$bin="$Engine/Engine/Build/BatchFiles"
Write-Output "UE 5.9.$($v.PatchVersion) CL $($v.Changelist) $Engine | $($p.FullName)"
if($Action -eq 'check'){return}
$timer=[Diagnostics.Stopwatch]::StartNew()
& "$PSScriptRoot/slot.ps1" {
 if($Action -eq 'build'){
  if(!$Target){$Target=$p.BaseName+'Editor'}
  & "$bin/Build.bat" $Target Win64 Development "-Project=$($p.FullName)" -WaitMutex -NoHotReloadFromIDE
 }else{
  if(!$Archive -or !( [IO.Path]::IsPathRooted($Archive)) -or (Test-Path -LiteralPath $Archive)){throw 'Supply a new absolute -Archive directory'}
   & "$bin/RunUAT.bat" BuildCookRun "-project=$($p.FullName)" -nop4 -platform=Win64 "-clientconfig=$Config" -build -cook -stage -pak -archive "-archivedirectory=$Archive" -unattended -utf8output
 }
 $code=$LASTEXITCODE
 Write-Output "$Action exit=$code elapsed=$($timer.Elapsed.TotalSeconds)s"
 if($code -ne 0){throw "$Action failed $code"}
}
