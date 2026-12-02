#include "audio/Mixer.hpp"

#include "core/Log.hpp"
#include "audio/BgmStream.hpp"
#include "audio/MidiSynth.hpp"
#include "data/AssetStore.hpp"

#include <math.h>
#include <stdio.h>
#include <string.h>

#include <string>
#include <vector>

namespace
{
const u32 kMixerRate = 44100;

struct ParsedRegion
{
    std::string name;
    u32 offsetFrames = 0;
    u32 frames = 0;
};

struct ParsedSound
{
    std::string region;
    f32 gain = 1.0f;
    i32 priority = 0;
};

bool ReadFile(const char *name, std::vector<u8> &out)
{
    // By bare name: the asset store strips the directory, the way the original archive did.
    u32 size = 0;
    u8 *bytes = AssetStore::Read(name, &size);
    if (!bytes)
    {
        return false;
    }
    out.assign(bytes, bytes + size);
    free(bytes);
    return true;
}

// Splits a line into `key = value`, trimming and unquoting the value.
bool SplitAssignment(const std::string &line, std::string &key, std::string &value)
{
    const size_t equals = line.find('=');
    if (equals == std::string::npos)
    {
        return false;
    }
    key = line.substr(0, equals);
    value = line.substr(equals + 1);
    auto trim = [](std::string &text) {
        while (!text.empty() && (text.front() == ' ' || text.front() == '\t'))
        {
            text.erase(text.begin());
        }
        while (!text.empty() && (text.back() == ' ' || text.back() == '\t' || text.back() == '\r'))
        {
            text.pop_back();
        }
    };
    trim(key);
    trim(value);
    if (value.size() >= 2 && value.front() == '"' && value.back() == '"')
    {
        value = value.substr(1, value.size() - 2);
    }
    return !key.empty();
}
} // namespace

bool SoundMixer::Load(const char *tomlPath, const char *packPath)
{
    std::vector<u8> description;
    if (!ReadFile(tomlPath, description) || !ReadFile(packPath, this->packBytes))
    {
        Log::Info("audio: sound effects missing (%s)\n", tomlPath);
        return false;
    }
    description.push_back(0);

    // The description is written by tools/pack_sfx.py and has a fixed shape: two arrays, each entry a
    // run of `key = value` lines. A full TOML reader would be a dependency for one file.
    std::vector<ParsedRegion> parsedRegions;
    std::vector<ParsedSound> parsedSounds;
    enum Section
    {
        kNone,
        kRegion,
        kSound
    } section = kNone;

    const char *text = (const char *)description.data();
    const char *cursor = text;
    while (*cursor)
    {
        const char *lineEnd = strchr(cursor, '\n');
        const size_t length = lineEnd ? (size_t)(lineEnd - cursor) : strlen(cursor);
        const std::string line(cursor, length);
        cursor = lineEnd ? lineEnd + 1 : cursor + length;

        if (line.rfind("[[region]]", 0) == 0)
        {
            section = kRegion;
            parsedRegions.push_back(ParsedRegion{});
            continue;
        }
        if (line.rfind("[[sound]]", 0) == 0)
        {
            section = kSound;
            parsedSounds.push_back(ParsedSound{});
            continue;
        }
        if (line.empty() || line[0] == '#' || line[0] == '[')
        {
            continue;
        }

        std::string key, value;
        if (!SplitAssignment(line, key, value))
        {
            continue;
        }
        if (section == kRegion && !parsedRegions.empty())
        {
            ParsedRegion &entry = parsedRegions.back();
            if (key == "name")
            {
                entry.name = value;
            }
            else if (key == "offset")
            {
                entry.offsetFrames = (u32)atoi(value.c_str());
            }
            else if (key == "frames")
            {
                entry.frames = (u32)atoi(value.c_str());
            }
        }
        else if (section == kSound && !parsedSounds.empty())
        {
            ParsedSound &entry = parsedSounds.back();
            if (key == "region")
            {
                entry.region = value;
            }
            else if (key == "volume")
            {
                // Hundredths of a decibel, which is how the original table was written.
                entry.gain = powf(10.0f, (f32)atoi(value.c_str()) / 2000.0f);
            }
            else if (key == "priority")
            {
                entry.priority = atoi(value.c_str());
            }
        }
    }

    // The pack is one buffer of 16-bit stereo frames; each region points into it.
    this->regions.clear();
    for (const ParsedRegion &entry : parsedRegions)
    {
        Region region{};
        const size_t byteOffset = (size_t)entry.offsetFrames * 4;
        if (byteOffset + (size_t)entry.frames * 4 > this->packBytes.size())
        {
            Log::Info("audio: region %s runs past the pack\n", entry.name.c_str());
            return false;
        }
        region.frames = (const i16 *)(this->packBytes.data() + byteOffset);
        region.count = entry.frames;
        this->regions.push_back(region);
    }

    // Sound numbers name their region, and several name the same one at different volumes.
    this->sounds.clear();
    for (const ParsedSound &entry : parsedSounds)
    {
        Sound sound{};
        sound.gain = entry.gain;
        sound.priority = entry.priority;
        for (size_t index = 0; index < parsedRegions.size(); index++)
        {
            if (parsedRegions[index].name == entry.region)
            {
                sound.region = (i32)index;
                break;
            }
        }
        this->sounds.push_back(sound);
    }

    Log::Info("audio: %u effects in %u regions, %.2f MB\n", (unsigned)this->sounds.size(),
              (unsigned)this->regions.size(), (double)this->packBytes.size() / (1024.0 * 1024.0));
    return !this->sounds.empty();
}

