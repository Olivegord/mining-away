#!/usr/bin/env python3
"""Primary colour on the world's key objects (owner, Nov 25 night: "the whole
thesis of the enviroment is its pretty bland, but the parts that matter are
super cool and colorful", then "do the world").

One spec drives both sides, so Studio and the canonical file get the same
change:

    python3 tools/refresh_primary_world.py --stage > stage.lua
        Edit-mode Luau that defines shared.PrimaryWorld with check(), apply()
        and revert(). apply() refuses unless every value is at its old (or
        already its new) colour, records one undo step and returns a receipt.

    python3 tools/refresh_primary_world.py <dir> --baseline-sha256 <sha>
        Checks the same edits against the canonical file (every old value must
        match) and reports the result. Add --write, with <dir>/verified.json
        holding apply()'s receipt from the shared Edit session, to save it.

Only colours change: Part.Color on existing authored parts and TextColor3 on
the two shop signs' labels. No instance is added, moved or removed; every
other property and every Source stays byte-identical.
"""
import argparse
from hashlib import sha256
import json
import math
from pathlib import Path
import struct

from build import CANONICAL_OUTPUT, chunk, script_inventory, string, u32
from import_lighting import pack_words, words
from refresh_native_scenery import MAP, Native, split_cframe, unpack_vectors, unpack_colors, write_snapshot
from refresh_sign_lettering import float_word

RED, YELLOW, BLUE = (255, 0, 0), (255, 214, 0), (0, 64, 255)
BONE, PAPER, STONE = (246, 244, 243), (232, 227, 226), (208, 201, 200)
TAUPE, ASH, SOOT = (168, 160, 159), (128, 121, 119), (78, 73, 72)
STATIONS = MAP + '.QuarryWorld.Stations'
TABLED = MAP + '.SimpleFlatTestMap'
# (path, class, property, anchor position or None, before, after)
SPEC = [
    # The Vacuum Shop is red, the Crew Shop blue: the same squares as their screens.
    (STATIONS + '.ShopObeliskTop', 'Part', 'Color', (-22.2, 15.0, -31.0), (80, 190, 255), RED),
    (STATIONS + '.ShopObeliskTop', 'Part', 'Color', (22.2, 15.0, -31.0), (240, 186, 70), BLUE),
    (MAP + '.QuartzShop.ShopSign', 'Part', 'Color', None, (62, 56, 54), RED),
    (MAP + '.RubyShop.ShopSign', 'Part', 'Color', None, (62, 56, 54), BLUE),
    (MAP + '.QuartzShop.ShopSign.Front.ShopName', 'TextLabel', 'TextColor3', None, (180, 225, 213), BONE),
    (MAP + '.QuartzShop.ShopSign.Back.ShopName', 'TextLabel', 'TextColor3', None, (180, 225, 213), BONE),
    (MAP + '.RubyShop.ShopSign.Front.ShopName', 'TextLabel', 'TextColor3', None, (226, 75, 112), BONE),
    (MAP + '.RubyShop.ShopSign.Back.ShopName', 'TextLabel', 'TextColor3', None, (226, 75, 112), BONE),
    # Around them, the Flat greys, so the colour is the thing you see.
    (STATIONS + '.ShopObelisk', 'Part', 'Color', (-22.2, 9.0, -31.0), (96, 86, 80), SOOT),
    (STATIONS + '.ShopObelisk', 'Part', 'Color', (22.2, 9.0, -31.0), (96, 86, 80), SOOT),
    (MAP + '.QuartzShop.QuartzCounter.Base', 'Part', 'Color', None, (96, 86, 80), SOOT),
    (MAP + '.QuartzShop.QuartzCounter.Top', 'Part', 'Color', None, (196, 176, 146), STONE),
    (MAP + '.RubyShop.StarCounter.Base', 'Part', 'Color', None, (96, 86, 80), SOOT),
    (MAP + '.RubyShop.StarCounter.Top', 'Part', 'Color', None, (196, 176, 146), STONE),
    # The sell counter is cash: yellow, on a soot pad with a yellow trim.
    ('Workspace.Converter', 'Part', 'Color', None, (96, 186, 132), YELLOW),
    (MAP + '.HubPlaza.SellPad.ConverterPadTrim', 'Part', 'Color', None, (240, 186, 70), YELLOW),
    (MAP + '.HubPlaza.SellPad.ConverterPad', 'Part', 'Color', None, (150, 132, 112), SOOT),
    # The tabled stations (packs, the drone yard, prestige) go quiet, so their
    # pastels no longer compete; a yellow pack counter read as a second sell.
    # The prestige star is blue like the HUD's "Next drone" bar it pays off.
    (TABLED + '.PackStationAssembly.PackStation', 'Part', 'Color', None, (240, 186, 70), STONE),
    (TABLED + '.PackStationAssembly.PackStationPad', 'Part', 'Color', None, (150, 132, 112), TAUPE),
    (TABLED + '.PrinterAssembly.Printer', 'Part', 'Color', None, (70, 160, 215), STONE),
    (TABLED + '.PrinterAssembly.PrinterPad', 'Part', 'Color', None, (150, 132, 112), TAUPE),
    (TABLED + '.PrestigeStationAssembly.PrestigeStation', 'Part', 'Color', None, (140, 100, 210), STONE),
    (TABLED + '.PrestigeStationAssembly.PrestigeStationPad', 'Part', 'Color', None, (150, 132, 112), TAUPE),
    (STATIONS + '.PrinterCube', 'Part', 'Color', (2.4, 11.5, 38.0), (80, 190, 255), ASH),
    (STATIONS + '.PrinterCube', 'Part', 'Color', (0.0, 10.8, 38.0), (80, 190, 255), ASH),
    (STATIONS + '.PrinterCube', 'Part', 'Color', (-2.4, 10.1, 38.0), (80, 190, 255), ASH),
    (STATIONS + '.PackCard', 'Part', 'Color', (-36.3, 9.8, 32.0), (240, 186, 70), STONE),
    (STATIONS + '.PackCard', 'Part', 'Color', (-38.0, 10.4, 32.0), (240, 186, 70), STONE),
    (STATIONS + '.PackCard', 'Part', 'Color', (-39.7, 9.8, 32.0), (240, 186, 70), STONE),
    (STATIONS + '.PackCardFace', 'Part', 'Color', (-36.3, 9.8, 32.0), (196, 176, 146), PAPER),
    (STATIONS + '.PackCardFace', 'Part', 'Color', (-38.0, 10.4, 32.0), (196, 176, 146), PAPER),
    (STATIONS + '.PackCardFace', 'Part', 'Color', (-39.7, 9.8, 32.0), (196, 176, 146), PAPER),
    (STATIONS + '.PrestigeSpire', 'Part', 'Color', None, (96, 86, 80), SOOT),
    (STATIONS + '.PrestigeStar', 'Part', 'Color', None, (176, 102, 255), BLUE),
]

