param([Parameter(Mandatory)][string]$Image,[Parameter(Mandatory)][string]$Video)
$ErrorActionPreference='Stop'
if(Test-Path -LiteralPath $Video){throw 'Choose a fresh video file'}
& ffmpeg.exe -nostdin -v error -loop 1 -framerate 24 -i $Image -frames:v 24 -c:v libx264 -pix_fmt yuv420p $Video
if($LASTEXITCODE){throw 'Encode failed'}
$info=(& ffprobe.exe -v error -select_streams v:0 -show_entries stream=width,height,nb_frames,codec_name -of json $Video | Out-String | ConvertFrom-Json).streams[0]
if($LASTEXITCODE -or $info.width -ne 1280 -or $info.height -ne 720 -or $info.nb_frames -ne 24 -or $info.codec_name -ne 'h264'){throw 'Unexpected media'}
function Get-ProbeLuma([string]$Crop){
 $data=& ffmpeg.exe -v error -i $Video -frames:v 1 -vf "crop=$Crop,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null -
 if($LASTEXITCODE -or !(($data -join "`n") -match 'YAVG=([0-9.]+)')){throw 'Cannot read luma'}
 [double]$Matches[1]
}
$center=Get-ProbeLuma '64:64:608:400'
$corner=Get-ProbeLuma '64:64:0:0'
if($center -lt $corner+40){throw 'Missing central beacon contrast'}
"VIDEO_OK $($info.codec_name) $($info.width)x$($info.height) $($info.nb_frames) center=$center corner=$corner"
