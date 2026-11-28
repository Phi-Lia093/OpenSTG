"""Print one subroutine of an ECL file as instructions.

The format is a header naming how many subroutines and timelines there are, a 16-entry timeline
offset table, then an offset per subroutine, then the subroutines themselves as runs of
instructions. Each instruction is a fixed 12-byte head and a variable tail of argument words.

This is the same reading the interpreter does, done separately so it can be compared with it.
"""

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/th07.data/ecldata1.ecl'
wanted = int(sys.argv[2]) if len(sys.argv) > 2 else 1

data = path.read_bytes()
sub_count, timeline_count = struct.unpack_from('<hh', data, 0)
timeline_offsets = struct.unpack_from('<16I', data, 4)
sub_offsets = struct.unpack_from(f'<{sub_count}I', data, 0x44)

print(f'{path.name}: {sub_count} subs, {timeline_count} timelines')
print(f'timelines at {[hex(o) for o in timeline_offsets[:timeline_count]]}')

if wanted >= sub_count:
    print(f'no sub {wanted}')
    raise SystemExit(1)

start = sub_offsets[wanted]
# A sub runs until the end of the file or the next sub, whichever comes first.
ends = sorted(o for o in sub_offsets if o > start)
end = ends[0] if ends else len(data)

print(f'\nsub {wanted}: offset {start} (0x{start:x}), {end - start} bytes\n')

pos = start
index = 0
while pos + 12 <= end:
    time, opcode, size, unused, skip, mask = struct.unpack_from('<IhhBBH', data, pos)
    if size < 12:
        print(f'  [{index}] at +{pos - start}: size {size} is impossible, stopping')
        break
    count = (size - 12) // 4
    words = struct.unpack_from(f'<{count}I', data, pos + 12) if count else ()
    rendered = ' '.join(f'{w:08x}' for w in words) if words else '-'
    print(f'  [{index:3}] +{pos - start:4}  t={time:5}  id={opcode:3}  '
          f'size={size:3}  skip={skip:3}  mask=0x{mask:04x}  {rendered}')
    pos += size
    index += 1
