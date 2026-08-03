// MainCameraPawn.h
// UE5 primary gameplay camera pawn - the camera the PLAYER actually plays through.
// Locked to 1 dimension along the field's length axis (configurable), auto-tracks
// the ball / line of scrimmage the way Madden's default broadcast/gameplay camera does.
// This is NOT a free-fly or sideline sweep tool - it IS the player's view during a snap.

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "MainCameraPawn.generated.h"

class UCameraComponent;
class USpringArmComponent;

UENUM(BlueprintType)
enum class EFieldAxis : uint8
{
    X UMETA(DisplayName = "X Axis (Forward/Back)"),
    Y UMETA(DisplayName = "Y Axis (Right/Left)")
};

UENUM(BlueprintType)
enum class EFieldCameraMode : uint8
{
    BehindOffense   UMETA(DisplayName = "Behind Offense (Snap Cam)"),
    Broadcast       UMETA(DisplayName = "Broadcast Follow (Live Play)"),
    Presnap         UMETA(DisplayName = "Presnap Static (Huddle/LOS)")
};

UCLASS(Blueprintable, BlueprintType)
class OPENFOOTBALL_API AMainCameraPawn : public APawn
{
    GENERATED_BODY()

public:
    AMainCameraPawn();

protected:
    virtual void BeginPlay() override;

public:
    virtual void Tick(float DeltaTime) override;

    // ---------- FIELD CONFIGURATION (edit these constants per-level) ----------

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Configuration")
    FVector FieldOriginWorldLocation = FVector(0.f, 0.f, 0.f);

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Configuration")
    EFieldAxis FieldAxis = EFieldAxis::X;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Configuration", meta = (ClampMin = "1.0"))
    float UnrealUnitsPerYard = 92.0f;//91.44f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Configuration", meta = (ClampMin = "1.0"))
    float FieldLengthYards = 120.f;

    // ---------- GAMEPLAY CAMERA BEHAVIOR ----------

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking")
    AActor* TrackedActor = nullptr;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking")
    EFieldCameraMode CameraMode = EFieldCameraMode::Presnap;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "0.0"))
    float PullBackYards = 30.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "0.0"))
    float CameraHeight = 1200.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking")
    float LateralOffset = 0.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking")
    float LookDownPitchDegrees = -18.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "0.0"))
    float PresnapInterpSpeed = 6.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "0.0"))
    float BehindOffenseInterpSpeed = 10.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "0.0"))
    float BroadcastInterpSpeed = 3.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "5.0", ClampMax = "170.0"))
    float PresnapFOV = 65.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "5.0", ClampMax = "170.0"))
    float BehindOffenseFOV = 75.f;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Field|Tracking", meta = (ClampMin = "5.0", ClampMax = "170.0"))
    float BroadcastFOV = 95.f;

    UPROPERTY(BlueprintReadOnly, Category = "Field|State")
    float CurrentYardPosition = 25.f;
	
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    USceneComponent* SceneRoot;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    USpringArmComponent* SpringArm;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    UCameraComponent* Camera;

    // ---------- PUBLIC API ----------

    UFUNCTION(BlueprintCallable, Category = "Field")
    void SnapToLineOfScrimmage(float LineOfScrimmageYard);

    UFUNCTION(BlueprintCallable, Category = "Field")
    void BeginLivePlay();

    UFUNCTION(BlueprintCallable, Category = "Field")
    void EndPlay_ResetToPresnap();

private:

    FVector GetFieldAxisVector() const;
    float GetTrackedActorYardPosition() const;
    float GetCurrentInterpSpeed() const;
    float GetCurrentTargetFOV() const;
    void ApplyTransformForYard(float YardPosition);
};