# Spec Delta

## MODIFIED Requirements

### Requirement: Polling never overlaps and never blocks the scene
Commands SHALL run outside the main thread, one at a time. A project with an active worktree or whose last `status` failed SHALL be read every 15 seconds while the window is in front and every 30 seconds while it isn't. A quiet project SHALL be read every 2 minutes while the window is in front and every 5 minutes while it isn't. `project list` SHALL be read every 5 minutes. No command SHALL start while the window is minimised. When the window comes to the front, every reading older than its pace SHALL be taken again. Between readings the scene SHALL keep showing each project's last one.

#### Scenario: A slow command
- **WHEN** a command takes 4 seconds to finish
- **THEN** the scene keeps animating during those 4 seconds and no other reading starts until it ends

#### Scenario: One active project among quiet ones
- **WHEN** the window is in front for 2 minutes with one active project and nine quiet ones
- **THEN** the active project is read about eight times and each quiet one about once

#### Scenario: A quiet project wakes up
- **WHEN** an agent starts in a quiet project while the window is in front
- **THEN** it is a hangar within about 2 minutes, and is read every 15 seconds from then on

#### Scenario: Minimised and back
- **WHEN** the window is minimised for 10 minutes and then brought back
- **THEN** no command starts while it is minimised, and every project is read again when it comes back
