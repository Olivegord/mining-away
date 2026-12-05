-- The boosters are let INTO the ring's underside (owner, December 4, of the pods hanging under
-- it: "again. these should be inset into the bottom of the ring, not sticking out like feet").
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_underboosters.lua):
--   * Map.SkyStation (replaced by a copy): MainRing.RingHull rebuilt with a deeper keel (its
--     underside at 656, 12 thick), open where the four boosters sit; MainRing.Boosters rebuilt
--     as four recesses in that keel, at 22.5, 112.5, 202.5 and 292.5 degrees, 196 out. A
--     booster's mouth is level with the keel's underside; only its cover plate (.4) and the
--     tips of its four brackets (.6) stand proud. Going up into the ring: the cover plate round
--     a 44 x 16 mouth with cut corners, two stepped frames, three thrusters (dark housing, lit
--     blue ring, white core; the middle one bigger; no plume or beam under them) on a blue back plate 9.5 up, and the four
--     brackets beside the middle thruster running from the back plate down to the mouth.
--   * Archived (moved, nothing deleted) into ServerStorage.StationInsetBoostersArchive.
-- shared.StationInsetBoosters = {snapshot, apply, undo, sample, report}; export the snapshot
-- sections into <section>.b64 (tools/studio_snapshot_export.py StationInsetBoosters) and mirror
-- with tools/refresh_station_insetboosters.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station.MainRing:FindFirstChild("RingHull") and station.MainRing:FindFirstChild("Boosters")
    and station.MainRing.Boosters:FindFirstChild("Pod"), "Expected the station with the booster pods under it")
assert(not storage:FindFirstChild("StationInsetBoostersArchive"), "StationInsetBoostersArchive already exists")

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
copy:SetAttribute("Reason", "Space station, December 4: two rings; the main ring flies on four boosters let into its underside")

-- The band and a deeper keel, open at the boosters ---------------------------------------------
copy.MainRing.RingHull:Destroy()
copy.MainRing.Boosters:Destroy()
local hull = model(copy.MainRing, "RingHull")
ring(hull, "Band", DECK_R, R1, Y0, Y1, WHITE, METAL)
ring(hull, "Windows", R1 - .2, R1 + .3, 687, 691, WINDOW, GLASS)
ring(hull, "Seam", R1 - .2, R1 + .25, 676, 676.8, SHADE, METAL)
ring(hull, "Keel", DECK_R - 10, R1 - 4, KEEL_Y, Y0, PANEL, METAL, atSpot)
ring(hull, "KeelEdge", DECK_R - 18, DECK_R - 10, 662, DECK_TOP - 4.1, SHADE, METAL)
for i = 0, N - 1 do
    local a = (i + .5) / N * math.pi * 2
    local at = CFrame.new(math.cos(a) * (R1 + .2), 0, math.sin(a) * (R1 + .2)) * CFrame.Angles(0, -a, 0)
    if i % 4 == 1 then new(hull, "Rib", Vector3.new(1.2, Y1 - Y0 - .6, 1.6), at + Vector3.new(0, (Y0 + Y1) / 2, 0), PANEL, METAL) end
    if i % 8 == 7 then glow(new(hull, "Light", Vector3.new(1, 1.2, 1.2), at + Vector3.new(0, 680, 0), AMBER, NEON)) end
end

