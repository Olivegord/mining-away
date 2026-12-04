-- The station reads as a ship (owner, December 3, with the painted reference: "remodel the
-- space station. currently it is a roblox hub with rings. it needs to read more like a flying
-- ship!"; "no guns ... do keep the antenna"; then, of a first pass with the body outside the
-- ring and tall over it: "the proportions are VERY VERY OFF ... the ring is sticking out. the
-- body should be firmly WITHIN the ring. this means plots can be assymettrical to make way").
--
-- The painting's proportions, with the main ring as the measure (it is 408 across here): the
-- body is a slab about a fifth of that wide; only the bridge stands over the ring (a third of
-- a ring width); the fat hull hangs under it for more than half a ring width, past a second,
-- smaller ring; then it steps in to a long thin tail with lit thrusters at its foot.
--
-- So: the hull (80 wide, 124..212 out, 470..790 up; the deck is at 700) stands IN the ring's
-- band at 218.25 degrees. The plots make way: the west plot (180, the test plot) stays, the
-- other seven turn round the ring to 40.5 degrees apart, which leaves a 76.5 degree bay for
-- the hull. The wall's gates follow the plots, and one more opens on the hull's hangar.
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_ring.lua):
--   * Map.SkyStation (replaced by a copy): Spine rebuilt as the ship; MainRing.OuterWall,
--     MainRing.OuterDeck and PlotDecks rebuilt for the new plot angles (the deck no longer
--     notched); MainRing gains RingHull (a deep outer band, 198..204, top .1 under the deck)
--     and UnderRibs; FallRing comes down 40 to y 560 and loses its long arm; new LowerRing
--     (walk-through, 112..126, it meets the hull) and Shuttles (walk-through). The glass, the
--     inner deck, the hole and its lip are as they were.
--   * Map.PlotRing (replaced by a copy): seven plots turned about the middle, parts and the
--     Vector3 attributes (Center, SignSpot, StorageSpot) alike; AngleDegrees updated.
--   * Archived (moved, nothing deleted) into ServerStorage.StationShipArchive: both old roots.
-- shared.StationShip = {snapshot, apply, undo, preview, report}; export the snapshot sections
-- into <section>.b64 (tools/studio_snapshot_export.py StationShip) and mirror with
-- tools/refresh_station_ship.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
local plotRing = map.PlotRing
assert(station.MainRing:FindFirstChild("OuterDeck"), "Expected the station with the outer deck")
assert(not station.MainRing:FindFirstChild("RingHull"), "The ship is already in")
assert(not storage:FindFirstChild("StationShipArchive"), "StationShipArchive already exists")

local SHIP_DEG = 218.25
local SPINE_A = math.rad(SHIP_DEG)
local TURN = {[0] = 18, [45] = 58.5, [90] = 99, [135] = 139.5, [180] = 180, [225] = 256.5, [270] = 297, [315] = 337.5}
local DECK_R, DECK_TOP = 198, 699.8
local PLOT_TOP, PLOT_THICK, PLOT_R, PLOT_SIZE = 699.9, 4, 152, 80
local WALL_R0, WALL_R1, WALL_Y0, WALL_Y1 = 108, 113, 690, 706
local GATE_HALF = math.rad(13)
local F, B, W = 124, 212, 80 -- the hull: front and back (out from the middle), width
local N = 64

local WHITE = Color3.fromRGB(232, 235, 241)
local PANEL = Color3.fromRGB(206, 211, 222)
local DECK = Color3.fromRGB(214, 218, 226)
local SHADE = Color3.fromRGB(150, 156, 172)
local DARK = Color3.fromRGB(96, 102, 120)
local WINDOW = Color3.fromRGB(38, 48, 74)
local BLUE = Color3.fromRGB(64, 120, 220)
local AMBER = Color3.fromRGB(255, 176, 92)
local MINT = Color3.fromRGB(120, 232, 164)
local FLAME = Color3.fromRGB(226, 240, 255)
local METAL, SMOOTH, NEON, GLASS = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass

local report = {parts = 0, plots = {}}

