// Run the original ECL interpreter once, outside the game and with no window.
//
// The interpreter is compiled from the game's own source, unedited. Everything it links against is
// the game's too -- the managers are the real types, default constructed. What is not real is the
// behaviour: the managers' methods are the game's, and calling one would reach for a graphics
// device that does not exist. So this program does not call them. It sets up an enemy, points it at
// a subroutine, and runs the interpreter until it stops, watching only what the interpreter itself
// does.
//
// The first question this answers is whether any of that is possible at all: whether the
// interpreter can be linked and run without SDL being initialised, without a window, and without a
// renderer. If it cannot, the whole approach is wrong and worth knowing now rather than later.

#include <cstdio>
#include <cstdlib>

#include <SDL3/SDL_stdinc.h>

#include "data/AssetStore.hpp"
#include "game/EnemyManager.hpp"
#include "script/AnmManager.hpp"
#include "script/EclManager.hpp"

// Defined in the game's own main.cpp, which this program replaces. It is the one thing the rest of
// the game needs from that file: a screenshot is taken at the end of a frame, and without the frame
// loop nothing asks for one, but the symbol has to exist for the linker.
void AnmManager::TakeScreenshotIfRequested()
{
    if (this->screenshotTextureId >= 0)
    {
        Flush();
        TakeScreenshot(this->screenshotTextureId, this->screenshotSrcLeft, this->screenshotSrcTop,
                       this->screenshotSrcWidth, this->screenshotSrcHeight,
                       this->screenshotDstLeft, this->screenshotDstTop, this->screenshotDstWidth,
                       this->screenshotDstHeight);
        this->screenshotTextureId = -1;
    }
}

int main(int argc, char **argv)
{
    if (argc < 2)
    {
        fprintf(stderr, "usage: %s <ecldata1.ecl> [sub]\n", argv[0]);
        return 2;
    }

    const i32 sub = argc > 2 ? atoi(argv[2]) : 1;

    // The asset container the game reads from, opened the same way it opens it. Without this the
    // interpreter cannot find its file; with it, nothing else about the game is needed.
    if (!AssetStore::Open())
    {
        fprintf(stderr, "no asset directory beside the program\n");
        return 1;
    }

    if (g_EclManager.Load(argv[1]) != ZUN_SUCCESS)
    {
        fprintf(stderr, "cannot load %s\n", argv[1]);
        return 1;
    }
    printf("loaded %s: %d subroutines\n", argv[1], (int)g_EclManager.eclFile->subCount);

    // One enemy, starting at the subroutine's first instruction.
    //
    // The game allocates an enemy and fills every one of these before a script runs; a bare
    // allocation leaves them as whatever was in memory, and the interpreter branches on several of
    // them -- a zero where a negative means "none" is taken as an index, and the run goes somewhere
    // else entirely. They are set the way a spawn would set them.
    // The game sets this when a run starts. At zero the scripts' clocks never advance, because
    // every timer tick adds the multiplier to a sub-frame instead of counting a whole frame.
    g_Supervisor.effectiveFramerateMultiplier = 1.0f;

    Enemy *enemy = new Enemy();
    // Zero first, then the fields that mean "none" are set to their sentinel: a zero there is
    // read as an index and the interpreter follows it somewhere unintended.
    memset((void *)enemy, 0, sizeof(Enemy));
    enemy->currentContext.subId = (i16)sub;
    enemy->currentContext.curInstr = g_EclManager.subTable[sub];
    enemy->currentContext.time = 0;
    enemy->currentContext.waitTimer = 0;
    enemy->pos = ZunVec3(192.0f, 384.0f, 0.0f);
    enemy->life = 1;
    enemy->maxLife = 1;
    enemy->runInterrupt = -1;
    enemy->periodicCallbackSub = -1;
    enemy->deathCallbackSub = -1;
    for (i32 i = 0; i < ARRAY_SIZE_SIGNED(enemy->lifeCallbackSub); i++)
    {
        enemy->lifeCallbackSub[i] = -1;
    }
    enemy->timerCallbackSub = -1;
    enemy->moveMode = ENEMY_MOVE_POLAR;

    printf("sub table entry %d = %p, first instruction time = %u id = %d\n", (int)sub,
           (void *)g_EclManager.subTable[sub], (unsigned)g_EclManager.subTable[sub]->time,
           (int)g_EclManager.subTable[sub]->id);
    printf("enemy curInstr = %p, runInterrupt = %d, periodicCallbackSub = %d\n",
           (void *)enemy->currentContext.curInstr, (int)enemy->runInterrupt,
           (int)enemy->periodicCallbackSub);

    printf("running subroutine %d\n", (int)sub);

    for (int frame = 0; frame < 8; frame++)
    {
        const ZunResult result = g_EclManager.RunEcl(enemy);
        printf("  frame %d: time current=%d sub=%.3f instr=+%d result=%d\n", frame,
               (int)enemy->currentContext.time.current,
               (double)enemy->currentContext.time.subFrame,
               (int)((u8 *)enemy->currentContext.curInstr - (u8 *)g_EclManager.subTable[sub]),
               (int)result);
        if (result != ZUN_SUCCESS)
        {
            break;
        }
    }

    delete enemy;
    printf("done\n");
    return 0;
}
