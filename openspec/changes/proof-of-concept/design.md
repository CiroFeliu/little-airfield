# Design

## Context

The repository holds only documents. Scope, decisions and the data contract are in [AGENTS.md](../../../AGENTS.md); what is built is in `proposal.md` and the three specs. Godot 4.8 is the engine. The work is split into batches that separate sessions build in parallel, each in its own worktree branched from `feature/poc`, so this design fixes the contracts between them before any of them starts.

## Goals / Non-Goals

**Goals:**

- Three batches (art, feed, scene) that can be built at the same time and only meet through the contracts below.
- A vertical slice in demo mode that the owner sees before the rest is finished.
- Parsing and mapping as plain functions over data, so they are tested headless without a scene.

**Non-Goals:**

- Windows and Linux support. The PoC is run and checked on macOS only; nothing should block other systems, but nothing is done for them.
- Performance work beyond keeping commands off the main thread.

## Decisions

### Layout of the repository

```
project.godot
src/model/      the model classes (contract between feed and scene)
src/feed/       locating and running taxilane, polling, parsing
src/scene/      airfield scene, layout, mapping, demo timeline, capture
art/            generated PNG sprites and their .import files
tools/          the sprite generator
fixtures/       invented JSON, for the demo and the tests
tests/          test runner and tests
scripts/test.sh the one command that runs the tests
```

### Model (contract between feed and scene)

Plain `RefCounted` classes in `src/model/`, created by the scaffold before the batches start and only extended afterwards:

- `AirfieldModel`: `problem: String` (empty when fine, otherwise "Taxilane not found" or the `project list` failure), `projects: Array[ProjectModel]`.
- `ProjectModel`: `id`, `name`, `repository`, `problem: String` (its `status` failure, empty when fine), `worktrees: Array[WorktreeModel]`.
- `WorktreeModel`: `path`, `branch` (empty when detached), `is_main`, `folder_missing`, `problem` (from `statusProblem`), `uncommitted_changes: int` (-1 when unknown), `merged: bool`, `build_running: int` (0 when `build` is null), `build_waiting: int` (-1 when not waiting), `agents: Array[AgentModel]`.
- `AgentModel`: `name`, `state` as an enum `WORKING, BLOCKED, DONE, IDLE, UNKNOWN`; `null` and unknown strings map to `UNKNOWN`.

`agents[].activity` and `sessions` are never read into the model: they are the most private part of the output and the airfield doesn't need them.

### Feed

- `TaxilaneLocator` follows the order in the `taxilane-feed` spec.
- Taxilane lists no multirepos through a read command (they live in `~/.taxilane/multirepos.json`), so projects aren't grouped by multirepo; it goes under "Gaps found in Taxilane".
- `status --json` must run with the repository as working directory, and Godot's `OS.execute_with_pipe` takes no working directory. The runner calls `/bin/sh -c 'cd "$1" && shift && exec "$@"' sh <repo> <taxilane> status --json`, passing paths as positional arguments so no path is ever parsed by the shell. Alternative considered: a `--path` option in Taxilane, which doesn't exist and isn't ours to add; it goes under "Gaps found in Taxilane".
- Each command is started with `OS.execute_with_pipe(..., false)`, its output read until the process ends, and `OS.kill` after 20 seconds.
- Checked on macOS with Godot 4.8 (task 3.1) against `/bin/echo`, `/bin/sh` and `sleep`: output and exit code are read correctly, stdout and stderr come apart, UTF-8 arrives intact and `OS.kill` stops a `sleep 10` at the timeout. Two things shape the runner. The pipes must be drained while the process runs: a child writing more than the pipe buffer (about 64 KB) blocks forever if they are only read at the end. With `blocking` false, `get_buffer` returns at once with what is there, so the runner drains both pipes every 20 ms. And `OS.get_process_exit_code` must not be called after `OS.kill`, which already reaps the child and makes that call print an engine error. The fallback to blocking `OS.execute` isn't needed.
- `FeedPoller` owns one `Thread` that loops: run a round, hand the finished `AirfieldModel` to the main thread with `call_deferred`, sleep 10 seconds. Stopping sets a flag and waits for the thread. A round is a plain function `FeedRound.run_round(runner, taxilane) -> AirfieldModel`, with `taxilane` found again by `TaxilaneLocator` every round, so tests drive it with a fake runner that returns fixture text.
- A running `FeedPoller` stays alive through its own thread, so dropping the last reference doesn't stop it: whoever starts it calls `stop()` when it leaves the scene (`_exit_tree`). Rounds go to the main thread tagged with the poller's run, and a round that arrives after `stop()` is dropped there.
- A command killed at the timeout is killed alone: the `git` processes `taxilane` started may outlive it. Killing the whole process group would need a command other than Taxilane's, which the `taxilane-feed` spec rules out; a hung `git` ends on its own once its cause clears.
- `TaxilaneParser.parse_project_list(text)` and `parse_status(text, project)` return the model or a failure reason, never throw.

