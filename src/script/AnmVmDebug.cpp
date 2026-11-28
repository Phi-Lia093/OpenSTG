#include "script/AnmVmDebug.hpp"

#include <cstdarg>
#include <cstdio>
#include <cstdlib>

#include <SDL3/SDL_stdinc.h>

#include "script/AnmVm.hpp"

namespace AnmVmDebug
{
namespace
{
// The file grows by a few thousand lines a second when the game is busy, so it stops after
// enough to read. A few frames of every VM is the useful part; minutes of it is not.
//
// The bound has to be adjustable, because the interesting frames are not the first ones: by the
// time a bullet exists, tens of thousands of lines have gone on the menus and the stage background,
// and a fixed limit is long spent. TH07_ANM_DEBUG_LIMIT raises it.
constexpr int kDefaultLimit = 20000;

int Limit()
{
    static const int limit = []() {
        const char *setting = SDL_getenv("TH07_ANM_DEBUG_LIMIT");
        if (setting)
        {
            const int asked = SDL_atoi(setting);
            if (asked > 0)
            {
                return asked;
            }
        }
        return kDefaultLimit;
    }();
    return limit;
}

int g_written = 0;
// Notes are counted separately. They are the per-frame record of which path a slot took, and with
// the bound raised they fill the file before any VM state is written at all.
int g_notesWritten = 0;

bool ReadFlag()
{
    if (SDL_getenv("TH07_ANM_DEBUG"))
    {
        return true;
    }
    const char *setting = SDL_getenv("TH07_ANM_DUMP");
    return setting != nullptr && setting[0] == '1';
}
} // namespace

bool Enabled()
{
    // Read once: getenv on every VM every frame is a needless cost even when it returns the
    // same answer.
    static const bool enabled = ReadFlag();
    return enabled;
}

void Dump(AnmVm *vm)
{
    if (!Enabled())
    {
        return;
    }

    // An optional bound on what is recorded, by scale.
    //
    // A dump of everything is spent before the interesting frame arrives: every VM in the game is
    // written every frame from the first one, and the first few hundred frames are the menus. A
    // bound on scale records only the VMs whose size has gone wrong, however late they appear.
    static const float smallestScale = []() {
        const char *setting = SDL_getenv("TH07_ANM_DEBUG_SCALE_MIN");
        return setting ? (float)SDL_atof(setting) : 0.0f;
    }();
    if (smallestScale > 0.0f)
    {
        const float reached = (vm->scale.x < 0.0f ? -vm->scale.x : vm->scale.x);
        const float other = (vm->scale.y < 0.0f ? -vm->scale.y : vm->scale.y);
        if (reached < smallestScale && other < smallestScale)
        {
            return;
        }
    }

    if (g_written >= Limit())
    {
        return;
    }
    g_written++;

    FILE *file = fopen("anmvm.txt", "a");
    if (!file)
    {
        return;
    }

    // One line, every field that decides whether and where the sprite draws. `instr` is the
    // slot rather than an address, because the instructions are Lua and the pointer is a
    // packed entry-and-stream number. `grow` is the scale velocity, which is what turns a size
    // into a runaway one.
    fprintf(file,
            "%p slot=%-5d vis=%d act=%d a=%-3u spr=%-6d tex=%-3d "
            "pos=%.1f,%.1f sc=%.3f,%.3f grow=%.5f,%.5f t=%-5u intr=%d stop=%d instr=%p\n",
            (const void *)vm, (int)vm->anmFileIdx, (int)vm->visible, (int)vm->active,
            (unsigned)vm->color.bytes.a, (int)vm->activeSpriteIdx,
            (vm->sprite && vm->sprite->sourceFileIndex >= 0) ? (int)vm->sprite->sourceFileIndex
                                                             : -1,
            (double)vm->pos.x, (double)vm->pos.y, (double)vm->scale.x, (double)vm->scale.y,
            (double)vm->scaleGrowth.x, (double)vm->scaleGrowth.y,
            (unsigned)vm->currentTimeInScript.GetCurrent(), (int)vm->pendingInterrupt,
            (int)vm->isStopped, (const void *)vm->currentInstruction);
    fclose(file);
}

void Note(const char *format, ...)
{
    // Notes are the quiet majority of the file: two per slot per frame, against one state line per
    // slot per frame. Bounded separately so that raising the bound for VM state does not simply
    // fill the file with these.
    if (!Enabled() || g_notesWritten >= Limit() / 4)
    {
        return;
    }
    g_notesWritten++;

    FILE *file = fopen("anmvm.txt", "a");
    if (!file)
    {
        return;
    }
    fprintf(file, "-- ");
    va_list args;
    va_start(args, format);
    vfprintf(file, format, args);
    va_end(args);
    fprintf(file, "\n");
    fclose(file);
}
} // namespace AnmVmDebug
