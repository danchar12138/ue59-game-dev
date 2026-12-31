param([Parameter(Mandatory)][string]$Project,[Parameter(Mandatory)][string]$Script,[Parameter(Mandatory)][string]$Log,[Parameter(Mandatory)][string]$Marker,[string]$Engine,[switch]$Render)
$ErrorActionPreference='Stop'
$tools=& "$PSScriptRoot/ready.ps1" -Engine $Engine -Project $Project
$Engine=$tools.Engine
$p=(Get-Item -LiteralPath $Project).FullName
$s=(Get-Item -LiteralPath $Script).FullName
& "$PSScriptRoot/slot.ps1" {
$mode=if($Render){@('-AllowCommandletRendering','-RenderOffscreen')}else{@('-nullrhi')}
& "$Engine/Engine/Binaries/Win64/UnrealEditor-Cmd.exe" $p -run=pythonscript "-script=$s" -unattended @mode -nop4 -nosound -stdout -FullStdOutLogOutput *> $Log
if($LASTEXITCODE -or !(Select-String -LiteralPath $Log -SimpleMatch "LogPython: $Marker") -or (Select-String -LiteralPath $Log -Pattern ': Error:|Fatal error|Ensure condition failed')){throw "Commandlet failed: $Log"}
}
& "$PSScriptRoot/check-bind.ps1" -Log $Log
