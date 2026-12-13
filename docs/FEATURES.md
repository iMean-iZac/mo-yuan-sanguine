# Features

What the mod does for a player, feature by feature. Subject 1.2 of the work breakdown turns these
into stages (see [the roadmap](ROADMAP.md)). A feature whose design depends on what a probe finds
says so, and is settled once that probe is closed. **Depends on** names the probe a feature
waits for; the roadmap says which stage builds it.

Priorities: **Must** holds back the release; **Should** is planned for the release but can slip;
**Could** is done only if time allows.

## v1.0.0

### Must: v1.0.0 is not released without these

| ID | Feature | Done when (what a player sees) | Depends on |
| :--- | :--- | :--- | :--- |
| F1 | **Prologue moves while the Sanguine is untempered.** The Wooden Sanguine plays with the Prologue Sanguine's moves and look. | With the default Sanguine untempered, every attack of the Wooden Sanguine is the Prologue Sanguine's, with its look and trail. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |
| F2 | **Mo Yuan moves once the Sanguine is tempered.** The Wooden Sanguine plays a curated Mo Yuan moveset, without the black, grip and red attacks. | With the default Sanguine tempered, the Wooden Sanguine plays the curated Mo Yuan moves, and none of the black, grip or red attacks. | [2.1.2 Probe: Mo Yuan in the base game](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |
| F3 | **The switch between the two movesets.** Two options, decided from what probe 2.1.1 finds: **(1) preferred:** the moveset changes as soon as the Sanguine is tempered; **(2)** it changes at the next save load. | (1) Tempering the Sanguine changes the Wooden's moves without reloading. (2) After tempering, the next save load shows the new moves. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |
| F4 | **Damage.** The Wooden keeps its own damage multipliers and passives, scaled by a Damage scale setting, default **x0.75** (the TS version measured 300 damage at x0.75 against 280 for the default Sanguine). How weapon upgrades change damage is still unknown and needs a probe of its own before this is final. | At the default scale, the Wooden's damage on the dummy is close to the reference weapon's, measured in the same round. | [2.1.3 Probe: damage and weapon upgrades](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |
| F6 | **Safe to remove.** The mod never changes the save and never moves weapons between slots. | After removing the mod, the save loads with the Wooden Sanguine as in the base game. | none |
| F7 | **A start-up line** in `UE4SS.log` with the mod's version (and build tag in test builds). | `UE4SS.log` shows `[MoYuanSanguine]` and the version at every game start. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |

### Should: bonus, planned for v1.0.0 but can move to a later release

| ID | Feature | Done when (what a player sees) | Depends on |
| :--- | :--- | :--- | :--- |
| F5 | **Mods Menu settings:** Enabled, Look and Damage scale, as in the TS version. | Each setting shows in Mods Menu, is saved, and takes effect as its row says. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#theme-2-v100-on-the-wooden-sanguine) |

### Could

None yet.

### Test helper

| ID | Helper | Done when |
| :--- | :--- | :--- |
| H1 | **Moveset choice:** Auto (follows the Sanguine's tempering), Always Prologue, Always Mo Yuan. Shown in test builds only, so a round can test both movesets on one save. It is built as a normal Mods Menu setting, so it can become a player feature later. | In a test build, each choice gives the matching moves; in a release build the row is not shown. |

## Open decisions

- **Weapon Art.** Not decided yet. Ideas so far: untempered, Infernal Rouge's second state or the
  Prologue Sanguine's Art; tempered, the grip attack as the Art, with the untempered Art kept as a
  combo pattern. Until it is decided, v1.0.0 leaves the Weapon Art as the game does it.

## Not in v1.0.0

- A weapon of its own: a new inventory item, its name and picture (roadmap, Later).
- The weapon's own tempering mechanic.
- Damage auto-scaling, so players don't balance the weapon themselves.

Step 1.2.3 lists these in a **Later** section.
