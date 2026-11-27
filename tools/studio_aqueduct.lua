-- A second Ruby landmark (owner, Nov 27: "this is another structure addition for ruby";
-- reference: a long broken arcade, round arches with stepped rings under a deck, columns of
-- stacked drums banded with paired discs, some snapped mid-shaft and hanging from the
-- arches, a detached fragment past the break, a pale rubble mound beneath).
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new model and nothing else:
--   Map.Landmarks.Aqueduct, authored at (-700, -300) facing +X like the colonnade; at server
--   start it moves to a Ruby biome other than the colonnade's (DigCube.LANDMARKS,
--   landmarkSites, landmarkMove), whose footprint is never dug. Plain parts in the Flat
--   greys, SmoothPlastic, anchored, streamed Persistent.
-- shared.Aqueduct = {snapshot, apply, undo}; export snapshot.scenery to scenery.b64 and mirror
-- it with tools/refresh_aqueduct.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing (tools/studio_colonnade.lua first)")
assert(not marks:FindFirstChild("Aqueduct"), "Aqueduct already exists")

local GROUND = 3.8 -- DigCube.GROUND
local BASE = Vector3.new(-700, GROUND, -300)
local W, DEPTH = 160, 34 -- DigCube.LANDMARKS Aqueduct: w; front = back
local F = CFrame.lookAt(BASE, BASE + Vector3.new(1, 0, 0))
local R = Random.new(271128)

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), shade = Color3.fromRGB(190, 184, 184),
    ash = Color3.fromRGB(128, 121, 119),
}

local model = Instance.new("Model")
model.Name = "Aqueduct"
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
model:SetAttribute("Reason", "Second Ruby landmark after the owner's reference: a broken arcade")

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
local function part(g, name, cf, size, color, shape)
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
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = F * cf
    p.Parent = group(g)
    count += 1
    return p
end
local function box(g, name, x, z, w, d, y0, y1, color)
    return part(g, name, CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(w, y1 - y0, d), color)
end
local function drum(g, name, x, z, dia, y0, y1, color, tilt)
    return part(g, name, CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(tilt or 0, 0, math.pi / 2),
        Vector3.new(y1 - y0, dia, dia), color, Enum.PartType.Cylinder)
end

local D = 12 -- the arcade's depth
local S = 78 -- the springing: top of each impost
local SPACING = 40
local IMPOST = 8.5
local r = (SPACING - IMPOST) / 2 -- 15.75
local RING = 3 -- the proud outer ring
local SOFFIT = 1.6 -- the recessed inner ring
local DECK = S + r + RING + 4 -- the cornice's underside
local T = DECK + 7 -- the coping's top, about 106

-- Columns: x, and where a snapped one breaks (it hangs from its arch down to `hang`, and a
-- stub of height `stub` stands below).
local COLUMNS = {
    {x = -120}, {x = -80, hang = 34, stub = 13}, {x = -40}, {x = 0, hang = 22, stub = 8},
    {x = 40}, {x = 80}, {x = 136},
}
-- Stretches of deck, with arches whose centres sit between their columns; free ends are ragged.
local PIECES = {
    {x0 = -142, x1 = 96, arches = {-140, -100, -60, -20, 20, 60, 100}},
    {x0 = 121, x1 = 152, arches = {116, 156}},
}

------------------------------------------------------------------ columns
local SEG = 8
for i, c in ipairs(COLUMNS) do
    local g = "Column" .. i
    local function shaft(y0, y1, jagBottom, jagTop)
        local y = y0
        local k = 0
        while y < y1 - .5 do
            local top = math.min(y + SEG, y1)
            local dia = 6.5 + (k % 2 == 0 and .3 or -.2)
            drum(g, "Drum", c.x, 0, dia, y, top - 1.4, C.paper)
            if top < y1 then
                drum(g, "Disc", c.x, 0, 8.2, top - 1.4, top - .8, C.bone)
                drum(g, "Disc", c.x, 0, 8.2, top - .6, top, C.bone)
            end
            y = top
            k += 1
        end
        if jagBottom then
            part(g, "Break", CFrame.new(c.x + R:NextNumber(-.6, .6), y0 - 1.6, 0) * CFrame.Angles(R:NextNumber(-.4, .4), 0, R:NextNumber(-.4, .4)),
                Vector3.new(4.6, 3.6, 4.2), C.shade)
        end
        if jagTop then
            part(g, "Break", CFrame.new(c.x + R:NextNumber(-.6, .6), y1 + 1.4, 0) * CFrame.Angles(R:NextNumber(-.4, .4), 0, R:NextNumber(-.4, .4)),
                Vector3.new(4.4, 3.2, 4), C.shade)
        end
    end
    drum(g, "Base", c.x, 0, 9, 0, 1.6, C.stone)
    drum(g, "Disc", c.x, 0, 8.2, 1.6, 2.4, C.bone)
    if c.hang then
        shaft(2.4, c.stub, false, true)
        shaft(c.hang, S - 2.6, true, false)
        -- the fallen drums
        for k = 1, 3 do
            part(g, "Fallen", CFrame.new(c.x + R:NextNumber(-12, 12), 3.2, R:NextNumber(-14, 14))
                * CFrame.Angles(0, R:NextNumber(0, math.pi), math.pi / 2), Vector3.new(R:NextNumber(5, 8), 6.6, 6.6),
                k == 1 and C.shade or C.paper, Enum.PartType.Cylinder)
        end
    else
        shaft(2.4, S - 2.6, false, false)
    end
    drum(g, "Necking", c.x, 0, 7.6, S - 2.6, S - 2, C.bone)
    box(g, "Impost", c.x, 0, IMPOST, D + 1, S - 2, S, C.stone)