local function new(class, parent, name, size, cf, color, material)
    local p = Instance.new(class)
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function ghost(p) p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
local function glow(p) p.CastShadow = false; return ghost(p) end

-- The ship's own frame: su out from the ring's middle, sv along the ring, y up.
local su = Vector3.new(math.cos(SPINE_A), 0, math.sin(SPINE_A))
local sv = Vector3.new(-math.sin(SPINE_A), 0, math.cos(SPINE_A))
local UP = Vector3.yAxis
local turn = CFrame.Angles(0, -SPINE_A, 0)
local function pos(r, y, side) return su * r + sv * (side or 0) + Vector3.new(0, y, 0) end
-- A block from r0 to r1 out, y0 to y1 up, `width` along the ring, centred `side` off the axis.
local function box(parent, name, r0, r1, y0, y1, width, side, color, material)
    return new("Part", parent, name, Vector3.new(r1 - r0, y1 - y0, width), CFrame.new(pos((r0 + r1) / 2, (y0 + y1) / 2, side)) * turn, color, material)
end
-- A wedge: full on the face that looks along -yDir, tall on the face that looks along zDir.
local function wedge(parent, name, at, yDir, zDir, size, color, material)
    return new("WedgePart", parent, name, size, CFrame.fromMatrix(at, yDir:Cross(zDir), yDir, zDir), color, material)
end
-- A cylinder standing up, from y0 to y1.
local function post(parent, name, r, side, y0, y1, dia, color, material)
    local p = new("Part", parent, name, Vector3.new(y1 - y0, dia, dia), CFrame.new(pos(r, (y0 + y1) / 2, side)) * turn * CFrame.Angles(0, 0, math.pi / 2), color, material)
    p.Shape = Enum.PartType.Cylinder
    return p
