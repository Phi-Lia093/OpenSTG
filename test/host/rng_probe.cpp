// The first few numbers the game's generator draws from a given seed.
//
// Printed beside the Lua one so a difference can be located: the recurrence is short enough to be
// checked by hand, and if the two disagree at the first draw then nothing downstream can agree.

#include <cstdio>
#include <cstdlib>

#include "core/Rng.hpp"

int main(int argc, char **argv)
{
    const u16 seed = argc > 1 ? (u16)atoi(argv[1]) : 0;
    g_Rng.SetSeed(seed);

    for (int i = 1; i <= 4; i++)
    {
        const f32 value = g_Rng.GetRandomFloat();
        printf("original %d: %.9f\n", i, (double)value);
    }
    return 0;
}
