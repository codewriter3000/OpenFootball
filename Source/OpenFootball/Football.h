// Football.h
// Football pickup actor. Detects overlap with the currently possessed Character
// and attaches to that character's hand socket, marking it as "carried" so
// gameplay/animation systems can react (e.g. play carrying animation, disable physics).

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Football.generated.h"

class UStaticMeshComponent;
class USphereComponent;
class ACharacter;

UCLASS()
class OPENFOOTBALL_API AFootball : public AActor
{
    GENERATED_BODY()

public:
    AFootball();

protected:
    virtual void BeginPlay() override;

    // Visible mesh for the ball.
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Football|Components")
    UStaticMeshComponent* BallMesh;

    // Overlap volume used to detect pickup collisions (kept slightly larger than the mesh).
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Football|Components")
    USphereComponent* PickupSphere;

    // Socket name on the carrying character's skeletal mesh to attach the ball to.
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Football|Config")
    FName CarrySocketName = FName("hand_r_socket");

    // Actor Tag required on the overlapping character for pickup to be allowed (blank = any Character).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Football|Config")
    FName RequiredCarrierTag = FName("Player");

    // Prevents re-pickup immediately after being fumbled/thrown (seconds).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Football|Config", meta = (ClampMin = "0.0"))
    float PickupCooldownSeconds = 0.5f;

public:
    // The character currently holding the ball, null if the ball is loose on the field.
    UPROPERTY(BlueprintReadOnly, Category = "Football|State")
    ACharacter* CarryingCharacter = nullptr;

    UFUNCTION()
    void OnPickupSphereBeginOverlap(
        UPrimitiveComponent* OverlappedComponent,
        AActor* OtherActor,
        UPrimitiveComponent* OtherComp,
        int32 OtherBodyIndex,
        bool bFromSweep,
        const FHitResult& SweepResult
    );

    // Attaches the ball to a character's carry socket and disables physics/collision response for carrying.
    UFUNCTION(BlueprintCallable, Category = "Football")
    void AttachToCarrier(ACharacter* NewCarrier);

    // Detaches the ball, re-enables physics, and drops it at the current world location (fumble/throw/tackle).
    UFUNCTION(BlueprintCallable, Category = "Football")
    void DropBall(FVector LaunchVelocity = FVector::ZeroVector);

    // True while the ball cannot be picked up (post-drop cooldown).
    UPROPERTY(BlueprintReadOnly, Category = "Football|State")
    bool bPickupOnCooldown = false;

private:
    FTimerHandle CooldownTimerHandle;
    void ClearPickupCooldown();
};