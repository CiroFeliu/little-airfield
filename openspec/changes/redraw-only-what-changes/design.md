# Design

## Context

Measured on 2026-12-17 on an Apple M4 Pro with 12 cores and Godot 4.8, at `1cc358c`, before the painted names, ground markings and new layout of `418b287`. Other work was running on the machine, so small differences in CPU mean little. Percentages are of one core. The benchmark scripts weren't committed; they have to be repeated on the current code before and after this change.

### Drawing

Window of 2560×1440 at 15 frames per second, median of three runs of 6 s. "Large" is an invented airfield with 30 projects and 80 worktrees.

| Variant | Demo | Large |
|---|---|---|
| Empty window | 1.3 % | |
| Today | 4.2 % | 11.5 % |
| Scenery list cached | 3.5 % | 11.0 % |
| Ground painted into one texture | 3.8 % | not measured |
| One node per thing | 2.3 % | not measured |
| One node per thing and painted ground | 1.5 % | 2.1 % |

- `_draw` in `airfield.gd` takes 1.6 ms per frame with the demo and 3.8 to 5.4 ms with the large airfield. It is most of the cost.
- The ground is drawn once per plan, but its 16,000 to 21,000 tiles stay as commands the renderer walks on every frame. Painting it into a texture takes the render CPU from 0.24 to 0.05 ms and GPU time from 1.33 to 0.65 ms with the demo.
- The prototype didn't move planes or handle hover and clicks, so the real gain will be somewhat smaller.

### Memory

| Renderer | Footprint, demo at 1280×720 | Footprint, large at 2560×1440 | Video memory, large |
|---|---|---|---|
| Forward+ (today) | 495 MB | 534 MB | 225 MB |
| Mobile | 481 MB | not measured | not measured |
| Compatibility | 244 MB | 346 MB | 42 MB |

An empty Forward+ window already takes 475 MB, and the art only a few, so the memory is the engine's. Resident memory, the 275 MB first reported, leaves out most of what the GPU holds.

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

### The renderer is decided after measuring again

Two captures of the demo, one with each renderer, looked the same by eye; they weren't compared pixel by pixel. Compatibility spends more CPU preparing each frame (2.0 ms against 0.4 ms with the large airfield). The total came out higher too, 17.6 % against 11.5 %, but in a busier moment of the machine, when the empty window also measured higher. It also relies on OpenGL, which Apple has deprecated. It's adopted only if a clean run shows no loss of CPU.

## Risks / Trade-offs

- [Painting the ground stalls a frame] → The prototype took 15 to 36 ms, about the same as drawing the tiles today, and only when the plan changes.
- [The prototype didn't move planes or handle hover and clicks] → The real gain will be somewhat smaller; the benchmark measures the real thing.
- [It conflicts with `keep-last-reading` in `airfield.gd`] → That change only adds a cone and two tooltip lines; the second to land carries them over.

## Open Questions

- Does the compatibility renderer pay off with a clean measurement?