void SoundMixer::Trigger(i32 soundIndex)
{
    if (!this->Ready() || soundIndex < 0 || (size_t)soundIndex >= this->sounds.size())
    {
        return;
    }
    const u32 head = this->head.load(std::memory_order_relaxed);
    const u32 tail = this->tail.load(std::memory_order_acquire);
    if (head - tail >= (u32)kQueue)
    {
        // The audio thread has not caught up. Dropping the sound is better than blocking the game.
        return;
    }
    this->pending[head % kQueue].store((u32)soundIndex, std::memory_order_relaxed);
    this->head.store(head + 1, std::memory_order_release);
}

void SoundMixer::DrainQueue()
{
    while (true)
    {
        const u32 tail = this->tail.load(std::memory_order_relaxed);
        const u32 head = this->head.load(std::memory_order_acquire);
        if (tail == head)
        {
            return;
        }
        const i32 soundIndex = (i32)this->pending[tail % kQueue].load(std::memory_order_relaxed);
        this->tail.store(tail + 1, std::memory_order_release);

        if (soundIndex < 0 || (size_t)soundIndex >= this->sounds.size())
        {
            continue;
        }
        const Sound &sound = this->sounds[soundIndex];
        if (sound.region < 0 || (size_t)sound.region >= this->regions.size())
        {
            continue;
        }

        i32 slot = -1;
        f32 best = -1.0f;
        for (i32 index = 0; index < kVoices; index++)
        {
            if (!this->voices[index].active)
            {
                slot = index;
                break;
            }
            // Otherwise the voice that is nearest its end gives way.
            const f32 progress =
                (f32)this->voices[index].position / (f32)this->regions[this->voices[index].region].count;
            if (progress > best)
            {
                best = progress;
                slot = index;
            }
        }
        if (slot < 0)
        {
            continue;
        }
        Voice &voice = this->voices[slot];
        voice.region = sound.region;
        voice.position = 0;
        voice.gain = sound.gain;
        voice.active = true;
    }
}

void SoundMixer::Render(f32 *out, u32 frames, u32 deviceRate)
{
    // The sources are mixed at the mixer's own rate and the result is resampled to what the device
    // asked for, so a device at 48 kHz does not play everything sharp.
    u32 sourceFrames = frames;
    if (deviceRate != 0 && deviceRate != kMixerRate)
    {
        sourceFrames = (u32)((f64)frames * kMixerRate / deviceRate) + 2;
    }
    this->scratch.assign((size_t)sourceFrames * 2, 0.0f);

    this->DrainQueue();

    for (i32 index = 0; index < kVoices; index++)
    {
        Voice &voice = this->voices[index];
        if (!voice.active)
        {
            continue;
        }
        const Region &region = this->regions[voice.region];
        for (u32 frame = 0; frame < sourceFrames && voice.position < region.count; frame++)
        {
            const f32 left = (f32)region.frames[voice.position * 2] / 32768.0f;
            const f32 right = (f32)region.frames[voice.position * 2 + 1] / 32768.0f;
            this->scratch[frame * 2] += left * voice.gain * this->masterGain;
            this->scratch[frame * 2 + 1] += right * voice.gain * this->masterGain;
            voice.position++;
        }
        if (voice.position >= region.count)
        {
            voice.active = false;
        }
    }

    // The music is mixed at the mixer's own rate, with the effects, before any resampling.
    if (this->bgm)
    {
        this->bgm->Mix(this->scratch.data(), sourceFrames);
    }
    if (this->midi)
    {
        this->midi->Mix(this->scratch.data(), sourceFrames, this->masterGain);
    }

    if (sourceFrames == frames || deviceRate == 0)
    {
        memcpy(out, this->scratch.data(), (size_t)frames * 2 * sizeof(f32));
        return;
    }

    // Linear interpolation, carrying the last frame so the seam between blocks does not click.
    const f64 step = (f64)kMixerRate / (f64)deviceRate;
    f64 position = 0.0;
    for (u32 frame = 0; frame < frames; frame++)
    {
        const u32 leftIndex = (u32)position;
        const f32 fraction = (f32)(position - leftIndex);
        f32 a0 = this->lastLeft, a1 = this->lastRight;
        f32 b0 = this->scratch[0], b1 = this->scratch[1];
        if (leftIndex + 1 < sourceFrames)
        {
            a0 = this->scratch[leftIndex * 2];
            a1 = this->scratch[leftIndex * 2 + 1];
            b0 = this->scratch[(leftIndex + 1) * 2];
            b1 = this->scratch[(leftIndex + 1) * 2 + 1];
        }
        out[frame * 2] = a0 + (b0 - a0) * fraction;
        out[frame * 2 + 1] = a1 + (b1 - a1) * fraction;
        position += step;
    }
    this->lastLeft = this->scratch[(sourceFrames - 1) * 2];
    this->lastRight = this->scratch[(sourceFrames - 1) * 2 + 1];
}
