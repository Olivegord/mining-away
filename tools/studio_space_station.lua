-- The sky station becomes a space station (owner, December 3, with a reference painting:
-- "space station is just some goofy ahh floating plots. lets make it look more spacey like
-- the image. the main ring in the image should house the plots (no stud texture and z
-- fighting anymore) on the outside. most of the ring will have a glassy floor because we
-- want there to be a place to put shops etc. then there is the second ring you fall through").
--
-- Stages, in shared Edit of DRONEREVOLUTION (run after tools/studio_sky_station.lua):
--   * Map.SkyStation (replaced, NoStuds): the main ring round a 24-radius hole: a glass floor
--     out to 108 (exact trapezoid panes, so no two see-through panes overlap) on white ribs,
--     a white outer wall 108..113 with a gate at every plot and a window band, a raised lip
--     with a mint edge round the hole; the eight plots on solid white platforms outside the
--     wall (their tops 0.1 under the chalk lines, nothing coplanar); the spine (the tower the
--     rings hang off, out between two plots, with its top block, antennas, a boom and the long
--     leg down); and the second ring 100 studs under the first, round the fall (walk-through).
--   * Map.RoundHub, Map.HubSquare, Map.PlotRing (replaced by copies): the pad and rim rings
--     go (the glass is the floor; HubPad stays as the invisible footprint), the stone paths
--     go (they lay flush with the old lawn), HubSquare and PlotRing marked NoStuds.
--   * Workspace.SpawnLocation (replaced by a copy): 8 x 8, out of the wider hole, at (0, 36).
--   * Archived (moved, nothing deleted) into ServerStorage.SpaceStationArchive: those five.
-- shared.SpaceStation = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py SpaceStation) and mirror with
-- tools/refresh_space_station.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
assert(map:FindFirstChild("SkyStation") and map.SkyStation:FindFirstChild("Lawn"), "Expected the lawn deck sky station")
assert(not storage:FindFirstChild("SpaceStationArchive"), "SpaceStationArchive already exists")

-- DigCube.STATION (src/DigCube.lua): keep in step.
local PAD_TOP = 700
local HOLE = 24
local GLASS_TOP, GLASS_THICK = 699.95, .6
local GLASS_R = 108
local WALL_R0, WALL_R1, WALL_Y0, WALL_Y1 = 108, 113, 690, 706
local PLOT_TOP, PLOT_THICK = 699.9, 4
local PLOT_R, PLOT_SIZE, PLOT_COUNT = 152, 80, 8
local GATE_HALF = math.rad(13)
local SPINE_A, SPINE_R = math.rad(202.5), 205
local RING2_Y, RING2_R0, RING2_R1 = 600, 32, 50

local WHITE = Color3.fromRGB(232, 235, 241)
local PANEL = Color3.fromRGB(206, 211, 222)
local SHADE = Color3.fromRGB(150, 156, 172)
local WINDOW = Color3.fromRGB(38, 48, 74)
local BLUE = Color3.fromRGB(64, 120, 220)
local AMBER = Color3.fromRGB(255, 176, 92)
local MINT = Color3.fromRGB(120, 232, 164)
local GLASS = Color3.fromRGB(196, 222, 242)
local METAL, SMOOTH, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

local report = {parts = 0, left = {}}

local function new(class, parent, name, size, cf, color, material)
    local p = Instance.new(class)
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
local function block(parent, name, size, cf, color, material) return new("Part", parent, name, size, cf, color, material) end
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function walkThrough(p) p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end

