#!/usr/bin/env python3
"""Mirror tools/studio_station_shops.lua into the canonical native file.

Owner, Dec 3: "move the shops back a good ways and make only the inner half radius of the
glass portion glass. so the shops arent on glass", then "the benches and lights look silly and
remove them now". Appends ServerStorage.StationShopsArchive and moves exactly twelve roots into
it (Map.SkyStation, the nine stand groups, Map.CozyBenches, Map.CozyLamps, Map.LampDrones),
then appends the replacements of the first ten (copy_<Name> sections). Every other instance,
property and Source is kept byte-identical. Dry run by default; --write replaces
build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_station_shops.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds archive.b64, moves.b64 and copy_<Name>.b64, read from
shared.StationShops.snapshot in shared Edit (tools/studio_snapshot_export.py StationShops).
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, read_section, write_parents, write_snapshot
from refresh_sky_station import CLASSES
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.StationShopsArchive"
MAP_COPIES = {"SkyStation": "Folder", "HubSquare": "Folder", "StockShop": "Folder", "SellStations": "Folder",
              "SimpleFlatTestMap": "Model", "LegendaryPreviewStand": "Model", "RubyShop": "Part", "QuartzShop": "Part"}
WORLD_COPIES = {"Converter": "Part"}
REMOVED = {"CozyBenches": "Folder", "CozyLamps": "Folder", "LampDrones": "Folder"}
MOVES = {**{MAP + "." + k: v for k, v in {**MAP_COPIES, **REMOVED}.items()},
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

    result, _ = append(data, directory, "archive", "ServerStorage", "StationShopsArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for name in MAP_COPIES:
        result, added[name] = append(result, directory, "copy_" + name, MAP, name, CLASSES)
    for name in WORLD_COPIES:
        result, added[name] = append(result, directory, "copy_" + name, "Workspace", name, CLASSES)
    final = Native(result)

    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for path in MOVES:
        if path.rsplit(".", 1)[1] not in REMOVED:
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
