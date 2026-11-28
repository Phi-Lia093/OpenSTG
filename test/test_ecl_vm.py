"""Run an ECL subroutine written in Lua, and compare what it did with the game's trace.

This is the comparison the ECL rewrite is checked against. It does not start the game and does not
need a window: it runs the Lua description of a subroutine under the Lua interpreter, and puts the
instructions it reports next to the instructions the game reported for the same subroutine.

The game's side is the trace written by TH07_ECL_DEBUG=1, which records one line per instruction
executed. The Lua side records one line per call made. If the conversion is faithful the two are
the same sequence.

    python test/test_ecl_vm.py                    # compare sub 1 against the trace
    python test/test_ecl_vm.py --show             # print both sequences

The program is built the same way tools/test_lua.py builds its check: a small native driver against
the static Lua library, so nothing of the game is needed.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.tools/ecl-vm-test'
STAGE = ROOT / '.tools/static'

CL = Path(r'D:\toolchain\VS\VC\Tools\MSVC\14.44.35207\bin\Hostx86\x86\cl.exe')

DRIVER = r'''
// Runs one ECL subroutine written in Lua and prints what it executed, one line per instruction.
//
// The output is deliberately plain: the comparison is done in Python, where the game's trace is
// already being read, and a second format would be a second thing to get right.

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

extern "C" {
#include <lua/lua.h>
#include <lua/lauxlib.h>
#include <lua/lualib.h>
}

int main(int argc, char **argv)
{
    if (argc < 4)
    {
        fprintf(stderr, "usage: %s <runner.lua> <sub.lua> <subIndex> [steps]\n", argv[0]);
        return 2;
    }

    const int steps = argc > 4 ? atoi(argv[4]) : 400;

    lua_State *L = luaL_newstate();
    luaL_openlibs(L);

    // The runner is loaded as a module and called; it does the work.
    if (luaL_dofile(L, argv[1]) != LUA_OK)
    {
        fprintf(stderr, "runner: %s\n", lua_tostring(L, -1));
        return 1;
    }
    lua_setglobal(L, "__runnerModule");

    if (luaL_dofile(L, argv[2]) != LUA_OK)
    {
        fprintf(stderr, "subroutine: %s\n", lua_tostring(L, -1));
        return 1;
    }
    lua_setglobal(L, "__subs");

    lua_getglobal(L, "__runnerModule");
    lua_getfield(L, -1, "new");
    lua_pushvalue(L, -2);
    if (lua_pcall(L, 1, 1, 0) != LUA_OK)
    {
        fprintf(stderr, "new: %s\n", lua_tostring(L, -1));
        return 1;
    }
    int runner = lua_gettop(L);

    lua_getglobal(L, "__subs");
    lua_pushinteger(L, atoi(argv[3]));
    lua_gettable(L, -2);
    int subIndex = lua_gettop(L);

    // The call is made through Lua's own pcall rather than the C API's.
    //
    // The runner resumes a coroutine for the subroutine, and a call made straight from C is not
    // the same context as one made from Lua: the coroutine machinery behaves differently under it
    // and a wait reports as a yield from nowhere. Wrapping the call in Lua's pcall puts it in the
    // context the runner expects, which is also the context it runs in inside the game.
    // The difficulty, as the game numbers it: Easy 0 through Lunatic 3. It decides which
    // instructions a script contains at all, so a run has to be compared on the one it was played
    // on -- an instruction skipped on Easy is absent from the game's trace entirely.
    const int difficulty = argc > 5 ? atoi(argv[5]) : 0;

    // The generator's seed. The game's is set per run, so a comparison has to be told which one it
    // was; without it the two sides draw different numbers and agree only until the script uses
    // one.
    const int seed = argc > 6 ? atoi(argv[6]) : 0;

    const char *wrapper = ("local runner, script, steps, jumps, subs, difficulty, startSub, seed "
                           "= ...\n"
                           "local ok, result = pcall(function() "
                           "return runner:run(script, steps, jumps, subs, difficulty, startSub, "
                           "seed) end)\n"
                           "if not ok then error(result, 0) end\n"
                           "return result\n");
    if (luaL_loadbuffer(L, wrapper, strlen(wrapper), "runner-call") != LUA_OK)
    {
        fprintf(stderr, "wrapper: %s\n", lua_tostring(L, -1));
        return 1;
    }

    lua_pushvalue(L, runner);
    lua_pushvalue(L, subIndex);
    lua_pushinteger(L, steps);
    lua_pushinteger(L, 10000);
    lua_getglobal(L, "__subs");
    lua_pushinteger(L, difficulty);
    lua_pushinteger(L, atoi(argv[3]));
    lua_pushinteger(L, seed);
    if (lua_pcall(L, 8, 1, 0) != LUA_OK)
    {
        const char *message = lua_tostring(L, -1);
        fprintf(stderr, "run: %s\n", message ? message : "(no message)");
        return 1;
    }

    // The log is an array of strings.
    luaL_checktype(L, -1, LUA_TTABLE);
    const int count = (int)lua_rawlen(L, -1);
    for (int i = 1; i <= count; i++)
    {
        lua_rawgeti(L, -1, i);
        printf("%s\n", lua_tostring(L, -1));
        lua_pop(L, 1);
    }

    lua_close(L);
    return 0;
}
'''


def find_environment():
    """The include and library paths the compiler needs, found rather than assumed.

    The same discovery tools/test_lua.py does: the Visual C++ that owns cl.exe, and the newest
    Windows SDK that has the 32-bit libraries -- the game is built for 32-bit, so a 64-bit build of
    the driver would not link against its Lua.
    """
    msvc = CL.parents[3]
    sdk_root = Path(r'C:\Program Files (x86)\Windows Kits\10')
    candidates = [p for p in (sdk_root / 'Include').iterdir() if (p / 'um/windows.h').is_file()]
    sdk = None
    for include_dir in sorted(candidates, reverse=True):
        version = include_dir.name
        if (sdk_root / 'Lib' / version / 'um/x86/kernel32.lib').is_file():
            sdk = version
            break
    if sdk is None:
        return None

    env = os.environ.copy()
    env['INCLUDE'] = ';'.join([
        str(msvc / 'include'),
        str(sdk_root / 'Include' / sdk / 'ucrt'),
        str(sdk_root / 'Include' / sdk / 'shared'),
        str(sdk_root / 'Include' / sdk / 'um'),
        str(STAGE / 'include'),
    ])
    env['LIB'] = ';'.join([
        str(msvc / 'lib/x86'),
        str(sdk_root / 'Lib' / sdk / 'ucrt/x86'),
        str(sdk_root / 'Lib' / sdk / 'um/x86'),
        str(STAGE / 'lib'),
    ])
    return env


def build() -> Path:
    BUILD.mkdir(parents=True, exist_ok=True)
    source = BUILD / 'driver.cpp'
    source.write_text(DRIVER, encoding='utf-8')
    exe = BUILD / 'driver.exe'

    if exe.exists() and exe.stat().st_mtime > source.stat().st_mtime:
        return exe

    env = find_environment()
    if env is None:
        raise SystemExit('no usable Windows SDK')

    command = [
        str(CL), '/nologo', '/MT', '/std:c++17', '/EHsc',
        f'/I{STAGE / "include"}',
        str(source),
        '/Fe:' + str(exe),
        '/Fo' + str(BUILD) + '\\',
        '/link', 'lua54-static.lib',
        'user32.lib', 'gdi32.lib', 'winmm.lib', 'ole32.lib', 'advapi32.lib',
        'shell32.lib', 'setupapi.lib', 'oleaut32.lib', 'uuid.lib', 'version.lib',
    ]
    result = subprocess.run(command, env=env, capture_output=True, text=True)
    if result.returncode != 0:
        print(result.stdout)
        print(result.stderr)
        raise SystemExit('the driver did not build')
    return exe


def names_of() -> dict[int, str]:
    """Opcode number to name, read the way the compiler reads the enum.

    The enum mixes implicit and explicit numbering; counting entries in order gets every number
    after an explicit one wrong, so the values have to be honoured.
    """
    header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
    block = header[header.find('enum EclOpcode'):]
    block = block[:block.find('};')]
    names = {}
    value = 0
    for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
        if match.group(2) is not None:
            value = int(match.group(2))
        names[value] = match.group(1)[4:]
        value += 1
    return names


def load_trace(path: Path, enemy: str, sub: int) -> list[tuple[int, int, int]]:
    """One enemy's first execution of a subroutine, as (offset, opcode, time).

    An address is reused: an enemy dies, another one takes its slot, and the trace of everything
    from that address runs several lives and several subroutines together. What belongs to one
    execution is the instructions recorded while the runner was in that subroutine -- so the `run`
    lines, which say which subroutine is being run, are what decide which instructions count.

    A life begins with the instruction pointer at the subroutine's entry and the clock at zero, and
    the next one begins the same way. The clock is not used to find that boundary: a script's own
    loops reset it, and a loop going back to zero looks the same as a life starting. The pointer
    does not have that problem -- a loop goes back to an instruction after the entry.
    """
    sequence = []
    entered = False
    root_depth = None
    recording = False
    for line in path.read_text(encoding='utf-8', errors='replace').splitlines():
        run = re.match(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)', line)
        if run:
            if run.group(1) != enemy:
                recording = False
                continue
            depth = int(run.group(3))
            current = int(run.group(2))
            if root_depth is None:
                if current != sub:
                    recording = False
                    continue
                root_depth = depth
            # A call to a different subroutine at the same depth is a different execution: the
            # address was reused, or the enemy moved on to its next script. A call at a deeper
            # depth is a callee; its instructions are recorded against the callee's offsets and are
            # a sequence of their own, so they are not part of this one.
            if depth != root_depth or current != sub:
                recording = False
                if entered and depth == root_depth:
                    break
                continue
            recording = True
            tick = re.search(r'instr=\+(\d+)', line)
            if entered and tick and int(tick.group(1)) == 0 and int(run.group(4)) == 0:
                break
            continue
        match = re.match(r'\s+instr enemy=(\S+) \+(\d+) id=(-?\d+) time=(\d+)', line)
        if not match or match.group(1) != enemy or not recording:
            continue
        entered = True
        sequence.append((int(match.group(2)), int(match.group(3)), int(match.group(4))))
    return sequence


def main() -> int:
    exe = build()
    show = '--show' in sys.argv

    # Which subroutine to check. The first stage's sub 1 is the default because it is the one the
    # conversion was written against; the others name themselves.
    sub_number = 1
    for argument in sys.argv[1:]:
        if argument.isdigit():
            sub_number = int(argument)

    trace_path = ROOT / 'build/run/ecltrace.txt'
    if not trace_path.exists():
        print(f'no trace at {trace_path}')
        print('run the game with TH07_ECL_DEBUG=1 first')
        return 1

    # The enemy whose single life ran furthest, which is the clearest statement of what the script
    # does. Every enemy that ran the subroutine is checked, because an earlier death shows less of
    # the script than a later one.
    candidates = {}
    for line in trace_path.read_text(encoding='utf-8', errors='replace').splitlines():
        match = re.match(r'run enemy=(\S+) sub=(\d+)', line)
        if match and int(match.group(2)) == sub_number:
            candidates.setdefault(match.group(1), 0)
            candidates[match.group(1)] += 1
    if not candidates:
        print(f'the trace has no sub {sub_number} runs')
        return 1

    best_enemy = None
    best_sequence = []
    for candidate in candidates:
        sequence = load_trace(trace_path, candidate, sub_number)
        if len(sequence) > len(best_sequence):
            best_sequence = sequence
            best_enemy = candidate

    enemy = best_enemy
    sequence = best_sequence
    print(f'{len(sequence)} instructions in the trace for {enemy} (sub {sub_number})')

    runner = ROOT / 'test/vm/ecl_runner.lua'
    sub = ROOT / f'test/sub{sub_number}_generated.lua'
    if not sub.exists():
        print(f'no Lua for sub {sub_number}; write it with test/ecl_to_lua_flow.py')
        return 1
    result = subprocess.run([str(exe), str(runner), str(sub), str(sub_number), '400'],
                            capture_output=True, text=True, cwd=ROOT)
    if result.returncode != 0:
        print(result.stderr)
        return 1

    lines = [line for line in result.stdout.splitlines() if line.strip()]
    print(f'{len(lines)} instructions from the Lua description')

    # The game names opcodes by number and carries a time; the Lua names them and carries the same
    # time. Turn the game's into the same shape so the sequences line up.
    header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
    block = header[header.find('enum EclOpcode'):]
    block = block[:block.find('};')]
    names = {}
    value = 0
    for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
        if match.group(2) is not None:
            value = int(match.group(2))
        names[value] = match.group(1)[4:]
        value += 1

    if show:
        print('\ntrace:')
        for offset, opcode, time in sequence[:30]:
            print(f'  +{offset:4} t={time:4} {names.get(opcode, opcode)}')
        print('\nlua:')
        for line in lines[:30]:
            print('  ' + line)

    # Compare instruction names and times, in order.
    trace_names = [(names.get(opcode, str(opcode)), time) for _, opcode, time in sequence]
    lua_names = []
    for line in lines:
        match = re.match(r't=(\d+) (\w+)', line)
        if match:
            lua_names.append((match.group(2), int(match.group(1))))

    common = min(len(trace_names), len(lua_names))
    mismatches = []
    for index in range(common):
        if trace_names[index] != lua_names[index]:
            mismatches.append((index, trace_names[index], lua_names[index]))

    print()
    if mismatches:
        print(f'{len(mismatches)} of the first {common} differ; first ones:')
        for index, expected, actual in mismatches[:10]:
            print(f'  [{index}] trace {expected}  lua {actual}')
        return 1

    if len(trace_names) != len(lua_names):
        # The game's trace ends when the enemy dies, which the script does not know about: the
        # enemy is removed and its script stops being called. The Lua side has no enemy to kill it,
        # so it runs on. Everything the trace covers has to agree; what the Lua does afterwards is
        # the game's business, not the interpreter's.
        if len(lua_names) < len(trace_names):
            print(f'the Lua description stopped early: {len(lua_names)} of {len(trace_names)}')
            return 1
        print(f'PASS: all {common} instructions the trace covers agree in name, order and time')
        print(f'      (the Lua ran {len(lua_names) - len(trace_names)} further, which the trace '
              f'has no counterpart for because the enemy was gone)')
        return 0

    print(f'PASS: all {common} instructions agree in name, order and time')
    return 0


if __name__ == '__main__':
    sys.exit(main())
