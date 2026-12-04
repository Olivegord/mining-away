-- The main ring out to the plots (owner, December 3: "extend the ring further to hold all
-- plots. the gaps are funky. of course one gap will hold the body of the ship").
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_shops.lua):
--   * Map.SkyStation (replaced by a copy) gains MainRing.OuterDeck: a solid deck from the wall
--     (113) out past the plots' far corners (198), so the eight plots stand on one continuous
--     ring. Its top is .1 under the plot decks (699.8 against 699.9): the plots read as panels
--     on it, no coplanar faces. Between the 180 and 225 degree plots the deck stops at 189, a
--     notch the spine's tower (190..220 out, 202.5 degrees) docks into. A dark band runs round
--     the outer face. Everything else as it was.
--   * Archived (moved, nothing deleted) into ServerStorage.StationRingArchive: the old one.
-- shared.StationRing = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationRing) and mirror with
-- tools/refresh_station_ring.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station.MainRing:FindFirstChild("Deck"), "Expected the station with the shops' deck")
assert(not station.MainRing:FindFirstChild("OuterDeck"), "The outer deck is already in")
assert(not storage:FindFirstChild("StationRingArchive"), "StationRingArchive already exists")

local R0, R1, NOTCH_R1 = 113, 198, 189
local TOP, THICK = 699.8, 4
local N = 64
local SPINE_A = math.rad(202.5)
local DECK = Color3.fromRGB(214, 218, 226)
local WINDOW = Color3.fromRGB(38, 48, 74)
local SHADE = Color3.fromRGB(150, 156, 172)
local SMOOTH, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal

local report = {parts = 0, notched = {}}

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

local handles, moves, copies = {}, {}, {}
table.insert(handles, {station, map})
table.insert(moves, {path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationRingArchive"})
local copy = station:Clone()
local outer = Instance.new("Model"); outer.Name = "OuterDeck"; outer.Parent = copy.MainRing
for i = 0, N - 1 do
    local r1 = notched(i) and NOTCH_R1 or R1
    if notched(i) then table.insert(report.notched, i) end
    slice(outer, "Deck", i, R0, r1, TOP, THICK, DECK, SMOOTH)
    band(outer, "Band", i, r1, TOP - 1.6, 1.2, WINDOW, Enum.Material.Glass)
    band(outer, "Seam", i, r1, TOP - THICK + .3, .6, SHADE, METAL)
end
for _, d in ipairs(outer:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end
table.insert(copies, {copy, map, "SkyStation"})

local archive = Instance.new("Folder")
archive.Name = "StationRingArchive"
archive:SetAttribute("Reason", "Main ring out to the plots, December 3: the station before the outer deck, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_SkyStation = encode(serialize:SerializeInstancesAsync({copy})),
}

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station ring out to the plots")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    for _, c in ipairs(copies) do c[1].Parent = c[2] end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), copies = #copies}
end
local function undo()
    for _, c in ipairs(copies) do c[1].Parent = nil end
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.StationRing = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
