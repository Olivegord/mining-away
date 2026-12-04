-- The shops off the glass (owner, December 3: "move the shops back a good ways and make
-- only the inner half radius of the glass portion glass. so the shops arent on glass").
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_space_station.lua):
--   * Map.SkyStation (replaced by a copy): the main ring's floor is glass from the hole's lip
--     out to GLASS_R1 (66, half way) and a solid deck from there to the wall (108), a white
--     trim ring where they meet. Everything else as it was.
--   * The stands, SHIFT studs further out, each group along its own spoke between two plots
--     (22.5 + 45k degrees; at about 39 out before, 84 after, on the solid deck): Map.HubSquare
--     (the slabs the runtime kiosks stand on), Map.StockShop, Map.SellStations,
--     Map.SimpleFlatTestMap (the quiet stations the server anchors to),
--     Map.LegendaryPreviewStand, Map.RubyShop, Map.QuartzShop and Workspace.Converter
--     (replaced by moved copies, everything inside each group moved together).
--   * Map.CozyBenches, Map.CozyLamps, Map.LampDrones: archived, no copies (owner, December 3:
--     "the benches and lights look silly and remove them now").
--   * Archived (moved, nothing deleted) into ServerStorage.StationShopsArchive: those twelve.
-- shared.StationShops = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationShops) and mirror with
-- tools/refresh_station_shops.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station:FindFirstChild("MainRing") and station.MainRing:FindFirstChild("GlassFloor"), "Expected the space station")
assert(not station.MainRing:FindFirstChild("Deck"), "The deck is already in")
assert(not storage:FindFirstChild("StationShopsArchive"), "StationShopsArchive already exists")

local HOLE, GLASS_R1, DECK_R1 = 24, 66, 108
local GLASS_TOP, GLASS_THICK = 699.95, .6
local SHIFT = 45
local GLASS = Color3.fromRGB(196, 222, 242)
local DECK = Color3.fromRGB(214, 218, 226)
local WHITE = Color3.fromRGB(232, 235, 241)
local SMOOTH, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal

local report = {moved = {}, parts = 0}

local function new(class, parent, name, size, cf, color, material)
    local p = Instance.new(class)
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
-- An annulus of exact trapezoids (a block and two wedges a slice): no overlaps.
local function slab(parent, name, r0, r1, top, thick, n, dress)
    local h = math.pi / n
    local u0, u1, v0, v1 = r0 * math.cos(h), r1 * math.cos(h), r0 * math.sin(h), r1 * math.sin(h)
    local y = top - thick / 2
    for i = 0, n - 1 do
        local a = (i + .5) / n * math.pi * 2
        local u = Vector3.new(math.cos(a), 0, math.sin(a))
        local v = Vector3.new(-math.sin(a), 0, math.cos(a))
        local c = u * ((u0 + u1) / 2) + Vector3.new(0, y, 0)
        dress(new("Part", parent, name, Vector3.new(u1 - u0, thick, 2 * v0), CFrame.fromMatrix(c, u, Vector3.yAxis), Color3.new()))
        for _, side in ipairs({1, -1}) do
            local vy = v * side
            local r = u * u1 + vy * v0 + Vector3.new(0, y, 0)
            local center = r + vy * ((v1 - v0) / 2) - u * ((u1 - u0) / 2)
            dress(new("WedgePart", parent, name, Vector3.new(thick, v1 - v0, u1 - u0), CFrame.fromMatrix(center, vy:Cross(u), vy, u), Color3.new()))
        end
    end
