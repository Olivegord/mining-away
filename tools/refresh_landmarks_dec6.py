#!/usr/bin/env python3
"""Mirror the Dec 6 landmark pass into the canonical native file.

Owner, Dec 6: new landmarks (tools/studio_pillars.lua for Ruby, studio_lancets.lua for Quartz,
studio_span.lua for any biome) and "all structures should extend underground ... remove any
flat bases" (tools/studio_landmarks_root.lua). This appends ServerStorage.LandmarksRootArchive,
moves the canonical file's own Map.Landmarks.Colonnade, Aqueduct and StarSpires into it, and
appends Studio's reworked copies of those three plus Pillars, Lancets and Span under
Map.Landmarks. Every other instance, property and Source is kept byte-identical. Dry run by
default; --write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_landmarks_dec6.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds archive.b64, moves.b64 and copy_<Name>.b64 (tools/studio_snapshot_export.py
LandmarksRoot) and pillars.b64, lancets.b64, span.b64 (each the scenery section of
shared.Pillars, shared.Lancets, shared.Span, renamed).
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, read_section, write_parents, write_snapshot
from refresh_toy_world import MAP, append

LANDMARKS = MAP + ".Landmarks"
ARCHIVE = "ServerStorage.LandmarksRootArchive"
REWORKED = ["Aqueduct", "Colonnade", "StarSpires"]
NEW = {"Pillars": "pillars", "Lancets": "lancets", "Span": "span"}
CLASSES = {"Model", "Part", "WedgePart", "CornerWedgePart", "ParticleEmitter", "PointLight", "Folder"}


def merge(data, directory):
    original = Native(data)
    moves = json.loads(read_section(directory, "moves"))
    assert sorted(m["path"] for m in moves) == [LANDMARKS + "." + n for n in REWORKED], moves
    assert all(m["to"] == ARCHIVE for m in moves), moves
    moved = []
    for name in REWORKED:
        candidates = [ref for ref in original.paths.get(LANDMARKS + "." + name, []) if original.instances[ref][1] == "Model"]
        assert len(candidates) == 1, f"Could not identify {name}"
        moved.append(candidates[0])
    for name in NEW:
        assert not original.paths.get(LANDMARKS + "." + name), f"{name} is already in the canonical file"

    result, _ = append(data, directory, "archive", "ServerStorage", "LandmarksRootArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for name in REWORKED:
        result, added[name] = append(result, directory, "copy_" + name, LANDMARKS, name, CLASSES)
    for name, section in NEW.items():
        result, added[name] = append(result, directory, section, LANDMARKS, name, CLASSES)
    final = Native(result)

    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for name in REWORKED + list(NEW):
        final.one(LANDMARKS + "." + name)
    return final.data, {
        "archived_roots": len(moved),
        "new_instances": added,
        "preserved_sources": len(script_inventory(final.chunks)),
    }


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
