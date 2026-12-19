# Changelog

## 0.0.21 — Binary SDK

A game links a prebuilt engine. The engine's public headers are declared
and checked, the engine installs as a CMake package that a game finds
with `find_package(AtomEngine)`, and it ships as a binary SDK zip beside
the source one. HelloAtom built from it in Debug and Release takes about
75 s, against about 16 minutes from source; CI builds a game against the
package on every pull request.

### Added
- **The public-header boundary.** AtomEngine's and AtomFramework's public
  headers are a CMake `FILE_SET HEADERS`: what code outside them includes,
  and what those headers include (80 of 83). `Unit.sdk` compiles each on
  its own, and the configure stops if one includes a private header.
- **The engine as a CMake package** (`-DATOM_INSTALL_SDK=ON`, then
  `cmake --install` per configuration): public headers, the static
  libraries (Debug ones end in `d`, so both share a folder),
  `AtomEngineConfig.cmake` with a version file (same minor version only)
  and a targets file per configuration, `atom_add_project`, the compiled
  shaders and `Content/`; SDL3, GLM and nlohmann/json through their own
  install rules. `find_package(AtomEngine CONFIG)` gives `Atom::Engine`
  and `Atom::Framework` and the engine's C++ runtime
  (`ATOM_MSVC_RUNTIME`); a project-wide other runtime is refused.
- **The binary SDK:** `pwsh Tools/Dist/sdk.ps1 -Binary` makes
  `Dist/AtomSDK-v<version>-win64.zip` (about 36 MB): the package,
  `AtomProjectTool` and `AtomLevelCheck`, HelloAtom's sources, the docs
  and the licences. It is built from a drive letter mapped to the
  repository, so no file records the build machine's folders;
  `verify-sdk.ps1 -Binary` checks that, its contents and that a project
  finds it; `test-sdk.ps1 -Binary` builds HelloAtom from it.
- **Tests:** `Unit.sdk`, `SDK.consumer_package` (the engine installed,
  then a game against it with `find_package`) and its CI job
  `SDK package consumer`.

### Changed
- **New projects take either engine:** their `CMakeLists.txt` finds an
  SDK as a package when `ATOM_ENGINE_DIR` names one, and adds the source
  below it otherwise. `AtomProjectTool --engine` accepts both; installed
  in an SDK, it and `AtomLevelCheck` default to that SDK.
- `Atom::Engine` and `Atom::Framework` name the libraries in the engine's
  own tree too; `atom_add_project` links them.
- AtomFramework's JSON dependency is PUBLIC: a public header
  (`Level/JsonText.h`) includes it.
- GLM is header-only (its compiled library held nothing the engine uses).
- `check.ps1 -Level changed`: a changed file that matches no rule gets
  the fallback instead of stopping the run.

## 0.0.20 — Source SDK

A game no longer lives inside the engine. It is a folder anywhere - its
own repository - with its own build that adds the engine below it, made
by the workspace or `AtomProjectTool` and built and run by the workspace
there. The engine ships as a source SDK, tested by building a game from it
outside the repository.

### Added
- **Projects own their build.** A new project (`<folder>/<Name>/`, made
  anywhere) has a top-level `CMakeLists.txt` that adds the engine
  (`add_subdirectory(${ATOM_ENGINE_DIR})`) and calls `atom_add_project`;
  `CMakePresets.json` (`default`: the engine from `ATOM_ENGINE_DIR`); a
  git-ignored `CMakeUserPresets.json` (`atom`: this machine's engine -
  never in a tracked file); a `.gitignore`. `cmake --preset atom` and
  `cmake --build build` build it.
- **`atom_add_project([MANIFEST <file>] [CONTENT <folder>...])`**
  (`cmake/AtomProject.cmake`): the descriptor's executable from every
  `.cpp`/`.h` under its source folder once `Main.cpp` exists, linked to the
  engine and framework, its assets staged as `Assets/<Name>/`
  (`ATOM_PROJECT_ASSETS`) and the named shared `Content/` folders as
  `Assets/<folder>`. No source lists or flags in JSON;
  `atom_read_project` checks the descriptor with the C++ parser's rules.
- **The workspace builds and runs them:** the first Build configures the
  project through its preset (writing `CMakeUserPresets.json` for a cloned
  one), then builds in `<project>/build`; Run starts it from there. Build
  is a chain of processes, each after the one before succeeded.
- **The source SDK:** `pwsh Tools/Dist/sdk.ps1` makes
  `Dist/AtomSDK-v<version>-src.zip` (about 12 MB) from what git tracks -
  the engine, framework, authoring, project and workspace libraries, the
  workspace and its tools, shaders, `Content/`, the dependencies without
  their tests and samples, HelloAtom, docs, licences and an
  `SDK-README.txt`. `verify-sdk.ps1` checks it holds what a build needs,
  nothing development-only, and configures on its own; `test-sdk.ps1`
  builds HelloAtom as a new game from it, outside the repository, in Debug
  and Release.
- **Build options:** `ATOM_BUILD_SHADERS`, `ATOM_BUILD_TOOLS`,
  `ATOM_BUILD_WORKSPACE`; with `ATOM_EXAMPLE_APPS` and `ATOM_BUILD_TESTS`
  they default to on only when the engine is the top-level project.
- **Tests:** `SDK.consumer_builds` (a game adding the engine below it,
  built and run in Debug and Release - it fails on a C++ runtime, standard
  or define that doesn't reach the game; CI runs it too, the `SDK consumer`
  job, so a change that breaks external games fails a pull request),
  `SDK.read_project` (descriptor rules, `cpu`),
  `Scenario.workspace.workspace_project_build` (the workspace creates,
  builds and runs a project in its own folder).

### Changed
- **The engine works as a subproject:** no `CMAKE_SOURCE_DIR` - its
  folder, `Content/` and the shaders' output are cached variables; C++20
  and `ATOM_DEV_TOOLS` are AtomEngine's PUBLIC usage requirements; the
  static C++ runtime is set on a game's target by `atom_app_payload`. Under
  a game it builds only the engine, the framework and the shaders (no
  ImGui, tools, examples or tests).
- **Project discovery is retired** (`ATOM_PROJECTS_DIR`, v0.0.19): the
  engine builds only its own examples; every other project builds itself.
- **`AtomProjectTool create --in <folder> --name <Name> [--engine <dir> |
  --no-engine]`** (was `--workspace`, making `Apps/<Name>/`); the
  workspace's Create Project asks for a location, by default beside the
  engine.
- `Project.empty_configures` configures the new project on its own, through
  its preset; the workspace's self-tests register only where the Demo is.

## 0.0.19 — Atom Workspace

