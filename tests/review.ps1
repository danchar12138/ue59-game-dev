param([Parameter(Mandatory)][string]$Clip,[Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$skill=Split-Path $PSScriptRoot
& "$skill/scripts/ready.ps1" -Media | Out-Null
$review="$skill/scripts/review.ps1"
$dir=(New-Item -ItemType Directory -Path $Work).FullName
foreach($case in 'pulse','silent'){
 $sound=if($case -eq 'pulse'){'anoisesrc=d=0.15:r=48000:a=0.2:seed=42,adelay=600:all=1,apad'}else{'anullsrc=r=48000'}
 & ffmpeg.exe -nostdin -v error -i $Clip -f lavfi -i $sound -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -shortest "$dir/$case.mp4"
 if($LASTEXITCODE){throw 'Fixture failed'}
}
$av="$dir/pulse.mp4"
$direct=& $review $av -Verified Video,EmbeddedAudio,Audio,Image -Output "$dir/unused"
if($direct.Vision -ne 'native' -or $direct.Sound -ne 'embedded' -or $direct.Reviewed -or (Test-Path "$dir/unused")){throw 'Native route failed'}
$split=& $review $av -Verified Video,Audio -Output "$dir/split"
if($split.Sheet -or !(Test-Path $split.Wave) -or (& $review $split.Wave -Verified Audio).Sound -ne 'native'){throw 'Split route failed'}
$images=& $review $av -Verified Image -Output "$dir/images"
$images | ConvertTo-Json
if(!(Test-Path $images.Sheet) -or $images.Findings.Count -or ($images.SilenceEvents -join ',') -notmatch 'end 0\.(59|60)'){throw 'Pulse not located'}
if((& $review "$dir/silent.mp4" -ExpectSound -Verified Video,EmbeddedAudio).Findings -notcontains 'silent-or-quiet'){throw 'Silence missed'}
$missing=& $review $Clip -ExpectSound
if($missing.Findings -notcontains 'missing-audio' -or $missing.Vision -ne 'logs-only'){throw 'Missing track overlooked'}
'REVIEW_TEST_OK'
$probe="$skill/scripts/probe.ps1"
$sample=& $probe "$dir/blind"
# Exercise the scorer with known answers. This is not a model test.
$key=Get-Content "$sample/answer.json" -Raw | ConvertFrom-Json
$pass=& $probe $sample -Check -Visual Video -Colors $key.Colors -Sound EmbeddedAudio -Beats $key.Beats
$fail=& $probe $sample -Check -Visual Video -Colors wrong -Sound EmbeddedAudio -Beats $key.Beats
if($pass.Verified -notcontains 'EmbeddedAudio' -or $fail.Verified.Count -ne 1){throw 'Capability scoring failed'}
$events=(& $review "$sample/probe.mp4").SilenceEvents
$actual=@(foreach($event in $events){if($event -match '^end (.+)'){1+[math]::Floor([double]$Matches[1])}})
if(($actual -join ',') -ne ($key.Beats -join ',')){throw 'Wrong audio fixture'}
'PROBE_TEST_OK'
$fromArray=& $probe $sample -Check -Visual Image -Colors ($key.Colors.Split(','))
if($fromArray.Verified -notcontains 'Image'){throw 'Array input failed'}
$focus=& $review "$sample/probe.mp4" -Verified Image -Focus 3.75 -Span 1 -Output "$dir/focus"
if($focus.VisualRange[0] -ne 3 -or $focus.SampleSeconds[0] -lt 3 -or $focus.SampleSeconds[-1] -ge 4){throw 'Focus time mismatch'}
# Verify actual sampled colors against an independently decoded final frame.
function Get-ColorLuma([string]$Path,[string]$Time){
 $seek=@();if($Time -ne '0'){$seek=@('-ss',$Time)}
 $text=& ffmpeg.exe -v error @seek -i $Path -vf 'scale=out_range=tv,format=yuv420p,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-' -frames:v 1 -f null -
 if($LASTEXITCODE -or ($text -join "`n") -notmatch 'YAVG=([0-9.]+)'){throw 'No luma'}
 [double]$Matches[1]
}
if([math]::Abs((Get-ColorLuma $focus.Sheet '0')-(Get-ColorLuma "$sample/probe.mp4" '3.5')) -gt 5){throw 'Wrong sampled frames'}
try{& $review $av -Focus 100;throw 'Accepted invalid time'}catch{if($_.Exception.Message -notlike 'Focus outside*'){throw}}
'FOCUS_TEST_OK'