### Scene and mapping

- `StandMapper.map(model, previous_model) -> AirfieldView`, a pure function: per worktree, plane state (`PARKED`, `PANELS_OPEN`, `ON_RUNWAY`, `HOLDING`, `TAKING_OFF`, `DEPARTED`), holding position, mechanics with one of three looks (`WORKING`, `WAITING`, `RESTING`) and a warning flag; per project, open or closed hangar; and the tower sign. `TAKING_OFF` needs the previous round, hence `previous_model`. Holding order is `build_waiting` ascending, ties by project order then path.
- Scale (owner's machines reach 30 projects and 80 worktrees): the view sorts worktrees into active (stand on the apron), parked (no agent, changes) and stored (idle), and projects into busy (hangar) and quiet (shed). `PANELS_OPEN` becomes the parked plane and `DEPARTED` worktrees are dropped from the view. Each hangar carries its parked stands and a stored count; each shed carries its parked count. Alternatives considered: scrolling or zooming the camera, which a wallpaper-like scene can't rely on, and hiding idle worktrees entirely, which the owner ruled out ("if it exists, it's shown").
- The scene redraws from the `AirfieldView` it gets each round. Positions come from a layout function over the view, so the scene node tree is rebuilt only when the set of projects or worktrees changes.
- Layout, top to bottom: a back row of sheds (wrapping at the airfield's width), the hangars in a row with the tower at their west end, in front of each hangar its rows of stands and then one parking row where parked planes stand 24 px apart, a taxiway with the holding line starting at its east end, and the runway at the bottom where take-offs run west from the east end (in the isometric view this keeps the queue under the hangars instead of spreading the airfield sideways). Planes at stands and in parking face south; on the taxiway and runway a plane faces where it moves, and in the holding line it faces the head of the line.
- Scale in half steps from 1 to 3 times the screen's scale factor, the largest that fits what is drawn, with nearest filtering and `stretch` off, so pixels stay sharp. Whole steps alone jumped from 2 to 3 and left a third of the window unused; at half steps some art pixels are one screen pixel wider than others, which a capture enlarged showed to be invisible on a Retina screen.

### Paved ground and its markings

- The apron runs under every building, sheds and tower included. The taxiway and the runway end three tiles before the apron does, with the entry between them at that end.
- Every paved area starts and ends on the tile grid (`AirfieldLayout.snap_up`): the tiles with a line are chosen by row, so off the grid the lines disappear.
- What repeats is a tile (taxiway centreline, runway edges and dashes). What doesn't (curves, stand bars, holding position, threshold) is painted by `GroundMarkings` into one texture, only when the layout changes, so it costs nothing per frame.
- A yellow line goes from the taxiway to each hangar's door, with a branch to each stand. With several rows of hangars, the lines of the upper rows go round the west side.
- The runway number is written with the pixel font, read from a plane about to take off.
- The tower stands in front of the hangar row, on the west side: behind it, its height would shrink the whole scene's scale and cover the sheds.

### Names on hover, ground to the edges

- The owner found the always-on labels killed the scene's charm and asked for names written into the art: the project on the hangar's sign and the shed's board, the branch without its prefix on the plane's wing, in the art's pixel font and from the plates the art session measured (see "Names written on the sprites"). The scene paints them right after their sprite, so depth order, mirroring and the take-off's lift carry them. A name too long for its plate is cut; the whole name, and a closed hangar's reason, show while the pointer rests on the thing. Stands start 48 px in front of the hangars and the main plane stands 44 px out of its doorway, so neither covers a sign. The tower sign and a failed click's notice stay visible, since they ask for attention.
- The owner found the airfield used the window badly. The scene fits its scale to the bounds of what it draws, not of the projected plan, and paints grass, taxiway and runway, with scattered trees, past the plan to the window's edges, so no dark bands are left.

### Click to open a worktree

- The owner widened the PoC to include it. The scene records, while drawing, the screen rectangle of every plane and mechanic with its worktree's path; a left click picks the topmost one under the pointer. Rectangles taken from the drawing work the same in the flat and the isometric view.
- Live, `WorktreeOpener` runs `taxilane open <path> --json` on its own thread with the feed's `ProcessRunner`, at most one at a time; a click while one runs is ignored. With no runner flag Taxilane uses the runner chosen in its app, which is what Cmd+E does. A failure shows its first line on the airfield for a few seconds.
- In demo mode the paths are invented, so a click runs nothing.
- Alternative considered: opening only waiting mechanics. The owner asked for "that worktree", so any drawn plane or mechanic opens it.

### Mac app

- The owner asked to run it without Godot, on a work machine too, and signs with his own Developer ID. Godot exports a universal `.app`; `scripts/package_mac.sh` signs it with the hardened runtime, notarizes and staples it. The identity and the notary profile come from environment variables, so no name or team id is committed. The export leaves out tests, tools, `local/` and the feed fixtures, and includes the JSON data files (demo rounds, font, plates).
- Not an installer, which AGENTS.md leaves out: one app to copy. Publishing builds from CI is left for later.

### Isometric view

The owner rejected the flat top-down view after seeing it ("not even for the PoC"); the target look is the art session's isometric pixel-art render (`art-direction.md`). The layout stays a flat plan in "ground pixels" (16 per tile) and the scene projects it: a ground point `(x, y)` is drawn at `(x - y, (x + y) / 2)`, so one tile becomes a 32×16 diamond. Everything is drawn in order of `x + y` of its ground anchor, so nearer things cover farther ones. Directions: the flat plan's east (the runway) runs down-right on screen and its south (towards the runway) runs down-left.

Alternative considered: real-time 3D in Godot (low-resolution orthographic camera, outline and palette shaders). It would give rotations and altitude for free, but matching a hand-tuned pixel-art finish with shaders is slow and usually looks like cheap 3D; pre-rendered sprites keep the finish in the art pipeline, where it is decided.

### Art (contract between art and scene)

- Rendered by `scripts/render_art.sh` into `art/iso/`, from the models in `tools/iso_art/`, with its own palette recorded in `art-direction.md` and `CREDITS.md`. Running it twice gives the same bytes. The flat sprites in `art/` stay only until each isometric one exists.
- Every sprite is a PNG strip of frames laid out horizontally, imported with no filter. Its anchor is the ground point under the centre of its footprint: in the frame, the middle column, `(W + D) / 4` pixels above the bottom edge, for a footprint of `W×D` ground px. Planes are rendered facing down-left (the plan's south, towards the runway) and up-right (the plan's north, seen from behind); the scene mirrors them for down-right (east, along the runway) and up-left (west, the holding line). Mechanics face the viewer; the scene mirrors them so they face their plane.

| File | Frame | Frames | Footprint (ground px) | What |
|---|---|---|---|---|
| `art/iso/tiles.png` | 32×16 | 15 | 16×16 | grass, grass variant, apron, stand marking, taxiway, taxiway line, runway, runway centreline, grass with flowers, tall grass, cracked apron, worn apron, runway north edge, runway south edge, runway with skid marks |
| `art/iso/plane_sw.png` | 88×72 | 2 | 48×32 | Facing down-left, propeller still and turning |
| `art/iso/plane_sw_open.png` | 88×72 | 1 | 48×32 | The same with cowling and panels open |
| `art/iso/plane_ne.png` | 88×72 | 2 | 48×32 | Facing up-right, seen from behind, propeller frames |
| `art/iso/plane_sw_shadow.png` | 88×72 | 1 | 48×32 | Shadow of both down-left planes, drawn under them on the ground |
| `art/iso/plane_ne_shadow.png` | 88×72 | 1 | 48×32 | Shadow of the up-right plane |
| `art/iso/mechanic_working.png` | 48×48 | 4 | 16×16 | Turned to the right, wrench moving |
| `art/iso/mechanic_waiting.png` | 48×48 | 2 | 16×16 | Orange paddles up, arms crossing |
| `art/iso/mechanic_resting.png` | 48×48 | 2 | 16×16 | Turned to the right, sitting on a crate with a cup |
| `art/iso/hangar_open.png` | 160×136 | 1 | 96×64 | Doors open on the down-left face, dark inside |
| `art/iso/hangar_closed.png` | 160×136 | 1 | 96×64 | Doors shut |
| `art/iso/shed.png` | 64×64 | 1 | 32×32 | Small closed shed |
| `art/iso/tower.png` | 96×150 | 1 | 48×48 | Control tower |
| `art/iso/tail.png` | 40×32 | 1 | 8×8 | A stored plane's tail seen from behind, cut by the hangar's lintel and right door, with its shadow |
| `art/iso/cone.png` | 16×20 | 1 | 8×8 | Warning cone |
| `art/iso/toolbox.png` | 24×24 | 1 | 8×8 | Open toolbox |
| `art/iso/tree.png` | 40×56 | 1 | 16×16 | Round tree |
| `art/iso/bush.png` | 32×24 | 1 | 16×8 | Flowering bush |
| `art/iso/drums.png` | 40×32 | 1 | 16×16 | Two oil drums and a tyre |
| `art/iso/corner.png` | 48×48 | 1 | 16×16 | Parasol, crate with a mug, plant |
| `art/iso/cat.png` | 20×16 | 1 | 8×8 | Sleeping cat |
| `art/iso/pump.png` | 24×36 | 1 | 8×8 | Fuel pump |
| `art/iso/windsock.png` | 56×56 | 4 | 8×8 | Windsock moving |
| `art/iso/font.png` | 7 px tall | 1 | none | Pixel font, white, to be tinted; its table is `art/iso/font.json` |

`tail.png` is traced with the open hangar's front wall in place, so it only fits at `TAIL_SLOTS` (ground px from the hangar's left corner) and 10 ground px behind its front. The first slot is the one by the right door, `TAIL_SPOT` in `sprites.py`: it fills first, because each tail hides the cut of the one to its left. Moving the slots or the doorway means drawing it again.

`art/icon.png` is the app's icon, 1024×1024: the plane on the runway at 8 screen pixels per art pixel, inside macOS's rounded square (824 px, radius 185). The export preset and the window use it. It keeps the pipeline's full palette, so the 64-colour limit doesn't cover it.

#### Names written on the sprites

The sprites are blank where a name goes, and the scene writes it there with the pixel font, projected on the surface: the letters lean with a hangar's front and lie flat on a wing. `font.json` gives the font's `height`, the `spacing` between letters, the `narrowest` a text may be squeezed, the `fallback` letter for anything it lacks, and the `x` and `width` of each glyph in the strip. It only has capitals: the scene upper-cases the text. `plates.json` gives each plate, calculated from the models, so the scene reads it instead of copying these numbers:

| Sprite | `centre` | `right` | `down` | `length` | Letters that fit | `ink` | Text |
|---|---|---|---|---|---|---|---|
| `plane_sw` | 38.89, 25.71 | 1.049, 0.524 | -1.31, 0.655 | 37 | 11 | `17283a` | Branch |
| `plane_sw_open` | 38.89, 25.71 | 1.049, 0.524 | -1.31, 0.655 | 37 | 11 | `17283a` | Branch |
| `plane_ne` | 49.11, 20.6 | 1.049, 0.524 | -1.31, 0.656 | 37 | 11 | `17283a` | Branch |
| `hangar_open` | 46.48, 72.75 | 0.997, 0.499 | 0.0, 1.039 | 65 | 20 | `fff6da` | Project |
| `hangar_closed` | 46.48, 72.75 | 0.997, 0.499 | 0.0, 1.039 | 65 | 20 | `fff6da` | Project |
| `shed` | 17.68, 38.46 | 0.933, 0.467 | 0.0, 0.974 | 29 | 9 | `15111f` | Project |

- `centre` is the middle of the text in the frame. `right` and `down` say where one font pixel goes, in frame pixels, so they are the two axes of a `Transform2D`. `length` is the room in font pixels.
- The text is drawn centred through that transform (`Lettering.surface`), at the screen's resolution and not the art's: its strokes are finer than the sprite's pixels. At the art's own resolution, letters lying on a wing blur into each other.
- A text wider than `length` is squeezed along `right` down to `narrowest`, then cut letter by letter, dropping a separator left at the end, with no ellipsis. The hover label still shows the whole name.
- On a mirrored sprite the text isn't mirrored: `centre.x` becomes `frame width - centre.x`, and the signs of `right.y` and `down.x` change.
- On a wing, `down` is that of a level wing, not of the tilted one, so the letters of a plane seen from behind aren't flattened.
- The owner rejected a first version with upright letters stepping down the slope: they looked stuck on, not painted.
- `tools/iso_art/lettering.py` does the same for the sample scene that `scripts/render_art.sh <folder>` draws.

- Shadows fall straight down, so a mirrored sprite keeps a correct one. They are baked into each sprite in one translucent colour, except the planes', which are separate sheets with the plane's frame and anchor: during the take-off the scene keeps the shadow on the ground and lifts only the plane.
- The last seven rows are scenery with no meaning: the scene can place them anywhere outside the stands, or leave them out.
- The generator needs Blender's Python module (`bpy`, pinned in `tools/iso_art/requirements.txt`), which `uv` downloads into its own cache. It's only needed to draw the art again, never to run or test the app. Alternative considered: Godot's headless renderer, left out because headless runs draw nothing and it has no bevels, remeshing or curves to model with.
- The art session may change sizes in this table when its renders need it; the change goes in this table in the same commit, and the scene reads sizes from one place.
- The three mechanic looks differ in pose, in motion (fast wrench, wide paddle swing, almost still) and in colour (the paddles are the only orange on the field), so the spec's "at a glance" holds even at scale 1.
- Names on planes, hangars and sheds use the pixel font above. The other texts (hover labels, tower sign, notices) use Godot's default font at a small size with antialiasing off.

### Demo mode and captures

- `fixtures/demo/timeline.json` lists rounds, each with a duration and the `project list` and `status` JSON files it plays. A demo feed replaces the poller and hands each round to the same parser.
- User arguments (after `--`): `--demo`, `--capture <path>`, `--capture-after <seconds>`.
- Captures need a window, so the agent runs `godot --path . --screen 1 -- --demo --capture <path> --capture-after 3` on the secondary screen.

### Tests

- A small runner (`tests/run.gd`, a `SceneTree` script) loads every `tests/**/test_*.gd`, runs each method starting with `test_`, prints one line per failure and a total, and quits with 1 when any test fails. No third-party addon: the needs are small and it keeps the project free of dependencies.
- `scripts/test.sh` imports the project when `.godot/` is missing, runs the runner headless, and fails when the exit code is not 0 or the output contains `SCRIPT ERROR` or `ERROR:`.

### Batches

1. **Scaffold** (`feature/poc`, before the rest): `project.godot`, the folders, the model classes, the test runner, `scripts/test.sh` with one passing test, README section on running tests. Committed and pushed so the batches branch from it.
2. **Art** (own worktree): the generator, every sprite in the table, `CREDITS.md`.
3. **Feed** (own worktree): locator, runner, poller, parser, their tests with invented fixtures under `fixtures/feed/`, the live-data check.
4. **Scene** (`feature/poc`): mapping and its tests, layout, the scene drawn with placeholder rectangles until the art lands, demo timeline and captures. The vertical slice is shown to the owner as soon as art and scene meet.

Art and feed are merged into `feature/poc` when done; the batches only share the files of the scaffold, which they don't edit.

## Risks / Trade-offs

- [Art drawn by code looks crude] → The vertical slice is shown to the owner first; if it doesn't convince, the art batch iterates on the matrices only, with no change to the contract.
- [`OS.execute_with_pipe` behaves differently from the docs on macOS (process not ending, output buffered)] → The feed batch checks it first with a one-off script against `/bin/echo` and `sleep`, and falls back to blocking `OS.execute` inside the thread with `timeout` from coreutils if needed.
- [Holding positions read in different rounds per repository disagree] → Taxilane's build line is one first-in-first-out line across every repository (its `build` docs), but each repository's `status` is read at a slightly different moment, so two worktrees can briefly report the same place; ties are broken by project order and path, and the next round corrects it.
- [Parallel branches drift from the model] → The model classes are fixed in the scaffold; a batch that needs a new field adds it and says so in its hand-back, never renames one.

## Open Questions

- The take-off and taxi animations' exact timing: tuned by eye on the slice, no spec impact.

## Handoff (2026-12-17)

- `feature/poc` is pushed up to `bc6f704` (isometric plan and its art contract). Uncommitted: `src/scene/iso.gd` (projection, depth, origin, size, anchor offset), `src/scene/iso_sprite.gd` (sprite table and placeholder boxes) and `tests/unit/scene/test_iso.gd`; 114 tests pass. `airfield.gd` still draws the flat view.
- The owner rejected the flat view for the PoC; the target look is the art session's isometric render. Pre-rendered sprites were chosen over real-time 3D (see "Isometric view").
- Art sessions: `little-airfield-poc-art-craft` (worktree `poc-art-craft`) was asked for task 6.2 and to split work with `little-airfield-poc-art`; a `poc-art-iso` worktree also exists. Sprites arrive on their branches and are merged into `feature/poc`.
- Next, in order: 6.1 (switch `airfield.gd` to `Iso` and `IsoSprite`, draw in depth order, demo capture), 6.3, 6.4, merge 6.2, then group 5, `code-review high`, archive, update from `main`, pull request assigned to the owner.
- The owner approved the click that runs `taxilane open` on a worktree (task 7.1).

## Handoff (2026-12-17, night)

- `feature/poc` holds the whole PoC, pushed. The last commit fixes the nine findings of `code-review high` (opener timeout and stop, mechanics with their plane as the owner asked, cone for a main checkout, per-plane state pruned, merged worktrees with agents stay, multirepo status output counts as unreadable, headless capture refused, ad-hoc signing of unsigned builds); 146 tests pass.
- The Mac app builds, signs and notarizes with `scripts/package_mac.sh`; the identity and notary profile come from environment variables.
- Pending, in order: integrate the art session's tail redraw and app icon (asked to `poc-art-craft-33`, branch `feature/poc-art-craft`), a final demo capture and live run (tasks 5.1–5.3), archive the change, update from `main`, open the pull request assigned to the owner. `optimize-idle-cost` is planned next and archives after this change.