STAGE = r'''-- Generated by tools/refresh_primary_world.py --stage. Edit mode only.
local HttpService=game:GetService('HttpService')
local SPEC=HttpService:JSONDecode(%s)
local P={}
local function resolve(e)
 local names=string.split(e.path,'.')
 local nodes={game}
 for i,name in ipairs(names) do
  local found={}
  for _,node in ipairs(nodes) do
   if i==1 and node==game then
    local service=game:FindFirstChild(name)
    if service then table.insert(found,service) end
   else
    for _,child in ipairs(node:GetChildren()) do if child.Name==name then table.insert(found,child) end end
   end
  end
  nodes=found
 end
 local out={}
 for _,node in ipairs(nodes) do
  if node.ClassName==e.class then
   if not e.anchor or (node.Position-Vector3.new(e.anchor[1],e.anchor[2],e.anchor[3])).Magnitude<.1 then table.insert(out,node) end
  end
 end
 assert(#out==1,'Expected one '..e.path..' (found '..#out..')')
 return out[1]
end
local function rgb(c) return {math.round(c.R*255),math.round(c.G*255),math.round(c.B*255)} end
local function same(a,b) return a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
function P.check()
 assert(not game:GetService('RunService'):IsRunning(),'Edit only')
 assert(game.PlaceId==124078027733625 and game.GameId==10774898335,'Wrong game')
 local rows={}
 for _,e in ipairs(SPEC) do
  local node=resolve(e);local now=rgb(node[e.prop])
  table.insert(rows,{path=e.path,state=same(now,e.after) and 'new' or same(now,e.before) and 'old' or 'other',value=now})
 end
 return rows
end
local function set(which)
 local CHS=game:GetService('ChangeHistoryService')
 local nodes={}
 for i,e in ipairs(SPEC) do
  local node=resolve(e);local now=rgb(node[e.prop])
  assert(same(now,e.before) or same(now,e.after),'Unexpected colour on '..e.path..': '..table.concat(now,','))
  nodes[i]=node
 end
 local recording=CHS:TryBeginRecording('PrimaryWorld '..which)
 for i,e in ipairs(SPEC) do
  local v=e[which];nodes[i][e.prop]=Color3.fromRGB(v[1],v[2],v[3])
 end
 for i,e in ipairs(SPEC) do assert(same(rgb(nodes[i][e.prop]),e[which]),'Did not take: '..e.path) end
 if recording then CHS:FinishRecording(recording,Enum.FinishRecordingOperation.Commit) end
 return HttpService:JSONEncode({placeId=game.PlaceId,universeId=game.GameId,edits=#SPEC,state=which,values=P.check()})
end
function P.apply() return set('after') end
function P.revert() return set('before') end
shared.PrimaryWorld=P
return 'staged '..#SPEC
'''


