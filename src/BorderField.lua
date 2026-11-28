--!strict
-- Forcefield walls on the borders of locked ground (owner, Nov 27: "there is
-- no solution for fog. instead, just have it damage the player when you are
-- in the biome you have not unlocked yet. also to help signify render
-- forcefield walls at each of the borders because the borders are all just
-- straight lines. this field should only be visible when you are near, so it
-- can be loaded in without lag. the field does not stop you but you take
-- damage").
-- The borders are the straight Voronoi edges between locked and open biomes
-- (DigCube.lockedBorders). Only the few nearest the player get a wall: a
-- small pool of ForceField parts, placed ten times a second, fading in as you
-- come close. They are tinted with the locked biome's own colour, so you see
-- what lies past them. Nothing collides; the damage is the server's
-- (Server.lua, scene.zoneStep). Client only.
local Players=game:GetService('Players')

local B={}
B.ENABLED=true
B.NEAR=150 -- studs: a border this close starts to show
B.SOLID=60 -- studs: at its strongest from here in
B.MOST=.15 -- transparency at its strongest (ForceField draws a pattern, not a sheet)
B.HEIGHT=70
B.SINK=18 -- studs below the ground plate (pits are dug there)
B.POOL=10 -- walls at most at once
B.RATE=.1 -- seconds between placements

local D: any=nil
local borders: {{number}}={}
local pool: {Part}={}
local root: Folder?=nil
local running=false

local function wall(): Part
 local p=Instance.new('Part')
 p.Name='Border';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Material=Enum.Material.ForceField;p.Transparency=1
 p.Size=Vector3.new(1,B.HEIGHT,.6)
 return p
end

-- Distance from x,z to segment s in the ground plane.
local function distance(s: {number},x: number,z: number): number
 local ax,az,ex,ez=s[1],s[2],s[3]-s[1],s[4]-s[2]
 local t=math.clamp(((x-ax)*ex+(z-az)*ez)/(ex*ex+ez*ez),0,1)
 local dx,dz=ax+ex*t-x,az+ez*t-z
 return math.sqrt(dx*dx+dz*dz)
end

local function focus(): Vector3?
 local ch=Players.LocalPlayer and Players.LocalPlayer.Character
 local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
 if hr then return hr.Position end
 local cam=workspace.CurrentCamera
 return cam and cam.CFrame.Position
end

local function place()
 local at=focus()
 local near={}
 if at then
  for _,s in ipairs(borders) do
   local d=distance(s,at.X,at.Z)
   if d<B.NEAR then table.insert(near,{s=s,d=d}) end
  end
  table.sort(near,function(a,b) return a.d<b.d end)
 end
 for i,p in ipairs(pool) do
  local n=near[i]
  if not n then
   if p.Parent then p.Parent=nil end
   continue
  end
  local s=n.s
  local seed=D.BIOME_SEEDS[s[5]]
  local a=Vector3.new(s[1],0,s[2])
  local b=Vector3.new(s[3],0,s[4])
  local mid=(a+b)/2
  local center=Vector3.new(mid.X,D.GROUND-B.SINK+B.HEIGHT/2,mid.Z)
  local size=Vector3.new((b-a).Magnitude,B.HEIGHT,.6)
  if p.Size~=size then p.Size=size end
  p.CFrame=CFrame.lookAt(center,center+Vector3.new(b.Z-a.Z,0,a.X-b.X))
  p.Color=Color3.fromRGB(seed[5],seed[6],seed[7])
  p.Transparency=B.MOST+(1-B.MOST)*math.clamp((n.d-B.SOLID)/(B.NEAR-B.SOLID),0,1)
  if p.Parent~=root then p.Parent=root end
 end
end

-- Recompute the borders (after DigCube.UNLOCKED_ORE changes).
function B.refresh()
 if D then borders=D.lockedBorders() end
end

-- ctx: dig (DigCube, its biomes made from WorldSeed); parent (optional).
function B.start(ctx: any)
 if not B.ENABLED or running then return end
 D=ctx.dig
 if not D or not D.BIOME_SEEDS then return end
 running=true
 local folder=Instance.new('Folder');folder.Name='BorderField';folder.Parent=ctx.parent or workspace
 root=folder
 B.refresh()
 for i=1,B.POOL do pool[i]=wall() end
 task.spawn(function()
  while folder.Parent do
   local ok,why=pcall(place)
   if not ok then warn('[Border] '..tostring(why)) end
   task.wait(B.RATE)
  end
 end)
end

return B
