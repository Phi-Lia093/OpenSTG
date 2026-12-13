#include "core/Localization.hpp"

#include "core/Log.hpp"
#include "data/ConfigFile.hpp"
#include "data/AssetStore.hpp"

#include <cstdlib>
#include <cstring>
#include <unordered_map>

namespace Loc
{
namespace
{
std::string g_locale = "jp_JP";
std::unordered_map<std::string, std::string> g_strings;
std::unordered_map<i32, std::string> g_spellcards;

std::string ReadAsset(const std::string &path)
{
    u32 size = 0;
    u8 *data = AssetStore::Read(path.c_str(), &size);
    if (!data)
    {
        return {};
    }
    std::string text((const char *)data, size);
    free(data);
    return text;
}

std::string Trim(const std::string &text)
{
    size_t begin = 0;
    size_t end = text.size();
    while (begin < end && (text[begin] == ' ' || text[begin] == '\t' || text[begin] == '\r'))
    {
        begin++;
    }
    while (end > begin && (text[end - 1] == ' ' || text[end - 1] == '\t' ||
                           text[end - 1] == '\r'))
    {
        end--;
    }
    return text.substr(begin, end - begin);
}

void LoadUi(const std::string &locale)
{
    g_strings.clear();
    const std::string text = ReadAsset("lang/" + locale + "/ui.txt");
    size_t lineStart = 0;
    while (lineStart < text.size())
    {
        size_t lineEnd = text.find('\n', lineStart);
        if (lineEnd == std::string::npos)
        {
            lineEnd = text.size();
        }
        const std::string line = text.substr(lineStart, lineEnd - lineStart);
        if (!line.empty() && line[0] != '#')
        {
            const size_t tab = line.find('\t');
            if (tab != std::string::npos)
            {
                const std::string key = Trim(line.substr(0, tab));
                const std::string value = Trim(line.substr(tab + 1));
                if (!key.empty())
                {
                    g_strings[key] = value;
                }
            }
        }
        lineStart = lineEnd + 1;
    }
}

void LoadSpellcards(const std::string &locale)
{
    g_spellcards.clear();
    const std::string text = ReadAsset("lang/" + locale + "/spellcards.txt");
    size_t lineStart = 0;
    while (lineStart < text.size())
    {
        size_t lineEnd = text.find('\n', lineStart);
        if (lineEnd == std::string::npos)
        {
            lineEnd = text.size();
        }
        const std::string line = text.substr(lineStart, lineEnd - lineStart);
        const size_t tab = line.find('\t');
        if (!line.empty() && line[0] != '#' && tab != std::string::npos)
        {
            g_spellcards[(i32)std::strtol(line.substr(0, tab).c_str(), nullptr, 10)] =
                line.substr(tab + 1);
        }
        lineStart = lineEnd + 1;
    }
}
} // namespace

bool Initialize()
{
    if (!ConfigFile::Language().empty())
    {
        g_locale = ConfigFile::Language();
    }
    else
    {
        g_locale = "jp_JP";
    }

    const std::string candidate = g_locale;
    LoadUi(g_locale);
    LoadSpellcards(g_locale);
    if (g_strings.empty() && g_locale != "jp_JP")
    {
        Log::Info("localization: no UI strings for %s; falling back to jp_JP",
                  candidate.c_str());
        g_locale = "jp_JP";
        LoadUi(g_locale);
        LoadSpellcards(g_locale);
    }
    Log::Info("localization: %s (%zu UI keys)", g_locale.c_str(), g_strings.size());
    return !g_strings.empty();
}

void Shutdown()
{
    g_strings.clear();
    g_spellcards.clear();
}

const std::string &Current()
{
    return g_locale;
}

std::string Get(const std::string &key)
{
    auto found = g_strings.find(key);
    if (found == g_strings.end())
    {
        return key;
    }
    return found->second;
}

std::string Asset(const char *relativePath)
{
    std::string path = "lang/" + g_locale + "/";
    path += relativePath ? relativePath : "";
    return path;
}

std::string Spellcard(i32 index)
{
    auto found = g_spellcards.find(index);
    return found == g_spellcards.end() ? std::string() : found->second;
}
} // namespace Loc
