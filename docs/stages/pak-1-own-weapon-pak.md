# Stage pak-1: Own weapon pak (route A)

**Type:** Probe · **Status:** Passed (run 2, 2026-12-22, [findings](../findings/pak-1-own-weapon-pak.md)); run 1 not passed (wrong lookup way) · **Branch:** `claude/pak-own-weapon`, from `develop` · **Depends on:** [2.1.9a Own weapon config](2.1.9a-own-weapon-config-probe.md) (merged; route A questions A1 and A2 answered) · **Build tag:** `1.0.0+stage-pak-1.r1`

## Goal

Make the prologue item's ***own weapon config as a real asset in a .pak***, instead of the runtime copy of route B. This stage does only the ***first, smallest step***: prove that a pak we cook ourselves, holding ***one new asset at a new path***, is loaded by the game and found by the mod. The weapon config itself comes in a later stage (pak-2), once this works.

## Scope (written out)

- ***Separate line of work:*** everything here lives on `claude/pak-own-weapon`. Its pull requests target `develop`, ***never*** `master`. Nothing from `develop` is merged into `master` (iMean-iZac, 2026-12-21).
- ***No game file is replaced.*** Our pak adds a new asset under a new folder; it never holds a file with the same path as a game file.
- ***The editor project is not in the repo*** in this stage. It holds large binary files (`.uasset`). Only the docs, the step-by-step guide and the mod's test-build lookup go in the repo. Where the project lives later is a pak-2 question.
- ***Nothing taken from other mods.*** Parting Hooks Blackened Thunder (Nexus 1501) only shows that `~mods` paks load. We use none of its files.
- ***The work in the editor happens on iMean-iZac's PC.*** I cannot run Unreal Editor here. I write the steps, check every log and file listing that comes back, and write the mod side.
- ***The game is never saved*** in the round, and no weapon is given or touched.

## Steps

The click-by-click guide for P1 to P5: [pak-1 editor steps](pak-1-editor-steps.md).

```mermaid
flowchart LR
  %% caption: Tools on iMean-iZac's PC. Rounded diamond = done by iMean-iZac.
  S(("Start")) --> P1{"P1 Install UE 5.7 (launcher)"}
  P1 --> P2{"P2 Dump the game's classes with UE4SS"}
  P2 --> P3{"P3 New project ProjectPBZ"}
  P3 --> E(("Tools ready"))
  class S,E done
  class P1,P2,P3 you
```

```mermaid
flowchart LR
  %% caption: First pak and the load check. Rounded diamond = done by iMean-iZac.
  S(("Tools ready")) --> P4{"P4 Make one test asset at a new path"}
  P4 --> P5{"P5 Cook as IoStore, copy to ~mods"}
  P5 --> P6("P6 Mod looks for the asset (test build)")
  P6 --> P7{"P7 Short round: found? no crash?"}
  P7 --> E(("Answers"))
  class S,E done
  class P4,P5,P7 you
```

