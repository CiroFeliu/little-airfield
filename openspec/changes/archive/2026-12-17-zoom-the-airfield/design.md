# Design

## Context

`main.gd` places the airfield in `_fit()`: it sets the `Airfield` node's `scale` from `AirfieldLayout.scale_for` (half steps up to 3 times the screen's factor) and centres it, on every reading and every window resize. The window has `stretch/mode="disabled"`, so the scale is in the window's physical pixels; with nearest filtering a half step such as 2.5 repeats every other art pixel, uneven but not blurred.

Hover and clicks already go through the node's transform: `airfield.gd` turns the pointer into local coordinates with `to_local` and `pick` checks the opaque pixels of each sprite. Names are drawn by `label_layer.gd`, a top-level node that receives the airfield's global position and scale.

`redraw-only-what-changes`, not merged yet, keeps one node per thing and paints the ground into a `SubViewport` of the window's size with the airfield's global transform. It paints again whenever `[plan, transform, window]` changes, which costs 15 to 36 ms. With a camera that pans, that would paint on every frame of a drag.

This design is written against the scene as that change leaves it, and is implemented only after it is merged into `main`.

## Goals / Non-Goals

**Goals:**

- Look closely at a plane, a mechanic or a hangar without blurring the pixel art.
- Today's behaviour stays the default and is one key away.
- Zooming and panning cost no more than a moving mechanic.

**Non-Goals:**

- Readable names: `little-airfield-mvp-readable-names` owns them. It makes names a fixed size on screen; the zoom only moves them with what they name.
- Movement of planes: `little-airfield-mvp-motion`.
- On-screen controls, following a plane, remembering the zoom between runs.

## Decisions

### Two modes: Fit and Free

Fit is today's `_fit()`, untouched. Free keeps a scale and the airfield point at the window's centre, chosen by the owner. Any zoom or pan enters Free; Cmd+`0` or zooming out past the smallest Free scale returns to Fit. A reading or a resize in Free mode keeps the scale and the centre point, then clamps.

Alternatives considered: a single mode where the automatic fit is just the lowest zoom level and the view follows new planes. It moves the camera under the owner while they look at something, which is what a manual zoom is meant to stop. Returning to Fit after some idle time was also left out: the app stays open all day, and the owner decides when to look at the whole airfield again.

### Whole steps in Free mode, half steps kept in Fit

Free scales are whole numbers of window pixels per art pixel, so every art pixel is the same square. The smallest is the first whole number above the fitting scale, the largest 8 times the screen's factor (16 on a Retina screen, a mechanic about the height of a thumbnail). Fit keeps its half steps, as the owner confirmed, because changing the fitting scale changes what the owner sees today and isn't part of this request; on a Retina screen the half steps are whole steps of the screen's points anyway.

Alternative considered: free zoom with fractional scales, smoother on a trackpad but uneven pixels at most scales.

### Input

- Trackpad pinch (`InputEventMagnifyGesture`): its factors are multiplied up and one step is taken each time the product passes 1.25 or 0.8, so a slow pinch doesn't jump several steps. Around the pointer.
- Mouse wheel: one step per notch, around the pointer. There is nothing else to scroll in the scene, so no modifier is needed.
- Cmd+`=`, Cmd+`-`, Cmd+`0`, with Ctrl on other systems: around the window's centre.
- Two-finger scroll (`InputEventPanGesture` on macOS): pans in Free mode, ignored in Fit mode.
- Left-button drag: pans once the pointer moves 4 window pixels from the press. A click opens a worktree on release when no drag started. Today it opens on press; the delay is the release, which the owner won't notice.
- Arrow keys: pan by a quarter of the window.
- The wheel, the pinch and the two-finger scroll are ignored while the window doesn't have the focus: macOS sends them to the window under the pointer even then, and the owner asked that scrolling over the airfield while working elsewhere change nothing. `main.gd` already tracks focus for the frame rate.

Checked against Godot's macOS display server: a trackpad's scroll has a gesture phase and arrives as `InputEventPanGesture` in points, the mouse wheel as wheel buttons, and a pinch as `InputEventMagnifyGesture` whose factor is the magnification of that event plus one.

Zoom around a point keeps the airfield point under it: `offset' = point - (point - offset) * new_scale / old_scale`, then rounded to whole window pixels and clamped.

Alternative considered: pan with the right or middle button only, which keeps the click on press but leaves a one-button trackpad without drag-to-pan.

### A small camera script that can be tested headless

A new `src/scene/airfield_camera.gd` (`RefCounted`) holds the mode, the scale and the offset, and has pure functions: zoom around a point, pan, clamp, follow a new airfield or window size, return to Fit. `main.gd` turns input into those calls and applies the result to the `Airfield` node's `scale` and `position`, as `_fit()` does today. Tests cover the steps, the anchor, the clamp and the return to Fit without a window.

No `Camera2D`: the airfield node's transform is already what hover, clicks, names and the painted ground read, and a camera would change the viewport's canvas transform that `label_layer.gd` and `painted_ground.gd` don't account for.

### The ground is painted at the art's size

`painted_ground.gd` paints into a `SubViewport` the size of the airfield in art pixels, with the identity transform, and shows it as a child of the airfield with nearest filtering, so the airfield's transform scales and moves it. It paints again only when the plan changes. Zooming, panning and resizing only change the transform.

The texture covers what the window shows plus the airfield, with a margin, and is painted again only when the plan changes or the window shows ground outside it. Fit shows the most ground, so zooming in never needs more.

Comparing demo captures in Fit mode before and after, on a Retina screen: the tiles match pixel for pixel, and the only ground that differs is one painted ground marking, which moves by less than one art pixel because it is now placed on whole art pixels like the tiles. The other difference is a name shown under the real pointer, which hover now follows correctly. Both are accepted, so Fit uses the art-size texture too.

Alternative considered: painting at the current scale, the whole airfield, on every zoom step. At scale 16 a large airfield needs a texture over 16384 pixels wide, the limit of many GPUs.

## Risks / Trade-offs

- [`redraw-only-what-changes` changes before it merges] → Implementation starts only after it is in `main`, and this design is re-read against it first.
- [Godot on macOS may deliver two-finger scroll as wheel events with some mice or settings] → A first task checks which events the trackpad and a mouse send; if scroll arrives as the wheel, the wheel pans with two fingers and zooms with Cmd held, and the spec is updated.
- [Clicks move from press to release] → A scene test presses and releases without moving and checks the worktree opens once.
- [`little-airfield-mvp-readable-names` turns names into fixed-size labels while this change moves the airfield] → Names are placed from the airfield's transform, whichever lands first; the second to land checks hover and the tower's sign in a zoomed capture.
- [The other phase-two changes touch `airfield.gd` too] → Changes here stay in input handling and the ground; the second to land carries the other over.

## Open Questions

None.
