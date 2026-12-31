param([Parameter(Mandatory)][string]$Log)
$ErrorActionPreference='Stop'
# UE Interchange may finish successfully after replacing the bind pose.
$pattern='LogInterchangeEngine: Warning:.*(?:invalid bind poses?|无效的绑定姿势|已使用零时姿势.*重新绑定)'
$issue=Select-String -LiteralPath $Log -Pattern $pattern -Encoding UTF8 | Select-Object -First 1
if($issue){throw "Unexpected skeleton rebind at $Log line $($issue.LineNumber): $($issue.Line)"}
