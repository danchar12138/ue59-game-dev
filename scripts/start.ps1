param([switch]$Offline,[switch]$CheckOnly)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$repo='danchar12138/ue59-game-dev'
$api="https://api.github.com/repos/$repo/releases"
$origin="https://github.com/$repo"
$local=(& "$PSScriptRoot/version.ps1").Installed
$result=[ordered]@{Installed=$local;Target=$null;Status='offline';Reason=$null;Reload=$false}
function Read-StableRelease([string]$Path){
 $data=& curl.exe -q -fsS --proto '=https' --max-time 7 -H 'Cache-Control: no-cache' "$api/$Path" 2>$null
 if($LASTEXITCODE){throw 'GitHub unavailable'}
 $release=($data -join "`n") | ConvertFrom-Json
 if($release.draft -or $release.prerelease -or $release.tag_name -cnotmatch '^v\d+\.\d+\.\d+$'){throw 'Invalid release'}
 $release
}
function Get-ReleaseTree($Release,[string]$Number){
 $asset=@($Release.assets | Where-Object {$_.name -ceq 'ue59-game-dev.zip'})
 if($Release.tag_name -cne "v$Number" -or $asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:[a-f0-9]{64}$'){throw 'Invalid ZIP metadata'}
 $zip="$stage/$Number.zip"
 $urls=@("$origin/releases/download/v$Number/ue59-game-dev.zip")
 if($asset[0].id -match '^[0-9]+$'){$urls=@("$api/assets/$($asset[0].id)")+$urls}
 foreach($url in $urls){
  & curl.exe -q -fsL --proto '=https' --proto-redir '=https' -H 'Accept: application/octet-stream' --connect-timeout 15 --speed-limit 256 --speed-time 25 --max-time 180 -o $zip $url 2>$null
  if(!$LASTEXITCODE){break}
 }
 if($LASTEXITCODE){throw "ZIP download failed (curl $LASTEXITCODE)"}
 if("sha256:$((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash)" -ne $asset[0].digest){throw 'ZIP integrity failed'}
 Expand-Archive -LiteralPath $zip -DestinationPath "$stage/$Number"
 $tree="$stage/$Number/ue59-game-dev"
 if(!(Select-String -LiteralPath "$tree/SKILL.md" -Pattern '^name: ue59-game-dev$') -or !(Select-String -LiteralPath "$tree/SKILL.md" -Pattern ('^  version: "'+[regex]::Escape($Number)+'"$')) -or ($Number -ne $local -and !(Test-Path "$tree/scripts/start.ps1"))){throw 'Unexpected ZIP content'}
 $tree
}
function Get-Inventory([string]$Path){
 $base=(Get-Item -LiteralPath $Path).FullName
 foreach($item in Get-ChildItem -Force -Recurse -LiteralPath $base){
  if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked installation'}
  $relative=$item.FullName.Substring($base.Length)
  if($item.PSIsContainer){$relative}else{"$relative $((Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash)"}
 }
}
function Invoke-SkillGit {
 $response=& git.exe -C $root -c http.lowSpeedLimit=1 -c http.lowSpeedTime=10 @args
 if($LASTEXITCODE){throw 'Git operation failed'}
 $response
}
function Install-StableRelease($Release){
 $paths=@("$HOME/.codex","$HOME/.agents")
 if($env:CODEX_HOME){$paths+=$env:CODEX_HOME}
 if($root -notin @($paths | ForEach-Object {[IO.Path]::GetFullPath("$_/skills/ue59-game-dev")})){throw 'Outside user skill directories'}
 $folder=Get-Item -LiteralPath $root
 while($folder){if($folder.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Managed link'};$folder=$folder.Parent}
 $number=$result.Target
 if(Test-Path -LiteralPath "$root/.git"){
  if(!(Test-Path -LiteralPath "$root/.git" -PathType Container) -or (Invoke-SkillGit remote get-url origin) -notin @($origin,"$origin.git") -or (Invoke-SkillGit branch --show-current) -ne 'main'){throw 'Managed or custom checkout'}
  if(Invoke-SkillGit status --porcelain --ignored){throw 'Local changes'}
  $commit=$Release.target_commitish
  if($commit -cnotmatch '^[a-f0-9]{40}$'){throw 'Release needs a pinned commit'}
  $oldPrompt=$env:GIT_TERMINAL_PROMPT
  try{
   $env:GIT_TERMINAL_PROMPT='0'
   Invoke-SkillGit fetch --quiet --no-tags origin "refs/tags/v$number" | Out-Null
  }finally{$env:GIT_TERMINAL_PROMPT=$oldPrompt}
  if((Invoke-SkillGit rev-parse 'FETCH_HEAD^{commit}') -cne $commit){throw 'Tag mismatch'}
  $entry=Invoke-SkillGit show "${commit}:SKILL.md"
  if($entry -cnotcontains 'name: ue59-game-dev' -or $entry -cnotcontains ('  version: "'+$number+'"')){throw 'Tag content mismatch'}
  Invoke-SkillGit merge-base --is-ancestor HEAD $commit | Out-Null
  if(Invoke-SkillGit status --porcelain --ignored){throw 'Local changes'}
  Invoke-SkillGit merge --quiet --ff-only $commit | Out-Null
  if((Invoke-SkillGit rev-parse HEAD) -ne $commit){throw 'Unexpected HEAD'}
 }else{
  $parent=Split-Path (Split-Path $root)
  $stage=(New-Item -ItemType Directory -Path "$parent/.ue59-$([guid]::NewGuid())").FullName
  $swapped=$false
  $backup=Join-Path $stage 'previous'
  try{
   $old=Get-ReleaseTree (Read-StableRelease "tags/v$local") $local
   $new=Get-ReleaseTree $Release $number
   if(Compare-Object (Get-Inventory $old) (Get-Inventory $root) -CaseSensitive){throw 'Local changes'}
   [IO.Directory]::Move($root,$backup)
   try{[IO.Directory]::Move($new,$root);$swapped=$true}catch{[IO.Directory]::Move($backup,$root);throw}
  }finally{
   if((Split-Path $stage) -eq $parent -and (Split-Path $stage -Leaf) -match '^\.ue59-[0-9a-f-]{36}$' -and (!(Test-Path $backup) -or $swapped)){Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue}
  }
 }
}
if($Offline -or $env:UE59_OFFLINE -eq '1'){[pscustomobject]$result;return}
$sha=[Security.Cryptography.SHA256]::Create()
try{$id=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($root.ToUpperInvariant())))}finally{$sha.Dispose()}
$mutex=New-Object Threading.Mutex($false,"Local\ue59-game-dev-$id")
$held=$false
try{
 $result.Status='unknown'
 $held=$mutex.WaitOne(0)
 if(!$held){throw 'Another update in progress'}
 $latest=Read-StableRelease latest
 $comparison=& "$PSScriptRoot/version.ps1" -Target $latest.tag_name
 $result.Target=$comparison.Target
 $result.Status=$comparison.Status
 if($result.Status -eq 'update-available' -and !$CheckOnly -and $env:UE59_AUTO_UPDATE -ne '0'){
  $result.Status='deferred'
  Install-StableRelease $latest
  $result.Installed=$result.Target
  $result.Status='updated'
  $result.Reload=$true
 }
}catch{$result.Reason=$_.Exception.Message}finally{if($held){$mutex.ReleaseMutex()};$mutex.Dispose()}
[pscustomobject]$result
