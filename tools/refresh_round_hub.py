#!/usr/bin/env python3
"""Mirror tools/studio_round_hub.lua into the canonical native file.

Owner, Nov 26: the hub becomes a circle and the plots round it radial (and diggable).
Appends ServerStorage.RoundHubArchive and moves exactly six roots into it (the old square
HubPad, HubPlaza.HubTrim, HubPlaza.Monument.Bollards, and the old CozyLamps, LampDrones and
PlotRing), then appends Map.RoundHub (the disc HubPad and its rim) and the new Map.CozyLamps,
Map.LampDrones and Map.PlotRing. Every other instance, property and Source is kept
byte-identical. Dry run by default; --write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_round_hub.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds hub.b64, lamps.b64, drones.b64, plots.b64, archive.b64 and moves.b64
read from shared.RoundHub.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_hub_plaza import position
from refresh_native_scenery import Native, close, read_section, write_parents, write_snapshot
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.RoundHubArchive"
# path -> class of the roots that move into the archive
MOVES = {
    MAP + ".SimpleFlatTestMap.HubPad": "Part",
    MAP + ".HubPlaza.HubTrim": "Folder",
    MAP + ".HubPlaza.Monument.Bollards": "Folder",
    MAP + ".CozyLamps": "Folder",
    MAP + ".LampDrones": "Folder",
    MAP + ".PlotRing": "Folder",
}
# section -> (root name under Map, allowed classes)
ADDITIONS = {
    "hub": ("RoundHub", {"Folder", "Part"}),
    "lamps": ("CozyLamps", {"Folder", "Model", "Part", "PointLight"}),
    "drones": ("LampDrones", {"Folder", "Model", "Part"}),
    "plots": ("PlotRing", {"Folder", "Part"}),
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

    result, _ = append(data, directory, "archive", "ServerStorage", "RoundHubArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for section, (root, classes) in ADDITIONS.items():
        result, n = append(result, directory, section, MAP, root, classes)
        added[root] = n
    final = Native(result)

    # Nothing original was rewritten, only the six roots moved, every Source is untouched.
    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for root, _ in ADDITIONS.values():
        final.one(MAP + "." + root)
    pads = [path for path, refs in final.paths.items() if path.startswith("Workspace.") and path.endswith(".HubPad") for _ in refs]
    assert pads == [MAP + ".RoundHub.HubPad"], pads
    for path in MOVES:
        if path.rsplit(".", 1)[1] not in {"CozyLamps", "LampDrones", "PlotRing"}:
            assert not final.paths.get(path), f"{path} is still in the map"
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
