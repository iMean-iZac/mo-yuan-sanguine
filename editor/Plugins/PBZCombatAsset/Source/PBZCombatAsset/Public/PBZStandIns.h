// pak-2b stand-ins of the game's weapon config classes, written from the UE4SS header dump (pak-2a,
// findings docs/findings/pak-2a-weapon-config-class.md). They exist only so the editor can save our config
// asset with the game's field ORDER and TYPES: the game reads our asset with its own real classes, field by
// field, so names do not matter but order and types do. Functions, the ICharacterWeaponConfig interface and
// every field of the small stand-in classes are left out: they hold no data our config saves.
// Never cooked into the mod's pak (chunk 1 holds only /Game/Mods/MoYuanSanguine/).
#pragma once

#include "CoreMinimal.h"
#include "Abilities/GameplayAbility.h"
#include "Animation/AnimInstance.h"
#include "Engine/DataAsset.h"
#include "Engine/SkeletalMesh.h"
#include "GameFramework/InputDeviceProperties.h"
#include "GameplayEffect.h"
#include "GameplayEffectTypes.h"
#include "GameplayTagContainer.h"
#include "InputAction.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "NiagaraSystem.h"
#include "PBZStandIns.generated.h"

// ---- Small stand-ins: only their class matters, for the editor (no fields). ----

/** Stand-in of /Script/PBZCombatAsset.WeaponSoftCollisionConfig (real fields left out). */
UCLASS(Blueprintable)
class PBZCOMBATASSET_API UWeaponSoftCollisionConfig : public UPrimaryDataAsset
{
	GENERATED_BODY()
};

/** Stand-in of /Script/SGameInputSystem.InputActionBinding (real module and fields left out). */
UCLASS(Blueprintable)
class PBZCOMBATASSET_API UInputActionBinding : public UPrimaryDataAsset
{
	GENERATED_BODY()
};

/** Stand-in of the Wwise class /Script/AkAudio.AkAudioEvent (real module and fields left out). */
UCLASS(Blueprintable)
class PBZCOMBATASSET_API UAkAudioEvent : public UPrimaryDataAsset
{
	GENERATED_BODY()
};

/** Stand-in of /Script/PBZCombatAsset.GA_HeiMoShang_RebornPassive. Its path matters: our config stores this
 *  native class itself (Equip Passive Abilities). Real parent USGameGameplayAbility left out. */
UCLASS()
class PBZCOMBATASSET_API UGA_HeiMoShang_RebornPassive : public UGameplayAbility
{
	GENERATED_BODY()
};

// ---- Structs, fields in the game's order (CXX dump offsets). ----

/** Game enum EBulletFactionTarget (module SGameExecution). */
UENUM(BlueprintType)
enum class EBulletFactionTarget : uint8
{
	Enemy,
	Ally,
	Both,
	None,
};

/** Game struct FExecutionCondition (module SGameExecution), size 0x108. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FExecutionCondition
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag ExecutionType;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag ExecutionVolume;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag ExcludedVolume;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer ExecutorRequiredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer ExecutorIgnoredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer TargetRequiredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer TargetIgnoredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagQuery TargetTagQuery;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer TargetWidgetHiddenTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") EBulletFactionTarget FactionTarget = EBulletFactionTarget::Enemy;
};

/** Game struct FExecutionConditionEntry (module SGameExecution), size 0x110. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FExecutionConditionEntry
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName Channel;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FExecutionCondition Condition;
};

/** Game struct FPBZWeaponExecutionCondition (module PBZCombatAsset), size 0x118. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FPBZWeaponExecutionCondition
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName Channel;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool bRequiresEquippedWeapon = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FExecutionCondition Condition;
};

/** Game struct FPBZExecutionAnimEntry (module PBZCombatAsset), size 0xB0. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FPBZExecutionAnimEntry
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName Channel;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag ExecutionType;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TSubclassOf<UGameplayAbility> ExecutionAbility;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TSubclassOf<UGameplayAbility> ExecutedAbility;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer ExecutorRequiredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer ExecutorIgnoredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer TargetRequiredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer TargetIgnoredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool bRequiresNavigation = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool bRequiresEquippedWeapon = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag ContinuousExecutionTargetingType;
};

/** Game struct FAbilityBreakEndureLevel (module PBZCombatAsset), size 0x50. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FAbilityBreakEndureLevel
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTag AbilityTag;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer CharacterRequiredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer CharacterIgnoredTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") int32 Level = 0;
};

/** Game struct FWeaponDisplayData (module SGameCombatSystem), size 0x28. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FWeaponDisplayData
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TSubclassOf<AActor> WeaponClass;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName UnarmedSocket;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ArmedSocket;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ScabbardSocket;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TObjectPtr<USkeletalMesh> ScabbardMesh;
};

// The next six are Blueprint structs in the game (/PBZCombatAsset/Prototypes/Config/...). Their real field
// names carry a code suffix (FromAvatar_27_2709...), which a stand-in cannot copy: same order and types only.

/** Game Blueprint struct F_NiagaraParameter_Bool, size 0x9. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FF_NiagaraParameter_Bool
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ParamName;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool ParamVal = false;
};

/** Game Blueprint struct F_NiagaraParameter_Float, size 0x10. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FF_NiagaraParameter_Float
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ParamName;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") double ParamVal = 0.0;
};

/** Game Blueprint struct F_NiagaraParameter_Vector, size 0x20. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FF_NiagaraParameter_Vector
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ParamName;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FVector ParamVal = FVector::ZeroVector;
};

/** Game Blueprint struct F_NiagaraParameter_Color, size 0x18. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FF_NiagaraParameter_Color
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName ParamName;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FLinearColor ParamVal = FLinearColor(ForceInit);
};

/** Game Blueprint struct WeaponTagRequirementSoundData, size 0xA0. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FWeaponTagRequirementSoundData
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool FromAvatar = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") int32 WeaponIndex = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TObjectPtr<UAkAudioEvent> Sound;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") double Offset = 0.0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagRequirements TagRequirements;
};

/** Game Blueprint struct WeaponTagRequirementTrailData, size 0xF8. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FWeaponTagRequirementTrailData
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool OnWeapon = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") int32 WeaponIndex = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName Slot;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TObjectPtr<UNiagaraSystem> Particle;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FVector Scale = FVector::ZeroVector;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Bool> NSParamBool;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Float> NSParamFloat;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Vector> NSParamVector;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Color> NSParamColor;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagRequirements TagRequirements;
};

/** Game Blueprint struct WeaponSoundData, size 0x28. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FWeaponSoundData
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool FromAvatar = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") int32 WeaponIndex = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TObjectPtr<UAkAudioEvent> Sound;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") double Offset = 0.0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FWeaponTagRequirementSoundData> TagRequirementTrails;
};

/** Game Blueprint struct WeaponTrailData, size 0x80. */
USTRUCT(BlueprintType)
struct PBZCOMBATASSET_API FWeaponTrailData
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool OnWeapon = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") int32 WeaponIndex = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FName Slot;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TObjectPtr<UNiagaraSystem> Particle;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FVector Scale = FVector::ZeroVector;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Bool> NSParamBool;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Float> NSParamFloat;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Vector> NSParamVector;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FF_NiagaraParameter_Color> NSParamColor;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FWeaponTagRequirementTrailData> TagRequirementTrails;
};

