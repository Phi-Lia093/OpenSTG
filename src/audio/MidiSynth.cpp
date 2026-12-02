#include "audio/MidiSynth.hpp"

#include "core/Log.hpp"

#define TSF_IMPLEMENTATION
#include "tsf.h"

#include <string.h>

#include <algorithm>

namespace
{
const u32 kMixerRate = 44100;

u32 ReadBigEndian(const u8 *data, i32 bytes)
{
    u32 value = 0;
    for (i32 index = 0; index < bytes; index++)
    {
        value = (value << 8) | data[index];
    }
    return value;
}

u32 ReadVariable(const u8 *data, size_t size, size_t &cursor)
{
    u32 value = 0;
    while (cursor < size)
    {
        const u8 byte = data[cursor++];
        value = (value << 7) | (byte & 0x7F);
        if (!(byte & 0x80))
        {
            break;
        }
        if (value > 0x0FFFFFFF)
        {
            break;
        }
    }
    return value;
}
} // namespace

bool MidiFile::Load(const u8 *data, size_t size)
{
    if (size < 14 || memcmp(data, "MThd", 4) != 0)
    {
        return false;
    }
    const u32 headerLength = ReadBigEndian(data + 4, 4);
    const u32 format = ReadBigEndian(data + 8, 2);
    const u32 trackCount = ReadBigEndian(data + 10, 2);
    this->ticksPerQuarter = ReadBigEndian(data + 12, 2);
    if (this->ticksPerQuarter == 0)
    {
        return false;
    }
    (void)format;

    size_t cursor = 8 + headerLength;
    this->tracks.reserve(trackCount);
    for (u32 track = 0; track < trackCount && cursor + 8 <= size; track++)
    {
        if (memcmp(data + cursor, "MTrk", 4) != 0)
        {
            break;
        }
        const u32 length = ReadBigEndian(data + cursor + 4, 4);
        cursor += 8;
        const size_t end = std::min(size, cursor + length);

        std::vector<MidiEvent> events;
        u32 tick = 0;
        u8 runningStatus = 0;
        while (cursor < end)
        {
            tick += ReadVariable(data, end, cursor);
            if (cursor >= end)
            {
                break;
            }
            u8 status = data[cursor];
            if (status & 0x80)
            {
                cursor++;
                if (status < 0xF0)
                {
                    runningStatus = status;
                }
            }
            else
            {
                status = runningStatus;
            }

            if (status == 0xFF)
            {
                if (cursor >= end)
                {
                    break;
                }
                const u8 type = data[cursor++];
                const u32 metaLength = ReadVariable(data, end, cursor);
                if (type == 0x51 && metaLength == 3 && cursor + 3 <= end)
                {
                    this->tempo.push_back({tick, ReadBigEndian(data + cursor, 3)});
                }
                cursor += metaLength;
                continue;
            }
            if (status == 0xF0 || status == 0xF7)
            {
                const u32 sysexLength = ReadVariable(data, end, cursor);
                cursor += sysexLength;
                continue;
            }

            const u8 kind = status & 0xF0;
            const i32 wanted = (kind == 0xC0 || kind == 0xD0) ? 1 : 2;
            u8 first = 0;
            u8 second = 0;
            if (cursor < end)
            {
                first = data[cursor++];
            }
            if (wanted == 2 && cursor < end)
            {
                second = data[cursor++];
            }

            MidiEvent event;
            event.tick = tick;
            event.status = status;
            event.data1 = first;
            event.data2 = second;
            events.push_back(event);
            this->endTick = std::max(this->endTick, tick);
        }

        this->tracks.push_back(std::move(events));
        cursor = end;
    }

    if (this->tempo.empty())
    {
        this->tempo.push_back({0, 500000});
    }
    std::sort(this->tempo.begin(), this->tempo.end());
    Log::Info("midi: %u tracks, %u ticks, %u tempo changes\n", (unsigned)this->tracks.size(),
              (unsigned)this->endTick, (unsigned)this->tempo.size());
    return true;
}

bool MidiSynth::Load(const u8 *soundfont, size_t size)
{
    if (!soundfont || size == 0)
    {
        return false;
    }
    tsf *synth = tsf_load_memory(soundfont, (int)size);
    if (!synth)
    {
        Log::Info("midi: the soundfont could not be read\n");
        return false;
    }
    tsf_set_output(synth, TSF_STEREO_INTERLEAVED, (int)kMixerRate, 0.0f);
    this->soundfont = synth;
    Log::Info("midi: soundfont ready, %d presets\n", tsf_get_presetcount(synth));
    return true;
}

void MidiSynth::Close()
{
    if (this->soundfont)
    {
        tsf_close((tsf *)this->soundfont);
        this->soundfont = nullptr;
    }
    this->playing = false;
}

