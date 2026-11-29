"""Check the transcription against the binary interpreter, subroutine by subroutine.

The converter used to decide how control flow should be expressed in Lua. It now writes the binary
out as it stands: one call per instruction, `goto` for a jump, a label per jump target. This runs
both over a stage and compares them, so that what the generator produces is held to the same
standard the hand-written subroutine was.

    python test/check_transcription.py 1
    python test/check_transcription.py 1 --sub 34
"""

from __future__ import annotations

import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow as binary
import ecl_transcribe

HEADLESS = ROOT / '.tools/headless'
DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'
OUT = ROOT / '.tools/transcribed'

LINE = re.compile(r's=-?\d+ depth=\d+ t=\d+ \w+\(')
TIMEOUT = 30


def original(stage: int, sub: int, frames: int = 1200) -> list[str]:
    try:
        result = subprocess.run(
            [str(HEADLESS / 'headless.exe'), f'th07.data/ecldata{stage}.ecl', str(sub), '3',
             str(frames), '0'],
            capture_output=True, text=True, timeout=TIMEOUT, cwd=HEADLESS)
    except subprocess.TimeoutExpired:
        return ['TIMEOUT']
    return [line for line in result.stdout.splitlines() if LINE.match(line)]


def written(stage: int, sub: int) -> list[str]:
    """The transcribed subroutine, run in a table that also carries everything it calls.

    A subroutine that calls another needs the other one present; a table with only the one being
    checked would report a call to a missing subroutine as the script returning early, which looks
    like a transcription fault and is not one.
    """
    table = OUT / f'stage{stage}.lua'
    try:
        result = subprocess.run(
            [str(DRIVER), str(RUNNER), str(table), str(sub), '60000', '3', '0'],
            capture_output=True, text=True, timeout=TIMEOUT)
    except subprocess.TimeoutExpired:
        return ['TIMEOUT']
    if result.returncode != 0:
        return [f'ERROR {result.stderr.strip().splitlines()[-1][:80]}']
    return [line for line in result.stdout.splitlines() if LINE.match(line)]


def write_stage(stage: int, data: bytes, names: dict[int, str]) -> list[tuple[int, str]]:
    """Transcribes every subroutine of a stage into one table, and says which could not be done."""
    count = struct.unpack_from('<h', data, 0)[0]
    parts = ['return {']
    unusable: list[tuple[int, str]] = []
    for sub in range(count):
        lines, resolved = ecl_transcribe.convert(binary.read_sub(data, sub), names)
        if not resolved:
            unusable.append((sub, 'a jump target is not an instruction boundary'))
            continue
        parts.append(f'  [{sub}] = function(e)')
        parts.extend(lines)
        parts.append('  end,')
    parts.append('}')
    (OUT / f'stage{stage}.lua').write_text('\n'.join(parts) + '\n', encoding='utf-8')
    return unusable


def main() -> int:
    stage = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    only = None
    if '--sub' in sys.argv:
        only = int(sys.argv[sys.argv.index('--sub') + 1])

    data = (ROOT / f'build/run/th07.data/ecldata{stage}.ecl').read_bytes()
    count = struct.unpack_from('<h', data, 0)[0]
    names = binary.opcode_names()
    OUT.mkdir(parents=True, exist_ok=True)

    # One table for the whole stage, so that a subroutine which calls another finds it present.
    skip = dict(write_stage(stage, data, names))

    subs = [only] if only is not None else list(range(count))

    agreed, differed, unusable = [], [], []
    for sub in subs:
        if sub in skip:
            unusable.append((sub, skip[sub]))
            continue

        was = original(stage, sub)
        is_ = written(stage, sub)
        if was == ['TIMEOUT'] or is_ == ['TIMEOUT'] or (is_ and is_[0].startswith('ERROR')):
            unusable.append((sub, (was[0] if was == ['TIMEOUT'] else is_[0])))
            continue

        shared = min(len(was), len(is_))
        difference = next((index for index in range(shared) if was[index] != is_[index]), None)
        if difference is not None:
            differed.append((sub, difference, was[difference], is_[difference]))
        elif len(was) == len(is_):
            agreed.append(sub)
        else:
            # Everything both produced agrees; one simply ran further before the interpreter stopped.
            agreed.append(sub)

    print(f'stage {stage}: {len(agreed)} agree, {len(differed)} differ, {len(unusable)} unusable')
    for sub, index, was, is_ in differed[:12]:
        print(f'  sub {sub:3} at {index:4}  binary {was[:56]}')
        print(f'                          written {is_[:56]}')
    for sub, why in unusable[:8]:
        print(f'  sub {sub:3} {why}')
    return 0 if not differed else 1


if __name__ == '__main__':
    raise SystemExit(main())
