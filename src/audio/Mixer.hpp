#pragma once

#include "core/inttypes.hpp"

#include <atomic>

struct BgmStream;
struct MidiSynth;
#include <vector>

// The sound effects, mixed.
//
// Every effect is already in memory at the mixer's own format, so playing one is a pointer and a
// counter: no decoding, no file, no allocation, and nothing that can block the thread that fires a
// bullet. The game thread pushes a number into a lock-free queue and returns; the audio thread drains
// it at the top of its block.
struct SoundMixer
{
    static const i32 kVoices = 32;
    static const i32 kQueue = 64;

    struct Region
    {
        const i16 *frames = nullptr;
        u32 count = 0;
    };

    struct Sound
    {
        i32 region = -1;
        f32 gain = 1.0f;
        i32 priority = 0;
    };

    struct Voice
    {
        i32 region = -1;
        u32 position = 0;
        f32 gain = 1.0f;
        bool active = false;
    };

    // Takes ownership of the packed buffer and the tables.
    bool Load(const char *tomlPath, const char *packPath);

    // Called from the game thread.
    void Trigger(i32 soundIndex);
    void SetSfxGain(f32 gain) { this->sfxGain = gain; }
    void SetMusicGain(f32 gain) { this->musicGain = gain; }
    void SetBgm(BgmStream *stream) { this->bgm = stream; }
    void SetMidi(MidiSynth *synth) { this->midi = synth; }

    // Called on the audio thread. `rate` is the device's rate; the mixer's own is 44100.
    void Render(f32 *out, u32 frames, u32 deviceRate);

    bool Ready() const { return !this->regions.empty(); }

private:
    void DrainQueue();

    std::vector<u8> packBytes;      // the file as it was read
    std::vector<Region> regions;
    std::vector<Sound> sounds;
    Voice voices[kVoices];
    f32 sfxGain = 1.0f;
    f32 musicGain = 1.0f;
    BgmStream *bgm = nullptr;
    MidiSynth *midi = nullptr;

    // A single producer and a single consumer: the game thread writes `head`, the audio thread writes
    // `tail`, and neither ever waits for the other.
    std::atomic<u32> pending[kQueue];
    std::atomic<u32> head{0};
    std::atomic<u32> tail{0};

    // One source frame of the previous block, so the resampler does not click at the seam.
    f32 lastLeft = 0.0f;
    f32 lastRight = 0.0f;
    std::vector<f32> scratch;
};
