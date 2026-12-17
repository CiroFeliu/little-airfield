# Design

## Context

The study in `optimize-idle-cost` measured a prototype at `1cc358c`. This change measured again on the current code, before and after, with `tools/benchmark.sh` on 2026-12-17: an Apple M4 Pro with 12 cores, Godot 4.8, a window of 2560×1440 at 15 frames per second on the laptop's screen, median of three runs of 6 s after 2 s of warm-up. "Large" is the benchmark's invented airfield with 30 projects and 80 worktrees. Percentages are of one core.

The machine wasn't idle: other sessions kept its load average between 7 and 30, so differences under one point mean little. The three variants ran interleaved, one after the other, so they shared the same conditions.

### Drawing

| Variant | Empty window | Demo | Large |
|---|---|---|---|
| Before, Forward+ | 2.2 % | 5.8 % | 7.8 % |
| After, Forward+ | 1.7 % | 2.3 % | 2.7 % |
| After, compatibility | 1.5 % | 2.2 % | 3.8 % |

- Before, the airfield's `_draw` walked every tile, tree, plane and mechanic on every frame, and the renderer walked the ground's 16,000 to 21,000 tiles again on every frame. Render CPU was 0.26 ms with the demo and 0.37 ms with the large airfield; GPU time 1.5 to 2.0 ms.
- After, render CPU is 0.08 ms and 0.14 ms, and GPU time about 1 ms. The scene's own work each frame is 0.57 ms with the large airfield, measured headless: collecting the 133 things that can move and touching only those that changed.
- The benchmark doesn't print `_draw` time alone: Godot's process-time monitor counted the frame's wait under load and gave values from 4 to 69 ms for the same run. It prints the process's CPU per frame and the renderer's CPU and GPU time instead.

### Memory

Footprint with the window of 2560×1440, from `vmmap`:

| Renderer | Empty window | Demo | Large |
|---|---|---|---|
| Forward+ | 518 MB | 541 MB | 549 MB |
| Compatibility | 325 MB | 384 to 398 MB | 409 MB |

The memory is the engine's: the art adds about 25 MB, and this change doesn't move it.

## Goals / Non-Goals

**Goals:**

- Godot stays close to the cost of an empty window, whatever the number of projects.
- The airfield looks the same, pixel for pixel where the timeline is the same.

**Non-Goals:**

- Changing the art, the layout or the animations.

## Decisions

### One node per thing, and the ground in a texture

Each plane, mechanic, building and tree becomes a node that changes only when its frame, position or text does. The ground and its markings are painted into one image when the plan or the window changes. Order by depth, names, hover and clicks keep working as they do.

Alternatives considered: caching only the scenery list, which gained nothing that stands out from the noise; `MultiMesh` for the trees, unnecessary once nodes bring the cost to the floor; `low_processor_mode`, which gained nothing visible while a mechanic moves.

### The things keep their order by depth without sorting every frame

Things that never move (buildings, sheds, tails, toolboxes, trees, drums, the pump) are collected and sorted when a round arrives; trees and bushes only when the plan changes. Things that can move (planes, shadows, cones, mechanics, the windsock and take-offs) are collected every frame, which is cheap, and each node is touched only when its frame, position or text changes. The nodes are put in depth order again only when a thing appears, goes or changes depth, by merging the two sorted lists. Shadows keep their own layer under everything, as before.

Each node draws at the same coordinates the old `_draw` used, under the airfield's transform, instead of being moved with its own position: with half scales (2.5, 3.5) a node's own transform is rounded to the pixel separately, and the planes came out one pixel off.

### The ground is painted by Godot itself, into a viewport

The ground is drawn with the same code as before into a `SubViewport` the size of the window, under the airfield's transform, and that viewport renders once each time the plan, the airfield's place in the window or the window's size changes. Painting the tiles into an `Image` on the CPU would have had to reproduce the runway number, which is drawn through a skewed transform, and the scaling, pixel for pixel.

### Forward+ stays

Measured again with both renderers, compatibility cost the same CPU with the demo and more with the large airfield (3.8 % against 2.7 %, with render CPU 0.85 ms against 0.14 ms), so it isn't adopted. It would save about 140 to 200 MB of footprint, and its captures differ from Forward+'s by at most 1/255 in a channel. It also relies on OpenGL, which Apple has deprecated.

### How it was checked

Demo captures at 3, 12, 14, 22, 24 and 33 s of the timeline, taken with `--fixed-fps 15` so that both runs see the same moments, are identical pixel for pixel before and after, and so are captures of the large airfield and of the demo at 1280×720 and 1700×1000, where the scale is fractional.

## Risks / Trade-offs

- [Painting the ground stalls a frame] → It draws the same tiles the old code drew on every frame, and only when the plan or the window changes.
- [The ground's viewport keeps a texture the size of the window] → About 15 MB at 2560×1440, within the noise of the footprint.
- [It conflicts with `keep-last-reading` in `airfield.gd`] → That change only adds a cone and two tooltip lines; the second to land carries them over.

## Open Questions

None.
