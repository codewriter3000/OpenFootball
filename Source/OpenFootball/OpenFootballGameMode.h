// OpenFootballGameMode.h
// Custom GameMode storing core match state (quarter, clock, ball spot, score)
// mirroring the Python GameState dataclass. Also wires PlayerControllerClass
// to PlayerSwitchController so player switching actually works in PIE.

#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "OpenFootballGameMode.generated.h"

// ---------- CONFIGURABLE MATCH CONSTANTS ----------
// Mirrors QUARTER_LENGTH / KICKOFF_YARDLINE from the Python prototype.
namespace OpenFootballMatchDefaults
{
    constexpr int32 QuarterLengthSeconds = 900; // 15 minutes per quarter
    constexpr int32 KickoffYardLine = 35;       // standard kickoff spot
    constexpr int32 TotalQuarters = 4;
    constexpr int32 FieldLengthYards = 100;
}

// Mirrors the Python @dataclass GameState 1:1, exposed to Blueprint for UI binding.
// Named FMatchState (not FGameState) since "GameState" collides with Engine's own
// AGameState class in UHT's reflection system.
USTRUCT(BlueprintType)
struct FMatchState
{
    GENERATED_BODY()

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    int32 Quarter = 1;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    int32 Seconds = OpenFootballMatchDefaults::QuarterLengthSeconds;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    int32 YardLine = OpenFootballMatchDefaults::KickoffYardLine;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    int32 Team1Points = 0;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    int32 Team2Points = 0;
};

UCLASS()
class OPENFOOTBALL_API AOpenFootballGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    AOpenFootballGameMode();

protected:
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaTime) override;

public:
    // Single source of truth for match state, equivalent to the Python GameState instance.
    // Named CurrentMatchState (not GameState) since AGameModeBase already has a
    // "GameState" member internally - reusing the name would shadow it.
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    FMatchState CurrentMatchState;

    // Whether the game clock is currently counting down (paused during dead-ball/presnap).
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "MatchState")
    bool bClockRunning = false;

    // ---------- PUBLIC API (equivalent of Python methods you'd add to GameState) ----------

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void AddPoints(int32 TeamNumber, int32 Points);

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void SetYardLine(int32 NewYardLine);

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void AdvanceQuarter();

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void ResetClockForNewQuarter();

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void StartClock();

    UFUNCTION(BlueprintCallable, Category = "MatchState")
    void StopClock();

    UFUNCTION(BlueprintPure, Category = "MatchState")
    FMatchState GetCurrentMatchState() const { return CurrentMatchState; }

private:
    // Moved out of Tick() - a function-local static would be shared across every
    // instance of this class, which breaks multi-client PIE testing.
    float ClockAccumulatedSeconds = 0.f;
};