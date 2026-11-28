#include "core/GameWindow.hpp"
#include "core/Debug.hpp"

#include <SDL3/SDL.h>
#include <SDL3/SDL_properties.h>
#include <SDL3/SDL_video.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <filesystem>


#ifdef _WIN32
#include "render/GL.hpp"
#endif

#include "script/AnmManager.hpp"
#include "core/Chain.hpp"
#include "core/Controller.hpp"
#include "data/FileSystem.hpp"
#include "core/GameErrorContext.hpp"
#include "game/GameManager.hpp"
#include "ui/ScreenEffect.hpp"
#include "audio/SoundPlayer.hpp"
#include "game/Stage.hpp"
#include "core/Supervisor.hpp"

// The window size the configuration asks for, as a multiple of the game's 640x480.
//
// TH07_RENDER_SCALE overrides it, which is what makes a size testable without editing the
// configuration between runs. The configuration is the normal way to choose.
i32 GameRenderScale()
{
    // Must match kResolutionNames in ConfigFile.cpp: the entry's width divided by 640.
    static const i32 multiples[] = {1, 2, 3, 4, 6};

    static const i32 scale = [] {
        const char *value = SDL_getenv("TH07_RENDER_SCALE");
        if (value)
        {
            const i32 asked = (i32)atoi(value);
            return asked < 1 ? 1 : (asked > 8 ? 8 : asked);
        }
        const i32 chosen = g_Supervisor.cfg.resolution;
        const i32 count = (i32)(sizeof(multiples) / sizeof(multiples[0]));
        if (chosen < 0 || chosen >= count)
        {
            return 2; // 1280x960, the default
        }
        return multiples[chosen];
    }();
    return scale;
}
#include "render/GL.hpp"
#include "render/ZunGraphics.hpp"

GameWindow g_GameWindow;
i32 g_FrameCount;
f64 g_LastFrameTime;
u64 g_LastPerfCounter;
f32 g_RenderAlpha = 1.0f;
bool g_SuppressAnmAdvance;

static GfxInit g_RenderingBackends[] = {
    GLGraphics::Init,
};

void GameWindow::Present()
{
    char snapshotPath[252];
    i32 i;

    g_Supervisor.gfxDevice->SwapBuffers();

    if (WAS_PRESSED_RAW(TH_BUTTON_SCREENSHOT))
    {
        std::filesystem::create_directory(FileSystem::GetPrefPath("snapshot"));
        for (i = 0; i < 1000; i++)
        {
            sprintf(snapshotPath, "snapshot/th%.3d.bmp", i);
            if (FileSystem::CheckFileExists(snapshotPath) == 0)
            {
                break;
            }
        }
        if (i < 1000)
        {
            g_Supervisor.TakeSnapshot(snapshotPath);
        }
    }
}

RenderResult GameWindow::Render()
{
    if (!this->isAppActive)
    {
        SDL_WaitEventTimeout(nullptr, 1000);
        return RENDER_RESULT_KEEP_RUNNING;
    }

    // How much game time a real second advances.
    //
    // The loop below steps the game once per `targetDt` of real time, so a larger targetDt means
    // more game frames per real second: the game runs faster, at the same sixty frames of its own
    // per second of game time. A debug run asks for a multiple.
    const f64 baseDt = 1.0 / 60.0;
    const f32 speed = Debug::SpeedMultiplier();
    const f64 targetDt = baseDt * (speed > 0.0f ? speed : 1.0f);

    u64 currentPerfCounter = SDL_GetPerformanceCounter();
    if (g_LastPerfCounter == 0)
    {
        g_LastPerfCounter = currentPerfCounter;
    }

    f64 elapsed = (f64)(currentPerfCounter - g_LastPerfCounter) / (f64)g_GameWindow.frequency;
    g_LastPerfCounter = currentPerfCounter;

    if (elapsed < 0.0)
    {
        elapsed = 0.0;
    }
    if (elapsed > 0.1)
    {
        elapsed = 0.1;
    }

    this->accumulator += elapsed;

    i32 chainRes = CHAIN_CALLBACK_RESULT_CONTINUE;
    bool updated = false;

    u64 timeToRender = SDL_GetTicksNS();

    while (this->accumulator >= targetDt)
    {
        chainRes = g_Chain.RunCalcChain();
        g_SoundPlayer.ProcessQueues();

        if (chainRes == 0)
        {
            return RENDER_RESULT_EXIT_SUCCESS;
        }
        if (chainRes == -1)
        {
            return RENDER_RESULT_EXIT_ERROR;
        }

        this->accumulator -= targetDt;
        updated = true;
    }

    g_RenderAlpha = std::clamp((f32)(this->accumulator / targetDt), 0.0f, 1.0f);
    if (g_GameManager.isInPauseMenu || g_GameManager.isInRetryMenu)
    {
        g_RenderAlpha = 1.0f;
    }

    g_Supervisor.gfxDevice->BeginFrame();
    g_AnmManager->ResetVertexBuffer();
    g_Supervisor.fogEnabled = 255;
    g_Supervisor.DisableFog();

    g_SuppressAnmAdvance = !updated;
    if (g_AnmManager)
    {
        g_AnmManager->offset =
            g_AnmManager->prevShakeOffset.Lerp(g_AnmManager->shakeOffset, g_RenderAlpha);
    }
    g_Chain.RunDrawChain();
    g_SuppressAnmAdvance = false;

    g_AnmManager->Flush();
    g_Supervisor.gfxDevice->BindTexture({0});
    g_Supervisor.gfxDevice->EndFrame();

    Present();

    if (updated)
    {
        g_FrameCount++;
    }

    timeToRender = SDL_GetTicksNS() - timeToRender;

    constexpr u64 nsPerFrame = 1000000000 / 60;
    if (g_Supervisor.vsyncDisabled && timeToRender < nsPerFrame)
    {
        // should have gotten ACTUAL vsync then
        SDL_DelayNS(nsPerFrame - timeToRender);
    }

    return RENDER_RESULT_KEEP_RUNNING;
}

