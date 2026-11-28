#include "core/GameErrorContext.hpp"

#include <cstdarg>

#include "core/Log.hpp"

GameErrorContext g_GameErrorContext;

const char *GameErrorContext::Log(const char *fmt, ...)
{
    va_list args;
    va_start(args, fmt);
    Log::InfoV(fmt, args);
    va_end(args);
    return fmt;
}

const char *GameErrorContext::Fatal(const char *fmt, ...)
{
    // Does not return: Fatal ends the process once the message is written. The signature keeps its
    // old shape so the call sites do not have to change, and the return type is not a promise that
    // control comes back.
    va_list args;
    va_start(args, fmt);
    Log::FatalV(fmt, args);
    va_end(args);
    return fmt;
}

void GameErrorContext::Flush()
{
    Log::Flush();
}
