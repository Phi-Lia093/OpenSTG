#include "script/AnmModern.hpp"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstdio>
#include <cstring>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "core/GameErrorContext.hpp"
#include "core/Rng.hpp"
#include "data/AssetStore.hpp"
#include "data/Json.hpp"
#include "script/AnmManager.hpp"
#include "script/AnmVm.hpp"

namespace AnmModern
{
namespace
{
struct File
{
    std::vector<Entry> entries;
};

std::map<std::string, File> g_files;

Float2 MakeFloat2(f32 x, f32 y)
{
    Float2 value;
    value.x = x;
    value.y = y;
    return value;
}

const Json::Value *Member(const Json::Value &value, const char *key)
{
    return value.Get(key);
}

f32 FloatAt(const Json::Value *value, i32 index, f32 fallback = 0.0f)
{
    if (!value || !value->IsArray() || index < 0 || index >= (i32)value->array.size())
    {
        return fallback;
    }
    return (f32)value->array[index].Number(fallback);
}

void ReadVector(const Json::Value *value, f32 *out, i32 count)
{
    for (i32 i = 0; i < count; i++)
    {
        out[i] = FloatAt(value, i);
    }
}

i32 EaseFromString(const std::string &name)
{
    if (name == "in_quad")
        return 1;
    if (name == "in_cubic")
        return 2;
    if (name == "in_quart")
        return 3;
    if (name == "out_quad")
        return 4;
    if (name == "out_cubic")
        return 5;
    if (name == "out_quart")
        return 6;
    return 0;
}

i32 VarOpFromString(const std::string &name)
{
    if (name == "set") return 1;
    if (name == "add") return 2;
    if (name == "sub") return 3;
    if (name == "mul") return 4;
    if (name == "div") return 5;
    if (name == "mod") return 6;
    if (name == "rand_float") return 7;
    if (name == "rand_int") return 8;
    if (name == "sin") return 9;
    if (name == "cos") return 10;
    if (name == "tan") return 11;
    if (name == "acos") return 12;
    if (name == "atan") return 13;
    if (name == "normalize") return 14;
    return 0;
}

i32 PropertyFromString(const std::string &name)
{
    static const struct
    {
        const char *name;
        i32 property;
    } kNames[] = {
        {"sprite", PROP_SPRITE},
        {"pos", PROP_POS},
        {"scale", PROP_SCALE},
        {"rotation", PROP_ROTATION},
        {"alpha", PROP_ALPHA},
        {"color", PROP_COLOR},
        {"blend", PROP_BLEND},
        {"z_write", PROP_ZWRITE},
        {"camera", PROP_CAMERA},
        {"use_offset", PROP_USE_OFFSET},
        {"anchor", PROP_ANCHOR},
        {"flip_x", PROP_FLIP_X},
        {"flip_y", PROP_FLIP_Y},
        {"visible", PROP_VISIBLE},
        {"auto_rotate", PROP_AUTOROTATE},
        {"uv", PROP_UV_POS},
        {"uv_velocity", PROP_UV_VEL},
        {"angle_velocity", PROP_ANGLE_VEL},
        {"scale_velocity", PROP_SCALE_VEL},
        {"flip_x", PROP_FLIP_X},
        {"flip_y", PROP_FLIP_Y},
        {"uv_delta_x", PROP_UV_DELTA_X},
        {"uv_delta_y", PROP_UV_DELTA_Y},
        {"uv_velocity_x", PROP_UV_VEL_X},
        {"uv_velocity_y", PROP_UV_VEL_Y},
    };
    for (const auto &entry : kNames)
    {
        if (name == entry.name)
        {
            return entry.property;
        }
    }
    return -1;
}

VarRef ReadRef(const Json::Value &value, f32 fallback)
{
    VarRef ref;
    if (value.IsObject())
    {
        const Json::Value *id = value.Get("var");
        if (id)
        {
            ref.isVar = true;
            ref.id = id->Int(0);
        }
        return ref;
    }
    ref.value = (f32)value.Number(fallback);
    return ref;
}

void ReadOne(const Json::Value &value, i32 property, f32 *out, VarRef *refs)
{
    switch (property)
    {
    case PROP_POS:
    case PROP_ROTATION:
    case PROP_ANGLE_VEL:
        ReadVector(&value, out, 3);
        if (value.IsArray())
        {
            for (i32 i = 0; i < 3 && i < (i32)value.array.size(); i++)
            {
                refs[i] = ReadRef(value.array[i], 0.0f);
            }
        }
        break;
    case PROP_SCALE:
    case PROP_UV_POS:
    case PROP_UV_VEL:
    case PROP_SCALE_VEL:
        ReadVector(&value, out, 2);
        if (value.IsArray())
        {
            for (i32 i = 0; i < 2 && i < (i32)value.array.size(); i++)
            {
                refs[i] = ReadRef(value.array[i], 0.0f);
            }
        }
        break;
    default:
        refs[0] = ReadRef(value, 0.0f);
        out[0] = refs[0].isVar ? 0.0f : refs[0].value;
        break;
    }
}

bool ParseEvents(const Json::Value &state, State &out, std::string &error)
{
    const Json::Value *events = Member(state, "events");
    if (!events || !events->IsArray())
    {
        error = "state has no events";
        return false;
    }
    for (const Json::Value &item : events->array)
    {
        Event event;
        event.at = item.Get("at") ? item.Get("at")->Int(0) : 0;

        if (const Json::Value *set = item.Get("set"))
        {
            event.kind = EventKind::Set;
            if (!set->IsObject())
            {
                error = "event set is not an object";
                return false;
            }
            for (const auto &member : set->object)
            {
                const i32 property = PropertyFromString(member.first);
                if (property < 0)
                {
                    error = "unknown property " + member.first;
                    return false;
                }
                event.setMask |= 1u << property;
                ReadOne(member.second, property, event.value[property],
                        event.setArg[property]);
            }
        }
        else if (const Json::Value *tween = item.Get("tween"))
        {
            event.kind = EventKind::Tween;
            if (!tween->IsObject())
            {
                error = "event tween is not an object";
                return false;
            }
            for (const auto &member : tween->object)
            {
                const i32 property = PropertyFromString(member.first);
                if (property < 0)
                {
                    error = "unknown tween property " + member.first;
                    return false;
                }
                event.tweenMask |= 1u << property;
                if (const Json::Value *to = member.second.Get("to"))
                {
                    ReadOne(*to, property, event.value[property], event.tweenArg[property]);
                }
                const Json::Value *duration = member.second.Get("duration");
                event.duration[property] = duration ? (f32)duration->Number(0.0) : 0.0f;
                event.ease[property] =
                    EaseFromString(member.second.Get("ease") ? member.second.Get("ease")->String("") : "");
            }
        }
        else if (const Json::Value *end = item.Get("end"))
        {
            event.kind = EventKind::End;
            const std::string mode = end->String("hold");
            if (mode == "hold_hide")
            {
                event.endMode = 1;
            }
            else if (mode == "exit")
            {
                event.endMode = 2;
            }
            else if (mode == "exit_hide")
            {
                event.endMode = 3;
            }
            else
            {
                event.endMode = 0;
            }
        }
        else if (const Json::Value *wait = item.Get("wait"))
        {
            event.kind = EventKind::Wait;
            event.waitFrames = wait->Int(0);
        }
        else if (const Json::Value *waitInput = item.Get("wait_input"))
        {
            event.kind = EventKind::Wait;
            event.waitFrames = -1;
            event.waitInput = waitInput->String("int2_1") == "int1_1" ? 2 : 1;
        }
        else if (const Json::Value *until = item.Get("until"))
        {
            event.kind = EventKind::WaitUntil;
            event.targetTime = until->Int(0);
        }
        else if (const Json::Value *clock = item.Get("set_clock"))
        {
            event.kind = EventKind::SetClock;
            event.targetTime = clock->Int(0);
        }
        else if (const Json::Value *var = item.Get("var"))
        {
            event.kind = EventKind::Var;
            event.varOp = VarOpFromString(var->Get("op") ? var->Get("op")->String("") : "");
            event.varDst = var->Get("dst") ? var->Get("dst")->Int(0) : 0;
            event.varFloat = var->Get("float") ? var->Get("float")->Bool(false) : false;
            if (const Json::Value *a = var->Get("a"))
            {
                event.varA = ReadRef(*a, 0.0f);
            }
            if (const Json::Value *b = var->Get("b"))
            {
                event.varB = ReadRef(*b, 0.0f);
            }
        }
        else if (const Json::Value *branch = item.Get("branch"))
        {
            event.kind = EventKind::Branch;
            event.branchVar = branch->Get("var") ? branch->Get("var")->Int(0) : 0;
            event.branchCmp = branch->Get("cmp") ? branch->Get("cmp")->Int(0) : 0;
            event.branchValue = branch->Get("value") ? branch->Get("value")->Int(0) : 0;
            event.branchState = branch->Get("state") ? branch->Get("state")->Int(-1) : -1;
            event.branchTime = branch->Get("time") ? branch->Get("time")->Int(0) : 0;
        }
        else if (const Json::Value *choice = item.Get("choice"))
        {
            event.kind = EventKind::Choice;
            const std::string property =
                choice->Get("property") ? choice->Get("property")->String("") : "";
            event.choiceProperty = PropertyFromString(property);
            const Json::Value *values = choice->Get("values");
            if (values && values->IsArray())
            {
                for (i32 i = 0; i < (i32)values->array.size() && i < 8; i++)
                {
                    if (values->array[i].IsArray())
                    {
                        ReadVector(&values->array[i], event.choiceValue[i], 3);
                    }
                    else
                    {
                        event.choiceValue[i][0] = (f32)values->array[i].Number(0.0);
                    }
                    event.choiceCount++;
                }
            }
        }
        else if (const Json::Value *go = item.Get("goto"))
        {
            event.kind = EventKind::Goto;
            event.targetState = go->Get("state") ? go->Get("state")->Int(-1) : -1;
            event.targetTime = go->Get("time") ? go->Get("time")->Int(0) : 0;
        }
        else if (const Json::Value *loop = item.Get("loop"))
        {
            event.kind = EventKind::Loop;
            event.targetState = loop->Get("state") ? loop->Get("state")->Int(-1) : -1;
            event.targetTime = loop->Get("time") ? loop->Get("time")->Int(0) : 0;
            event.loopCount = loop->Get("count") ? loop->Get("count")->Int(1) : 1;
        }
        else
        {
            continue; // a comment-like or future event
        }
        out.events.push_back(event);
    }
    return true;
}

bool ParseClip(const Json::Value &clipValue, Clip &clip, std::string &error)
{
    clip.slot = clipValue.Get("slot") ? clipValue.Get("slot")->Int(0) : 0;
    const Json::Value *states = clipValue.Get("states");
    if (!states || !states->IsArray())
    {
        error = "clip has no states";
        return false;
    }
    for (const Json::Value &stateValue : states->array)
    {
        State state;
        state.at = stateValue.Get("at") ? stateValue.Get("at")->Int(0) : 0;
        if (const Json::Value *ids = stateValue.Get("ids"))
        {
            if (!ids->IsArray())
            {
                error = "state ids is not an array";
                return false;
            }
            for (const Json::Value &id : ids->array)
            {
                state.ids.push_back(id.Int());
            }
        }
        else
        {
            state.ids.push_back(stateValue.Get("id") ? stateValue.Get("id")->Int(0) : 0);
        }
        if (!ParseEvents(stateValue, state, error))
        {
            return false;
        }
        clip.states.push_back(std::move(state));
    }
    return true;
}

bool ParseFile(const std::string &text, File &file, std::string &error)
{
    Json::Value root;
    if (!Json::Parse(text, root, error))
    {
        return false;
    }
    if (root.Get("format") == nullptr || root.Get("format")->String("") != "th07-anm/1")
    {
        error = "unknown animation format";
        return false;
    }
    const Json::Value *entries = root.Get("entries");
    if (!entries || !entries->IsArray())
    {
        error = "no entries";
        return false;
    }
    for (const Json::Value &entryValue : entries->array)
    {
        Entry entry;
        entry.id = entryValue.Get("id") ? entryValue.Get("id")->Int(0) : 0;
        entry.texture = entryValue.Get("texture") ? entryValue.Get("texture")->String("") : "";
        const Json::Value *size = entryValue.Get("size");
        entry.width = size ? FloatAt(size, 0) : 0;
        entry.height = size ? FloatAt(size, 1) : 0;
        entry.format = entryValue.Get("texture_format") ? entryValue.Get("texture_format")->Int(0) : 0;
        if (const Json::Value *sprites = entryValue.Get("sprites"))
        {
            if (!sprites->IsObject())
            {
                error = "sprites is not an object";
                return false;
            }
            for (const auto &member : sprites->object)
            {
                Sprite sprite;
                sprite.id = std::atoi(member.first.c_str());
                const Json::Value &rect = member.second;
                sprite.offsetX = FloatAt(&rect, 0);
                sprite.offsetY = FloatAt(&rect, 1);
                sprite.sizeX = FloatAt(&rect, 2);
                sprite.sizeY = FloatAt(&rect, 3);
                entry.sprites.push_back(sprite);
            }
        }
        if (const Json::Value *clips = entryValue.Get("clips"))
        {
            if (!clips->IsArray())
            {
                error = "clips is not an array";
                return false;
            }
            for (const Json::Value &clipValue : clips->array)
            {
                Clip clip;
                if (!ParseClip(clipValue, clip, error))
                {
                    return false;
                }
                entry.clips.push_back(std::move(clip));
            }
        }
        file.entries.push_back(std::move(entry));
    }
    return true;
}

const File *LoadFile(const char *anmName)
{
    auto found = g_files.find(anmName);
    if (found != g_files.end())
    {
        return &found->second;
    }
    const std::string path = std::string("anm/") + anmName + "/animation.json";
    u32 size = 0;
    u8 *data = AssetStore::Read(path.c_str(), &size);
    if (!data)
    {
        return nullptr;
    }
    std::string text((const char *)data, size);
    free(data);
    File file;
    std::string error;
    if (!ParseFile(text, file, error))
    {
        g_GameErrorContext.Log("アニメ %s: %s\n", anmName, error.c_str());
        return nullptr;
    }
    g_GameErrorContext.Log("anm %s: animation.json (%d entries)\n", anmName,
                           (int)file.entries.size());
    auto inserted = g_files.emplace(anmName, std::move(file));
    return &inserted.first->second;
}

const Entry *FindEntry(const File *file, i32 entryIndex)
{
    if (!file)
    {
        return nullptr;
    }
    for (const Entry &entry : file->entries)
    {
        if (entry.id == entryIndex)
        {
            return &entry;
        }
    }
    return nullptr;
}

struct Running
{
    const File *file = nullptr;
    const Entry *entry = nullptr;
    const Clip *clip = nullptr;
    i32 stateIndex = 0;
    size_t eventIndex = 0;
    i32 waitRemaining = 0;
    std::map<i32, i32> loopCounters;
    bool ended = false;
};

std::map<const AnmVm *, std::unique_ptr<Running>> g_running;

i32 StateIndexForId(const Clip *clip, i32 id)
{
    for (i32 i = 0; i < (i32)clip->states.size(); i++)
    {
        for (i32 stateId : clip->states[i].ids)
        {
            if (stateId == id)
            {
                return i;
            }
        }
    }
    return -1;
}

f32 ReadVariable(AnmVm *vm, const VarRef &ref, bool asFloat)
{
    if (!ref.isVar)
    {
        return ref.value;
    }
    if (asFloat || (ref.id >= ANM_VAR_FLOAT_1 && ref.id <= ANM_VAR_FLOAT_4))
    {
        return vm->GetFloatVarValue((f32)ref.id);
    }
    return (f32)vm->GetVarValue(ref.id);
}

void WriteVariable(AnmVm *vm, i32 id, bool asFloat, f32 value)
{
    if (id >= ANM_VAR_FLOAT_1 && id <= ANM_VAR_FLOAT_4)
    {
        vm->floatVars[id - ANM_VAR_FLOAT_1] = value;
        return;
    }
    if (id >= ANM_VAR_INT1_1 && id <= ANM_VAR_INT1_4)
    {
        vm->intVars1[id - ANM_VAR_INT1_1] = (i32)value;
        return;
    }
    if (id >= ANM_VAR_INT2_1 && id <= ANM_VAR_INT2_2)
    {
        vm->intVars2[id - ANM_VAR_INT2_1] = (i32)value;
    }
}

f32 EventValue(const Event &event, i32 property, i32 component, AnmVm *vm, bool tween)
{
    const VarRef &ref = tween ? event.tweenArg[property][component]
                              : event.setArg[property][component];
    if (ref.isVar)
    {
        return ReadVariable(vm, ref, true);
    }
    return event.value[property][component];
}

void ApplySet(AnmVm *vm, const Event &event)
{
    const u32 mask = event.setMask;
    if (mask & (1u << PROP_SPRITE))
    {
        const i32 sprite =
            (i32)EventValue(event, PROP_SPRITE, 0, vm, false) + g_AnmManager->spriteIndices[vm->anmFileIdx];
        g_AnmManager->SetActiveSprite(vm, sprite);
        vm->visible = 1;
        vm->timeOfLastSpriteSet = vm->currentTimeInScript.GetCurrent();
    }
    if (mask & (1u << PROP_POS))
    {
        if (vm->useOffset)
        {
            vm->offset = ZunVec3(EventValue(event, PROP_POS, 0, vm, false), EventValue(event, PROP_POS, 1, vm, false),
                                 EventValue(event, PROP_POS, 2, vm, false));
        }
        else
        {
            vm->pos = ZunVec3(EventValue(event, PROP_POS, 0, vm, false), EventValue(event, PROP_POS, 1, vm, false),
                              EventValue(event, PROP_POS, 2, vm, false));
        }
    }
    if (mask & (1u << PROP_SCALE))
    {
        vm->scale = MakeFloat2(EventValue(event, PROP_SCALE, 0, vm, false), EventValue(event, PROP_SCALE, 1, vm, false));
        vm->updateScale = 1;
    }
    if (mask & (1u << PROP_ROTATION))
    {
        vm->rotation = ZunVec3(EventValue(event, PROP_ROTATION, 0, vm, false), EventValue(event, PROP_ROTATION, 1, vm, false),
                               EventValue(event, PROP_ROTATION, 2, vm, false));
        vm->updateRotation = 1;
    }
    if (mask & (1u << PROP_ALPHA))
    {
        vm->color.bytes.a = (u8)EventValue(event, PROP_ALPHA, 0, vm, false);
    }
    if (mask & (1u << PROP_COLOR))
    {
        const u32 color = (u32)EventValue(event, PROP_COLOR, 0, vm, false);
        vm->color.color = (vm->color.color & 0xff000000) | (color & 0xffffff);
    }
    if (mask & (1u << PROP_BLEND))
    {
        vm->blendMode = (u32)EventValue(event, PROP_BLEND, 0, vm, false);
    }
    if (mask & (1u << PROP_ZWRITE))
    {
        vm->zWriteDisable = (u32)EventValue(event, PROP_ZWRITE, 0, vm, false);
    }
    if (mask & (1u << PROP_CAMERA))
    {
        vm->cameraMode = (u32)EventValue(event, PROP_CAMERA, 0, vm, false);
    }
    if (mask & (1u << PROP_USE_OFFSET))
    {
        vm->useOffset = (u32)EventValue(event, PROP_USE_OFFSET, 0, vm, false);
    }
    if (mask & (1u << PROP_ANCHOR))
    {
        vm->anchor = (u32)EventValue(event, PROP_ANCHOR, 0, vm, false);
    }
    if (mask & (1u << PROP_VISIBLE))
    {
        vm->visible = (u32)EventValue(event, PROP_VISIBLE, 0, vm, false);
    }
    if (mask & (1u << PROP_AUTOROTATE))
    {
        vm->autoRotate = (i16)EventValue(event, PROP_AUTOROTATE, 0, vm, false);
    }
    if (mask & (1u << PROP_UV_POS))
    {
        vm->uvScrollPos = MakeFloat2(EventValue(event, PROP_UV_POS, 0, vm, false), EventValue(event, PROP_UV_POS, 1, vm, false));
    }
    if (mask & (1u << PROP_UV_VEL))
    {
        vm->uvScrollVel = MakeFloat2(EventValue(event, PROP_UV_VEL, 0, vm, false), EventValue(event, PROP_UV_VEL, 1, vm, false));
    }
    if (mask & (1u << PROP_ANGLE_VEL))
    {
        vm->angleVel = ZunVec3(EventValue(event, PROP_ANGLE_VEL, 0, vm, false), EventValue(event, PROP_ANGLE_VEL, 1, vm, false),
                               EventValue(event, PROP_ANGLE_VEL, 2, vm, false));
        vm->updateRotation = 1;
    }
    if (mask & (1u << PROP_SCALE_VEL))
    {
        vm->scaleGrowth = MakeFloat2(EventValue(event, PROP_SCALE_VEL, 0, vm, false), EventValue(event, PROP_SCALE_VEL, 1, vm, false));
    }
    if (mask & (1u << PROP_FLIP_X))
    {
        vm->flip ^= 1;
        vm->scale.x *= -1.0f;
        vm->updateScale = 1;
    }
    if (mask & (1u << PROP_FLIP_Y))
    {
        vm->flip ^= 2;
        vm->scale.y *= -1.0f;
        vm->updateScale = 1;
    }
    if (mask & (1u << PROP_UV_DELTA_X))
    {
        vm->uvScrollPos.x += EventValue(event, PROP_UV_DELTA_X, 0, vm, false);
        if (vm->uvScrollPos.x >= 1.0f)
        {
            vm->uvScrollPos.x -= 1.0f;
        }
        else if (vm->uvScrollPos.x < 0.0f)
        {
            vm->uvScrollPos.x += 1.0f;
        }
    }
    if (mask & (1u << PROP_UV_DELTA_Y))
    {
        vm->uvScrollPos.y += EventValue(event, PROP_UV_DELTA_Y, 0, vm, false);
        if (vm->uvScrollPos.y >= 1.0f)
        {
            vm->uvScrollPos.y -= 1.0f;
        }
        else if (vm->uvScrollPos.y < 0.0f)
        {
            vm->uvScrollPos.y += 1.0f;
        }
    }
    if (mask & (1u << PROP_UV_VEL_X))
    {
        vm->uvScrollVel.x = EventValue(event, PROP_UV_VEL_X, 0, vm, false);
    }
    if (mask & (1u << PROP_UV_VEL_Y))
    {
        vm->uvScrollVel.y = EventValue(event, PROP_UV_VEL_Y, 0, vm, false);
    }
}

void StartTween(AnmVm *vm, i32 property, const Event &event)
{
    const i32 duration = (i32)event.duration[property];
    switch (property)
    {
    case PROP_POS:
        vm->interpStartTimes[0] = 0;
        vm->interpEndTimes[0] = duration;
        vm->easeModes[0] = (u8)event.ease[property];
        vm->posInterpInitial = vm->useOffset ? vm->offset : vm->pos;
        vm->posInterpFinal = ZunVec3(EventValue(event, PROP_POS, 0, vm, true), EventValue(event, PROP_POS, 1, vm, true),
                                     EventValue(event, PROP_POS, 2, vm, true));
        break;
    case PROP_COLOR:
        vm->interpStartTimes[1] = 0;
        vm->interpEndTimes[1] = duration;
        vm->easeModes[1] = (u8)event.ease[property];
        vm->colorInterpInitialColor.bytes.r = vm->color.bytes.r;
        vm->colorInterpInitialColor.bytes.g = vm->color.bytes.g;
        vm->colorInterpInitialColor.bytes.b = vm->color.bytes.b;
        vm->colorInterpFinalColor.bytes.r = (u8)((u32)EventValue(event, PROP_COLOR, 0, vm, true) >> 16);
        vm->colorInterpFinalColor.bytes.g = (u8)((u32)EventValue(event, PROP_COLOR, 0, vm, true) >> 8);
        vm->colorInterpFinalColor.bytes.b = (u8)((u32)EventValue(event, PROP_COLOR, 0, vm, true));
        break;
    case PROP_ALPHA:
        vm->interpStartTimes[2] = 0;
        vm->interpEndTimes[2] = duration;
        vm->easeModes[2] = (u8)event.ease[property];
        vm->colorInterpInitialColor.bytes.a = vm->color.bytes.a;
        vm->colorInterpFinalColor.bytes.a = (u8)EventValue(event, PROP_ALPHA, 0, vm, true);
        break;
    case PROP_ROTATION:
        vm->interpStartTimes[3] = 0;
        vm->interpEndTimes[3] = duration;
        vm->easeModes[3] = (u8)event.ease[property];
        vm->rotateInterpInitial = vm->rotation;
        vm->rotateInterpFinal = ZunVec3(EventValue(event, PROP_ROTATION, 0, vm, true),
                                        EventValue(event, PROP_ROTATION, 1, vm, true),
                                        EventValue(event, PROP_ROTATION, 2, vm, true));
        vm->updateRotation = 1;
        break;
    case PROP_SCALE:
        vm->interpStartTimes[4] = 0;
        vm->interpEndTimes[4] = duration;
        vm->easeModes[4] = (u8)event.ease[property];
        vm->scaleInterpInitial = vm->scale;
        vm->scaleInterpFinal = MakeFloat2(EventValue(event, PROP_SCALE, 0, vm, true), EventValue(event, PROP_SCALE, 1, vm, true));
        vm->updateScale = 1;
        break;
    default:
        break;
    }
}

} // namespace

int Count(const char *anmName)
{
    const File *file = LoadFile(anmName);
    return file ? (int)file->entries.size() : 0;
}

bool LoadEntry(const char *anmName, i32 entryIndex, EntryDesc &out, std::string &error)
{
    const File *file = LoadFile(anmName);
    const Entry *entry = FindEntry(file, entryIndex);
    if (!entry)
    {
        error = std::string("no modern entry in ") + anmName;
        return false;
    }
    out.texture = entry->texture;
    out.width = entry->width;
    out.height = entry->height;
    out.format = entry->format;
    for (const Sprite &sprite : entry->sprites)
    {
        Sprite converted;
        converted.id = sprite.id;
        converted.offsetX = sprite.offsetX;
        converted.offsetY = sprite.offsetY;
        converted.sizeX = sprite.sizeX;
        converted.sizeY = sprite.sizeY;
        out.sprites.push_back(converted);
    }
    for (const Clip &clip : entry->clips)
    {
        ScriptSlot script;
        script.index = clip.slot;
        out.scripts.push_back(script);
    }
    return true;
}

bool Start(AnmVm *vm, const char *anmName, i32 entryIndex, i32 streamIndex)
{
    const File *file = LoadFile(anmName);
    const Entry *entry = FindEntry(file, entryIndex);
    if (!entry || streamIndex < 0 || streamIndex >= (i32)entry->clips.size())
    {
        return false;
    }
    auto running = std::make_unique<Running>();
    running->file = file;
    running->entry = entry;
    running->clip = &entry->clips[streamIndex];
    running->stateIndex = 0;
    running->eventIndex = 0;
    running->ended = false;
    running->waitRemaining = 0;
    vm->isStopped = 0;
    vm->currentTimeInScript = 0;
    g_running[vm] = std::move(running);
    return true;
}

bool Active(const AnmVm *vm)
{
    return g_running.find(vm) != g_running.end();
}

void Release(AnmVm *vm)
{
    g_running.erase(vm);
}

bool Run(AnmVm *vm)
{
    auto found = g_running.find(vm);
    if (found == g_running.end())
    {
        return true;
    }
    Running &running = *found->second;
    const Clip *clip = running.clip;

    if (vm->pendingInterrupt != 0)
    {
        const i32 wanted = vm->pendingInterrupt;
        vm->pendingInterrupt = 0;
        i32 state = StateIndexForId(clip, wanted);
        if (state < 0)
        {
            state = StateIndexForId(clip, -1);
        }
        if (state < 0)
        {
            return false;
        }
        running.stateIndex = state;
        running.eventIndex = 0;
        running.waitRemaining = 0;
        vm->currentTimeInScript = clip->states[state].at;
        vm->isStopped = 0;
        vm->visible = 1;
    }

    if (running.waitRemaining > 0)
    {
        running.waitRemaining--;
        if (running.waitRemaining > 0)
        {
            vm->currentTimeInScript--;
            return false;
        }
    }
    if (vm->isStopped != 0)
    {
        return false;
    }

    for (i32 step = 0; step < 256; step++)
    {
        if (running.stateIndex < 0 || running.stateIndex >= (i32)clip->states.size())
        {
            Release(vm);
            vm->currentInstruction = NULL;
            return true;
        }
        const State &state = clip->states[running.stateIndex];
        if (running.eventIndex >= state.events.size())
        {
            Release(vm);
            vm->currentInstruction = NULL;
            return true;
        }
        const Event &event = state.events[running.eventIndex];
        if (event.at > vm->currentTimeInScript.GetCurrent())
        {
            return false;
        }

        switch (event.kind)
        {
        case EventKind::Set:
            running.eventIndex++;
            ApplySet(vm, event);
            break;
        case EventKind::Tween:
            running.eventIndex++;
            for (i32 property = 0; property < PROP_COUNT; property++)
            {
                if (event.tweenMask & (1u << property))
                {
                    StartTween(vm, property, event);
                }
            }
            break;
        case EventKind::Wait:
            // The retired Lua path resumed past WAIT on the next frame instead of
            // honoring its argument as a frame count; the observed cadence is two frames.
            running.waitRemaining = 2;
            running.eventIndex++;
            if (running.waitRemaining > 0)
            {
                vm->currentTimeInScript--;
                return false;
            }
            break;
        case EventKind::WaitUntil:
            if (vm->currentTimeInScript.GetCurrent() < event.targetTime)
            {
                return false;
            }
            running.eventIndex++;
            break;
        case EventKind::SetClock:
            vm->currentTimeInScript = event.targetTime;
            running.eventIndex++;
            break;
        case EventKind::Var:
        {
            f32 a = ReadVariable(vm, event.varA, event.varFloat);
            f32 b = ReadVariable(vm, event.varB, event.varFloat);
            f32 result = a;
            switch (event.varOp)
            {
            case 1: result = a; break;
            case 2: result = a + b; break;
            case 3: result = a - b; break;
            case 4: result = a * b; break;
            case 5: result = b != 0.0f ? a / b : 0.0f; break;
            case 6: result = b != 0.0f ? fmodf(a, b) : 0.0f; break;
            case 7: result = event.varFloat ? g_Rng.GetRandomFloatInRange(b)
                                            : (f32)g_Rng.GetRandomU32InRange((u32)b);
                break;
            case 8: result = (f32)g_Rng.GetRandomU32InRange((u32)b); break;
            case 9: result = sinf(a); break;
            case 10: result = cosf(a); break;
            case 11: result = tanf(a); break;
            case 12: result = acosf(a); break;
            case 13: result = atanf(a); break;
            case 14: result = utils::AddNormalizeAngle(a, 0.0f); break;
            default: break;
            }
            WriteVariable(vm, event.varDst, event.varFloat, result);
            running.eventIndex++;
            break;
        }
        case EventKind::Branch:
        {
            const i32 value = vm->GetVarValue(event.branchVar);
            bool take = false;
            switch (event.branchCmp)
            {
            case 0: take = value == event.branchValue; break;
            case 1: take = value != event.branchValue; break;
            case 2: take = value < event.branchValue; break;
            case 3: take = value <= event.branchValue; break;
            case 4: take = value > event.branchValue; break;
            case 5: take = value >= event.branchValue; break;
            default: break;
            }
            if (take && event.branchState >= 0 &&
                event.branchState < (i32)clip->states.size())
            {
                running.stateIndex = event.branchState;
                running.eventIndex = 0;
                vm->currentTimeInScript = event.branchTime;
            }
            else
            {
                running.eventIndex++;
            }
            break;
        }
        case EventKind::Choice:
        {
            running.eventIndex++;
            if (event.choiceCount <= 0)
            {
                break;
            }
            const u32 choice = g_Rng.GetRandomU32InRange((u32)event.choiceCount);
            if (event.choiceProperty == PROP_SPRITE)
            {
                const i32 sprite = (i32)event.choiceValue[choice][0] +
                                   g_AnmManager->spriteIndices[vm->anmFileIdx];
                g_AnmManager->SetActiveSprite(vm, sprite);
                vm->visible = 1;
                vm->timeOfLastSpriteSet = vm->currentTimeInScript.GetCurrent();
            }
            else if (event.choiceProperty == PROP_ANGLE_VEL)
            {
                vm->angleVel = ZunVec3(event.choiceValue[choice][0],
                                       event.choiceValue[choice][1],
                                       event.choiceValue[choice][2]);
                vm->updateRotation = 1;
            }
            break;
        }
        case EventKind::End:
            running.eventIndex++;
            if (event.endMode == 0 || event.endMode == 1)
            {
                if (event.endMode == 1)
                {
                    vm->visible = 0;
                }
                vm->isStopped = 1;
                vm->currentTimeInScript--;
                return false;
            }
            if (event.endMode == 3)
            {
                vm->visible = 0;
            }
            Release(vm);
            vm->currentInstruction = NULL;
            return true;
        case EventKind::Goto:
        {
            running.eventIndex++;
            const i32 target = event.targetState;
            if (target < 0)
            {
                return false;
            }
            running.stateIndex = target;
            running.eventIndex = 0;
            vm->currentTimeInScript = event.targetTime;
            break;
        }
        case EventKind::Loop:
        {
            running.eventIndex++;
            i32 &counter = running.loopCounters[event.targetState];
            if (counter == 0)
            {
                counter = event.loopCount;
            }
            counter--;
            if (counter > 0)
            {
                const i32 target = event.targetState;
                if (target < 0)
                {
                    return false;
                }
                running.stateIndex = target;
                running.eventIndex = 0;
                vm->currentTimeInScript = event.targetTime;
            }
            break;
        }
        }
    }
    return false;
}
} // namespace AnmModern
