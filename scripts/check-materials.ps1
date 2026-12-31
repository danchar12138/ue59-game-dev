param([Parameter(Mandatory)][string]$Log)
$ErrorActionPreference='Stop'
# Only match runtime fallback diagnostics, not normal cold-cache compilation.
$pattern='Log(?:Material|SkeletalMesh|StaticMesh|ShaderCompilers): Warning:.*(?:missing usage flag|default material will be used|failed to compile material)'
$issue=Select-String -LiteralPath $Log -Pattern $pattern -Encoding UTF8 | Select-Object -First 1
if($issue){throw "Material fallback at $Log line $($issue.LineNumber): $($issue.Line)"}
