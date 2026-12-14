# Roadmap

The stages that build the mod. Each stage is one step of the workflow, with its own dotted ID,
and the list can change as probes find things out.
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
- **One responsibility per stage.** A probe only finds facts; a feature stage builds what one
  probe made clear. Damage has its own probe and its own feature stage.
- **Mods Menu comes before the tempered moveset.** Players on an untempered save get their
  settings first, and the tempered stage can use the test-only moveset choice (H1) from the menu.

## Theme 2 v1.0.0 on the Wooden Sanguine

In **Depends on**, each link is a stage that must be closed first (a hard dependency); "after"
marks a soft one, see [the workflow](WORKFLOW.md#dependencies).
Every Feature stage also passes F6 (safe to remove): with the mod removed, the test save loads
with the Wooden Sanguine as in the base game.

### 2.1 Probes

| ID | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- |
| <a id="s2-1-1"></a>2.1.1 | UE4SS in this game | Learn how a UE4SS Lua mod runs here: the mod loads, where `UE4SS.log` is, how `require` finds files, the Wooden Sanguine's weapon config, the tempering flag and whether it survives the NG to NG+ transition, whether the moveset can change live, and Mods Menu for UE4SS mods (does UE4SS pass console commands, where the mods folder is from the game's working folder, which JSON library to use). | Every question is answered with a log line, and the game behaves exactly as without the mod. | none |
| <a id="s2-1-2"></a>2.1.2 | Mo Yuan in the base game | Find where the Mo Yuan moves live in the game's data, and what the black, grip and red attacks are, so they can be left out. | Every question is answered with a log line, and the game behaves exactly as without the mod. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-1-3"></a>2.1.3 | Damage and weapon upgrades | Find what a weapon upgrade changes (base attack, multipliers or weapon power), on the default Sanguine and the Wooden, at two upgrade levels, on the dummy. | Every question is answered with a log line or a dummy measurement, and the game behaves exactly as without the mod. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |

### 2.2 Tooling

