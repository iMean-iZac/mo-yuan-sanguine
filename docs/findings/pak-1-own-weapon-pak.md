# Findings: pak-1 Own weapon pak

**Stage:** [pak-1 Own weapon pak](../stages/pak-1-own-weapon-pak.md) · **Runs:** [run 1](../testing/results/2026-12-22-pak-1-run1.md) (not passed), [run 2](../testing/results/2026-12-22-pak-1-run2.md) (passed) · **Branch:** `claude/pak-own-weapon` (develop line, never master)

| Q | Answer |
| :--- | :--- |
| K1 Editor match | ***Yes.*** A pak cooked by the stock Unreal Editor ***5.7.4*** (Blueprint project named `ProjectPBZ`, Windows x64 Shipping, IoStore, chunk 1) is accepted by the game's own 5.7.4 build: no crash at start or at load. |
| K2 New paths | ***Yes.*** An asset at a new path (`/Game/Mods/MoYuanSanguine/MYS_PakTest`, a CurveFloat) loads from `Content\Paks\~mods` and from `Content\Paks\LogicMods`. |
| K3 Clean off | The files come out with the game closed; the save never changed. A start without them was not run in a round. |

## How to load an asset from our pak

- ***Use the engine's load:*** `KismetSystemLibrary:LoadAsset_Blocking(KismetSystemLibrary:Conv_SoftObjPathToSoftObjRef(KismetSystemLibrary:MakeSoftObjectPath("/Game/.../Name.Name")))`.
- UE4SS `LoadAsset` and `StaticFindObject` return nothing for it until it is loaded (run 1). Game assets load fine with `LoadAsset`; the difference is only for our pak's packages.

## Game facts learned on the way

| Fact | Source |
| :--- | :--- |
| Game containers: IoStore TOC version 8, `ProjectPBZ-Windows` in 66 partitions, flags compressed + encrypted (default key) + indexed, ***not signed***; no `.sig` files. | `.utoc` headers, Paks listing (2026-12-22) |
| The game's engine log `%LOCALAPPDATA%\ProjectPBZ\Saved\Logs\ProjectPBZ.log` is ***encrypted*** (`PBZLOGE1`). | Log file |
| `Content\Paks\LogicMods` exists (empty) next to `~mods`. | Paks listing |

## Editor setup that worked

Visual Studio Community with ***Game development with C++*** and ***Windows 11 SDK 10.0.22621***; project outside OneDrive; Packaging: Use Pak File, Use Io Store, Generate Chunks, ***Additional Asset Directories to Cook*** = `/Game/Mods/MoYuanSanguine`, Full Rebuild; a PrimaryAssetLabel (Chunk ID 1, Always Cook, Label Assets in My Directory) in the mod folder. Steps: [pak-1 editor steps](../stages/pak-1-editor-steps.md).

## Next

pak-2: the weapon config in our pak. It needs a stand-in of the game's Blueprint class `PBZ_MainWeaponConfig_C` in our project (P2 class dump), then the item row linked to it as route B does today. Planned only on iMean-iZac's go.
