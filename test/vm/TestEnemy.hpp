#pragma once

// A stand-in for the game's Enemy, for running an ECL script outside the game.
//
// The real Enemy is a large structure that includes an animation VM, two more animation VMs, the
// bullet shooter it is configured with, and its effects -- each of which pulls in a manager that
// pulls in the renderer. None of that is needed to run a script: a script reads and writes a
// handful of fields and asks the host to do things with the rest.
//
// This carries exactly the fields the interpreter touches, so an ECL file can be run against it and
// its behaviour compared with the game's without any of the game being present. When the two
// implementations of the interpreter are compared, they are both given this and both ask the same
// host, so any difference between them is a difference in the interpreter.

#include <cstring>

#include "core/ZunTimer.hpp"
#include "core/inttypes.hpp"
#include "core/utils.hpp"
#include "script/EclManager.hpp"

namespace TestEcl
{
struct Enemy
{
    EclRawInstr *currentInstr;
    EnemyEclContext currentContext;
    EnemyEclContext savedContextStack[ENEMY_STACK_SIZE + 1];
    i32 stackDepth;

    i32 runInterrupt;
    i32 interrupts[32];
    i32 deathCallbackSub;
    i32 periodicCallbackSub;
    ZunTimer periodicCounter;
    ZunTimer periodicTimer;

    ZunVec3 pos;
    ZunVec3 prevPos;
    ZunVec3 velocity;
    ZunVec3 angle;
    f32 speed;
    f32 accel;
    f32 angleVel;
    f32 orbitAngle;
    f32 orbitAngleVel;

    i32 life;
    i32 maxLife;

    // The animation the script asked for, recorded so a comparison can see it change.
    i32 anmScript;
    i32 moveAnm;
    i32 deathAnm;

    // Collision and behaviour switches the script sets.
    ZunVec3 hitboxSize;
    ZunVec3 grazeSize;
    i32 canDie;
    i32 despawnOnOutOfBounds;
    i32 hasNoCollision;

    i32 bulletRankAmount1Low;
    i32 bulletRankAmount1High;
    i32 bulletRankAmount2Low;
    i32 bulletRankAmount2High;
    i32 shootInterval;

    Enemy();
};

// The variables an ECL script works with, outside any enemy: the game keeps one set per run, and
// a comparison needs both implementations to see the same ones.
struct GlobalVars
{
    i32 intVars[4];
    f32 floatVars[4];
    i32 intVars2[4];
    f32 floatVars2[4];
};

extern GlobalVars g_Globals;

// The facts about the run that scripts can ask for.
struct RunState
{
    i32 difficulty;
    i32 rank;
    i32 shotType;
    ZunVec3 playerPos;
};

extern RunState g_Run;

void ResetGlobals();
} // namespace TestEcl
