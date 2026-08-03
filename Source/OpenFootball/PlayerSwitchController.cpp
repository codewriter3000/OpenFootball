// PlayerSwitchController.cpp

#include "PlayerSwitchController.h"
#include "MainCameraPawn.h"
#include "GameFramework/Character.h"
#include "Kismet/GameplayStatics.h"
#include "EnhancedInputSubsystems.h"
#include "EnhancedInputComponent.h"
#include "InputAction.h"
#include "InputMappingContext.h"

APlayerSwitchController::APlayerSwitchController()
{
}

void APlayerSwitchController::BeginPlay()
{
    Super::BeginPlay();

    if (bAutoFindMainCameraPawn)
    {
        FindMainCameraPawnInLevel();
    }

    RefreshControllablePlayers();

    if (ControllablePlayers.Num() > 0)
    {
        PossessPlayerAtIndex(0);
    }

    ApplyCameraViewTarget();

    if (ULocalPlayer* LocalPlayer = GetLocalPlayer())
    {
        if (UEnhancedInputLocalPlayerSubsystem* Subsystem =
            LocalPlayer->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>())
        {
            if (SwitchMappingContext)
            {
                Subsystem->AddMappingContext(SwitchMappingContext, MappingContextPriority);
            }
        }
    }
}

void APlayerSwitchController::FindMainCameraPawnInLevel()
{
    TArray<AActor*> FoundCameraPawns;
    UGameplayStatics::GetAllActorsOfClass(GetWorld(), AMainCameraPawn::StaticClass(), FoundCameraPawns);

    if (FoundCameraPawns.Num() > 0)
    {
        MainCameraPawn = Cast<AMainCameraPawn>(FoundCameraPawns[0]);
    }

    if (FoundCameraPawns.Num() > 1)
    {
        UE_LOG(LogTemp, Warning,
            TEXT("PlayerSwitchController found %d AMainCameraPawn instances in the level - using the first one found. Consider removing extras."),
            FoundCameraPawns.Num());
    }

    if (!MainCameraPawn)
    {
        UE_LOG(LogTemp, Warning,
            TEXT("PlayerSwitchController could not find any AMainCameraPawn in the level. Camera will fall back to the possessed character's own camera."));
    }
}

void APlayerSwitchController::SetMainCameraPawn(AMainCameraPawn* NewCameraPawn)
{
    MainCameraPawn = NewCameraPawn;
    ApplyCameraViewTarget();
}

void APlayerSwitchController::SetupInputComponent()
{
    Super::SetupInputComponent();

    if (UEnhancedInputComponent* EnhancedInput = Cast<UEnhancedInputComponent>(InputComponent))
    {
        if (SwitchPlayerAction)
        {
            EnhancedInput->BindAction(
                SwitchPlayerAction,
                ETriggerEvent::Started,
                this,
                &APlayerSwitchController::HandleSwitchPlayerInput
            );
        }
    }
}

void APlayerSwitchController::RefreshControllablePlayers()
{
    ControllablePlayers.Empty();

    TArray<AActor*> FoundActors;
    UGameplayStatics::GetAllActorsWithTag(GetWorld(), PlayerActorTag, FoundActors);

    for (AActor* Actor : FoundActors)
    {
        if (ACharacter* Character = Cast<ACharacter>(Actor))
        {
            ControllablePlayers.Add(Character);
        }
    }
}

void APlayerSwitchController::SwitchToNextPlayer()
{
    if (ControllablePlayers.Num() == 0)
    {
        return;
    }

    const int32 NextIndex = (CurrentPlayerIndex + 1) % ControllablePlayers.Num();
    PossessPlayerAtIndex(NextIndex);
}

void APlayerSwitchController::PossessPlayerAtIndex(int32 Index)
{
    if (!ControllablePlayers.IsValidIndex(Index))
    {
        return;
    }

    ACharacter* TargetCharacter = ControllablePlayers[Index];
    if (!TargetCharacter)
    {
        return;
    }

    if (ControllablePlayers.IsValidIndex(CurrentPlayerIndex))
    {
        ACharacter* PreviousCharacter = ControllablePlayers[CurrentPlayerIndex];
        if (PreviousCharacter && GetPawn() == PreviousCharacter)
        {
            UnPossess();
        }
    }

    Possess(TargetCharacter);
    CurrentPlayerIndex = Index;

    ApplyCameraViewTarget();

    if (bAutoTrackPossessedCharacter && MainCameraPawn)
    {
        MainCameraPawn->TrackedActor = TargetCharacter;
    }
}

void APlayerSwitchController::ApplyCameraViewTarget()
{
    if (MainCameraPawn)
    {
        SetViewTarget(MainCameraPawn);
    }
}

void APlayerSwitchController::HandleSwitchPlayerInput()
{
    SwitchToNextPlayer();
}