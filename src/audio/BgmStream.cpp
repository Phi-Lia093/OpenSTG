#include "audio/BgmStream.hpp"

#include "data/FileSystem.hpp"
#include "core/Log.hpp"
#include "data/AssetStore.hpp"

#include <SDL3/SDL_iostream.h>

#include <stdio.h>
#include <string.h>

#include <string>

namespace
{
const u32 kMixerRate = 44100;

bool ReadAsset(const char *name, std::vector<u8> &out)
{
    u32 size = 0;
    u8 *bytes = AssetStore::Read(name, &size);
    if (!bytes)
    {
        return false;
    }
    out.assign(bytes, bytes + size);
    free(bytes);
    return true;
}

// The index is written by tools/convert_bgm_fmt.py: an `[archive]` table and one `[[track]]` per track.
bool ParseIndex(const std::vector<u8> &text, std::vector<u32> &offsets, std::vector<u32> &lengths,
                std::vector<u32> &intros, std::vector<std::string> &names)
{
    const std::string body((const char *)text.data(), text.size());
    size_t at = 0;
    while ((at = body.find("[[track]]", at)) != std::string::npos)
    {
        const size_t end = body.find("[[track]]", at + 9);
        const std::string block = body.substr(at, end == std::string::npos ? std::string::npos : end - at);
        auto number = [&block](const char *key) -> u32 {
            const size_t found = block.find(key);
            if (found == std::string::npos)
            {
                return 0;
            }
            const size_t equals = block.find('=', found);
            if (equals == std::string::npos)
            {
                return 0;
            }
            return (u32)strtoul(block.c_str() + equals + 1, nullptr, 10);
        };
        const size_t idAt = block.find("id = \"");
        if (idAt != std::string::npos)
        {
            const size_t from = idAt + 6;
            const size_t to = block.find('"', from);
            names.push_back(block.substr(from, to - from));
        }
        else
        {
            names.push_back(std::string());
        }
        offsets.push_back(number("offset"));
        lengths.push_back(number("bytes"));
        intros.push_back(number("intro_bytes"));
        at += 9;
    }
    return !offsets.empty();
}
} // namespace

bool BgmStream::Load()
{
    std::vector<u8> index;
    if (!ReadAsset("audio/bgm.toml", index))
    {
        Log::Info("audio: audio/bgm.toml is missing\n");
        return false;
    }

    std::vector<u32> offsets, lengths, intros;
    if (!ParseIndex(index, offsets, lengths, intros, this->names))
    {
        Log::Info("audio: the music index names no tracks\n");
        return false;
    }
    for (size_t i = 0; i < offsets.size(); i++)
    {
        Track track;
        track.offsetBytes = offsets[i];
        track.lengthBytes = lengths[i];
        track.introBytes = intros[i];
        this->tracks.push_back(track);
    }

    // The archive lives beside the executable, not in the asset store: it is far too large to read.
    const std::string path = FileSystem::GetBasePath("thbgm.dat");
    this->file = SDL_IOFromFile(path.c_str(), "rb");
    if (!this->file)
    {
        Log::Info("audio: %s is missing\n", path.c_str());
        this->tracks.clear();
        return false;
    }

    this->ring.assign(kRingBytes, 0);
    this->readPosition.store(0);
    this->writePosition.store(0);
    Log::Info("audio: %u tracks in %s\n", (unsigned)this->tracks.size(), path.c_str());
    return true;
}

i32 BgmStream::Find(const char *name) const
{
    if (!name)
    {
        return -1;
    }
    // The game names tracks by file, sometimes with a directory, so neither is part of the match.
    std::string wanted(name);
    const size_t slash = wanted.find_last_of("/\\");
    if (slash != std::string::npos)
    {
        wanted = wanted.substr(slash + 1);
    }
    const size_t dot = wanted.find('.');
    if (dot != std::string::npos)
    {
        wanted = wanted.substr(0, dot);
    }
    for (size_t index = 0; index < this->names.size(); index++)
    {
        if (this->names[index] == wanted)
        {
            return (i32)index;
        }
    }
    return -1;
}

