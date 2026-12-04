#!/usr/bin/env python3
"""Mirror tools/studio_space_station.lua into the canonical native file.

Owner, Dec 3: the sky station becomes a space station (a main ring with a glass floor and
the plots outside, a spine, a second ring to fall through). Appends
ServerStorage.SpaceStationArchive and moves exactly five roots into it (Map.SkyStation,
Map.RoundHub, Map.HubSquare, Map.PlotRing, Workspace.SpawnLocation), then appends their
replacements (copy_<Name> sections) and the new Map.SkyStation. Every other instance,
property and Source is kept byte-identical. Dry run by default; --write replaces
build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_space_station.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds station.b64, archive.b64, moves.b64 and copy_<Name>.b64, read from
shared.SpaceStation.snapshot in shared Edit (tools/studio_snapshot_export.py SpaceStation).
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, read_section, write_parents, write_snapshot
from refresh_sky_station import CLASSES
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.SpaceStationArchive"
MAP_COPIES = {"RoundHub": "Folder", "HubSquare": "Folder", "PlotRing": "Folder"}
WORLD_COPIES = {"SpawnLocation": "SpawnLocation"}
MOVES = {MAP + ".SkyStation": "Folder", **{MAP + "." + k: v for k, v in MAP_COPIES.items()},
         **{"Workspace." + k: v for k, v in WORLD_COPIES.items()}}


def merge(data, directory):
    original = Native(data)
    moves = json.loads(read_section(directory, "moves"))
    assert sorted(m["path"] for m in moves) == sorted(MOVES), "Archive plan differs from the allowlist"
    children = {}
    for ref, parent in original.parents.items():
        children.setdefault(parent, []).append(ref)

    def count(ref):
        return sum(1 + count(child) for child in children.get(ref, []))

    moved = []
    for m in moves:
        assert m["to"] == ARCHIVE and m["class"] == MOVES[m["path"]], m
        candidates = [ref for ref in original.paths.get(m["path"], []) if original.instances[ref][1] == m["class"]]
        assert len(candidates) == 1, f"Could not identify {m['path']}"
        assert count(candidates[0]) == m["descendants"], f"Unreconciled descendants under {m['path']}"
        moved.append(candidates[0])

    result, _ = append(data, directory, "archive", "ServerStorage", "SpaceStationArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for name in MAP_COPIES:
        result, added[name] = append(result, directory, "copy_" + name, MAP, name, CLASSES)
    for name in WORLD_COPIES:
        result, added[name] = append(result, directory, "copy_" + name, "Workspace", name, CLASSES)
    result, added["SkyStation"] = append(result, directory, "station", MAP, "SkyStation", {"Folder", "Model", "Part", "WedgePart"})
    final = Native(result)

    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for path in MOVES:
        final.one(path)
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
