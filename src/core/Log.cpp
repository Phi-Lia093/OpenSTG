#include "core/Log.hpp"

#include <SDL3/SDL.h>

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>

namespace Log
{
namespace
{
// The log the game has written so far. Fixed size, and appended to rather than allocated: the
// logging is reached from paths where an allocation could fail, and an out-of-memory handler that
// cannot log where the out-of-memory happened is not much use.
constexpr size_t kCapacity = 32 * 1024;
char g_buffer[kCapacity];
size_t g_used = 0;

// Where the log is written on the way out.
char g_path[512] = "log.txt";

bool g_started = false;

// Copies a formatted message in the buffer and echoes it.
void Append(const char *prefix, const char *format, va_list args)
{
    // A prefix marks a message that says something went wrong; the rest are ordinary progress.
    const size_t prefixLength = prefix ? strlen(prefix) : 0;
    if (g_used + prefixLength < kCapacity)
    {
        memcpy(g_buffer + g_used, prefix, prefixLength);
        g_used += prefixLength;
    }

    const size_t room = g_used < kCapacity ? kCapacity - g_used - 1 : 0;
    if (room > 0)
    {
        const int written = vsnprintf(g_buffer + g_used, room, format, args);
        if (written > 0)
        {
            g_used += (size_t)written < room ? (size_t)written : room - 1;
        }
    }

    // Echoed through SDL, which writes to stderr when there is one and to the debugger's window
    // otherwise. That is the cross-platform half: no console API, and nothing visual.
    va_list echo;
    va_copy(echo, args);
    SDL_LogMessageV(SDL_LOG_CATEGORY_APPLICATION,
                    prefix ? SDL_LOG_PRIORITY_ERROR : SDL_LOG_PRIORITY_INFO, format, echo);
    va_end(echo);
}

void WriteFile()
{
    if (g_used == 0)
    {
        return;
    }
    SDL_IOStream *file = SDL_IOFromFile(g_path, "wb");
    if (!file)
    {
        return;
    }
    SDL_WriteIO(file, g_buffer, g_used);
    SDL_CloseIO(file);
}
} // namespace

void SetLogPath(const char *path)
{
    if (!path)
    {
        return;
    }
    snprintf(g_path, sizeof(g_path), "%s", path);
}

void Info(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    InfoV(format, args);
    va_end(args);
}

void InfoV(const char *format, va_list args)
{
    Append(nullptr, format, args);

    // The first message is the game's own banner; writing the file from the start means a run
    // that is killed rather than exited still leaves something behind.
    if (!g_started)
    {
        g_started = true;
        WriteFile();
    }
}

void Fatal(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    FatalV(format, args);
    va_end(args);
}

void FatalV(const char *format, va_list args)
{
    Append("fatal: ", format, args);

    // Written before ending: an error is the one message that must survive the process.
    WriteFile();

    // Ended rather than thrown or longjmp'd. There is nothing here that could recover from a
    // missing asset or an unopenable file, and a process that carries on regardless produces a
    // screen of nonsense and no explanation.
    exit(EXIT_FAILURE);
}

void Flush()
{
    WriteFile();
    g_used = 0;
    g_buffer[0] = '\0';
}

const char *Contents()
{
    return g_buffer;
}
} // namespace Log
