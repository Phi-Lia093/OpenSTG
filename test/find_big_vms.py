"""Find VMs whose scale grew without bound, and say which animation they belong to.

The dump is one line per VM per frame, with its scale, position and slot. A bullet that keeps getting
bigger shows up as a scale that climbs across the lines for one address.
"""

import re
import sys
from collections import defaultdict
from pathlib import Path

path = Path(sys.argv[1] if len(sys.argv) > 1 else 'anmvm.txt')

line_re = re.compile(
    r'(?P<addr>[0-9A-Fa-f]{8})\s+slot=(?P<slot>-?\d+)\s+vis=(?P<vis>\d+)\s+act=(?P<act>\d+)\s+'
    r'a=(?P<alpha>\d+)\s+spr=(?P<spr>-?\d+)\s+tex=(?P<tex>-?\d+)\s+'
    r'pos=(?P<x>-?[\d.]+),(?P<y>-?[\d.]+)\s+sc=(?P<scx>-?[\d.]+),(?P<scy>-?[\d.]+)')

# The largest scale seen per address, and how many lines mention it.
largest = {}
counts = defaultdict(int)

read = 0
with path.open(encoding='utf-8', errors='replace') as handle:
    for line in handle:
        read += 1
        if read > 400000:
            break
        match = line_re.match(line)
        if not match:
            continue
        address = match.group('addr')
        counts[address] += 1
        scale = max(float(match.group('scx')), float(match.group('scy')))
        if scale > largest.get(address, 0.0):
            largest[address] = scale

print(f'{len(largest)} distinct VMs in the first {read} lines')
print()
print('largest scale seen, by VM:')
ordered = sorted(largest.items(), key=lambda item: -item[1])
for address, scale in ordered[:20]:
    print(f'  {address}  scale {scale:10.2f}  lines {counts[address]:6}')

big = [a for a, s in largest.items() if s > 4.0]
print()
print(f'{len(big)} VMs reached a scale above 4')