-- A ring of blocks round (0, y, 0) at `cy`, radii r0..r1, height h; skip(a) leaves gaps.
local function ring(parent, name, r0, r1, cy, h, color, material, n, skip, ox, oz)
    ox, oz = ox or 0, oz or 0
    local made = {}
    for i = 0, n - 1 do
        local a = (i + .5) / n * math.pi * 2
        if not (skip and skip(a)) then
            local mid = (r0 + r1) / 2
            local w = 2 * r1 * math.tan(math.pi / n) + .02
            table.insert(made, block(parent, name, Vector3.new(r1 - r0, h, w),
                CFrame.new(ox + math.cos(a) * mid, cy, oz + math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material))
        end
    end
    return made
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
        local up = Vector3.yAxis
        local c = u * ((u0 + u1) / 2) + Vector3.new(0, y, 0)
        dress(block(parent, name, Vector3.new(u1 - u0, thick, 2 * v0), CFrame.fromMatrix(c, u, up), Color3.new()))
        for _, side in ipairs({1, -1}) do
            local vy = v * side
            local r = u * u1 + vy * v0 + Vector3.new(0, y, 0)
            local center = r + vy * ((v1 - v0) / 2) - u * ((u1 - u0) / 2)
            dress(new("WedgePart", parent, name, Vector3.new(thick, v1 - v0, u1 - u0),
                CFrame.fromMatrix(center, vy:Cross(u), vy, u), Color3.new(), SMOOTH))
        end
    end
end

local function spoke(k) return k * math.pi * 2 / PLOT_COUNT end
local function nearSpoke(a, half)
    for k = 0, PLOT_COUNT - 1 do
        local d = math.abs((a - spoke(k) + math.pi) % (math.pi * 2) - math.pi)
        if d < half then return true end
    end
    return false
end

-- Map.SkyStation ---------------------------------------------------------------------------
local station = Instance.new("Folder"); station.Name = "SkyStation"
station:SetAttribute("NoStuds", true)
station:SetAttribute("Reason", "Space station, December 3: a main ring with the plots outside, a spine, a second ring to fall through")

-- The main ring: glass floor on ribs, the hole's lip, the outer wall with gates.
local main = model(station, "MainRing")
local glass = model(main, "GlassFloor")
slab(glass, "Glass", HOLE, GLASS_R, GLASS_TOP, GLASS_THICK, 48, function(p)
    p.Color = GLASS; p.Material = Enum.Material.Glass; p.Transparency = .5; p.Reflectance = .08; p.CastShadow = false
end)
local ribs = model(main, "Ribs")
for i = 0, 15 do
    local a = (i + .5) / 16 * math.pi * 2
    local mid, len = (HOLE + GLASS_R) / 2, GLASS_R - HOLE
    block(ribs, "Rib", Vector3.new(len, 2.4, 1.6),
        CFrame.new(math.cos(a) * mid, GLASS_TOP - GLASS_THICK - 1.2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), WHITE, METAL)
end
ring(ribs, "Hoop", 64, 66, GLASS_TOP - GLASS_THICK - 1.2, 2.4, WHITE, METAL, 48)
local lip = model(main, "HoleLip")
ring(lip, "Lip", HOLE - 2.5, HOLE + .5, GLASS_TOP + .3 - 2, 4, WHITE, METAL, 40)
for _, p in ipairs(ring(lip, "Edge", HOLE - 2.7, HOLE - 2.4, GLASS_TOP + .3 - .5, .5, MINT, NEON, 40)) do walkThrough(p) end
ring(lip, "Collar", HOLE - 2.5, HOLE + 3, GLASS_TOP - GLASS_THICK - 4, 6, SHADE, METAL, 40)
local wall = model(main, "OuterWall")
local gate = function(a) return nearSpoke(a, GATE_HALF) end
ring(wall, "Wall", WALL_R0, WALL_R1, (WALL_Y0 + WALL_Y1) / 2, WALL_Y1 - WALL_Y0, WHITE, METAL, 96, gate)
ring(wall, "Windows", WALL_R1 - .2, WALL_R1 + .3, 701, 3, WINDOW, Enum.Material.Glass, 96, function(a) return nearSpoke(a, GATE_HALF + .02) end)
ring(wall, "Seam", WALL_R1 - .2, WALL_R1 + .25, 694, .6, SHADE, METAL, 96, gate)
ring(wall, "Cap", WALL_R0 - .4, WALL_R1 + .4, WALL_Y1 + .3, .6, PANEL, METAL, 96, gate)
-- under the gates: the wall's lower half, a threshold you walk over
ring(wall, "GateSill", WALL_R0, WALL_R1, (WALL_Y0 + PLOT_TOP - 1.2) / 2, PLOT_TOP - 1.2 - WALL_Y0, WHITE, METAL, 96,
    function(a) return not gate(a) end)
ring(wall, "Threshold", WALL_R0 - .5, WALL_R1 - .1, PLOT_TOP - .05 - .6, 1.2, PANEL, METAL, 96, function(a) return not gate(a) end)
-- blue panels on the wall's outside between some gates (the reference's markings)
for k = 0, PLOT_COUNT - 1 do
    if k % 2 == 0 then
        local a = spoke(k) + math.pi / PLOT_COUNT
        block(wall, "Marking", Vector3.new(.3, 4, 9), CFrame.new(math.cos(a) * (WALL_R1 + .3), 697, math.sin(a) * (WALL_R1 + .3)) * CFrame.Angles(0, -a, 0), BLUE)
    end
end

