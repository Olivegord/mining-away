-- The test plot (owner, November 26: "a lot of test studio stuff still exists in the base.
-- effects testers and stuff that will obviously not be published cna stay in teh game, but
-- just put it in a random plot so the center area is not cluttered").
--
-- The west plot (Map.PlotRing, AngleDegrees 180, centre -128,0) holds the test pieces and is
-- never dug (src/Server.lua). Stages, in shared Edit of DRONEREVOLUTION:
--   * Map.MineralLineup (the drop-preview specimens, no rewards) moves from the hub's east
--     side to the plot's inner half, centred at x -104.
--   * Workspace."VERSION 1" (an Edit-only showroom model, shelved at Play) moves off the hub
--     to the plot's south-west corner, centred at -156,-36.
--   * The Studio laser/effects showcase (src/LaserShowcase.lua, drawn at Play) now stands in
--     the plot's outer half by code.
-- Each moves as a copy; the original goes to ServerStorage.TestPlotArchive (nothing deleted).
-- shared.TestPlot = {snapshot, apply, undo}; mirror with tools/refresh_test_plot.py.

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")
local storage = game:GetService("ServerStorage")
local map = workspace.MiningAway.Map
assert(not storage:FindFirstChild("TestPlotArchive"), "TestPlotArchive already exists")
local lineup = map.MineralLineup
local showroom = workspace:FindFirstChild("VERSION 1")
assert(showroom and showroom:IsA("Model"), "No VERSION 1 showroom model")

local function box(root)
    local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("BasePart") then
            local h = d.Size / 2
            lo = lo:Min(d.Position - h); hi = hi:Max(d.Position + h)
        end
    end
    return (lo + hi) / 2, hi - lo
end
local function move(root, x, z)
    local c = box(root)
    local shift = Vector3.new(x - c.X, 0, z - c.Z)
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("Model") then child:PivotTo(child:GetPivot() + shift)
        elseif child:IsA("BasePart") then child.CFrame += shift
        elseif child:IsA("Folder") then
            for _, d in ipairs(child:GetDescendants()) do
                if d:IsA("BasePart") and not d:FindFirstAncestorWhichIsA("Model") then d.CFrame += shift end
            end
            for _, m in ipairs(child:GetChildren()) do if m:IsA("Model") then m:PivotTo(m:GetPivot() + shift) end end
        end
    end
    return shift
end

local newLineup = lineup:Clone()
local lineupShift = move(newLineup, -104, 0)
local newShowroom = showroom:Clone()
newShowroom:PivotTo(newShowroom:GetPivot() + (Vector3.new(-156, 0, -36) - Vector3.new(box(newShowroom).X, 0, box(newShowroom).Z)))
local lc, ls = box(newLineup)
local sc, ss = box(newShowroom)

local archive = Instance.new("Folder")
archive.Name = "TestPlotArchive"
archive:SetAttribute("Reason", "Test plot, November 26: originals of the test pieces moved off the hub, archived not deleted")
local moveHandles, moves = {}, {}
for _, inst in ipairs({lineup, showroom}) do
    table.insert(moveHandles, {inst, inst.Parent})
    table.insert(moves, {path = inst:GetFullName(), class = inst.ClassName, descendants = #inst:GetDescendants(),
        to = "ServerStorage.TestPlotArchive"})
end

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local http = game:GetService("HttpService")
local function encode(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {
    lineup = encode(serialize:SerializeInstancesAsync({newLineup})),
    showroom = encode(serialize:SerializeInstancesAsync({newShowroom})),
    archive = encode(serialize:SerializeInstancesAsync({archive})),
    moves = encode(buffer.fromstring(http:JSONEncode(moves))),
}
local function apply()
    assert(not newLineup.Parent, "Already installed")
    for _, h in ipairs(moveHandles) do assert(h[1].Parent == h[2], "Concurrent map change: " .. h[1]:GetFullName()) end
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Test plot")
    archive.Parent = storage
    for _, h in ipairs(moveHandles) do h[1].Parent = archive end
    newLineup.Parent = map
    newShowroom.Parent = workspace
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return {archived = #archive:GetChildren()}
end
local function undo()
    newLineup.Parent = nil
    newShowroom.Parent = nil
    for _, h in ipairs(moveHandles) do h[1].Parent = h[2] end
    archive.Parent = nil
end
shared.TestPlot = {snapshot = snapshot, apply = apply, undo = undo}
return http:JSONEncode({lineup = {tostring(lc), tostring(ls)}, showroom = {tostring(sc), tostring(ss)}, shift = tostring(lineupShift)})
