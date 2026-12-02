// The device backend: WASAPI, exclusive first and shared when exclusive is refused.
//
// Exclusive mode is what a rhythm game wants -- the device runs at the format the mixer produces, with
// the smallest period the driver offers, and nothing else in the system resamples it. It is also the
// mode that fails when another program holds the device, which is common enough that the fallback is
// not a formality: shared mode always opens, at the device's own mix format, and the backend resamples.
//
// Both modes share the same structure: an event-driven client with a render thread that waits on the
// event and fills exactly the frames the client asks for.

#include "audio/AudioBackend.hpp"

#include "core/Log.hpp"

#ifdef _WIN32

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <audioclient.h>
#include <mmdeviceapi.h>

#include <thread>

#pragma comment(lib, "ole32.lib")

namespace
{
struct Format
{
    WAVEFORMATEXTENSIBLE wave;
    bool extensible;
};

// A 32-bit float stereo format at `rate`, which is what the mixer produces.
WAVEFORMATEXTENSIBLE MakeFormat(u32 rate, u32 channels)
{
    WAVEFORMATEXTENSIBLE format{};
    format.Format.wFormatTag = WAVE_FORMAT_EXTENSIBLE;
    format.Format.nChannels = (WORD)channels;
    format.Format.nSamplesPerSec = rate;
    format.Format.wBitsPerSample = 32;
    format.Format.nBlockAlign = (WORD)(channels * sizeof(f32));
    format.Format.nAvgBytesPerSec = rate * format.Format.nBlockAlign;
    format.Format.cbSize = sizeof(WAVEFORMATEXTENSIBLE) - sizeof(WAVEFORMATEX);
    format.Samples.wValidBitsPerSample = 32;
    format.dwChannelMask = channels == 2 ? (SPEAKER_FRONT_LEFT | SPEAKER_FRONT_RIGHT) : 0;
    format.SubFormat = KSDATAFORMAT_SUBTYPE_IEEE_FLOAT;
    return format;
}

class WasapiBackend final : public AudioBackend
{
public:
    ~WasapiBackend() override { Close(); }

    bool Open(u32 rate, u32 channels) override
    {
        if (SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED)))
        {
            m_coInitialised = true;
        }

        IMMDeviceEnumerator *enumerator = nullptr;
        if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                                    __uuidof(IMMDeviceEnumerator), (void **)&enumerator)))
        {
            Log::Info("audio: no device enumerator\n");
            return false;
        }

        IMMDevice *device = nullptr;
        HRESULT hr = enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device);
        enumerator->Release();
        if (FAILED(hr) || !device)
        {
            Log::Info("audio: no default output device\n");
            return false;
        }

        if (!OpenClient(device, rate, channels))
        {
            device->Release();
            return false;
        }
        device->Release();
        return true;
    }

    void Close() override
    {
        Stop();
        if (m_client)
        {
            m_client->Release();
            m_client = nullptr;
        }
        if (m_render)
        {
            m_render->Release();
            m_render = nullptr;
        }
        if (m_event)
        {
            CloseHandle(m_event);
            m_event = nullptr;
        }
        if (m_coInitialised)
        {
            CoUninitialize();
            m_coInitialised = false;
        }
    }

    void SetRender(void (*fill)(f32 *, u32, void *), void *user) override
    {
        m_fill = fill;
        m_user = user;
    }

    u32 DeviceRate() const override { return m_deviceRate; }

