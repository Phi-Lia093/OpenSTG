"""Add the recording form of every opcode the runner does not yet have.

Most instructions do one of two things: set a field on the enemy, or ask the game to make something.
The first kind needs nothing but to be reported -- the comparison is against the game's trace, which
records instructions rather than their effects -- and the second is reported the same way, with the
bullets or particles counted as arguments.

So the bulk of the instruction set is mechanical: one method per name, recording its arguments. What
is written by hand is what the runner itself has to decide: arithmetic, jumps and loops, calls, and
the comparisons.

This adds the mechanical ones and leaves the rest alone. A method that already exists is not
touched, so the hand-written ones -- SET_INT, JUMP, END and the like -- survive.

    python test/add_runner_methods.py            # what would be added
    python test/add_runner_methods.py --write
"""

from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RUNNER = ROOT / 'test/vm/ecl_runner.lua'

# Written by hand rather than by this script: they act on the runner, not on the enemy.
HAND_WRITTEN = {
    'at', 'END', 'tick', 'jumped', 'record', 'run', 'intRegister', 'setIntRegister', 'fire',
    'compare', 'SUB_CALL', 'SUB_RET', 'SET_INT', 'DEC_JUMP', 'JUMP',
    'SPAWN_BULLET_PATTERN_SPREAD_AIMED',
    # Arithmetic and randomness: these produce a value, so reporting them is not enough.
    'ADD', 'SUB', 'MUL', 'DIV', 'MOD',
    'ADD_FLOAT', 'SUB_FLOAT', 'MUL_FLOAT', 'DIV_FLOAT',
    'SET_FLOAT', 'RAND', 'RAND_ADD', 'RAND_FLOAT', 'RAND_SIGN_FLOAT', 'RAND_FLOAT_ADD',
    'NORMALIZE_ANGLE', 'GET_EXIT_ANGLE', 'ADD_NORMALIZE_ANGLE',
}

# How many arguments each opcode takes, when it is not simply the whole tail.
# Left empty: the number is not fixed per opcode -- it is whatever the file holds -- so each method
# takes a variadic and records what it got.
def main() -> int:
    path = ROOT / 'build/run/th07.data/ecldata1.ecl'
    if not path.exists():
        print('no stage file to read opcode numbers from')
        return 1
    data = path.read_bytes()

    sys.path.insert(0, str(ROOT / 'test'))
    import ecl_to_lua_flow

    names = ecl_to_lua_flow.opcode_names()
    sub_count = struct.unpack_from('<h', data, 0)[0]

    used = set()
    for index in range(sub_count):
        for ins in ecl_to_lua_flow.read_sub(data, index):
            used.add(ins['opcode'])

    text = RUNNER.read_text(encoding='utf-8')
    have = set(re.findall(r'function EclRunner:([A-Za-z_0-9]+)\(', text))

    additions = []
    for opcode in sorted(used):
        name = names.get(opcode)
        if name is None or name == 'UNIMP':
            continue
        if name in have or name in HAND_WRITTEN:
            continue
        additions.append(name)

    if not additions:
        print('nothing to add')
        return 0

    print(f'{len(additions)} methods to add')
    for name in additions:
        print(f'  {name}')

    if '--write' not in sys.argv:
        print('\n(dry run; pass --write to add them)')
        return 0

    block = ['', '-- The instructions that only set something on the enemy, or ask the game to make',
             '-- something. Each reports the arguments it was given and nothing else: what the',
             '-- game does with them is the game\'s, and what is being checked is that the script',
             '-- asks for the same things, in the same order, at the same moments.', '']
    for name in additions:
        block.append(f'function EclRunner:{name}(...)')
        block.append(f'    self:record(\'{name}\', ...)')
        block.append('end')
        block.append('')

    anchor = 'return EclRunner'
    position = text.rfind(anchor)
    RUNNER.write_text(text[:position] + '\n'.join(block) + '\n' + text[position:], encoding='utf-8')
    print(f'\nwrote {RUNNER}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
