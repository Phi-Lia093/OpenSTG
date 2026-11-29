#pragma once

// The game's types, as the ECL interpreter sees them, for running that interpreter outside the game.
//
// The interpreter is compiled unchanged: not one line of it is edited. What changes is what it
// links against. Every global it reaches is declared here with the members it actually uses, and
// every method is a stub that records what was asked for instead of doing it.
//
// The point is not to simulate the game -- it is to run two implementations of the interpreter side
// by side. Both read the same file, both are given the same enemy and the same stubs, and what is
// compared is the sequence of instructions each produces. Any difference is a difference in the
// interpreters, because there is nothing else for one to differ from.
//
// So the stubs are deliberately inert. A method that changes a field of the enemy is emulated,
// because that is what a script does and what a later instruction may read back; a method that
// reaches into a manager does nothing but record.

#include <cmath>
#include <cstring>

#include "core/inttypes.hpp"
#include "core/ZunMath.hpp"
#include "core/ZunTimer.hpp"
#include "script/EclManager.hpp"

namespace TestEcl
{
// One thing a script asked the game to do, as the stub saw it.
struct Call
{
    const char *what;
    i32 a, b, c, d;
};

// Where the stubs write. Set by whoever is running the comparison.
void Record(const char *what, i32 a = 0, i32 b = 0, i32 c = 0, i32 d = 0);

} // namespace TestEcl

// --- types the interpreter names, with only the members it uses ------------------------------

// An animation VM. The interpreter hands it to AnmManager and sets two fields.
struct AnmVm
{
    f32 rotation{};
    i32 currentInstruction{};
    i32 anmFileIdx{};
    void Initialize() {}
    void UpdatePrev() {}
};

// A bullet pattern's description. The interpreter fills it in and passes the pointer on.
struct BulletTypeSprites
{
    AnmVm spriteBullet;
    AnmVm spriteSpawnEffectFast;
    AnmVm spriteSpawnEffectNormal;
    AnmVm spriteSpawnEffectSlow;
    AnmVm spriteSpawnEffectDonut;
    ZunVec3 grazeSize;
    f32 bulletHeight{};
    i32 collisionType{};
};

struct BulletCommand
{
    i32 flag{};
    i32 command{};
    union
    {
        f32 value;
        i32 asInt;
    };
};

struct EnemyBulletShooter
{
    i16 sprite{};
    i16 spriteOffset{};
    ZunVec3 pos;
    f32 angle1{}, angle2{}, speed1{}, speed2{};
    BulletCommand commands[6];
    i16 count1{}, count2{};
    u16 aimMode{};
    u32 flags{};
    i32 soundIdx{};
    i32 soundOverride{-1};
    BulletTypeSprites *sprites{};

    BulletCommand *AddCommand(i32, i32, u32) { return &this->commands[0]; }
};

struct EnemyLaserShooter
{
    i16 sprite{};
    ZunVec3 pos;
    f32 angle{};
    f32 length{};
    f32 startLength{};
    f32 width{};
    f32 speed{};
    u32 flags{};
    i32 type{};
};

struct Effect;

// The enemy a script runs on.
struct Enemy
{
    Enemy();

    ZunVec3 pos;
    ZunVec3 velocity;
    ZunVec3 moveInterpStartPos;
    ZunVec3 moveInterp;
    ZunVec3 shootOffset;
    ZunVec3 hitboxSize;
    ZunVec3 grazeSize;
    ZunVec3 lowerMoveLimit;
    ZunVec3 upperMoveLimit;
    ZunVec3 customSpecialEffectPos;

    f32 angle{}, angleVel{}, speed{}, accel{};
    f32 orbitAngle{}, orbitAngleVel{}, orbitRadius{}, orbitRadialVel{};

    i32 life{}, maxLife{};
    i32 canDie{}, canBeDamaged{}, isHittable{}, isBoss{}, isProjectile{};
    i32 hasContactHitbox{}, hasNoCollision{}, disableBullets{}, disableOOBDespawn{};
    i32 hasMovementBounds{}, mirror{}, invisibleOnBomb{};
    i32 isSurvivalSpellcard{}, zLayer{}, trailCount{}, trailFlags{};
    i32 trailInterval{}, trailNodeStep{};
    i32 bossId{}, deathType{}, deathAnm1{}, deathAnm2{}, deathAnm3{};
    i32 deathCallbackSub{}, lifeCallbackSub{}, lifeCallbackThreshold{};
    i32 timerCallbackSub{}, timerCallbackThreshold{};
    i32 periodicCallbackSub{};
    i32 shootInterval{}, shootIntervalTimer{};
    i32 laserIdx{}, specialEffect{};
    i32 moveMode{}, moveInterpTimer{}, moveInterpStartTime{}, interpEasing{};
    i32 invincibilityTimer{};
    i32 runInterrupt{-1};
    i32 noStackRet{};
    i32 anmExDefaults{}, anmExFarLeft{}, anmExFarRight{}, anmExLeft{}, anmExRight{}, anmExFlags{};
    i32 primaryVmAutoRotate{};
    i32 bulletRankAmount1Low{}, bulletRankAmount1High{};
    i32 bulletRankAmount2Low{}, bulletRankAmount2High{};
    i32 bulletRankSpeedLow{}, bulletRankSpeedHigh{};
    i32 spellcardDelayTimer{};
    i32 effectDistance{};
    i32 effectsNum{};

    i32 interrupts[32];
    ZunTimer timer;
    ZunTimer periodicCounter;
    ZunTimer periodicTimer;
    ZunTimer lifeCallbackThresholdTimer;

