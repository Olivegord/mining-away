-- Stage one new folder. Export with studio_snapshot_export.py SkyGarden, then
-- check refresh_sky_garden.py before applying. The layout is authored once.
assert(game.PlaceId == 124078027733625 and game.GameId == 10774898335)
local map = workspace.MiningAway.Map
local ring = map.SkyStation.MainRing
local glass = ring.GlassFloor.Glass
local function check()
    assert(not game:GetService("RunService"):IsRunning(), "Edit only")
    assert(not map:FindFirstChild("SkyGarden"), "Already installed")
    assert((glass.Position - Vector3.new(0,699.65,0)).Magnitude < .01 and glass.Size.Y == 133)
    assert(math.abs(ring.HoleLip.Lip.Size.Y - 23.2) < .01)
end
check()

local V, cf, angle, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local garden = Instance.new("Folder")
garden.Name = "SkyGarden"
local deck = glass.Position.Y + glass.Size.X / 2
local porcelain, slate, mint = rgb(240,240,231), rgb(62,81,105), rgb(92,218,188)
local function piece(group, name, frame, size, tint, solid, shape)
    local p = Instance.new("Part")
    p.Name, p.Anchored, p.Size, p.CFrame = name, true, size, frame
    p.Shape = shape or Enum.PartType.Block
    p.CanCollide, p.CanTouch, p.CanQuery = solid == true, false, solid == true
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Material, p.Color = Enum.Material.SmoothPlastic, tint
    p.CastShadow = name == "Crown" or name == "Trunk"
    p.Parent = group
    return p
end

-- A broken outer ring leaves the original lit throat and glass spokes visible.
-- Every fourth joint faces a wing, the shop row or the lift arrival.
local dial = Instance.new("Folder")
dial.Name, dial.Parent = "Hatch", garden
for i = 0, 31 do
    local a = cf(0,deck,0) * angle(0,i*math.pi/16,0)
    local function tile(name, radius, width, depth, top, color)
        piece(dial,name,a*cf(0,top-.06,radius),V(width,.12,depth),color)
    end
    if i % 8 == 0 then
        tile("Landing",13.55,2.1,3.36,.09,slate)
        tile("Inlay",13.62,1.36,2.32,.115,mint)
        for k = 1, 3 do
            tile("Approach",15.05+k*1.65,2.12-k*.32,.64,.08,porcelain)
        end
    else
        tile("Tile",13.1,2.28,1.96,.08,porcelain)
        if i % 4 == 0 then tile("Index",13.1,.56,1.24,.105,slate) end
    end
end

-- Chunky forked trees, with the high branch leaning away from the central
-- sightline. Only the low round seat and trunk collide. No particles or lights.
local pink = {rgb(207,85,116),rgb(244,122,142),rgb(255,160,169),rgb(255,191,180)}
local jade = {rgb(33,131,121),rgb(53,166,132),rgb(110,201,143),rgb(177,220,139)}
local bark = rgb(106,71,76)
local function bed(name, x, z, yaw, height, palette, seed)
    -- Inside the glass, clear of the back terrace (ends at z=-49), both
    -- wings (begin at |x|=39), the lift (r=30) and the diagonal plot walks.
    assert(Vector2.new(x,z).Magnitude+5.4 < 66.5 and math.abs(x)+5.4 < 39)
    assert(z>42 or z+5.4 < -49)
    assert((math.abs(z)-math.abs(x))/math.sqrt(2) > 11)
    local group = Instance.new("Model")
    group.Name, group.Parent = name, garden
    local base = cf(x,deck,z)*angle(0,math.rad(yaw),0)
    local random = Random.new(seed)
    local function drum(label, lo, hi, r, color, solid)
        piece(group,label,base*cf(0,(lo+hi)/2,0)*angle(0,0,math.pi/2),
            V(hi-lo,2*r,2*r),color,solid,Enum.PartType.Cylinder)
    end
    drum("Foot",-.04,.46,4.6,slate,true)
    drum("Pot",.46,1.45,5.02,porcelain,true)
    drum("Seat",1.45,1.94,5.4,rgb(247,196,132),true)
    drum("Turf",1.94,2.18,4.18,rgb(96,169,118),true)
    local function limb(a,b,w)
        piece(group,"Trunk",base*CFrame.lookAt((a+b)/2,b),V(w,w,(b-a).Magnitude+.45),bark,true)
    end
    local fork = V(-.55,height*.34,.1)
    local elbow = V(.72,height*.55,-.35)
    limb(V(0,2,0),fork,1.95)
    limb(fork,elbow,1.62)
    local function crown(origin,mid,scale)
        limb(origin,mid,1.12*scale)
        -- Off-centre steps of colour, deepest under the bough.
        for i,d in ipairs({{0,-1.15,0,7,3.4,6},{-1.65,.12,.7,6,3.8,5.4},
            {1.6,.5,-.6,6.4,4.6,6},{.35,2.48,.2,5.6,2.3,4.5}}) do
            piece(group,"Crown",base*cf(mid+V(d[1],d[2],d[3])*scale)*angle(0,random:NextNumber(-.35,.35),0),
                V(d[4],d[5],d[6])*scale,palette[i])
        end
    end
    crown(fork,V(-4.1,height*.56,1.1),.87)
    crown(elbow,V(4.2,height*.69,1.45),.96)
    crown(elbow,V(-.95,height*.73,-3.25),.84)
    crown(elbow,V(.28,height*.88,-.15),1.13)
    for k = 1, 9 do
        local a = base * angle(0,k*2*math.pi/9,0)
        local h = random:NextNumber(1,2.7)
        piece(group,"Leaf",a*cf(0,2.02+h*.37,2.72)*angle(.43,0,.22),V(1.24,h,.88),jade[2+k%3])
        if k%2==0 then
            piece(group,"Bud",a*cf(.58,2.64,3.04)*angle(.28,0,.34),V(.84,1.18,.84),
                k%4==0 and rgb(255,190,68) or porcelain)
        end
    end
end
bed("WestBlossom",-23,-55.8,16,24,pink,41)
bed("EastBlossom",23,-55.8,152,21,pink,42)
bed("WestGrove",-24,48,203,18,jade,43)
bed("EastGrove",24,48,-38,20,jade,44)

local enc, ser = game:GetService("EncodingService"), game:GetService("SerializationService")
local model = ser:SerializeInstancesAsync({garden})
local snapshot = {garden = buffer.tostring(enc:Base64Encode(enc:CompressBuffer(model,Enum.CompressionAlgorithm.Zstd)))}
local function apply()
    check()
    local history = game:GetService("ChangeHistoryService")
    local recording = history:TryBeginRecording("Plant the sky station courtyard")
    garden.Parent = map
    if recording then history:FinishRecording(recording,Enum.FinishRecordingOperation.Commit) end
    return #garden:GetDescendants()
end
local function undo()
    assert(garden.Parent == map and not game:GetService("RunService"):IsRunning())
    garden.Parent = nil
end
shared.SkyGarden = {snapshot=snapshot, apply=apply, undo=undo}
return {instances=#garden:GetDescendants(),bytes=#snapshot.garden}
