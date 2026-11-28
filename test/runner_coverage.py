"""How much of the instruction set the Lua runner implements.

Three numbers matter and they are different: what the file format defines, what a stage actually
uses, and what the runner can run. The gap between the last two is the work left for that stage.

    python test/runner_coverage.py [ecldata1.ecl]
"""

from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow

# Written by the runner itself rather than emitted as an opcode call. The conditional jumps are
# here too: the converter writes them as an `if` around the block they skip, so no method carries
# their name.
BUILTIN = {'at', 'END', 'tick', 'jumped', 'record', 'run', 'intRegister', 'setIntRegister',
           'floatRegister', 'fire', 'compare', 'only', 'setClock', 'runsOn', 'deref',
           'randomU16', 'randomU32', 'randomFloat', 'registerTable', 'floatTable', 'new',
           'JUMP_IF_EQ', 'JUMP_IF_EQ_FLOAT', 'JUMP_IF_NEQ', 'JUMP_IF_NEQ_FLOAT',
           'JUMP_IF_LT', 'JUMP_IF_LT_FLOAT', 'JUMP_IF_LEQ', 'JUMP_IF_LEQ_FLOAT',
           'JUMP_IF_GT', 'JUMP_IF_GT_FLOAT', 'JUMP_IF_GEQ', 'JUMP_IF_GEQ_FLOAT'}


def main() -> int:
    stage = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/th07.data/ecldata1.ecl'
    data = stage.read_bytes()
    names = ecl_to_lua_flow.opcode_names()

    defined = {opcode for opcode in names if names[opcode] != 'UNIMP'}

    used = {}
    sub_count = struct.unpack_from('<h', data, 0)[0]
    for index in range(sub_count):
        for ins in ecl_to_lua_flow.read_sub(data, index):
            used.setdefault(ins['opcode'], 0)
            used[ins['opcode']] += 1

    runner = (ROOT / 'test/vm/ecl_runner.lua').read_text(encoding='utf-8')
    implemented = set(re.findall(r'function EclRunner:([A-Za-z_0-9]+)\(', runner)) | BUILTIN

    missing = []
    for opcode, count in sorted(used.items(), key=lambda kv: -kv[1]):
        name = names.get(opcode)
        if name is None or name == 'UNIMP' or name in implemented:
            continue
        missing.append((name, count))

    total_uses = sum(used.values())
    missing_uses = sum(count for _, count in missing)

    print(f'{stage.name}')
    print(f'  defined by the format:      {len(defined)}')
    print(f'  used by this stage:         {len(used)}')
    print(f'  the runner implements:      {len(used) - len(missing)} of those')
    print(f'  instruction uses not run:   {missing_uses} of {total_uses} '
          f'({100.0 * missing_uses / total_uses:.1f}%)')
    if missing:
        print('\nnot implemented, by how often the stage uses them:')
        for name, count in missing:
            print(f'  {name:44} {count:5}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