def stage_lua():
    data = [{'path': p, 'class': c, 'prop': prop, 'anchor': list(a) if a else None, 'before': list(b), 'after': list(af)}
            for p, c, prop, a, b, af in SPEC]
    text = json.dumps(data)
    assert ']=]' not in text
    return STAGE % ('[=[' + text + ']=]')


def unword(word):
    bits = ((word >> 1) | (word << 31)) & 0xffffffff
    return struct.unpack('>f', struct.pack('>I', bits))[0]


def refresh(base):
    native = Native(base)
    updates = {}  # (cid, prop) -> (kind, values)
    touched = []
    for path, cls, prop, anchor, before, after in SPEC:
        matches = []
        for ref in native.paths.get(path, []):
            cid, actual, index, _ = native.instances[ref]
            if actual != cls:
                continue
            if anchor:
                count = len(native.classes[cid][1])
                _, coords = split_cframe(native.prop(cid, 'CFrame', 0x10), count)
                if math.dist(unpack_vectors(coords, count)[index], anchor) > .1:
                    continue
            matches.append((cid, index))
        assert len(matches) == 1, f'Expected one {path} near {anchor}, found {len(matches)}'
        cid, index = matches[0]
        count = len(native.classes[cid][1])
        if prop == 'Color':
            key = (cid, 'Color3uint8')
            if key not in updates:
                updates[key] = ('uint8', [list(c) for c in unpack_colors(native.prop(cid, 'Color3uint8', 0x1a), count)])
            values = updates[key][1]
            assert tuple(values[index]) == before, f'{path}: {values[index]} is not the old {before}'
            values[index] = list(after)
        else:
            key = (cid, 'TextColor3')
            if key not in updates:
                raw = native.prop(cid, 'TextColor3', 0x0c)
                updates[key] = ('float', [words(raw[i*4*count:(i+1)*4*count], count) for i in range(3)])
            axes = updates[key][1]
            now = tuple(round(unword(axes[axis][index])*255) for axis in range(3))
            assert now == before, f'{path}: {now} is not the old {before}'
            for axis in range(3):
                axes[axis][index] = float_word(after[axis]/255)
        touched.append(path)
    output = [base[:32]]
    written = set()
    for kind, payload, raw in native.chunks:
        if kind == b'PROP':
            cid = u32(payload)
            prop, offset = string(payload, 4)
            if (cid, prop) in updates:
                encoding, values = updates[cid, prop]
                body = (b''.join(bytes(axis) for axis in zip(*values)) if encoding == 'uint8'
                        else b''.join(pack_words(axis) for axis in values))
                assert len(body) == len(payload) - offset - 1
                raw = chunk(kind, payload[:offset+1] + body)
                written.add((cid, prop))
        output.append(raw)
    assert written == updates.keys()
    result = b''.join(output)
    final = Native(result)
    assert final.instances == native.instances and final.parents == native.parents
    assert {k for k, v in native.props.items() if final.props[k] != v} <= written
    assert script_inventory(final.chunks) == script_inventory(native.chunks)
    return result, {'edits': len(touched), 'properties': len(written)}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('directory', type=Path, nargs='?')
    parser.add_argument('--stage', action='store_true', help='print the Edit-mode Luau stage')
    parser.add_argument('--baseline-sha256')
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    if args.stage:
        print(stage_lua())
        return
    assert args.directory and args.baseline_sha256, 'Pass the receipt directory and --baseline-sha256'
    base = CANONICAL_OUTPUT.read_bytes()
    assert sha256(base).hexdigest() == args.baseline_sha256, 'Reconcile the current canonical map first'
    result, stats = refresh(base)
    if args.write:
        proof = json.loads((args.directory/'verified.json').read_text())
        assert (proof['placeId'], proof['universeId']) == (124078027733625, 10774898335)
        assert proof['edits'] == len(SPEC) and proof['state'] == 'after'
        assert all(row['state'] == 'new' for row in proof['values']), 'Studio does not show every new colour'
        write_snapshot(base, result)
    print(json.dumps(dict(stats, sha256=sha256(result).hexdigest(), written=args.write), indent=2))


if __name__ == '__main__':
    main()
