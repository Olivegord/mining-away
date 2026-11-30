#!/usr/bin/env python3
"""Copy an Edit staging script's snapshot from Studio to disk, one <section>.b64 each.

    python3 tools/studio_snapshot_export.py SquarePlots <export-dir>

Reads shared.<Name>.snapshot in the open DRONEREVOLUTION session (Edit) in chunks through
Studio's own connector, so nothing passes through a chat. Read-only: nothing in the place
changes.
"""
import argparse
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import studio_apply as apply  # noqa: E402

CHUNK = 60000


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('name')
    parser.add_argument('export_dir', type=pathlib.Path)
    args = parser.parse_args()
    if not args.name.isidentifier():
        raise SystemExit('name must be a Lua identifier')
    studio = apply.Studio()
    try:
        mode = studio.select_game()
        if mode != 'Edit':
            raise SystemExit(f'Studio is in {mode}; the snapshot lives in Edit.')
        sizes = json.loads(studio.luau(
            f"local s=shared.{args.name} and shared.{args.name}.snapshot\n"
            "assert(s,'No snapshot staged')\nlocal out={}\nfor k,v in pairs(s) do out[k]=#v end\n"
            "return game:GetService('HttpService'):JSONEncode(out)"))
        args.export_dir.mkdir(parents=True, exist_ok=True)
        for section, size in sorted(sizes.items()):
            parts = []
            for start in range(1, size + 1, CHUNK):
                piece = studio.luau(f"return shared.{args.name}.snapshot[{json.dumps(section)}]:sub({start},{start + CHUNK - 1})")
                parts.append(piece.strip())
            text = ''.join(parts)
            if len(text) != size:
                raise SystemExit(f'{section}: read {len(text)} of {size} characters')
            (args.export_dir / f'{section}.b64').write_text(text)
            print(f'{section}.b64 {size}')
    finally:
        studio.close()


if __name__ == '__main__':
    main()
