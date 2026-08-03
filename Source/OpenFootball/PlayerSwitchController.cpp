#include "PlayerSwitchController.h"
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

    RefreshControllablePlayers();

    if (ControllablePlayers.Num() > 0)
    {
        PossessPlayerAtIndex(0);
    }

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

    // Clean up a null entry if the previously possessed actor was destroyed.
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
}

void APlayerSwitchController::HandleSwitchPlayerInput()
{
    SwitchToNextPlayer();
}