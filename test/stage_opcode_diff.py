"""Which opcodes each stage uses, and which stages use an opcode that no earlier one does.

If the first stage exercises nearly all of them, tracing one run of it validates nearly all of the
interpreter. What the later stages add on top is the work that has no cheap check, so its size is
worth knowing before planning around it.
"""

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow

END = -1


def staged_opcodes(path: Path) -> set[int]:
    data = path.read_bytes()
    sub_count = struct.unpack_from('<h', data, 0)[0]
    used = set()
    for index in range(sub_count):
        for ins in ecl_to_lua_flow.read_sub(data, index):
            if ins['opcode'] != END:
                used.add(ins['opcode'])
    return used


def main() -> int:
    data_dir = ROOT / 'build/run/th07.data'
    paths = sorted(data_dir.glob('ecldata*.ecl'))
    if not paths:
        print('no stage files')
        return 1

    names = ecl_to_lua_flow.opcode_names()
    per_stage = {}
    for path in paths:
        per_stage[path.stem] = staged_opcodes(path)

    everything = set()
    for used in per_stage.values():
        everything |= used

    print(f'{len(paths)} stages, {len(everything)} distinct opcodes between them\n')

    seen = set()
    for name, used in per_stage.items():
        new = used - seen
        print(f'{name:12} {len(used):4} opcodes, {len(new):4} not used by an earlier stage')
        if new and len(seen) > 0:
            for opcode in sorted(new):
                print(f'    {names.get(opcode, opcode)}')
        seen |= used

    first = per_stage[paths[0].stem]
    print()
    print(f'the first stage alone uses {len(first)} of {len(everything)} '
          f'({100.0 * len(first) / len(everything):.0f}%)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
