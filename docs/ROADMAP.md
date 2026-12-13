# Roadmap

A first direction for the mod, not a promise. Subject 1.2 turns it into planned stages with
their own IDs, and the list can change as probes find things out.
Stage types are described in [the workflow](WORKFLOW.md#stage-types).

## Decisions behind it

- **The Wooden Sanguine carries the mod for v1.0.0.** The default Sanguine stays untouched, so
  every damage test has a fixed reference weapon to compare against.
- **The Sanguine's tempering is the switch.** The Wooden Sanguine can't be tempered, so the mod
  reads whether the default Sanguine is tempered: untempered gives the Prologue Sanguine's
  moves, tempered gives the Mo Yuan moves.
- **Built from the base game only.** The Mo Yuan moves are found in the game's own data. Nothing
  is taken from other mods.

## Part 1: v1.0.0 on the Wooden Sanguine

| # | Type | Stage |
| --- | --- | --- |
| 1 | Probe | UE4SS in this game: the mod loads, where `UE4SS.log` is, how `require` finds files, the Wooden Sanguine's weapon config, the tempering flag. |
| 2 | Probe | Mo Yuan in the base game: where its moves live, and what the black, grip and red attacks are. |
| 3 | Tooling | The test page and the log watcher read `UE4SS.log`; busted unit tests run in CI. |
| 4 | Feature | Sanguine untempered: the Wooden Sanguine gets the Prologue Sanguine's moves and look. |
| 5 | Feature | Sanguine tempered: the Wooden Sanguine gets a curated Mo Yuan moveset, without the black, grip and red attacks. |
| 6 | Feature | Settings in Mods Menu. |
| 7 | Release | v1.0.0. |

## Part 2: a weapon of its own

| # | Type | Stage |
| --- | --- | --- |
| 8 | Probe | Can a new inventory item exist: a new weapon table row, adding it to the backpack, and what a save does if the mod is removed. |
| 9 | Feature | A new weapon item carries the moveset, and the Wooden Sanguine goes back to normal. |
| 10 | Feature | Its own identity: name and inventory picture (the picture needs a cooked `.pak`). |
| 11 | Release | The new-weapon version (version number decided in subject 1.2). |

## Lessons from the TypeScript version

The first version of this weapon, built with PBZModLoader, taught us these. Each one is now a
rule for this mod.

| What happened | What we do now |
| --- | --- |
| The swap was built before probing the game, so the effect of tempering the Sanguine only showed up after release. | No Feature stage starts without a passed Probe that answered its questions. |
| The Weapon Art plan assumed the Art lived in Weapon Combos; a probe later proved it didn't. | Every assumption is written as a question for a probe, never as a fact in a plan. |
| Moving weapons between slots mixed weapons up (v0.2.1). | The mod never moves items between slots. |
| Test rounds covered only the save at hand. | Every Feature round tests both tempering states, and NG+ when the stage touches tempering. |
| Designs went straight to code and builds were tested after being pushed. | Designs are validated before any implementation, and work is tested before any pull request (see [the workflow](WORKFLOW.md#stage-lifecycle)). |

## Ideas for later

Not scheduled. To look at once we have more experience with modding this game.

- The new weapon's own tempering mechanic, instead of reading the Sanguine's.