void BgmStream::Close()
{
    if (this->file)
    {
        SDL_CloseIO(this->file);
        this->file = nullptr;
    }
    this->playing = false;
}

void BgmStream::SeekTo(u32 byteOffset)
{
    if (!this->file)
    {
        return;
    }
    SDL_SeekIO(this->file, (Sint64)byteOffset, SDL_IO_SEEK_SET);
}

void BgmStream::Play(i32 track)
{
    if (!this->Ready() || track < 0 || (size_t)track >= this->tracks.size())
    {
        return;
    }
    this->Stop();
    this->currentTrack = track;
    const Track &entry = this->tracks[track];
    this->trackIntro = entry.introBytes;
    this->trackEnd = entry.lengthBytes;
    this->SeekTo(entry.offsetBytes);
    this->playPosition = 0;
    this->fadeRemaining = 0.0f;
    this->paused = false;
    this->playing = true;
    this->Refill();
}

void BgmStream::Stop()
{
    this->playing = false;
    this->currentTrack = -1;
    this->readPosition.store(0);
    this->writePosition.store(0);
}

void BgmStream::FadeOut(f32 seconds)
{
    this->fadeTotal = seconds * (f32)kMixerRate;
    this->fadeRemaining = this->fadeTotal;
}

// The game thread keeps the ring ahead of the audio thread.
void BgmStream::Update()
{
    if (this->playing)
    {
        this->Refill();
    }
}

void BgmStream::Refill()
{
    if (!this->file || !this->playing)
    {
        return;
    }
    const u32 write = this->writePosition.load(std::memory_order_relaxed);
    const u32 read = this->readPosition.load(std::memory_order_acquire);
    u32 free = kRingBytes - (write - read);
    if (free == 0)
    {
        return;
    }

    // Chunked so that a very full ring does not mean one enormous read.
    while (free >= 4096)
    {
        const u32 chunk = free < 65536 ? free : 65536;
        const u32 index = write % kRingBytes;
        const u32 contiguous = kRingBytes - index;
        const u32 first = chunk < contiguous ? chunk : contiguous;

        const size_t got = SDL_ReadIO(this->file, this->ring.data() + index, first);
        if (got == 0)
        {
            // The track ended: go back to its loop point.
            this->SeekTo(this->tracks[this->currentTrack].offsetBytes + this->trackIntro);
            continue;
        }
        if (got < first)
        {
            this->writePosition.store(write + (u32)got, std::memory_order_release);
            break;
        }
        if (chunk > first)
        {
            SDL_ReadIO(this->file, this->ring.data(), chunk - first);
        }
        this->writePosition.store(write + chunk, std::memory_order_release);
        this->playPosition += chunk;
        free -= chunk;

        // Loop at the track's end, at the byte the index calls the introduction's length.
        if (this->playPosition >= this->trackEnd)
        {
            this->SeekTo(this->tracks[this->currentTrack].offsetBytes + this->trackIntro);
            this->playPosition = this->trackIntro;
        }
        break;
    }
}

void BgmStream::Mix(f32 *out, u32 frames)
{
    if (!this->playing || this->paused)
    {
        return;
    }
    const u32 read = this->readPosition.load(std::memory_order_relaxed);
    const u32 write = this->writePosition.load(std::memory_order_acquire);
    u32 available = write - read;
    if (available < 4)
    {
        return;
    }
    u32 framesAvailable = available / 4;
    const u32 count = framesAvailable < frames ? framesAvailable : frames;

    u32 index = read % kRingBytes;
    for (u32 frame = 0; frame < count; frame++)
    {
        const i16 left = *(const i16 *)(this->ring.data() + index);
        const i16 right = *(const i16 *)(this->ring.data() + index + 2);
        f32 scale = this->gain;
        if (this->fadeRemaining > 0.0f)
        {
            scale *= this->fadeRemaining / this->fadeTotal;
            this->fadeRemaining -= 1.0f;
        }
        out[frame * 2] += (f32)left / 32768.0f * scale;
        out[frame * 2 + 1] += (f32)right / 32768.0f * scale;
        index = (index + 4) % kRingBytes;
    }
    this->readPosition.store(read + count * 4, std::memory_order_release);
}