ZunResult GameWindow::InitInterface()
{
    for (auto gfxInit : g_RenderingBackends)
    {
        g_Supervisor.gfxDevice = gfxInit();
        if (g_Supervisor.gfxDevice)
        {
            g_Supervisor.hasLockableBackbuffer = 1;
            g_Supervisor.lockableBackBuffer = 1;
            return ZUN_SUCCESS;
        }
    }

    g_GameErrorContext.Fatal("Direct3D オブジェクトは何故か作成出来なかった\n");
    return ZUN_ERROR;
}

ZunResult GameWindow::CreateGameWindow()
{
    SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS, "0");
    SDL_SetHint(SDL_HINT_MOUSE_TOUCH_EVENTS, "0");

    if (!SDL_Init(SDL_INIT_VIDEO))
    {
        g_GameErrorContext.Fatal("Direct3D オブジェクトは何故か作成出来なかった\n");
        return ZUN_ERROR;
    }

    SDL_PropertiesID props = SDL_CreateProperties();
    if (!props)
    {
        Supervisor::DebugPrint("SDL_CreateProperties failed: %s\n", SDL_GetError());
        return ZUN_ERROR;
    }

    SDL_SetStringProperty(props, SDL_PROP_WINDOW_CREATE_TITLE_STRING,
                          "東方妖々夢　〜 Perfect Cherry Blossom. ver 1.00b");
    SDL_SetBooleanProperty(props, SDL_PROP_WINDOW_CREATE_OPENGL_BOOLEAN, true);
    if (!g_Supervisor.cfg.windowed)
    {
        SDL_SetBooleanProperty(props, SDL_PROP_WINDOW_CREATE_FULLSCREEN_BOOLEAN, true);
    }
    else
    {
        SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER,
                              GAME_WINDOW_WIDTH * GameRenderScale());
        SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER,
                              GAME_WINDOW_HEIGHT * GameRenderScale());
    }

    g_GameWindow.isAppActive = 1;
    g_LastPerfCounter = SDL_GetPerformanceCounter();

    // Desktop OpenGL 3.3 core. The upstream port chose between this and GLES here; there is
    // only one renderer now, so the choice is gone.
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);

    SDL_GL_SetAttribute(SDL_GL_ALPHA_SIZE, 0);

    g_GameWindow.window = SDL_CreateWindowWithProperties(props);
    SDL_DestroyProperties(props);
    if (!g_GameWindow.window)
    {
        Supervisor::DebugPrint("sdl window create failed: %s\n", SDL_GetError());
        return ZUN_ERROR;
    }

    SDL_ShowWindow(g_GameWindow.window);
    SDL_SyncWindow(g_GameWindow.window);

#ifdef _WIN32
    // SDL_PROP_WINDOW_CREATE_OPENGL_BOOLEAN only marks the window as GL-capable in SDL3;
    // the context still has to be created and made current explicitly. Do that here so the
    // 3.3 entry points can be resolved.
    g_GameWindow.glContext = SDL_GL_CreateContext(g_GameWindow.window);
    if (!g_GameWindow.glContext)
    {
        Supervisor::DebugPrint("SDL_GL_CreateContext failed: %s\n", SDL_GetError());
        return ZUN_ERROR;
    }
    if (!SDL_GL_MakeCurrent(g_GameWindow.window, g_GameWindow.glContext))
    {
        Supervisor::DebugPrint("SDL_GL_MakeCurrent failed: %s\n", SDL_GetError());
        return ZUN_ERROR;
    }
    if (!ThGlLoadFunctions())
    {
        Supervisor::DebugPrint("opengl 3.3 entry points unavailable\n");
        return ZUN_ERROR;
    }
