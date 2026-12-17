# Proposal

## Why

Little Airfield is meant to stay open all day in the background. Measured on the owner's machine, reading Taxilane costs about 60 % of a core with 7 registered projects, and is estimated at more than a whole core with 30 projects and 80 worktrees. Godot itself is cheap next to that: 4 % of a core with the demo and 11 % with 30 projects. The owner asked for a study of what costs what and what to do about it. There is no issue for it.

## What Changes

**Read each project at its own pace.** Projects with something happening are read often, quiet ones rarely, and everything slows down while the window isn't in front. Nothing is read while the window is minimised.

The study also found what Godot's drawing costs. That part, one retained node per thing, the ground painted into a texture and possibly the compatibility renderer, became its own change, `redraw-only-what-changes`, so both can be built at the same time.

The largest gain is out of reach from here: one Taxilane command that reads every project at once, or keeps running and prints changes. It's recorded under "Gaps found in Taxilane" in [AGENTS.md](../../../AGENTS.md).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `taxilane-feed`: how often each project is read, and nothing while the window is minimised.

## Impact

- `src/feed/feed_poller.gd`, `src/feed/feed_round.gd`, `src/scene/live_feed.gd` and `src/scene/main.gd`.
- A quiet project that becomes active can take up to 2 minutes to show it, or 5 with the window in the background. Today it takes one round.
- It builds on `keep-last-reading`, which adds the last good reading of each project to the poller.

## Out of Scope

- Any change to Taxilane, or reading its files or the repositories' Git data directly.
- The art and its pipeline.
- What Godot draws on each frame, which is `redraw-only-what-changes`.
