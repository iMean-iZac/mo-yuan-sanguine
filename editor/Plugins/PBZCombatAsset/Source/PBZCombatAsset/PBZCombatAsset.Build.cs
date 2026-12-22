// Stand-ins of the game's PBZCombatAsset module (pak-2b). Engine modules only: no game code.
using UnrealBuildTool;

public class PBZCombatAsset : ModuleRules
{
	public PBZCombatAsset(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PublicDependencyModuleNames.AddRange(new string[]
		{
			"Core", "CoreUObject", "Engine", "GameplayTags", "GameplayTasks", "GameplayAbilities", "EnhancedInput", "Niagara"
		});
	}
}
