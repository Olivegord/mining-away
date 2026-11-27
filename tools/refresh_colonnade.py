#!/usr/bin/env python3
"""Mirror tools/studio_colonnade.lua into the canonical native file.

Appends Workspace.MiningAway.Map.Landmarks (the ruined colonnade, 700 studs west of the
hub: plain Parts in Models). Nothing else changes: every existing instance, property and
Source is kept byte-identical. Dry run by default; --write replaces build/DRONE_GAME.rbxl
after the checks.

    python3 tools/refresh_colonnade.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds scenery.b64 read from shared.Colonnade.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, read_section, write_snapshot
from refresh_toy_world import MAP, append

ROOT = "Landmarks"
CLASSES = {"Folder", "Model", "Part"}


def merge(data, directory):
    original = Native(data)
    export = Native(read_section(directory, "scenery"))
    counts = {}
    for cls, ids in export.classes.values():
        counts[cls] = counts.get(cls, 0) + len(ids)
    assert 250 <= counts.get("Part", 0) <= 600, counts
    result, added = append(data, directory, "scenery", MAP, ROOT, CLASSES)
    final = Native(result)
    # Append only: every original instance, parent and property is unchanged; Sources too.
    assert original.instances.items() <= final.instances.items()
    assert all(final.parents[ref] == p for ref, p in original.parents.items())
    assert all(final.props[key] == value for key, value in original.props.items() if key in final.props)
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    final.one(MAP + "." + ROOT + ".Colonnade")
    return final.data, {"new_instances": added, "classes": counts,
                        "preserved_sources": len(script_inventory(final.chunks))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("export_dir", type=Path)
    parser.add_argument("--baseline-sha256", required=True)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    data = CANONICAL_OUTPUT.read_bytes()
    assert sha256(data).hexdigest() == args.baseline_sha256, "Canonical file changed"
    result, stats = merge(data, args.export_dir)
    if args.write:
        write_snapshot(data, result)
    print(json.dumps({**stats, "wrote": args.write, "sha256": sha256(result).hexdigest()}, indent=2))


if __name__ == "__main__":
    main()
