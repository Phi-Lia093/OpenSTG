#pragma once

#include <string>

#include "core/inttypes.hpp"
#include "core/ZunMath.hpp"

struct Enemy;
struct EnemyBulletShooter;
struct EnemyLaserShooter;

// Everything an ECL script can do outside itself.
//
// A script does two kinds of thing: it changes the enemy running it, and it reaches out to the rest
// of the game to spawn bullets, animate a sprite, take a random number, or ask where the player is.
// The first kind is contained by the context it is given. The second is not, and there are a
// hundred and eighty of those calls scattered through the instructions, each reaching a different
// manager.
//
// Naming them here does two things. It lets the two implementations of the interpreter -- the one
// reading the binary and the one reading Lua -- be run outside the game against the same record of
// what was asked for, which is the only way to compare them frame by frame without playing. And it
// is the shape any later rework of an instruction has to fit: an instruction's meaning becomes a
// call here rather than a call into whatever manager happens to be convenient.
//
// The unit of the record is a request: its name, and the bytes of its arguments. An implementation
// that is correct produces the same requests in the same order, whether or not the game is
// listening.
namespace EclHost
{
// The kinds of request. One per capability rather than one per call site: a stage spawns bullets in
// a dozen ways, and all of them are the same request with different arguments.
enum class Request
{
    RandomFloat,      // a float in a range, drawn from the game's generator
    RandomInt,        // an unsigned integer from the same generator
    QueryState,       // a fact about the game: difficulty, rank, where the player is, and so on
    SpawnBullet,      // one bullet pattern, described by an EnemyBulletShooter
    SpawnLaser,       // one laser pattern, described by an EnemyLaserShooter
    SpawnItem,        // an item drop
    SpawnEffect,      // a particle or effect
    SpawnEnemy,       // another enemy, sometimes relative to this one
    SetEnemyAnm,      // point an enemy at an animation script
    SetEnemySprite,   // choose a sprite for an enemy
    BossSpellcard,    // begin or end a spellcard
    Music,            // start or stop a piece, or fade it
    Screen,           // shake, flash, and the rest of what moves the whole picture
};

// What a query can ask. The answers are the game's, so a replay has to supply them.
enum class Query
{
    Difficulty,
    Rank,
    ShotTypeAndCharacter,
    PlayerPosition,
    PlayerAngle,
    FrameRateMultiplier,
};

// A request and the bytes describing it.
//
// The arguments are kept as the bytes of the structure that was passed, not as named fields: a
// bullet pattern has twenty fields today and the point of the record is to be exact about all of
// them without the interface having to list them.
struct Call
{
    Request request;
    Query query;            // for Request::QueryState only
    std::string payload;    // the structure's bytes, or a float for the numeric requests
    f32 result;             // filled in by the host, for requests that answer
    i32 intResult;
};

// Where the calls go.
class Host
{
  public:
    virtual ~Host() = default;

    // Performs the call, or records it and returns what the recording says it returned.
    virtual void Perform(Call &call) = 0;
};

// The host in use. Never null: it starts as the one that reaches the real game, and a test
// replaces it for the duration.
Host *Current();

// Replaces the host, returning the previous one so a caller can put it back.
Host *Swap(Host *host);
} // namespace EclHost
