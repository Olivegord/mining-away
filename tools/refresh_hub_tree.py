#!/usr/bin/env python3
"""Owner, Nov 27: "also remove that random tre?". Moves Map.HubSquare.Tree (a Model of 4
parts) into ServerStorage.HubSquareArchive, as done in shared Edit. Nothing else changes.
Dry run by default; --write replaces build/DRONE_GAME.rbxl after the checks.

    python3 tools/refresh_hub_tree.py --baseline-sha256 <sha> [--write]
"""
import argparse
from hashlib import sha256
import json

from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, write_parents, write_snapshot
from refresh_toy_world import MAP

TREE = MAP + ".HubSquare.Tree"
ARCHIVE = "ServerStorage.HubSquareArchive"


def merge(data):
    original = Native(data)
    tree = original.one(TREE)
    assert original.instances[tree][1] == "Model"
    assert sum(1 for p in original.parents.values() if p == tree) == 4, "Tree changed since it was staged"
    target = original.one(ARCHIVE)
    result = write_parents(original, {**original.parents, tree: target})
    final = Native(result)
    assert original.instances.items() <= final.instances.items()
    assert all(final.props[k] == v for k, v in original.props.items())
    assert all(final.parents[r] == (target if r == tree else p) for r, p in original.parents.items())
    assert script_inventory(original.chunks) == script_inventory(final.chunks)
    assert not final.paths.get(TREE)
    final.one(ARCHIVE + ".Tree")
    return final.data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline-sha256", required=True)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    data = CANONICAL_OUTPUT.read_bytes()
    assert sha256(data).hexdigest() == args.baseline_sha256, "Canonical file changed"
    result = merge(data)
    if args.write:
        write_snapshot(data, result)
    print(json.dumps({"wrote": args.write, "sha256": sha256(result).hexdigest()}, indent=2))


if __name__ == "__main__":
    main()
