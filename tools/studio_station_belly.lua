-- Plainer boosters, no gaps beside them, and a covered underside (owner, December 4: "make it
-- less complicated! remove the 4 tiny black squares and make the thursters white with a blue
-- glow, not multiple rings. i also dont like seeing the plots from the bottom. make sure that
-- the bottom is covered. i also dont like the gap between the thursters and teh rest of the
-- ring").
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_insetboosters.lua):
--   * Map.SkyStation (replaced by a copy):
--     - MainRing.Boosters rebuilt. A booster's block now fills the whole opening left in the
--       keel (it was 20 short at each end: the gaps). The mouth is tighter round the thrusters
--       and shallower: a cover plate with cut corners, one inset frame, a glowing blue back
--       plate, three plain white thrusters (the middle one bigger; no rings), four plain
--       brackets beside the middle one (no bolts).
--     - MainRing.Belly: a plain plate under the whole ring from the glass's edge (66) out to the
--       keel (181), top 689.5, so the plot decks, their frames and the deck's underside are not
--       seen from below; a lip closes it up to the glass's hoop. The glass floor still looks
--       down through the middle.
--     - MainRing.RingHull as it was.
--   * Archived (moved, nothing deleted) into ServerStorage.StationBellyArchive.
-- shared.StationBelly = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationBelly) and mirror with
-- tools/refresh_station_belly.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station.MainRing:FindFirstChild("Boosters") and station.MainRing.Boosters:FindFirstChild("Booster")
    and not station.MainRing:FindFirstChild("Belly"), "Expected the station with the inset boosters and no belly")
assert(not storage:FindFirstChild("StationBellyArchive"), "StationBellyArchive already exists")

local DECK_R, DECK_TOP = 198, 699.8
local R1 = 210
local Y0, Y1 = 668, DECK_TOP - .1
local KEEL_Y = 656
local N = 64
local SPOTS = {22.5, 112.5, 202.5, 292.5}
local SPOT_R = 196
local SPOT_HALF = math.rad(8.5)

local WHITE = Color3.fromRGB(232, 235, 241)
local PANEL = Color3.fromRGB(206, 211, 222)
local SHADE = Color3.fromRGB(150, 156, 172)
local DARK = Color3.fromRGB(78, 84, 100)
local PIT = Color3.fromRGB(48, 54, 70)
local PLATE = Color3.fromRGB(44, 78, 132)
local WINDOW = Color3.fromRGB(38, 48, 74)
local BLUE = Color3.fromRGB(70, 170, 255)
local CORE = Color3.fromRGB(226, 242, 255)
local AMBER = Color3.fromRGB(255, 176, 92)
local METAL, SMOOTH, NEON, GLASS = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass

local report = {parts = 0}
local function new(parent, name, size, cf, color, material)
    local p = Instance.new("Part")
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function glow(p) p.CastShadow = false; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
local function apart(a, b) return math.abs((a - b + math.pi) % (math.pi * 2) - math.pi) end
local function atSpot(a)
    for _, deg in ipairs(SPOTS) do if apart(a, math.rad(deg)) < SPOT_HALF then return true end end
    return false