-- The plots on the outside: solid platforms, a frame under each back to the wall.
local plots = model(station, "PlotDecks")
for k = 0, PLOT_COUNT - 1 do
    local th = spoke(k)
    local u = Vector3.new(math.cos(th), 0, math.sin(th))
    local turn = CFrame.Angles(0, -th, 0)
    block(plots, "PlotDeck", Vector3.new(PLOT_SIZE, PLOT_THICK, PLOT_SIZE),
        CFrame.new(u * PLOT_R + Vector3.new(0, PLOT_TOP - PLOT_THICK / 2, 0)) * turn, PANEL)
    block(plots, "PlotUnder", Vector3.new(PLOT_SIZE - 6, 3, PLOT_SIZE - 6),
        CFrame.new(u * PLOT_R + Vector3.new(0, PLOT_TOP - PLOT_THICK - 1.5, 0)) * turn, SHADE, METAL)
    for _, side in ipairs({-1, 1}) do
        local v = Vector3.new(-math.sin(th), 0, math.cos(th)) * side * (PLOT_SIZE / 2 - 8)
        local len = PLOT_R - WALL_R1
        block(plots, "Strut", Vector3.new(len, 3, 3), CFrame.new(u * (WALL_R1 + len / 2) + v + Vector3.new(0, PLOT_TOP - PLOT_THICK - 3, 0)) * turn, WHITE, METAL)
    end
    -- a pair of small amber lights on the outer corners
    for _, side in ipairs({-1, 1}) do
        local v = Vector3.new(-math.sin(th), 0, math.cos(th)) * side * (PLOT_SIZE / 2 - 1)
        walkThrough(block(plots, "Light", Vector3.new(1, 1, 1), CFrame.new(u * (PLOT_R + PLOT_SIZE / 2 - 1) + v + Vector3.new(0, PLOT_TOP - PLOT_THICK - .5, 0)), AMBER, NEON))
    end
end

-- The spine: out between two plots, the rings' arms reach it.
local spine = model(station, "Spine")
local su = Vector3.new(math.cos(SPINE_A), 0, math.sin(SPINE_A))
local sv = Vector3.new(-math.sin(SPINE_A), 0, math.cos(SPINE_A))
local sturn = CFrame.Angles(0, -SPINE_A, 0)
local function at(r, y, side) return CFrame.new(su * r + sv * (side or 0) + Vector3.new(0, y, 0)) * sturn end
block(spine, "Tower", Vector3.new(30, 340, 30), at(SPINE_R, 690), WHITE, METAL)
block(spine, "TowerFace", Vector3.new(1, 320, 18), at(SPINE_R - 15.2, 690), PANEL, METAL)
for i = 0, 5 do
    walkThrough(block(spine, "WindowStrip", Vector3.new(.4, 26, 3), at(SPINE_R - 15.6, 560 + i * 48, i % 2 == 0 and -5 or 5), WINDOW, Enum.Material.Glass))
end
block(spine, "Marking", Vector3.new(.4, 8, 12), at(SPINE_R - 15.6, 760), BLUE)
block(spine, "Head", Vector3.new(56, 40, 42), at(SPINE_R + 8, 880), WHITE, METAL)
block(spine, "HeadTop", Vector3.new(30, 18, 30), at(SPINE_R + 4, 909), PANEL, METAL)
block(spine, "HeadWindows", Vector3.new(.4, 4, 36), at(SPINE_R - 20.2, 884), WINDOW, Enum.Material.Glass)
block(spine, "Boom", Vector3.new(80, 6, 8), at(SPINE_R + 60, 846), WHITE, METAL)
block(spine, "BoomEnd", Vector3.new(10, 10, 12), at(SPINE_R + 100, 846), PANEL, METAL)
for i, h in ipairs({70, 46, 58, 34}) do
    local side = (i - 2.5) * 7
    local p = new("Part", spine, "Antenna", Vector3.new(h, .6, .6), at(SPINE_R + (i % 2 == 0 and 8 or -2), 918 + h / 2, side) * CFrame.Angles(0, 0, math.pi / 2), SHADE, METAL)
    p.Shape = Enum.PartType.Cylinder
end
for i = 0, 3 do
    walkThrough(block(spine, "Light", Vector3.new(1.4, 1.4, 1.4), at(SPINE_R + 26, 870 + i * 12, 21.5), AMBER, NEON))
end
-- the long leg, down and a little in, with lights at its foot
block(spine, "Leg", Vector3.new(18, 200, 18), at(SPINE_R - 6, 420), WHITE, METAL)
block(spine, "LegFace", Vector3.new(.6, 190, 8), at(SPINE_R - 15.3, 420), PANEL, METAL)
block(spine, "Knee", Vector3.new(26, 14, 24), at(SPINE_R - 3, 520), PANEL, METAL)
block(spine, "Foot", Vector3.new(12, 40, 12), at(SPINE_R - 10, 300), WHITE, METAL)
block(spine, "FootPlate", Vector3.new(20, 4, 10), at(SPINE_R - 18, 282), PANEL, METAL)
for _, side in ipairs({-4, 4}) do
    walkThrough(block(spine, "FootLight", Vector3.new(1.6, 1.6, 1.6), at(SPINE_R - 16, 279, side), Color3.fromRGB(236, 242, 255), NEON))
