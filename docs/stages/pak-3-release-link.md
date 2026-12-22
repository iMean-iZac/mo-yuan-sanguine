# Stage pak-3: Release link

**Type:** Feature · **Status:** ***pak-3 done*** · Plan validated (iMean-iZac ✅, 2026-12-22 20:41 UTC); r1 built (release-shaped zip); ***run 1 passed*** 2026-12-22 (P-1 a pass with finding F2, confirmed by iMean-iZac ✅ 21:02 UTC: a save load undoes the link and the mod links again, [results](../testing/results/2026-12-22-pak-3-run1.md), [findings](../findings/pak-3-release-link.md)) · **Branch:** `claude/pak-own-weapon`, from `develop` · **Depends on:** [pak-2 Weapon config in our pak](pak-2-weapon-config-pak.md) (done, merged in `develop`, PR 23) · **Build:** release-shaped zip `mo-yuan-sanguine-1.0.0-release-shaped-pak-3.r1.zip` (release build: no test rows, no Probe keys, info log)

## Goal

Today only a ***test row*** (Link pak config, test builds only) points the prologue item at our pak's config. In pak-3 the mod does it ***by itself, in every build, the release build included***, with no row to click: when the game's weapon table is there, the mod checks that our config loads from the pak and points the `HeiMoShangPrologue` row at it. ***When the pak is missing, the mod changes nothing***: the item keeps the game's own config (PrlgS), exactly as before the pak line.

Our config is still an exact copy of PrlgS (pak-2c), so ***a player sees no difference yet***. pak-3 builds the road; changing what travels on it (moves, damage) is a later stage, not decided here.

## How the mod links, step by step

```mermaid
flowchart LR
  %% caption: pak-3, what the mod does at game start. Box = a step of the mod, circle = start or end, dashed pill = stops there.
  S(("Game starts")) --> T("Every second: is the weapon table there?")
  T -- "not yet" --> T
  T -- "yes" --> P("Does our config load from the pak?")
  P -- "no" --> M(["Warn once, change nothing: item keeps PrlgS"])
  P -- "yes" --> L("Point the prologue row at our config")
  L --> C("Log both rows: Infernal Rouge unchanged")
  C --> E(("Linked"))
  class S,E done
```

```mermaid
flowchart LR
  %% caption: pak-3, at each save load. The row change lives in memory, so the mod checks it again.
  S(("Save loaded")) --> R("Is the prologue row still on our config?")
  R -- "yes" --> OK(("Log: still linked"))
  R -- "no" --> L("Link again, log it")
  L --> OK2(("Linked"))
  class S,OK,OK2 done
```

## Build (nothing here needs iMean-iZac)

```mermaid
flowchart LR
  %% caption: pak-3, my build.
  S(("Plan ✅")) --> B1("pak3-1 Automatic link in the mod")
  B1 --> B2("pak3-2 Checks: busted, luacheck, stub run")
  B2 --> B3("pak3-3 Release-shaped zip + round page")
  B3 --> E(("Ready for your round"))
  class S,E done
```

| Step | What | Where | Done by |
| :--- | :--- | :--- | :--- |
| pak3-1 Automatic link | The 1-second events loop also runs the link check until the link is done or the pak is found missing, then stops looking. The save-load hook asks for one more check. The link itself is pak-2c's code (`linkPak`, `linkRow`): it only writes our config's path into the row ***after*** our config has really loaded, so the row never points at a missing file. The decision (wait, link, stop, check again) is a small pure function with its own busted spec. Log lines, all `[weapons]` at info level so they show in the release build: `config link · ... row changed`, both rows (`... (must be unchanged)` for Infernal Rouge), `config link · done before any save load` (or `done after save load N`), `config link · checked after save load N · still linked`, and when the pak is missing `config link · pak config not found (MoYuanSanguine_P not in ~mods?) · the prologue item keeps the game's config`. The test row ***Link pak config*** is removed (the link is automatic now). | `game/ownconfig.lua`, `logic/link.lua` (new, with `spec/link_spec.lua`), `main.lua`, test descriptor. | me |
| pak3-2 Checks | busted (CI runs Lua 5.1), `luacheck .`, a stub run of the release build: pak found (links once, re-check at save load) and pak missing (one warn, no further load tries). | `spec/`, stub outside the repo. | me |
| pak3-3 Zip and page | `scripts/package.sh release`, renamed to the release-shaped zip name above. Round page with the cases below. | `/mnt/project-files/mys-mod/dev/`. | me |

***No editor work in pak-3:*** the round reuses the pak-2c pak (`MoYuanSanguine_P.pak` / `.ucas` / `.utoc`, `.utoc` 523 bytes) as it is.

## Round (short, never saving)

```mermaid
flowchart LR
  %% caption: pak-3 round. Rounded diamond = done by iMean-iZac.
  S(("Safety copy back")) --> R1{"Install the zip, pak in ~mods, launch: linked at the main menu?"}
  R1 --> R2{"Load the Manual save, give, equip, swing, remove"}
  R2 --> R3{"Quit, pak out, launch: one warn, item still works"}
  R3 --> R4{"Remove, quit, safety copy back"}
  R4 --> E(("pak-3 results"))
  class S,E done
  class R1,R2,R3,R4 you
```

