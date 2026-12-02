#pragma once

#include "core/inttypes.hpp"

// The soundfont, as bytes in the executable's data section.
//
// It is placed there by tools/embed_binary.py, which writes an object file rather than a resource: a
// resource script is a Windows feature, and the same bytes would have to be embedded three different
// ways for three platforms. An object file is understood by every linker, and this is the only place
// that has to know it exists.
extern "C" const unsigned char soundfont_data[];
extern "C" const unsigned char soundfont_data_end[];

inline const unsigned char *SoundfontBytes()
{
    return soundfont_data;
}

inline size_t SoundfontSize()
{
    return (size_t)(soundfont_data_end - soundfont_data);
}
