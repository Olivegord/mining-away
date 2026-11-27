-- A second Ruby landmark (owner, Nov 27: "this is another structure addition for ruby";
-- reference: a long broken arcade, tilted, some columns snapped and hanging from the arches,
-- a detached fragment past the break, a pale rubble mound beneath).
-- Owner, after the first version: "make it have the exact same features as the other one:
-- same spires: same top treatment, same arch treatment. they look like different assets,
-- not one cohesive enviroment ... in the image it is tilted. i want that look".
--
-- So it is built from the colonnade's parts (tools/studio_colonnade.lua), unchanged: the same
-- column (square plinth, torus, fluted shaft, paired low bands and one under the capital,
-- necking, echinus, abacus), the same proud voussoir ring (3.5 thick, 8.2 deep), the same
-- paper wall in strips with a soft rise over each arch, the same cornice, three-step finials
-- over the columns, a broken spike at one end and a crumbled corner hanging down the last
-- column at the other, the same broken stubs, rocks and colours.
--
-- The whole arcade is turned TILT degrees about its depth axis at x = 0: the left end sinks
-- into the ground, the right end rises. A column whose foot would then float more than
-- SNAP studs above the ground is snapped: its top hangs from the arch and an upright broken
-- stub stands below it. The others reach (or sink into) the ground. A detached fragment, one
-- column with a scrap of wall, leans the other way past the crumbled corner.
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.Aqueduct, authored at (-700, -300) facing +X like the colonnade; at server
--   start it moves to a Ruby biome other than the colonnade's (DigCube.LANDMARKS,
--   landmarkSites, landmarkMove), whose footprint is never dug.
-- shared.Aqueduct = {snapshot, apply, undo}; export snapshot.scenery to scenery.b64 and mirror
-- it with tools/refresh_aqueduct.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing (tools/studio_colonnade.lua first)")
assert(not marks:FindFirstChild("Aqueduct"), "Aqueduct already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(-700, GROUND, -300)
local W, DEPTH = 180, 34 -- DigCube.LANDMARKS Aqueduct: w; front = back
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0))
local R = Random.new(271129)

-- The colonnade's palette.
local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
}

