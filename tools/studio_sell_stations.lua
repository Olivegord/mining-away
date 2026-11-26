-- Sell stations as cube compositions (owner, November 25): "same with sell stations, they should
-- be more abstract and blocky, made of cubes with the different textures, and then one colored
-- element like a ring or something to differentiate."
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * adds Map.SellStations: four small compositions of matte cubes in the Flat greys
--     (src/Flat.lua: bone, paper, stone, taupe, ash, soot, coal) in Concrete, Slate, Plaster and
--     SmoothPlastic. Each has a column with a collar ("Ring") and exactly one coloured element,
--     in the colours the primary-colour pass gave these stations (ed27b27, 7a2572d):
--       Sell (the Converter)    its Ring, yellow 255,214,0 (cash is yellow in the HUD)
--       Vacuum (Quartz stand)   its existing ShopSign, red 255,0,0 (the Gear Shop's Vacuum tab)
--       Crew (Ruby/Star stand)  its existing ShopSign, blue 0,64,255 (the Crew tab)
--       Pack (the pack counter) none while cards are tabled: "colour goes only on what matters;
--                               anything you cannot use yet stays grey" (its Ring takes a colour
--                               when packs come back)
--     so the shops' and the pack's Rings are grey, and the obelisks' neon tops (a second colour
--     on each shop) go to the archive.
--   * hides (Transparency 0 -> 1) the two gameplay parts that drew the old look, so every script
--     still finds them where it did: Workspace.Converter and PackStationAssembly.PackStation.
--     Their size and place stay; the new cubes cover them and keep a top where the sale drops
--     its rocks (station top + .3).
--   * archives (moves, nothing is deleted) into ServerStorage.SellStationArchive: the hub
--     plaza's SellPad, the PackStationPad, the three pack cards and faces, the two shop
--     obelisks and their neon tops, and the two counter models (QuartzCounter, StarCounter).
-- The shop stands (invisible prompt parts), their ShopSigns, prompts and attributes are not
-- touched. shared.SellStations = {snapshot, apply, undo}; export the snapshot sections and
-- mirror them with tools/refresh_sell_stations.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("SellStations"), "SellStations already exists")
assert(not storage:FindFirstChild("SellStationArchive"), "SellStationArchive already exists")

local pad = map.SimpleFlatTestMap.HubPad
local F = pad.Position.Y + pad.Size.Y / 2 -- the hub floor, 4.0

local C = {
    bone = Color3.fromRGB(246, 244, 243), paper = Color3.fromRGB(232, 227, 226),
    stone = Color3.fromRGB(208, 201, 200), taupe = Color3.fromRGB(168, 160, 159),
    ash = Color3.fromRGB(128, 121, 119), soot = Color3.fromRGB(78, 73, 72),
    coal = Color3.fromRGB(46, 43, 43),
    yellow = Color3.fromRGB(255, 214, 0),
}
local M = Enum.Material

local converter = workspace:FindFirstChild("Converter")
local packAssembly = map.SimpleFlatTestMap:FindFirstChild("PackStationAssembly")
local packStation = packAssembly and packAssembly:FindFirstChild("PackStation")
local quartz, ruby = map:FindFirstChild("QuartzShop"), map:FindFirstChild("RubyShop")
for _, p in ipairs({converter, packStation, quartz, ruby}) do
    assert(p and p:IsA("Part"), "Missing a station part")
end
assert(converter.Transparency == 0 and packStation.Transparency == 0, "Station parts already hidden")
assert(quartz.Transparency == 1 and ruby.Transparency == 1, "Shop stands are expected to be invisible")
assert(math.abs(converter.Position.Y - converter.Size.Y / 2 - F) < .05, "Converter is not on the hub floor")
assert(math.abs(packStation.Position.Y - packStation.Size.Y / 2 - F) < .05, "Pack counter is not on the hub floor")

