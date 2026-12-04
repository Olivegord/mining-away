#!/usr/bin/env python3
"""Mirror tools/studio_sky_station.lua into the canonical native file.

Owner, Dec 3: the hub becomes a sky station over a smaller field. Patches the five ground
plates' sizes and positions (Fields.Baseplate, PlotPit.GroundWest/East/North/South, cut to
the 1400 field), appends ServerStorage.SkyStationArchive and moves exactly the fifteen hub
roots into it, then appends their lifted copies (one lift_<Name> section each) and the new
Map.SkyStation. Every other instance, property and Source is kept byte-identical. Dry run
by default; --write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_sky_station.py <export-dir> --baseline-sha256 <sha> [--write]

<export-dir> holds station.b64, archive.b64, moves.b64, edits.b64 and lift_<Name>.b64,
read from shared.SkyStation.snapshot in shared Edit (tools/studio_snapshot_export.py
SkyStation).
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, patch_parts, read_section, write_parents, write_snapshot
from refresh_toy_world import MAP, append

ARCHIVE = "ServerStorage.SkyStationArchive"
MAP_ROOTS = {
    "RoundHub": "Folder", "MineralLineup": "Folder", "HubSquare": "Folder", "CozyBenches": "Folder",
    "CozyLamps": "Folder", "SellStations": "Folder", "LampDrones": "Folder", "PlotRing": "Folder",
    "StockShop": "Folder", "SimpleFlatTestMap": "Model", "LegendaryPreviewStand": "Model",
    "RubyShop": "Part", "QuartzShop": "Part",
}
WORLD_ROOTS = {"SpawnLocation": "SpawnLocation", "Converter": "Part"}
MOVES = {**{MAP + "." + k: v for k, v in MAP_ROOTS.items()}, **{"Workspace." + k: v for k, v in WORLD_ROOTS.items()}}
PLATES = {
    "Workspace.MiningAway.Fields.Baseplate", MAP + ".PlotPit.GroundWest", MAP + ".PlotPit.GroundEast",
    MAP + ".PlotPit.GroundNorth", MAP + ".PlotPit.GroundSouth",
}
HALF = 700
CLASSES = {
    "Folder", "Model", "Part", "WedgePart", "CornerWedgePart", "TrussPart", "MeshPart", "UnionOperation",
    "Seat", "SpawnLocation", "Attachment", "Beam", "ParticleEmitter", "PointLight", "SpotLight", "SurfaceLight",
    "ProximityPrompt", "BillboardGui", "SurfaceGui", "TextLabel", "ImageLabel", "Frame", "UICorner", "UIStroke",
    "UIGradient", "UIListLayout", "UIPadding", "UIScale", "Decal", "Texture", "SpecialMesh", "SurfaceAppearance",
    "Weld", "WeldConstraint", "Sound", "StringValue", "NumberValue", "BoolValue", "Highlight",
}


def check_plate(edit):
    assert edit["path"] in PLATES and edit.get("class", "Part") == "Part", edit["path"]
    assert edit["before"].keys() == edit["after"].keys() == {"position", "size"}, edit["path"]
    (x, y, z), (sx, sy, sz) = edit["after"]["position"], edit["after"]["size"]
    assert abs(y - edit["before"]["position"][1]) < 1e-3 and abs(sy - edit["before"]["size"][1]) < 1e-3, "Plates only shrink across"
    assert x - sx / 2 >= -HALF - .01 and x + sx / 2 <= HALF + .01 and z - sz / 2 >= -HALF - .01 and z + sz / 2 <= HALF + .01


def merge(data, directory):
    original = Native(data)
    edits = json.loads(read_section(directory, "edits"))
    assert sorted(e["path"] for e in edits) == sorted(PLATES), "Plate plan differs from the allowlist"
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

    result, touched = patch_parts(original, edits, validate_edit=check_plate)
    result, _ = append(result, directory, "archive", "ServerStorage", "SkyStationArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    result = write_parents(native, {**native.parents, **relocated})
    added = {}
    for name in MAP_ROOTS:
        result, added[name] = append(result, directory, "lift_" + name, MAP, name, CLASSES)
    for name in WORLD_ROOTS:
        result, added[name] = append(result, directory, "lift_" + name, "Workspace", name, CLASSES)
    result, added["SkyStation"] = append(result, directory, "station", MAP, "SkyStation", {"Folder", "Model", "Part"})
    final = Native(result)

    assert original.instances.items() <= final.instances.items()
    assert all(final.props[key] == value for key, value in original.props.items() if key not in touched)
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for name in MAP_ROOTS:
        final.one(MAP + "." + name)
    for name in WORLD_ROOTS:
        final.one("Workspace." + name)
    final.one(MAP + ".SkyStation")
    return final.data, {
        "archived_roots": len(moved),
        "plates": len(edits),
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
