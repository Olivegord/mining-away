-- The Diamond biome's landmark (owner, Nov 27: "this is the diamond area one. it is a
-- cluster of these cool pointed black objects, with glowing stars nestled in between them,
-- and those small particle clouds"; reference: huge dark leaning slab-crystals with cut
-- tops, white star crystals glowing between them, flecks drifting in the air).
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.StarSpires, authored at (850, -850) facing +X like the colonnade; at
--   server start it moves to a Diamond biome picked from the world seed (DigCube.LANDMARKS,
--   landmarkSites, landmarkMove), whose footprint is never dug.
--   * spires: square slab-crystals in night slate, leaning, sunk into the ground, with a
--     cut (one wedge) or ridged (two wedges) top. The main one is about 115 studs long.
--   * stars: Neon compounds of three cubes (each turned 45 degrees about one axis), each
--     with a soft PointLight.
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
local R = Random.new(271127)

local C = {
    -- near black: the day light lifts these a long way toward blue
    slab = Color3.fromRGB(14, 16, 26), slab2 = Color3.fromRGB(22, 25, 38),
    cut = Color3.fromRGB(92, 104, 140),
    star = Color3.fromRGB(240, 244, 255), glow = Color3.fromRGB(196, 212, 255),
    puddle = Color3.fromRGB(44, 54, 84),
}

local model = Instance.new("Model")
model.Name = "StarSpires"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Diamond biome landmark after the owner's reference painting")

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

------------------------------------------------------------------ spires
-- {x, z: base point; len; w: side; lean (deg from upright); dir (deg, the way it leans);
--  tip: "cut" or "ridge"}
local SPIRES = {
    {x = -22, z = 6, len = 115, w = 24, lean = 44, dir = 8, tip = "cut"}, -- the great one
    {x = 26, z = 22, len = 82, w = 20, lean = 34, dir = 196, tip = "cut"},
    {x = -34, z = -4, len = 54, w = 20, lean = 62, dir = 172, tip = "cut"},
    {x = 46, z = -26, len = 40, w = 15, lean = 22, dir = 320, tip = "ridge"},
    {x = 8, z = 44, len = 50, w = 16, lean = 18, dir = 100, tip = "ridge"},
    {x = -40, z = 40, len = 36, w = 14, lean = 40, dir = 140, tip = "cut"},
    {x = 60, z = 30, len = 30, w = 13, lean = 50, dir = 20, tip = "cut"},
    {x = -6, z = -40, len = 22, w = 11, lean = 58, dir = 250, tip = "ridge"},
    {x = 58, z = -58, len = 18, w = 10, lean = 12, dir = 0, tip = "ridge"},
    {x = -62, z = -50, len = 24, w = 12, lean = 30, dir = 210, tip = "cut"},
    {x = -66, z = 58, len = 20, w = 11, lean = 66, dir = 90, tip = "cut"},
    {x = 30, z = 62, len = 26, w = 12, lean = 28, dir = 60, tip = "ridge"},
}
for i, s in ipairs(SPIRES) do
    local g = "Spire" .. i
    local dir = math.rad(s.dir)
    -- lean toward (cos dir, sin dir) in the local x,z plane, then spin about its own axis
    local axis = Vector3.new(math.cos(dir), 0, math.sin(dir))
    local frame = CFrame.new(s.x, 0, s.z)
        * CFrame.fromAxisAngle(axis:Cross(Vector3.yAxis).Unit, -math.rad(s.lean))
        * CFrame.Angles(0, R:NextNumber(0, math.pi / 2), 0)
    local sink = s.w * .55
    local top = s.len - sink
    part("Part", g, "Body", frame * CFrame.new(0, top / 2 - sink / 2, 0), Vector3.new(s.w, s.len, s.w),
        i % 3 == 0 and C.slab2 or C.slab)
    if s.tip == "cut" then
        local h = s.w * .62
        part("WedgePart", g, "Cut", frame * CFrame.new(0, top + h / 2, 0), Vector3.new(s.w, h, s.w), C.slab2)
    else
        local h = s.w * .8
        part("WedgePart", g, "Ridge", frame * CFrame.new(0, top + h / 2, -s.w / 4), Vector3.new(s.w, h, s.w / 2), C.slab2)
        part("WedgePart", g, "Ridge", frame * CFrame.new(0, top + h / 2, s.w / 4) * CFrame.Angles(0, math.pi, 0),
            Vector3.new(s.w, h, s.w / 2), C.slab2)
    end
    -- a pale band where the cut catches the light
    part("Part", g, "Rim", frame * CFrame.new(0, top - .3, 0), Vector3.new(s.w + .3, .6, s.w + .3), C.cut)
end

------------------------------------------------------------------ stars
-- {x, y, z, size}: nestled between the spires, low, one high on the great spire's flank
local STARS = {
    {x = -36, y = 9, z = -14, s = 15}, {x = 14, y = 8, z = -22, s = 13}, {x = 2, y = 34, z = 4, s = 10},
    {x = -54, y = 6, z = 22, s = 9}, {x = 40, y = 7, z = 6, s = 11}, {x = 54, y = 4, z = -40, s = 7},
    {x = -14, y = 5, z = 34, s = 8}, {x = 22, y = 22, z = 30, s = 7}, {x = -70, y = 4, z = -28, s = 6},
}
for i, st in ipairs(STARS) do
    local g = "Star" .. i
    local at = CFrame.new(st.x, st.y, st.z) * CFrame.Angles(R:NextNumber(0, 1), R:NextNumber(0, 6.28), R:NextNumber(0, 1))
    local opts = {material = Enum.Material.Neon, shadow = false}
    -- a small core and four spindles along a cube's diagonals: eight points
    local core = part("Part", g, "Core", at * CFrame.Angles(math.pi / 4, math.pi / 4, 0), Vector3.one * st.s * .42, C.star, opts)
    for _, d in ipairs({Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1)}) do
        local axis = at:VectorToWorldSpace(d.Unit)
        local spindle = CFrame.lookAt(at.Position, at.Position + axis) * CFrame.Angles(0, 0, math.pi / 4)
        part("Part", g, "Point", spindle, Vector3.new(st.s * .2, st.s * .2, st.s), C.star, opts)
    end
    local light = Instance.new("PointLight")
    light.Color = C.glow
    light.Brightness = 1.6
    light.Range = math.clamp(st.s * 2.6, 14, 40)
    light.Shadows = false
    light.Parent = core
end

------------------------------------------------------------------ particle clouds
local CLOUDS = {
    {x = -20, y = 40, z = -10, size = Vector3.new(50, 30, 40)},
    {x = 30, y = 26, z = 24, size = Vector3.new(34, 24, 30)},
    {x = -48, y = 18, z = 30, size = Vector3.new(28, 18, 26)},
    {x = 36, y = 14, z = -36, size = Vector3.new(30, 16, 26)},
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
for _, p in ipairs({{x = 0, z = -56, w = 70, d = 18}, {x = -40, z = -64, w = 30, d = 10}, {x = 48, z = -14, w = 22, d = 30}}) do
    part("Part", "Puddles", "Puddle", CFrame.new(p.x, .1, p.z), Vector3.new(p.w, .3, p.d), C.puddle,
        {reflect = .35, shadow = false})
end

model.PrimaryPart = groups.Spire1:FindFirstChild("Body")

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
