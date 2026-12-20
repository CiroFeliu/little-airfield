# Spec Delta

## ADDED Requirements

### Requirement: Planes taxi on paved ground
When a worktree's plane changes place because the worktree changed, the plane SHALL move there along paved ground, following the yellow lines, the taxiway and the runway entry, never over grass or through a building. It SHALL move at a steady taxi pace and face where it moves. A plane first seen in the first reading SHALL be placed in its spot without moving.

#### Scenario: From a stand to the runway
- **WHEN** a worktree with an agent on a stand gets `build.running` 1
- **THEN** its plane follows its stand's yellow line to the taxiway, the taxiway east and the runway entry, and stops in its runway slot

#### Scenario: Back from the runway
- **WHEN** a worktree on the runway ends its build and still has agents
- **THEN** its plane takes the same way back to its stand

#### Scenario: The queue moves up
- **WHEN** the first plane in the holding line goes to the runway in the next reading
- **THEN** it taxis through the runway entry, and the plane behind it taxis forward to the first place

#### Scenario: First reading
- **WHEN** the app starts and the first reading shows a plane on the runway
- **THEN** the plane is drawn on the runway without taxiing

### Requirement: Planes leave and enter their hangar
A worktree that becomes active from stored SHALL roll its plane out of its hangar's door to its stand. A worktree that goes from active to stored SHALL roll its plane to its hangar's door, where it disappears. A worktree that goes from active to parked, or from parked to active, SHALL taxi between its stand and its parking spot.

#### Scenario: An agent starts in an idle worktree
- **WHEN** a stored worktree gets an agent
- **THEN** its plane comes out of the hangar's door and taxis to its new stand

#### Scenario: The agent leaves and nothing is uncommitted
- **WHEN** an active worktree loses its last agent and has no changes, build or problem
- **THEN** its plane taxis to the hangar's door and is no longer drawn

### Requirement: A taxi keeps up with the readings
A taxi SHALL end within a set time, speeding up when its route is long. A plane whose target changes while it taxis SHALL go on from where it is to the new target, along paved ground. When the airfield is laid out again because a hangar appears or goes, planes of the hangars that moved SHALL be placed in their new spots without taxiing.

#### Scenario: A long route
- **WHEN** a plane's route to the runway is longer than it can cover in the set time at taxi pace
- **THEN** it covers it faster and arrives within the set time

#### Scenario: Target changes on the way
- **WHEN** a plane taxiing to the holding line is told to go to the runway in the next reading
- **THEN** it turns towards the runway from where it is, without jumping

#### Scenario: A new busy project
- **WHEN** a quiet project becomes busy and the hangars to its right move
- **THEN** their planes appear in their new spots, and only the planes whose worktrees changed taxi

### Requirement: The take-off starts with a taxi
A plane that takes off on merge SHALL first taxi from where it stands, its stand, its parking spot or its hangar's door, along paved ground to the start of the runway, and only then roll and climb. Its roll SHALL last as long whatever the length of the taxi.

#### Scenario: Merged while the app runs
- **WHEN** a worktree on a stand was not merged in the previous round and is merged with no agents in this one
- **THEN** its plane taxis from its stand to the start of the runway, rolls, takes off, and is not drawn afterwards

#### Scenario: Merged from the hangar
- **WHEN** a stored worktree is merged with no agents
- **THEN** its plane rolls out of the hangar's door and taxis to the runway before taking off

### Requirement: A push is a circuit
When a non-main worktree is pushed between two readings, its plane SHALL taxi to the runway, take off, fly past over the airfield, land and taxi to the place its worktree has by then. A worktree counts as pushed when its upstream lacks none of its commits and, since the previous reading, its commit changed, it had commits to push, or it had no upstream. A plane holding or on the runway for a build SHALL NOT fly, nor one whose project is a shed.

#### Scenario: Commit and push between two readings
- **WHEN** a worktree with an upstream has a new `head` and `status.upstream.ahead` 0
- **THEN** its plane flies one circuit and ends at its stand

#### Scenario: First push of a branch
- **WHEN** `status.upstream` goes from `null` to `ahead` 0
- **THEN** its plane flies one circuit

#### Scenario: Nothing pushed
- **WHEN** a worktree gets a commit and `status.upstream.ahead` goes from 0 to 1
- **THEN** its plane stays where it is

#### Scenario: First reading of a pushed branch
- **WHEN** the first reading of a project shows a worktree with `status.upstream.ahead` 0
- **THEN** its plane doesn't fly

#### Scenario: Merged during the circuit
- **WHEN** a worktree is merged with no agents while its plane flies its circuit and it isn't landing yet
- **THEN** the plane flies away without landing and is not drawn afterwards

#### Scenario: Merged while landing
- **WHEN** a worktree is merged with no agents while its plane lands from its circuit
- **THEN** the plane lands, taxis to the start of the runway and takes off for good

### Requirement: Mechanics stay during a circuit
The mechanics of a plane on a circuit SHALL stay at its stand with their looks, so an agent that waits for the owner is never out of sight. This is the only time mechanics stand at an empty stand.

#### Scenario: A blocked agent after a push
- **WHEN** a worktree is pushed and its agent is `blocked`
- **THEN** the mechanic keeps waving its paddles at the stand while the plane flies

### Requirement: Mechanics walk to and from their plane
A mechanic for an agent that appears SHALL walk from its hangar's door to its place by the plane, and one whose agent is gone SHALL walk back to the door and disappear. A mechanic SHALL take its look as soon as it reaches its place. Mechanics in the first reading SHALL be placed without walking.

#### Scenario: An agent appears
- **WHEN** a worktree on a stand gets a second agent
- **THEN** a mechanic walks from the hangar's door to the plane and then takes the look of that agent's state

#### Scenario: An agent leaves
- **WHEN** one of two agents of a worktree is gone in the next reading
- **THEN** one mechanic walks back to the hangar's door and is no longer drawn
