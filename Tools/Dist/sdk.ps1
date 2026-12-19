# The source SDK (v0.0.20, M131): one command from the repository to
# Dist/AtomSDK-v<version>-src.zip.
#
#   pwsh Tools/Dist/sdk.ps1 [-OutDir Dist] [-NoConfigure]
#
#   1. stages Dist/AtomSDK-v<version>/ from what git tracks (the repository
#      and its submodules) - never the working folder's build output or
#      untracked files - keeping only the SDK's folders, and pruning each
#      dependency of its tests, docs and samples;
#   2. writes SDK-README.txt;
#   3. verifies it (verify-sdk.ps1: required files and licences, nothing
#      development-only, and - unless -NoConfigure - that it configures on
#      its own in a fresh folder);
#   4. zips it, every entry stamped with the commit's time.
#
# v0.0.21 (M137): -Binary makes Dist/AtomSDK-v<version>-win64.zip instead -
# the engine prebuilt, installed as a CMake package (ATOM_INSTALL_SDK):
#   1. configures build-sdk/ (shaders and the tools on; no apps, tests or
#      workspace);
#   2. builds Debug (the libraries, the shaders) and Release (those and
#      AtomProjectTool, AtomLevelCheck), installing each into
#      Dist/AtomSDK-v<version>-win64/;
#   3. adds the licences, SDK-README.txt, the getting-started and
#      architecture docs, and HelloAtom's sources as a starting point;
#   4. verifies it (verify-sdk.ps1 -Binary) and zips it.
param(
    [string]$OutDir = "Dist",
    [switch]$NoConfigure,
    [switch]$Binary
)
$ErrorActionPreference = "Stop"
$started = Get-Date
$root = Resolve-Path (Join-Path $PSScriptRoot "../..")
Set-Location $root
. "$PSScriptRoot/../Dev/common.ps1"
$cmake = Find-DevTool "cmake"
if (-not $cmake) { throw "cmake not found: run Tools/Dev/doctor.ps1" }

$version = if ((Get-Content CMakeLists.txt -Raw) -match "VERSION\s+(\d+\.\d+\.\d+)") { $Matches[1] } else { throw "no version in CMakeLists.txt" }
$name = "AtomSDK-v$version"
$commitTime = (git log -1 --date=rfc --format=%cd).Trim() # the form cmake -E tar --mtime parses

function Step([string]$what, [scriptblock]$action) {
    Write-Host "== $what"
    & $action
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED: $what (exit $LASTEXITCODE)" -ForegroundColor Red; throw "FAILED: $what" }
}
$mb = { param($bytes) "{0:N1} MB" -f ($bytes / 1MB) }

