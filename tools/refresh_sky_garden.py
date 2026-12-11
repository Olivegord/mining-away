"""Mirror the authored sky garden, preserving existing geometry and scripts.

Stage studio_sky_garden.lua in Edit, run studio_snapshot_export.py SkyGarden DIR,
then run this with DIR --baseline-sha256 SHA. Repeat with --write to apply the
checked export in Edit and the canonical file under the common install lock.
"""
import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path

import studio_apply
from build import CANONICAL_OUTPUT, script_inventory
from refresh_native_scenery import Native, read_section, write_snapshot
from refresh_toy_world import MAP, append


def merge(data, directory):
    export = Native(read_section(directory, "garden"))
    assert Counter(row[1] for row in export.instances.values()) == {"Folder": 2, "Part": 208, "Model": 4}
    for name in ("Hatch", "EastBlossom", "WestBlossom", "EastGrove", "WestGrove"):
        export.one("SkyGarden." + name)
    before = Native(data)
    result, added = append(data, directory, "garden", MAP, "SkyGarden", {"Folder", "Model", "Part"})
    after = Native(result)
    after.one(MAP + ".SkyGarden")
    assert len(before.instances) + added == len(after.instances)
    assert before.instances.items() <= after.instances.items()
    assert before.parents.items() <= after.parents.items()
    assert all(after.props[key] == value for key, value in before.props.items())
    assert script_inventory(before.chunks) == script_inventory(after.chunks)
    print(f"Checked {added} new instances and {len(before.instances)} preserved. SHA256 {sha256(result).hexdigest()}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--baseline-sha256", required=True)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    with studio_apply.machine_lock(60):
        data = CANONICAL_OUTPUT.read_bytes()
        assert sha256(data).hexdigest() == args.baseline_sha256, "Canonical changed"
        result = merge(data, args.directory)
        if not args.write:
            return
        studio = studio_apply.Studio()
        try:
            assert studio.select_game() == "Edit"
            snapshot = (args.directory / "garden.b64").read_text().strip()
            assert studio.luau("return shared.SkyGarden.snapshot.garden").strip() == snapshot
            receipt = studio.luau("return tostring(shared.SkyGarden.apply())").strip()
            try:
                assert receipt == "213", receipt
                write_snapshot(data, result)
            except Exception:
                studio.luau("shared.SkyGarden.undo()")
                raise
            print("Installed in Edit and mirrored in the canonical file.")
        finally:
            studio.close()


if __name__ == "__main__":
    main()
