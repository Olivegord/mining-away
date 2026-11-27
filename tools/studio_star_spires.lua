-- The Diamond biome's landmark (owner, Nov 27: "this is the diamond area one. it is a
-- cluster of these cool pointed black objects, with glowing stars nestled in between them,
-- and those small particle clouds").
-- Owner, after the first version (leaning boxes and crossed-stick stars): "i want the shape
-- the stars are currently to be the shape of the black structures. furthermore, i want the
-- stars to be stars. look at what you made then look at the ref once more". The reference's
-- black objects are tetrapods: four faceted legs from one centre, each tapering to a flat pale
-- end, tumbled at every angle and half buried; the white ones are stellated stars.
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.StarSpires, authored at (850, -850) facing +X like the colonnade; at server
--   start it moves to a Diamond biome picked from the world seed (DigCube.LANDMARKS,
--   landmarkSites, landmarkMove), whose footprint is never dug.
--   * tetrapods: night-slate legs, each one unbroken hexagonal prism (three boxes turned 60
--     degrees apart) from the centre to a pale flat end; a great one and a ring of smaller
--     ones. (Owner, on a stepped taper: "current tetrapod approach is horrible. it should not
--     be segnment.")
--   * stars: Neon stellated stars, a core and fourteen square-pyramid points (four
--     CornerWedgeParts each): eight long ones on a cube's diagonals, six short on its axes;
--     a soft PointLight in each.
--   * clouds: invisible boxes whose ParticleEmitters drift small pale flecks.
--   * still dark puddles.
-- shared.StarSpires = {snapshot, apply, undo}; export snapshot.scenery to scenery.b64 and
-- mirror it with tools/refresh_star_spires.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing (tools/studio_colonnade.lua first)")
assert(not marks:FindFirstChild("StarSpires"), "StarSpires already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(850, GROUND, -850)
local HALF = 90 -- DigCube.LANDMARKS StarSpires: w, front, back
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0))
local R = Random.new(271130)

local C = {
    slab = Color3.fromRGB(16, 18, 30), slab2 = Color3.fromRGB(24, 28, 44),
    cap = Color3.fromRGB(120, 136, 176),
    star = Color3.fromRGB(242, 246, 255), glow = Color3.fromRGB(196, 212, 255),
    puddle = Color3.fromRGB(44, 54, 84),
}

local model = Instance.new("Model")
model.Name = "StarSpires"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Diamond biome landmark after the owner's reference: black tetrapods and stellated stars")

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
local function part(class, g, name, cf, size, color, opts)
    opts = opts or {}
    local p = Instance.new(class)
    p.Name = name
    p.Anchored = true
    p.CanCollide = opts.collide ~= false
    p.CanQuery = opts.query ~= false
    p.CanTouch = false
    p.CastShadow = opts.shadow ~= false
    p.Material = opts.material or Enum.Material.SmoothPlastic
    p.Color = color
    p.Reflectance = opts.reflect or 0
    p.Transparency = opts.transparency or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = F * cf
    p.Parent = group(g)
    count += 1
    return p
end

-- A frame at `at` whose UpVector is `dir`.
local function along(at, dir)
    dir = dir.Unit
    local ref = math.abs(dir.Y) < .95 and Vector3.yAxis or Vector3.xAxis
    local right = ref:Cross(dir).Unit
    return CFrame.fromMatrix(at, right, dir)
end
local function randomTurn()
    return CFrame.Angles(R:NextNumber(0, 2 * math.pi), R:NextNumber(0, 2 * math.pi), R:NextNumber(0, 2 * math.pi)).Rotation
end
-- A hexagonal prism along the frame's Y: three boxes turned 60 degrees apart.
local function hex(g, name, frame, flat, len, color, opts)
    local side = flat / math.sqrt(3)
    for k = 0, 2 do
        part("Part", g, name, frame * CFrame.Angles(0, k * math.pi / 3, 0), Vector3.new(side, len, flat), color, opts)
    end
end