end
-- A ring of blocks round the middle.
local function ring(parent, name, r0, r1, y0, y1, color, material, n, skip)
    local made = {}
    for i = 0, n - 1 do
        local a = (i + .5) / n * math.pi * 2
        if not (skip and skip(a, i)) then
            local mid = (r0 + r1) / 2
            local w = 2 * r1 * math.tan(math.pi / n) + .02
            table.insert(made, new("Part", parent, name, Vector3.new(r1 - r0, y1 - y0, w),
                CFrame.new(math.cos(a) * mid, (y0 + y1) / 2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material))
        end
    end
    return made
end
-- One trapezoid slice of an annulus: a block and two wedges, no overlaps.
local function slice(parent, name, i, n, r0, r1, top, thick, color, material)
    local h = math.pi / n
    local u0, u1, v0, v1 = r0 * math.cos(h), r1 * math.cos(h), r0 * math.sin(h), r1 * math.sin(h)
    local y = top - thick / 2
    local a = (i + .5) / n * math.pi * 2
    local u = Vector3.new(math.cos(a), 0, math.sin(a))
    local v = Vector3.new(-math.sin(a), 0, math.cos(a))
    new("Part", parent, name, Vector3.new(u1 - u0, thick, 2 * v0), CFrame.fromMatrix(u * ((u0 + u1) / 2) + Vector3.new(0, y, 0), u, UP), color, material)
    for _, side in ipairs({1, -1}) do
        local vy = v * side
        local r = u * u1 + vy * v0 + Vector3.new(0, y, 0)
        local center = r + vy * ((v1 - v0) / 2) - u * ((u1 - u0) / 2)
        new("WedgePart", parent, name, Vector3.new(thick, v1 - v0, u1 - u0), CFrame.fromMatrix(center, vy:Cross(u), vy, u), color, material)
    end
end
local function apart(a, b) return math.abs((a - b + math.pi) % (math.pi * 2) - math.pi) end

-- The plots turn round the ring to open the bay ------------------------------------------------
local ringCopy = plotRing:Clone()
local plotAngles = {}
local function spin(inst, r)
    if inst:IsA("Model") then inst:PivotTo(r * inst:GetPivot()); return end
    if inst:IsA("BasePart") then inst.CFrame = r * inst.CFrame end
    for _, c in ipairs(inst:GetChildren()) do spin(c, r) end
end
for _, plot in ipairs(ringCopy:GetChildren()) do
    local old = plot:GetAttribute("AngleDegrees")
    if type(old) == "number" then
        local to = assert(TURN[old], "Unexpected plot angle " .. tostring(old))
        table.insert(plotAngles, math.rad(to))
        if to ~= old then
            local r = CFrame.Angles(0, -math.rad(to - old), 0)
            for _, c in ipairs(plot:GetChildren()) do spin(c, r) end
            for _, holder in ipairs({plot, unpack(plot:GetDescendants())}) do
                for k, v in pairs(holder:GetAttributes()) do
                    if typeof(v) == "Vector3" then holder:SetAttribute(k, r * v) end
                end
            end
            plot:SetAttribute("AngleDegrees", to)
        end
        table.insert(report.plots, plot.Name .. " " .. old .. " -> " .. to)
    end
end
assert(#plotAngles == 8, "Expected eight plots, found " .. #plotAngles)
table.sort(plotAngles)
local function nearPlot(a, half)
    for _, th in ipairs(plotAngles) do if apart(a, th) < half then return true end end
    return false
end
-- the middles of the lanes between neighbours (not the bay)
local lanes = {}
for i, th in ipairs(plotAngles) do
    local nxt = plotAngles[i % #plotAngles + 1]
    local gap = (nxt - th) % (math.pi * 2)
    if gap < math.rad(60) then table.insert(lanes, th + gap / 2) end
end

local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 3: a ship. The hull stands in the main ring's band; the plots make way for it")

-- The wall, the plot decks and the outer deck, for the new angles -----------------------------
copy.MainRing.OuterWall:Destroy()
local wall = model(copy.MainRing, "OuterWall")
local gate = function(a) return nearPlot(a, GATE_HALF) or apart(a, SPINE_A) < math.rad(12) end
ring(wall, "Wall", WALL_R0, WALL_R1, WALL_Y0, WALL_Y1, WHITE, METAL, 96, gate)
ring(wall, "Windows", WALL_R1 - .2, WALL_R1 + .3, 699.5, 702.5, WINDOW, GLASS, 96, function(a) return nearPlot(a, GATE_HALF + .02) or apart(a, SPINE_A) < math.rad(12.5) end)
ring(wall, "Seam", WALL_R1 - .2, WALL_R1 + .25, 693.7, 694.3, SHADE, METAL, 96, gate)
ring(wall, "Cap", WALL_R0 - .4, WALL_R1 + .4, WALL_Y1, WALL_Y1 + .6, PANEL, METAL, 96, gate)
ring(wall, "GateSill", WALL_R0, WALL_R1, WALL_Y0, PLOT_TOP - 1.2, WHITE, METAL, 96, function(a) return not gate(a) end)
ring(wall, "Threshold", WALL_R0 - .5, WALL_R1 - .1, PLOT_TOP - 1.25, PLOT_TOP - .05, PANEL, METAL, 96, function(a) return not gate(a) end)
for i, a in ipairs(lanes) do
    if i % 2 == 1 then
        new("Part", wall, "Marking", Vector3.new(.3, 4, 9), CFrame.new(math.cos(a) * (WALL_R1 + .3), 697, math.sin(a) * (WALL_R1 + .3)) * CFrame.Angles(0, -a, 0), BLUE)
    end
end

copy.PlotDecks:Destroy()
local decks = model(copy, "PlotDecks")
for _, th in ipairs(plotAngles) do
    local u = Vector3.new(math.cos(th), 0, math.sin(th))
    local v = Vector3.new(-math.sin(th), 0, math.cos(th))
    local t = CFrame.Angles(0, -th, 0)
    new("Part", decks, "PlotDeck", Vector3.new(PLOT_SIZE, PLOT_THICK, PLOT_SIZE), CFrame.new(u * PLOT_R + Vector3.new(0, PLOT_TOP - PLOT_THICK / 2, 0)) * t, PANEL)
    new("Part", decks, "PlotUnder", Vector3.new(PLOT_SIZE - 6, 3, PLOT_SIZE - 6), CFrame.new(u * PLOT_R + Vector3.new(0, PLOT_TOP - PLOT_THICK - 1.5, 0)) * t, SHADE, METAL)
    for _, side in ipairs({-1, 1}) do
        local len = PLOT_R - WALL_R1
        new("Part", decks, "Strut", Vector3.new(len, 3, 3), CFrame.new(u * (WALL_R1 + len / 2) + v * side * (PLOT_SIZE / 2 - 8) + Vector3.new(0, PLOT_TOP - PLOT_THICK - 3, 0)) * t, WHITE, METAL)
    end
end

copy.MainRing.OuterDeck:Destroy()
local outer = model(copy.MainRing, "OuterDeck")
for i = 0, N - 1 do slice(outer, "Deck", i, N, WALL_R1, DECK_R, DECK_TOP, 4, DECK, SMOOTH) end

-- The main ring becomes a ring: a deep outer band, ribs under the lanes ------------------------
local band = model(copy.MainRing, "RingHull")
ring(band, "Band", DECK_R, DECK_R + 6, 672, DECK_TOP - .1, WHITE, METAL, N)
ring(band, "Windows", DECK_R + 5.8, DECK_R + 6.3, 686, 690, WINDOW, GLASS, N)
ring(band, "Seam", DECK_R + 5.8, DECK_R + 6.25, 678, 678.8, SHADE, METAL, N)
ring(band, "Keel", DECK_R - 10, DECK_R + 2, 664, 672, PANEL, METAL, N)
ring(band, "KeelEdge", DECK_R - 16, DECK_R - 10, 668, DECK_TOP - 4.1, SHADE, METAL, N)
for i = 0, N - 1 do
    local a = (i + .5) / N * math.pi * 2
    if apart(a, SPINE_A) > math.rad(16) then
        local at = CFrame.new(math.cos(a) * (DECK_R + 6.2), 0, math.sin(a) * (DECK_R + 6.2)) * CFrame.Angles(0, -a, 0)
        if i % 4 == 0 then new("Part", band, "Rib", Vector3.new(1.2, 27, 1.6), at + Vector3.new(0, 685.8, 0), PANEL, METAL) end
        if i % 16 == 6 then
            ghost(new("Part", band, "Marking", Vector3.new(.5, 9, 14), at + Vector3.new(0, 692, 0), BLUE))
            ghost(new("Part", band, "MarkingDot", Vector3.new(.7, 3, 4), at + Vector3.new(0, 692, 0), AMBER))
        end
        if i % 8 == 2 then glow(new("Part", band, "Light", Vector3.new(1, 1.2, 1.2), at + Vector3.new(0, 681.5, 0), AMBER, NEON)) end
    end
end
local ribs = model(copy.MainRing, "UnderRibs")
for _, a in ipairs(lanes) do
    new("Part", ribs, "Rib", Vector3.new(DECK_R - 16 - 112, 9, 6),
        CFrame.new(math.cos(a) * (112 + DECK_R - 16) / 2, DECK_TOP - 4 - 4.6, math.sin(a) * (112 + DECK_R - 16) / 2) * CFrame.Angles(0, -a, 0), SHADE, METAL)
end

-- The hull --------------------------------------------------------------------------------------
copy.Spine:Destroy()
local ship = model(copy, "Spine")
local MID = (F + B) / 2

-- the slab: a third of it over the deck, the rest hanging under the ring
box(ship, "Hull", F, B, 470, 790, W, 0, WHITE, METAL)
-- the ring is clamped through it
box(ship, "RingCollar", F - 3, B + 4, 666, DECK_TOP - .1, W + 8, 0, SHADE, METAL)
box(ship, "RingCollarLip", F - 4, B + 5, 660, 666, W + 4, 0, PANEL, METAL)
for _, s in ipairs({-1, 1}) do
    box(ship, "SidePlate", F + 10, B - 10, 716, 776, 5, s * (W / 2 + 2.5), PANEL, METAL)
    box(ship, "SidePlate", F + 10, B - 10, 500, 650, 5, s * (W / 2 + 2.5), PANEL, METAL)
    box(ship, "SidePlateLow", F + 20, B - 20, 520, 600, 4, s * (W / 2 + 7), SHADE, METAL)
    for i = 0, 1 do ghost(box(ship, "SideWindows", F + 16, B - 16, 742 + i * 16, 746 + i * 16, .5, s * (W / 2 + 5.2), WINDOW, GLASS)) end
    for i = 0, 1 do ghost(box(ship, "SideWindows", F + 16, B - 30, 616 + i * 16, 620 + i * 16, .5, s * (W / 2 + 5.2), WINDOW, GLASS)) end
    -- shoulders in to the bridge's neck
    wedge(ship, "Shoulder", pos(MID, 797, s * (W / 2 - 5)), UP, sv * -s, Vector3.new(B - F, 14, 10), WHITE, METAL)
    -- and the waist in to the tail
    wedge(ship, "Waist", pos(MID, 455, s * 31), -UP, sv * -s, Vector3.new(B - F - 24, 30, 18), WHITE, METAL)
end
ghost(box(ship, "Marking", F + 30, F + 46, 756, 766, .5, W / 2 + 5.2, BLUE))
ghost(box(ship, "Marking", B - 44, B - 24, 560, 572, .5, -(W / 2 + 9.2), BLUE))
box(ship, "WaistCore", F + 12, B - 12, 440, 470, 44, 0, WHITE, METAL)
wedge(ship, "WaistFront", pos(F + 6, 455, 0), -UP, su, Vector3.new(W, 30, 12), WHITE, METAL)
wedge(ship, "WaistBack", pos(B - 6, 455, 0), -UP, -su, Vector3.new(W, 30, 12), WHITE, METAL)

-- the face over the deck: windows, the mark, the hangar mouth behind its gate in the wall
box(ship, "Trench", F - .6, F, 728, 786, 30, 0, PANEL, METAL)
for i = 0, 2 do
    ghost(box(ship, "WindowStrip", F - .9, F - .5, 733 + i * 18, 746 + i * 18, 3, i % 2 == 0 and -7 or 7, WINDOW, GLASS))
    ghost(box(ship, "WindowDash", F - .9, F - .5, 737 + i * 18, 741 + i * 18, 6, i % 2 == 0 and 8 or -8, WINDOW, GLASS))
end
box(ship, "Seam", F - .5, F, 723, 724.2, W + .4, 0, SHADE, METAL)
for _, s in ipairs({-1, 1}) do box(ship, "Buttress", F - 3, F, 724, 790, 5, s * 26, PANEL, METAL) end
ghost(box(ship, "Marking", F - .5, F, 762, 772, 9, 34, BLUE))
ghost(box(ship, "MarkingDot", F - .8, F - .4, 765.5, 768.5, 4, 34, AMBER))
box(ship, "HangarFrame", F - 4, F, DECK_TOP, 718, 4, -21, PANEL, METAL)
box(ship, "HangarFrame", F - 4, F, DECK_TOP, 718, 4, 21, PANEL, METAL)
box(ship, "HangarLintel", F - 6, F, 718, 723, 50, 0, PANEL, METAL)
ghost(box(ship, "HangarMouth", F - .5, F, DECK_TOP, 718, 38, 0, WINDOW, GLASS))
glow(box(ship, "HangarLight", F - .8, F - .4, 715.8, 716.8, 34, 0, MINT, NEON))
for _, s in ipairs({-1, 1}) do glow(box(ship, "Light", F - 5, F - 4, 719, 720.4, 1.4, s * 21, AMBER, NEON)) end
-- the face under the deck, seen from the fall and the ground
box(ship, "LowerFace", F - .6, F, 486, 652, 28, 0, PANEL, METAL)
for i = 0, 4 do ghost(box(ship, "WindowStrip", F - .9, F - .5, 494 + i * 32, 512 + i * 32, 3, i % 2 == 0 and 6 or -6, WINDOW, GLASS)) end
box(ship, "Seam", F - .5, F, 590, 591.2, W + .4, 0, SHADE, METAL)

-- the bridge: a neck, the head, the prow in over the ring, the cabin, the antennae
box(ship, "Neck", F + 6, B - 6, 790, 802, 62, 0, PANEL, METAL)
box(ship, "Head", F - 10, B + 4, 800, 832, 88, 0, WHITE, METAL)
box(ship, "HeadBrow", F - 14, F - 6, 816, 836, 92, 0, PANEL, METAL)
ghost(box(ship, "BridgeWindows", F - 14.5, F - 14, 822, 828, 80, 0, WINDOW, GLASS))
for _, s in ipairs({-1, 1}) do ghost(box(ship, "HeadWindows", F, B - 14, 814, 818, .5, s * 44.2, WINDOW, GLASS)) end
box(ship, "Prow", 62, F - 10, 806, 818, 46, 0, WHITE, METAL)
wedge(ship, "ProwUnder", pos(92, 798, 0), -UP, su, Vector3.new(38, 16, 44), PANEL, METAL)
box(ship, "ProwTip", 52, 62, 808.5, 816, 34, 0, PANEL, METAL)
ghost(box(ship, "ProwWindows", 51.5, 52, 811, 814, 28, 0, WINDOW, GLASS))
for _, s in ipairs({-1, 1}) do
    box(ship, "ProwRail", 66, F - 10, 818, 820, 3, s * 21, PANEL, METAL)
    glow(box(ship, "Light", 53, 54.4, 816, 817.4, 1.4, s * 15, AMBER, NEON))
end
ghost(box(ship, "Marking", 76, 94, 818, 818.4, 22, 0, BLUE))
box(ship, "Cabin", 152, 204, 832, 848, 52, 0, PANEL, METAL)
wedge(ship, "CabinFront", pos(145, 840, 0), UP, su, Vector3.new(52, 16, 14), PANEL, METAL)
ghost(box(ship, "CabinWindows", 151.4, 204.4, 838, 842, 52.6, 0, WINDOW, GLASS))
box(ship, "CabinTop", 164, 194, 848, 856, 28, 0, WHITE, METAL)
for i, a in ipairs({{172, -8, 72}, {184, 6, 50}, {178, -1, 60}, {190, 10, 36}, {168, 9, 26}}) do
    post(ship, "Antenna", a[1], a[2], 856, 856 + a[3], i == 1 and .9 or .6, SHADE, METAL)
end
post(ship, "Antenna", 66, -14, 818, 846, .6, SHADE, METAL)
post(ship, "Antenna", 74, 12, 818, 836, .5, SHADE, METAL)
glow(box(ship, "Beacon", 171.3, 172.7, 928, 929.4, 1.4, -8, AMBER, NEON))
for i = 0, 2 do glow(box(ship, "Light", B + 4, B + 5.2, 806 + i * 8, 807.4 + i * 8, 1.4, 40, AMBER, NEON)) end

-- down the back: a dorsal block, the flat wing, two engine pods
box(ship, "Dorsal", B, B + 18, 560, 770, 54, 0, WHITE, METAL)
wedge(ship, "DorsalTop", pos(B + 9, 780, 0), UP, -su, Vector3.new(54, 20, 18), WHITE, METAL)
wedge(ship, "DorsalFoot", pos(B + 9, 545, 0), -UP, -su, Vector3.new(54, 30, 18), WHITE, METAL)
box(ship, "BackPlate", B + 18, B + 20.5, 600, 716, 34, 0, PANEL, METAL)
box(ship, "Wing", B + 10, B + 112, 734, 740, 32, 0, WHITE, METAL)
wedge(ship, "WingRoot", pos(B + 40, 725, 0), -UP, -su, Vector3.new(20, 18, 44), PANEL, METAL)
box(ship, "WingPod", B + 104, B + 120, 730, 744, 42, 0, PANEL, METAL)
ghost(box(ship, "Marking", B + 56, B + 78, 740, 740.4, 20, 0, BLUE))
post(ship, "Antenna", B + 114, -13, 744, 786, .6, SHADE, METAL)
post(ship, "Antenna", B + 108, 11, 744, 770, .5, SHADE, METAL)
glow(box(ship, "Light", B + 120, B + 121.2, 736, 737.4, 1.4, 19, AMBER, NEON))
for _, s in ipairs({-1, 1}) do
    box(ship, "EnginePod", B, B + 24, 500, 596, 22, s * 29, PANEL, METAL)
    wedge(ship, "EngineCowl", pos(B + 12, 608, s * 29), UP, -su, Vector3.new(22, 24, 24), PANEL, METAL)
    box(ship, "EngineBand", B - .4, B + 24.4, 530, 536, 22.8, s * 29, BLUE)
    post(ship, "EngineCollar", B + 12, s * 29, 490, 500, 20, DARK, METAL)
    post(ship, "EngineBell", B + 12, s * 29, 480, 490, 17, SHADE, METAL)
    glow(post(ship, "EngineGlow", B + 12, s * 29, 478.6, 480.2, 13, FLAME, NEON))
    local f = glow(post(ship, "EngineFlame", B + 12, s * 29, 448, 479, 9, FLAME, NEON)); f.Transparency = .72
    local l = Instance.new("PointLight"); l.Color = FLAME; l.Range = 46; l.Brightness = 1.6; l.Shadows = false; l.Parent = f
end

-- the tail: long and thin, steps in at a knee, a foot with its thrusters lit
box(ship, "Tail", 148, 188, 345, 440, 44, 0, WHITE, METAL)
box(ship, "TailFace", 147.4, 148, 356, 430, 14, 0, PANEL, METAL)
for i = 0, 1 do ghost(box(ship, "WindowStrip", 147.1, 147.5, 364 + i * 34, 382 + i * 34, 2.4, i % 2 == 0 and -3 or 3, WINDOW, GLASS)) end
ghost(box(ship, "Marking", 147.3, 148, 420, 426, 6, 12, AMBER))
box(ship, "Knee", 142, 192, 334, 350, 50, 0, PANEL, METAL)
box(ship, "TailEnd", 146, 176, 288, 334, 30, 0, WHITE, METAL)
box(ship, "TailEndFace", 145.4, 146, 296, 326, 10, 0, PANEL, METAL)
box(ship, "Foot", 126, 180, 280, 288, 22, 0, PANEL, METAL)
box(ship, "FootToe", 118, 126, 282, 292, 26, 0, WHITE, METAL)
for _, s in ipairs({-1, 1}) do
    post(ship, "ThrusterBell", 162, s * 6.5, 273, 280, 8.5, SHADE, METAL)
    glow(post(ship, "ThrusterGlow", 162, s * 6.5, 271.8, 273.2, 6.5, FLAME, NEON))
    local f = glow(post(ship, "ThrusterFlame", 162, s * 6.5, 254, 272, 4.4, FLAME, NEON)); f.Transparency = .7
    glow(box(ship, "Light", 118.6, 120, 292, 293.4, 1.4, s * 9, FLAME, NEON))
end
do
    local l = Instance.new("PointLight"); l.Color = FLAME; l.Range = 40; l.Brightness = 1.4; l.Shadows = false
    l.Parent = ship:FindFirstChild("ThrusterGlow")
end

-- The second ring: smaller, 140 under the first, it meets the hull and carries the fall ring ---
local Y2, DROP = 560, 40
copy.FallRing.Arm:Destroy()
for _, d in ipairs(copy.FallRing:GetDescendants()) do
    if d:IsA("BasePart") then d.CFrame = d.CFrame - Vector3.new(0, DROP, 0) end
end
local lower = model(copy, "LowerRing")
for _, p in ipairs(ring(lower, "Band", 112, 126, Y2 - 9, Y2 + 9, WHITE, METAL, N)) do ghost(p) end
for _, p in ipairs(ring(lower, "Windows", 125.8, 126.3, Y2 + 1, Y2 + 4, WINDOW, GLASS, N)) do ghost(p) end
for _, p in ipairs(ring(lower, "Rim", 111.6, 126.4, Y2 + 9, Y2 + 9.6, PANEL, METAL, N)) do ghost(p) end
for _, p in ipairs(ring(lower, "Inner", 111.5, 112, Y2 - 1, Y2 + 1, MINT, NEON, N)) do glow(p) end
for k = 0, 3 do
    local a = SPINE_A + math.rad(45 + 90 * k)
    ghost(new("Part", lower, "Spoke", Vector3.new(63, 3, 3), CFrame.new(math.cos(a) * 81, Y2, math.sin(a) * 81) * CFrame.Angles(0, -a, 0), PANEL, METAL))
end
ghost(box(lower, "Collar", F - 5, F + 6, Y2 - 13, Y2 + 13, 58, 0, SHADE, METAL))

-- Three shuttles standing off (walk-through; no guns) ------------------------------------------
local shuttles = model(copy, "Shuttles")
local function shuttle(name, at, scale)
    local m = model(shuttles, name)
    local function piece(n, size, offset, color, material)
        return glow(new("Part", m, n, size * scale, at * CFrame.new(offset * scale), color, material))
    end
    piece("Body", Vector3.new(16, 6, 9), Vector3.new(0, 0, 0), WHITE, METAL)
    piece("Nose", Vector3.new(5, 4, 7), Vector3.new(-10, -.6, 0), PANEL, METAL)
    piece("Canopy", Vector3.new(4, 2.4, 6), Vector3.new(-7, 2.4, 0), WINDOW, GLASS)
    piece("Stripe", Vector3.new(6, 6.2, 2), Vector3.new(1, 0, 0), BLUE)
    for _, s in ipairs({-1, 1}) do
        piece("Pod", Vector3.new(9, 4, 3.4), Vector3.new(3.5, -1, s * 6), PANEL, METAL)
        piece("Burn", Vector3.new(.8, 2.6, 2.4), Vector3.new(8.3, -1, s * 6), AMBER, NEON)
        piece("Trail", Vector3.new(3.5, 1.8, 1.8), Vector3.new(10.4, -1, s * 6), AMBER, NEON).Transparency = .75
    end
end
shuttle("Shuttle1", CFrame.lookAt(pos(20, 800, 190), pos(124, 716, 0)) * CFrame.Angles(0, math.pi / 2, 0), 1)
shuttle("Shuttle2", CFrame.lookAt(pos(290, 640, -140), pos(390, 660, 40)) * CFrame.Angles(0, math.pi / 2, 0), 1.6)
shuttle("Shuttle3", CFrame.lookAt(pos(60, 420, -100), pos(160, 300, 0)) * CFrame.Angles(0, math.pi / 2, 0), 1)

for _, d in ipairs(copy:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

-- Archive ----------------------------------------------------------------------------------------
local handles = {{station, map, copy}, {plotRing, map, ringCopy}}
local moves = {}
for _, h in ipairs(handles) do
    table.insert(moves, {path = h[1]:GetFullName(), class = h[1].ClassName, descendants = #h[1]:GetDescendants(),
        to = "ServerStorage.StationShipArchive"})
end
local archive = Instance.new("Folder")
archive.Name = "StationShipArchive"
archive:SetAttribute("Reason", "The station as a ship, December 3: the station with the thin tower and the evenly spaced plots, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_SkyStation = encode(serialize:SerializeInstancesAsync({copy})),
    copy_PlotRing = encode(serialize:SerializeInstancesAsync({ringCopy})),
}

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station as a ship")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    for _, h in ipairs(handles) do h[3].Parent = h[2] end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), station = #copy:GetDescendants(), plots = #ringCopy:GetDescendants()}
end
local function undo()
    for _, h in ipairs(handles) do h[3].Parent = nil end
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
-- A look before it is applied: the copies shown in place of the old roots, nothing archived.
local function preview(on)
    for _, h in ipairs(handles) do
        if on then h[1].Parent = nil; h[3].Parent = h[2] else h[3].Parent = nil; h[1].Parent = h[2] end
    end
end
shared.StationShip = {snapshot = snapshot, apply = apply, undo = undo, preview = preview, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
