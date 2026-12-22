# Findings pak-2a: The weapon config class and the PrlgS values

**Stage:** [pak-2 Weapon config in our pak](../stages/pak-2-weapon-config-pak.md), sub-stage pak-2a · **Date:** 2026-12-22 · **Build:** `1.0.0+stage-pak-2a.r1` · **Game:** UE 5.7.4 (`5.7.4-304629+d7d6573d27c0`) · **UE4SS:** 4.0.0 · **Done by:** iMean-iZac (dumps), me (reading)

## What was sent

| Case | What | Result |
| :--- | :--- | :--- |
| D-1 Class dump | UE4SS GUI → Dumpers → ***Generate UHT Compatible Headers*** and ***Dump CXX Headers***, zipped | ***Pass.*** 38,441 files: `UHTHeaderDump` (365 modules) and `CXXHeaderDump` (2,324 headers). |
| D-2 Value dump | pak-2a build, Manual save, Probe key+F8 | ***Pass.*** `config dump written · 33 fields · ...Weapon_Hun_HeiMoShang_Prologue.dump.json` at 14:27:56; file received; no crash, no `[error]` line. |

- The watch-log text holds two earlier game starts on the pak-1 r2 build (14:07 and 14:10, `pak test asset found`, same as pak-1 run 2) and the pak-2a session from 14:27. The pak-2a session's `start` line is ***not in the paste*** (the watch window was opened after the game started). The dump file and its log line prove the pak-2a build ran.
- Anonymised log copy (Steam ID and install path replaced): `/mnt/project-files/mys-mod/stage-pak-2/pak-2a-watch-log.txt`. The value dump is copied beside it. ***Neither file goes in the repo*** (the raw log holds the Steam ID; the dump is a game read that pak-2c will copy under `editor/` when it needs it).

## F1 The native parent class is in module `PBZCombatAsset`

| Level | Class | Fields |
| :--- | :--- | :--- |
| The config's class | `BlueprintGeneratedClass /PBZCombatAsset/Prototypes/Config/PBZ_MainWeaponConfig.PBZ_MainWeaponConfig_C` | 25 Blueprint variables |
| Native parent | `Class /Script/PBZCombatAsset.PBZ_WeaponConfigBase` (abstract, Blueprintable, also implements the interface `ICharacterWeaponConfig` from module `SGameCombatSystem`) | 7 |
| Engine | `PrimaryDataAsset` → `DataAsset` → `Object` | 1 (`NativeClass`, in `DataAsset`) |

- The pak-2 plan guessed module `ProjectPBZ`. ***Wrong guess:*** the native parent lives in module ***`PBZCombatAsset`***, the same name as the content root `/PBZCombatAsset/`. So the game ships a ***plugin named `PBZCombatAsset`*** that holds both C++ code and content.
- For our editor project this means ***one plugin named `PBZCombatAsset`*** with a code module of the same name (native stand-ins) and a content folder (Blueprint stand-ins). The pak-2b plan uses that.

## F2 The 33 fields, in the game's order

The ***order and the types*** are what a stand-in must copy: the game reads our asset with its own class, field by field. Offsets come from `CXXHeaderDump/PBZ_MainWeaponConfig.hpp` and `PBZCombatAsset.hpp`.

