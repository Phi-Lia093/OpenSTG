"""Check that the runner actually answers for every instruction a set of stages uses.

The coverage tool looks for `function EclRunner:NAME(`, which misses the ones the runner installs
from a table of names. This asks the runner itself: it loads the file and checks whether a method
exists for each name, which is what a call would do.

    python test/runner_has.py ecldata4 ecldata5
"""

import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow

PROBE = '''
local EclRunner = dofile('test/vm/ecl_runner.lua')
local runner = EclRunner.new()
local names = dofile('NAME_LIST')
local missing = {}
for _, name in ipairs(names) do
    if type(runner[name]) ~= 'function' then
        missing[#missing + 1] = name
    end
end
print(table.concat(missing, '\\n'))
'''


def main() -> int:
    stages = sys.argv[1:] or ['ecldata1']

    names = ecl_to_lua_flow.opcode_names()
    used = set()
    for stage in stages:
        data = (ROOT / f'build/run/th07.data/{stage}.ecl').read_bytes()
        count = struct.unpack_from('<h', data, 0)[0]
        for index in range(count):
            for ins in ecl_to_lua_flow.read_sub(data, index):
                name = names.get(ins['opcode'])
                if name and name != 'UNIMP':
                    used.add(name)

    # The conditional jumps are written by the converter as an `if`, so no method carries them.
    skipped = {name for name in used if name.startswith('JUMP_IF_')}
    used -= skipped

    list_file = ROOT / '.tools/ecl-vm-test/names.lua'
    list_file.parent.mkdir(parents=True, exist_ok=True)
    list_file.write_text('return {\n' + ''.join(f"  '{n}',\n" for n in sorted(used)) + '}\n',
                         encoding='utf-8')

    probe = ROOT / '.tools/ecl-vm-test/probe_has.lua'
    probe.write_text(PROBE.replace('NAME_LIST', str(list_file).replace('\\', '/')), encoding='utf-8')

    driver = ROOT / '.tools/ecl-vm-test/driver.exe'
    empty_sub = ROOT / '.tools/ecl-vm-test/empty.lua'
    empty_sub.write_text('return { [0] = function(e) e:END() end }\n', encoding='utf-8')

    result = subprocess.run([str(driver), str(probe), str(empty_sub), '0', '1', '1'],
                            capture_output=True, text=True, cwd=ROOT, timeout=120)
    missing = [line for line in result.stdout.splitlines() if line.strip()]

    print(f'{len(used)} instructions used by {", ".join(stages)}')
    if missing:
        print(f'{len(missing)} the runner does not answer for:')
        for name in missing:
            print(f'  {name}')
    else:
        print('the runner answers for all of them')
    return 0


if __name__ == '__main__':
    sys.exit(main())
