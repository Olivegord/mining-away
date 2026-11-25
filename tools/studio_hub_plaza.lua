-- Hub plaza (owner, November 25): "the main area is really bad. work on cleaning it up ...
-- the middle should definetely be better. also the old field thing can be removed for the
-- most part. really start making this look more polished."
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * archives (moves, nothing is deleted) into ServerStorage.HubPlazaArchive:
--       - the old field: Map.CrystalRun's five beds, FlatGround, ChargingStation and
--         ChargeIndicator (the empty CrystalRun folder stays: it keeps the whole-field mode;
--         World.lua treats a CrystalRun without beds as retired), Map.QuarryWorld.Fields
--         (bed beacons) and Map.QuarryWorld.Paths (the slab paths out to the beds);
--       - the three 'later' shop stands Map.CobaltShop, VioletShop and EmeraldShop;
--       - the charging pylons and tips in Map.QuarryWorld.Stations (no charger any more).
--   * moves the two live shops onto the hub's north axis, either side of the plaza:
--     Quartz Workshop to x=-16, Star Shop to x=16, each obelisk on its outer side.
--   * adds Map.HubPlaza: a round stone plaza north of the spawn with a two-step plinth, the
--     game's own crystal (workspace.Crystal's union) as a three-crystal monument with a soft
--     light, eight lamp bollards, a pad under the sell Converter like the other stations, and
--     a trim around the hub's edge.
-- shared.HubPlaza = {snapshot, apply, undo}; export the snapshot sections and mirror them with
-- tools/refresh_hub_plaza.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local root = workspace.MiningAway
local map = root.Map
local run = map.CrystalRun
local quarry = map.QuarryWorld
assert(not map:FindFirstChild("HubPlaza"), "HubPlaza already exists")
assert(not storage:FindFirstChild("HubPlazaArchive"), "HubPlazaArchive already exists")

local pad = map.SimpleFlatTestMap.HubPad
local TOP = pad.Position.Y + pad.Size.Y / 2 -- 4.0
local MAP = "Workspace.MiningAway.Map"

local P = {
    stone = Color3.fromRGB(214, 200, 174),
    rim = Color3.fromRGB(150, 132, 112),
    dark = Color3.fromRGB(96, 86, 80),
    cap = Color3.fromRGB(196, 176, 146),
    gold = Color3.fromRGB(240, 186, 70),
    lamp = Color3.fromRGB(255, 236, 190),
    crystal = Color3.fromRGB(232, 70, 96),
}

local plaza = Instance.new("Folder")
plaza.Name = "HubPlaza"
plaza:SetAttribute("Reason", "Hub clean-up, November 25")

local function part(parent, name, cf, size, color, opts)
    opts = opts or {}
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.CanCollide = opts.collide ~= false
    p.CanQuery = opts.collide ~= false
    p.CanTouch = false
    p.CastShadow = opts.shadow == true
    p.Shape = opts.shape or Enum.PartType.Block
    p.Material = opts.material or Enum.Material.SmoothPlastic
    p.Color = color
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = cf
    p.Parent = parent
    return p
end
-- A flat disc: a cylinder's axis is X, so turn it upright.
local UP = CFrame.Angles(0, 0, math.pi / 2)
local function disc(parent, name, center, diameter, height, bottom, color, opts)
    return part(parent, name, CFrame.new(center.X, bottom + height / 2, center.Z) * UP,
        Vector3.new(height, diameter, diameter), color, (function()
            opts = opts or {}
            opts.shape = Enum.PartType.Cylinder
            return opts
        end)())
end

-- Plaza and monument ------------------------------------------------------------------------
local C = Vector3.new(0, TOP, -12)
local monument = Instance.new("Folder")
monument.Name = "Monument"
monument.Parent = plaza
disc(monument, "PlazaRim", C, 27, .12, TOP, P.rim, {collide = false})
disc(monument, "Plaza", C, 26, .16, TOP, P.stone, {collide = false})
disc(monument, "StepLow", C, 16, .7, TOP, P.dark)
disc(monument, "StepHigh", C, 12, .7, TOP + .7, P.cap)
disc(monument, "GoldInlay", C, 12.6, .06, TOP + .7, P.gold, {collide = false})
local plinthTop = TOP + 1.4

