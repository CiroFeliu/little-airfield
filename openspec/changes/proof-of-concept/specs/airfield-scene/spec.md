# Spec Delta

## Purpose

Draws the model of projects, worktrees, agents and builds as one pixel-art airfield that can be read at a glance, following the mapping in AGENTS.md "Data".

## ADDED Requirements

### Requirement: Hangars and stands
The scene SHALL show one hangar per registered project, labelled with its name, in the order `project list` gives them. Each worktree of a project SHALL have one stand in front of its hangar with a plane, labelled with its branch (or "detached"). The main checkout's plane SHALL stand in the hangar's doorway.

#### Scenario: Two projects
- **WHEN** the model has project A with three worktrees and project B with one
- **THEN** two hangars are drawn, A to the left of B, A with its main plane in the doorway and two stands in front, B with only its main plane

### Requirement: The whole airfield fits the window
The scene SHALL draw at an integer pixel scale, the largest from 1 to 3 times the screen's scale factor (rounded) at which the whole airfield fits the window, and SHALL recompute it when the window or the model changes size. On a screen with a scale factor above 1 the window SHALL open at its size times that factor, so it keeps its size on screen.

#### Scenario: Retina screen
- **WHEN** the screen's scale factor is 2 and the airfield fits the window at scale 6
- **THEN** it is drawn at scale 6, the same size on screen as scale 3 on a screen with factor 1

#### Scenario: Many worktrees
- **WHEN** the airfield is wider than the window at scale 3 but fits at scale 2
- **THEN** it is drawn at scale 2 with no pixel blurred

### Requirement: One mechanic per agent, in one of three looks
Each agent of a worktree SHALL be a mechanic next to its plane. `working` SHALL look like repairing the plane, `blocked` like waving marshalling paddles, and `done`, `idle`, `null` or an unknown state like resting. The three looks SHALL differ in pose, motion and colour, so they can be told apart without reading text.

#### Scenario: Three agents in three states
- **WHEN** one stand has agents in states `working`, `blocked` and `idle`
- **THEN** three mechanics are drawn: one animating a repair at the plane, one waving bright paddles above its head, one sitting still

#### Scenario: State changes
- **WHEN** an agent goes from `working` to `blocked` between two rounds
- **THEN** its mechanic switches to waving paddles within one round

### Requirement: Open panels without agents
A worktree with no agents and `status.uncommittedChanges` above 0 SHALL show its plane with its panels open and no mechanic around. A worktree with no agents and no changes SHALL show its plane closed with no mechanic.

#### Scenario: Left mid-work
- **WHEN** a worktree has no agents and 5 uncommitted changes
- **THEN** its plane has open panels and nobody at the stand

### Requirement: Builds at the runway in queue order
A worktree whose `build.running` is above 0 SHALL have its plane on the runway. Worktrees whose `build.waiting` is not `null` SHALL have their planes holding short of the runway, in ascending order of `build.waiting`, across all projects. Their mechanics SHALL stay at the stand.

#### Scenario: One building, two waiting
- **WHEN** worktree X has `build.running` 1, Y has `build.waiting` 2 and Z has `build.waiting` 1
- **THEN** X's plane is on the runway, Z's plane is first in the holding line and Y's second

### Requirement: Take-off on merge
When a non-main worktree seen unmerged in one round is `status.merged` in a later round, its plane SHALL taxi to the runway and take off once. A worktree already merged the first time it is seen SHALL show an empty stand with its label, without a take-off.

#### Scenario: Merged while the app runs
- **WHEN** a worktree was not merged in the previous round and is merged in this one
- **THEN** its plane takes off and the stand is left empty

#### Scenario: Merged before the app started
- **WHEN** the first round shows a merged worktree
- **THEN** its stand is empty and nothing takes off

### Requirement: Feed problems are visible
The scene SHALL stay up whatever the feed reports. "Taxilane not found" or a failed `project list` SHALL be shown as a sign on the control tower with its one-line reason. A project whose `status` failed SHALL show its hangar closed with its reason. A worktree with a missing folder or an unreadable status SHALL show a warning cone at its stand.

#### Scenario: Taxilane missing
- **WHEN** the model is marked "Taxilane not found"
- **THEN** the airfield is drawn with no hangars and the tower shows "Taxilane not found"

#### Scenario: One project failing
- **WHEN** one project's `status` failed
- **THEN** its hangar is drawn with its doors shut and its reason under it, and the other hangars are unaffected
