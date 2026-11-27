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
--     degrees apart) from the centre to a flat end in the same slate, bulky (a leg about half
--     as thick as it is long); a great one and smaller ones packed against it so they touch,
--     every one sunk into the ground (its lowest leg about half buried). (Owner: "it should
--     not be segnment"; "make sure they are burried in the ground, and all the peices are
--     touching"; "why tf are the ends of the tetra pods a different color"; "the ref
--     tetrapods are much bulkier and thicker, and larger".)
--   * stars: stellated stars, a core and fourteen square-pyramid points (four
--     CornerWedgeParts each): eight long ones on a cube's diagonals, six short on its axes.
--     Each sits low, a third sunk in the ground, wedged against the tetrapods' feet ("why tf
--     are teh stars on teh tops?????? look at the ref"). Smooth pale points that take light
--     and shadow ("stars arent stark white ... shadow"; "should not be textured"; "they should
--     still be neon ish") around a Neon core, with a PointLight.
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
local HALF = 110 -- DigCube.LANDMARKS StarSpires: w, front, back
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0))
local R = Random.new(271130)

local C = {
    slab = Color3.fromRGB(16, 18, 30), slab2 = Color3.fromRGB(24, 28, 44),
    star = Color3.fromRGB(236, 242, 255), core = Color3.fromRGB(214, 228, 255), glow = Color3.fromRGB(196, 212, 255),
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
-- {x, z, leg: centre to end, w: a leg's width, turn}. The centre's height is set so the
-- lowest leg is about half buried. Packed close: neighbours' legs meet or cross.
local PODS = {
    {x = -4, z = 2, leg = 74, w = 44, turn = CFrame.Angles(.35, .5, .9)}, -- the great one
    {x = 50, z = 30, leg = 38, w = 21},
    {x = -52, z = 24, leg = 40, w = 22},
    {x = 44, z = -38, leg = 32, w = 18},
    {x = -42, z = -42, leg = 34, w = 19},
    {x = 6, z = 60, leg = 30, w = 16},
    {x = -72, z = -8, leg = 26, w = 14},
    {x = 74, z = -4, leg = 28, w = 15},
    {x = 18, z = -66, leg = 24, w = 13},
    {x = -26, z = 64, leg = 26, w = 14},
}
local BURY = .5 -- share of the lowest leg's drop that goes under the ground
local STEPS = {{at = 0, to = 1, w = 1}} -- one piece per leg: no steps
for i, pod in ipairs(PODS) do
    local g = "Tetrapod" .. i
    local turn = pod.turn or randomTurn()
    local low = 0
    for _, d in ipairs(TETRA) do low = math.min(low, turn:VectorToWorldSpace(d.Unit).Y) end
    local centre = Vector3.new(pod.x, -low * pod.leg * (1 - BURY), pod.z)
    local color = i % 3 == 0 and C.slab2 or C.slab
    for _, d in ipairs(TETRA) do
        local dir = turn:VectorToWorldSpace(d.Unit)
        local frame = along(centre, dir) * CFrame.Angles(0, R:NextNumber(0, math.pi / 3), 0)
        for _, s in ipairs(STEPS) do
            local a, b = s.at * pod.leg, s.to * pod.leg
            hex(g, "Leg", frame * CFrame.new(0, (a + b) / 2, 0), pod.w * s.w, b - a + .4, color)
        end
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
-- Where the stars sit, after the reference (owner: "why tf are teh stars on teh tops??????
-- look at the ref"; "do a mix ... crevices ... a few evne on top, in between angles"; "no
-- stars should be sitting at the far edges ... when there are litteral holes they can fil";
-- "some shoujld still be on top and a little out. BY JOVE JUST LOOK AT THE REF IMAGE"). In
-- the reference a big star is wedged at mid height between the great tetrapod and its
-- neighbour, in plain view; a small one sits high in the angle between the great one's legs;
-- two or three rest at the foot in front, half out, leaning on a leg; a couple lean on the
-- tetrapods behind. So each star has a role and a target enclosure: how many of thirteen
-- rays (eight round, four slanting up, one straight up) meet a leg within 1.6 star radii.
--   wedge: in a gap at mid height, enclosed but still seen (target 7);
--   top: high on the great tetrapod, in the angle between legs (target 6);
--   foot: on the ground at the pile's foot, half out, touching a leg (target 4); `front`
--     keeps it on the hub-facing side.
-- And every star is seen, as in the reference: a clear line from it to `view` (front: the
-- hub side; left, right, back: the other sides), to its middle or its upper half.
-- Among grid points over the pile (core clear of every leg, touching one, apart from other
-- stars, within `near` of the great tetrapod so none sit out at the far edges, seen from its
-- view) the one closest to the target wins, the nearer the centre the better. Tested against
-- the parts' real shapes.
-- {s: tip to tip across, role, target, view}
local STARS = {
    {s = 48, role = "wedge", target = 7, view = "front"}, {s = 44, role = "foot", target = 4, view = "front"},
    {s = 34, role = "top", target = 6, view = "front"}, {s = 40, role = "wedge", target = 7, view = "front"},
    {s = 32, role = "foot", target = 4, view = "front"}, {s = 26, role = "top", target = 5, view = "left"},
    {s = 30, role = "wedge", target = 6, view = "right"}, {s = 30, role = "foot", target = 4, view = "back"},
    {s = 26, role = "wedge", target = 7, view = "front"},
}
local VIEWS = {front = Vector3.new(0, 40, -320), back = Vector3.new(0, 40, 320),
    left = Vector3.new(-320, 40, 0), right = Vector3.new(320, 40, 0)}
local LIFTS = {wedge = {8, 16, 24}, top = {30, 40, 50, 60}, foot = {0}}
local NEAR = {wedge = 70, top = 40, foot = 72}
model.Parent = marks
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
local podModels = {}
for name, m in pairs(groups) do if name:match("^Tetrapod") then table.insert(podModels, m) end end
overlap.FilterDescendantsInstances = podModels
local probe = Instance.new("Part")
probe.Shape = Enum.PartType.Ball
probe.Anchored = true
probe.CanCollide = false
local function touches(at, r)
    probe.Size = Vector3.one * r * 1.7 -- about where its points reach
    probe.CFrame = F * CFrame.new(at)
    return #workspace:GetPartsInPart(probe, overlap) > 0
end
local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Include
cast.FilterDescendantsInstances = podModels
local RAYS = {}
for k = 0, 7 do
    local t = k * math.pi / 4
    table.insert(RAYS, Vector3.new(math.cos(t), 0, math.sin(t)))
    if k % 2 == 0 then table.insert(RAYS, Vector3.new(math.cos(t), 1, math.sin(t)).Unit) end
end
table.insert(RAYS, Vector3.yAxis)
-- A clear line from the star (its middle or upper half) to the viewpoint.
local function seen(at, r, view)
    for _, p in ipairs({at, at + Vector3.new(0, r * .45, 0)}) do
        local dir = (view - p).Unit
        local from = F * (p + dir * r * .35)
        if not workspace:Raycast(from, F:VectorToWorldSpace(view - p), cast) then return true end
    end
    return false
end
local placed = {}
local function nestle(st)
    local r = st.s / 2
    local best, bestCost = nil, math.huge
    local bestScore = 0
    local c = PODS[1]
    for gx = -84, 84, 6 do
        for gz = -84, 84, 6 do
            local dist = math.sqrt(gx * gx + gz * gz)
            if dist <= NEAR[st.role] then
                for _, lift in ipairs(LIFTS[st.role]) do
                    local at = Vector3.new(c.x + gx, r * .3 + lift, c.z + gz)
                    local free = true
                    for _, q in ipairs(placed) do
                        if (q.at - at).Magnitude < (q.r + r) * .8 then free = false break end
                    end
                    if free and not touches(at, r * .4) and touches(at, r) and seen(at, r, VIEWS[st.view]) then
                        local score = 0
                        local origin = F * at
                        for _, d in ipairs(RAYS) do
                            if workspace:Raycast(origin, F:VectorToWorldSpace(d) * r * 1.6, cast) then score += 1 end
                        end
                        local cost = math.abs(score - st.target) * 100 + dist
                        if cost < bestCost then best, bestCost, bestScore = at, cost, score end
                    end
                end
            end
        end
    end
    task.wait()
    if best then table.insert(placed, {at = best, r = r}) end
    return best or Vector3.new(c.x, r * .3, c.z), bestScore
end
local DIAG = {
    Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1),
    Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1),
}
local AXES = {Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis}
local rested = 0
for i, st in ipairs(STARS) do
    local g = "Star" .. i
    local r = st.s / 2
    local at, score = nestle(st)
    rested += score -- (sum of enclosure scores, for the report)
    local turn = randomTurn()
    local opts = {material = Enum.Material.SmoothPlastic, shadow = true} -- untextured, shaded points
    local core = part("Part", g, "Core", CFrame.new(at) * turn * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
        Vector3.one * r * .66, C.core, {material = Enum.Material.Neon, shadow = false}) -- the glow inside
    for _, d in ipairs(DIAG) do
        spike(g, along(at, turn:VectorToWorldSpace(d.Unit)) * CFrame.new(0, r * .18, 0), r * .5, r * .82, C.star, opts)
    end
    for _, d in ipairs(AXES) do
        spike(g, along(at, turn:VectorToWorldSpace(d)) * CFrame.new(0, r * .2, 0), r * .34, r * .5, C.star, opts)
    end
    local light = Instance.new("PointLight")
    light.Color = C.glow
    light.Brightness = 3
    light.Range = math.clamp(st.s * 1.8, 20, 56)
    light.Shadows = false
    light.Parent = core
end
model.Parent = nil
probe:Destroy()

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
return {parts = count, bytes = #snapshot.scenery, reach = worst, starsOnPods = rested}
