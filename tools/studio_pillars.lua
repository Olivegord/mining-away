-- The Ruby landmark (owner, Dec 6: "more enviroment stuff. using the same method used to build
-- the arches, build these in the same style. these will be in the ruby area. the purple area
-- will hold the arches currently in ruby. but same rock, and make sure to capture the tilt,
-- ruined aesthetic, voxel size of other builds, and smaller structures at the bottom";
-- reference: a colossal flat pillar shaped like a rail, two raised edges and a groove down its
-- face, a round notch bitten from its top, leaning hard to one side, straight, its foot
-- thickening toward the viewer,
-- broken slabs fallen against its base; a smaller twin behind it; thin poles leaning; low
-- broken huts with doorways and stub posts in the grass).
--
-- Built the way the colonnade and aqueduct are (tools/studio_colonnade.lua,
-- tools/studio_aqueduct.lua): plain anchored SmoothPlastic Parts in their four greys, every
-- face made of upright strips VOX (1.25) studs wide whose tops are ragged, so the broken
-- edges step like the arches' walls. All one colour (owner: "no OTHER COLORS"). A pillar's
-- cross-section is read strip by strip: the two rails stand proud, the panels between are
-- set back, one narrow groove is set deep. Its top follows the round notch. Panel lines are indents (owner:
-- "none of the grey lines. those are just indents"). No break and no bend: one straight
-- leaning slab whose foot thickens front to back (owner: "that is just it gettign thicker at
-- the base"; "it should be getting tehicker ON THAT plane. not sideways").
-- Every piece reaches ROOT under the ground and nothing loose lies on it (owner: "all
-- structures should extend underground ... so you can mine under and even around them").
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.Pillars, authored at (-700, 500) facing +X like the others; at server start
--   it moves to a Ruby biome (DigCube.LANDMARKS, landmarkSites, landmarkMove); its footprint
--   digs like any ground. The colonnade and aqueduct move to Violet (DigCube.LANDMARKS).
-- shared.Pillars = {snapshot, apply, undo}; export snapshot.scenery to scenery.b64 with
-- tools/studio_snapshot_export.py and mirror it with tools/refresh_pillars.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing")
assert(not marks:FindFirstChild("Pillars"), "Pillars already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(-700, GROUND, 500)
local W, FRONT, BACK = 150, 56, 70 -- DigCube.LANDMARKS Pillars
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0)) -- local -Z faces the hub
local R = Random.new(61206)
local VOX = 1.25
local ROOT = 24 -- DigCube.LANDMARK_ROOT: every piece reaches this far under the ground

-- The colonnade's palette.
-- One colour for the whole landmark (owner: "no OTHER COLORS"): the colonnade's paper.
local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
    soot = Color3.fromRGB(78, 73, 72),
}
C.rock = C.paper

local model = Instance.new("Model")
model.Name = "Pillars"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Ruby landmark: two leaning notched pillars, fallen slabs and small ruins, built like the colonnade")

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
local function part(frame, g, name, cf, size, color, shape)
    local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
    p.Name = name
    if shape ~= "Wedge" then p.Shape = shape or Enum.PartType.Block end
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
    -- an upright box from y0 to y1, x across, z depth (local -z is the face)
    function k.box(g, name, x, z, w, d, y0, y1, color)
        return part(frame, g, name, CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(w, y1 - y0, d), color)
    end
    function k.part(g, name, cf, size, color, shape) return part(frame, g, name, cf, size, color, shape) end
    return k
end

