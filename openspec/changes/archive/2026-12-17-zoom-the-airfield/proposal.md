# Proposal

## Why

The owner asked to zoom into the airfield. Today the scene always fits the whole airfield into the window, so with many projects a plane or a mechanic is a few pixels tall and can't be looked at closely. This is the zoom part of the MVP's second phase; there is no issue for it.

## What Changes

- The camera has two modes. **Fit** is today's behaviour: the whole airfield, at the largest scale that fits, recomputed when the window or the airfield changes size. **Free** starts with the first zoom or pan and keeps the owner's scale and position.
- Zooming in Free mode goes in whole steps of the window's pixels, so every art pixel is the same square, from the step above the fitting scale up to 8 times the screen's scale factor. Zooming out to the fitting scale goes back to Fit.
- Zoom: trackpad pinch and the mouse wheel, around the pointer; Cmd+`=` and Cmd+`-` (Ctrl on other systems), around the window's centre.
- Pan, only in Free mode: two-finger scroll on the trackpad, dragging with the left button, and the arrow keys. The view never leaves the airfield.
- Back to Fit: Cmd+`0` (Ctrl+`0`), or zooming all the way out.
- In Free mode a new reading doesn't move the camera: the point at the window's centre stays there, as far as the airfield's new size allows. A resized window keeps that point too.
- A left click opens a worktree when the button is released without a drag, so dragging to pan never opens one. Hover and clicks keep landing on opaque pixels at every scale.
- The ground is painted once per plan at the art's own size and shown scaled, so zooming and panning never paint it again.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `airfield-scene`: how the airfield fits the window, which now has a Free mode with zoom and pan; when a click opens a worktree; when the ground is painted again.

## Impact

- `src/scene/main.gd`, which places the airfield today; a new small script under `src/scene/` that holds the camera's mode, scale and position and can be tested headless.
- `src/scene/airfield.gd`, for the click on release and the drag.
- `src/scene/painted_ground.gd`, from `redraw-only-what-changes`, which today paints at the window's size and transform.
- `src/scene/airfield_layout.gd` keeps `scale_for` for Fit.
- Tests under `tests/unit/scene/`, and the README's controls.
- It builds on `redraw-only-what-changes` and is implemented only once that change is merged into `main`.

## Out of Scope

- Making names readable: that is `little-airfield-mvp-readable-names`. That change makes names a fixed size on screen; the zoom only places them where their thing is drawn and changes neither their size nor their font.
- Planes taxiing and other movement, which is `little-airfield-mvp-motion`.
- On-screen zoom buttons, a minimap, following a plane, and remembering the zoom between runs.
- New art: none is needed.
- Changing the fitting scale itself, which keeps its half steps.