------------------------------------------------------------------ tetrapods
local TETRA = {
    Vector3.new(1, 1, 1), Vector3.new(1, -1, -1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1),
}
-- {x, z, leg: centre to end, w: a leg's width at the centre, y: the centre's height, turn}
local PODS = {
    {x = -6, z = 4, leg = 72, w = 30, y = 26, turn = CFrame.Angles(.35, .5, .9)}, -- the great one
    {x = 50, z = 30, leg = 30, w = 13, y = 8},
    {x = -54, z = 22, leg = 32, w = 14, y = 9},
    {x = 44, z = -40, leg = 24, w = 11, y = 6},
    {x = -42, z = -46, leg = 26, w = 12, y = 7},
    {x = 8, z = 62, leg = 22, w = 10, y = 6},
    {x = -66, z = -6, leg = 18, w = 8, y = 4},
    {x = 66, z = -4, leg = 20, w = 9, y = 5},
    {x = 22, z = -64, leg = 16, w = 8, y = 4},
    {x = -24, z = 64, leg = 18, w = 8, y = 4},
}
local STEPS = {{at = 0, to = 1, w = .9}} -- one piece per leg: no steps
for i, pod in ipairs(PODS) do
    local g = "Tetrapod" .. i
    local turn = pod.turn or randomTurn()
    local centre = Vector3.new(pod.x, pod.y, pod.z)
    local color = i % 3 == 0 and C.slab2 or C.slab
    for _, d in ipairs(TETRA) do
        local dir = turn:VectorToWorldSpace(d.Unit)
        local frame = along(centre, dir) * CFrame.Angles(0, R:NextNumber(0, math.pi / 3), 0)
        for _, s in ipairs(STEPS) do
            local a, b = s.at * pod.leg, s.to * pod.leg
            hex(g, "Leg", frame * CFrame.new(0, (a + b) / 2, 0), pod.w * s.w, b - a + .4, color)
        end
        -- the flat end, pale where it catches the light
        local tip = pod.w * STEPS[#STEPS].w
        hex(g, "End", frame * CFrame.new(0, pod.leg + .15, 0), tip * .92, .5, C.cap)
    end
end

------------------------------------------------------------------ stars
-- A square pyramid along `frame`'s Y from its origin: base side b, height h, made of four
-- CornerWedgeParts (a CornerWedge's peak is over its local +X, -Z corner).
local function spike(g, frame, b, h, color, opts)
    for _, q in ipairs({{1, 1}, {1, -1}, {-1, 1}, {-1, -1}}) do
        local want = Vector3.new(-q[1], 0, -q[2]) -- toward the pyramid's axis
        local best, bestDot = 0, -2
        for k = 0, 3 do
            local v = CFrame.Angles(0, k * math.pi / 2, 0):VectorToWorldSpace(Vector3.new(1, 0, -1).Unit)
            local dot = v:Dot(want.Unit)
            if dot > bestDot then best, bestDot = k, dot end
        end
        part("CornerWedgePart", g, "Point", frame * CFrame.new(q[1] * b / 4, h / 2, q[2] * b / 4)
            * CFrame.Angles(0, best * math.pi / 2, 0), Vector3.new(b / 2, h, b / 2), color, opts)
    end
end
-- {x, y, z, s: tip to tip across}
local STARS = {
    {x = -34, y = 15, z = -26, s = 36}, {x = 26, y = 13, z = -24, s = 30}, {x = 34, y = 40, z = 10, s = 22},
    {x = -42, y = 11, z = 44, s = 22}, {x = 64, y = 11, z = 10, s = 24}, {x = 4, y = 10, z = 46, s = 18},
    {x = -66, y = 8, z = -36, s = 16}, {x = 48, y = 8, z = -64, s = 15},
}
local DIAG = {
    Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1),
    Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1),
}
local AXES = {Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis}
for i, st in ipairs(STARS) do
    local g = "Star" .. i
    local at = Vector3.new(st.x, st.y, st.z)
    local turn = randomTurn()
    local opts = {material = Enum.Material.Neon, shadow = false}
    local r = st.s / 2
    local core = part("Part", g, "Core", CFrame.new(at) * turn * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
        Vector3.one * r * .62, C.star, opts)
    for _, d in ipairs(DIAG) do
        spike(g, along(at, turn:VectorToWorldSpace(d.Unit)) * CFrame.new(0, r * .18, 0), r * .5, r * .82, C.star, opts)
    end
    for _, d in ipairs(AXES) do
        spike(g, along(at, turn:VectorToWorldSpace(d)) * CFrame.new(0, r * .2, 0), r * .34, r * .5, C.star, opts)
    end
    local light = Instance.new("PointLight")
    light.Color = C.glow
    light.Brightness = 1.8
    light.Range = math.clamp(st.s * 2.4, 16, 44)
    light.Shadows = false
    light.Parent = core
