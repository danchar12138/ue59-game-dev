param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$skill=Split-Path $PSScriptRoot
if(Test-Path -LiteralPath $Work){throw 'Choose a new test directory'}
$root=(New-Item -ItemType Directory -Path $Work).FullName
function Assert-Rejection([scriptblock]$Test,[string]$Expected){
 try{& $Test}catch{
  if($_.Exception.Message -notmatch $Expected){throw}
  Write-Output "REJECTED $Expected"; return
 }
 throw "False positive: $Expected"
}
Assert-Rejection {& "$skill/scripts/new.ps1" $root Signal} 'fresh project directory'
$original=$env:LOCALAPPDATA
try{
 $env:LOCALAPPDATA=$root
 Set-Content "$root/blender-5.3.1-windows-x64.zip" 'bad archive'
 Assert-Rejection {& "$skill/scripts/tools.ps1" -Cache $root} 'SHA256 mismatch'
}finally{$env:LOCALAPPDATA=$original}
& "$skill/scripts/ready.ps1" -Media | Out-Null
& ffmpeg.exe -nostdin -v error -f lavfi -i color=black:size=1280x720 -frames:v 1 "$root/black.png"
if($LASTEXITCODE){throw 'Could not generate black frame'}
Assert-Rejection {& "$PSScriptRoot/media.ps1" "$root/black.png" "$root/black.mp4"} 'Missing central beacon contrast'
$still=New-Item -ItemType Directory -Path "$root/frozen"
foreach($n in 1..12){Copy-Item -LiteralPath "$skill/evidence/beacon.png" -Destination (Join-Path $still.FullName ('View{0:00}.png' -f $n))}
Assert-Rejection {& "$PSScriptRoot/motion.ps1" $still.FullName} 'Frozen sequence'
$empty=(New-Item -ItemType Directory "$root/Empty Project").FullName
$p=& "$skill/scripts/new.ps1" -Directory $empty -Name Trip -UseEmptyDirectory
if(!(Test-Path -LiteralPath $p)){throw 'Empty target not initialized'}
Assert-Rejection {& "$skill/scripts/new.ps1" -Directory $empty -Name Other -UseEmptyDirectory} 'empty ordinary directory'
$hidden=(New-Item -ItemType Directory "$root/Hidden").FullName
Set-Content "$hidden/keep.txt" 'keep'
(Get-Item "$hidden/keep.txt").Attributes='Hidden'
Assert-Rejection {& "$skill/scripts/new.ps1" -Directory $hidden -Name Other -UseEmptyDirectory} 'empty ordinary directory'
if(!(Test-Path -LiteralPath "$hidden/keep.txt") -or (Test-Path "$hidden/Source")){throw 'Modified nonempty project'}
'EMPTY_TARGET_OK'
