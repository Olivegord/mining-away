#!/usr/bin/env python3
"""Mirror tools/studio_cozy_hub.lua into the canonical native file.

Two scoped changes, the same as the Edit stage:
  * the 32 plot outline strips under Workspace.MiningAway.Map.PlotRing change colour only,
    (232,214,160) -> (150,135,116), checked strip by strip;
  * Workspace.MiningAway.Map.CozyLamps is appended: twelve lamp posts (Foot, Post and a Cap
    with a PointLight) in the Flat greys.
Every other instance, property and Source stays byte-identical. Dry run by default; --write
replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_cozy_hub.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds scenery.b64 (shared.CozyHub.snapshot.scenery) and receipt.json (what
shared.CozyHub.apply() returned in shared Edit).
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import MAP, Native, read_section, unpack_colors, write_snapshot
from refresh_toy_world import append
import refresh_primary_world as colours

ROOT = "CozyLamps"
CLASSES = {"Folder", "Model", "Part", "PointLight"}
GREYS = {(246, 244, 243), (208, 201, 200), (78, 73, 72)}  # bone, stone, soot (src/Flat.lua)
LINE_OLD, LINE_NEW = (232, 214, 160), (150, 135, 116)
EDGES = ("EdgeLeft", "EdgeRight", "EdgeInner", "EdgeOuter")
SPEC = [(f"{MAP}.PlotRing.Plot{i}.{edge}", "Part", "Color", None, LINE_OLD, LINE_NEW)
        for i in range(1, 9) for edge in EDGES]


def part_colours(native):
    out = []
    for cid, (cls, ids) in native.classes.items():
        if cls == "Part":
            out += [tuple(c) for c in unpack_colors(native.prop(cid, "Color3uint8", 0x1a), len(ids))]
    return out


def merge(data, directory):
    original = Native(data)
    export = Native(read_section(directory, "scenery"))
    counts = {}
    for cls, ids in export.classes.values():
        counts[cls] = counts.get(cls, 0) + len(ids)
    assert counts == {"Folder": 1, "Model": 12, "Part": 36, "PointLight": 12}, counts
    assert set(part_colours(export)) <= GREYS, f"Only the Flat greys: {set(part_colours(export)) - GREYS}"
    # 1. Colour only, on the plot outlines.
    colours.SPEC = SPEC
    recoloured, stats = colours.refresh(data)
    assert stats["edits"] == 32, stats
    # 2. Append the lamps.
    result, added = append(recoloured, directory, "scenery", MAP, ROOT, CLASSES)
    final = Native(result)
    assert original.instances.items() <= final.instances.items()
    assert all(final.parents[ref] == p for ref, p in original.parents.items())
    changed = {key for key, value in original.props.items() if final.props.get(key) != value}
    lines = {native_key for native_key in changed if native_key[1] == "Color3uint8"}
    assert changed == lines, f"Only Part colours may change: {changed - lines}"
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    final.one(MAP + "." + ROOT)
    return final.data, {"recoloured": stats["edits"], "new_instances": added, "classes": counts,
                        "preserved_sources": len(script_inventory(final.chunks))}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("export_dir", type=Path)
    parser.add_argument("--baseline-sha256", required=True)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    data = CANONICAL_OUTPUT.read_bytes()
    assert sha256(data).hexdigest() == args.baseline_sha256, "Canonical file changed"
    result, stats = merge(data, args.export_dir)
    if args.write:
        receipt = json.loads((args.export_dir / "receipt.json").read_text())
        assert (receipt["placeId"], receipt["universeId"]) == (124078027733625, 10774898335)
        assert receipt["lamps"] == 12 and receipt["lines"]["new"] == 32 and receipt["lines"]["lamps"], receipt
        write_snapshot(data, result)
    print(json.dumps({**stats, "wrote": args.write, "sha256": sha256(result).hexdigest()}, indent=2))


if __name__ == "__main__":
    main()
