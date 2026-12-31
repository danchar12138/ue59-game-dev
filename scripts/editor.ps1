param([Parameter(Mandatory)][string]$Project,[Parameter(Mandatory)][string]$Script,[Parameter(Mandatory)][string]$Log,[Parameter(Mandatory)][string]$Marker,[string]$Engine)
$ErrorActionPreference='Stop'
if(!$Engine){$Engine=(Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue).'5.9'}
if(!$Engine){$Engine="$env:ProgramFiles\Epic Games\UE_5.9"}
$p=(Get-Item -LiteralPath $Project).FullName
$s=(Get-Item -LiteralPath $Script).FullName
& "$Engine/Engine/Binaries/Win64/UnrealEditor-Cmd.exe" $p -run=pythonscript "-script=$s" -unattended -nullrhi -nop4 -nosound -stdout -FullStdOutLogOutput *> $Log
if($LASTEXITCODE -or !(Select-String -LiteralPath $Log -SimpleMatch "LogPython: $Marker") -or (Select-String -LiteralPath $Log -Pattern ': Error:|Fatal error|Ensure condition failed')){throw "Commandlet failed: $Log"}