local source = workspace:FindFirstChild("Crystal") and workspace.Crystal:FindFirstChild("Mesh")
assert(source and source:IsA("UnionOperation"), "Missing workspace.Crystal.Mesh (the game's crystal)")
local function crystal(name, scale, offset, tilt, yaw)
    local c = source:Clone()
    c:ClearAllChildren()
    c.Name = name
    c.Anchored = true
    c.CanCollide = true
    c.CanQuery = true
    c.CanTouch = false
    c.CastShadow = true
    c.Material = Enum.Material.SmoothPlastic
    c.Color = P.crystal
    c.UsePartColor = true
    c.Size = source.Size * scale
    local h = c.Size.Y / 2
    c.CFrame = CFrame.new(C.X + offset.X, plinthTop + h * math.cos(tilt) - .3, C.Z + offset.Z)
        * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt)
    c.Parent = monument
    return c
end
local big = crystal("CrystalHeart", 2.3, Vector3.zero, 0, math.rad(20))
crystal("CrystalLeft", 1.3, Vector3.new(-3.6, 0, 1.1), math.rad(22), math.rad(-15))
crystal("CrystalRight", 1.1, Vector3.new(3.3, 0, 1.6), math.rad(-24), math.rad(40))
local glow = Instance.new("PointLight")
glow.Name = "Glow"
glow.Color = Color3.fromRGB(255, 150, 170)
glow.Range = 20
glow.Brightness = .7
glow.Shadows = false
glow.Parent = big

local bollards = Instance.new("Folder")
bollards.Name = "Bollards"
bollards.Parent = monument
for k = 1, 8 do
    local a = (k - .5) * math.pi / 4
    local at = C + Vector3.new(math.cos(a) * 11.6, 0, math.sin(a) * 11.6)
    disc(bollards, "Post", at, .8, 1.3, TOP + .16, P.dark)
    part(bollards, "Lamp", CFrame.new(at.X, TOP + 1.46 + .32, at.Z), Vector3.new(.64, .64, .64), P.lamp,
        {shape = Enum.PartType.Ball, material = Enum.Material.Neon, collide = false})
end

-- Sell pad: the Converter stands on the bare floor; give it a pad like the other stations.
local converter = workspace:FindFirstChild("Converter")
assert(converter and converter:IsA("BasePart"), "Missing workspace.Converter")
local sell = Instance.new("Folder")
sell.Name = "SellPad"
sell.Parent = plaza
local cp = converter.Position
part(sell, "ConverterPad", CFrame.new(cp.X, TOP + .2, cp.Z), Vector3.new(9, .4, 9), P.rim)
part(sell, "ConverterPadTrim", CFrame.new(cp.X, TOP + .42, cp.Z), Vector3.new(7.6, .06, 7.6), P.gold,
    {collide = false})

-- Hub trim: a low darker kerb around the pad's edge frames the hub against the field.
local trim = Instance.new("Folder")
trim.Name = "HubTrim"
trim.Parent = plaza
local hx, hz, w = pad.Size.X / 2, pad.Size.Z / 2, 1.4
local cx, cz = pad.Position.X, pad.Position.Z
part(trim, "North", CFrame.new(cx, TOP + .06, cz - hz + w / 2), Vector3.new(pad.Size.X, .12, w), P.rim, {collide = false})
part(trim, "South", CFrame.new(cx, TOP + .06, cz + hz - w / 2), Vector3.new(pad.Size.X, .12, w), P.rim, {collide = false})
part(trim, "West", CFrame.new(cx - hx + w / 2, TOP + .06, cz), Vector3.new(w, .12, pad.Size.Z - w * 2), P.rim, {collide = false})
part(trim, "East", CFrame.new(cx + hx - w / 2, TOP + .06, cz), Vector3.new(w, .12, pad.Size.Z - w * 2), P.rim, {collide = false})

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "HubPlazaArchive"
archive:SetAttribute("Reason", "Hub clean-up, November 25: old field and unused stands archived, not deleted")