end

------------------------------------------------------------------ particle clouds
local CLOUDS = {
    {x = -10, y = 50, z = 0, size = Vector3.new(60, 34, 50)},
    {x = 36, y = 24, z = 24, size = Vector3.new(34, 24, 30)},
    {x = -48, y = 18, z = 30, size = Vector3.new(28, 18, 26)},
    {x = 30, y = 14, z = -40, size = Vector3.new(30, 16, 26)},
}
for i, c in ipairs(CLOUDS) do
    local holder = part("Part", "Clouds", "Cloud" .. i, CFrame.new(c.x, c.y, c.z), c.size, C.star,
        {collide = false, query = false, shadow = false, transparency = 1})
    local e = Instance.new("ParticleEmitter")
    e.Name = "Flecks"
    e.Shape = Enum.ParticleEmitterShape.Box
    e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
    e.Color = ColorSequence.new(Color3.fromRGB(236, 242, 255), Color3.fromRGB(176, 196, 255))
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Brightness = 2
    e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.2, .45),
        NumberSequenceKeypoint.new(.8, .35), NumberSequenceKeypoint.new(1, 0)})
    e.Transparency = NumberSequence.new(.15)
    e.Lifetime = NumberRange.new(4, 7)
    e.Rate = 10
    e.Speed = NumberRange.new(.4, 1.6)
    e.SpreadAngle = Vector2.new(180, 180)
    e.Acceleration = Vector3.new(0, .35, 0)
    e.Drag = .6
    e.RotSpeed = NumberRange.new(-40, 40)
    e.Rotation = NumberRange.new(0, 360)
    e.Parent = holder
end

------------------------------------------------------------------ puddles
for _, p in ipairs({{x = 0, z = -60, w = 76, d = 18}, {x = -46, z = -66, w = 30, d = 10}, {x = 64, z = -24, w = 20, d = 30}}) do
    part("Part", "Puddles", "Puddle", CFrame.new(p.x, .1, p.z), Vector3.new(p.w, .3, p.d), C.puddle,
        {reflect = .35, shadow = false})
end

model.PrimaryPart = groups.Star1:FindFirstChild("Core")

------------------------------------------------------------------ checks
local worst = 0
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local s = d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, s.Y, s.Z), Vector3.new(s.X, -s.Y, -s.Z),
            Vector3.new(-s.X, -s.Y, -s.Z), Vector3.new(s.X, -s.Y, s.Z), Vector3.new(-s.X, s.Y, -s.Z),
            Vector3.new(s.X, s.Y, -s.Z), Vector3.new(-s.X, -s.Y, s.Z)}) do
            local p = d.CFrame:PointToWorldSpace(c) - BASE
            worst = math.max(worst, math.abs(p.X), math.abs(p.Z))
        end
    end
end
assert(worst < HALF, string.format("Outside the footprint: %.1f", worst))

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({model}))}

local function apply()
    assert(not model.Parent, "Already installed")
    assert(not marks:FindFirstChild("StarSpires"), "StarSpires appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Star spires")
    model.Parent = marks
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    model.Parent = nil
end
shared.StarSpires = {snapshot = snapshot, apply = apply, undo = undo, model = model}
return {parts = count, bytes = #snapshot.scenery, reach = worst}
