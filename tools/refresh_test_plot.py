#!/usr/bin/env python3
"""Mirror tools/studio_test_plot.lua into the canonical native file.

Owner, Nov 26: test pieces leave the hub for the west plot. Appends
ServerStorage.TestPlotArchive and moves exactly two roots into it (Map.MineralLineup and
Workspace."VERSION 1"), then appends their moved copies in the same places. Every other
instance, property and Source is kept byte-identical. Dry run by default; --write replaces
build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_test_plot.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds lineup.b64, showroom.b64, archive.b64 and moves.b64 read from
shared.TestPlot.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_hub_plaza import position
from refresh_native_scenery import Native, close, read_section, write_parents, write_snapshot
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.TestPlotArchive"
# path -> class of the roots that move into the archive
MOVES = {
    MAP + ".MineralLineup": "Folder",
    "Workspace.VERSION 1": "Model",
}
# section -> (parent path, root name, allowed classes)
ADDITIONS = {
    "lineup": (MAP, "MineralLineup", {"Folder", "Model", "Part", "UnionOperation", "Attachment", "Beam", "Decal",
                                      "ParticleEmitter", "SurfaceGui", "TextLabel"}),
    "showroom": ("Workspace", "VERSION 1", {"Model", "Folder", "Part", "Attachment", "Beam", "ParticleEmitter",
                                            "ProximityPrompt", "SurfaceGui", "TextLabel"}),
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

    result, _ = append(data, directory, "archive", "ServerStorage", "TestPlotArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for section, (parent, root, classes) in ADDITIONS.items():
        result, n = append(result, directory, section, parent, root, classes)
        added[root] = n
    final = Native(result)

    # Nothing original was rewritten, only the two roots moved, every Source is untouched.
    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items())
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for parent, root, _ in ADDITIONS.values():
        final.one(parent + "." + root)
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
