#pragma once

#include <string>
#include <vector>

#include "core/inttypes.hpp"

struct AnmVm;

// Declarative animation data and player.
//
// An animation file is JSON (see docs/12-anm-modern-plan.md): entries and sprites, plus clips
// whose states contain a timeline of semantic events. There are no opcodes, registers or
// coroutines here: an event says what a property becomes or how it tweens, and the player only
// walks those events in time.
namespace AnmModern
{
enum class EventKind
{
    Set,
    Tween,
    End,
    Wait,
    WaitUntil,
    SetClock,
    Goto,
    Loop,
    Var,
    Branch,
    Choice,
};

struct VarRef
{
    bool isVar = false;
    i32 id = 0;
    f32 value = 0.0f;
};

enum Property
{
    PROP_SPRITE,
    PROP_POS,
    PROP_SCALE,
    PROP_ROTATION,
    PROP_ALPHA,
    PROP_COLOR,
    PROP_BLEND,
    PROP_ZWRITE,
    PROP_CAMERA,
    PROP_USE_OFFSET,
    PROP_ANCHOR,
    PROP_FLIP_X,
    PROP_FLIP_Y,
    PROP_VISIBLE,
    PROP_AUTOROTATE,
    PROP_UV_POS,
    PROP_UV_VEL,
    PROP_ANGLE_VEL,
    PROP_SCALE_VEL,
    PROP_UV_DELTA_X,
    PROP_UV_DELTA_Y,
    PROP_UV_VEL_X,
    PROP_UV_VEL_Y,
    PROP_COUNT,
};

struct Event
{
    i32 at = 0;
    EventKind kind = EventKind::Set;
    u32 setMask = 0;
    u32 tweenMask = 0;
    VarRef setArg[PROP_COUNT][3] = {};
    VarRef tweenArg[PROP_COUNT][3] = {};
    // Set/tween values. Vectors use x/y/z, colours are packed into value[0].
    f32 value[PROP_COUNT][3] = {};
    f32 duration[PROP_COUNT] = {};
    i32 ease[PROP_COUNT] = {};
    i32 targetState = -1;
    i32 targetTime = 0;
    i32 loopCount = 1;
    i32 waitFrames = 0;
    i32 waitInput = 0; // 1 = intVars2[0]
    i32 choiceProperty = 0;
    i32 choiceCount = 0;
    f32 choiceValue[8][3] = {};
    i32 endMode = 0; // 0 = hold, 1 = hold+hide, 2 = exit, 3 = exit+hide
    i32 varDst = 0;
    i32 varOp = 0;
    bool varFloat = false;
    VarRef varA;
    VarRef varB;
    i32 branchVar = 0;
    i32 branchCmp = 0;
    i32 branchValue = 0;
    i32 branchState = -1;
    i32 branchTime = 0;
};

struct State
{
    std::vector<i32> ids;
    i32 at = 0;
    std::vector<Event> events;
};

struct Clip
{
    i32 slot = 0;
    std::vector<State> states;
};

struct Sprite
{
    i32 id = 0;
    f32 offsetX = 0;
    f32 offsetY = 0;
    f32 sizeX = 0;
    f32 sizeY = 0;
};

struct Entry
{
    i32 id = 0;
    std::string texture;
    i32 width = 0;
    i32 height = 0;
    i32 format = 0;
    std::vector<Sprite> sprites;
    std::vector<Clip> clips;
};

struct ScriptSlot
{
    i32 index = 0;
};

// The facts AnmManager needs to build a texture and sprite table. Kept separate from Entry
// (which also owns the clips) so the loader API does not expose playback internals.
struct EntryDesc
{
    std::string texture;
    i32 width = 0;
    i32 height = 0;
    i32 format = 0;
    std::vector<Sprite> sprites;
    std::vector<ScriptSlot> scripts;
};

int Count(const char *anmName);
bool LoadEntry(const char *anmName, i32 entryIndex, EntryDesc &out, std::string &error);

bool Start(AnmVm *vm, const char *anmName, i32 entryIndex, i32 streamIndex);
bool Active(const AnmVm *vm);
bool Run(AnmVm *vm);
void Release(AnmVm *vm);
} // namespace AnmModern
