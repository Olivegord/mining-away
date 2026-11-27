-- Lamp posts hold light drones (owner, November 26: "2 is excellent": the hub lamps become
-- light-drone balls in sockets on their posts that rise and flicker on at dusk, like the one
-- on every player's backpack).
--
-- Stages, in shared Edit of DRONEREVOLUTION, one new folder and nothing else:
--   * Map.LampDrones: for every lamp cap (a part with the attribute CozyLamp: the two bench
--     lamps in Map.CozyBenches and the twelve posts in Map.CozyLamps), a round dark Socket set
--     into the cap's top and a grey Ball resting half in it: the light drone (attribute
--     LampDrone), the same grey and the same dark hole as the light drone on the backpack.
--     The client (src/HelperView.lua stepLamps) lifts each ball out at dusk on its own small
--     delay, flickers it on and lets it hover over its post; at dawn it drops back in. The
--     caps keep their look and no longer glow themselves (src/WeatherView.lua stepLamps).
-- No existing instance or property changes. shared.LampDrones = {snapshot, apply, undo};
-- export snapshot.scenery to scenery.b64 and mirror it with tools/refresh_lamp_drones.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("LampDrones"), "LampDrones already exists")
assert(map:FindFirstChild("CozyBenches") and map:FindFirstChild("CozyLamps"), "The cozy lamps are missing")

local GREY = Color3.fromRGB(174, 170, 165) -- src/HelperView.lua GREY, the drones' grey
local HOLE = Color3.fromRGB(22, 20, 24) -- src/HelperView.lua HOLE, the backpack's socket
local BALL, SOCKET = .9, .98 -- diameters; the cap is 1.3 across

local caps = {}
for _, folder in ipairs({map.CozyBenches, map.CozyLamps}) do
    for _, d in ipairs(folder:GetDescendants()) do
        if d:IsA("BasePart") and d:GetAttribute("CozyLamp") then table.insert(caps, d) end
    end
end
assert(#caps == 14, ("Expected 14 lamp caps, found %d"):format(#caps))
table.sort(caps, function(a, b)
    if a.Position.Z ~= b.Position.Z then return a.Position.Z < b.Position.Z end
    return a.Position.X < b.Position.X
end)

local root = Instance.new("Folder")
root.Name = "LampDrones"
root:SetAttribute("Reason", "November 26: every lamp post holds a light drone in a socket; it rises and flickers on at dusk")

local count = 0
local function part(parent, name, size, color, shape, frame)
    local p = Instance.new("Part")
    p.Name = name
    p.Shape = shape
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.SmoothPlastic
    p.Color = color
    p.Reflectance = 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = frame
    p.Parent = parent
    count += 1
    return p
end

for index, cap in ipairs(caps) do
    assert(math.abs(cap.Size.X - 1.3) < .01 and math.abs(cap.Size.Y - 1.3) < .01, cap:GetFullName() .. " is not a 1.3 cap")
    local top = cap.Position + Vector3.new(0, cap.Size.Y / 2, 0)
    local lamp = Instance.new("Model")
    lamp.Name = "LampDrone" .. index
    lamp.Parent = root
    -- A thin dark disc on the cap's top: the hole the drone rises out of.
    part(lamp, "Socket", Vector3.new(.04, SOCKET, SOCKET), HOLE, Enum.PartType.Cylinder,
        CFrame.new(top + Vector3.new(0, .015, 0)) * CFrame.Angles(0, 0, math.pi / 2))
    -- The drone, half sunk in it.
    local ball = part(lamp, "Ball", Vector3.one * BALL, GREY, Enum.PartType.Ball, CFrame.new(top + Vector3.new(0, .02, 0)))
    ball:SetAttribute("LampDrone", true)
    ball:SetAttribute("Lamp", cap:GetFullName())
    lamp.PrimaryPart = ball
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {scenery = encode(serialize:SerializeInstancesAsync({root}))}

local function apply()
    assert(not root.Parent, "Already installed")
    assert(not map:FindFirstChild("LampDrones"), "LampDrones appeared meanwhile")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Lamp drones")
    root.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    local balls = 0
    for _, d in ipairs(root:GetDescendants()) do if d:GetAttribute("LampDrone") then balls += 1 end end
    return {parts = count, lamps = #caps, balls = balls}
end
local function undo()
    root.Parent = nil
end
shared.LampDrones = {snapshot = snapshot, apply = apply, undo = undo, root = root}
return {parts = count, lamps = #caps, bytes = {scenery = #snapshot.scenery}}