-- The boosters -------------------------------------------------------------------------------
-- A booster's own frame: `d` UP into the ring from the keel's underside (negative is below it),
-- `r` out along the ring's radius from the booster's middle, `t` along the ring.
local boosters = model(copy.MainRing, "Boosters")
local function booster(deg)
    local a = math.rad(deg)
    local m = model(boosters, "Booster")
    local root = CFrame.new(math.cos(a) * SPOT_R, KEEL_Y, math.sin(a) * SPOT_R) * CFrame.Angles(0, -a, 0)
    local function box(name, d0, d1, r0, r1, t0, t1, color, material)
        return new(m, name, Vector3.new(r1 - r0, d1 - d0, t1 - t0), root * CFrame.new((r0 + r1) / 2, (d0 + d1) / 2, (t0 + t1) / 2), color, material)
    end
    -- a frame: outer half-sizes (R, T) round a hole of half-sizes (r, t)
    local function frame(name, d0, d1, R, T, r, t, color, material)
        box(name, d0, d1, r, R, -T, T, color, material)
        box(name, d0, d1, -R, -r, -T, T, color, material)
        box(name, d0, d1, -r, r, t, T, color, material)
        box(name, d0, d1, -r, r, -T, -t, color, material)
    end
    local function disc(name, d0, d1, t, dia, color, material)
        local p = new(m, name, Vector3.new(d1 - d0, dia, dia), root * CFrame.new(0, (d0 + d1) / 2, t) * CFrame.Angles(0, 0, math.pi / 2), color, material)
        p.Shape = Enum.PartType.Cylinder
        return p
    end
    local MR, MT = 8, 22 -- the mouth's half-sizes
    -- the keel here, with the recess in it, closed above
    frame("Keel", 0, 12, 11, 31, MR, MT, PANEL, METAL)
    box("Keel", 10, 12, -MR, MR, -MT, MT, DARK, METAL)
    -- 1. the cover: a plate round the mouth, a touch proud of the keel, an edge on it, corners cut
    frame("Cover", -.4, 2, 10.4, 27, MR, MT, WHITE, METAL)
    frame("CoverEdge", -.7, -.4, MR + .9, MT + .9, MR, MT, SHADE, METAL)
    for _, st in ipairs({-1, 1}) do
        box("CoverSeam", -.5, -.4, -10.4, 10.4, st * 24.6 - .15, st * 24.6 + .15, SHADE, METAL)
        for _, sr in ipairs({-1, 1}) do
            new(m, "CoverCorner", Vector3.new(4.4, 2.3, 4.4), root * CFrame.new(sr * MR, .75, st * MT) * CFrame.Angles(0, math.pi / 4, 0), WHITE, METAL)
        end
    end
    -- 2. the insets: each frame narrower than the one below it
    frame("Inset", 2, 4.5, MR, MT, 7.3, 21, DARK, METAL)
    frame("Inset", 4.5, 7, MR, MT, 6.6, 20, PIT, METAL)
    for _, st in ipairs({-1, 1}) do
        for _, sr in ipairs({-1, 1}) do
            new(m, "InsetCorner", Vector3.new(3.6, 5, 3.6), root * CFrame.new(sr * 7, 4.5, st * 20.6) * CFrame.Angles(0, math.pi / 4, 0), PIT, METAL)
        end
    end
    box("BackPlate", 9.5, 10, -MR, MR, -MT, MT, PLATE, METAL)
    for _, y in ipairs({-6, 6}) do glow(box("BackTrim", 9.3, 9.5, y - .2, y + .2, -19, 19, BLUE, NEON)) end
    -- the thrusters, mouths down, all of them up inside the recess
    for i, th in ipairs({{-13.2, 10.2}, {0, 11.6}, {13.2, 10.2}}) do
        local t, dia = th[1], th[2]
        disc("Thruster", 5.6, 9.5, t, dia + 1.4, PIT, METAL)
        disc("ThrusterLip", 4.9, 5.8, t, dia + .7, SHADE, METAL)
        glow(disc("ThrusterRing", 4.6, 5, t, dia, BLUE, NEON))
        disc("ThrusterThroat", 4.4, 4.8, t, dia - 2.2, PIT, METAL)
        local core = glow(disc("ThrusterCore", 4.1, 4.5, t, dia - 4.2, CORE, NEON))
        if i == 2 then
            local l = Instance.new("PointLight"); l.Color = BLUE; l.Range = 60; l.Brightness = 2.2; l.Shadows = false; l.Parent = core
        end
    end
    -- the four brackets beside the middle thruster: off the back plate, down to the mouth
    for _, st in ipairs({-1, 1}) do
        for _, sr in ipairs({-1, 1}) do
            local t = st * 6.5
            local r0, r1 = sr > 0 and 5.4 or -8.8, sr > 0 and 8.8 or -5.4
            box("BracketFoot", 7.9, 9.5, r0, r1, t - 1.6, t + 1.6, SHADE, METAL)
            box("Bracket", .2, 7.9, r0 + (sr > 0 and .5 or 0), r1 - (sr > 0 and 0 or .5), t - 1, t + 1, PANEL, METAL)
            box("BracketCap", -.6, .2, r0, r1, t - 1.3, t + 1.3, WHITE, METAL)
            glow(box("BracketBolt", -.8, -.6, sr * 7.1 - .4, sr * 7.1 + .4, t - .4, t + .4, PIT, METAL))
        end
    end
end
for _, deg in ipairs(SPOTS) do booster(deg) end

for _, d in ipairs(copy.MainRing:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationInsetBoostersArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationInsetBoostersArchive"
archive:SetAttribute("Reason", "Boosters let into the ring, December 4: the station with the booster pods hanging under it, archived not deleted")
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
    local recording = history:TryBeginRecording("Station: boosters let into the ring")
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
shared.StationInsetBoosters = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
