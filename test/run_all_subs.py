"""Run every subroutine of a converted stage and list what the runner is still missing.

A subroutine that fails does so because the runner has no method for an instruction it reaches, and
the message names which. Collecting them over the whole stage gives the remaining work as one list
rather than one fault at a time.

    python test/run_all_subs.py test/stage1_generated.lua [steps]
"""

import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'


def main() -> int:
    stage = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'test/stage1_generated.lua'
    steps = sys.argv[2] if len(sys.argv) > 2 else '100'

    text = stage.read_text(encoding='utf-8')
    numbers = sorted({int(m) for m in re.findall(r'^\s*\[(\d+)\] = function', text, re.M)})
    print(f'{len(numbers)} subroutines in {stage.name}')

    missing = Counter()
    ran = 0
    failed = []

    for number in numbers:
        result = subprocess.run([str(DRIVER), str(RUNNER), str(stage), str(number), steps],
                                capture_output=True, text=True, timeout=60)
        if result.returncode == 0:
            ran += 1
            continue
        match = re.search(r"method '(\w+)'", result.stderr)
        if match:
            missing[match.group(1)] += 1
        else:
            failed.append((number, result.stderr.strip().splitlines()[0][:100]))

    print(f'ran: {ran}, failed: {len(numbers) - ran}')
    if missing:
        print('\nmissing methods, by how many subroutines stop at them:')
        for name, count in missing.most_common():
            print(f'  {name:40} {count}')
    if failed:
        print('\nother failures:')
        for number, message in failed[:10]:
            print(f'  sub {number}: {message}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
