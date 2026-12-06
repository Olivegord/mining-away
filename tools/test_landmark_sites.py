#!/usr/bin/env python3
"""How often each DigCube.LANDMARKS entry finds a site, over 200 world seeds.

Runs src/DigCube.lua in the open Studio's Luau (read-only). Exits 1 if any landmark is
placed on fewer than MIN of the seeds.
"""
import json, pathlib, sys
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import studio_apply as apply  # noqa: E402
ROOT = HERE.parent
MIN = 0.9
code = ('local DigCube=(function()\n' + (ROOT / 'src/DigCube.lua').read_text().replace('--!strict\n', '') + '\nend)()\n'
        + '''
local placed,n={},200
for seed=1,n do
 DigCube.useBiomes(seed*7919+13)
 for _,s in ipairs(DigCube.landmarkSites()) do placed[s.name]=(placed[s.name] or 0)+1 end
 if seed%20==0 then task.wait() end
end
local out={}
for _,l in ipairs(DigCube.LANDMARKS) do out[(l.extra and '(extra) ' or '')..l.name]=(placed[l.name] or 0)/n end
return game:GetService('HttpService'):JSONEncode(out)
''')
studio = apply.Studio()
try:
    studio.select_game()
    rates = json.loads(str(studio.luau(code)))
finally:
    studio.close()
print(json.dumps(rates, indent=1))
sys.exit(0 if all(v >= MIN for k, v in rates.items() if not k.startswith('(extra)')) else 1)