local root = Instance.new("Folder")
root.Name = "SellStations"
root:SetAttribute("Reason", "Blocky sell stations, November 25: cubes in the Flat greys, one coloured ring each")

local count = 0
-- `at` is the bottom-centre of the block, relative to `origin` at floor height.
local function cube(parent, name, origin, at, size, color, material)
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
    p.CFrame = CFrame.new(origin + at + Vector3.new(0, size.Y / 2, 0))
    p.Parent = parent
    count += 1
    return p
end
local function station(name, interaction)
    local f = Instance.new("Folder")
    f.Name = name
    f:SetAttribute("Station", interaction)
    f.Parent = root
    return f
end
local V = Vector3.new

-- Sell: a tower over the Converter. Its cap's top sits where the sale lands its rocks.
do
    local s = station("Sell", "Converter")
    local o = V(converter.Position.X, F, converter.Position.Z)
    local top = converter.Size.Y + .04 -- 7.9 above the floor
    cube(s, "Plinth", o, V(0, 0, 0), V(9, .5, 9), C.stone, M.Concrete)
    cube(s, "Body", o, V(0, .5, 0), V(4.4, 4.4, 4.4), C.soot, M.Slate)
    cube(s, "Ring", o, V(0, 4.9, 0), V(5.2, .6, 5.2), C.yellow, M.SmoothPlastic)
    cube(s, "Cap", o, V(0, 5.5, 0), V(4.4, top - 5.5, 4.4), C.bone, M.SmoothPlastic)
    cube(s, "Loose", o, V(-3.2, .5, 3.2), V(2, 2, 2), C.taupe, M.Plaster)
    cube(s, "Loose", o, V(3.4, .5, -3.3), V(1.2, 1.2, 1.2), C.coal, M.Concrete)
end

-- Pack: the counter top is four cubes of different finish over the (hidden) PackStation; the
-- back corner rises into a column with the ring. The emptiers and the sale use the front half.
do
    local s = station("Pack", "Pack")
    local o = V(packStation.Position.X, F, packStation.Position.Z)
    local h = packStation.Size.Y -- 3, the counter top the emptiers land on
    local q = packStation.Size.X / 2 + .05 -- 5.05, so the four blocks just cover the old 10x10
    cube(s, "Block", o, V(q / 2, 0, q / 2), V(q, h, q), C.paper, M.Concrete)
    cube(s, "Block", o, V(-q / 2, 0, q / 2), V(q, h, q), C.ash, M.Slate)
    cube(s, "Block", o, V(q / 2, 0, -q / 2), V(q, h, q), C.stone, M.Plaster)
    cube(s, "Body", o, V(-q / 2, 0, -q / 2), V(q, 5, q), C.coal, M.Slate)
    cube(s, "Ring", o, V(-q / 2, 5, -q / 2), V(q + .8, .6, q + .8), C.stone, M.SmoothPlastic)
    cube(s, "Cap", o, V(-q / 2, 5.6, -q / 2), V(3.4, 3.4, 3.4), C.bone, M.SmoothPlastic)
    cube(s, "Loose", o, V(q + 1.1, 0, -q + .6), V(1.6, 1.6, 1.6), C.taupe, M.Concrete)
end

