# Findings pak-3: Release link

**Stage:** [pak-3 Release link](../stages/pak-3-release-link.md) · **Date:** 2026-12-22 · **Build:** release-shaped `mo-yuan-sanguine-1.0.0-release-shaped-pak-3.r1.zip` (release build, start line `1.0.0`) · **Game:** UE 5.7.4, Steam build 26936481 · **UE4SS:** 4.0.0 · **Pak:** the pak-2c pak, unchanged · **Done by:** iMean-iZac (round), me (link code, reading) · **Round:** [results run 1](../testing/results/2026-12-22-pak-3-run1.md)

## In one line

***The release build links the prologue item to our pak config by itself, and links it again after every save load; without the pak it changes nothing.***

## Findings

| ID | Finding | Evidence |
| :--- | :--- | :--- |
| F1 | ***The weapon table (`DT_WeaponData`) is there at the main menu.*** The mod linked 14 s after the game started, before any save load. | P-1: `config link · done before any save load` (21:49:01). |
| F2 | ***A save load undoes the link.*** After the save load the prologue row was back on PrlgS; the save-load re-check linked it again about 3 s after the load. The plan's assumption "the change lasts until a Relaunch" was wrong: 2.1.9a and pak-2c never loaded a second save after linking. ***Guess, not checked:*** the game drops the table during the save load and reads it again from its own files (the re-check found the table only after the 3 s `backpack` line, although the loop runs every second). | P-1: `config link · done after save load 1` (21:52:18) instead of `checked ... still linked`. |
| F3 | ***A missing pak is harmless.*** One warning at the main menu, no row change, no further try at the save load; the item works with the game's own config. | P-3: one `[warn] config link · pak config not found ...` (21:55:46), give and remove after it. |
| F4 | ***No test row is needed.*** Give and remove (2.1.7 rows) work after the automatic link, in the release build. | P-2. |
| F5 | The Infernal Rouge row (`黑魔伤`, `HeiMoShang`) stays on PrlgS through both links. | P-1 `(must be unchanged)` lines. |

## What this does not show

- ***Which config an item already in a slot at save load uses.*** Because of F2, such an item may be built with PrlgS's config in the seconds before the re-link, and keep it until it is unequipped and equipped again. Both configs are the same today, so no round can see the difference yet. It has to be settled before our config changes (moves, damage): that stage needs a visible difference to check it, and its plan includes this point.
- Damage numbers, the tempered (snap) config, NG+, saving with the item: not tested.
- A release zip that holds the pak: the pak is still copied by hand.

## What comes next on the pak line (not decided here)

- The stage that first ***changes our config*** (moves, damage or trails), with the slotted-item question of F2 in its plan.
- Shipping the pak with the release zip (two install folders, how UEMM installs them, where the pak's three files live in the repo).
- Both on iMean-iZac's go; their order is iMean-iZac's call.
