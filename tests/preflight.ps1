param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$skill=Split-Path $PSScriptRoot
if(Test-Path -LiteralPath $Work){throw 'Choose a new test directory'}
$root=(New-Item -ItemType Directory -Path $Work).FullName
function Assert-Blocked([scriptblock]$Action,[string]$Expected){
 $old=$env:Path
 try{& $Action}catch{
  if($_.Exception.Message -notmatch $Expected){throw}
  if($old -cne $env:Path){throw 'Changed PATH before validating engine'}
  Write-Output "BLOCKED $Expected";return
 }
 throw "False positive $Expected"
}
$fake="$root/Fake"
Assert-Blocked {& "$skill/scripts/ready.ps1" -Engine $fake -Media} 'UE 5.9 is required'
Assert-Blocked {& "$skill/scripts/new.ps1" -Directory "$root/Absent" -Name Absent -Engine $fake} 'UE 5.9 is required'
if(Test-Path "$root/Absent"){throw 'Left partial project'}
New-Item -ItemType Directory -Path "$fake/Engine/Build" | Out-Null
$version="$fake/Engine/Build/Build.version"
Set-Content $version '{'
Assert-Blocked {& "$skill/scripts/ready.ps1" -Engine $fake -Media} 'Unreadable Build.version'
Set-Content $version '{"MajorVersion":5,"MinorVersion":8}'
Assert-Blocked {& "$skill/scripts/ready.ps1" -Engine $fake -Media} 'Found UE 5.8'
Set-Content $version '{"MajorVersion":5,"MinorVersion":9}'
Assert-Blocked {& "$skill/scripts/ready.ps1" -Engine $fake -Media} 'Missing Build/BatchFiles'
Set-Content "$root/Old.uproject" '{"EngineAssociation":"5.8"}'
Assert-Blocked {& "$skill/scripts/ue.ps1" "$root/Old.uproject" build} 'Incompatible project'
& "$skill/scripts/ready.ps1" -Media | Out-Null
$size=$env:Path.Length
1..3 | ForEach-Object {& "$skill/scripts/ready.ps1" -Media | Out-Null}
if($env:Path.Length -ne $size){throw 'Repeated preflight inflated PATH'}
# Route the wrong real executable through discovery, intercept installation in a fixture.
$fixture=New-Item -ItemType Directory -Path "$root/fixture/scripts"
Copy-Item "$skill/scripts/ready.ps1","$skill/scripts/version.ps1" -Destination $fixture.FullName
Copy-Item "$skill/SKILL.md","$skill/CHANGELOG.md" -Destination "$root/fixture"
Set-Content "$fixture/tools.ps1" "param([string[]]`$Packages) if((`$Packages -join ',') -ne 'ffmpeg'){throw 'Unnecessary package'};throw 'Repair required'" -Encoding ascii
& {
 function Get-Command($Name,$CommandType,$ErrorAction){
  if($Name -eq 'ffmpeg.exe'){$Name='ffprobe.exe'}
  Microsoft.PowerShell.Core\Get-Command $Name -CommandType Application | Select-Object -First 1
 }
 try{& "$fixture/ready.ps1" -Media | Out-Null;throw 'Accepted ffprobe as ffmpeg'}catch{if($_.Exception.Message -ne 'Repair required'){throw}}
}
'PREFLIGHT_OK'