| # | Field | Type | Owner | PrlgS value |
| :--- | :--- | :--- | :--- | :--- |
| 1 | NativeClass | `TSubclassOf<UDataAsset>` | DataAsset | the class itself (set by the engine) |
| 2 | SoftCollisionConfig | `UWeaponSoftCollisionConfig*` | PBZ_WeaponConfigBase | `WSC_Hun_General_SingleHanded` |
| 3 | ExecutionAnims | `TArray<FPBZExecutionAnimEntry>` | PBZ_WeaponConfigBase | 3 entries (6 abilities) |
| 4 | WeaponExecutionConditions | `TArray<FPBZWeaponExecutionCondition>` | PBZ_WeaponConfigBase | empty |
| 5 | ExecutionConditions | `TArray<FExecutionConditionEntry>` | PBZ_WeaponConfigBase | empty |
| 6 | TriggerDeviceProperty | `TSubclassOf<UInputDeviceProperty>` | PBZ_WeaponConfigBase | `DP_Resistance_HasBullet_Ultimate_C` |
| 7 | QualityMultiplier | `float` | PBZ_WeaponConfigBase | 1.0 |
| 8 | ShachiQualityMultiplier | `float` | PBZ_WeaponConfigBase | 1.0 |
| 9 | Weapon Equip Tags | `FGameplayTagContainer` | Blueprint | `Weapon.Type.HeiMoShang`, `Bullet.Tag.Feature.ShieldBreakLevel.Normal`, `Weapon.Type.Global.SingleHanded` |
| 10 | Weapon Owning Tags | `FGameplayTagContainer` | Blueprint | empty |
| 11 | Equip Effects | `TArray<TSubclassOf<UGameplayEffect>>` | Blueprint | empty |
| 12 | Owning Effects | `TArray<TSubclassOf<UGameplayEffect>>` | Blueprint | empty |
| 13 | Change Weapon Cooldown | `double` | Blueprint | 15 |
| 14 | Equip Abilities | `TArray<TSubclassOf<UGameplayAbility>>` | Blueprint | 44 abilities |
| 15 | Owning Abilities | same | Blueprint | empty |
| 16 | Equip Passive Abilities | same | Blueprint | 1: the native class `/Script/PBZCombatAsset.GA_HeiMoShang_RebornPassive` |
| 17 | Owning Passive Abilities | same | Blueprint | empty |
| 18 | Change Weapon Abilities | same | Blueprint | 4 abilities |
| 19 | Change Armed Ability | `TSubclassOf<UGameplayAbility>` | Blueprint | `GA_Hun_Tang_ChangeArmed_C` |
| 20 | Ability Break Endure Levels | `TArray<FAbilityBreakEndureLevel>` | Blueprint | empty |
| 21 | Linked Anim Layers | `TArray<TSubclassOf<UAnimInstance>>` | Blueprint | empty |
| 22 | Display Data | `TArray<FWeaponDisplayData>` | Blueprint | 1 entry (weapon actor, scabbard mesh, 3 sockets) |
| 23 | Deflect Attach Sockets | `TArray<FName>` | Blueprint | `hand_r` |
| 24 | Trails | `TMap<FGameplayTag, FWeaponTrailData>` | Blueprint | 5 entries, ***not read*** (see F5) |
| 25 | Sounds | `TMap<FGameplayTag, FWeaponSoundData>` | Blueprint | 5 entries, ***not read*** |
| 26 | Weapon Attack Multipliers | `TMap<FGameplayTag, double>` | Blueprint | PhysicalDamage 1.62, DeflectAngerDamage 0.0, AngerDamage 1.2 (tags read by the damage probe, F6) |
| 27 | Weapon Attack Multipliers Normalized | `TMap<FGameplayTag, double>` | Blueprint | same three values |
| 28 | Attack Type Mapping | `TMap<FGameplayTag, FGameplayTag>` | Blueprint | empty |
| 29 | Deflect Attack Types | `TMap<int32, FGameplayTag>` | Blueprint | 3 entries (keys -1, 1, 0), tags ***not read*** |
| 30 | Deflect Materials | `TMap<int32, FGameplayTag>` | Blueprint | 1 entry (key -1), tag ***not read*** |
| 31 | Unarm Shown | `bool` | Blueprint | true |
| 32 | Unequip Shown | `bool` | Blueprint | false |
| 33 | Weapon Combos | `TMap<UInputAction*, UInputActionBinding*>` | Blueprint | light attack → `AIM_Tang_LightAttack`, heavy attack → `AIM_HeiMoShang_HeavyAttack` |

- The Blueprint variable names have ***spaces*** (`Weapon Equip Tags`). The C++ constructor of the native parent sets `QualityMultiplier` and `ShachiQualityMultiplier` to 1.0 and the two pointers to none.
- The class also has 23 Blueprint functions (`GetEquipAbilities`, `GetWeaponAttackMultipliers`...). ***Functions hold no saved data***, so stand-ins leave them out.

## F3 The structs inside the fields

All their field types are engine types (gameplay tags, names, vectors, colours, class and object pointers), plus one game enum `EBulletFactionTarget`. ***No other game class is needed to declare them.***

| Struct | Where | Fields, in order | Holds data in PrlgS? |
| :--- | :--- | :--- | :--- |
| `FPBZExecutionAnimEntry` | PBZCombatAsset | Channel (name), ExecutionType (tag), ExecutionAbility, ExecutedAbility (ability classes), 4 tag containers (ExecutorRequired, ExecutorIgnored, TargetRequired, TargetIgnored), bRequiresNavigation, bRequiresEquippedWeapon, ContinuousExecutionTargetingType (tag) | yes, 3 |
| `FWeaponDisplayData` | SGameCombatSystem | WeaponClass (actor class), UnarmedSocket, ArmedSocket, ScabbardSocket (names), ScabbardMesh (skeletal mesh) | yes, 1 |
| `FAbilityBreakEndureLevel` | PBZCombatAsset | AbilityTag, 2 tag containers, Level (int) | no |
| `FPBZWeaponExecutionCondition` | PBZCombatAsset | Channel, bRequiresEquippedWeapon, Condition (`FExecutionCondition`) | no |
| `FExecutionConditionEntry` | SGameExecution | Channel, Condition (`FExecutionCondition`) | no |
| `FExecutionCondition` | SGameExecution | 3 tags, 4 tag containers, a tag query, a tag container, FactionTarget (enum) | no |
| `WeaponSoundData` (Blueprint struct) | `/PBZCombatAsset/Prototypes/Config/` | FromAvatar (bool), WeaponIndex (int), Sound (`UAkAudioEvent*`, a Wwise sound event), Offset (double), TagRequirementTrails (array of `WeaponTagRequirementSoundData`) | yes, 5 (values not read) |
| `WeaponTrailData` (Blueprint struct) | `/PBZCombatAsset/Prototypes/Config/` | OnWeapon (bool), WeaponIndex (int), Slot (name), Particle (`UNiagaraSystem*`), Scale (vector), 4 arrays of Niagara parameters (bool, float, vector, colour), TagRequirementTrails (array of `WeaponTagRequirementTrailData`) | yes, 5 (values not read) |

