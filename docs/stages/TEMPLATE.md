# Stage <ID>: <name>

<!-- Copy this file to docs/stages/<ID>-<short-name>.md and fill every section.
     Delete a section only if it truly doesn't apply, and say why in one line.
     The type decides what the plan adds and when it passes: see "Stage types" in WORKFLOW.md. -->

**Type:** <Probe | Feature | Tooling | Release> · **Status:** Planned · **Depends on:** <needs ID, after ID, or none> · **Build tag:** `<version>+stage-<ID>`

## Goal

<!-- One or two sentences: what players or developers get when this stage is done, and why now. -->

## Scope

**In:**

- <what this stage changes>

**Out:**

- <what it deliberately leaves for later>

## Assumptions

<!-- Nothing is implied. List everything this plan takes for granted, where it comes from, and
     what checks it. Write "None" if there are none. -->

| ID | Assumption | Where it comes from | Checked by |
| :--- | :--- | :--- | :--- |
| A1 | <what is taken for granted> | <source, or "not seen yet"> | <question, case or log line> |

## Changes

| File or module | Change |
| --- | --- |
| `Scripts/...` | <what and why> |

## Unit tests

<!-- The pure Lua logic this stage adds or changes, and the cases that prove it. -->

- [ ] <function>: <case> → <expected result>

## Log lines

<!-- What the mod prints, so test rounds can check it. Prefix: [MoYuanSanguine] -->

| When | Line |
| --- | --- |
| <event> | `[MoYuanSanguine] ...` |

## In-game test cases

| Case | Steps | Pass when | Must not see |
| --- | --- | --- | --- |
| <ID>-1 | <numbered steps from the game's start> | <what is seen in game and in the log> | <forbidden log lines or behaviour> |

## Risks and how to undo

- **Risk:** <what could go wrong> · **Undo:** <how the mod or the player gets back to normal>

## Done when

- [ ] Everything in the [definition of done](../WORKFLOW.md#definition-of-done)
- [ ] <anything specific to this stage>
