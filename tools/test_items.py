#!/usr/bin/env python3
"""Run tests/items.spec.lua against src/Items.lua in the open Studio's Luau (read-only)."""
import pathlib, sys
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import studio_apply as apply  # noqa: E402
ROOT = HERE.parent
code = ('local Items=(function()\n' + (ROOT / 'src/Items.lua').read_text().replace('--!strict\n', '') + '\nend)()\n'
        + (ROOT / 'tests/items.spec.lua').read_text())
server = (ROOT / 'src/Server.lua').read_text()
a = server.index('function scene.itemUsable(dig,cube,id)')
b = server.index('-- The style each shape breaks with')
plan = ('local Items=(function()\n' + (ROOT / 'src/Items.lua').read_text().replace('--!strict\n', '') + '\nend)()\n'
        + 'local DigCube=(function()\n' + (ROOT / 'src/DigCube.lua').read_text().replace('--!strict\n', '') + '\nend)()\n'
        + 'local Shops={Items=Items}\nlocal now=100\nlocal scene={digBlocked=function() return false end}\n'
        + server[a:b] + '\n' + (ROOT / 'tests/item-plan.spec.lua').read_text())
studio = apply.Studio()
ok = True
try:
    studio.select_game()
    for c in (code, plan):
        out = str(studio.luau(c))
        print(out)
        ok = ok and 'PASS' in out
finally:
    studio.close()
sys.exit(0 if ok else 1)
