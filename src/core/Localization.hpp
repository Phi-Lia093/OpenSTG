#pragma once

#include "core/inttypes.hpp"

#include <string>

// Player-visible localization.
//
// UI strings are key/value lines under assets/lang/<locale>/ui.txt. Assets whose structure
// differs between languages (MSG/END/Music Room) live in the same locale directory and are
// selected through Loc::Asset().
namespace Loc
{
bool Initialize();
void Shutdown();

const std::string &Current();
std::string Get(const std::string &key);
std::string Asset(const char *relativePath);
std::string Spellcard(i32 index);
} // namespace Loc
