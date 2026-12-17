# AGENTS.md

Little Airfield shows the AI coding agents of one machine as mechanics on a pixel-art airfield. It's a toy with a closed scope, written entirely by AI agents. Taxilane is its only source of data.

## Repository

- Public, Apache-2.0. See "Nothing private" below before committing anything.
- Default branch: `main`. Each change goes in its own worktree and branch, and reaches `main` through a pull request.
- Documentation, commits and text in the app are in English.
- No comments in code.

## Nothing private

This repository is public and the app reads live data from a real machine, so the easiest mistake is publishing that data. What is pushed stays published, even if it's deleted later.

- No value from real Taxilane output is ever committed, not even with the names changed. It carries what people ask their agents and what the agents answer (`agents[].activity`), besides the names of projects, branches, worktrees and sessions, paths, process ids and local addresses.
- Never commit secrets, personal data, paths from a real machine, host names or addresses either.
- Both rules also cover commit messages, pull requests, issues and this file.
- Fixtures are invented from the documented format. They are never made by saving real output and editing it.
- Screenshots, videos and any other capture that leaves the machine come from demo mode only.
- Real output saved while debugging, logs and captures of live data go in `local/`. Git ignores it, and its `.gdignore` keeps Godot from importing it and packing it into a build. Nothing under `local/` is copied elsewhere in the repository.
- Before each commit, stage explicit paths, read the staged diff and open every staged image. Before each push, read everything that is about to go out.
- Assets go in only when their license allows redistribution, with their entry in `CREDITS.md` in the same commit.
- If something private was already committed or pushed, stop and tell the owner. Don't amend it or force-push.

## Working here

**OpenSpec or straight to code.** The agent decides when it picks up the work and says which path it takes, and why, in one line of its first message and in the pull request.

- It goes through OpenSpec (`openspec/`) when any of these is true: it adds or changes described behaviour, it changes the data contract or the state mapping, it needs a choice between alternatives, it adds a dependency or an asset pack, or it widens the scope.
- It goes straight to code when none of those is true: a fix that restores the behaviour already described, even when it's visible, a refactor with no visible change, tests, documentation or internal configuration.
- Before the pull request, the agent checks the diff against the first list. If a straight-to-code change now meets any of its points, it stops and writes the proposal.

The proof of concept is one OpenSpec change.

**Checking the work.** A change isn't done until the checks that apply to it pass:

- Always, once there are tests: they run headless. Read the output as well as the exit code: an engine run that ends well can still have printed script errors, and those count as failures.
- When it changes what is drawn: the agent looks at the result itself, in a capture of demo mode, before showing it. Headless runs draw nothing, so captures need a window.
- When it touches how the app runs Taxilane, polls it or reads its output: one run with live data as well, because fixtures can't show a command that fails to start. Its captures stay in `local/`.

The exact commands are written in the README as soon as they exist and have been run.

**Godot files.**

- `.godot/` is a local cache and is never committed. The `.import` and `.uid` files next to the sources are committed.
- Scenes and resources stay in their text formats (`.tscn`, `.tres`), in small scenes, so that two changes rarely touch the same file.
- A new worktree has no `.godot/` cache: import the project once before running it or its tests.

**Parallel work.** The owner gives standing permission to split work across agents whenever it pays off: independent batches, art next to code, a spike next to the main line. The agent doesn't ask first; it decides, says so in one line, and opens each writing agent in its own worktree and session with Taxilane. Read-only research can go to subagents. It isn't worth it for small changes or for two agents on the same files.

**Where things are written down.** Decisions about the whole project go in this file, those of one change in its OpenSpec design, how to run and test in the README, and the origin of assets in `CREDITS.md`. Nothing goes in an agent's own memory.

## Decisions

