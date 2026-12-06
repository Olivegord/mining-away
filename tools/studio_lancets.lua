-- The Quartz landmark (owner, Dec 6: "ok make this and its smaller conuterpart for the amber
-- area", then "i meant quartz"; reference: a tall pointed gothic window frame standing in still
-- water, two pointed lancets inside it under the outer arch, a centre mullion and two thin
-- uprights rising into the lancets' points, its legs on plain square plinths (the right one
-- larger, stepped); a smaller twin beside it with one mullion, half sunk into a broken block
-- that pale plants grow over; a loose block in the water).
--
-- Built the way the colonnade, aqueduct and pillars are (tools/studio_colonnade.lua,
-- studio_aqueduct.lua, studio_pillars.lua): plain anchored SmoothPlastic Parts in their greys;
-- legs and walls of upright strips VOX (1.25) studs wide, every arc of voussoir blocks two
-- voxels long, tracery one voxel thick. Ruined: the centre mullion is snapped (its top hangs
-- from the lancets, a stub stands below), one upright is broken short, the frame is chipped.
-- Every piece that meets the ground goes on ROOT under it, and nothing loose or flat lies on
-- the ground (owner, Dec 6: "all structures should extend underground ... remove any flat
-- bases ... so you can mine under and even around them"), so the reference's pool is left out.
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.Lancets, authored at (-450, -450) facing +X like the others; at server start
--   it moves to a Quartz biome (DigCube.LANDMARKS); its footprint digs like any ground.
-- shared.Lancets = {snapshot, apply, undo}; export with tools/studio_snapshot_export.py and
-- mirror it with tools/refresh_lancets.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing")
assert(not marks:FindFirstChild("Lancets"), "Lancets already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(-450, GROUND, -450)
local W, FRONT, BACK = 80, 56, 42 -- DigCube.LANDMARKS Lancets
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0)) -- local -Z faces the hub; local -X is the hub's right
local R = Random.new(61207)
local VOX = 1.25
local ROOT = 24 -- DigCube.LANDMARK_ROOT: every piece that meets the ground goes on this far under it

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
    soot = Color3.fromRGB(78, 73, 72), water = Color3.fromRGB(126, 172, 222),
    leaf = Color3.fromRGB(214, 226, 230),
}
-- One colour for the whole landmark, as the pillars (owner, Dec 6: "no OTHER COLORS"):
-- the faces read by their shading alone.
for k in pairs(C) do C[k] = C.paper end

local model = Instance.new("Model")
model.Name = "Lancets"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Quartz landmark: a gothic window frame and its smaller twin in a still pool, built like the colonnade")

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
    function k.part(g, name, cf, size, color, shape) return part(frame, g, name, cf, size, color, shape) end
    return k
end

------------------------------------------------------------------ pieces
-- One side of a pointed (equilateral) arch: centreline from the springing (sx, S) up to the
-- apex, on a circle of radius rad centred across the opening at (cx, S). Blocks about two
-- voxels long, `t` thick, `d` deep, set at z.
local function pointedSide(k, g, cx, sx, S, rad, t, d, z, color, skip)
    local a0 = math.atan2(0, sx - cx) -- the springing's angle about the centre
    local apexX = (cx + sx) / 2
    local apexY = S + math.sqrt(rad * rad - (apexX - cx) ^ 2)
    local a1 = math.atan2(apexY - S, apexX - cx)
    local n = math.max(3, math.ceil(math.abs(a1 - a0) * rad / (2 * VOX)))
    local step = (a1 - a0) / n
    for s = 0, n - 1 do
        if not (skip and skip(s, n)) then
            local th = a0 + (s + .5) * step
            k.part(g, "Voussoir", CFrame.new(cx + math.cos(th) * rad, S + math.sin(th) * rad, z) * CFrame.Angles(0, 0, th + math.pi / 2),
                Vector3.new(math.abs(step) * rad * 1.08, t, d), color)
        end
    end
    return apexY
