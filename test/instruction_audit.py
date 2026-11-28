"""Which instructions the format defines, and which the runner answers for.

The stages use 127 of the 158 the enum names, and a stage only exercises what it happens to reach.
An instruction nothing reached is still one a script can name -- a later stage, a different
difficulty, a path the recording never took -- so the number that matters for the runner is how
many of the whole enum it implements, not how many of the recorded ones.

    python test/instruction_audit.py
"""

import re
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
    names = ecl_to_lua_flow.opcode_names()
    defined = sorted({name for name in names.values() if name != 'UNIMP'})

    # The conditional jumps are written as an `if` by the converter, and the exit instructions by
    # the runner itself, so no method carries those names.
    converted = {name for name in defined if name.startswith('JUMP_IF_')}
    handled = {'END', 'SUB_RET', 'JUMP', 'DEC_JUMP'}

    candidates = [name for name in defined if name not in converted and name not in handled]

    list_file = ROOT / '.tools/ecl-vm-test/all_names.lua'
    list_file.parent.mkdir(parents=True, exist_ok=True)
    list_file.write_text('return {\n' + ''.join(f"  '{n}',\n" for n in candidates) + '}\n',
                         encoding='utf-8')
    probe = ROOT / '.tools/ecl-vm-test/probe_all.lua'
    probe.write_text(PROBE.replace('NAME_LIST', str(list_file).replace('\\', '/')), encoding='utf-8')

    driver = ROOT / '.tools/ecl-vm-test/driver.exe'
    empty_sub = ROOT / '.tools/ecl-vm-test/empty.lua'
    if not empty_sub.exists():
        empty_sub.write_text('return { [0] = function(e) e:END() end }\n', encoding='utf-8')

    import subprocess
    result = subprocess.run([str(driver), str(probe), str(empty_sub), '0', '1', '1'],
                            capture_output=True, text=True, cwd=ROOT, timeout=120)
    missing = [line for line in result.stdout.splitlines() if line.strip()]

    print(f'the format defines {len(defined)} instructions')
    print(f'  written as an `if` by the converter: {len(converted)}')
    print(f'  handled by the runner itself:        {len(handled)}')
    print(f'  the runner answers for:              {len(candidates) - len(missing)} of '
          f'{len(candidates)}')

    if missing:
        print(f'\n{len(missing)} not implemented:')
        for name in missing:
            print(f'  {name}')
    else:
        print('\nevery instruction the format defines is implemented')
    return 0


if __name__ == '__main__':
    sys.exit(main())
