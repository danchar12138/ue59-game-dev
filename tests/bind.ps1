param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$check="$(Split-Path $PSScriptRoot)/scripts/check-bind.ps1"
$log="$dir/import.log"
foreach($encoding in 'utf8','unicode'){
 Set-Content $log @('LogInterchangeEngine: Display: Import completed','LogPython: IMPORT_OK') -Encoding $encoding
 & $check -Log $log
 foreach($line in 'Imported skeleton has some invalid bind poses.','导入的骨骼存在一些无效的绑定姿势。已使用零时姿势对骨骼网格体蒙皮进行重新绑定。'){
  Set-Content $log @("LogInterchangeEngine: Warning: [file.fbx] $line",'LogPython: IMPORT_OK') -Encoding $encoding
  try{& $check -Log $log;throw 'False pass'}catch{if($_.Exception.Message -notlike 'Unexpected skeleton rebind*'){throw}}
 }
}
'BIND_OK'
