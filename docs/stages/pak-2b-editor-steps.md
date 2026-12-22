# pak-2b editor steps (B1 to B4)

**For:** [pak-2 Weapon config in our pak](pak-2-weapon-config-pak.md), sub-stage pak-2b · **Done by:** iMean-iZac, on the PC that has the editor project `C:\UnrealEngine\ProjectPBZ` (pak-1) · **Time:** about 1 hour · **Files:** `pak-2b-editor-files.zip` (from the thread)

These steps give the editor project ***stand-ins*** of the game's weapon config classes, make ***our config*** with them, and cook it into our pak. They change ***no game file*** and need ***no game running***. Send what each "Send" line asks for in the thread. If a step shows something different from this guide, stop there and send a screenshot. Menu names are the English ones; the French editor may name them differently.

```mermaid
flowchart LR
  %% caption: The pak-2b editor steps, all done by iMean-iZac. The build can loop: errors go to me, I send fixed files.
  S(("Start")) --> B1{"B1 C++ project"} --> B2{"B2 Copy files and build"} --> B3{"B3 Run the script"} --> B4{"B4 Package"} --> E(("Send the .utoc"))
  class S,E done
  class B1,B2,B3,B4 you
```

## What is in the zip

| Folder | What | Goes to |
| :--- | :--- | :--- |
| `Plugins/PBZCombatAsset/` | The stand-ins in C++ (plugin named like the game's `PBZCombatAsset`, so its content folder is `/PBZCombatAsset/`) | `C:\UnrealEngine\ProjectPBZ\Plugins\PBZCombatAsset\` |
| `Config/Tags/MoYuanSanguine.ini` | The 6 gameplay tags our config uses | `C:\UnrealEngine\ProjectPBZ\Config\Tags\` |
| `Python/make_config.py` | The script for B3 | anywhere, for example `C:\UnrealEngine\ProjectPBZ\Python\` |

The same files are in the repo under `editor/` (text only, no `.uasset`).

## B1 Make the project a C++ project

1. Open `ProjectPBZ` in the editor.
2. Tools → ***New C++ Class...*** → pick ***None*** → Next → Name `MYSStub` → ***Create Class***.
3. The editor compiles it (a few minutes the first time) and may open Visual Studio. Close Visual Studio, then close the editor.
4. Check: `C:\UnrealEngine\ProjectPBZ` now has a `Source` folder and a `ProjectPBZ.sln` file.

`MYSStub` is an empty class. It only turns the project into a C++ project, which a plugin with code needs.

## B2 Copy the files and build

1. Unzip `pak-2b-editor-files.zip`. Copy its `Plugins` and `Config` folders into `C:\UnrealEngine\ProjectPBZ\` (merge with the folders already there). Put `Python\make_config.py` next to them.
2. Right-click `ProjectPBZ.uproject` → (Windows 11: Show more options) → ***Generate Visual Studio project files***.
3. Open `ProjectPBZ.sln`. In the top bar pick ***Development Editor*** and ***Win64***. Build → ***Build Solution***.
4. Wait for `Build succeeded` (or `========== Build: 1 succeeded`) at the bottom of the Output window.
5. If it shows ***errors***: View → Error List, select all lines, copy, and paste them in the thread. I send fixed files; repeat from step 3.
6. Open `ProjectPBZ.uproject`. Edit → Plugins → search ***Python Editor Script Plugin*** → tick it if it is not ticked → restart the editor when asked.
7. Check: Edit → Plugins → search `PBZCombatAsset` → ***PBZCombatAsset (Mo Yuan Sanguine stand-ins)*** is listed and ticked.

***Send:*** `Build succeeded` (or the errors from step 5).

## B3 Run the script

1. Window → ***Output Log*** (keep it open).
2. Tools → ***Execute Python Script...*** → pick `make_config.py`.
3. The Output Log shows lines that start with `MYS make_config:`. The last one must be `MYS make_config: done · 9 fields set · class PBZ_MainWeaponConfig_C`.
4. Check in the Content Browser: `Content/Mods/MoYuanSanguine/Weapon_Hun_MoYuanSanguine` exists. The stand-in Blueprint is under ***Plugins → PBZCombatAsset Content → Prototypes → Config*** (if you don't see Plugins: Content Browser → Settings → ***Show Plugin Content*** ✔).
5. Don't edit or move the stand-in Blueprint, and don't add anything to `Plugins/PBZCombatAsset/Content` by hand.

***Send:*** all the `MYS make_config:` lines (Output Log → filter box `MYS`, select, copy).

## B4 Package

Same as pak-1 P5, with two differences: the first packaging of a C++ project ***compiles the game build too*** (it takes longer), and ***MYS_Label must have Apply Recursively off***, which the script did (its `MYS_Label Rules` line shows `bApplyRecursively=False`).

1. Platforms → Packaging Settings: ***Full Rebuild*** ✔ (as in pak-1). File → Save All.
2. Platforms → **Package Project** → **Windows** → ***Shipping*** → output folder outside the game and outside OneDrive (as in pak-1).
3. In `<output>\Windows\ProjectPBZ\Content\Paks\` take the three ***`pakchunk1-Windows`*** files and rename them `MoYuanSanguine_P.pak`, `.ucas`, `.utoc` (as in pak-1).
4. ***Never copy `pakchunk0-*` or `global.*` anywhere.*** From now on `pakchunk0` holds the stand-ins, which would replace real game files.
5. ***Do not*** copy `MoYuanSanguine_P.*` into the game yet. I first list the files in your `.utoc`: it must hold only files from `/Game/Mods/MoYuanSanguine/` (our config, the pak-1 test curve and the label). If anything from `/PBZCombatAsset/` is in it, I fix the label settings and you package again.

***Send:*** `MoYuanSanguine_P.utoc` (attach it) and the three file sizes.

## Out

- Any game file changed or replaced. Nothing in the game folder is touched in B1 to B4.
- Linking, giving or equipping: pak-2c. Our config has no ability lists yet, so it would give no moves.
- The editor project folder goes in no repo; only the text files of `editor/` do.
