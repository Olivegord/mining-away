-- The main ring gets its thickness back and flies on boosters (owner, December 4, with a
-- drawing of a three-thruster engine bay: "keep some of the thickness. its paper thin now.
-- moreover. it should be flying. in the thickness, add these inset glowing boosters. add a few
-- of them around. make sure to model the: 1. edges or like covers around it 2. those 4 little
-- rectnalges around and going outwards next to teh middle one. the multiple layers of insets
-- to get to the thrusters; they are geometric").
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_rings.lua):
--   * Map.SkyStation (replaced by a copy): MainRing gains RingHull, a band 12 thick and 32 deep
--     round the outer deck (198..210 out, 668 up to .1 under the deck) with a keel stepping in
--     under it, and Boosters: four engine bays let into that band, in the lanes between plots
--     (22.5, 112.5, 202.5, 292.5 degrees). A bay is a 46 x 22 mouth under a hood with side
--     covers and a sill, three stepped insets down to a blue back plate, three thrusters (a
--     dark housing, a lit blue ring, a white core, a faint plume; the middle one bigger), four
--     brackets beside the middle thruster running from the back plate out to the mouth, and a
--     slatted vent in each cheek. Nothing a player stands on changes.
--   * Archived (moved, nothing deleted) into ServerStorage.StationBoostersArchive: the old one.
-- shared.StationBoosters = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationBoosters) and mirror with
-- tools/refresh_station_boosters.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(not station:FindFirstChild("Spine") and station.MainRing:FindFirstChild("OuterDeck") and not station.MainRing:FindFirstChild("RingHull"),
    "Expected the two-ring station")
assert(not storage:FindFirstChild("StationBoostersArchive"), "StationBoostersArchive already exists")

local DECK_R, DECK_TOP = 198, 699.8
local R1 = 210                 -- the band's outer face
local Y0, Y1 = 668, DECK_TOP - .1
local N = 64
local BAYS = {22.5, 112.5, 202.5, 292.5}
local BAY_HALF = math.rad(8.5) -- band blocks this near a bay's middle make way for it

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
local function inBay(a)
    for _, deg in ipairs(BAYS) do if apart(a, math.rad(deg)) < BAY_HALF then return true end end
    return false
end
local function ring(parent, name, r0, r1, y0, y1, color, material, skip)
    for i = 0, N - 1 do
        local a = (i + .5) / N * math.pi * 2
        if not (skip and skip(a, i)) then
            local mid = (r0 + r1) / 2
            local w = 2 * r1 * math.tan(math.pi / N) + .02
            new(parent, name, Vector3.new(r1 - r0, y1 - y0, w),
                CFrame.new(math.cos(a) * mid, (y0 + y1) / 2, math.sin(a) * mid) * CFrame.Angles(0, -a, 0), color, material)
        end
    end
end

local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 4: two rings; the main ring thick again, flying on four booster bays")

-- The band and its keel ---------------------------------------------------------------------
local hull = model(copy.MainRing, "RingHull")
ring(hull, "Band", DECK_R, R1, Y0, Y1, WHITE, METAL, inBay)
ring(hull, "Windows", R1 - .2, R1 + .3, 687, 691, WINDOW, GLASS, inBay)
ring(hull, "Seam", R1 - .2, R1 + .25, 676, 676.8, SHADE, METAL, inBay)
ring(hull, "Keel", DECK_R - 10, R1 - 4, 660, Y0, PANEL, METAL)
ring(hull, "KeelEdge", DECK_R - 18, DECK_R - 10, 664, DECK_TOP - 4.1, SHADE, METAL)
for i = 0, N - 1 do
    local a = (i + .5) / N * math.pi * 2
    if not inBay(a) then
        local at = CFrame.new(math.cos(a) * (R1 + .2), 0, math.sin(a) * (R1 + .2)) * CFrame.Angles(0, -a, 0)
        if i % 4 == 1 then new(hull, "Rib", Vector3.new(1.2, Y1 - Y0 - .6, 1.6), at + Vector3.new(0, (Y0 + Y1) / 2, 0), PANEL, METAL) end
        if i % 8 == 7 then glow(new(hull, "Light", Vector3.new(1, 1.2, 1.2), at + Vector3.new(0, 680, 0), AMBER, NEON)) end
    end
