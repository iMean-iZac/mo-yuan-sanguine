# Stage pak-2: Weapon config in our pak

**Type:** Probe · **Status:** pak-2a done (D-1 and D-2 passed, 2026-12-22, [findings](../findings/pak-2a-weapon-config-class.md)); arrays choice A All in the pak (iMean-iZac, 2026-12-22); pak-2b plan validated (iMean-iZac ✅, 2026-12-22 14:09 UTC); pak-2b r1 built; ***pak-2b done*** (run 1 passed, 2026-12-22, [results](../testing/results/2026-12-22-pak-2b-run1.md), [findings](../findings/pak-2b-config-without-references.md)) · **Branch:** `claude/pak-own-weapon`, from `develop` · **Depends on:** [pak-1 Own weapon pak](pak-1-own-weapon-pak.md) (merged in `develop`, PR 21) · **Build tags:** `1.0.0+stage-pak-2a.r1` (pak-2a), `1.0.0+stage-pak-2b.r1` (pak-2b, first build)

## Goal

Put the prologue item's ***own weapon config*** in our pak: an asset of the game's class `PBZ_MainWeaponConfig_C` at `/Game/Mods/MoYuanSanguine/Weapon_Hun_MoYuanSanguine`, with the PrlgS moves, loaded by the mod and linked to the `HeiMoShangPrologue` row the way route B does today ([2.1.9a findings](../findings/2.1.9a-own-weapon-config.md)). Once it works, damage numbers can be set in the editor instead of at runtime.

## What makes it harder than pak-1

- `PBZ_MainWeaponConfig_C` is a ***Blueprint class of the game***, not an engine class. Our editor project knows nothing about it. To save an asset of that class, our project needs a ***stand-in*** of the class at the ***same path*** as the game's, with the same parent class and the same fields ***in the same order, with the same types***.
- The config ***points at other game assets*** (abilities, animations, effects). Our asset only stores those paths. Each asset it points at needs a stand-in too, or the editor cannot save the reference.
- ***Stand-ins must never be cooked into our pak.*** A stand-in at a game path would replace the game's real asset. Only our config asset goes in chunk 1.

## Sub-stages

```mermaid
flowchart LR
  %% caption: pak-2 in three sub-stages, each with its own short check. Rounded diamond = done by iMean-iZac.
  S(("pak-1 done")) --> A("pak-2a Read the class and the PrlgS values")
  A --> B{"pak-2b Stand-ins + config without references"}
  B --> C{"pak-2c Filled config, linked, equipped"}
  C --> E(("Own config from a pak"))
  class S,A,E done
  class B,C you
```

### pak-2a Read the class and the values (done)

| Step | What | Result |
| :--- | :--- | :--- |
| 2a-1 Class dump | The game's class headers. | Received (38,441 files). |
| 2a-2 Value dump | Every field of the PrlgS config as text. | Received (33 fields). Maps of structs and objects came back as type names only; fixed in the pak-2b build. |
| 2a-3 Reading | Native parent, field types, referenced classes. | [pak-2a findings](../findings/pak-2a-weapon-config-class.md): native parent `/Script/PBZCombatAsset.PBZ_WeaponConfigBase` (module ***`PBZCombatAsset`***, not `ProjectPBZ` as first guessed); 33 fields; 64 referenced assets (55 are abilities), plus up to 10 sound and trail assets not read yet. |
| 2a-4 Stand-in list | Which stand-ins pak-2b needs. | Below. |

| Case | Steps | Result |
| :--- | :--- | :--- |
| D-1 | Class dump (pak-1 P2), zip, attach | ***Pass*** |
| D-2 | Install the pak-2a dev zip, Relaunch, load, wait 30 s, Probe key+F8, quit; attach the dump file | ***Pass*** (`config dump written · 33 fields`, no crash, no error line) |

### pak-2b Stand-ins and a config without references (short round)

Click-by-click guide for B1 to B4: [pak-2b editor steps](pak-2b-editor-steps.md).

***What it proves:*** the game reads our asset's fields right. Our config holds every PrlgS value that ***points at no other asset***, and the mod reads it back with the same dumper as pak-2a, so the two dumps can be compared field by field. No link, no give: with its ability lists empty, the config would give no moves.

