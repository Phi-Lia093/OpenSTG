"""Which subroutine the converter cannot finish.

The seventh stage takes longer to convert than the batch allowed. Reading the file is instant, so
what is slow is one subroutine, and what is slow about it is that `emit_condition` recurses without
bound: a condition whose block contains a condition jumping back to the first is an infinite
descent, and the only thing that ends it is running out of memory.

Each subroutine is converted in a subprocess so that one that never finishes can be killed and the
next one tried. On Windows there is no alarm signal, so the limit has to come from outside.

    python test/find_slow.py ecldata7
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

ONE = '''
import sys
sys.path.insert(0, 'test')
import ecl_to_lua_flow as c
data = open('build/run/th07.data/{name}.ecl', 'rb').read()
converter = c.Converter(c.read_sub(data, {index}), c.opcode_names())
converter.emit()
'''

LIMIT = 5


def main() -> int:
    name = sys.argv[1] if len(sys.argv) > 1 else 'ecldata7'
    data = (ROOT / f'build/run/th07.data/{name}.ecl').read_bytes()
    count = int.from_bytes(data[:2], 'little', signed=True)

    slow = []
    broken = []
    for index in range(count):
        script = ONE.format(name=name, index=index)
        try:
            result = subprocess.run([sys.executable, '-c', script], cwd=ROOT, timeout=LIMIT,
                                    capture_output=True, text=True)
        except subprocess.TimeoutExpired:
            slow.append(index)
            print(f'  sub {index}: did not finish in {LIMIT}s', flush=True)
            continue
        if result.returncode != 0:
            broken.append((index, result.stderr.strip().splitlines()[-1][:90]))

    print(f'\n{slow} did not finish')
    for index, why in broken:
        print(f'  sub {index}: {why}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
