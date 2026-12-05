-- The boosters go under the ring, and are the drawing's pod (owner, December 4, of the first
-- booster pass: "the boosters should be on the bottom. also you added extra details like the
-- rungs on the side, and did not capture the overall shape of the ref. try again").
--
-- The drawing: a grey pod, narrower at its root and chamfered along its edges, that flares to
-- a thick rim of cover panels round a wide mouth; the mouth's corners are cut; inside, stepped
-- frames lead down to a blue-lit back plate; three big thrusters fill the mouth, the middle one
-- a little bigger; four small brackets sit beside the middle thruster and run out past the rim.
-- No vents, no slats.
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_boosters.lua):
--   * Map.SkyStation (replaced by a copy): MainRing.RingHull rebuilt as an unbroken band (the
--     four gaps for the outward bays are closed); MainRing.Boosters rebuilt as four pods hanging
--     under the keel, mouths down, at 22.5, 112.5, 202.5 and 292.5 degrees, 197 out.
--   * Archived (moved, nothing deleted) into ServerStorage.StationUnderBoostersArchive.
-- shared.StationUnderBoosters = {snapshot, apply, undo, sample, report}; export the snapshot
-- sections into <section>.b64 (tools/studio_snapshot_export.py StationUnderBoosters) and mirror
-- with tools/refresh_station_underboosters.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station.MainRing:FindFirstChild("RingHull") and station.MainRing:FindFirstChild("Boosters") and not station:FindFirstChild("Spine"),
    "Expected the two-ring station with the outward booster bays")
assert(not storage:FindFirstChild("StationUnderBoostersArchive"), "StationUnderBoostersArchive already exists")

local DECK_R, DECK_TOP = 198, 699.8
local R1 = 210
local Y0, Y1 = 668, DECK_TOP - .1
local KEEL_Y = 660
local N = 64
local PODS = {22.5, 112.5, 202.5, 292.5}
local POD_R = 197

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
local function new(class, parent, name, size, cf, color, material)
    local p = Instance.new(class)
    p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
    p.Material = material or SMOOTH
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    report.parts += 1
    return p
