cmake_minimum_required(VERSION 3.20)

project(th07 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Builds 東方妖々夢 against desktop OpenGL 3.3 through SDL3.
#
# The upstream port also targeted Android, iOS, macOS and Emscripten through OpenGL ES. Those
# targets are gone, along with the GLES code paths. What remains is desktop OpenGL, and the
# program itself contains no platform API: window, files, audio and the GL entry points all
# come from SDL3, which is what lets one source tree build against more than one toolchain.
#
# Two toolchains are supported and selected by the one you configure with:
#
#   * MSVC on Windows  -- the original setup, linking .lib archives from .tools/static
#   * MinGW (i686/x86_64) on Windows -- GCC, linking .a archives from .tools/static
#
# The games's data sits next to the executable as th07.data/ and thbgm.dat. The icon goes
# into the resource section; the font and the soundfont are compiled in as read-only data.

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
    src/data/ReplayManager.cpp
    src/data/Toml.cpp
    src/game/BombData.cpp
    src/game/BulletManager.cpp
    src/game/EffectManager.cpp
    src/game/EnemyManager.cpp
    src/game/GameManager.cpp
    src/game/ItemManager.cpp
    src/game/Player.cpp
    src/game/Stage.cpp
    src/main.cpp
    src/render/GL.cpp
    src/script/AnmManager.cpp
    src/script/AnmOp.cpp
    src/script/AnmScript.cpp
    src/script/EclOpcodeNames.cpp
    src/script/AnmEntryFile.cpp
    src/script/AnmVm.cpp
    src/script/EclManager.cpp
    src/script/EclScript.cpp
    src/script/EnemyEclInstr.cpp
    src/support/Lzss.cpp
    src/support/sj2utf8/sj2utf8.cpp
    src/ui/AsciiManager.cpp
    src/ui/Ending.cpp
    src/ui/Gui.cpp
    src/ui/MainMenu.cpp
    src/ui/MusicRoom.cpp
    src/ui/ResultScreen.cpp
    src/ui/ScreenEffect.cpp
    src/ui/TextHelper.cpp
)

# --------------------------------------------------------------------------------------------
# Embedded data
# --------------------------------------------------------------------------------------------

# The icon gives the executable a face in Explorer and the taskbar. It is the one thing that
# still goes through a resource script, because that is the only way Windows reads it.
set(TH07_ICON "${CMAKE_SOURCE_DIR}/tools/th07_icon.ico")
if(NOT EXISTS "${TH07_ICON}")
    message(FATAL_ERROR "icon not found: ${TH07_ICON}")
endif()

# The text font. Like the soundfont it is compiled in as read-only data rather than a
# resource, so the program reads it without touching an OS API and the same object works for
# every toolchain.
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

# tools/embed_binary.py writes an object file with the bytes in a read-only section and two
# symbols naming its extent. Both contents are large and never change at runtime, so the
# object is regenerated only when its source file is newer.
set(EMBED_PY "${CMAKE_SOURCE_DIR}/tools/embed_binary.py")
find_package(Python3 COMPONENTS Interpreter REQUIRED)

# Under MSYS2, CMake hands back a POSIX path (/usr/bin/python3.exe) for the interpreter.
# Ninja runs the commands through cmd.exe, which cannot resolve that, so the path is
# converted to the native form the build tool actually needs.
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
        COMMAND ${Python3_EXECUTABLE} "${EMBED_PY}" "${source}" "${output}" "${symbol}"
        DEPENDS "${source}" "${EMBED_PY}"
        COMMENT "embedding ${symbol}"
        VERBATIM)
endfunction()

th07_embed_binary("${TH07_SOUNDFONT}" soundfont_data "${TH07_GENERATED}/soundfont.o")
th07_embed_binary("${TH07_FONT}" th07_font "${TH07_GENERATED}/th07_font.o")

set(EMBEDDED_OBJECTS
    "${TH07_GENERATED}/soundfont.o"
    "${TH07_GENERATED}/th07_font.o")

# --------------------------------------------------------------------------------------------
# Static dependencies
# --------------------------------------------------------------------------------------------

# SDL is linked statically, so the executable needs no SDL DLLs beside it. The archives and
# headers come from tools/build_sdl32.sh (MinGW) or tools/build_sdl_static.py (MSVC), which
# build them from source: upstream ships no prebuilt package for 32-bit targets any more.
set(SDL_STATIC_ROOT "${CMAKE_SOURCE_DIR}/.tools/static")

if(MSVC)
    set(SDL_ARCHIVES
        SDL3_ttf-static.lib
        SDL3_image-static.lib
        SDL3-static.lib
        lua54-static.lib)
    set(SDL_PROBE "${SDL_STATIC_ROOT}/lib/SDL3-static.lib")
else()
    set(SDL_ARCHIVES
        libSDL3_ttf.a
        libSDL3_image.a
        libSDL3.a
        liblua54.a)
    set(SDL_PROBE "${SDL_STATIC_ROOT}/lib/libSDL3.a")
endif()