- Blueprint structs store their fields under names with a code suffix (`FromAvatar_27_2709...`). ***Our stand-ins cannot copy those names***, only the order and the types.

## F4 The config points at 64 assets, all of them script-friendly

| Kind | Count | Content root |
| :--- | :--- | :--- |
| Ability Blueprint classes (`LegoAbilityBlueprintGeneratedClass`) | 55 (44 equip, 4 change weapon, 1 change armed, 6 in ExecutionAnims) | `/PBZCombatAsset/` |
| Native ability class `GA_HeiMoShang_RebornPassive` | 1 | `/Script/PBZCombatAsset` |
| Weapon actor Blueprint `BP_Weapon_Hun_HeiMoShang_Prologue_C` | 1 | `/PBZCombatAsset/` |
| Device property Blueprint `DP_Resistance_HasBullet_Ultimate_C` | 1 | `/PBZCombatAsset/` |
| Soft collision config `WSC_Hun_General_SingleHanded` | 1 | `/PBZCombatAsset/` |
| Input bindings `AIM_Tang_LightAttack`, `AIM_HeiMoShang_HeavyAttack` | 2 | `/PBZCombatAsset/` |
| Input actions `IA_AttackL_Press`, `IA_AttackH_Press` | 2 | `/PBZInput/` |
| Scabbard mesh `Hun_TangBlade_Scabbard` | 1 | `/HuaShira/` |

- ***Not counted yet:*** the sound events and trail particles inside `Sounds` and `Trails` (5 entries each, so up to 10 more assets, in content roots not known yet).
- ***Not hundreds:*** about 64 + 10 assets. Each needs a stand-in at the same path in our editor project, but they are all simple (an empty Blueprint, an empty data asset, a copied engine mesh), so ***an editor Python script can make all of them from the dump***. Nothing is typed by hand.

## F5 What the value dump could not read

| Gap | Why | Fix (pak-2b build) |
| :--- | :--- | :--- |
| Map entries of `Sounds`, `Trails`, `Deflect Attack Types`, `Deflect Materials`, `Weapon Combos` are only type names | UE4SS 4.0.0 gives no key or value property for maps, so the dumper fell back to text | Read each key and value through the type name that text already shows (find the struct by its path, then read its fields) |
| `Unequip Shown` and `bRequiresNavigation` show `{"unread": "false"}` | Lua bug in my dumper: a `false` value was taken as a failed read. ***The value is false.*** | Keep `false` as a value |
| The class's ***default values*** were not dumped | Not planned in pak-2a | Dump the class default object too (needed by the stand-ins, see the pak-2b plan) |

## F6 Side finding: the damage multipliers (B4 of 2.1.9a)

The same F8 press logged the multiplier maps of four configs (`damage multipliers ...` lines). This answers ***B4 Read the copy's multipliers***, which 2.1.9a moved to 2.1.9b on `master`. Written here only; the 2.1.9b plan will use it when that stage starts.

| Config | Weapon Attack Multipliers (Physical / DeflectAnger / Anger) | Normalized (Physical / DeflectAnger / Anger) |
| :--- | :--- | :--- |
| Wooden (`Weapon_Hun_WoodenSword`) | 0.8 / 0.0 / 0.8 | 1.12 / 0.0 / 0.8 |
| PrlgS (`Weapon_Hun_HeiMoShang_Prologue`) | 1.62 / 0.0 / 1.2 | 1.62 / 0.0 / 1.2 |
| DSang (`Weapon_Hun_Tang`) | 1.0 / 0.0 / 1.0 | 1.62 / 0.0 / 1.2 |
| IR (`Weapon_Hun_HeiMoShang`) | 1.62 / 0.0 / 1.2 | 1.62 / 0.0 / 1.2 |

- Tags are `Damage.Attack.Target.PhysicalDamage`, `Damage.Attack.Target.DeflectAngerDamage`, `Damage.Attack.Target.AngerDamage`. `GetWeaponPower` gave Power 1.0 and ShachiPower 1.0 for all four (weapon level 1).

## What this means for pak-2b

- Native stand-ins go in ***module `PBZCombatAsset` inside a plugin `PBZCombatAsset`***, not in module `ProjectPBZ`.
- The 25 Blueprint fields can be declared in a ***C++ class*** (exact order and types, no clicking) that the stand-in Blueprint `PBZ_MainWeaponConfig` uses as its parent. The game never sees that C++ class: it reads our asset with its own class.
- The arrays question of the plan has an answer: ***about 74 referenced assets, all made by a script***, so filling everything in the pak (option A) costs no extra work on iMean-iZac's side. The choice is still iMean-iZac's (pak-2b plan).
