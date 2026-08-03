// Copyright Epic Games, Inc. All Rights Reserved.

using UnrealBuildTool;

public class OpenFootball : ModuleRules
{
	public OpenFootball(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;

		PublicDependencyModuleNames.AddRange(new string[] {
			"Core",
			"CoreUObject",
			"Engine",
			"InputCore",
			"EnhancedInput",
			"AIModule",
			"StateTreeModule",
			"GameplayStateTreeModule",
			"UMG",
			"Slate"
		});

		PrivateDependencyModuleNames.AddRange(new string[] { });

		PublicIncludePaths.AddRange(new string[] {
			"OpenFootball",
			"OpenFootball/Variant_Platforming",
			"OpenFootball/Variant_Platforming/Animation",
			"OpenFootball/Variant_Combat",
			"OpenFootball/Variant_Combat/AI",
			"OpenFootball/Variant_Combat/Animation",
			"OpenFootball/Variant_Combat/Gameplay",
			"OpenFootball/Variant_Combat/Interfaces",
			"OpenFootball/Variant_Combat/UI",
			"OpenFootball/Variant_SideScrolling",
			"OpenFootball/Variant_SideScrolling/AI",
			"OpenFootball/Variant_SideScrolling/Gameplay",
			"OpenFootball/Variant_SideScrolling/Interfaces",
			"OpenFootball/Variant_SideScrolling/UI"
		});

		// Uncomment if you are using Slate UI
		// PrivateDependencyModuleNames.AddRange(new string[] { "Slate", "SlateCore" });

		// Uncomment if you are using online features
		// PrivateDependencyModuleNames.Add("OnlineSubsystem");

		// To include OnlineSubsystemSteam, add it to the plugins section in your uproject file with the Enabled attribute set to true
	}
}
