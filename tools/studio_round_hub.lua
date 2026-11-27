-- A round hub and radial plots (owner, November 26: "i want the central area to be a
-- cricle. currnetly it is a square in a circle cutout?? it is also cluttered and ugly.
-- make the plots around it radial, not a grid, and make it so you can mine in those plots").
--
-- Stages, in shared Edit of DRONEREVOLUTION:
--   * Map.RoundHub (new): the HubPad, now a 132-stud disc (same top, 4.0, same look), on a
--     darker rim disc two studs wider. The server blocks digging in a circle round a
--     cylinder HubPad (src/Server.lua) and the plots now dig.
--   * Map.CozyLamps, Map.LampDrones (replaced by moved copies): the twelve hub lamps, each
--     with its lamp drone, stand evenly round the rim instead of along a square's edges.
--     The two bench lamps and their drones stay where they are.
--   * Map.PlotRing (replaced): eight plots as wedges of a ring round the hub (80 to 176
--     studs out, a 12-stud lane between neighbours), outlined in short strips of the old
--     chalk line so the server can hide a piece over dug rock.
--   * Archived (moved, nothing deleted) into ServerStorage.RoundHubArchive: the old square
--     HubPad, HubPlaza.HubTrim (its straight edge lines), Monument.Bollards (the posts
--     crowding the monument), and the old CozyLamps, LampDrones and PlotRing.
-- shared.RoundHub = {snapshot, apply, undo, report}; export snapshot sections into
-- <section>.b64 and mirror with tools/refresh_round_hub.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local map = workspace.MiningAway.Map
assert(not map:FindFirstChild("RoundHub"), "RoundHub already exists")
assert(not storage:FindFirstChild("RoundHubArchive"), "RoundHubArchive already exists")
local oldPad = map.SimpleFlatTestMap.HubPad
assert(oldPad:IsA("Part") and oldPad.Shape == Enum.PartType.Block, "HubPad is not the old square pad")
local F = oldPad.Position.Y + oldPad.Size.Y / 2
assert(math.abs(F - 4) < .01, "Unexpected hub floor height")
local trim = map.HubPlaza.HubTrim
local bollards = map.HubPlaza.Monument.Bollards
local oldLamps, oldDrones, oldRing = map.CozyLamps, map.LampDrones, map.PlotRing

local R = 66 -- hub radius
local RIM = 2 -- rim beyond it
local LAMP_R = 62.5
local PLOT_IN, PLOT_OUT, LANE = 80, 176, 12

-- New roots, built outside the place ----------------------------------------------------
local hub = Instance.new("Folder")
hub.Name = "RoundHub"
hub:SetAttribute("Reason", "Round hub, November 26: the square pad became a disc")
hub:SetAttribute("Radius", R)
local pad = oldPad:Clone()
for _, c in ipairs(pad:GetChildren()) do c:Destroy() end
pad.Shape = Enum.PartType.Cylinder
pad.Size = Vector3.new(oldPad.Size.Y, R * 2, R * 2)
pad.CFrame = CFrame.new(oldPad.Position) * CFrame.Angles(0, 0, math.rad(90))
pad.Parent = hub
local rim = Instance.new("Part")
rim.Name = "HubRim"
rim.Anchored = true
rim.CanTouch = false
rim.Shape = Enum.PartType.Cylinder
rim.Material = trim:FindFirstChildWhichIsA("BasePart").Material
rim.Color = trim:FindFirstChildWhichIsA("BasePart").Color
rim.TopSurface = Enum.SurfaceType.Smooth
rim.BottomSurface = Enum.SurfaceType.Smooth
local rimTop = F - .06
rim.Size = Vector3.new(1, (R + RIM) * 2, (R + RIM) * 2)
rim.CFrame = CFrame.new(oldPad.Position.X, rimTop - .5, oldPad.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
rim.Parent = hub

-- Lamps round the rim, each lamp drone with its lamp -------------------------------------
local lamps = oldLamps:Clone()
local drones = oldDrones:Clone()
local benchLamps = {}
for _, l in ipairs(map.CozyBenches:GetChildren()) do
    if l.Name:match("^Lamp") then table.insert(benchLamps, l:GetPivot().Position) end
end
local function xz(v) return Vector2.new(v.X, v.Z) end
local function droneFor(lampPos)
    for _, d in ipairs(drones:GetChildren()) do
        if not d:GetAttribute("RoundHubMoved") and (xz(d:GetPivot().Position) - xz(lampPos)).Magnitude < 1.5 then return d end
    end
    return nil
end
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = {oldPad, oldLamps, oldDrones, oldRing, trim, bollards}
local function clear(at)
    for _, hit in ipairs(workspace:GetPartBoundsInBox(CFrame.new(at.X, F + 3.5, at.Z), Vector3.new(2.4, 6.8, 2.4), overlap)) do
        if not hit:IsA("Terrain") then return false, hit end
    end
    return true
end
local list = lamps:GetChildren()
table.sort(list, function(a, b) return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0) end)
assert(#list == 12, "Expected 12 hub lamps")
-- Pair every lamp with its drone before anything moves.
local pairsOf = {}
for _, lamp in ipairs(list) do
    local drone = droneFor(lamp:GetPivot().Position)
    assert(drone, "No lamp drone over " .. lamp.Name)
    drone:SetAttribute("RoundHubMoved", true)
    pairsOf[lamp] = drone
end
local moved = 0
for k, lamp in ipairs(list) do
    local old = lamp:GetPivot()
    local drone = pairsOf[lamp]
    local base = math.rad(15 + (k - 1) * 30)
    local spot
    for _, nudge in ipairs({0, 4, -4, 8, -8, 12, -12}) do
        local a = base + math.rad(nudge)
        local at = Vector3.new(math.cos(a) * LAMP_R, old.Position.Y, math.sin(a) * LAMP_R)
        if clear(at) then spot = at; break end
    end
    assert(spot, "No clear rim spot for " .. lamp.Name)
    local shift = spot - old.Position
    lamp:PivotTo(old + shift)
    drone:PivotTo(drone:GetPivot() + shift)
    moved += 1
end
for _, d in ipairs(drones:GetChildren()) do
    if not d:GetAttribute("RoundHubMoved") then
        local near = false
        for _, p in ipairs(benchLamps) do if (xz(d:GetPivot().Position) - xz(p)).Magnitude < 1.5 then near = true end end
        assert(near, "Lamp drone " .. d.Name .. " belongs to no lamp")
    end
    d:SetAttribute("RoundHubMoved", nil)
end

-- Radial plots ----------------------------------------------------------------------------
local strip = oldRing:FindFirstChildWhichIsA("BasePart", true)
assert(strip, "No plot strip to copy")
local W, H, Y = math.min(strip.Size.X, strip.Size.Z), strip.Size.Y, strip.Position.Y
local ring = Instance.new("Folder")
ring.Name = "PlotRing"
for k, v in pairs(oldRing:GetAttributes()) do ring:SetAttribute(k, v) end
ring:SetAttribute("PlotCount", 8)
ring:SetAttribute("Radius", (PLOT_IN + PLOT_OUT) / 2)
ring:SetAttribute("PlotSize", PLOT_OUT - PLOT_IN)
ring:SetAttribute("PlotInner", PLOT_IN)
ring:SetAttribute("PlotOuter", PLOT_OUT)
ring:SetAttribute("Shape", "RingWedge")
local strips = 0
local function piece(parent, a, b)
    local len = (b - a).Magnitude
    if len < .05 then return end
    local p = strip:Clone()
    for _, c in ipairs(p:GetChildren()) do c:Destroy() end
    p.Name = "Line"
    p.Size = Vector3.new(W, H, len + W * .5)
    local mid = (a + b) / 2
    p.CFrame = CFrame.lookAt(Vector3.new(mid.X, Y, mid.Y), Vector3.new(b.X, Y, b.Y))
    p.Parent = parent
    strips += 1
end
-- A polyline through `pts` (Vector2 x,z) in pieces no longer than `step`.
local function line(parent, pts, step)
    for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        local n = math.max(1, math.ceil((b - a).Magnitude / step))
        for s = 1, n do piece(parent, a:Lerp(b, (s - 1) / n), a:Lerp(b, s / n)) end
    end
end
local half = math.rad(22.5)
for k = 1, 8 do
    local theta = math.rad((k - 1) * 45)
    local plot = Instance.new("Folder")
    plot.Name = "Plot" .. k
    plot:SetAttribute("PlotIndex", k)
    plot:SetAttribute("AngleDegrees", (k - 1) * 45)
    local mid = (PLOT_IN + PLOT_OUT) / 2
    plot:SetAttribute("Center", Vector3.new(math.cos(theta) * mid, Y, math.sin(theta) * mid))
    -- Each side runs parallel to the spoke between two plots, LANE/2 inside it.
    local function arc(r, from, to)
        local pts = {}
        local n = math.max(2, math.ceil(math.abs(to - from) * r / 6))
        for i = 0, n do
            local a = from + (to - from) * i / n
            table.insert(pts, Vector2.new(math.cos(a) * r, math.sin(a) * r))
        end
        return pts
    end
    local inA, inB = theta - half + math.asin(LANE / 2 / PLOT_IN), theta + half - math.asin(LANE / 2 / PLOT_IN)
    local outA, outB = theta - half + math.asin(LANE / 2 / PLOT_OUT), theta + half - math.asin(LANE / 2 / PLOT_OUT)
    local inner, outer = arc(PLOT_IN, inA, inB), arc(PLOT_OUT, outB, outA)
    local pts = {}
    for _, p in ipairs(inner) do table.insert(pts, p) end
    for _, p in ipairs(outer) do table.insert(pts, p) end
    table.insert(pts, inner[1])
    line(plot, pts, 8)
    plot.Parent = ring
end

-- Nothing on the hub may stand past the new disc ----------------------------------------
local report = {lamps = moved, strips = strips, outside = {}}
for _, root in ipairs({map.HubPlaza, map.QuarryWorld, map.SellStations, map.CozyBenches, map.MineralLineup,
    map.SimpleFlatTestMap, map.RubyShop, map.QuartzShop, map.LegendaryPreviewStand}) do
    for _, p in ipairs(root:IsA("BasePart") and {root} or root:GetDescendants()) do
        if p:IsA("BasePart") and p ~= oldPad and not p:IsDescendantOf(trim) and not p:IsDescendantOf(bollards) then
            local c, h = p.Position, p.Size / 2
            local far = Vector2.new(math.abs(c.X) + h.X, math.abs(c.Z) + h.Z).Magnitude
            if far > R + .5 and p.Transparency < 1 then table.insert(report.outside, p:GetFullName() .. string.format(" %.1f", far)) end
        end
    end
end

-- Archive -----------------------------------------------------------------------------------
local archive = Instance.new("Folder")
archive.Name = "RoundHubArchive"
archive:SetAttribute("Reason", "Round hub, November 26: the square pad, its trim, the monument bollards and the old lamps and plots, archived not deleted")
local moveHandles, moves = {}, {}
for _, inst in ipairs({oldPad, trim, bollards, oldLamps, oldDrones, oldRing}) do
    table.insert(moveHandles, {inst, inst.Parent})
    local entry = {path = inst:GetFullName(), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.RoundHubArchive"}
    if inst:IsA("BasePart") then local p = inst.Position; entry.anchor = {p.X, p.Y, p.Z} end
    table.insert(moves, entry)
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    hub = encode(serialize:SerializeInstancesAsync({hub})),
    lamps = encode(serialize:SerializeInstancesAsync({lamps})),
    drones = encode(serialize:SerializeInstancesAsync({drones})),
    plots = encode(serialize:SerializeInstancesAsync({ring})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}

local function apply()
    assert(not hub.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Round hub and radial plots")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    hub.Parent = map
    lamps.Parent = map
    drones.Parent = map
    ring.Parent = map
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren(), lamps = #lamps:GetChildren(), drones = #drones:GetChildren(),
        plots = #ring:GetChildren(), strips = strips, pad = tostring(pad.Size)}
end
local function undo()
    hub.Parent = nil
    lamps.Parent = nil
    drones.Parent = nil
    ring.Parent = nil
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.RoundHub = {snapshot = snapshot, apply = apply, undo = undo, report = report}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
