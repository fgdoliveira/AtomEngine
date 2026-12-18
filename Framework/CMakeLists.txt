# The game framework (M76): what every app made with AtomEngine shares and
# the engine itself doesn't own - the run's log, the settings model and
# command line, the calibration decision, diagnostics and, since v0.0.14
# (M85), the world layer: data-driven levels, the entity world,
# interaction, environments, characters and the scenario harness. Apps
# link it; they don't share each other's code, and it names none of them:
# what is an app's own (sounds, screen programs, dialogue) comes in through
# interfaces (SoundLibrary, ScreenFactory, the ActionContext callbacks).
# Namespace AtomFramework.
add_library(
    AtomFramework
    STATIC
    Platform/RunLog.cpp
    Platform/AssetRoots.cpp
    Settings/GameSettings.cpp
    Settings/SaveGame.cpp
    Settings/SettingsStore.cpp
    Settings/Calibration.cpp
    Diagnostics/DiagnosticsReport.cpp
    # v0.0.14 (M89): the player UI every app shares.
    UI/UiFonts.cpp
    UI/UiKit.cpp
    # M90: the title/pause menu and the player's settings screen.
    UI/MenuScreen.cpp
    UI/SettingsScreen.cpp
    # v0.0.14 (M85): the world layer, moved from the demo - levels, the
    # world, interaction, environments, characters, the scenario harness.
    Character/Animator.cpp
    Character/LabViewer.cpp
    Character/PlayerController.cpp
    Character/SpringArm.cpp
    Environment/EnvironmentController.cpp
    Environment/Atmosphere.cpp
    Environment/EnvironmentPresets.cpp
    Interaction/ActionExecutor.cpp
    Interaction/InteractionSystem.cpp
    Interaction/MessageFeed.cpp
    Interaction/Sequence.cpp
    Level/Environment.cpp
    Level/Level.cpp
    Level/LevelData.cpp
    Level/LevelManager.cpp
    Level/ViewToggles.cpp
    Testing/BasicTestHooks.cpp
    Testing/GameDiagnostics.cpp
    Testing/PairedBench.cpp
    Testing/TestScript.cpp
    World/Impostors.cpp
    World/LiveEffects.cpp
    # Private: the world's live effects, used only inside the framework.
    World/LiveEffects.h
)

# v0.0.21 (M135): Atom::Framework, as the installed package names it.
add_library(Atom::Framework ALIAS AtomFramework)

# v0.0.21 (M134): the public headers, a file set as the engine's are
# (Engine/CMakeLists.txt): the include directory in the build, and what an
# SDK installs.
target_sources(
    AtomFramework
    PUBLIC
    FILE_SET HEADERS
    BASE_DIRS ${CMAKE_CURRENT_SOURCE_DIR}
    FILES
        Character/Animator.h
        Character/LabViewer.h
        Character/PlayerController.h
        Character/SpringArm.h
        Diagnostics/DiagnosticsReport.h
        Environment/Atmosphere.h
        Environment/EnvironmentController.h
        Environment/EnvironmentPresets.h
        Interaction/ActionExecutor.h
        Interaction/Actions.h
        Interaction/InteractionSystem.h
        Interaction/MessageFeed.h
        Interaction/Sequence.h
        Level/Environment.h
        Level/FileWatcher.h
        Level/JsonText.h
        Level/Level.h
        Level/LevelData.h
        Level/LevelManager.h
        Level/ModelCache.h
        Level/ScreenProgram.h
        Level/SoundLibrary.h
        Level/ViewToggles.h
        Platform/AssetRoots.h
        Platform/RunLog.h
        Settings/Calibration.h
        Settings/GameSettings.h
        Settings/SaveGame.h
        Settings/SettingsStore.h
        Testing/BasicTestHooks.h
        Testing/GameDiagnostics.h
        Testing/PairedBench.h
        Testing/TestScript.h
        UI/MenuScreen.h
        UI/SettingsScreen.h
        UI/UiFonts.h
        UI/UiKit.h
        World/FixedStep.h
        World/GameState.h
        World/GameWorld.h
        World/Impostors.h
)

# SDL for the pref path (RunLog). JSON is PUBLIC since M134: a public
# header, Level/JsonText.h (the typed getters the demo's parsers share),
# includes it - so a game that includes it needs nlohmann's headers too.
target_link_libraries(
    AtomFramework
    PUBLIC
        SDL3::SDL3
        AtomEngine # M82: the developer switches, and the renderer the diagnostics report reads
        nlohmann_json::nlohmann_json
)
# v0.0.19: no ImGui, no tool code. The F10 panels became the workspace's;
# LevelCheck and the entity inspector moved to AtomAuthoring (Authoring/).
