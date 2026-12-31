#include "Orchard.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "GameFramework/PlayerController.h"
#include "InputKeyEventArgs.h"
#include "Kismet/GameplayStatics.h"
#include "UnrealClient.h"
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, Orchard, "Orchard");
AOrchardMode::AOrchardMode(){ HUDClass=AOrchardHUD::StaticClass(); DefaultPawnClass=nullptr; }
static constexpr int Prices[]={1,4,2,5,3};
void AOrchardHUD::Act(FKey Key){
 if(Key==EKeys::R){ Farm=NewObject<UHarvest>(this); }
 else if(Farm->Day>=5){return;}
 else if(Key==EKeys::B){
  if(Farm->Coins<2 || Farm->Seeds>=4){ Note=TEXT("Cannot plant");return; }
  Farm->Coins-=2; ++Farm->Seeds;
 }else if(Key==EKeys::S){
  if(!Farm->Seeds){Note=TEXT("No fruit"); return;}
  Farm->Coins+=Prices[Farm->Day]*Farm->Seeds; Farm->Seeds=0; ++Farm->Day;
 }else if(Key==EKeys::SpaceBar){++Farm->Day;}
 else return;
 Note=UGameplayStatics::SaveGameToSlot(Farm,Slot,0)?TEXT("Saved"):TEXT("Save failed");
}
void AOrchardHUD::CheckRoute(double Time){
 struct FMove {FKey Key; int D,S,C;};
 const FMove First[]={{EKeys::S,0,0,6},{EKeys::B,0,1,4},{EKeys::B,0,2,2},{EKeys::B,0,3,0},{EKeys::B,0,3,0},{EKeys::SpaceBar,1,3,0}};
 const FMove Second[]={{EKeys::S,2,0,12},{EKeys::B,2,1,10},{EKeys::B,2,2,8},{EKeys::B,2,3,6},{EKeys::B,2,4,4},{EKeys::B,2,4,4},{EKeys::SpaceBar,3,4,4},{EKeys::S,4,0,24},{EKeys::SpaceBar,5,0,24},{EKeys::B,5,0,24}};
 const bool Resume=Test==TEXT("resume");
 const int Count=Resume?UE_ARRAY_COUNT(Second):UE_ARRAY_COUNT(First);
 if(Time<Next || FScreenshotRequest::IsScreenshotRequested())return;
 Next=Time+0.17;
 if(Step==0){
  if(Resume && (Farm->Day!=1 || Farm->Seeds!=3 || Farm->Coins!=0 || Note!=TEXT("Restored"))){
   UE_LOG(LogTemp,Error,TEXT("BAD_RESUME")); FPlatformMisc::RequestExit(false);return;
  }
  ++Step;return;
 }
 int Index=(Step-1)/2;
 if(Index>=Count){
  UE_LOG(LogTemp,Display,TEXT("ORCHARD_OK %s %d %d %d"),*Test,Farm->Day,Farm->Seeds,Farm->Coins);
  FPlatformMisc::RequestExit(false);Next=Time+60;return;
 }
 const auto& Move=Resume?Second[Index]:First[Index];
 const bool Press=(Step%2)==1;
 PlayerOwner->InputKey(FInputKeyEventArgs(nullptr,FInputDeviceId::CreateFromInternalId(0),Move.Key,Press?IE_Pressed:IE_Released,FPlatformTime::Cycles64()));
 if(!Press){
  UE_LOG(LogTemp,Display,TEXT("ORCHARD_ACTION %d %d %d %d"),Index,Farm->Day,Farm->Seeds,Farm->Coins);
  if(Move.D!=Farm->Day || Move.S!=Farm->Seeds || Move.C!=Farm->Coins || Note==TEXT("Save failed")){
   UE_LOG(LogTemp,Error,TEXT("BAD_ACTION")); FPlatformMisc::RequestExit(false);return;
  }
  if(Index==Count-1) FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/(Test+TEXT(".png"))),false,false);
 }
 ++Step;
}
void AOrchardHUD::DrawHUD(){
 if(!Canvas || !PlayerOwner)return;
 const double Time=FPlatformTime::Seconds();
 if(!Farm){
#if !UE_BUILD_SHIPPING
  FParse::Value(FCommandLine::Get(),TEXT("OrchardTest="),Test);
  if(Test!=TEXT("start") && Test!=TEXT("resume"))Test.Empty();
#endif
  Slot=Test.IsEmpty()?TEXT("OrchardPlayer"):TEXT("OrchardQA");
  if(Test!=TEXT("start") && UGameplayStatics::DoesSaveGameExist(Slot,0)){
   Farm=Cast<UHarvest>(UGameplayStatics::LoadGameFromSlot(Slot,0));
   if(Farm && Farm->Valid()) Note=TEXT("Restored");else {Farm=nullptr;Note=TEXT("Invalid save");}
  }
  if(!Farm)Farm=NewObject<UHarvest>(this);
  Next=Time+1;
 }
 for(const FKey& Key : {EKeys::B,EKeys::S,EKeys::SpaceBar,EKeys::R}) if(PlayerOwner->WasInputKeyJustPressed(Key))Act(Key);
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::Escape))FPlatformMisc::RequestExit(false);
 if(!Test.IsEmpty())CheckRoute(Time);
 const float W=Canvas->SizeX,H=Canvas->SizeY,Z=FMath::Min(W/1280,H/720),X=(W-1280*Z)/2,Y=(H-720*Z)/2;
 using C=FLinearColor;
 const C Ink(.012f,.048f,.044f), Mint(.54f,.84f,.57f), Gold(1,.49f,.11f), Cream(.98f,.94f,.74f);
 DrawRect(Ink,0,0,W,H);
 auto Box=[&](int x,int y,int w,int h,C c){DrawRect(c,X+x*Z,Y+y*Z,w*Z,h*Z);};
 auto Label=[&](FString text,int x,int y,float size,C c){DrawText(text,c,X+x*Z,Y+y*Z,GEngine->GetLargeFont(),size*Z);};
 Label(TEXT("O R C H A R D     /     FIVE DAYS"),96,54,1.65f,Cream);
 Label(FString::Printf(TEXT("%02d  /  24  COINS"),Farm->Coins),914,54,1.55f,Gold);
 for(int i=0;i<5;i++){
  int x=96+i*221;bool current=Farm->Day==i;
  Box(x,145,204,94,current?Mint:C(.026f,.103f,.083f));
  Label(FString::Printf(TEXT("DAY %d"),i+1),x+20,158,1,current?Ink:Mint);
  Label(FString::Printf(TEXT("$%d / fruit"),Prices[i]),x+20,191,1.25f,current?Ink:Cream);
 }
 for(int i=0;i<4;i++){
  int x=224+i*275;
  Box(x-76,439,152,13,Gold);Box(x-61,452,122,48,C(.43f,.12f,.04f));
  if(i<Farm->Seeds){
   Box(x-7,350,14,89,Cream);Box(x-68,316,136,72,Mint);Box(x-42,286,84,113,Mint);
   Box(x-41,336,28,29,Gold);Box(x+11,304,28,29,Gold);Box(x+29,352,28,29,Gold);
  }
 }
 Label(Farm->Day==5?(Farm->Coins>=24?TEXT("HARVEST COMPLETE"):TEXT("SEASON OVER")):TEXT("Reach 24 coins by sunset on day five."),96,541,1.58f,Cream);
 Label(Note,987,548,1.04f,Mint);
 Label(TEXT("B  Plant ($2)       S  Sell all & end day       SPACE  Wait       R  Restart       ESC  Exit"),96,637,1.22f,Mint);
}
