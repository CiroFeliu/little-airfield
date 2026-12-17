# Spec Delta

## ADDED Requirements

### Requirement: Only what changes is drawn again
The scene SHALL update only the things whose frame, position or text changed since the previous frame. The ground and its markings SHALL be painted again only when the airfield's plan or the window's size changes.

#### Scenario: A still airfield
- **WHEN** two frames pass with no change in any plane, mechanic or name
- **THEN** no building, tree, plane or ground tile is drawn again by the scene's code

#### Scenario: The airfield looks the same
- **WHEN** a demo capture is taken before and after this change at the same moment of the timeline
- **THEN** the two captures show the same airfield
