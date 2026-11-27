#!/usr/bin/env python3
"""Mirror the plot grid move from shared Edit into the canonical native file.

Owner, Nov 26: "bring the starter plots closer to spawn". In Edit the eight
plot outlines of Map.PlotRing moved from a 160-stud ring (diagonal plots
turned 45 degrees) to a 3 x 3 grid round the hub, centres 104 studs out,
every plot square-on (tools/plot_grid_edit.json records each strip's old
and new CFrame and the Center / Radius attributes). This writes exactly
those changes: the 32 strips' CFrames, Plot1..8 Center and the ring's
Radius. Every other instance, property and Source stays byte-identical.

    python3 tools/refresh_plot_grid.py tools/plot_grid_edit.json --baseline-sha256 <sha> [--write]
"""
import argparse
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
import struct

from build import CANONICAL_OUTPUT, chunk, string, string_values, u32, script_inventory
from refresh_native_scenery import Native, close, pack_vectors, split_cframe, unpack_vectors, write_snapshot

RING = 'Workspace.MiningAway.Map.PlotRing'


def patch_attributes(blob, changes):
    """Replace values in a Roblox attribute blob in place (same types)."""
    out = bytearray(blob)
    count = u32(blob, 0)
    p = 4
    done = set()
    for _ in range(count):
        n = u32(blob, p)
        key = blob[p+4:p+4+n].decode()
        p += 4 + n
        kind = blob[p]
        p += 1
        if kind == 0x06:  # double
            if key in changes:
                before, after = changes[key]
                assert abs(struct.unpack_from('<d', blob, p)[0] - before) < 1e-6, (key, before)
                struct.pack_into('<d', out, p, after)
                done.add(key)
            p += 8
        elif kind == 0x11:  # Vector3
            if key in changes:
                before, after = changes[key]
                assert close(struct.unpack_from('<3f', blob, p), before), (key, before)
                struct.pack_into('<3f', out, p, *after)
                done.add(key)
            p += 12
        elif kind == 0x02:  # string
            p += 4 + u32(blob, p)
        elif kind == 0x03:  # bool
            p += 1
        else:
            raise AssertionError(f'Unexpected attribute type {kind:#x} for {key}')
    assert p == len(blob) and done == set(changes), (done, changes)
    return bytes(out)


def mirror(data, edits):
    native = Native(data)
    strips = {p for p, refs in native.paths.items() if p.startswith(RING + '.Plot') and p.count('.') == RING.count('.') + 2}
    assert len(edits['parts']) == len(strips) == 32 and {e['path'] for e in edits['parts']} == strips
    poses = defaultdict(dict)
    for e in edits['parts']:
        cid, cls, index, _ = native.instances[native.one(e['path'])]
        assert cls == e['class'] == 'Part'
        before, after = e['before'], e['after']
        assert len(before) == len(after) == 12
        assert abs(after[1] - before[1]) < 1e-4, 'Height must not change'
        # Only yaw: the rotation stays a turn about the vertical.
        assert close((after[4], after[6], after[7], after[8], after[10]), (0, 0, 1, 0, 0))
        poses[cid][index] = (before, after)
    attrs = defaultdict(dict)
    for e in edits['attrs']:
        cid, cls, index, _ = native.instances[native.one(e['path'])]
        assert cls == 'Folder'
        attrs[cid].setdefault(index, {})[e['name']] = (e['before'], e['after'])
    assert sum(len(v) for v in attrs.values()) == 9

    output = [data[:32]]
    touched = set()
    for kind, payload, raw in native.chunks:
        cid = u32(payload) if kind == b'PROP' else None
        if kind == b'PROP':
            name, offset = string(payload, 4)
            count = len(native.classes[cid][1])
            if name == 'CFrame' and cid in poses:
                prefix, coords = split_cframe(native.prop(cid, name, 0x10), count)
                positions = unpack_vectors(coords, count)
                cursor, rotations = 0, []
                for i in range(count):
                    end = cursor + (1 if prefix[cursor] else 37)
                    encoded = prefix[cursor:end]
                    cursor = end
                    if i in poses[cid]:
                        before, after = poses[cid][i]
                        assert close(positions[i], before[:3]), 'Native and Studio disagree on old position'
                        positions[i] = after[:3]
                        encoded = b'\0' + struct.pack('<9f', *after[3:])
                    rotations.append(encoded)
                raw = chunk(kind, payload[:offset+1] + b''.join(rotations) + pack_vectors(positions))
                touched.add((cid, name))
            elif name == 'AttributesSerialize' and cid in attrs:
                values = string_values(native.prop(cid, name, 0x01), 0, count)
                for i, changes in attrs[cid].items():
                    values[i] = patch_attributes(values[i], changes)
                raw = chunk(kind, payload[:offset+1] + b''.join(struct.pack('<I', len(v)) + v for v in values))
                touched.add((cid, name))
        output.append(raw)
    assert touched == {(c, 'CFrame') for c in poses} | {(c, 'AttributesSerialize') for c in attrs}
    result = b''.join(output)
    check = Native(result)
    assert check.instances == native.instances and check.parents == native.parents
    assert {k for k in native.props if native.props[k] != check.props[k]} == touched
    assert script_inventory(check.chunks) == script_inventory(native.chunks)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('export', type=Path)
    parser.add_argument('--baseline-sha256', required=True)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    data = CANONICAL_OUTPUT.read_bytes()
    assert sha256(data).hexdigest() == args.baseline_sha256, 'Canonical file changed'
    result = mirror(data, json.loads(args.export.read_text()))
    if args.write:
        write_snapshot(data, result)
    print(json.dumps({'strips': 32, 'attributes': 9, 'written': args.write, 'sha256': sha256(result).hexdigest()}))


if __name__ == '__main__':
    main()
