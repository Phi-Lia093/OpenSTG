#pragma once

#include "core/inttypes.hpp"

#include <string>

// Ending scripts (.end) are a small text command stream. JSON is the source; the
// loader rebuilds that stream for the existing Ending parser.
namespace EndModern
{
bool Load(const char *path, char **outData, std::string &error, u32 *outSize = nullptr);
}
