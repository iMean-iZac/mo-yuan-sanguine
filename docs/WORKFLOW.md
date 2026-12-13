# How this mod is built

Every change to the mod goes through the same stage workflow. It keeps quality the same from
stage to stage and lets anyone pick up the next stage without asking how things are done.

## Work breakdown

Work is split into **themes**, **subjects** and **steps**, numbered with dotted IDs:
theme `1`, subject `1.2`, step `1.2.3`, and a step's items `a`, `b`, `c`. A dependency is
written as the ID it waits on, for example "needs 1.1.3".

A **stage** is one step that changes the mod's code. Steps that only decide or write things
down follow the same lifecycle without the build and test parts.

## Stage lifecycle

1. **Plan:** a stage plan written from [the template](stages/TEMPLATE.md).
2. **Go:** I approve the plan. Nothing is branched or coded before that.
3. **Branch:** one branch per stage, from the latest `master`.
4. **Code and unit tests:** the pure Lua logic gets unit tests in the same commit.
5. **CI green:** the `build` check passes (lint and unit tests).
6. **Dev build:** the zip from the CI run, with the build tag set (see Versions).
7. **In-game test round:** the cases from the plan, run on a test page, with the live log open.
8. **Results recorded:** the round's results go in `docs/testing/results/`. A failed round
   loops back to step 4 on the same branch.
9. **Squash-merge:** one commit per stage on `master`.
10. **Status updated:** the stage is marked done on the status card.

## Testing

Three layers, cheapest first:

| Layer | Tool | Runs | Catches |
| --- | --- | --- | --- |
| Lint | [luacheck](https://github.com/lunarmodules/luacheck), settings in `.luacheckrc` | CI, every push | Globals, typos, unused variables |
| Unit tests | [busted](https://lunarmodules.github.io/busted/) | CI, every push | Logic mistakes in the pure Lua modules |
| In-game round | Test page + live log watcher | By hand, once per dev build | Anything that touches the game |

Unit tests only cover code that doesn't call UE4SS. That is why game access stays in its own
thin layer and the decisions live in plain Lua modules that can run outside the game.

In-game rounds read `UE4SS.log`. The test page tooling reads PBZModLoader's `loader.log` today
and gets a UE4SS mode before the first in-game round.

Rules for test rounds:

- Never save the game during a test round.
- Every in-game case lists its steps, the log lines expected and the log lines that must not appear.
- A case passes only on what is seen in game and in the log, never on the code alone.

## Branches, commits and versions

- One branch and one squash-merged commit per stage. `master` only changes through pull requests.
- Versions follow [Semantic Versioning](https://semver.org/): `MAJOR.MINOR.PATCH`.
- Test builds keep the release version and add a build tag (for example `1.0.0+stage-2.1`),
  printed in the mod's start-up log line. Releases have no build tag.
- `CHANGELOG.md` gets a line for every change players can notice.
- Each test round's results are saved as `docs/testing/results/<date>-<stage>-run<n>.md`.

## Definition of done

A stage is done when all of these are true:

- [ ] CI `build` is green on the merged commit.
- [ ] Its in-game test round passed and the results are committed.
- [ ] New and changed functions have their annotations (see the documentation rules in the Lua cheatsheet).
- [ ] README and CHANGELOG are updated when players would notice the change.
- [ ] Anything the stage changes in the game is undone when the mod stops or restarts.
- [ ] The status card shows the stage as done.
