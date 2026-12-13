#include "data/ScoreFormat.hpp"

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#include "data/Toml.hpp"
#include "ui/ResultScreen.hpp"

namespace ScoreFormat
{
namespace
{
const char *const FORMAT = "th07-score/1";

i32 GetInt(const Toml::Document &document, const char *key, i32 fallback)
{
    const Toml::Value *value = document.Get(key);
    if (!value || value->type != Toml::ValueType::Integer)
    {
        return fallback;
    }
    return (i32)value->integer;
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

void AppendEscaped(std::string &out, const std::string &text)
{
    for (char c : text)
    {
        if (c == '"' || c == '\\')
        {
            out += '\\';
        }
        out += c;
    }
}

void ReadArray(const Toml::Document &document, const char *key, i32 *values, i32 count)
{
    const Toml::Value *value = document.Get(key);
    if (!value || value->type != Toml::ValueType::Array)
    {
        return;
    }
    for (i32 i = 0; i < count && i < (i32)value->integers.size(); i++)
    {
        values[i] = (i32)value->integers[i];
    }
}

std::string IntArray(const i32 *values, i32 count)
{
    std::string out = "[";
    for (i32 i = 0; i < count; i++)
    {
        if (i)
        {
            out += ", ";
        }
        out += std::to_string(values[i]);
    }
    out += "]";
    return out;
}

template <typename T> void AppendChunk(std::vector<u8> &out, const T &chunk)
{
    const u8 *bytes = (const u8 *)&chunk;
    out.insert(out.end(), bytes, bytes + sizeof(T));
}

void InitBase(Th7k *base, u32 magic, u16 length)
{
    memset(base, 0, sizeof(*base));
    base->magic = magic;
    base->version = 1;
    base->th7kLen = length;
    base->th7kLen2 = length;
    base->isPlayerScore = 0;
}

void AppendIntArray(std::string &out, const char *key, const i32 *values, i32 count)
{
    out += key;
    out += " = ";
    out += IntArray(values, count);
    out += "\n";
}
} // namespace

bool Decode(const char *text, u32 size, u8 **chunks, i32 *length)
{
    Toml::Document document;
    std::string error;
    if (!Toml::Parse(std::string(text, size), document, error))
    {
        return false;
    }
    if (GetText(document, "format", "") != FORMAT)
    {
        return false;
    }

    std::vector<u8> out;

    if (const std::vector<Toml::Document> *rows = document.Tables("high_score"))
    {
        for (const Toml::Document &row : *rows)
        {
            Hscr hscr;
            memset(&hscr, 0, sizeof(hscr));
            InitBase(&hscr.base, HSCR_MAGIC, sizeof(Hscr));
            hscr.score = (u32)GetInt(row, "score", 0);
            hscr.slowRatePercent = GetFloat(row, "slow_rate_percent", 0.0f);
            hscr.character = (u8)GetInt(row, "character", 0);
            hscr.difficulty = (u8)GetInt(row, "difficulty", 0);
            hscr.stage = (u8)GetInt(row, "stage", 1);
            hscr.numRetries = (i8)GetInt(row, "num_retries", 0);
            CopyFixed(hscr.name, sizeof(hscr.name), GetText(row, "name", "--------"));
            CopyFixed(hscr.date, sizeof(hscr.date), GetText(row, "date", "--/--"));
            AppendChunk(out, hscr);
        }
    }

    if (const std::vector<Toml::Document> *rows = document.Tables("spell_card"))
    {
        for (const Toml::Document &row : *rows)
        {
            Catk catk;
            memset(&catk, 0, sizeof(catk));
            InitBase(&catk.base, CATK_MAGIC, sizeof(Catk));
            catk.idx = (u16)GetInt(row, "id", 0);
            for (i32 i = 0; i < SHOT_COUNT + 1; i++)
            {
                catk.highScorePerShot[i] = 0;
                catk.numAttemptsPerShot[i] = 0;
                catk.numSuccessesPerShot[i] = 0;
            }
            i32 attempts[SHOT_COUNT + 1] = {};
            i32 successes[SHOT_COUNT + 1] = {};
            ReadArray(row, "high_score_per_shot", (i32 *)catk.highScorePerShot,
                      SHOT_COUNT + 1);
            ReadArray(row, "num_attempts_per_shot", attempts, SHOT_COUNT + 1);
            ReadArray(row, "num_successes_per_shot", successes, SHOT_COUNT + 1);
            for (i32 i = 0; i < SHOT_COUNT + 1; i++)
            {
                catk.numAttemptsPerShot[i] = (u16)attempts[i];
                catk.numSuccessesPerShot[i] = (u16)successes[i];
            }
            CopyFixed(catk.name, sizeof(catk.name), GetText(row, "name", ""));
            AppendChunk(out, catk);
        }
    }

    if (const std::vector<Toml::Document> *rows = document.Tables("clear"))
    {
        for (const Toml::Document &row : *rows)
        {
            Clrd clrd;
            memset(&clrd, 0, sizeof(clrd));
            InitBase(&clrd.base, CLRD_MAGIC, sizeof(Clrd));
            clrd.characterShotType = (u8)GetInt(row, "shot_type", 0);
            i32 withRetries[DIFF_COUNT] = {};
            i32 withoutRetries[DIFF_COUNT] = {};
            ReadArray(row, "with_retries", withRetries, DIFF_COUNT);
            ReadArray(row, "without_retries", withoutRetries, DIFF_COUNT);
            for (i32 i = 0; i < DIFF_COUNT; i++)
            {
                clrd.difficultyClearedWithRetries[i] = (u8)withRetries[i];
                clrd.difficultyClearedWithoutRetries[i] = (u8)withoutRetries[i];
            }
            AppendChunk(out, clrd);
        }
    }

    if (const std::vector<Toml::Document> *rows = document.Tables("practice"))
    {
        for (const Toml::Document &row : *rows)
        {
            Pscr pscr;
            memset(&pscr, 0, sizeof(pscr));
            InitBase(&pscr.base, PSCR_MAGIC, sizeof(Pscr));
            pscr.character = (u8)GetInt(row, "character", 0);
            pscr.difficulty = (u8)GetInt(row, "difficulty", 0);
            pscr.stage = (u8)GetInt(row, "stage", 1);
            pscr.playCount = GetInt(row, "play_count", 0);
            pscr.score = GetInt(row, "score", 0);
            AppendChunk(out, pscr);
        }
    }

    {
        Lsnm lsnm;
        memset(&lsnm, 0, sizeof(lsnm));
        InitBase(&lsnm.base, LSNM_MAGIC, sizeof(Lsnm));
        CopyFixed(lsnm.name, sizeof(lsnm.name), GetText(document, "last_name.name", ""));
        AppendChunk(out, lsnm);
    }

    {
        Plst plst;
        memset(&plst, 0, sizeof(plst));
        InitBase(&plst.base, PLST_MAGIC, sizeof(Plst));
        plst.totalHours = (u32)GetInt(document, "play_stats.total_hours", 0);
        plst.totalMinutes = (u32)GetInt(document, "play_stats.total_minutes", 0);
        plst.totalSeconds = (u32)GetInt(document, "play_stats.total_seconds", 0);
        plst.totalMilliseconds = (u32)GetInt(document, "play_stats.total_milliseconds", 0);
        plst.gameHours = (u32)GetInt(document, "play_stats.game_hours", 0);
        plst.gameMinutes = (u32)GetInt(document, "play_stats.game_minutes", 0);
        plst.gameSeconds = (u32)GetInt(document, "play_stats.game_seconds", 0);
        plst.gameMilliseconds = (u32)GetInt(document, "play_stats.game_milliseconds", 0);
        if (const std::vector<Toml::Document> *rows = document.Tables("play_stats_row"))
        {
            for (const Toml::Document &row : *rows)
            {
                i32 index = GetInt(row, "difficulty", -1);
                if (index < 0 || index >= DIFF_COUNT + 1)
                {
                    continue;
                }
                PlstPlayCounts &counts = plst.playDataByDifficulty[index];
                counts.playCount = (u32)GetInt(row, "play_count", 0);
                ReadArray(row, "play_count_per_shot_type",
                          (i32 *)counts.playCountPerShotType, SHOT_COUNT);
                counts.retryCount = (u32)GetInt(row, "retry_count", 0);
                counts.noContinueClearCount = (u32)GetInt(row, "no_continue_clear_count", 0);
                counts.continueCount = (u32)GetInt(row, "continue_count", 0);
                counts.practiceCount = (u32)GetInt(row, "practice_count", 0);
            }
        }
        AppendChunk(out, plst);
    }

    {
        Vrsm vrsm;
        memset(&vrsm, 0, sizeof(vrsm));
        InitBase(&vrsm.base, VRSM_MAGIC, sizeof(Vrsm));
        CopyFixed(vrsm.versionStr, sizeof(vrsm.versionStr),
                  GetText(document, "version.version_str", "0100b"));
        vrsm.exeSize = GetInt(document, "version.exe_size", 650752);
        vrsm.exeChecksum = GetInt(document, "version.exe_checksum", (i32)0xaec5445c);
        AppendChunk(out, vrsm);
    }

    if (out.empty())
    {
        return false;
    }
    *chunks = (u8 *)malloc(out.size());
    if (!*chunks)
    {
        return false;
    }
    memcpy(*chunks, out.data(), out.size());
    *length = (i32)out.size();
    return true;
}

std::string Encode(const u8 *chunks, i32 length)
{
    std::string out;
    out += "# TH07 score file, text form.\n";
    out += "format = \"";
    out += FORMAT;
    out += "\"\n";

    i32 cursor = 0;
    while (cursor + (i32)sizeof(Th7k) <= length)
    {
        const Th7k *base = (const Th7k *)(chunks + cursor);
        if (base->th7kLen == 0)
        {
            break;
        }
        switch (base->magic)
        {
        case HSCR_MAGIC:
        {
            const Hscr &h = *(const Hscr *)base;
            out += "\n[[high_score]]\n";
            out += "difficulty = " + std::to_string(h.difficulty) + "\n";
            out += "character = " + std::to_string(h.character) + "\n";
            out += "score = " + std::to_string(h.score) + "\n";
            char number[32];
            snprintf(number, sizeof(number), "%.9g", (double)h.slowRatePercent);
            out += "slow_rate_percent = ";
            out += number;
            out += "\n";
            out += "stage = " + std::to_string(h.stage) + "\n";
            out += "name = \"";
            AppendEscaped(out, FixedString(h.name, sizeof(h.name)));
            out += "\"\n";
            out += "date = \"";
            AppendEscaped(out, FixedString(h.date, sizeof(h.date)));
            out += "\"\n";
            out += "num_retries = " + std::to_string(h.numRetries) + "\n";
            break;
        }
        case CATK_MAGIC:
        {
            const Catk &c = *(const Catk *)base;
            i32 high[SHOT_COUNT + 1];
            i32 attempts[SHOT_COUNT + 1];
            i32 successes[SHOT_COUNT + 1];
            for (i32 i = 0; i < SHOT_COUNT + 1; i++)
            {
                high[i] = (i32)c.highScorePerShot[i];
                attempts[i] = c.numAttemptsPerShot[i];
                successes[i] = c.numSuccessesPerShot[i];
            }
            out += "\n[[spell_card]]\n";
            out += "id = " + std::to_string(c.idx) + "\n";
            AppendIntArray(out, "high_score_per_shot", high, SHOT_COUNT + 1);
            out += "name = \"";
            AppendEscaped(out, FixedString(c.name, sizeof(c.name)));
            out += "\"\n";
            AppendIntArray(out, "num_attempts_per_shot", attempts, SHOT_COUNT + 1);
            AppendIntArray(out, "num_successes_per_shot", successes, SHOT_COUNT + 1);
            break;
        }
        case CLRD_MAGIC:
        {
            const Clrd &c = *(const Clrd *)base;
            i32 with[DIFF_COUNT];
            i32 without[DIFF_COUNT];
            for (i32 i = 0; i < DIFF_COUNT; i++)
            {
                with[i] = c.difficultyClearedWithRetries[i];
                without[i] = c.difficultyClearedWithoutRetries[i];
            }
            out += "\n[[clear]]\n";
            out += "shot_type = " + std::to_string(c.characterShotType) + "\n";
            AppendIntArray(out, "with_retries", with, DIFF_COUNT);
            AppendIntArray(out, "without_retries", without, DIFF_COUNT);
            break;
        }
        case PSCR_MAGIC:
        {
            const Pscr &p = *(const Pscr *)base;
            out += "\n[[practice]]\n";
            out += "character = " + std::to_string(p.character) + "\n";
            out += "difficulty = " + std::to_string(p.difficulty) + "\n";
            out += "stage = " + std::to_string(p.stage) + "\n";
            out += "play_count = " + std::to_string(p.playCount) + "\n";
            out += "score = " + std::to_string(p.score) + "\n";
            break;
        }
        case LSNM_MAGIC:
        {
            const Lsnm &l = *(const Lsnm *)base;
            out += "\n[last_name]\n";
            out += "name = \"";
            AppendEscaped(out, FixedString(l.name, sizeof(l.name)));
            out += "\"\n";
            break;
        }
        case PLST_MAGIC:
        {
            const Plst &p = *(const Plst *)base;
            out += "\n[play_stats]\n";
            out += "total_hours = " + std::to_string(p.totalHours) + "\n";
            out += "total_minutes = " + std::to_string(p.totalMinutes) + "\n";
            out += "total_seconds = " + std::to_string(p.totalSeconds) + "\n";
            out += "total_milliseconds = " + std::to_string(p.totalMilliseconds) + "\n";
            out += "game_hours = " + std::to_string(p.gameHours) + "\n";
            out += "game_minutes = " + std::to_string(p.gameMinutes) + "\n";
            out += "game_seconds = " + std::to_string(p.gameSeconds) + "\n";
            out += "game_milliseconds = " + std::to_string(p.gameMilliseconds) + "\n";
            for (i32 i = 0; i < DIFF_COUNT + 1; i++)
            {
                const PlstPlayCounts &c = p.playDataByDifficulty[i];
                i32 perShot[SHOT_COUNT];
                for (i32 j = 0; j < SHOT_COUNT; j++)
                {
                    perShot[j] = (i32)c.playCountPerShotType[j];
                }
                out += "\n[[play_stats_row]]\n";
                out += "difficulty = " + std::to_string(i) + "\n";
                out += "play_count = " + std::to_string(c.playCount) + "\n";
                AppendIntArray(out, "play_count_per_shot_type", perShot, SHOT_COUNT);
                out += "retry_count = " + std::to_string(c.retryCount) + "\n";
                out += "no_continue_clear_count = " +
                       std::to_string(c.noContinueClearCount) + "\n";
                out += "continue_count = " + std::to_string(c.continueCount) + "\n";
                out += "practice_count = " + std::to_string(c.practiceCount) + "\n";
            }
            break;
        }
        case VRSM_MAGIC:
        {
            const Vrsm &v = *(const Vrsm *)base;
            out += "\n[version]\n";
            out += "version_str = \"";
            AppendEscaped(out, FixedString(v.versionStr, sizeof(v.versionStr)));
            out += "\"\n";
            out += "exe_size = " + std::to_string(v.exeSize) + "\n";
            out += "exe_checksum = " + std::to_string(v.exeChecksum) + "\n";
            break;
        }
        default:
            break;
        }
        cursor += base->th7kLen;
    }
    return out;
}
} // namespace ScoreFormat
