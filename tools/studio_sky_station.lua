-- The hub becomes a sky station (owner, December 3: "shrink the map a good amount. this will
-- be done by just removing the entire middle hub area ... the hub will now be a spacestation
-- in the upper atmosphere. all you see is the distant ground ... the middle is a hollow hole
-- where you drop down and land"). Owner's picks the same day: the plots go up with it; the
-- field is 1400 across; extraction pads on the ground; steer while falling.
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * Lifted copies (same names, attributes and contents, every part DY higher, model pivots
--     and the plots' Center/SignSpot/StorageSpot with them) of the hub: Map.RoundHub,
--     MineralLineup, HubSquare, CozyBenches, CozyLamps, SellStations, LampDrones, PlotRing,
--     StockShop, SimpleFlatTestMap, LegendaryPreviewStand, RubyShop, QuartzShop, and
--     Workspace.SpawnLocation (moved out of the hole onto the north path) and Converter.
--     DY puts the hub pad's top at DigCube.STATION.y (700).
--   * The hole (DigCube.STATION.hole, 14 across the middle): the lifted RoundHub's HubPad and
--     HubRim cylinders become rings of blocks round it, and the plaza and the Monument stay
--     behind in the archive. A mint lip marks its edge.
--   * Map.SkyStation (new): the deck under the old hub ground, the walkways' green lawn
--     (DigCube.HUB_GREEN) out to the plots' corners, the grey plot squares
--     (DigCube.HUB_PLOTS, DigCube.HUB_COLOR) on it, a dark hull below and a low curb round
--     the outside.
--   * The ground plates cut to the 1400 field (DigCube.GROUND_HALF 700): Fields.Baseplate and
--     PlotPit.GroundWest/East/North/South resized in place (sizes and positions only).
--   * Archived (moved, nothing deleted) into ServerStorage.SkyStationArchive: the ground hub,
--     every root above.
-- shared.SkyStation = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py SkyStation) and mirror with
-- tools/refresh_sky_station.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local fields = workspace.MiningAway.Fields
assert(not map:FindFirstChild("SkyStation"), "SkyStation already exists")
assert(not storage:FindFirstChild("SkyStationArchive"), "SkyStationArchive already exists")

-- DigCube constants (src/DigCube.lua): keep in step.
local STATION_Y, HOLE = 700, 14
local GROUND, HALF = 3.8, 700
local HUB_GREEN = Color3.fromRGB(126, 196, 96)
local HUB_COLOR = Color3.fromRGB(174, 176, 178)
local PLOT_R, PLOT_SIZE, PLOT_COUNT = 152, 80, 8
local DECK_R = 212 -- past the plots' outer corners (196)
local HULL = Color3.fromRGB(92, 96, 106)
local CURB = Color3.fromRGB(150, 152, 158)
local MINT = Color3.fromRGB(120, 232, 164)

local pad = map.RoundHub.HubPad
assert(pad:IsA("Part") and pad.Shape == Enum.PartType.Cylinder, "HubPad is not the round pad")
local padTop = pad.Position.Y + pad.Size.X / 2
assert(padTop < 20, "The hub is already up")
local DY = STATION_Y - padTop
local lift = Vector3.new(0, DY, 0)

local MAP_ROOTS = {"RoundHub", "MineralLineup", "HubSquare", "CozyBenches", "CozyLamps", "SellStations",
    "LampDrones", "PlotRing", "StockShop", "SimpleFlatTestMap", "LegendaryPreviewStand", "RubyShop", "QuartzShop"}
local WORLD_ROOTS = {"SpawnLocation", "Converter"}
local POSITION_ATTRS = {Center = true, SignSpot = true, StorageSpot = true}

local report = {dy = DY, padTop = padTop, parts = 0, models = 0, attrs = 0, left = {}}

-- A lifted copy of `root`: parts and model pivots up DY, position attributes with them.
local function lifted(root)
    local copy = root:Clone()
    local all = copy:GetDescendants()
    table.insert(all, copy)
    local pivots = {}
    for _, d in ipairs(all) do
        if d:IsA("Model") then pivots[d] = d.WorldPivot end
    end
    for _, d in ipairs(all) do
        if d:IsA("BasePart") then d.CFrame += lift; report.parts += 1 end
        for name, value in pairs(d:GetAttributes()) do
            if POSITION_ATTRS[name] and typeof(value) == "Vector3" then d:SetAttribute(name, value + lift); report.attrs += 1 end
        end
    end
    for m, pivot in pairs(pivots) do m.WorldPivot = pivot + lift; report.models += 1 end
    return copy
end

local copies, handles, moves = {}, {}, {}
local function take(root, parent)
    table.insert(handles, {root, root.Parent})
    table.insert(moves, {path = root:GetFullName(), class = root.ClassName, descendants = #root:GetDescendants(),
        to = "ServerStorage.SkyStationArchive"})
    local copy = lifted(root)
    table.insert(copies, {copy, parent, root.Name})
    return copy
end
for _, name in ipairs(MAP_ROOTS) do
    local root = map:FindFirstChild(name)
    assert(root, "Missing Map." .. name)
    take(root, map)
end
for _, name in ipairs(WORLD_ROOTS) do
    local root = workspace:FindFirstChild(name)
    assert(root, "Missing Workspace." .. name)
    take(root, workspace)
end
local function copyOf(name)
    for _, c in ipairs(copies) do if c[3] == name then return c[1] end end
end

-- The hole: rings of blocks for the pad and its rim; the plaza and Monument stay behind.
local function ring(parent, name, r0, r1, top, thick, color, material, n)
    n = n or 48
    local made = {}
    for i = 0, n - 1 do
        local a = (i + .5) / n * math.pi * 2
        local mid = (r0 + r1) / 2
        local w = 2 * r1 * math.tan(math.pi / n) + .05
        local p = Instance.new("Part")
        p.Name = name; p.Anchored = true; p.Size = Vector3.new(r1 - r0, thick, w)
        p.CFrame = CFrame.new(math.cos(a) * mid, top - thick / 2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0)
        p.Color = color; p.Material = material or Enum.Material.SmoothPlastic
        p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
        p.Parent = parent
        table.insert(made, p)
    end
    return made
end
local hub = copyOf("RoundHub")
local newPad, newRim = hub.HubPad, hub.HubRim
local padR, rimR = newPad.Size.Y / 2, newRim.Size.Y / 2
local padThick, rimThick = newPad.Size.X, newRim.Size.X
local padColor, padMat, rimColor, rimMat = newPad.Color, newPad.Material, newRim.Color, newRim.Material
local rimTop = newRim.Position.Y + rimThick / 2
-- (HubPad stays, see-through and walk-through: code reads the hub's footprint and top
-- from it, ShopStands and World. The rings are what you stand on.)
for _, c in ipairs({newPad, newRim}) do
    c.Transparency = 1; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false; c.CastShadow = false
end
local padFolder = Instance.new("Model"); padFolder.Name = "PadRing"; padFolder.Parent = hub
ring(padFolder, "PadRing", HOLE, padR, STATION_Y, padThick, padColor, padMat)
local rimFolder = Instance.new("Model"); rimFolder.Name = "RimRing"; rimFolder.Parent = hub
ring(rimFolder, "RimRing", padR - .2, rimR, rimTop, rimThick, rimColor, rimMat)
local square = copyOf("HubSquare")
for _, name in ipairs({"Monument", "Plaza"}) do
    local x = square:FindFirstChild(name)
    if x then x:Destroy(); table.insert(report.left, "HubSquare." .. name) end
end
-- Anything else of the copies whose middle is over the hole would hang in the air.
for _, c in ipairs(copies) do
    for _, d in ipairs(c[1]:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 1 and d.CanCollide and Vector2.new(d.Position.X, d.Position.Z).Magnitude < HOLE - 1 then
            table.insert(report.left, "over the hole: " .. d:GetFullName())
        end
    end
end
-- Spawn: out of the hole onto the north path (it stood 12 out).
local spawn = copyOf("SpawnLocation")
spawn.CFrame = CFrame.lookAt(Vector3.new(0, spawn.Position.Y, 26), Vector3.new(0, spawn.Position.Y, 60))

-- Map.SkyStation: the deck under the walkways and plots, the hull, the curb, the lip.
local station = Instance.new("Folder"); station.Name = "SkyStation"
station:SetAttribute("Reason", "Sky station, December 3: the hub in the sky over the field")
local deckTop = GROUND + DY -- the old ground's top, lifted
local lawn = Instance.new("Model"); lawn.Name = "Lawn"; lawn.Parent = station
ring(lawn, "Lawn", padR - 1, DECK_R, deckTop, 2, HUB_GREEN, Enum.Material.SmoothPlastic, 64)
local plots = Instance.new("Model"); plots.Name = "PlotFloors"; plots.Parent = station
for k = 0, PLOT_COUNT - 1 do
    local th = k * math.pi * 2 / PLOT_COUNT
    local p = Instance.new("Part")
    p.Name = "PlotFloor"; p.Anchored = true; p.Size = Vector3.new(PLOT_SIZE, .4, PLOT_SIZE)
    p.CFrame = CFrame.new(math.cos(th) * PLOT_R, deckTop + .12 - .2, math.sin(th) * PLOT_R) * CFrame.Angles(0, -th, 0)
    p.Color = HUB_COLOR; p.Material = Enum.Material.SmoothPlastic
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = plots
end
local hull = Instance.new("Model"); hull.Name = "Hull"; hull.Parent = station
ring(hull, "Hull", HOLE, DECK_R, STATION_Y - padThick + .05, 6, HULL, Enum.Material.Metal, 64)
ring(hull, "Keel", HOLE + 30, DECK_R - 40, deckTop - 8, 5, HULL:Lerp(Color3.new(0, 0, 0), .15), Enum.Material.Metal, 32)
local curb = Instance.new("Model"); curb.Name = "Curb"; curb.Parent = station
ring(curb, "Curb", DECK_R - 2, DECK_R, deckTop + 1.2, 1.2, CURB, Enum.Material.SmoothPlastic, 64)
local lip = Instance.new("Model"); lip.Name = "HoleLip"; lip.Parent = station
for _, p in ipairs(ring(lip, "Lip", HOLE - .4, HOLE + .8, STATION_Y + .08, .3, MINT, Enum.Material.Neon, 32)) do
    p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
end
for _, d in ipairs(station:GetDescendants()) do
    if d:IsA("BasePart") then d.Locked = false end
end

-- The ground plates, cut to the 1400 field (in place, sizes and positions only).
local plateEdits = {}
local function clampPlate(part)
    local lo = part.Position - part.Size / 2
    local hi = part.Position + part.Size / 2
    local x0, x1 = math.max(lo.X, -HALF), math.min(hi.X, HALF)
    local z0, z1 = math.max(lo.Z, -HALF), math.min(hi.Z, HALF)
    assert(x1 > x0 and z1 > z0, "Plate wholly outside the field: " .. part:GetFullName())
    local size = Vector3.new(x1 - x0, part.Size.Y, z1 - z0)
    local pos = Vector3.new((x0 + x1) / 2, part.Position.Y, (z0 + z1) / 2)
    table.insert(plateEdits, {part = part, before = {position = part.Position, size = part.Size},
        after = {position = pos, size = size}})
end
clampPlate(fields.Baseplate)
for _, name in ipairs({"GroundWest", "GroundEast", "GroundNorth", "GroundSouth"}) do clampPlate(map.PlotPit[name]) end

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "SkyStationArchive"
archive:SetAttribute("Reason", "Sky station, December 3: the ground hub, archived not deleted")

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local edits = {}
for _, e in ipairs(plateEdits) do
    local function v(x) return {x.X, x.Y, x.Z} end
    table.insert(edits, {path = e.part:GetFullName(), class = e.part.ClassName,
        anchor = v(e.before.position), anchorSize = v(e.before.size),
        before = {position = v(e.before.position), size = v(e.before.size)},
        after = {position = v(e.after.position), size = v(e.after.size)}})
end
local snapshot = {
    station = encode(serialize:SerializeInstancesAsync({station})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    edits = encode(buffer.fromstring(http:JSONEncode(edits))),
}
-- one section per lifted root: lift_<Name>
for _, c in ipairs(copies) do snapshot["lift_" .. c[3]] = encode(serialize:SerializeInstancesAsync({c[1]})) end

local function apply()
    assert(not station.Parent, "Already installed")
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    for _, e in ipairs(plateEdits) do assert((e.part.Size - e.before.size).Magnitude < .01, "Plate changed: " .. e.part:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Sky station: the hub lifted, the field cut to 1400")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    for _, c in ipairs(copies) do c[1].Parent = c[2] end
    station.Parent = map
    for _, e in ipairs(plateEdits) do e.part.Size = e.after.size; e.part.Position = e.after.position end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), lifted = #copies, station = #station:GetDescendants(), plates = #plateEdits}
end
local function undo()
    station.Parent = nil
    for _, c in ipairs(copies) do c[1].Parent = nil end
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
    for _, e in ipairs(plateEdits) do e.part.Size = e.before.size; e.part.Position = e.before.position end
end
shared.SkyStation = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
