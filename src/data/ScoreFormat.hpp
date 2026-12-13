#pragma once

#include <string>

#include "core/inttypes.hpp"

// Text form of `score.toml`.
//
// The file is one TOML document: `[[high_score]]`, `[[spell_card]]`, `[[clear]]`,
// `[[practice]]`, `[last_name]`, `[play_stats]` + `[[play_stats_row]]`, `[version]`.
// Decode() turns it back into the same chunk stream the existing Parse* functions walk, so
// the rest of ResultScreen did not change; Encode() turns that chunk stream into text.
namespace ScoreFormat
{
// Builds a heap chunk stream (Th7k chunks, no ScoreDatRaw header). The caller owns it.
bool Decode(const char *text, u32 size, u8 **chunks, i32 *length);

// Encodes a chunk stream into TOML. `chunks`/`length` are the stream after the old
// ScoreDatRaw header.
std::string Encode(const u8 *chunks, i32 length);
} // namespace ScoreFormat