end
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function glow(p) p.CastShadow = false; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
local function ring(parent, name, r0, r1, y0, y1, color, material)
    for i = 0, N - 1 do
        local a = (i + .5) / N * math.pi * 2
        local mid = (r0 + r1) / 2
        local w = 2 * r1 * math.tan(math.pi / N) + .02
        new("Part", parent, name, Vector3.new(r1 - r0, y1 - y0, w),
            CFrame.new(math.cos(a) * mid, (y0 + y1) / 2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material)
    end
end

local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 4: two rings; the main ring flies on four booster pods under its rim")

-- The band, unbroken -------------------------------------------------------------------------
copy.MainRing.RingHull:Destroy()
copy.MainRing.Boosters:Destroy()
local hull = model(copy.MainRing, "RingHull")
ring(hull, "Band", DECK_R, R1, Y0, Y1, WHITE, METAL)
ring(hull, "Windows", R1 - .2, R1 + .3, 687, 691, WINDOW, GLASS)
ring(hull, "Seam", R1 - .2, R1 + .25, 676, 676.8, SHADE, METAL)
ring(hull, "Keel", DECK_R - 10, R1 - 4, KEEL_Y, Y0, PANEL, METAL)
ring(hull, "KeelEdge", DECK_R - 18, DECK_R - 10, 664, DECK_TOP - 4.1, SHADE, METAL)
for i = 0, N - 1 do
    local a = (i + .5) / N * math.pi * 2
    local at = CFrame.new(math.cos(a) * (R1 + .2), 0, math.sin(a) * (R1 + .2)) * CFrame.Angles(0, -a, 0)
    if i % 4 == 1 then new("Part", hull, "Rib", Vector3.new(1.2, Y1 - Y0 - .6, 1.6), at + Vector3.new(0, (Y0 + Y1) / 2, 0), PANEL, METAL) end
    if i % 8 == 7 then glow(new("Part", hull, "Light", Vector3.new(1, 1.2, 1.2), at + Vector3.new(0, 680, 0), AMBER, NEON)) end
end

-- The pods ------------------------------------------------------------------------------------
-- A pod's own frame: `d` down from the keel's underside, `r` out along the ring's radius from
-- the pod's middle, `t` along the ring.
local boosters = model(copy.MainRing, "Boosters")
local function pod(deg)
    local a = math.rad(deg)
    local m = model(boosters, "Pod")
    local u = Vector3.new(math.cos(a), 0, math.sin(a))
    local v = Vector3.new(-math.sin(a), 0, math.cos(a))
    local UP = Vector3.yAxis
    local root = CFrame.new(u * POD_R + Vector3.new(0, KEEL_Y, 0)) * CFrame.Angles(0, -a, 0)
    local function box(name, d0, d1, r0, r1, t0, t1, color, material)
        return new("Part", m, name, Vector3.new(r1 - r0, d1 - d0, t1 - t0), root * CFrame.new((r0 + r1) / 2, -(d0 + d1) / 2, (t0 + t1) / 2), color, material)
    end
    -- a frame: outer half-sizes (R, T) with a hole of half-sizes (r, t)
    local function frame(name, d0, d1, R, T, r, t, color, material)
        box(name, d0, d1, r, R, -T, T, color, material)
        box(name, d0, d1, -R, -r, -T, T, color, material)
        box(name, d0, d1, -r, r, t, T, color, material)
        box(name, d0, d1, -r, r, -T, -t, color, material)
    end
    local function disc(name, d0, d1, t, dia, color, material)
        local p = new("Part", m, name, Vector3.new(d1 - d0, dia, dia), root * CFrame.new(0, -(d0 + d1) / 2, t) * CFrame.Angles(0, 0, math.pi / 2), color, material)
        p.Shape = Enum.PartType.Cylinder
        return p
    end
    -- a wedge: full on the face that looks along -yDir, tall on the face that looks along zDir
    local function wedge(name, d, r, t, yDir, zDir, size, color)
        return new("WedgePart", m, name, size, CFrame.fromMatrix(u * (POD_R + r) + v * t + Vector3.new(0, KEEL_Y - d, 0), yDir:Cross(zDir), yDir, zDir), color, METAL)
    end

    -- the body: a narrow root under the keel, chamfers out to the full body
    box("Root", 0, 9, -8.5, 8.5, -20, 20, PANEL, METAL)
    for _, s in ipairs({-1, 1}) do
        wedge("Chamfer", 5.5, s * 10, 0, UP, u * -s, Vector3.new(40, 7, 3), WHITE)
        wedge("Chamfer", 5.5, 0, s * 22.25, UP, v * -s, Vector3.new(23, 7, 4.5), WHITE)
        box("RootRib", 1, 9, s * 8.5, s * 9.3, -4, 4, SHADE, METAL)
    end
    box("Body", 9, 17, -11.5, 11.5, -24.5, 24.5, WHITE, METAL)
    for _, s in ipairs({-1, 1}) do
        -- one plain panel let into each long side, as the drawing has
        box("SidePanel", 10.5, 15.5, s > 0 and 11.5 or -11.9, s > 0 and 11.9 or -11.5, -17, 17, PANEL, METAL)
        box("EndPanel", 10.5, 15.5, -7, 7, s > 0 and 24.5 or -24.9, s > 0 and 24.9 or -24.5, PANEL, METAL)
    end
    -- the insets: frames that widen toward the mouth, down from the back plate
    box("BackPlate", 16.4, 17, -7.4, 7.4, -20.6, 20.6, PLATE, METAL)
    frame("Inset", 17, 19.5, 11.5, 24.5, 7.4, 20.6, PIT, METAL)
    frame("Inset", 19.5, 22, 12, 25.2, 8.2, 21.6, DARK, METAL)
    for _, y in ipairs({-6.6, 6.6}) do glow(box("BackTrim", 17, 17.2, y - .2, y + .2, -19.6, 19.6, BLUE, NEON)) end
    -- 1. the covers: a thick rim round the mouth, standing proud of the body, its long sides
    --    stepped (the middle lower) and its ends flared out
    frame("Rim", 22, 26, 13.5, 27, 9, 22.6, PANEL, METAL)
    for _, s in ipairs({-1, 1}) do
        box("RimStep", 26, 27, s > 0 and 10.6 or -13.5, s > 0 and 13.5 or -10.6, -4.6, 4.6, WHITE, METAL)
        box("RimLip", 25.4, 26.2, s > 0 and 13.5 or -14.3, s > 0 and 14.3 or -13.5, -27, 27, SHADE, METAL)
        new("Part", m, "Flap", Vector3.new(25, 9.5, 2.4), root * CFrame.new(0, -22.4, s * 28.6) * CFrame.Angles(-s * math.rad(15), 0, 0), WHITE, METAL)
        -- the mouth's corners are cut
        for _, sr in ipairs({-1, 1}) do
            new("Part", m, "RimCorner", Vector3.new(4.6, 4, 4.6), root * CFrame.new(sr * 9, -24, s * 22.6) * CFrame.Angles(0, math.pi / 4, 0), PANEL, METAL)
            new("Part", m, "InsetCorner", Vector3.new(4, 5, 4), root * CFrame.new(sr * 7.6, -19.5, s * 20.9) * CFrame.Angles(0, math.pi / 4, 0), PIT, METAL)
        end
    end
    -- the thrusters, mouths down: the middle one bigger
    for i, th in ipairs({{-13.3, 11.4}, {0, 13}, {13.3, 11.4}}) do
        local t, dia = th[1], th[2]
        disc("Thruster", 17, 21.4, t, dia + 1.6, PIT, METAL)
        disc("ThrusterLip", 21.2, 22.2, t, dia + .8, SHADE, METAL)
        glow(disc("ThrusterRing", 22.1, 22.5, t, dia, BLUE, NEON))
        disc("ThrusterThroat", 22.3, 22.7, t, dia - 2.4, PIT, METAL)
        glow(disc("ThrusterCore", 22.6, 23, t, dia - 4.6, CORE, NEON))
        local plume = glow(disc("ThrusterPlume", 23, 46, t, dia - 3.4, BLUE, NEON)); plume.Transparency = .93
        if i == 2 then
            local l = Instance.new("PointLight"); l.Color = BLUE; l.Range = 60; l.Brightness = 2.2; l.Shadows = false; l.Parent = plume
        end
    end
    -- 2. the four brackets beside the middle thruster: off the back plate, out past the rim
    for _, st in ipairs({-1, 1}) do
        for _, sr in ipairs({-1, 1}) do
            local t = st * 6.65
            local r0, r1 = sr > 0 and 7 or -10.4, sr > 0 and 10.4 or -7
            box("BracketFoot", 17, 18.6, r0, r1, t - 1.7, t + 1.7, SHADE, METAL)
            box("Bracket", 18.6, 26.6, r0 + (sr > 0 and .6 or 0), r1 - (sr > 0 and 0 or .6), t - 1, t + 1, PANEL, METAL)
            box("BracketCap", 26.6, 27.4, r0 + (sr > 0 and .3 or -.3), r1 + (sr > 0 and .3 or -.3), t - 1.3, t + 1.3, WHITE, METAL)
            glow(box("BracketBolt", 27.4, 27.6, sr * 8.7 - .4, sr * 8.7 + .4, t - .4, t + .4, PIT, METAL))
        end
    end
end
for _, deg in ipairs(PODS) do pod(deg) end

for _, d in ipairs(copy.MainRing:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationUnderBoostersArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationUnderBoostersArchive"
archive:SetAttribute("Reason", "Boosters under the ring, December 4: the station with the outward booster bays, archived not deleted")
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
    local recording = history:TryBeginRecording("Station: boosters under the ring")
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
-- One pod on its own to look at before applying (call with false to remove).
local function sample(on)
    local old = workspace:FindFirstChild("BoosterPodSample"); if old then old:Destroy() end
    if on then
        local s = boosters:FindFirstChild("Pod"):Clone(); s.Name = "BoosterPodSample"; s.Parent = workspace
    end
end
shared.StationUnderBoosters = {snapshot = snapshot, apply = apply, undo = undo, sample = sample, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
