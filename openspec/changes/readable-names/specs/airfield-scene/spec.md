## ADDED Requirements

### Requirement: Painted names read at the default size
Names on wings, hangar boards and shed planks SHALL be written in the art's pixel font, in capitals, with no two characters drawn alike. Letters SHALL never be narrowed to make a name fit. A name longer than its plate SHALL be cut at a whole character, at the last space, dash, dot, slash or underscore when that keeps at least two thirds of the plate filled, and with no separator left at its end. Each plate's ink SHALL have a contrast ratio of at least 4.5 to 1 with the surface it is painted on.

#### Scenario: A long branch on a wing
- **WHEN** an active worktree's branch is `feature/old-recipes-index` and the wing holds nine characters
- **THEN** the wing reads `OLD` followed by as much of `RECIPES` as fits, every letter at its full width, and no dash at the end

#### Scenario: A name that fits
- **WHEN** a project called `kite-shop` is drawn as a shed
- **THEN** its plank reads `KITE-SHOP`, uncut

### Requirement: Hovering shows a tag with the whole name
While the pointer rests on a plane, a mechanic, a hangar or a shed, a tag SHALL show its whole name and the details its tooltip already gives, in the art's pixel font on a light card with a dark edge, at a fixed size on screen that does not change with the airfield's scale. The tag SHALL stay inside the window. It SHALL disappear when the pointer leaves. The tower's sign and the notice of feed problems SHALL use the same tag.

#### Scenario: Hovering a plane with a cut name
- **WHEN** the pointer rests on the plane of `feature/old-recipes-index`
- **THEN** a tag near the pointer reads `FEATURE/OLD-RECIPES-INDEX` and its other lines, all inside the window

#### Scenario: Hovering near the edge
- **WHEN** the pointer rests on a hangar at the right edge of the window
- **THEN** the tag is drawn to the left of the pointer so none of it is cut by the window

#### Scenario: Taxilane missing
- **WHEN** the model is marked "Taxilane not found"
- **THEN** the tower's sign is a tag reading `TAXILANE NOT FOUND` in the pixel font
