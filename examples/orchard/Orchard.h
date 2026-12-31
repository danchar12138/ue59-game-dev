#pragma once
#include "CoreMinimal.h"
#include "GameFramework/SaveGame.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "Orchard.generated.h"

UCLASS()
class UHarvest : public USaveGame {
 GENERATED_BODY()
public:
 UPROPERTY() int32 Day=0;
 UPROPERTY() int32 Seeds=0;
 UPROPERTY() int32 Coins=6;
 UPROPERTY() int32 Revision=1;
 bool Valid() const {
  return Revision==1 && Day>=0 && Day<=5 && Seeds>=0 && Seeds<=4 && Coins>=0 && Coins<=100;
 }
};
UCLASS()
class AOrchardMode : public AGameModeBase {
 GENERATED_BODY()
public:
 AOrchardMode();
};
UCLASS()
class AOrchardHUD : public AHUD {
 GENERATED_BODY()
 UPROPERTY() TObjectPtr<UHarvest> Farm;
 FString Slot, Test, Note;
 int Step=0;
 double Next=0;
 void Act(FKey Key);
 void CheckRoute(double Time);
public:
 void DrawHUD() override;
};
