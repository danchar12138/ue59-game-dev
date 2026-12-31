param([Parameter(Mandatory)][string]$Work,[switch]$Check,
 [ValidateSet('Video','Image','None')][string]$Visual='None',[string[]]$Colors,
 [ValidateSet('EmbeddedAudio','Audio','None')][string]$Sound='None',[int[]]$Beats)
$ErrorActionPreference='Stop'
if($Check){
 $key=Get-Content -LiteralPath "$Work/answer.json" -Raw | ConvertFrom-Json
 $caps=@('Text')
 if($Visual -ne 'None' -and (($Colors -join ',') -replace '\s','') -eq $key.Colors){$caps+=$Visual}
 if($Sound -ne 'None' -and ($Beats -join ',') -eq ($key.Beats -join ',') -and ($Sound -ne 'EmbeddedAudio' -or $caps -contains 'Video')){$caps+=$Sound}
 [pscustomobject]@{Verified=$caps};return
}
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$colorsList=@('red','blue','yellow','lime' | Get-Random -Count 4)
$slots=@(1..4 | Get-Random -Count 2 | Sort-Object)
$soundSource="anoisesrc=r=48000:d=4:a=0.15,volume='if(between(t,$($slots[0]-0.65),$($slots[0]-0.35))+between(t,$($slots[1]-0.65),$($slots[1]-0.35)),1,0)':eval=frame"
$inputs=@(foreach($color in $colorsList){'-f';'lavfi';'-i';"color=c=${color}:s=320x180:r=12:d=1"})
& ffmpeg.exe -nostdin -v error @inputs -f lavfi -i $soundSource -filter_complex '[0:v][1:v][2:v][3:v]concat=n=4:v=1:a=0[outv]' -map '[outv]' -map 4:a -c:v libx264 -pix_fmt yuv420p -c:a aac "$dir/probe.mp4" -map 4:a "$dir/probe.wav"
if($LASTEXITCODE){throw 'Capability fixture failed'}
& ffmpeg.exe -nostdin -v error -i "$dir/probe.mp4" -vf 'fps=1,scale=160:90,tile=4x1' -frames:v 1 "$dir/probe.png"
if($LASTEXITCODE){throw 'Image fixture failed'}
@{Colors=$colorsList -join ',';Beats=$slots} | ConvertTo-Json | Set-Content -LiteralPath "$dir/answer.json" -Encoding ascii
$dir
