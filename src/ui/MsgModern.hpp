#pragma once

#include "core/inttypes.hpp"

#include <string>

// Declarative dialogue data. JSON is the source; the loader rebuilds the legacy
// message byte layout because Gui's dialogue VM still walks MsgRawInstr.
namespace MsgModern
{
bool Load(const char *path, u8 **outData, u32 *outSize, std::string &error);
}
