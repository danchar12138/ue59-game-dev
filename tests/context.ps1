$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$entry=(Get-Content -LiteralPath "$root/SKILL.md" -Encoding utf8 -Raw).Replace("`r`n","`n")
if($entry.Length -gt 1500){throw 'Entry above 1500 characters. Check which details can be loaded on demand.'}
$docs=@((Get-Item "$root/SKILL.md")) + @(Get-ChildItem -LiteralPath "$root/references" -Filter '*.md' -File)
$total=0
foreach($doc in $docs){
 $text=(Get-Content -LiteralPath $doc.FullName -Encoding utf8 -Raw).Replace("`r`n","`n")
 if($text.Contains('???') -or $text.Contains([char]0xFFFD)){throw "Check document encoding: $doc"}
 $total+=$text.Length
 if($doc.Name -ne 'SKILL.md' -and !$entry.Contains("(references/$($doc.Name))")){throw "Unreachable reference $doc"}
 foreach($link in [regex]::Matches($text,'\]\(([^)]+)\)')){
  $rel=$link.Groups[1].Value
  if($rel -notmatch '^https://' -and !(Test-Path -LiteralPath (Join-Path $doc.DirectoryName $rel) -PathType Leaf)){throw "Broken link $rel"}
 }
}
"ROUTES_OK entry=$($entry.Length) full=$total pages=$($docs.Count)"