// ---- The config classes. ----

/** Stand-in of /Script/PBZCombatAsset.PBZ_WeaponConfigBase: the 7 fields in the game's order, same defaults. */
UCLASS(Abstract, Blueprintable)
class PBZCOMBATASSET_API UPBZ_WeaponConfigBase : public UPrimaryDataAsset
{
	GENERATED_BODY()

public:
	UPBZ_WeaponConfigBase();

private:
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ", meta = (AllowPrivateAccess = true))
	TObjectPtr<UWeaponSoftCollisionConfig> SoftCollisionConfig;

public:
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FPBZExecutionAnimEntry> ExecutionAnims;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FPBZWeaponExecutionCondition> WeaponExecutionConditions;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FExecutionConditionEntry> ExecutionConditions;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TSubclassOf<UInputDeviceProperty> TriggerDeviceProperty;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") float QualityMultiplier;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") float ShachiQualityMultiplier;
};

/**
 * The 25 variables of the game's Blueprint class PBZ_MainWeaponConfig, in its order (CXX dump offsets
 * 0x80 to 0x3B8), declared in C++ so order and types are exact. Our stand-in Blueprint PBZ_MainWeaponConfig
 * (made by editor/Python/make_config.py) has this class as parent and no variables of its own. Names have no
 * spaces here (the game's have): names do not matter to the game, order and types do.
 * Defaults are zero or empty until pak-2b dumps the game's own defaults.
 */
UCLASS(Blueprintable)
class PBZCOMBATASSET_API UMYS_MainWeaponConfigFields : public UPBZ_WeaponConfigBase
{
	GENERATED_BODY()

public:
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer WeaponEquipTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") FGameplayTagContainer WeaponOwningTags;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayEffect>> EquipEffects;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayEffect>> OwningEffects;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") double ChangeWeaponCooldown = 0.0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayAbility>> EquipAbilities;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayAbility>> OwningAbilities;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayAbility>> EquipPassiveAbilities;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayAbility>> OwningPassiveAbilities;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UGameplayAbility>> ChangeWeaponAbilities;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TSubclassOf<UGameplayAbility> ChangeArmedAbility;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FAbilityBreakEndureLevel> AbilityBreakEndureLevels;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<TSubclassOf<UAnimInstance>> LinkedAnimLayers;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FWeaponDisplayData> DisplayData;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TArray<FName> DeflectAttachSockets;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<FGameplayTag, FWeaponTrailData> Trails;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<FGameplayTag, FWeaponSoundData> Sounds;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<FGameplayTag, double> WeaponAttackMultipliers;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<FGameplayTag, double> WeaponAttackMultipliersNormalized;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<FGameplayTag, FGameplayTag> AttackTypeMapping;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<int32, FGameplayTag> DeflectAttackTypes;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<int32, FGameplayTag> DeflectMaterials;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool bUnarmShown = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") bool bUnequipShown = false;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "PBZ") TMap<TObjectPtr<UInputAction>, TObjectPtr<UInputActionBinding>> WeaponCombos;
};

/** Editor helpers for the Python scripts in editor/Python (Python calls them as unreal.MYS_PakTools.*). */
UCLASS()
class PBZCOMBATASSET_API UMYS_PakTools : public UBlueprintFunctionLibrary
{
	GENERATED_BODY()

public:
	/** Sets one field from Unreal's text form, as copy and paste in the Details panel does. False when the
	 *  field does not exist or the text does not fit it. */
	UFUNCTION(BlueprintCallable, Category = "MoYuanSanguine")
	static bool SetFieldFromText(UObject* Object, FName FieldName, const FString& Text);

	/** One field in Unreal's text form, defaults included, or an empty text when the field does not exist. */
	UFUNCTION(BlueprintCallable, Category = "MoYuanSanguine")
	static FString GetFieldText(UObject* Object, FName FieldName);

	/** True when the project knows this gameplay tag (Config/Tags/MoYuanSanguine.ini). */
	UFUNCTION(BlueprintCallable, Category = "MoYuanSanguine")
	static bool IsTagKnown(FName TagName);
};
