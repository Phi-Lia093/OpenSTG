#include "data/ConfigFile.hpp"

#include <cstdio>
#include <cstring>
#include <string>

#include "data/Toml.hpp"

#ifdef TH_CONFIG_TEST
// The configuration tests build this file without SDL so they can run standalone. Logging
// and file access fall back to the C library, which is all this file uses them for.
#include <cstdarg>
namespace
{
void LogMessage(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    vprintf(format, args);
    va_end(args);
    printf("\n");
}
} // namespace
#define SDL_Log LogMessage
#else
#include <SDL3/SDL_iostream.h>
#include <SDL3/SDL_scancode.h>
#include "core/Log.hpp"
// Through the game's one logging interface, so a complaint about the configuration reaches
// log.txt along with everything else rather than only the console.
#define SDL_Log Log::Info
#endif

namespace ConfigFile
{
namespace
{
std::string g_language;
}

const std::string &Language()
{
    return g_language;
}

namespace
{
// --- reading --------------------------------------------------------------------

// Reads an integer field, clamping into [minimum, maximum]. A missing key leaves `value`
// alone; a present but out-of-range one is reported and clamped, which keeps a typo from
// discarding the rest of the file.
void ReadInt(const Toml::Document &doc, const char *key, long long &value, long long minimum,
             long long maximum)
{
    const Toml::Value *entry = doc.Get(key);
    if (!entry)
    {
        return;
    }
    if (entry->type != Toml::ValueType::Integer)
    {
        SDL_Log("config: %s must be an integer, using %lld", key, value);
        return;
    }
    long long read = entry->integer;
    if (read < minimum || read > maximum)
    {
        SDL_Log("config: %s = %lld is outside %lld..%lld, clamping", key, read, minimum,
                maximum);
        read = read < minimum ? minimum : maximum;
    }
    value = read;
}

// Reads a boolean, leaving `value` alone when the key is absent or malformed. Returned by
// value because the option flags are bitfields, which cannot be bound to a reference.
u32 ReadBool(const Toml::Document &doc, const char *key, u32 value)
{
    const Toml::Value *entry = doc.Get(key);
    if (!entry)
    {
        return value;
    }
    if (entry->type != Toml::ValueType::Boolean)
    {
        SDL_Log("config: %s must be true or false, keeping %s", key, value ? "true" : "false");
        return value;
    }
    return entry->boolean ? 1u : 0u;
}

void ReadBool(const Toml::Document &doc, const char *key, u8 &value)
{
    value = (u8)ReadBool(doc, key, value ? 1u : 0u);
}

void ReadI16(const Toml::Document &doc, const char *key, i16 &value)
{
    long long read = value;
    ReadInt(doc, key, read, -32768, 32767);
    value = (i16)read;
}

// The key names the configuration accepts, with the scancodes they mean.
//
// A name is stored instead of the number because SDL's scancodes are not a stable numbering to
// put in a file people read and edit; the set below is the keys a player is likely to want, and
// the menu can only produce those as well, so a binding always round-trips through this table.
struct KeyName
{
    const char *name;
    i16 scancode;
};

const KeyName kKeyNames[] = {
    {"a", SDL_SCANCODE_A},           {"b", SDL_SCANCODE_B},           {"c", SDL_SCANCODE_C},
    {"d", SDL_SCANCODE_D},           {"e", SDL_SCANCODE_E},           {"f", SDL_SCANCODE_F},
    {"g", SDL_SCANCODE_G},           {"h", SDL_SCANCODE_H},           {"i", SDL_SCANCODE_I},
    {"j", SDL_SCANCODE_J},           {"k", SDL_SCANCODE_K},           {"l", SDL_SCANCODE_L},
    {"m", SDL_SCANCODE_M},           {"n", SDL_SCANCODE_N},           {"o", SDL_SCANCODE_O},
    {"p", SDL_SCANCODE_P},           {"q", SDL_SCANCODE_Q},           {"r", SDL_SCANCODE_R},
    {"s", SDL_SCANCODE_S},           {"t", SDL_SCANCODE_T},           {"u", SDL_SCANCODE_U},
    {"v", SDL_SCANCODE_V},           {"w", SDL_SCANCODE_W},           {"x", SDL_SCANCODE_X},
    {"y", SDL_SCANCODE_Y},           {"z", SDL_SCANCODE_Z},
    {"0", SDL_SCANCODE_0},           {"1", SDL_SCANCODE_1},           {"2", SDL_SCANCODE_2},
    {"3", SDL_SCANCODE_3},           {"4", SDL_SCANCODE_4},           {"5", SDL_SCANCODE_5},
    {"6", SDL_SCANCODE_6},           {"7", SDL_SCANCODE_7},           {"8", SDL_SCANCODE_8},
    {"9", SDL_SCANCODE_9},
    {"left shift", SDL_SCANCODE_LSHIFT},   {"right shift", SDL_SCANCODE_RSHIFT},
    {"left ctrl", SDL_SCANCODE_LCTRL},     {"right ctrl", SDL_SCANCODE_RCTRL},
    {"left alt", SDL_SCANCODE_LALT},       {"right alt", SDL_SCANCODE_RALT},
    {"space", SDL_SCANCODE_SPACE},         {"tab", SDL_SCANCODE_TAB},
    {"enter", SDL_SCANCODE_RETURN},        {"escape", SDL_SCANCODE_ESCAPE},
    {"backspace", SDL_SCANCODE_BACKSPACE},
    {"arrow up", SDL_SCANCODE_UP},         {"arrow down", SDL_SCANCODE_DOWN},
    {"arrow left", SDL_SCANCODE_LEFT},     {"arrow right", SDL_SCANCODE_RIGHT},
    {"home", SDL_SCANCODE_HOME},           {"end", SDL_SCANCODE_END},
    {"page up", SDL_SCANCODE_PAGEUP},      {"page down", SDL_SCANCODE_PAGEDOWN},
    {"insert", SDL_SCANCODE_INSERT},       {"delete", SDL_SCANCODE_DELETE},
    {",", SDL_SCANCODE_COMMA},             {".", SDL_SCANCODE_PERIOD},
    {"/", SDL_SCANCODE_SLASH},             {";", SDL_SCANCODE_SEMICOLON},
    {"'", SDL_SCANCODE_APOSTROPHE},        {"[", SDL_SCANCODE_LEFTBRACKET},
    {"]", SDL_SCANCODE_RIGHTBRACKET},      {"-", SDL_SCANCODE_MINUS},
    {"=", SDL_SCANCODE_EQUALS},            {"`", SDL_SCANCODE_GRAVE},
};

const i32 kKeyNameCount = (i32)(sizeof(kKeyNames) / sizeof(kKeyNames[0]));

// Reads a key by name. "none" unbinds the action. An unknown name is reported and the current
// binding kept, so a typo does not silently leave a control unusable.
void ReadKey(const Toml::Document &doc, const char *key, i16 &value)
{
    const Toml::Value *entry = doc.Get(key);
    if (!entry || entry->type != Toml::ValueType::String)
    {
        return;
    }
    if (entry->text == "none")
    {
        value = -1;
        return;
    }
    for (i32 i = 0; i < kKeyNameCount; i++)
    {
        if (entry->text == kKeyNames[i].name)
        {
            value = kKeyNames[i].scancode;
            return;
        }
    }
    SDL_Log("config: %s = \"%s\" is not a key name, keeping the current binding", key,
            entry->text.c_str());
}


// Reads a named choice. `names` is null-terminated. An unknown name is reported and the
// current value kept.
void ReadChoice(const Toml::Document &doc, const char *key, u8 &value,
                const char *const *names)
{
    const Toml::Value *entry = doc.Get(key);
    if (!entry)
    {
        return;
    }
    if (entry->type != Toml::ValueType::String)
    {
        SDL_Log("config: %s must be a string, keeping %d", key, (int)value);
        return;
    }
    for (int i = 0; names[i]; i++)
    {
        if (entry->text == names[i])
        {
            value = (u8)i;
            return;
        }
    }
    SDL_Log("config: %s = \"%s\" is not a known value, keeping %d", key,
            entry->text.c_str(), (int)value);
}

const char *const kDifficultyNames[] = {"easy", "normal", "hard", "lunatic", "extra",
                                        "phantasm", NULL};
const char *const kQualityNames[] = {"worst", "medium", "beautiful", NULL};
const char *const kMusicNames[] = {"off", "wav", "midi", NULL};

// The window sizes offered, each a whole multiple of the game's 640x480. The multiple is what
// keeps a window pixel-exact: at 1.5x or 2.5x every game pixel would land between screen pixels
// and be interpolated, which shows on the text first.
//
// Fullscreen ignores this and uses the display's own resolution, with the 4:3 picture centred and
// bars at the sides -- the game's coordinates are 640x480 and the picture keeps that shape
// whatever it is drawn into.
const char *const kResolutionNames[] = {
    "640x480",      // 1x, the original
    "1280x960",     // 2x
    "1920x1440",    // 3x
    "2560x1920",    // 4x
    "3840x2880",    // 6x, close to filling a 4K screen across
    NULL};

// Must match kResolutionNames, in the same order.
const u32 kResolutions[][2] = {
    {640, 480}, {1280, 960}, {1920, 1440}, {2560, 1920}, {3840, 2880},
};

// --- writing --------------------------------------------------------------------

std::string Quote(const char *text)
{
    std::string out = "\"";
    for (const char *p = text; *p; p++)
    {
        if (*p == '"' || *p == '\\')
        {
            out.push_back('\\');
        }
        out.push_back(*p);
    }
    out.push_back('"');
    return out;
}

// Writes `key = value`, padded so that comments line up and there is never a trailing space
// when there is no comment.
void WriteField(std::string &out, const char *key, const std::string &value,
                const char *comment)
{
    char head[128];
    snprintf(head, sizeof(head), "%-22s = ", key);
    std::string line = head;
    line += value;
    if (comment && *comment)
    {
        // Align at a fixed column where the value is short enough, and always leave at
        // least one space so a long value cannot run into its comment.
        while (line.size() < 32)
        {
            line.push_back(' ');
        }
        if (line.back() != ' ')
        {
            line.push_back(' ');
        }
        line += "# ";
        line += comment;
    }
    line += "\n";
    out += line;
}

void WriteInt(std::string &out, const char *key, long long value, const char *comment)
{
    WriteField(out, key, std::to_string(value), comment);
}

void WriteBool(std::string &out, const char *key, u8 value, const char *comment)
{
    WriteField(out, key, value ? "true" : "false", comment);
}

void WriteString(std::string &out, const char *key, const char *value, const char *comment)
{
    // Quoted, because several of the key names are punctuation and one of them is a quote.
    WriteField(out, key, std::string("\"") + value + "\"", comment);
}

void WriteBool(std::string &out, const char *key, u32 value, const char *comment)
{
    WriteField(out, key, value ? "true" : "false", comment);
}

void WriteChoice(std::string &out, const char *key, u8 value, const char *const *names,
                 const char *comment)
{
    int count = 0;
    while (names[count])
    {
        count++;
    }
    const char *chosen = value < count ? names[value] : names[0];
    WriteField(out, key, std::string("\"") + chosen + "\"", comment);
}

} // namespace

bool Load(const char *path, GameConfiguration &config)
{
#ifdef TH_CONFIG_TEST
    FILE *file = fopen(path, "rb");
    if (!file)
    {
        return true;
    }
    std::string text;
    char buffer[4096];
    size_t read;
    while ((read = fread(buffer, 1, sizeof(buffer), file)) > 0)
    {
        text.append(buffer, read);
    }
    fclose(file);
#else
    SDL_IOStream *file = SDL_IOFromFile(path, "rb");
    if (!file)
    {
        return true; // Absent is not an error; the caller's defaults stand.
    }

    const Sint64 length = SDL_GetIOSize(file);
    std::string text;
    if (length > 0)
    {
        text.resize((size_t)length);
        const size_t read = SDL_ReadIO(file, &text[0], (size_t)length);
        text.resize(read);
    }
    SDL_CloseIO(file);
#endif

    const bool ok = LoadText(text.c_str(), config);
    if (!ok)
    {
        SDL_Log("config: %s could not be parsed; keeping defaults", path);
    }
    return ok;
}

bool LoadText(const char *text, GameConfiguration &config)
{
    Toml::Document doc;
    std::string error;
    if (!Toml::Parse(text ? text : "", doc, error))
    {
        SDL_Log("config: %s", error.c_str());
        return false;
    }

    if (const Toml::Value *language = doc.Get("game.language"))
    {
        if (language->type == Toml::ValueType::String && !language->text.empty())
        {
            g_language = language->text;
        }
    }


    // The keyboard binding, by key name rather than scancode number: a number in a file someone
    // edits by hand says nothing, and SDL's numbers are not stable enough to be worth memorising.
    ReadKey(doc, "keys.shoot", g_KeyMapping.shoot);
    ReadKey(doc, "keys.bomb", g_KeyMapping.bomb);
    ReadKey(doc, "keys.focus", g_KeyMapping.focus);
    ReadKey(doc, "keys.menu", g_KeyMapping.menu);
    ReadKey(doc, "keys.up", g_KeyMapping.up);
    ReadKey(doc, "keys.down", g_KeyMapping.down);
    ReadKey(doc, "keys.left", g_KeyMapping.left);
    ReadKey(doc, "keys.right", g_KeyMapping.right);
    ReadKey(doc, "keys.skip", g_KeyMapping.skip);
    ReadKey(doc, "keys.return_to_title", g_KeyMapping.returnToTitle);
    ReadKey(doc, "keys.reset", g_KeyMapping.reset);
    ReadKey(doc, "keys.screenshot", g_KeyMapping.screenshot);

    long long lives = config.lifeCount;
    ReadInt(doc, "game.lives", lives, 0, 4);
    config.lifeCount = (u8)lives;

    long long bombs = config.bombCount;
    ReadInt(doc, "game.bombs", bombs, 0, 3);
    config.bombCount = (u8)bombs;

    ReadChoice(doc, "game.default_difficulty", config.defaultDifficulty, kDifficultyNames);
    config.playSounds = ReadBool(doc, "game.play_sounds", config.playSounds ? 1u : 0u);
    config.windowed = ReadBool(doc, "game.windowed", config.windowed ? 1u : 0u);
    ReadChoice(doc, "game.resolution", config.resolution, kResolutionNames);

    long long frameskip = config.frameskipConfig;
    ReadInt(doc, "game.frameskip", frameskip, 0, 2);
    config.frameskipConfig = (u8)frameskip;

    ReadChoice(doc, "game.effect_quality", config.effectQuality, kQualityNames);
    config.slowMode = ReadBool(doc, "game.slow_mode", config.slowMode ? 1u : 0u);
    config.shotSlow = ReadBool(doc, "game.shot_slow", config.shotSlow ? 1u : 0u);
    ReadChoice(doc, "game.music_mode", config.musicMode, kMusicNames);
    ReadI16(doc, "game.pad_axis_x", config.padAxisX);
    ReadI16(doc, "game.pad_axis_y", config.padAxisY);

    config.colorMode16bit = ReadBool(doc, "graphics.color_mode_16bit", config.colorMode16bit ? 1u : 0u);
    config.disableFog = ReadBool(doc, "graphics.disable_fog", config.disableFog ? 1u : 0u);
    config.disableZBuffer = ReadBool(doc, "graphics.disable_z_buffer", config.disableZBuffer ? 1u : 0u);
    config.disableGouraud = ReadBool(doc, "graphics.disable_gouraud", config.disableGouraud ? 1u : 0u);
    config.disableTextureBlend = ReadBool(doc, "graphics.disable_texture_blend", config.disableTextureBlend ? 1u : 0u);
    config.colorAddEmulation = ReadBool(doc, "graphics.color_add_emulation", config.colorAddEmulation ? 1u : 0u);
    config.use16BitTextures = ReadBool(doc, "graphics.use_16bit_textures", config.use16BitTextures ? 1u : 0u);
    config.noVertexBuffers = ReadBool(doc, "graphics.no_vertex_buffers", config.noVertexBuffers ? 1u : 0u);
    config.forceBackBufferClear = ReadBool(doc, "graphics.force_back_buffer_clear", config.forceBackBufferClear ? 1u : 0u);
    ReadBool(doc, "graphics.disable_item_draw_around_playfield",
             config.disableItemDrawAroundPlayfield);
    config.forceReferenceRender = ReadBool(doc, "graphics.force_reference_render", config.forceReferenceRender ? 1u : 0u);
    config.redrawEveryFrame = ReadBool(doc, "graphics.redraw_every_frame", config.redrawEveryFrame ? 1u : 0u);

    config.preloadBgm = ReadBool(doc, "audio.preload_bgm", config.preloadBgm ? 1u : 0u);


    config.disableVsync = ReadBool(doc, "display.disable_vsync", config.disableVsync ? 1u : 0u);

    // The version field only existed to detect a struct written by another build. The file
    // is now self-describing, so it is pinned to the value the rest of the code expects.
    config.version = 0x70002;
    return true;
}

std::string Serialize(const GameConfiguration &config)
{
    std::string out;
    out += "# Touhou Youyoumu configuration.\n";
    out += "#\n";
    out += "# Delete this file to reset every setting. Fields that are absent fall back to\n";
    out += "# their default, so a partial file is valid.\n";
    out += "\n";
    out += "[input]\n";
    out += "# Controller button indices. -1 means unmapped.\n";

    out += "\n[keys]\n";
    out += "# The keyboard binding, by key name. \"none\" leaves an action without a key.\n";
    out += "# Every key the game reads is listed here; nothing is bound implicitly.\n";
    WriteString(out, "shoot", KeyNameOf(g_KeyMapping.shoot), "");
    WriteString(out, "bomb", KeyNameOf(g_KeyMapping.bomb), "");
    WriteString(out, "focus", KeyNameOf(g_KeyMapping.focus), "");
    WriteString(out, "menu", KeyNameOf(g_KeyMapping.menu), "");
    WriteString(out, "up", KeyNameOf(g_KeyMapping.up), "");
    WriteString(out, "down", KeyNameOf(g_KeyMapping.down), "");
    WriteString(out, "left", KeyNameOf(g_KeyMapping.left), "");
    WriteString(out, "right", KeyNameOf(g_KeyMapping.right), "");
    WriteString(out, "skip", KeyNameOf(g_KeyMapping.skip), "");
    out += "# Leaving a run, restarting one, and taking a screenshot.\n";
    WriteString(out, "return_to_title", KeyNameOf(g_KeyMapping.returnToTitle), "");
    WriteString(out, "reset", KeyNameOf(g_KeyMapping.reset), "");
    WriteString(out, "screenshot", KeyNameOf(g_KeyMapping.screenshot), "");

    out += "\n[game]\n";
    WriteString(out, "language", g_language.empty() ? "jp_JP" : g_language.c_str(),
                "jp_JP or en_US");
    WriteInt(out, "lives", config.lifeCount, "0..4");
    WriteInt(out, "bombs", config.bombCount, "0..3");
    WriteChoice(out, "default_difficulty", config.defaultDifficulty, kDifficultyNames,
                "easy normal hard lunatic extra phantasm");
    WriteBool(out, "play_sounds", config.playSounds, "");
    WriteBool(out, "windowed", config.windowed, "");
    WriteChoice(out, "resolution", config.resolution, kResolutionNames,
                "window size; a whole multiple of 640x480 keeps pixels exact");
    WriteInt(out, "frameskip", config.frameskipConfig, "0..2");
    WriteChoice(out, "effect_quality", config.effectQuality, kQualityNames,
                "worst medium beautiful");
    WriteBool(out, "slow_mode", config.slowMode, "");
    WriteBool(out, "shot_slow", config.shotSlow, "");
    WriteChoice(out, "music_mode", config.musicMode, kMusicNames, "off wav midi");
    WriteInt(out, "pad_axis_x", config.padAxisX, "");
    WriteInt(out, "pad_axis_y", config.padAxisY, "");

    out += "\n[graphics]\n";
    WriteBool(out, "color_mode_16bit", config.colorMode16bit, "");
    WriteBool(out, "disable_fog", config.disableFog, "");
    WriteBool(out, "disable_z_buffer", config.disableZBuffer, "");
    WriteBool(out, "disable_gouraud", config.disableGouraud, "");
    WriteBool(out, "disable_texture_blend", config.disableTextureBlend, "");
    WriteBool(out, "color_add_emulation", config.colorAddEmulation, "");
    WriteBool(out, "use_16bit_textures", config.use16BitTextures, "");
    WriteBool(out, "no_vertex_buffers", config.noVertexBuffers, "");
    WriteBool(out, "force_back_buffer_clear", config.forceBackBufferClear, "");
    WriteBool(out, "disable_item_draw_around_playfield",
              config.disableItemDrawAroundPlayfield, "");
    WriteBool(out, "force_reference_render", config.forceReferenceRender, "");
    WriteBool(out, "redraw_every_frame", config.redrawEveryFrame, "");

    out += "\n[audio]\n";
    WriteBool(out, "preload_bgm", config.preloadBgm, "");

    out += "\n[display]\n";
    WriteBool(out, "disable_vsync", config.disableVsync, "");

    return out;
}

bool Save(const char *path, const GameConfiguration &config)
{
    const std::string text = Serialize(config);

#ifdef TH_CONFIG_TEST
    FILE *file = fopen(path, "wb");
    if (!file)
    {
        SDL_Log("config: cannot write %s", path);
        return false;
    }
    const size_t written = fwrite(text.data(), 1, text.size(), file);
    fclose(file);
#else
    SDL_IOStream *file = SDL_IOFromFile(path, "wb");
    if (!file)
    {
        SDL_Log("config: cannot write %s: %s", path, SDL_GetError());
        return false;
    }
    const size_t written = SDL_WriteIO(file, text.data(), text.size());
    SDL_CloseIO(file);
#endif
    if (written != text.size())
    {
        SDL_Log("config: short write to %s", path);
        return false;
    }
    return true;
}

// The name of a bound key, or "none". Used when writing, and by anything that shows a binding.
const char *KeyNameOf(i16 scancode)
{
    if (scancode < 0)
    {
        return "none";
    }
    for (i32 i = 0; i < kKeyNameCount; i++)
    {
        if (kKeyNames[i].scancode == scancode)
        {
            return kKeyNames[i].name;
        }
    }
    return "none";
}

} // namespace ConfigFile
