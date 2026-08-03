// OpenFootballCharacter.h
// Base controllable player character for OpenFootball. Handles ground movement
// (forward/back/strafe via left stick or WASD) and camera look (right stick/mouse)
// using Enhanced Input. Designed to be possessed/unpossessed by PlayerSwitchController.

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "OpenFootballCharacter.generated.h"

class UInputAction;
class UInputMappingContext;
class USpringArmComponent;
class UCameraComponent;

UCLASS()
class OPENFOOTBALL_API AOpenFootballCharacter : public ACharacter
{
    GENERATED_BODY()

public:
    AOpenFootballCharacter();

protected:
    virtual void BeginPlay() override;
    virtual void SetupPlayerInputComponent(class UInputComponent* PlayerInputComponent) override;

    // Fires when a PlayerController actually takes control of this pawn.
    // This is where Enhanced Input mapping contexts MUST be added for characters
    // that are placed in the level and possessed later (e.g. via PlayerSwitchController),
    // since BeginPlay can run before any controller exists on this pawn.
    virtual void PossessedBy(AController* NewController) override;

    // Fires when this pawn is unpossessed (e.g. switching to another player).
    // Removes this character's mapping context so it doesn't stay active on the
    // controller after control moves to a different character.
    virtual void UnPossessed() override;

    // ---------- COMPONENTS ----------

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    USpringArmComponent* CameraBoom;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    UCameraComponent* FollowCamera;

    // ---------- INPUT CONFIG ----------

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Input")
    UInputMappingContext* MovementMappingContext;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Input")
    UInputAction* MoveAction;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Input")
    UInputAction* LookAction;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Input")
    int32 MappingContextPriority = 0;

    // ---------- MOVEMENT TUNING ----------

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Movement|Config", meta = (ClampMin = "0.0"))
    float RunSpeed = 600.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Movement|Config", meta = (ClampMin = "0.0"))
    float SprintSpeed = 900.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Movement|Config", meta = (ClampMin = "0.0"))
    float LookYawRateDegreesPerSecond = 180.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Movement|Config", meta = (ClampMin = "0.0"))
    float LookPitchRateDegreesPerSecond = 120.f;

private:
    void HandleMoveInput(const struct FInputActionValue& Value);
    void HandleLookInput(const struct FInputActionValue& Value);

    void AddThisCharactersMappingContext();
    void RemoveThisCharactersMappingContext();
};