| ID | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- |
| <a id="s2-2-1"></a>2.2.1 | Test tools | The [test tools](https://github.com/iMean-iZac/mo-yuan-sanguine-test-skill) read `UE4SS.log` and build the round's test page; busted unit tests run in CI. | A dry run works on the maintainer's PC, and CI runs busted. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-2-1a"></a>2.2.1a | Log watcher | `watch-log.ps1` shows `UE4SS.log` live, coloured, with a line at each save load. Done in the test tools repo (PR 4). | A dry run passes on the maintainer's PC. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-2-1b"></a>2.2.1b | Test page and skill | The UE4SS test round page and the skill that builds it, starting from the 2.1.1 round pages. | A round runs on a page built by the skill. | [2.2.1a Log watcher](#s2-2-1a) |
| <a id="s2-2-1c"></a>2.2.1c | Dev-tools zip | A release zip of the tools, pinned by tag and SHA-256 in this mod's CI, next to busted. | The mod's dev build carries the pinned tools, and CI runs busted. | [2.2.1b Test page and skill](#s2-2-1b) |

### 2.3 Features

| ID | Stage | Features | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- |
| <a id="s2-3-1"></a>2.3.1 | Untempered | F1 Prologue moves, F7 start-up line | Unit tests pass and every in-game case passes on an untempered save. | [2.1.1 Probe: UE4SS in this game](#s2-1-1)<br>[2.2.1 Tooling: test tools](#s2-2-1) |
| <a id="s2-3-2"></a>2.3.2 | Damage | F4 Damage scale | Unit tests pass and the dummy damage matches the reference weapon in the same round. | [2.1.3 Probe: damage and weapon upgrades](#s2-1-3)<br>[2.3.1 Feature: Untempered](#s2-3-1) |
| <a id="s2-3-3"></a>2.3.3 | Mods Menu | F5 settings (Enabled, Look, Damage scale) | Unit tests pass, every row shows, is saved and takes effect in game. | [2.3.1 Feature: Untempered](#s2-3-1)<br>after [2.3.2 Feature: Damage](#s2-3-2) |
| <a id="s2-3-4"></a>2.3.4 | Tempered | F2 Mo Yuan moves, F3 the switch, H1 moveset choice (test builds) | Unit tests pass and every in-game case passes on untempered, tempered and NG+ saves. | [2.1.2 Probe: Mo Yuan in the base game](#s2-1-2)<br>[2.3.1 Feature: Untempered](#s2-3-1)<br>[2.3.3 Feature: Mods Menu](#s2-3-3) |

### 2.4 Release

| ID | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- |
| <a id="s2-4-1"></a>2.4.1 | v1.0.0 | Package, document and publish v1.0.0. | A clean install from the release zip passes the smoke cases. | [2.3.1 Feature: Untempered](#s2-3-1)<br>[2.3.2 Feature: Damage](#s2-3-2)<br>[2.3.3 Feature: Mods Menu](#s2-3-3)<br>[2.3.4 Feature: Tempered](#s2-3-4) |

## Later: a weapon of its own

Not numbered yet: this becomes Theme 3 once v1.0.0 is out.

| Type | Stage | Depends on |
| :--- | :--- | :--- |
| Probe | Can a new inventory item exist: a new weapon table row, adding it to the backpack, what a save does if the mod is removed, and whether the item survives the NG to NG+ transition. | [2.1.1 Probe: UE4SS in this game](#s2-1-1)<br>after [2.4.1 Release: v1.0.0](#s2-4-1) |
| Feature | A new weapon item carries the moveset, and the Wooden Sanguine goes back to normal. | [2.4.1 Release: v1.0.0](#s2-4-1)<br>the probe above |
| Feature | Its own identity: name and inventory picture (the picture needs a cooked `.pak`). | the new item |
| Release | The new-weapon version. | the two features above |

## Dependency graph

Solid arrows are hard dependencies, the dotted one is soft. Colours give the stage type: blue
probe, purple tooling, green feature, amber release. See
[the workflow](WORKFLOW.md#dependencies) for what they mean.

```mermaid
flowchart LR
  P1[2.1.1 Probe: UE4SS] --> P2[2.1.2 Probe: Mo Yuan]
  P1 --> P3[2.1.3 Probe: Damage]
  P1 --> T1[2.2.1 Test tools]
  P1 --> F1[2.3.1 Untempered]
  T1 --> F1
  P3 --> F2[2.3.2 Damage]
  F1 --> F2
  F1 --> F3[2.3.3 Mods Menu]
  F2 -.-> F3
  P2 --> F4[2.3.4 Tempered]
  F1 --> F4
  F3 --> F4
  F1 --> R1[2.4.1 Release v1.0.0]
  F2 --> R1
  F3 --> R1
  F4 --> R1
  classDef probe fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
  classDef tooling fill:#ede9fe,stroke:#7c3aed,color:#4c1d95
  classDef feature fill:#dcfce7,stroke:#16a34a,color:#14532d
  classDef release fill:#fef3c7,stroke:#d97706,color:#78350f
  class P1,P2,P3 probe
  class T1 tooling
  class F1,F2,F3,F4 feature
  class R1 release
```

## Lessons from the TypeScript version

The first version of this weapon, built with PBZModLoader, taught us these. Each one is now a
rule for this mod.

| What happened | What we do now |
| --- | --- |
| The swap was ***built before probing*** **the game**, so the effect of tempering the Sanguine **only** ***showed up after release***. | ***No Feature stage starts*** **without a** ***passed Probe*** that answered its questions. |
| The Weapon Art plan ***assumed*** the Art lived in Weapon Combos; a probe later **proved** ***it didn't***. | Every ***assumption is written*** **as a** ***question for a probe***, never as a fact in a plan. |
| ***Moving weapons between slots*** mixed weapons up (v0.2.1). | The mod ***never moves items*** **between slots**. |
| Test rounds covered **only** ***the save at hand***. | Every Feature round ***tests both tempering states***, and ***NG+*** when the stage touches tempering. |
| Designs went **straight** ***to code*** and builds were ***tested after*** **being** ***pushed***. | Designs are ***validated before*** **any** ***implementation***, and work is ***tested before*** **any** ***pull request*** (see [the workflow](WORKFLOW.md#stage-lifecycle)). |

## Ideas for later

Every feature that waits for a later version, with why it waits, is in
[the features, Later](FEATURES.md#later).
