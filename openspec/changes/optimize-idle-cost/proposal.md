# Proposal

## Why

Little Airfield is meant to stay open all day in the background. Measured on the owner's machine, reading Taxilane costs about 60 % of a core with 7 registered projects, and is estimated at more than a whole core with 30 projects and 80 worktrees. Godot itself is cheap next to that: 4 % of a core with the demo and 11 % with 30 projects. The owner asked for a study of what costs what and what to do about it. There is no issue for it.

## What Changes

Nothing here is implemented yet: this is the study and the plan. In order of gain against cost:

1. **Read each project at its own pace.** Projects with something happening are read often, quiet ones rarely, and everything slows down while the window isn't in front. Nothing is read while the window is minimised.
2. **Stop redrawing what doesn't move.** One retained node per thing, and the ground painted once into a texture. The airfield looks the same.
3. **Possibly, the compatibility renderer.** It takes about a third less memory. It needs a cleaner CPU measurement first.

The largest gain is out of reach from here: one Taxilane command that reads every project at once, or keeps running and prints changes. It's recorded under "Gaps found in Taxilane" in [AGENTS.md](../../../AGENTS.md).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `taxilane-feed`: how often each project is read.
- `airfield-scene`: what is drawn again on each frame.

## Impact

- `src/feed/feed_poller.gd`, `src/feed/feed_round.gd`, `src/scene/live_feed.gd`, `src/scene/main.gd` and `src/scene/airfield.gd`; `project.godot` if the renderer changes.
- A quiet project that becomes active can take up to 2 minutes to show it, or 5 with the window in the background. Today it takes one round.
- It builds on `proof-of-concept`, which has to be archived first.

## Out of Scope

- Any change to Taxilane, or reading its files or the repositories' Git data directly.
- The art and its pipeline.
