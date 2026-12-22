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

## Versions you need

Check these before B1. The game side (game build, UE4SS, Mods Menu, watch-log) is in the [pak-2 plan](pak-2-weapon-config-pak.md), section Versions.

| What | Version | Why |
| :--- | :--- | :--- |
| Unreal Editor | ***5.7.4***, from the Epic Games Launcher | Same engine as the game (`5.7.4-304629+d7d6573d27c0`). Your editor is 5.7.4 (pak-1 P1, iMean-iZac 2026-12-22). |
| Visual Studio | ***Community 2022***, 17.8 or later, ***17.14*** recommended | Epic's Visual Studio page gives 2022 as the default for UE 5.7 and lists ***2026 as Experimental***, so we don't use 2026 (iMean-iZac had 2026 before, 2026-12-22). |
| Visual Studio workloads | ***Game development with C++*** and ***Desktop development with C++*** | The C++ compiler and the Unreal tools for B1 and B2. |
| MSVC build tools | ***v143, 14.44*** (the one Visual Studio 2022 17.14 installs); minimum 14.44.35211 | Epic's minimum for UE 5.7. Epic's page says 14.51 is not supported. |
| Windows SDK | ***10.0.26100*** recommended, 10.0.22621 minimum | B2 build and B4 packaging (pak-1 already needed one). Platforms → Windows shows the SDK status. |
| .NET | Nothing to install | The engine brings its own .NET for its build tool. Epic lists .NET 10.0 only for Visual Studio 2026. |
| Python | Nothing to install | B3 uses the editor's own Python, through the ***Python Editor Script Plugin*** that ships with 5.7.4. |

***Getting Visual Studio Community 2022.*** Microsoft's download page offers only 2026 now. iMean-iZac installed 2022 with winget (2026-12-22):

1. Right-click the Start button → ***Terminal*** (or open ***Windows PowerShell***), not as administrator. Any folder works.
2. Run `winget install -e --id Microsoft.VisualStudio.2022.Community`. The first time, winget may ask you to accept its source terms: type `Y`. Click Yes when Windows asks for admin rights.
3. Wait for `Successfully installed`. It installs Visual Studio 2022 with no workloads.
4. Open ***Visual Studio Installer*** from the Start menu → ***Modify*** on Visual Studio 2022 → tick the two workloads in the table. Under Installation details, check that the MSVC v143 14.44 build tools and Windows SDK 10.0.26100 are ticked → Modify.

Don't use the old `aka.ms/vs/17/release` link: Unreal forum users report that it installs 2026 now.

If Visual Studio 2026 is still installed next to 2022, B1 step 2 below makes the editor open 2022.

## What is in the zip

| Folder | What | Goes to |
| :--- | :--- | :--- |
| `Plugins/PBZCombatAsset/` | The stand-ins in C++ (plugin named like the game's `PBZCombatAsset`, so its content folder is `/PBZCombatAsset/`) | `C:\UnrealEngine\ProjectPBZ\Plugins\PBZCombatAsset\` |
| `Config/Tags/MoYuanSanguine.ini` | The 6 gameplay tags our config uses | `C:\UnrealEngine\ProjectPBZ\Config\Tags\` |
| `Python/make_config.py` | The script for B3 | anywhere, for example `C:\UnrealEngine\ProjectPBZ\Python\` |

The same files are in the repo under `editor/` (text only, no `.uasset`).

## B1 Make the project a C++ project

1. Open `ProjectPBZ` in the editor.
2. Edit → Editor Preferences → General → ***Source Code*** → Source Code Editor: ***Visual Studio 2022***. Restart the editor if it asks.
3. Tools → ***New C++ Class...*** → pick ***None*** → Next → Name `MYSStub` → ***Create Class***.
4. The editor compiles it (a few minutes the first time) and may open Visual Studio. Close Visual Studio, then close the editor.
5. Check: `C:\UnrealEngine\ProjectPBZ` now has a `Source` folder and a `ProjectPBZ.sln` file.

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

The packaging you did in pak-1, step ***P5 Cook and copy*** of the [pak-1 editor steps](pak-1-editor-steps.md), written out again below. Two things differ from pak-1: the first packaging of a C++ project ***compiles the game build too*** (it takes longer), and ***MYS_Label must have Apply Recursively off***. The script did that in B3: its `MYS_Label Rules` line no longer lists `bApplyRecursively`, which means it is off (the line prints only values that are not 0 or False).

1. Check, without changing anything if it is already so (pak-1 set it): Edit → Project Settings → ***Packaging***: ***Use Pak File*** ✔, ***Use Io Store*** ✔ (may sit under the advanced arrow ▾), ***Generate Chunks*** ✔, and under Advanced, ***Additional Asset Directories to Cook*** holds `/Game/Mods/MoYuanSanguine`.
2. Platforms → Packaging Settings: ***Full Rebuild*** ✔. File → Save All.
3. Platforms → **Package Project** → **Windows** → ***Shipping*** → **Package Project** → output folder outside the game and outside OneDrive (pak-1 used `C:\UnrealEngine\out`). Wait for "Packaging complete". Unreal empties its own work folder (`ProjectPBZ\Saved\StagedBuilds`) before each packaging, but I could not confirm that it empties the output folder you pick: files from an earlier packaging may still sit there, which is why step 4 checks the time.
4. In `<output>\Windows\ProjectPBZ\Content\Paks\` take the three ***`pakchunk1-Windows`*** files (`.pak`, `.ucas`, `.utoc`), check that their ***Modified*** time is the time of this packaging (not an earlier one, such as pak-1's 12:53 on 2026-12-22), then copy them to the desktop and rename them `MoYuanSanguine_P.pak`, `MoYuanSanguine_P.ucas`, `MoYuanSanguine_P.utoc`.
4b. ***Never copy `pakchunk0-*` or `global.*` anywhere.*** From now on `pakchunk0` holds the stand-ins, which would replace real game files.
5. ***Leave the three `MoYuanSanguine_P.*` files on the desktop and do not copy them into the game yet.*** Your only action: ***attach `MoYuanSanguine_P.utoc` in the thread*** (drag it into the message box). You don't open or check anything yourself. I read the list of packages written inside the `.utoc`: it must hold only packages from `/Game/Mods/MoYuanSanguine/` (our config and the pak-1 test curve; the label stays in the editor and is not cooked). If anything from `/PBZCombatAsset/` is in it, I fix the label settings and you package again. If the list is right, the round page tells you when to copy the files.

***Send:*** `MoYuanSanguine_P.utoc` (attach it) and the three file sizes.

## Out

- Any game file changed or replaced. Nothing in the game folder is touched in B1 to B4.
- Linking, giving or equipping: pak-2c. Our config has no ability lists yet, so it would give no moves.
- The editor project folder goes in no repo; only the text files of `editor/` do.
