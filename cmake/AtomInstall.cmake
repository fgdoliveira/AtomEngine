# v0.0.21 (M135): the engine as an installed CMake package. With
# ATOM_INSTALL_SDK=ON, `cmake --install <build> --config <config>` writes:
#
#   include/atom/Engine/...      the engine's public headers (M134's file set)
#   include/atom/Framework/...   the framework's
#   lib/AtomEngine[d].lib, lib/AtomFramework[d].lib   (d: Debug, /MTd)
#   lib/cmake/AtomEngine/        AtomEngineConfig.cmake, its version file,
#                                AtomEngineTargets[-<config>].cmake
#   SDL3, glm and nlohmann_json through their own install rules
#
# Debug and Release install into the same prefix side by side: the engine's
# libraries carry a Debug postfix, and each configuration adds its own
# targets file. A game then writes
#
#   find_package(AtomEngine CONFIG REQUIRED)
#   target_link_libraries(MyGame PRIVATE Atom::Engine Atom::Framework)
#
# and gets the headers, the C++20 requirement and the engine's defines
# (ATOM_DEV_TOOLS, the GLM settings) from the targets, as add_subdirectory
# gives them (M127). The C++ runtime is static (M66): the game must match it
# (ATOM_MSVC_RUNTIME, set by the config file) or the link fails (LNK2038).
include(CMakePackageConfigHelpers)

set(ATOM_PACKAGE_CMAKE_DIR "lib/cmake/AtomEngine")

set_target_properties(AtomEngine PROPERTIES EXPORT_NAME Engine DEBUG_POSTFIX d)
set_target_properties(AtomFramework PROPERTIES EXPORT_NAME Framework DEBUG_POSTFIX d)
set_target_properties(AtomProfile PROPERTIES EXPORT_NAME Profile)

install(
    TARGETS AtomEngine AtomProfile
    EXPORT AtomEngineTargets
    ARCHIVE DESTINATION lib
    FILE_SET HEADERS DESTINATION include/atom/Engine
)
install(
    TARGETS AtomFramework
    EXPORT AtomEngineTargets
    ARCHIVE DESTINATION lib
    FILE_SET HEADERS DESTINATION include/atom/Framework
)
install(EXPORT AtomEngineTargets NAMESPACE Atom:: DESTINATION ${ATOM_PACKAGE_CMAKE_DIR})

configure_package_config_file(
    "${CMAKE_CURRENT_LIST_DIR}/AtomEngineConfig.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/AtomEngineConfig.cmake"
    INSTALL_DESTINATION ${ATOM_PACKAGE_CMAKE_DIR}
)
# 0.x: a minor version may break a game, so only the same minor is
# compatible (0.0.21 accepts 0.0.x requests at or below it).
write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/AtomEngineConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMinorVersion
)
install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/AtomEngineConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/AtomEngineConfigVersion.cmake"
    DESTINATION ${ATOM_PACKAGE_CMAKE_DIR}
)
