-- A cozier hub (owner, November 26: "make this game more polished and cozy ... it should
-- seem polished"; the identity is cozy lofi mining with calm light at every hour).
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new folder and one colour change:
--   * Map.CozyLamps: twelve lamp posts around the hub's edge (its corners, both sides of the
--     north walk to the shops, the south row of stations, the east and west sides), the
--     same design as the bench lamps in Map.CozyBenches: matte cubes in the Flat greys, a
--     bone cap with the attribute CozyLamp and a warm PointLight that the client lights at
--     dusk (src/WeatherView.lua stepLamps, one by one). Every post is checked for clearance
--     against what already stands on the hub.
--   * Map.PlotRing: the eight plot outlines (32 strips) go from a glowing cream (232,214,160)
--     to a quiet chalk line (150,135,116) a step lighter than the ground; nothing else.
-- shared.CozyHub = {snapshot, apply, undo, check}; export snapshot.scenery to scenery.b64
-- and apply()'s receipt to receipt.json, then mirror them with tools/refresh_cozy_hub.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("CozyLamps"), "CozyLamps already exists")
local pad = map.SimpleFlatTestMap.HubPad
local F = pad.Position.Y + pad.Size.Y / 2 -- the hub floor, 4.0
assert(math.abs(F - 4) < .01, "Unexpected hub floor height")

local C = {
    bone = Color3.fromRGB(246, 244, 243), stone = Color3.fromRGB(208, 201, 200),
    soot = Color3.fromRGB(78, 73, 72),
}
local LINE_OLD = {232, 214, 160}
local LINE_NEW = {150, 135, 116}
local M = Enum.Material
-- (x, z) on the hub pad (x -50..50, z -48..48), inside its trim.
local SPOTS = {
    {-45.5, -43.5}, {45.5, -43.5}, {45.5, 43.5}, {-45.5, 43.5}, -- corners
    {-8, -43.5}, {8, -43.5}, -- the north walk between the shops
    {-24, 43.5}, {11, 43.5}, -- the south row (pack, printer, sell)
    {45.5, -24}, {45.5, 0}, -- east, beside the mineral lineup
    {-45.5, -1}, {-45.5, 12}, -- west, carrying on from the benches
}

local root = Instance.new("Folder")
root.Name = "CozyLamps"
root:SetAttribute("Reason", "Cozy hub, November 26: warm lamp posts around the hub that light at dusk")

-- Nothing may stand where a post goes (the floor and the terrain aside).
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = {pad}
for _, spot in ipairs(SPOTS) do
    local box = CFrame.new(spot[1], F + .05 + 3.45, spot[2])
    for _, hit in ipairs(workspace:GetPartBoundsInBox(box, Vector3.new(2.2, 6.9, 2.2), overlap)) do
        assert(hit:IsA("Terrain"), ("Lamp at %g,%g would overlap %s"):format(spot[1], spot[2], hit:GetFullName()))
    end
end

local count = 0
local function block(parent, name, frame, at, size, color, material)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.CanCollide = true
    p.CanQuery = true
    p.CanTouch = false
    p.CastShadow = true
    p.Material = material
    p.Color = color
    p.Reflectance = 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = frame * CFrame.new(at)
    p.Parent = parent
    count += 1
    return p
end

for index, spot in ipairs(SPOTS) do
    local frame = CFrame.new(spot[1], F, spot[2])
    local lamp = Instance.new("Model")
    lamp.Name = "Lamp" .. index
    lamp.Parent = root
    block(lamp, "Foot", frame, Vector3.new(0, .2, 0), Vector3.new(1.4, .4, 1.4), C.stone, M.Concrete)
    block(lamp, "Post", frame, Vector3.new(0, 3.2, 0), Vector3.new(.55, 5.6, .55), C.soot, M.Slate)
    local cap = block(lamp, "Cap", frame, Vector3.new(0, 6.65, 0), Vector3.new(1.3, 1.3, 1.3), C.bone, M.SmoothPlastic)
    cap.CastShadow = false
    cap:SetAttribute("CozyLamp", true)
    local light = Instance.new("PointLight")
    light.Name = "Glow"
    light.Color = Color3.fromRGB(255, 210, 160)
    light.Brightness = 0
    light.Range = 20
    light.Shadows = false
    light.Enabled = false
    light.Parent = cap
    lamp.PrimaryPart = cap
end

local lines = {}
for _, plot in ipairs(map.PlotRing:GetChildren()) do
    for _, d in ipairs(plot:GetDescendants()) do
        if d:IsA("BasePart") then table.insert(lines, d) end
    end
end
assert(#lines == 32, "Expected 32 plot outline strips, found " .. #lines)
local function rgb(c) return {math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)} end
local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
local function check()
    local old, new, other = 0, 0, 0
    for _, p in ipairs(lines) do
        local now = rgb(p.Color)
        if same(now, LINE_NEW) then new += 1 elseif same(now, LINE_OLD) then old += 1 else other += 1 end
    end
    return {old = old, new = new, other = other, lamps = root.Parent == map}
end
assert(check().other == 0, "A plot outline has an unexpected colour")

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({root}))}

local function apply()
    assert(not root.Parent, "Already installed")
    assert(not map:FindFirstChild("CozyLamps"), "CozyLamps appeared meanwhile")
    assert(check().other == 0, "A plot outline changed meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Cozy hub")
    root.Parent = map
    for _, p in ipairs(lines) do p.Color = Color3.fromRGB(LINE_NEW[1], LINE_NEW[2], LINE_NEW[3]) end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    local state = check()
    assert(state.new == 32 and state.lamps, "Did not take")
    return game:GetService("HttpService"):JSONEncode({placeId = game.PlaceId, universeId = game.GameId,
        parts = count, lamps = #SPOTS, lines = state})
end
local function undo()
    root.Parent = nil
    for _, p in ipairs(lines) do p.Color = Color3.fromRGB(LINE_OLD[1], LINE_OLD[2], LINE_OLD[3]) end
end
shared.CozyHub = {snapshot = snapshot, apply = apply, undo = undo, check = check, root = root}
return {parts = count, lamps = #SPOTS, lines = check(), bytes = {scenery = #snapshot.scenery}}
