"""Write one ECL subroutine as Lua, so it can be read and compared with the binary.

The rule is the same one the animations were converted under: one instruction becomes one call with
the same arguments, nothing inferred and nothing renamed for convenience. The Lua is a description
of the file, not a tidying of it -- if the two disagree about anything, that is a fault in the
conversion and the comparison will say so.

The form:

    sub = {
      [1] = function(e)
        e:at(0)
        e:SET_ANM(0)
        ...
      end,
    }

`at(t)` waits for the script clock to reach t, which is what the interpreter's `time == instr->time`
test amounts to when written against a clock instead of a cursor. A jump sets the clock and moves:

    e:SET_CLOCK(0)
    goto L176

with `::L176::` at the offset it lands on.

    python test/ecl_to_lua.py build/run/th07.data/ecldata1.ecl 1 > sub1.lua
"""

from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# The instructions that end a subroutine rather than doing anything.
END = -1

# Opcodes whose first argument is read as a float. The interpreter decides this per opcode, and the
# word has to be written so the reader knows which it is.
FLOAT_ARG = {
    5,    # SET_FLOAT
    19,   # ADD_FLOAT
    20,   # SUB_FLOAT
    101,  # SET_HITBOX_SIZE (three floats)
    140,  # SET_GLOBAL_EFFECT_COLOR_MUL (four floats)
}

# Instructions that jump, with which argument is the target and which is the clock.
#   JUMP       args[0] clock, args[1] target
#   DEC_JUMP   args[1] target, args[2] clock
JUMP = 2
DEC_JUMP = 3


def opcode_names() -> dict[int, str]:
    header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
    block = header[header.find('enum EclOpcode'):]
    block = block[:block.find('};')]

    names = {}
    value = 0
    for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
        if match.group(2) is not None:
            value = int(match.group(2))
        # ECL_SET_ANM becomes SET_ANM: the ECL_ prefix says nothing a reader of an ECL file needs.
        names[value] = match.group(1)[4:]
        value += 1
    return names


def read_sub(data: bytes, index: int):
    sub_count = struct.unpack_from('<h', data, 0)[0]
    offsets = struct.unpack_from(f'<{sub_count}I', data, 0x44)
    start = offsets[index]
    later = sorted(o for o in offsets if o > start)
    end = later[0] if later else len(data)

    instructions = []
    pos = start
    while pos + 12 <= end:
        time, opcode, size, _unused, skip, mask = struct.unpack_from('<IhhBBH', data, pos)
        if size < 12:
            break
        count = (size - 12) // 4
        words = list(struct.unpack_from(f'<{count}I', data, pos + 12)) if count else []
        instructions.append({
            'offset': pos - start,
            'time': time,
            'opcode': opcode,
            'skip': skip,
            'mask': mask,
            'args': words,
        })
        pos += size
        if opcode == END:
            break
    return instructions


def as_float(word: int) -> str:
    value = struct.unpack('<f', struct.pack('<I', word))[0]
    # Written with a decimal point so the reader stores it as a float rather than as an integer:
    # the instruction keeps the word, and an int and a float of the same worth have different ones.
    return f'{value!r}'


def as_int(word: int) -> int:
    return struct.unpack('<i', struct.pack('<I', word))[0]


def render(instructions, names) -> list[str]:
    targets = {ins['offset'] for ins in instructions}

    lines = []
    current = None

    for ins in instructions:
        opcode = ins['opcode']
        if opcode == END:
            lines.append('        e:END()')
            continue

        if ins['offset'] in targets and opcode not in (JUMP, DEC_JUMP):
            pass

        if ins['time'] != current:
            lines.append(f'        e:at({ins["time"]})')
            current = ins['time']

        name = names.get(opcode, f'OP{opcode}')
        args = ins['args']
        floats = opcode in FLOAT_ARG

        if opcode == JUMP:
            clock = ins['args'][0]
            target = ins['offset'] + ins['args'][1]
            lines.append(f'        e:JUMP({clock}, {target})')
            continue
        if opcode == DEC_JUMP:
            # DEC_JUMP is a jump whose counter, argument 2, has to drop to zero or below before it
            # stops going back. It falls through into the jump, so the clock is argument 0 and the
            # distance argument 1, both read relative to where this instruction sits.
            counter = as_int(args[2])
            clock = as_int(args[0])
            target = ins['offset'] + as_int(args[1])
            counter_text = f'{{r = {counter}}}' if ins['mask'] & 4 else str(counter)
            lines.append(f'        e:DEC_JUMP({clock}, {target}, {counter_text})')
            continue

        rendered = []
        for index, word in enumerate(args):
            if ins['mask'] & (1 << index):
                rendered.append(f'{{r = {as_int(word)}}}')
            elif floats:
                rendered.append(as_float(word))
            else:
                rendered.append(str(as_int(word)))
        lines.append(f'        e:{name}({", ".join(rendered)})')

    return lines


def main() -> int:
    path = Path(sys.argv[1])
    index = int(sys.argv[2])
    data = path.read_bytes()

    names = opcode_names()
    instructions = read_sub(data, index)

    print(f'-- {path.name} sub {index}: {len(instructions)} instructions')
    print(f'-- from test/ecl_to_lua.py, one call per instruction')
    print()
    print('return {')
    print(f'  [{index}] = function(e)')
    for line in render(instructions, names):
        print(line)
    print('  end,')
    print('}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
