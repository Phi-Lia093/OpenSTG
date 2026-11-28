#pragma once

#include <cstdarg>
#include <cstddef>

// Logging, and the one way the game reports that it cannot go on.
//
// There were four ways to write a message -- Supervisor::DebugPrint, GameErrorContext::Log,
// SDL_Log and a bare printf -- and two to report a fatal one, one of which also opened a message
// box. The box blocked until somebody clicked it, which stops an unattended run and has no
// equivalent on a console, so there is now nothing visual about an error at all.
//
// Two calls, and the difference between them is what happens after they return:
//
//     Log::Info(fmt, ...)    writes the message and carries on
//     Log::Fatal(fmt, ...)   writes the message and ends the process, with EXIT_FAILURE
//
// Both append to an in-memory log and echo to stderr through SDL, which reaches the console when
// there is one and the debugger's output otherwise. The log file is written when the game exits,
// or immediately when Fatal ends it, so an error leaves a record whether or not anyone was
// watching.
namespace Log
{
// Appends to the log and echoes to stderr.
void Info(const char *format, ...);

// Appends to the log, echoes to stderr, writes the log file and ends the process.
//
// Never returns. Declared to say so, so a caller does not have to write a return that cannot
// happen -- and so the compiler can see that a path which reports a fatal error is closed.
[[noreturn]] void Fatal(const char *format, ...);

// The same two, for a caller that already has a va_list. GameErrorContext is one: it keeps its
// old signatures so the many places that call it do not have to change.
void InfoV(const char *format, va_list args);
[[noreturn]] void FatalV(const char *format, va_list args);

// Writes everything logged so far to log.txt and clears it.
//
// Called on the way out. Repeated calls are harmless: with nothing logged, nothing is written.
void Flush();

// Where the log is written. Set once during start-up.
void SetLogPath(const char *path);

// The text logged so far, for a caller that wants to show or check it.
const char *Contents();
} // namespace Log