```mermaid
flowchart LR
  %% caption: pak-2b, my build. Nothing here needs iMean-iZac.
  S(("Plan ✅")) --> C1("C++ stand-ins from the dump")
  C1 --> C2("Gameplay tags list")
  C2 --> C3("Python script: stand-in Blueprint + our config")
  C3 --> C4("Mod test build: dumper r2")
  C4 --> E(("Dev zip + editor files + step guide"))
  class S,E done
```

```mermaid
flowchart LR
  %% caption: pak-2b, editor steps on iMean-iZac's PC. Rounded diamond = done by iMean-iZac.
  S(("Files ready")) --> B1{"B1 Make the project a C++ project"}
  B1 --> B2{"B2 Copy our plugin and tags, build in Visual Studio"}
  B2 --> B3{"B3 Run the Python script"}
  B3 --> B4{"B4 Package, send the .utoc"}
  B4 --> L("I list the pak's files: only our config?")
  L --> E(("Pak ready for the round"))
  class S,E done
  class B1,B2,B3,B4 you
```

```mermaid
flowchart LR
  %% caption: pak-2b round. Rounded diamond = done by iMean-iZac.
  S(("Safety copy back")) --> R1{"Install zip + pak, load Manual save"}
  R1 --> R2{"Probe key+F7: our config found, real class?"}
  R2 --> R3{"Probe key+F8: three dump files"}
  R3 --> R4("I compare our dump with PrlgS")
  R4 --> E(("pak-2c plan"))
  class S,E done
  class R1,R2,R3 you
```