if(NOT EXISTS "${SDL_PROBE}")
    message(FATAL_ERROR
        "static SDL libraries not found in ${SDL_STATIC_ROOT}.\n"
        "Run: python tools/build_sdl_static.py   (MSVC)\n"
        "     bash tools/build_sdl32.sh          (MinGW)")
endif()

# Optional extra sources, used by diagnostic builds. They live outside src/ so the program
# itself never gains a platform header; the crasher reporter under .tools/diag is the one
# user, since MSYS2's mingw32 repository has no 32-bit gdb.
set(TH07_EXTRA_SOURCES "" CACHE STRING "Additional sources for a diagnostic build")

add_executable(th07 ${SOURCES} ${EMBEDDED_OBJECTS} ${TH07_EXTRA_SOURCES})

if(TH07_EXTRA_SOURCES)
    target_compile_definitions(th07 PRIVATE TH07_DIAGNOSTICS)
    # The crash reporter walks the stack with dbghelp, which only a diagnostic build needs.
    target_link_libraries(th07 PRIVATE -ldbghelp)
endif()

target_include_directories(th07 PRIVATE src "${SDL_STATIC_ROOT}/include")

# SDL3_STATIC selects the static declarations in SDL's headers.
target_compile_definitions(th07 PRIVATE SDL_STATIC)

# The data directory and the music stream are looked up beside the executable, so the exe is
# assembled into build/run together with them; see tools/build_portable.py.

if(MSVC)
    # Link the C and C++ runtime statically, matching how the SDL archives were built.
    # Without this the executable needs MSVCP140 and the UCRT DLLs beside it.
    set_property(TARGET th07 PROPERTY
        MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

    target_sources(th07 PRIVATE "${TH07_GENERATED}/th07.rc")
    enable_language(RC)
    # The resource script is generated so the paths do not have to be hard-coded, and RC needs
    # backslashes escaped for the string literals it receives.
    file(TO_NATIVE_PATH "${TH07_ICON}" TH07_ICON_NATIVE)
    string(REPLACE "\\" "\\\\" TH07_ICON_RC "${TH07_ICON_NATIVE}")
    configure_file("${CMAKE_SOURCE_DIR}/tools/th07.rc.in"
                   "${TH07_GENERATED}/th07.rc" @ONLY)

    find_package(OpenGL REQUIRED)
    target_link_directories(th07 PRIVATE "${SDL_STATIC_ROOT}/lib")
    target_link_libraries(th07 PRIVATE
        ${SDL_ARCHIVES}
        OpenGL::GL
        # Win32 libraries SDL3 and FreeType reference when built statically. These are
        # imports SDL itself makes, not calls this program contains.
        winmm.lib version.lib setupapi.lib imm32.lib oleaut32.lib ole32.lib uuid.lib
        user32.lib gdi32.lib advapi32.lib shell32.lib kernel32.lib dbghelp.lib)
else()
    # MinGW / GCC.
    #
    # The entry point is SDL's: SDL_MAIN_USE_CALLBACKS in main.cpp supplies SDL_AppInit and
    # the rest, and SDL_main_impl.h wraps them in the ordinary main(). That matters for
    # -municode: a unicode entry point would demand wWinMain, which the callback form does
    # not provide, so the plain ANSI entry is used and SDL obtains the real command line
    # itself (GetCommandLineW) when it needs one. Nothing in this program reads argv.
    target_link_options(th07 PRIVATE -static -static-libgcc -static-libstdc++)

    # The archives are named with their full file name and resolved through a search path
    # rather than as bare `-l` arguments: the static SDL archives carry their own suffixes
    # (libSDL3_ttf.a) which do not follow the `-lX` convention the linker expects.
    target_link_directories(th07 PRIVATE "${SDL_STATIC_ROOT}/lib")

    # FreeType is vendored inside the SDL_ttf build and installed beside the archives when
    # the SDL build script is used; it is listed before SDL_ttf because the linker walks
    # archives in the order given.
    if(EXISTS "${SDL_STATIC_ROOT}/lib/libfreetype.a")
        target_link_libraries(th07 PRIVATE "${SDL_STATIC_ROOT}/lib/libfreetype.a")
    endif()

    # The static archives resolve their own OS dependencies; listing them here is what the
    # linker needs when it walks SDL's objects. These are imports SDL makes, not calls this
    # program contains.
    #
    # The link is static throughout. CMake wraps the archives above in `-Bstatic …
    # -Bdynamic`, and the switch back to dynamic is what would otherwise pull in
    # libwinpthread-1.dll and libstdc++-6.dll; both are named explicitly so the linker takes
    # their static forms instead of leaving them to the default rules.
    target_link_libraries(th07 PRIVATE
        ${SDL_ARCHIVES}
        -Wl,-Bstatic
        -lstdc++ -lwinpthread -lgcc -lgcc_eh
        -lopengl32 -lwinmm -lversion -lsetupapi -limm32 -loleaut32 -lole32 -luuid
        -luser32 -lgdi32 -ladvapi32 -lshell32 -lkernel32)

    if(WIN32)
        set_target_properties(th07 PROPERTIES WIN32_EXECUTABLE TRUE)
    endif()
endif()
