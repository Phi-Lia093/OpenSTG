"""Name the opcodes one subroutine uses, so the Lua description can be read against them."""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
block = header[header.find('enum EclOpcode'):]
block = block[:block.find('};')]

names = {}
value = 0
for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
    if match.group(2) is not None:
        value = int(match.group(2))
    names[value] = match.group(1)
    value += 1

# What dump_ecl.py prints, read back rather than re-parsed from the file.
import subprocess
result = subprocess.run([sys.executable, str(ROOT / 'test/dump_ecl.py')] + sys.argv[1:],
                        capture_output=True, text=True)
counts = Counter()
for match in re.finditer(r'id=\s*(-?\d+)', result.stdout):
    counts[int(match.group(1))] += 1

for opcode, count in sorted(counts.items()):
    print(f'{opcode:4}  {names.get(opcode, "?"):40} {count}')
