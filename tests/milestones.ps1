$ErrorActionPreference='Stop'
$test="$(Split-Path $PSScriptRoot)/scripts/milestones.ps1"
$expected=@(@{event='start'},@{event='turn';velocity=@(-2,0);time=@(1,1.04)},@{event='stop';time=@(2,2)})
$actual=@(@{event='start'},@{event='turn';velocity=-2;time='1.04'},@{event='stop';time=2})
$result=& $test -Actual $actual -Expected $expected
if($result.Milestones -ne 3 -or $result.Measurements -ne 3){throw 'Bad counts'}
function Assert-Failure($Rows,[string]$Pattern){
 try{& $test -Actual $Rows -Expected $expected}catch{if($_.Exception.Message -notmatch $Pattern){throw};return}
 throw "Missed $Pattern"
}
Assert-Failure $actual[0..1] 'count'
Assert-Failure $actual[0,2,1] 'milestone 1'
foreach($bad in 'NaN','Infinity','1,01','1x',$null,$true,'1e500'){
 $actual[1].time=$bad
 Assert-Failure $actual 'Invalid number 1 time'
}
$actual[1].time=1.0400000000000003
Assert-Failure $actual 'Outside bounds'
$actual[1].time=1.0401
Assert-Failure $actual 'Outside bounds'
$actual[1].time=1
$actual[1].extra=42
Assert-Failure $actual 'fields'
$actual[1].Remove('extra')
$expected[1].time=@(1.05,1)
Assert-Failure $actual 'Outside bounds'
'MILESTONES_OK'
