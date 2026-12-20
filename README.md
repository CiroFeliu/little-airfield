# Little Airfield

A tiny pixel-art airfield where your AI coding agents come to work.

Every Git worktree is a stand with its own little plane, and every agent is the mechanic working on it.
One look tells you who is busy, who is waiting for you and what is ready to take off.

Little Airfield gets its data from [Taxilane](https://taxilane.dev), which knows which agent is working where and who holds each shared resource of the machine.
It's a separate project: Taxilane doesn't need it, and it only reads what Taxilane reports.

## How the airfield reads

| In your machine | On the airfield |
|---|---|
| A project | A hangar, or a small shed when nothing is happening in it |
| A worktree | A plane: on a stand when an agent works on it, parked with its panels open when it has changes, stored in the hangar otherwise |
| An agent working | A mechanic repairing the plane |
| An agent waiting for you | The mechanic waving marshalling paddles |
| The build queue | Planes holding short of the runway |
| A merged branch | The plane takes off |

## Trying it

**Status:** a proof of concept. There is no installer: run it from a clone with Godot, or build a Mac app from it.

### What you need

- A Mac. It's only been tried on macOS so far.
- [Godot 4.8](https://godotengine.org), on your `PATH` as `godot`. With Homebrew: `brew install --cask godot`.
- [Taxilane](https://taxilane.dev) 1.3 or later, with your projects registered in it (they are if you use Taxilane's desktop app). Without Taxilane you can still watch the demo.

### Run it

```sh
git clone https://github.com/CiroFeliu/little-airfield.git
cd little-airfield
godot --headless --path . --import
godot --path .
```

The import is only needed the first time and after updating. Each registered project becomes a hangar, or a small shed when nothing is happening in it, and each worktree a plane.

- Names are painted on wings, hangars and sheds, cut when they're too long. Rest the pointer on a plane, a mechanic, a hangar or a shed to read the whole name.
- Click a plane or a mechanic to open that worktree, the same as Cmd+E in Taxilane's app: it runs `taxilane open <worktree>` in the runner chosen there.
- Pinch on the trackpad or turn the mouse wheel to zoom around the pointer, or press Cmd+`=` and Cmd+`-` (Ctrl on Linux and Windows). Zoomed in, move around with two fingers, by dragging, or with the arrow keys. Cmd+`0`, or zooming all the way out, shows the whole airfield again and lets it fit the window on its own. While the window isn't in front, scrolling over it changes nothing.

It finds `taxilane` on your `PATH`, or in `/opt/homebrew/bin`, `/usr/local/bin` or `~/.local/bin`; set `LITTLE_AIRFIELD_TAXILANE` to use another one.

On its own it only runs `taxilane project list --json` and `taxilane status --json`, one command at a time. A project with agents, builds or a problem is read every 15 seconds, a quiet one every 2 minutes, and the list of projects every 5 minutes. While the window isn't in front these slow down to 30 seconds and 5 minutes, and while it's minimised nothing is read; bringing it back reads whatever is overdue.

`taxilane status` gets 90 seconds in each repository before it is stopped; set `LITTLE_AIRFIELD_STATUS_TIMEOUT` to another number of seconds for a slower one. When a repository's reading fails, its hangar keeps showing the last good one, with a cone by its doors and the reason in its tooltip.

### Build a Mac app

To run it without Godot installed, package it as `Little Airfield.app`. You need Godot's export template for macOS once: in Godot's editor, *Editor › Manage Export Templates*, or the `templates/macos.zip` of the official templates archive copied to `~/Library/Application Support/Godot/export_templates/4.8.stable/`.

```sh
./scripts/package_mac.sh
```

It writes `build/Little Airfield.app` and a zip of it. To sign it with a Developer ID certificate and notarize it, so that macOS opens it without warnings on another Mac, set two variables first: the certificate's name or hash, and a profile saved with `xcrun notarytool store-credentials <profile>`.

```sh
LITTLE_AIRFIELD_SIGN_IDENTITY="Developer ID Application: …" LITTLE_AIRFIELD_NOTARY_PROFILE=<profile> ./scripts/package_mac.sh
```

Opened from Finder, the app doesn't see your shell's `PATH`, so it looks for `taxilane` in `/opt/homebrew/bin`, `/usr/local/bin` and `~/.local/bin`.

### Leave it running

```sh
nohup godot --path . >/dev/null 2>&1 &
```

Put the window on a side screen or another desktop. It draws at 15 frames per second, and at 6 when it isn't the window in front. It's a normal window, not a desktop background.

What it costs: Godot takes about 2 % of one core with the demo, and about 3 % with 30 projects and 80 worktrees, close to an empty window. It only draws again what changes. Most of the cost is Taxilane's `status`, which grows with the number of busy repositories: with eight, three of them busy, about a sixth of a core while the window is in the background.

### Update it

```sh
git pull
godot --headless --path . --import
```

### Demo mode

With invented projects and no Taxilane at all:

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

## Measuring what it costs

```sh
./tools/benchmark.sh demo
./tools/benchmark.sh large
```

It opens a window three times, six seconds each, and prints the CPU, the CPU per frame, the renderer's time and the memory footprint of each run, then the median CPU. `large` is an invented airfield with 30 projects and 80 worktrees, and `empty` an empty window. `RUNS`, `SECONDS_PER_RUN`, `RESOLUTION`, `SCREEN` and `RENDERING_METHOD` change how it runs, and `AMBIENCE=off` leaves out the clouds, the cat and the beacon. It only works on macOS, where it reads the CPU with `ps` and the memory with `vmmap`.

## Drawing the art

The sprites in `art/iso/` and the app icon are rendered from small 3D models written in Python, in `tools/iso_art/`. They use Blender as a Python module (`bpy`), so the Blender app isn't needed. The look is described in the proof of concept's [art direction](openspec/changes/archive/2026-12-17-proof-of-concept/art-direction.md); the lettering and its plates were redrawn later, in [readable names](openspec/changes/archive/2026-12-17-readable-names/design.md).

You need [uv](https://docs.astral.sh/uv/). `bpy` only installs on Python 3.13, and the script fetches it with the versions pinned in `tools/iso_art/requirements.txt`, so there is no environment to set up. Render every sprite and the icon again:

```sh
./scripts/render_art.sh
```

The output is the same on every run, so an unchanged model leaves `art/` untouched in Git. After changing the art, import the project again (`godot --headless --path . --import`) before running it.

Give it a folder to also get the sprites side by side and in a sample scene at three scales, without opening Godot:

```sh
./scripts/render_art.sh local/art-preview
```

## Built by AI

Little Airfield is an experiment: its code is written by AI agents, with a person deciding what to build and what is good enough.

## License

[Apache-2.0](LICENSE)
