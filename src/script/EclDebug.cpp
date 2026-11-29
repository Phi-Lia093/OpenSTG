#include "script/EclDebug.hpp"
#include "script/EclOpcodeNames.hpp"

#include <cstdarg>
#include <cstdio>
#include <cstring>

#include <SDL3/SDL_stdinc.h>

#include "game/EnemyManager.hpp"
#include "script/EclManager.hpp"

namespace EclDebug
{
namespace
{
// There is no limit.
//
// The file grows by thousands of lines a second, and a whole stage is over a million lines and
// around a hundred megabytes -- which is worth having: a stage's trace is the acceptance test for
// its scripts, and a truncated one cannot be used for that. TH07_ECL_DEBUG_LIMIT puts a bound back,
// for a run that has reason to want one.
constexpr int kNoLimit = 0;

int Limit()
{
    static const int limit = []() {
        const char *setting = SDL_getenv("TH07_ECL_DEBUG_LIMIT");
        if (setting)
        {
            const int asked = SDL_atoi(setting);
            if (asked > 0)
            {
                return asked;
            }
        }
        return kNoLimit;
    }();
    return limit;
}

int g_written = 0;

// What `Run` last reported, so an instruction line does not repeat it.
const Enemy *g_lastEnemy = nullptr;

bool ReadFlag()
{
    const char *setting = SDL_getenv("TH07_ECL_DEBUG");
    return setting != nullptr && setting[0] == '1';
}

FILE *Open()
{
    const int limit = Limit();
    if (limit > 0 && g_written >= limit)
    {
        return nullptr;
    }
    g_written++;
    return fopen("ecltrace.txt", "a");
}

// The byte offset of an instruction from the start of its sub, which is what a jump names.
//
// A raw pointer differs between runs and between the two forms being compared, so it cannot be
// what the trace records; the offset can.
i32 InstructionOffset(const Enemy *enemy, const EclRawInstr *instr)
{
    if (!enemy || !instr)
    {
        return -1;
    }
    // The sub a context is in is reached by the id it was called with; the runner's own table is
    // the only place that knows where a sub begins.
    return (i32)((const u8 *)instr - (const u8 *)g_EclManager.subTable[
                                                       enemy->currentContext.subId >= 0
                                                           ? enemy->currentContext.subId
                                                           : 0]);
}
} // namespace

bool Enabled()
{
    static const bool enabled = ReadFlag();
    return enabled;
}

i32 ArgumentCount(const EclRawInstr *instr)
{
    if (!instr || instr->size <= (i32)sizeof(EclRawInstr))
    {
        return 0;
    }
    return (instr->size - (i32)sizeof(EclRawInstr)) / 4;
}

void Run(Enemy *enemy)
{
    if (!Enabled() || !enemy)
    {
        return;
    }

    // Opened before anything is computed from the context: a fault in what is recorded must not
    // look the same as the tracer never being reached, which is exactly the confusion this tool
    // exists to prevent.
    FILE *file = Open();
    if (!file)
    {
        return;
    }

    EnemyEclContext &ctx = enemy->currentContext;
    fprintf(file,
            "run enemy=%p sub=%d depth=%d t=%u wait=%u pos=%.1f,%.1f instr=+%d\n",
            (const void *)enemy, (int)ctx.subId, (int)enemy->stackDepth,
            (unsigned)ctx.time.GetCurrent(), (unsigned)ctx.waitTimer.GetCurrent(),
            (double)enemy->pos.x, (double)enemy->pos.y, (int)InstructionOffset(enemy, ctx.curInstr));
    fclose(file);

    g_lastEnemy = enemy;
}

void Instr(Enemy *enemy, const EclRawInstr *instr, i32 size)
{
    if (!Enabled() || !enemy || !instr)
    {
        return;
    }

    FILE *file = Open();
    if (!file)
    {
        return;
    }

    // The arguments as the words the file stores, not as values: the same word is an int or a
    // float depending on the opcode, and the word is what has to match when two implementations of
    // an instruction are compared.
    fprintf(file, "  instr enemy=%p +%d id=%d time=%u skip=%u mask=0x%04x args=", (const void *)enemy,
            (int)InstructionOffset(enemy, instr), (int)instr->id, (unsigned)instr->time,
            (unsigned)instr->skipInstrOnDifficulty, (unsigned)instr->paramMask);

    const i32 count = ArgumentCount(instr);
    for (i32 index = 0; index < count; index++)
    {
        fprintf(file, "%s%08x", index ? "," : "", instr->args[index].i);
    }
    if (count == 0)
    {
        fprintf(file, "-");
    }
    fprintf(file, " size=%d\n", (int)size);
    fclose(file);
}

void Note(const char *format, ...)
{
    if (!Enabled())
    {
        return;
    }

    FILE *file = Open();
    if (!file)
    {
        return;
    }

    fprintf(file, "  note ");
    va_list args;
    va_start(args, format);
    vfprintf(file, format, args);
    va_end(args);
    fprintf(file, "\n");
    fclose(file);
}

// --- reporting the instruction sequence, for comparing two interpreters ----------------------
//
// Each of the two interpreters reports one line per instruction: the subroutine and depth it was
// in, the clock it ran at, the instruction's name and its arguments. If the two sequences are the
// same, the interpreters agree about the script, which is the only thing being asked of them.
//
// The arguments are the raw words. The same word is an int or a float depending on the instruction,
// so reporting it as a value would lose the distinction the comparison depends on.

namespace EclSequence
{
namespace
{
Emit g_emit = nullptr;
void *g_context = nullptr;
} // namespace

void Begin(Emit emit, void *context)
{
    g_emit = emit;
    g_context = context;
}

void End()
{
    g_emit = nullptr;
    g_context = nullptr;
}

bool Active()
{
    return g_emit != nullptr;
}

const char *NameOf(i32 opcode)
{
    return EclOpcodeNames::Of(opcode);
}

void Format(char *out, i32 size, i32 sub, i32 depth, i32 time, const char *name, const i32 *args,
            i32 count)
{
    i32 written = snprintf(out, size, "s=%d depth=%d t=%d %s(", sub, depth, time, name);
    for (i32 index = 0; index < count && written > 0 && written < size; index++)
    {
        written += snprintf(out + written, size - written, "%s%d", index ? "," : "",
                            (int)args[index]);
    }
    if (written > 0 && written < size)
    {
        snprintf(out + written, size - written, ")");
    }
}

void Instruction(Enemy *enemy, const EclRawInstr *instr)
{
    if (!g_emit || !enemy || !instr)
    {
        return;
    }

    i32 words[16] = {};
    const i32 count = ArgumentCount(instr);
    const i32 kept = count < 16 ? count : 16;
    for (i32 index = 0; index < kept; index++)
    {
        words[index] = instr->args[index].i;
    }

    char line[512];
    Format(line, (i32)sizeof(line), (i32)enemy->currentContext.subId, (i32)enemy->stackDepth,
           (i32)enemy->currentContext.time.current, NameOf(instr->id), words, kept);
    g_emit(line, g_context);
}
} // namespace EclSequence
} // namespace EclDebug
