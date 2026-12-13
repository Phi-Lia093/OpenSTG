#include "game/StdModern.hpp"

#include "core/GameErrorContext.hpp"
#include "data/AssetStore.hpp"
#include "data/Json.hpp"
#include "game/Stage.hpp"

#include <algorithm>
#include <cstdlib>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

namespace StdModern
{
namespace
{
constexpr size_t HEADER_SIZE = 0x490;
constexpr size_t OBJECT_SIZE = 0x38;
constexpr size_t QUAD_SIZE = 0x1c;
constexpr size_t INSTANCE_SIZE = 0x10;
constexpr size_t INSTR_SIZE = 0x14;

enum class ArgKind
{
    None,
    Vec3,
    Fog,
    Int,
    IntInt,
    Float,
    Color,
};

struct OpDef
{
    const char *name;
    ArgKind kind;
};

// Must stay in sync with StdOpcode in Stage.hpp and tools/convert_std.py.
const OpDef kOps[] = {
    {"camera_pos_key", ArgKind::Vec3},
    {"fog", ArgKind::Fog},
    {"fog_interp", ArgKind::Int},
    {"halt", ArgKind::None},
    {"jump", ArgKind::IntInt},
    {"camera_pos", ArgKind::Vec3},
    {"camera_pos_interp", ArgKind::IntInt},
    {"camera_look_at", ArgKind::Vec3},
    {"camera_look_at_interp", ArgKind::IntInt},
    {"camera_up", ArgKind::Vec3},
    {"camera_up_interp", ArgKind::IntInt},
    {"camera_fov", ArgKind::Float},
    {"camera_fov_interp", ArgKind::IntInt},
    {"color", ArgKind::Color},
    {"camera_pos_interp_start", ArgKind::Vec3},
    {"camera_pos_interp_end", ArgKind::Vec3},
    {"camera_pos_interp_tan_start", ArgKind::Vec3},
    {"camera_pos_interp_tan_end", ArgKind::Vec3},
    {"camera_pos_interp_bezier", ArgKind::Int},
    {"camera_look_at_interp_start", ArgKind::Vec3},
    {"camera_look_at_interp_end", ArgKind::Vec3},
    {"camera_look_at_interp_tan_start", ArgKind::Vec3},
    {"camera_look_at_interp_tan_end", ArgKind::Vec3},
    {"camera_look_at_interp_bezier", ArgKind::Int},
    {"camera_up_interp_start", ArgKind::Vec3},
    {"camera_up_interp_end", ArgKind::Vec3},
    {"camera_up_interp_tan_start", ArgKind::Vec3},
    {"camera_up_interp_tan_end", ArgKind::Vec3},
    {"camera_up_interp_bezier", ArgKind::Int},
    {"bg_script1", ArgKind::Int},
    {"bg_script2", ArgKind::Int},
    // The original data contains opcode 31, which the interpreter does not act on. Keep it
    // as a no-op instruction so instruction indices and the stage wait scan stay exact.
    {"unknown_31", ArgKind::Int},
};

const OpDef *FindOp(const std::string &name)
{
    for (const OpDef &op : kOps)
    {
        if (name == op.name)
        {
            return &op;
        }
    }
    return nullptr;
}

f32 NumberAt(const Json::Value &value, i32 index, f32 fallback = 0.0f)
{
    if (!value.IsArray() || index < 0 || index >= (i32)value.array.size())
    {
        return fallback;
    }
    return (f32)value.array[index].Number(fallback);
}

i32 IntAt(const Json::Value &value, i32 index, i32 fallback = 0)
{
    if (!value.IsArray() || index < 0 || index >= (i32)value.array.size())
    {
        return fallback;
    }
    return value.array[index].Int(fallback);
}

u32 UIntAt(const Json::Value &value, i32 index, u32 fallback = 0)
{
    if (!value.IsArray() || index < 0 || index >= (i32)value.array.size())
    {
        return fallback;
    }
    const double number = value.array[index].Number((double)fallback);
    if (number < 0.0)
    {
        return fallback;
    }
    return (u32)number;
}

void StoreU16(std::vector<u8> &out, size_t offset, u16 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void StoreI16(std::vector<u8> &out, size_t offset, i16 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void StoreI32(std::vector<u8> &out, size_t offset, i32 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void StoreU32(std::vector<u8> &out, size_t offset, u32 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void StoreF32(std::vector<u8> &out, size_t offset, f32 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}

void StoreName(std::vector<u8> &out, size_t offset, const std::string &name)
{
    const size_t length = std::min(name.size(), (size_t)127);
    memcpy(out.data() + offset, name.data(), length);
    out[offset + length] = '\0';
}

void StoreQuad(std::vector<u8> &out, size_t offset, const Json::Value &quad)
{
    const i32 type = quad.Get("type") ? quad.Get("type")->Int(0) : 0;
    const i32 anmScript = quad.Get("anm_script") ? quad.Get("anm_script")->Int(0) : 0;
    const Json::Value *pos = quad.Get("pos");
    const Json::Value *size = quad.Get("size");
    StoreI16(out, offset + 0, (i16)type);
    StoreI16(out, offset + 2, (i16)QUAD_SIZE);
    StoreI16(out, offset + 4, (i16)anmScript);
    StoreI16(out, offset + 6, 0); // vmIndex is assigned by Stage::LoadStageData
    StoreF32(out, offset + 8, pos ? NumberAt(*pos, 0) : 0.0f);
    StoreF32(out, offset + 12, pos ? NumberAt(*pos, 1) : 0.0f);
    StoreF32(out, offset + 16, pos ? NumberAt(*pos, 2) : 0.0f);
    StoreF32(out, offset + 20, size ? NumberAt(*size, 0) : 0.0f);
    StoreF32(out, offset + 24, size ? NumberAt(*size, 1) : 0.0f);
}

bool Build(const std::string &text, std::vector<u8> &out, std::string &error)
{
    Json::Value root;
    if (!Json::Parse(text, root, error))
    {
        return false;
    }
    if (!root.Get("format") || root.Get("format")->String("") != "th07-std/1")
    {
        error = "unknown stage format";
        return false;
    }
    const Json::Value *objects = root.Get("objects");
    const Json::Value *instances = root.Get("instances");
    const Json::Value *script = root.Get("script");
    if (!objects || !objects->IsArray() || !instances || !instances->IsArray() || !script ||
        !script->IsArray())
    {
        error = "std needs objects, instances and script arrays";
        return false;
    }
    if (objects->array.size() > 0x7fff || script->array.size() > 0x7fff)
    {
        error = "too many std objects or script instructions";
        return false;
    }

    i32 quadCount = 0;
    for (const Json::Value &object : objects->array)
    {
        const Json::Value *quads = object.Get("quads");
        if (!quads || !quads->IsArray())
        {
            error = "object has no quads array";
            return false;
        }
        for (const Json::Value &quad : quads->array)
        {
            const i32 type = quad.Get("type") ? quad.Get("type")->Int(0) : 0;
            if (type < 0)
            {
                error = "quad type must be >= 0";
                return false;
            }
            quadCount++;
        }
    }
    if (quadCount > 0x7fff)
    {
        error = "too many std quads";
        return false;
    }

    out.assign(HEADER_SIZE, 0);
    const size_t offsetsBase = HEADER_SIZE;
    out.resize(HEADER_SIZE + 4 * objects->array.size(), 0);

    std::vector<u32> objectOffsets;
    for (const Json::Value &object : objects->array)
    {
        const size_t start = out.size();
        const Json::Value *quads = object.Get("quads");
        out.resize(start + 0x1c + quads->array.size() * QUAD_SIZE + 4, 0);

        const i32 id = object.Get("id") ? object.Get("id")->Int(0) : 0;
        const i32 zLevel = object.Get("z_level") ? object.Get("z_level")->Int(0) : 0;
        const i32 flags = object.Get("flags") ? object.Get("flags")->Int(0) : 0;
        const Json::Value *pos = object.Get("pos");
        const Json::Value *size = object.Get("size");
        StoreU16(out, start + 0, (u16)id);
        out[start + 2] = (u8)(i8)zLevel;
        out[start + 3] = (u8)(i8)flags;
        StoreF32(out, start + 4, pos ? NumberAt(*pos, 0) : 0.0f);
        StoreF32(out, start + 8, pos ? NumberAt(*pos, 1) : 0.0f);
        StoreF32(out, start + 12, pos ? NumberAt(*pos, 2) : 0.0f);
        StoreF32(out, start + 16, size ? NumberAt(*size, 0) : 0.0f);
        StoreF32(out, start + 20, size ? NumberAt(*size, 1) : 0.0f);
        StoreF32(out, start + 24, size ? NumberAt(*size, 2) : 0.0f);

        i32 quadIndex = 0;
        for (const Json::Value &quad : quads->array)
        {
            StoreQuad(out, start + 0x1c + quadIndex * QUAD_SIZE, quad);
            quadIndex++;
        }
        const size_t terminator = start + 0x1c + quadIndex * QUAD_SIZE;
        StoreI16(out, terminator, (i16)-1);
        StoreI16(out, terminator + 2, 4);
        objectOffsets.push_back((u32)start);
    }

    const u32 facesOffset = (u32)out.size();
    for (const Json::Value &instance : instances->array)
    {
        const size_t start = out.size();
        out.resize(start + INSTANCE_SIZE, 0);
        const i32 object = instance.Get("object") ? instance.Get("object")->Int(0) : 0;
        const i32 field = instance.Get("field") ? instance.Get("field")->Int(0) : 0;
        const Json::Value *pos = instance.Get("pos");
        StoreI16(out, start + 0, (i16)object);
        StoreI16(out, start + 2, (i16)field);
        StoreF32(out, start + 4, pos ? NumberAt(*pos, 0) : 0.0f);
        StoreF32(out, start + 8, pos ? NumberAt(*pos, 1) : 0.0f);
        StoreF32(out, start + 12, pos ? NumberAt(*pos, 2) : 0.0f);
    }
    {
        const size_t start = out.size();
        out.resize(start + INSTANCE_SIZE, 0);
        StoreI16(out, start, (i16)-1);
    }

    const u32 scriptOffset = (u32)out.size();
    for (const Json::Value &instruction : script->array)
    {
        const size_t start = out.size();
        out.resize(start + INSTR_SIZE, 0);
        const i32 frame = instruction.Get("frame") ? instruction.Get("frame")->Int(0) : 0;
        const std::string opName =
            instruction.Get("op") ? instruction.Get("op")->String("") : "";
        const OpDef *op = FindOp(opName);
        if (!op)
        {
            error = "unknown std op " + opName;
            return false;
        }
        const Json::Value *args = instruction.Get("args");
        const i32 opcode = (i32)(op - kOps);
        StoreI32(out, start + 0, frame);
        StoreI16(out, start + 4, (i16)opcode);
        StoreI16(out, start + 6, 12);
        AnyArg arg0 = {};
        AnyArg arg1 = {};
        AnyArg arg2 = {};
        switch (op->kind)
        {
        case ArgKind::Vec3:
            arg0.f = args ? NumberAt(*args, 0) : 0.0f;
            arg1.f = args ? NumberAt(*args, 1) : 0.0f;
            arg2.f = args ? NumberAt(*args, 2) : 0.0f;
            break;
        case ArgKind::Fog:
            arg0.u = args ? UIntAt(*args, 0) : 0;
            arg1.f = args ? NumberAt(*args, 1) : 0.0f;
            arg2.f = args ? NumberAt(*args, 2) : 0.0f;
            break;
        case ArgKind::IntInt:
            arg0.i = args ? IntAt(*args, 0) : 0;
            arg1.i = args ? IntAt(*args, 1) : 0;
            break;
        case ArgKind::Int:
            arg0.i = args ? IntAt(*args, 0) : 0;
            break;
        case ArgKind::Float:
            arg0.f = args ? NumberAt(*args, 0) : 0.0f;
            break;
        case ArgKind::Color:
            arg0.u = args ? UIntAt(*args, 0) : 0;
            break;
        case ArgKind::None:
            break;
        }
        memcpy(out.data() + start + 8, &arg0, sizeof(arg0));
        memcpy(out.data() + start + 12, &arg1, sizeof(arg1));
        memcpy(out.data() + start + 16, &arg2, sizeof(arg2));
    }
    {
        const size_t start = out.size();
        out.resize(start + INSTR_SIZE, 0);
        StoreI32(out, start, -1);
        // The original files carry a second, unreachable sentinel instruction after the
        // first one; keep the layout size/length identical for old-data comparisons.
        const size_t trailing = out.size();
        out.resize(trailing + INSTR_SIZE, 0);
        StoreI32(out, trailing, -1);
        StoreI16(out, trailing + 4, (i16)-1);
        StoreI16(out, trailing + 6, (i16)-1);
    }

    StdRawHeader header = {};
    header.objectsCount = (i16)objects->array.size();
    header.quadCount = (i16)quadCount;
    header.facesOffset = facesOffset;
    header.scriptOffset = scriptOffset;
    header.unused_c = 0;
    memcpy(out.data(), &header, sizeof(header));
    const Json::Value *bgm = root.Get("bgm");
    for (i32 i = 0; i < 4; i++)
    {
        if (bgm && bgm->IsArray() && i < (i32)bgm->array.size())
        {
            const Json::Value &slot = bgm->array[i];
            if (const Json::Value *path = slot.Get("path"))
            {
                StoreName(out, 656 + 128 * i, path->String(""));
            }
        }
    }
    for (size_t i = 0; i < objectOffsets.size(); i++)
    {
        StoreU32(out, offsetsBase + i * 4, objectOffsets[i]);
    }
    return true;
}
} // namespace

bool Load(const char *stdPath, u8 **outData, u32 *outSize, std::string &error)
{
    std::string name = stdPath ? stdPath : "";
    const size_t slash = name.find_last_of("/\\");
    if (slash != std::string::npos)
    {
        name = name.substr(slash + 1);
    }
    const size_t dot = name.find_last_of('.');
    if (dot != std::string::npos)
    {
        name = name.substr(0, dot);
    }
    const std::string path = "std/" + name + ".json";
    u32 size = 0;
    u8 *data = AssetStore::Read(path.c_str(), &size);
    if (!data)
    {
        error = "missing " + path;
        return false;
    }
    std::string text((const char *)data, size);
    free(data);
    std::vector<u8> blob;
    if (!Build(text, blob, error))
    {
        error = name + ": " + error;
        return false;
    }
    u8 *result = (u8 *)malloc(blob.size());
    if (!result)
    {
        error = "out of memory";
        return false;
    }
    memcpy(result, blob.data(), blob.size());
    *outData = result;
    *outSize = (u32)blob.size();
    return true;
}
} // namespace StdModern
