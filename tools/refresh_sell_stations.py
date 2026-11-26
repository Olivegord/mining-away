#!/usr/bin/env python3
"""Mirror tools/studio_sell_stations.lua into the canonical native file.

Appends Workspace.MiningAway.Map.SellStations and ServerStorage.SellStationArchive, moves only
the allowlisted old station visuals into the archive, and sets Transparency 0 -> 1 on only the
Converter and the PackStation (their size, place, prompts and attributes unchanged). Every
other instance, property and Source is kept byte-identical. Dry run by default; --write
replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_sell_stations.py <export-dir> --baseline-sha256 <sha>  [--write]

<export-dir> holds scenery.b64, archive.b64, moves.b64 and edits.b64 read from
shared.SellStations.snapshot in shared Edit.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import struct

from build import CANONICAL_OUTPUT, chunk, packstr, script_inventory, string, u32
from refresh_calm_scenery import pack_floats, unpack_floats
from refresh_hub_plaza import position
from refresh_native_scenery import Native, close, read_section, unpack_colors, write_parents, write_snapshot
from refresh_toy_world import MAP, append

ROOT = "SellStations"
ARCHIVE = "ServerStorage.SellStationArchive"
STATIONS = MAP + ".QuarryWorld.Stations"
PACK = MAP + ".SimpleFlatTestMap.PackStationAssembly"
# path -> (class, how many share that path)
MOVES = {
    MAP + ".HubPlaza.SellPad": ("Folder", 1),
    PACK + ".PackStationPad": ("Part", 1),
    MAP + ".QuartzShop.QuartzCounter": ("Model", 1),
    MAP + ".RubyShop.StarCounter": ("Model", 1),
    STATIONS + ".PackCard": ("Part", 3),
    STATIONS + ".PackCardFace": ("Part", 3),
    STATIONS + ".ShopObelisk": ("Part", 2),
    STATIONS + ".ShopObeliskTop": ("Part", 2),
}
HIDDEN = {"Workspace.Converter", PACK + ".PackStation"}
SCENERY_CLASSES = {"Folder", "Part"}
# src/Flat.lua's greys; the one coloured new part is the sell Ring in Flat yellow. The shops'
# colour is their existing red or blue ShopSign, and the tabled pack counter stays grey.
GREYS = {(246, 244, 243), (232, 227, 226), (208, 201, 200), (168, 160, 159), (128, 121, 119), (78, 73, 72), (46, 43, 43)}
COLOURED = {ROOT + ".Sell.Ring": (255, 214, 0)}
SIGNS = {MAP + ".QuartzShop.ShopSign": (255, 0, 0), MAP + ".RubyShop.ShopSign": (0, 64, 255)}
# The gameplay parts scripts look up; each must survive exactly once, where it was.
KEEP = ["Workspace.Converter", PACK + ".PackStation", MAP + ".QuartzShop", MAP + ".RubyShop",
        MAP + ".QuartzShop.ShopSign", MAP + ".RubyShop.ShopSign"]


def hide(native, edits):
    """Set Transparency 0 -> 1 on the allowlisted parts, after checking path, place and old value."""
    assert {e["path"] for e in edits} == HIDDEN and len(edits) == len(HIDDEN), "Hide plan differs from the allowlist"
    cache, indices = {}, {}
    for e in edits:
        assert e["class"] == "Part" and e["before"] == {"transparency": 0} and e["after"] == {"transparency": 1}, e
        refs = [ref for ref in native.paths.get(e["path"], []) if native.instances[ref][1] == "Part"
                and close(position(native, ref, cache), e["anchor"])]
        assert len(refs) == 1, f"Could not identify {e['path']} at {e['anchor']}"
        cid, _, index, _ = native.instances[refs[0]]
        indices.setdefault(cid, []).append(index)
    replacements = {}
    for cid, rows in indices.items():
        n = len(native.classes[cid][1])
        values = unpack_floats(native.prop(cid, "Transparency", 0x04), n)
        for i in rows:
            assert values[i] == 0, f"Transparency is {values[i]}, expected 0"
            values[i] = 1.0
        replacements[cid, "Transparency"] = chunk(
            b"PROP", struct.pack("<I", cid) + packstr("Transparency") + bytes([0x04]) + pack_floats(values))
    out = [native.data[:32]]
    for kind, decoded, raw in native.chunks:
        if kind == b"PROP":
            raw = replacements.get((u32(decoded), string(decoded, 4)[0]), raw)
        out.append(raw)
    return b"".join(out), set(replacements)


def part_colours(native):
    out = {}
    for cid, (cls, ids) in native.classes.items():
        if cls == "Part":
            for ref, colour in zip(ids, unpack_colors(native.prop(cid, "Color3uint8", 0x1a), len(ids))):
                out.setdefault(native.path(ref), []).append(tuple(colour))
    return out


def check_palette(directory):
    colours = part_colours(Native(read_section(directory, "scenery")))
    stations = {path.split(".")[1] for path in colours}
    assert stations == {"Crew", "Pack", "Sell", "Vacuum"}, stations
    for name in stations:
        assert len(colours.get(f"{ROOT}.{name}.Ring", [])) == 1, f"{name} needs exactly one Ring"
    coloured = {path: c for path, cs in colours.items() for c in cs if c not in GREYS}
    assert coloured == COLOURED, f"Only the sell Ring may be coloured: {coloured}"
    return sum(len(cs) for cs in colours.values())


def merge(data, directory):
    original = Native(data)
    parts = check_palette(directory)
    signs = part_colours(original)
    assert all(signs[path] == [colour] for path, colour in SIGNS.items()), "Shop signs lost their primary colour"
    moves = json.loads(read_section(directory, "moves"))
    edits = json.loads(read_section(directory, "edits"))
    planned = {}
    for m in moves:
        planned[m["path"]] = planned.get(m["path"], 0) + 1
        assert m["to"] == ARCHIVE, m
    assert planned == {p: n for p, (_, n) in MOVES.items()}, "Archive plan differs from the allowlist"

    children = {}
    for ref, parent in original.parents.items():
        children.setdefault(parent, []).append(ref)

    def count(ref):
        return sum(1 + count(child) for child in children.get(ref, []))

    cache, moved = {}, []
    for m in moves:
        candidates = [ref for ref in original.paths.get(m["path"], [])
                      if original.instances[ref][1] == MOVES[m["path"]][0] and ref not in moved]
        if "anchor" in m:
            candidates = [ref for ref in candidates if close(position(original, ref, cache), m["anchor"])]
        assert len(candidates) == 1, f"Could not identify {m['path']} at {m.get('anchor')}"
        assert count(candidates[0]) == m["descendants"], f"Unreconciled descendants under {m['path']}"
        moved.append(candidates[0])

    result, touched = hide(original, edits)
    result, scenery_count = append(result, directory, "scenery", MAP, ROOT, SCENERY_CLASSES)
    result, _ = append(result, directory, "archive", "ServerStorage", "SellStationArchive", {"Folder"})
    native = Native(result)
    target = native.one(ARCHIVE)
    relocated = dict.fromkeys(moved, target)
    final = Native(write_parents(native, {**native.parents, **relocated}))

    # Nothing original was rewritten but the two Transparency values, only the listed roots
    # moved, and every Source is untouched.
    assert original.instances.items() <= final.instances.items()
    assert touched == {key for key, value in original.props.items() if final.props[key] != value}
    assert all(final.parents[ref] == relocated.get(ref, p) for ref, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    for path in KEEP:
        final.one(path)
    for path in MOVES:
        assert not final.paths.get(path), f"{path} is still in the map"
    stations = final.one(MAP + "." + ROOT)
    names = sorted(final.instances[ref][3] for ref, p in final.parents.items() if p == stations)
    assert names == ["Crew", "Pack", "Sell", "Vacuum"], names
    return final.data, {
        "new_parts": parts,
        "archived_roots": len(moved),
        "hidden_parts": len(edits),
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
