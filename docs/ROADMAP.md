# Roadmap

The stages that build the mod. Each stage is one step of the workflow, with its own dotted ID,
and the list can change as probes find things out.
Stage types are described in [the workflow](WORKFLOW.md#stage-types).
What each release does for a player is in [the features](FEATURES.md).

## Decisions behind it

- **The prologue Sanguine item carries the mod** (iMean-iZac, 2026-12-20, from
  [2.1.4 Probe: New weapon item](findings/2.1.4-new-weapon-item.md)). The game already has an
  item, ***`HeiMoShangPrologue`*** (shown as "SANGUINE"), whose weapon config is the PrlgS one.
  The mod gives this item, only when the player asks for it in Mods Menu, with the game's `AddWeaponItem`; it adds no table row and
  changes no weapon config for the untempered weapon. The ***Wooden Sanguine*** and the
  ***default Sanguine*** stay untouched, so every damage test keeps a fixed reference weapon.
  (Until 2026-12-20 the Wooden Sanguine was the carrier; that plan is dropped.)
- **One release per tempering state.** ***v1.0.0*** ships the ***untempered weapon*** (the
  Prologue Sanguine's moves). ***v2.0.0*** adds the ***tempered weapon***. The tempered work
  starts once v1.0.0 is out, which also leaves time to make a tempering save.
- **The Sanguine's tempering is the switch.** The mod reads whether the default Sanguine is
  tempered: untempered, the prologue item plays the Prologue Sanguine's moves; tempered, it
  plays the tempered moveset. (The prologue item's own tempered config is also the PrlgS one,
  so tempering does not change it by itself.)
- **The tempered moveset is designed, not copied.** It mixes ***Prologue Sanguine***,
  ***Mo Yuan*** and ***Chaos Blade*** moves into one fluent weapon.
- **Probes stay read-only.** Anything that changes the game, even in test builds only, is a
  Feature stage, such as [2.1.6 Give and remove the prologue item](#s2-1-6) and
  [2.3.2 Moves on player](#s2-3-2).
- **The tempered moveset is decided in a Design stage**, [2.3.3 Design: Tempered moveset](#s2-3-3),
  validated before any code: which moves of each weapon it keeps, Mo Yuan's black, grip and
  red attacks included or not.
- **Built from the base game only.** Every move is found in the game's own data. Nothing is
  taken from other mods.
- **One responsibility per stage.** A probe only finds facts; a feature stage builds what one
  probe made clear.
- **Each weapon: creation, then Mods Menu settings, then damage.** Damage is tuned once the
  moveset is final (iMean-iZac observed in the TS version that the Prologue Sanguine hits much
  faster than the default Sanguine), and the
  Damage scale slider is already in the menu to help tuning.
- **The test tools serve both weapon creations.** They are ready before the untempered weapon
  is created, and adapted for tempered rounds before the tempered one.

## Theme 2 On the prologue Sanguine item

![Theme 2 order of work: v1.0.0 untempered weapon on the prologue Sanguine item, then v2.0.0 tempered weapon](images/theme2-order.png)

The IDs follow the order of work (the picture's numbers in brackets): one step at a time, one
in-game round at a time. Each stage keeps its type as a tag (Probe, Tooling, Feature, Design,
Release). In **Depends on**, each link is a stage that must be closed first (a hard dependency);
"after" marks a soft one, see [the workflow](WORKFLOW.md#dependencies).
Every Feature stage also passes F6 Safe to remove: with the mod removed, the test save loads
with the Wooden Sanguine and the default Sanguine as in the base game,
and a prologue item the player asked for stays in the inventory as a normal game item (see F6 Safe to remove in [the features](FEATURES.md)).

### 2.1 Untempered weapon (v1.0.0)

| ID | Type | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- | :--- |
| <a id="s2-1-1"></a>2.1.1 | Probe | UE4SS in this game | Learn how a UE4SS Lua mod runs here: the mod loads, where `UE4SS.log` is, how `require` finds files, the Wooden Sanguine's weapon config, the tempering flag and whether it survives the NG to NG+ transition, whether the moveset can change live, and Mods Menu for UE4SS mods (does UE4SS pass console commands, where the mods folder is from the game's working folder, which JSON library to use). | Every question is answered with a log line, and the game behaves exactly as without the mod. | none |
| <a id="s2-1-2"></a>2.1.2 | Probe | Mo Yuan in the base game | Find where Mo Yuan's moves live in the game's data, which ones are the red attacks and the grip, and whether his animations use the player's skeleton. | Every question is answered with a log line, and the game behaves exactly as without the mod. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-1-3"></a>2.1.3 | Probe | Damage rules | Find how the game computes damage and what a weapon upgrade changes (base attack, multipliers or weapon power), on the default Sanguine and the Wooden, at two upgrade levels, on the dummy. | Every question is answered with a log line or a dummy measurement, and the game behaves exactly as without the mod. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-1-4"></a>2.1.4 | Probe | New weapon item | Find the weapon table, whether a row already carries the PrlgS config, how a tempered weapon links to its tempered config, which functions add a weapon, and what the save keeps per weapon. Done: [findings](findings/2.1.4-new-weapon-item.md). | Every question is answered with a log line, and the game behaves exactly as without the mod. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-1-5"></a>2.1.5 | Probe | Rescue and save folder | Read only, before anything that can't be undone (iMean-iZac, 2026-12-20): does the game have a function that removes or deletes a weapon (name and parameters, never called), where are the saves, and can Lua open a save file read-only (for a backup made by the mod before the give)? If no remove function exists, the stage stops and the carrier choice goes back to iMean-iZac (option B, the Wooden, leaves nothing in a save). Done: [findings](findings/2.1.5-rescue.md) (remove function `RemoveWeaponByID` found; one save file; Lua reads it; Damage Lab dropped from test rounds after the load crash isolation). | Every question is answered with a log line, and the game behaves exactly as without the mod. | [2.1.4 Probe: New weapon item](#s2-1-4) |
| <a id="s2-1-6"></a>2.1.6 | Feature | Give and remove the prologue item | Test builds only: a key gives the player `HeiMoShangPrologue` with `AddWeaponItem`, another key removes it with the function found in 2.1.5, and the give first backs up the save (by the mod if Lua can, else by hand) after a confirmation. Give, check and remove first ***without saving*** (a Reload undoes all); the one save comes only once the remove works. Learn whether it shows in the inventory, can be equipped, plays the PrlgS moves, its name, icon, level and power, its `MainWeaponInfos` entry, what tempering the default Sanguine does to it, whether it survives a save and a Reload, whether the remove works before and after a save, and what the save shows once the mod is removed. Exception to "Never save the game" for this stage only (iMean-iZac, 2026-12-20): saves only in 2.1.6c, after a by-hand safety copy of the whole save folder (the game keeps one save file). Split in four sub-stages, each with its own round and PR (iMean-iZac, 2026-12-20): ***2.1.6a*** Give, look and remove (no save), ***2.1.6b*** Owned, not equipped (no save), ***2.1.6c*** The saves, ***2.1.6d*** Tempered save and slot 2 (no save). | Every question is answered with a log line or an in-game check; release builds don't carry the keys. | [2.1.5 Probe: Rescue and save folder](#s2-1-5)<br>[2.2.1 Tooling: test tools](#s2-2-1) |
| <a id="s2-1-7"></a>2.1.7 | Feature | Untempered weapon creation | F1 Prologue moves: the player asks for the prologue item with an ***opt-in Mods Menu action*** that shows a warning (the item can't be removed once saved); the mod gives it only if the player doesn't own it yet (iMean-iZac, 2026-12-20). Before the give, the action shows a confirmation message with the ***save folder path*** (also in the log), then ***backs the save up itself*** if [2.1.5](#s2-1-5) and [2.1.6](#s2-1-6) show Lua can copy it, and logs the backup's path; otherwise it asks the player for a ***manual backup***, for example with ***UEMM's save backup*** (iMean-iZac, 2026-12-20). A second action, ***Remove the prologue item***, is the rescue proven in 2.1.6. These actions are the mod's first Mods Menu rows, so 2.1.6 also brings the Mods Menu descriptor and the events-file reading; the other rows stay in 2.1.8. F7 Start-up line | Unit tests pass and every in-game case passes on an untempered save. | [2.1.6 Feature: Give and remove the prologue item](#s2-1-6) |
| <a id="s2-1-8"></a>2.1.8 | Feature | Mods Menu settings (untempered) | F5 Mods Menu settings: the settings page tidied (headings, order, description) and the ***release build*** (player rows only, no test rows, keys or probe reads). No Enabled or Look row; Damage scale moved to 2.1.9 (iMean-iZac, 2026-12-21). | Unit tests pass, the page shows as planned in both builds, and the release-shaped zip passes its cases. | [2.1.7 Feature: Untempered weapon creation](#s2-1-7) |
| <a id="s2-1-9"></a>2.1.9 | Feature | Untempered damage | F4 Damage, for the prologue item, with the ***Damage scale*** Mods Menu row (moved from 2.1.8, iMean-iZac, 2026-12-21). ***Opens with [2.1.9a Probe: Own weapon config](stages/2.1.9a-own-weapon-config-probe.md)*** (iMean-iZac, 2026-12-21): the prologue item shares its config with Infernal Rouge, so the probe checks whether the item can have a config of its own (route B, a runtime copy; route A, a .pak asset) before 2.1.9b sets damage. The hit log is reworked first (it stays off until then, see the [2.1.4 findings](findings/2.1.4-new-weapon-item.md)). | Unit tests pass and the dummy damage over time matches the reference weapon in the same round. | [2.1.3 Probe: Damage rules](#s2-1-3)<br>[2.1.8 Feature: Mods Menu settings (untempered)](#s2-1-8) |
| <a id="s2-1-10"></a>2.1.10 | Release | v1.0.0 | Package, document and publish the untempered weapon. | A clean install from the release zip passes the smoke cases. | [2.1.7 Feature: Untempered weapon creation](#s2-1-7)<br>[2.1.8 Feature: Mods Menu settings (untempered)](#s2-1-8)<br>[2.1.9 Feature: Untempered damage](#s2-1-9) |

### 2.2 Test tools

Used by every in-game round from [2.1.4 Probe: New weapon item](#s2-1-4) on, and adapted for tempered rounds before [2.3.4 Tempered weapon creation](#s2-3-4).

| ID | Type | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- | :--- |
| <a id="s2-2-1"></a>2.2.1 | Tooling | Test tools | The [test tools](https://github.com/iMean-iZac/mo-yuan-sanguine-test-skill) read `UE4SS.log` and build the round's test page; busted unit tests run in CI. Ready before [2.1.4 Probe: New weapon item](#s2-1-4), and adapted for tempered rounds before [2.3.4 Tempered weapon creation](#s2-3-4). | A dry run works on the maintainer's PC, and CI runs busted. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-2-1a"></a>2.2.1a | Tooling | Log watcher | `watch-log.ps1` shows `UE4SS.log` live, coloured, with a line at each save load. Done in the test tools repo (PR 4). | A dry run passes on the maintainer's PC. | [2.1.1 Probe: UE4SS in this game](#s2-1-1) |
| <a id="s2-2-1b"></a>2.2.1b | Tooling | Test page and skill | The UE4SS test round page and the skill that builds it, starting from the 2.1.1 round pages. | A round runs on a page built by the skill. | [2.2.1a Log watcher](#s2-2-1a) |
| <a id="s2-2-1c"></a>2.2.1c | Tooling | Dev-tools zip | A release zip of the tools, pinned by tag and SHA-256 in this mod's CI, next to busted. | The mod's dev build carries the pinned tools, and CI runs busted. | [2.2.1b Test page and skill](#s2-2-1b) |

### 2.3 Tempered weapon (v2.0.0)

Starts once [2.1.10 Release: v1.0.0](#s2-1-10) is out.

| ID | Type | Stage | Goal | Done when | Depends on |
| :--- | :--- | :--- | :--- | :--- | :--- |
| <a id="s2-3-1"></a>2.3.1 | Probe | Move catalog | List every move the tempered design can use: input, ability and montage for the Prologue Sanguine (and Infernal Rouge) and the Chaos Blade, Mo Yuan's ***black attacks*** (his second fight, moved from 2.1.2), and the Wooden's Weapon Art montage. | Every move has a row in the findings, backed by a log line. | [2.1.2 Probe: Mo Yuan](#s2-1-2)<br>after [2.1.10 Release: v1.0.0](#s2-1-10) |
| <a id="s2-3-2"></a>2.3.2 | Feature | Moves on player | Test builds only: a few of Mo Yuan's moves play on the prologue item, to learn whether his montages work on the player's skeleton. Each move tried is marked plays well, plays badly or doesn't play, for [2.3.3 Design: Tempered moveset](#s2-3-3). | Unit tests pass and every in-game case passes; release builds don't carry it. | [2.3.1 Probe: Move catalog](#s2-3-1) |
| <a id="s2-3-3"></a>2.3.3 | Design | Tempered moveset | `docs/design/tempered-moveset.md`: which Prologue Sanguine, Mo Yuan and Chaos Blade moves the tempered weapon keeps, on which input, and why the chain stays fluent. | The maintainer validates the doc. | [2.3.1 Probe: Move catalog](#s2-3-1)<br>[2.3.2 Feature: Moves on player](#s2-3-2) |
| <a id="s2-3-4"></a>2.3.4 | Feature | Tempered weapon creation | F2 Tempered moveset, F3 The switch (with the Live switch question moved from 2.1.2) | Unit tests pass and every in-game case passes on untempered, tempered and NG+ saves. | [2.3.2 Feature: Moves on player](#s2-3-2)<br>[2.3.3 Design: Tempered moveset](#s2-3-3)<br>[2.2.1 Tooling: test tools](#s2-2-1)<br>[2.1.10 Release: v1.0.0](#s2-1-10) |
| <a id="s2-3-5"></a>2.3.5 | Feature | Mods Menu settings (tempered) | Test helper rows only: H1 Moveset choice (test helper), hidden in release builds | Unit tests pass, every row shows in test builds, is saved and takes effect in game; no row shows in release builds. | [2.3.4 Feature: Tempered weapon creation](#s2-3-4) |
| <a id="s2-3-6"></a>2.3.6 | Feature | Tempered damage | F4 Damage, for the tempered moveset | Unit tests pass and the dummy damage over time matches the reference weapon in the same round. | [2.1.3 Probe: Damage rules](#s2-1-3)<br>[2.3.5 Feature: Mods Menu settings (tempered)](#s2-3-5) |
| <a id="s2-3-7"></a>2.3.7 | Release | v2.0.0 | Package, document and publish the tempered weapon. | A clean install from the release zip passes the smoke cases, on untempered and tempered saves. | [2.3.4 Feature: Tempered weapon creation](#s2-3-4)<br>[2.3.5 Feature: Mods Menu settings (tempered)](#s2-3-5)<br>[2.3.6 Feature: Tempered damage](#s2-3-6) |

## Later: a weapon of its own

Not numbered yet: this becomes Theme 3 once v2.0.0 is out.

| Type | Stage | Depends on |
| :--- | :--- | :--- |
| Probe | Can the weapon get its own row: a new weapon table row with UE4SS `AddRow`, what a save does if the mod is removed, and whether the item survives the NG to NG+ transition. (Adding a weapon and the table itself are already known from [2.1.4 Probe: New weapon item](#s2-1-4).) | [2.1.4 Probe: New weapon item](#s2-1-4)<br>after [2.3.7 Release: v2.0.0](#s2-3-7) |
| Feature | Its own identity: name and inventory picture (the picture needs a cooked `.pak`). In v1.0.0 and v2.0.0 the prologue item shows as "SANGUINE", the same name as the default Sanguine. | the probe above |
| Release | The new-weapon version. | the feature above |

## Dependency graph

Solid arrows are hard dependencies, dotted ones are soft. The graph is split in two charts, one per release. Each box is a stage; its border colour gives the stage type, as each caption says: purple-grey = probe, gold = tooling, dark wine = design, copper = feature, green = release. The type is also in the stage name or in the tables above, so the chart reads without colour. The second chart starts with the stages of the first chart that it depends on. See
[the workflow](WORKFLOW.md#dependencies) for what the arrows mean.

```mermaid
flowchart LR
  %% caption: v1.0.0 stages. Border colours: probe purple-grey, tooling gold, feature copper, release green.
  P1("2.1.1 Probe: UE4SS") --> P2("2.1.2 Probe: Mo Yuan")
  P1 --> P3("2.1.3 Probe: Damage rules")
  P1 --> T1("2.2.1 Test tools")
  P1 --> P6("2.1.4 Probe: New weapon item")
  T1 --> P6
  P6 --> P7("2.1.5 Probe: Rescue and save folder")
  P7 --> F0("2.1.6 Give and remove the prologue item")
  T1 --> F0
  F0 --> F1("2.1.7 Untempered weapon creation")
  F1 --> F2("2.1.8 Mods Menu settings")
  F2 --> F3("2.1.9 Untempered damage")
  P3 --> F3
  F1 --> R1("2.1.10 Release v1.0.0")
  F2 --> R1
  F3 --> R1
  class P1,P2,P3,P6,P7 probe
  class T1 tooling
  class F0,F1,F2,F3 feature
  class R1 release
```

```mermaid
flowchart LR
  %% caption: v2.0.0 stages. The first four boxes repeat stages of the v1.0.0 chart. Border colours: probe purple-grey, tooling gold, design dark wine, feature copper, release green.
  P2("2.1.2 Probe: Mo Yuan") --> P4("2.3.1 Probe: Move catalog")
  R1("2.1.10 Release v1.0.0") -.-> P4
  P4 --> P5("2.3.2 Moves on player")
  P4 --> D1("2.3.3 Design: tempered moveset")
  P5 --> D1
  P5 --> F4("2.3.4 Tempered weapon creation")
  D1 --> F4
  T1("2.2.1 Test tools") --> F4
  R1 --> F4
  F4 --> F5("2.3.5 Mods Menu settings")
  F5 --> F6("2.3.6 Tempered damage")
  P3("2.1.3 Probe: Damage rules") --> F6
  F4 --> R2("2.3.7 Release v2.0.0")
  F5 --> R2
  F6 --> R2
  class P2,P3,P4 probe
  class T1 tooling
  class D1 design
  class P5,F4,F5,F6 feature
  class R1,R2 release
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
