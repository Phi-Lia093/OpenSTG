#include "core/BackendLog.hpp"

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>

#include <SDL3/SDL_stdinc.h>

#include "game/EnemyManager.hpp"
#include "script/EclManager.hpp"

namespace BackendLog
{
namespace
{
bool g_enabled = false;
bool g_read = false;
u32 g_frame = 0;
FILE *g_file = nullptr;
bool g_openAttempted = false;

FILE *Out()
{
    if (!g_openAttempted)
    {
        g_openAttempted = true;
        g_file = fopen("backend_log.txt", "w");
    }
    return g_file;
}

bool Read()
{
    const char *setting = SDL_getenv("TH07_BACKEND_LOG");
    return setting != nullptr && setting[0] == '1';
}

// One line, and flushed.
//
// A run is killed rather than closed as often as not -- the game is being watched, not scripted --
// and a buffered tail would be exactly the part worth reading. The two runs also never stop at the
// same frame, so a comparison reads whatever each produced and stops at the shorter.
void Put(const char *whole)
{
    FILE *file = Out();
    if (!file)
    {
        return;
    }
    fputs(whole, file);
    fputc('\n', file);
    fflush(file);
}
} // namespace

bool Enabled()
{
    if (!g_read)
    {
        g_read = true;
        g_enabled = Read();
    }
    return g_enabled;
}

void AdvanceFrame()
{
    if (Enabled())
    {
        g_frame++;
    }
}

u32 Frame()
{
    return g_frame;
}

void Line(const char *system, const char *what, const char *format, ...)
{
    if (!Enabled())
    {
        return;
    }
    char fields[512];
    va_list args;
    va_start(args, format);
    vsnprintf(fields, sizeof(fields), format, args);
    va_end(args);

    char whole[640];
    snprintf(whole, sizeof(whole), "%u %s %s %s", (unsigned)g_frame, system, what, fields);
    Put(whole);
}

void Anm(const char *call, i32 slot, i32 anmIdx, const char *format, ...)
{
    if (!Enabled())
    {
        return;
    }
    char fields[384];
    va_list args;
    va_start(args, format);
    vsnprintf(fields, sizeof(fields), format, args);
    va_end(args);

    // Which view model it is, and which animation was asked for. Not an address: two runs of the
    // same binary put the same objects elsewhere, and a trace naming one cannot be compared with the
    // other. `slot` is a small number the caller derives from the object it owns.
    char whole[560];
    snprintf(whole, sizeof(whole), "%u anm %s slot=%d anm=%d %s", (unsigned)g_frame, call,
             (int)slot, (int)anmIdx, fields);
    Put(whole);
}

void Instruction(Enemy *enemy, i32 subId, EclRawInstr *instr, i32 argCount, const char *name)
{
    if (!Enabled() || !enemy || !instr)
    {
        return;
    }
    char whole[768];
    int used = snprintf(whole, sizeof(whole), "%u ecl sub=%d t=%d %s mask=%04x args=",
                        (unsigned)g_frame, (int)subId,
                        (int)enemy->currentContext.time.current, name,
                        (unsigned)instr->paramMask);
    for (i32 index = 0; index < argCount && used < 700; index++)
    {
        used += snprintf(whole + used, sizeof(whole) - used, "%s%08x", index ? "," : "",
                         (unsigned)instr->args[index].u);
    }

    // Where the enemy was. An instruction's arguments are what the file says; its position is what the
    // enemy has become, and a branch on a position decides differently when the two runs disagree
    // about it. Written in thousandths so that a line stays stable to compare and small to read.
    used += snprintf(whole + used, sizeof(whole) - used, " at=%d,%d",
                     (int)(enemy->pos.x * 1000.0f), (int)(enemy->pos.y * 1000.0f));
    Put(whole);
}

void Shutdown()
{
    if (g_file)
    {
        fclose(g_file);
        g_file = nullptr;
    }
    g_openAttempted = false;
}
} // namespace BackendLog
