#include <SDL3/SDL.h>
#include <cstdio>
#include <filesystem>
#include <process.h>
#include <string>

#define SDL_MAIN_USE_CALLBACKS
#include <SDL3/SDL_main.h>

// pull in gameerrorcontext::flush before anmmanager::releasesurfaces
#include "script/AnmManager.hpp"
#include "core/Chain.hpp"
#include "core/Controller.hpp"
#include "data/ConfigFile.hpp"
#include "data/FileSystem.hpp"
#include "core/GameErrorContext.hpp"
#include "game/GameManager.hpp"
#include "core/GameWindow.hpp"
#include "core/Log.hpp"
#include "ui/ResultScreen.hpp"
#include "core/Supervisor.hpp"
#include "core/ZunResult.hpp"
#include "core/memory.hpp"

static i32 renderRes = RENDER_RESULT_KEEP_RUNNING;
static int g_argc = 0;
static char **g_argv = nullptr;
static std::string g_exePath;

void AnmManager::TakeScreenshotIfRequested()
{
    if (this->screenshotTextureId >= 0)
    {
        Flush();

        TakeScreenshot(this->screenshotTextureId, this->screenshotSrcLeft, this->screenshotSrcTop,
                       this->screenshotSrcWidth, this->screenshotSrcHeight, this->screenshotDstLeft,
                       this->screenshotDstTop, this->screenshotDstWidth, this->screenshotDstHeight);
        this->screenshotTextureId = -1;
    }
}

SDL_AppResult SDL_AppInit(void **appstate, int argc, char **argv)
{
    g_argc = argc;
    g_argv = argv;
    g_exePath = argc > 0 && argv[0] ? std::filesystem::absolute(argv[0]).string() : "";
    g_RestartRequested = false;
    // Before anything that could log: the first message names the game, and a fatal error during
    // start-up has to be able to write it.
    Log::SetLogPath(FileSystem::GetPrefPath("log.txt").c_str());
    Log::Info("OpenSTG --------------------------------------------- \n");

    // Read before anything asks. Nothing else reads the environment again, so a setting that is
    // absent stays absent for the whole run.
    {
    }

    if (g_Supervisor.LoadConfig("th07.toml") != ZUN_SUCCESS)
    {
        return SDL_APP_FAILURE;
    }

    GameWindow::ChecksumExecutable();
    g_GameWindow.frequency = SDL_GetPerformanceFrequency();

start:
    if (GameWindow::CreateGameWindow())
    {
        return SDL_APP_FAILURE;
    }

    if (GameWindow::InitInterface())
    {
        return SDL_APP_FAILURE;
    }

    if (GameWindow::InitRendering())
    {
        return SDL_APP_FAILURE;
    }

    Controller::ResetKeyboard();
    g_AnmManager = new AnmManager();
    if (!g_Supervisor.cfg.windowed)
    {
        SDL_HideCursor();
    }
    renderRes = g_Supervisor.RegisterChain();
    if (renderRes != ZUN_SUCCESS)
    {
        return SDL_APP_FAILURE;
    }
    renderRes = RENDER_RESULT_KEEP_RUNNING;
    g_GameWindow.curFrame = -30;

    return SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppIterate(void *appstate)
{
    renderRes = g_GameWindow.Render();
    if (renderRes != RENDER_RESULT_KEEP_RUNNING)
    {
        return SDL_APP_SUCCESS;
    }
    g_Supervisor.flags &= ~16;

    return SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppEvent(void *appstate, SDL_Event *event)
{
    switch (event->type)
    {
    case SDL_EVENT_WINDOW_FOCUS_GAINED:
        g_GameWindow.isAppActive = 1;
        if (!g_Supervisor.cfg.windowed)
        {
            SDL_HideCursor();
        }
        break;
    case SDL_EVENT_WINDOW_FOCUS_LOST:
    case SDL_EVENT_WILL_ENTER_BACKGROUND:
    case SDL_EVENT_DID_ENTER_BACKGROUND:
        if (g_GameManager.notInMenu && !g_GameManager.isInPauseMenu)
        {
            g_GameManager.Pause();
        }
        g_GameWindow.isAppActive = 0;
        SDL_ShowCursor();
        break;
    case SDL_EVENT_WILL_ENTER_FOREGROUND:
    case SDL_EVENT_DID_ENTER_FOREGROUND:
        g_GameWindow.isAppActive = 1;
        break;
    case SDL_EVENT_QUIT:
        return SDL_APP_SUCCESS;
    }

    return SDL_APP_CONTINUE;
}

void SDL_AppQuit(void *appstate, SDL_AppResult result)
{
    if (g_GameManager.plst.base.magic != 0)
    {
        ResultScreen::RegisterChain(2);
    }
    g_Chain.Release();

    SAFE_DELETE(g_AnmManager);
    SAFE_DELETE(g_Supervisor.gfxDevice);
    if (g_GameWindow.window)
    {
        SDL_DestroyWindow(g_GameWindow.window);
        g_GameWindow.window = NULL;
    }
    SDL_ShowCursor();
    const bool restart = g_RestartRequested || renderRes == RENDER_RESULT_EXIT_ERROR;
    if (restart)
    {
        Log::Info("Restarting because an option that requires a restart changed\n");
    }
    ConfigFile::Save(FileSystem::GetPrefPath("th07.toml").c_str(), g_Supervisor.cfg);
    Log::Flush();

    if (restart && g_argc > 0 && g_argv && !g_exePath.empty())
    {
        // SDL3 calls SDL_AppInit once per process. A real restart is therefore another process:
        // the configuration is saved above, then this executable is launched again.
        if (_spawnv(_P_NOWAIT, g_exePath.c_str(), (const char *const *)g_argv) == -1)
        {
            Log::Info("failed to restart %s\n", g_exePath.c_str());
            Log::Flush();
        }
    }
}
