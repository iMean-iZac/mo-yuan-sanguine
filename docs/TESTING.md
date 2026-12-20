# Testing

How this mod is tested, written so that anyone who forks it can test their own changes the same
way. The overall process (plan, validation, build, test, pull request) is in
[WORKFLOW.md](WORKFLOW.md).

## Lexicon

Test cases use these words exactly as defined here, so their steps stay short. Add a word here
before using it in a case.

**Game actions**

| Word | Meaning |
| --- | --- |
| **Reload** | Return to the main menu and load the save, without quitting the game. |
| **Relaunch** | Quit the game completely and start it again. |
| **Bell point** | The in-game bell point the save loads at. Results name it so a round can start from the same place. |
| **Test save** | A save kept only for testing. It is never saved over during a round. |
| **Equip** | Select the weapon in the inventory and leave the menu. |

**Game states**

| Word | Meaning |
| --- | --- |
| **Tempered / untempered** | The tempering state of a weapon. When another weapon's tempering is the switch, its name follows in brackets: **tempered (Sanguine)** means the default Sanguine is tempered. Alone, it means the mod weapon's own tempering. |
| **NG+** | A save in New Game Plus. |
| **DSang** | The Default Sanguine: the base-game weapon (Infernal Rouge once tempered). The mod never changes it; its tempering is the switch. |
| **PrlgS** | The Prologue Sanguine: the weapon the prologue hands you, whose moves and look the mod's weapon carries: since 2026-12-20 the game's own prologue item `HeiMoShangPrologue`, which the mod gives the player. |
| **Reference weapon** | The damage baseline: DSang untempered for the untempered weapon, Infernal Rouge (DSang tempered) for the tempered weapon. See [Damage bench](#damage-bench). |

**Milestones**

A milestone is a key setup in the save that a test needs in order to be reproduced. Results name
it in the *Save context*. The list grows as stages need new ones; add a milestone here before a
case uses it.

| ID | Milestone | How to reach it |
| --- | --- | --- |
| M1 | Tempering unlocked | <filled in by the first probe> |

**Measuring**

| Word | Meaning |
| --- | --- |
| **Dummy** | The training dummy used for damage tests. |
| **Hit / damage instance** | A hit is one attack landing; one hit can deal several damage instances. |
| **Probe key** | The modifier chosen in the Mods Menu ***Probe keys*** row (Ctrl, Alt or AltGr) plus an F key, in test builds only. **Probe key+F9** starts a series. |
| **Series** | One run of inputs on the dummy for the [damage bench](#damage-bench), started with Probe key+F9. |
| **L1, L2 … / H / WP** | Light attack 1, 2 … in a chain; heavy attack; Weapon Art. **H(L3)** is the heavy that ends a chain after L3; **H1** is a heavy that opens one. |
| **Live log** | `UE4SS.log` in `PBZ\platform\steam\ue4ss\`, watched while playing with the test tools' `watch-log.ps1` (UE4SS starts a new log at each launch). |
| **Build tag** | The suffix in the mod's start-up log line, like `1.0.0+stage-2.1`, that names the dev build. |

**Verdicts**

| Word | Meaning |
| --- | --- |
| **Pass** | Everything in *Pass when* was seen, and nothing in *Must not see*. |
| **To confirm** | Looks right, but needs a second look or another run. |
| **Not pass** | Something expected was missing, or something forbidden appeared. |

## Set up to test

You need:

- Phantom Blade Zero, with the game build noted in each results file.
- UE4SS, Mods Menu and its UE4SS Bridge, at the versions listed in the README.
- ***Damage Lab***, the dummy-damage mod used in the TS rounds (how it is loaded is not written down yet), on the dummy, as a cross-check of the mod's hit log (see [Damage bench](#damage-bench)).
- Test saves: at least one **untempered** and one **tempered**, and an **NG+** save for stages
  that touch tempering. Keep a backup of each.

To install a dev build by hand, unzip it into the game's UE4SS `Mods` folder, check the mod is
enabled, then **relaunch**. The start-up log line shows the **build tag**: check it matches the
build under test before starting a round.

## Test layers

Three layers, cheapest first:

| Layer | Tool | Runs | Catches |
| --- | --- | --- | --- |
| Lint | [luacheck](https://github.com/lunarmodules/luacheck), settings in `.luacheckrc` | Locally before a dev build is shared (lifecycle step 4), then CI on the pull request | Globals, typos, unused variables |
| Unit tests | [busted](https://lunarmodules.github.io/busted/) on Lua 5.4, added to CI with the first stage that has code | Locally before a dev build is shared (lifecycle step 4), then CI on the pull request | Logic mistakes in the `logic/` modules |
| In-game round | The cases from the stage plan, with the live log open | By hand, once per dev build, before anything is pushed (lifecycle step 6) | Anything that touches the game |

Unit tests only cover code that doesn't call UE4SS, which is why the logic / game split in
[WORKFLOW.md](WORKFLOW.md#architecture-light-solid) is a hard rule. A failing test stops the
stage at lifecycle step 4 and fails the `build` check on the pull request.

## Rules for test rounds

- Never save the game during a test round.
- Every in-game case lists its steps, the log lines expected and the log lines that must not appear.
- A case passes only on what is seen in game and in the log, never on the code alone.
- Feature rounds test both **tempered** and **untempered**, and **NG+** when the stage touches tempering.
- Damage is always compared with the **reference weapon** in the same round.

## How a test case is written

Each case is one row in the stage plan's *In-game test cases* table:

| Column | What goes in it |
| --- | --- |
| **Case** | `<stage ID>-<n>`, for example `2.1.1-3`. |
| **Steps** | Numbered steps from the game's start, using the lexicon words. The first step names the save: **untempered**, **tempered** or **NG+**. |
| **Pass when** | What is seen in game and the exact log lines expected. |
| **Must not see** | Log lines or behaviour that fail the case. |

A damage case follows the [damage bench](#damage-bench) and names the expected ratio to the
**reference weapon**.

## <a id="damage-bench"></a>Damage bench

Damage is measured the same way every time, so a number from one round means the same in the
next. The mod writes every hit in the log, ***if*** [2.1.3 Probe: Damage rules](stages/2.1.3-damage-rules-probe.md) confirms
it can (Q7 Hit log); until then this is planned, not proven. The tester only plays the series cleanly.

![Damage bench: inputs for one weapon](images/damage-bench-inputs.png)

**Reference weapon, by tempering state:**

| Weapon under test | Reference weapon on the bench | Save |
| :--- | :--- | :--- |
| Untempered weapon (v1.0.0) | ***DSang untempered*** | untempered |
| Tempered weapon (v2.0.0) | ***Infernal Rouge*** (DSang tempered) | tempered |

Each round's plan says which rows it plays. A round on an untempered save ***never measures
Infernal Rouge*** on the bench, even if it reads Infernal Rouge's numbers.

**Setup, for each weapon** (the weapon under test first, then the **reference weapon**):

1. **Reload** the test save, **equip** the weapon, and walk to the **dummy** without fighting.
2. Stand **in front** of the dummy, close. No buffs, no items, no dodging during a series.

**Series:** press **Probe key+F9**, play the inputs, then wait 5 s. ***Assumed***, not yet checked: 5 s is enough for the
dummy's stagger and health to reset (2.1.3 checks it).

| Series | Inputs | Measures |
| :--- | :--- | :--- |
| A Light chain | L1 > L2 > L3 … at a steady rhythm until the chain ends by itself | each light position |
| B Chain finisher | L1 > L2 > L3 > H | H(L3) |
| C Heavy alone | H1, tapped (not held) | H1 |
| D Weapon Art | WP, gauge full | WP |

Play A, B, C, D, then again, until each has been played ***3 times*** (12 series per weapon). A
series that goes wrong (missed input, a hit from the side, the dummy breaks, a crit) is ***redone***:
press Probe key+F9 again. The bad one stays in the log and is left out.

**Reading it:**

- Each hit is a log line `hit <damage> · player montage <montage>`, so the move names itself.
  ***Damage Lab*** on screen is a cross-check, never the source.
- Per move: the ***median*** of its 3 tries. A spread over ***5 %*** between tries flags the move
  **To confirm**.
- The weapon is compared to the **reference weapon** measured ***in the same round***, as a
  ***ratio*** per move. Absolute numbers are never compared across rounds.
- The results file carries the damage sheet: move, weapon, tries 1 to 3, median, ratio, spread.

## Where results live

- One file per round: `docs/testing/results/<date>-<stage>-run<n>.md`, with the date as
  `YYYY-MM-DD`, committed on the stage branch (lifecycle step 7).
- A failed round keeps its file; the next run of the same stage is `run<n+1>`. The history stays
  complete, so anyone can see what failed and what changed.

## How a results file is written

Copy [the results template](testing/results/TEMPLATE.md). It has:

- **Summary:** what the round tests, and the result it is looking for.
- **Header:** stage, build tag, date, game build, UE4SS, Mods Menu and Mods Menu UE4SS Bridge versions, save type
  (**untempered**, **tempered** or **NG+**).
- **Save context:** for each save used, everything needed to load the same situation again:
  tempering, NG level, story progress, **milestone**, **bell point**, weapons equipped, other switches and
  Mods Menu settings.
- **Cases:** one row per case, with its verdict (**Pass**, **To confirm** or **Not pass**), the
  log lines that prove it, and notes.
- **Round verdict:** passed or not, and, if not, what changes before the next run.
- **Hypotheses:** ideas raised during the round, even a passed one: something fixed that
  revealed something else, an odd behaviour, a doubt. Each gets a follow-up (open, turned into a
  new case, or dropped with a reason), so the results files keep a history of potential test cases.

## Test tools

The test tools (an interactive test page and a live log watcher) live in their own public
repository, [mo-yuan-sanguine-test-skill](https://github.com/iMean-iZac/mo-yuan-sanguine-test-skill),
with a skill so maintainers of forks can use them too. Dev builds fetch them at a pinned tag and
checksum. The Tooling stage (see [the roadmap](ROADMAP.md)) builds them. The tools are a
convenience: cases and results stay plain Markdown that can be followed without them.
