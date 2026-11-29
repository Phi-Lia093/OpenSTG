#pragma once

#include "core/inttypes.hpp"

// Instruction names, by opcode, for reporting a script's execution as text.
namespace EclOpcodeNames
{
constexpr i32 ECL_OPCODE_COUNT = 162;
extern const char *const kNames[ECL_OPCODE_COUNT];

inline const char *Of(i32 opcode)
{
    if (opcode >= 0 && opcode < ECL_OPCODE_COUNT && kNames[opcode])
    {
        return kNames[opcode];
    }
    return "?";
}
} // namespace EclOpcodeNames
