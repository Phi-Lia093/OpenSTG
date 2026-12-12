#pragma once

#include <cstddef>

#include "core/inttypes.hpp"

struct SDL_IOStream;

// Binaries carried inside the executable.
//
// The font the game draws text with is 8.8 MB. Shipping it as a loose file next to the
// executable makes the install look unfinished, so it is compiled in as read-only data.
//
// It arrives the same way the soundfont does: tools/embed_binary.py writes an object file
// with the bytes in a read-only section and two symbols naming its extent. An object file
// is understood by every linker this project builds with, which a resource script is not --
// and it needs no platform header in the program that reads it, so this file is identical
// on every target.
//
// A build that embedded no font falls back to `msgothic.ttc` beside the executable; see
// OpenFontStream.
namespace EmbeddedAssets
{
// The name of the symbol pair the font object defines. Kept here so the build script and
// the code agree on one spelling.
#define TH07_EMBEDDED_FONT_SYMBOL th07_font

// The font used for all text, or null when it was not embedded. The pointer stays valid
// for the life of the process: it names a section in the image, not a copy.
const void *FontData();
u32 FontSize();

// A read stream over the font. Uses the embedded copy when there is one and falls back to
// the file next to the executable when there is not. Returns null when neither is
// available; the caller closes the stream.
SDL_IOStream *OpenFontStream();
} // namespace EmbeddedAssets
