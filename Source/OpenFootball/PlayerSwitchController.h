// PlayerSwitchController.h
// PlayerController that possesses/unpossesses characters tagged "Player" in the level,
// and cycles between them on a single button press (Gamepad Face Button Right = B / Circle).
// Uses UE5 Enhanced Input.

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "PlayerSwitchController.generated.h"

class UInputAction;
class UInputMappingContext;
class ACharacter;

UCLASS(Blueprintable)
class OPENFOOTBALL_API APlayerSwitchController : public APlayerController
{
    GENERATED_BODY()

public:
    APlayerSwitchController();

protected:
    virtual void BeginPlay() override;
    virtual void SetupInputComponent() override;

    // Actor Tag used to find all controllable players in the level (set this Tag on each Player actor).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Config")
    FName PlayerActorTag = FName("Player");

    // Enhanced Input Mapping Context containing the switch-player action.
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    UInputMappingContext* SwitchMappingContext;

    // Input Action bound to Gamepad Face Button Right (B on Xbox / Circle on PlayStation).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    UInputAction* SwitchPlayerAction;

    // Priority for the mapping context (higher wins over other contexts).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PlayerSwitch|Input")
    int32 MappingContextPriority = 1;

public:
    // All controllable characters tagged PlayerActorTag, gathered at BeginPlay.
    UPROPERTY(BlueprintReadOnly, Category = "PlayerSwitch|State")
    TArray<ACharacter*> ControllablePlayers;

    // Index into ControllablePlayers currently possessed.
    UPROPERTY(BlueprintReadOnly, Category = "PlayerSwitch|State")
    int32 CurrentPlayerIndex = 0;

    // Cycles to the next player in ControllablePlayers, wrapping around.
    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void SwitchToNextPlayer();

    // Possesses a specific character in the array by index.
    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void PossessPlayerAtIndex(int32 Index);

    // Refreshes ControllablePlayers by re-scanning the level for actors with PlayerActorTag.
    UFUNCTION(BlueprintCallable, Category = "PlayerSwitch")
    void RefreshControllablePlayers();

private:
    void HandleSwitchPlayerInput();
};