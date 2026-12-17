# Spec Delta

## MODIFIED Requirements

### Requirement: The whole airfield fits the window
In Fit mode, the scene SHALL draw at a pixel scale in half steps, the largest from 1 to 3 times the screen's scale factor (rounded) at which the whole airfield fits the window, and SHALL recompute it when the window or the model changes size. On a screen with a scale factor above 1 the window SHALL open at its size times that factor, so it keeps its size on screen. The scene SHALL start in Fit mode.

#### Scenario: Retina screen
- **WHEN** the screen's scale factor is 2 and the airfield fits the window at scale 6
- **THEN** it is drawn at scale 6, the same size on screen as scale 3 on a screen with factor 1

#### Scenario: Many worktrees
- **WHEN** the airfield is wider than the window at scale 3 but fits at scale 2.5
- **THEN** it is drawn at scale 2.5 with nearest filtering, so no pixel is blurred

### Requirement: A click opens the worktree
In live mode, releasing the left button on a drawn plane or mechanic, with the pointer moved less than a few pixels since the press, SHALL run `taxilane open <worktree path> --json` for that worktree, off the main thread and at most one at a time. In demo mode a click SHALL run nothing. A failure SHALL be shown on the airfield for a few seconds, and the airfield SHALL stay up.

#### Scenario: Clicking a mechanic opens its worktree
- **WHEN** the owner clicks the mechanic of a worktree in live mode
- **THEN** the app runs `taxilane open` with that worktree's path once

#### Scenario: Overlapping things pick the one drawn on top
- **WHEN** a click falls on a mechanic drawn over another worktree's plane
- **THEN** the mechanic's worktree is opened

#### Scenario: A click while one is opening is ignored
- **WHEN** the owner clicks again before the previous `taxilane open` ends
- **THEN** no second command starts

#### Scenario: A failure is shown
- **WHEN** `taxilane open` fails
- **THEN** its first line shows on the airfield for a few seconds

#### Scenario: Demo mode runs nothing
- **WHEN** the owner clicks a plane in demo mode
- **THEN** no command runs

#### Scenario: A drag opens nothing
- **WHEN** the owner presses the left button on a plane, drags the airfield and releases it on the same plane
- **THEN** no command runs

### Requirement: Only what changes is drawn again
The scene SHALL update only the things whose frame, position or text changed since the previous frame. The ground and its markings SHALL be painted again only when the airfield's plan changes; zooming, panning and resizing the window SHALL only show the painted ground at another scale and position.

#### Scenario: A still airfield
- **WHEN** two frames pass with no change in any plane, mechanic or name
- **THEN** no building, tree, plane or ground tile is drawn again by the scene's code

#### Scenario: The airfield looks the same
- **WHEN** a demo capture is taken before and after this change at the same moment of the timeline, in Fit mode
- **THEN** the two captures show the same airfield

#### Scenario: Panning doesn't paint
- **WHEN** the owner pans and zooms in Free mode
- **THEN** the ground is not painted again

## ADDED Requirements

### Requirement: The owner can zoom
The scene SHALL enter Free mode on the first zoom or pan. In Free mode the pixel scale SHALL be a whole number, from the smallest whole number above the fitting scale up to 8 times the screen's scale factor (rounded), and each zoom SHALL move one whole step. Pinching on a trackpad and turning the mouse wheel SHALL zoom around the pointer, keeping the airfield point under it in place; Cmd+`=` and Cmd+`-`, or Ctrl on systems without Cmd, SHALL zoom around the window's centre.

#### Scenario: Zooming in with the wheel
- **WHEN** the airfield fits at scale 2.5 and the owner turns the wheel up once with the pointer on a mechanic
- **THEN** the airfield is drawn at scale 3 and the mechanic stays under the pointer

#### Scenario: Pixels stay square
- **WHEN** the owner zooms in Free mode
- **THEN** every scale used is a whole number of window pixels per art pixel

#### Scenario: The largest scale
- **WHEN** the screen's scale factor is 1 and the airfield is drawn at scale 8
- **THEN** zooming in changes nothing

### Requirement: Only a focused window zooms or pans
The wheel, the pinch and the two-finger scroll SHALL zoom or pan only while the app's window has the focus, so scrolling over it while working in another app changes nothing.

#### Scenario: Scrolling over an unfocused window
- **WHEN** another app has the focus and the owner turns the wheel with the pointer over the airfield
- **THEN** the scale and the view stay the same

### Requirement: The owner can go back to the whole airfield
Zooming out from the smallest Free scale, or pressing Cmd+`0` (Ctrl+`0`), SHALL return to Fit mode.

#### Scenario: Back to the whole airfield
- **WHEN** the owner presses Cmd+`0` in Free mode
- **THEN** the scene is in Fit mode and the whole airfield shows again

#### Scenario: Zooming all the way out
- **WHEN** the owner zooms out from the smallest Free scale
- **THEN** the scene is in Fit mode

### Requirement: Clicks and hover land on what is drawn at any zoom
The plane or mechanic that a click opens, or whose name shows on hover, SHALL be the one whose opaque pixel is under the pointer, at any scale and position of the camera.

#### Scenario: Zoomed in
- **WHEN** the airfield is zoomed in and panned, and the owner clicks a transparent pixel of a plane's sprite
- **THEN** that plane's worktree is not opened

### Requirement: The owner can pan a zoomed airfield
In Free mode, two-finger scrolling on a trackpad, dragging with the left button and the arrow keys SHALL move the view. The view SHALL never show past the airfield's edge along an axis where the airfield is larger than the window, and SHALL centre the airfield along an axis where it is smaller. In Fit mode nothing SHALL pan.

#### Scenario: Dragging to the edge
- **WHEN** the owner drags the airfield to the right past its left edge
- **THEN** the airfield's left edge stops at the window's left edge

#### Scenario: Fit mode doesn't pan
- **WHEN** the scene is in Fit mode and the owner scrolls with two fingers
- **THEN** the airfield doesn't move

### Requirement: A zoomed view stays put
In Free mode, a new reading, a change in the airfield's size or a resized window SHALL keep the scale and keep the airfield point at the window's centre there, moved only as far as the edge rule of the pan requires.

#### Scenario: A new hangar while zoomed
- **WHEN** the owner is looking at a stand in Free mode and a new project becomes busy
- **THEN** the scale stays the same and the view moves no further than the airfield's new edges require
