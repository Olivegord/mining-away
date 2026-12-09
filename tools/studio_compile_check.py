#!/usr/bin/env python3
"""Compile the seven bundled Sources of THIS checkout in Studio (read-only).

    python3 tools/studio_compile_check.py

There is no Luau compiler on this Mac, so each Source (built from the
working files with tools/build.py) is sent to the open DRONEREVOLUTION
session through Studio's connector and handed to `loadstring`: a syntax
error, or a function over Luau's 200-local or upvalue limits, is reported
with its line. Nothing in the place is changed and nothing runs; the staged
text is dropped afterwards. Works in Edit and in Play (it uses Edit).
"""
import json
import os
import pathlib
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build  # noqa: E402
import studio_apply as apply  # noqa: E402

CHECK_LUA = '''local job=shared.StudioApply and shared.StudioApply[%s]
local out={}
for path,pieces in pairs(job or {}) do
 local text=table.concat(pieces)
 local fn,err=loadstring(text,'='..path)
 table.insert(out,{path=path,ok=fn~=nil,error=err,bytes=#text})
end
if shared.StudioApply then shared.StudioApply[%s]=nil end
return game:GetService('HttpService'):JSONEncode(out)
'''


def main():
    payload = build.live_source_payload()
    studio = apply.Studio()
    try:
        studio.select_game()
        # (Its own key: chats checking at the same moment used to share
        # 'compile-check' and mix each other's pieces, Dec 8: false syntax
        # errors at random lines, or a Source missing or 0 bytes.)
        job = f'compile-check-{os.getpid()}-{time.time_ns()}'
        for path, entry in payload['sources'].items():
            apply.stage(studio, job, path, entry['source'])
        key = json.dumps(job)
        text = studio.luau(CHECK_LUA % (key, key))
        start, end = text.find('['), text.rfind(']')
        results = json.loads(text[start:end + 1])
    finally:
        studio.close()
    bad = 0
    for r in sorted(results, key=lambda r: r['path']):
        print(('ok    ' if r['ok'] else 'ERROR ') + r['path'] + f" ({r['bytes']} bytes)" + ('' if r['ok'] else ': ' + str(r['error'])))
        bad += 0 if r['ok'] else 1
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
