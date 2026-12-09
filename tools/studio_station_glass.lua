-- One glass floor (owner, December 8: "fix the z fighting and flickering by joining all the glass
-- bits in the main lobby thing, and also make the whole you drop through, the inner area also
-- glass").
--
-- The lobby's glass floor (MainRing.GlassFloor, r 24 to 66 round the hole) was 144 see-through
-- parts, 48 blocks and 96 wedges, their tops on one plane and meeting at 144 seams. Roblox sorts
-- see-through parts one by one, so which of two neighbours drew last changed as the camera moved:
-- the seams shimmered. The metal rings round the hole and the glass (HoleLip's Lip, Edge and
-- Collar, Ribs.Hoop, Deck.Trim) were 40 or 48 segments each, lapping at their joints with their
-- faces on one plane, and their Metal texture lined up differently on each.
--
-- Each of those is now one part: the glass floor one UnionOperation of its 144 pieces (the same
-- shape, glass, collision exact so the hole stays open), each metal ring one union of its
-- segments, in its own colour and material. The inner area, the floor you drop through, is the
-- game's Map.DropHatch (src/SkyStation.lua S.mountHatch, made in play), glass now too.
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_noflicker.lua):
-- Map.SkyStation is replaced by a copy; the old one is moved (nothing deleted) into
-- ServerStorage.StationGlassArchive.
-- shared.StationGlass = {snapshot, apply, undo, report, check}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationGlass) and mirror with
-- tools/refresh_station_glass.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local geometry = game:GetService("GeometryService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
local glassFloor = station.MainRing:FindFirstChild("GlassFloor")
assert(glassFloor and #glassFloor:GetChildren() == 144, "Expected the glass floor in 144 pieces")
assert(not storage:FindFirstChild("StationGlassArchive"), "StationGlassArchive already exists")

local report = {joined = {}, errors = {}}
local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 8: one glass floor, the rings round it each one part")
local ring = copy.MainRing

local CSG = {CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition,
    RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false}
-- Every child of `folder` named `name` joined into one union with the first one's look.
local function join(folder, name, count)
    local parts = {}
    for _, p in ipairs(folder:GetChildren()) do
        if p.Name == name and p:IsA("BasePart") then table.insert(parts, p) end
    end
    assert(#parts == count, ("Expected %d %s in %s, found %d"):format(count, name, folder.Name, #parts))
    local first = parts[1]
    for _, p in ipairs(parts) do
        assert(p.Color == first.Color and p.Material == first.Material and p.Transparency == first.Transparency,
            "Mixed looks in " .. folder.Name .. "." .. name)
    end
    local ok, result = pcall(function()
        return geometry:UnionAsync(first, table.move(parts, 2, #parts, 1, {}), CSG)
    end)
    if not ok then table.insert(report.errors, name .. ": " .. tostring(result)); return end
    assert(#result == 1, name .. ": the union came back in " .. #result .. " pieces")
    local u = result[1]
    u.Name = name; u.Anchored = true; u.UsePartColor = true; u.Color = first.Color; u.Material = first.Material
    u.Transparency = first.Transparency; u.Reflectance = first.Reflectance
    u.CanCollide = first.CanCollide; u.CanQuery = first.CanQuery; u.CanTouch = first.CanTouch; u.CastShadow = first.CastShadow
    u.Locked = false
    for _, p in ipairs(parts) do p:Destroy() end
    u.Parent = folder
    report.joined[folder.Name .. "." .. name] = #parts
    task.wait()
end
join(ring.GlassFloor, "Glass", 144)
join(ring.HoleLip, "Lip", 40)
join(ring.HoleLip, "Edge", 40)
join(ring.HoleLip, "Collar", 40)
join(ring.Ribs, "Hoop", 48)
join(ring.Deck, "Trim", 48)
assert(#report.errors == 0, "Joins failed: " .. table.concat(report.errors, "; "))

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationGlassArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationGlassArchive"
archive:SetAttribute("Reason", "One glass floor, December 8: the station before it, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_SkyStation = encode(serialize:SerializeInstancesAsync({copy})),
}

-- After apply: the hole is open (nothing collides within r 21 of the middle) and the glass is
-- solid underfoot from r 25 to 65.
local function check()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {copy}
    local out = {}
    for _, r in ipairs({0, 6, 12, 18, 21, 26, 34, 45, 56, 64}) do
        for _, a in ipairs({0, 1.3, 2.9, 4.4}) do
            local from = Vector3.new(math.cos(a) * r, 720, math.sin(a) * r)
            local hit = workspace:Raycast(from, Vector3.new(0, -60, 0), params)
            table.insert(out, ("r%d a%.1f %s"):format(r, a, hit and (hit.Instance.Name .. string.format(" %.2f", hit.Position.Y)) or "-"))
        end
    end
    return out
end

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station: one glass floor")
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
shared.StationGlass = {snapshot = snapshot, apply = apply, undo = undo, report = report, check = check, copy = copy}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes, station = #copy:GetDescendants()})