#endif

    SDL_RaiseWindow(g_GameWindow.window);
    return ZUN_SUCCESS;
}

ZunResult GameWindow::InitRendering()
{
    ZunVec3 pEye;
    ZunVec3 pAt;
    ZunVec3 pUp;
    f32 fov;
    f32 aspectRatio;
    f32 halfWidth;
    f32 halfHeight;
    f32 halfCameraDistance;

    halfWidth = 320.0f;
    halfHeight = 240.0f;
    aspectRatio = 4.0f / 3.0f;
    fov = ZUN_PI / 6.0f;
    halfCameraDistance = halfHeight / tanf(fov / 2.0f);
    pUp.x = 0.0f;
    pUp.y = 1.0f;
    pUp.z = 0.0f;
    pAt.x = halfWidth;
    pAt.y = -halfHeight;
    pAt.z = 0.0f;
    pEye.x = halfWidth;
    pEye.y = -halfHeight;
    pEye.z = -halfCameraDistance;
    g_Supervisor.viewMatrix.LookAtLH(&pEye, &pAt, &pUp);
    g_Supervisor.projectionMatrix.PerspectiveFovLH(fov, aspectRatio, 100.0f, 10000.0f);
    g_Supervisor.viewProjectionMatrix = g_Supervisor.viewMatrix * g_Supervisor.projectionMatrix;

    g_Supervisor.gfxDevice->SetTransformMatrix(MATRIX_VIEW, g_Supervisor.viewMatrix);
    g_Supervisor.gfxDevice->SetTransformMatrix(MATRIX_PROJECTION, g_Supervisor.projectionMatrix);

    g_Supervisor.viewport.x = 0;
    g_Supervisor.viewport.y = 0;
    g_Supervisor.viewport.width = GAME_WINDOW_WIDTH;
    g_Supervisor.viewport.height = GAME_WINDOW_HEIGHT;
    g_Supervisor.viewport.minZ = 0.0f;
    g_Supervisor.viewport.maxZ = 1.0f;
    g_Supervisor.gfxDevice->SetViewport(g_Supervisor.viewport);

    ResetRenderState();
    ScreenEffect::SetViewport(0xff000000);
    g_Supervisor.lastFrameTime = 0;
    g_Supervisor.cfg.colorMode16bit = 0;

    return ZUN_SUCCESS;
}

void GameWindow::ResetRenderState()
{
    ZunColor fogColor;

    if (!g_Supervisor.cfg.disableZBuffer)
    {
        g_Supervisor.gfxDevice->Enable(CAPS_DEPTH_TEST);
    }
    else
    {
        g_Supervisor.gfxDevice->Disable(CAPS_DEPTH_TEST);
    }

    g_Supervisor.gfxDevice->Enable(CAPS_BLEND);
    g_Supervisor.gfxDevice->SetBlendMode(BLEND_ALPHA, BLEND_ALPHA);
    g_Supervisor.gfxDevice->SetDepthFunc(DEPTH_FUNC_ALWAYS);
    g_Supervisor.gfxDevice->Enable(CAPS_ALPHA_TEST);
    g_Supervisor.gfxDevice->SetAlphaTestRef(4);

    if (!g_Supervisor.cfg.disableFog)
    {
        g_Supervisor.gfxDevice->Enable(CAPS_FOG);
    }
    else
    {
        g_Supervisor.gfxDevice->Disable(CAPS_FOG);
    }

    fogColor.color = 0xffa0a0a0;
    g_Supervisor.gfxDevice->SetFogColor(fogColor);
    g_Supervisor.gfxDevice->SetFogRange(1000.0f, 5000.0f);

    g_Supervisor.gfxDevice->SetTextureFilter();
    if (g_AnmManager)
    {
        g_AnmManager->SetBlendMode(255);
        g_AnmManager->SetColorOp(255);
        g_AnmManager->SetVertexShader(255);
        g_AnmManager->SetTexture(0);
        g_AnmManager->SetCameraMode(255);
    }
    g_Stage.renderStateWasReset = 1;
}

i32 GameWindow::ChecksumExecutable()
{
    // the game uses exechecksum and exesize to write to replay and score files about the program
    // that produced that file, and in the original executable those are compared to values in the
    // verfile to check if they're "good" untampered files. obviously it's not gonna match, so we
    // just return these hardcoded values.
    g_Supervisor.exeSize = 650752;
    return g_Supervisor.exeChecksum = 0xaec5445c;
}
