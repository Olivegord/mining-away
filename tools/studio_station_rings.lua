-- The station is just its rings (owner, December 4, after the ship pass was undone in Studio:
-- "just make it rings. remove everything that is not part of teh two rings").
--
-- Stages, in shared Edit of DRONEREVOLUTION, on the station as it was before the ship
-- (tools/studio_station_ring.lua; tools/studio_station_ship.lua is NOT in Studio):
--   * Map.SkyStation (replaced by a copy) loses the Spine (tower, head, antennae, boom, leg,
--     the main ring's arm) and the FallRing's arm. The notch the tower docked into is filled:
--     the two outer deck slices at 202.5 degrees run out to 198 like the rest. What stays is
--     the two rings: MainRing with the PlotDecks on it, and FallRing under it.
--   * Map.PlotRing is not touched in Studio. A copy of it is exported (copy_PlotRing) because
--     the canonical file still held the ship's turned plots; the saver puts the even ones back.
--   * Archived (moved, nothing deleted) into ServerStorage.StationRingsArchive: the old station.
-- shared.StationRings = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationRings) and mirror with
-- tools/refresh_station_rings.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station:FindFirstChild("Spine") and station.MainRing:FindFirstChild("OuterDeck") and not station.MainRing:FindFirstChild("RingHull"),
    "Expected the station with the tower and the outer deck")
assert(not storage:FindFirstChild("StationRingsArchive"), "StationRingsArchive already exists")
for _, plot in ipairs(map.PlotRing:GetChildren()) do
    local deg = plot:GetAttribute("AngleDegrees")
    assert(deg == nil or deg % 45 == 0, "Expected the evenly spaced plots")
end

local R0, R1, NOTCH_R1 = 113, 198, 189
local TOP, THICK = 699.8, 4
local N = 64
local SPINE_A = math.rad(202.5)
local DECK = Color3.fromRGB(214, 218, 226)
local WINDOW = Color3.fromRGB(38, 48, 74)
local SHADE = Color3.fromRGB(150, 156, 172)
local SMOOTH, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal

local report = {parts = 0, notched = {}, removed = {}}

local function new(class, parent, name, size, cf, color, material)
    local p = Instance.new(class)
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
-- Slice i of N: is it one the tower docks into (its middle within one slice of the spine)?
local function notched(i)
    local a = (i + .5) / N * math.pi * 2
    return math.abs((a - SPINE_A + math.pi) % (math.pi * 2) - math.pi) < math.pi * 2 / N
end
-- One trapezoid slice of an annulus: a block and two wedges, no overlaps.
local function slice(parent, name, i, r0, r1, top, thick, color, material)
    local h = math.pi / N
    local u0, u1, v0, v1 = r0 * math.cos(h), r1 * math.cos(h), r0 * math.sin(h), r1 * math.sin(h)
    local y = top - thick / 2
    local a = (i + .5) / N * math.pi * 2
    local u = Vector3.new(math.cos(a), 0, math.sin(a))
    local v = Vector3.new(-math.sin(a), 0, math.cos(a))
    local c = u * ((u0 + u1) / 2) + Vector3.new(0, y, 0)
    new("Part", parent, name, Vector3.new(u1 - u0, thick, 2 * v0), CFrame.fromMatrix(c, u, Vector3.yAxis), color, material)
    for _, side in ipairs({1, -1}) do
        local vy = v * side
        local r = u * u1 + vy * v0 + Vector3.new(0, y, 0)
        local center = r + vy * ((v1 - v0) / 2) - u * ((u1 - u0) / 2)
        new("WedgePart", parent, name, Vector3.new(thick, v1 - v0, u1 - u0), CFrame.fromMatrix(center, vy:Cross(u), vy, u), color, material)
    end
end
-- A flat band on the outer face of slice i, at radius r.
local function band(parent, name, i, r, cy, h, color, material)
    local a = (i + .5) / N * math.pi * 2
    local w = 2 * r * math.tan(math.pi / N) + .02
    new("Part", parent, name, Vector3.new(.4, h, w), CFrame.new(math.cos(a) * (r + .2), cy, math.sin(a) * (r + .2)) * CFrame.Angles(0, -a, 0), color, material)
end


local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 4: two rings and nothing else")
local function drop(inst)
    report.removed[inst.Name] = (report.removed[inst.Name] or 0) + 1 + #inst:GetDescendants()
    inst:Destroy()
end
drop(copy.Spine)
drop(copy.FallRing.Arm)
-- fill the notch: its short band and seam go, the slices and their trim run out to R1
local outer = copy.MainRing.OuterDeck
for _, p in ipairs(outer:GetChildren()) do
    if (p.Name == "Band" or p.Name == "Seam") and Vector2.new(p.Position.X, p.Position.Z).Magnitude < NOTCH_R1 + 2 then drop(p) end
end
for i = 0, N - 1 do
    if notched(i) then
        table.insert(report.notched, i)
        slice(outer, "Deck", i, NOTCH_R1, R1, TOP, THICK, DECK, SMOOTH)
        band(outer, "Band", i, R1, TOP - 1.6, 1.2, WINDOW, Enum.Material.Glass)
        band(outer, "Seam", i, R1, TOP - THICK + .3, .6, SHADE, METAL)
    end
end
for _, d in ipairs(outer:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end
report.left = {}
for _, c in ipairs(copy:GetChildren()) do report.left[c.Name] = #c:GetDescendants() end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationRingsArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationRingsArchive"
archive:SetAttribute("Reason", "Two rings only, December 4: the station before it, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_SkyStation = encode(serialize:SerializeInstancesAsync({copy})),
    copy_PlotRing = encode(serialize:SerializeInstancesAsync({map.PlotRing:Clone()})),
}

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station: two rings only")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    copy.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), station = #copy:GetDescendants()}
end
local function undo()
    copy.Parent = nil
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.StationRings = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
