param([Parameter(Mandatory)][string]$Directory,[Parameter(Mandatory)][string]$Manifest,[switch]$Verify)
$ErrorActionPreference='Stop'
$root=Get-Item -LiteralPath $Directory -Force
if(!$root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Expected an ordinary directory'}
$prefix=$root.FullName.TrimEnd('\')+'\'
$path=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Manifest)
if($path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){throw 'Keep manifest outside the delivery'}
function Get-DeliveryFiles([string]$Folder){
 foreach($item in Get-ChildItem -LiteralPath $Folder -Force){
  if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Linked delivery item: $($item.Name)"}
  if($item.PSIsContainer){Get-DeliveryFiles $item.FullName;continue}
  [pscustomobject]@{Path=$item.FullName.Substring($prefix.Length).Replace('\','/');Bytes=$item.Length;SHA256=(Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash}
 }
}
$files=@(Get-DeliveryFiles $root.FullName | Sort-Object Path)
if(!$files.Count){throw 'Empty delivery'}
if($Verify){
 $known=@(Import-Csv -LiteralPath $path -Encoding UTF8)
 if(!$known.Count){throw 'Empty manifest'}
 $diff=@(Compare-Object $known $files -Property Path,Bytes,SHA256 -CaseSensitive)
 if($diff.Count){throw "Delivery changed: $(($diff.Path | Select-Object -Unique -First 5) -join ', ')"}
}else{
 $files | Export-Csv -LiteralPath $path -NoClobber -NoTypeInformation -Encoding UTF8
}
[pscustomobject]@{Files=$files.Count;Bytes=($files | Measure-Object Bytes -Sum).Sum;Manifest=$path;Verified=[bool]$Verify}
