// The sound card, as the rest of the game sees it.
//
// Everything above this line asks for a sound by number and for music by track, and nothing above it
// knows what a backend is or whether the music is coming from an archive or a soundfont. That is the
// point: the device, the mixing and the two music sources are all behind one call.

#include "audio/AudioService.hpp"

#include "audio/AudioBackend.hpp"
#include "audio/BgmStream.hpp"
#include "audio/EmbeddedSoundfont.hpp"
#include "audio/MidiSynth.hpp"
#include "data/AssetStore.hpp"
#include "audio/Mixer.hpp"
#include "core/Log.hpp"

#include <string.h>

AudioService g_AudioService;
static AudioBackend *g_backend = nullptr;
static SoundMixer g_mixer;
static BgmStream g_bgm;
static MidiSynth g_midi;
static MidiFile g_midiFiles[16];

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
    g_mixer.Render(out, frames, g_backend ? g_backend->DeviceRate() : kRate);
}

ZunResult AudioService::Init()
{
    // The soundfont is data in the executable, so this is a pointer and a length rather than a file.
    Log::Info("audio: soundfont %u bytes embedded\n", (unsigned)SoundfontSize());
    return InitDevice();
}

ZunResult AudioService::InitDevice()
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

    // The effects are one packed buffer at one format, so this is a read and no decoding.
    // The music is streamed from the archive, so loading it costs one file open and the index.
    if (!g_bgm.Load())
    {
        Log::Info("audio: no music; effects only\n");
    }
    g_bgm.SetGain(this->bgmVolume);
    g_mixer.SetBgm(&g_bgm);

    // The MIDI music is synthesised from the soundfont embedded in the executable.
    if (!g_midi.Load(SoundfontBytes(), SoundfontSize()))
    {
        Log::Info("audio: no soundfont; MIDI music will be silent\n");
    }
    g_mixer.SetMidi(&g_midi);

    if (!g_mixer.Load("audio/se.toml", "audio/se.pcm"))
    {
        Log::Info("audio: the effects are missing; music only\n");
    }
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
    g_bgm.Update();
}

void AudioService::PlaySfx(i32 idx)
{
    g_mixer.Trigger(idx);
}

void AudioService::PlayBgm(i32 bgmId)
{
    if ((MusicMode)g_Supervisor.cfg.musicMode == MUSIC_OFF)
    {
        return;
    }
    g_bgm.Play(bgmId);
}

void AudioService::PreloadBgm(i32 slot, const char *name)
{
    if (slot < 0 || slot >= 16 || !name)
    {
        return;
    }
    // Nothing is loaded -- the track is streamed when it is played -- but which track a slot holds is
    // exactly what the game's numbers mean.
    snprintf(this->slotNames[slot], sizeof(this->slotNames[slot]), "%s", name);
    this->midiLoaded[slot] = false;
}

void AudioService::LoadMidiSlot(i32 slot)
{
    if (this->midiLoaded[slot] || this->slotNames[slot][0] == 0)
    {
        return;
    }
    // The slot holds the name of the PCM form; the MIDI form is the same name, other extension.
    char name[256];
    snprintf(name, sizeof(name), "%s", this->slotNames[slot]);
    char *extension = strrchr(name, '.');
    if (extension)
    {
        snprintf(extension, 8, ".mid");
    }
    const char *slash = strrchr(name, '/');
    const char *bare = slash ? slash + 1 : name;

    char assetPath[288];
    snprintf(assetPath, sizeof(assetPath), "audio/midi/%s", bare);

    u32 size = 0;
    u8 *bytes = AssetStore::Read(assetPath, &size);
    if (!bytes)
    {
        Log::Info("audio: %s is missing\n", bare);
        return;
    }
    g_midiFiles[slot] = MidiFile();
    this->midiLoaded[slot] = g_midiFiles[slot].Load(bytes, size);
    free(bytes);
}

void AudioService::PlayLoadedBgm(i32 slot)
{
    if (slot < 0 || slot >= 16 || this->slotNames[slot][0] == 0)
    {
        return;
    }
    if ((MusicMode)g_Supervisor.cfg.musicMode == MUSIC_MIDI)
    {
        this->LoadMidiSlot(slot);
        if (!g_midiFiles[slot].tracks.empty())
        {
            g_bgm.Stop();
            g_midi.Play(&g_midiFiles[slot]);
            return;
        }
    }
    g_midi.Stop();
    g_bgm.Play(g_bgm.Find(this->slotNames[slot]));
}

void AudioService::PlayBgmByName(const char *name)
{
    if ((MusicMode)g_Supervisor.cfg.musicMode == MUSIC_OFF)
    {
        return;
    }
    if ((MusicMode)g_Supervisor.cfg.musicMode == MUSIC_MIDI)
    {
        this->PreloadBgm(15, name);
        this->PlayLoadedBgm(15);
        return;
    }
    g_midi.Stop();
    g_bgm.Play(g_bgm.Find(name));
}

void AudioService::StopBgm()
{
    g_bgm.Stop();
    g_midi.Stop();
}

void AudioService::FadeOutBgm(f32 seconds)
{
    // Both forms fade: which one is playing is the mode's business, not the caller's.
    g_bgm.FadeOut(seconds);
    g_midi.FadeOut(seconds);
}

void AudioService::SetVolumes(f32 bgm, f32 se)
{
    this->bgmVolume = bgm;
    this->seVolume = se;
    g_mixer.SetSfxGain(se);
    g_mixer.SetMusicGain(bgm);
    g_bgm.SetGain(bgm);
}
