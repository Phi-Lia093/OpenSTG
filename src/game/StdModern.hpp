#pragma once

#include "core/inttypes.hpp"

#include <string>

// Declarative stage data (stage geometry + camera/fog script).
//
// The public entry point returns a legacy-compatible in-memory layout because Stage's
// renderer and object walker still operate on the StdRaw* structures; JSON is the source
// of truth and no binary .std file is opened.
namespace StdModern
{
bool Load(const char *stdPath, u8 **outData, u32 *outSize, std::string &error);
}
