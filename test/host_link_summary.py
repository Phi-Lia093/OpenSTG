"""Which classes the interpreter still needs symbols from, after compiling it alone.

The list says how much of the game has to be compiled alongside it: a class with one or two members
missing is a header-only type whose definitions happen to live in a .cpp, not a whole system.
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
text = (ROOT / '.tools/linkout.txt').read_text(encoding='utf-8', errors='replace')

pattern = re.compile(r'unresolved external symbol ".*?" \(([^)]+)\)')
symbols = pattern.findall(text)
print(f'{len(symbols)} unresolved symbols')

classes = {}
for symbol in symbols:
    head = symbol.split('@')[0]
    classes[head] = classes.get(head, 0) + 1

print(f'{len(classes)} distinct classes:')
for name, count in sorted(classes.items(), key=lambda kv: -kv[1]):
    print(f'  {name:30} {count}')
