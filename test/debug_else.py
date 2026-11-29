"""Trace what emit_condition computes for one condition, so an empty else can be explained."""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow as c


def main() -> int:
    stage = sys.argv[1] if len(sys.argv) > 1 else 'ecldata1'
    sub = int(sys.argv[2]) if len(sys.argv) > 2 else 29
    offset = int(sys.argv[3]) if len(sys.argv) > 3 else 40

    data = (ROOT / f'build/run/th07.data/{stage}.ecl').read_bytes()
    instructions = c.read_sub(data, sub)
    converter = c.Converter(instructions, c.opcode_names())

    index = converter.by_offset[offset]
    ins = instructions[index]
    target = ins['offset'] + struct.unpack('<i', struct.pack('<I', ins['args'][3]))[0]
    first = converter.by_offset[target]
    body = instructions[index + 1:first]

    print(f'condition at +{offset}: target +{target} (index {first})')
    print(f'body has {len(body)} instructions: {[i["offset"] for i in body]}')

    for position, item in enumerate(body):
        if item['opcode'] in (c.JUMP, c.DEC_JUMP):
            jump_target = item['offset'] + struct.unpack(
                '<i', struct.pack('<I', item['args'][1]))[0]
            print(f'  jump at +{item["offset"]} -> +{jump_target}, '
                  f'in loops={item["offset"] in converter.loops}')
            else_first = converter.by_offset.get(target)
            else_end = converter.by_offset.get(jump_target, len(instructions))
            print(f'  would write else from index {else_first} to {else_end} '
                  f'({else_end - else_first} instructions)')

    lines, next_index = converter.emit_condition(ins, index)
    print(f'\nemitted {len(lines)} lines, next index {next_index}')
    for line in lines:
        print('  ' + line)
    return 0


if __name__ == '__main__':
    sys.exit(main())
