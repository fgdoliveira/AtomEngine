#include "Project/InstalledSdk.h"

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

#include <string>
#include <system_error>

namespace AtomProject
{
    std::filesystem::path InstalledSdkRoot()
    {
#ifdef _WIN32
        std::wstring path(MAX_PATH, L'\0');
        for (;;)
        {
            const DWORD length = GetModuleFileNameW(nullptr, path.data(), static_cast<DWORD>(path.size()));
            if (length == 0)
            {
                return {};
            }
            if (length < path.size())
            {
                path.resize(length);
                break;
            }
            path.resize(path.size() * 2); // truncated: a longer path
        }
        // <sdk>/bin/<tool>.exe -> <sdk>
        const std::filesystem::path sdk = std::filesystem::path(path).parent_path().parent_path();
        std::error_code error;
        if (std::filesystem::is_regular_file(sdk / "lib" / "cmake" / "AtomEngine" / "AtomEngineConfig.cmake", error))
        {
            return sdk;
        }
#endif
        return {};
    }
}
