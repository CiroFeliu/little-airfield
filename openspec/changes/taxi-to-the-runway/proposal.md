# Proposal

## Why

The owner asked that "the plane taxis to the runway instead of jumping", and the people who saw the MVP missed more action on the airfield. Today a plane that takes off appears at the start of the runway, and a plane that goes to build or comes back slides in a straight line over grass and buildings. The airfield has to stay subtle and cosy, close to an interactive wallpaper, and cheap to leave open all day. This is the MVP's second phase; there is no issue for it.

## What Changes

- Every plane that changes place because its worktree changed taxis there along paved ground, following the yellow lines, the taxiway and the runway entry, at a calm pace and facing where it goes.
- A merged plane taxis from where it stands to the start of the runway, lines up and then takes off, instead of appearing on the runway.
- A push sends the worktree's plane on a circuit: it taxis out, takes off, flies past over the field, lands and taxis back. Merges come long after the work, so today take-offs are rarely seen; a push happens at least twice per change. The take-off for good stays with the merge.
- A worktree that becomes active rolls its plane out of its hangar's door to its stand; one that goes quiet rolls back in, or to the parking row when it is left mid-work.
- A taxi never lasts beyond a set time, so the airfield keeps up with the readings.
- A new mechanic walks from the hangar's door to its plane, and one whose agent is gone walks back, instead of popping in and out.
- Ambient life that means nothing: cloud shadows drifting over the field, the airfield cat that naps and now and then moves to another spot, a slow beacon on the tower and gusts in the windsock. None of it is a plane or a person, none of it can be clicked, and in demo mode it repeats the same way every run.
- The art it needs (a mechanic's walk, the cat's walk, a cloud shadow, the beacon) is drawn with Fable in `tools/iso_art/`, as AGENTS.md asks.
- The demo timeline gains the rounds needed to show every kind of taxi.

This widens the scope a little: the proof of concept had no ambient life, no flights other than the merge's and no landings. The owner approved it on 2026-12-17.

## Capabilities

### New Capabilities

- `airfield-ambience`: the life on the airfield that stands for no data: what it may be, how calm it is, how it repeats in demo mode and what it may cost.

### Modified Capabilities

- `airfield-scene`: planes taxi along paved ground between hangar, stand, parking, holding line and runway; the take-off starts with that taxi; a push is a circuit that lands again; mechanics walk to and from their plane.

## Impact

- `src/scene/airfield.gd` as `redraw-only-what-changes` leaves it (retained nodes), new small scripts under `src/scene/` for taxi routes and ambience, and `src/scene/ground_markings.gd`, whose lead lines the routes follow.
- New sprites in `tools/iso_art/` and `art/iso/`, with `IsoSprite.TABLE`; no new asset pack, so `CREDITS.md` only if a source is added.
- `fixtures/demo/` and its timeline.
- `src/feed/taxilane_parser.gd` and `src/model/worktree_model.gd` read two more documented fields, `head` and `status.upstream.ahead`; the table in AGENTS.md "Data" gains the push.
- The benchmark from `redraw-only-what-changes` measures the cost.
- Depends on `redraw-only-what-changes` being merged first. The `mvp-readable-names` and `mvp-zoom` changes run at the same time and touch labels and scale; this change leaves both alone.

## Out of Scope

- Pull requests as a signal: `taxilane status --json` doesn't report them, and asking GitHub would add a second data source.
- Visiting planes, vehicles, birds, sound, weather or a day and night cycle.
- Anything that stands for data Taxilane doesn't give.
- Moving buildings: when a hangar appears or goes and the airfield is laid out again, hangars and their planes are placed in their new spots without taxiing.
- Reading names and zoom, which are other changes of the second phase.
