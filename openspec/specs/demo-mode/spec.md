# demo-mode Specification

## Purpose

Runs the airfield on invented fixtures instead of Taxilane, so the app, its captures and its tests work on any machine and nothing real is ever shown in public.

## Requirements

### Requirement: Starting in demo mode
The app SHALL run in demo mode when started with the user argument `--demo`. In demo mode it SHALL NOT run `taxilane` or any other command.

#### Scenario: Demo on a machine without Taxilane
- **WHEN** the app is started with `--demo` and no `taxilane` is installed
- **THEN** the airfield shows the fixtures' projects and no "Taxilane not found" sign

### Requirement: Fixtures use Taxilane's documented format
Fixtures SHALL be JSON in exactly the format of `project list --json` and `status --json`, and SHALL go through the same parser and mapping as live data. Every name, path and value in them SHALL be invented.

#### Scenario: Same path as live data
- **WHEN** a fixture is loaded
- **THEN** it is parsed by the same code that parses Taxilane's output

### Requirement: The demo shows every state
The demo SHALL play a looping timeline of fixture rounds that, within its first 60 seconds, shows: mechanics working, blocked and resting, parked planes with open panels, tails of stored planes in a doorway, a shed with an open toolbox, one plane on the runway with at least two holding short, a take-off, a closed hangar from a failed project, and a warning cone.

#### Scenario: Watching the demo for a minute
- **WHEN** the demo has run for 60 seconds
- **THEN** every state listed above has been on screen at least once

### Requirement: Captures for checking and sharing
The app SHALL accept the user arguments `--capture <path>` and `--capture-after <seconds>`, save a PNG of the window to that path after that many seconds, and quit. They SHALL only be honoured together with `--demo`.

#### Scenario: Capture of the demo
- **WHEN** the app is started with `--demo --capture shot.png --capture-after 3`
- **THEN** it writes `shot.png` with the airfield after 3 seconds and exits with code 0

#### Scenario: Capture refused with live data
- **WHEN** the app is started with `--capture shot.png` and without `--demo`
- **THEN** it writes nothing, prints that captures need `--demo`, and exits with code 2
