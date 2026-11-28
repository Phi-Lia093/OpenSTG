"""Show the control flow of an ECL subroutine: where each jump goes, and what that makes it.

A jump in ECL is an instruction that sets the script clock and moves the cursor. Backwards, it
loops; forwards, it skips. That distinction is what the Lua description has to express, because Lua
has no cursor -- a coroutine cannot be moved to an offset. This prints the jumps with the shape each
one makes, which is what the conversion is written against.
"""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

JUMP = 2
DEC_JUMP = 3
END = -1


def main() -> int:
    path = Path(sys.argv[1])
    index = int(sys.argv[2])
    data = path.read_bytes()

    sub_count = struct.unpack_from('<h', data, 0)[0]
    offsets = struct.unpack_from(f'<{sub_count}I', data, 0x44)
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

    by_offset = {ins['offset']: i for i, ins in enumerate(instructions)}

    print(f'{path.name} sub {index}: {len(instructions)} instructions')
    print('time blocks (runs of instructions sharing a time):')
    block_start = None
    for ins in instructions:
        if block_start is None or ins['time'] != block_start['time']:
            if block_start is not None:
                pass
            block_start = ins
    previous = None
    for ins in instructions:
        marker = ' <- ' if ins['time'] != previous else '    '
        if ins['time'] != previous:
            print(f'\n  t={ins["time"]:5}')
        name = {2: 'JUMP', 3: 'DEC_JUMP', -1: 'END'}.get(ins['opcode'], f'id{ins["opcode"]}')
        print(f'   {marker}+{ins["offset"]:5} {name}')
        previous = ins['time']

    print('\njumps:')
    for ins in instructions:
        if ins['opcode'] == JUMP:
            target = ins['offset'] + struct.unpack('<i', struct.pack('<I', ins['args'][1]))[0]
            clock = struct.unpack('<i', struct.pack('<I', ins['args'][0]))[0]
            shape = 'BACKWARDS (loop)' if target <= ins['offset'] else 'forwards (skip)'
            print(f'  +{ins["offset"]:5} JUMP   -> +{target:5}  clock={clock:5}  {shape}')
            print(f'          lands on the instruction at index {by_offset.get(target, "?")}')
        elif ins['opcode'] == DEC_JUMP:
            target = ins['offset'] + struct.unpack('<i', struct.pack('<I', ins['args'][1]))[0]
            clock = struct.unpack('<i', struct.pack('<I', ins['args'][0]))[0]
            counter = struct.unpack('<i', struct.pack('<I', ins['args'][2]))[0]
            shape = 'BACKWARDS (loop)' if target <= ins['offset'] else 'forwards (skip)'
            print(f'  +{ins["offset"]:5} DEC_JUMP -> +{target:5}  clock={clock:5}  '
                  f'counter={counter:5}  {shape}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
