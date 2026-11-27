#!/usr/bin/env python3
"""Mirror tools/studio_hub_square.lua into the canonical native file.

Owner, Nov 27: "the main base is hideous", and every plot claimed and named. Appends
ServerStorage.HubSquareArchive and moves exactly twelve roots into it (Map.QuarryWorld,
Map.HubPlaza, Map.SimpleFlatTestMap, Map.SellStations, Map.RubyShop, Map.QuartzShop,
Map.LegendaryPreviewStand, Map.CozyBenches, Map.CozyLamps, Map.LampDrones, Map.PlotRing and
Workspace.Converter), then appends Map.HubSquare and the moved copies under the same names.
Every other instance, property and Source is kept byte-identical. Dry run by default;
--write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_hub_square.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds one <section>.b64 per entry of ADDITIONS plus archive.b64 and moves.b64,
read from shared.HubSquare.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_hub_plaza import position
from refresh_native_scenery import Native, close, read_section, write_parents, write_snapshot
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.HubSquareArchive"
# path -> class of the roots that move into the archive
MOVES = {
    MAP + ".QuarryWorld": "Folder",
    MAP + ".HubPlaza": "Folder",
    MAP + ".SimpleFlatTestMap": "Model",
    MAP + ".SellStations": "Folder",
    MAP + ".RubyShop": "Part",
    MAP + ".QuartzShop": "Part",
    MAP + ".LegendaryPreviewStand": "Model",
    MAP + ".CozyBenches": "Folder",
    MAP + ".CozyLamps": "Folder",
    MAP + ".LampDrones": "Folder",
    MAP + ".PlotRing": "Folder",
    "Workspace.Converter": "Part",
}
GUI = {"SurfaceGui", "BillboardGui", "TextLabel", "UICorner", "UIStroke", "ProximityPrompt"}
# section -> (parent path, root name, allowed classes)
ADDITIONS = {
    "square": (MAP, "HubSquare", {"Folder", "Model", "Part", "UnionOperation", "PointLight"}),
    "depot": (MAP, "SimpleFlatTestMap", {"Model", "Part"} | GUI),
    "sell": (MAP, "SellStations", {"Folder", "Part"}),
    "ruby": (MAP, "RubyShop", {"Part"} | GUI),
    "quartz": (MAP, "QuartzShop", {"Part"} | GUI),
    "stand": (MAP, "LegendaryPreviewStand", {"Model", "Part"} | GUI),
    "benches": (MAP, "CozyBenches", {"Folder", "Model", "Part", "Seat", "PointLight"}),
    "lamps": (MAP, "CozyLamps", {"Folder", "Model", "Part", "PointLight"}),
    "drones": (MAP, "LampDrones", {"Folder", "Model", "Part"}),
    "plots": (MAP, "PlotRing", {"Folder", "Model", "Part"} | GUI),
    "converter": ("Workspace", "Converter", {"Part"} | GUI),
}


def merge(data, directory):
    original = Native(data)
    moves = json.loads(read_section(directory, "moves"))
    assert sorted(m["path"] for m in moves) == sorted(MOVES), "Archive plan differs from the allowlist"
    children = {}
    for ref, parent in original.parents.items():
        children.setdefault(parent, []).append(ref)

    def count(ref):
        return sum(1 + count(child) for child in children.get(ref, []))

    cache, moved = {}, []
    for m in moves:
        assert m["to"] == ARCHIVE and m["class"] == MOVES[m["path"]], m
        candidates = [ref for ref in original.paths.get(m["path"], []) if original.instances[ref][1] == m["class"]]
        if "anchor" in m:
            candidates = [ref for ref in candidates if close(position(original, ref, cache), m["anchor"])]
        assert len(candidates) == 1, f"Could not identify {m['path']}"
        assert count(candidates[0]) == m["descendants"], f"Unreconciled descendants under {m['path']}"
        moved.append(candidates[0])

    result, _ = append(data, directory, "archive", "ServerStorage", "HubSquareArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for section, (parent, root, classes) in ADDITIONS.items():
        result, n = append(result, directory, section, parent, root, classes)
        added[root] = n
    final = Native(result)

    # Nothing original was rewritten, only the twelve roots moved, every Source is untouched.
    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for parent, root, _ in ADDITIONS.values():
        final.one(parent + "." + root)
    assert not final.paths.get(MAP + ".QuarryWorld") and not final.paths.get(MAP + ".HubPlaza")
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
