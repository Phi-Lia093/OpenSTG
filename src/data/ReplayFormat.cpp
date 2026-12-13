#include "data/ReplayFormat.hpp"

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#include "data/ReplayManager.hpp"
#include "data/Toml.hpp"

namespace ReplayFormat
{
namespace
{
const char *const FORMAT = "th07-replay/1";

i32 GetInt(const Toml::Document &document, const char *key, i32 fallback)
{
    const Toml::Value *value = document.Get(key);
    if (!value)
    {
        return fallback;
    }
    if (value->type == Toml::ValueType::Integer)
    {
        return (i32)value->integer;
    }
    return fallback;
}

f32 GetFloat(const Toml::Document &document, const char *key, f32 fallback)
{
    const Toml::Value *value = document.Get(key);
    if (!value)
    {
        return fallback;
    }
    if (value->type == Toml::ValueType::Float)
    {
        return (f32)value->number;
    }
    if (value->type == Toml::ValueType::Integer)
    {
        return (f32)value->integer;
    }
    return fallback;
}

std::string GetText(const Toml::Document &document, const char *key, const char *fallback)
{
    const Toml::Value *value = document.Get(key);
    if (value && value->type == Toml::ValueType::String)
    {
        return value->text;
    }
    return fallback;
}

void AppendEscaped(std::string &out, const char *text)
{
    for (const char *cursor = text; *cursor; cursor++)
    {
        if (*cursor == '"' || *cursor == '\\')
        {
            out += '\\';
        }
        out += *cursor;
    }
}

void CopyFixed(char *destination, size_t capacity, const std::string &text)
{
    memset(destination, 0, capacity);
    const size_t length = text.size() < capacity - 1 ? text.size() : capacity - 1;
    memcpy(destination, text.data(), length);
}

std::string FixedString(const char *text, size_t capacity)
{
    size_t length = 0;
    while (length < capacity && text[length] != '\0')
    {
        length++;
    }
    return std::string(text, length);
}

const char *ConfigKey(const char *key)
{
    static thread_local char buffer[96];
    snprintf(buffer, sizeof(buffer), "config.%s", key);
    return buffer;
}

void EncodeConfig(std::string &out, const GameConfiguration &cfg)
{
    out += "\n[config]\n";
    out += "version = " + std::to_string(cfg.version) + "\n";
    out += "pad_axis_x = " + std::to_string(cfg.padAxisX) + "\n";
    out += "pad_axis_y = " + std::to_string(cfg.padAxisY) + "\n";
    out += "life_count = " + std::to_string(cfg.lifeCount) + "\n";
    out += "bomb_count = " + std::to_string(cfg.bombCount) + "\n";
    out += "color_mode_16bit = " + std::to_string(cfg.colorMode16bit) + "\n";
    out += "music_mode = " + std::to_string(cfg.musicMode) + "\n";
    out += "play_sounds = " + std::to_string(cfg.playSounds) + "\n";
    out += "default_difficulty = " + std::to_string(cfg.defaultDifficulty) + "\n";
    out += "windowed = " + std::to_string(cfg.windowed) + "\n";
    out += "resolution = " + std::to_string(cfg.resolution) + "\n";
    out += "frameskip = " + std::to_string(cfg.frameskipConfig) + "\n";
    out += "effect_quality = " + std::to_string(cfg.effectQuality) + "\n";
    out += "slow_mode = " + std::to_string(cfg.slowMode) + "\n";
    out += "shot_slow = " + std::to_string(cfg.shotSlow) + "\n";
    out += "opts = " + std::to_string(cfg.opts) + "\n";
}

void DecodeConfig(const Toml::Document &document, GameConfiguration *cfg)
{
    memset(cfg, 0, sizeof(*cfg));
    cfg->version = GetInt(document, ConfigKey("version"), 0x70002);
    cfg->padAxisX = (i16)GetInt(document, ConfigKey("pad_axis_x"), 600);
    cfg->padAxisY = (i16)GetInt(document, ConfigKey("pad_axis_y"), 600);
    cfg->lifeCount = (u8)GetInt(document, ConfigKey("life_count"), 2);
    cfg->bombCount = (u8)GetInt(document, ConfigKey("bomb_count"), 3);
    cfg->colorMode16bit = (u8)GetInt(document, ConfigKey("color_mode_16bit"), 0);
    cfg->musicMode = (u8)GetInt(document, ConfigKey("music_mode"), 0);
    cfg->playSounds = (u8)GetInt(document, ConfigKey("play_sounds"), 1);
    cfg->defaultDifficulty = (u8)GetInt(document, ConfigKey("default_difficulty"), 1);
    cfg->windowed = (u8)GetInt(document, ConfigKey("windowed"), 1);
    cfg->resolution = (u8)GetInt(document, ConfigKey("resolution"), 1);
    cfg->frameskipConfig = (u8)GetInt(document, ConfigKey("frameskip"), 0);
    cfg->effectQuality = (u8)GetInt(document, ConfigKey("effect_quality"), 2);
    cfg->slowMode = (u8)GetInt(document, ConfigKey("slow_mode"), 0);
    cfg->shotSlow = (u8)GetInt(document, ConfigKey("shot_slow"), 1);
    cfg->opts = (u32)GetInt(document, ConfigKey("opts"), 0);
}

struct DecodedStage
{
    i32 slot = -1;
    i32 frames = 0;
    std::vector<u16> inputs;
    std::vector<u8> fps;
    i32 score = 0;
    i32 pointItems = 0;
    i32 cherry = 0;
    i32 cherryMax = 0;
    i32 cherryPlus = 0;
    i32 graze = 0;
    i32 extends = 0;
    i32 nextNeeded = 0;
    i32 rngSeed = 0;
    i32 power = 0;
    i32 lives = 0;
    i32 bombs = 0;
    i32 rank = 0;
    i32 powerItemCount = 0;
    i32 spellCards = 0;
};
} // namespace

std::string Encode(const View &view)
{
    const ReplayData &data = *view.data;
    std::string out;
    out += "# TH07 replay, text form. Generated by the game; do not keep the binary format.\n";
    out += "format = \"";
    out += FORMAT;
    out += "\"\n";
    out += "shot_type = " + std::to_string(data.shotType) + "\n";
    out += "difficulty = " + std::to_string(data.difficulty) + "\n";
    out += "score = " + std::to_string(data.score) + "\n";
    {
        char number[32];
        snprintf(number, sizeof(number), "%.9g", (double)data.slowdownRate);
        out += "slowdown_rate = ";
        out += number;
        out += "\n";
    }
    out += "name = \"";
    AppendEscaped(out, FixedString(data.name, sizeof(data.name)).c_str());
    out += "\"\n";
    out += "date = \"";
    AppendEscaped(out, FixedString(data.date, sizeof(data.date)).c_str());
    out += "\"\n";

    EncodeConfig(out, data.cfg);

    for (i32 i = 0; i < REPLAY_STAGE_COUNT; i++)
    {
        const StageView &stage = view.stages[i];
        if (!stage.data)
        {
            continue;
        }
        const StageReplayData &s = *stage.data;
        out += "\n[[stage]]\n";
        out += "slot = " + std::to_string(i) + "\n";
        out += "score = " + std::to_string(s.score) + "\n";
        out += "point_items_collected_for_extend = " +
               std::to_string(s.pointItemsCollectedForExtend) + "\n";
        out += "cherry = " + std::to_string(s.cherry) + "\n";
        out += "cherry_max = " + std::to_string(s.cherryMax) + "\n";
        out += "cherry_plus = " + std::to_string(s.cherryPlus) + "\n";
        out += "graze_in_total = " + std::to_string(s.grazeInTotal) + "\n";
        out += "extends_from_point_items = " + std::to_string(s.extendsFromPointItems) + "\n";
        out += "next_needed_point_items_for_extend = " +
               std::to_string(s.nextNeededPointItemsForExtend) + "\n";
        out += "rng_seed = " + std::to_string(s.stageRngSeed) + "\n";
        out += "current_power = " + std::to_string(s.currentPower) + "\n";
        out += "lives_remaining = " + std::to_string(s.livesRemaining) + "\n";
        out += "bombs_remaining = " + std::to_string(s.bombsRemaining) + "\n";
        out += "rank = " + std::to_string(s.rank) + "\n";
        out += "power_item_count_for_score = " + std::to_string(s.powerItemCountForScore) + "\n";
        out += "spell_cards_captured = " + std::to_string(s.spellCardsCaptured) + "\n";

        const i32 frames = stage.inputBytes / (i32)sizeof(ReplayDataInput);
        out += "runs = [";
        i32 runStart = 0;
        for (i32 frame = 1; frame <= frames; frame++)
        {
            const bool end = frame == frames;
            const bool change = end || s.replayInputs[frame].frameNum !=
                                          s.replayInputs[runStart].frameNum ||
                                s.replayInputs[frame].inputKey !=
                                    s.replayInputs[runStart].inputKey;
            if (!change)
            {
                continue;
            }
            if (runStart != 0)
            {
                out += ", ";
            }
            out += std::to_string(frame - runStart);
            out += ", ";
            out += std::to_string(s.replayInputs[runStart].frameNum);
            out += ", ";
            out += std::to_string(s.replayInputs[runStart].inputKey);
            runStart = frame;
        }
        out += "]\n";

        out += "fps = [";
        for (i32 byte = 0; byte < stage.fpsBytes; byte++)
        {
            if (byte != 0)
            {
                out += ", ";
            }
            out += std::to_string((u8)stage.fps[byte]);
        }
        out += "]\n";
    }
    return out;
}

ReplayFile *Decode(const char *text, u32 size)
{
    Toml::Document document;
    std::string error;
    if (!Toml::Parse(std::string(text, size), document, error))
    {
        return nullptr;
    }
    if (GetText(document, "format", "") != FORMAT)
    {
        return nullptr;
    }

    ReplayData data;
    memset(&data, 0, sizeof(data));
    data.shotType = (u8)GetInt(document, "shot_type", 0);
    data.difficulty = (u8)GetInt(document, "difficulty", 0);
    data.score = GetInt(document, "score", 0);
    data.slowdownRate = GetFloat(document, "slowdown_rate", 0.0f);
    data.slowdownRate2 = data.slowdownRate + 1.12f;
    data.slowdownRate3 = data.slowdownRate + 2.34f;
    data.magic30 = 30;
    data.exeSize = 650752;
    data.exeChecksum = 0xaec5445c;
    data.majorVersion = REPLAY_VERSION_MAJOR;
    data.minorVersion = REPLAY_VERSION_MINOR;
    data.versionChar2 = 'b';
    memcpy(data.replayStr, "0100", 4);
    CopyFixed(data.name, sizeof(data.name), GetText(document, "name", "NO NAME"));
    CopyFixed(data.date, sizeof(data.date), GetText(document, "date", "--/--"));
    DecodeConfig(document, &data.cfg);

    const std::vector<Toml::Document> *stages = document.Tables("stage");
    if (!stages || stages->empty())
    {
        return nullptr;
    }

    std::vector<DecodedStage> decoded;
    decoded.reserve(stages->size());
    for (const Toml::Document &stage : *stages)
    {
        DecodedStage parsed;
        parsed.slot = GetInt(stage, "slot", -1);
        if (parsed.slot < 0 || parsed.slot >= REPLAY_STAGE_COUNT)
        {
            return nullptr;
        }
        parsed.score = GetInt(stage, "score", 0);
        parsed.pointItems = GetInt(stage, "point_items_collected_for_extend", 0);
        parsed.cherry = GetInt(stage, "cherry", 0);
        parsed.cherryMax = GetInt(stage, "cherry_max", 0);
        parsed.cherryPlus = GetInt(stage, "cherry_plus", 0);
        parsed.graze = GetInt(stage, "graze_in_total", 0);
        parsed.extends = GetInt(stage, "extends_from_point_items", 0);
        parsed.nextNeeded = GetInt(stage, "next_needed_point_items_for_extend", 0);
        parsed.rngSeed = GetInt(stage, "rng_seed", 0);
        parsed.power = GetInt(stage, "current_power", 0);
        parsed.lives = GetInt(stage, "lives_remaining", 0);
        parsed.bombs = GetInt(stage, "bombs_remaining", 0);
        parsed.rank = GetInt(stage, "rank", 0);
        parsed.powerItemCount = GetInt(stage, "power_item_count_for_score", 0);
        parsed.spellCards = GetInt(stage, "spell_cards_captured", 0);

        const Toml::Value *runs = stage.Get("runs");
        if (!runs || runs->type != Toml::ValueType::Array || runs->integers.size() % 3 != 0)
        {
            return nullptr;
        }
        for (size_t i = 0; i < runs->integers.size(); i += 3)
        {
            const i32 count = (i32)runs->integers[i];
            const i32 input = (i32)runs->integers[i + 1];
            const i32 flags = (i32)runs->integers[i + 2];
            if (count <= 0 || parsed.frames + count > 115189)
            {
                return nullptr;
            }
            for (i32 n = 0; n < count; n++)
            {
                parsed.inputs.push_back((u16)input);
                parsed.inputs.push_back((u16)flags);
            }
            parsed.frames += count;
        }

        const Toml::Value *fps = stage.Get("fps");
        if (fps && fps->type == Toml::ValueType::Array)
        {
            for (long long byte : fps->integers)
            {
                parsed.fps.push_back((u8)byte);
            }
        }
        decoded.push_back(std::move(parsed));
    }
    for (size_t i = 0; i < decoded.size(); i++)
    {
        for (size_t j = i + 1; j < decoded.size(); j++)
        {
            if (decoded[i].slot == decoded[j].slot)
            {
                return nullptr;
            }
        }
    }

    // Layout: header, replay data, stage prefixes+inputs, FPS bytes, one spare zero byte
    // (the playback cursor reads one byte ahead of a sample).
    u32 total = sizeof(ReplayHeader) + sizeof(ReplayData);
    for (const DecodedStage &stage : decoded)
    {
        total += sizeof(StageReplayData) - sizeof(ReplayDataInput) * 115189;
        total += (u32)stage.inputs.size() * sizeof(u16);
        total += stage.fps.empty() ? 2 : (u32)stage.fps.size();
    }
    total += 1;

    u8 *buffer = (u8 *)calloc(total, 1);
    if (!buffer)
    {
        return nullptr;
    }

    ReplayHeader head;
    memset(&head, 0, sizeof(head));
    memcpy(&head.magic, "T7RP", 4);
    head.version = REPLAY_VERSION;
    // `total` has one spare zero byte at the end for the playback cursor; it is not part of
    // the content the header describes.
    head.replaySize = (i32)total - 1;
    head.sizeWithoutHeader = head.replaySize - sizeof(ReplayHeader);

    ReplayFile *file = new ReplayFile;
    memset(file, 0, sizeof(*file));

    u32 cursor = sizeof(ReplayHeader) + sizeof(ReplayData);
    for (const DecodedStage &stage : decoded)
    {
        head.stageReplayDataOffsets[stage.slot] = cursor;
        StageReplayData *target = (StageReplayData *)(buffer + cursor);
        target->score = (u32)stage.score;
        target->pointItemsCollectedForExtend = stage.pointItems;
        target->cherry = stage.cherry;
        target->cherryMax = stage.cherryMax;
        target->cherryPlus = stage.cherryPlus;
        target->grazeInTotal = stage.graze;
        target->extendsFromPointItems = stage.extends;
        target->nextNeededPointItemsForExtend = stage.nextNeeded;
        target->stageRngSeed = (i16)stage.rngSeed;
        target->currentPower = (u8)stage.power;
        target->livesRemaining = (u8)stage.lives;
        target->bombsRemaining = (u8)stage.bombs;
        target->rank = (u8)stage.rank;
        target->powerItemCountForScore = (u8)stage.powerItemCount;
        target->spellCardsCaptured = (u8)stage.spellCards;
        for (size_t i = 0; i < stage.inputs.size(); i += 2)
        {
            target->replayInputs[i / 2].frameNum = stage.inputs[i];
            target->replayInputs[i / 2].inputKey = stage.inputs[i + 1];
        }
        cursor += (u32)(sizeof(StageReplayData) - sizeof(ReplayDataInput) * 115189);
        cursor += (u32)stage.inputs.size() * sizeof(u16);
    }
    for (const DecodedStage &stage : decoded)
    {
        if (stage.fps.empty())
        {
            // Playback reads one byte past the first sample; a stage with no FPS data still
            // needs a small zeroed region rather than a null pointer.
            head.stageFpsDataOffsets[stage.slot] = cursor;
            cursor += 2;
            continue;
        }
        head.stageFpsDataOffsets[stage.slot] = cursor;
        memcpy(buffer + cursor, stage.fps.data(), stage.fps.size());
        cursor += (u32)stage.fps.size();
    }

    memcpy(buffer, &head, sizeof(head));
    memcpy(buffer + sizeof(ReplayHeader), &data, sizeof(data));
    file->head = *(ReplayHeader *)buffer;
    file->data = *(ReplayData *)(buffer + sizeof(ReplayHeader));
    file->rawData = buffer;
    for (i32 i = 0; i < REPLAY_STAGE_COUNT; i++)
    {
        file->stageReplayData[i] =
            head.stageReplayDataOffsets[i]
                ? (StageReplayData *)(buffer + head.stageReplayDataOffsets[i])
                : nullptr;
        file->stageFpsData[i] = head.stageFpsDataOffsets[i]
                                    ? (i8 *)(buffer + head.stageFpsDataOffsets[i])
                                    : nullptr;
    }
    return file;
}
} // namespace ReplayFormat