The development tools leave the games for a program of their own. Atom
Workspace opens and creates projects, shows their levels without the
game, and validates, builds and runs them; the games carry no tool code.
(The relocatable source SDK is the next version's.)

### Added
- **Atom Workspace** (`Tools/Workspace`, `AtomWorkspace.exe`): one window
  of docked panels, any of which can be dragged out into a window of its
  own (Dear ImGui's docking branch, multi-viewport on SDL_GPU: one device,
  a swapchain per window); closing a detached panel docks it back.
  - **Start, menu, toolbar, status bar:** create a project, open one (the
    system file dialog), recent projects, the engine's own; File, Project,
    Build, View, Help; the project and level pickers; Validate, Build,
    Run, Stop.
  - **Scene:** the project's level drawn without its game, in the
    renderer's offscreen target sized to the panel. A fly camera (right
    mouse + WASD/QE, wheel for speed), F frames the selection, whose
    bounds are drawn over the scene.
  - **Assets, Hierarchy, Inspector:** the project's folders and the shared
    `Content/` (double-click a level to show it); the level's entities,
    filtered; the selected one's report - where its position came from,
    model, collider, interaction, animation, warnings.
  - **Preview:** environment presets with blends and live edits, the sky
    picture, the level's lighting, render switches, performance -
    temporary, with Copy as JSON (what F10 had).
  - **Validate, Build, Run as separate processes:** `AtomLevelCheck
    --project`, `cmake --build` for the project's executable (in the build
    tree the workspace runs from), the built game. Output in the
    **Console** as it comes, coloured; a line naming a file opens it with
    a double-click; exit code and time; Stop. A disabled button says why
    (Run without `Source/Main.cpp`, not built yet, another running).
  - Layout and recent projects in `%APPDATA%\AtomEngine\Workspace\`, View >
    Reset Layout; `ATOM_WORKSPACE_VIEWPORTS=0` keeps panels inside;
    `--project <descriptor> [--level <name>]`; `--test <folder>`.
- **Projects:** `<Name>.atomproject.json` - schema version, name, engine
  version, source and assets folders, executable, startup level; relative
  paths only. `AtomProjectTool create --workspace <folder> --name <Name>`
  (and the workspace's Create Project) makes `Apps/<Name>/` with the
  standard folders, a README and a CMake file that builds an executable
  only once `Source/Main.cpp` exists - written in a temporary sibling and
  renamed into place, never overwriting. Names: a letter first, then
  letters, digits, `_`; never a Windows device name.
- **Discovery:** CMake finds `Apps/*/*.atomproject.json`
  (`ATOM_PROJECTS_DIR`); the bundled apps stay a list
  (`ATOM_EXAMPLE_DIRS`, `ATOM_EXAMPLE_APPS=OFF` leaves them out) and have
  descriptors too. `AtomLevelCheck --project <descriptor>`; `--app` and
  `--all` resolve through the descriptors.
- **Engine:** `Renderer::SetSceneTarget` (the frame into a texture, the
  window only cleared); `Application::OnEvent`; the F1 overlay drawn with
  the engine's `UIRenderer` and an embedded ProggyClean font (MIT, credited
  in `Engine/Debug/Fonts/`); `Font::LoadFromMemory`.
- **Libraries:** `AtomAuthoring` (LevelCheck, the entity inspector,
  `ScenePreview`), `AtomProject`, `AtomWorkspaceUI` (the ImGui host,
  recent projects, `ProcessRunner`, the Console's parsing).
- **Tests:** `AtomProjectTests`, `AtomWorkspaceTests`;
  `Project.empty_configures` (a fresh project configures with the bundled
  apps off, builds nothing yet, and the workspace configures without
  them); `Scenario.workspace.workspace_self_test` - the workspace driven
  through opening the Demo, preview, inspection, the sky picture,
  environments, a reload, creating and opening a project, and Validate as
  a process; `hello_scene_target` (the offscreen target resized and
  released).

### Changed
- **F10 is gone from the games.** Its panels are the workspace's; the
  games keep logging, crash reports, `--diagnostics` and F1. Live tuning
  inside a running game (F10 while riding) goes with it: the preview runs
  levels, not gameplay. The demo calibrates with `--calibrate`.
- **The runtime links no ImGui:** AtomEngine and AtomFramework lose it, a
  configure-time guard keeps it out, and the packages' notices list the
  embedded font instead. `DevTools` and `DevPanels` are removed;
  `LevelCheck` and `EntityInspector` moved to `Authoring/`.
- **Dear ImGui** moves to 1.92.9-docking (the workspace only).
- **The run log says "Developer switches: off (distribution build)"**
  (was "Developer tools"): what's left to compile out is F1 and the
  `ATOM_*` switches. `package.ps1`'s guard looks for the new line.
- **Scenarios:** `demo.devtools` and `hello_inspect` replaced by the
  workspace's self-test; `showcase_lens` and `hello_room` lose their F10
  lines; the `set devtools`, `inspect` and `sky_*` hooks are gone.

## 0.0.18 — Demo Vertical

The demo becomes a game to play, not a tour of features: a road out of
town on a motorbike to a shore at night, people who mumble when they
speak, and progress kept at lanterns, behind a title screen. What the
game needed went into the engine and framework where it belonged.

### Changed
- **Logs name no user folder, from the first line:** the executable's,
  the asset root's and, last, the user's home folder are removed from
  every line before the game writes its first one (the log path in
  AppData read with the user name).
- **Looking around during a sequence:** waiting for the bus (any
  sequence) froze the view as well as the feet and read as a hang; the
  mouse now looks around, movement stays off.
- **The shrine keeper is a person:** the street's `shrine_keeper` uses
  `ThirdParty/old_man_psx.glb` (author and licence in
  `Apps/Games/Demo/Assets/ThirdParty/README.md`) instead of
  the procedural `Kit/keeper.glb` (which AtomArena keeps). Scaled to
  1.65 m, held on frame 0 of its only clip; collider and talk focus
  fitted. `ThirdParty/` now ships with the demo, with its credits.

### Added
- **Progress is kept: save points and a title screen.** Lighting a stone
  lantern (the street by the torii, the night street's bus stop, the
  shore's beach hut) keeps the story flags, counters, the level, where
  you stand and look, and the flashlight and headlight. The demo now
  opens on a title over the street: Continue (shown only when something
  is kept, with where and when), New game (asks first; the old save
  stays until the next lantern), Settings, Quit; the pause menu gains
  Quit to title.
  - **Framework:** `SaveGame` (`ParseSave` never crashes or guesses: a
    broken or newer file is no save), `WriteFileAtomically` (a crash
    mid-save leaves the old file), `GameState::Clear`/`Restore`, and a
    `save` action (`{ "place" }`, `ActionContext::save`).
  - `--no-save`, `--reset-save`. Scripted runs skip the title and save to
    `out/test_save.json`, never the player's. Scenario `save_continue`.
- **Sky picture in F10's Environment panel:** a checkbox turns the
  level's sky picture off, so a weather preset's gradient sky shows (a
  picture always covered it); a list offers every PNG in the asset roots'
  `Sky/` folders to stand in for it, with an intensity, and Copy sky as
  JSON gives the level file's `"sky"` block. Development only, nothing
  saved. `set sky_picture on|off`; `AssetRoots::List`.
- **The Kawasaki, the coast road and the shore:** a parked bike on the
  street (`ThirdParty/kawasaki_spectre_psx.glb`, credited in its
  README). "Ride" takes it down a new level, `coast_road`: about 950 m
  of night road along a cliff over the sea, seen from the rider's eye,
  the headlight on the bike's nose. The rider steers (A/D) on a soft
  leash like DRIFT's - eased, the bike swinging toward where it goes -
  and sets the speed (W/S); it never stops. The bike leans into the
  bends; the engine is synthesised. Reaching the shore sets
  `rode_to_shore`. At the road's end: `shore`, a beach under dunes with a
  jetty, walked on foot; the bike rides back to the street.
  - **`ride` (level data, framework-parsed):** the vehicle, speed, the
    rider's eye, `steer` (an optional `afterFlag` makes it ride itself
    until the flag is set), and a route per spawn - direction,
    the end action, a flag. The road is the builder's: written as the
    markers' `ride_path`, so the bike rides the road that was built.
  - **Engine:** `Camera::roll`. **Framework:** `Renderable::tilt`.
  - Blender units `coast` and `shore`; scenario `ride_to_shore`.
- **Mumbled dialogue:** as the typewriter reveals a line, the speaker
  babbles in syllables (Banjo-Kazooie's voices, timed like Animal
  Crossing's): every few letters one short note from the engine's synth
  (DRIFT's), on a stream of the demo's own - no samples, no new
  dependency, nothing shared with other sound. Voices are data
  (`Assets/Data/voices.json`: `old_man`, `sinister`, `man`); a dialogue
  names its `"voice"`, a node may override it. A letter at its place
  always sounds the same, so a line replays identically. Skipping,
  a new line or closing cuts the voice in ~30 ms; a backlog or a full
  queue drops syllables, never the text; without a device it's silent.
  The shrine keeper speaks as `old_man`. Stats `voice_syllables`,
  `voice_dropped`.
- **Typewriter pauses:** a beat after `, ; :`, a breath after `. ! ?`
  and the ellipsis.
- **`animation.time`:** where in the clip an entity starts; with
  `"autoplay": false`, the pose it holds. Negative is an error.

### Fixed
- Quitting after picking a sky picture in F10 aborted (Debug): the
  picture's texture outlived the GPU device. Released at shutdown; the
  `devtools` scenario picks one and quits.
- The first dialogue voices were inaudible on laptop speakers (-40 dBFS,
  mostly bass); a test now keeps every voice above a level and
  brightness floor.
- Riding felt stepped: the road's direction now blends along each
  sample, steering accelerates, the edge is a damped spring; a test
  bounds the frame-to-frame change of turn.

## 0.0.17 — Authoring Workflow

Editing a level gets shorter and safer, whether by hand or by an agent.
One file decides each fact, and a generated file says so. One level, or
only its markers, exports in seconds without rewriting anything that
didn't change. One command checks every app's levels without starting a
game. F10 inspects the entities of the running level. And a level can be
modelled by hand in Blender, through the same export. Borrowed from
Hammer's entity tools; not an editor.

### Added
- **Placement source and warnings (M111):** each spawn and entity keeps
  where its position came from (the level file, its Blender marker, or
  the file over the marker). `LevelData::warnings` explains what is
  supported but easy to miss: a position or yaw the file writes over a
  marker (moving the marker in Blender changed nothing, silently), and
  something drawn or solid left at the origin. Behaviour is unchanged.
- **`AtomLevelCheck` (M112):** `--app <app> | --all`, with no window and no
  GPU. It reports the parser's errors and warnings, plus what needs other
  files:
  - missing or unreadable models (glTF that the engine can't read, such
    as Draco-compressed);
  - files found only in another app's assets;
  - clips a model doesn't have;
  - duplicate entity names and empty colliders;
  - level changes to a level or spawn that doesn't exist.

  Each problem is printed with its severity, level, file, entity, JSON
  Pointer and a fix. CTest runs it per app (`LevelCheck.<owner>`, CI too);
  the content tests share its code (`Framework/Level/LevelCheck`).
- **Incremental export (M113):** `pwsh Tools/Blender/export.ps1 -Only
  <unit> [-What markers]`, `-List`. Every output passes a byte comparison
  and an unchanged file isn't rewritten (`atom_export.py`). Exported
  alone, each of the 13 units gives the same bytes as the full build.
- **F10 entity report (M114):** the Level panel filters entities and
  inspects one: its JSON Pointer, placement source, transform, model,
  collider, interaction, animation, mover and live state, with its
  warnings. It draws the model's bounds and collider over the frame, with
  no renderer change, even with the panel collapsed. An entity with neither,
  such as an interaction on the street's vending machine, is drawn as a
  point with a line to where the player looks; at first it was drawn as a
  0.5 m box that looked like wrong bounds. `set inspect <entity>` works in
  every app with levels. The selection is a name, resolved again every
  frame, so a reload can't leave it dangling.
- **The AtomEngine panel in Blender (M115):** add spawn and entity
  markers by name, see the level file's entry for the selected one, check
  them all. `pwsh Tools/Blender/open.ps1`. The panel and the level
  builders make markers through one function.
- **A level made by hand (M116):** HelloAtom's `hello_room`, from
  `Apps/Samples/HelloAtom/Source/hello_room.blend`, exported by
  `export.ps1 -Scene` (`export_scene.py`, the same export as the
  procedural build) to the paths its level file names.
  `Scenario.hello.hello_room`; HelloAtom reads `ATOM_START_LEVEL`.
  `clean_scene.ps1` removes the personal paths Blender saves in a
  `.blend`.
- `docs/Authoring.md`: who owns which file, the three ways of working,
  checking, exporting, the panel, F10, hand-made levels, external models
  and the glTF subset the engine reads. Getting-Started: "Edit a level".
  Architecture: the authoring data flow, and ADR-012 (level rules have
  one authority, the parser).

### Fixed
- A markers-only export would have written every marker at the origin:
  Blender evaluates `matrix_world` lazily, and only a bake had triggered
  it (found by the new tests, before any such export was committed).
- The build wrote `lakeshore.markers.json` for a level that no longer
  exists (its terrain became the Showcase's in v0.0.14). A level folder's
  markers now need its level file.
- Exported alone, a unit's models came out with different object and mesh
  names than in the full build (`.001` vs `.061`: Blender's names are
  global).

### Known
- The demo's `pachinko_hall`: `prize_counter`'s position in the level file
  (x 3.6) overrides its marker (x 0). It is reported as a warning and left
  for the author to decide.
- The Blender tests (`Blender.export`, `Blender.markers`) run only where
  Blender is installed, so not in CI. The panel is tested headless; its
  drawing in Blender's UI was not clicked through.
- Only Blender 5.2 was used.

### Performance
- The frame isn't touched (no runtime change but F10 and HelloAtom's
  start level), so no A/B was run.
- Export, with a warm lightmap cache (Blender 5.2): everything about
  37 s; one unit 4-12 s; one level's markers 4 s (1.7 s of it is Blender's
  start). `AtomLevelCheck --all`: about a second.

## 0.0.16 — Normalization

Every test, scenario and asset now has an owner - the engine, the
framework, the shared content, or one app - and only sees what that owner
ships. A change is checked by its owner's tests: an engine change runs
the engine's and framework's tests and one short run of every app; an
app's change runs only that app's. The apps move under `Apps/`, by what
each is for, and each runs from a folder of its own.

### Changed
- **Tests split by owner (M105-M106):** one CPU test executable per
  owner - `AtomEngineTests` (the engine's algorithms on synthetic data;
  it links the engine only), `AtomFrameworkTests`, `AtomContentTests`
  (`Content/`), and each app's own in `<app>/Tests/` (`DemoTests`,
  `DriftTests`, `ShowcaseTests`, `ArenaTests`); `AtomTests` builds them
  all. Files that mixed contracts were split (the synthesiser and DRIFT's
  music; the fixed step, the reverb and the pachinko attract loop; level
  parsing and the shipped levels). In CTest: `Unit.<owner>`, and
  `Content.<owner>` for the doctest "content" suite (shipped files
  checked); labels `cpu`, `unit|content`, the owner. 252 cases (238
  before, none dropped).
- **Assets per owner (M106):** a test resolves its owner's assets, then
  `Content/` - never another app's (`Tests/Support/TestAssets.h`, no
  framework resolver). Each app's levels are checked by its own tests;
  ATOM ARENA's, never checked before, now is.
- **Scenarios registered by their app (M107):** `atom_add_scenarios` /
  `atom_add_scenario` (`cmake/AtomTesting.cmake`): one place for the
  environment, the failure checks, timeouts and labels, as
  `Scenario.<owner>.<name>`. Registration no longer stops when the demo
  isn't built; without the game (CI) none is registered. The demo's
  scripts moved to its own `Scenarios/`. One `smoke` run per app (a new
  3 s `drift_smoke`): 23 s together.
- **`check.ps1 -Level changed` selects by owner (M107):**
  `Tools/Dev/changed.psd1` maps folders to owners, scenarios and the
  smoke runs; only those test targets and apps are built. An engine
  change: 58 → 43 s (Debug, warm build, against 0.0.15's selection). A
  demo change builds `Demo` and `DemoTests` only and runs no engine or
  framework test - 19 → 21 s: the old unit tests were already cheap.
  `-Scenario` still takes a short name when one owner has it.
- **Each app in its own folder (M108):** `build/bin/<config>/<app>/` -
  its executable, `SDL3.dll`, the engine's shaders and the asset folders
  it declares (`atom_app_payload`, `cmake/AtomApps.cmake`); nothing
  another app copied. Dropping a folder from HelloAtom's list failed its
  scenario at once; the shared folder had hidden such gaps. Packages,
  executable names and the paths inside a payload are unchanged.
- **`Apps/` by purpose (M109):** `Apps/Showcase`, `Apps/Games/{Demo,
  Drift}`, `Apps/Samples/HelloAtom`, `Apps/Benchmarks/AtomArena` (a
  Benchmark: measuring is what it is for). Conventions, not engine
  categories (Architecture §1). Each app owns its `Assets/`, `Tests/`,
  `Scenarios/`.
- `Log.cpp` and `Trace.cpp` are the engine's private sources; every
  target linking the engine compiled them again (M103).

### Fixed
- **Arrival was not measured in the samples (M104):** `BasicTestHooks`
  answered "no error" always, so HelloAtom and ATOM ARENA skipped the
  check that a level's first frame is drawn from its spawn. Apps now say
  where they land (`ExpectSpawn`, `ExpectArrival`; ARENA's overview
  applied at load); an app that never says fails. One measurement
  (`ArrivalBetween`) for every app.
- The collision grid's wall-clock comparison left the normal test run:
  opt-in, `<target> -ts=benchmark` (M103).
- README still named 0.0.14 as the current version.

### Performance
- No runtime code changed beyond the samples' camera placement at load;
  no A/B was run.

## 0.0.15 — Observability

The engine learns to say what it is doing, and why it stopped. A seeded
benchmark, **ATOM ARENA**, gave a profiler something exact to be judged
on; the result is a minimal built-in tracer, not a dependency (ADR-010).
Every frame now tells CPU work from waiting for the GPU; log lines carry
a time, a level and who speaks; memory is reported; and when a frame
fails or the program crashes, the player's folder holds the reason, a
minidump and a report (ADR-011). The first-frame hitch every app had is
moved into loading.

### Added
- **ATOM ARENA (M93-M94):** `Samples/AtomArena`, a survival arena built
  to measure. Five workloads switched on their own - enemy update,
  collision (an all-pairs search or a uniform grid giving the same
  contacts in the same order), projectiles, a spawn spike, the per-enemy
  draw - over a pure, seeded simulation (`ArenaLib`). `AtomArena.exe
  --benchmark --scenario <kind_N>` runs one for a fixed number of frames
  and writes a report (machine, settings, state hash, frame / update /
  sim / submit / CPU / GPU-wait distributions, memory);
  `Tools/Perf/arena.ps1` runs the matrix in rounds. `arena_smoke`
  scenario; `ArenaSimTests`.
- **Profiling zones and a built-in tracer (M95-M97):**
  `ATOM_PROFILE_SCOPE` / `ATOM_PROFILE_FRAME` (`Engine/Core/Profile.h`)
  at 28 real boundaries, compiled to nothing by default.
  `-DATOM_TRACE=ON` and `ATOM_TRACE=<prefix>` record them and write a
  Perfetto trace, a per-zone CSV and the slowest frames with their zones
  (`Engine/Core/Trace.h`, ~250 lines). An external profiler was evaluated
  on the arena and rejected for now: it answered nothing the tracer
  didn't (ADR-010). Never in a package.
- **CPU work and the wait for the GPU (M99):** every frame measures
  update, render (recording and submitting) and the wait for a free
  frame or swapchain image (`Atom::FrameTiming`). F1, the F10 Frame
  panel (with a bar), the Showcase benchmark (`cpu_*`, `gpu_wait_*`) and
  the arena's report show it. Mostly waiting: the GPU sets the pace;
  no waiting: the CPU does.
- **Log lines with a time, a level and who speaks (M100):** `[hh:mm:ss.mmm]
  [LEVEL] [Subsystem] message` (`Engine/Core/Log.h`, `ATOM_LOG_INFO /
  WARN / ERROR / GAME`), every engine, framework and app output site
  converted; GAME is a game's own events (the demo's story, the arena's
  results). Paths in a message read relative to the game's folder, so no
  user folder appears in a log a player sends. The start-failure message
  box shows the message without the prefix.
- **Why it stopped (M101):** a failed frame logs SDL's reason (D3D12's
  removal reason when the device was lost), the adapter, the driver
  version and memory. A crash writes `crash-<date>-<time>.dmp` (a
  minidump) and `.txt` (app, version, exception, module + offset) to the
  per-user log folder and names them on the log's last line - tested
  with a forced access violation whose offset resolved to its source
  line. Release builds keep a `.pdb` in the build folder, never packaged,
  and name it without a path (ADR-011).
- **Memory (M101):** the process's RAM (now and peak) and its GPU memory
  against Windows' budget (DXGI; shared memory on an integrated GPU), in
  F1, `--diagnostics` (with `gpu.driver`) and both benchmark reports.

### Changed
- **The first-frame hitch moves into loading (M98):** the tracer showed
  30-50 ms on every app's first frames (pipelines compiled on first use).
  `Renderer::Prewarm()` builds every pipeline variant and the scene
  targets after the app's `OnInitialize`, then draws the frames in
  flight with no time passing. Frame 0 went from 29-49 ms to ~2 ms; the
  worst of the first three from 31-49 ms to 5-23 ms; loading takes 57-90
  ms longer. `ATOM_PREWARM=0` skips it.
- The players' READMEs name the crash files to send with a report.
- `verify.ps1` accepts `dbghelp.dll` and `psapi.dll` (part of every
  Windows 10/11).

### Fixed
- The arena's grid collision sorted the whole contact list each step;
  sorting each enemy's few neighbours cut the simulation by 22 % at 1000
  enemies, with the same final state.

### Known
- One ~20 ms frame remains on the second real frame in most runs, the
  CPU held up inside the shadow and scene passes with everything already
  built; presentation start-up is the likely cause, not confirmed.
- The arena's grid search is still slower than the all-pairs one in its
  dense crowd (recorded, not chased).

### Performance
- **The demo against 0.0.14** (`ab.ps1`, night street, 8 interleaved
  rounds, Release, plugged in, on the laptop's own screen): median paired
  delta +0.038 ms (range −0.188..+0.817), within the spread - the
  always-on frame timing, the log lines and the memory line cost nothing
  measurable. Two rounds of eight were ~0.8 ms slower; the median is
  unmoved.

## 0.0.14 — Showcase

The engine gets a front door, and a direction. The **Showcase** is a
lakeside village through a day, built only from the engine and the
framework; press Tab and a **lens** shows how each part of it is made,
what it costs and where to read about it. Each capability is a *Feature*
in a catalog checked by tests (ADR-009): from now on, that is how a
capability enters the engine. The repository is reorganised into three
layers - engine, framework, apps - and every app shares one UI, the F10
tools, a title or pause menu and a player settings screen. **HelloAtom**
shows how to build an app in about 150 lines.

### Added
- **The Showcase (M86-M88):** `Showcase/`, the default startup project. A
  village by the lake: a lane of houses and lamps, the jetty, a workshop
  where the character works (E: the character lab, Tab: drive), a
  toon-shaded shrine, a radio shed (the live synth). Time passes: clear
  day, sunset, night, rain, overcast, each held 40 s then blended (P skips,
  T pauses). Captions name places, not features.
- **Features and the lens (M87):** ten Features (water, reflection,
  shadows, fog, weather, live lights, glow, toon, character, synth), each
  with its engine system, source file, manual section, a switch and a live
  cost. Tab shows callouts and a panel; 1-9, 0 switch one off to see what
  it contributes. `docs/Features.md` lists each with its status, limits,
  tests and cost; unit tests check every Feature names a real file, a real
  manual heading and has its entry. ADR-009.
- **A title, a benchmark and settings for players (M90):** the Showcase
  opens on Explore / Benchmark / Settings / Quit, and Esc brings it back.
  Benchmark flies a fixed path through the four times of day and writes
  `out/benchmark-<date>-<time>.txt` (graphics card, resolution, settings,
  median/p95/p99/worst/mean, per time of day). The demo and DRIFT get the
  same pause menu and settings screen (display mode, quality, volume, GPU),
  which gives packaged players their settings back (gone with F10 in M82).
  DRIFT saves settings for the first time.
- **The framework's UI (M89-M90):** `DevPanels` - the F10 panels (Frame,
  Render, Lighting, Environment, Level) for any app, which adds its own
  beside them; `UiKit` - one theme and the widgets every app drew by hand
  (caption, hint bar, callout, columns, menu, toast); `UiFonts` - text
  rasterised at the size it's drawn, sharp at any window size;
  `MenuScreen`, `SettingsScreen`, `SettingsStore`. F10 now works in the
  Showcase and DRIFT, not only the demo.
- **Samples/HelloAtom (M91):** the smallest complete app - a window, a
  level from JSON, walking, F1, F10, scenarios - compiled in CI, run by
  `Scenario.hello_atom`; `docs/Getting-Started.md` walks through it.
  `BasicTestHooks` gives any such app the scenario harness.
- `showcase_tour`, `showcase_lab`, `showcase_lens`, `showcase_benchmark`
  and `hello_atom` scenarios.

### Changed
- **Three layers (M84-M85).** The demo moved to `Games/Demo` (namespace
  `Demo`, executable `Demo.exe`, package `Demo-v…-win64.zip`). The world
  layer moved into the framework: levels, the entity world, interaction,
  environments, the character and the scenario harness; the level stops
  naming the demo (`SoundLibrary`, `ScreenFactory`). Shared assets live in
  `Content/`, an app's own in its `Assets/`, looked up in that order
  (`AssetRoots`).
- **The labs fold into the Showcase (M86):** the character lab and the
  lakeshore are the Showcase's; the demo keeps its story.
- **Esc pauses** in the demo (it released the mouse) and DRIFT (it quit).
- The view switches every app accepted were copied per app; now
  `ApplyViewSwitch` (and `ApplyQualityTier`) in the framework.
- One style for the developer tools: the warm accent of the games' UI.
- `docs/Architecture.md` describes the new layering; the README is in the
  order engine → Showcase → games → build your own.

### Fixed
- Closing F10 left the mouse released: the character stopped turning
  until a click. The application now gives the mouse back.
- UI text drawn at a scale (fullscreen, large headings) was soft; the
  menus showed the OS cursor though they take only the keyboard; a
  fullscreen switch could drop the hidden cursor.

### Coverage moved
- The lab's ramp climb is the unit test `DriveTests` ("The body walks up a
  ramp onto a platform"). The quality tiers' reflection assertions went
  with the lakeshore level; no scenario checks them now.

### Performance
- **The demo against 0.0.13** (`ab.ps1`, night street, 8 interleaved
  rounds, Release, plugged in, on the laptop's own screen): median paired
  delta +0.051 ms (range −0.633..+0.745), within the spread - no
  regression from moving the world layer into the framework.
- **The Showcase** holds the 144 Hz refresh at its heaviest times of day
  (night, rain: median frame 6.94 ms, Release, M88).

## 0.0.13 — Drift

A second game. **DRIFT** is a faithful port of a three.js web game: fly an
endless path at dusk, thread rings, collect orbs, dodge rocks, while the
music, synthesised live, follows the flow. It is its own executable and
package, built from the engine and a new framework layer, sharing no code
with the demo. What it needed that was engine-shaped went into the engine
in general form. Its fidelity to the original was checked part by part:
every rule by a unit test, the look by eye, the music by tests (whether
it sounds like the original is a listening check, by ear).

### Added
- **DRIFT (M77–M80):** `Games/Drift/`. `DriftLib` holds the original's
  rules line by line, every constant kept and pinned by unit tests: the
  path, the ship and its leash, the spring camera, the course (a segment
  every 80 m: a ring, 7 orbs, 2–6 rocks), flow and the orb chain, the
  speed field (1500 stars, 120 streaks), the music. The `Drift`
  executable: the title screen, the HUD in the original's layout and font
  (Space Grotesk, OFL), WASD / arrows / the pointer to steer, Shift to
  boost, M to mute. Its models come from the original's Blender script,
  ported (`Tools/Blender/drift_models.py`).
- **Toon shading and outlines (M79):** a `BasicToon` scene-shader variant
  (three steps, as three.js's gradient map) and inverted-hull outlines,
  per material (`Material::toon`, `outline`, `outlineColor`).
- **A live synth (M80):** `Atom::Synth`, DSP modelled on the WebAudio graph
  (160 voices, PolyBLEP saw, envelopes, an RBJ low-pass bus, a delay), and
  `Atom::SynthStream`, which plays a `SynthSequencer` on SDL's audio
  thread through a lock-free command queue, with no locks or allocation
  there. More than 10× real time in Release.
- **The framework (M76):** `AtomFramework` (`Framework/`), between the
  engine and the games: the run log named per game, the settings model and
  command line, the calibration decision and, since M82, the
  `--diagnostics` report. ADR-007: games share a framework, not each
  other's code.
- **Per-game packages:** `package.ps1 -Game Drift` makes
  `Drift-v0.0.13-win64.zip` (1.9 MB, 35 files); CI packages both games.
- **`check.ps1 -Level changed` (M81):** builds Debug once and runs the
  unit tests plus the scenarios mapped from the files the branch touched
  (`Tools/Dev/changed.psd1`, a data table printed with its reasons).
  Unmapped files get a broad set, never nothing.
- Scenarios `drift_fly` (a 20 s autopilot flight) and `drift_diagnostics`.
  `latency.ps1 -Game .../Drift.exe` measures DRIFT through its autopilot,
  whose summary now includes the frame rate flown at.

### Changed
- **Packages carry no developer tools (M82, ADR-008).** A distribution
  build defines `ATOM_DEV_TOOLS=0`: `ATOM_*` switches are ignored, and F1,
  F10 and ImGui never start. Players keep the log, the start-failure box
  and `--diagnostics`. The smoke run refuses a package that logs
  "Developer tools: on". This reverses 0.0.11's "nothing stripped".
- **One F1 overlay for every game (M82):** the engine's ImGui corner panel
  (frame time, scene, draws, device, latency) and the game's own lines
  after it. The demo's old text overlay is folded into it.
- **Validation per milestone is what changed;** the full matrix runs once
  per version, before the release commit (CLAUDE.md, README).

### Fixed
- **Blurry UI text since the first font.** Font atlases had a full mip
  chain, and with 2× horizontal oversampling the GPU sampled mip 1, a
  half-resolution copy. Atlases now have one level. On a scripted capture
  the hint line changed by 31 levels on average, against a run-to-run
  noise of at most 3.
- **DRIFT's Debug build lost its scene pipeline:** the toon ramp's untyped
  literals compiled to double precision at `-Od`, which the Iris Xe
  refuses. Scenarios now fail on any "Failed to create … pipeline".

### Measured
- DRIFT, Release, 144 Hz panel: median frame 6.95 ms (144 fps), p95
  7.83 ms. Click to GPU done (`latency.ps1 -Mode Engine`, 4 rounds):
  median 20.7 ms, p95 27.5 ms; only 8 blocks of samples, so a baseline,
  not a comparison with the demo (17.5 ms the same session).
- The demo against 0.0.12 (`ab.ps1`, 8 rounds each, plugged in): night
  street −0.22 ms (−1.05..+0.38), lakeshore −0.002 ms (−0.06..+0.23).
  Both straddle zero: the engine work for DRIFT costs the demo nothing
  measurable.

## 0.0.12 — Latency

Measured first, then changed. 0.0.10 kept 3 frames in flight on frame
times alone, and its latency reasoning ("a frame twice as long costs more
than one more queued frame") went unmeasured. This version measures how
long a click takes to reach the screen, finds where the time goes, and
cuts it by a third: **36 → 24 ms at the same 144 fps.**

### Added
- **`Tools/Perf/latency.ps1` (M72):** injects left clicks (`SendInput`,
  every 120–250 ms) into the running game and measures them per
  configuration, interleaved ABBA, with paired per-round differences.
  - `-Mode Engine` (the default) uses the engine's own timing and needs
    no rights: the routine and automation path.
  - `-Mode PresentMon` measures end to end with Intel PresentMon (installed
    separately, found, never downloaded). It needs an administrator or a
    member of Performance Log Users (checked by SID); otherwise it asks
    for elevation for that run only, and `-NoElevate` exits instead. It
    never changes group membership.
  - **Trust check,** the same configuration against itself: −0.06 ms
    (−0.37..+0.07).
- **The engine's latency log (M73):** `ATOM_LATENCY_LOG=1` times each
  click from the OS's timestamp to the start of the frame that reads it,
  that frame's swapchain wait, its submit and its GPU completion (a
  fenced submit only for frames carrying a click, polled, so an upper
  bound within a frame). A `LAT block` line per 20 clicks. Off, nothing
  is timed or fenced. With it on, PresentMon's numbers are unchanged.
- `ATOM_LATENCY_FLASH=1`: a black frame on each left click (a visible
  effect of the input); `Input::WasLeftClicked` and its timestamp.

### Changed
- **The swapchain wait comes before input (M74).** The frame used to read
  input, update, then wait for a free swapchain image inside rendering.
  The wait now happens at the top of the frame (`SDL_WaitForGPUSwapchain`;
  in SDL 3.4.18's D3D12 backend, the same next-slot fence the acquire
  waits on), so an input arriving during it is read by this frame.
  `ATOM_LATENCY_WAIT=late` restores the old order.
- **2 frames in flight by default** (0.0.10–0.0.11: 3). With vsync on
  this machine 2 now holds 144 fps; 0.0.10 measured ~72 under the older
  Intel driver (6790, now 7092), the likeliest cause. **A safeguard:**
  with vsync and the default 2, the renderer checks the frame interval
  once after a warm-up and moves to 3 if 2 can't hold the refresh
  (median above 1.6 periods, `NeedsThirdFrame`, unit-tested).
  `ATOM_FRAMES_IN_FLIGHT` overrides.

### Measured
Street, 144 Hz panel, Iris Xe, plugged in, 4 rounds × 10 s, ~190 clicks
per configuration. PresentMon: Windows receiving the click → the frame
displayed. Engine: the click → that frame's GPU completion.

| Configuration | PresentMon median (p95) | Engine: swapchain wait | Engine: click → GPU done | fps |
|---|---|---|---|---|
| 3 frames, vsync (0.0.11) | 36.1 ms (37.9) | 0.04 ms | 24.6 ms | 144 |
| 2 frames, vsync | 30.2 ms (32.0) | 5.9 ms | 23.9 ms | 144 |
| **2 frames, vsync, wait first (0.0.12)** | **24.1 ms (25.9)** | **0.03 ms** | **17.4 ms** | **144** |
| 3 frames, vsync, wait first | 36.0 ms (37.8) | 0.03 ms | 24.6 ms | 144 |
| 2 frames, uncapped, wait first | 19.0 ms (23.0) | 0.03 ms | 9.7 ms | 144 shown |

- **The new default against 0.0.11's: −12.1 ms** (−12.8..−12.0), paired.
- **Where it came from:**
  - with 3 frames the CPU hardly waits; the latency sits in the GPU and
    presentation queue after submit, so moving the wait changes nothing
    there;
  - with 2 frames the CPU waited ~6 ms after reading input, which the
    early wait removes.
- **No throughput cost:** uncapped frame times don't depend on the wait's
  place (2 frames: 3.06–3.71 vs 2.89–3.61 ms).
- **This corrects 0.0.10's estimate** ("about 28 ms with 2 vs 21 ms with
  3"), which was reasoning only: measured, 3 frames was the slowest
  configuration, at 36 ms. The 72 Hz cadence 0.0.10 saw with 2 frames was
  real: AtomEngine blocked in `SDL_WaitAndAcquireGPUSwapchainTexture`, and
  SDL's D3D12 backend sizes the swapchain from the frames-in-flight limit.
- **Speed against 0.0.11** (`ab.ps1`, uncapped, 8 rounds): at the
  defaults, the night street +0.59 ms (−0.19..+1.40) and the lakeshore
  +0.32 ms (+0.26..+0.37). That's the frames-in-flight default, not the
  code: with both builds on 3 frames and the wait late, the lakeshore is
  −0.004 ms (−0.026..+0.008). Uncapped, 2 frames give up ~0.3 ms of
  frame time; with vsync, the default, both hold 144 fps and 2 frames
  are 12 ms quicker to respond.

### Known
- **Software measurement only:** from Windows receiving the input to the
  frame on screen. No mouse hardware or panel response time, no camera.
- **One machine:** Iris Xe, 144 Hz panel. The 2-frame default relies on
  this driver's behaviour; the safeguard covers a machine where 2 can't
  hold the refresh.
- **PresentMon's input association:** it credits an input to the next
  present after Windows saw it, which may not be the frame that read it.
  That's why the engine's per-click timing complements it and is never
  subtracted from it.

## 0.0.11 — Distribution

Out of the repository: a person who has never cloned AtomEngine
downloads a ZIP, extracts it, double-clicks and plays. One command makes
that package, a check proves what's in it, and CI checks on every pull
request that a clean clone can still make it. No new engine feature. Most of the runtime was already ready
(paths from the executable's folder, settings in `%APPDATA%`, an
explicit asset list); what stood in the way was a C++ runtime borrowed
from the development machine, a console window, no log, and an asset
with unrecorded rights.

### Added
- **The package command (M68):** `pwsh Tools/Dist/package.ps1` builds
  the game in `build-dist/`, stages it in `Dist/AtomGame/` with CMake's
  install rules (the one definition of what ships), verifies it, starts it
  once from outside the repository, and zips
  `Dist/AtomGame-v0.0.11-win64.zip`. The package holds `AtomGame.exe`,
  `SDL3.dll`, the signed shaders, the shipped asset folders, a players'
  `README.txt`, `LICENSE.txt` and a generated `THIRD_PARTY_NOTICES.txt`.
- **`Tools/Dist/verify.ps1`:** fails a package that misses a file, an
  asset folder or a shader; that holds development material (`.blend`,
  `.py`, `.pdb`, test scripts, schemas, the lab); whose binaries need a
  DLL Windows doesn't have (`dumpbin`); or whose shaders are unsigned.
  Its expectations come from the same CMake lists.
- **CI checks the package (M69):** a second job, on pull requests and
  pushes to master, builds, stages and verifies the distribution from a
  clean clone. It's a check, not a release channel: the ZIP isn't kept
  (16 MB per run, never downloaded). Packages for players are made with
  the package command and published by hand.
- **A log for every run (M67):** `%APPDATA%\AtomEngine\AtomGame\logs\AtomGame.log`
  (the previous run kept as `AtomGame.previous.log`), each line on disk at
  once. Scripted runs (scenarios, benchmarks) don't write it.
- **Documentation (M70):** Architecture §9 Distribution (the flow, what
  ships, a policy table for developer facilities: kept as diagnostics,
  never stripped), §7's table of what a player's machine needs,
  `docs/Distribution-Test.md` (the clean-VM procedure), and the README's
  Distribution and troubleshooting sections.

### Changed
- **No machine dependency (M66):** the C++ runtime is linked statically
  into every target, SDL3.dll included. They had imported `VCRUNTIME140`,
  `MSVCP140` and the `api-ms-win-crt-*` set, so a PC without the Visual
  C++ Redistributable couldn't start the game. `SDL3.dll` is the only
  non-Windows DLL left.
- **The distributed game is a windowed program (M67):** with
  `-DATOM_DISTRIBUTION=ON`, which the package command uses, there's no
  console window on double-click. Development builds (Debug and
  Release) keep their console. A failed start without a console shows a
  message box with the reason and the log's path.
- **The asset list is split:** `ATOM_SHIPPED_ASSETS` and `ATOM_DEV_ASSETS`.
  The character lab (`Lab/`, `ThirdParty/` and its level) stays in
  development builds for its scenario and out of the package: its rigged
  character's source and licence aren't recorded.
- **`GPUDevice`: device and presentation out of the renderer.** Creating
  the GPU device (which picks the adapter) and claiming the window (which
  creates the swapchain) were one step reporting one result, and the
  adapter was logged only when both worked. On the development laptop the
  RTX 4060 device *is* created and only its swapchain for the built-in
  panel is refused, yet every message said the high-performance GPU was
  "unavailable". `GPUDevice` now owns the device, the window claim, the
  fallback, and the swapchain's composition, present mode and frames in
  flight; the renderer owns one and stays the frame coordinator. No
  backend interface: SDL is that abstraction (ADR-001).
- **Honest start-up diagnostics:** the adapter is logged as soon as the
  device exists, before the window claim. A failed claim says which
  adapter it failed on, with SDL's error verbatim (on this laptop:
  "Could not create swapchain! ... (0x00000000)", a success code that
  hides the real failure). `--diagnostics` adds `gpu.fallback.adapter`,
  `.stage` (`device` or `presentation`) and `.error`, and SDL's versions
  now print before the renderer starts. New `Scenario.gpu_fallback`;
  unit tests for the present-mode choice and the fallback wording.
- **SDL 3.4.18** (from 3.4.16). It doesn't change the hybrid-laptop
  result: the RTX still can't present to the built-in panel.
- **`SwapchainMatrix`** (with `ATOM_BUILD_PRESENTATION_PROBE`): every
  swapchain kind (flip and bitblt models, buffer counts, formats) in
  D3D11 and D3D12, on every adapter, with no SDL. On the development
  laptop every RTX 4060 line fails and every Iris Xe line works.

### Investigated
- **Why the RTX can't present to the laptop panel:** not the engine, SDL,
  the swapchain kind, the API, NVIDIA's opt-ins or the Intel driver (all
  ruled out). It's this muxless laptop's hybrid-display stack: a D3D11
  game reaches the RTX through NVIDIA's per-game path, which D3D12
  doesn't have. Recorded as an addendum to ADR-006; the README's
  hybrid-laptop notes say what a D3D12 program can and can't use.

### Measured
| | |
|---|---|
| `AtomGame.exe` | 2.0 MB (1.74 MB before the static runtime) |
| Package, uncompressed | 25.9 MB in 122 files, 1 DLL (`SDL3.dll`) |
| ZIP | 16.1 MB |
| Packaging | 6 s with the build up to date; 132 s from a fresh clone (the CI rehearsal) |
| Same revision twice | identical payload, every file; the ZIP container differs in its own metadata |
| Dependencies (`dumpbin`) | `AtomGame.exe`: SDL3, kernel32, user32, shell32, imm32; `SDL3.dll`: Windows system DLLs only |
| Development machine | the package, copied to `%TEMP%` and started from another working directory: runs (Iris Xe), diagnostics written |
| Speed vs v0.0.10 (`ab.ps1`, 8 rounds, plugged in) | night street +0.07 ms (−0.38..+0.76), lakeshore +0.004 ms (−0.01..+0.03): no cost |
| Tests | full matrix, 18/18 Debug and Release |
| Clean VM (`docs/Distribution-Test.md`) | **to be recorded** |

No unexpected runtime dependency was found beyond the C++ runtime that
M66 removed.

### Known
- **Rendering on a clean machine isn't verified.** The clean-machine test
  is a VirtualBox VM, which has no Direct3D 12: it proves dependencies,
  paths, the log and the failure path, not a play-through.
- **The character lab isn't in the package** until its character's source
  and licence are known (or it's replaced by a character with a clear
  licence).
- **SmartScreen:** an unsigned executable downloaded from the internet
  gets Windows' "Windows protected your PC" warning (*More info → Run
  anyway*). Code signing is a cost and a process, not a code change, so
  it's left out of this release.
- **The ZIP isn't bit-for-bit reproducible**, only its contents are.

### Next
What this release showed is worth a version of its own:
1. **A play-through on a second real PC.** It's the one gap in the
   evidence, and the only test that would catch a GPU or driver
   difference.
2. **A character with a clear licence for the lab**, so the whole engine
   ships.
3. **Input latency, measured.** It was deferred in 0.0.10, and the
   frames-in-flight decision still rests on reasoning alone.
4. Code signing only when the game is published somewhere SmartScreen's
   warning matters.

## 0.0.10 — Hardware portability

Predictable on other Windows machines, without giving up what's known to
work here. Until now the low-power adapter was hardcoded and every
setting lived in F-keys and environment variables. Now the GPU choice
(a stability matter) and the graphics quality (a look-versus-speed matter)
are separate, saved, overridable from the command line, and visible.
Defaults are 0.0.9's: low-power, native resolution, 4× MSAA.

### Added
- **A settings model (M59):** `GameSettings` - schema version, GPU
  preference, quality mode, calibration record, pending fallback - read
  from JSON that never fails (bad input gives the defaults), and a pure
  `ResolveSettings`: command line > `ATOM_*` > saved > defaults. Quality
  presets High / Balanced / Low cap render scale, MSAA, shadows, particles
  and the reflection; anything else is Custom.
- **A command line (M60):** `--gpu`, `--quality`, `--calibrate`,
  `--diagnostics <file>`, `--no-settings`, `--reset-settings`, parsed
  before the device exists (`Application::OnConfigure`, `StartupConfig`).
  Scenarios, benchmarks and `--no-settings` never read saved settings.
- **Saved settings and an F10 Settings panel (M61):**
  `%APPDATA%\AtomEngine\AtomGame\settings.json`; the panel shows the
  adapter really in use, the preference ("restart required"), the quality
  and tier, calibration, reset. Scenario `quality_tiers` checks each
  tier's effect; harness `expect_quality`, `expect_reflection`,
  `move_window`.
- **Diagnostics and a doctor (M62):** `--diagnostics <file>` writes SDL
  versions, adapter, backend, preference and why, present modes, MSAA,
  scene format, display, power and the effective settings.
  `Tools/Dev/doctor.ps1` checks the prerequisites and never changes the
  system; `common.ps1` shares the tool lookup with `check.ps1`. Every PERF
  log starts with a `PERF context` line (adapter, power, tier).
- **A high-performance option that falls back (M63):** if the
  high-performance device can't be created, low-power is used at once and
  the reason shown. A swapchain lost mid-run saves a low-power fallback for
  the next launch and exits cleanly with code 3.
  `ATOM_SIMULATE_SWAPCHAIN_LOSS` and `ATOM_WINDOW_POSITION` reproduce it.
- **Calibration, opt-in (M64):** `--calibrate`, or *Calibrate now / next
  launch* in F10: two heavy views, every tier twice (H B L L B H), the
  highest tier whose worst p95 is ≤ 13.3 ms, saved with its adapter and
  resolution and used by `auto`. Refused on battery; no result when the
  display caps the frame rate.

### Changed
- **Three frames in flight** (SDL's default is two; `ATOM_FRAMES_IN_FLIGHT=1..3`
  overrides, reported in diagnostics and the PERF context). In SDL's D3D12
  backend this also sets the swapchain's buffer count, and two is double
  buffering: with vsync, every release until now missed every other
  refresh - **72 fps on the 144 Hz panel**, 13.9 ms per frame against
  6.95 ms with three (paired, 3 rounds). Three also keeps the Iris Xe from
  idling and lowering its clock (3-second medians had swung 3.5↔9.7 ms).
  A deeper queue can add a frame of input delay, but at twice the frame
  rate each frame is half as long. Calibration measures at the player's
  setting.
- `check.ps1` splits `-Scenario a,b` and fails when a name matches no
  test; `ab.ps1` warns on battery.

### Fixed
- **A crash on swapchain loss:** releasing the window or destroying the
  device after a lost swapchain corrupted the heap (0xC0000374) inside SDL.
  The device is now abandoned on that path, and the process exits.
- **The F10 Settings panel** opened under the Environment panel.
- **No GPU can present:** instead of a bare SDL error, the game explains
  that Windows' per-app graphics setting may force a GPU that can't reach
  the screen, and to choose *Let Windows decide*.

### Measured
Plugged in, Iris Xe, `Tools/Perf/ab.ps1` against v0.0.9, 8 rounds,
uncapped:
- **at the defaults**, 0.0.10 is faster: the night street −0.51 ms (range
  −1.11..−0.31), the lakeshore −0.55 ms (−0.67..−0.50);
- **with `ATOM_FRAMES_IN_FLIGHT=2`** (v0.0.9's setting) it's identical:
  −0.006 ms (−0.20..+0.16) and −0.002 ms (−0.13..+0.12).

So the speed-up is the third frame in flight, and the settings work costs
nothing. With vsync (the default present mode) the difference is larger:
72 → 144 fps on the 144 Hz panel. Older baselines measured with two frames
don't compare with 0.0.10's. Calibration chose High every time, at three
frames in flight and, twice, at two. All scenarios pass at the default in Debug and
Release. At Low and Balanced, the only failures are the checks that a
tier turns off on purpose: rain particles at Low, the reflection at both,
and `quality_tiers`' check that the default is High.

### Known
- On the development laptop (Iris Xe + RTX 4060), the RTX cannot present
  to the built-in panel (`DXGI_ERROR_DEVICE_REMOVED`, also in a raw
  D3D12 probe), so `--gpu high-performance` falls back to the Iris there;
  it works on an external monitor wired to the RTX. ADR-006.
- Input-to-screen latency isn't measured: the frames-in-flight choice
  rests on frame times, and on the reasoning that a frame twice as long
  costs more than one more queued frame. *(Measured in 0.0.12, which
  found the reasoning wrong and changed the default.)*

## 0.0.9 — Hardening

An architecture audit of 0.0.8 (2026-10-03, kept private) found no correctness
failure and no case for a rewrite, and named the places growth was
straining: a GPU lifetime rule kept only in comments, CMake dependencies
broader than their use, no CI, an implicit runtime payload, and a game
coordinator holding too much. This release addresses them in small
commits. No new feature; the engine is the same, and sturdier.

### Changed
- **GPU lifetimes are checked (M53):** meshes and textures count
  themselves per device; the renderer reports anything still alive before
  destroying its device, and asserts in Debug. Every scenario now fails if
  a GPU resource outlives the renderer; all shut down clean.
- **Honest CMake (M54):** ImGui and JSON are PRIVATE to the code that uses
  them, the version string to each target that prints it; SDL and GLM stay
  PUBLIC because the engine's headers expose them. `ATOM_BUILD_GAME`
  (default ON) gates the executable, shaders and scenarios; off, the
  libraries and unit tests build with no shader compiler.
- **Continuous integration (M55):** GitHub Actions builds and runs the unit
  and authoring tests on a fresh Windows machine on every push and pull
  request. Scenarios and performance stay local (they need a GPU).
- **An explicit runtime payload (M56):** the folders copied next to the
  game are a list in `Game/CMakeLists.txt`, found by logging every file the
  game opens (`ATOM_ASSET_LOG`) across all scenarios and levels: 86 files
  from 20 folders; `Schemas/` stays out. CMake 3.26 or later.
- **Diagnostics out of `DemoApp` (M57):** `GameDiagnostics` owns the
  frame-time log, the scripted test runner and the fixed step, with tests
  pinning the PERF line byte for byte. Every level load now logs its time
  and where it went (parse, decode, GPU upload, build).
- **Architecture documentation (M58):** `docs/Architecture.md` - the real
  layering (`Application` is the runtime and composition root, `DemoApp`
  the game; there is no `Engine` object), lifecycles, the renderer's
  passes, the GPU lifetime rule, source and product assets, decision
  records, and when each future library or framework would be justified.

- **A validation ladder:** `Tools/Dev/check.ps1 -Level docs|quick|feature|full`
  checks a change with the cheapest step that can catch its mistakes (from
  nothing for docs, to one incremental build and the unit tests, to the
  scenarios a feature touches, to the full Debug + Release matrix before a
  milestone). README "Development workflow"; `CLAUDE.md` for agents.

### Fixed
- **`ab.ps1` could hang forever:** it waited on the game with no
  wall-clock limit, and the script's own timeout counts game time, which
  stops when frames do. Each run now has a limit; a hung game is killed
  and retried once, a second hang stops the comparison keeping the rounds
  measured. It also left its environment variables set in your shell
  (a later manual launch started in the benchmark level and quit); they
  are now restored however it ends.
- **A benchmark that measured nothing:** `bench` alternates AB BA, so after
  an even number of rounds it ended on its first value. After
  `bench weather off on` the water was left off, and the following
  `bench reflection` compared no reflection with no reflection (~0 ms, what
  the audit recorded). Benches now always end on their second value; the
  reflection measures +0.13..+0.16 ms again.

### Measured
No runtime cost, as intended: against v0.0.8 with interleaved builds
(`Tools/Perf/ab.ps1`, 8 rounds, plugged in, Iris Xe), the street +0.027 ms
(range −0.07..+0.67) and the lakeshore +0.024 ms (−0.10..+0.25), both
within what the method resolves. Level loads now print their timing - the
night street, for instance, 173 ms, most of it GPU upload.

## 0.0.8 — Water and weather

Early-2000s fantasy-game looks on modern hardware: a lake that reads
through colour, movement and highlights rather than optics, and weather
as authored state rather than meteorology. A rainy lake isn't the sunny
lake with rain on top - the sky, fog, sun, ambient light and the water
itself shift together. Built in a lab level of its own, outside the
demo's story.

### Added
- **A day sky (M47):** a procedural gradient from horizon to zenith with
  a sun disc that blooms and a halo (`lighting.skyGradient`); the fog
  takes the horizon's colour unless told otherwise. The blendable part of
  a level's light becomes `EnvironmentState`, which `LevelLighting`
  extends. The fog setting gains "level" (the default): the level's own
  density (`lighting.fogDensity`), none for the existing levels.
- **The lakeshore lab and stylized water (M48):** `ATOM_START_LEVEL=lakeshore`
  - a round lake in a meadow, a sandy shelf, reeds, rocks, trees, hills
  and a jetty, lit live (sky occlusion baked only, so presets can move the
  sun). Water (`atom_water` materials) has its own pipeline and shader: a
  tint from shallow to deep (the depth baked into the mesh's UV), two
  drifting noise layers for ripples, Fresnel toward the sky along the
  rippled reflection, the sun's glint, shore foam, alpha fading out at the
  waterline. Its look is data (`lighting.water`).
- **Environment presets (M49):** `Assets/Environments/*.json` - clear day,
  overcast, rain, fog, sunset, night - with the keys of a level's
  lighting, each optional (what a preset leaves out is the level's).
  Levels offer presets and start in one (`"environment"`);
  `EnvironmentController` switches at once or blends, eased and
  deterministic. An F10 Environment panel (switch, blend time, live
  edits, Copy as JSON), hot reload, and the harness's `environment` /
  `expect_environment`. The water gains a glint control.
- **Rain and wind (M50):** rain streaks in a box that follows the player
  (particles stretched along the fall, slanted by the wind), rings on the
  water, upward surfaces darkened and sheened by the wet, a rain sound
  that plays only while it rains. The environment's wind drives the sway,
  the leaves and the rain. Harness `expect_particles`.
- **Measured, and a planar reflection kept (M51):** `set water|rain|weather|reflection`
  to benchmark, `timeout` for long scripts, and
  `Tools/Perf/water_and_weather.atomtest`. The reflection experiment - the
  opaque near scene mirrored at half resolution, flipped left-right so the
  mirror's winding comes back, clipped at the water by an oblique near
  plane - looked worth its cost and stays as a water option
  (`lighting.water.reflection`), on for the lakeshore.

### Fixed
- **Solid bands across every grass card:** the grass texture generator
  painted nearly opaque rows across the card whenever a leaning blade left
  its left edge (a negative slice end in numpy). Street, shrine, windmill
  field, the kit's tuft and the lakeshore's reeds were all affected.

### Measured
Release, uncapped, Iris Xe, 1280×720, plugged in (Balanced power plan),
the laptop's own screen; medians of 240-frame blocks (`ATOM_PERF_LOG`),
p95 in brackets, single sessions.

The lakeshore from the beach, per preset: clear day 3.53 ms (4.47),
overcast 3.53 (4.34), rain 3.90 (4.89), fog 3.53 (4.34), sunset 3.32
(4.48), night 3.58 (4.62).

What its features cost (in-process paired benches, two runs, beach /
jetty's end): water +0.34 / +0.68 ms, rain +0.23 / +0.18 ms, both +0.63 /
+0.91 ms, the reflection +0.21 / +0.14 ms.

The demo levels, against v0.0.7 (`Tools/Perf/ab.ps1`, interleaved
builds, 8 rounds): the first pass found the street 0.26 ms slower. The
cause was the rain's code in the scene shader: skipped by a branch in
every dry frame, it still cost the street 0.23 ms (removing it alone gave
the time back), the same lesson as v0.0.6's weights view. It now lives in
a shader variant (`BasicRain.frag`) the renderer uses only while it rains.
After that: street −0.035 ms (range −0.28..+0.21), windmill field
−0.007 ms (−0.05..+0.01), night street +0.15 ms (−0.28..+0.87, as noisy as
it was in 0.0.7): within what the method resolves (~0.15 ms).

## 0.0.7 — Into the dark

The two dead ends written as darkness - the machiya's corridor and the
windmill field's shed - are joined by a passage you cross with a
flashlight: dynamic lighting as gameplay. One spot light with its own
shadow map over a mostly baked world, dust and a beam in the air, marks
only the light reveals. Alongside: developer tools, and a way of measuring
performance that a laptop's drift can't fool.

### Added
- **Dear ImGui as a developer tool (M41):** F10 shows panels drawn last,
  outside every screenshot and capture: frame (time graph, draws, binds,
  layers, lit draws), render (the harness's `set` switches), lighting (the
  level's light live, Copy as JSON for the level file), spot light, level
  (entities, flags, counters). Harness `set devtools`.
- **Spot lights and material response (M42):** cone (inner/outer), a
  windowed inverse-square falloff ending at the range, Lambert and a
  Blinn-Phong highlight whose exponent comes from glTF roughness (read at
  last) and strength from `atom_specular`; the same maths on the CPU
  (`SpotMath`) for tests.
- **The spot shadow map (M43):** 1024², perspective from the lamp, drawn
  by the sun's depth pipelines culled to the spot's frustum; 3×3 PCF; the
  normal offset grows with distance.
- **The flashlight (M44):** picked up from the machiya's entry step, F
  toggles it in any level, held low and right and following the view a
  moment late. Decals revealed only by the spot (`atom_reveal`),
  interactables found only in the beam (`requiresLight`), entities gone
  for good once a flag is set (`goneWithFlag`); the dark corridor opens
  once you have it.
- **The passage (M45):** a cellar (candle, battery lantern, jars), a
  timber-shored tunnel that forks, a ladder chamber with an old exit lamp;
  baked dark but not black from those lights alone. Chalk at the fork and
  the trapdoor's bolt are found in the beam; the shed becomes the way down
  once unbolted (`lockedPrompt`). Dust motes seen only in the beam, a faked
  visible beam (three planes along the axis, lit by the spot's reach).
- **Light culling and data (M46):** live point lights culled per draw
  (sphere against box, a bitmask), the spot skipped for draws outside its
  frustum; the flashlight's settings in `Assets/Data/flashlight.json`
  (schema, hot reload, Copy as JSON writes exactly that file).
- **Measuring performance (M46):** `ATOM_PERF_LOG` (per-block median, p95,
  mean; CSV), the in-process `bench` harness command (AB BA alternation,
  median paired difference), `Tools/Perf/ab.ps1` for builds, the procedure
  in the README; `ATOM_PRESENT=immediate`.

### Fixed
- **Particles were drawn with the halo pipeline since 0.0.4**, and a halo
  pipeline was created, and leaked, every frame: the particle pipeline
  cache stored every pipeline as the particles'. Leaves, ash and fog banks
  now blend as designed.
- The developer tools crashed when the Lighting panel was collapsed
  (`End()` must follow every `Begin()`); a scenario collapses every panel.
- Kit pieces are appended to the bake layout, never inserted (inserting
  moved and re-baked the pieces after it).

### Measured
Release, uncapped, Iris Xe, 1280×720, plugged in, the laptop's own screen;
medians of 240-frame blocks (`ATOM_PERF_LOG`), p95 in brackets:
- the passage 1.9 ms (4.2) with the flashlight off, 2.3 ms (4.5) on;
- the machiya interior 2.0 ms (3.6), the character lab 2.2 ms (3.4);
- the pachinko hall 3.0 ms (9.1), the night street 3.9 ms (10.4), the
  street 4.2 ms (8.9).

In-process benches on the night street (two runs): particles +0.28 ms,
consistent; the flashlight +0.23 to +0.77 ms (it lights little of the
street, and the view moves); its shadow pass indistinguishable from zero.
`ab.ps1` of a build against itself gives up to ~0.15 ms, the floor for
comparing builds here. 0.0.7 is the baseline for comparing later versions;
0.0.6 has no `ATOM_PERF_LOG`, and its tag stays as released.

## 0.0.6 — The character lab

The engine animates characters. A rigged model is skinned on the GPU, its
clips are blended and driven by a state machine written as data, and a new
level, the character lab, shows it all in a 2000s model-viewer studio: an
orbit camera, clip controls and debug views, then Tab to take the
character for a walk in third person. The direction moves from horror to
the engine itself.

### Added
- **Skeletal skinning (M35):**
  - glTF skins load: joints, inverse bind matrices, `JOINTS_0` and
    `WEIGHTS_0` (weights renormalised); skins over 64 joints are refused.
  - Each joint's palette matrix (joint world × inverse bind) is computed on
    the CPU once per model per frame; skinned variants of the scene, decal
    and shadow pipelines blend up to four of them per vertex (linear blend
    skinning), from a second vertex stream.
  - Poses are explicit (`Model::Submit` with a pose), the base for
    blending. Skinned meshes' boxes cover every clip, so culling holds.
  - Entities get a uniform `scale`.
- **The character lab and its viewer (M36):**
  - `character_lab` (built by `Tools/Blender/atom_lab.py`): a grid floor,
    a cyclorama fading into same-coloured fog, a checkered turntable.
  - A level with a `lab` section opens in the viewer: an orbit camera
    (arrows, mouse, wheel), clips on 1–4, speed, pause and frame step.
  - Debug views: the skeleton drawn over the body (K), the skin weights
    with a colour per joint blended by weight (W), the bind pose (B).
  - Harness: `clip`, `expect_clip`; `set skeleton|weights|bind|pause`.
- **Pose blending and the animation state machine (M37):**
  - Poses blend per joint (translation and scale lerped, rotation slerped
    the short way); any number of weighted clips.
  - `animator` on entities, as data: states (a clip, or two clips blended
    by a parameter), transitions on conditions such as `"speed > 0.2"`
    with crossfade times, one-shots that return by themselves.
  - Walk and run blended in phase: both cycles at the same fraction of a
    stride, the blended stride in between, so the feet agree.
  - Viewer: clip switches crossfade; 5 = walk/run blend on a slider (Z/X);
    6 = the state machine driven by a 14 s demo script.
  - Harness: `set_param`, `expect_state`; `set mode|blend`.
- **Drive mode (M38):**
  - Tab hands the character to the keys: WASD relative to the camera,
    Shift runs, Space jumps; it turns smoothly to face its way.
  - It walks on the player's own body code (`PlayerController::Move`:
    walls, steps, gravity), now with a jump. The animator reads what the
    body does, not the keys; the jump clip plays in place (`inPlace` pins
    the hips) while physics makes the arc.
  - A spring-arm camera: pulled in at once in front of walls (a raycast),
    easing back out.
  - Animation events per clip (`events`): foot-down times, measured from
    the clips, play the footsteps.
  - The lab gets steps, a ramp, crates and a wall (colliders may now be
    rotated); a `character_lab` scenario drives all of it.
- **Documentation captures of the lab (M39):** `Tools/Docs/character_lab.atomtest`
  and `capture_character_lab.ps1`: stills and GIFs of skinning, the
  skeleton, weights, every clip, a crossfade, the blend, the state
  machine, driving and the spring arm, into `out/img/character_lab/`.
- Added new Third Party credits assets on `Assets/ThirdParty/README.md`.

### Fixed
- A per-pixel branch added for the weights view cost about 10 % of the
  frame on Iris Xe in lightmapped scenes (found measuring this release
  against 0.0.5); it is now a blend, and the cost is gone.

### Measured
Release, uncapped (IMMEDIATE present mode), Iris Xe, 1280x720, averaged
over 6000+ frames: the character lab ≈ 2.35 ms in the viewer, ≈ 2.4 ms
with the skeleton, weights and state machine on, ≈ 2.2 ms driving; the
night street ≈ 3.1 ms, first_render ≈ 1.7 ms. Measured side by side with a
0.0.5 build, the other levels are unchanged (the interior 2.07 against
2.06 ms; the pachinko hall 2.85 against 2.99).

## 0.0.5 — The pachinko game

One machine in the night city's pachinko hall is playable: sit down, the
camera moves in and the game fills the window. Balls fly up the launch lane
and fall through the nails of a 2D physics world; the start pocket spins a
seeded lottery; a hit opens the gate for fever rounds; tokens buy balls, and
balls buy a prize. The engine gained input contexts, a mode controller,
2D physics, playfields and rules as data, and counters in the game state.

### Added
- **Input contexts and the machine mode (M29):**
  - Gameplay reads named actions (`launch`, `leave`, `move_forward`…);
    each mode (exploring, dialogue, machine) maps keys to them, so Space
    confirms in a dialogue and fires at the machine. The harness holds and
    presses actions the same way (`hold_action`, `press_action`).
  - One machine in the pachinko hall is playable (`playMachine` action):
    sitting down eases the camera to its screen, then the game fills the
    window at the largest whole-number scale of 320x240, with borders and
    crisp pixels (`UIRenderer::DrawImage`, nearest sampling for pixel art);
    Q leaves the same way back. That machine has its own screen material,
    which the game takes over from the attract loop (`Level::TakeOverScreen`).
  - The mouse wheel is read (for the launch strength, M31).
- **2D physics (M30):** `World2D` for the pachinko field: balls (dynamic
  circles) against nails (static circles) and segments (walls, rails),
  and against each other as equal masses. Fixed 1/480 s substeps with a
  speed cap, so a ball never moves more than a third of its radius per
  substep (no tunnelling); restitution, friction, and a rest threshold so
  balls settle on rails without jitter; a uniform-grid broad phase; impact
  events for sounds; deterministic to the bit. A debug view draws a world
  into a canvas. Unit tests: resting, bounce energy, tunnelling at top
  speed, bit-identical reruns, momentum.
- **The playable machine (M31):**
  - Playfields as data: `Assets/Machines/night_fever.json` (+ schema):
    walls, curved rails, nail rows, the launcher, pockets (start, side,
    attacker, out, foul) and the attacker's gate; validated on load (all
    shapes on the board, no touching nails, a start pocket and an out
    hole). Laid out by `Tools/Machines/night_fever_layout.py`.
  - `PachinkoGame`: hold Space to fire about 1.7 balls a second up the
    launch lane; the knob (Up/Down, mouse wheel) sets their speed, with a
    little seeded jitter. Weak shots fall back and return to the tray;
    pockets pay balls into it; 250 balls to start with for now.
  - Tuned by playing it headless: a pitched roof on the reel frame (a flat
    top held balls), road nails a little wider apart than a ball (closer,
    they cradled balls and fed every one to the start pocket), a clear
    band around them; about 5-12 % of balls reach the start pocket.
  - Drawn in the 320x240 canvas: board, rails, nails, pockets, balls, the
    tray count and the knob; 7-segment digits shared with the attract loop.
  - Rail friction lowered: a ball riding a rail touches it every substep.
- **Rules, lottery and fever (M32):**
  - `PachinkoRules`, a pure state machine: balls into the start pocket
    hold up to 4 spins; each spin's outcome is drawn from a seeded
    generator when it starts (1 in 99 hits); the reels roll and stop left
    to right, hanging on a reach (two matching); a hit starts a fever of 8
    rounds, each opening the attacker gate for 9 balls or 25 seconds.
    Odds and timings are in the machine file (`rules`).
  - Drawn: the reels in the centre window (pulsing on a reach, flashing in
    a fever), held-spin lamps and the round counter in the right panel,
    the attacker lit while open.
  - Sounds, synthesised: ball clicks (the loudest few impacts per tick),
    the start chime, the payout rattle, reel stops, the reach and the
    fever fanfare; the hall's ambience ducks while you play.
  - The hall's screens now run the real game playing itself (`screens`
    with a `machine`), instead of the simple attract loop.
  - Tests: every rule state in order, round time limits, reaches, held
    spins, hit rate within tolerance over 100 000 draws, a whole session
    replayed exactly from its seed, a forced fever that opens the gate.
- **Tokens, balls and the prize counter (M33):**
  - `GameState` counters next to the flags (`tokens`, `balls`): they read
    0 when missing, never go negative, and survive level changes.
  - Actions `addCounter` (optionally once, with a line for next time) and
    `exchange` (spend a counter for a flag, or say what's missing).
  - The hall's attendant gives 50 tokens on your first night; at the
    machine B (or Enter) buys 50 balls for 10 tokens; balls stay in your
    tray between sessions; 300 balls buy the ofuda from the prize shelf.
  - Payouts retuned: outside a fever the machine pays back about what it
    takes (side pockets 7, start 3); fevers (12 per attacker ball) are
    where you win.
  - Harness `expect_counter`, `set_counter`; a `pachinko_session`
    scenario plays the whole loop.

### Measured
Release, uncapped (IMMEDIATE present mode), Iris Xe, 1280x720, averaged
over 4500+ frames: the pachinko hall ≈ 2.8 ms walking around (0.0.4: 2.6,
now its three screens simulate the real game instead of the attract loop),
≈ 3.5 ms seated at the machine and playing (the 2D game fullscreen, the
hall still drawn underneath); the night street ≈ 3.3 ms (0.0.4: 3.5,
within noise). Other levels are unchanged.

### Added before the game (documentation, #7)
- **Documentation captures:** the `first_render` level (a grid plane and
  spinning cubes, the scene the engine first drew) and a script that
  renders screenshots and frame sequences of the first concepts into
  `out/img/first_render/`, plus a GIF maker (`Tools/Docs/`). The renderer
  can save a frame as PNG; the harness gains `screenshot`, `capture`,
  `pan` and `set`, with a fixed time step for evenly spaced frames.

### Fixed
- Blender markers keep their real name when another level has a marker of
  the same name (object names are global in Blender): the night street's
  `start` spawn would otherwise have been dropped. A bad marker now fails
  the asset build instead of disappearing.
- The bake cache ignores line-ending conversions of the baker's source
  (a checkout could make every lightmap re-bake).
- Levels can skip the vertex bake (`BAKE_MODES` "none").

## 0.0.4 — The night city

A night bus from the rural street leads to one street of a neon city built
to imply a whole one: distance layers and impostors behind it, emissive
light and glow, a wet road, live lights, per-cell ambience, and a pachinko
hall whose machines run live screens. The playable pachinko game is next
(v0.0.5).

### Added
- **Representation foundations (M22):**
  - Level **chunks** (`chunks`: name, model, optional collision, layer
    near/mid/far, `castsShadow`): each drawn and culled as a whole with one
    box test; chunks that cast no shadow stay out of the shadow pass. The
    street is split into a base and three chunks along the road.
  - **Cells** (`cells`: ground-plane bounds and neighbours): near chunks of
    cells that are neither the player's nor a neighbour aren't drawn.
  - A uniform **collision grid** (4 m cells) under raycasts, floor search
    and wall sliding; results identical to the full scan (tested on every
    shipped level), about 5x faster on the street.
  - **Draw sorting** by pipeline and material (the street's 238 draws now
    bind 2 pipelines and ~80 materials); a shared **model cache** across
    levels and entities (reloads files changed on disk).
  - **F1:** per-layer chunks, draws, triangles and shadow draws; binds;
    models loaded and shared.
- **Night rendering (M23):**
  - **Emissive masks:** a separate glTF emissive texture decides exactly
    which pixels glow (neon tubes, lamp glass); without one the base colour
    glows as before.
  - **Glow:** a bright pass at 1/4 size (4-tap downsample, soft knee), a
    separable Gaussian blur (two passes) and an additive composite before
    the tonemap, with a slight shimmer. About 0.09 ms on the Iris Xe.
  - **Halos:** additive billboards around lights, from the level file
    (`halos`: position, size, colour, intensity, flicker); fog dims them.
  - **Night sky:** an equirectangular panorama (`sky`), generated by the
    asset build, drawn behind everything on the far plane.
  - **Fog amount per material** (glTF extras `atom_fog`): lights cut
    through fog.
  - Kit: a street lamp and a neon sign; a `night_test` level
    (`ATOM_START_LEVEL=night_test`) and scenario; `goto_level` in the
    harness.
- **Middle and far layers (M24):**
  - **Mid buildings:** low-poly shells with a facade atlas (four styles)
    and lit windows from an emissive mask; no collision, shadows or bake.
  - **Impostors:** a building rendered by Blender (Cycles, CPU, fixed
    seed: byte-identical) from 8 directions into an alpha-dilated atlas
    with a descriptor; the engine draws a camera-facing card showing the
    nearest view, with 7.5 degrees of hysteresis (`impostors` in levels).
  - **Skyline:** three rings of alpha-tested silhouette cards (180, 260,
    380 m) with lit windows and reduced fog, in front of the panorama.
  - All on `night_test`; the F1 layer stats show mid and far chunks
    culled per chunk and never in the shadow pass.
- **The night street, level E (M25):**
  - Four cells (bus stop, main street, alley, pachinko front), each a
    chunk with its own night lightmap baked from lamps, shop windows,
    the pachinko front, neon spill and a faint moon; the layout (alley
    end wall, side-opening plaza, railway overhead) hides undrawn cells.
  - Wet road: sign and window reflection decals, puddles, and a shader
    ripple and sheen on wet materials (`atom_wet` in glTF extras).
  - Live lights: up to 4 runtime point lights (`lights`); a failing amber
    sign whose light, halo and glow stutter together, and a train on the
    elevated line (`mover` on entities) carrying its light, halos and a
    sound that pans as it passes.
  - Cell ambience: `audio.zones` crossfade as you walk; new synthesised
    sounds: traffic, neon buzz, voices, street bells, pachinko leak, train.
  - Interactables tie back to the rural street (the letter's phone
    number, the hokora's ofuda). Reached for now with
    `ATOM_START_LEVEL=night_street`; the bus comes in M26.
  - Harness `expect_zone`; `night_street` scenario; unit tests for movers,
    flicker, crossfade, cells and the new level keys.
- **The bus stop and the ride (M26):**
  - Action sequences: named step lists in level files (`sequences`:
    wait, message, setFlag, show/hide, playSound following an entity,
    playAnimation, moveEntity easing to a stop, changeLevel last),
    started by a `sequence` action. The player is frozen while one runs
    and one can't start twice.
  - A rural bus stop at the east end of the street; waiting there, the
    bus comes out of the fog with headlights (halos and a live light) and
    its engine, the doors fold open with a hiss, and the fade takes you
    to the city stop. The city timetable runs the ride back.
  - Kit: `bus_stop`, and `bus` with a `doors_open` clip; entities can
    start `hidden`. Sounds: `bus_engine`, `door_hiss`.
  - Harness `wait_for_sequence`; the roundtrip scenario now rides street
    -> city -> street; unit tests for the runner and sequence parsing.
- **The pachinko hall, level F, and render-to-texture (M27):**
  - `RenderTexture`: a colour target drawn before the scene each frame
    and usable as any material's texture, sampled with nearest filtering;
    its canvas is the UI's 2D batcher at a fixed 320x240. F1 stats count
    render textures drawn and scene draws sampling one.
  - The attract loop: balls fall through pins into a start pocket that
    spins the reels and rolls a 7-segment score, all rectangles, on a
    fixed-timestep clock (60 Hz, capped catch-up) and a seeded generator:
    the same picture at any frame rate. Levels map it onto materials
    (`screens`); two seeds alternate along the rows.
  - Level F: rows of machines under fluorescent panels, a prize counter,
    a 1024 lightmap baked from the panels with the machines' glow bleeding
    colour. Entered through the city's pachinko doors (fade), left the
    same way.
  - Audio: a room reverb on the master mix (Schroeder combs + allpass),
    set per level (`audio.reverb`); the hall's own loud bed inside, the
    low-passed leak outside.
  - Harness `expect_screens`; the night street scenario now goes into the
    hall and out; unit tests for the fixed step, the attract loop
    (deterministic, in bounds, scores), the reverb and the new keys.
  - The playable game (input, ball physics, fullscreen) is v0.0.5.
- **Asset build: bake cache and GPU baking:**
  - Lightmaps whose inputs are unchanged (mesh and lightmap UVs, the
    meshes around it, materials and their images, lights, settings,
    Blender version, the baker's code) are kept: fingerprints live in
    `build/bake_cache/`. A build that doesn't touch lit levels takes about
    2 minutes instead of 16; `--no-cache` bakes everything.
  - `--gpu` bakes on the NVIDIA GPU (OptiX, else CUDA): all six lightmaps
    in under 3 minutes, for tuning light. Not byte-identical to the CPU,
    so those files are marked and a test refuses them in `Assets/`.

### Measured
Release, uncapped (IMMEDIATE present mode), Iris Xe, 1280×720, at each
level's default spawn, averaged over 4000+ frames:

| Level | Frame | Draws (near / mid / far) | Shadow draws |
|---|---|---|---|
| street | ≈ 3.9 ms (0.0.3: 3.5) | 238 / 0 / 0 | 114 |
| shrine grounds | ≈ 3.4 ms (2.9) | 104 / 0 / 0 | 137 |
| machiya interior | ≈ 2.0 ms (1.5) | 11 / 0 / 0 | 0 |
| windmill field | ≈ 2.5 ms (2.2) | 88 / 0 / 0 | 109 |
| night street | ≈ 3.5 ms (new) | 52 / 4 / 4 | 0 |
| pachinko hall | ≈ 2.6 ms (new) | 13 / 0 / 0 | 0 |

Per layer on the night street: without the mid and far layers (mid
shells, skyline cards and seven impostors) the frame is ≈ 2.8 ms, so they
cost ≈ 0.65 ms for 8 draws; they never enter the shadow pass. The older
levels are 0.3–0.5 ms slower than in 0.0.3; the likeliest cause is the
glow pass, which now runs in every level (default strength 0.35), not
measured separately. A 144 Hz frame (6.9 ms) still has room everywhere.

## 0.0.3 — Baked light, alpha materials, animation and authoring

The look moves toward early-2000s baked lighting; foliage, cloth, grime and
moving parts fill the scenes; a fourth level; and content iterates without
restarting.

### Added
- **Baked lighting, vertex colours (M15):** Blender (Cycles) bakes light into
  every vertex (glTF `COLOR_0`): sky visibility and bounce outdoors, ambient
  occlusion indoors. Large faces are split into a grid (1 m, 0.5 m indoors)
  so the bake has vertices to live on. The shader blends the flat
  hemisphere ambient toward the baked light per mesh; the sun stays dynamic.
  Per-level `lighting.bakedLight`, **F3** to compare. The bake is
  deterministic (rebuilds stay byte-identical) and a bake that is all black
  or all white fails the asset build.
- **Lightmaps (M16):** the machiya interior is lit by a baked 512² lightmap
  (second UV set, `TEXCOORD_1`): Cycles bakes direct and bounced light from
  bake-only lights at the shoji and the entrance, written as a
  deterministic sRGB PNG. Levels name it with `lightmap` (texture,
  intensity); a missing lightmap fails the load. It replaces the ambient
  term and follows F3. The build lints lightmap UVs (inside 0..1, no
  overlapping faces); the sampler clamps and stops at two mip levels so
  charts don't bleed.
- **Alpha-tested materials (M17):** glTF `alphaMode` MASK with a cutoff and
  `doubleSided`; pixels below the cutoff are discarded in the scene and in
  the shadow pass, so leaves cast leaf-shaped shadows. Double-sided cards
  flip their normal on the back face and let half the sun through (leaves
  lit from behind). Alpha-to-coverage is used when the scene target has an
  alpha channel (RGBA16F), a plain alpha test otherwise (R11G11B10).
- **Content:** leaf, grass, torn-noren and chain-link textures (alpha
  dilated so filtering never pulls in black); bushes, grass tufts, a
  broadleaf tree and a chain-link fence section; a noren at every machiya
  door. Placed along the street and in the shrine grounds.
- **Bake of cards:** a second vertex-bake pass for alpha-tested cards, so
  vertices on transparent texels still receive light; masked materials
  whose alpha never crosses the cutoff fail the asset build.
- **Decals (M18):** glTF `alphaMode` BLEND materials are decals: drawn after
  all other geometry with alpha blending, no depth writes and a depth bias
  toward the camera; they cast no shadows. Water stains and grime on the
  machiya, the shrine wall and the interior, a faded shop sign, ofuda on
  the shrine gate, crossing diamonds on the road; the road lines became
  decals too. Decals float 2 mm over their surface.
- **Lint:** faces of different pieces closer than 5 mm, parallel and
  overlapping, are now an error unless one is a decal (they z-fight at a
  distance); it moved the stone lantern's paper windows out to 6 mm.
- **Animation (M19):** rigid glTF node animation - clips of translation,
  rotation (slerp) and scale keys, linear, step or cubic spline - sampled
  per frame; only animated nodes are posed, static parts keep their baked
  transforms. Entities gain an `animation` (clip, loop, autoplay, speed, a
  sound fired N times per loop) and a `playAnimation` action; a finished
  one-shot stays finished. Harness: `expect_animating`,
  `wait_for_animation`.
- **Vertex sway (M19):** grass, leaves and noren move in the wind in the
  vertex shader (and the shadow pass), weighted per vertex through the
  baked colour's alpha; the wind follows the level's gusts, still indoors.
- **Level D, the windmill field (M19):** past the west end of the street
  ([E] at the field path): a windmill whose sails turn and creak on every
  quarter, a hanging sign that swings, a shed whose door slides open, long
  grass, shrubs and trees. Included in the `levels_roundtrip` scenario.
- **Authoring (M20):**
  - JSON schemas (`Assets/Schemas/`) for levels and dialogue; every file
    names its schema with `$schema`, so editors complete keys and flag
    typos while you type. The C++ parsers stay the authority.
  - Errors say where: `line 20, column 19: ...` for syntax,
    `street.json:/entities/3/interactable/action/type: ...` for content.
    A value of the wrong type is now an error instead of a silent default.
  - Hot reload: with `ATOM_ASSET_ROOT=<repo>` the game reads the source
    tree and, once a second, reloads the level when its JSON, markers,
    models, collision or lightmap change (and dialogue when a dialogue
    file does). The player stays put; a broken file keeps the old level
    and shows the error on screen. `reload_level` / `expect_near` in the
    harness; `hot_reload` scenario.
  - Blender markers: `spawn:<name>` / `entity:<name>` empties are written
    to `<level>.markers.json`; the level file may leave out positions and
    take them from the markers (the file wins when both give one). The
    windmill field is placed this way.

### Changed
- Voice-leak checks count looping voices only; one-shots (a cicada call,
  a creak) end by themselves and made the checks flaky.
- The asset build exits with an error when its script fails.

### Measured
Release, uncapped, Iris Xe, 1280×720, at each level's default spawn:
street ≈ 3.5 ms (0.0.2: 2.6), shrine grounds ≈ 2.9 ms (1.8), interior
≈ 1.5 ms (1.5), windmill field ≈ 2.2 ms (new). The extra cost outdoors is
the denser, per-placement geometry of the bake, and alpha-tested cards in
both the scene and the shadow pass. Alpha-to-coverage is inactive on this
machine (R11G11B10 scene target). A 144 Hz frame (6.9 ms) still has ample
room.

## 0.0.2 — Interaction, dialogue and levels

The engine now represents several levels containing interactive objects and
NPC dialogue, and moves cleanly between them.

### Added
- **UI and text (M9):** TrueType fonts baked to an atlas (stb_truetype), a
  batched 2D overlay for text and panels drawn after the post pass, a
  fading controls hint and an F1 debug panel.
- **Interaction (M10):** generational handles (`SlotMap`) for entities;
  entities composed from optional capabilities (`Renderable`,
  `Interactable`); actions as data (`std::variant`: message, set flag,
  dialogue, change level) executed in one place; target selection by reach,
  a view cone that widens at close range, and line of sight
  (`CollisionWorld::Raycast`); persistent story flags; "[E]" prompts and
  feedback messages.
- **Dialogue (M11):** conversations in JSON (nlohmann/json) with choices
  gated by flags and flags set by outcomes, validated on load; a dialogue
  state machine separate from its view; typewriter text; the player freezes
  and the camera turns to the speaker. The shrine keeper NPC.
- **Levels (M12):** level files describing models, collision, spawns,
  lighting, ambience, emitters, footstep surfaces, particles, unease
  settings and entities; `Level` owns everything local and cleans up by
  RAII; `LevelManager` loads the next level before releasing the current
  one and fades through black around the swap.
- **Content:** a barred shrine gate and an enterable house on the street;
  the shrine grounds (level B) and a machiya interior (level C), built by
  the Blender pipeline; wood footsteps and an interior room tone.
- **Testing:** doctest unit tests and an in-game scenario harness
  (`ATOM_TEST_SCRIPT`) registered with ctest; the `levels_roundtrip`
  scenario is the v0.0.2 acceptance test.
- **Validation (M14):** checks that catch bugs where they start, with no
  stored images:
  - every level change in a scenario checks that the camera is at the
    spawn on the first frame (also a Debug assert during the fade-in);
  - the Blender build refuses to export geometry that would z-fight
    (overlapping coplanar faces of different materials);
  - level files reject unknown footstep surfaces, and levels refuse
    spawns without a floor or inside a wall;
  - `expect_surface` checks the footstep surface underfoot.
- `ATOM_START_LEVEL` to start in any level; version shown in the log and
  window title.

### Changed
- The street moved from C++ into `Assets/Levels/street.json`; `DemoApp`
  owns only persistent state.
- Ambience is started and stopped by levels; `AudioScape` became a named
  sound library plus the sounds that follow the player.
- Gameplay code builds as a library (`AtomGameLib`) shared by the game and
  the tests.

### Fixed
- After a level change, the fade-in showed the new level from the previous
  level's coordinates, then snapped to the spawn; momentum also carried
  through doors.
- Flickering walls in the machiya interior (coplanar overlapping faces at
  the tokonoma, the corridor and the doma); hidden faces of the town house,
  shrine hall and keeper are no longer exported.

### Measured
Release, uncapped, Iris Xe, 1280×720: street ≈ 2.6 ms, shrine grounds
≈ 1.8 ms, interior ≈ 1.5 ms per frame. Full test run ≈ 10 s.

## 0.0.1 — First technical demo

- SDL3 GPU device on Direct3D 12, swapchain, offline HLSL → DXIL.
- First-person camera and controller; collision with wall sliding and
  step-up; frustum culling.
- Blender-generated kit and an 80 m street (glTF), procedural textures.
- Off-screen HDR rendering, render scale, MSAA, height fog, shadow map,
  tonemapping, grade, grain and vignette.
- Particles, a procedural soundscape, and unease events (the figure in the
  fog, radio static, flickering vending machines).