| Case | Steps | Pass |
| :--- | :--- | :--- |
| P-00 | Safety copy back (game closed). Install the pak-3 release-shaped zip. The pak-2c `MoYuanSanguine_P.*` stays in `<PBZ>\ProjectPBZ\Content\Paks\~mods`. Start watch-log with `-OnlyMod -Watch weapons,items`. | Files in place |
| P-1 | Launch. ***At the main menu, before loading anything***, look at the watch-log window. Then load the Manual save and wait 10 s. | `start 1.0.0` (no build tag: release build); `config link · ... row changed`; the prologue row shows `/Game/Mods/MoYuanSanguine/...`; the Infernal Rouge row (`HeiMoShang`) unchanged; `config link · done before any save load`; after the load, `config link · checked after save load 1 · still linked`. ***If the link line says `done after save load 1` instead, write it in Notes*** (the weapon table came only with the save). |
| P-2 | Mods Menu → Give, equip the item in slot 2, light and heavy combos, a weapon switch, the trails. Unequip (Wooden back in slot 2), Mods Menu → Remove. | PrlgS moves, look and trails, as in pak-2c (iMean-iZac's eye); item gone; no crash |
| P-3 | Quit. Move the three `MoYuanSanguine_P.*` files out of `~mods`. Launch, load the Manual save. Give, equip in slot 2, a few swings, unequip, Remove. | `config link · pak config not found (MoYuanSanguine_P not in ~mods?) · the prologue item keeps the game's config`, ***once***; no `row changed` line; the item still has the PrlgS moves (the game's own config); no crash |
| P-4 | Quit. Safety copy back. Put the pak back in `~mods` only if you want it there; the next stage does not need it. Send the results with the watch-log window. | Save restored |

- ***Never save***: no bell points, no boss fights (both autosave). The item is removed in P-2 and P-3, and the safety copy goes back in P-4 anyway.
- ***Damage is not checked*** (no training dummy in the test setup; our config carries PrlgS's numbers).
- ***Effort on your side:*** about 15 minutes, one zip, no editor.

## Assumed, not checked (each is checked by the case named)

- ***The weapon table is there at the main menu (P-1):*** if it is, the link is done before any save loads, so an item ***already in a slot*** when a save loads also runs on our config. If the table only appears when a save loads, the link may come ***after*** the game has built the weapon in hand; that weapon could keep PrlgS until it is unequipped and equipped again. Today both configs are the same, so nothing would look different; it starts to matter once our config changes. That case is written as a finding, and the fix gets its own plan before our config changes. ***Result (run 1):*** the table is there at the main menu (F1), but a save load undoes the link (F2), so the slotted-item case stays open for the same reason.
- ***The row change lasts while the game runs (P-1, P-2):*** 2.1.9a and pak-2c showed it lasts until a Relaunch. The save-load re-check catches a reset if one ever happens. ***Result (run 1): wrong.*** A save load undoes the link; the re-check linked again about 3 s after the load (findings F2).
- ***A missing pak is harmless (P-3):*** the mod never writes our path into the row unless our config loaded, so the game never looks for a file that is not there.
- ***The pak alone is harmless:*** with the pak in `~mods` and the mod off, nothing points at our config; the game never loads it. Not run in the round (it adds nothing the pak-1 and pak-2 rounds did not show: our pak replaces no game file).

## Scope (written out)

- ***Not in pak-3:*** changing our config (moves, damage, trails: it stays an exact PrlgS copy); the tempered (snap) config (`WeaponSnapSoulData.WeaponConfig` of the prologue row stays PrlgS's; there is no tempered save yet); NG+; saving with the item; the Infernal Rouge item (its row is only checked); any Mods Menu row for the link.
- ***No new Mods Menu row:*** the link is automatic and invisible while our config equals PrlgS. A row (for example "Use the Mo Yuan Sanguine config") can come with the first real change, on iMean-iZac's call.
- ***The release zip still holds only the UE4SS mod folder.*** Shipping the pak with it (two install folders, how UEMM installs them, where the pak's three files live in the repo) belongs to a later stage, with its own plan. In this round the pak is copied by hand, as in pak-1 and pak-2.
- ***No game asset is replaced or copied***, as in pak-1 and pak-2. Nothing from other mods (learn only).
- ***Branch:*** this line stays on `develop`; the PR targets `develop`, never `master`. How the pak line ever reaches a release from `master` is iMean-iZac's decision, not part of this stage.
- `docs/ROADMAP.md` (the `master` line) is not changed by pak-3.
- The plan commit also ticks the last box of the pak-1 plan's Done when (the next step was chosen: pak-2), left open since pak-1.

## Versions

As in the [pak-2 plan](pak-2-weapon-config-pak.md) (Versions section), with no editor or Visual Studio needed in pak-3. The rows marked "last noted" there were not checked again; if one changed, its new version goes there before the round.

## Done when

- [x] iMean-iZac validates this plan (✅, 2026-12-22 20:41 UTC).
- [x] The release build links the prologue item to our pak's config by itself, Infernal Rouge unchanged (P-1, P-2; run 1), and again after each save load (findings F2).
- [x] With the pak missing, the mod changes nothing and the item keeps the game's config (P-3, run 1).
- [x] Results and findings written, P-1's timing (main menu or save load) recorded: the table is there at the main menu (findings F1).
