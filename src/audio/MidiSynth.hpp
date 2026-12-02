#pragma once

#include "core/inttypes.hpp"

#include <vector>

// The music as the original stored it: a standard MIDI file, and a soundfont to play it with.
//
// The file is only data -- tracks of timed events -- and playing it is a matter of walking those events
// as the sample clock reaches their tick. That separation is what allows the same music to be offered
// in two forms: streamed PCM, or synthesised from the MIDI and the soundfont embedded in the executable.

struct MidiEvent
{
    u32 tick = 0;
    u8 status = 0;
    u8 data1 = 0;
    u8 data2 = 0;
};

struct MidiFile
{
    std::vector<std::vector<MidiEvent>> tracks;
    // Tick to microseconds-per-quarter-note, in the order they occur.
    std::vector<std::pair<u32, u32>> tempo;
    u32 ticksPerQuarter = 96;
    u32 endTick = 0;

    bool Load(const u8 *data, size_t size);
};

struct MidiSynth
{
    bool Load(const u8 *soundfont, size_t size);
    void Close();

    bool Play(const MidiFile *file);
    void Stop();
    void FadeOut(f32 seconds);

    // Audio thread: synthesises `frames` at the mixer's rate into `out`, with `gain` applied.
    void Mix(f32 *out, u32 frames, f32 gain);

    bool Ready() const { return this->soundfont != nullptr; }

private:
    void* soundfont = nullptr;   // tsf*, kept opaque so the header does not need the library
    const MidiFile *file = nullptr;

    // Where playback is, in ticks and in samples into the current tick.
    u64 sampleClock = 0;
    u32 tempoIndex = 0;
    std::vector<size_t> nextEvent;
    bool playing = false;

    // A fade in progress, counted in frames on the audio thread.
    f32 fadeRemaining = 0.0f;
    f32 fadeTotal = 0.0f;
};
