#pragma once

#include "core/inttypes.hpp"

#include <atomic>
#include <string>
#include <vector>

struct SDL_IOStream;

// The music, streamed from the archive.
//
// The archive is four hundred megabytes of PCM, so it is never held in memory: a track is an offset and
// a length, and a ring buffer holds the next second of it. The game thread keeps the ring full; the audio
// thread only copies out of it, because reading a file on the audio thread is how a game drops a frame.
//
// A track is an introduction followed by a body that repeats: playback runs to the end of the track and
// then returns to `intro`, which is what makes stage music loop without replaying its opening.
struct BgmStream
{
    // Reads `audio/bgm.toml` and opens the archive beside the executable.
    bool Load();
    void Close();

    // Game thread.
    void Play(i32 track);
    void Stop();
    void SetPaused(bool paused) { this->paused = paused; }
    void FadeOut(f32 seconds);
    void Update();                       // keeps the ring full

    // Audio thread.
    void Mix(f32 *out, u32 frames);

    bool Ready() const { return this->file != nullptr && !this->tracks.empty(); }

    // A track by its name in the index, e.g. "th07_01.wav"; -1 when there is no such track.
    i32 Find(const char *name) const;
    void SetGain(f32 gain) { this->gain = gain; }

private:
    void Refill();
    void SeekTo(u32 byteOffset);

    struct Track
    {
        u32 offsetBytes = 0;
        u32 lengthBytes = 0;
        u32 introBytes = 0;
    };

    std::vector<Track> tracks;
    std::vector<std::string> names;
    SDL_IOStream *file = nullptr;
    i32 currentTrack = -1;

    // A second of stereo sixteen-bit audio.
    static const u32 kRingBytes = 44100 * 4 * 2;
    std::vector<u8> ring;
    std::atomic<u32> readPosition{0};   // written by the audio thread
    std::atomic<u32> writePosition{0};  // written by the game thread

    u32 playPosition = 0;               // where the track is being written from
    u32 trackEnd = 0;
    u32 trackIntro = 0;
    bool playing = false;
    bool paused = false;
    f32 gain = 1.0f;

    // A fade in progress, in frames remaining, on the audio thread.
    f32 fadeRemaining = 0.0f;
    f32 fadeTotal = 0.0f;
};
