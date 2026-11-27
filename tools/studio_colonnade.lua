-- The ruined colonnade (owner, Nov 27: "the map is super duper flat rn. lets add some
-- structures. this one can be in a far out field. make sure to model its proportions and
-- massive scale accordingly"; reference: four impossibly thin columns carrying three round
-- arches under a crumbling wall, on a stepped plinth, two broken stub pillars, a still
-- pool with stepping stones in front).
--
-- Proportions are taken from the reference (pixels -> studs at about .46): columns about
-- 45x taller than wide (classical is 8-10x), which is what reads as huge next to a 5-stud
-- player. Columns 255 studs to the springing, 6.5 across; the middle arch about twice as
-- wide as the side ones; the broken top about 300 studs up; plinth 5 low steps (1.4 high,
-- walkable); stubs about 55 studs.
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new folder and nothing else:
--   Map.Landmarks.Colonnade, authored 700 studs west of the hub and facing it (its pool on
--   the hub side). Owner, later: "that arch woudl look cool in ruby. so that is now the ruby
--   area decoration": at server start it moves to a Ruby biome picked from the world seed
--   (DigCube.LANDMARKS, landmarkSites, landmarkMove), whose footprint is never dug. Plain
--   parts in the Flat greys, SmoothPlastic, anchored. The Model streams Persistent so it
--   can be seen from afar.
-- shared.Colonnade = {snapshot, apply, undo}; export snapshot.scenery to scenery.b64 and
-- mirror it with tools/refresh_colonnade.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("Landmarks"), "Landmarks already exists")

local GROUND = 3.8 -- DigCube.GROUND: the runtime ground's top
local BASE = Vector3.new(-700, GROUND, 120)
-- The authored footprint (DigCube.LANDMARKS: at -700,120, w 140, front 84, back 38).
local FOOT = {x0 = -745, z0 = -20, x1 = -605, z1 = 260}

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
    soot = Color3.fromRGB(78, 73, 72),
    water = Color3.fromRGB(126, 172, 222),
}
local R = Random.new(271126)

-- Local frame: +X along the colonnade (world +Z), -Z toward the hub (world +X), Y up
-- from the ground.
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0))

local root = Instance.new("Folder")
root.Name = "Landmarks"
root:SetAttribute("Reason", "Nov 27: structures in the far fields; never dug (DigCube.LANDMARKS)")
local model = Instance.new("Model")
model.Name = "Colonnade"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Ruined colonnade after the owner's reference painting")
model.Parent = root

local groups = {}
local function group(name)
    if not groups[name] then
        local m = Instance.new("Model")
        m.Name = name
        m.Parent = model
        groups[name] = m
    end
    return groups[name]
end

local count = 0
local function part(g, name, cf, size, color, opts)
    opts = opts or {}
    local p = Instance.new("Part")
    p.Name = name
    p.Shape = opts.shape or Enum.PartType.Block
    p.Anchored = true
    p.CanCollide = opts.collide ~= false
    p.CanQuery = true
    p.CanTouch = false
    p.CastShadow = opts.shadow ~= false
    p.Material = Enum.Material.SmoothPlastic
    p.Color = color
    p.Reflectance = opts.reflect or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = F * cf
    p.Parent = group(g)
    count += 1
    return p
end
-- A box from y0 to y1, centred on x, z.
local function box(g, name, x, z, w, d, y0, y1, color, opts)
    return part(g, name, CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(w, y1 - y0, d), color, opts)
end
-- An upright cylinder (Roblox cylinders run along X, so turn it up).
local function drum(g, name, x, z, dia, y0, y1, color)
    return part(g, name, CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
        Vector3.new(y1 - y0, dia, dia), color, {shape = Enum.PartType.Cylinder})
end

------------------------------------------------------------------ plinth
local STEPS, RISE, TREAD = 5, 1.4, 3.5
local TOP_W, TOP_D = 110, 20 -- half-width, half-depth of the top platform
for k = 0, STEPS - 1 do
    local out = (STEPS - 1 - k) * TREAD
    box("Plinth", "Step" .. (k + 1), 0, 0, 2 * (TOP_W + out), 2 * (TOP_D + out), k * RISE, (k + 1) * RISE,
        k % 2 == 0 and C.stone or C.paper)
end
local P = STEPS * RISE -- 7: the platform's top

