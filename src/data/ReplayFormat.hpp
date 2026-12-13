#pragma once

#include <string>

#include "core/inttypes.hpp"

struct ReplayFile;
struct ReplayHeader;
struct ReplayData;
struct StageReplayData;

// Text form of a replay: TOML metadata plus run-length-encoded input streams.
//
// The file keeps the `.rpy` name but holds text. There is one `[[stage]]` per stage the
// replay covers, each with the per-stage header fields and two arrays:
//
//   runs = [frameCount, input, eventFlags, frameCount, input, eventFlags, ...]
//   fps  = [byte, byte, ...]
//
// The decoder expands the runs back into the fixed-size records the runtime already walks,
// and lays them out exactly like the old binary body so the rest of ReplayManager did not
// have to change. The encoder reads a live recording or a loaded replay and writes that text.
namespace ReplayFormat
{
// One stage as the encoder sees it. `inputBytes` and `fpsBytes` are the used sizes of the
// arrays, since a recording writes into fixed-capacity buffers.
struct StageView
{
    const StageReplayData *data;
    i32 inputBytes;
    const i8 *fps;
    i32 fpsBytes;
};

struct View
{
    const ReplayData *data;
    StageView stages[7];
};

std::string Encode(const View &view);

// Decodes `text`. The returned ReplayFile owns one heap block (`rawData`) holding the
// header, the replay data and the expanded stage/FPS streams. Null on any format error.
ReplayFile *Decode(const char *text, u32 size);
} // namespace ReplayFormat