| Step | What | How | Done by |
| :--- | :--- | :--- | :--- |
| P1 Editor | Unreal Engine ***5.7*** from the Epic Games Launcher (it installs the latest 5.7 hotfix). Default modules; other platforms (Android, iOS, Linux) not needed. | Check the exact version in Help → About Unreal Editor and send it. | iMean-iZac |
| P2 Class dump | The game's own classes as headers, so our project knows `/Script/ProjectPBZ`. | UE4SS: enable the GUI console, Dumpers tab → ***Generate UHT compatible headers*** (and ***Dump CXX headers*** for reading). Send the file list (names only). | iMean-iZac, I read the dump |
| P3 Project | A blank ***Blueprint*** project named exactly ***ProjectPBZ***, so its `/Game` folder maps to the game's `ProjectPBZ/Content`. Code comes in pak-2. Packaging (P5) still needs Visual Studio with a Windows SDK. | New Project → Games → Blank, Blueprint, name `ProjectPBZ`. No game classes yet (P4 needs none). | iMean-iZac, my step guide |
| P4 Test asset | One tiny asset of a ***plain engine class*** at `/Game/Mods/MoYuanSanguine/MYS_PakTest`. | Content Browser → Miscellaneous → ***Curve*** → CurveFloat, one key (an engine class, so no game class is needed). | iMean-iZac, my step guide |
| P5 Cook | The asset alone in its own chunk, cooked as IoStore: `.pak` + `.ucas` + `.utoc`. | Project Settings → Packaging: Use Io Store ✔, Use Pak File ✔, Generate Chunks ✔; a Primary Asset Label gives the folder chunk 1; Package for Windows; rename `pakchunk1-Windows.*` to `MoYuanSanguine_P.*`; copy the 3 files to `<PBZ>\ProjectPBZ\Content\Paks\~mods`. | iMean-iZac, my step guide |
| P6 Lookup | Test build only: Probe key+F7 also logs the test asset. | `StaticFindObject`, then `LoadAsset` on `/Game/Mods/MoYuanSanguine/MYS_PakTest.MYS_PakTest`; logs `pak test asset found · CurveFloat` or `not found`. | me |
| P7 Round | One short round, 2 cases. | See Cases. | iMean-iZac |

### Questions this stage answers

| Q | Question | Answered by |
| :--- | :--- | :--- |
| K1 Editor match | Does a stock launcher 5.7 editor cook paks the game accepts? | K-1 (no crash at start, asset found) |
| K2 New paths | Does the game load ***new*** paths from `~mods`, not only replacements? | K-1 (`found`) |
| K3 Clean off | Does removing the 3 files bring the game back as before? | K-2 |

### Cases (run 1; never save)

| Case | Steps | Pass |
| :--- | :--- | :--- |
| K-00 | Safety copy back, game closed; install the dev zip; copy the 3 pak files into `~mods` | Files in place (names and sizes sent) |
| K-1 | Relaunch, load the Manual save, wait 30 s, press Probe key+F7 | `pak test asset found · CurveFloat`; no `[error]`; no crash |
| K-2 | Close the game, move the 3 files out of `~mods`, Relaunch, load, Probe key+F7; send the log | `pak test asset not found`; no crash; save Modified time and size unchanged |

## Assumptions

| ID | Assumption | Where it comes from | Checked by |
| :--- | :--- | :--- | :--- |
| A1 | The game is UE 5.7.4; a launcher 5.7 hotfix cooks a format it reads. | 2.1.9a A1 (`5.7.4-304629+d7d6573d27c0`) | K-1 |
| A2 | The game's paks need no signature, and our pak needs no encryption. | Parting Hooks loads from `~mods` | K-1 |
| A3 | A project named ProjectPBZ mounts its `/Game` at the game's `ProjectPBZ/Content`. | Usual UE mount rule | K-1 |
| A4 | Files in `~mods` are mounted at start, before the save loads. | Parting Hooks; 2.1.9a A2 folder list | K-1 |

## Points to question (orange box in the message)

- ***Custom engine build.*** The game's version string ends in `+d7d6573d27c0`, which looks like the studio's own engine build. If they changed the cooked format, a stock 5.7 editor's pak may not load or may crash at start. K-1 tells us; Parting Hooks suggests it works.
- ***Disk space.*** The editor needs about 40 to 60 GB, Visual Studio with the C++ workload about 10 to 20 GB, the project a few GB more.
- ***Weapon config needs the game's Blueprint class.*** `PBZ_MainWeaponConfig_C` is a Blueprint class in the game's content, not only in its code. pak-2 will need a stand-in of it in our project. That is why pak-1 uses a plain engine class first.

## Out

- The weapon config asset, moves, damage numbers, linking the item row to it (pak-2 and later).
- Replacing any game asset; icons, names, sounds.
- Any change to `master` or to the release build.
- The editor project in the repo.

## Done when

- [x] K1 to K3 each have an answer in the findings.
- [x] The next step is chosen with iMean-iZac: pak-2 (weapon config in the pak) or stop route A. ***pak-2 chosen*** (2026-12-22).
