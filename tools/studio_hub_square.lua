-- A tidy hub square and named plots (owner, November 27: "work on the map further. the
-- main base is hideous. also each radial plot should be claimed by a player and have
-- placeholders that say like somebodys plot. they should also just have the same ground
-- as the middle").
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * Map.HubSquare (new): a pale stone plaza at the centre with the crystal monument on
--     one round step, eight stone paths running from it to the rim (one toward each plot),
--     a square stone slab under every station, and one blocky tree.
--   * The six stations stand on one ring (r 40), each turned to face the plaza, in the
--     eight gaps between the paths: Vacuum and Crew ahead of spawn, Sell and the Pack
--     counter either side, the Drone yard and Prestige behind. Moved copies of
--     Map.SellStations, Map.SimpleFlatTestMap (its checker pads left out),
--     Map.RubyShop, Map.QuartzShop, Map.LegendaryPreviewStand and Workspace.Converter,
--     same names, so every lookup by name still finds them.
--   * Map.CozyBenches: the three benches and their two lamps in their own gap, looking
--     out over the plots.
--   * Map.CozyLamps, Map.LampDrones: eight hub lamps (of twelve) behind the stations, one
--     per gap, each with its lamp drone; the bench lamps keep theirs.
--   * Map.PlotRing (copy): every plot gets a gate where its path meets it, two posts and
--     a board reading OPEN PLOT (the server writes the owner's name on it), and the
--     attributes SignSpot and StorageSpot (where the owner's orbital storage stands).
--     The west plot keeps the test pieces and reads TEST PLOT (attribute TestPlot).
--   * Archived (moved, nothing deleted) into ServerStorage.HubSquareArchive:
--     Map.QuarryWorld (the old disc inlays, printer cubes and prestige spire), Map.HubPlaza
--     (the stacked monument discs), and the originals of everything copied above.
-- shared.HubSquare = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 and mirror with tools/refresh_hub_square.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("HubSquare"), "HubSquare already exists")
assert(not storage:FindFirstChild("HubSquareArchive"), "HubSquareArchive already exists")
local pad = map.RoundHub.HubPad
assert(pad.Shape == Enum.PartType.Cylinder, "HubPad is not the round pad")
local F = pad.Position.Y + pad.Size.X / 2
assert(math.abs(F - 4) < .01, "Unexpected hub floor height")
local HUB_R = pad.Size.Y / 2 -- 66

local depot = map.SimpleFlatTestMap
local sell = map.SellStations
local originals = {map.QuarryWorld, map.HubPlaza, depot, sell, map.RubyShop, map.QuartzShop,
    map.LegendaryPreviewStand, map.CozyBenches, map.CozyLamps, map.LampDrones, map.PlotRing, workspace.Converter}

local TOP = F + .14 -- plaza, paths and slabs sit just over the runtime lawn (F + .06)
local THICK = .14
local PLAZA_R = 15
local PATH_W = 8
local STATION_R = 40
local LAMP_R = 61
local BENCH_R = 52
local TREE_R = 43
local SIGN_R = 74 -- in the lane between the rim (68) and the plots (80)
local STORAGE_R = 94 -- the owner's orbital storage, inside the plot
local STONE = Color3.fromRGB(222, 213, 194)
local PATH = Color3.fromRGB(206, 196, 176)
local STEP = Color3.fromRGB(168, 160, 148)

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function polar(r, deg) local a = math.rad(deg); return Vector3.new(math.cos(a) * r, 0, math.sin(a) * r) end
-- Roblox's yaw: CFrame.Angles(0, a, 0) turns +X toward -Z.
local function yaw(v) return math.atan2(-v.Z, v.X) end
local function newPart(parent, name, size, cf, color, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.SmoothPlastic
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape then p.Shape = shape end
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Parent = parent
    return p
end

-- Copies ------------------------------------------------------------------------------------
local copies = {}
for _, inst in ipairs(originals) do copies[inst] = inst:Clone() end
local cDepot, cSell = copies[depot], copies[sell]
local cRuby, cQuartz, cStand = copies[map.RubyShop], copies[map.QuartzShop], copies[map.LegendaryPreviewStand]
local cBenches, cLamps, cDrones, cRing = copies[map.CozyBenches], copies[map.CozyLamps], copies[map.LampDrones], copies[map.PlotRing]
local cConverter = copies[workspace.Converter]
-- The checker pads under the printer and prestige station give way to the slabs.
for _, name in ipairs({"PrinterAssembly.PrinterPad", "PrestigeStationAssembly.PrestigeStationPad"}) do
    local a, b = name:match("([^.]+)%.(.+)")
    local p = cDepot[a]:FindFirstChild(b)
    assert(p, "Missing " .. name)
    p:Destroy()
end

-- Every part (and model pivot) of a group moved together: turned about Y and set down
-- with its old anchor on its new one.
local function parts(list)
    local out = {}
    for _, inst in ipairs(list) do
        if inst:IsA("BasePart") then table.insert(out, inst) end
        for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then table.insert(out, d) end end
    end
    return out
end
local function models(list)
    local out = {}
    for _, inst in ipairs(list) do
        if inst:IsA("Model") then table.insert(out, inst) end
        for _, d in ipairs(inst:GetDescendants()) do if d:IsA("Model") then table.insert(out, d) end end
    end
    return out
end
local function anchorOf(list)
    local lo, hi = Vector3.new(math.huge, 0, math.huge), Vector3.new(-math.huge, 0, -math.huge)
    for _, p in ipairs(parts(list)) do
        if p.Transparency < 1 then
            local c = flat(p.Position)
            lo, hi = lo:Min(c), hi:Max(c)
        end
    end
    assert(lo.X < math.huge, "Group has no visible parts")
    return (lo + hi) / 2
end
-- The old front: toward the old hub centre, snapped to the nearest axis (they stood square).
local function snappedFront(at)
    local d = -at
    if math.abs(d.X) > math.abs(d.Z) then return Vector3.new(math.sign(d.X), 0, 0) end
    return Vector3.new(0, 0, math.sign(d.Z))
end
local function move(list, from, front, to, facing)
    local turn = CFrame.Angles(0, yaw(facing) - yaw(front), 0)
    local T = CFrame.new(to) * turn * CFrame.new(-from)
    local pivots = {}
    for _, m in ipairs(models(list)) do pivots[m] = m.WorldPivot end
    for _, p in ipairs(parts(list)) do p.CFrame = T * p.CFrame end
    for m, pv in pairs(pivots) do m.WorldPivot = T * pv end
    return T
end

-- New roots -----------------------------------------------------------------------------------
local square = Instance.new("Folder")
square.Name = "HubSquare"
square:SetAttribute("Reason", "Hub square, November 27: plaza, paths, station ring")
newPart(square, "Plaza", Vector3.new(THICK, PLAZA_R * 2, PLAZA_R * 2),
    CFrame.new(0, TOP - THICK / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), STONE, Enum.PartType.Cylinder)
for k = 0, 7 do
    local from, to = PLAZA_R - 1, HUB_R + 1.5
    local mid = polar((from + to) / 2, k * 45)
    local dir = polar(1, k * 45)
    newPart(square, "Path", Vector3.new(PATH_W, THICK, to - from),
        CFrame.lookAt(mid + Vector3.new(0, TOP - THICK / 2 - .01, 0), mid + dir + Vector3.new(0, TOP - THICK / 2 - .01, 0)), PATH)
end

-- The monument: its three crystals on one round step at the centre.
local monument = Instance.new("Folder")
monument.Name = "Monument"
monument.Parent = square
local crystals = {}
for _, name in ipairs({"CrystalHeart", "CrystalLeft", "CrystalRight"}) do
    local c = map.HubPlaza.Monument:FindFirstChild(name)
    assert(c and c:IsA("BasePart"), "Missing monument " .. name)
    table.insert(crystals, c:Clone())
end
local STEP_H = 1.2
newPart(monument, "Step", Vector3.new(STEP_H, 13, 13),
    CFrame.new(0, TOP + STEP_H / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), STEP, Enum.PartType.Cylinder)
do
    local heart = crystals[1].Position
    local bottom = math.huge
    for _, c in ipairs(crystals) do
        local _, size = c.CFrame, c.Size
        bottom = math.min(bottom, c.Position.Y - size.Y / 2)
    end
    local shift = Vector3.new(-heart.X, TOP + STEP_H - .35 - bottom, -heart.Z)
    for _, c in ipairs(crystals) do
        c.CFrame = c.CFrame + shift
        c.Parent = monument
    end
end

-- Stations ------------------------------------------------------------------------------------
-- Gaps between the paths, by angle (spawn stands at +Z looking toward -Z).
local GROUPS = {
    {name = "Vacuum", at = 247.5, list = {cQuartz, cSell.Vacuum}},
    {name = "Crew", at = 292.5, list = {cRuby, cSell.Crew}},
    {name = "Sell", at = 337.5, list = {cConverter, cSell.Sell}},
    {name = "Pack", at = 202.5, list = {cDepot.PackStationAssembly, cSell.Pack, cStand}},
    {name = "Printer", at = 157.5, list = {cDepot.PrinterAssembly}},
    {name = "Prestige", at = 22.5, list = {cDepot.PrestigeStationAssembly}},
}
local report = {stations = {}, outside = {}}
for _, g in ipairs(GROUPS) do
    local from = anchorOf(g.list)
    local to = polar(STATION_R, g.at)
    move(g.list, from, snappedFront(from), to, -to.Unit)
    newPart(square, g.name .. "Slab", Vector3.new(14, THICK, 14),
        CFrame.lookAt(to + Vector3.new(0, TOP - THICK / 2, 0), Vector3.new(0, TOP - THICK / 2, 0)), STONE)
    report.stations[g.name] = string.format("%.1f,%.1f -> %.1f,%.1f", from.X, from.Z, to.X, to.Z)
end

-- Lamps and their drones: pair each lamp with the drone over it before anything moves.
local function xz(v) return Vector2.new(v.X, v.Z) end
local function droneOver(at)
    for _, d in ipairs(cDrones:GetChildren()) do
        if not d:GetAttribute("HubSquarePaired") and (xz(d:GetPivot().Position) - xz(at)).Magnitude < 1.5 then
            d:SetAttribute("HubSquarePaired", true)
            return d
        end
    end
    return nil
end
local benchLamps = {}
for _, l in ipairs(cBenches:GetChildren()) do
    if l.Name:match("^Lamp") then
        local d = droneOver(l:GetPivot().Position)
        assert(d, "No drone over bench " .. l.Name)
        table.insert(benchLamps, d)
    end
end
local lamps = cLamps:GetChildren()
table.sort(lamps, function(a, b) return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0) end)
assert(#lamps == 12, "Expected 12 hub lamps")
local kept = 0
for k, lamp in ipairs(lamps) do
    local drone = droneOver(lamp:GetPivot().Position)
    assert(drone, "No lamp drone over " .. lamp.Name)
    if k <= 8 then
        local at = polar(LAMP_R, 22.5 + (k - 1) * 45)
        local old = lamp:GetPivot().Position
        local shift = Vector3.new(at.X - old.X, 0, at.Z - old.Z)
        lamp:PivotTo(lamp:GetPivot() + shift)
        drone:PivotTo(drone:GetPivot() + shift)
        kept += 1
    else
        lamp:Destroy()
        drone:Destroy()
    end
end
for _, d in ipairs(cDrones:GetChildren()) do
    assert(d:GetAttribute("HubSquarePaired"), "Lamp drone " .. d.Name .. " belongs to no lamp")
    d:SetAttribute("HubSquarePaired", nil)
end
report.lamps = kept

-- Benches (with their lamps and drones): looking out over the plots.
do
    local list = {cBenches}
    for _, d in ipairs(benchLamps) do table.insert(list, d) end
    local from = anchorOf({cBenches})
    local to = polar(BENCH_R, 112.5)
    -- They looked west (-X), the back at +X.
    move(list, from, Vector3.new(-1, 0, 0), to, to.Unit)
    report.stations.Benches = string.format("%.1f,%.1f -> %.1f,%.1f", from.X, from.Z, to.X, to.Z)
end

-- A blocky tree in the last gap.
do
    local tree = Instance.new("Model")
    tree.Name = "Tree"
    local at = polar(TREE_R, 67.5)
    local base = CFrame.new(at.X, F, at.Z) * CFrame.Angles(0, math.rad(17), 0)
    local trunk = newPart(tree, "Trunk", Vector3.new(2.4, 9, 2.4), base * CFrame.new(0, 4.5, 0), Color3.fromRGB(122, 88, 62))
    trunk.CastShadow = true
    for _, leaf in ipairs({
        {Vector3.new(10, 7, 10), CFrame.new(0, 11.5, 0), Color3.fromRGB(96, 168, 82)},
        {Vector3.new(7, 6, 7), CFrame.new(2, 15.5, -1.5) * CFrame.Angles(0, math.rad(24), 0), Color3.fromRGB(112, 186, 92)},
        {Vector3.new(6, 5, 6), CFrame.new(-2.5, 13.5, 2.5) * CFrame.Angles(0, math.rad(41), 0), Color3.fromRGB(84, 152, 74)},
    }) do
        local p = newPart(tree, "Leaves", leaf[1], base * leaf[2], leaf[3])
        p.CastShadow = true
    end
    tree.WorldPivot = base
    tree.Parent = square
end

-- Plot gates: two posts and a board where each path meets its plot ----------------------------
local signs = 0
for _, plot in ipairs(cRing:GetChildren()) do
    local deg = plot:GetAttribute("AngleDegrees")
    assert(type(deg) == "number", "Plot without AngleDegrees: " .. plot.Name)
    local test = deg == 180
    local at = polar(SIGN_R, deg)
    local out = at.Unit
    local side = Vector3.new(-out.Z, 0, out.X)
    local gate = Instance.new("Model")
    gate.Name = "PlotSign"
    -- The board's front (-Z of its frame) faces the hub.
    local frame = CFrame.lookAt(at + Vector3.new(0, F, 0), Vector3.new(0, F, 0))
    for _, s in ipairs({-1, 1}) do
        local post = newPart(gate, "Post", Vector3.new(.8, 6.4, .8),
            CFrame.new(at + side * s * 6.6 + Vector3.new(0, F + 3.2, 0)) * frame.Rotation, Color3.fromRGB(92, 84, 78))
        post.CastShadow = true
    end
    local board = newPart(gate, "Board", Vector3.new(14, 2.6, .6), frame * CFrame.new(0, 7.7, 0), Color3.fromRGB(244, 240, 230))
    board.CastShadow = true
    for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
        local gui = Instance.new("SurfaceGui")
        gui.Name = face.Name
        gui.Face = face
        gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        gui.PixelsPerStud = 40
        gui.LightInfluence = 0
        local label = Instance.new("TextLabel")
        label.Name = "PlotName"
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(.9, .7)
        label.Position = UDim2.fromScale(.05, .15)
        label.Font = Enum.Font.BuilderSansBold
        label.TextScaled = true
        label.TextColor3 = Color3.fromRGB(46, 42, 40)
        label.Text = test and "TEST PLOT" or "OPEN PLOT"
        label.Parent = gui
        gui.Parent = board
    end
    gate.WorldPivot = frame
    gate.Parent = plot
    plot:SetAttribute("SignSpot", Vector3.new(at.X, F, at.Z))
    if test then plot:SetAttribute("TestPlot", true)
    else
        local s = polar(STORAGE_R, deg)
        plot:SetAttribute("StorageSpot", Vector3.new(s.X, F + .5, s.Z))
    end
    signs += 1
end
report.signs = signs

-- Nothing on the hub past the pad, nothing on a path ---------------------------------------
local hubRoots = {square, cDepot, cSell, cRuby, cQuartz, cStand, cBenches, cLamps, cDrones, cConverter}
for _, p in ipairs(parts(hubRoots)) do
    if p.Transparency < 1 and p.Name ~= "Path" and p.Name ~= "Plaza" then
        local c = flat(p.Position)
        local reach = c.Magnitude + math.max(p.Size.X, p.Size.Z) / 2
        if reach > HUB_R + 1 then table.insert(report.outside, p:GetFullName() .. string.format(" %.1f", reach)) end
        -- distance from the nearest path's centre line
        if c.Magnitude > PLAZA_R + 2 and p.Parent ~= monument and not p.Name:match("Slab$") then
            local a = math.deg(math.atan2(c.Z, c.X)) % 45
            local off = math.sin(math.rad(math.min(a, 45 - a))) * c.Magnitude
            if off < PATH_W / 2 + .3 then
                report.onPath = report.onPath or {}
                table.insert(report.onPath, p:GetFullName() .. string.format(" %.1f", off))
            end
        end
    end
end

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "HubSquareArchive"
archive:SetAttribute("Reason", "Hub square, November 27: the old hub pieces, archived not deleted")
local moveHandles, moves = {}, {}
for _, inst in ipairs(originals) do
    table.insert(moveHandles, {inst, inst.Parent})
    local entry = {path = inst:GetFullName(), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.HubSquareArchive"}
    if inst:IsA("BasePart") then local p = inst.Position; entry.anchor = {p.X, p.Y, p.Z} end
    table.insert(moves, entry)
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local function classes(root)
    local set = {[root.ClassName] = true}
    for _, d in ipairs(root:GetDescendants()) do set[d.ClassName] = true end
    local list = {}
    for k in pairs(set) do table.insert(list, k) end
    table.sort(list)
    return list
end
-- section -> {root, parent}
local SECTIONS = {
    square = {square, map}, depot = {cDepot, map}, sell = {cSell, map}, ruby = {cRuby, map},
    quartz = {cQuartz, map}, stand = {cStand, map}, benches = {cBenches, map}, lamps = {cLamps, map},
    drones = {cDrones, map}, plots = {cRing, map}, converter = {cConverter, workspace},
}
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}
report.classes = {}
for name, s in pairs(SECTIONS) do
    snapshot[name] = encode(serialize:SerializeInstancesAsync({s[1]}))
    report.classes[name] = classes(s[1])
end

local function apply()
    assert(not square.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Hub square and plot gates")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    for _, s in pairs(SECTIONS) do s[1].Parent = s[2] end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), lamps = #cLamps:GetChildren(), drones = #cDrones:GetChildren(),
        signs = signs}
end
local function undo()
    for _, s in pairs(SECTIONS) do s[1].Parent = nil end
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.HubSquare = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