end
-- A pointed arch over the centreline span x0..x1 at springing S: both sides.
local function pointed(k, g, x0, x1, S, t, d, z, color, skipL, skipR)
    local rad = x1 - x0
    pointedSide(k, g, x1, x0, S, rad, t, d, z, color, skipL)
    return pointedSide(k, g, x0, x1, S, rad, t, d, z, color, skipR)
end
-- An upright of VOX strips from y0 to y1, `w` wide; chipped strips walk up with gaps.
local function upright(k, g, x, w, d, z, y0, y1, colorOut, colorIn, chip)
    local n = math.max(1, math.floor(w / VOX + .5))
    local step = w / n
    for i = 1, n do
        local sx = x - w / 2 + (i - .5) * step
        local color = (i == 1 or i == n) and colorOut or colorIn
        local top = y1 + (n > 1 and R:NextNumber(-.3, .3) or 0)
        if chip and (i == 1 or i == n) then
            local y = y0
            while y < top - .5 do
                local run = math.min(R:NextNumber(8, 26), top - y)
                k.box(g, "Strip", sx, z, step + .02, d, y, y + run, color)
                y += run + (R:NextNumber() < .3 and R:NextNumber(1.25, 3) or 0)
            end
        else
            k.box(g, "Strip", sx, z, step + .02, d, y0, top, color)
        end
    end
end
-- A plinth of VOX strips: a block w wide, dd deep, h high, with a ragged worn top.
local function plinth(k, g, x, z, w, dd, y0, h, color, worn)
    local n = math.max(1, math.floor(w / VOX + .5))
    local step = w / n
    for i = 1, n do
        local sx = x - w / 2 + (i - .5) * step
        local top = y0 + h + R:NextNumber(-.25, .25) - (worn and worn(sx) or 0)
        k.box(g, "Plinth", sx, z, step + .02, dd, y0, top, color)
    end
end
-- Broken blocks stepping off a snapped end at y (up = +1 on a stub, -1 under a hanging piece).
local function breakOff(k, g, x, y, up, w, d)
    for s = 0, 1 do
        k.part(g, "Break", CFrame.new(x + (s * .5 + .2) * (s % 2 == 0 and 1 or -1), y + up * (.6 + s * 1.2), 0)
            * CFrame.Angles(R:NextNumber(-.2, .2), 0, R:NextNumber(-.4, .4)), Vector3.new(w + .4 - s * .4, 1.4, d * .9), C.bone)
    end
end

