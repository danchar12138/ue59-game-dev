param([string]$Cache="$env:LOCALAPPDATA\UE59Cache",[ValidateSet('User','Machine')]$Scope='User',[switch]$Persist,
 [ValidateSet('blender','ffmpeg')][string[]]$Packages=@('blender','ffmpeg'))
$ErrorActionPreference='Stop'
if($env:PROCESSOR_ARCHITECTURE -ne 'AMD64'){throw 'Windows x64 PowerShell required'}
$root="$env:LOCALAPPDATA\Programs\UE59Tools"
$key='HKCU:\Environment'
if($Scope -eq 'Machine'){
 if(!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Machine installation needs administrator privileges'}
 $root="$env:ProgramFiles\UE59Tools"
 $key='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
}
$items=@(
 @{Name='blender';Folder='blender-5.3.1-windows-x64';Bin='';Hash='7545c1e6e505297e8ba63d2cd6939daeba6c90c91946a8f6b7ef741e334b8005';Urls=@('https://download.blender.org/release/Blender5.3/blender-5.3.1-windows-x64.zip','https://mirrors.dotsrc.org/blender/release/Blender5.3/blender-5.3.1-windows-x64.zip')},
 @{Name='ffmpeg';Folder='ffmpeg-9.1-essentials_build';Bin='\bin';Hash='b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd';Urls=@('https://www.gyan.dev/ffmpeg/builds/packages/ffmpeg-9.1-essentials_build.zip','https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip')}
)
New-Item -ItemType Directory -Force -Path $root,$Cache | Out-Null
$dirs=@{}
$bins=@(foreach($item in $items){
 if($item.Name -notin $Packages){continue}
 $dest=Join-Path $root $item.Folder
 $zip=Join-Path $Cache ($item.Folder+'.zip')
 if(!(Test-Path "$dest/.ue59-ready")){
  if(Test-Path $dest){throw "Unmanaged or partial install: $dest"}
  $stage=New-Item -ItemType Directory -Path (Join-Path $root ([guid]::NewGuid().ToString()))
  $archive=Join-Path $stage.FullName 'verified.zip'
  if(Test-Path $zip){Copy-Item -LiteralPath $zip -Destination $archive}
  else{
   foreach($url in $item.Urls){
    & "$env:SystemRoot\System32\curl.exe" --proto '=https' --proto-redir '=https' -fsL --connect-timeout 15 --max-time 420 --speed-time 30 --speed-limit 1024 -o $archive $url
    if(!$LASTEXITCODE -and (Get-FileHash $archive).Hash -eq $item.Hash){break} else {Write-Warning "Download or verification failed for $url (curl $LASTEXITCODE)"}
   }
  }
  if(!(Test-Path $archive) -or (Get-FileHash $archive).Hash -ne $item.Hash){throw "SHA256 mismatch or download failed: $zip"}
  & "$env:SystemRoot\System32\tar.exe" -xf $archive -C $stage.FullName
  if($LASTEXITCODE){throw 'Extraction failed'}
  $unpacked=Join-Path $stage.FullName $item.Folder
  Set-Content "$unpacked/.ue59-ready" $item.Hash -Encoding ascii
  Move-Item -LiteralPath $unpacked -Destination $dest
  if(!(Test-Path $zip) -and $Scope -eq 'User'){Copy-Item -LiteralPath $archive -Destination $zip}
  Remove-Item -LiteralPath $archive
  Remove-Item -LiteralPath $stage.FullName
 }
 if((Get-Content "$dest/.ue59-ready") -ne $item.Hash){throw 'Unexpected installation marker'}
 $dirs[$item.Name]=$dest+$item.Bin
 $dirs[$item.Name]
})
foreach($tool in 'blender','ffmpeg','ffprobe'){
 $b=$tool -eq 'blender'
 $dir=if($b){$dirs.blender}else{$dirs.ffmpeg}
 if(!$dir){continue}
 $arg=if($b){'--version'}else{'-version'}
 $version=@(& "$dir\$tool.exe" $arg)[0]
 if($LASTEXITCODE -or ($b -and $version -notmatch '^Blender 5\.3\.1\b') -or (!$b -and $version -notmatch "^$tool version 9\.1(?:-|\s)")){throw "Version mismatch: $version"}
 Write-Host $version
}
function Merge-ToolPath([string]$old){($bins+@($old.Split(';') | Where-Object {$_ -and $_ -notin $bins})) -join ';'}
$env:Path=Merge-ToolPath $env:Path
if($Persist){
 $reg=Get-Item $key
 $old=$reg.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
 $new=Merge-ToolPath $old
 if($old -ne $new){New-ItemProperty -Path $key -Name Path -Value $new -PropertyType ExpandString -Force | Out-Null}
 if((Get-Item $key).GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) -ne $new){throw 'PATH readback mismatch'}
}
