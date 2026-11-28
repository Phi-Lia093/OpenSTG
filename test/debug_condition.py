"""Show what the converter's block detection sees for one conditional jump."""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import ecl_to_lua_flow as c


def main() -> int:
    stage = sys.argv[1] if len(sys.argv) > 1 else 'ecldata3'
    sub = int(sys.argv[2]) if len(sys.argv) > 2 else 9

    data = (ROOT / f'build/run/th07.data/{stage}.ecl').read_bytes()
    instructions = c.read_sub(data, sub)
    names = c.opcode_names()
    converter = c.Converter(instructions, names)

    for index, ins in enumerate(instructions):
        if ins['opcode'] not in c.CONDITIONS:
            continue
        target = ins['offset'] + struct.unpack('<i', struct.pack('<I', ins['args'][3]))[0]
        first = converter.by_offset.get(target)
        print(f'condition at +{ins["offset"]} targets +{target} (index {first})')
        body = instructions[index + 1:first] if first else []
        print(f'  block has {len(body)} instructions: '
              f'{[(item["offset"], names.get(item["opcode"])) for item in body]}')
        for position, item in enumerate(body):
            if item['opcode'] in (c.JUMP, c.DEC_JUMP):
                jump_target = item['offset'] + struct.unpack(
                    '<i', struct.pack('<I', item['args'][1]))[0]
                print(f'    jump at +{item["offset"]} -> +{jump_target}, '
                      f'forward={jump_target > item["offset"]}, '
                      f'in loops={item["offset"] in converter.loops}')
        if ins['offset'] > 300:
            break
    return 0


if __name__ == '__main__':
    sys.exit(main())
