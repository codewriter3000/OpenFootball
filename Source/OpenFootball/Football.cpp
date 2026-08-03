// Football.cpp

#include "Football.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SphereComponent.h"
#include "GameFramework/Character.h"
#include "TimerManager.h"

AFootball::AFootball()
{
    PrimaryActorTick.bCanEverTick = false;

    BallMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("BallMesh"));
    RootComponent = BallMesh;
    BallMesh->SetSimulatePhysics(true);
    BallMesh->SetCollisionProfileName(TEXT("PhysicsActor"));

    PickupSphere = CreateDefaultSubobject<USphereComponent>(TEXT("PickupSphere"));
    PickupSphere->SetupAttachment(RootComponent);
    PickupSphere->SetSphereRadius(45.f);
    PickupSphere->SetCollisionProfileName(TEXT("OverlapAllDynamic"));
}

void AFootball::BeginPlay()
{
    Super::BeginPlay();
    PickupSphere->OnComponentBeginOverlap.AddDynamic(this, &AFootball::OnPickupSphereBeginOverlap);
}

void AFootball::OnPickupSphereBeginOverlap(
    UPrimitiveComponent* OverlappedComponent,
    AActor* OtherActor,
    UPrimitiveComponent* OtherComp,
    int32 OtherBodyIndex,
    bool bFromSweep,
    const FHitResult& SweepResult)
{
    if (bPickupOnCooldown || CarryingCharacter != nullptr)
    {
        return;
    }

    ACharacter* OverlappingCharacter = Cast<ACharacter>(OtherActor);
    if (!OverlappingCharacter)
    {
        return;
    }

    if (!RequiredCarrierTag.IsNone() && !OverlappingCharacter->ActorHasTag(RequiredCarrierTag))
    {
        return;
    }

    AttachToCarrier(OverlappingCharacter);
}

void AFootball::AttachToCarrier(ACharacter* NewCarrier)
{
    if (!NewCarrier)
    {
        return;
    }

    CarryingCharacter = NewCarrier;

    BallMesh->SetSimulatePhysics(false);
    BallMesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    AttachToComponent(
        NewCarrier->GetMesh(),
        FAttachmentTransformRules::SnapToTargetIncludingScale,
        CarrySocketName
    );
}

void AFootball::DropBall(FVector LaunchVelocity)
{
    if (!CarryingCharacter)
    {
        return;
    }

    CarryingCharacter = nullptr;

    DetachFromActor(FDetachmentTransformRules::KeepWorldTransform);

    BallMesh->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
    BallMesh->SetSimulatePhysics(true);

    if (!LaunchVelocity.IsZero())
    {
        BallMesh->SetPhysicsLinearVelocity(LaunchVelocity);
    }

    bPickupOnCooldown = true;
    GetWorldTimerManager().SetTimer(
        CooldownTimerHandle,
        this,
        &AFootball::ClearPickupCooldown,
        PickupCooldownSeconds,
        false
    );
}

void AFootball::ClearPickupCooldown()
{
    bPickupOnCooldown = false;
}