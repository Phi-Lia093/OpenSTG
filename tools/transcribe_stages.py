"""Write every stage in the transcribed shape, into the asset tree.

Each stage goes to `assets/ecl/ecldataN.lua` as one table the game reads:

  * `timelines` -- the stage's spawn/dialogue schedule, one array per timeline. This used to stay
    in the binary `.ecl` file and be interpreted by `EnemyManager::RunEclTimeline`; it is now data
    in the same file as the subroutines, so the game no longer opens `ecldataN.ecl` at all. Each
    record is `{ time, arg0, opcode, args... }`, with the argument words exactly as the binary
    holds them (float arguments are their bit patterns, the same convention the subroutines use).
  * `[subId] = function(e)` -- one transcribed subroutine per entry, as before.

The timeline writer does not restructure anything: records keep their order, their time and every
argument word. A record's size in the binary may be 8, 16 or 32 bytes depending on how many
arguments it carries; only the bytes it actually has are written out, and the game pads the rest.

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

# The extracted archive is the source; build/run/th07.data is only a fallback for a tree that has
# already been assembled and still has the binary.
ARCHIVE = ROOT / '.tools/th07.archive'
ASSEMBLED = ROOT / 'build/run/th07.data'


def read_timelines(data: bytes) -> list[list[tuple[int, int, int, tuple[int, ...]]]]:
    """Decode the timeline section of an ECL file into rows of raw fields."""
    _sub_count, timeline_count = struct.unpack_from('<hh', data, 0)
    offsets = struct.unpack_from('<16I', data, 4)

    timelines = []
    for index in range(timeline_count):
        offset = offsets[index]
        rows = []
        while offset + 8 <= len(data):
            time, arg0, opcode, size = struct.unpack_from('<hhhh', data, offset)
            if time < 0:
                break
            if size <= 0:
                break
            words = max(0, (size - 8) // 4)
            words = min(words, 6)
            if offset + 8 + 4 * words > len(data):
                break
            args = struct.unpack_from(f'<{words}i', data, offset + 8) if words else ()
            rows.append((time, arg0, opcode, args))
            offset += size
        timelines.append(rows)
    return timelines


def timeline_text(timelines) -> list[str]:
    lines = ['  timelines = {']
    for timeline in timelines:
        lines.append('    {')
        for time, arg0, opcode, args in timeline:
            words = ', '.join(str(word) for word in args)
            tail = f', {words}' if words else ''
            lines.append(f'      {{ {time}, {arg0}, {opcode}{tail} }},')
        lines.append('    },')
    lines.append('  },')
    return lines


def main() -> int:
    names = binary.opcode_names()
    target_dir = ROOT / 'assets/ecl'
    target_dir.mkdir(parents=True, exist_ok=True)

    for stage in range(1, 9):
        candidates = [
            ARCHIVE / f'ecldata{stage}.ecl',
            ASSEMBLED / f'ecldata{stage}.ecl',
        ]
        source = next((path for path in candidates if path.exists()), None)
        if source is None:
            print(f'stage {stage}: ecldata{stage}.ecl is missing')
            continue

        data = source.read_bytes()
        count = struct.unpack_from('<h', data, 0)[0]
        timelines = read_timelines(data)

        parts = [
            f'-- Stage {stage} enemy scripts and timeline, transcribed from {source.name}.',
            '--',
            '-- One call per instruction, in the order the binary has them, with the arguments the',
            '-- binary holds. A jump is Lua\'s own `goto` to a label named after the offset it targets;',
            '-- a conditional jump is an instruction the game evaluates, and the `goto` it guards is the',
            '-- one written here. Nothing is folded, merged, reordered or skipped.',
            '--',
            '-- `timelines` is the stage schedule the game used to read from the binary file. Each',
            '-- row is { time, arg0, opcode, args... } with raw 32-bit argument words.',
            'local stage = {',
        ]
        parts.extend(timeline_text(timelines))
        parts.append('')

        unusable = []
        for sub in range(count):
            lines, resolved = ecl_transcribe.convert(binary.read_sub(data, sub), names)
            if not resolved:
                unusable.append(sub)
                continue
            parts.append(f'  [{sub}] = function(e)')
            parts.extend(lines)
            parts.append('  end,')
            parts.append('')

        parts.append('}')
        parts.append('')
        parts.append('return stage')

        target = target_dir / f'ecldata{stage}.lua'
        # Lua sources stay LF even on Windows: Git would otherwise rewrite the whole file, and the
        # game is not the only reader -- the diff of a transcription should show only what changed.
        target.write_text('\n'.join(parts) + '\n', encoding='utf-8', newline='\n')

        written = count - len(unusable)
        records = sum(len(timeline) for timeline in timelines)
        print(f'stage {stage}: {written} of {count} subroutines, '
              f'{len(timelines)} timelines / {records} records'
              + (f'; {len(unusable)} need a hand: {unusable}' if unusable else ''))

    return 0


if __name__ == '__main__':
    raise SystemExit(main())
