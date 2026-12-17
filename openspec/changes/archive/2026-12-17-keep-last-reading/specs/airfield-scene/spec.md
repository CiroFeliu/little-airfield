# Spec Delta

## MODIFIED Requirements

### Requirement: Feed problems are visible
The scene SHALL stay up whatever the feed reports. "Taxilane not found" or a failed `project list` SHALL be a sign on the tower with its reason. A project whose `status` failed and that was never read SHALL show its hangar closed with its reason. A worktree with a missing folder or an unreadable status SHALL show a warning cone at its stand, or by the doorway for a main checkout. A `status` output without a `worktrees` list SHALL count as unreadable.

#### Scenario: Taxilane missing
- **WHEN** the model is marked "Taxilane not found" and has no projects
- **THEN** the airfield is drawn with no hangars and the tower shows "Taxilane not found"

#### Scenario: One project failing
- **WHEN** one project's `status` failed and it was never read
- **THEN** its hangar is drawn with its doors shut and its reason under it, and the other hangars are unaffected

## ADDED Requirements

### Requirement: A project read before stays on the airfield
A project whose `status` failed after a good reading SHALL stay a hangar drawn from that reading, with a warning cone by its doors and, in its tooltip, the reason and the time of that reading. Projects kept while `project list` fails or Taxilane is missing SHALL stay drawn as last read. A failed reading between two good ones SHALL NOT make a plane take off again or skip its take-off.

#### Scenario: A project failing after a good reading
- **WHEN** a project with a working agent fails its next `status`
- **THEN** its hangar stays open with the plane and the working mechanic, a cone by its doors, and its tooltip gives the reason and the time of the last reading

#### Scenario: Merged across a failed reading
- **WHEN** a worktree is unmerged in one reading, its project's next `status` fails, and the one after shows it merged
- **THEN** its plane takes off once, and not again in later readings
