#pragma once

#include <SDL3/SDL_timer.h>
#include <SDL3/SDL_video.h>

#include "core/ZunResult.hpp"
#include "core/inttypes.hpp"

extern u64 g_LastPerfCounter;

// How many pixels the game draws for each of its own.
//
// The game's coordinates are 640x480 and stay that way; this says how large a picture those
// coordinates are drawn into, and how large the window is made to show it. TH07_RENDER_SCALE sets
// it, and 1 -- also what an unset variable means -- is the original size.
//
// Read once: the value does not change while the game runs, and it is asked for while the window
// is still being created, before anything that could log a mistake exists.
i32 GameRenderScale();

enum RenderResult
{
    RENDER_RESULT_EXIT_SUCCESS_2 = -1,
    RENDER_RESULT_KEEP_RUNNING = 0,
    RENDER_RESULT_EXIT_SUCCESS = 1,
    RENDER_RESULT_EXIT_ERROR = 2
};

struct GameWindow
{
    static i32 ChecksumExecutable();
    static ZunResult CreateGameWindow();
    static ZunResult InitInterface();
    static ZunResult InitRendering();
    static void Present();
    RenderResult Render();
    static void ResetRenderState();

    void ResetAccumulator()
    {
        this->accumulator = 0.0;
        g_LastPerfCounter = SDL_GetPerformanceCounter();
    }

    SDL_Window *window;
    // Created explicitly on Windows, where SDL3 does not attach one to the window.
    SDL_GLContext glContext;
    i32 isAppActive;
    i8 curFrame;
    // pad 3
    i64 frequency;
    f64 accumulator = 0.0;
    bool usesRelativePath;
};

extern GameWindow g_GameWindow;

extern f32 g_RenderAlpha;
extern bool g_SuppressAnmAdvance;