------------------------------------------------------------------ columns
local S = P + 255 -- the springing: top of each capital's abacus
local SHAFT = 6.5
local ABACUS = 8.5
local COLUMNS = {-75, -33, 33, 75}
for i, x in ipairs(COLUMNS) do
    local g = "Column" .. i
    box(g, "Plinth", x, 0, 9, 9, P, P + 2.2, C.stone)
    drum(g, "Torus", x, 0, 8, P + 2.2, P + 3.4, C.bone)
    drum(g, "Shaft", x, 0, SHAFT, P + 3.4, S - 4.5, C.bone)
    -- Flutes: eight thin ribs standing a quarter stud proud of the shaft.
    for f = 0, 7 do
        local a = f * math.pi / 4 + math.pi / 8
        local r = SHAFT / 2 - .1
        box(g, "Flute", x + math.cos(a) * r, math.sin(a) * r, .7, .7, P + 5, S - 7, C.paper)
    end
    -- Bands: a pair low on the shaft and one under the capital.
    for _, y in ipairs({P + 14, P + 17, S - 24}) do drum(g, "Band", x, 0, SHAFT + .9, y, y + .8, C.paper) end
    drum(g, "Necking", x, 0, SHAFT + .6, S - 4.5, S - 3.5, C.paper)
    drum(g, "Echinus", x, 0, 7.6, S - 3.5, S - 1.5, C.bone)
    box(g, "Abacus", x, 0, ABACUS, ABACUS, S - 1.5, S, C.paper)
end

------------------------------------------------------------------ arches
-- Each opening springs from the abacus edges; the archivolt ring stands a little proud.
local RING_T, RING_D, WALL_D = 3.5, 8.2, 7
local arches = {}
for i = 1, #COLUMNS - 1 do
    local a, b = COLUMNS[i] + ABACUS / 2, COLUMNS[i + 1] - ABACUS / 2
    table.insert(arches, {c = (a + b) / 2, r = (b - a) / 2})
end
for i, arch in ipairs(arches) do
    local n = arch.r > 20 and 22 or 14
    local mid = arch.r + RING_T / 2
    local step = math.pi / n
    for s = 0, n - 1 do
        local th = (s + .5) * step
        local cf = CFrame.new(arch.c + math.cos(th) * mid, S + math.sin(th) * mid, 0) * CFrame.Angles(0, 0, th + math.pi / 2)
        part("Arch" .. i, "Voussoir", cf, Vector3.new(mid * step * 1.06, RING_T, RING_D), C.bone)
    end
end

------------------------------------------------------------------ wall
-- Vertical strips from the arches' intrados (or the abacus) up to a broken top.
local T = S + 38 -- the wall's nominal top, about 300 studs up
local function intrados(x0, x1)
    local y = 0
    for _, arch in ipairs(arches) do
        local lo, hi = arch.c - arch.r, arch.c + arch.r
        if x1 > lo and x0 < hi then
            -- the highest point of the circle over [x0, x1]: nearest the centre
            local near = math.clamp(arch.c, x0, x1)
            local d = math.min(math.abs(near - arch.c), arch.r)
            y = math.max(y, math.sqrt(arch.r * arch.r - d * d))
        end
    end
    return y
end
local function hump(x)
    -- a soft rise over each arch's crown, as in the reference's cornice line
    local h = 0
    for _, arch in ipairs(arches) do
        local u = (x - arch.c) / arch.r
        if math.abs(u) < 1 then h = math.max(h, 3.5 * math.cos(u * math.pi / 2)) end
    end
    return h
end
local LEFT, RIGHT, W = -COLUMNS[4] - ABACUS / 2, COLUMNS[4] + ABACUS / 2 + 4, 1.25
local x = LEFT
while x < RIGHT - 1e-3 do
    local x1 = math.min(x + W, RIGHT)
    local mid = (x + x1) / 2
    local bottom = S + intrados(x, x1)
    local top = T + hump(mid) + R:NextNumber(-.8, .8)
    if mid < -70 then
        -- the left end rises into a broken spike
        top += (-70 - mid) * 1.6 + R:NextNumber(0, 6)
    elseif mid > 64 then
        -- the right corner has crumbled: a ragged crest, and a rough mass hanging down
        -- the outside of the last column
        top += R:NextNumber(-7, 9) + (mid > 74 and -(mid - 74) * 2.2 or 0)
        if mid > COLUMNS[4] + 1 then bottom = S - R:NextNumber(0, 34) * (1 - (mid - 76) / 9) end
    end
    if top > bottom + .5 then
        box("Wall", "Strip", mid, 0, x1 - x + .02, WALL_D, bottom, top, C.paper)
    end
    x = x1
end
-- The cornice: a thin projecting band, broken off before the crumbled corner.
box("Wall", "Cornice", (LEFT + 62) / 2, 0, 62 - LEFT, WALL_D + 1.4, T - 7, T - 5.8, C.bone)
-- Finials over the columns (the right one is gone with the corner).
for _, cx in ipairs({COLUMNS[1], COLUMNS[2], COLUMNS[3]}) do
    local y = T + hump(cx)
    box("Wall", "Finial", cx, 0, 5, 7.4, y - 1, y + 6, C.paper)
    box("Wall", "Finial", cx, 0, 3.2, 5, y + 6, y + 12, C.bone)
    box("Wall", "Finial", cx, 0, 1.6, 2.6, y + 12, y + 17, C.bone)
end
-- Loose blocks on the crumbled corner.
for _ = 1, 6 do
    local cx = R:NextNumber(66, 80)
    local cy = T + R:NextNumber(-12, 4)
    part("Wall", "Rubble", CFrame.new(cx, cy, R:NextNumber(-1.5, 1.5))
        * CFrame.Angles(R:NextNumber(-.4, .4), R:NextNumber(-.4, .4), R:NextNumber(-.6, .6)),
        Vector3.new(R:NextNumber(2, 4), R:NextNumber(2, 5), R:NextNumber(3, 6)), C.paper)
