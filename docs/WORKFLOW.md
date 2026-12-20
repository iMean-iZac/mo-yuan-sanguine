# How this mod is built

The **maintainer** is whoever owns the repository or fork: they validate designs, run the
in-game rounds and merge.

Every change to the mod goes through the same stage workflow. It keeps quality the same from
stage to stage and lets anyone pick up the next stage without asking how things are done.

## Work breakdown

Work is split into **themes**, **subjects** and **steps**, numbered with dotted IDs:
theme `1`, subject `1.2`, step `1.2.3`, and a step's items `a`, `b`, `c`. A dependency is
written as the ID it waits on, for example "needs 1.1.3".

A **stage** is one step that changes the mod's code. Steps that only decide or write things
down follow the same lifecycle without steps 4 to 7: plan, go, draft shared, validated, then a
pull request.

## Stage lifecycle

Two gates: a design is validated before anything is implemented, and work is tested and
validated before anything is pushed. A pull request only ever holds validated, tested work, so
the pull requests are the record of what shipped.

**Design**

1. **Plan:** a stage plan written from [the template](stages/TEMPLATE.md), shared for review.
2. **Design validated:** the maintainer says go. Nothing is implemented before that.

**Build and test (nothing pushed)**

3. **Implement locally:** code and unit tests on a local branch from the latest `master`.
4. **Local checks:** luacheck and busted pass locally, the same checks CI runs.
5. **Dev build shared:** a dev zip with the build tag set (see Versions), shared with the test
   page and a summary of the changes.
6. **In-game test round:** the maintainer runs the cases from the plan, with the live log
   open. A failed case loops back to step 3 on the same branch.
7. **Results recorded:** the round's results go in `docs/testing/results/` on the local branch.
8. **Work validated:** the maintainer validates the tested result.

**Ship**

9. **Push and pull request:** one commit, pull request opened, CI `build` green.
10. **Squash-merge:** one commit per stage on `master`.
11. **Status updated:** the stage is marked done on the status card.

## Stage types

Every stage has one type. The type decides what its plan must add to
[the template](stages/TEMPLATE.md) and what "passed" means.

| Type | What it does | The plan adds | Passes when |
| --- | --- | --- | --- |
| **Probe** | Finds facts in the game. Strictly read-only: it changes nothing in the game or the save. | The questions to answer, and the log line that answers each one. | Every question is answered with log evidence, and the game behaves exactly as without the mod. |
| **Feature** | Changes what the mod does in game. | Unit tests for the logic, and the in-game cases. | Unit tests are green and every in-game case passed. |
| **Tooling** | Test page, log watcher, CI or scripts. Changes nothing in game. | A dry run: how to try the tool once. | The dry run works on the maintainer's PC. |
| **Design** | Decides how a feature should play before any code. Changes nothing in game. | The choices, the options weighed, and the findings each choice relies on. | The maintainer validates the design doc. |
| **Release** | Packaging, docs and store pages. | Zip layout, checksums, install steps, store page texts. | A clean install from the release zip passes the smoke cases. |

A probe's findings go in `docs/findings/<ID>-<short-name>.md`, so later stages can cite them.

### Naming

A stage keeps its step ID and gets its type as a tag, for example **2.1.1 · Probe**. Its plan
lives in `docs/stages/<ID>-<short-name>.md`, copied from the template. The order of the stages
is in [the roadmap](ROADMAP.md).

## Dependencies

A stage lists what it depends on in its plan's **Depends on** field:

- **Hard** (`needs 2.1.1`): the stage uses that stage's output or findings, so it can't start before
  it is done. This is how "no Feature without a passed Probe behind it" is checked.
- **Soft** (`after 2.1.1`): better in that order, but not blocking.

Rules for starting a stage:

- A stage with hard dependencies starts no work (no implementation, build or test) until every
  stage it needs is **closed**: squash-merged and marked done (lifecycle steps 10 and 11).
- Planning is never blocked: a stage's plan can be written and reviewed while the stages it needs
  are still open.
- Stages with no dependency between them may run in parallel, but it is not recommended. Even
  then, only one in-game round runs at a time, so results never mix builds.

Dependencies outside this repository are written down too:

- A stage that needs a test tool names its [test tools](TESTING.md#test-tools) version (pinned tag
  and checksum).
- A stage that relies on a probe's findings names the game build the probe ran on.

**When the game build changes**, probe 2.1.1 (UE4SS in this game) runs again before the next in-game
round. Later probes run again only if something they found breaks.

The dependencies of the planned stages are in [the roadmap](ROADMAP.md).

## Architecture: light SOLID

The mod follows the SOLID principles, implemented with the simplest Lua tools: modules, plain
tables and functions passed in. No class hierarchies, no frameworks.

