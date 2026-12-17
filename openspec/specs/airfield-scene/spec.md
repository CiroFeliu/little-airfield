# airfield-scene Specification

## Purpose

Draws the model of projects, worktrees, agents and builds as one pixel-art airfield that can be read at a glance, following the mapping in AGENTS.md "Data".

## Requirements

### Requirement: The airfield shows what is happening
A worktree SHALL be active when it has agents, a build running or waiting, a missing folder or unreadable status, or a take-off in progress. Only active non-main worktrees SHALL get a stand on the apron; their branch, without its prefix, SHALL be written on the plane's wing in the art's pixel font, and the whole branch SHALL show while the pointer rests on the plane. Every other worktree that exists SHALL still be shown, parked or stored, as the requirements below say.

#### Scenario: Eighty worktrees, five active
- **WHEN** a project has 80 worktrees and 5 of them have agents
- **THEN** 5 stands are drawn on the apron and the other 75 are parked or stored

### Requirement: The ground reads as an airfield
Every hangar, shed and the tower SHALL stand wholly on paved ground. A yellow line SHALL join the taxiway to every hangar's door and every stand, and SHALL stay on paved ground. The runway SHALL show its edges, its centreline and the end where take-offs start.

#### Scenario: Several rows of hangars
- **WHEN** the busy projects need more than one row of hangars
- **THEN** every hangar has its line to the taxiway, and none crosses the grass

### Requirement: Hangars for busy projects
A project SHALL get a full hangar, with its name written on the hangar's sign, when any of its worktrees is active or its `status` failed. Hangars SHALL follow the order `project list` gives. The main checkout's plane SHALL stand in its hangar's doorway when it is active.

#### Scenario: Two busy projects
- **WHEN** project A has its main checkout and two other worktrees with agents, and project B has only its main checkout with an agent
- **THEN** two hangars are drawn, A to the left of B, each with its main plane in the doorway, and two stands in front of A

### Requirement: Parked planes
A worktree with no agents and `status.uncommittedChanges` above 0 that is not otherwise active SHALL be parked: its plane with open panels and no mechanic, close to its neighbours in a parking row in front of its project's hangar. In a quiet project it SHALL be an open toolbox next to the project's shed.

#### Scenario: Left mid-work in a busy project
- **WHEN** a busy project has three worktrees with no agents and uncommitted changes
- **THEN** three planes with open panels stand close together in its parking row, with nobody around

#### Scenario: Left mid-work in a quiet project
- **WHEN** a quiet project has two worktrees with no agents and uncommitted changes
- **THEN** two open toolboxes are drawn next to its shed

### Requirement: Stored planes
A worktree with no agents, no uncommitted changes, no build and no problem, and not merged, SHALL be stored inside its project's hangar. The doorway SHALL show one tail per stored worktree, up to three.

#### Scenario: Five idle worktrees
- **WHEN** a busy project has five idle worktrees besides its active ones
- **THEN** three tails show in its doorway and no stand is drawn for them

### Requirement: Quiet projects are sheds
A project with no active worktree and no failed `status` SHALL be a small shed in a row behind the hangars, which wraps onto more rows when it is wider than the airfield. Sheds SHALL follow the order `project list` gives.

#### Scenario: Thirty projects, three busy
- **WHEN** 30 projects are registered and 3 have active worktrees
- **THEN** 3 hangars and 27 sheds are drawn, and the airfield fits the window

### Requirement: The whole airfield fits the window
The scene SHALL draw at a pixel scale in half steps, the largest from 1 to 3 times the screen's scale factor (rounded) at which the whole airfield fits the window, and SHALL recompute it when the window or the model changes size. On a screen with a scale factor above 1 the window SHALL open at its size times that factor, so it keeps its size on screen.

#### Scenario: Retina screen
- **WHEN** the screen's scale factor is 2 and the airfield fits the window at scale 6
- **THEN** it is drawn at scale 6, the same size on screen as scale 3 on a screen with factor 1

#### Scenario: Many worktrees
- **WHEN** the airfield is wider than the window at scale 3 but fits at scale 2.5
- **THEN** it is drawn at scale 2.5 with nearest filtering, so no pixel is blurred

