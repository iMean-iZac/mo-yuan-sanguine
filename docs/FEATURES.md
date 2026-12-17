# Features

What the mod does for a player, feature by feature. Subject 1.2 of the work breakdown turns these
into stages (see [the roadmap](ROADMAP.md)). A feature whose design depends on what a probe finds
says so, and is settled once that probe is closed. **Depends on** names the probe a feature
waits for; the roadmap says which stage builds it.

Priorities: **Must** holds back the release; **Should** is planned for the release but can slip;
**Could** is done only if time allows.

## v1.0.0: the untempered weapon

### Must: v1.0.0 is not released without these

| ID | Feature | Done when (what a player sees) | Depends on |
| :--- | :--- | :--- | :--- |
| F1 | ***Prologue moves*** **while the Sanguine is** ***untempered***. The Wooden Sanguine plays with the Prologue Sanguine's moves and look. | With the default Sanguine untempered, every attack of the Wooden Sanguine is the Prologue Sanguine's, with its look and trail. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#s2-1-1) |
| F4 | ***Damage***. The Wooden ***starts from DSang's values*** (iMean-iZac, 2026-12-15) and keeps its own passives; a Damage scale setting multiplies the result. Which DSang values are copied, and the default scale, are ***not decided yet***: [2.1.6 Untempered damage](ROADMAP.md#s2-1-6) decides them from [2.1.3 Probe: Damage rules](ROADMAP.md#s2-1-3). (The TS version used the Wooden's own multipliers at ***x0.75***, measured at 300 damage against 280 for DSang; that is a past measurement, not a target.) Each moveset is tuned once it is final: ***untempered in v1.0.0***, ***tempered in v2.0.0***. | The Wooden's damage over time on the dummy is close to the reference weapon's (DSang untempered for v1.0.0, Infernal Rouge for v2.0.0), measured in the same round on the [damage bench](TESTING.md#damage-bench). How close is decided in 2.1.6. | [2.1.3 Probe: Damage rules](ROADMAP.md#s2-1-3) |
| F6 | ***Safe to remove***. The mod never changes the save and never moves weapons between slots. | After removing the mod, the save loads with the Wooden Sanguine as in the base game. | none |
| F7 | **A** ***start-up line*** in `UE4SS.log` with the mod's version (and build tag in test builds). | `UE4SS.log` shows `[MoYuanSanguine]` and the version at every game start. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#s2-1-1) |

### Should: bonus, planned for v1.0.0 but can move to a later release

| ID | Feature | Done when (what a player sees) | Depends on |
| :--- | :--- | :--- | :--- |
| F5 | ***Mods Menu settings***: ***Enabled*** (the mod changes the Wooden or leaves it as in the base game), ***Look*** (the Wooden also takes the PrlgS look and trail, or keeps its own) and ***Damage scale*** (a multiplier on the Wooden's damage). The same three rows the TS version had. | Each setting shows in Mods Menu, is saved, and takes effect as its row says. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#s2-1-1) |

### Could

None yet.

## v2.0.0: the tempered weapon

### Must: v2.0.0 is not released without these

| ID | Feature | Done when (what a player sees) | Depends on |
| :--- | :--- | :--- | :--- |
| F2 | ***Tempered moveset*** **once the Sanguine is** ***tempered***. A designed mix of ***Prologue Sanguine***, ***Mo Yuan*** and ***Chaos Blade*** moves that keeps the chain fluent, without Mo Yuan's black, grip and red attacks. The [tempered moveset design doc](ROADMAP.md#s2-3-3) says which moves. | With the default Sanguine tempered, the Wooden Sanguine plays the moves of the design doc. | [2.3.1 Probe: Move catalog](ROADMAP.md#s2-3-1)<br>[2.3.2 Feature: Moves on player](ROADMAP.md#s2-3-2)<br>[2.3.3 Design: Tempered moveset](ROADMAP.md#s2-3-3) |
| F3 | **The** ***switch*** **between the two** ***movesets***. Two options: ***(1) preferred:*** the moveset changes as soon as the Sanguine is tempered; ***(2)*** it changes at the next save load. [2.3.4 Tempered weapon creation](ROADMAP.md#s2-3-4) answers the Live switch question (moved from 2.1.2) and picks one. | (1) Tempering the Sanguine changes the Wooden's moves without reloading. (2) After tempering, the next save load shows the new moves. | [2.1.1 Probe: UE4SS in this game](ROADMAP.md#s2-1-1) |
| F4 | ***Damage*** for the tempered moveset, as in v1.0.0. | As in v1.0.0, with the default Sanguine tempered. | [2.1.3 Probe: Damage rules](ROADMAP.md#s2-1-3) |

### Test helper

| ID | Helper | Done when |
| :--- | :--- | :--- |
| H1 | ***Moveset choice*** (built in [2.3.5 Mods Menu settings (tempered)](ROADMAP.md#s2-3-5)): Auto (follows the Sanguine's tempering), Always Prologue, Always tempered. Shown in test builds only, so a round can test both movesets on one save. It is built as a normal Mods Menu setting, so it can become a player feature later. | In a test build, each choice gives the matching moves; in a release build the row is not shown. |

## Open decisions

- ***Untempered Weapon Art.*** Not decided yet: the wish is an Art **better than** Infernal
  Rouge's. Until it is decided, the mod leaves the Weapon Art as the game does it, in both
  tempering states.

## Later

Wanted, but not in v1.0.0 or v2.0.0. **Next** is the following version (roadmap Later, to become Theme 3);
**Later** waits for v2.0.0 and the item it names; **Idea** has no plan yet and waits for more
experience with modding this game.

| ID | Feature | When | Why it waits, and what for |
| :--- | :--- | :--- | :--- |
| L1 | ***A weapon of its own:*** a new inventory item carries the moveset, and the Wooden Sanguine goes back to normal. | Next | Waits for v2.0.0 and a probe of new items: a new weapon table row, save safety if the mod is removed, and whether the item **survives the NG to NG+ transition**. |
| L2 | ***Its own identity:*** name and inventory picture. | Next | Waits for L1 A weapon of its own (same probe and version). The picture needs a **cooked `.pak`**. |
| L3 | ***Tempered Weapon Art:*** Mo Yuan's **grip** (the ground punch). | Later | Not needed for v2.0.0. Waits for the Untempered Weapon Art decision and [2.1.2 Probe: Mo Yuan in the base game](ROADMAP.md#s2-1-2). Until then the tempered state keeps the untempered Art. |
| L4 | ***Damage auto-scaling:*** the Wooden matches a reference weapon by itself, capped by story progress. | Later | Waits for [2.1.3 Probe: Damage rules](ROADMAP.md#s2-1-3) and for Milestones. For now, the **Mods Menu Damage scale** with the TS version's measures is enough. |
| L5 | ***Sounds patch.*** | Later | Waits for a **sounds probe** (read-only): where the Sanguine's sounds live, and whether Lua can swap them or they need a cooked `.pak`. The probe decides its priority. |
| L6 | ***Player moveset choice:*** H1 Moveset choice (test helper) offered to players. | Idea | H1 stays **test-only** for now. As a player setting, "Always tempered" **skips the tempering gate**, and each value needs its own in-game cases on every save type. |
| L7 | ***Own tempering mechanic*** for the new weapon, instead of reading DSang's. | Idea | Waits for more experience. It **must carry the tempered state into NG+**, which DSang's tempering does for free. |
| L8 | ***Mixed tempered moveset:*** mix moves from other player weapons into the tempered moveset. First candidate: the ***Chaos Blade*** (item `CiGuHunDun`, config `.../Weapon/ChaosBlade/Weapon_Hun_CiGuHunDunJian`, seen in the 2.1.2 run 3 log). | Now F2 | Moved into ***F2 Tempered moveset*** (v2.0.0): the design doc picks the moves. |