end

------------------------------------------------------------------ arches and deck
for pi, piece in ipairs(PIECES) do
    local g = "Deck" .. pi
    -- arch rings: an outer ring standing proud and a recessed soffit ring under it
    for _, cx in ipairs(piece.arches) do
        for _, ring in ipairs({{r0 = r, t = RING, d = D + .8, color = C.bone}, {r0 = r - SOFFIT, t = SOFFIT, d = D - 3, color = C.stone}}) do
            local mid = ring.r0 + ring.t / 2
            local n = 16
            local step = math.pi / n
            for s = 0, n - 1 do
                local th = (s + .5) * step
                local px = cx + math.cos(th) * mid
                if px > piece.x0 + 1 and px < piece.x1 - 1 then
                    part(g, "Voussoir", CFrame.new(px, S + math.sin(th) * mid, 0) * CFrame.Angles(0, 0, th + math.pi / 2),
                        Vector3.new(mid * step * 1.08, ring.t, ring.d), ring.color)
                end
            end
        end
    end
    -- the wall: strips from the soffit's intrados to the top, ragged at the free ends
    local inner = r - SOFFIT
    local x = piece.x0
    while x < piece.x1 - 1e-3 do
        local x1 = math.min(x + 1.25, piece.x1)
        local mid = (x + x1) / 2
        local y = 0
        for _, cx in ipairs(piece.arches) do
            if x1 > cx - inner and x < cx + inner then
                local d = math.min(math.abs(math.clamp(cx, x, x1) - cx), inner)
                y = math.max(y, math.sqrt(inner * inner - d * d))
            end
        end
        local bottom = S + y
        local top = T + R:NextNumber(-.3, .3)
        local edge = math.min(mid - piece.x0, piece.x1 - mid)
        if edge < 7 then
            local f = 1 - edge / 7
            top -= R:NextNumber(0, 16) * f
            bottom += R:NextNumber(0, 10) * f
        end
        if top > bottom + .5 then box(g, "Strip", mid, 0, x1 - x + .02, D, bottom, top, C.paper) end
        x = x1
    end
    -- cornice and coping bands, stopping short of the ragged ends
    local a, b = piece.x0 + 4, piece.x1 - 5
    box(g, "Cornice", (a + b) / 2, 0, b - a, D + 1.8, DECK, DECK + 1.2, C.bone)
    box(g, "Coping", (a + b) / 2, 0, b - a + 2, D + 1.2, T - .2, T + .8, C.bone)
    -- blocks loosened at the ends
    for _ = 1, 3 do
        local ex = (R:NextNumber() < .5) and piece.x0 + R:NextNumber(0, 4) or piece.x1 - R:NextNumber(0, 4)
        part(g, "Rubble", CFrame.new(ex, T - R:NextNumber(4, 14), R:NextNumber(-2, 2))
            * CFrame.Angles(R:NextNumber(-.4, .4), R:NextNumber(-.4, .4), R:NextNumber(-.5, .5)),
            Vector3.new(R:NextNumber(2, 4), R:NextNumber(2, 4), R:NextNumber(3, 6)), C.paper)
    end
end

------------------------------------------------------------------ rubble mound
-- a low pale heap under the middle bays, and stones scattered along the arcade
for k = 1, 9 do
    local s = R:NextNumber(10, 22)
    part("Mound", "Heap", CFrame.new(R:NextNumber(-30, 50), s * .12, R:NextNumber(-14, 14))
        * CFrame.Angles(0, R:NextNumber(0, math.pi), 0), Vector3.new(s * R:NextNumber(1, 1.6), s * .4, s), k % 3 == 0 and C.stone or C.bone)
end
for _ = 1, 26 do
    local s = R:NextNumber(1.4, 5)
    part("Mound", "Rock", CFrame.new(R:NextNumber(-150, 150), s * .3, R:NextNumber(-26, 26))
        * CFrame.Angles(R:NextNumber(-.3, .3), R:NextNumber(0, math.pi), R:NextNumber(-.3, .3)),
        Vector3.new(s * R:NextNumber(1, 1.5), s, s * R:NextNumber(.8, 1.3)), R:NextNumber() < .7 and C.ash or C.stone)
end

model.PrimaryPart = groups.Column3:FindFirstChild("Impost")

------------------------------------------------------------------ checks
local worstX, worstZ, top = 0, 0, 0
for _, d in ipairs(model:GetDescendants()) do
    if d:IsA("BasePart") then
        local s = d.Size / 2
        for _, c in ipairs({Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, -s.Y, s.Z), Vector3.new(s.X, -s.Y, -s.Z), Vector3.new(-s.X, s.Y, -s.Z)}) do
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
