# Results: stage <ID>, run <n>

<!-- Results template v1. Copy to docs/testing/results/<YYYY-MM-DD>-<stage ID>-run<n>.md. See docs/TESTING.md. -->

**Tested:** <one or two sentences: what this round checks, and what changed since the last run>

**Looking for:** <one or two sentences: the result that makes the round pass>

## Round setup

| | |
| :--- | :--- |
| **Stage** | <ID> · <name> |
| **Build tag** | `<version>+stage-<ID>` |
| **Date** | <YYYY-MM-DD> |
| **Game build** | <build number> |
| **UE4SS** | <version> |
| **Mods Menu** | <version> |
| **Mods Menu UE4SS Bridge** | <version> |
| **Save type** | <the round page's badges that are on, in this order: NG, NG+, Untempered, Tempered, Upgrades unlocked, Any save; "not given" when none> (details in *Save context* below) |

## Save context

<!-- One column per save used, precise enough for someone else to load the same situation.
     Tempering: when another weapon's tempering is the switch, name it in brackets, for example
     "tempered (Sanguine)". For the mod weapon's own tempering, write the state alone.
     Story progress: where the save is in the story, as the game shows it.
     Milestone: the key setup for this round, from the Milestones list in docs/TESTING.md. Bell point: the one the save loads at.
     Other switches: anything else that can change behaviour (difficulty, items, other mods). -->

| | Save 1 | Save 2 |
| --- | --- | --- |
| **Name / slot** | <name> / <slot> | |
| **Tempering** | <untempered / tempered> (<weapon>) | |
| **NG level** | <NG / NG+ / NG+2 ...> | |
| **Story progress** | <chapter> · last boss beaten: <boss> | |
| **Milestone** | <milestone ID> · <name> | |
| **Bell point** | <name> | |
| **Weapons equipped** | <weapon 1> (<level>), <weapon 2> (<level>) | |
| **Other switches** | <switch>: <value> | |
| **Mods Menu settings** | <setting>: <value>, or defaults | |

## Cases

| Case | Verdict | Evidence (log lines) | Notes |
| --- | --- | --- | --- |
| <ID>-1 | <Pass / To confirm / Not pass> | `[MoYuanSanguine] ...` | |

## Round verdict

**<Passed / Not passed>.** <If not passed: what changes before run <n+1>.>

## Hypotheses

<!-- Ideas raised during the round, even if it passed: something fixed that revealed something
     else, an odd behaviour, a doubt. Each one is a candidate test case for a later round. -->

| # | Seen during | Hypothesis | Could be tested by | Follow-up |
| --- | --- | --- | --- | --- |
| H1 | <case ID> | <what might be happening> | <a new case or a probe question> | <open / new case <ID> / dropped: why> |
