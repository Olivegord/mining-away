-- Square plots on the ring, and a slab for the Stock Shop (owner, November 29: "do the
-- ring, with square plots"; the wedges made bases hard to build on a grid).
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * Map.PlotRing (replaced by a rebuilt copy, same names and attributes): eight 80 x 80
--     squares, centres 152 studs out on the old spokes (0, 45, ... 315 degrees), each
--     squared to its spoke and facing the hub, so neighbours keep a 12-stud lane at their
--     inner corners. They run 112 out to 196 (corners). Matches DigCube.HUB_PLOTS.
--     Every plot keeps its PlotIndex, AngleDegrees and TestPlot; Center, SignSpot and
--     StorageSpot move out with it. Its outline is the old chalk strip in 8-stud pieces;
--     its gate (PlotSign) stands on the lane 6 studs before its inner edge; a stone Path
--     (the hub's path, same width and colour) runs from the hub's rim to the gate,
--     except to the test plot: Map.MineralLineup (left where it is; a copy would add 5 MB
--     of specimen meshes) now stands on that lane in front of it.
--   * Map.StockShop (new): StockSlab, a copy of the Crew stand's slab in the hub's free gap
--     at 67.5 degrees (radius 40). The kiosk itself is placed at runtime
--     (ShopStands.stockStation / stockKiosk), as the Gear and Sell kiosks are.
--   * Archived (moved, nothing deleted) into ServerStorage.SquarePlotsArchive: the old
--     Map.PlotRing.
-- shared.SquarePlots = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py) and mirror with
-- tools/refresh_square_plots.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local map = workspace.MiningAway.Map
local oldRing = map.PlotRing
assert(oldRing:GetAttribute("Shape") == "RingWedge", "PlotRing is not the wedge ring")
assert(not map:FindFirstChild("StockShop"), "StockShop already exists")
assert(not storage:FindFirstChild("SquarePlotsArchive"), "SquarePlotsArchive already exists")

local RADIUS, SIZE, COUNT = 152, 80, 8
local INNER = RADIUS - SIZE / 2 -- 112
local OUTER = math.sqrt((RADIUS + SIZE / 2) ^ 2 + (SIZE / 2) ^ 2) -- 196.1, the outer corners
local GATE_R = INNER - 6
local STORAGE_R = INNER + 14
local RIM_R = 67.5 -- where the hub's paths end
local STOCK_DEG, STOCK_R = 67.5, 40

local strip = oldRing:FindFirstChild("Line", true)
assert(strip and strip:IsA("BasePart"), "No plot strip to copy")
local W, H, Y = math.min(strip.Size.X, strip.Size.Z), strip.Size.Y, strip.Position.Y
local hubPath = map.HubSquare:FindFirstChild("Path")
assert(hubPath, "No hub path to copy")
local crewSlab = map.HubSquare:FindFirstChild("CrewSlab")
assert(crewSlab, "No CrewSlab to copy")
local GROUND = 3.8 -- the hub ground's top (DigCube.GROUND), under the plot lines (top 4.0)

local function spoke(deg) local a = math.rad(deg); return Vector3.new(math.cos(a), 0, math.sin(a)) end

-- The ring -----------------------------------------------------------------------------------
local ring = Instance.new("Folder")
ring.Name = "PlotRing"
for k, v in pairs(oldRing:GetAttributes()) do ring:SetAttribute(k, v) end
ring:SetAttribute("PlotCount", COUNT)
ring:SetAttribute("Radius", RADIUS)
ring:SetAttribute("PlotSize", SIZE)
ring:SetAttribute("PlotInner", INNER)
ring:SetAttribute("PlotOuter", math.ceil(OUTER))
ring:SetAttribute("Shape", "Square")

local strips, paths = 0, 0
local function piece(parent, a, b)
    local len = (b - a).Magnitude
    local p = strip:Clone()
    for _, c in ipairs(p:GetChildren()) do c:Destroy() end
    p.Name = "Line"
    p.Size = Vector3.new(W, H, len + W * .5)
    local mid = (a + b) / 2
    p.CFrame = CFrame.lookAt(Vector3.new(mid.X, Y, mid.Z), Vector3.new(b.X, Y, b.Z))
    p.Parent = parent
    strips += 1
end
local oldPlots = oldRing:GetChildren()
table.sort(oldPlots, function(a, b) return (a:GetAttribute("PlotIndex") or 0) < (b:GetAttribute("PlotIndex") or 0) end)
assert(#oldPlots == COUNT, "Expected eight plots")
for _, old in ipairs(oldPlots) do
    local deg = old:GetAttribute("AngleDegrees")
    assert(typeof(deg) == "number", "Plot without an angle: " .. old.Name)
    local out = spoke(deg)
    local side = Vector3.new(-out.Z, 0, out.X)
    local plot = Instance.new("Folder")
    plot.Name = old.Name
    for k, v in pairs(old:GetAttributes()) do plot:SetAttribute(k, v) end
    local c = old:GetAttribute("Center")
    plot:SetAttribute("Center", Vector3.new(out.X * RADIUS, c.Y, out.Z * RADIUS))
    local sign = old:GetAttribute("SignSpot")
    plot:SetAttribute("SignSpot", Vector3.new(out.X * GATE_R, sign.Y, out.Z * GATE_R))
    local store = old:GetAttribute("StorageSpot")
    if typeof(store) == "Vector3" then plot:SetAttribute("StorageSpot", Vector3.new(out.X * STORAGE_R, store.Y, out.Z * STORAGE_R)) end
    -- Outline: four sides in 8-stud pieces.
    local h = SIZE / 2
    local corners = {}
    for _, uv in ipairs({{INNER, -h}, {INNER + SIZE, -h}, {INNER + SIZE, h}, {INNER, h}}) do
        table.insert(corners, out * uv[1] + side * uv[2])
    end
    for i = 1, 4 do
        local a, b = corners[i], corners[i % 4 + 1]
        local n = math.ceil((b - a).Magnitude / 8)
        for s = 1, n do piece(plot, a:Lerp(b, (s - 1) / n), a:Lerp(b, s / n)) end
    end
    -- The gate moves out along its spoke, turned as it was.
    local gate = old:FindFirstChild("PlotSign")
    assert(gate, "No gate on " .. old.Name)
    gate = gate:Clone()
    gate:PivotTo(gate:GetPivot() + out * (GATE_R - Vector2.new(sign.X, sign.Z).Magnitude))
    gate.Parent = plot
    -- The path from the hub's rim to the gate (none to the test plot).
    local path = not old:GetAttribute("TestPlot") and hubPath:Clone()
    if path then
    for _, ch in ipairs(path:GetChildren()) do ch:Destroy() end
    path.Name = "Path"
    local len = INNER - RIM_R
    local mid = out * (RIM_R + len / 2)
    local y = GROUND + .1 - hubPath.Size.Y / 2 -- its top .1 over the ground, under the plot lines
    path.Size = Vector3.new(hubPath.Size.X, hubPath.Size.Y, len)
    path.CFrame = CFrame.lookAt(Vector3.new(mid.X, y, mid.Z), Vector3.new(out.X * INNER, y, out.Z * INNER))
    path.Parent = plot
    paths += 1
    end
    plot.Parent = ring
end

-- The Stock Shop's slab -------------------------------------------------------------------
local stock = Instance.new("Folder")
stock.Name = "StockShop"
stock:SetAttribute("Reason", "Stock Shop, November 29: shells restocked every ten minutes (Shops.STOCK)")
local slab = crewSlab:Clone()
for _, ch in ipairs(slab:GetChildren()) do ch:Destroy() end
slab.Name = "StockSlab"
local at = spoke(STOCK_DEG) * STOCK_R
slab.CFrame = CFrame.lookAt(Vector3.new(at.X, crewSlab.Position.Y, at.Z), Vector3.new(0, crewSlab.Position.Y, 0))
slab.Parent = stock

-- Report: anything already standing where the plots now are --------------------------------
local report = {strips = strips, paths = paths, inPlots = {}}
local function inPlot(pos)
    for k = 0, COUNT - 1 do
        local o = spoke(k * 360 / COUNT)
        local u, v = pos.X * o.X + pos.Z * o.Z, -pos.X * o.Z + pos.Z * o.X
        if math.abs(u - RADIUS) <= SIZE / 2 and math.abs(v) <= SIZE / 2 then return true end
    end
    return false
end
for _, root in ipairs(map:GetChildren()) do
    if root ~= oldRing and root.Name ~= "MineralLineup" and root.Name ~= "PlotPit" then
        for _, p in ipairs(root:IsA("BasePart") and {root} or root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency < 1 and inPlot(p.Position) then
                table.insert(report.inPlots, p:GetFullName())
                if #report.inPlots > 20 then break end
            end
        end
    end
end

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "SquarePlotsArchive"
archive:SetAttribute("Reason", "Square plots, November 29: the wedge PlotRing, archived not deleted")
local moveHandles, moves = {}, {}
for _, inst in ipairs({oldRing}) do
    table.insert(moveHandles, {inst, inst.Parent})
    table.insert(moves, {path = inst:GetFullName(), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.SquarePlotsArchive"})
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    plots = encode(serialize:SerializeInstancesAsync({ring})),
    stock = encode(serialize:SerializeInstancesAsync({stock})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}

local function apply()
    assert(not ring.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Square plots and the Stock Shop slab")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    ring.Parent = map
    stock.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), plots = #ring:GetChildren(), strips = strips, paths = paths,
        stock = #stock:GetChildren()}
end
local function undo()
    ring.Parent = nil
    stock.Parent = nil
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.SquarePlots = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
