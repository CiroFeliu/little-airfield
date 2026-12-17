# Design

## Context

See proposal.md for why. This design builds on the scene as `redraw-only-what-changes` leaves it: one retained node per thing (`ThingNode`), touched only when its frame, position or text changes, and the ground and its markings painted into one texture. The window draws at 15 frames per second, 6 when it isn't in front (`main.gd`).

What the code did before this change, at `fefc0bd`:

- `_process` in `airfield.gd` moves each plane with `move_toward` in a straight line to its target at `TAXI_SPEED` 60 ground pixels a second, so a plane going to build crosses grass, buildings and the runway's edge.
- A merged plane is drawn from `TAKE_OFF_SECONDS` at the start of the runway, speeding up and climbing; it never leaves its stand.
- Planes and mechanics that appear or go simply appear or go.
- The yellow lines are built by `GroundMarkings.lead_lines(layout)`: stand nose → lateral line → the hangar door's column → the hangar's lane → the taxiway, plus the line from the taxiway into the runway entry. The whole apron, from the top to the taxiway, is paved.
- Planes have four headings from two sprites, `plane_sw` and `plane_ne`, and their mirrors. The cat (`cat`) is drawn but not used. Mechanics have no walk.

## Goals / Non-Goals

**Goals:**

- Every move a reading causes reads as a plane taxiing or a person walking on the airfield, never as a jump.
- Godot's cost with an airfield at rest stays where `redraw-only-what-changes` leaves it.

**Non-Goals:**

- Path finding in general: the airfield's lines already are the network.
- Avoiding other planes while taxiing; they may pass over each other, ordered by depth.

## Decisions

### Routes follow the painted lines

A new `TaxiRoutes`, built from the layout, gives each hangar one trunk: its door, its lane, the taxiway, the runway entry and the runway. Each place joins the trunk with a short spur: a stand along its lead line, a parking spot straight down to the lane, anything else by the shortest axis-aligned way. A route is one spur, the stretch of trunk between both joints and the other spur reversed, without the detours where they overlap and with the paint's rounded corners. `GroundMarkings.lead_lines` takes its points from the same functions, so a plane always rolls on its paint.

Alternatives: a grid search over paved tiles, more general but its paths wouldn't follow the lines and need smoothing; straight moves that only avoid grass, which still cross buildings.

### A taxi is a position along a polyline

A `Trip` keeps a route and the time spent on it, with a soft start and stop. It moves at 40 ground pixels a second and lasts 12 s at most. `PlaneMotion` holds a plane's phase and `AirfieldTraffic` decides what each one does when a reading arrives or a phase ends; both run without a window, so they are tested headless. When the target changes mid-way, the new route starts where the plane is. A plane turns by quarters, so it never flips from one heading to the opposite one.

A moving plane draws itself again each time its position changes by a pixel. Moving its node instead would be cheaper, but `redraw-only-what-changes` found that it comes out one pixel off at half scales.

Planes live in the traffic, not in the reading: a take-off, a circuit or a plane rolling into its hangar ends even when the next reading no longer has its worktree.

### What taxis, and what is placed

A plane taxis when its own place changes for a reason of its worktree: new state, new queue position, or a new stand inside a hangar that didn't move. When a hangar's rectangle changes, because a project became busy or quiet, its planes are placed directly: moving buildings would need a story the airfield can't tell. Planes in the first reading are placed directly. A plane fades in and out over the last pixels before its hangar's door. When the whole project goes quiet its hangar becomes a shed at once, so its planes go with it without rolling in: the door they would use is gone.

### The take-off is a taxi and a roll

`TAKING_OFF` becomes two phases: a taxi from where the plane is to the start of the runway, then today's roll and climb. The take-off clock starts when the taxi ends, so a long taxi doesn't cut the roll short.

### A push is told from two fields, and flies a circuit

The feed reads each reading's `head` and `status.upstream.ahead`, and `StandMapper` compares them with the previous reading, as it already does for merges. Agents commit and push in one go, so commits waiting to be pushed are rarely seen; a new `head` with nothing ahead is the usual sign. A `git pull` on a work branch looks the same and gives one flight too many, which is accepted.

The circuit has five phases: taxi out, the same roll and climb as a merge, a fly-past from west to east high over the field with its shadow on the ground, a landing from the east that slows along the runway, and the taxi back through the entry. A target that changes meanwhile is only read in the last phase; a merge turns the circuit into the final take-off, and one that arrives during the landing makes the plane land and take off again. A second push during a circuit is ignored. A worktree whose agent left right after pushing is stored by then: its plane comes out, flies and rolls back in.

