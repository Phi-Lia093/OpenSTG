#include "core/Debug.hpp"

#include <cstdlib>

#include <SDL3/SDL_stdinc.h>

namespace Debug
{
namespace
{
bool g_god = false;
i32 g_startStage = 0;
i32 g_difficulty = -1;
bool g_unlock = false;
bool g_noPause = false;
f32 g_speed = 0.0f;
bool g_stopAfterStage = false;
bool g_read = false;
} // namespace

void ReadEnvironment()
{
    if (g_read)
    {
        return;
    }
    g_read = true;

    g_god = SDL_getenv("TH07_DEBUG_GOD") != nullptr && SDL_getenv("TH07_DEBUG_GOD")[0] == '1';

    const char *stage = SDL_getenv("TH07_DEBUG_STAGE");
    if (stage)
    {
        const int asked = SDL_atoi(stage);
        // The eight stages are numbered from 1; anything else is left to the menu.
        if (asked >= 1 && asked <= 8)
        {
            g_startStage = asked;
        }
    }

    // The difficulty a run plays at. The menu normally chooses it, and a run that names its stage
    // skips the menu, so without this a forced-stage run plays at whatever the field started as.
    // Offer Extra and Phantasm in the menu without the progress that would normally unlock them.
    // A trace of those stages should not need the game cleared first, and they cannot be reached by
    // naming a stage: their opening is not the opening a named stage gets.
    // Ignore the window losing focus, so a long trace can be collected without keeping the window in
    // front. The game would otherwise pause, and a paused run produces no trace.
    const char *noPause = SDL_getenv("TH07_DEBUG_NO_PAUSE");
    if (noPause && SDL_atoi(noPause) != 0)
    {
        g_noPause = true;
    }

    const char *unlock = SDL_getenv("TH07_DEBUG_UNLOCK");
    if (unlock && SDL_atoi(unlock) != 0)
    {
        g_unlock = true;
    }

    const char *difficulty = SDL_getenv("TH07_DEBUG_DIFFICULTY");
    if (difficulty)
    {
        const i32 asked = (i32)SDL_atoi(difficulty);
        if (asked >= 0 && asked <= 3)
        {
            g_difficulty = asked;
        }
    }

    const char *speed = SDL_getenv("TH07_DEBUG_SPEED");
    if (speed)
    {
        const float asked = (float)SDL_atof(speed);
        if (asked > 0.0f)
        {
            g_speed = asked;
        }
    }

    const char *stop = SDL_getenv("TH07_DEBUG_QUIT_AT_END");
    g_stopAfterStage = stop != nullptr && stop[0] == '1';
}

bool GodMode()
{
    return g_god;
}

i32 StartStage()
{
    return g_startStage;
}

i32 Difficulty()
{
    return g_difficulty;
}

bool UnlockEverything()
{
    return g_unlock;
}

bool NoPauseOnBlur()
{
    return g_noPause;
}

f32 SpeedMultiplier()
{
    return g_speed;
}

bool StopAfterStage()
{
    return g_stopAfterStage;
}
} // namespace Debug
