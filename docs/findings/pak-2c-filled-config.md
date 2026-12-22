# Findings pak-2c: Filled config, linked and equipped

**Stage:** [pak-2 Weapon config in our pak](../stages/pak-2-weapon-config-pak.md), sub-stage pak-2c · **Date:** 2026-12-22 · **Build:** `1.0.0+stage-pak-2c.r1` · **Game:** UE 5.7.4, Steam build 26936481 · **UE4SS:** 4.0.0 · **Editor:** Unreal Editor 5.7.4, Visual Studio Community 2022 · **Done by:** iMean-iZac (C0 read, editor steps C1 to C3, round), me (dumper r3, link row, `make_full_config.py`, reading) · **Round:** [results run 1](../testing/results/2026-12-22-pak-2c-run1.md), passed

## In one line

***The prologue item runs on a weapon config we built and cooked ourselves.*** Our config is PrlgS's, field for field, and the item in hand has the PrlgS moves, look and trails. pak-2 is done.

## Editor side (C0 to C3)

| ID | Finding | Where it shows |
| :--- | :--- | :--- |
| E1 | ***Dumper r3 reads every PrlgS value***, the `Trails` tag rules included (pak-2b finding G5 fixed). The values hold 74 addresses and 20 gameplay tags. | C0 dumps, copied as `editor/Python/prlgs_values.json`. |
| E2 | `make_full_config.py` makes the ***71 stand-ins*** (55 ability Blueprints, the weapon actor Blueprint, the soft collision config, 2 input bindings, 2 input actions, the scabbard mesh, 5 Wwise sound events, 4 Niagara systems) and sets ***31 fields***. Two fields stay on the class default: `NativeClass` (the engine sets it) and `TriggerDeviceProperty` (the game's default is PrlgS's). | C2 run 1: `71 stand-ins (71 made, 0 found) · 31 fields set`. |
| E3 | ***Inside lists and structs, the editor writes an address with its type in front***, in quotes: `"/Script/Engine.BlueprintGeneratedClass'/Path/BP_X.BP_X_C'"`. A top-level field writes the address alone. The script's read-back compared the two forms and reported 8 false `differs`; it now strips the type. | C2 run 1 Output Log. Fix: commit "read-back strips the type label". |
| E4 | ***Inside lists, the editor leaves out values equal to their default*** (`false`, `0`, empty): a sound entry with "from avatar = false" and "delay = 0" prints without them. The read-back reported 3 false `differs` (`ExecutionAnims`, `Sounds`, `Trails`); it now counts `False` and `0` as empty. The values themselves were right (C-2 dump). | C2 run 2 Output Log. Fix: commit "read-back counts False and 0 as empty"; the script's self-check now replays the C2 run 2 editor text. |
| E5 | The fix of pak-2b finding E3 works: with the object itself as the delta, a top-level value equal to its default now prints (`bApplyRecursively=False` shows in the `MYS_Label` rules line). | C2 Output Log: `Rules = (Priority=1,ChunkId=1,bApplyRecursively=False,CookRule=AlwaysCook)`. |
| E6 | Chunk 1 still holds ***exactly 2 packages*** (our config and the pak-1 test curve) and ***no stand-in***, even with 71 stand-ins in the project: `bApplyRecursively=False` keeps the label from pulling in what our config points at. | `.utoc` (523 bytes) directory index, read before the pak went into `~mods`. |

## Game side (round run 1)

| ID | Finding | Evidence |
| :--- | :--- | :--- |
| G1 | Our full config loads with the game's own class and ***PrlgS's list sizes***: `Equip Abilities=44`, `Change Weapon Abilities=4`, `Equip Passive Abilities=1`, `ExecutionAnims=3`, `Display Data=1`. | C-1 `pak config arrays` line. |
| G2 | ***Our dump equals the PrlgS dump on all 33 fields***, byte for byte except the object path and the "found" line. | [Dump compare](../testing/results/2026-12-22-pak-2c-run1.md). |
| G3 | ***By path (plan assumption, now proven):*** the game finds each of the 74 assets our config points at by its path, whatever class our stand-in had. Every address in our dump shows the game's own class (`LegoAbilityBlueprintGeneratedClass`, `AkAudioEvent`, `NiagaraSystem`...), never the stand-in's. | Our config's dump. |
| G4 | ***Entries are read by position (plan assumption, now proven):*** our editor copies of the `Sounds`, `Trails`, `ExecutionAnims` and `Display Data` entries have the game's order, so every value lands in its own box. | Our config's dump. |
| G5 | ***Loaded again by path (plan assumption, now proven):*** ***Link pak config*** stores only our config's path in the row; the mod keeps no reference to the config, and the game loads it from the pak when the item needs it. Unlike route B's runtime copy (2.1.9a), nothing needs the root set. | C-3 and C-4. |
| G6 | ***The moves come from the row (plan assumption, now proven):*** with the row on our config, the item in hand has the PrlgS moves, look and trails. | C-4 (iMean-iZac's eye). |
| G7 | The link changes only the prologue row (`黑魔伤（序章）`, `HeiMoShangPrologue`). The Infernal Rouge row (`黑魔伤`, `HeiMoShang`) still points at PrlgS. | C-3 `config link · row` lines. |
| G8 | No crash, no `[error]` or `[warn]` line; give, remove and the save backup work as in 2.1.7. | Round log, C-4 and C-5. |

## What this does not show

- ***Damage numbers:*** not measured (no training dummy in the test setup). Our config carries PrlgS's multipliers (1.62 / 0 / 1.2), checked in the dump only.
- The tempered (snap) config, NG+, the Infernal Rouge item in hand, saving the game with the item: not tested.
- ***How a release links our config:*** the link is a test row in the test descriptor only. A release build has no such row yet.

## What comes next on the pak line

- The next stage plans how a ***release*** links the prologue item to our config (and what happens to the row when the pak is missing), on iMean-iZac's go.
- Our config can now differ from PrlgS (moves, multipliers) without touching Infernal Rouge, which is the goal of the pak line (2.1.9a worry: the prologue item shares its config with Infernal Rouge). What to change is not decided here.
