#pragma once

#include <string>

// Encode UTF-8 back to the Shift-JIS byte stream the original text renderer expects.
// Unrepresentable characters become '?'.
std::string utf8ToSjis(const std::string &input);
