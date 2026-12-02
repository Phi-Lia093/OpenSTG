#pragma once

#include "core/ZunResult.hpp"
#include "audio/SoundIdx.hpp"
#include "core/inttypes.hpp"
#include "core/Supervisor.hpp"

// What the game asks of the sound card.
//
// One place to call, so that nothing else in the game knows whether the music is a streamed PCM archive
// or a soundfont played from a MIDI file, and nothing else knows what a backend is.
struct AudioService
{
    static AudioService &Get();

    ZunResult Init();
    ZunResult InitDevice();
    void Shutdown();

    // Called once per frame by the window's loop: advances the music stream and hands the mixer any
    // sound that was triggered since the last frame.
    void Update();

    void PlaySfx(i32 idx);

    void PlayBgm(i32 bgmId);

    // The game's indirection: a slot holds a track name, and a slot number is what it passes around.
    void PreloadBgm(i32 slot, const char *name);
    void PlayLoadedBgm(i32 slot);

private:
    void LoadMidiSlot(i32 slot);
    bool midiLoaded[16] = {};

public:
    void PlayBgmByName(const char *name);
    void StopBgm();
    void FadeOutBgm(f32 seconds);

    // The mode is the supervisor's setting; the service reads it rather than keeping a copy, because
    // a copy is how the options menu came to have no effect.
    MusicMode GetMusicMode() const { return (MusicMode)g_Supervisor.cfg.musicMode; }

    void SetVolumes(f32 bgm, f32 se);

private:
    char slotNames[16][256] = {};
    f32 bgmVolume = 1.0f;
    f32 seVolume = 1.0f;
};

extern AudioService g_AudioService;
