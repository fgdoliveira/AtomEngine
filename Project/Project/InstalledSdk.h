#pragma once

#include <filesystem>

namespace AtomProject
{
    // The binary SDK this program was installed into (v0.0.21, M137): an
    // SDK's tools sit in <sdk>/bin/, beside lib/cmake/AtomEngine/. Empty
    // when the program runs from a build tree - the tools then use the
    // source tree they were built from.
    std::filesystem::path InstalledSdkRoot();
}
