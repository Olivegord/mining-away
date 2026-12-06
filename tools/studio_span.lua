-- The broken arch (owner, Dec 6: "this can also be used anywhere really"; reference: one great
-- heavy arch of pale stone, faceted along its crest into two peaks, a round opening under a
-- proud ring, one thick leg running down to the ground in a long diagonal; its other leg has
-- broken away and leans out, a ringed column with a hooked broken end; past it a second ringed
-- column leans alone; angular shards stand in the ground round the feet).
--
-- Built the way the other landmarks are (tools/studio_colonnade.lua, studio_aqueduct.lua,
-- studio_pillars.lua): plain anchored SmoothPlastic Parts in their greys. The mass is upright
-- strips VOX (1.25) studs wide, each from the opening's ring (or under the ground) to a crest
-- that rises to two peaks; the crest's last few studs are set back (a bevel), lit or shaded by
-- which way the crest slopes, so the faces read as facets. The ring is a proud band of the same
-- strips. Columns are square drums with wider rings. Everything that meets the ground goes on
-- ROOT under it and the shards are long blades mostly buried (owner, Dec 6: "all structures
-- should extend underground ... so you can mine under and even around them").
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.Span, authored at (-450, 300) facing +X like the others; at server start it
--   moves to whatever biome the other landmarks left (DigCube.LANDMARKS kinds).
-- shared.Span = {snapshot, apply, undo}; export with tools/studio_snapshot_export.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing")
assert(not marks:FindFirstChild("Span"), "Span already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(-450, GROUND, 300)
local W, FRONT, BACK = 130, 40, 40 -- DigCube.LANDMARKS Span
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0)) -- local -Z faces the hub
local R = Random.new(61208)
local VOX = 1.25
local ROOT = 24 -- DigCube.LANDMARK_ROOT

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
}
-- One colour for the whole landmark, as the pillars (owner, Dec 6: "no OTHER COLORS"):
-- the faces read by their shading alone.
for k in pairs(C) do C[k] = C.paper end

local model = Instance.new("Model")
model.Name = "Span"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Landmark for any biome: a broken faceted arch on one leg, its other leg fallen away, built like the colonnade")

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
local function part(g, name, cf, size, color)
    local p = Instance.new("Part")
    p.Name = name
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
    p.CFrame = F * cf
    p.Parent = group(g)
    count += 1
    return p
end
-- Positions are given as seen from the hub: v grows to the viewer's right (local -X).
local function at(v, y, z) return CFrame.new(-v, y, z or 0) end
local function box(g, name, v, z, w, d, y0, y1, color)
    return part(g, name, at(v, (y0 + y1) / 2, z), Vector3.new(w, y1 - y0, d), color)
end

------------------------------------------------------------------ the mass
local D = 26 -- depth of the mass
local RING_T, RING_PROUD = 6, .6
local CX, CY, CR = -5, 18, 38 -- the opening: centre (v, y) and radius
local LEFT, RIGHT = -58, 62 -- the broken left end and the right foot's outer edge
-- the crest: two peaks and the slopes either side (piecewise straight, so the facets are flat)
local CREST = {{LEFT, 64}, {-34, 88}, {-20, 101}, {-5, 90}, {12, 105}, {24, 92}, {50, 34}, {RIGHT, 0}}
local function crest(v)
    for i = 1, #CREST - 1 do
        local a, b = CREST[i], CREST[i + 1]
        if v >= a[1] and v <= b[1] then
            local t = (v - a[1]) / (b[1] - a[1])
            return a[2] + (b[2] - a[2]) * t, b[2] > a[2]
        end
    end
    return 0, false
end
local function intrados(v)
    local d = v - CX
    if math.abs(d) >= CR then return nil end
    return CY + math.sqrt(CR * CR - d * d)
end