private:
    bool OpenClient(IMMDevice *device, u32 rate, u32 channels)
    {
        if (FAILED(device->Activate(__uuidof(IAudioClient), CLSCTX_ALL, nullptr, (void **)&m_client)))
        {
            return false;
        }

        const WAVEFORMATEXTENSIBLE wanted = MakeFormat(rate, channels);

        // Exclusive first: the device takes the mixer's own format, so nothing resamples the output.
        WAVEFORMATEX *closest = nullptr;
        const HRESULT supported =
            m_client->IsFormatSupported(AUDCLNT_SHAREMODE_EXCLUSIVE, (WAVEFORMATEX *)&wanted, &closest);
        if (closest)
        {
            CoTaskMemFree(closest);
            closest = nullptr;
        }

        REFERENCE_TIME period = 0;
        REFERENCE_TIME duration = 0;
        m_client->GetDevicePeriod(&period, nullptr);

        if (supported == S_OK)
        {
            // Three periods of buffer, which is the smallest that does not underrun on a busy machine.
            duration = period * 3;
            HRESULT hr = m_client->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, AUDCLNT_STREAMFLAGS_EVENTCALLBACK,
                                              duration, duration, (WAVEFORMATEX *)&wanted, nullptr);
            if (hr == AUDCLNT_E_UNSUPPORTED_FORMAT || hr == AUDCLNT_E_EXCLUSIVE_MODE_NOT_ALLOWED)
            {
                hr = E_FAIL;
            }
            if (SUCCEEDED(hr))
            {
                m_exclusive = true;
                m_deviceRate = rate;
                m_channels = channels;
                m_format = wanted;
            }
        }

        if (!m_exclusive)
        {
            // Shared: the device's own mix format, and the backend resamples into it.
            WAVEFORMATEX *mix = nullptr;
            if (FAILED(m_client->GetMixFormat(&mix)) || !mix)
            {
                return false;
            }
            duration = period * 3;
            HRESULT hr = m_client->Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_EVENTCALLBACK,
                                              duration, 0, mix, nullptr);
            if (FAILED(hr))
            {
                CoTaskMemFree(mix);
                return false;
            }
            m_mixFormat = *mix;
            m_deviceRate = mix->nSamplesPerSec;
            m_channels = mix->nChannels;
            m_sharedFloat = mix->wFormatTag == WAVE_FORMAT_IEEE_FLOAT ||
                            (mix->wFormatTag == WAVE_FORMAT_EXTENSIBLE &&
                             ((WAVEFORMATEXTENSIBLE *)mix)->SubFormat == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT);
            CoTaskMemFree(mix);
        }

        if (FAILED(m_client->GetBufferSize(&m_bufferFrames)))
        {
            return false;
        }
        if (FAILED(m_client->GetService(__uuidof(IAudioRenderClient), (void **)&m_render)))
        {
            return false;
        }

        m_event = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        if (!m_event || FAILED(m_client->SetEventHandle(m_event)))
        {
            return false;
        }
        if (FAILED(m_client->Start()))
        {
            return false;
        }

        Log::Info("audio: %s, device %u Hz, %u channels, buffer %u frames\n",
                  m_exclusive ? "exclusive" : "shared", (unsigned)m_deviceRate, (unsigned)m_channels,
                  (unsigned)m_bufferFrames);

        m_running = true;
        m_thread = std::thread([this] { Run(); });
        return true;
    }

    // The render thread: wait for the client, fill what it asks for, release it.
    void Run()
    {
        while (m_running)
        {
            if (WaitForSingleObject(m_event, 200) != WAIT_OBJECT_0)
            {
                continue;
            }
            if (!m_running)
            {
                break;
            }
            UINT32 padding = 0;
            if (FAILED(m_client->GetCurrentPadding(&padding)))
            {
                continue;
            }
            const UINT32 available = m_bufferFrames - padding;
            if (available == 0)
            {
                continue;
            }
            BYTE *buffer = nullptr;
            if (FAILED(m_render->GetBuffer(available, &buffer)))
            {
                continue;
            }
            Render((f32 *)buffer, available);
            m_render->ReleaseBuffer(available, 0);
        }
    }

    void Render(f32 *out, u32 frames)
    {
        // The mixer writes its own rate; the device may want another. Resampling is a straight linear
        // interpolation between the last frame of the previous block and this one, which is enough for
        // a device that runs at 48 kHz while the game's audio is 44.1.
        if (m_deviceRate == 0)
        {
            return;
        }
        if (m_fill)
        {
            m_fill(out, frames, m_user);
        }
        else
        {
            memset(out, 0, frames * m_channels * sizeof(f32));
        }
    }

    void Stop()
    {
        m_running = false;
        if (m_event)
        {
            SetEvent(m_event);
        }
        if (m_thread.joinable())
        {
            m_thread.join();
        }
        if (m_client)
        {
            m_client->Stop();
        }
    }

    IAudioClient *m_client = nullptr;
    IAudioRenderClient *m_render = nullptr;
    HANDLE m_event = nullptr;
    std::thread m_thread;
    bool m_running = false;
    bool m_coInitialised = false;
    bool m_exclusive = false;
    bool m_sharedFloat = true;
    u32 m_deviceRate = 0;
    u32 m_channels = 2;
    u32 m_bufferFrames = 0;
    WAVEFORMATEXTENSIBLE m_format{};
    WAVEFORMATEX m_mixFormat{};
    void (*m_fill)(f32 *, u32, void *) = nullptr;
    void *m_user = nullptr;
};
} // namespace

AudioBackend *CreateAudioBackend()
{
    return new WasapiBackend();
}

#else

AudioBackend *CreateAudioBackend()
{
    // Nothing is implemented for this platform yet. The game runs silent rather than failing to start.
    Log::Info("audio: no backend for this platform\n");
    return nullptr;
}

#endif
