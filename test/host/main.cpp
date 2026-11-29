// Run a subroutine on the original interpreter and print the instruction sequence it executed.
//
// The output is the same text the Lua interpreter produces when it is asked to report a run, so the
// two can be compared line by line. That comparison is the point of this program: two
// implementations of one interpreter, given the same file and the same starting state, must produce
// the same sequence of instructions.
//
// Nothing of the game is initialised. There is no window, no renderer and no audio; the enemy is
// built here, the interpreter runs on it, and what it did is printed.

#include <cstdio>
#include <cstdlib>
#include <cstring>

#include <windows.h>

#include "core/Rng.hpp"
#include "data/AssetStore.hpp"
#include "game/BulletManager.hpp"
#include "game/EffectManager.hpp"
#include "game/EnemyManager.hpp"
#include "game/ItemManager.hpp"
#include "game/Player.hpp"
#include "game/Stage.hpp"
#include "script/AnmManager.hpp"
#include "script/EclDebug.hpp"
#include "script/EclManager.hpp"
#include "ui/AsciiManager.hpp"
#include "ui/Gui.hpp"

// Defined in the game's own main.cpp, which this program replaces. It is the one symbol the rest of
// the game needs from that file: a screenshot is taken at the end of a frame, and without the frame
// loop nothing asks for one, but the linker needs it to exist.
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

namespace
{
void Print(const char *line, void *context)
{
    (void)context;
    printf("%s\n", line);
    fflush(stdout);
}

// Runs one frame, reporting whether it survived.
//
// Kept in its own function because the compiler will not allow structured exception handling in a
// function that also has objects to unwind, and the frame loop has the enemy.
bool RunOneFrame(Enemy *enemy, ZunResult *result)
{
    __try
    {
        *result = g_EclManager.RunEcl(enemy);
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        return false;
    }
    return true;
}
} // namespace

int main(int argc, char **argv)
{
    if (argc < 3)
    {
        fprintf(stderr, "usage: %s <file.ecl> <sub[,sub...]> [difficulty] [frames] [seed]\n",
                argv[0]);
        return 2;
    }

    // One or more subroutines, comma separated.
    //
    // Loading the file and opening the asset store are the expensive part of a run, and a comparison
    // over a stage asks for every subroutine in it; running one per process paid that cost once per
    // subroutine. Each subroutine still gets a fresh enemy and a fresh sequence, so the runs are the
    // same as they would be one at a time.
    i32 subs[512];
    i32 subCount = 0;
    for (const char *cursor = argv[2]; *cursor && subCount < 512;)
    {
        subs[subCount++] = (i32)strtol(cursor, (char **)&cursor, 10);
        while (*cursor == ',' || *cursor == ' ')
        {
            cursor++;
        }
    }

    const i32 difficulty = argc > 3 ? atoi(argv[3]) : 3;
    const i32 frames = argc > 4 ? atoi(argv[4]) : 600;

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
    for (i32 which = 0; which < subCount; which++)
    {
        if (subs[which] < 0 || subs[which] >= (i32)g_EclManager.eclFile->subCount)
        {
            fprintf(stderr, "no subroutine %d\n", (int)subs[which]);
            return 1;
        }
    }

    // What the game sets up before a run, and a bare allocation does not. A zero where a negative
    // means "none" is read as an index and the interpreter follows it somewhere unintended; and a
    // framerate multiplier of zero stops every timer, so the clock never reaches the time an
    // instruction asks for.
    g_Supervisor.effectiveFramerateMultiplier = 1.0f;
    g_GameManager.difficulty = difficulty;
    g_GameManager.difficultyMask = 1u << difficulty;

    // The generator's seed, given rather than left to whatever the object held. A script that
    // branches on a random number cannot be compared otherwise: two runs of the same interpreter
    // would disagree with each other. The seed is an input, not something either side decides.
    const u32 seed = argc > 5 ? (u32)strtoul(argv[5], nullptr, 10) : 0;
    g_Rng.SetSeed((u16)seed);
    printf("seed %u\n", seed);

    // The managers the interpreter calls into. They are the game's own globals, constructed by the
    // game's own code; what they lack is a world behind them. The instructions whose work would
    // reach a renderer or an array with no contents do nothing in this build, so what is left for
    // the managers is the fields the interpreter reads and writes directly -- and those are already
    // where a default-constructed object puts them.
    //
    // Nothing is memset here. These objects hold more than plain data, and zeroing them would
    // corrupt whatever they are built from rather than give them empty contents.
    static AnmManager anmManager;
    g_AnmManager = &anmManager;

    for (i32 which = 0; which < subCount; which++)
    {
    const i32 sub = subs[which];
    printf("### sub %d\n", (int)sub);

    // The generator starts again for each subroutine, so that a script which draws a random number
    // does not depend on how many numbers the one before it drew.
    g_Rng.SetSeed((u16)seed);

    Enemy *enemy = new Enemy();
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
    enemy->timerCallbackSub = -1;
    for (i32 i = 0; i < ARRAY_SIZE_SIGNED(enemy->lifeCallbackSub); i++)
    {
        enemy->lifeCallbackSub[i] = -1;
    }
    enemy->moveMode = ENEMY_MOVE_POLAR;

    EclDebug::EclSequence::Begin(Print, nullptr);

    // The interpreter runs until the script ends or until an instruction reaches into a manager
    // whose insides are not there -- a bullet manager with no bullet array, an effect manager with
    // no renderer. The sequence is produced before the instruction executes, so a run that stops
    // this way still reports every instruction it got to, which is what is being compared.
    bool stoppedEarly = false;
    for (i32 frame = 0; frame < frames; frame++)
    {
        ZunResult result = ZUN_ERROR;
        if (!RunOneFrame(enemy, &result))
        {
            stoppedEarly = true;
            break;
        }

        if (result != ZUN_SUCCESS || !enemy->currentContext.curInstr)
        {
            break;
        }
    }

    EclDebug::EclSequence::End();
    if (stoppedEarly)
    {
        fprintf(stderr, "stopped where an instruction needed the game\n");
    }
    else
    {
        fprintf(stderr, "finished: curInstr=%p life=%d sub=%d\n",
                (void *)enemy->currentContext.curInstr, (int)enemy->life,
                (int)enemy->currentContext.subId);
    }
    delete enemy;
    } // for each subroutine

    return 0;
}
