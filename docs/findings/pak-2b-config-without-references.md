# Findings pak-2b: Stand-ins and a config without references

**Stage:** [pak-2 Weapon config in our pak](../stages/pak-2-weapon-config-pak.md), sub-stage pak-2b · **Date:** 2026-12-22 · **Build:** `1.0.0+stage-pak-2b.r1` · **Game:** UE 5.7.4 (`5.7.4-304629+d7d6573d27c0`), Steam build 26936481 · **UE4SS:** 4.0.0 · **Editor:** Unreal Editor 5.7.4, Visual Studio Community 2022 · **Done by:** iMean-iZac (editor steps B1 to B4, round), me (stand-ins, script, dumper, reading) · **Round:** [results run 1](../testing/results/2026-12-22-pak-2b-run1.md), passed

## In one line

***The game reads a weapon config we made ourselves, with its own class, and every value we set comes back exactly as in PrlgS.*** Our stand-ins have the game's field order and types, so pak-2c can fill the rest of the config.

## Editor side (B1 to B4)

| ID | Finding | Where it shows |
| :--- | :--- | :--- |
| E1 | ***Visual Studio Community 2022*** builds our plugin. Epic marks Visual Studio 2026 as Experimental for UE 5.7, and Microsoft's page only offers 2026, so 2022 is installed with `winget install -e --id Microsoft.VisualStudio.2022.Community`. | B2 build: `UnrealEditor-PBZCombatAsset.dll`, 1 succeeded, 0 failed, about 3.5 min. |
| E2 | `make_config.py` makes the stand-in Blueprint and our config and sets the ***9 values***. All read-backs match PrlgS. | B3 Output Log: `done · 9 fields set · class PBZ_MainWeaponConfig_C`. |
| E3 | ***Read-back quirk:*** the script's read-back helper (`GetFieldText` in `PBZStandIns.cpp`) prints ***nothing*** for a value equal to its default (`false`, 0), because it calls `ExportText_InContainer` with no delta object. So `bUnequipShown` printed empty and the `MYS_Label` rules line left out `bApplyRecursively`. The values themselves were right (L-2 dump: `Unequip Shown` false; E5: no stand-in in chunk 1). | B3 Output Log. Fix in pak-2c: pass the object itself as the delta, so every value prints. |
| E4 | The cook runs ***unversioned*** (`-unversioned`): the game reads our fields ***by order and type, not by name***. This was the plan's assumption; now confirmed. | B4 packaging log (BuildCookRun command line). |
| E5 | `MYS_Label` (PrimaryAssetLabel) is ***editor-only***: it is not cooked. Chunk 1 holds ***2 packages***: our config and the pak-1 test curve. The plan guessed the label would be in it too (wrong guess, harmless). No stand-in is in chunk 1. | B4 log (pakchunk1: 2 packages, 3 chunks) and the `.utoc` directory index. |
| E6 | The stand-ins (plugin `PBZCombatAsset`) and the engine content are cooked into ***pakchunk0*** (524 packages). These files are never copied: the game has its own. | B4 log. |
| E7 | Unreal empties `ProjectPBZ\Saved\StagedBuilds` before packaging (`Cleaning Stage Directory`). It is ***not confirmed*** that it empties the chosen output folder, so the step guide checks the files' Modified time. | B4 log. |

## Game side (round run 1)

| ID | Finding | Evidence |
| :--- | :--- | :--- |
| G1 | Our config loads with the game's ***own class*** `PBZ_MainWeaponConfig_C`, through `KismetSystemLibrary:LoadAsset_Blocking` (UE4SS's `LoadAsset` still misses our packages, as in pak-1). | `pak config found · PBZ_MainWeaponConfig_C · LoadAsset_Blocking`; class chain in the dump = PrlgS's. |
| G2 | The ***9 values*** we set read back ***exactly*** as PrlgS: QualityMultiplier, ShachiQualityMultiplier, Weapon Equip Tags, Change Weapon Cooldown, Deflect Attach Sockets, both multiplier maps, Unarm Shown, Unequip Shown. | [Dump compare](../testing/results/2026-12-22-pak-2b-run1.md). |
| G3 | Every other field has the ***class default***. `NativeClass` is `PBZ_MainWeaponConfig_C` (the engine sets it to the asset's class, as in PrlgS). `TriggerDeviceProperty` already equals PrlgS's, from the class default. | Same compare. |
| G4 | ***Deflect Attack Types*** (3 entries, points at no asset) was left out of the script because pak-2a could not read its tags. PrlgS uses `HitReact.AttackType.Physical.Slash.TangBlade.Player`; ours keeps the default `Hitreact.AttackType.Physical.Slash.Default`. | Same compare. |
| G5 | ***Dumper r2 limit:*** in `Trails`, the tags inside each `TagRequirements` print as the type text `ScriptStruct /Script/GameplayTags.GameplayTag`, not the tag names. | PrlgS dump, `Weapon.Trail.Normal.A` and `.B`. |
| G6 | No crash, no `[error]` or `[warn]` line; the save is unchanged after the pak came out. | Round log, L-3. |

## What pak-2c takes from this

- Fill the rest of the config: the ability lists and every field that points at a game asset, by path (the pak-2 plan's assumption that the game finds those assets ***by path*** is still unchecked; pak-2c checks it).
- Set ***Deflect Attack Types*** too (G4), with its tag added to `editor/Config/Tags/MoYuanSanguine.ini`.
- Fix the read-back quirk (E3) so every value prints in the editor.
- Dumper r3: read the `Trails` tags deep enough to compare them (G5).
- Not decided here: anything about linking our config to the item, giving or equipping. That is the pak-2c plan, on iMean-iZac's go.
