// OpenFootballCharacter.cpp

#include "OpenFootballCharacter.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "EnhancedInputSubsystems.h"
#include "EnhancedInputComponent.h"
#include "InputAction.h"
#include "InputMappingContext.h"
#include "InputActionValue.h"

AOpenFootballCharacter::AOpenFootballCharacter()
{
    PrimaryActorTick.bCanEverTick = true;

    bUseControllerRotationYaw = false;
    bUseControllerRotationPitch = false;
    bUseControllerRotationRoll = false;

    GetCharacterMovement()->bOrientRotationToMovement = true;
    GetCharacterMovement()->RotationRate = FRotator(0.f, 540.f, 0.f);
    GetCharacterMovement()->MaxWalkSpeed = RunSpeed;

    // NOTE: bConstrainToPlane locks movement to a single 2D plane (useful for strict
    // top-down games) but can silently block normal ground movement if the plane
    // normal isn't configured correctly. Left disabled here since this is a
    // standard 3D ground character, not a constrained-plane game.
    GetCharacterMovement()->bConstrainToPlane = false;

    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->TargetArmLength = 500.f;
    CameraBoom->bUsePawnControlRotation = true;

    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
    FollowCamera->bUsePawnControlRotation = false;
}

void AOpenFootballCharacter::BeginPlay()
{
    Super::BeginPlay();
    // Deliberately NOT adding the mapping context here. If this character is
    // placed in the level and possessed later (e.g. by PlayerSwitchController),
    // BeginPlay can run before any Controller exists on this pawn, meaning
    // GetController() would be null and the mapping context would silently
    // never get added. PossessedBy() below is the correct, possession-safe hook.
}

void AOpenFootballCharacter::PossessedBy(AController* NewController)
{
    Super::PossessedBy(NewController);
    AddThisCharactersMappingContext();
}

void AOpenFootballCharacter::UnPossessed()
{
    RemoveThisCharactersMappingContext();
    Super::UnPossessed();
}

void AOpenFootballCharacter::AddThisCharactersMappingContext()
{
    if (APlayerController* PC = Cast<APlayerController>(GetController()))
    {
        if (ULocalPlayer* LocalPlayer = PC->GetLocalPlayer())
        {
            if (UEnhancedInputLocalPlayerSubsystem* Subsystem =
                LocalPlayer->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>())
            {
                if (MovementMappingContext)
                {
                    Subsystem->AddMappingContext(MovementMappingContext, MappingContextPriority);
                }
            }
        }
    }
}

void AOpenFootballCharacter::RemoveThisCharactersMappingContext()
{
    if (APlayerController* PC = Cast<APlayerController>(GetController()))
    {
        if (ULocalPlayer* LocalPlayer = PC->GetLocalPlayer())
        {
            if (UEnhancedInputLocalPlayerSubsystem* Subsystem =
                LocalPlayer->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>())
            {
                if (MovementMappingContext)
                {
                    Subsystem->RemoveMappingContext(MovementMappingContext);
                }
            }
        }
    }
}

void AOpenFootballCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);

    if (UEnhancedInputComponent* EnhancedInput = Cast<UEnhancedInputComponent>(PlayerInputComponent))
    {
        if (MoveAction)
        {
            EnhancedInput->BindAction(
                MoveAction,
                ETriggerEvent::Triggered,
                this,
                &AOpenFootballCharacter::HandleMoveInput
            );
        }

        if (LookAction)
        {
            EnhancedInput->BindAction(
                LookAction,
                ETriggerEvent::Triggered,
                this,
                &AOpenFootballCharacter::HandleLookInput
            );
        }
    }
}

void AOpenFootballCharacter::HandleMoveInput(const FInputActionValue& Value)
{
    const FVector2D MoveVector = Value.Get<FVector2D>();

    if (Controller)
    {
        const FRotator ControlRotation = Controller->GetControlRotation();
        const FRotator YawRotation(0.f, ControlRotation.Yaw, 0.f);

        const FVector ForwardDirection = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::X);
        const FVector RightDirection = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::Y);

        AddMovementInput(ForwardDirection, MoveVector.Y);
        AddMovementInput(RightDirection, MoveVector.X);
    }
}

void AOpenFootballCharacter::HandleLookInput(const FInputActionValue& Value)
{
    const FVector2D LookVector = Value.Get<FVector2D>();

    if (Controller)
    {
        AddControllerYawInput(LookVector.X);
        AddControllerPitchInput(LookVector.Y);
    }
}