end

------------------------------------------------------------------ stub pillars
for i, spec in ipairs({{x = -100, h = 50, lean = .35}, {x = 100, h = 56, lean = -.3}}) do
    local g = "Stub" .. i
    box(g, "Base", spec.x, 0, 13, 13, P, P + 3, C.stone)
    box(g, "Plinth", spec.x, 0, 11.6, 11.6, P + 3, P + 5, C.paper)
    box(g, "Shaft", spec.x, 0, 10.5, 10.5, P + 5, P + spec.h - 7, C.bone)
    for _, y in ipairs({P + 9, P + 12}) do box(g, "Band", spec.x, 0, 11.2, 11.2, y, y + .7, C.paper) end
    -- A broken top: a few blocks stepping down at a slant.
    local y = P + spec.h - 7
    for k = 0, 2 do
        local w = 10.5 - k * 2.8
        local off = (k * 2.2 + 1) * (spec.lean > 0 and -1 or 1)
        part(g, "Break", CFrame.new(spec.x + off, y + 2.5 + k * 3.2, R:NextNumber(-1, 1))
            * CFrame.Angles(0, 0, spec.lean * (k + 1) * .35), Vector3.new(w, 5, 10.5 - k * 1.5), C.bone)
    end
end

------------------------------------------------------------------ pool and stones
local POOL_NEAR, POOL_FAR = -(TOP_D + (STEPS - 1) * TREAD) - 6, -78 -- local z
box("Pool", "Water", 0, (POOL_NEAR + POOL_FAR) / 2, 270, POOL_NEAR - POOL_FAR, -.05, .25, C.water,
    {reflect = .3, shadow = false})
-- Stepping stones across the pool toward the plinth's middle.
local z = POOL_FAR + 2
local sx = 4
while z < POOL_NEAR + 1 do
    sx = math.clamp(sx + R:NextNumber(-3, 3), -6, 6)
    local s = R:NextNumber(2.6, 4)
    part("Pool", "SteppingStone", CFrame.new(sx, .45, z) * CFrame.Angles(0, R:NextNumber(0, math.pi), 0),
        Vector3.new(s, .9, s * R:NextNumber(.7, 1)), R:NextNumber() < .5 and C.stone or C.ash)
    z += R:NextNumber(4.5, 6)
end
-- Rocks round the plinth's foot and the pool's banks.
for _ = 1, 18 do
    local onBank = R:NextNumber() < .5
    local rx = R:NextNumber(-132, 132)
    local rz = onBank and (R:NextNumber() < .5 and POOL_FAR - R:NextNumber(1, 5) or POOL_NEAR + R:NextNumber(0, 3))
        or R:NextNumber(-36, 36) * (R:NextNumber() < .5 and 1 or -1)
    if onBank or math.abs(rx) > 126 or math.abs(rz) > 34 then
        local s = R:NextNumber(1.6, 5.5)
        part("Rocks", "Rock", CFrame.new(rx, s * .3, rz)
            * CFrame.Angles(R:NextNumber(-.3, .3), R:NextNumber(0, math.pi), R:NextNumber(-.3, .3)),
            Vector3.new(s * R:NextNumber(1, 1.6), s, s * R:NextNumber(.8, 1.3)), R:NextNumber() < .6 and C.stone or C.ash)
    end
end

model.PrimaryPart = groups.Plinth:FindFirstChild("Step" .. STEPS)

------------------------------------------------------------------ checks
local minx, minz, maxx, maxz, maxy = math.huge, math.huge, -math.huge, -math.huge, -math.huge
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local cf, s = d.CFrame, d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, s.Y, s.Z), Vector3.new(s.X, s.Y, -s.Z), Vector3.new(-s.X, s.Y, -s.Z)}) do
            local p = cf:PointToWorldSpace(c)
            minx, maxx, minz, maxz = math.min(minx, p.X), math.max(maxx, p.X), math.min(minz, p.Z), math.max(maxz, p.Z)
            maxy = math.max(maxy, p.Y)
        end
    end
end
assert(minx > FOOT.x0 and maxx < FOOT.x1 and minz > FOOT.z0 and maxz < FOOT.z1,
    string.format("Outside the footprint: x %.1f..%.1f z %.1f..%.1f", minx, maxx, minz, maxz))

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({root}))}

local function apply()
    assert(not root.Parent, "Already installed")
    assert(not map:FindFirstChild("Landmarks"), "Landmarks appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Colonnade")
    root.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    root.Parent = nil
end
shared.Colonnade = {snapshot = snapshot, apply = apply, undo = undo, root = root}
return {parts = count, bytes = #snapshot.scenery,
    extent = string.format("x %.1f..%.1f z %.1f..%.1f top %.1f", minx, maxx, minz, maxz, maxy)}