local moveHandles, moves = {}, {}
local function path(inst)
    return inst:GetFullName()
end
local function plan(inst)
    assert(inst, "Missing an archive item")
    table.insert(moveHandles, {inst, inst.Parent})
    local entry = {path = path(inst), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.HubPlazaArchive"}
    if inst:IsA("BasePart") then
        local p = inst.Position
        entry.anchor = {p.X, p.Y, p.Z}
    end
    table.insert(moves, entry)
end
for _, key in ipairs({"Quartz", "Ruby", "Cobalt", "Violet", "Emerald"}) do plan(run:FindFirstChild(key)) end
plan(run:FindFirstChild("FlatGround"))
plan(run:FindFirstChild("ChargingStation"))
plan(run:FindFirstChild("ChargeIndicator"))
plan(quarry:FindFirstChild("Fields"))
plan(quarry:FindFirstChild("Paths"))
for _, name in ipairs({"CobaltShop", "VioletShop", "EmeraldShop"}) do plan(map:FindFirstChild(name)) end
for _, p in ipairs(quarry.Stations:GetChildren()) do
    if p.Name == "ChargePylon" or p.Name == "ChargeTip" then plan(p) end
end
assert(#run:GetChildren() == 8, "CrystalRun holds something new; reconcile first")

-- Shop moves ----------------------------------------------------------------------------------
local edits, editHandles = {}, {}
local function shift(inst, dx)
    assert(inst and inst:IsA("Part"), "Shop part missing or not a Part")
    local before = inst.Position
    local after = before + Vector3.new(dx, 0, 0)
    table.insert(editHandles, {inst, before, after})
    table.insert(edits, {path = path(inst), class = "Part", anchor = {before.X, before.Y, before.Z},
        before = {position = {before.X, before.Y, before.Z}}, after = {position = {after.X, after.Y, after.Z}}})
end
local function shop(name, counter, dx)
    local s = map[name]
    shift(s, dx)
    shift(s[counter].Base, dx)
    shift(s[counter].Top, dx)
    shift(s.ShopSign, dx)
end
-- Quartz -36 -> -16 (+20), Star -18 -> 16 (+34)
shop("QuartzShop", "QuartzCounter", 20)
shop("RubyShop", "StarCounter", 34)
-- Obelisks go to each shop's outer side (x = -22.2 and 22.2).
for _, p in ipairs(quarry.Stations:GetChildren()) do
    if p.Name == "ShopObelisk" or p.Name == "ShopObeliskTop" then
        local x = p.Position.X
        if math.abs(x + 29.8) < .2 then shift(p, -22.2 - x)
        elseif math.abs(x + 11.8) < .2 then shift(p, 22.2 - x) end
    end
end
assert(#edits == 12, "Expected 12 shop part moves, got " .. #edits)

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    scenery = encode(serialize:SerializeInstancesAsync({plaza})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
    edits = encode(buffer.fromstring(http:JSONEncode(edits))),
}

local function apply()
    assert(not plaza.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    for _, h in ipairs(editHandles) do assert((h[1].Position - h[2]).Magnitude < 1e-3, "Moved since staging: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Hub plaza")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    for _, h in ipairs(editHandles) do h[1].Position = h[3] end
    plaza.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), moved = #editHandles, plaza = #plaza:GetDescendants()}
end
local function undo()
    plaza.Parent = nil
    for _, h in ipairs(editHandles) do h[1].Position = h[2] end
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.HubPlaza = {snapshot = snapshot, apply = apply, undo = undo}
return {moves = #moves, edits = #edits,
    bytes = {scenery = #snapshot.scenery, archive = #snapshot.archive, moves = #snapshot.moves, edits = #snapshot.edits}}