bool MidiSynth::Play(const MidiFile *file)
{
    if (!this->soundfont || !file || file->tracks.empty())
    {
        return false;
    }
    tsf_reset((tsf *)this->soundfont);
    this->file = file;
    this->sampleClock = 0;
    this->tempoIndex = 0;
    this->nextEvent.assign(file->tracks.size(), 0);
    this->playing = true;

    // Every channel at its default program, so a file that changes none still sounds.
    for (i32 channel = 0; channel < 16; channel++)
    {
        tsf_channel_set_presetnumber((tsf *)this->soundfont, channel, 0, 0);
    }
    return true;
}

void MidiSynth::Stop()
{
    if (this->soundfont)
    {
        tsf_note_off_all((tsf *)this->soundfont);
    }
    this->playing = false;
}

void MidiSynth::FadeOut(f32 seconds)
{
    this->fadeTotal = seconds * (f32)kMixerRate;
    this->fadeRemaining = this->fadeTotal;
}

void MidiSynth::Mix(f32 *out, u32 frames, f32 gain)
{
    if (!this->playing || !this->soundfont)
    {
        return;
    }
    tsf *synth = (tsf *)this->soundfont;

    // Where playback is, in ticks, given the tempo changes before it. Walked rather than accumulated so
    // that a tempo change cannot drift the mapping over a long track.
    auto tickAt = [this](f64 samples) -> u32 {
        f64 elapsed = 0.0;
        u32 tick = 0;
        u32 microseconds = 500000;
        for (const auto &change : this->file->tempo)
        {
            if (change.first <= tick)
            {
                microseconds = change.second;
                continue;
            }
            const f64 span = (f64)(change.first - tick) * (f64)microseconds * kMixerRate / 1000000.0 /
                             (f64)this->file->ticksPerQuarter;
            if (elapsed + span > samples)
            {
                break;
            }
            elapsed += span;
            tick = change.first;
            microseconds = change.second;
        }
        const f64 perTick = (f64)microseconds * kMixerRate / 1000000.0 / (f64)this->file->ticksPerQuarter;
        return tick + (u32)((samples - elapsed) / perTick);
    };

    // Render in small blocks so events land close to where they belong.
    const u32 block = 64;
    std::vector<short> blockBuffer((size_t)block * 2);
    u32 done = 0;
    while (done < frames)
    {
        const u32 count = std::min(block, frames - done);
        const u32 currentTick = tickAt((f64)this->sampleClock);

        // Apply every event due at or before the current tick.
        for (size_t track = 0; track < this->file->tracks.size(); track++)
        {
            const auto &events = this->file->tracks[track];
            while (this->nextEvent[track] < events.size() && events[this->nextEvent[track]].tick <= currentTick)
            {
                const MidiEvent &event = events[this->nextEvent[track]++];
                const i32 channel = event.status & 0x0F;
                switch (event.status & 0xF0)
                {
                case 0x90:
                    if (event.data2 == 0)
                    {
                        tsf_channel_note_off(synth, channel, event.data1);
                    }
                    else
                    {
                        tsf_channel_note_on(synth, channel, event.data1, event.data2 / 127.0f);
                    }
                    break;
                case 0x80:
                    tsf_channel_note_off(synth, channel, event.data1);
                    break;
                case 0xB0:
                    tsf_channel_midi_control(synth, channel, event.data1, event.data2);
                    break;
                case 0xC0:
                    tsf_channel_set_presetnumber(synth, channel, event.data1, channel == 9);
                    break;
                case 0xE0:
                    tsf_channel_set_pitchwheel(synth, channel,
                                               ((i32)event.data2 << 7 | event.data1) & 0x3FFF);
                    break;
                default:
                    break;
                }
            }
        }

        tsf_render_short(synth, blockBuffer.data(), (int)count, 0);
        for (u32 frame = 0; frame < count; frame++)
        {
            f32 scale = gain;
            if (this->fadeRemaining > 0.0f)
            {
                scale *= this->fadeRemaining / this->fadeTotal;
                this->fadeRemaining -= 1.0f;
            }
            out[(done + frame) * 2] += (f32)blockBuffer[frame * 2] / 32768.0f * scale;
            out[(done + frame) * 2 + 1] += (f32)blockBuffer[frame * 2 + 1] / 32768.0f * scale;
        }
        done += count;
        this->sampleClock += count;

        // The file loops as a whole: there are no loop markers in these files.
        const f64 endSamples = (f64)this->file->endTick * (f64)500000.0 * kMixerRate / 1000000.0 /
                               (f64)this->file->ticksPerQuarter;
        if ((f64)this->sampleClock >= endSamples)
        {
            tsf_note_off_all(synth);
            this->sampleClock = 0;
            this->nextEvent.assign(this->file->tracks.size(), 0);
        }
    }
}
