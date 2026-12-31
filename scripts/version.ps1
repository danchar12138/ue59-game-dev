[CmdletBinding(DefaultParameterSetName='Local')]
param([Parameter(ParameterSetName='Online')][switch]$Latest,
 [Parameter(ParameterSetName='Compare',Mandatory)][string]$Target,[string]$Since)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
function Read-ReleaseNumber([string]$Text){
 if($Text -cnotmatch '^v?((?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*))$'){throw "Unsupported stable version: $Text"}
 [version]$Matches[1]
}
$entry=Get-Content -LiteralPath "$root/SKILL.md" -Encoding UTF8 -Raw
if($entry -notmatch '(?m)^metadata:\r?\n  version: "([^"]+)"\r?$'){throw 'Missing metadata.version'}
$current=Read-ReleaseNumber $Matches[1]
$history=Get-Content -LiteralPath "$root/CHANGELOG.md" -Encoding UTF8 -Raw
$sections=@([regex]::Split($history,'(?m)(?=^## v\d)') | Where-Object {$_ -match '^## v\d'})
if(!$sections.Count -or !$sections[0].StartsWith("## v$current ")){throw 'Changelog and metadata.version disagree'}
$result=[ordered]@{Skill='ue59-game-dev';Installed="$current";Target=$null;Status='local';Changes=@();Release=$null}
if($Since){
 $previous=Read-ReleaseNumber $Since
 if($previous -gt $current){throw 'Since cannot be newer than installed'}
 foreach($section in $sections){
  $number=Read-ReleaseNumber ($section.Split(' ')[1])
  if($number -gt $previous -and $number -le $current){$result.Changes+=$section.Trim()}
 }
}
if($Latest){
 try{
  $json=& curl.exe -fsL --proto '=https' --proto-redir '=https' --max-time 12 https://api.github.com/repos/danchar12138/ue59-game-dev/releases/latest
  if($LASTEXITCODE){throw 'GitHub unavailable'}
  $release=($json -join "`n") | ConvertFrom-Json
  if($release.draft -or $release.prerelease -or !$release.tag_name){throw 'Not a stable release'}
  $Target=$release.tag_name
  $result.Release=$release.html_url
 }catch{$result.Status='unknown'; [pscustomobject]$result; return}
}
if($Target){
 $remote=Read-ReleaseNumber $Target
 $result.Target="$remote"
 $result.Status=if($remote -gt $current){'update-available'}elseif($remote -lt $current){'local-newer'}else{'current'}
}
[pscustomobject]$result
