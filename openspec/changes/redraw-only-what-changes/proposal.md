# Proposal

## Why

Little Airfield stays open all day in a corner of the screen. The study in `optimize-idle-cost` found that Godot's own cost, 4 % of a core with the demo and 11 % with 30 projects, is almost all `_draw` in `airfield.gd` walking every tile, tree, plane and mechanic on every frame. A prototype that kept one node per thing and painted the ground once brought it to 1.5 % and 2.1 %, close to an empty window. The owner asked for it in the MVP's first phase, next to the reading paces. There is no issue for it.

## What Changes

- Each plane, mechanic, building, tree and name becomes a retained node that is touched only when its frame, position or text changes.
- The ground and its markings are painted into one texture when the airfield's plan or the window's size changes.
- The airfield looks and behaves the same: depth order, names, hover, clicks, take-offs and the notice.
- A benchmark under `tools/` with an invented airfield of 30 projects and 80 worktrees, to measure before and after.
- The compatibility renderer is measured again with the machine idle and adopted only if it costs no CPU.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `airfield-scene`: what is drawn again on each frame.

## Impact

- `src/scene/airfield.gd`, `src/scene/label_layer.gd` and `src/scene/ground_markings.gd`, possibly new small scripts under `src/scene/`; `project.godot` if the renderer changes.
- A new benchmark under `tools/`.
- `keep-last-reading` adds a cone by a stale hangar's doors and two tooltip lines in `airfield.gd` at the same time; whichever lands second carries them over.

## Out of Scope

- How often Taxilane is read, which is `optimize-idle-cost`.
- The art and its pipeline: the sprites stay as they are.
- The plane taxiing to the runway instead of jumping, which is for the MVP's second phase.
