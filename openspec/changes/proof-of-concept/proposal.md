# Proposal

## Why

Little Airfield has its scope, decisions and data contract written down in [AGENTS.md](../../../AGENTS.md), but no app yet. This change builds the proof of concept that AGENTS.md defines under "Proof of concept", so the idea can be judged on a real screen: a cosy airfield you leave open and read at a glance.

There is no issue for it: the owner asked for it directly.

## What Changes

- A click on a plane or a mechanic opens that worktree with `taxilane open`, in the runner chosen in Taxilane's app (the owner asked for it: "if you click it, it does the same as Taxilane's Cmd+E on that worktree").
- A Godot 4.8 project at the root of the repository, with one airfield scene in isometric pixel art.
- Sprites made for this project: rendered from the art session's own models by a pipeline in the repository into isometric pixel art, with its palette recorded in `art-direction.md`. No asset pack.
- Reading Taxilane: `taxilane project list --json`, then `taxilane status --json` in each project's repository, polled off the main thread, one round at a time with a pause between rounds. Nulls, failing commands and a missing `taxilane` keep the airfield up and are shown on it.
- The state mapping of AGENTS.md "Data": a mechanic per agent in one of three states, builds on the runway or holding short in queue order, and a take-off when a branch is merged.
- An airfield that shows what is happening, so it stays readable with 30 projects and 80 worktrees: only active worktrees get a stand, worktrees with changes and no agent park close together with open panels, idle ones are stored in their hangar, and quiet projects become small sheds. Every worktree that exists is still shown. AGENTS.md's mapping row for uncommitted changes and the first PoC criterion change to match.
- A demo mode that plays invented fixtures covering every state, so the app, its captures and its tests run without Taxilane.
- Headless tests of the parsing and the state mapping, run by one command with a small test runner written here, documented in the README.
- Work goes first through a vertical slice in demo mode (one stand, one plane, one mechanic in its three states) that the owner sees before the rest is built.

Out of scope, as AGENTS.md says: a layout editor, character customisation, sound, starting or controlling agents beyond a click that opens a worktree, other data sources, a phone version and installers. Also out: grouping projects by Taxilane multirepo (Taxilane has no read command that lists multirepos), real-time 3D, animations beyond what tells the states apart, persisting anything between runs, and any setting other than demo mode on or off.

## Capabilities

### New Capabilities

- `taxilane-feed`: how the app runs Taxilane's read commands, how often, how it parses their output into a model of projects, worktrees, agents and builds, and how it reports failures.
- `airfield-scene`: what the airfield draws for that model: hangars, stands, planes, mechanics and their states, the runway queue and take-offs, and how problems with the feed are shown.
- `demo-mode`: how the app runs on invented fixtures instead of Taxilane, and what those fixtures must cover.

### Modified Capabilities

None.

## Impact

- New files: `project.godot`, scenes and scripts, generated sprites with their `.import` files, the sprite-generating script, the tests and their runner, invented fixtures, `CREDITS.md` (the palette and the art's origin) and a README section on how to run and test.
- New dependency on the machine: Godot 4.8 to run and test. Taxilane only for live data.
- Taxilane is not changed. Any gap found in its output goes under "Gaps found in Taxilane" in AGENTS.md.