------------------------------------------------------------------ the slab
-- A length of the rail-shaped slab from y0 to y1 in its own frame: width wd across x, depth
-- dp (back flush at +dp/2, face toward -z). `topAt(x)` and `bottomAt(x)` give each strip its
-- ragged ends; `chip` walks the outer strips up in runs with gaps.
local function slab(k, g, wd, dp, y0, y1, topAt, bottomAt, opts)
    opts = opts or {}
    local n = math.max(3, math.floor(wd / VOX + .5))
    local step = wd / n
    local groove = opts.groove or math.floor(n * .44) + 1 -- the narrow deep groove, a little left of middle
    -- Panel lines are indents (owner: "none of the grey lines. those are just indents"): a
    -- panel strip is set back INDENT for the band's height, and the strips at a rectangle's
    -- sides for its whole height.
    local INDENT = math.min(.9, dp * .08)
    local cuts = {} -- strip index -> {{ya, yb}, ...}
    local function cut(i, a, b) cuts[i] = cuts[i] or {}; table.insert(cuts[i], {a, b}) end
    for _, band in ipairs(opts.bands or {}) do
        local y, ya = band[1], band[2]
        for _, span in ipairs({{2, groove - 2}, {groove + 2, n - 1}}) do
            -- the panel's strips (past the rails, short of the groove)
            local a, b = span[1], span[2]
            while a <= n and math.abs(-wd / 2 + (a - .5) * step) / (wd / 2) > .76 do a += 1 end
            while b >= 1 and math.abs(-wd / 2 + (b - .5) * step) / (wd / 2) > .76 do b -= 1 end
            for i = a, b do
                cut(i, y, y + VOX * .6)
                if ya then cut(i, ya, ya + VOX * .6) end
            end
            if ya and b > a then cut(a, y, ya + VOX * .6); cut(b, y, ya + VOX * .6) end
        end
    end
    for i = 1, n do
        local x = -wd / 2 + (i - .5) * step
        local u = math.abs(x) / (wd / 2)
        local d, color = dp * .62, C.rock
        if u > .76 then d = dp end
        if i == groove then d = dp * .34 end -- the groove: a deep indent in the panel's own stone
        local name = d == dp and "Rail" or (i == groove and "Groove" or "Panel")
        local top = topAt(x) + R:NextNumber(-.4, .4)
        local bottom = bottomAt(x)
        local function run(a, b, depth)
            if b > a + .05 then k.box(g, name, x, dp / 2 - depth / 2, step + .02, depth, a, b, color) end
        end
        if top > bottom + .5 then
            local list = cuts[i] or {}
            table.sort(list, function(p, q) return p[1] < q[1] end)
            local y = bottom
            for _, c in ipairs(list) do
                local a, b = math.max(c[1], bottom), math.min(c[2], top)
                if b > a and a >= y then run(y, a, d); run(a, b, d - INDENT); y = b
                elseif b > y then run(y, b, d - INDENT); y = b end
            end
            run(y, top, d)
            local fl = opts.flare
            if fl and bottom < fl.y0 then
                -- the foot thickens toward the hub (front to back, owner: "it should be getting
                -- tehicker ON THAT plane"): a block of fl.ext under the ground, then a wedge
                -- whose face slopes back to the strip's face over fl.h
                local front = dp / 2 - d
                k.box(g, "Foot", x, front - fl.ext / 2, step + .02, fl.ext, bottom, fl.y0, color)
                k.part(g, "Foot", CFrame.new(x, fl.y0 + fl.h / 2, front - fl.ext / 2), -- (a WedgePart's slope falls toward -Z)
                    Vector3.new(step + .02, fl.h, fl.ext), color, "Wedge")
            end
        end
    end
end

-- A whole pillar, reaching ROOT under the ground: one straight slab leaning `lean` (owner:
-- "NO BEND ... the entier stucture is straight and leaning"), the round notch bitten from its
-- top, its foot thickening toward the hub over `foot` studs above the ground. h is above the
-- ground; width wd, depth dp.
local function pillar(name, at, yaw, h, wd, dp, lean, back, foot)
    local root = CFrame.new(at.X, -ROOT, at.Z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(back or 0, 0, 0) * CFrame.Angles(0, 0, lean)
    local K = kit(root)
    local hu = h + ROOT
    local nr = wd * .34
    local function top(x)
        local t = hu
        if math.abs(x) < nr then t -= math.sqrt(nr * nr - x * x) end
        if math.abs(x) > wd / 2 - 2.6 then t -= R:NextNumber(0, 4) end -- worn corners
        return t
    end
    slab(K, name, wd, dp, 0, hu, top, function() return 0 end,
        {bands = {{hu * .55, hu * .72}, {hu * .9}}, flare = {y0 = ROOT, h = foot, ext = dp * 1.1}})
    return root, hu
end

------------------------------------------------------------------ the landmark
local ground = kit(CFrame.new())

-- The great pillar: about 240 studs, leaning hard to the hub's right and a little away.
local GREAT_H, GREAT_W, GREAT_D = 240, 38, 14
pillar("Great", Vector3.new(34, 0, 8), math.rad(6), GREAT_H, GREAT_W, GREAT_D, math.rad(10), math.rad(-2.5), 36)
-- Its twin behind and to the right: about 110 studs.
pillar("Twin", Vector3.new(-62, 0, 44), math.rad(-12), 110, 17, 8, math.rad(4.5), math.rad(-1.5), 16)

-- Fallen slabs: lengths of the same slab, broken across the top, lying against the great foot;
-- each goes on down into the ground as an upright buried length (so digging finds it).
local function fallen(g, cf, len, wd, dp)
    local K = kit(cf)
    local function topAt(x) return len - R:NextNumber(0, 6) * (1 - math.abs(x) / wd) - R:NextNumber(0, 3) end
    slab(K, g, wd, dp, 0, len, topAt, function() return -2 end)
    local foot = cf.Position
    local yaw = select(2, cf:ToEulerAnglesYXZ())
    local B = kit(CFrame.new(foot.X, -ROOT, foot.Z) * CFrame.Angles(0, yaw, 0))
    slab(B, g, wd, dp, 0, ROOT + foot.Y + 1, function() return ROOT + foot.Y + 1 end, function() return 0 end)
end
fallen("Fallen", CFrame.new(70, -2, 4) * CFrame.Angles(0, math.rad(20), 0) * CFrame.Angles(math.rad(8), 0, math.rad(62)), 38, 15, 6.5)
fallen("Fallen", CFrame.new(10, -2.5, -16) * CFrame.Angles(0, math.rad(-18), 0) * CFrame.Angles(math.rad(-6), 0, math.rad(-58)), 32, 13, 6)
fallen("Fallen", CFrame.new(-92, -1.5, 18) * CFrame.Angles(0, math.rad(-70), 0) * CFrame.Angles(0, 0, math.rad(84)), 24, 10, 5)

-- Thin poles leaning by the twin, driven deep into the ground.
for _, p in ipairs({{-84, 52, 46, -.2, -.12}, {-89, 48, 38, -.3, .05}, {-94, 56, 30, -.12, .18}}) do
    local len = p[3] + ROOT + 2
    ground.part("Poles", "Pole", CFrame.new(p[1], 0, p[2]) * CFrame.Angles(p[5], 0, -p[4]) * CFrame.new(0, len / 2 - ROOT - 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
        Vector3.new(len, 1.25, 1.25), C.rock, Enum.PartType.Cylinder)
end

-- Small ruins at player scale: low walls of VOX strips with ragged tops and broken ends,
-- doorways under a lintel or gone, corner posts.
local function ruinWall(g, cf, len, h, doors, brokenEnd)
    local K = kit(cf)
    local x = -len / 2
    while x < len / 2 - 1e-3 do
        local b = math.min(x + VOX, len / 2)
        local mid = (x + b) / 2
        local top = h + R:NextNumber(-1.2, .6)
        local d = (len / 2) - mid
        if brokenEnd == 1 and d < 7 then top -= (7 - d) * R:NextNumber(.8, 1.6) end
        if brokenEnd == -1 and mid + len / 2 < 7 then top -= (7 - (mid + len / 2)) * R:NextNumber(.8, 1.6) end
        local bottom = -ROOT
        for _, door in ipairs(doors or {}) do
            if math.abs(mid - door[1]) < door[2] / 2 then
                -- a doorway: the wall goes on under its sill
                K.box(g, "Footing", mid, 0, b - x + .02, 2.6, -ROOT, -.2, C.rock)
                bottom = door[3] and 8 or top
            end
        end
        if top > bottom + .5 then K.box(g, "Strip", mid, 0, b - x + .02, 2.6, bottom, top, C.rock) end
        x = b
    end
    for _, door in ipairs(doors or {}) do
        if door[3] then K.box(g, "Lintel", door[1], 0, door[2] + 2.4, 3, 7.6, 9, C.rock) end
    end
end
local function post(g, x, z, h)
    ground.box(g, "Post", x, z, 2.5, 2.5, -ROOT, h, C.rock)
    ground.part(g, "Cap", CFrame.new(x, h + .5, z) * CFrame.Angles(0, R:NextNumber(0, 1), R:NextNumber(-.15, .15)), Vector3.new(3.2, 1.25, 3.2), C.rock)
end
-- Hut A, right of the twin: three walls standing, the hub side with a doorway.
do
    local cx, cz = -112, -8
    ruinWall("HutA", CFrame.new(cx, 0, cz - 8), 22, 12, {{-3, 5, true}}, 1)
    ruinWall("HutA", CFrame.new(cx - 11, 0, cz) * CFrame.Angles(0, math.pi / 2, 0), 16, 11, {{2, 4.5, false}})
    ruinWall("HutA", CFrame.new(cx + 11, 0, cz) * CFrame.Angles(0, math.pi / 2, 0), 16, 9, nil, -1)
    post("HutA", cx - 11, cz - 8, 13.5)
    post("HutA", cx + 11, cz - 8, 10)
    post("HutA", cx - 11, cz + 8, 12)
end
-- Hut B, smaller, behind it: two walls and a doorway.
do
    local cx, cz = -134, 26
    ruinWall("HutB", CFrame.new(cx, 0, cz - 6), 14, 10, {{1, 4.5, true}}, -1)
    ruinWall("HutB", CFrame.new(cx + 7, 0, cz) * CFrame.Angles(0, math.pi / 2, 0), 12, 8, nil, 1)
    post("HutB", cx + 7, cz - 6, 11)
end
-- Stub posts in the grass: a short row past hut A and a pair at the far left.
for i, p in ipairs({{-100, -30, 6}, {-108, -34, 4.5}, {-126, -30, 7}, {120, -12, 8}, {128, -6, 5.5}, {108, 30, 4}}) do
    post("Posts", p[1], p[2], p[3])
end
-- A low broken wall far left, the other side of the great foot.
ruinWall("WallLeft", CFrame.new(112, 0, 14) * CFrame.Angles(0, math.rad(-8), 0), 20, 7, {{4, 5, false}}, 1)

model.PrimaryPart = groups.Great:FindFirstChildWhichIsA("BasePart")

------------------------------------------------------------------ checks
local worstX, worstFront, worstBack, top = 0, 0, 0, 0
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local s = d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, -s.Y, s.Z), Vector3.new(s.X, -s.Y, -s.Z), Vector3.new(-s.X, s.Y, -s.Z),
            Vector3.new(-s.X, s.Y, s.Z), Vector3.new(s.X, -s.Y, s.Z), Vector3.new(s.X, s.Y, -s.Z), Vector3.new(-s.X, -s.Y, -s.Z)}) do
            local p = F:PointToObjectSpace(d.CFrame:PointToWorldSpace(c))
            worstX, top = math.max(worstX, math.abs(p.X)), math.max(top, p.Y)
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
    assert(not marks:FindFirstChild("Pillars"), "Pillars appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Pillars")
    model.Parent = marks
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    model.Parent = nil
end
shared.Pillars = {snapshot = snapshot, apply = apply, undo = undo, model = model}
return {parts = count, bytes = #snapshot.scenery, reach = {worstX, worstFront, worstBack}, top = top}