### Requirement: One mechanic per agent, in one of three looks
Each agent of a worktree SHALL be a mechanic next to its plane. `working` SHALL look like repairing the plane, `blocked` like waving marshalling paddles, and `done`, `idle`, `null` or an unknown state like resting. The three looks SHALL differ in pose, motion and colour, so they can be told apart without reading text.

#### Scenario: Three agents in three states
- **WHEN** one stand has agents in states `working`, `blocked` and `idle`
- **THEN** three mechanics are drawn: one animating a repair at the plane, one waving bright paddles above its head, one sitting still

#### Scenario: State changes
- **WHEN** an agent goes from `working` to `blocked` between two rounds
- **THEN** its mechanic switches to waving paddles within one round

### Requirement: Builds at the runway in queue order
A worktree whose `build.running` is above 0 SHALL have its plane on the runway. Worktrees whose `build.waiting` is not `null` SHALL have their planes holding short of the runway, in ascending order of `build.waiting`, across all projects, the first one nearest where take-offs start. Their mechanics SHALL go with the plane and stand beside it, so no mechanic works at an empty stand. A moving plane SHALL face where it moves.

#### Scenario: One building, two waiting
- **WHEN** worktree X has `build.running` 1, Y has `build.waiting` 2 and Z has `build.waiting` 1
- **THEN** X's plane is on the runway, Z's plane is first in the holding line and Y's second

### Requirement: Take-off on merge
When a non-main worktree seen unmerged, or merged with agents still in it, in one round is `status.merged` with no agents in a later round, its plane SHALL taxi to the runway and take off once. While agents are still working in a merged worktree it SHALL stay on its stand. A worktree that takes off again later, after its path is reused, SHALL take off again. A worktree already merged the first time it is seen SHALL NOT be drawn, since its plane has already left.

#### Scenario: Merged while the app runs
- **WHEN** a worktree was not merged in the previous round and is merged in this one
- **THEN** its plane takes off and is not drawn afterwards

#### Scenario: Merged with an agent still working
- **WHEN** a worktree is merged and still has a working agent
- **THEN** its plane stays on its stand with the mechanic, and takes off once the agent is gone

#### Scenario: Merged before the app started
- **WHEN** the first round shows a merged worktree
- **THEN** nothing is drawn for it and nothing takes off

### Requirement: Feed problems are visible
The scene SHALL stay up whatever the feed reports. "Taxilane not found" or a failed `project list` SHALL be a sign on the tower with its reason. A project whose `status` failed and that was never read SHALL show its hangar closed with its reason. A worktree with a missing folder or an unreadable status SHALL show a warning cone at its stand, or by the doorway for a main checkout. A `status` output without a `worktrees` list SHALL count as unreadable.

#### Scenario: Taxilane missing
- **WHEN** the model is marked "Taxilane not found" and has no projects
- **THEN** the airfield is drawn with no hangars and the tower shows "Taxilane not found"

#### Scenario: One project failing
- **WHEN** one project's `status` failed and it was never read
- **THEN** its hangar is drawn with its doors shut and its reason under it, and the other hangars are unaffected

### Requirement: A click opens the worktree
In live mode, a left click on a drawn plane or mechanic SHALL run `taxilane open <worktree path> --json` for that worktree, off the main thread and at most one at a time. In demo mode a click SHALL run nothing. A failure SHALL be shown on the airfield for a few seconds, and the airfield SHALL stay up.

#### Scenario: Clicking a mechanic opens its worktree
- **WHEN** the owner clicks the mechanic of a worktree in live mode
- **THEN** the app runs `taxilane open` with that worktree's path once

#### Scenario: Overlapping things pick the one drawn on top
- **WHEN** a click falls on a mechanic drawn over another worktree's plane
- **THEN** the mechanic's worktree is opened

#### Scenario: A click while one is opening is ignored
- **WHEN** the owner clicks again before the previous `taxilane open` ends
- **THEN** no second command starts

#### Scenario: A failure is shown
- **WHEN** `taxilane open` fails
- **THEN** its first line shows on the airfield for a few seconds

