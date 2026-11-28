"""Which of a stage's opcodes the Lua runner can run, and which it cannot.

The converter handles every opcode by name -- it writes whatever the enum calls it -- so a stage
converts whole. What decides whether it can be *run* is whether the runner has a method for each
name. This compares the two: the opcodes a stage uses against the methods runner has.
"""

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/th07.data/ecldata1.ecl'
    data = path.read_bytes()
    names = ecl_to_lua_flow.opcode_names()
    sub_count = struct.unpack_from('<h', data, 0)[0]

    used = {}
    for index in range(sub_count):
        for ins in ecl_to_lua_flow.read_sub(data, index):
            used.setdefault(ins['opcode'], 0)
            used[ins['opcode']] += 1

    runner = (ROOT / 'test/vm/ecl_runner.lua').read_text(encoding='utf-8')
    implemented = set(re.findall(r'function EclRunner:([A-Za-z_0-9]+)\(', runner))

    # The instructions the converter emits itself rather than as an opcode name.
    builtin = {'at', 'END', 'tick', 'jumped', 'record', 'run', 'intRegister', 'setIntRegister',
               'fire'}

    missing = []
    present = 0
    for opcode, count in sorted(used.items(), key=lambda kv: -kv[1]):
        name = names.get(opcode)
        if name is None:
            missing.append((f'<opcode {opcode}>', count, True))
            continue
        if name == 'UNIMP' or name in implemented or name in builtin:
            present += 1
        else:
            missing.append((name, count, False))

    print(f'{path.name}: {len(used)} opcodes used, {present} the runner can run')
    print(f'{len(missing)} not implemented, by how often the stage uses them:')
    for name, count, unknown in missing[:40]:
        print(f'  {name:44} {count:5}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
