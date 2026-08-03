#include "MainCameraPawn.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/PlayerController.h"
#include "Engine/World.h"

AMainCameraPawn::AMainCameraPawn()
{
    PrimaryActorTick.bCanEverTick = true;

    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("SceneRoot"));
    RootComponent = SceneRoot;

    SpringArm = CreateDefaultSubobject<USpringArmComponent>(TEXT("SpringArm"));
    SpringArm->SetupAttachment(RootComponent);
    SpringArm->TargetArmLength = 0.f;
    SpringArm->bDoCollisionTest = false;
    SpringArm->bEnableCameraLag = false; // we handle lag ourselves along the 1D axis

    Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
    Camera->SetupAttachment(SpringArm);
    Camera->bAutoActivate = true;

    // This pawn IS the player's main view - auto possess and become the view target.
    AutoPossessPlayer = EAutoReceiveInput::Player0;
    bFindCameraComponentWhenViewTarget = true;
}

void AMainCameraPawn::BeginPlay()
{
    Super::BeginPlay();
    ApplyTransformForYard(CurrentYardPosition);

    if (UWorld* World = GetWorld())
    {
        if (APlayerController* PC = World->GetFirstPlayerController())
        {
            PC->SetViewTarget(this);
        }
    }
}

FVector AMainCameraPawn::GetFieldAxisVector() const
{
    return (FieldAxis == EFieldAxis::X) ? FVector(1.f, 0.f, 0.f) : FVector(0.f, 1.f, 0.f);
}

float AMainCameraPawn::GetTrackedActorYardPosition() const
{
    if (!TrackedActor)
    {
        return CurrentYardPosition;
    }
    const FVector Relative = TrackedActor->GetActorLocation() - FieldOriginWorldLocation;
    const float Yard = FVector::DotProduct(Relative, GetFieldAxisVector()) / UnrealUnitsPerYard;
    return FMath::Clamp(Yard, 0.f, FieldLengthYards);
}

float AMainCameraPawn::GetCurrentInterpSpeed() const
{
    switch (CameraMode)
    {
        case EFieldCameraMode::BehindOffense: return BehindOffenseInterpSpeed;
        case EFieldCameraMode::Broadcast:      return BroadcastInterpSpeed;
        default:                                return PresnapInterpSpeed;
    }
}

float AMainCameraPawn::GetCurrentTargetFOV() const
{
    switch (CameraMode)
    {
        case EFieldCameraMode::BehindOffense: return BehindOffenseFOV;
        case EFieldCameraMode::Broadcast:      return BroadcastFOV;
        default:                                return PresnapFOV;
    }
}

void AMainCameraPawn::ApplyTransformForYard(float YardPosition)
{
    const FVector AxisDir = GetFieldAxisVector();

    // Pull the rig back behind the line of scrimmage along the SAME axis (still strictly 1D).
    const float RigYard = FMath::Clamp(YardPosition - PullBackYards, 0.f, FieldLengthYards);
    const float RigDistance = RigYard * UnrealUnitsPerYard;

    const FVector RigLocation = FieldOriginWorldLocation
        + (AxisDir * RigDistance)
        + FVector(0.f, 0.f, CameraHeight)
        + (AxisDir.RotateAngleAxis(90.f, FVector::UpVector) * LateralOffset);

    SetActorLocation(RigLocation);

    // Look forward down the field axis toward the tracked play, angled down slightly.
    FRotator LookRotation = AxisDir.Rotation();
    LookRotation.Pitch = LookDownPitchDegrees;
    SetActorRotation(LookRotation);

    Camera->SetFieldOfView(GetCurrentTargetFOV());
}

void AMainCameraPawn::SnapToLineOfScrimmage(float LineOfScrimmageYard)
{
    CurrentYardPosition = FMath::Clamp(LineOfScrimmageYard, 0.f, FieldLengthYards);
    ApplyTransformForYard(CurrentYardPosition);
}

void AMainCameraPawn::BeginLivePlay()
{
    CameraMode = EFieldCameraMode::BehindOffense;
}

void AMainCameraPawn::EndPlay_ResetToPresnap()
{
    CameraMode = EFieldCameraMode::Presnap;
}

void AMainCameraPawn::Tick(float DeltaTime)
{
    Super::Tick(DeltaTime);

    // Once ball is clearly moving downfield during live play, switch to wider broadcast follow.
    if (CameraMode == EFieldCameraMode::BehindOffense && TrackedActor)
    {
        const float TrackedYard = GetTrackedActorYardPosition();
        if (FMath::Abs(TrackedYard - CurrentYardPosition) > 8.f)
        {
            CameraMode = EFieldCameraMode::Broadcast;
        }
    }

    const float TargetYard = GetTrackedActorYardPosition();
    const float InterpSpeed = GetCurrentInterpSpeed();

    CurrentYardPosition = FMath::FInterpTo(CurrentYardPosition, TargetYard, DeltaTime, InterpSpeed);

    ApplyTransformForYard(CurrentYardPosition);

    // Smoothly blend FOV toward the current mode's target every tick as well.
    const float CurrentFOV = Camera->FieldOfView;
    const float TargetFOV = GetCurrentTargetFOV();
    Camera->SetFieldOfView(FMath::FInterpTo(CurrentFOV, TargetFOV, DeltaTime, 4.f));
}