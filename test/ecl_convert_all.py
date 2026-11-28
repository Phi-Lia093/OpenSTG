"""Convert every subroutine of a stage and report what the conversion could not do.

The measure of progress is how much of a stage the converter handles without leaving a note. This
runs it over every subroutine and counts the ones that come out clean, the ones that needed a jump
turned into something, and the ones that still carry an unresolved marker.

    python test/ecl_convert_all.py [ecldata1.ecl]
"""

import io
import re
import subprocess
import sys
from collections import Counter
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/th07.data/ecldata1.ecl'

    sys.path.insert(0, str(ROOT / 'test'))
    import ecl_to_lua_flow

    data = path.read_bytes()
    names = ecl_to_lua_flow.opcode_names()

    # How many subroutines the file has.
    import struct
    sub_count = struct.unpack_from('<h', data, 0)[0]

    clean = 0
    unresolved = Counter()
    opcodes = set()
    total_instructions = 0

    for index in range(sub_count):
        instructions = ecl_to_lua_flow.read_sub(data, index)
        total_instructions += len(instructions)
        for ins in instructions:
            opcodes.add(ins['opcode'])

        converter = ecl_to_lua_flow.Converter(instructions, names)
        lines = converter.emit()

        problems = [line for line in lines if 'UNRESOLVED' in line or 'WARNING' in line]
        if problems:
            for problem in problems:
                kind = re.search(r'(UNRESOLVED|WARNING)', problem)
                unresolved[kind.group(1) if kind else 'other'] += 1
        else:
            clean += 1

    print(f'{path.name}: {sub_count} subroutines, {total_instructions} instructions, '
          f'{len(opcodes)} distinct opcodes')
    print(f'  converted with no note: {clean}')
    print(f'  with a note:            {sub_count - clean}')
    for kind, count in unresolved.most_common():
        print(f'    {kind}: {count}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
