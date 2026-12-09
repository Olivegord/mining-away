-- A clean glass floor and a smaller hole (owner, December 8, on a picture of the lobby floor:
-- "notice all these black lines. that is z fighting. combine all these glass piecies with a join";
-- then "also make the floor drop ring smaller. the circle is too big").
--
-- The black lines: MainRing.GlassFloor was already one union (tools/studio_station_glass.lua),
-- but a union of its 144 old pieces, 48 blocks and 96 flat wedges, and the mesh kept every seam
-- between them: the glass drew each sliver a shade apart, dozens of fine radial lines (dark at
-- dusk). Hiding the glass in Edit left only the 16 real ribs under it; hiding the belly under it
-- changed nothing. The floor is now one disc with the hole cut out (GeometryService
-- SubtractAsync of two cylinders): one flat top, no seams. Same glass, colour, see-through,
-- reflectance and exact collision.
--
-- The circle: the hole was r 21 inside a metal lip to r 24.6, a lit edge on the lip's inner face
-- and a collar under it to r 27.1. It is r 8 now, the size asked for on Dec 6, with the same
-- rings around it at the same widths and heights (lit edge r 8.37 to 8.67, lip 8.6 to 11.6,
-- collar 8.8 to 14.1), each one cut cylinder, and the glass runs in under the new lip (from r
-- 10; its outer edge, out to 66.5, stays under the deck's trim). The hatch disc over the hole is
-- made in play (src/SkyStation.lua S.mountHatch, D.STATION.hole 8).
--
-- Stages, in shared Edit of DRONEREVOLUTION: MainRing.GlassFloor and MainRing.HoleLip are
-- replaced by new models; the old ones are moved (nothing deleted) into
-- ServerStorage.StationHoleArchive.
-- shared.StationHole = {snapshot, apply, undo, check}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationHole) and mirror with
-- tools/refresh_station_hole.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local geometry = game:GetService("GeometryService")
local ring = workspace.MiningAway.Map.SkyStation.MainRing
local glassFloor, holeLip = ring.GlassFloor, ring.HoleLip
assert(#glassFloor:GetChildren() == 1 and glassFloor:FindFirstChild("Glass"), "Expected the glass floor as one union")
for _, name in ipairs({"Lip", "Edge", "Collar"}) do assert(holeLip:FindFirstChild(name), "Expected HoleLip." .. name) end
assert(#holeLip:GetChildren() == 3, "Expected HoleLip in three parts")
assert(not storage:FindFirstChild("StationHoleArchive"), "StationHoleArchive already exists")

local HOLE = 8
local CSG = {CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition,
    RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false}

-- A flat ring round the middle: outer and inner radius, its bottom and top, the look of `like`.
local function annulus(name, outer, inner, bottom, top, like)
    local function cylinder(r, h)
        local p = Instance.new("Part")
        p.Shape = Enum.PartType.Cylinder; p.Anchored = true
        p.Size = Vector3.new(h, r * 2, r * 2)
        p.CFrame = CFrame.new(0, (bottom + top) / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
        return p
    end
    local disc = cylinder(outer, top - bottom)
    disc.Color = like.Color; disc.Material = like.Material
    local hole = cylinder(inner, top - bottom + 2)
    local result = geometry:SubtractAsync(disc, {hole}, CSG)
    assert(#result == 1, name .. ": came back in " .. #result .. " pieces")
    local u = result[1]
    u.Name = name; u.Anchored = true; u.UsePartColor = true
    u.Color = like.Color; u.Material = like.Material; u.Transparency = like.Transparency; u.Reflectance = like.Reflectance
    u.CanCollide = like.CanCollide; u.CanQuery = like.CanQuery; u.CanTouch = like.CanTouch; u.CastShadow = like.CastShadow
    u.Locked = false
    for k, v in pairs(like:GetAttributes()) do u:SetAttribute(k, v) end
    disc:Destroy(); hole:Destroy()
    task.wait()
    return u
end

local function emptied(model, reason)
    local copy = model:Clone()
    copy:ClearAllChildren()
    copy:SetAttribute("Reason", reason)
    return copy
end

local newGlass = emptied(glassFloor, "Space station, December 8: the glass floor one cut disc, no seams; the hole r 8")
annulus("Glass", 66.5, 10, 699.35, 699.95, glassFloor.Glass).Parent = newGlass
local newLip = emptied(holeLip, "Space station, December 8: the hole r 8, its edge, lip and collar each one cut cylinder")
annulus("Lip", HOLE + 3.6, HOLE + .6, 696.25, 700.25, holeLip.Lip).Parent = newLip
annulus("Edge", HOLE + .67, HOLE + .37, 699.5, 700, holeLip.Edge).Parent = newLip
annulus("Collar", HOLE + 6.1, HOLE + .8, 692.35, 698.35, holeLip.Collar).Parent = newLip

local handles = {{glassFloor, ring}, {holeLip, ring}}
local moves = {}
for _, h in ipairs(handles) do
    table.insert(moves, {path = h[1]:GetFullName(), class = h[1].ClassName, descendants = #h[1]:GetDescendants(),
        to = "ServerStorage.StationHoleArchive"})
end
local archive = Instance.new("Folder")
archive.Name = "StationHoleArchive"
archive:SetAttribute("Reason", "Clean glass, smaller hole, December 8: the glass floor and hole rings before it, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_GlassFloor = encode(serialize:SerializeInstancesAsync({newGlass})),
    copy_HoleLip = encode(serialize:SerializeInstancesAsync({newLip})),
}

-- After apply: what a ray straight down meets first at each radius, round the ring. The hole is
-- open inside r 8 (the hatch over it is made in play), the lip from 8.6, glass from 11.6 to 65,
-- the deck's trim from 65.5.
local function check()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {newGlass, newLip, ring.Deck, ring.Ribs, ring.Belly}
    local out = {}
    for _, r in ipairs({0, 4, 7.5, 9, 11, 12, 20, 30, 45, 60, 64.5, 65.6, 66.5}) do
        local seen = {}
        for i = 0, 359 do
            local a = math.rad(i + .37)
            local hit = workspace:Raycast(Vector3.new(math.cos(a) * r, 720, math.sin(a) * r), Vector3.new(0, -60, 0), params)
            local k = hit and (hit.Instance.Parent.Name .. "." .. hit.Instance.Name) or "open"
            seen[k] = (seen[k] or 0) + 1
        end
        local s = {}
        for k, v in pairs(seen) do table.insert(s, k .. "=" .. v) end
        table.sort(s)
        table.insert(out, "r " .. r .. ": " .. table.concat(s, " "))
    end
    return out
end

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station: clean glass, smaller hole")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    newGlass.Parent = ring
    newLip.Parent = ring
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren()}
end
local function undo()
    newGlass.Parent = nil; newLip.Parent = nil
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.StationHole = {snapshot = snapshot, apply = apply, undo = undo, check = check, glass = newGlass, lip = newLip}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({bytes = bytes})
