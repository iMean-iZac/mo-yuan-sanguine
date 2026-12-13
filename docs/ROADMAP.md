# Roadmap

A first direction for the mod, not a promise. Subject 1.2 turns it into planned stages with
their own IDs, and the list can change as probes find things out.
Stage types are described in [the workflow](WORKFLOW.md#stage-types).
What each release does for a player is in [the features](FEATURES.md).

## Decisions behind it

- **The Wooden Sanguine carries the mod for v1.0.0.** The default Sanguine stays untouched, so
  every damage test has a fixed reference weapon to compare against.
- **The Sanguine's tempering is the switch.** The Wooden Sanguine can't be tempered, so the mod
  reads whether the default Sanguine is tempered: untempered gives the Prologue Sanguine's
  moves, tempered gives the Mo Yuan moves.
- **Built from the base game only.** The Mo Yuan moves are found in the game's own data. Nothing
  is taken from other mods.

## Part 1: v1.0.0 on the Wooden Sanguine

| # | Type | Stage | Depends on |
| --- | --- | --- | --- |
| 1 | Probe | UE4SS in this game: the mod loads, where `UE4SS.log` is, how `require` finds files, the Wooden Sanguine's weapon config, the tempering flag, and Mods Menu for UE4SS mods (does UE4SS pass console commands, where the mods folder is from the game's working folder, which JSON library to use). | none |
| 2 | Probe | Mo Yuan in the base game: where its moves live, and what the black, grip and red attacks are. | needs 1 |
| 3 | Tooling | The [test tools](https://github.com/iMean-iZac/mo-yuan-sanguine-test-skill) read `UE4SS.log`; busted unit tests run in CI. | needs 1 |
| 4 | Feature | Sanguine untempered: the Wooden Sanguine gets the Prologue Sanguine's moves and look. | needs 1, 3 |
| 5 | Feature | Sanguine tempered: the Wooden Sanguine gets a curated Mo Yuan moveset, without the black, grip and red attacks. | needs 2, 4 |
| 6 | Feature | Settings in Mods Menu. | needs 4 |
| 7 | Release | v1.0.0. | needs 4, 5, 6 |

## Part 2: a weapon of its own

| # | Type | Stage | Depends on |
| --- | --- | --- | --- |
| 8 | Probe | Can a new inventory item exist: a new weapon table row, adding it to the backpack, and what a save does if the mod is removed. | needs 1, after 7 |
| 9 | Feature | A new weapon item carries the moveset, and the Wooden Sanguine goes back to normal. | needs 7, 8 |
| 10 | Feature | Its own identity: name and inventory picture (the picture needs a cooked `.pak`). | needs 9 |
| 11 | Release | The new-weapon version (version number decided in subject 1.2). | needs 9, 10 |

## Dependency graph

Solid arrows are hard dependencies, the dotted one is soft. See
[the workflow](WORKFLOW.md#dependencies) for what they mean.

```mermaid
flowchart LR
  S1[1 Probe: UE4SS] --> S2[2 Probe: Mo Yuan]
  S1 --> S3[3 Tooling]
  S1 --> S4[4 Untempered]
  S3 --> S4
  S2 --> S5[5 Tempered]
  S4 --> S5
  S4 --> S6[6 Mods Menu]
  S4 --> S7[7 Release v1.0.0]
  S5 --> S7
  S6 --> S7
  S1 --> S8[8 Probe: new item]
  S7 -.-> S8
  S7 --> S9[9 New item]
  S8 --> S9
  S9 --> S10[10 Identity]
  S9 --> S11[11 Release]
  S10 --> S11
```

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
