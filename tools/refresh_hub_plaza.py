#!/usr/bin/env python3
"""Mirror tools/studio_hub_plaza.lua into the canonical native file.

Appends Workspace.MiningAway.Map.HubPlaza and ServerStorage.HubPlazaArchive, moves only the
allowlisted old-field and stand roots into the archive, and moves only the allowlisted shop
parts along X. Every other instance, property and Source is kept byte-identical. Dry run by
default; --write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_hub_plaza.py <export-dir> --baseline-sha256 <sha>  [--write]

<export-dir> holds scenery.b64, archive.b64, moves.b64 and edits.b64 read from
shared.HubPlaza.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import (Native, close, patch_parts, read_section, split_cframe,
                                    unpack_vectors, write_parents, write_snapshot)
from refresh_toy_world import MAP, append

RUN = MAP + ".CrystalRun"
STATIONS = MAP + ".QuarryWorld.Stations"
ARCHIVE = "ServerStorage.HubPlazaArchive"
# path -> (class, how many share that path)
MOVES = {
    **{f"{RUN}.{key}": ("Folder", 1) for key in ("Quartz", "Ruby", "Cobalt", "Violet", "Emerald")},
    RUN + ".FlatGround": ("Part", 1),
    RUN + ".ChargingStation": ("Part", 1),
    RUN + ".ChargeIndicator": ("Part", 1),
    MAP + ".QuarryWorld.Fields": ("Folder", 1),
    MAP + ".QuarryWorld.Paths": ("Folder", 1),
    MAP + ".CobaltShop": ("Part", 1),
    MAP + ".VioletShop": ("Part", 1),
    MAP + ".EmeraldShop": ("Part", 1),
    STATIONS + ".ChargePylon": ("Part", 2),
    STATIONS + ".ChargeTip": ("Part", 2),
}
SHIFTED = {
    MAP + ".QuartzShop", MAP + ".QuartzShop.QuartzCounter.Base", MAP + ".QuartzShop.QuartzCounter.Top",
    MAP + ".QuartzShop.ShopSign", MAP + ".RubyShop", MAP + ".RubyShop.StarCounter.Base",
    MAP + ".RubyShop.StarCounter.Top", MAP + ".RubyShop.ShopSign",
    STATIONS + ".ShopObelisk", STATIONS + ".ShopObeliskTop",
}
SCENERY_CLASSES = {"Folder", "Part", "UnionOperation", "PointLight"}


def check_edit(edit):
    assert edit["path"] in SHIFTED, f"Move outside the allowlist: {edit['path']}"
    assert edit["class"] == "Part" and edit["before"].keys() == edit["after"].keys() == {"position"}, edit
    (bx, by, bz), (ax, ay, az) = edit["before"]["position"], edit["after"]["position"]
    assert abs(by - ay) < 1e-4 and abs(bz - az) < 1e-4 and abs(ax - bx) < 40, f"Only an X shift is allowed: {edit}"


def position(native, ref, cache):
    cid, _, index, _ = native.instances[ref]
    if cid not in cache:
        n = len(native.classes[cid][1])
        _, coords = split_cframe(native.prop(cid, "CFrame", 0x10), n)
        cache[cid] = unpack_vectors(coords, n)
    return cache[cid][index]


def merge(data, directory):
    original = Native(data)
    moves = json.loads(read_section(directory, "moves"))
    edits = json.loads(read_section(directory, "edits"))
    planned_paths = {}
    for m in moves:
        planned_paths[m["path"]] = planned_paths.get(m["path"], 0) + 1
        assert m["to"] == ARCHIVE, m
    assert planned_paths == {p: n for p, (_, n) in MOVES.items()}, "Archive plan differs from the allowlist"
    assert {e["path"] for e in edits} == SHIFTED and len(edits) == 12, "Shop move plan differs from the allowlist"

    children = {}
    for ref, parent in original.parents.items():
        children.setdefault(parent, []).append(ref)

    def count(ref):
        return sum(1 + count(child) for child in children.get(ref, []))

    cache, moved = {}, []
    for m in moves:
        candidates = [ref for ref in original.paths.get(m["path"], [])
                      if original.instances[ref][1] == MOVES[m["path"]][0]]
        if "anchor" in m:
            candidates = [ref for ref in candidates if close(position(original, ref, cache), m["anchor"])]
        candidates = [ref for ref in candidates if ref not in moved]
        assert len(candidates) == 1, f"Could not identify {m['path']} at {m.get('anchor')}"
        ref = candidates[0]
        assert count(ref) == m["descendants"], f"Unreconciled descendants under {m['path']}"
        moved.append(ref)

    result, touched = patch_parts(original, edits, validate_edit=check_edit)
    result, scenery_count = append(result, directory, "scenery", MAP, "HubPlaza", SCENERY_CLASSES)
    result, _ = append(result, directory, "archive", "ServerStorage", "HubPlazaArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    final = Native(write_parents(native, {**native.parents, **relocated}))

    assert original.instances.items() <= final.instances.items()
    assert touched == {key for key, value in original.props.items() if final.props[key] != value}
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    final.one(RUN)
    final.one(MAP + ".HubPlaza.Monument.CrystalHeart")
    assert not final.paths.get(RUN + ".Quartz")
    return final.data, {
        "archived_roots": len(moved),
        "shifted_parts": len(edits),
        "new_instances": scenery_count + 1,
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
