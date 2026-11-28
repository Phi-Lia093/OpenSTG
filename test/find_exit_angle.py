"""Where a stage uses GET_EXIT_ANGLE, which needs to know where the player is."""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow

OPCODE = None
for number, name in ecl_to_lua_flow.opcode_names().items():
    if name == 'GET_EXIT_ANGLE':
        OPCODE = number
print('GET_EXIT_ANGLE is opcode', OPCODE)

data = (ROOT / 'build/run/th07.data/ecldata1.ecl').read_bytes()
sub_count = struct.unpack_from('<h', data, 0)[0]

found = {}
for index in range(sub_count):
    for ins in ecl_to_lua_flow.read_sub(data, index):
        if ins['opcode'] == OPCODE:
            found.setdefault(index, []).append(ins['offset'])

for sub, offsets in sorted(found.items()):
    print(f'  sub {sub}: {len(offsets)} uses at {offsets[:4]}')