end

-- The bays ------------------------------------------------------------------------------------
-- A bay's own frame: `out` from the band's face (negative is into the band), `up` from the
-- band's middle, `tan` along the ring.
local boosters = model(copy.MainRing, "Boosters")
local MIDY = (Y0 + Y1) / 2
local HALF_H = (Y1 - Y0) / 2
local function bay(deg)
    local a = math.rad(deg)
    local m = model(boosters, "Bay")
    local face = CFrame.new(math.cos(a) * R1, MIDY, math.sin(a) * R1) * CFrame.Angles(0, -a, 0)
    local function box(name, o0, o1, u0, u1, t0, t1, color, material)
        return new(m, name, Vector3.new(o1 - o0, u1 - u0, t1 - t0), face * CFrame.new((o0 + o1) / 2, (u0 + u1) / 2, (t0 + t1) / 2), color, material)
    end
    local function disc(name, o0, o1, up, tan, dia, color, material)
        local p = new(m, name, Vector3.new(o1 - o0, dia, dia), face * CFrame.new((o0 + o1) / 2, up, tan), color, material)
        p.Shape = Enum.PartType.Cylinder
        return p
    end
    -- the housing that replaces the band here: a back wall, and a mouth 46 x 22
    box("Housing", -12.2, -9.5, -HALF_H, HALF_H, -32, 32, DARK, METAL)
    box("Housing", -9.5, 0, 11, HALF_H, -32, 32, WHITE, METAL)
    box("Housing", -9.5, 0, -HALF_H, -11, -32, 32, WHITE, METAL)
    for _, s in ipairs({-1, 1}) do
        box("Housing", -9.5, 0, -11, 11, s > 0 and 23 or -32, s > 0 and 32 or -23, WHITE, METAL)
        -- 1. the covers: cheeks that stand proud of the band, each with a slatted vent
        box("Cheek", 0, 2.6, -13, 13.5, s > 0 and 23 or -34, s > 0 and 34 or -23, PANEL, METAL)
        box("CheekEdge", 2.6, 3.4, -13, 13.5, s > 0 and 23 or -24.4, s > 0 and 24.4 or -23, SHADE, METAL)
        box("Vent", 2.5, 2.9, -8, 8, s > 0 and 26 or -32, s > 0 and 32 or -26, PIT, METAL)
        for k = -3, 3 do
            glow(box("VentSlat", 2.8, 3.2, k * 2.2 - .45, k * 2.2 + .45, s > 0 and 26.6 or -31.4, s > 0 and 31.4 or -26.6, BLUE, NEON)).Transparency = .25
        end
    end
    box("Hood", 0, 4.2, 11, 14.6, -34, 34, PANEL, METAL)
    box("HoodBrow", 4.2, 5.4, 11, 13, -30, 30, SHADE, METAL)
    box("HoodRib", 0, 4.4, 14.6, 15.4, -8, 8, WHITE, METAL)
    box("Sill", 0, 2.8, -14, -11, -34, 34, PANEL, METAL)
    box("SillEdge", 2.8, 3.6, -13, -11, -22, 22, SHADE, METAL)
    -- 2. the insets: each layer a frame narrower than the one before it
    local layers = {{-3, 0, 23, 11, DARK}, {-6, -3, 21.5, 9.75, PIT}, {-9.5, -6, 20, 8.5, DARK}}
    for i = 2, #layers do
        local o0, o1, w, h = layers[i][1], layers[i][2], layers[i][3], layers[i][4]
        local W, H = layers[1][3], layers[1][4]
        local c = layers[i][5]
        box("Inset", o0, o1, h, H, -W, W, c, METAL)
        box("Inset", o0, o1, -H, -h, -W, W, c, METAL)
        box("Inset", o0, o1, -h, h, w, W, c, METAL)
        box("Inset", o0, o1, -h, h, -W, -w, c, METAL)
    end
    -- the corners of the deepest frame are cut off
    for _, st in ipairs({-1, 1}) do
        for _, sy in ipairs({-1, 1}) do
            new(m, "InsetCorner", Vector3.new(3.4, 4, 4), face * CFrame.new(-7.75, sy * 8.5, st * 20) * CFrame.Angles(math.pi / 4, 0, 0), PIT, METAL)
        end
    end
    box("BackPlate", -9.5, -9.1, -8.5, 8.5, -20, 20, PLATE, METAL)
    for _, y in ipairs({-7.6, 7.6}) do glow(box("BackTrim", -9.1, -8.9, y - .2, y + .2, -19, 19, BLUE, NEON)) end
    -- the thrusters: the middle one bigger
    for i, t in ipairs({{-13.4, 10}, {0, 12.4}, {13.4, 10}}) do
        local tan, d = t[1], t[2]
        box("Mount", -9.1, -7.6, -d / 2 - 1, d / 2 + 1, tan - d / 2 - 1, tan + d / 2 + 1, DARK, METAL)
        disc("Thruster", -9.1, -4.4, 0, tan, d + 2.6, PIT, METAL)
        disc("ThrusterLip", -4.6, -3.8, 0, tan, d + 1.2, SHADE, METAL)
        glow(disc("ThrusterRing", -3.9, -3.5, 0, tan, d, BLUE, NEON))
        disc("ThrusterThroat", -3.7, -3.3, 0, tan, d - 2.2, PIT, METAL)
        glow(disc("ThrusterCore", -3.4, -3, 0, tan, d - 4.6, CORE, NEON))
        local plume = glow(disc("ThrusterPlume", -3, 9, 0, tan, d - 3.4, BLUE, NEON)); plume.Transparency = .86
        if i == 2 then
            local l = Instance.new("PointLight"); l.Color = BLUE; l.Range = 60; l.Brightness = 2.2; l.Shadows = false; l.Parent = plume
        end
    end
    -- the four brackets beside the middle thruster, from the back plate out to the mouth
    for _, st in ipairs({-1, 1}) do
        for _, sy in ipairs({-1, 1}) do
            local t, u = st * 6.9, sy * 6.2
            box("BracketFoot", -9.1, -7.2, u - 3.6, u + 3.6, t - 2.2, t + 2.2, SHADE, METAL)
            box("Bracket", -7.2, -.6, u - 2.6, u + 2.6, t - 1.3, t + 1.3, PANEL, METAL)
            box("BracketCap", -.6, .4, u - 3, u + 3, t - 1.7, t + 1.7, WHITE, METAL)
            glow(box("BracketBolt", .4, .6, u - .5, u + .5, t - .5, t + .5, PIT, METAL))
        end
    end
end
for _, deg in ipairs(BAYS) do bay(deg) end

for _, d in ipairs(copy.MainRing:GetDescendants()) do if d:IsA("BasePart") then d.Locked = false end end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationBoostersArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationBoostersArchive"
archive:SetAttribute("Reason", "Thick ring and boosters, December 4: the thin two-ring station, archived not deleted")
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
    local recording = history:TryBeginRecording("Station: thick ring and boosters")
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
-- One bay on its own, far off the map, to look at before applying (call with false to remove).
local function sample(on)
    local old = workspace:FindFirstChild("BoosterBaySample"); if old then old:Destroy() end
    if on then
        local s = boosters:FindFirstChild("Bay"):Clone(); s.Name = "BoosterBaySample"; s.Parent = workspace
    end
end
shared.StationBoosters = {snapshot = snapshot, apply = apply, undo = undo, sample = sample, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
