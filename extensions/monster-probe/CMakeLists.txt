cmake_minimum_required(VERSION 3.21)
project(monster_extension_probe LANGUAGES CXX)

if(NOT WIN32 OR NOT MSVC OR NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Build this probe with the Windows x64 MSVC toolchain.")
endif()

set(SOURCEMOD_ROOT "" CACHE PATH "Pinned SourceMod checkout")
foreach(required
    "public/smsdk_ext.cpp"
    "public/amtl/amtl/am-string.h"
    "sourcepawn/include/sp_vm_api.h")
    if(NOT EXISTS "${SOURCEMOD_ROOT}/${required}")
        message(FATAL_ERROR "Missing SourceMod dependency: ${required}")
    endif()
endforeach()

add_library(monster_probe MODULE
    src/extension.cpp
    src/extension.h
    src/smsdk_config.h
    "${SOURCEMOD_ROOT}/public/smsdk_ext.cpp")

target_include_directories(monster_probe PRIVATE
    src
    "${SOURCEMOD_ROOT}/public"
    "${SOURCEMOD_ROOT}/public/extensions"
    "${SOURCEMOD_ROOT}/public/amtl/amtl"
    "${SOURCEMOD_ROOT}/public/amtl"
    "${SOURCEMOD_ROOT}/sourcepawn/include")

target_compile_definitions(monster_probe PRIVATE
    WIN32 WIN64 _WINDOWS _CRT_SECURE_NO_DEPRECATE
    _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_DEPRECATE
    _ITERATOR_DEBUG_LEVEL=0)

target_compile_options(monster_probe PRIVATE /W3 /EHsc /GR- /TP /std:c++17 /Oy-)
set_property(TARGET monster_probe PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

set(OUT "${CMAKE_BINARY_DIR}/package/addons/sourcemod/extensions/x64")
set_target_properties(monster_probe PROPERTIES
    PREFIX "" OUTPUT_NAME "monster.ext" SUFFIX ".dll"
    RUNTIME_OUTPUT_DIRECTORY "${OUT}" LIBRARY_OUTPUT_DIRECTORY "${OUT}")
foreach(config DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
    set_target_properties(monster_probe PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY_${config} "${OUT}"
        LIBRARY_OUTPUT_DIRECTORY_${config} "${OUT}")
endforeach()
