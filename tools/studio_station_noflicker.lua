-- No two faces of the station share a plane (owner, December 4: "there is INSANE z fighting and
-- flickering in the space station. go union piecies or other things to fix").
--
-- Measured first in shared Edit: every pair of flat faces on the station that look the same way,
-- lie within .16 of one plane and overlap. What flickered, and what this does about each:
--   * MainRing.OuterDeck.Deck (top 699.8) ran whole under the eight PlotDecks (top 699.9): 51,000
--     square studs of two floors a tenth apart. The deck is now cut out from under the plots: a
--     piece wholly under a plot is removed, a piece partly under one has the plot's footprint
--     subtracted from it (a UnionOperation, same colour and material, exact collision).
--   * MainRing.OuterDeck.Band and .Seam (the old rim's dark stripe and seam) were left buried in
--     the inner face of RingHull.Band, their faces on its face. Removed.
--   * Boosters: a Cover's mouth faces lay on the Keel's mouth faces. The cover now laps .15 into
--     the mouth.
--   * HoleLip.Collar's inner face lay on HoleLip.Lip's (seen as you fall through the hole). The
--     collar's face is .2 further back (moving the lip in instead put it too near HoleLip.Edge).
--   * Ribs.Rib and Ribs.Hoop touched the underside of the glass floor (seen through it). Their
--     tops are .1 lower.
--   * Deck.Trim stood .15 over the deck and the glass, OuterWall.Threshold lay .1 under the deck
--     and .05 under the plots where they meet. The trim's top is .1 higher (.25 proud) and the
--     threshold's .45 higher (700.3: a sill .35 over the deck).
-- Left alone: faces of one colour and material on one plane (ring segments lapping at their
-- joints: nothing to see), slivers under one square stud, and the undersides of the shop slabs.
--
-- Stages, in shared Edit of DRONEREVOLUTION (after tools/studio_station_belly.lua): Map.SkyStation
-- is replaced by a copy; the old one is moved (nothing deleted) into
-- ServerStorage.StationNoFlickerArchive.
-- shared.StationNoFlicker = {snapshot, apply, undo, report}; export the snapshot sections into
-- <section>.b64 (tools/studio_snapshot_export.py StationNoFlicker) and mirror with
-- tools/refresh_station_noflicker.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local storage = game:GetService("ServerStorage")
local http = game:GetService("HttpService")
local geometry = game:GetService("GeometryService")
local map = workspace.MiningAway.Map
local station = map.SkyStation
assert(station.MainRing:FindFirstChild("Belly") and station.MainRing.OuterDeck:FindFirstChild("Band"),
    "Expected the station with the belly and the old rim band")
assert(not storage:FindFirstChild("StationNoFlickerArchive"), "StationNoFlickerArchive already exists")

local report = {deckCut = 0, deckRemoved = 0, bandsRemoved = 0, covers = 0, lips = 0, ribs = 0, trims = 0, thresholds = 0, errors = {}}
local copy = station:Clone()
copy:SetAttribute("Reason", "Space station, December 4: two rings, four plain boosters, a covered underside; no two faces on one plane")
local ring = copy.MainRing

-- A part's footprint on the ground: the convex hull of its corners, counter-clockwise in (x, z).
local function footprint(p)
    local cf, s = p.CFrame, p.Size / 2
    local corners = {}
    if p:IsA("WedgePart") then
        corners = {Vector3.new(-s.X, -s.Y, -s.Z), Vector3.new(s.X, -s.Y, -s.Z), Vector3.new(s.X, -s.Y, s.Z),
            Vector3.new(-s.X, -s.Y, s.Z), Vector3.new(s.X, s.Y, s.Z), Vector3.new(-s.X, s.Y, s.Z)}
    else
        for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
            table.insert(corners, Vector3.new(s.X * sx, s.Y * sy, s.Z * sz))
        end end end
    end
    local pts = {}
    for _, c in ipairs(corners) do local w = cf:PointToWorldSpace(c); table.insert(pts, Vector2.new(w.X, w.Z)) end
    table.sort(pts, function(a, b) return a.X < b.X or (a.X == b.X and a.Y < b.Y) end)
    local function cross(o, a, b) return (a.X - o.X) * (b.Y - o.Y) - (a.Y - o.Y) * (b.X - o.X) end
    local h = {}
    for _, q in ipairs(pts) do
        while #h >= 2 and cross(h[#h - 1], h[#h], q) <= 1e-6 do table.remove(h) end
        table.insert(h, q)
    end
    local lower = #h + 1
    for i = #pts - 1, 1, -1 do
        local q = pts[i]
        while #h >= lower and cross(h[#h - 1], h[#h], q) <= 1e-6 do table.remove(h) end
        table.insert(h, q)
    end
    table.remove(h)
    return h
end
local function area(poly)
    local a = 0
    for i = 1, #poly do local p, q = poly[i], poly[i % #poly + 1]; a += p.X * q.Y - q.X * p.Y end
    return math.abs(a / 2)
end
local function overlap(a, b)
    local poly = b
    for e = 1, #a do
        local p0, p1 = a[e], a[e % #a + 1]
        local out, n = {}, #poly
        for i = 1, n do
            local p, q = poly[i], poly[i % n + 1]
            local dp = (p1.X - p0.X) * (p.Y - p0.Y) - (p1.Y - p0.Y) * (p.X - p0.X)
            local dq = (p1.X - p0.X) * (q.Y - p0.Y) - (p1.Y - p0.Y) * (q.X - p0.X)
            if dp >= 0 then table.insert(out, p) end
            if (dp > 0 and dq < 0) or (dp < 0 and dq > 0) then table.insert(out, p + (q - p) * (dp / (dp - dq))) end
        end
        poly = out
        if #poly < 3 then return 0 end
    end
    return area(poly)
end
-- Move one face of a block by `d` along world direction `dir` (out when d > 0); the far face stays.
local function push(p, dir, d)
    local cf = p.CFrame
    local best, bestDot, axis = nil, 0, nil
    for _, a in ipairs({{"X", cf.XVector}, {"Y", cf.YVector}, {"Z", cf.ZVector}}) do
        local dot = a[2]:Dot(dir)
        if math.abs(dot) > math.abs(bestDot) then best, bestDot, axis = a[1], dot, a[2] end
    end
    local size = p.Size
    p.Size = Vector3.new(size.X + (best == "X" and d or 0), size.Y + (best == "Y" and d or 0), size.Z + (best == "Z" and d or 0))
    p.CFrame = cf + axis * (bestDot > 0 and 1 or -1) * d / 2
end

-- The outer deck, cut out from under the plots -------------------------------------------------
local outer = ring.OuterDeck
for _, p in ipairs(outer:GetChildren()) do
    if p.Name == "Band" or p.Name == "Seam" then p:Destroy(); report.bandsRemoved += 1 end
end
local plots = {}
for _, p in ipairs(copy.PlotDecks:GetChildren()) do
    if p.Name == "PlotDeck" then table.insert(plots, {part = p, foot = footprint(p)}) end
end
assert(#plots == 8, "Expected eight plot decks")
local done = 0
for _, p in ipairs(outer:GetChildren()) do
    if p.Name == "Deck" and p:IsA("BasePart") then
        local foot = footprint(p)
        local whole = area(foot)
        local negatives, covered = {}, false
        for _, plot in ipairs(plots) do
            local a = overlap(plot.foot, foot)
            if a > whole - .05 then covered = true
            elseif a > .05 then
                local n = Instance.new("Part")
                n.Anchored = true; n.Size = Vector3.new(plot.part.Size.X, 20, plot.part.Size.Z); n.CFrame = plot.part.CFrame
                table.insert(negatives, n)
            end
        end
        if covered then
            p:Destroy(); report.deckRemoved += 1
        elseif #negatives > 0 then
            local ok, result = pcall(function()
                return geometry:SubtractAsync(p, negatives, {CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition,
                    RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false})
            end)
            if ok then
                for _, u in ipairs(result) do
                    u.Name = "Deck"; u.Anchored = true; u.UsePartColor = true; u.Color = p.Color; u.Material = p.Material
                    u.CanCollide = p.CanCollide; u.CastShadow = p.CastShadow; u.Parent = outer
                end
                p:Destroy(); report.deckCut += 1
            else
                table.insert(report.errors, tostring(result))
            end
            done += 1
            if done % 6 == 0 then task.wait() end
        end
        for _, n in ipairs(negatives) do n:Destroy() end
    end
end

-- Faces that lay on faces ----------------------------------------------------------------------
for _, booster in ipairs(ring.Boosters:GetChildren()) do
    local back = booster:FindFirstChild("BackPlate")
    assert(back, "A booster without its back plate")
    for _, c in ipairs(booster:GetChildren()) do
        if c.Name == "Cover" then
            local l = back.CFrame:PointToObjectSpace(c.Position)
            local dir = math.abs(l.X) > math.abs(l.Z) and Vector3.new(-math.sign(l.X), 0, 0) or Vector3.new(0, 0, -math.sign(l.Z))
            push(c, back.CFrame:VectorToWorldSpace(dir), .15)
            report.covers += 1
        end
    end
end
for _, p in ipairs(ring.HoleLip:GetChildren()) do
    if p.Name == "Collar" then
        push(p, -Vector3.new(p.Position.X, 0, p.Position.Z).Unit, -.2)
        report.lips += 1
    end
end
for _, p in ipairs(ring.Ribs:GetChildren()) do
    if p.Name == "Rib" or p.Name == "Hoop" then push(p, Vector3.yAxis, -.1); report.ribs += 1 end
end
for _, p in ipairs(ring.Deck:GetChildren()) do
    if p.Name == "Trim" then push(p, Vector3.yAxis, .1); report.trims += 1 end
end
for _, p in ipairs(ring.OuterWall:GetChildren()) do
    if p.Name == "Threshold" then push(p, Vector3.yAxis, .45); report.thresholds += 1 end
end

local handles = {{station, map}}
local moves = {{path = station:GetFullName(), class = station.ClassName, descendants = #station:GetDescendants(),
    to = "ServerStorage.StationNoFlickerArchive"}}
local archive = Instance.new("Folder")
archive.Name = "StationNoFlickerArchive"
archive:SetAttribute("Reason", "No two faces on one plane, December 4: the station before it, archived not deleted")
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
    local recording = history:TryBeginRecording("Station: no two faces on one plane")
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
shared.StationNoFlicker = {snapshot = snapshot, apply = apply, undo = undo, report = report, copy = copy}
local bytes = {}
for k, v in pairs(snapshot) do bytes[k] = #v end
return http:JSONEncode({report = report, bytes = bytes})
