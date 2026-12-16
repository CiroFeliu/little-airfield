# AGENTS.md

Little Airfield shows the AI coding agents of one machine as mechanics on a pixel-art airfield. It's a toy with a closed scope, written entirely by AI agents. Taxilane is its only source of data.

## Repository

- Public, Apache-2.0. Everything committed is published for good: no secrets, no absolute paths from a real machine, no real project, branch or session names. Fixtures and screenshots use invented data.
- Default branch: `main`. Each change goes in its own worktree and branch, and reaches `main` through a pull request.
- Documentation, commits and text in the app are in English.
- No comments in code.

## Decisions

- **Engine: Godot 4.8, with GDScript.** It's open source, its scenes are text files and it runs from the command line without a window, so an agent can run it and read its errors. Use Godot 4 idioms only; check the 4.8 documentation when in doubt.
- **A separate project, not a Taxilane feature.** Nothing here requires changing Taxilane. If its output lacks something, write it down under "Gaps found in Taxilane" below and work around it.
- **Read-only.** The app runs Taxilane's read commands and nothing else. It installs no hooks, doesn't read agents' transcripts and doesn't edit any tool's settings.
- **Its own world.** Pixel Agents (pixel-agents.com) is a reference for the feel: a cosy top-down scene you can leave open. Its art, characters, layout, text and code aren't copied. Art is drawn for this project or comes from packs whose license allows redistribution, recorded in `CREDITS.md` with their source and license.

## Data

Two commands, both documented in Taxilane's `docs/guide/cli.md`:

- `taxilane project list --json` lists the registered projects with their repository.
- `taxilane status --json`, run in each repository, lists its worktrees. Its field names are a contract: later versions only add fields.

| Field of a worktree | On the airfield |
|---|---|
| `agents[].state`: `working` | The mechanic repairs the plane |
| `agents[].state`: `blocked` | The mechanic waves marshalling paddles |
| `agents[].state`: `done` or `idle` | The mechanic rests by the plane |
| no agents, `status.uncommittedChanges` above 0 | The plane has its panels open and nobody around |
| `build.running`, `build.waiting` | On the runway, or holding short in queue order |
| `status.merged` | The plane takes off |

- One `status` call takes around half a second of wall time and uses several cores. Poll outside the main thread, never start a round before the previous one ends, and leave a few seconds between rounds.
- Any field can be `null`, and a command can fail or be missing. The airfield stays up and shows it.
- A demo mode plays invented fixtures, so the app and its tests run without Taxilane.

## Proof of concept

Done when all of this is true:

1. One airfield scene shows the registered projects as hangars and their worktrees as stands, with live data.
2. The three agent states (working, waiting for you, resting) can be told apart at a glance, without reading text.
3. Builds queue at the runway in their real order.
4. Demo mode shows every state.
5. Tests of the parsing and of the state mapping run headless from one command, documented in the README.

Out of scope: a layout editor, character customisation, sound, launching or controlling agents, other data sources, a phone version and installers. A click on a waiting mechanic that opens its session is the first candidate for later.

## Gaps found in Taxilane

None yet.
