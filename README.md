# Little Airfield

A tiny pixel-art airfield where your AI coding agents come to work.

Every Git worktree is a stand with its own little plane, and every agent is the mechanic working on it.
One look tells you who is busy, who is waiting for you and what is ready to take off.

Little Airfield gets its data from [Taxilane](https://taxilane.dev), which knows which agent is working where and who holds each shared resource of the machine.
It's a separate project: Taxilane doesn't need it, and it only reads what Taxilane reports.

**Status:** a proof of concept, just started. There is nothing to install yet.

## How the airfield reads

| In your machine | On the airfield |
|---|---|
| A project | A hangar |
| A worktree | A stand with its plane |
| An agent working | A mechanic repairing the plane |
| An agent waiting for you | The mechanic waving marshalling paddles |
| The build queue | Planes holding short of the runway |
| A merged branch | The plane takes off |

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
