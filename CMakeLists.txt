cmake_minimum_required(VERSION 3.20)

project(th07 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Builds 東方妖々夢 for 64-bit Windows with MinGW-w64 (the MSYS2 UCRT64 environment).
#
# The program contains no platform API of its own: window, files, audio and the GL entry
# points all come from SDL3. That is what let the same source tree outlive the original
# DirectX 8 build and the later mobile ports.
#
# What is linked, and from where:
#
#   * SDL3 itself comes from the MSYS2 package (mingw-w64-ucrt-x86_64-sdl3). Only the
#     static archive is used, so the executable needs no SDL3.dll beside it.
#   * SDL3_image and SDL3_ttf are built from source by tools/build_sdl_extras.sh into
#     .tools/static, because the packaged static archives pull in every image format
#     and HarfBuzz through their CMake interface. The local builds keep only what the
#     game uses: PNG + JPEG through stb, and the vendored FreeType without shaping.
#   * Lua 5.4 is built by tools/build_lua.sh into .tools/static.
#
# The game's data sits next to the executable as th07.data/ and thbgm.dat. The font and
# the soundfont are compiled in as read-only data, so nothing else has to ship with it.

set(SOURCES
    src/audio/AudioService.cpp
    src/audio/Mixer.cpp
    src/audio/BgmStream.cpp
    src/audio/MidiSynth.cpp
    src/audio/backend/SDLBackend.cpp
    src/core/Chain.cpp
    src/core/Controller.cpp
    src/core/GameErrorContext.cpp
    src/core/Log.cpp
    src/core/GameWindow.cpp
    src/core/Rng.cpp
    src/core/Supervisor.cpp
    src/core/utils.cpp
    src/data/AssetStore.cpp
    src/data/ConfigFile.cpp
    src/data/EmbeddedAssets.cpp
    src/data/FileSystem.cpp
    src/data/Json.cpp
    src/data/ReplayManager.cpp
    src/data/ReplayFormat.cpp
    src/data/ScoreFormat.cpp
    src/data/Toml.cpp
    src/game/BombData.cpp
    src/game/BulletManager.cpp
    src/game/EffectManager.cpp
    src/game/EnemyManager.cpp
    src/game/GameManager.cpp
    src/game/ItemManager.cpp
    src/game/Player.cpp
    src/game/Stage.cpp
    src/game/StdModern.cpp
    src/main.cpp
    src/render/GL.cpp
    src/script/AnmManager.cpp
    src/script/AnmModern.cpp
    src/script/EclOpcodeNames.cpp
    src/script/AnmVm.cpp
    src/script/EclManager.cpp
    src/script/EclScript.cpp
    src/script/EnemyEclInstr.cpp
    src/support/Lzss.cpp
    src/support/sj2utf8/sj2utf8.cpp
    src/support/sj2utf8/utf8tosjis.cpp
    src/ui/AsciiManager.cpp
    src/ui/Ending.cpp
    src/ui/EndModern.cpp
    src/ui/Gui.cpp
    src/ui/MsgModern.cpp
    src/ui/MainMenu.cpp
    src/ui/MusicRoom.cpp
    src/ui/ResultScreen.cpp
    src/ui/ScreenEffect.cpp
    src/ui/TextHelper.cpp
)

# --------------------------------------------------------------------------------------------
# Embedded data
# --------------------------------------------------------------------------------------------

# The text font and the soundfont are compiled in as read-only data rather than kept beside
# the executable: the font is locale data the install should not have to carry, and the
# soundfont is what the MIDI music is played with. tools/embed_binary.py writes a COFF object
# with the bytes in a read-only section and two symbols naming its extent, which every linker
# in use understands and which needs no platform header in the program that reads it.
set(TH07_FONT_CANDIDATES
    "${CMAKE_SOURCE_DIR}/.tools/msgothic.ttc"
    "C:/Windows/Fonts/msgothic.ttc")
set(TH07_FONT "")
foreach(candidate IN LISTS TH07_FONT_CANDIDATES)
    if(EXISTS "${candidate}")
        set(TH07_FONT "${candidate}")
        break()
    endif()
endforeach()
if(TH07_FONT STREQUAL "")
    message(FATAL_ERROR
        "msgothic.ttc not found. Put a copy in .tools/ to embed it in the executable.")
endif()

find_package(Python3 COMPONENTS Interpreter REQUIRED)

# MSYS2 hands CMake a POSIX path (/usr/bin/python3.exe) for its own interpreter. Ninja runs
# its commands through cmd.exe, which cannot resolve that, so the path is converted to the
# native form the build tool actually needs.
if(Python3_EXECUTABLE MATCHES "^/")
    execute_process(
        COMMAND cygpath -w "${Python3_EXECUTABLE}"
        OUTPUT_VARIABLE TH07_PYTHON_WIN
        OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(TH07_PYTHON_WIN)
        set(Python3_EXECUTABLE "${TH07_PYTHON_WIN}")
    endif()
endif()
message(STATUS "embed binary interpreter: ${Python3_EXECUTABLE}")

set(TH07_SOUNDFONT "${CMAKE_SOURCE_DIR}/assets/audio/MicrosoftGSWavetableSynth.sf2")
set(TH07_GENERATED "${CMAKE_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${TH07_GENERATED}")

function(th07_embed_binary source symbol output)
    add_custom_command(
        OUTPUT "${output}"
        COMMAND ${Python3_EXECUTABLE} "${CMAKE_SOURCE_DIR}/tools/embed_binary.py"
                "${source}" "${output}" "${symbol}"
        DEPENDS "${source}" "${CMAKE_SOURCE_DIR}/tools/embed_binary.py"
        COMMENT "embedding ${symbol}"
        VERBATIM)
endfunction()

th07_embed_binary("${TH07_SOUNDFONT}" soundfont_data "${TH07_GENERATED}/soundfont.o")
th07_embed_binary("${TH07_FONT}" th07_font "${TH07_GENERATED}/th07_font.o")

# --------------------------------------------------------------------------------------------
# Static dependencies
# --------------------------------------------------------------------------------------------

# SDL3 is the one piece taken from the MSYS2 package: its static archive is self-contained
# and built for exactly this toolchain. The rest are built into .tools/static because the
# packaged versions either drag in DLL dependencies (FreeType, HarfBuzz, every image format)
# or are not packaged for the API the game uses (Lua 5.4).
set(TH07_STATIC "${CMAKE_SOURCE_DIR}/.tools/static")
set(TH07_STATIC_LIBS
    "${TH07_STATIC}/lib/libSDL3_ttf.a"
    "${TH07_STATIC}/lib/libSDL3_image.a"
    "${TH07_STATIC}/lib/libfreetype.a"
    "${TH07_STATIC}/lib/liblua54.a")

foreach(lib IN LISTS TH07_STATIC_LIBS)
    if(NOT EXISTS "${lib}")
        message(FATAL_ERROR
            "static library not found: ${lib}\n"
            "Run: bash tools/build.sh --deps")
    endif()
endforeach()

find_package(SDL3 CONFIG REQUIRED)

add_executable(th07 ${SOURCES}
    "${TH07_GENERATED}/soundfont.o"
    "${TH07_GENERATED}/th07_font.o")

target_include_directories(th07 PRIVATE src "${TH07_STATIC}/include")
target_compile_definitions(th07 PRIVATE SDL_STATIC)

# The archives appear before SDL3 because the linker walks them in order: SDL3_ttf needs
# FreeType, and SDL3 itself resolves its own Win32 imports through its interface libraries.
# The import libraries SDL3 names (winmm, setupapi, dinput8, ...) come with the package.
target_link_libraries(th07 PRIVATE
    "${TH07_STATIC}/lib/libSDL3_ttf.a"
    "${TH07_STATIC}/lib/libSDL3_image.a"
    "${TH07_STATIC}/lib/libfreetype.a"
    "${TH07_STATIC}/lib/liblua54.a"
    SDL3::SDL3-static
    opengl32)

# The whole link is static: no libstdc++-6.dll, no libwinpthread-1.dll, no SDL3.dll.
target_link_options(th07 PRIVATE -static -static-libgcc -static-libstdc++)

if(WIN32)
    set_target_properties(th07 PROPERTIES WIN32_EXECUTABLE TRUE)
endif()
