#include "ui/MsgModern.hpp"

#include "data/AssetStore.hpp"
#include "data/Json.hpp"
#include "core/Localization.hpp"

#include <cstdlib>
#include <algorithm>
#include <cstring>
#include <string>
#include <vector>

namespace MsgModern
{
namespace
{
struct OpDef
{
    const char *name;
    u8 opcode;
};

const OpDef kOps[] = {
    {"delete", 0},
    {"show_portrait", 1},
    {"change_face", 2},
    {"dialogue", 3},
    {"pause", 4},
    {"switch", 5},
    {"appear_enemy", 6},
    {"music", 7},
    {"text_introduce", 8},
    {"stage_results", 9},
    {"freeze", 10},
    {"next_level", 11},
    {"fadeout_music", 12},
    {"allow_skip", 13},
    {"fade_in_effect", 14},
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

void WriteU16(std::vector<u8> &out, size_t offset, u16 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void WriteI16(std::vector<u8> &out, size_t offset, i16 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}
void WriteI32(std::vector<u8> &out, size_t offset, i32 value)
{
    memcpy(out.data() + offset, &value, sizeof(value));
}

i32 Int(const Json::Value &value, const char *key, i32 fallback = 0)
{
    const Json::Value *member = value.Get(key);
    return member ? member->Int(fallback) : fallback;
}

bool Build(const std::string &text, std::vector<u8> &out, std::string &error)
{
    Json::Value root;
    if (!Json::Parse(text, root, error))
    {
        return false;
    }
    if (!root.Get("format") || root.Get("format")->String("") != "th07-msg/1")
    {
        error = "unknown message format";
        return false;
    }
    const Json::Value *messages = root.Get("messages");
    if (!messages || !messages->IsArray() || messages->array.empty())
    {
        error = "msg needs non-empty messages array";
        return false;
    }
    if (messages->array.size() > 0x7fffffff)
    {
        error = "too many messages";
        return false;
    }

    out.assign(4 + 4 * messages->array.size(), 0);
    WriteI32(out, 0, (i32)messages->array.size());
    size_t offsetsBase = 4;
    for (size_t msgIndex = 0; msgIndex < messages->array.size(); msgIndex++)
    {
        const Json::Value &message = messages->array[msgIndex];
        const Json::Value *instructions = message.Get("instructions");
        if (!instructions || !instructions->IsArray())
        {
            error = "message has no instructions";
            return false;
        }
        const size_t messageOffset = out.size();
        if (messageOffset > 0xffffffffu)
        {
            error = "msg file too large";
            return false;
        }
        memcpy(out.data() + offsetsBase + msgIndex * 4, &messageOffset, sizeof(u32));
        for (const Json::Value &instruction : instructions->array)
        {
            const std::string opName =
                instruction.Get("op") ? instruction.Get("op")->String("") : "";
            const OpDef *op = FindOp(opName);
            if (!op)
            {
                error = "unknown msg op " + opName;
                return false;
            }
            const i32 originalArgSize = Int(instruction, "arg_size", 0);
            if (originalArgSize < 0 || originalArgSize > 255)
            {
                error = "bad msg arg_size";
                return false;
            }
            std::string dialogueText;
            i32 argSize = originalArgSize;
            if (op->opcode == 3 || op->opcode == 8)
            {
                dialogueText = instruction.Get("text") ? instruction.Get("text")->String("") : "";
                argSize = (i32)std::max((size_t)originalArgSize, dialogueText.size() + 4);
                if (argSize > 255)
                {
                    error = "dialogue text is too long";
                    return false;
                }
            }
            const size_t start = out.size();
            out.resize(start + 4 + argSize, 0);
            WriteU16(out, start, (u16)Int(instruction, "time", 0));
            out[start + 2] = op->opcode;
            out[start + 3] = (u8)argSize;

            switch (op->opcode)
            {
            case 1:
            case 2:
                WriteI16(out, start + 4, (i16)Int(instruction, "portrait", 0));
                WriteI16(out, start + 6, (i16)Int(instruction, "script", 0));
                break;
            case 3:
            case 8:
            {
                if (argSize < 4)
                {
                    error = "dialogue arg_size < 4";
                    return false;
                }
                WriteI16(out, start + 4, (i16)Int(instruction, "color", 0));
                WriteI16(out, start + 6, (i16)Int(instruction, "line", 0));
                memcpy(out.data() + start + 8, dialogueText.data(), dialogueText.size());
                break;
            }
            case 4:
                WriteI32(out, start + 4, Int(instruction, "duration", 0));
                break;
            case 5:
                WriteI16(out, start + 4, (i16)Int(instruction, "unk", 0));
                out[start + 6] = (u8)Int(instruction, "interrupt", 0);
                break;
            case 7:
                WriteI32(out, start + 4, Int(instruction, "music", 0));
                break;
            case 9:
                WriteI32(out, start + 4, Int(instruction, "value", 0));
                break;
            case 13:
                out[start + 4] = (u8)Int(instruction, "allow", 0);
                break;
            default:
                break;
            }
        }
    }
    return true;
}
} // namespace

bool Load(const char *path, u8 **outData, u32 *outSize, std::string &error)
{
    std::string name = path ? path : "";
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
    const std::string assetPath = Loc::Asset(("msg/" + name + ".json").c_str());
    u32 size = 0;
    u8 *data = AssetStore::Read(assetPath.c_str(), &size);
    if (!data)
    {
        error = "missing " + assetPath;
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
} // namespace MsgModern