end
-- the main ring's arm to the spine
local armLen = SPINE_R - 15 - WALL_R1
block(spine, "MainArm", Vector3.new(armLen + 2, 12, 5), at(WALL_R1 + armLen / 2, 693), WHITE, METAL)
block(spine, "MainArmBrace", Vector3.new(armLen * .6, 4, 4), at(SPINE_R - 15 - armLen * .3, 683), PANEL, METAL)

-- The second ring, the one you fall through (walk-through, so nobody lands on it).
local ring2 = model(station, "FallRing")
for _, p in ipairs(ring(ring2, "Band", RING2_R0, RING2_R1, RING2_Y, 10, WHITE, METAL, 48)) do walkThrough(p) end
for _, p in ipairs(ring(ring2, "Windows", RING2_R1 - .2, RING2_R1 + .3, RING2_Y + 1, 2.4, WINDOW, Enum.Material.Glass, 48)) do walkThrough(p) end
for _, p in ipairs(ring(ring2, "Glow", RING2_R0 - .5, RING2_R0, RING2_Y, 1.2, MINT, NEON, 48)) do walkThrough(p) end
for _, p in ipairs(ring(ring2, "Rim", RING2_R0 - .3, RING2_R1 + .3, RING2_Y + 5.2, .5, PANEL, METAL, 48)) do walkThrough(p) end
local arm2 = SPINE_R - 15 - RING2_R1
walkThrough(block(ring2, "Arm", Vector3.new(arm2 + 2, 7, 5), at(RING2_R1 + arm2 / 2, RING2_Y), WHITE, METAL))

for _, d in ipairs(station:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

-- Copies of the hub roots that change -------------------------------------------------------
local handles, moves, copies = {}, {}, {}
local function take(root, parent, edit)
    table.insert(handles, {root, root.Parent})
    table.insert(moves, {path = root:GetFullName(), class = root.ClassName, descendants = #root:GetDescendants(),
        to = "ServerStorage.SpaceStationArchive"})
    local copy = root:Clone()
    edit(copy)
    table.insert(copies, {copy, parent, root.Name})
end
take(map.SkyStation, map, function(c) c:Destroy() end) -- (archived only; the new one replaces it)
copies[#copies] = nil
take(map.RoundHub, map, function(c)
    for _, name in ipairs({"PadRing", "RimRing"}) do local x = c:FindFirstChild(name); if x then x:Destroy(); table.insert(report.left, "RoundHub." .. name) end end
    c:SetAttribute("NoStuds", true)
end)
take(map.HubSquare, map, function(c)
    for _, x in ipairs(c:GetChildren()) do if x.Name == "Path" then x:Destroy() end end
    c:SetAttribute("NoStuds", true)
end)
take(map.PlotRing, map, function(c)
    for _, plot in ipairs(c:GetChildren()) do local x = plot:FindFirstChild("Path"); if x then x:Destroy() end end
    c:SetAttribute("NoStuds", true)
end)
take(workspace.SpawnLocation, workspace, function(c)
    c.Size = Vector3.new(8, 1, 8)
    c.CFrame = CFrame.lookAt(Vector3.new(0, PAD_TOP + .5, 36), Vector3.new(0, PAD_TOP + .5, 80))
end)
-- Anything left over the hole would hang in the air.
for _, c in ipairs(copies) do
    for _, d in ipairs(c[1]:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 1 and d.CanCollide and Vector2.new(d.Position.X, d.Position.Z).Magnitude < HOLE - 3 then
            table.insert(report.left, "over the hole: " .. d:GetFullName())
        end
    end
end

-- Archive ------------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "SpaceStationArchive"
archive:SetAttribute("Reason", "Space station, December 3: the lawn deck station, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    station = encode(serialize:SerializeInstancesAsync({station})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}
for _, c in ipairs(copies) do snapshot["copy_" .. c[3]] = encode(serialize:SerializeInstancesAsync({c[1]})) end

local function apply()
    assert(not station.Parent, "Already installed")
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Space station: main ring, spine, fall ring")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    for _, c in ipairs(copies) do c[1].Parent = c[2] end
    station.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), copies = #copies, station = #station:GetDescendants()}
end
local function undo()
    station.Parent = nil
    for _, c in ipairs(copies) do c[1].Parent = nil end
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.SpaceStation = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
