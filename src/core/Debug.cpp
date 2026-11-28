#include "core/Debug.hpp"

#include <cstdlib>

#include <SDL3/SDL_stdinc.h>

namespace Debug
{
namespace
{
bool g_god = false;
i32 g_startStage = 0;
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

f32 SpeedMultiplier()
{
    return g_speed;
}

bool StopAfterStage()
{
    return g_stopAfterStage;
}
} // namespace Debug