-- Shop stands: a low counter of two cubes under the sign (its bottom is at 5.95, so the counter
-- top stays at 5.9), and a column where the obelisk stood, on the outer side. The red or blue
-- sign stays the stand's one colour.
local function shop(name, interaction, stand, side, signColor)
    local s = station(name, interaction)
    local o = V(stand.Position.X, F, stand.Position.Z)
    local sign = stand:FindFirstChild("ShopSign")
    assert(sign and sign.Position.Y - sign.Size.Y / 2 > F + 1.9, "Shop sign sits lower than expected")
    assert(sign.Color == signColor, name .. " sign is not its primary colour; reconcile the colour pass first")
    cube(s, "Block", o, V(-2.1 * side, 0, 0), V(4.2, 1.9, 4.2), C.paper, M.Concrete)
    cube(s, "Block", o, V(2.1 * side, 0, 0), V(4.2, 1.9, 4.2), C.ash, M.Slate)
    cube(s, "Loose", o, V(4.9 * side, 0, 1.6), V(1.2, 1.2, 1.2), C.taupe, M.Plaster)
    -- The obelisk stood 6.2 out; 7 leaves only the sign's last 1.5 studs slotted into the column.
    local c = o + V(7 * side, 0, -1)
    cube(s, "Body", c, V(0, 0, 0), V(3, 3, 3), C.soot, M.Slate)
    cube(s, "Block", c, V(0, 3, 0), V(2.4, 2.4, 2.4), C.stone, M.Concrete)
    cube(s, "Ring", c, V(0, 5.4, 0), V(3, .6, 3), C.taupe, M.SmoothPlastic)
    cube(s, "Cap", c, V(0, 6, 0), V(1.8, 1.8, 1.8), C.bone, M.SmoothPlastic)
end
-- side: which way is "outer" (where each obelisk stood), -1 west for Quartz, +1 east for Ruby.
shop("Vacuum", "Shop:Quartz", quartz, -1, Color3.fromRGB(255, 0, 0))
shop("Crew", "Shop:Ruby", ruby, 1, Color3.fromRGB(0, 64, 255))

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "SellStationArchive"
archive:SetAttribute("Reason", "Blocky sell stations, November 25: old station visuals archived, not deleted")

local moveHandles, moves = {}, {}
local function plan(inst)
    assert(inst, "Missing an archive item")
    table.insert(moveHandles, {inst, inst.Parent})
    local entry = {path = inst:GetFullName(), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.SellStationArchive"}
    if inst:IsA("BasePart") then
        local p = inst.Position
        entry.anchor = {p.X, p.Y, p.Z}
    end
    table.insert(moves, entry)
end
plan(map.HubPlaza:FindFirstChild("SellPad"))
plan(packAssembly:FindFirstChild("PackStationPad"))
plan(quartz:FindFirstChild("QuartzCounter"))
plan(ruby:FindFirstChild("StarCounter"))
local decor = {PackCard = 3, PackCardFace = 3, ShopObelisk = 2, ShopObeliskTop = 2}
local seen = {}
for _, p in ipairs(map.QuarryWorld.Stations:GetChildren()) do
    if decor[p.Name] then
        plan(p)
        seen[p.Name] = (seen[p.Name] or 0) + 1
    end
end
for name, n in pairs(decor) do assert(seen[name] == n, "Expected " .. n .. " " .. name) end
assert(#moves == 14, "Expected 14 archive moves, got " .. #moves)

-- Hidden gameplay parts --------------------------------------------------------------------
local edits, editHandles = {}, {}
for _, p in ipairs({converter, packStation}) do
    local at = p.Position
    table.insert(editHandles, p)
    table.insert(edits, {path = p:GetFullName(), class = "Part", anchor = {at.X, at.Y, at.Z},
        before = {transparency = 0}, after = {transparency = 1}})
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    scenery = encode(serialize:SerializeInstancesAsync({root})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    edits = encode(buffer.fromstring(http:JSONEncode(edits))),
}

local function apply()
    assert(not root.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    for _, p in ipairs(editHandles) do assert(p.Transparency == 0, "Changed since staging: " .. p:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Blocky sell stations")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    for _, p in ipairs(editHandles) do p.Transparency = 1 end
    root.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), hidden = #editHandles, parts = count}
end
local function undo()
    root.Parent = nil
    for _, p in ipairs(editHandles) do p.Transparency = 0 end
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.SellStations = {snapshot = snapshot, apply = apply, undo = undo, root = root}
return {moves = #moves, edits = #edits, parts = count,
    bytes = {scenery = #snapshot.scenery, archive = #snapshot.archive, moves = #snapshot.moves, edits = #snapshot.edits}}
