#pragma once

#include <string>
#include <vector>

#include "core/inttypes.hpp"

// Access to the game's data files.
//
// The original PBG4 archive and its original paths are gone. All data now lives as loose
// files under assets/ next to the executable.
//
// Lookup uses the path directly, e.g. "anm/ascii/animation.json" or "std/stage1.json".
namespace AssetStore
{
// Opens the asset container for this session.
//
// Requires an assets/ directory next to the executable. Returns false when it is missing or
// empty, which is fatal: the game has nothing to load.
bool Open();

// Releases whatever Open() acquired.
void Close();

// Reads a file into a freshly allocated buffer. Returns null when the file is missing;
// the caller frees the result with free(). `size` receives the byte count.
u8 *Read(const char *name, u32 *size);

// Whether a file is present, without reading it.
bool Exists(const char *name);

// Names of every file in the container, for diagnostics.
const std::vector<std::string> &List();
} // namespace AssetStore
