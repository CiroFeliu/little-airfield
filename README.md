# Little Airfield

A tiny pixel-art airfield where your AI coding agents come to work.

Every Git worktree is a stand with its own little plane, and every agent is the mechanic working on it.
One look tells you who is busy, who is waiting for you and what is ready to take off.

Little Airfield gets its data from [Taxilane](https://taxilane.dev), which knows which agent is working where and who holds each shared resource of the machine.
It's a separate project: Taxilane doesn't need it, and it only reads what Taxilane reports.

**Status:** a proof of concept. There is nothing to install yet: run it from a clone.

## How the airfield reads

| In your machine | On the airfield |
|---|---|
| A project | A hangar |
| A worktree | A stand with its plane |
| An agent working | A mechanic repairing the plane |
| An agent waiting for you | The mechanic waving marshalling paddles |
| The build queue | Planes holding short of the runway |
| A merged branch | The plane takes off |

## Running it

You need [Godot 4.8](https://godotengine.org) on your `PATH` as `godot`. The first time, import the project:

```sh
godot --headless --path . --import
```

Live, with [Taxilane](https://taxilane.dev) installed and your projects registered in it:

```sh
godot --path .
```

It finds `taxilane` on your `PATH`, or in `/opt/homebrew/bin`, `/usr/local/bin` or `~/.local/bin`; set `LITTLE_AIRFIELD_TAXILANE` to use another one. It only runs `taxilane project list --json` and `taxilane status --json`, one round at a time with a pause of a few seconds.

In demo mode, with invented projects and no Taxilane at all:

```sh
godot --path . -- --demo
```

A capture of the demo, written after three seconds (only in demo mode, so live data never ends up in an image):

```sh
godot --path . -- --demo --capture airfield.png --capture-after 3
```

## Running the tests

You need [Godot 4.8](https://godotengine.org) on your `PATH` as `godot` (or set `GODOT` to its path).

```sh
./scripts/test.sh
```

It imports the project, runs every test headless and fails when a test fails or the engine prints an error.

## Built by AI

Little Airfield is an experiment: its code is written by AI agents, with a person deciding what to build and what is good enough.

## License

[Apache-2.0](LICENSE)
