#pragma once

// The game's error context, kept as a name because a great deal of code calls it.
//
// It used to own the log buffer, write log.txt on exit and -- when a message was reported with
// Fatal -- open a message box that blocked until somebody clicked it. The buffer and the file
// writing are in core/Log.hpp now, and the message box is gone: it stops an unattended run and has
// no equivalent on a platform without one.
//
//   Log(fmt, ...)    records the message and continues
//   Fatal(fmt, ...)  records it and ends the process
//
// Both echo to stderr as well, so an error is visible without opening the file.
//
// The SDL and FileSystem includes stay because a number of files were reaching SDL and the
// filesystem through this header. Removing the dependency would mean touching every one of them,
// which is a change worth making on its own rather than inside a logging one.
#include <SDL3/SDL.h>

#include "data/FileSystem.hpp"

struct GameErrorContext
{
    const char *Fatal(const char *fmt, ...);
    const char *Log(const char *fmt, ...);

    // Writes what has been logged and clears it. Called on the way out.
    void Flush();
};

extern GameErrorContext g_GameErrorContext;