if ($Binary) {
    # Built from a drive letter mapped to the repository (subst): compiled-in
    # paths, debug info and the Debug shaders then record X:\..., never this
    # machine's user folder (verify-sdk.ps1 -Binary scans every file for it).
    $drive = 90..68 | ForEach-Object { "$([char]$_):" } | Where-Object { -not (Test-Path "$_\") } | Select-Object -First 1
    if (-not $drive) { throw "no free drive letter to build from" }
    subst $drive $root.Path
    if ($LASTEXITCODE -ne 0) { throw "subst $drive failed" }
    Push-Location "$drive\"
    try {
    $name = "AtomSDK-v$version-win64"
    $stage = Join-Path $OutDir $name
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
    $prefix = Join-Path (Resolve-Path . ).Path $stage
    $build = "build-sdk"
    # Fresh each time: a cache made from another path (C:\ or another letter) would record it.
    if (Test-Path $build) { Remove-Item $build -Recurse -Force }
    Step "configure $build (the package: shaders and tools, no apps)" {
        & $cmake -S . -B $build -DATOM_INSTALL_SDK=ON -DATOM_BUILD_SHADERS=ON -DATOM_EXAMPLE_APPS=OFF `
            -DATOM_BUILD_TESTS=OFF -DATOM_BUILD_TOOLS=ON -DATOM_BUILD_WORKSPACE=OFF
    }
    # Release last: the dependencies' one-per-prefix files (SDL3.dll) are its.
    foreach ($config in "Debug", "Release") {
        $targets = @("AtomFramework", "AtomShaders")
        if ($config -eq "Release") { $targets += @("AtomProjectTool", "AtomLevelCheck") }
        Step "build $config ($($targets -join ', '))" { & $cmake --build $build --config $config --target @targets --parallel }
        Step "install $config" { & $cmake --install $build --config $config --prefix $prefix }
    }
    Step "licences, readme, docs, sample" {
        # SDL installs its own (licenses/SDL3/); the content's font licence travels with it.
        $licences = @{ "glm" = "external/glm/copying.txt"; "nlohmann_json" = "external/json/LICENSE.MIT"
                       "cgltf" = "external/cgltf/LICENSE"; "stb" = "external/stb/LICENSE"
                       "ProggyClean" = "Engine/Debug/Fonts/LICENSE.txt" }
        foreach ($entry in $licences.GetEnumerator()) {
            $folder = Join-Path $stage "licenses/$($entry.Key)"
            New-Item -ItemType Directory -Force $folder | Out-Null
            Copy-Item $entry.Value $folder
        }
        Copy-Item LICENSE.txt, CHANGELOG.md $stage
        New-Item -ItemType Directory -Force (Join-Path $stage "docs") | Out-Null
        Copy-Item docs/Getting-Started.md, docs/Architecture.md (Join-Path $stage "docs")
        # HelloAtom as a game's starting point: its code, level and scenario (not its engine-owned CMake).
        foreach ($file in "Main.cpp", "Assets/Levels/hello.json", "Scenarios/hello_atom.atomtest") {
            $target = Join-Path $stage "samples/HelloAtom/$file"
            New-Item -ItemType Directory -Force (Split-Path $target -Parent) | Out-Null
            Copy-Item "Apps/Samples/HelloAtom/$file" $target
        }
        # Symbols for SDL's DLL would record this machine's build folder.
        Remove-Item (Join-Path $stage "bin/SDL3.pdb") -ErrorAction SilentlyContinue
        Set-Content -LiteralPath (Join-Path $stage "SDK-README.txt") -NoNewline `
            -Value (Get-Content "$PSScriptRoot/SDK-README-binary.txt.in" -Raw).Replace("@VERSION@", $version)
        $global:LASTEXITCODE = 0
    }
    Step "verify" {
        $arguments = @("-NoProfile", "-File", "$PSScriptRoot/verify-sdk.ps1", "-Path", $stage, "-Binary")
        if ($NoConfigure) { $arguments += "-NoConfigure" }
        pwsh @arguments
    }
    $zip = Join-Path $OutDir "$name.zip"
    if (Test-Path $zip) { Remove-Item $zip }
    Step "zip $zip" {
        Push-Location $OutDir
        try { & $cmake -E tar cf (Split-Path $zip -Leaf) --format=zip "--mtime=$commitTime" $name }
        finally { Pop-Location }
    }
    $staged = @(Get-ChildItem $stage -Recurse -File)
    $libs = @(Get-ChildItem (Join-Path $stage "lib") -Filter *.lib)
    Write-Host ""
    Write-Host "SDK  $((Resolve-Path $zip).Path)"
    Write-Host ("  uncompressed       {0} in {1} files" -f (& $mb ($staged | Measure-Object Length -Sum).Sum), $staged.Count)
    foreach ($lib in $libs) { Write-Host ("  {0,-18} {1}" -f $lib.Name, (& $mb $lib.Length)) }
    Write-Host ("  zip                {0}" -f (& $mb (Get-Item $zip).Length))
    Write-Host ("  took               {0:N0} s" -f ((Get-Date) - $started).TotalSeconds)
    }
    finally {
        Pop-Location
        subst $drive /D | Out-Null
    }
    exit 0
}

# What the SDK is: the engine and what builds with it. Paths relative to
# the repository, forward slashes; a folder ends with '/'.
$include = @(
    "CMakeLists.txt", "LICENSE.txt", "README.md", "CHANGELOG.md",
    "Engine/", "Framework/", "Authoring/", "Project/", "WorkspaceUI/", "Shaders/", "cmake/", "Content/",
    "Tools/Workspace/", "Tools/ProjectTool/", "Tools/LevelCheck/",
    "Apps/Samples/HelloAtom/", "docs/"
)
# Development-only, even inside an included folder.
$exclude = @('\.blend$', '(^|/)\.github/')

# The dependencies (submodules): everything they track, but their tests,
# docs, samples and IDE projects - nothing the build reads.
$prune = @{
    "SDL"     = @("test/", "examples/", "docs/", "android-project/", "VisualC/", "VisualC-GDK/", "Xcode/")
    "glm"     = @("test/", "doc/", "util/")
    "json"    = @("tests/", "docs/", "tools/")
    "cgltf"   = @("test/", "fuzz/")
    "stb"     = @("tests/", "tools/", "data/", "docs/", "deprecated/", "stb_image_resize_test/")
    "imgui"   = @("examples/", "docs/", "misc/")
    "doctest" = @("examples/", "scripts/", "doc/", "tests/")
}

$stage = Join-Path $OutDir $name
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null

$files = [System.Collections.Generic.List[string]]::new()
foreach ($file in git ls-files) {
    $kept = $include | Where-Object { if ($_.EndsWith("/")) { $file.StartsWith($_) } else { $file -eq $_ } }
    if ($kept -and -not ($exclude | Where-Object { $file -match $_ })) { $files.Add($file) }
}
foreach ($dependency in $prune.Keys) {
    foreach ($file in git -C "external/$dependency" ls-files) {
        $dropped = ($prune[$dependency] | Where-Object { $file.StartsWith($_) }) -or ($exclude | Where-Object { $file -match $_ })
        if (-not $dropped) { $files.Add("external/$dependency/$file") }
    }
}

Step "stage $stage ($($files.Count) files)" {
    foreach ($file in $files) {
        $target = Join-Path $stage $file
        $folder = Split-Path $target -Parent
        if (-not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Force $folder | Out-Null }
        Copy-Item -LiteralPath $file -Destination $target
    }
    Set-Content -LiteralPath (Join-Path $stage "SDK-README.txt") -NoNewline `
        -Value (Get-Content "$PSScriptRoot/SDK-README.txt.in" -Raw).Replace("@VERSION@", $version)
    $global:LASTEXITCODE = 0
}

Step "verify" {
    $arguments = @("-NoProfile", "-File", "$PSScriptRoot/verify-sdk.ps1", "-Path", $stage)
    if ($NoConfigure) { $arguments += "-NoConfigure" }
    pwsh @arguments
}

$zip = Join-Path $OutDir "$name-src.zip"
if (Test-Path $zip) { Remove-Item $zip }
Step "zip $zip" {
    Push-Location $OutDir
    try { & $cmake -E tar cf (Split-Path $zip -Leaf) --format=zip "--mtime=$commitTime" $name }
    finally { Pop-Location }
}

# Measurements: descriptive, not targets.
$staged = @(Get-ChildItem $stage -Recurse -File)
Write-Host ""
Write-Host "SDK  $((Resolve-Path $zip).Path)"
Write-Host ("  uncompressed       {0} in {1} files" -f (& $mb ($staged | Measure-Object Length -Sum).Sum), $staged.Count)
Write-Host ("  zip                {0}" -f (& $mb (Get-Item $zip).Length))
Write-Host ("  took               {0:N0} s" -f ((Get-Date) - $started).TotalSeconds)