| Step | What | How | Done by |
| :--- | :--- | :--- | :--- |
| 2b-1 Native stand-ins | One plugin ***`PBZCombatAsset`*** (code + content, like the game's). Its module `PBZCombatAsset` declares: `UPBZ_WeaponConfigBase` (the 7 fields, same order, same constructor defaults); a C++ class `UMYS_MainWeaponConfigFields` holding the ***25 Blueprint fields in the game's order*** (C++ names without spaces; names do not matter, order and types do); the structs of [findings F3](../findings/pak-2a-weapon-config-class.md) (C++ copies of the two Blueprint structs too); empty stand-in classes `UWeaponSoftCollisionConfig`, `UInputActionBinding`, `UAkAudioEvent`, and `UGA_HeiMoShang_RebornPassive` (parent `UGameplayAbility`); plus `UMYS_PakTools`, three editor helpers for the script (set a field from Unreal's text form, read it back, check a tag). | Text files under `editor/Plugins/PBZCombatAsset/` in the repo, written by me from the header dump. | me |
| 2b-2 Tags | The gameplay tags our config uses (`Weapon.Type.HeiMoShang`, the three `Damage.Attack.Target.*`...), so the editor accepts them. | `editor/Config/Tags/MoYuanSanguine.ini`. | me |
| 2b-3 Script | Makes the stand-in Blueprint ***`PBZ_MainWeaponConfig`*** at `/PBZCombatAsset/Prototypes/Config/` (parent `UMYS_MainWeaponConfigFields`), then ***our config*** `Weapon_Hun_MoYuanSanguine` in `/Game/Mods/MoYuanSanguine/` with the PrlgS values that point at no asset: QualityMultiplier, ShachiQualityMultiplier, Weapon Equip Tags, Change Weapon Cooldown, Deflect Attach Sockets, both multiplier maps, Unarm Shown, Unequip Shown. It also turns ***Apply Recursively*** off on `MYS_Label`. | `editor/Python/make_config.py`, run once in the editor. | me (script), iMean-iZac (one click) |
| 2b-4 Dumper r2 | Test build: Probe key+F8 writes ***three files***: PrlgS again (maps now read entry by entry, `false` kept), the ***class defaults*** (`PBZ_MainWeaponConfig_CDO.dump.json`), and ***our pak config*** (`Weapon_Hun_MoYuanSanguine.dump.json`). Probe key+F7 logs `pak config found · <class>` or `not found`. | `game/configdump.lua`, `game/ownconfig.lua`. Read only on the game. | me |
| B1 C++ project | The project gets a code folder. | Editor: Tools → New C++ Class → None → Create. Visual Studio Community 2022 opens; close it. | iMean-iZac, my step guide |
| B2 Build | Our plugin and tags in the project, built. | Copy `editor/Plugins` and `editor/Config` into `C:\UnrealEngine\ProjectPBZ`; right-click `ProjectPBZ.uproject` → Generate Visual Studio project files; build ***Development Editor***; open the editor. | iMean-iZac, my step guide |
| B3 Script | Stand-in Blueprint + our config. | Tools → Execute Python Script → `make_config.py`. | iMean-iZac |
| B4 Package | As pak-1 (chunk 1 → `MoYuanSanguine_P.*`), with ***one change***, made by the script in B3: `MYS_Label` has ***Apply Recursively*** off, so the stand-ins our config points at stay out of chunk 1. Attach `MoYuanSanguine_P.utoc`; I list the files in it before it goes into `~mods`: only files from `/Game/Mods/MoYuanSanguine/` (our config, the pak-1 test curve, the label). | My step guide. | iMean-iZac |

| Case | Steps | Pass |
| :--- | :--- | :--- |
| L-00 | Safety copy back (game closed). Install the pak-2b dev zip. Copy `MoYuanSanguine_P.*` into `<PBZ>\ProjectPBZ\Content\Paks\~mods` (after my file-list check). | Files in place |
| L-1 | Launch, load the Manual save, wait 30 s, Probe key+F7 | `pak config found · PBZ_MainWeaponConfig_C`; no crash |
| L-2 | Probe key+F8, then quit; attach the three `.dump.json` files and the watch-log text | `config dump written` three times; our dump matches PrlgS on the fields set in 2b-3 (I compare) |
| L-3 | Remove `MoYuanSanguine_P.*` from `~mods` | Pak removed; game back to normal |

### pak-2c Filled config, linked and equipped (short round, planned after pak-2b)

- A second editor script makes ***every stand-in our config points at*** from the dumps (64 assets from pak-2a, plus the sound and trail assets the pak-2b dump finds), in content plugins named like the game's roots (`PBZCombatAsset`, `PBZInput`, `HuaShira`, others if the dump shows them), then fills ***all*** fields of our config like PrlgS.
- The mod links the `HeiMoShangPrologue` row to our pak's config (route B's link, with our asset instead of the runtime copy), then the item is given and equipped: same moves as PrlgS, Infernal Rouge row untouched. The dumper compares our config with PrlgS once more.
- Its detailed plan and step guide come after the pak-2b round, from what it shows.

## The arrays choice (from the plan's pak-2a question)

pak-2a counted ***about 74 referenced assets*** (55 abilities, 9 others, up to 10 sounds and trails), not hundreds. All are simple stand-ins a script makes.

| Option | What | Cost | Risk |
| :--- | :--- | :--- | :--- |
| ***A All in the pak*** (chosen by iMean-iZac, 2026-12-22) | pak-2c fills every field in the editor. | One more script; no extra clicks for iMean-iZac. | 74 stand-ins must sit at exact paths; the dump comparison shows any miss. |
| B Arrays at runtime | Our pak config holds only the fields without references (as in pak-2b); the mod copies abilities, executions, combos, sounds and trails from PrlgS into it at load. | Lua code instead of a script. | Lua writes into arrays and maps are ***unproven*** in UE4SS 4.0.0; needs PrlgS loaded at every start. |

pak-2b is the same under both options. The choice only changes pak-2c. ***iMean-iZac chose A*** (decision card, 2026-12-22 14:07 UTC). B stays the fallback only if pak-2c shows A cannot work, and would come back to iMean-iZac first.

## Versions

Everything pak-2 is built and tested with. The editor rows are also in the [pak-2b editor steps](pak-2b-editor-steps.md), with the Visual Studio details.

| What | Version | Used for | Source |
| :--- | :--- | :--- | :--- |
| Phantom Blade Zero (Steam) | build ***26936481*** | Every round | Last checked 2026-12-13 (2.1.1 setup); not checked again since. |
| Game engine | Unreal Engine ***5.7.4*** (`5.7.4-304629+d7d6573d27c0`) | What our pak must match | 2.1.9a A1 |
| Unreal Editor | ***5.7.4***, Epic Games Launcher | B1 to B4 | pak-1 P1, iMean-iZac 2026-12-22 |
| Visual Studio | ***Community 2022*** (17.14 recommended), MSVC v143 14.44, Windows SDK 10.0.26100 | B1, B2, B4 | Epic's Visual Studio page for UE 5.7; 2026 is Experimental there, so not used. Installed with winget, steps in the guide (iMean-iZac, 2026-12-22) |
| Python | The editor's own, through Python Editor Script Plugin | B3 | Ships with the editor |
| UE4SS | ***4.0.0*** (installed by UEMM) | The mod (Lua 5.4) | 2.1.1 setup; the mod's `start` line shows it every round |
| Mods Menu and its UE4SS Bridge | Mods Menu ***1.5.0***, Bridge package ***1.5.0*** (bridge 0.3.1) | Mod rows | Last noted 2026-12-13 |
| PBZModLoader | ***2.2.0*** | Runs Mods Menu | Last noted 2026-12-13 |
| UEMM | ***2.6.0*** | Installs the mods | Last noted 2026-12-13 |
| watch-log | ***0.4.0*** (mys-dev-tools v0.4.0) | Live log in rounds | 2.2.1d |
| Mod dev build | `1.0.0+stage-pak-2b.r1` | pak-2b round | This stage |

The rows marked "last noted" or "last checked" were not checked again after that date. If one changed, its new version goes here before the round.

## Scope (written out)

- ***No game asset is copied into our pak.*** Our config stores ***paths*** to the game's abilities and animations; the game loads its own files. Stand-ins exist only in the editor project and are ***never cooked into chunk 1***. They do land in `pakchunk0` (the packaging output we never use): ***never copy `pakchunk0` anywhere***.
- ***Left out of the stand-ins:*** the interface `ICharacterWeaponConfig` and all 23 Blueprint functions of the config class, and every function of every stand-in. They hold no saved data, and the game uses its real classes.
- ***Where a stand-in class lives only matters when our config stores the class itself:*** `GA_HeiMoShang_RebornPassive` must be `/Script/PBZCombatAsset.GA_HeiMoShang_RebornPassive`. For the other stand-ins (structs, the soft collision config class, the input binding class, the Wwise sound event class) the module does not matter to the game. ***Assumption***, proven or not in pak-2c: the game finds the assets our config points at ***by path***, whatever class our stand-in had.
- ***No AES key, no FModel/UModel.*** Values come from the mod's own read of the loaded config, not from the game's encrypted files.
- ***Nothing from other mods*** (Parting Hooks, MoYuan Legacy: learn only).
- Damage numbers stay as PrlgS's in pak-2. Changing them is a later stage on this line.
- The editor project stays out of the repo; the C++ stand-ins, the tags file and the Python scripts go in the repo under `editor/` (text files only), so the project can be rebuilt. The value dump stays out of the repo until pak-2c needs a copy for its script.
- PRs on this line target `develop`, never `master`. Each sub-stage gets its own PR; pak-2a's dumper and this reading go in the pak-2b PR (pak-2a had no in-game round of its own).
- ***The game is never saved*** in the pak-2b round, and no weapon is given or touched.

## Points to question (orange box in the message)

- ***Unproven: does the game read our fields right?*** The stand-ins copy the order and types of the dump exactly. If one is wrong, the game can read garbage or ***crash at load***. That is what the pak-2b round checks, starting on the safety copy (standing rule).
- ***Default values:*** when one of our values equals the stand-in's default, the editor does not write it, and the game then uses ***its own*** default for that field. In pak-2b the stand-in defaults are the C++ constructor values from the dump (1.0 for the two quality multipliers) and zero or empty for the rest. pak-2b dumps the game's real defaults, so pak-2c's stand-ins can copy them.
- ***Code I cannot compile here:*** I have no Unreal Engine on my side. The first build on your PC may show compile errors; paste them and I fix them.
- ***Effort:*** about one hour on your side for B1 to B4 (one C++ conversion, one build, one script, one package).

## Done when

- [x] The native parent class and the stand-in list are written (pak-2a findings and pak-2b steps above).
- [x] iMean-iZac chooses how pak-2c fills the arrays: ***A All in the pak*** (2026-12-22).
- [ ] pak-2b: our config loads with the game's class and its dump matches PrlgS on the fields set in 2b-3.
- [ ] pak-2c: the prologue item runs on our pak's config with the PrlgS moves.
