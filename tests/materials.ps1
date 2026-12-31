param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$check="$(Split-Path $PSScriptRoot)/scripts/check-materials.ps1"
$log="$dir/play.log"
Set-Content $log @('LogMaterial: Display: Missing cached shadermap for /Game/M, compiling.','LogTemp: Display: DONE') -Encoding utf8
& $check -Log $log
foreach($line in 'LogMaterial: Warning: Material /Game/M missing usage flag SkeletalMesh! Default Material will be used in game.', 'LogSkeletalMesh: Warning: Material with missing usage flag was applied to skeletal mesh', 'LogShaderCompilers: Warning: Failed to compile Material /Game/Other'){
 Set-Content $log @($line,'LogTemp: Display: DONE') -Encoding utf8
 try{& $check -Log $log;throw 'False pass'}catch{if($_.Exception.Message -notlike 'Material fallback *'){throw}}
}
'MATERIALS_OK'
