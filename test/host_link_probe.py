"""Link the test program against the compiled interpreter and list what is still missing."""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))
import build_original_vm as b

env = b.find_environment()
objects = [str(b.BUILD / 'main.obj'), str(b.BUILD / 'EclManager.obj')]

cmd = [
    str(b.CL), '/nologo', '/MT', '/std:c++17', '/EHsc', '/O2', '/D_CRT_SECURE_NO_WARNINGS',
    *objects,
    '/Fe:' + str(b.BUILD / 'origvm.exe'),
    '/link',
    'SDL3-static.lib', 'lua54-static.lib', 'user32.lib', 'gdi32.lib', 'winmm.lib', 'ole32.lib',
    'advapi32.lib', 'shell32.lib', 'setupapi.lib', 'oleaut32.lib', 'uuid.lib', 'version.lib',
    'opengl32.lib',
]

result = subprocess.run(cmd, env=env, capture_output=True, text=True, cwd=b.BUILD)
text = result.stdout + result.stderr

unresolved = {}
for line in text.splitlines():
    match = re.search(r'unresolved external symbol ([^ ]+) referenced in function', line)
    if match:
        symbol = match.group(1)
        unresolved[symbol] = unresolved.get(symbol, 0) + 1

print(f'link rc {result.returncode}; {len(unresolved)} distinct unresolved symbols')
for symbol in sorted(unresolved):
    print(f'  {symbol}')
