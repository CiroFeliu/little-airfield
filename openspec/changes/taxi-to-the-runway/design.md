# Design

## Context

See proposal.md for why. This design builds on the scene as `redraw-only-what-changes` leaves it: one retained node per thing (`ThingNode`), touched only when its frame, position or text changes, and the ground and its markings painted into one texture. The window draws at 15 frames per second, 6 when it isn't in front (`main.gd`).

What the code does today, at `9a09f7b`:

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

A new `TaxiRoutes`, built from the layout, gives each place a path to the taxiway: a stand along its lead line, a hangar door straight down its lane, a parking spot north to its hangar's lane and along it to the door's column, a holding place straight onto the taxiway, a runway slot through the entry. A route between two places is the first path, the taxiway between their joints, and the second path reversed. Its points come from the same function as the lines, so a plane always rolls on its paint, rounded corners included. `GroundMarkings.lead_lines` is split so both use one source.

Alternatives: a grid search over paved tiles, more general but its paths wouldn't follow the lines and need smoothing; straight moves that only avoid grass, which still cross buildings.

### A taxi is a position along a polyline

Each moving plane keeps its route and the distance covered. Each frame it advances by the taxi pace, or by the route's length divided by the set time when that is faster, and its heading is the direction of the segment it is on. The set time starts at 12 s and the pace at 40 ground pixels a second, tuned on captures. When the target changes mid-way, the new route starts with the shortest axis-aligned way from where the plane is to the nearest point of the new route; the whole apron is paved, so that stays on paved ground. Only the node's position changes while it moves, plus its frame on a turn, so a taxi never draws the plane again except when it turns.

### What taxis, and what is placed

A plane taxis when its own place changes for a reason of its worktree: new state, new queue position, or a new stand inside a hangar that didn't move. When a hangar's rectangle changes, because a project became busy or quiet, its planes are placed directly: moving buildings would need a story the airfield can't tell. Planes in the first reading are placed directly. A plane that goes into its hangar is hidden once it reaches the doorway, like the stored tails.

### The take-off is a taxi and a roll

`TAKING_OFF` becomes two phases: a taxi from where the plane is to the start of the runway, then today's roll and climb. The take-off clock starts when the taxi ends, so a long taxi doesn't cut the roll short.

### A push is told from two fields, and flies a circuit

The feed reads each reading's `head` and `status.upstream.ahead`, and `StandMapper` compares them with the previous reading, as it already does for merges. Agents commit and push in one go, so commits waiting to be pushed are rarely seen; a new `head` with nothing ahead is the usual sign. A `git pull` on a work branch looks the same and gives one flight too many, which is accepted.

The circuit has five phases: taxi out, the same roll and climb as a merge, a fly-past from west to east high over the field with its shadow on the ground, a landing from the east that slows along the runway, and the taxi back through the entry. A target that changes meanwhile is only read in the last phase; a merge turns the circuit into the final take-off. A second push during a circuit is ignored.

Alternatives: the opening of the pull request, which Taxilane doesn't report; every commit, too frequent to mean anything; taking off for good on a push, which would empty a stand whose agent may still be working.

### Mechanics walk along the same lines

A mechanic that appears starts at its hangar's door and walks the stand's lead line in reverse to its place, then takes its look. The three looks are three different people, so each has its own walk and nobody turns into someone else on arrival. One that goes walks back. Walking pace is half the taxi pace and its own set time is 8 s. Mechanics of a plane that taxis to or from a build keep today's behaviour: they stay beside it with their look. On a circuit they stay at the stand.

### Ambience is its own layer, driven by a seeded clock

`AirfieldAmbience` owns a few nodes: one cloud shadow between the ground and the things, so it darkens the ground and never covers a plane or a mechanic; the cat among the things, ordered by depth; the beacon, a small node on the tower; and the windsock's pace. Everything follows `elapsed` and a fixed seed, so demo runs repeat; in live mode the seed comes from the start time. Clouds cross in about two minutes with one to three minutes between them. The cat walks on grass and the apron's edge between spots chosen away from stands, holding places and routes.

Alternatives: shader-driven clouds, smoother but a full-screen pass on every frame; birds or a vehicle, livelier but a vehicle reads as a plane and both are more noise.

### The art comes from Fable

The walk of each of the three mechanics (four frames, towards and away from the viewer, the other two headings by mirror), the cat's walk (four frames), a cloud shadow and the beacon's two frames are drawn in `tools/iso_art/` following the art direction page of the proof of concept. That work runs on Fable, so it is done in a Fable session. The new sheets take their colours from the palette the existing ones settle on, so adding them changes no sprite already approved. The cloud shadow uses the one shadow colour of the set; the scene softens it.

## Risks / Trade-offs

- [Planes pass over each other on a busy taxiway] → Depth order keeps it readable, and taxis are short.
- [A reading arrives every few seconds with demo rounds of 10 s] → The set time keeps every taxi shorter than a round.
- [Two layouts in a row move hangars and the planes jump] → Accepted: it is a re-layout of the field, not a move of a worktree.
- [A circuit lasts longer than a reading] → Its phases don't depend on new readings until it lands.
- [Constant motion raises the idle cost] → Moving nodes only change their transform; the budget is checked with the benchmark.
- [Ambience distracts] → One cloud at most, a cat that mostly sleeps, and the owner judges it on a capture before the pull request.
- [`redraw-only-what-changes` changes shape before merging] → No scene code is written until it is in `main`.

## Migration Plan

None: there is no stored state. Rolling back is reverting the change.

## Open Questions

- The exact taxi pace, walking pace and set times, tuned on captures.
