param([Parameter(Mandatory)][string]$Folder)
$ErrorActionPreference='Stop'
$path=(Get-Item -LiteralPath $Folder).FullName
$movie="$path/motion.mp4"
if(Test-Path $movie){throw 'Choose a fresh capture folder'}
& ffmpeg.exe -nostdin -v error -framerate 5 -start_number 1 -i "$path/View%02d.png" -frames:v 12 -c:v libx264 -pix_fmt yuv420p $movie
if($LASTEXITCODE){throw 'Sequence encode failed'}
$stream=(& ffprobe.exe -v error -select_streams v:0 -count_frames -show_entries stream=width,height,nb_read_frames,codec_name -of json $movie | Out-String | ConvertFrom-Json).streams[0]
if($LASTEXITCODE -or $stream.width -ne 1280 -or $stream.height -ne 720 -or $stream.nb_read_frames -ne 12 -or $stream.codec_name -ne 'h264'){throw 'Unexpected video format or missing frames'}
$data=& ffmpeg.exe -nostdin -v error -i $movie -vf 'tblend=all_mode=difference,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-' -f null -
if($LASTEXITCODE){throw 'Frame analysis failed'}
$delta=@(foreach($line in $data){if($line -match 'YAVG=([0-9.]+)'){[double]$Matches[1]}})
if($delta.Count -ne 11 -or ($delta | Measure-Object -Minimum).Minimum -lt 0.5){throw "Frozen sequence: $delta"}
"MOTION_OK $delta"