#### Scenario: Demo mode runs nothing
- **WHEN** the owner clicks a plane in demo mode
- **THEN** no command runs

### Requirement: A project read before stays on the airfield
A project whose `status` failed after a good reading SHALL stay a hangar drawn from that reading, with a warning cone by its doors and, in its tooltip, the reason and the time of that reading. Projects kept while `project list` fails or Taxilane is missing SHALL stay drawn as last read. A failed reading between two good ones SHALL NOT make a plane take off again or skip its take-off.

#### Scenario: A project failing after a good reading
- **WHEN** a project with a working agent fails its next `status`
- **THEN** its hangar stays open with the plane and the working mechanic, a cone by its doors, and its tooltip gives the reason and the time of the last reading

#### Scenario: Merged across a failed reading
- **WHEN** a worktree is unmerged in one reading, its project's next `status` fails, and the one after shows it merged
- **THEN** its plane takes off once, and not again in later readings

### Requirement: Only what changes is drawn again
The scene SHALL update only the things whose frame, position or text changed since the previous frame. The ground and its markings SHALL be painted again only when the airfield's plan or the window's size changes.

#### Scenario: A still airfield
- **WHEN** two frames pass with no change in any plane, mechanic or name
- **THEN** no building, tree, plane or ground tile is drawn again by the scene's code

#### Scenario: The airfield looks the same
- **WHEN** a demo capture is taken before and after this change at the same moment of the timeline
- **THEN** the two captures show the same airfield

### Requirement: Painted names read at the default size
Names on wings, hangar boards and shed planks SHALL be written in the art's pixel font, in capitals, with no two characters drawn alike. Letters SHALL never be narrowed to make a name fit. A name longer than its plate SHALL be cut at a whole character, at the last space, dash, dot, slash or underscore when that keeps at least two thirds of the plate filled, and with no separator left at its end.

#### Scenario: A long branch on a wing
- **WHEN** an active worktree's branch is `feature/old-recipes-index` and the wing has no room for all of it
- **THEN** the wing reads `OLD` followed by as much of `RECIPES` as fits, every letter at its full width, and no dash at the end

### Requirement: Plates have room for ordinary names
Wings, hangar boards and shed planks SHALL be large enough to show names of about ten letters whole. Each plate's ink SHALL have a contrast ratio of at least 4.5 to 1 with the surface it is painted on.

#### Scenario: Names that fit
- **WHEN** a quiet project is called `tide-table`, a busy one `little-airfield`, and an active worktree's branch is `feature/old-keeper`
- **THEN** the plank reads `TIDE-TABLE`, the board `LITTLE-AIRFIELD` and the wing `OLD-KEEPER`, all uncut

### Requirement: Hovering shows a tag with the whole name
While the pointer rests on a plane, a mechanic, a hangar or a shed, a tag SHALL show its whole name and the details its tooltip already gives, in the art's pixel font on a light card with a dark edge, at a fixed size on screen that does not change with the airfield's scale. It SHALL disappear when the pointer leaves.

#### Scenario: Hovering a plane with a cut name
- **WHEN** the pointer rests on the plane of `feature/old-recipes-index`
- **THEN** a tag near the pointer reads `FEATURE/OLD-RECIPES-INDEX` and its other lines, all inside the window

### Requirement: Tags stay small and inside the window
Every tag SHALL stay inside the window. A line too long for three rows SHALL end in an ellipsis, and accents SHALL be dropped. The tower's sign and the notice of a click that failed SHALL use the same tag as hovering, and neither SHALL cover the other.

#### Scenario: Hovering near the edge
- **WHEN** the pointer rests on a hangar at the right edge of the window
- **THEN** the tag moves to the left so none of it is cut by the window

#### Scenario: Taxilane missing
- **WHEN** the model is marked "Taxilane not found"
- **THEN** the tower's sign is a tag reading `TAXILANE NOT FOUND` in the pixel font

#### Scenario: An endless error
- **WHEN** a click fails with an error of 900 characters on one line
- **THEN** the notice shows three rows of it, the last one ending in an ellipsis