    EnemyEclContext currentContext;
    EclContextArgs savedEclContextArgs;
    EnemyEclContext savedContextStack[8];
    i32 stackDepth{};

    EnemyBulletShooter bulletProps;
    EnemyLaserShooter laserProps;

    AnmVm primaryVm;
    AnmVm vms[2];

    Effect *effects{};
    void *trailVertices{};
    void *lasers{};

    i32 BulletRankAmount1(i32 scale) const
    {
        return scale * (this->bulletRankAmount1High - this->bulletRankAmount1Low) / 32 +
               this->bulletRankAmount1Low;
    }
    i32 BulletRankAmount2(i32 scale) const
    {
        return scale * (this->bulletRankAmount2High - this->bulletRankAmount2Low) / 32 +
               this->bulletRankAmount2Low;
    }
    i32 BulletRankSpeed(i32 scale) const
    {
        return scale * (this->bulletRankSpeedHigh - this->bulletRankSpeedLow) / 32 +
               this->bulletRankSpeedLow;
    }
    i32 ShootInterval(i32 scale) const
    {
        return scale * ((-this->shootInterval / 5) - (this->shootInterval / 5)) / 32 +
               (this->shootInterval / 5);
    }

    void ClampPos() {}
    void ResetEffectArray() {}
};

// --- the managers, with only the methods the interpreter calls -------------------------------

struct AnmManager
{
    void SetAnmIdxAndExecuteScript(AnmVm *, i32) {}
    void UpdateTrail(Enemy *) {}
};

struct AsciiManager
{
    void SetBossMarkerInterrupt(i32) {}
};

struct BulletManager
{
    void *bullets{};
    void *lasers{};
    void SpawnBulletPattern(EnemyBulletShooter *) {}
    void *SpawnLaserPattern(EnemyLaserShooter *) { return nullptr; }
    void RemoveAllBullets(i32) {}
    void RemoveBulletsInRadius(ZunVec3 *, f32, i32) {}
    void DespawnBullets(i32) {}
};

struct EffectManager
{
    f32 globalColorMultiplierR{}, globalColorMultiplierG{}, globalColorMultiplierB{},
        globalColorMultiplierA{};
    void SpawnEffect(i32, ZunVec3 *, i32, u32) {}
    void SpawnMovingParticles(i32, ZunVec3 *, i32, f32, f32, f32) {}
    void SpawnSpecialEffect(i32, i32, ZunVec3 *) {}
};

struct EnemyManager
{
    Enemy *bosses[8]{};
    ZunTimer timer;
    struct
    {
        i32 isActive{}, isCapturing{}, spellcardIdx{}, captureScore{};
        i32 scoreDrainRate{};
    } spellcardInfo;
    void RemoveAllEnemies() {}
    Enemy *SpawnEnemyEx(i32, ZunVec3 *, f32, i32) { return nullptr; }
};

struct Gui
{
    i32 bossPresent{}, bossLifeMarkers{}, bossHealth{}, bossHealthBar{};
    f32 bossHealthEased{};
    ZunColor bossColor;
    void SetBossHealth(i32) {}
    void ShowSpellcard(i32) {}
    void ShowSpellcardBonus(i32) {}
    void ShowBonusScore(i32, i32) {}
    void EndEnemySpellcard() {}
};

struct GameManager
{
    i32 difficulty{};
    u32 difficultyMask{1};
    i32 currentStage{};
    i32 replay{};
    i32 shotTypeAndCharacter{};
    f32 totalPlayTime{};
    struct
    {
        i32 rank{};
    } rank;
    struct
    {
        i32 cherryStart{}, power{};
    } *globals{};
    struct
    {
        i32 shot{};
    } catk[64];
    void AddCherryPlus(i32) {}
    void AddScore(i32) {}
    i32 GetPower() const { return 0; }
};

struct ItemManager
{
    void SpawnItem(ZunVec3 *, i32, i32) {}
};

struct Player
{
    ZunVec3 pos;
    struct
    {
        i32 isInUse{};
    } bombInfo;
    f32 AngleToPlayer(ZunVec3 *from) const
    {
        return std::atan2(this->pos.y - from->y, this->pos.x - from->x);
    }
};

struct SoundPlayer
{
    void PlaySoundByIdx(i32, i32) {}
};

struct Stage
{
    i32 numSpellcardVms{}, spellcardVmsIdx{}, scriptWaitTime{};
    i32 ticksSinceSpellcardStarted{};
    i32 spellCardState{};
    AnmVm spellcardVms[8];
};

struct Supervisor
{
    f32 effectiveFramerateMultiplier{1.0f};
};

struct GameErrorContext
{
    void Log(const char *, ...) {}
};

// --- the globals the interpreter reaches ------------------------------------------------------

extern AnmManager *g_AnmManagerHost;
extern AsciiManager g_AsciiManagerHost;
extern BulletManager g_BulletManagerHost;
extern EffectManager g_EffectManagerHost;
extern EnemyManager g_EnemyManagerHost;
extern Gui g_GuiHost;
extern GameManager g_GameManagerHost;
extern ItemManager g_ItemManagerHost;
extern Player g_PlayerHost;
extern SoundPlayer g_SoundPlayerHost;
extern Stage g_StageHost;
extern Supervisor g_SupervisorHost;
extern GameErrorContext g_GameErrorContextHost;
extern EclGlobalVars g_GlobalEclVarsHost;
extern i32 g_SpellcardScoreHost[128];

namespace TestEcl
{
// Points every global the interpreter reaches at these.
void Install();
// Puts them back.
void Remove();
} // namespace TestEcl
