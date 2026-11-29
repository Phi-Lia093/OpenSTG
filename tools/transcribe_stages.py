"""Write every stage in the transcribed shape, into the asset tree.

The scripts in `assets/ecl/` were written by the old converter, which decided how control flow should
be expressed in Lua. The transcription writes the binary out as it stands, and it is what the game
runs now, so the assets have to be what it produces.

Each stage goes to `assets/ecl/ecldataN.lua` as one table, the way the game reads it.

    python tools/transcribe_stages.py
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow as binary
import ecl_transcribe


def main() -> int:
    names = binary.opcode_names()
    target_dir = ROOT / 'assets/ecl'
    target_dir.mkdir(parents=True, exist_ok=True)

    for stage in range(1, 9):
        source = ROOT / f'build/run/th07.data/ecldata{stage}.ecl'
        if not source.exists():
            print(f'stage {stage}: {source.name} is missing')
            continue

        data = source.read_bytes()
        count = struct.unpack_from('<h', data, 0)[0]

        parts = [
            f'-- Stage {stage} enemy scripts, transcribed from {source.name}.',
            '--',
            '-- One call per instruction, in the order the binary has them, with the arguments the',
            '-- binary holds. A jump is Lua\'s own `goto` to a label named after the offset it targets;',
            '-- a conditional jump is an instruction the game evaluates, and the `goto` it guards is the',
            '-- one written here. Nothing is folded, merged, reordered or skipped.',
            'return {',
        ]

        unusable = []
        for sub in range(count):
            lines, resolved = ecl_transcribe.convert(binary.read_sub(data, sub), names)
            if not resolved:
                unusable.append(sub)
                continue
            parts.append(f'  [{sub}] = function(e)')
            parts.extend(lines)
            parts.append('  end,')

        parts.append('}')

        target = target_dir / f'ecldata{stage}.lua'
        target.write_text('\n'.join(parts) + '\n', encoding='utf-8')

        written = count - len(unusable)
        print(f'stage {stage}: {written} of {count} subroutines'
              + (f'; {len(unusable)} need a hand: {unusable}' if unusable else ''))

    return 0


if __name__ == '__main__':
    raise SystemExit(main())
