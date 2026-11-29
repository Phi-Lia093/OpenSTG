"""Where each manager method the interpreter calls is defined.

The headless build needs a handful of them to do nothing, and doing nothing has to be written where
the definition is. This finds the file and line for each, so the edit is exact rather than a search
through the sources.

    python test/host_stub_targets.py
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# What RunEcl reaches: manager, method.
TARGETS = [
    ('AsciiManager', 'SetBossMarkerInterrupt'),
    ('BulletManager', 'RemoveAllBullets'),
    ('BulletManager', 'RemoveBulletsInRadius'),
    ('BulletManager', 'SpawnBulletPattern'),
    ('BulletManager', 'SpawnLaserPattern'),
    ('EffectManager', 'SpawnEffect'),
    ('EffectManager', 'SpawnMovingParticles'),
    ('EnemyManager', 'RemoveAllEnemies'),
    ('EnemyManager', 'SpawnEnemyEx'),
    ('GameManager', 'AddCherryPlus'),
    ('Gui', 'SetBossHealth'),
    ('ItemManager', 'SpawnItem'),
    ('SoundPlayer', 'PlaySoundByIdx'),
]


def main() -> int:
    sources = {path.stem: path for path in (ROOT / 'src').rglob('*.cpp')}

    for manager, method in TARGETS:
        path = sources.get(manager)
        if path is None:
            print(f'{manager}::{method}: no source file')
            continue
        text = path.read_text(encoding='utf-8')
        pattern = re.compile(rf'^[^\n]*\b{manager}::{method}\s*\(', re.M)
        match = pattern.search(text)
        if not match:
            print(f'{manager}::{method}: not found in {path.name}')
            continue
        line = text[:match.start()].count('\n') + 1
        body = text[match.start():match.start() + 120].splitlines()[0]
        print(f'{path.relative_to(ROOT).as_posix()}:{line}  {body.strip()[:80]}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
