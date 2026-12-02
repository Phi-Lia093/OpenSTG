// The sound card, as the rest of the game sees it.
//
// Everything above this line asks for a sound by number and for music by track, and nothing above it
// knows what a backend is or whether the music is coming from an archive or a soundfont. That is the
// point: the device, the mixing and the two music sources are all behind one call.

#include "audio/AudioService.hpp"

#include "audio/AudioBackend.hpp"
#include "core/Log.hpp"

#include <string.h>

AudioService g_AudioService;
static AudioBackend *g_backend = nullptr;

AudioService &AudioService::Get()
{
    return g_AudioService;
}

// The mixer's format. Fixed, because both music sources and every sound effect are brought to it.
static const u32 kRate = 44100;
static const u32 kChannels = 2;

// What the backend pulls from, on the audio thread.
static void RenderFrames(f32 *out, u32 frames, void *user)
{
    (void)user;
    memset(out, 0, (size_t)frames * kChannels * sizeof(f32));
}

ZunResult AudioService::Init()
{
    // Called again whenever the chain is rebuilt. The device is opened once and kept.
    if (g_backend)
    {
        return ZUN_SUCCESS;
    }
    g_backend = CreateAudioBackend();
    if (!g_backend)
    {
        // No device: the game runs, silent. This is a machine with no sound card, not an error the
        // player should be stopped by.
        Log::Info("audio: running without a device\n");
        return ZUN_SUCCESS;
    }
    if (!g_backend->Open(kRate, kChannels))
    {
        Log::Info("audio: the device refused to open; running without sound\n");
        delete g_backend;
        g_backend = nullptr;
        return ZUN_SUCCESS;
    }
    g_backend->SetRender(RenderFrames, nullptr);
    return ZUN_SUCCESS;
}

void AudioService::Shutdown()
{
    if (!g_backend)
    {
        return;
    }
    g_backend->Close();
    delete g_backend;
    g_backend = nullptr;
}

void AudioService::Update()
{
}

void AudioService::PlaySfx(i32 idx)
{
    (void)idx;
}

void AudioService::PlayBgm(i32 bgmId)
{
    (void)bgmId;
}

void AudioService::StopBgm()
{
}

void AudioService::FadeOutBgm(f32 seconds)
{
    (void)seconds;
}

void AudioService::SetVolumes(f32 bgm, f32 se)
{
    this->bgmVolume = bgm;
    this->seVolume = se;
}
