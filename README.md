# Godot Offscreen

**Experimental macOS fork of [Godot Engine](https://github.com/godotengine/godot) · Godot 4.9.dev · [MIT license](LICENSE.txt)**

I built this because every time my coding agent launched my game to check
something, Godot jumped in front of whatever I was doing. I couldn't keep
working while the agent ran its tests.

I wanted the equivalent of headless Chrome for Godot. Give the agent a real
frame to look at and let me keep using my Mac.

This fork adds **`--offscreen`**. Godot runs the game, renders on the GPU, and
keeps the result in a texture. It never opens a native game window or takes
keyboard focus. The agent can capture screenshots, check pixels, or record a
playthrough while you work. Audio output is silent.

## Why a fork?

An AI coding agent wrote substantial parts of this implementation.
[Godot's contribution rules](https://contributing.godotengine.org/en/latest/development/contribution_rules.html#ai-assisted-contributions)
allow limited assistance such as code completion, but prohibit substantial
AI-generated code and pull requests submitted by agents. That means I can't
submit this implementation upstream as a PR.

So here it is anyway, free for anyone who wants to use Godot with a coding
agent. You can use, modify, and share it under the [MIT license](LICENSE.txt).
This is an independent experiment. The Godot project doesn't maintain it.

## Build and try it on Apple Silicon

The new flag requires a build of this fork. You can leave your regular Godot
installation alone. Install Xcode and Python 3, then run the following in a
terminal. See the [macOS build guide](https://docs.godotengine.org/en/latest/engine_details/development/compiling/compiling_for_macos.html)
for toolchain setup and optional dependencies.

```sh
git clone --depth 1 https://github.com/TheMarco/godot-offscreen.git
cd godot-offscreen
python3 -m venv .venv
source .venv/bin/activate
python -m pip install scons zstandard
scons platform=macos target=editor arch=arm64 vulkan=no angle=no accesskit=no
```

That build supports Metal and native OpenGL. To include Vulkan, install
MoltenVK as described in the build guide and omit `vulkan=no`.

Try the [included test project](tests/servers/rendering/offscreen) before
pointing an agent at your game.

```sh
./bin/godot.macos.editor.arm64 --offscreen \
  --path tests/servers/rendering/offscreen --resolution 320x180 \
  --script res://test_offscreen.gd
```

The test requests focus, checks that there is no native window handle, renders
a red frame, resizes the viewport, and checks a green frame. It should print
`Offscreen rendering passed.` and exit without interrupting you.

## Give your agent the launcher

The [Apple Silicon launcher](bin/offscreen/godot) runs the build above in
offscreen mode by default. From the root of this checkout, add it to the
**agent's shell** so commands that call `godot` use this fork.

```sh
export PATH="$PWD/bin/offscreen:$PATH"
godot --path /path/to/your/game --quit-after 120
```

You can also give the agent the absolute path to `bin/offscreen/godot`.
Here's a short instruction to put in your project's `AGENTS.md`.

> Use the Godot Offscreen launcher for visual tests. Limit each run with
> `--quit-after` or exit from the test script. Use `--headless` for logic-only
> tests. If the renderer can't start, report the error. Never launch the
> desktop editor or a windowed game as a fallback.

### Capture a frame

In a GDScript attached to a node in your scene, wait for Godot to finish
drawing before reading the viewport. This saves the game image directly,
without capturing anything else on your desktop.

```gdscript
func capture_frame() -> Error:
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    return image.save_png("user://frame.png")
```

For a sequence of frames, you can use Godot's Movie Maker with the launcher.

```sh
mkdir -p /tmp/godot-frames
godot --path /path/to/your/game --quit-after 60 \
  --write-movie /tmp/godot-frames/frame.png
```

## What to expect

| Mode in this build | Native window | Renders frames | Typical use |
| --- | --- | --- | --- |
| `--offscreen` | No | Yes | Visual tests, screenshots, recordings |
| `--headless` | No | No | Script checks, imports, logic tests |
| Direct engine launch without either flag | Yes | Yes | Interactive work |

- **macOS only.** Tested on an Apple M3 Max with Metal, native OpenGL, and
  Vulkan via MoltenVK. During those checks macOS reported no Godot windows
  or application activations.
- **GPU access is required.** Some agent sandboxes block graphics drivers.
  If initialization fails, Godot exits with an error and leaves your desktop alone.
- **One virtual window.** Native window interactions and desktop input are
  outside the scope of this mode. Instances launched with `OS.create_instance()`
  inherit offscreen mode by default.
- **Development build.** Use a clean working copy when trying a project made
  with an older Godot version, especially before importing assets.

---

<details>
<summary>Original Godot Engine README and upstream resources</summary>

## Godot Engine

<p align="center">
  <a href="https://godotengine.org">
    <img src="misc/logo/logo_outlined.svg" width="400" alt="Godot Engine logo">
  </a>
</p>

## 2D and 3D cross-platform game engine

**[Godot Engine](https://godotengine.org) is a feature-packed, cross-platform
game engine to create 2D and 3D games from a unified interface.** It provides a
comprehensive set of [common tools](https://godotengine.org/features), so that
users can focus on making games without having to reinvent the wheel. Games can
be exported with one click to a number of platforms, including the major desktop
platforms (Linux, macOS, Windows), mobile platforms (Android, iOS), as well as
Web-based platforms and [consoles](https://godotengine.org/consoles).

## Free, open source and community-driven

Godot is completely free and open source under the very permissive [MIT license](https://godotengine.org/license).
No strings attached, no royalties, nothing. The users' games are theirs, down
to the last line of engine code. Godot's development is fully independent and
community-driven, empowering users to help shape their engine to match their
expectations. It is supported by the [Godot Foundation](https://godot.foundation/)
not-for-profit.

Before being open sourced in [February 2014](https://github.com/godotengine/godot/commit/0b806ee0fc9097fa7bda7ac0109191c9c5e0a1ac),
Godot had been developed by [Juan Linietsky](https://github.com/reduz) and
[Ariel Manzur](https://github.com/punto-) for several years as an in-house
engine, used to publish several work-for-hire titles.

![Screenshot of a 3D scene in the Godot Engine editor](https://raw.githubusercontent.com/godotengine/godot-design/master/screenshots/editor_tps_demo_1920x1080.jpg)

## Getting the engine

### Binary downloads

Official binaries for the Godot editor and the export templates can be found
[on the Godot website](https://godotengine.org/download).

### Compiling from source

[See the official docs](https://docs.godotengine.org/en/latest/engine_details/development/compiling)
for compilation instructions for every supported platform.

## Community and contributing

Godot is not only an engine but an ever-growing community of users and engine
developers. The main community channels are listed [on the homepage](https://godotengine.org/community).

The best way to get in touch with the core engine developers is to join the
[Godot Contributors Chat](https://chat.godotengine.org).

To get started contributing to the project, see the [contributing guide](CONTRIBUTING.md).
This document also includes guidelines for reporting bugs.

## Documentation and demos

The official documentation is hosted on [Read the Docs](https://docs.godotengine.org).
It is maintained by the Godot community in its own [GitHub repository](https://github.com/godotengine/godot-docs).

The [class reference](https://docs.godotengine.org/en/latest/classes/)
is also accessible from the Godot editor.

We also maintain official demos in their own [GitHub repository](https://github.com/godotengine/godot-demo-projects)
as well as the [Asset Store](https://store.godotengine.org/).

There are also a number of other
[learning resources](https://docs.godotengine.org/en/latest/community/tutorials.html)
provided by the community, such as text and video tutorials, demos, etc.
Consult the [community channels](https://godotengine.org/community)
for more information.

[![Code Triagers Badge](https://www.codetriage.com/godotengine/godot/badges/users.svg)](https://www.codetriage.com/godotengine/godot)
[![Translate on Weblate](https://hosted.weblate.org/widgets/godot-engine/-/godot/svg-badge.svg)](https://hosted.weblate.org/engage/godot-engine/?utm_source=widget)

</details>