local model = Instance.new("Model")
model.Name = "Aqueduct"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Second Ruby landmark: a tilted broken arcade built from the colonnade's parts")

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
-- `frame` is the local frame the cf is given in (the tilted arcade, a fragment, or the ground).
local function part(frame, g, name, cf, size, color, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Shape = shape or Enum.PartType.Block
    p.Anchored = true
    p.CanCollide = true
    p.CanQuery = true
    p.CanTouch = false
    p.CastShadow = true
    p.Material = Enum.Material.SmoothPlastic
    p.Color = color
    p.Reflectance = 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = F * frame * cf
    p.Parent = group(g)
    count += 1
    return p
end
local function kit(frame)
    local k = {}
    function k.box(g, name, x, z, w, d, y0, y1, color)
        return part(frame, g, name, CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(w, y1 - y0, d), color)
    end
    function k.drum(g, name, x, z, dia, y0, y1, color)
        return part(frame, g, name, CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
            Vector3.new(y1 - y0, dia, dia), color, Enum.PartType.Cylinder)
    end
    function k.part(g, name, cf, size, color, shape) return part(frame, g, name, cf, size, color, shape) end
    return k
end

------------------------------------------------------------------ the colonnade's parts
local SHAFT, ABACUS = 6.5, 8.5
local RING_T, RING_D, WALL_D = 3.5, 8.2, 7

-- A column from foot y0 to the springing S (as studio_colonnade.lua). `from`/`to` keep only
-- the part of the shaft between those heights (a snapped column's hanging top, say).
local function column(k, g, x, y0, S, opts)
    opts = opts or {}
    local lo, hi = opts.from or -math.huge, opts.to or math.huge
    local function keep(a, b) return b > lo and a < hi end
    if keep(y0, y0 + 3.4) then
        k.box(g, "Plinth", x, 0, 9, 9, y0, y0 + 2.2, C.stone)
        k.drum(g, "Torus", x, 0, 8, y0 + 2.2, y0 + 3.4, C.bone)
    end
    local a, b = math.max(y0 + 3.4, lo), math.min(S - 4.5, hi)
    if b > a then k.drum(g, "Shaft", x, 0, SHAFT, a, b, C.bone) end
    local fa, fb = math.max(y0 + 5, lo), math.min(S - 7, hi)
    if fb > fa then
        for f = 0, 7 do
            local ang = f * math.pi / 4 + math.pi / 8
            local rr = SHAFT / 2 - .1
            k.box(g, "Flute", x + math.cos(ang) * rr, math.sin(ang) * rr, .7, .7, fa, fb, C.paper)
        end
    end
    for _, y in ipairs({y0 + 14, y0 + 17, S - 24}) do
        if keep(y, y + .8) then k.drum(g, "Band", x, 0, SHAFT + .9, y, y + .8, C.paper) end
    end
    if keep(S - 4.5, S) then
        k.drum(g, "Necking", x, 0, SHAFT + .6, S - 4.5, S - 3.5, C.paper)
        k.drum(g, "Echinus", x, 0, 7.6, S - 3.5, S - 1.5, C.bone)
        k.box(g, "Abacus", x, 0, ABACUS, ABACUS, S - 1.5, S, C.paper)
    end
end
-- Broken blocks stepping off a snapped end at height y (up = +1 on a stub's top, -1 under a
-- hanging piece): the colonnade stubs' broken top.
local function breakOff(k, g, x, y, up, w)
    for s = 0, 2 do
        local size = w - s * 1.6
        k.part(g, "Break", CFrame.new(x + (s * 1.1 + .4) * (s % 2 == 0 and 1 or -1), y + up * (1.2 + s * 1.8), R:NextNumber(-.6, .6))
            * CFrame.Angles(R:NextNumber(-.2, .2), 0, R:NextNumber(-.35, .35)), Vector3.new(size, 2.8, size * .9), C.bone)
    end
end
-- The voussoir ring of an arch centred at cx over springing S (as studio_colonnade.lua),
-- keeping only voussoirs between x0 and x1.
local function arch(k, g, cx, r, S, x0, x1)
    local n = r > 20 and 22 or 14
    local mid = r + RING_T / 2
    local step = math.pi / n
    for s = 0, n - 1 do
        local th = (s + .5) * step
        local px = cx + math.cos(th) * mid
        if px > x0 and px < x1 then
            k.part(g, "Voussoir", CFrame.new(px, S + math.sin(th) * mid, 0) * CFrame.Angles(0, 0, th + math.pi / 2),
                Vector3.new(mid * step * 1.06, RING_T, RING_D), C.bone)
        end
    end
end
-- The wall over arches `arches` ({c, r}) from x0 to x1, top T with a rise over each crown,
-- the colonnade's broken spike at a "spike" end and crumbled corner at a "crumble" end.
local function wall(k, g, arches, S, T, x0, x1, leftEnd, rightEnd, lastColumn)
    local function intrados(a, b)
        local y = 0
        for _, ar in ipairs(arches) do
            if b > ar.c - ar.r and a < ar.c + ar.r then
                local d = math.min(math.abs(math.clamp(ar.c, a, b) - ar.c), ar.r)
                y = math.max(y, math.sqrt(ar.r * ar.r - d * d))
            end
        end
        return y
    end
    local function hump(x)
        local h = 0
        for _, ar in ipairs(arches) do
            local u = (x - ar.c) / ar.r
            if math.abs(u) < 1 then h = math.max(h, 3.5 * math.cos(u * math.pi / 2)) end
        end
        return h
    end
    local x = x0
    while x < x1 - 1e-3 do
        local b = math.min(x + 1.25, x1)
        local mid = (x + b) / 2
        local bottom = S + intrados(x, b)
        local top = T + hump(mid) + R:NextNumber(-.8, .8)
        local function treat(kind, d) -- d: studs in from that end
            if kind == "spike" and d < 9 then
                top += (9 - d) * 1.6 + R:NextNumber(0, 6)
            elseif kind == "crumble" and d < 19 then
                top += R:NextNumber(-7, 9) + (d < 9 and -(9 - d) * 2.2 or 0)
                if lastColumn and d < 9 and math.abs(mid - lastColumn) > 1 then bottom = S - R:NextNumber(0, 34) * (d / 9) end
            elseif kind == "ragged" and d < 6 then
                top -= R:NextNumber(0, 10) * (1 - d / 6)
            end
        end
        treat(leftEnd, mid - x0)
        treat(rightEnd, x1 - mid)
        if top > bottom + .5 then k.box(g, "Strip", mid, 0, b - x + .02, WALL_D, bottom, top, C.paper) end
        x = b
    end
    local ca = x0 + (leftEnd == "spike" and 0 or 4)
    local cb = x1 - (rightEnd == "crumble" and 21 or 4)
    if cb - ca > 2 then k.box(g, "Cornice", (ca + cb) / 2, 0, cb - ca, WALL_D + 1.4, T - 7, T - 5.8, C.bone) end
    return hump
end
local function finial(k, g, x, y)
    k.box(g, "Finial", x, 0, 5, 7.4, y - 1, y + 6, C.paper)
    k.box(g, "Finial", x, 0, 3.2, 5, y + 6, y + 12, C.bone)
    k.box(g, "Finial", x, 0, 1.6, 2.6, y + 12, y + 17, C.bone)
end

------------------------------------------------------------------ the tilted arcade
local TILT = math.rad(7)
local SNAP = 6 -- studs: a foot floating higher than this is snapped instead
local S = 120 -- springing above the arcade's own floor line
local SPACING = 40
local XS = {-120, -80, -40, 0, 40, 80, 120}
local r = (SPACING - ABACUS) / 2
local T = S + r + RING_T + 14
local arcade = CFrame.Angles(0, 0, TILT) -- about local Z through x = 0: +x rises
local A = kit(arcade)
local ground = kit(CFrame.new())
local cosT, sinT = math.cos(TILT), math.sin(TILT)
-- The ground (local y = 0) measured along a column at x, in the arcade's frame.
local function groundAlong(x) return -x * sinT / cosT end

local archList = {}
for i = 1, #XS - 1 do table.insert(archList, {c = (XS[i] + XS[i + 1]) / 2, r = r}) end
for i, x in ipairs(XS) do
    local g = "Column" .. i
    local foot = groundAlong(x) -- where the ground meets this column (arcade frame)
    local lift = -foot * cosT -- how high the foot at y = 0 floats above the ground
    local snapped = lift > SNAP or i == 3
    if snapped then
        -- the hanging top, from a break part way down to the capital
        local breakAt = math.max(foot, 0) + S * (i == 3 and .42 or .5)
        column(A, g, x, 0, S, {from = breakAt})
        breakOff(A, g, x, breakAt, -1, SHAFT + .6)
        -- an upright stub on the ground below (as the colonnade's stubs)
        local world = arcade * Vector3.new(x, 0, 0)
        local h = 16 + R:NextNumber(0, 14)
        column(ground, g, world.X, 0, 260, {to = h})
        breakOff(ground, g, world.X, h, 1, SHAFT + .6)
        for k = 1, 3 do
            ground.part(g, "Fallen", CFrame.new(world.X + R:NextNumber(-12, 12), SHAFT / 2 - .4, R:NextNumber(-16, 16))
                * CFrame.Angles(0, R:NextNumber(0, math.pi), 0), Vector3.new(R:NextNumber(6, 12), SHAFT, SHAFT),
                C.bone, Enum.PartType.Cylinder)
        end
    else
        -- reaches the ground: the foot goes down to it (and a little under it)
        column(A, g, x, math.min(0, foot) - 1, S)
    end
end
for i, ar in ipairs(archList) do arch(A, "Arch" .. i, ar.c, ar.r, S, -math.huge, math.huge) end
local LEFT, RIGHT = XS[1] - ABACUS / 2, XS[#XS] + ABACUS / 2 + 4
local hump = wall(A, "Wall", archList, S, T, LEFT, RIGHT, "spike", "crumble", XS[#XS])
for i = 1, #XS - 1 do finial(A, "Wall", XS[i], T + hump(XS[i])) end
for _ = 1, 6 do
    A.part("Wall", "Rubble", CFrame.new(R:NextNumber(RIGHT - 18, RIGHT - 2), T + R:NextNumber(-12, 4), R:NextNumber(-1.5, 1.5))
        * CFrame.Angles(R:NextNumber(-.4, .4), R:NextNumber(-.4, .4), R:NextNumber(-.6, .6)),
        Vector3.new(R:NextNumber(2, 4), R:NextNumber(2, 5), R:NextNumber(3, 6)), C.paper)
end

------------------------------------------------------------------ the detached fragment
-- One column past the crumbled corner, leaning back the other way, carrying a scrap of wall
-- with half an arch on each side.
do
    local fx = 146
    local frag = CFrame.new(fx, 0, 0) * CFrame.Angles(0, 0, -math.rad(5))
    local K = kit(frag)
    local FS = S - 6
    column(K, "Fragment", 0, -1, FS)
    local halves = {{c = -SPACING / 2, r = r}, {c = SPACING / 2, r = r}}
    arch(K, "Fragment", halves[1].c, r, FS, -9, 9)
    arch(K, "Fragment", halves[2].c, r, FS, -9, 9)
    wall(K, "Fragment", halves, FS, FS + r + RING_T + 14, -10, 10, "ragged", "ragged", nil)
end

------------------------------------------------------------------ rubble and rocks
-- Broken blocks heaped under the sunk end and the snapped columns, and the colonnade's rocks.
for _ = 1, 14 do
    local s = R:NextNumber(3, 8)
    ground.part("Rubble", "Block", CFrame.new(R:NextNumber(-150, 60), s * .3, R:NextNumber(-18, 18))
        * CFrame.Angles(R:NextNumber(-.5, .5), R:NextNumber(0, math.pi), R:NextNumber(-.5, .5)),
        Vector3.new(s * R:NextNumber(1, 1.8), s * .8, s), R:NextNumber() < .5 and C.bone or C.paper)
end
for _ = 1, 22 do
    local s = R:NextNumber(1.6, 5.5)
    ground.part("Rocks", "Rock", CFrame.new(R:NextNumber(-150, 150), s * .3, R:NextNumber(-28, 28))
        * CFrame.Angles(R:NextNumber(-.3, .3), R:NextNumber(0, math.pi), R:NextNumber(-.3, .3)),
        Vector3.new(s * R:NextNumber(1, 1.6), s, s * R:NextNumber(.8, 1.3)), R:NextNumber() < .6 and C.stone or C.ash)
end

model.PrimaryPart = groups.Column4 and groups.Column4:FindFirstChild("Abacus") or groups.Wall:FindFirstChild("Cornice")

------------------------------------------------------------------ checks
local worstX, worstZ, top = 0, 0, 0
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local s = d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, -s.Y, s.Z), Vector3.new(s.X, -s.Y, -s.Z), Vector3.new(-s.X, s.Y, -s.Z),
            Vector3.new(-s.X, s.Y, s.Z), Vector3.new(s.X, -s.Y, s.Z), Vector3.new(s.X, s.Y, -s.Z), Vector3.new(-s.X, -s.Y, -s.Z)}) do
            local p = F:PointToObjectSpace(d.CFrame:PointToWorldSpace(c))
            worstX, worstZ, top = math.max(worstX, math.abs(p.X)), math.max(worstZ, math.abs(p.Z)), math.max(top, p.Y)
        end
    end
end
assert(worstX < W and worstZ < DEPTH, string.format("Outside the footprint: %.1f, %.1f", worstX, worstZ))

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({model}))}

local function apply()
    assert(not model.Parent, "Already installed")
    assert(not marks:FindFirstChild("Aqueduct"), "Aqueduct appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Aqueduct")
    model.Parent = marks
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    model.Parent = nil
end
shared.Aqueduct = {snapshot = snapshot, apply = apply, undo = undo, model = model}
return {parts = count, bytes = #snapshot.scenery, reach = {worstX, worstZ}, top = top}