- **Engine: Godot 4.8, with GDScript.** It's open source, its scenes are text files and it runs from the command line without a window, so an agent can run it and read its errors. Use Godot 4 idioms only; check the 4.8 documentation when in doubt.
- **A separate project, not a Taxilane feature.** Nothing here requires changing Taxilane. If its output lacks something, write it down under "Gaps found in Taxilane" below and work around it.
- **Reads, and acts only on a click.** On its own the app runs Taxilane's read commands and nothing else. The one other command it runs is `taxilane open <worktree path>`, once, when the owner clicks that worktree's plane or mechanic, the same as Cmd+E in Taxilane's app. It installs no hooks, doesn't read agents' transcripts and doesn't edit any tool's settings.
- **Art is made by Claude Fable.** The owner compared pieces made with several models and chose the one drawn with Fable, so art work runs on it; a session that uses another model asks the owner to switch before touching the art. Nothing depends on the model: the sprites come from plain Python in `tools/iso_art/`, and the look is described in the art direction page of the proof of concept's change.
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
| no agents, `status.uncommittedChanges` above 0 | The plane is parked close to others with its panels open, or an open toolbox by a quiet project's shed |
| no agents, no changes, no build | The plane is stored in its hangar; a tail shows in the doorway |
| `build.running`, `build.waiting` | On the runway, or holding short in queue order |
| `status.merged` | The plane taxis to the runway and takes off for good |
| `head`, `status.upstream.ahead`: pushed since the last reading | The plane flies a circuit and comes back, unless it is building |

The airfield shows what is happening, not everything that exists, so it stays readable with dozens of projects and worktrees: only active worktrees (with agents, a build, a problem or a take-off) get a stand, projects with none of them are small sheds behind the hangars, and every other worktree is still shown parked or stored.

Planes taxi and mechanics walk only because a reading changed something. The clouds, the cat, the tower's beacon and the windsock mean nothing and never look like planes or people.

- One `status` call takes around half a second of wall time and uses several cores. Poll outside the main thread, never start a round before the previous one ends, and leave a few seconds between rounds.
- Any field can be `null`, and a command can fail or be missing. The airfield stays up and shows it.
- A demo mode plays invented fixtures, so the app and its tests run without Taxilane.

## Proof of concept

Done when all of this is true:

1. One airfield scene shows the registered projects, busy ones as hangars and quiet ones as sheds, and every worktree as a stand, a parked plane or a stored one, with live data.
2. The three agent states (working, waiting for you, resting) can be told apart at a glance, without reading text.
3. Builds queue at the runway in their real order.
4. Demo mode shows every state.
5. Tests of the parsing and of the state mapping run headless from one command, documented in the README.

Out of scope: a layout editor, character customisation, sound, starting or controlling agents beyond the click that opens a worktree, other data sources, a phone version and installers.

## Gaps found in Taxilane

- **`status` has no path option** ([Taxilane#433](https://github.com/CiroFeliu/Taxilane/issues/433)). `taxilane status --json` reads the repository of the current directory and takes no path, and Godot's `OS.execute_with_pipe` can't set a working directory. Workaround: the feed runs it through `/bin/sh -c 'cd "$1" && shift && exec "$@"' sh <repository> <taxilane> status --json`, with every path passed as a positional argument so the shell never parses one.
- **`status --json` can report an agent state outside the documented four** ([Taxilane#434](https://github.com/CiroFeliu/Taxilane/issues/434)). Its reference lists `working`, `blocked`, `done` and `idle`, but a Claude session with a background shell comes out as `background`, which its architecture notes say should read as `done`. Workaround: the feed maps any state it doesn't know to unknown, as the `taxilane-feed` spec asks, so the airfield doesn't break.
- **No read command lists multirepos** ([Taxilane#435](https://github.com/CiroFeliu/Taxilane/issues/435)). Taxilane keeps the multirepos it knows in `~/.taxilane/multirepos.json`, and `project list --json` doesn't say which multirepo a project belongs to. Workaround: none yet; projects aren't grouped by multirepo, and reading that file directly would break the "Reads, and acts only on a click" decision above.
- **No command reads every project at once, or stays running** ([Taxilane#432](https://github.com/CiroFeliu/Taxilane/issues/432)). `taxilane status --json` reads one repository and starts from scratch each time, which costs about 1 s of CPU per project, 0.4 s of it start-up. Workaround: none yet; the `optimize-idle-cost` change reads quiet projects less often.
- **`status` can take close to a minute in a large repository** ([Taxilane#436](https://github.com/CiroFeliu/Taxilane/issues/436)). One with 9 worktrees took 38 to 57 s on a loaded machine. Workaround: `status` gets 90 s, `LITTLE_AIRFIELD_STATUS_TIMEOUT` changes it, and a project whose reading fails keeps its last good one on the airfield (`keep-last-reading`).
