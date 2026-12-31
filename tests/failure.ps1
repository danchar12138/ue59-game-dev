param([Parameter(Mandatory)][string]$Work,[Parameter(Mandatory)][string]$Expected)
$ErrorActionPreference='Stop'
if(Test-Path -LiteralPath $Work){throw 'Choose a fresh directory'}
$lab=(New-Item -ItemType Directory -Path $Work).FullName
$ErrorActionPreference='Continue'
& "$PSHOME/powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot/suite.ps1" -Work "$lab/run" -Expected $Expected -Fault *> "$lab/suite.log"
$code=$LASTEXITCODE
$ErrorActionPreference='Stop'
$r=Get-Content -LiteralPath "$lab/run/report.json" -Raw -Encoding utf8 | ConvertFrom-Json
if(!$code -or $r.mode -ne 'fault' -or $r.failures -ne 2 -or $r.firstFailure -ne 'middle' -or
 ($r.steps.name -join ',') -ne 'version,middle,missing,context' -or ($r.steps.code -join ',') -ne '0,37,0,0' -or
 $r.steps[2].failure -ne 'Missing ^TRUE_OK$' -or $r.steps[3].failure -or
 !(Select-String -LiteralPath "$lab/run/middle.log" -Pattern '^MISLEADING_OK$' -Quiet) -or
 (Select-String -LiteralPath "$lab/suite.log" -Pattern 'SUITE_OK' -Quiet)){throw 'Incorrect failure attribution'}
'FAILURE_TEST_OK'
