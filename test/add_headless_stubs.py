"""Give a few manager methods an empty body when building without the game.

The headless interpreter is the game's own, running its own scripts. What it cannot have is the
machinery behind the instructions that ask for something to happen: a bullet pattern needs a bullet
manager with arrays and sprites, an effect needs a renderer, an item needs a draw list.

Those methods get an empty body when `TH07_HEADLESS` is defined, and nothing at all when it is not.
What an instruction *means* is unchanged -- the interpreter decides where to go next before it calls
one, and the sequence being compared is written before that -- so a method that does nothing changes
nothing being measured.

The guard is on the definition only. The declarations stay as they are, so a normal build compiles
exactly the same code it did before; this is one `#ifdef` around four function bodies.

    python test/add_headless_stubs.py            # report
    python test/add_headless_stubs.py --write
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# The methods that reach machinery which is not there. Each is replaced by a body that does nothing
# but return what its caller expects.
STUBS = [
    ('src/game/BulletManager.cpp', 'i32 BulletManager::SpawnBulletPattern(', 'return 0;'),
    ('src/game/BulletManager.cpp', 'Laser *BulletManager::SpawnLaserPattern(', 'return nullptr;'),
    ('src/game/BulletManager.cpp', 'void BulletManager::RemoveAllBullets(', ''),
    ('src/game/BulletManager.cpp', 'void BulletManager::RemoveBulletsInRadius(', ''),
    ('src/game/EffectManager.cpp', 'Effect *EffectManager::SpawnEffect(', 'return nullptr;'),
    ('src/game/EffectManager.cpp', 'Effect *EffectManager::SpawnMovingParticles(', 'return nullptr;'),
    ('src/game/ItemManager.cpp', 'Item *ItemManager::SpawnItem(', 'return nullptr;'),
]

MARKER = 'TH07_HEADLESS'


def find_body_end(text: str, start: int) -> int:
    """Index just past the closing brace of the function that opens at `start`."""
    brace = text.find('{', start)
    if brace < 0:
        return -1
    depth = 0
    for index in range(brace, len(text)):
        if text[index] == '{':
            depth += 1
        elif text[index] == '}':
            depth -= 1
            if depth == 0:
                return index + 1
    return -1


def main() -> int:
    write = '--write' in sys.argv
    changed = 0

    for relative, signature, returns in STUBS:
        path = ROOT / relative
        text = path.read_text(encoding='utf-8')
        if MARKER in text:
            print(f'{path.name}: already guarded')
            continue

        start = text.find(signature)
        if start < 0:
            print(f'{path.name}: {signature.strip()} not found')
            continue
        end = find_body_end(text, start)
        if end < 0:
            print(f'{path.name}: {signature.strip()} has no body')
            continue

        # The signature line keeps its place; the body is replaced.
        brace = text.find('{', start)
        head = text[start:brace]
        stub = f'\n#if defined({MARKER})\n{head}{{\n    {returns}\n}}\n#else\n'
        text = text[:start] + stub + text[start:end] + '\n#endif\n' + text[end:]
        print(f'{path.name}: guarded {signature.strip()[:50]}')
        changed += 1
        if write:
            path.write_text(text, encoding='utf-8')

    if not write and changed:
        print('\n(report only; pass --write to add the guards)')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
