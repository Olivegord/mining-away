--!strict
-- Striped beam walls on the borders of locked ground (owner, Nov 27: "there is
-- no solution for fog. instead, just have it damage the player when you are
-- in the biome you have not unlocked yet. also to help signify render
-- forcefield walls at each of the borders because the borders are all just
-- straight lines. this field should only be visible when you are near, so it
-- can be loaded in without lag. the field does not stop you but you take
-- damage").
-- The borders are the straight Voronoi edges between locked and open biomes
-- (DigCube.lockedBorders). Then (owner, Nov 27: "the walls should probably
-- be beams with animated diagonal stripes. it does not look dangerous, nor
-- really visible at that matter. it should also extend REALLY far up"):
-- each wall is a Beam between two attachments at the ends of a border, its
-- width straight up (WALL studs tall), with red diagonal hazard stripes
-- (tools/hazard_stripes.py) sliding along it. Only the nearest borders get
-- one, from a small pool placed ten times a second, fading in as you come
-- close. Then (owner, Nov 27: "walls should not extend that high, just make
-- them fade at the top. they should also only appear when you get really
-- close, and they should just stop you"): a low striped wall, its top half
-- fading, seen only within NEAR studs; and every border has an invisible
-- solid wall (built once, BLOCK studs tall, deep under the ground so a pit
-- can't get under it) that stops your character, so no damage any more.
-- Your own character is simulated here, so these local parts stop it; the
-- server only puts back anyone found on locked ground (scene.zoneStep).
local Players=game:GetService('Players')

local B={}
B.ENABLED=true
B.NEAR=45 -- studs: a border this close starts to show
B.SOLID=16 -- studs: at its strongest from here in
B.WALL=36 -- studs tall (its top half fades)
B.SINK=4 -- studs below the ground plate
B.POOL=6 -- walls at most at once
B.BLOCK=1200 -- the solid wall: studs tall, centred on the ground plate
B.THICK=4 -- studs
B.RATE=.1 -- seconds between placements
-- tools/hazard_stripes.py: red stripes over half see-through near-black,
-- colours baked in, 8 stripes up the wall, the top 55% fading.
B.TEXTURE='rbxassetid://139215072953774'
B.SPEED=.5 -- stripe repeats per second along the wall
-- Seen in Studio Edit: with the attachments' X along the border, the beam's
-- width runs along their Y, and the texture's fading end is at -Y.
B.UP=-Vector3.yAxis

type Wall={beam:Beam,a:Attachment,b:Attachment}

local D: any=nil
local borders: {{number}}={}
local pool: {Wall}={}
local root: Folder?=nil
local holder: Part?=nil
local running=false

local function wall(): Wall
 local a=Instance.new('Attachment');a.Name='A';a.Parent=holder
 local b=Instance.new('Attachment');b.Name='B';b.Parent=holder
 local beam=Instance.new('Beam')
 beam.Attachment0=a;beam.Attachment1=b
 beam.FaceCamera=false;beam.Segments=1;beam.CurveSize0=0;beam.CurveSize1=0
 beam.Width0=B.WALL;beam.Width1=B.WALL
 beam.Texture=B.TEXTURE;beam.TextureMode=Enum.TextureMode.Wrap
 beam.TextureLength=B.WALL/8;beam.TextureSpeed=B.SPEED -- 45 degree stripes
 -- Not glowing: added light washed the red to pink against the bright sky.
 beam.Color=ColorSequence.new(Color3.new(1,1,1))
 beam.LightEmission=0;beam.LightInfluence=0;beam.Brightness=1
 beam.Transparency=NumberSequence.new(1)
 beam.Enabled=false
 beam.Parent=holder
 return {beam=beam,a=a,b=b}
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
 for i,w in ipairs(pool) do
  local n=near[i]
  if not n then
   if w.beam.Enabled then w.beam.Enabled=false end
   continue
  end
  local s=n.s
  local y=D.GROUND-B.SINK+B.WALL/2
  local a=Vector3.new(s[1],y,s[2])
  local b=Vector3.new(s[3],y,s[4])
  local along=(b-a).Unit
  local frame=CFrame.fromMatrix(Vector3.zero,along,B.UP)
  w.a.WorldCFrame=frame+a
  w.b.WorldCFrame=frame+b
  w.beam.Transparency=NumberSequence.new(math.clamp((n.d-B.SOLID)/(B.NEAR-B.SOLID),0,1))
  if not w.beam.Enabled then w.beam.Enabled=true end
 end
end

local blocks: {Part}={}
-- Recompute the borders (after DigCube.UNLOCKED_ORE changes) and their
-- solid walls.
function B.refresh()
 if not D then return end
 borders=D.lockedBorders()
 for _,p in ipairs(blocks) do p:Destroy() end
 blocks={}
 if not root then return end
 for _,s in ipairs(borders) do
  local a=Vector3.new(s[1],D.GROUND,s[2])
  local b=Vector3.new(s[3],D.GROUND,s[4])
  local p=Instance.new('Part')
  p.Name='BorderBlock';p.Anchored=true;p.CanCollide=true;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Transparency=1;p.Locked=true
  -- a little past each end, so the corners where borders meet are closed
  p.Size=Vector3.new((b-a).Magnitude+B.THICK,B.BLOCK,B.THICK)
  p.CFrame=CFrame.lookAt((a+b)/2,(a+b)/2+Vector3.new(b.Z-a.Z,0,a.X-b.X))
  p.Parent=root
  table.insert(blocks,p)
 end
end

-- ctx: dig (DigCube, its biomes made from WorldSeed); parent (optional).
function B.start(ctx: any)
 if not B.ENABLED or running then return end
 D=ctx.dig
 if not D or not D.BIOME_SEEDS then return end
 running=true
 local folder=Instance.new('Folder');folder.Name='BorderField';folder.Parent=ctx.parent or workspace
 root=folder
 local p=Instance.new('Part')
 p.Name='BorderHolder';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Transparency=1;p.Size=Vector3.one;p.CFrame=CFrame.new();p.Parent=folder
 holder=p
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
