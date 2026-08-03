// PlayerSwitchController.h
// PlayerController that possesses/unpossesses characters tagged "Player" in the level
// for MOVEMENT INPUT ONLY, while the camera VIEW always stays locked to a separate
// AMainCameraPawn - possession and view target are independent systems in UE5.

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "PlayerSwitchController.generated.h"

class UInputAction;
class UInputMappingContext;
class ACharacter;
class AMainCameraPawn;

UCLASS()
class OPENFOOTBALL_API APlayerSwitchController : public APlayerController
{
    GENERATED_BODY()

public:
    APlayerSwitchController();

protected:
    virtual void BeginPlay() override;
    virtual void SetupInputComponent() override;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Config")
    FName PlayerActorTag = FName("Player");

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    UInputMappingContext* SwitchMappingContext;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    UInputAction* SwitchPlayerAction;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    int32 MappingContextPriority = 1;

    // NOTE: This can no longer be dragged in Class Defaults, since PlayerController
    // is spawned at runtime (not placed in the level) - Class Defaults are a shared
    // template (CDO), which cannot hold a reference to one specific level instance.
    // Instead, this gets found automatically at BeginPlay via FindMainCameraPawnInLevel().
    UPROPERTY(BlueprintReadOnly, Category = "PlayerSwitch|Camera")
    AMainCameraPawn* MainCameraPawn = nullptr;

    // If no MainCameraPawn exists in the level and this is true, falls back to
    // finding ANY actor of the class rather than requiring a specific tag.
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Camera")
    bool bAutoFindMainCameraPawn = true;

    // If true, the camera pawn automatically tracks whichever character is currently
    // possessed (assigns TrackedActor on MainCameraPawn each time you switch players).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Camera")
    bool bAutoTrackPossessedCharacter = true;

public:
    UPROPERTY(BlueprintReadOnly, Category = "PlayerSwitch|State")
    TArray<ACharacter*> ControllablePlayers;

    UPROPERTY(BlueprintReadOnly, Category = "PlayerSwitch|State")
    int32 CurrentPlayerIndex = 0;

    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void SwitchToNextPlayer();

    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void PossessPlayerAtIndex(int32 Index);

    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void RefreshControllablePlayers();

    // Manually assign the camera pawn at runtime (e.g. from Level Blueprint)
    // if you don't want to rely on auto-find.
    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch|Camera")
    void SetMainCameraPawn(AMainCameraPawn* NewCameraPawn);

private:
    void HandleSwitchPlayerInput();
    void ApplyCameraViewTarget();

    // Searches the level for the single placed AMainCameraPawn instance and
    // caches it in MainCameraPawn. Called automatically from BeginPlay.
    void FindMainCameraPawnInLevel();
};