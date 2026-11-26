-- Cozy benches at the base (owner, November 26): "the main base should have some more
-- cohesivness. perhaps add some benches you can sit on that just locks your camera forward".
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new folder and nothing else:
--   * Map.CozyBenches: three two-seat benches in a row on the hub's west edge (x = -45.5),
--     facing west, where the sun sets (Lighting:GetSunDirection() at 17.5 h is -0.91, 0.12,
--     -0.40), and a lamp post between each pair. Built like the sell stations: matte cubes in
--     the Flat greys (bone, paper, stone, ash, soot). Each seat is a real Seat with the
--     attribute CozyBench; the client (src/BenchView.lua) locks the camera forward while you
--     sit. Each lamp's cap has the attribute CozyLamp; the client lights it at dusk.
-- No existing instance or property changes. shared.CozyBenches = {snapshot, apply, undo};
-- export snapshot.scenery to scenery.b64 and mirror it with tools/refresh_cozy_benches.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("CozyBenches"), "CozyBenches already exists")
local pad = map.SimpleFlatTestMap.HubPad
local F = pad.Position.Y + pad.Size.Y / 2 -- the hub floor, 4.0
assert(math.abs(F - 4) < .01, "Unexpected hub floor height")

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), ash = Color3.fromRGB(128, 121, 119),
    soot = Color3.fromRGB(78, 73, 72),
}
local M = Enum.Material
local X = -45.5 -- bench centres
local FACING = Vector3.new(-1, 0, 0) -- west, toward the sunset
local BENCHES = {-36, -22, -8}
local LAMPS = {-29, -15}

local root = Instance.new("Folder")
root.Name = "CozyBenches"
root:SetAttribute("Reason", "Cozy base, November 26: benches facing the sunset; sitting locks the camera forward")

local count = 0
-- `at` is the centre of the block in the frame `frame`.
local function block(class, parent, name, frame, at, size, color, material)
    local p = Instance.new(class)
    p.Name = name
    p.Anchored = true
    p.CanCollide = true
    p.CanQuery = true
    p.CanTouch = class == "Seat" -- a Seat seats whoever touches it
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

for index, z in ipairs(BENCHES) do
    local base = Vector3.new(X, F, z)
    -- Local frame: -Z is where you look, +Z is the backrest, Y up from the floor.
    local frame = CFrame.lookAt(base, base + FACING)
    local bench = Instance.new("Model")
    bench.Name = "Bench" .. index
    bench.Parent = root
    block("Part", bench, "Leg", frame, Vector3.new(-2.45, .65, 0), Vector3.new(1.1, 1.3, 2), C.stone, M.Concrete)
    block("Part", bench, "Leg", frame, Vector3.new(2.45, .65, 0), Vector3.new(1.1, 1.3, 2), C.stone, M.Concrete)
    for side = -1, 1, 2 do
        local seat = block("Seat", bench, "BenchSeat", frame, Vector3.new(side * 1.5, 1.55, 0), Vector3.new(3, .5, 2.2), C.paper, M.Concrete)
        seat:SetAttribute("CozyBench", true)
    end
    block("Part", bench, "Back", frame, Vector3.new(0, 2.65, 1.33), Vector3.new(6.1, 1.9, .45), C.ash, M.Slate)
    bench.PrimaryPart = bench:FindFirstChild("Back")
end

for index, z in ipairs(LAMPS) do
    local base = Vector3.new(X + .8, F, z)
    local frame = CFrame.new(base)
    local lamp = Instance.new("Model")
    lamp.Name = "Lamp" .. index
    lamp.Parent = root
    block("Part", lamp, "Foot", frame, Vector3.new(0, .2, 0), Vector3.new(1.4, .4, 1.4), C.stone, M.Concrete)
    block("Part", lamp, "Post", frame, Vector3.new(0, 3.2, 0), Vector3.new(.55, 5.6, .55), C.soot, M.Slate)
    local cap = block("Part", lamp, "Cap", frame, Vector3.new(0, 6.65, 0), Vector3.new(1.3, 1.3, 1.3), C.bone, M.SmoothPlastic)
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

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({root}))}

local function apply()
    assert(not root.Parent, "Already installed")
    assert(not map:FindFirstChild("CozyBenches"), "CozyBenches appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Cozy benches")
    root.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    local seats = 0
    for _, d in ipairs(root:GetDescendants()) do if d:IsA("Seat") then seats += 1 end end
    return {parts = count, seats = seats, benches = #BENCHES, lamps = #LAMPS}
end
local function undo()
    root.Parent = nil
end
shared.CozyBenches = {snapshot = snapshot, apply = apply, undo = undo, root = root}
return {parts = count, bytes = {scenery = #snapshot.scenery}}
