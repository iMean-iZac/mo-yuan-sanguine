# pak-1 editor steps (P1 to P5)

**For:** [pak-1 Own weapon pak](pak-1-own-weapon-pak.md) · **Done by:** iMean-iZac, on the PC that runs the game · **Time:** about 1 hour, plus the editor download

These steps make ***one tiny test asset*** and cook it into our own pak. They change ***no game file*** and need ***no game running***, except step P2. Send what each "Send" line asks for in the thread. If a step shows something different from this guide, stop there and send a screenshot.

```mermaid
flowchart LR
  %% caption: The editor steps, all done by iMean-iZac. P2 can run any time before pak-2: pak-1 does not need its output.
  S(("Start")) --> P1{"P1 Editor 5.7"} --> P2{"P2 Class dump"} --> P3{"P3 Project ProjectPBZ"} --> P4{"P4 Test asset"} --> P5{"P5 Cook and copy"} --> E(("Ready for the round"))
  class S,E done
  class P1,P2,P3,P4,P5 you
```

## P1 Editor

1. Epic Games Launcher → Unreal Engine → Library → **+** → version **5.7** → Install. Default modules are enough. Android, iOS and Linux are not needed.
2. Start it once, then Help → About Unreal Editor.

***Send:*** the exact version line (for example `5.7.4-...`).

## P2 Class dump (for pak-2; pak-1 does not need it)

The game's own classes, written out as files, so a later project can rebuild the weapon config's class.

1. Game closed. Open `<PBZ>\platform\steam\ue4ss\UE4SS-settings.ini` in Notepad. Make a copy of it first (`UE4SS-settings.ini.bak`).
2. Set `GuiConsoleEnabled = 1` and `GuiConsoleVisible = 1`. Save.
3. Start the game and wait for the main menu. A UE4SS window opens beside it.
4. In that window: **Dumpers** tab → **Generate UHT Compatible Headers**. Wait until the window says it's done (it can take a minute), then **Dump CXX Headers**.
5. Close the game. Put the `.bak` copy back as `UE4SS-settings.ini` (the GUI window goes away again).

***Send:*** the names of the new folders in `<PBZ>\platform\steam\ue4ss\` (for example `UHTHeaderDump`, `CXXHeaderDump`) and, inside the UHT one, the folder names only. Don't send the files yet.

## P3 Project

1. Launcher → Unreal Engine 5.7 → Launch → **Games** → **Blank**.
2. Project type ***Blueprint*** (no code needed for pak-1). Starter Content ***off***.
3. Project name exactly ***`ProjectPBZ`***. It must match the game's, so our `/Game` folder lands in the game's `ProjectPBZ\Content`. Location: any folder ***outside*** the game folder and ***outside OneDrive*** (it would sync the editor's temporary files), for example `C:\UE\ProjectPBZ`.
4. Create.

## P4 Test asset

1. Content Browser (French editor: ***Tiroir à contenu***, bottom-left, Ctrl+Space) → right-click in `Content` → New Folder `Mods`, inside it a folder `MoYuanSanguine`.
2. In `Content/Mods/MoYuanSanguine`: right-click → **Miscellaneous** → **Curve** → pick **CurveFloat** → name it ***`MYS_PakTest`***. Open it, add one key anywhere (Shift+click on the curve), Save.
3. Same folder: right-click → **Miscellaneous** → **Data Asset** → pick **PrimaryAssetLabel** → name it `MYS_Label`. Open it and set:
   - Rules → Priority `1`, ***Chunk ID `1`***, Cook Rule ***Always Cook***.
   - ***Label Assets in My Directory*** ✔.
   - Save.

## P5 Cook and copy

0. Packaging for Windows needs ***Visual Studio Community*** (free) with the workload ***Game development with C++*** and a ***Windows SDK*** ticked, even for a Blueprint project (the editor says "Windows SDK was not properly installed" without it; iMean-iZac, 2026-12-22). Platforms → Windows shows the SDK status and the version UE 5.7.4 wants. Restart the PC after the install.
1. Edit → Project Settings → **Packaging**: ***Use Pak File*** ✔, ***Use Io Store*** ✔, ***Generate Chunks*** ✔. (Use Io Store may sit under the advanced arrow ▾.) Under Advanced, ***Additional Asset Directories to Cook*** → **+** → `/Game/Mods/MoYuanSanguine` (keep the entry the engine put there). Without it the first cook left the test asset out and made no `pakchunk1` (iMean-iZac, 2026-12-22).
1b. Platforms → Packaging Settings: ***Full Rebuild*** ✔. File → Save All.
2. Platforms → **Package Project** → **Windows** → ***x64***, build configuration ***Shipping***, then **Package Project** (top entry) → pick an output folder outside the game and outside OneDrive, for example `C:\UE\out`. Wait for "Packaging complete" (the first time takes a while).
3. In `D:\UE\out\Windows\ProjectPBZ\Content\Paks\` find the three files that start with ***`pakchunk1-Windows`*** (`.pak`, `.ucas`, `.utoc`). Leave `pakchunk0-*` and `global.*` alone: those are the empty project, never copy them.
4. Copy the three `pakchunk1-Windows.*` files to the desktop and rename them `MoYuanSanguine_P.pak`, `MoYuanSanguine_P.ucas` and `MoYuanSanguine_P.utoc`. The `_P` ending is the usual name for mod paks so they load after the game's own.
5. ***Do not*** copy them into the game yet: case K-00 of the round does that, after the safety copy.

***Send:*** the three file names with their sizes.

## Out

- Any game class, the weapon config, a C++ project (pak-2).
- Changing or replacing any file of the game. The only game-folder edit is the UE4SS settings in P2, and it's put back in P2 step 5.
- The project folder goes in no repo for now.
