#include "Probe.h"
#include "UnrealClient.h"
#include "GameFramework/PlayerController.h"
#include "Camera/CameraActor.h"
#include "Engine/World.h"
AProbeMode::AProbeMode(){ HUDClass=AProbeHUD::StaticClass(); DefaultPawnClass=nullptr; }
void AProbeHUD::DrawHUD(){
 if(!PlayerOwner || !FParse::Param(FCommandLine::Get(), TEXT("SignalProbe"))) return;
 const double Now=FPlatformTime::Seconds();
 if(!Step){
  auto Camera=GetWorld()->SpawnActor<ACameraActor>(FVector(-154,0,90),FRotator(-11,0,0));
  PlayerOwner->SetViewTarget(Camera);
  Next=Now+2; Step=1;
 }
 if(Now<Next || FScreenshotRequest::IsScreenshotRequested()) return;
 if(Step<=12){
  const FString Name=FString::Printf(TEXT("View%02d.png"),Step);
  FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/Name),false,false);
  UE_LOG(LogTemp,Display,TEXT("VIEW_FRAME %d"),Step);
  Next=Now+0.08; Step+=100;
 }else if(Step>=101){
  Step-=99;
  const FVector Eye(-154,(Step-1)*5,90);
  PlayerOwner->GetViewTarget()->SetActorLocation(Eye);
  Next=Now+0.12;
 }else if(Step==13){
  UE_LOG(LogTemp,Display,TEXT("CAPTURE_DONE")); Step=14;
  FPlatformMisc::RequestExit(false);
 }
}
