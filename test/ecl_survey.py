"""Survey a whole ECL file: every subroutine, its jumps, and the opcodes it uses.

Extending the conversion to a stage means knowing what the stage actually contains before writing
anything: how many subroutines, which of them the trace proves are exercised, and the opcode set
across all of them. Jumps that are not backwards-with-a-counter are the ones the converter cannot
do yet, so their shape matters more than their count.
"""

import re
import struct
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

END = -1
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
        names[value] = match.group(1)[4:]
        value += 1
    return names


def read_all(data: bytes):
    sub_count = struct.unpack_from('<h', data, 0)[0]
    offsets = struct.unpack_from(f'<{sub_count}I', data, 0x44)

    subs = []
    for index in range(sub_count):
        start = offsets[index]
        later = sorted(o for o in offsets if o > start)
        end = later[0] if later else len(data)

        instructions = []
        pos = start
        while pos + 12 <= end:
            time, opcode, size, _u, skip, mask = struct.unpack_from('<IhhBBH', data, pos)
            if size < 12:
                break
            count = (size - 12) // 4
            words = list(struct.unpack_from(f'<{count}I', data, pos + 12)) if count else []
            instructions.append({'offset': pos - start, 'time': time, 'opcode': opcode,
                                 'size': size, 'mask': mask, 'args': words})
            pos += size
            if opcode == END:
                break
        subs.append(instructions)
    return subs


def as_int(word: int) -> int:
    return struct.unpack('<i', struct.pack('<I', word))[0]


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/th07.data/ecldata1.ecl'
    data = path.read_bytes()
    names = opcode_names()
    subs = read_all(data)

    used = Counter()
    shapes = Counter()
    jump_shapes = []

    for index, instructions in enumerate(subs):
        seen_jumps = False
        for ins in instructions:
            used[ins['opcode']] += 1
            if ins['opcode'] in (JUMP, DEC_JUMP):
                seen_jumps = True
                target = ins['offset'] + as_int(ins['args'][1])
                clock = as_int(ins['args'][0])
                backwards = target <= ins['offset']
                if backwards and ins['opcode'] == DEC_JUMP:
                    shape = 'back + counter'
                elif backwards:
                    shape = 'back, no counter'
                else:
                    shape = 'forward'
                shapes[shape] += 1
                jump_shapes.append((index, shape, ins['offset'], target, clock))

    print(f'{path.name}: {len(subs)} subroutines')
    print(f'opcodes used: {len(used)}')
    print()
    print('jump shapes:')
    for shape, count in shapes.most_common():
        print(f'  {shape:20} {count}')
    print()
    forwards = [j for j in jump_shapes if j[1] == 'forward']
    if forwards:
        print(f'forward jumps ({len(forwards)}), in subroutines:')
        by_sub = Counter(j[0] for j in forwards)
        for sub, count in sorted(by_sub.items()):
            print(f'  sub {sub}: {count}')
    print()
    print('opcodes by frequency:')
    for opcode, count in used.most_common():
        print(f'  {opcode:4}  {names.get(opcode, "?"):40} {count}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