local v = LEFT
while v < RIGHT - 1e-3 do
    local b = math.min(v + VOX, RIGHT)
    local mid = (v + b) / 2
    local w = b - v + .02
    local top, rising = crest(mid)
    top += R:NextNumber(-.5, .5)
    local bottom
    local ring = intrados(mid)
    if ring then
        -- over the opening: the proud ring, then the mass above it
        box("Ring", "Voussoir", mid, 0, w, D + RING_PROUD * 2, ring, ring + RING_T, C.bone)
        bottom = ring + RING_T
    elseif mid > CX then
        bottom = -ROOT -- the standing leg, down into the ground
        if mid < CX + CR + RING_T then
            -- the ring runs down the leg's inner face to the ground
            box("Ring", "Voussoir", mid, 0, w, D + RING_PROUD * 2, -ROOT, CY, C.bone)
            bottom = CY
        end
    else
        -- the broken left end, past the opening: ragged where the fallen leg tore away,
        -- with a round bite under it (the reference's notch)
        local u = (mid - LEFT) / (CX - CR - LEFT) -- 0 at the end, 1 at the opening
        bottom = 30 + (1 - u) * 14 + math.sin(u * math.pi) * 9 + R:NextNumber(-2.5, 2.5)
    end
    if top > bottom + .5 then
        local bevel = math.min(4, (top - bottom) * .4)
        box("Mass", "Strip", mid, 0, w, D, bottom, top - bevel, C.paper)
        box("Mass", "Crest", mid, 0, w, D * .78, top - bevel, top, rising and C.bone or C.stone)
    end
    v = b
end
-- The faces of the leg's long diagonal back: a second bevel step so it reads as a facet.
for _, s in ipairs({{30, 70, 6}}) do
    local vv = s[1]
    while vv < s[2] - 1e-3 do
        local mid = vv + VOX / 2
        local top = crest(mid)
        if top > 1 then box("Mass", "Facet", mid, 0, VOX + .02, D * .9, math.max(-ROOT, top - s[3] - 4), top - s[3], C.stone) end
        vv += VOX
    end
end

------------------------------------------------------------------ the columns
-- A ringed column from its foot (v, under the ground) leaning `lean` (radians, + to the viewer's
-- left), `len` long above the ground, with wider rings every `every` studs and a broken top.
local function column(g, foot, lean, len, side, every, hook)
    local axis = CFrame.new(-foot, 0, 0) * CFrame.Angles(0, 0, lean) -- + lean tips toward local +X, the viewer's left
    local below = ROOT / math.cos(lean) + 2
    local function seg(name, y0, y1, w, color, z)
        part(g, name, axis * CFrame.new(0, (y0 + y1) / 2, z or 0), Vector3.new(w, y1 - y0, w), color)
    end
    seg("Shaft", -below, len - 3, side, C.paper)
    local y = 5
    while y < len - 6 do
        seg("Ring", y, y + 1.25, side + 2.5, C.bone)
        seg("Ring", y + 2.5, y + 3.75, side + 1.25, C.stone)
        y += every
    end
    -- the broken top: blocks stepping off at a slant
    for s = 0, 2 do
        part(g, "Break", axis * CFrame.new((s - 1) * 1.6, len - 3 + s * 2.2, R:NextNumber(-.6, .6)) * CFrame.Angles(0, R:NextNumber(-.2, .2), R:NextNumber(-.35, .35)),
            Vector3.new(side - s * 1.8, 2.5, side * .9), s == 0 and C.paper or C.bone)
    end
    if hook then
        -- the hooked end: a short curl of blocks turning back over the column's top
        for s = 1, 5 do
            local th = s * .42
            part(g, "Hook", axis * CFrame.new(-math.sin(th) * 7 + 3, len + math.cos(th) * 7 - 4, 0) * CFrame.Angles(0, 0, th),
                Vector3.new(side * .8, 3.75, side * .8), C.bone)
        end
    end
end
-- the fallen leg, leaning out to the left from under the broken end
column("Leg", -50, math.rad(34), 66, 9, 9, true)
-- the lone column past it, leaning the other way
column("Column", -104, math.rad(-18), 46, 7.5, 8, false)

------------------------------------------------------------------ shards
-- Angular blades standing in the ground round the feet, mostly buried.
for _, s in ipairs({{-90, -6, 5}, {-80, 8, 3.5}, {-62, -10, 4}, {-30, -14, 3}, {40, -16, 4.5}, {58, 12, 6}, {70, -4, 5.5}, {78, 10, 3.5}, {-112, 10, 3}}) do
    local h = s[3]
    local tilt = R:NextNumber(.25, .6) * (R:NextNumber() < .5 and -1 or 1)
    local len = (ROOT + h) / math.cos(tilt) + 2
    local cf = at(s[1], 0, s[2]) * CFrame.Angles(R:NextNumber(-.3, .3), R:NextNumber(0, math.pi), tilt)
    -- the blade's top end stands h above the ground
    part("Shards", "Shard", cf * CFrame.new(0, h - len / 2, 0) * CFrame.Angles(0, R:NextNumber(0, 1.5), 0),
        Vector3.new(R:NextNumber(3.75, 6.25), len, R:NextNumber(1.25, 3.75)), R:NextNumber() < .5 and C.bone or C.stone)
end

model.PrimaryPart = groups.Mass:FindFirstChildWhichIsA("BasePart")

------------------------------------------------------------------ checks
local worstX, worstFront, worstBack, top, low = 0, 0, 0, 0, 0
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local s = d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, -s.Y, s.Z), Vector3.new(s.X, -s.Y, -s.Z), Vector3.new(-s.X, s.Y, -s.Z),
            Vector3.new(-s.X, s.Y, s.Z), Vector3.new(s.X, -s.Y, s.Z), Vector3.new(s.X, s.Y, -s.Z), Vector3.new(-s.X, -s.Y, -s.Z)}) do
            local p = F:PointToObjectSpace(d.CFrame:PointToWorldSpace(c))
            worstX, top, low = math.max(worstX, math.abs(p.X)), math.max(top, p.Y), math.min(low, p.Y)
            worstFront, worstBack = math.max(worstFront, -p.Z), math.max(worstBack, p.Z)
        end
    end
end
assert(worstX < W and worstFront < FRONT and worstBack < BACK,
    string.format("Outside the footprint: %.1f, front %.1f, back %.1f", worstX, worstFront, worstBack))

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({model}))}

local function apply()
    assert(not model.Parent, "Already installed")
    assert(not marks:FindFirstChild("Span"), "Span appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Span")
    model.Parent = marks
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    model.Parent = nil
end
shared.Span = {snapshot = snapshot, apply = apply, undo = undo, model = model}
return {parts = count, bytes = #snapshot.scenery, reach = {worstX, worstFront, worstBack}, top = top, low = low}
