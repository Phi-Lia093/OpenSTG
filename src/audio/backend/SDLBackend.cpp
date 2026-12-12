// The device backend: SDL3's audio API, on every platform.
//
// The game needs one thing from a device -- a callback that fills a buffer with 32-bit
// stereo float at the mixer's rate -- and SDL3 provides exactly that. Letting SDL own the
// platform audio path means this file contains no platform API at all: no COM, no event
// handles, no thread, no header beyond SDL's. The same source drives WASAPI on Windows,
// ALSA/PulseAudio on Linux and CoreAudio on macOS, and the platform's own mixing rules are
// SDL's business rather than a second implementation's.
//
// The mixer produces 44100 Hz stereo float. A device that will not take that rate is given
// an SDL_AudioStream to convert into, which is the only resampling in the path.

#include "audio/AudioBackend.hpp"

#include <SDL3/SDL_audio.h>
#include <SDL3/SDL_init.h>

#include "core/Log.hpp"

namespace
{
// The largest block the callback fills at once. 2048 frames is 46 ms, far more than any
// device asks for in one go, so an ordinary callback is a single pass.
constexpr u32 kMaxFrames = 2048;

class SDLAudioBackend final : public AudioBackend
{
public:
    ~SDLAudioBackend() override { Close(); }

    bool Open(u32 rate, u32 channels) override
    {
        // Subsystem initialisation is reference counted, so this is safe even if the window
        // has already brought it up.
        if (!SDL_InitSubSystem(SDL_INIT_AUDIO))
        {
            Log::Info("audio: SDL audio unavailable: %s\n", SDL_GetError());
            return false;
        }
        m_initSubsystem = true;

        // The format the mixer produces. Asking for it directly means SDL opens the device
        // at this rate when the hardware allows, and converts when it does not.
        SDL_AudioSpec wanted;
        wanted.format = SDL_AUDIO_F32;
        wanted.channels = (int)channels;
        wanted.freq = (int)rate;

        // A pull stream: SDL calls the callback when it wants data, which is the shape the
        // mixer is written against. The stream is paused until ResumeAudioStreamDevice.
        m_stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &wanted,
                                             StreamCallback, this);
        if (!m_stream)
        {
            Log::Info("audio: no output device: %s\n", SDL_GetError());
            Close();
            return false;
        }

        // What the device actually runs at. The stream's destination format is the device's,
        // so this is the rate the backend must report to the mixer.
        SDL_AudioSpec source{};
        SDL_AudioSpec destination{};
        if (SDL_GetAudioStreamFormat(m_stream, &source, &destination))
        {
            m_deviceRate = (u32)destination.freq;
            m_deviceChannels = (u32)destination.channels;
        }
        else
        {
            m_deviceRate = rate;
            m_deviceChannels = channels;
        }
        if (m_deviceRate == 0)
        {
            m_deviceRate = rate;
        }
        m_inputChannels = channels;

        if (!SDL_ResumeAudioStreamDevice(m_stream))
        {
            Log::Info("audio: the device refused to start: %s\n", SDL_GetError());
            Close();
            return false;
        }

        Log::Info("audio: sdl device %u Hz %u ch, mixer %u Hz %u ch\n", (unsigned)m_deviceRate,
                  (unsigned)m_deviceChannels, (unsigned)rate, (unsigned)channels);
        return true;
    }

    void Close() override
    {
        if (m_stream)
        {
            SDL_DestroyAudioStream(m_stream);
            m_stream = nullptr;
        }
        if (m_initSubsystem)
        {
            SDL_QuitSubSystem(SDL_INIT_AUDIO);
            m_initSubsystem = false;
        }
    }

    void SetRender(void (*fill)(f32 *, u32, void *), void *user) override
    {
        m_fillFunction = fill;
        m_user = user;
    }

    u32 DeviceRate() const override { return m_deviceRate; }

private:
    // Called on whichever thread SDL runs the device on: it must not allocate or lock.
    static void SDLCALL StreamCallback(void *userdata, SDL_AudioStream *stream, int additional,
                                       int total)
    {
        auto *self = static_cast<SDLAudioBackend *>(userdata);
        (void)total;
        if (!self)
        {
            return;
        }
        self->Render(stream, additional);
    }

    void Render(SDL_AudioStream *stream, int additionalBytes)
    {
        // `additional` is a count of *unconverted* bytes: it is the amount the device needs,
        // expressed in the mixer's format. Converting it with the mixer's own frame size is
        // therefore correct even when the device runs at another rate or channel count --
        // SDL resamples after this point.
        if (additionalBytes <= 0 || m_inputChannels == 0)
        {
            return;
        }
        const u32 frameBytes = m_inputChannels * (u32)sizeof(f32);
        u32 frames = (u32)additionalBytes / frameBytes;
        if (frames == 0)
        {
            return;
        }

        // Filled in chunks so the block never leaves the stack: the audio thread cannot
        // allocate.
        f32 block[kMaxFrames * 2];
        u32 done = 0;
        while (done < frames)
        {
            u32 chunk = frames - done;
            if (chunk > kMaxFrames)
            {
                chunk = kMaxFrames;
            }
            if (m_fillFunction)
            {
                m_fillFunction(block, chunk, m_user);
            }
            else
            {
                for (u32 i = 0; i < chunk * m_inputChannels; i++)
                {
                    block[i] = 0.0f;
                }
            }
            SDL_PutAudioStreamData(stream, block, (int)(chunk * frameBytes));
            done += chunk;
        }
    }

    SDL_AudioStream *m_stream = nullptr;
    bool m_initSubsystem = false;
    u32 m_deviceRate = 44100;
    u32 m_deviceChannels = 2;
    u32 m_inputChannels = 2;
    void (*m_fillFunction)(f32 *, u32, void *) = nullptr;
    void *m_user = nullptr;
};
} // namespace

AudioBackend *CreateAudioBackend()
{
    return new SDLAudioBackend();
}