end
local function ring(parent, name, r0, r1, cy, h, color, material, n)
    for i = 0, n - 1 do
        local a = (i + .5) / n * math.pi * 2
        local mid = (r0 + r1) / 2
        local w = 2 * r1 * math.tan(math.pi / n) + .02
        new("Part", parent, name, Vector3.new(r1 - r0, h, w), CFrame.new(math.cos(a) * mid, cy, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material)
    end
end

-- Moving a group: parts, model pivots and Vector3 position attributes together.
local function centre(inst)
    if inst:IsA("BasePart") then return inst.Position end
    local sum, n = Vector3.zero, 0
    for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then sum += d.Position; n += 1 end end
    return n > 0 and sum / n or nil
end
local function translate(inst, by)
    local all = inst:GetDescendants(); table.insert(all, inst)
    local pivots = {}
    for _, d in ipairs(all) do if d:IsA("Model") then pivots[d] = d.WorldPivot end end
    for _, d in ipairs(all) do
        if d:IsA("BasePart") then d.CFrame += by end
        for k, val in pairs(d:GetAttributes()) do
            if typeof(val) == "Vector3" and (k == "Center" or k:match("Spot$") or k:match("Position$")) then d:SetAttribute(k, val + by) end
        end
    end
    for m, pv in pairs(pivots) do m.WorldPivot = pv + by end
end
local function slotShift(at)
    local a = math.atan2(at.Z, at.X)
    local step = math.pi / 4
    local k = math.floor((a - step / 2) / step + .5)
    local s = k * step + step / 2
    return Vector3.new(math.cos(s), 0, math.sin(s)) * SHIFT, math.deg(s) % 360
end
-- Each group: a whole root, or each child of a container root.
local function moveGroups(root, perChild)
    local groups = perChild and root:GetChildren() or {root}
    for _, g in ipairs(groups) do
        local c = centre(g)
        if c then
            local by, deg = slotShift(c)
            translate(g, by)
            table.insert(report.moved, string.format("%s -> %d deg, r %.0f -> %.0f", g:GetFullName(), deg,
                Vector2.new(c.X, c.Z).Magnitude, Vector2.new(c.X + by.X, c.Z + by.Z).Magnitude))
        end
    end
end

local handles, moves, copies = {}, {}, {}
local function take(root, parent, edit)
    table.insert(handles, {root, root.Parent})
    table.insert(moves, {path = root:GetFullName(), class = root.ClassName, descendants = #root:GetDescendants(),
        to = "ServerStorage.StationShopsArchive"})
    local copy = root:Clone()
    edit(copy)
    table.insert(copies, {copy, parent, root.Name})
end

take(station, map, function(c)
    local mainRing = c.MainRing
    mainRing.GlassFloor:Destroy()
    local glass = Instance.new("Model"); glass.Name = "GlassFloor"; glass.Parent = mainRing
    slab(glass, "Glass", HOLE, GLASS_R1, GLASS_TOP, GLASS_THICK, 48, function(p)
        p.Color = GLASS; p.Material = Enum.Material.Glass; p.Transparency = .5; p.Reflectance = .08; p.CastShadow = false
    end)
    local deck = Instance.new("Model"); deck.Name = "Deck"; deck.Parent = mainRing
    slab(deck, "Deck", GLASS_R1, DECK_R1, GLASS_TOP, 2, 64, function(p) p.Color = DECK; p.Material = SMOOTH end)
    ring(deck, "Trim", GLASS_R1 - 1, GLASS_R1 + 1, GLASS_TOP + .05, .2, WHITE, METAL, 48)
end)
take(map.HubSquare, map, function(c) moveGroups(c, true) end)
take(map.StockShop, map, function(c) moveGroups(c, true) end)
take(map.SellStations, map, function(c) moveGroups(c, true) end)
take(map.SimpleFlatTestMap, map, function(c) moveGroups(c, true) end)
for _, name in ipairs({"LegendaryPreviewStand", "RubyShop", "QuartzShop"}) do
    take(map[name], map, function(c) moveGroups(c, false) end)
end
take(workspace.Converter, workspace, function(c) moveGroups(c, false) end)
-- The benches and lamps go (owner, December 3: "the benches and lights look silly and remove
-- them now"): archived whole, no copies.
for _, name in ipairs({"CozyBenches", "CozyLamps", "LampDrones"}) do
    local root = map:FindFirstChild(name)
    if root then
        table.insert(handles, {root, root.Parent})
        table.insert(moves, {path = root:GetFullName(), class = root.ClassName, descendants = #root:GetDescendants(),
            to = "ServerStorage.StationShopsArchive"})
    end
end
-- Everything moved should now stand on the deck, off the glass.
report.onGlass = {}
for _, c in ipairs(copies) do
    if c[3] ~= "SkyStation" then
        for _, d in ipairs(c[1]:GetDescendants()) do
            if d:IsA("BasePart") and d.Transparency < 1 then
                local r = Vector2.new(d.Position.X, d.Position.Z).Magnitude
                if r < GLASS_R1 + 2 then table.insert(report.onGlass, d:GetFullName()) end
            end
        end
    end
end

local archive = Instance.new("Folder")
archive.Name = "StationShopsArchive"
archive:SetAttribute("Reason", "Shops off the glass, December 3: the stands, the all-glass floor, the benches and lamps, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}
for _, c in ipairs(copies) do snapshot["copy_" .. c[3]] = encode(serialize:SerializeInstancesAsync({c[1]})) end

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station shops off the glass")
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
shared.StationShops = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