### Three layers (hard rule)

| Layer | Folder | Does | May call UE4SS | Tested by |
| --- | --- | --- | --- | --- |
| Logic | `Scripts/logic/` | Every decision (which moveset, which scale, what to restore) | Never | Unit tests in CI |
| Game | `Scripts/game/` | Reads and writes the game; makes no decisions | Yes, only here | In-game rounds |
| Entry | `Scripts/main.lua` | Wires the layers together, registers hooks | Only to register hooks | In-game rounds |

A function that makes a choice goes in `logic/`. A function that touches the game goes in
`game/` and makes no choice. Dependencies point one way: entry → logic and game.

### The principles, the light way

| Principle | What we keep | How in Lua |
| --- | --- | --- |
| Single responsibility | One job per module | `logic/moveset.lua` decides, `game/weapons.lua` reads and writes, `log.lua` logs |
| Open/closed | Add behaviour without editing working code | Data tables: a new state is a new row in a config table, not a new `if` branch |
| Liskov substitution | Any stand-in can replace the real thing | A test fake has the same functions and return types as the game module, checked by its `---@class` contract |
| Interface segregation | Callers only see what they use | Each game module exposes 2 to 4 functions, not one big "Game" object |
| Dependency inversion | Logic never reaches for the game itself | `main.lua` passes the game module in (`moveset.new(game.player)`); tests pass a fake |

### Too heavy for Lua

- **Inheritance chains** built with metatables: slow lookups, unclear errors, nothing checks overrides.
- **Abstract base classes** that error on every method: the missing override only shows when that line runs in game. A `---@class` annotation is the contract instead.
- **An interface for a single implementation**: the test fake is the only other one needed.
- **Factories, DI containers, service locators**: `main.lua` wires by hand. Global registries also leak when UE4SS restarts mods, because it runs `main.lua` again.
- **Getters and setters for every field**: read fields directly; use functions only where a change must trigger something.
- **Event buses** for one or two listeners: call directly.
- **One module per tiny function**: group by job; every `require` path must match UE4SS's search rules.

An abstraction stays only if a test needs it (a fake) or a second real implementation exists
today. "Might need it later" isn't enough.

## Logging

- Every line starts with `[MoYuanSanguine]`, so the live log watcher can filter and colour it.
- Levels: `debug` (off in releases), `info`, `warn`, `error`. All logging goes through `log.lua`.
- The mod logs its start line with version and build tag, every state change once
  (for example "moveset -> Prologue"), and every error with what it was doing. Never once per tick.
- Each stage plan lists its log lines; in-game cases name the lines expected and the lines that must not appear.
- `UE4SS.log` is written in `PBZ\platform\steam\ue4ss\` and starts over at each launch. UE4SS's `print`
  doesn't end the line, so `log.lua` adds `\n`; a line break inside a message starts a bare line with no
  timestamp or prefix, so messages never contain one ([2.1.1 findings](findings/2.1.1-ue4ss.md)).

## Testing

How to test the mod, the words test cases use, and where results are kept are all in
[TESTING.md](TESTING.md).

## Nothing implied

Every document, plan, test page and message says things ***explicitly***:

- Every ***assumption*** is written in the plan's **Assumptions** table, with where it comes from
  and what checks it. An assumption is never written as a fact.
- Every ***scope limit*** or ***exclusion*** is written out, for example "Infernal Rouge is read for
  its numbers only and is not measured on the damage bench in this round".
- A reference to another version, mod or round ("as in the TS version") spells out what it means.

## Branches, commits and versions

- One branch and one squash-merged commit per stage. `master` only changes through pull requests.
- A branch is pushed only after its work is validated (lifecycle step 8).
- Versions follow [Semantic Versioning](https://semver.org/): `MAJOR.MINOR.PATCH`.
- Test builds keep the release version and add a build tag (for example `1.0.0+stage-2.1`),
  printed in the mod's start-up log line. Releases have no build tag.
- `CHANGELOG.md` gets a line for every change players can notice.
- Each test round gets its own results file (see [TESTING.md](TESTING.md#where-results-live)).

## Definition of done

A stage is done when all of these are true:

- [ ] CI `build` is green on the merged commit.
- [ ] Its in-game test round passed and the results are committed.
- [ ] New and changed functions have their annotations ([LuaCATS](https://luals.github.io/wiki/annotations/) `---@param`, `---@return`).
- [ ] README and CHANGELOG are updated when players would notice the change.
- [ ] Anything the stage changes in the game is undone when the mod stops or restarts. The one exception is a weapon item the mod gives when the player asks for it: once the game is saved it stays as a normal game item, as F6 Safe to remove in [the features](FEATURES.md) allows (iMean-iZac, 2026-12-20).
- [ ] The status card shows the stage as done.
