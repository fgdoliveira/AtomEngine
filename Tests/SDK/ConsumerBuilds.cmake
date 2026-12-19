# v0.0.20 (M127): the engine builds under a game's own CMake. Copies
# Consumer/ to a scratch folder (with a space in its path), configures it
# against the engine, builds it in each configuration - where a C++ runtime
# mismatch fails the link (/MTd in Debug, /MT in Release, M133) - and runs
# it from its own folder. No window, no GPU: CI runs it too (M133).
#
#   cmake -DENGINE=<engine source> -DWORK=<scratch dir> [-DCONFIGS=Debug;Release] [-DMODE=source|package]
#         -P ConsumerBuilds.cmake
#
# v0.0.21 (M138): MODE=package - the engine is first built and installed as
# a package (ATOM_INSTALL_SDK, each configuration) into a scratch prefix
# with a space in its path, and the consumer finds it there
# (find_package): what a game built against the binary SDK does. Needs dxc
# (the package ships compiled shaders).
foreach(var ENGINE WORK)
    if(NOT DEFINED ${var})
        message(FATAL_ERROR "${var} is required")
    endif()
endforeach()
if(NOT DEFINED CONFIGS)
    set(CONFIGS Debug Release)
endif()
if(NOT DEFINED MODE)
    set(MODE source)
endif()
if(NOT MODE MATCHES "^(source|package)$")
    message(FATAL_ERROR "MODE must be source or package (got '${MODE}')")
endif()

file(REMOVE_RECURSE "${WORK}")
set(source "${WORK}/my game")
set(build "${WORK}/my game/build")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/Consumer/" DESTINATION "${source}")

set(engine "${ENGINE}")
if(MODE STREQUAL "package")
    set(engine_build "${WORK}/engine build")
    set(engine "${WORK}/atom package")
    execute_process(COMMAND "${CMAKE_COMMAND}" -S "${ENGINE}" -B "${engine_build}" -DATOM_INSTALL_SDK=ON
                            -DATOM_BUILD_SHADERS=ON -DATOM_EXAMPLE_APPS=OFF -DATOM_BUILD_TESTS=OFF
                            -DATOM_BUILD_TOOLS=OFF -DATOM_BUILD_WORKSPACE=OFF
                    RESULT_VARIABLE configured OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT configured EQUAL 0)
        message(FATAL_ERROR "the engine's package build didn't configure (${configured}):\n${out}\n${err}")
    endif()
    foreach(config IN LISTS CONFIGS)
        execute_process(COMMAND "${CMAKE_COMMAND}" --build "${engine_build}" --config ${config}
                                --target AtomFramework AtomShaders --parallel
                        RESULT_VARIABLE built OUTPUT_VARIABLE out ERROR_VARIABLE err)
        if(NOT built EQUAL 0)
            string(REGEX MATCHALL "[^\n]*(error|LNK[0-9]+)[^\n]*" problems "${out}${err}")
            list(JOIN problems "\n" problems)
            message(FATAL_ERROR "the engine didn't build in ${config} (${built}):\n${problems}")
        endif()
        execute_process(COMMAND "${CMAKE_COMMAND}" --install "${engine_build}" --config ${config} --prefix "${engine}"
                        RESULT_VARIABLE installed OUTPUT_VARIABLE out ERROR_VARIABLE err)
        if(NOT installed EQUAL 0)
            message(FATAL_ERROR "the engine didn't install in ${config} (${installed}):\n${err}")
        endif()
    endforeach()
    message(STATUS "installed the engine's package (${CONFIGS}) into ${engine}")
endif()

execute_process(COMMAND "${CMAKE_COMMAND}" -S "${source}" -B "${build}" "-DATOM_ENGINE_DIR=${engine}"
                RESULT_VARIABLE configured OUTPUT_VARIABLE out ERROR_VARIABLE err)
if(NOT configured EQUAL 0)
    message(FATAL_ERROR "the consumer didn't configure (${configured}):\n${out}\n${err}")
endif()
if(NOT out MATCHES "SDK consumer: the engine from its ${MODE}")
    message(FATAL_ERROR "the consumer didn't take the engine from its ${MODE}:\n${out}")
endif()

foreach(config IN LISTS CONFIGS)
    execute_process(COMMAND "${CMAKE_COMMAND}" --build "${build}" --config ${config} --target SdkConsumer --parallel
                    RESULT_VARIABLE built OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT built EQUAL 0)
        string(REGEX MATCHALL "[^\n]*(error|LNK[0-9]+)[^\n]*" problems "${out}${err}")
        list(JOIN problems "\n" problems)
        message(FATAL_ERROR "the consumer didn't build in ${config} (${built}):\n${problems}")
    endif()

    set(payload "${build}/bin/${config}/SdkConsumer")
    if(NOT EXISTS "${payload}/SDL3.dll")
        message(FATAL_ERROR "the consumer's folder has no SDL3.dll: ${payload}")
    endif()
    execute_process(COMMAND "${payload}/SdkConsumer.exe" WORKING_DIRECTORY "${payload}"
                    RESULT_VARIABLE ran OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT ran EQUAL 0 OR NOT out MATCHES "SDK consumer: linked AtomEngine and AtomFramework.*own found, shared Kit found")
        message(FATAL_ERROR "the consumer didn't run in ${config} (${ran}):\n${out}\n${err}")
    endif()
    if((MODE STREQUAL "package" OR EXISTS "${build}/atom/Shaders") AND NOT EXISTS "${payload}/shaders")
        message(FATAL_ERROR "the engine has compiled shaders but the consumer's ${config} folder has none")
    endif()
    message(STATUS "PASS (${MODE}, ${config}): ${out}")
endforeach()
file(REMOVE_RECURSE "${WORK}")
