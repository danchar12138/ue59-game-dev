param([Parameter(Mandatory)][string]$Project,[Parameter(Mandatory)][string]$Out,[string]$Engine,[string]$Package)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine=(Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue).'5.9'}
if(!$Engine){$Engine="$env:ProgramFiles\Epic Games\UE_5.9"}
$p=Get-Item -LiteralPath $Project
$dir=(New-Item -ItemType Directory -Path $Out).FullName
$log="$dir/play.log"
$start=Get-Date
$exe="$Engine/Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
$prefix="`"$($p.FullName)`" /Game/Probe/Bay -game"
$saved="$($p.DirectoryName)/Saved"
if($Package){
 $exe="$Package/Windows/Signal/Binaries/Win64/Signal.exe"
 $prefix=''
 $saved="$Package/Windows/Signal/Saved"
}
$proc=Start-Process $exe -WindowStyle Hidden -PassThru -ArgumentList "$prefix -RenderOffscreen -SignalProbe -ResX=1280 -ResY=720 -ForceRes -NoSplash -NoP4 -Unattended -NoLiveCoding -NoPause -NoSound -abslog=`"$log`""
if(!$proc.WaitForExit(180000)){throw "Timeout pid $($proc.Id)"}
if($proc.ExitCode -or !(Select-String -LiteralPath $log -SimpleMatch 'CAPTURE_DONE') -or (Select-String -LiteralPath $log -Pattern ': Error:|Fatal error|Ensure condition failed')){throw "Inspect $log"}
$shot=Get-Item "$saved/Probe.png"
if($shot.LastWriteTime -lt $start){throw 'Stale capture'}
Copy-Item $shot.FullName "$dir/Probe.png"
