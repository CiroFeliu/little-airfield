## ADDED Requirements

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