Alternatives: the opening of the pull request, which Taxilane doesn't report; every commit, too frequent to mean anything; taking off for good on a push, which would empty a stand whose agent may still be working.

### Mechanics walk along the same lines

A mechanic that appears starts at its hangar's door and walks the stand's lead line in reverse to its place, then takes its look. The three looks are three different people, so each has its own walk and nobody turns into someone else on arrival. One that goes walks back. Walking pace is half the taxi pace and its own set time is 8 s. Mechanics of a plane that taxis to or from a build keep today's behaviour: they stay beside it with their look. On a circuit they stay at the stand, and if the plane lands to go and build they walk to it. Taxilane doesn't identify agents, so when one of several leaves, the one that walks away is the one whose absence changes the fewest looks.

### Ambience is its own layer, driven by a seeded clock

`AirfieldAmbience` works out where everything is from `elapsed` and a seed, each element with its own random source, so the same second gives the same scene whatever the frame rate. Demo runs use a fixed seed; live mode takes it from the start time. The cloud lies under every shadow, so it darkens the ground and never covers a plane or a mechanic; it crosses in two minutes with one to three minutes between clouds. The cat lives on the strip of grass east of the apron, which trees and planes keep clear of, and moves every two and a half to four and a half minutes. The beacon is drawn over the tower's lamp, and the windsock goes from a breeze to a gust and back. Scenery stays as it was: only these four things move.

Alternatives: shader-driven clouds, smoother but a full-screen pass on every frame; birds or a vehicle, livelier but a vehicle reads as a plane and both are more noise.

### The art comes from Fable

The walk of each of the three mechanics (four frames, towards and away from the viewer, the other two headings by mirror), the cat's walk (four frames), a cloud shadow and the beacon's two frames are drawn in `tools/iso_art/` following the art direction page of the proof of concept. That work runs on Fable, so it is done in a Fable session. The new sheets take their colours from the palette the existing ones settle on, so adding them changes no sprite already approved. The cloud shadow uses the one shadow colour of the set; the scene softens it.

## Risks / Trade-offs

- [Planes pass over each other on a busy taxiway] → Depth order keeps it readable, and taxis are short.
- [A reading arrives every few seconds with demo rounds of 10 s] → The set time keeps every taxi shorter than a round.
- [Two layouts in a row move hangars and the planes jump] → Accepted: it is a re-layout of the field, not a move of a worktree.
- [A circuit lasts longer than a reading] → Its phases don't depend on new readings until it lands.
- [Constant motion raises the idle cost] → Only what moves draws itself again; the budget is checked with the benchmark.
- [Ambience distracts] → One cloud at most, a cat that mostly sleeps, and the owner judges it on a capture before the pull request.
- [`redraw-only-what-changes` changes shape before merging] → No scene code is written until it is in `main`.

## How it was checked

Besides the unit tests, 2,100 random readings of an invented airfield with 4 projects and 20 worktrees were played frame by frame: no plane or mechanic jumped between readings, and every plane ended at its place. One thing is accepted: when the plane of the last stand leaves and the airfield gets narrower, that stand is now just outside the concrete, so the plane rolls a short way over its edge.

Measured on 2026-12-17 on an Apple M4 Pro with Godot 4.8, a window of 2560×1440 at 15 frames per second on the laptop's screen. Percentages are of one core. Other sessions kept the machine's load average between 4 and 15, so single runs of the large airfield went from 2.8 % to 11.4 %.

| Variant | Demo | Large |
|---|---|---|
| Before this change, median of 3 runs | 2.0 % | 4.0 % |
| After, without ambience | 2.2 %, median of 5 | 3.4 %, median of 9 |
| After, with ambience | 2.1 %, median of 5 | 3.1 %, median of 9 |

The best run of the large airfield is 2.9 % in both. The scene's own work, measured headless with the large airfield, takes 0.92 to 0.94 % of a core without ambience and 0.94 to 0.96 % with it, so ambience costs about 0.02 points, within the budget of 0.5.

With live data, a real push of this branch made its plane fly one circuit, 56 s from its stand and back, and nothing else moved.

With the demo at rest, at 3 s of its timeline, a capture differs from the one before this change only at the beacon, the cat and the windsock.

## Migration Plan

None: there is no stored state. Rolling back is reverting the change.
