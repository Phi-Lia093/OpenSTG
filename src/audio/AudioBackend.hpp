#pragma once

#include "core/inttypes.hpp"

// Where the mixer's output goes.
//
// The mixer produces one format and the backend is responsible for getting it to the device, including
// resampling when the device will not take it. A backend is opened once, pulls from a render callback
// on its own thread, and is closed when the game ends.
//
// The callback runs on the audio thread: it must not allocate, lock, or touch anything the game thread
// may be writing without a queue between them.
struct AudioBackend
{
    virtual ~AudioBackend() = default;

    // `rate` and `channels` describe what the callback produces.
    virtual bool Open(u32 rate, u32 channels) = 0;
    virtual void Close() = 0;

    virtual void SetRender(void (*fill)(f32 *out, u32 frames, void *user), void *user) = 0;

    // What the device actually runs at, which the backend resamples from `rate` to.
    virtual u32 DeviceRate() const = 0;
};

// The device on this machine. Only the sound card's own interface is implemented; a platform without
// one gets a backend that opens nothing and the game runs silent.
AudioBackend *CreateAudioBackend();