-- A gothic window frame: outer half-span A, legs standing on plinths to the springing S,
-- frame t thick and d deep. `full` adds the two inner lancets and their uprights.
local function window(g, frame, A, S, t, d, full)
    local k = kit(frame)
    local foot = 0
    -- plinths: the right one (local -X, the hub's right) large and stepped, the left plain
    plinth(k, g, -A, 0, t * 2.6, d * 1.9, -ROOT, S * .14 + ROOT, C.paper)
    plinth(k, g, -A, 0, t * 3.4, d * 2.4, -ROOT, S * .055 + ROOT, C.stone)
    plinth(k, g, A, 0, t * 2, d * 1.6, -ROOT, S * .1 + ROOT, C.paper, function(x) return x > A and R:NextNumber(0, 2) or 0 end)
    local legFoot = S * .055
    -- legs (chipped) and the outer arch
    upright(k, g, -A, t, d, 0, legFoot, S, C.bone, C.paper, true)
    upright(k, g, A, t, d, 0, S * .1, S, C.bone, C.paper, true)
    local apex = pointed(k, g, -A, A, S, t, d, 0, C.bone, nil,
        function(s, n) return s == n - 4 end) -- one voussoir gone from the left side
    -- the cap on the apex: a short finial block
    k.box(g, "Finial", 0, 0, t * .9, d * .9, apex + t / 2 - .5, apex + t / 2 + 2.5, C.paper)
    -- a ledge where each leg meets its plinth
    k.box(g, "Ledge", -A, 0, t + 1.2, d + 1, S * .14, S * .14 + 1.25, C.bone)
    if not full then
        -- the small twin: one centre mullion into the apex
        upright(k, g, 0, VOX, d * .6, 0, -ROOT, apex - t, C.paper, C.paper, false)
        return apex
    end
    -- the inner lancets: half-spans under the outer arch, springing a little lower
    local inner = A - t / 2 - VOX / 2
    local LS = S - A * .15
    local aL = pointed(k, g, -inner, 0, LS, VOX, d * .55, 0, C.paper)
    pointed(k, g, 0, inner, LS, VOX, d * .55, 0, C.paper)
    -- the thin uprights inside each lancet, rising into its point
    upright(k, g, -inner / 2, VOX, d * .5, 0, -ROOT, aL - VOX, C.paper, C.paper, false)
    -- the left one is broken short, its top hanging from the lancet
    local brk = S * .62
    upright(k, g, inner / 2, VOX, d * .5, 0, -ROOT, brk, C.paper, C.paper, false)
    breakOff(k, g, inner / 2, brk, 1, VOX, d * .5)
    upright(k, g, inner / 2, VOX, d * .5, 0, S * .78, aL - VOX, C.paper, C.paper, false)
    breakOff(k, g, inner / 2, S * .78, -1, VOX, d * .5)
    -- the centre mullion runs up to where the lancets meet the outer arch
    upright(k, g, 0, VOX * 2, d * .7, 0, -ROOT, LS, C.bone, C.bone, false)
    -- side mullions just inside each leg
    upright(k, g, -inner, VOX, d * .55, 0, -ROOT, LS, C.paper, C.paper, false)
    upright(k, g, inner, VOX, d * .55, 0, -ROOT, LS, C.paper, C.paper, false)
    return apex
end

------------------------------------------------------------------ the landmark
local ground = kit(CFrame.new())

-- The great window: half-span 22, legs to 96, apex about 134; a touch of lean back.
local GREAT = CFrame.new(-14, 0, 6) * CFrame.Angles(math.rad(-1.2), math.rad(-4), math.rad(.8))
local apex = window("Great", GREAT, 22, 96, 3.75, 5, true)

-- The twin, at a little over half the size, left of it (local +X) and further back.
local TWIN = CFrame.new(42, 0, 22) * CFrame.Angles(0, math.rad(10), math.rad(-1.2))
window("Twin", TWIN, 12, 52, 2.5, 3.75, false)
-- the broken block it is half sunk into, and the plants over it
do
    local k = kit(TWIN)
    local x0, x1 = 6, 26
    local xx = x0
    while xx < x1 - 1e-3 do
        local b = math.min(xx + VOX, x1)
        local mid = (xx + b) / 2
        local top = 15 + R:NextNumber(-1.2, 1) - math.max(0, mid - 18) * R:NextNumber(.6, 1.4)
        k.box("Block", "Strip", mid, 1, b - xx + .02, 9, -ROOT, top, mid < 9 and C.paper or C.stone)
        xx = b
    end
    for _ = 1, 22 do
        local px, pz = R:NextNumber(4, 24), R:NextNumber(-3, 5)
        local h = R:NextNumber(3, 9)
        k.part("Plants", "Leaf", CFrame.new(px, 14 + h / 2, pz) * CFrame.Angles(R:NextNumber(-.5, .5), R:NextNumber(0, math.pi), R:NextNumber(-.7, .7)),
            Vector3.new(R:NextNumber(.6, 1.4), h, .2), C.leaf)
    end
end

-- The block standing on the right (in the reference's water), going on down.
ground.box("Block", "Strip", -52, -24, 6.25, 5, -ROOT, 3.75, C.paper)
ground.part("Block", "Cap", CFrame.new(-53, 4.2, -23.5) * CFrame.Angles(.06, .5, -.1), Vector3.new(3.75, 1.25, 3.75), C.bone)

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
    assert(not marks:FindFirstChild("Lancets"), "Lancets appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Lancets")
    model.Parent = marks
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {parts = count}
end
local function undo()
    model.Parent = nil
end
shared.Lancets = {snapshot = snapshot, apply = apply, undo = undo, model = model}
return {parts = count, bytes = #snapshot.scenery, reach = {worstX, worstFront, worstBack}, top = top, apex = apex}
