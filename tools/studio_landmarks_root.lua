-- The older landmarks go underground (owner, Dec 6: "all structures should extend underground.
-- many of them dont, liek the giant arches. remove any flat bases (looking at you giant arch)
-- and then EXTEND the models to go down like 5 layers! so you can mine under and even around
-- them without it looking funky").
--
-- Works on copies of Map.Landmarks.Colonnade, Aqueduct and StarSpires as they stand in shared
-- Edit (built by tools/studio_colonnade.lua, studio_aqueduct.lua, studio_star_spires.lua):
--   * flat bases and loose pieces go: the colonnade's stepped plinth, its pool and stepping
--     stones; every group of loose rocks and rubble on the ground; the aqueduct's fallen drums;
--     the star spires' puddles; and any part that lies on the ground less than FLAT tall.
--   * the colonnade, its plinth gone, comes down by the plinth's height so its columns stand on
--     the ground.
--   * every Part that still meets the ground and stands within STEEP of upright is stretched
--     along its own upright axis until its foot is ROOT under the ground (DigCube.LANDMARK_ROOT,
--     below the dig's floor). Tops do not move.
-- The originals move to ServerStorage.LandmarksRootArchive; the copies take their place.
-- shared.LandmarksRoot = {snapshot, apply, undo}; snapshot sections archive, copy_Colonnade,
-- copy_Aqueduct, copy_StarSpires (tools/studio_snapshot_export.py LandmarksRoot).

assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335, "Wrong game")
assert(not game:GetService("RunService"):IsRunning(), "Run this in Edit, not Play")

local marks = workspace.MiningAway.Map:FindFirstChild("Landmarks")
assert(marks, "Map.Landmarks is missing")
local storage = game:GetService("ServerStorage")
assert(not storage:FindFirstChild("LandmarksRootArchive"), "Already archived")

local GROUND = 3.8 -- DigCube.GROUND
local ROOT = 24 -- DigCube.LANDMARK_ROOT
local FLOOR = GROUND - ROOT
local TOUCH = 1.5 -- a part whose lowest corner is under GROUND + TOUCH meets the ground
local FLAT = 2 -- a part on the ground less than this tall is a flat base
local STEEP = math.rad(40)
local COLONNADE_PLINTH = 7 -- studio_colonnade.lua STEPS * RISE

local LOOSE_GROUPS = {Plinth = true, Pool = true, Rocks = true, Rubble = true, Puddles = true}
local LOOSE_NAMES = {Fallen = true, Rock = true, SteppingStone = true, Water = true}

local function lowest(p)
    local s = p.Size / 2
    local lo = math.huge
    for _, c in ipairs({Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1),
        Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, -1, -1)}) do
        lo = math.min(lo, p.CFrame:PointToWorldSpace(c * s).Y)
    end
    return lo
end
local function highest(p)
    local s = p.Size / 2
    local hi = -math.huge
    for _, c in ipairs({Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1),
        Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, -1, -1)}) do
        hi = math.max(hi, p.CFrame:PointToWorldSpace(c * s).Y)
    end
    return hi
end

local report = {}
local copies = {}
for _, name in ipairs({"Colonnade", "Aqueduct", "StarSpires"}) do
    local orig = marks:FindFirstChild(name)
    assert(orig and orig:IsA("Model"), name .. " is missing")
    orig.Archivable = true
    local copy = orig:Clone()
    local r = {removed = 0, stretched = 0, lowered = 0}
    -- loose groups and pieces
    for _, child in ipairs(copy:GetChildren()) do
        if LOOSE_GROUPS[child.Name] then
            for _, d in ipairs(child:GetDescendants()) do if d:IsA("BasePart") then r.removed += 1 end end
            child:Destroy()
        end
    end
    for _, d in ipairs(copy:GetDescendants()) do
        if d:IsA("BasePart") and d.Parent and LOOSE_NAMES[d.Name] then r.removed += 1; d:Destroy() end
    end
    if name == "Colonnade" then
        copy:PivotTo(CFrame.new(0, -COLONNADE_PLINTH, 0) * copy:GetPivot())
        r.lowered = COLONNADE_PLINTH
    end
    for _, d in ipairs(copy:GetDescendants()) do
        if d:IsA("BasePart") and d.Parent and d.Transparency < 1 and d.Material ~= Enum.Material.Neon and lowest(d) < GROUND + TOUCH then
            if d:IsA("Part") and highest(d) - lowest(d) < FLAT then
                r.removed += 1; d:Destroy()
            elseif d:IsA("Part") then
                -- the local axis nearest upright
                local cf = d.CFrame
                local axes = {{cf.RightVector, "X"}, {cf.UpVector, "Y"}, {cf.LookVector, "Z"}}
                local best, bestDot = nil, 0
                for _, a in ipairs(axes) do
                    if math.abs(a[1].Y) > bestDot then best, bestDot = a, math.abs(a[1].Y) end
                end
                if best and bestDot >= math.cos(STEEP) then
                    local down = best[1].Y < 0 and best[1] or -best[1]
                    local len = d.Size[best[2]]
                    local foot = cf.Position + down * (len / 2)
                    local extra = (FLOOR - foot.Y) / down.Y
                    if extra > 0 then
                        local size = d.Size
                        size = Vector3.new(best[2] == "X" and size.X + extra or size.X,
                            best[2] == "Y" and size.Y + extra or size.Y, best[2] == "Z" and size.Z + extra or size.Z)
                        d.Size = size
                        d.CFrame = cf + down * (extra / 2)
                        r.stretched += 1
                    end
                end
            end
        end
    end
    copy:SetAttribute("Reason", (orig:GetAttribute("Reason") or name) .. "; Dec 6: no flat base or loose pieces, reaches " .. ROOT .. " studs under the ground")
    copies[name] = {orig = orig, copy = copy}
    report[name] = r
end

local archive = Instance.new("Folder")
archive.Name = "LandmarksRootArchive"
archive:SetAttribute("Reason", "Dec 6: the landmarks before they reached underground (tools/studio_landmarks_root.lua)")

local serialize = game:GetService("SerializationService")
local enc = game:GetService("EncodingService")
local function encode(list) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(serialize:SerializeInstancesAsync(list), Enum.CompressionAlgorithm.Zstd))) end
local snapshot = {archive = encode({archive})}
for name, c in pairs(copies) do snapshot["copy_" .. name] = encode({c.copy}) end
local moves = {}
for name in pairs(copies) do table.insert(moves, {path = "Workspace.MiningAway.Map.Landmarks." .. name, to = "ServerStorage.LandmarksRootArchive"}) end
table.sort(moves, function(a, b) return a.path < b.path end)
snapshot.moves = buffer.tostring(enc:Base64Encode(enc:CompressBuffer(buffer.fromstring(game:GetService("HttpService"):JSONEncode(moves)), Enum.CompressionAlgorithm.Zstd)))

local function apply()
    assert(not archive.Parent, "Already applied")
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("LandmarksRoot")
    archive.Parent = storage
    for _, c in pairs(copies) do
        c.orig.Parent = archive
        c.copy.Parent = marks
    end
    if recording then history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end
    return true
end
local function undo()
    for _, c in pairs(copies) do
        c.copy.Parent = nil
        c.orig.Parent = marks
    end
    archive.Parent = nil
end
shared.LandmarksRoot = {snapshot = snapshot, apply = apply, undo = undo}
return report
