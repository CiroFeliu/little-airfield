# airfield-ambience Specification

## Purpose

The life on the airfield that stands for no data, so the scene feels lived in while staying calm, cheap to leave open and impossible to misread as Taxilane's state.

## Requirements

### Requirement: Ambient life stands for no data
Ambient life SHALL be limited to cloud shadows, the airfield cat, the tower's beacon and the windsock. It SHALL never be a plane or a person, SHALL NOT react to clicks or show a tooltip, and SHALL NOT hide a plane, a mechanic or a cone for longer than it takes to pass.

#### Scenario: Clicking the cat
- **WHEN** the owner clicks the cat in live mode
- **THEN** nothing opens, and a click on a plane under it opens that plane's worktree

#### Scenario: A cloud over a waiting mechanic
- **WHEN** a cloud shadow drifts over a mechanic waving paddles
- **THEN** the mechanic and its paddles stay visible under the shadow

### Requirement: Ambient life is calm
At most one cloud shadow SHALL cross the airfield at a time, slowly, with quiet spells between clouds. The cat SHALL spend most of its time still and move to another spot only every few minutes, on its own path that keeps clear of planes. The beacon SHALL blink slowly. The windsock SHALL change its pace now and then, never faster than today's.

#### Scenario: A minute of an idle airfield
- **WHEN** the airfield is watched for one minute with no change in the readings
- **THEN** at most one cloud and the cat move, the beacon blinks, and nothing else moves but the windsock and the mechanics' own looks

### Requirement: Ambient life repeats in demo mode
In demo mode, ambient life SHALL follow the same course on every run, so captures taken at the same moment of the timeline match.

#### Scenario: Two demo captures
- **WHEN** two demo runs are captured at the same second
- **THEN** the cloud, the cat and the beacon are in the same place and frame in both

### Requirement: Ambient life stays within the idle budget
Ambient life SHALL NOT make the scene draw again any plane, building, tree or ground tile. With the demo and with the benchmark's large airfield, Godot's CPU with ambient life SHALL stay within half a percentage point of one core of the same run without it.

#### Scenario: Measured with the benchmark
- **WHEN** the benchmark runs with and without ambient life
- **THEN** the CPU it reports differs by less than half a percentage point of one core
