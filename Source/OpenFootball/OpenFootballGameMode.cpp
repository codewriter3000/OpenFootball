// OpenFootballGameMode.cpp

#include "OpenFootballGameMode.h"
#include "PlayerSwitchController.h"

AOpenFootballGameMode::AOpenFootballGameMode()
{
    PrimaryActorTick.bCanEverTick = true;

    // Fixes "Couldn't spawn player controller of class NULL" -
    // PlayerControllerClass MUST point at your custom controller, not stay default.
    PlayerControllerClass = APlayerSwitchController::StaticClass();

    CurrentMatchState.Quarter = 1;
    CurrentMatchState.Seconds = OpenFootballMatchDefaults::QuarterLengthSeconds;
    CurrentMatchState.YardLine = OpenFootballMatchDefaults::KickoffYardLine;
    CurrentMatchState.Team1Points = 0;
    CurrentMatchState.Team2Points = 0;
}

void AOpenFootballGameMode::BeginPlay()
{
    Super::BeginPlay();
}

void AOpenFootballGameMode::Tick(float DeltaTime)
{
    Super::Tick(DeltaTime);

    if (!bClockRunning)
    {
        return;
    }

    ClockAccumulatedSeconds += DeltaTime;

    if (ClockAccumulatedSeconds >= 1.f)
    {
        ClockAccumulatedSeconds -= 1.f;
        CurrentMatchState.Seconds = FMath::Max(0, CurrentMatchState.Seconds - 1);

        if (CurrentMatchState.Seconds == 0)
        {
            StopClock();
            AdvanceQuarter();
        }
    }
}

void AOpenFootballGameMode::AddPoints(int32 TeamNumber, int32 Points)
{
    if (TeamNumber == 1)
    {
        CurrentMatchState.Team1Points += Points;
    }
    else if (TeamNumber == 2)
    {
        CurrentMatchState.Team2Points += Points;
    }
}

void AOpenFootballGameMode::SetYardLine(int32 NewYardLine)
{
    CurrentMatchState.YardLine = FMath::Clamp(NewYardLine, 0, OpenFootballMatchDefaults::FieldLengthYards);
}

void AOpenFootballGameMode::AdvanceQuarter()
{
    if (CurrentMatchState.Quarter < OpenFootballMatchDefaults::TotalQuarters)
    {
        CurrentMatchState.Quarter += 1;
        ResetClockForNewQuarter();
    }
}

void AOpenFootballGameMode::ResetClockForNewQuarter()
{
    CurrentMatchState.Seconds = OpenFootballMatchDefaults::QuarterLengthSeconds;
}

void AOpenFootballGameMode::StartClock()
{
    bClockRunning = true;
}

void AOpenFootballGameMode::StopClock()
{
    bClockRunning = false;
}