end
local function ring(parent, name, r0, r1, y0, y1, color, material, skip)
    for i = 0, N - 1 do
        local a = (i + .5) / N * math.pi * 2
        if not (skip and skip(a)) then
            local mid = (r0 + r1) / 2
            local w = 2 * r1 * math.tan(math.pi / N) + .02
            new(parent, name, Vector3.new(r1 - r0, y1 - y0, w),
                CFrame.new(math.cos(a) * mid, (y0 + y1) / 2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material)
        end
    end
end

local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 4: two rings; the main ring flies on four plain boosters let into a covered underside")

-- The underside, covered -----------------------------------------------------------------------
local belly = model(copy.MainRing, "Belly")
local B0, B1, BTOP, BTHICK = 66, 181, 689.5, 3
do
    local h = math.pi / N
    local u0, u1, v0, v1 = B0 * math.cos(h), B1 * math.cos(h), B0 * math.sin(h), B1 * math.sin(h)
    local y = BTOP - BTHICK / 2
    for i = 0, N - 1 do
        local a = (i + .5) / N * math.pi * 2
        local u = Vector3.new(math.cos(a), 0, math.sin(a))
        local v = Vector3.new(-math.sin(a), 0, math.cos(a))
        new(belly, "Plate", Vector3.new(u1 - u0, BTHICK, 2 * v0), CFrame.fromMatrix(u * ((u0 + u1) / 2) + Vector3.new(0, y, 0), u, Vector3.yAxis), PANEL, METAL)
        for _, side in ipairs({1, -1}) do
            local vy = v * side
            local corner = u * u1 + vy * v0 + Vector3.new(0, y, 0)
            local w = Instance.new("WedgePart")
            w.Name = "Plate"; w.Anchored = true; w.Size = Vector3.new(BTHICK, v1 - v0, u1 - u0)
            w.CFrame = CFrame.fromMatrix(corner + vy * ((v1 - v0) / 2) - u * ((u1 - u0) / 2), vy:Cross(u), vy, u)
            w.Color = PANEL; w.Material = METAL
            w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth
            w.Parent = belly
            report.parts += 1
        end
    end
end
ring(belly, "Lip", B0 - 2, B0 + .5, BTOP - BTHICK, 697, PANEL, METAL)

-- The boosters ---------------------------------------------------------------------------------
-- A booster's own frame: `d` UP into the ring from the keel's underside (negative is below it),
-- `r` out along the ring's radius from the booster's middle, `t` along the ring.
copy.MainRing.Boosters:Destroy()
local boosters = model(copy.MainRing, "Boosters")
local function booster(deg)
    local a = math.rad(deg)
    local m = model(boosters, "Booster")
    local root = CFrame.new(math.cos(a) * SPOT_R, KEEL_Y, math.sin(a) * SPOT_R) * CFrame.Angles(0, -a, 0)
    local function box(name, d0, d1, r0, r1, t0, t1, color, material)
        return new(m, name, Vector3.new(r1 - r0, d1 - d0, t1 - t0), root * CFrame.new((r0 + r1) / 2, (d0 + d1) / 2, (t0 + t1) / 2), color, material)
    end
    -- a frame from (ra..rb, -T..T) round a hole of half-sizes (r, t)
    local function frame(name, d0, d1, ra, rb, T, r, t, color, material)
        box(name, d0, d1, r, rb, -T, T, color, material)
        box(name, d0, d1, ra, -r, -T, T, color, material)
        box(name, d0, d1, -r, r, t, T, color, material)
        box(name, d0, d1, -r, r, -T, -t, color, material)
    end
    local function disc(name, d0, d1, t, dia, color, material)
        local p = new(m, name, Vector3.new(d1 - d0, dia, dia), root * CFrame.new(0, (d0 + d1) / 2, t) * CFrame.Angles(0, 0, math.pi / 2), color, material)
        p.Shape = Enum.PartType.Cylinder
        return p
    end
    local MR, MT = 7.4, 21.4 -- the mouth's half-sizes
    -- the keel here: one block over the whole opening (184..206 out, 41.2 each way along the
    -- ring: its corners reach the band's face, its ends lap the keel either side), the recess in it
    frame("Keel", 0, 12, -12, 10, 41.2, MR, MT, PANEL, METAL)
    box("Keel", 7.5, 12, -MR, MR, -MT, MT, PANEL, METAL)
    -- the cover: a plate round the mouth, a touch proud, corners cut
    frame("Cover", -.4, 2, -9.6, 9.6, 26, MR, MT, WHITE, METAL)
    for _, st in ipairs({-1, 1}) do
        for _, sr in ipairs({-1, 1}) do
            new(m, "CoverCorner", Vector3.new(4.2, 2.3, 4.2), root * CFrame.new(sr * MR, .75, st * MT) * CFrame.Angles(0, math.pi / 4, 0), WHITE, METAL)
        end
    end
    -- one inset frame, then the back plate, which is the blue glow
    frame("Inset", 2, 4.6, -MR, MR, MT, 6.7, 20.4, DARK, METAL)
    local plate = glow(box("BackPlate", 7, 7.5, -MR, MR, -MT, MT, BLUE, NEON))
    local l = Instance.new("PointLight"); l.Color = BLUE; l.Range = 60; l.Brightness = 2.4; l.Shadows = false; l.Parent = plate
    -- the thrusters: plain white, the middle one bigger
    for _, th in ipairs({{-13.4, 11}, {0, 12.6}, {13.4, 11}}) do
        glow(disc("Thruster", 3.6, 7, th[1], th[2], CORE, NEON))
    end
    -- the four brackets beside the middle thruster: off the back plate, down to the mouth
    for _, st in ipairs({-1, 1}) do
        for _, sr in ipairs({-1, 1}) do
            box("Bracket", -.6, 7, sr > 0 and 5.2 or -8.4, sr > 0 and 8.4 or -5.2, st * 6.7 - 1, st * 6.7 + 1, PANEL, METAL)
        end
    end
end
for _, deg in ipairs(SPOTS) do booster(deg) end

for _, d in ipairs(copy.MainRing:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationBellyArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationBellyArchive"
archive:SetAttribute("Reason", "Plain boosters and a covered underside, December 4: the station before them, archived not deleted")
local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    copy_SkyStation = encode(serialize:SerializeInstancesAsync({copy})),
}

local function apply()
    for _, h in ipairs(handles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Station: plain boosters, covered underside")
    archive.Parent = storage
    for _, h in ipairs(handles) do h[1].Parent = archive end
    copy.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), station = #copy:GetDescendants()}
end
local function undo()
    copy.Parent = nil
    for _, h in ipairs(handles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.StationBelly = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
