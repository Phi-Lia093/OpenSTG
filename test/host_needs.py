"""What a standalone build of the original ECL interpreter has to provide.

The interpreter's own file is compiled unchanged; only the game's globals are replaced by test
instances. That needs three things: the types those globals are, the methods the interpreter calls
on them, and the free functions it reaches.

This lists them from the source rather than by reading it by eye.

    python test/host_needs.py
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'src/script/EclManager.cpp'


def body(text: str, start: int) -> str:
    end = text.find('\n}\n', start)
    return text[start:end if end > 0 else start + 4000]


def main() -> int:
    text = SOURCE.read_text(encoding='utf-8')

    # Everything the file reaches, whole file rather than just RunEcl, since all of it is compiled.
    globals_ = sorted(set(re.findall(r'\b(g_[A-Za-z_]\w*)', text)))
    print(f'{len(globals_)} globals:')
    for name in globals_:
        print(f'  {name}')

    print('\nmethods called on them:')
    members: dict[str, set[str]] = {}
    for match in re.finditer(r'\b(g_[A-Za-z_]\w*)\s*(?:\.|->)\s*([A-Za-z_]\w*)', text):
        members.setdefault(match.group(1), set()).add(match.group(2))
    for name in sorted(members):
        print(f'  {name}: {sorted(members[name])}')

    print('\nother functions reached that are not the interpreter\'s own:')
    known = {
        'memcpy', 'memset', 'printf', 'fprintf', 'sprintf', 'strlen', 'sinf', 'cosf', 'atan2f',
        'sqrtf', 'fabsf', 'powf', 'floorf', 'ceilf', 'fmodf', 'rand', 'abs', 'min', 'max',
    }
    called = set()
    for match in re.finditer(r'\b([A-Z][A-Za-z_]*::[A-Za-z_]\w*)\s*\(', text):
        called.add(match.group(1))
    for name in sorted(called):
        print(f'  {name}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
