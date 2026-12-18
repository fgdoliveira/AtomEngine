# Checks a staged source SDK (v0.0.20, M131; Tools/Dist/sdk.ps1 runs it):
#
#   pwsh Tools/Dist/verify-sdk.ps1 -Path Dist/AtomSDK-v<version> [-NoConfigure]
#
#   present   what building the engine, its tools and a game needs, and
#             every licence that travels with it;
#   absent    what is development-only: other apps, the engine's tests and
#             scripts, Blender sources, build output, CI, agent notes;
#   configure unless -NoConfigure: the SDK on its own, in a fresh folder
#             outside it, makes the engine, the tools, the workspace and
#             HelloAtom - and nothing that isn't there.
#
# v0.0.21 (M137): -Binary checks a binary SDK (sdk.ps1 -Binary) instead:
#   present   the public headers, both configurations' libraries, the
#             package's CMake files, the dependencies' config files, the
#             shaders, the content, the tools, the licences;
#   absent    private headers, the engine's sources, build leftovers - and
#             this machine's user folder in any file, binaries included
#             (debug info and compiled-in paths record where they were built);
#   configure unless -NoConfigure: a project finds the package on its own,
#             and the SDK's AtomProjectTool makes one that names the SDK.
param(
    [Parameter(Mandatory)][string]$Path,
    [switch]$NoConfigure,
    [switch]$Binary
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot/../Dev/common.ps1"
$sdk = (Resolve-Path $Path).Path
$failures = 0
function Fail([string]$why) { Write-Host "  FAIL $why" -ForegroundColor Red; $script:failures++ }
function Ok([string]$what) { Write-Host "  ok   $what" }

if ($Binary) {
    Write-Host "== present"
    $required = @(
        "SDK-README.txt", "LICENSE.txt", "CHANGELOG.md", "docs/Getting-Started.md", "docs/Architecture.md",
        "include/atom/Engine/Core/Application.h", "include/atom/Engine/Core/DevSwitch.h", "include/atom/Framework/Level/LevelData.h",
        "lib/AtomEngine.lib", "lib/AtomEngined.lib", "lib/AtomFramework.lib", "lib/AtomFrameworkd.lib",
        "lib/cmake/AtomEngine/AtomEngineConfig.cmake", "lib/cmake/AtomEngine/AtomEngineConfigVersion.cmake",
        "lib/cmake/AtomEngine/AtomEngineTargets.cmake", "lib/cmake/AtomEngine/AtomEngineTargets-debug.cmake",
        "lib/cmake/AtomEngine/AtomEngineTargets-release.cmake", "lib/cmake/AtomEngine/AtomProject.cmake",
        "lib/cmake/AtomEngine/AtomApps.cmake", "cmake/SDL3Config.cmake", "share/glm/glmConfig.cmake",
        "share/cmake/nlohmann_json/nlohmann_jsonConfig.cmake", "include/nlohmann/json.hpp", "include/glm/glm.hpp",
        "include/SDL3/SDL.h", "bin/SDL3.dll", "lib/SDL3.lib", "bin/AtomProjectTool.exe", "bin/AtomLevelCheck.exe",
        "share/atom/Content/Kit", "share/atom/Content/Environments",
        "samples/HelloAtom/Main.cpp", "samples/HelloAtom/Assets/Levels/hello.json", "samples/HelloAtom/Scenarios/hello_atom.atomtest"
    )
    foreach ($item in $required) {
        if (Test-Path -LiteralPath (Join-Path $sdk $item)) { Ok $item } else { Fail "missing $item" }
    }
    foreach ($config in "Debug", "Release") {
        $shaders = @(Get-ChildItem (Join-Path $sdk "share/atom/shaders/$config") -Filter *.dxil -ErrorAction SilentlyContinue)
        if ($shaders.Count -gt 0) { Ok "$($shaders.Count) compiled shaders ($config)" } else { Fail "no compiled shaders ($config)" }
    }
    $licences = @("LICENSE.txt", "licenses/SDL3/LICENSE.txt", "licenses/glm/copying.txt", "licenses/nlohmann_json/LICENSE.MIT",
                  "licenses/cgltf/LICENSE", "licenses/stb/LICENSE", "licenses/ProggyClean/LICENSE.txt", "share/atom/Content/Fonts/OFL.txt")
    foreach ($licence in $licences) {
        if (Test-Path -LiteralPath (Join-Path $sdk $licence)) { Ok "licence $licence" } else { Fail "missing licence $licence" }
    }

    Write-Host "== absent"
    $forbidden = @(
        @{ Pattern = '^include/atom/Engine/Renderer/(Shader|GpuResources)\.h$|^include/atom/Framework/World/LiveEffects\.h$'; Why = "a private header (M134)" },
        @{ Pattern = '\.(cpp|c|obj|ilk|exp|vcxproj)$'; Why = "source or build leftovers" }, # samples/ is checked apart
        @{ Pattern = '^bin/.*\.pdb$'; Why = "symbols that record the build folder" },
        @{ Pattern = '^bin/AtomWorkspace'; Why = "the workspace (the source SDK's)" }
    )
    # A user folder as it appears in compiled-in paths and debug info.
    $user = [Environment]::UserName
    $needles = @("Users\$user\", "Users/$user/") | ForEach-Object { $_.ToLowerInvariant() }
    $latin1 = [System.Text.Encoding]::Latin1
    $found = 0
    $leaks = 0
    foreach ($file in Get-ChildItem $sdk -Recurse -File) {
        $relative = [System.IO.Path]::GetRelativePath($sdk, $file.FullName).Replace("\", "/")
        # samples/ is HelloAtom's source on purpose; GLM installs a .cpp among its headers.
        if (-not $relative.StartsWith("samples/") -and -not $relative.StartsWith("include/glm/")) {
            foreach ($rule in $forbidden) {
                if ($relative -cmatch $rule.Pattern) { Fail "$($rule.Why): $relative"; $found++; break }
            }
        }
        # Bytes as Latin-1 (ASCII paths) and the same with the UTF-16 zeros dropped.
        $text = $latin1.GetString([System.IO.File]::ReadAllBytes($file.FullName)).ToLowerInvariant()
        $wide = $text.Replace([string][char]0, "")
        foreach ($needle in $needles) {
            if ($text.Contains($needle) -or $wide.Contains($needle)) { Fail "this machine's user folder in $relative"; $leaks++; break }
        }
    }
    if ($found -eq 0) { Ok "no private headers, sources or build leftovers" }
    if ($leaks -eq 0) { Ok "no file records this machine's user folder" }

    if (-not $NoConfigure -and $failures -eq 0) {
        Write-Host "== configure (a project finds the package on its own)"
        $cmake = Find-DevTool "cmake"
        $work = Join-Path ([System.IO.Path]::GetTempPath()) "AtomSDK-verify-binary"
        if (Test-Path $work) { Remove-Item $work -Recurse -Force }
        New-Item -ItemType Directory -Force "$work/probe" | Out-Null
        Set-Content -LiteralPath "$work/probe/CMakeLists.txt" -Value @'
cmake_minimum_required(VERSION 3.26)
project(Probe LANGUAGES CXX)
find_package(AtomEngine CONFIG REQUIRED)
foreach(target Atom::Engine Atom::Framework)
    if(NOT TARGET ${target})
        message(FATAL_ERROR "the package has no ${target}")
    endif()
endforeach()
if(NOT COMMAND atom_add_project OR NOT IS_DIRECTORY "${ATOM_CONTENT_DIR}/Kit")
    message(FATAL_ERROR "the package has no atom_add_project or no Content/")
endif()
'@
        $out = & $cmake -S "$work/probe" -B "$work/probe/build" "-DCMAKE_PREFIX_PATH=$sdk" 2>&1
        if ($LASTEXITCODE -ne 0) { Fail "a project didn't configure against the package:"; $out | Select-Object -Last 15 | ForEach-Object { Write-Host "    $_" } }
        else { Ok "find_package(AtomEngine): Atom::Engine, Atom::Framework, atom_add_project, Content/" }

        # The SDK's own tool: a project it makes names this SDK (Project/InstalledSdk).
        $out = & (Join-Path $sdk "bin/AtomProjectTool.exe") create --in $work --name SdkProbe 2>&1
        $presets = Join-Path $work "SdkProbe/CMakeUserPresets.json"
        if ($LASTEXITCODE -eq 0 -and (Test-Path $presets) -and (Get-Content $presets -Raw).Contains($sdk.Replace("\", "/"))) {
            Ok "bin/AtomProjectTool.exe makes a project that names this SDK"
        }
        else { Fail "bin/AtomProjectTool.exe didn't make a project naming this SDK: $out" }
        Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
    }

    if ($failures -gt 0) { Write-Host "FAILED: $failures problem(s) in $sdk" -ForegroundColor Red; exit 1 }
    Write-Host "PASS: $sdk"
    exit 0
}

Write-Host "== present"
$required = @(
    "CMakeLists.txt", "SDK-README.txt", "LICENSE.txt", "README.md", "CHANGELOG.md",
    "Engine/Core/Application.h", "Framework/Level/LevelData.h", "Authoring/Preview/ScenePreview.h",
    "Project/Project/ProjectCreator.h", "WorkspaceUI/ImGuiHost.h", "Shaders/CMakeLists.txt",
    "cmake/AtomApps.cmake", "cmake/AtomProject.cmake", "cmake/AtomTesting.cmake",
    "Tools/Workspace/Main.cpp", "Tools/ProjectTool/Main.cpp", "Tools/LevelCheck/Main.cpp",
    "Apps/Samples/HelloAtom/Main.cpp", "Apps/Samples/HelloAtom/HelloAtom.atomproject.json",
    "Content/Kit", "Content/Environments", "docs/Getting-Started.md", "docs/Architecture.md",
    "external/SDL/CMakeLists.txt", "external/glm/CMakeLists.txt", "external/json/CMakeLists.txt",
    "external/imgui/imgui.cpp", "external/imgui/backends/imgui_impl_sdlgpu3.cpp",
    "external/cgltf/cgltf.h", "external/stb/stb_image.h", "external/doctest/doctest/doctest.h"
)
foreach ($item in $required) {
    if (Test-Path -LiteralPath (Join-Path $sdk $item)) { Ok $item } else { Fail "missing $item" }
}
# Every licence that travels with the code and content.
$licences = @(
    "LICENSE.txt", "external/SDL/LICENSE.txt", "external/glm/copying.txt", "external/json/LICENSE.MIT",
    "external/cgltf/LICENSE", "external/stb/LICENSE", "external/imgui/LICENSE.txt", "external/doctest/LICENSE.txt",
    "Engine/Debug/Fonts/LICENSE.txt", "Content/Fonts/OFL.txt"
)
foreach ($licence in $licences) {
    if (Test-Path -LiteralPath (Join-Path $sdk $licence)) { Ok "licence $licence" } else { Fail "missing licence $licence" }
}

Write-Host "== absent"
$forbidden = @(
    @{ Pattern = '^Apps/(Showcase|Games|Benchmarks)/'; Why = "an app other than HelloAtom" },
    @{ Pattern = '^Tests/'; Why = "the engine's own tests" },
    @{ Pattern = '^Tools/(Blender|Dev|Perf|Dist|Docs|Machines|PresentationProbe)/'; Why = "development tooling" },
    @{ Pattern = '\.blend$'; Why = "a Blender source" },
    @{ Pattern = '\.(pdb|exe|dll|lib|obj|ilk|zip)$'; Why = "build output" },
    @{ Pattern = '^(build|build-.*|out|NoTrack|Dist)/'; Why = "a build or local folder" }, # the repository's top level: SDL has a src/hidapi/dist/ of its own
    @{ Pattern = '(^|/)\.github/'; Why = "CI configuration" },
    @{ Pattern = '^(CLAUDE\.md|\.gitmodules|\.gitignore)$'; Why = "repository-only file" },
    @{ Pattern = '^external/SDL/(test|examples|docs|VisualC|Xcode|android-project)/'; Why = "SDL's tests, samples or IDE projects" },
    @{ Pattern = '^external/(json/tests|glm/test|stb/tests|imgui/examples|doctest/examples)/'; Why = "a dependency's tests or samples" }
)
$found = 0
foreach ($file in Get-ChildItem $sdk -Recurse -File) {
    $relative = [System.IO.Path]::GetRelativePath($sdk, $file.FullName).Replace("\", "/")
    foreach ($rule in $forbidden) {
        if ($relative -cmatch $rule.Pattern) { Fail "$($rule.Why): $relative"; $found++; break } # case matters: paths are exact
    }
}
if ($found -eq 0) { Ok "no development-only material" }

if (-not $NoConfigure -and $failures -eq 0) {
    Write-Host "== configure (the SDK on its own, outside it)"
    $cmake = Find-DevTool "cmake"
    $build = Join-Path ([System.IO.Path]::GetTempPath()) "AtomSDK-verify-build"
    if (Test-Path $build) { Remove-Item $build -Recurse -Force }
    $out = & $cmake -S $sdk -B $build 2>&1
    if ($LASTEXITCODE -ne 0) {
        Fail "the SDK didn't configure:"
        $out | Select-Object -Last 20 | ForEach-Object { Write-Host "    $_" }
    }
    else {
        foreach ($target in "AtomEngine", "AtomFramework", "AtomWorkspace", "AtomLevelCheck", "AtomProjectTool", "HelloAtom") {
            if (Get-ChildItem $build -Recurse -Filter "$target.vcxproj" -ErrorAction SilentlyContinue) { Ok "target $target" } else { Fail "no target $target" }
        }
        foreach ($target in "Demo", "Showcase", "AtomEngineTests") {
            if (Get-ChildItem $build -Recurse -Filter "$target.vcxproj" -ErrorAction SilentlyContinue) { Fail "a target that isn't in the SDK: $target" }
        }
    }
    Remove-Item $build -Recurse -Force -ErrorAction SilentlyContinue
}

if ($failures -gt 0) { Write-Host "FAILED: $failures problem(s) in $sdk" -ForegroundColor Red; exit 1 }
Write-Host "PASS: $sdk"
exit 0
