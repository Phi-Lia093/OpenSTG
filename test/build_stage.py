"""Build a stage's Lua, letting hand-written subroutines replace theirs.

The generator does what it can and gets most subroutines right. The ones it mis-nests are written by
hand, one file per subroutine in test/manual, named after the subroutine it holds.

A hand-written file holds a bare function:

    return function(e)
      e:at(0)
      ...
    end

which is spliced in whole. Writing a function rather than a table keeps the file readable on its
own, and the comment at its top can say what the subroutine does and why it is not generated.

    python test/build_stage.py ecldata1
"""

from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow

MANUAL = ROOT / 'test/manual'


def main() -> int:
    name = sys.argv[1] if len(sys.argv) > 1 else 'ecldata1'
    source = ROOT / f'build/run/th07.data/{name}.ecl'
    data = source.read_bytes()
    names = ecl_to_lua_flow.opcode_names()
    sub_count = struct.unpack_from('<h', data, 0)[0]

    # The hand-written subroutines: test/manual/<stage>/35.lua holds subroutine 35 of that stage.
    #
    # They are kept per stage rather than in one directory, because a subroutine number means a
    # different script in each stage. A file in test/manual/ dated before this rule was kept belongs
    # to the first stage it was written for.
    manual: dict[int, str] = {}
    manual_dir = MANUAL / name
    if manual_dir.is_dir():
        for path in sorted(manual_dir.glob('*.lua')):
            match = re.fullmatch(r'(\d+)\.lua', path.name)
            if not match:
                continue
            number = int(match.group(1))
            manual[number] = path.read_text(encoding='utf-8')

    out = [f'-- Generated from {source.name} by test/build_stage.py.']
    out.append('-- A subroutine marked hand-written is taken whole from test/manual.')
    out.append('return {')
    generated = 0
    hand = 0
    failed: list[tuple[int, str]] = []
    for index in range(sub_count):
        if index in manual:
            text = manual[index]
            body = re.sub(r'^return\s+function\s*\(e\)\s*\n', '', text, flags=re.M)
            body = re.sub(r'\nend\s*$', '', body)
            out.append(f'  -- [{index}] written by hand, from test/manual/{name}/{index}.lua')
            out.append(f'  [{index}] = function(e)')
            out.extend(body.splitlines())
            out.append('  end,')
            hand += 1
            continue
        converter = ecl_to_lua_flow.Converter(ecl_to_lua_flow.read_sub(data, index), names)
        out.append(f'  [{index}] = function(e)')
        try:
            out.extend(converter.emit())
        except RecursionError as error:
            # The converter gave up on this one. What is written instead says so, so that a stage
            # can be built and the rest of it compared while this subroutine is being written by
            # hand -- and so that running the stage without doing so fails loudly rather than
            # quietly doing nothing.
            failed.append((index, str(error)))
            out.append(f'    error("subroutine {index} was not converted: {error}")')
        out.append('  end,')
        generated += 1
    out.append('}')

    target = ROOT / 'test' / f'{name}_lua.lua'
    target.write_text('\n'.join(out) + '\n', encoding='utf-8')
    print(f'{name}: {sub_count} subroutines, {generated} generated, {hand} hand-written')
    print(f'  written to {target.name}')
    if failed:
        print(f'  {len(failed)} the converter could not write, and need doing by hand:')
        for index, why in failed:
            print(f'    [{index}] {why}')
    if manual:
        print(f'  hand-written: {sorted(manual)}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
