#include "ui/EndModern.hpp"

#include "data/AssetStore.hpp"
#include "data/Json.hpp"
#include "core/Localization.hpp"

#include <cstdlib>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

namespace EndModern
{
namespace
{
i32 Int(const Json::Value &value, const char *key, i32 fallback = 0)
{
    const Json::Value *member = value.Get(key);
    return member ? member->Int(fallback) : fallback;
}

std::string String(const Json::Value &value, const char *key)
{
    const Json::Value *member = value.Get(key);
    return member ? member->String("") : "";
}

void AppendNumber(std::string &out, i32 value)
{
    char buffer[16];
    snprintf(buffer, sizeof(buffer), "%d", value);
    out += buffer;
}

void AppendCommand(std::string &out, char command)
{
    out.push_back('@');
    out.push_back(command);
}

bool Build(const std::string &text, std::string &out, std::string &error)
{
    Json::Value root;
    if (!Json::Parse(text, root, error))
    {
        return false;
    }
    if (!root.Get("format") || root.Get("format")->String("") != "th07-end/1")
    {
        error = "unknown ending format";
        return false;
    }
    const Json::Value *events = root.Get("events");
    if (!events || !events->IsArray())
    {
        error = "end needs events array";
        return false;
    }
    for (const Json::Value &event : events->array)
    {
        const std::string op = event.Get("op") ? event.Get("op")->String("") : "";
        if (op == "music" || op == "background" || op == "load")
        {
            const char command = op == "music" ? 'm' : (op == "background" ? 'b' : 'F');
            AppendCommand(out, command);
            out += String(event, "path");
            out += '\0';
            out += '\n';
        }
        else if (op == "delays")
        {
            AppendCommand(out, 's');
            AppendNumber(out, Int(event, "line_delay"));
            out += '\0';
            AppendNumber(out, Int(event, "top_delay"));
            out += '\0';
            out += '\n';
        }
        else if (op == "scroll")
        {
            AppendCommand(out, 'V');
            AppendNumber(out, Int(event, "distance"));
            out += '\0';
            AppendNumber(out, Int(event, "duration"));
            out += '\0';
            out += '\n';
        }
        else if (op == "background_y")
        {
            AppendCommand(out, 'v');
            AppendNumber(out, Int(event, "value"));
            out += '\0';
            out += '\n';
        }
        else if (op == "music_fade")
        {
            AppendCommand(out, 'M');
            AppendNumber(out, Int(event, "value"));
            out += '\0';
            out += '\n';
        }
        else if (op == "text_color")
        {
            AppendCommand(out, 'c');
            AppendNumber(out, Int(event, "value"));
            out += '\0';
            out += '\n';
        }
        else if (op == "reset_wait")
        {
            AppendCommand(out, 'r');
            AppendNumber(out, Int(event, "frames"));
            out += '\0';
            AppendNumber(out, Int(event, "min_reset"));
            out += '\0';
            out += '\n';
        }
        else if (op == "wait")
        {
            AppendCommand(out, 'w');
            AppendNumber(out, Int(event, "frames"));
            out += '\0';
            AppendNumber(out, Int(event, "min_frames"));
            out += '\0';
            out += '\n';
        }
        else if (op == "fade")
        {
            const i32 mode = Int(event, "mode");
            if (mode < 0 || mode > 3)
            {
                error = "fade mode must be 0..3";
                return false;
            }
            out.push_back('@');
            out.push_back((char)('0' + mode));
            AppendNumber(out, Int(event, "frames"));
            out += '\0';
            out += '\n';
        }
        else if (op == "anm")
        {
            AppendCommand(out, 'a');
            AppendNumber(out, Int(event, "vm"));
            out += '\0';
            AppendNumber(out, Int(event, "script"));
            out += '\0';
            AppendNumber(out, Int(event, "sprite"));
            out += '\0';
            out += '\n';
        }
        else if (op == "reset")
        {
            AppendCommand(out, 'R');
            out += '\0';
            out += '\n';
        }
        else if (op == "end")
        {
            AppendCommand(out, 'z');
            out += '\0';
            out += '\n';
        }
        else if (op == "text")
        {
            out += String(event, "text");
            out += '\0';
            out += '\n';
        }
        else
        {
            error = "unknown ending op " + op;
            return false;
        }
    }
    out += '\0';
    return true;
}
} // namespace

bool Load(const char *path, char **outData, std::string &error, u32 *outSize)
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
    const std::string assetPath = Loc::Asset(("end/" + name + ".json").c_str());
    u32 size = 0;
    u8 *data = AssetStore::Read(assetPath.c_str(), &size);
    if (!data)
    {
        error = "missing " + assetPath;
        return false;
    }
    std::string text((const char *)data, size);
    free(data);
    std::string blob;
    if (!Build(text, blob, error))
    {
        error = name + ": " + error;
        return false;
    }
    char *result = (char *)malloc(blob.size() + 1);
    if (!result)
    {
        error = "out of memory";
        return false;
    }
    memcpy(result, blob.data(), blob.size());
    result[blob.size()] = '\0';
    *outData = result;
    if (outSize)
    {
        *outSize = (u32)blob.size();
    }
    return true;
}
} // namespace EndModern
