# AtomEngine

[![CI](https://github.com/fgdoliveira/AtomEngine/actions/workflows/ci.yml/badge.svg)](https://github.com/fgdoliveira/AtomEngine/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.txt)

[![C++20](https://img.shields.io/badge/C%2B%2B-20-00599C?logo=cplusplus&logoColor=white)](https://en.cppreference.com/w/cpp/20)
[![CMake 3.26+](https://img.shields.io/badge/CMake-3.26%2B-064F8C?logo=cmake&logoColor=white)](https://cmake.org/)
[![Platform: Windows 10/11](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6)](#building)
[![Graphics: Direct3D 12](https://img.shields.io/badge/graphics-Direct3D%2012%20%28SDL%20GPU%29-555555)](https://wiki.libsdl.org/SDL3/CategoryGPU)
[![Shaders: HLSL to DXIL](https://img.shields.io/badge/shaders-HLSL%20%E2%86%92%20DXIL-555555)](#building)

[![SDL 3.4.18](https://img.shields.io/badge/SDL-3.4.18-1D4F8C)](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.18)
[![GLM 1.0.1](https://img.shields.io/badge/GLM-1.0.1-2E7D32)](https://github.com/g-truc/glm/releases/tag/1.0.1)
[![Dear ImGui 1.92.9 docking](https://img.shields.io/badge/Dear%20ImGui-1.92.9%20docking-7B3FA0)](https://github.com/ocornut/imgui/releases/tag/v1.92.9-docking)
[![cgltf 1.15](https://img.shields.io/badge/cgltf-1.15-E65100)](https://github.com/jkuhlmann/cgltf/releases/tag/v1.15)
[![nlohmann/json 3.12.0](https://img.shields.io/badge/nlohmann%2Fjson-3.12.0-C62828)](https://github.com/nlohmann/json/releases/tag/v3.12.0)
[![doctest 2.5.3](https://img.shields.io/badge/doctest-2.5.3-00838F)](https://github.com/doctest/doctest/releases/tag/v2.5.3)

A small C++20 game engine built step by step as a learning and portfolio
project, on **SDL3's GPU API (Direct3D 12)** - with a showcase that shows
what it can do, two games made with it, and a sample to start your own.

Current version: **0.0.21 "Binary SDK"** - a game links a prebuilt
engine. The engine installs as a CMake package (`find_package(AtomEngine)`,
`Atom::Engine`, `Atom::Framework`) behind a checked public-header
boundary, and ships as a **binary SDK** zip: headers, Debug and Release
libraries, compiled shaders, the shared content and two tools. A game
made from it builds in seconds instead of compiling the engine, and CI
builds one on every pull request. (0.0.20 was Source SDK: games outside
the engine's repository, with their own build; 0.0.19 Atom Workspace.)
See [CHANGELOG.md](CHANGELOG.md) · [Features](docs/Features.md) ·
[Architecture](docs/Architecture.md) · [Getting started](docs/Getting-Started.md).
Play DRIFT on Itch.io: [drift-atomengine](https://fgdoliveira.itch.io/drift-atomengine)

```text
Engine/      the engine (namespace Atom): window, GPU renderer, audio, input, physics, UI drawing
Framework/   what every app shares (AtomFramework): levels, world, player, environments, UI kit, settings, testing
Authoring/   what the tools know about content (AtomAuthoring): level checks, the inspector, the scene preview
Project/     what a project is (AtomProject): its descriptor, creation
WorkspaceUI/ the workspace's ImGui host and its parts; Tools/Workspace is the program
Apps/        what is made with them, by purpose (each a project with a <Name>.atomproject.json):
  Showcase/    the engine's front door: a lakeside village, and the lens
  Games/       products: the demo (a night street and its story) and DRIFT (a three.js port)
  Samples/     HelloAtom: the smallest app - start here to build your own
  Benchmarks/  AtomArena: seeded, controlled workloads, measured
Content/     assets several apps share: the kit, the sky, fonts, environment presets
```

## The engine

Each capability below with its evidence (code, tests, cost, limits) is in
[docs/Features.md](docs/Features.md); how each one works is in the
[technical manual](docs/AtomEngine-Tech-Manual.md).

**Rendering** — forward renderer on SDL_GPU / D3D12 with HLSL shaders compiled
offline to DXIL; off-screen HDR target with configurable render scale and
MSAA; hemispheric + sun lighting with baked light (vertex colours and
lightmaps, per chunk); a few live point lights (culled per draw); a spot
light (the flashlight) with a Blinn-Phong highlight from each material's
roughness and its own perspective shadow map, culled to its cone;
exponential height fog; a directional shadow map (texel-snapped, PCF); alpha-tested foliage and cloth,
and decals; emissive masks, a quarter-resolution glow and halo billboards;
a night-sky panorama and a procedural day sky; stylized water (Fresnel
toward the sky, a half-resolution planar reflection clipped by an oblique
near plane, glint, foam, rain rings); rain streaks; wet surfaces; toon
shading and inverted-hull outlines; rigid node animation, skeletal skinning
(linear blend, up to 64 joints, in the vertex shader) and wind sway; ACES tonemapping, colour grade, film grain and vignette;
instanced particles; chunk and cell culling with near/mid/far layers,
impostors and skyline cards; draw sorting; render-to-texture; a 2D
text/UI overlay, sharp at any window size.

**World** (the framework) — glTF models, collision proxies, light bakes and
lightmaps generated procedurally by Blender scripts; levels described in
JSON with schemas (models, spawns, lighting, entities, animations, chunks
and cells, lights, sequences, screens), placed with Blender markers; a
level manager that loads, unloads (RAII), fades between levels and
hot-reloads them; entities built from capabilities instead of a class
hierarchy; a first-person controller with wall sliding and step-up.

**Weather** — environment presets as data (sun, ambient, fog, sky, water,
rain, wind), blended deterministically at runtime; the wind drives sway,
leaves and the rain's slant.

**Animation** — clips sampled into poses and blended per joint; an
animation state machine as data; animation events; a third-person
character with a spring-arm camera; debug views of the skeleton, skin
weights and bind pose.

**Audio** — a software mixer with 3D attenuation, panning and a room
reverb; and a live synth on the audio thread, played through a lock-free
command queue (DRIFT's whole soundtrack).

**UI, settings and tools** — one UI kit and theme for every app (captions,
hint bars, callouts, menus), a title/pause menu and a player settings
screen (display, quality, volume, GPU), saved per app; one F1 overlay,
drawn by the engine; Atom Workspace for development (below); frame-time
logging, paired A/B benchmarks and a Showcase benchmark mode.

**Observability** — log lines with a time, a level and the subsystem that
speaks; the CPU's work and its wait for the GPU, every frame; process and
GPU memory; CPU profiling zones and a built-in tracer (Perfetto); when a
frame fails, the reason, adapter and driver; on a crash, a minidump and a
short report in the player's folder; ATOM ARENA, a seeded benchmark.

**Testing** — doctest unit tests for the pure logic, and an in-game
scenario harness that drives the real apps from scripts.

## The Showcase

`build/bin/<config>/Showcase/Showcase.exe` (the default startup project). A
lakeside village through a day - clear day, sunset, night, rain - built
only from the engine and the framework. It opens on a title: **Explore**,
**Benchmark**, **Settings**, **Quit**.

- **Explore:** walk the village: the lane and its lamps, the jetty, the
  workshop (someone works there: E to watch them up close in the
  character lab, Tab to drive them), the toon-shaded shrine under the
  cedars, and the radio shed (J K L ; play the live synth, U I tone, O
  echo). 1-5 jump to a place, P skips to the next time of day, T pauses
  the clock.
- **The lens (Tab):** callouts on what you're looking at - each a Feature
  with its engine system, its live cost, its source file and manual
  section; 1-9 and 0 switch a feature off to see what it contributes.
- **Benchmark:** a fixed 40 s flight over the village through the four
  times of day; writes `out/benchmark-<date>-<time>.txt` (graphics card,
  resolution, settings, median / p95 / p99 frame times overall and per
  time of day).
- Esc brings the menu back; F1 numbers, F2-F8 view switches.

## The games

**The demo** (`Apps/Games/Demo`, `build/bin/<config>/Demo/Demo.exe`): a night street
with a story. Talk to the shrine keeper by the torii, find a way through
the shrine gate, try the door of the house at the east end of the street,
and take the field path to the windmill. At the bus stop, wait for the
night bus to the city: walk its street and alley, listen for the train,
and step into the pachinko hall - one machine is free, and 300 balls buy
something from the prize shelf. Back in the house, a flashlight lies on
the entry step: with it, the dark corridor leads down into a cellar and a
tunnel - follow the chalk only the beam shows. The Kawasaki parked by the
east end rides a foggy coast road at night to a shore with a jetty, and
back. It opens on a title (Continue / New game); stone lanterns keep your
progress.

| Key | Action |
|---|---|
| WASD / Shift / Mouse | move / jog / look |
| E | interact; in dialogue: continue / confirm |
| F | flashlight on / off (once found); on the bike, the headlight |
| W S or 1–4 | choose a dialogue option |
| A D / W S (riding) | steer / speed |
| Esc | pause menu: resume, settings, quit to title, quit |
| F1 / F2-F8 / F9 / M | overlay / view switches / unease events / mute |

At the pachinko machine: Space (hold) launches balls, Up / Down or the
wheel set the strength, B or Enter buys 50 balls for 10 tokens, Q or
Backspace stands up.

**DRIFT** (`Apps/Games/Drift`, `build/bin/<config>/Drift/Drift.exe`): a faithful port
of a three.js web game - fly an endless path at dusk through rings, orbs
and rocks, to music synthesised live. Click to launch; WASD, the arrows or
the mouse steer; Shift boosts; M mutes; Esc pauses (resume, settings,
quit).

Both are packaged for players: `pwsh Tools/Dist/package.ps1 -Game Demo`
or `-Game Drift` (see Distribution).

## Atom Workspace

`build/bin/<config>/AtomWorkspace/AtomWorkspace.exe`: the engine's
development program (v0.0.19). One window of docked panels; any panel can
be dragged out into a window of its own, and closing it docks it back.

- **Start:** create a project, open one (`<Name>.atomproject.json`), the
  recent ones and the engine's own (the bundled apps are projects too).
- **Scene:** the project's level, drawn without its game - levels are
  data. Right mouse + WASD/QE flies, the wheel sets the speed, F frames
  the selection, whose bounds are drawn over the scene.
- **Assets, Hierarchy, Inspector:** the project's files (double-click a
  level to show it), the level's entities, and what the selected one is -
  where its position came from, model, collider, interaction, warnings.
- **Preview:** environment presets and live edits, the sky picture, the
  level's lighting, render switches, performance - nothing saved; Copy as
  JSON gives the block for the file.
- **Validate, Build, Run** (the toolbar): `AtomLevelCheck`, the build and
  the game, each a separate process, with its output in the **Console** as
  it comes - double-click a line naming a file to open it - its exit code,
  and Stop. A game builds in its own `build/` folder (the first Build
  configures it through its preset); the bundled apps in the engine's. A
  disabled button says why.

Layout and recent projects are kept in `%APPDATA%\AtomEngine\Workspace\`
(View > Reset Layout restores the default). `ATOM_WORKSPACE_VIEWPORTS=0`
keeps every panel inside the window. `AtomWorkspace --project <descriptor>
[--level <name>]` opens one at start.

## Build your own

A game is a folder of its own, anywhere. Create it in the workspace
(File > Create Project) or with
`AtomProjectTool create --in <folder> --name MyGame`: its descriptor, the
standard folders, and its own build - a `CMakeLists.txt` that uses the
engine and makes the game with `atom_add_project`, presets, and a
`.gitignore`. The engine is a binary SDK (found with `find_package`) or
its source (compiled below the game) - whichever `ATOM_ENGINE_DIR` names.
This machine's engine is named only in the untracked
`CMakeUserPresets.json`, so the folder can be its own repository:

```sh
cd MyGame
cmake --preset atom                   # or: -DATOM_ENGINE_DIR=<SDK or engine source>
cmake --build build --config Debug    # with an SDK, only the game compiles
```

`Apps/Samples/HelloAtom` is a complete app in about 150 lines: a window, a
level from JSON, walking, F1 and scenarios.
[docs/Getting-Started.md](docs/Getting-Started.md) walks through both, and
section 7 turns a new project into HelloAtom.

**The source SDK.** `pwsh Tools/Dist/sdk.ps1` makes
`Dist/AtomSDK-v<version>-src.zip` (about 12 MB): the engine, framework,
authoring, project and workspace libraries, the workspace and the two
command-line tools, shaders, `Content/`, the pinned dependencies without
their tests and samples, HelloAtom, the docs and every licence - staged
from what git tracks and checked (`verify-sdk.ps1`: nothing
development-only, and it configures on its own). `pwsh
Tools/Dist/test-sdk.ps1` uses it as a stranger would: extracted outside
the repository, its own `AtomProjectTool` makes a game in another folder,
which becomes HelloAtom, builds in Debug and Release, and passes HelloAtom's
scenario.

**The binary SDK** (v0.0.21). `pwsh Tools/Dist/sdk.ps1 -Binary` makes
`Dist/AtomSDK-v<version>-win64.zip` (about 36 MB): the engine and
framework's public headers and static libraries (Debug and Release),
the compiled shaders, `Content/`, SDL3, GLM and nlohmann/json with their
CMake config files, `AtomProjectTool` and `AtomLevelCheck`, HelloAtom's
sources, the docs and every licence. A game uses it with
`find_package(AtomEngine CONFIG)` and links `Atom::Engine` and
`Atom::Framework` - or through `atom_add_project`, as above. It needs MSVC
and the engine's static C++ runtime (/MT), which `atom_add_project` sets;
no shader compiler. `verify-sdk.ps1 -Binary` checks it holds what a game
needs, no private headers or sources, and no file that records the build
machine's user folder; `test-sdk.ps1 -Binary` builds HelloAtom from it in
Debug and Release (about 75 s, against about 16 minutes from source).
Atom Workspace stays in the source SDK: it runs from a source tree.

Building the package yourself: configure with `-DATOM_INSTALL_SDK=ON`
(shaders on), build each configuration, and `cmake --install build
--config <config> --prefix <folder>`.

## Building

Requirements: Windows 10/11, Visual Studio 2022+ (C++20), CMake ≥ 3.26, and
`dxc` (found automatically in the Windows SDK or the Vulkan SDK).

```sh
git clone --recursive https://github.com/fgdoliveira/AtomEngine.git
cmake -B build -S .
cmake --build build --config Release
build/bin/Release/Showcase/Showcase.exe   # or Demo/Demo.exe, Drift/Drift.exe, HelloAtom/HelloAtom.exe
build/bin/Release/AtomWorkspace/AtomWorkspace.exe   # the development program
```

Dependencies are git submodules in `external/`, each pinned to one commit
(`git submodule status` shows them):

| Library | Version | Licence | Used for | Ships in packages |
|---|---|---|---|---|
| [SDL](https://github.com/libsdl-org/SDL) | 3.4.18 | zlib | window, input, audio, the GPU API (Direct3D 12) | yes (`SDL3.dll`) |
| [GLM](https://github.com/g-truc/glm) | 1.0.1 | MIT (or Happy Bunny) | vector and matrix maths | yes (header-only) |
| [Dear ImGui](https://github.com/ocornut/imgui) | 1.92.9 (docking) | MIT | Atom Workspace's panels | no (the workspace only) |
| [cgltf](https://github.com/jkuhlmann/cgltf) | 1.15 | MIT | loading glTF / `.glb` models | yes |
| [nlohmann/json](https://github.com/nlohmann/json) | 3.12.0 | MIT | levels, dialogue, settings | yes |
| [doctest](https://github.com/doctest/doctest) | 2.5.3 | MIT | unit tests | no (tests only) |

Fonts: Shippori Mincho (the demo) and Space Grotesk (DRIFT), both under the
SIL Open Font License 1.1; ProggyClean (MIT), embedded for the F1 overlay. Every shipped licence travels in a package's
`THIRD_PARTY_NOTICES.txt`.

Build options (CMake `-D`):

| Option | Default | What it builds |
|---|---|---|
| `ATOM_BUILD_GAME` | ON | the apps' shaders, and the Showcase, the demo and DRIFT (needs `dxc`) |
| `ATOM_BUILD_TESTS` | ON\* | the CPU tests, one target per owner (`AtomTests` builds them all); with the game, also the in-game scenarios |
| `ATOM_BUILD_SHADERS` | `ATOM_BUILD_GAME` | the engine's shaders alone - what a game built on the engine needs (`dxc`) |
| `ATOM_EXAMPLE_APPS` | ON\* | the bundled apps (Showcase, the demo, DRIFT, HelloAtom, ATOM ARENA) |
| `ATOM_BUILD_TOOLS` / `ATOM_BUILD_WORKSPACE` | ON\* | `AtomLevelCheck` and `AtomProjectTool` / Atom Workspace |
| `ATOM_INSTALL_SDK` | OFF | install rules: the engine as a CMake package (`find_package(AtomEngine)`), the binary SDK's build; needs the shaders |
| `ATOM_DISTRIBUTION` | OFF | the game as players get it: a windowed program, no console (development builds keep theirs) |
| `ATOM_TRACE` | OFF | records the CPU profiling zones with the built-in tracer when `ATOM_TRACE=<prefix>` is set (development builds only) |
| `ATOM_BUILD_PRESENTATION_PROBE` | OFF | presentation diagnostics: `PresentationProbe` (SDL or raw D3D12, window moves) and `SwapchainMatrix` (every swapchain kind on every adapter) |

`-DATOM_BUILD_GAME=OFF` builds the engine, framework and app libraries, the unit
tests and HelloAtom with no shader compiler - the configuration CI uses.
\* v0.0.20: ON when the engine is the top-level project; OFF when a game
adds it below its own build, which then gets only the engine, the
framework and the shaders.

Something missing or failing? `pwsh Tools/Dev/doctor.ps1` checks the
prerequisites (Windows, CMake, Visual Studio's C++ tools, `dxc`, the
submodules) and says what to install. `-Configure` adds a trial configure
in a throwaway folder; `-GamePath build/bin/Release/Demo/Demo.exe` adds the
game's own report. It only reads: no drivers, power plans or files change.

## Settings and hardware

Two choices, kept apart on purpose:

- **GPU preference** (`low-power`, the default, or `high-performance`):
  which graphics adapter the game asks for. It's a *stability* choice, read
  once at start-up, so changing it takes a restart.
- **Graphics quality** (`high`, the default, `balanced`, `low`, or `auto`):
  how much the renderer draws. It applies at once.

| Tier | Render scale | MSAA | Shadows, particles | Water reflection |
|---|---|---|---|---|
| High | 1.0 | 4× | on | where the level has one |
| Balanced | 0.75 | 2× | on | off |
| Low | 0.5 | off | off | off |

F2–F8 still change single settings; the tier then shows as *Custom*.
`auto` uses the tier calibration chose, or High if it hasn't run.

**The Settings screen** (v0.0.14: the Showcase's title, Esc in the demo
and DRIFT) changes the display (window or fullscreen), the quality, the
volume and the GPU preference ("changes on the next launch"). The demo
calibrates with `--calibrate` (below). Choices are saved
per app in `%APPDATA%\AtomEngine\<app>\settings.json` (`Showcase`, `Demo`,
`Drift`); a damaged or unknown file is ignored, never fatal.

**Log.** Development builds open a console with the game; the
distributed build (`-DATOM_DISTRIBUTION=ON`, which the package command
uses) is a windowed program with no console. Either way each run writes
its output to `%APPDATA%\AtomEngine\<app>\logs\<app>.log` (e.g.
`Demo\logs\Demo.log`), keeping the previous run as `<app>.previous.log`. It holds the version,
SDL, the GPUs tried and why, the quality and every level load. Since
v0.0.15 every line reads `[time] [LEVEL] [Subsystem] message` - INFO,
WARN, ERROR, and GAME for a game's own events - and file paths are
relative to the game's folder (no user folder in a log a player sends).
Started from a terminal, it prints there too. Scripted runs (scenarios,
benchmarks) print only, so they never overwrite the player's log. If the
game can't start when double-clicked, a message box gives the reason and
the log's path.

**When it stops** (v0.0.15). A frame that fails (a lost device, a lost
swapchain) logs why - SDL's text, which carries D3D12's removal reason
(hung, reset, driver error) - with the adapter, the driver version and
memory. A crash writes `crash-<date>-<time>.dmp` (a minidump) and
`.txt` (exception, module + offset, no paths) beside the log, and a last
line in the log naming them. Release builds keep their `.pdb` in the
build folder to read such a dump: never packaged, and the executable
names it without a path.

Command line (it overrides the `ATOM_*` variables, which override the
saved file, which overrides the defaults):

| Option | Effect |
|---|---|
| `--gpu low-power\|high-performance` | the adapter to ask for |
| `--quality auto\|low\|balanced\|high` | the quality |
| `--calibrate` | measure the tiers, save the result, quit (exit 0; 2 if no result) |
| `--diagnostics <file>` | write a report (SDL, adapter, driver, memory, present modes, MSAA, display, power, tier, effective settings) and quit |
| `--no-settings` | ignore the saved file and don't write it |
| `--reset-settings` | overwrite the saved file with the defaults |
| `--no-save` | the demo: neither read nor write the saved progress (`save.json`) |
| `--reset-save` | the demo: forget the saved progress |

Scenarios, benchmarks and `ab.ps1` never read the saved file: their
results don't depend on what someone last chose.

**Hybrid laptops** (an Intel or AMD iGPU plus an NVIDIA or AMD dGPU): the
built-in screen is usually wired to the integrated GPU. Some machines then
refuse a high-performance swapchain for that screen, and switching
monitors between the two GPUs can lose the swapchain. AtomEngine handles
both: if the high-performance device can't be created or can't present,
it starts on low-power and says which step failed, on which adapter, with
the driver's own error. The log then reads, for instance:

```text
GPU device created: backend=direct3d12 adapter="NVIDIA GeForce RTX 4060 Laptop GPU" preference=high_performance
GPU presentation failed on "NVIDIA GeForce RTX 4060 Laptop GPU": could not claim the window: Could not create swapchain! ...
GPU device created: backend=direct3d12 adapter="Intel(R) Iris(R) Xe Graphics" preference=low_power
```

`--diagnostics` reports the same as `gpu.fallback.adapter`, `.stage`
(`device` or `presentation`) and `.error`. A laptop with a hardware MUX
("NVIDIA GPU only" in the NVIDIA Control Panel's *Manage Display Mode*, or
the maker's app) can wire the panel to the dGPU itself.

A Direct3D 12 program (AtomEngine is one) reaches the dGPU only through
Windows' hybrid path. NVIDIA's per-program profile, which is how many
older D3D11 games end up on the dGPU on these laptops, doesn't apply to
D3D12, and neither does the `NvOptimusEnablement` export. Some muxless
laptops can't present a D3D12 dGPU image on their built-in panel at all;
the development laptop is one of them (ADR-006). There, use the dGPU on
an external monitor wired to it, or stay on low-power.
`SwapchainMatrix` (built with `-DATOM_BUILD_PRESENTATION_PROBE=ON`)
checks a machine in seconds: every swapchain kind, D3D11 and D3D12, on
every adapter.

If the swapchain is lost while playing, the game
saves a low-power fallback and quits cleanly (exit 3), and the next launch
explains it. In Windows' *Settings → Display → Graphics*, leave the game on
*Let Windows decide*: forcing "High performance" there overrides both
preferences, and on such a machine the game can't start.

**Calibration** (opt-in, the demo) plays two heavy views - the night
street, the windmill field in rain - at each tier twice, and picks the highest tier whose
worst 95th-percentile frame time is ≤ 13.3 ms (75 fps), then sets quality
to `auto`. It takes about a minute. It refuses to run on battery, and
reports no result when the display caps the frame rate. Calibrate plugged
in, on a cool machine, with the window left alone: the result describes
that moment.

Developer switches (environment variables). Development builds only: a
package (`ATOM_DISTRIBUTION=ON`, M82) compiles them out and ignores them,
as it does F1.

| Variable | Effect |
|---|---|
| `ATOM_START_LEVEL=<level>[:<spawn>]` | start in another level, skipping the Showcase's title. The demo: `street`, `shrine_grounds`, `machiya_interior`, `windmill_field`, `night_street`, `pachinko_hall`, `night_test`, `passage`. The Showcase: `showcase` (spawns `village`, `jetty`, `lane`, `workshop`, `shrine`, `radio`) and the documentation stages `character_lab`, `first_render` |
| `ATOM_TEST_SCRIPT=<file>` | run a scenario script and exit with 0 (pass) / 1 (fail) |
| `ATOM_VSYNC=0` | uncapped frame rate for profiling |
| `ATOM_PREWARM=0` | skip the loading-time prewarm (v0.0.15: every pipeline built, and the first frames drawn, before the game starts) - to measure what it saves |
| `ATOM_PRESENT=immediate` | with `ATOM_VSYNC=0`: tearing allowed, never waits (some displays hold the default to their refresh) |
| `ATOM_PERF_LOG=1` | after an engine warm-up, one line per block of frames: `PERF block … samples … median … p95 … mean … label …` |
| `ATOM_PERF_BLOCK=<frames>` / `ATOM_PERF_CSV=<file>` | block size (default 240) / the same rows as CSV |
| `ATOM_AUDIO_CAPTURE=<file.wav>` | record the first minute of audio output |
| `ATOM_ASSET_ROOT=<repo>` | read assets from the source tree and hot-reload the level and dialogue when their files change |
| `ATOM_ASSET_LOG=<file>` | append every asset file the game opens (once each): the evidence for the runtime payload |
| `ATOM_GPU=low-power\|high-performance` / `ATOM_QUALITY=<tier>` | as `--gpu` / `--quality`, below the command line |
| `ATOM_FRAMES_IN_FLIGHT=1..3` | frames the CPU may queue ahead of the GPU (default 2 for lower input latency, moved to 3 automatically if 2 can't hold the refresh rate; in SDL also the swapchain's buffers) |
| `ATOM_LATENCY_WAIT=late` | wait for the swapchain inside rendering, after input is read (0.0.11's order; the default waits first) |
| `ATOM_LATENCY_LOG=1` / `ATOM_LATENCY_FLASH=1` | a `LAT block` line per 20 clicks (click → frame → wait → submit → GPU done) / a black frame on each left click |
| `ATOM_WINDOW_POSITION=x,y` | open the window there (e.g. on another monitor) |
| `ATOM_CALIBRATE_SECONDS=<s>` | shorter calibration windows (tests) |
| `ATOM_SIMULATE_SWAPCHAIN_LOSS=<seconds>` | pretend the swapchain is lost after that many seconds of play, to test the fallback |

## Distribution

One command makes the Windows package players download:

```sh
pwsh Tools/Dist/package.ps1          # -NoSmoke on a machine without a GPU; -Game <name> for another game
```

It builds a Release game in its own folder (`build-dist/`, with
`-DATOM_DISTRIBUTION=ON`: windowed, no console), installs it into
`Dist/<game>/` with the CMake install rules, verifies it
(`Tools/Dist/verify.ps1`), starts it once from outside the repository,
and zips `Dist/<game>-v<version>-win64.zip`. The install rules in each
game's `CMakeLists.txt` (`Apps/Games/Demo/`, `Apps/Games/Drift/`) are the one
definition of what ships. The demo's package:

```text
Demo/
├── Demo.exe                C++ runtime linked in: no Visual C++ Redistributable needed
├── SDL3.dll                the only DLL
├── shaders/*.dxil          precompiled and signed
├── Assets/                 the shipped asset folders (the character lab stays out)
├── README.txt              for players: controls, settings, logs, what to try
├── LICENSE.txt
└── THIRD_PARTY_NOTICES.txt SDL, GLM, nlohmann/json, cgltf, stb, the fonts
```

The check fails the package if anything is missing (a shipped asset
folder, a shader, a licence), if anything development-only got in
(`.blend`, `.py`, `.pdb`, test scripts, schemas, the lab), if a binary
needs a DLL Windows doesn't have, or if a shader is unsigned. The same
revision gives the same files.

What ships and what doesn't (players keep the log and `--diagnostics`; the games carry no tool code, and F1 and the switches are compiled out), and the
whole flow, are in [docs/Architecture.md](docs/Architecture.md) §9. A
release candidate is tested on a clean Windows VM (a local procedure).

**Troubleshooting a player's report.** Ask for:
1. `%APPDATA%\AtomEngine\<game>\logs\<game>.log` (and
   `<game>.previous.log` if they started it again since). It holds
   the version, SDL, every GPU tried and why it failed, the quality, each
   level load, and why a frame failed (reason, adapter, driver).
2. `<game>.exe --diagnostics report.txt`, run in the game's folder: the
   GPU and driver, memory, present modes, display, power and effective
   settings.
3. After a crash, the `crash-*.txt` and `crash-*.dmp` in the same folder.
   Open the dump in Visual Studio or WinDbg with that release's `.pdb`.

Things they can try: `--gpu low-power` (laptops), `--quality low`,
`--reset-settings`.

## Testing

```sh
ctest --test-dir build -C Release              # everything
ctest --test-dir build -C Release -L cpu       # the CPU tests only (no GPU)
ctest --test-dir build -C Release -L scenario  # in-game scenarios
ctest --test-dir build -C Release -L demo      # one owner's: engine, framework, content, project, workspace, demo, drift, showcase, arena
```

The CPU tests are split by owner (v0.0.16): `AtomEngineTests` (the
engine's algorithms on synthetic data), `AtomFrameworkTests` (its
policies and parsers), `AtomContentTests` (the shared `Content/`),
`AtomProjectTests` (descriptors, creation, discovery), `AtomWorkspaceTests`
(recent projects, the operations' processes, the Console's parsing), and
each app's own (`DemoTests`, `DriftTests`, `ShowcaseTests`, `ArenaTests`,
in `<app>/Tests/`). A test sees only its owner's assets and the shared
content, never another app's. Each runs as `Unit.<owner>` and, where it
checks shipped files, `Content.<owner>`. `AtomTests` builds them all. A
timing comparison is never part of a run: `<target> -ts=benchmark` runs
those by hand.

**CI** (GitHub Actions, `.github/workflows/ci.yml`) runs on every pull
request and every push to master (and on demand): a fresh Windows machine
clones with submodules, configures with `-DATOM_BUILD_GAME=OFF` (no
shader compiler), builds the CPU tests (`AtomTests`) in Release and runs
them. It answers
"does a clean clone build and pass?". A second job runs
`Tools/Dist/package.ps1 -NoSmoke`: it builds the game and its shaders,
then stages, verifies and zips the distribution. It's a check, not a
release channel: the ZIP isn't kept, and packages for players are made
and published by hand. The in-game scenarios and every performance measurement stay local: they
need a real GPU, and hosted machines time things too noisily.

The workspace tests itself: `AtomWorkspace --test <folder>`
(`Scenario.workspace.workspace_self_test`) opens the Demo, previews and
inspects, switches the sky picture and an environment, creates and opens
a project, and validates HelloAtom as a process;
`workspace_project_build` also builds and runs the project it creates.
`Project.empty_configures` configures a fresh project on its own, through
its preset, and the engine with the bundled apps off;
`SDK.consumer_builds` builds and runs a game whose CMake adds the engine
below it, in Debug and Release (it fails on a C++ runtime, standard or
define that doesn't reach the game) - CI runs it on every pull request,
its `SDK consumer` job; `SDK.consumer_package` (v0.0.21) builds and
installs the engine as a package, then the same game against it with
`find_package` (CI: `SDK package consumer`); `SDK.read_project` checks
`atom_add_project`'s descriptor rules. These configure tests carry the
`configure` label (the full check), apart from `SDK.read_project` (`cpu`).
`Unit.sdk` (`cpu`) checks the public-header boundary: every public header
of the engine and the framework compiles on its own and includes no
private one.

Every scenario also checks, on each level change, that the new level is
first drawn from its spawn. The asset build has its own check: it refuses
to export overlapping coplanar faces of different materials (z-fighting).

Each app owns its scenarios (`<app>/Scenarios/*.atomtest`, registered by
the app as `Scenario.<owner>.<name>`, with one short `smoke` run per app),
one command per line, addressing entities by name:

```text
teleport_to shrine_keeper
interact shrine_keeper
choose 2
expect_flag keeper_permission
wait_for_level shrine_grounds
expect_voices_max 4
```

## Measuring performance

A laptop's speed isn't constant: heat, power source and boost clocks move
frame times by more than most changes cost (unplugged, this one ran 3×
slower; after 40 minutes of load it drifted 20 % within one run). So
AtomEngine compares A and B **close together in time** and reports the
**paired difference**, never two absolute numbers from separate sessions.

- **What does a feature cost?** In-process A/B, the tightest tool: a
  scenario line `bench <setting> <a> <b> <rounds> <seconds> [settle]`, for
  any `set` switch. It alternates A and B in the order AB BA AB BA…, lets
  each switch settle (rebuilt targets aren't steady state), and reports the
  median of the rounds' differences (it always ends with the switch on B):
  `bench particles on/off: median paired delta (B - A) -0.41 ms (8 rounds, range …)`.
- **Is a frame CPU-bound or GPU-bound?** (v0.0.15) F1 (and the
  workspace's Preview > Performance) show the CPU's work (update + render) and its wait for the GPU;
  the Showcase's and ATOM ARENA's benchmark reports record both
  (`cpu_*`, `gpu_wait_*`). Mostly waiting: the GPU (or vsync) sets the
  pace, and CPU work is free; no waiting: the CPU is the limit. There is
  no GPU timing itself (SDL_GPU has no timestamp queries).
- **How much memory?** (v0.0.15) F1 (each second), `--diagnostics` and
  both benchmark reports give the process's RAM (now and its peak) and
  its GPU memory against Windows' budget (DXGI; "shared" on an integrated
  GPU, which uses system memory).
- **Where does the CPU time go inside a frame?** (v0.0.15) Build with
  `-DATOM_TRACE=ON` and run with `ATOM_TRACE=<file prefix>`: the profiling
  zones (`ATOM_PROFILE_SCOPE`, `Engine/Core/Profile.h`) are recorded and
  written at exit as a trace for ui.perfetto.dev, a per-zone CSV and the
  slowest frames with their zones. Off by default (the zones compile to
  nothing), never in a package (ADR-010).
- **How does a workload scale?** ATOM ARENA (`Apps/Benchmarks/AtomArena`) runs
  named, seeded workloads - `AtomArena.exe --benchmark --scenario
  collision_500 --frames 1200` - and `pwsh Tools/Perf/arena.ps1` runs the
  matrix in rounds (`-Trace` records each run).
- **Did a build get slower?** `pwsh Tools/Perf/ab.ps1 -A <exe> -B <exe> -Level <level>`
  alternates the two executables (ABBA) and reports the median paired
  difference. Both need `ATOM_PERF_LOG` (v0.0.7 onward). Each run has a
  wall-clock limit (`-TimeoutSeconds`, default 60 s + the run + 30 s): a
  hung game - a covered window, a driver stall, a dialog box, where the
  script's own timeout (game time) stops counting - is killed and retried
  once, and the environment variables it sets are restored however it
  ends. ctest scenarios have their own 240 s limit.
- **Trust the tools first:** `ab.ps1` with the same build as A and B must
  give ~0 ms. On the development laptop it gives up to ~0.15 ms, so smaller
  differences between builds are noise.
- **Why is it slow?** Capture a frame in PIX for Windows (Direct3D 12) or
  Intel GPA for per-pass GPU times; SDL_GPU exposes no GPU timers.

Checklist: plugged in, high-performance power plan, the laptop's own screen,
`ATOM_VSYNC=0` (or `ATOM_PRESENT=immediate`), a short idle first. Frames in
flight change frame times uncapped (3 was ~0.5 ms faster than 2 on the
Iris Xe): builds before 0.0.10 and from 0.0.12 default to 2, 0.0.10 and
0.0.11 to 3. To compare *code* across that line, set
`ATOM_FRAMES_IN_FLIGHT` the same on both sides (builds before 0.0.10
ignore it and use 2). The
300-frame warm-up in `ATOM_PERF_LOG` warms pipelines and caches, not the
hardware; the interleaving takes care of that. Timing is never a ctest
gate: `expect_bench_under` is for local use on known hardware.

**Input latency** (`Tools/Perf/latency.ps1`): how long a click takes,
per configuration, by injecting clicks into the running game (hands off
the mouse and keyboard while it runs). Two modes:

| Mode | Measures | Needs | When |
|---|---|---|---|
| `-Mode Engine` (default) | click → frame start → swapchain wait → submit → GPU done, from the engine's own timing (`ATOM_LATENCY_LOG=1`) | nothing: never asks for elevation | every iteration, automation |
| `-Mode PresentMon` | click → frame on screen, end to end, with Intel PresentMon (`-EngineLog` adds the engine's stages) | PresentMon installed, and ETW access | before a milestone's PR; after a change to presentation, display or frame pacing |

PresentMon is installed separately, from Intel or
github.com/GameTechDev/PresentMon. The script finds it with
`-PresentMonPath`, `ATOM_PRESENTMON` or the default install path, and
never downloads anything. Its event tracing needs an administrator or a
member of Windows' built-in **Performance Log Users** group. Without
either, the script explains and asks for elevation for that run only;
`-NoElevate` makes it exit instead, for unattended use. To run PresentMon
without any prompt, you can join the group yourself. This is optional and
changes a Windows security group; the script never does it:

```powershell
# in an administrator PowerShell, once; then sign out and back in
Add-LocalGroupMember -SID S-1-5-32-559 -Member $env:USERNAME
```

`ATOM_LATENCY_FLASH=1` turns the frame black on each left click (a
visible effect of the input). `ATOM_LATENCY_WAIT=late` and
`ATOM_FRAMES_IN_FLIGHT` restore older frame orders for comparison.

## Development workflow

Check a change with the cheapest step that can catch its mistakes, and
climb only when it passes (`Tools/Dev/check.ps1`):

| Change | Check |
|---|---|
| `.md`, CHANGELOG, `.gitignore`, the CI workflow | `-Level docs` - nothing to build |
| C++ or shaders, inner loop | `-Level quick` - incremental build, unit tests (seconds) |
| content JSON (levels, presets, dialogue) | `-Level quick` (the authoring tests), plus that level's scenario |
| a feature | `-Level feature -Scenario <names>` - quick + the scenarios it touches |
| a milestone | `-Level changed` - what the branch touched (below) |
| the release commit, once per version | `-Level full` - Debug and Release, everything |

**`-Level changed`** compares the branch with `origin/master` (`-Base` to
change that), including uncommitted and untracked files, and maps each
changed file to scenarios through `Tools/Dev/changed.psd1`. It prints every
file with what it chose and why, then builds Debug once and runs the unit
tests plus those scenarios. A change to packaging or a `CMakeLists.txt`
also stages and verifies the package. Docs-only branches run nothing.
A file no rule covers is flagged and gets a broad rendering set, never
silently nothing. `-DryRun` prints the plan without running it. The table
is plain data: when a scenario or a folder is added, add its rule.

Use the configuration where the defect shows (`-Config Debug` for asserts
and lifetime checks, Release for anything timed). Rebuild assets only when
Blender scripts or content products change. CI runs the unit tests and the package check on pull
requests and pushes to master; scenarios are always a local job.

**Privacy.** The repository is public, so nothing personal goes in it:
`pwsh Tools/Dev/privacy.ps1` fails on a local user path (`C:\Users\<name>`),
an email address or a key in any tracked file, binaries included. With
`-Range origin/master..HEAD` it also checks that each commit is signed with
a noreply address. Set it once per clone:
`git config user.email <id>+<user>@users.noreply.github.com` (GitHub,
Settings > Emails). CI runs the check on every pull request.

## Content pipeline

Pachinko machines are JSON files in `Assets/Machines/` (schema in
`Assets/Schemas/machine.schema.json`): walls, rails, nails, the launcher,
pockets, the gate and the rules. `Tools/Machines/night_fever_layout.py`
lays out the shipped one.

Most geometry and textures are generated by Python scripts in
`Tools/Blender/` and exported headlessly; a level can also be modelled by
hand in a `.blend` (v0.0.17). The resulting `.glb` files are committed, so
building the engine never needs Blender. Rebuilds are byte-identical, and
an unchanged output is not rewritten.

```sh
pwsh Tools/Blender/export.ps1 -List                        # the export units
pwsh Tools/Blender/export.ps1 -Only fields                 # one level: models, bakes, markers
pwsh Tools/Blender/export.ps1 -Only fields -What markers   # its markers only
pwsh Tools/Blender/export.ps1                              # everything
pwsh Tools/Blender/export.ps1 -Scene <scene.blend> -Level <level>   # a hand-made level
```

`export.ps1` finds Blender and exports, then runs `AtomLevelCheck`, which
checks every app's levels without starting the game: missing or
unreadable models, clips a model doesn't have, duplicate names, level
changes to nowhere, and markers the level file overrides. Lightmap bakes are
cached in `build/bake_cache/`: a bake whose inputs haven't changed is
skipped. With a warm cache, everything takes about 37 s, one unit 4-12 s,
and one level's markers 4 s; a changed lightmap still bakes for minutes.
`-Gpu` bakes on an NVIDIA GPU for quick light tuning. Those lightmaps
aren't byte-identical, and a test refuses them, so rebuild on the CPU
before committing.

Levels are JSON files in `Assets/Levels/`, dialogue in `Assets/Dialogue/`;
both declare a schema for editor completion and checks. Spawns and
entities can be placed in Blender with `spawn:<name>` / `entity:<name>`
empties (the AtomEngine panel, `pwsh Tools/Blender/open.ps1`, makes them),
exported to `Assets/Levels/<level>.markers.json`. A position written in the
level file wins over its marker, and the level says so in a warning.
The workspace's Hierarchy and Inspector show a level's entities. Run the game with
`ATOM_ASSET_ROOT=<repo>` to see edits to level files, markers, models and
dialogue within a second, without restarting.

Who owns which file, the three ways of working (procedural, by hand,
debugging), and external models: [docs/Authoring.md](docs/Authoring.md).

## Documentation captures

`first_render` rebuilds the scene the engine first drew, a grid plane
with spinning cubes, for illustrating the first concepts (depth,
transforms, lighting, shadows, fog, MSAA, post). One command renders
before/after screenshots and frame sequences into `out/img/first_render/`
(not committed) and turns the sequences into looping GIFs:

```sh
pwsh Tools/Docs/capture_first_render.ps1        # needs a Release build and Blender 5.2
```

The shots are directed by `Tools/Docs/first_render.atomtest`, a scenario
script: `screenshot <stem>`, `capture <stem> <count> <every>`, `pan …
[stem]` (a panning camera, optionally filmed) and `set <what> <value>`
(msaa, scale, fog, shadows, post, sun, particles, fov, overlay, hud,
world, fixed_dt). Each file is named after the manual section it
illustrates.

The character lab has its own: skinning, the skeleton and weights, every
clip, a crossfade, the walk/run blend, the state machine, driving and the
spring arm, into `out/img/character_lab/`:

```sh
pwsh Tools/Docs/capture_character_lab.ps1
```

## Layout

```text
Engine/    Assets Audio Core Debug Physics Platform Renderer Scene UI
Framework/ what every app shares: Character Diagnostics Environment Interaction
           Level Platform Schemas Settings Testing UI (kit, menus, settings screen) World
Authoring/ the tools' content knowledge: Level (LevelCheck), Debug (the inspector), Preview (the scene preview)
Project/   project descriptors, creation, finding the engine's examples (AtomProject)
WorkspaceUI/ the ImGui host, recent projects, the operations' processes, the Console's parsing
Apps/      each app owns its Assets/, Tests/ (CPU tests) and Scenarios/ (in-game runs):
  Showcase/            the engine's front door: the village, the lens and its Features, menus, benchmark
  Games/Demo/          dialogue, pachinko, the flashlight, its levels and assets, its package
  Games/Drift/         its rules and music in DriftLib, its assets, its package
  Samples/HelloAtom/   the smallest app (docs/Getting-Started.md)
  Benchmarks/AtomArena/ a seeded benchmark
Content/   assets several apps share: Kit, Sky, Fonts, Environments, First (the first-render stage)
Shaders/   HLSL, compiled to DXIL at build time
Tools/     Workspace (AtomWorkspace), ProjectTool (AtomProjectTool),
           Blender (the content build, export.ps1, the marker panel), LevelCheck (AtomLevelCheck),
           Perf (benchmark scripts), Dev (check, doctor), Dist, Docs
Tests/     the CPU tests of what isn't an app's: Engine/, Framework/, Content/, Project/, Workspace/, and Support/
cmake/     AtomTesting (test targets, scenarios), AtomApps (each app's runtime folder)
docs/      the technical manual (concepts), Architecture.md (structure), Features.md (the catalog),
           Getting-Started.md, Authoring.md (making content)
.github/  CI
external/ pinned dependencies
```

## Licence

Code: MIT, see [LICENSE.txt](LICENSE.txt). Third-party libraries keep their
own licences (the table in [Building](#building)). Fonts: a Latin subset of
Shippori Mincho for the demo and the Showcase (`Content/Fonts/`) and Space Grotesk for DRIFT
(`Apps/Games/Drift/Assets/Fonts/`), both SIL Open Font License 1.1.
Third-party assets used as they came are credited beside them: the demo's
shrine keeper in
[Apps/Games/Demo/Assets/ThirdParty/README.md](Apps/Games/Demo/Assets/ThirdParty/README.md)
(shipped with the game), the Showcase's character in
[Apps/Showcase/Assets/ThirdParty/README.md](Apps/Showcase/Assets/ThirdParty/README.md).
