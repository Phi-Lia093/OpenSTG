"""Write a whole stage file as one Lua table of subroutines.

The converter works one subroutine at a time, which is what a reader wants; a comparison wants the
whole stage in one file so that any subroutine can be started and its calls can find their callees.

    python test/convert_stage.py ecldata2
"""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow


def main() -> int:
    name = sys.argv[1] if len(sys.argv) > 1 else 'ecldata1'
    source = ROOT / f'build/run/th07.data/{name}.ecl'
    data = source.read_bytes()
    names = ecl_to_lua_flow.opcode_names()
    sub_count = struct.unpack_from('<h', data, 0)[0]

    out = ['-- Generated from ' + source.name + ' by test/convert_stage.py.']
    out.append('-- One call per instruction, in the order the file holds them.')
    out.append('return {')
    problems = 0
    for index in range(sub_count):
        converter = ecl_to_lua_flow.Converter(ecl_to_lua_flow.read_sub(data, index), names)
        body = converter.emit()
        problems += sum(1 for line in body if 'UNRESOLVED' in line or 'WARNING' in line)
        out.append(f'  [{index}] = function(e)')
        out.extend(body)
        out.append('  end,')
    out.append('}')

    target = ROOT / 'test' / f'{name}_lua.lua'
    target.write_text('\n'.join(out) + '\n', encoding='utf-8')
    print(f'{name}: {sub_count} subroutines, {problems} notes, written to {target.name}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
