--!strict
-- Walls on the borders of locked ground. History, briefly: forcefield parts
-- (Nov 27, "render forcefield walls at each of the borders ... only visible
-- when you are near"), then tall beams with sliding red hazard stripes
-- ("beams with animated diagonal stripes ... extend REALLY far up"), then a
-- low one that "should just stop you", seen only up close. The borders are
-- the straight Voronoi edges between locked and open biomes
-- (DigCube.lockedBorders).
-- Now (owner, Nov 28: "make the border walls look better and less choppy and
-- nasty; the entire wall should not show when you are near say just an edge
-- of it, and it should be a more elegant solution that is less jarring"):
-- a soft veil that lights up only in a bubble round you. Each border has one
-- Beam from end to end (built once, so its pattern never slides); its
-- Transparency along the border is worked out every frame from how far each
-- point of it is from you, so only the stretch beside you shows, strongest
-- where you are closest and fading smoothly to nothing REACH studs away
-- (round a corner the next border carries on the same bubble). Up the wall
-- the image fades (tools/border_veil.py): a thin lit foot on the ground, a
-- frosted fill and fine diagonal lines of light drifting slowly along,
-- tinted a pale shade of the locked biome's colour. Coming into reach all at
-- once (a respawn) fades it in rather than popping.
-- Now (owner, Nov 29: "running into the walls are abrupt. the issue is the
-- ground is all flat ... what if each zone was one layer taller than the
-- last! so you are in like a valley"; then "no keep the veil"): the veil
-- stays, a hair out from the cliff (VEIL_OUT), and locked
-- ground is a terrace (TERRACES): each locked biome a solid plateau,
-- DigCube.terraceLift over the ground, one TERRACE_STEP higher for every ore
-- past the last unlocked. Its cliff shows a band of rock per step and its
-- top is the biome's own patchwork, so the next ring is a cliff you look up
-- at and the ones past it rise behind it. Built a few a frame, nearest
-- first. refresh() after an unlock lowers each terrace to its new height
-- (all the way down: it settles into the valley floor and goes).
-- Every border also has an invisible solid wall (built once, BLOCK studs
-- tall, deep under the ground so a pit can't get under it) that stops your
-- character: it is simulated here, so these local parts stop it. The server
-- only puts back anyone found on locked ground (scene.zoneStep).
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')

local B={}
B.ENABLED=true
B.VEIL=true -- the glowing veil by the border (Nov 28; owner, Nov 29: "no keep the veil"), now over the cliff's foot
B.VEIL_OUT=.3 -- studs out from the cliff face into open ground, so the two never z-fight
B.TERRACES=true
B.BUILD_PER_FRAME=2 -- terraces built a frame
B.SETTLE=2.6 -- seconds a terrace takes to sink to its new height
B.LIP=1.4 -- studs: the top's coloured edge before the rock bands start
B.ROCK=Color3.fromRGB(128,112,104) -- the cliff rock, tinted by the biome
B.ROCK_TINT=.42 -- share of the biome's colour in its rock
B.BAND_DARK=.09 -- each band down is this much darker
B.REACH=30 -- studs: the bubble's radius; a border farther than this shows nothing
B.WALL=20 -- studs tall (its upper part fades); keep in step with tools/border_veil.py
B.SINK=1 -- studs of it below the ground's top; also in tools/border_veil.py
B.BLOCK=1200 -- the solid wall: studs tall, centred on the ground plate
B.THICK=4 -- studs
B.SAMPLES=15 -- points along the bubble (a NumberSequence holds at most 20)
B.CUT=.75 -- studs per beam segment
B.EASE=.25 -- seconds to fade in when a border comes into reach all at once
-- tools/border_veil.py: near white, its alpha the pattern; 1024 px up the
-- wall, 160 px one repeat along it, so a TextureLength of about
-- WALL*160/1024 puts the lines at 45 degrees.
B.TEXTURE='rbxassetid://124078408877778'
B.REPEAT=B.WALL*160/1024
B.SPEED=.12 -- repeats per second along the wall: a slow drift
B.TINT=.55 -- share of the way from the biome's colour to white
B.GLOW=.5 -- LightEmission: lines read as light over any ground
-- Seen in Studio Edit: with the attachments' X along the border, the beam's
-- width runs along their Y, and the texture's last column is at -Y.
B.UP=-Vector3.yAxis

type Terrace={k:number,model:Model,lift:number,from:number,goal:number,t:number}
type Wall={beam:Beam,ax:number,az:number,ex:number,ez:number,len:number,level:number,c:number,d:number,shown:number}

local D: any=nil
local walls: {Wall}={}
local blocks: {Part}={}
local root: Folder?=nil
local holder: Part?=nil
local running=false
local terraces: {[number]:Terrace}={}
local queue: {number}={} -- biomes waiting to be built
local tfolder: Folder?=nil

local function wedgeParts(poly: {{number}},y0: number,y1: number,color: Color3,parent: Instance,solid: boolean,reflect: number?)
 if #poly<3 or y1-y0<.01 then return end
 for _,w in ipairs(D.polyWedges(poly,y0,y1)) do
  local p=Instance.new('WedgePart');p.Name='Terrace';p.Anchored=true;p.CanCollide=solid;p.CanQuery=true;p.CanTouch=false
  p.CastShadow=solid;p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.Reflectance=reflect or 0
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  p.CFrame=CFrame.fromMatrix(Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  p.Parent=parent
 end
end

-- Biome k's terrace standing `lift` studs over the ground: under the
-- ground a plain block down past the dig's depth (a pit dug beside it
-- shows rock, not sky), then a band per step (lighter up top), a lip in a
-- deeper shade of the biome, and the biome's patches on top.
local function buildTerrace(k: number,lift: number): Model
 local seed=(D.BIOME_SEEDS :: {{number}})[k]
 local base=Color3.fromRGB(seed[5],seed[6],seed[7])
 local rock=B.ROCK:Lerp(base,B.ROCK_TINT)
 local poly=D.biomePoly(k)
 local m=Instance.new('Model');m.Name='Terrace'..k
 local g=D.GROUND
 local top=g+lift
 local steps=math.max(1,math.floor(lift/D.TERRACE_STEP+.5))
 local bandH=(lift-B.LIP)/steps
 local dark=Color3.new(0,0,0)
 wedgeParts(poly,g-D.HEIGHT-2,g,rock:Lerp(dark,B.BAND_DARK*(steps+1)),m,true)
 for i=1,steps do -- i=1 the bottom band
  local y0=g+(i-1)*bandH
  wedgeParts(poly,y0,y0+bandH,rock:Lerp(dark,B.BAND_DARK*(steps-i)),m,true)
 end
 wedgeParts(poly,top-B.LIP,top-D.SKIN_THICK,base:Lerp(dark,.16),m,true)
 local sheen=D.BIOMES[seed[3]].reflect or 0
 for _,pt in ipairs(D.biomePatches(k)) do
  wedgeParts(pt.poly,top-D.SKIN_THICK,top+D.SKIN_LIFT,Color3.fromRGB(pt.color[1],pt.color[2],pt.color[3]),m,false,sheen)
 end
 m.Parent=tfolder
 return m
end

-- What every biome's terrace should stand at now.
local function wantedLifts(): {[number]:number}
 local out={}
 local seeds=D.BIOME_SEEDS :: {{number}}
 for k=1,#seeds do
  if k~=D.HUB_K then
   local b=D.BIOMES[seeds[k][3]]
   if b and b.ore and b.ore>D.UNLOCKED_ORE then out[k]=(b.ore-D.UNLOCKED_ORE)*D.TERRACE_STEP end
  end
 end
 return out
end

-- Build the queue a few a frame, nearest first; sink the ones settling.
local function stepTerraces(dt: number,at: Vector3?)
 if #queue>0 then
  if at then
   local seeds=D.BIOME_SEEDS :: {{number}}
   table.sort(queue,function(a,b)
    local sa,sb=seeds[a],seeds[b]
    return (sa[1]-at.X)^2+(sa[2]-at.Z)^2>(sb[1]-at.X)^2+(sb[2]-at.Z)^2 -- nearest last
   end)
  end
  local want=wantedLifts()
  for _=1,math.min(B.BUILD_PER_FRAME,#queue) do
   local k=table.remove(queue) :: number
   local lift=want[k]
   if lift and not terraces[k] then
    terraces[k]={k=k,model=buildTerrace(k,lift),lift=lift,from=lift,goal=lift,t=1}
   end
  end
 end
 for k,tr in pairs(terraces) do
  if tr.t<1 then
   tr.t=math.min(1,tr.t+dt/B.SETTLE)
   -- slow start, heavy finish: a great slab easing down
   local e=tr.t*tr.t*(3-2*tr.t)
   local y=tr.from+(tr.goal-tr.from)*e
   tr.model:PivotTo(tr.model:GetPivot()+Vector3.new(0,y-tr.lift,0))
   tr.lift=y
   if tr.t>=1 and tr.goal<=0 then
    tr.model:Destroy()
    terraces[k]=nil
   end
  end
 end
end

local function tint(k: number?): Color3
 local s=k and D.BIOME_SEEDS and (D.BIOME_SEEDS :: {{number}})[k]
 local c=s and Color3.fromRGB(s[5],s[6],s[7]) or Color3.new(.85,.9,1)
 return c:Lerp(Color3.new(1,1,1),B.TINT)
end

local function wall(s: {number}): Wall
 local y=D.GROUND-B.SINK+B.WALL/2
 local a=Vector3.new(s[1],y,s[2])
 local b=Vector3.new(s[3],y,s[4])
 -- off the cliff face, out into open ground (away from the locked seed)
 local seed=(D.BIOME_SEEDS :: {{number}})[s[5]]
 local out=Vector3.new(b.Z-a.Z,0,a.X-b.X).Unit
 if seed and out:Dot(Vector3.new(seed[1],y,seed[2])-(a+b)/2)>0 then out=-out end
 a+=out*B.VEIL_OUT;b+=out*B.VEIL_OUT
 local len=(b-a).Magnitude
 local frame=CFrame.fromMatrix(Vector3.zero,(b-a).Unit,B.UP)
 local a0=Instance.new('Attachment');a0.Name='A';a0.Parent=holder;a0.WorldCFrame=frame+a
 local a1=Instance.new('Attachment');a1.Name='B';a1.Parent=holder;a1.WorldCFrame=frame+b
 local beam=Instance.new('Beam')
 beam.Name='Veil'
 beam.Attachment0=a0;beam.Attachment1=a1
 -- Straight, but cut fine: a Beam's Transparency is only sampled at its
 -- segments' ends (seen in Studio: one segment hid a band in the middle), so
 -- this keeps the bubble's fade smooth.
 beam.FaceCamera=false;beam.Segments=math.clamp(math.ceil(len/B.CUT),1,1000);beam.CurveSize0=0;beam.CurveSize1=0
 beam.Width0=B.WALL;beam.Width1=B.WALL
 beam.Texture=B.TEXTURE;beam.TextureMode=Enum.TextureMode.Wrap
 -- A whole number of repeats from end to end (the pattern starts at
 -- Attachment0), so where one border ends and the next begins the lines
 -- meet: a run of borders reads as one wall round its corners.
 beam.TextureLength=len/math.max(1,math.floor(len/B.REPEAT+.5));beam.TextureSpeed=B.SPEED
 beam.Color=ColorSequence.new(tint(s[5]))
 beam.LightEmission=B.GLOW;beam.LightInfluence=0;beam.Brightness=1
 beam.Transparency=NumberSequence.new(1)
 beam.Enabled=false
 beam.Parent=holder
 return {beam=beam,ax=s[1],az=s[2],ex=s[3]-s[1],ez=s[4]-s[2],len=len,level=0,c=math.huge,d=math.huge,shown=-1}
end

local function focus(): Vector3?
 local ch=Players.LocalPlayer and Players.LocalPlayer.Character
 local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
 if hr then return hr.Position end
 local cam=workspace.CurrentCamera
 return cam and cam.CFrame.Position
end

-- The bubble on one wall: c studs along it is the point beside you, d your
-- distance out from its line. Each point u along it shows by how near it is
-- to you (r), in a soft bell, (1-r^2)^2, gone at REACH.
local function veil(w: Wall,c: number,d: number,level: number): NumberSequence?
 local R=B.REACH
 local half=math.sqrt(math.max(R*R-d*d,0))
 local u0,u1=math.max(0,c-half),math.min(w.len,c+half)
 if u1-u0<.05 then return nil end
 local keys={}
 local first,last=u0<=.01,u1>=w.len-.01
 if not first then table.insert(keys,NumberSequenceKeypoint.new(0,1)) end
 local n=B.SAMPLES
 for i=0,n-1 do
  local u=u0+(u1-u0)*i/(n-1)
  local t=math.clamp(u/w.len,0,1)
  if i==0 and first then t=0 end
  if i==n-1 and last then t=1 end
  local r2=(d*d+(u-c)*(u-c))/(R*R)
  local o=r2<1 and (1-r2)*(1-r2)*level or 0
  table.insert(keys,NumberSequenceKeypoint.new(t,1-o))
 end
 if not last then table.insert(keys,NumberSequenceKeypoint.new(1,1)) end
 return NumberSequence.new(keys)
end

local function hide(w: Wall)
 w.level=0;w.shown=-1
 if w.beam.Enabled then w.beam.Enabled=false end
end

local function step(dt: number)
 local at=focus()
 if not at then
  for _,w in ipairs(walls) do hide(w) end
  return
 end
 local R=B.REACH
 for _,w in ipairs(walls) do
  -- along (c, unclamped) and out (d) from the wall's line
  local px,pz=at.X-w.ax,at.Z-w.az
  local c=(px*w.ex+pz*w.ez)/w.len
  local d=math.abs(px*w.ez-pz*w.ex)/w.len
  if d>=R or c<-R or c>w.len+R then
   if w.level>0 then hide(w) end
   continue
  end
  w.level=math.min(1,w.level+dt/B.EASE)
  local level=w.level*w.level*(3-2*w.level)
  if math.abs(c-w.c)<.03 and math.abs(d-w.d)<.03 and math.abs(level-w.shown)<.005 then continue end
  w.c,w.d,w.shown=c,d,level
  local seq=veil(w,c,d,level)
  if seq then
   w.beam.Transparency=seq
   if not w.beam.Enabled then w.beam.Enabled=true end
  elseif w.beam.Enabled then
   w.beam.Enabled=false
  end
 end
end

-- Recompute the borders (after DigCube.UNLOCKED_ORE changes): their veils
-- and solid walls.
function B.refresh()
 if not D then return end
 local borders=D.lockedBorders()
 for _,w in ipairs(walls) do
  local a0,a1=w.beam.Attachment0,w.beam.Attachment1
  w.beam:Destroy()
  if a0 then a0:Destroy() end
  if a1 then a1:Destroy() end
 end
 walls={}
 for _,p in ipairs(blocks) do p:Destroy() end
 blocks={}
 if not root or not holder then return end
 for _,s in ipairs(borders) do
  if B.VEIL then table.insert(walls,wall(s)) end
  local a=Vector3.new(s[1],D.GROUND,s[2])
  local b=Vector3.new(s[3],D.GROUND,s[4])
  -- set into the locked side, its face on the border (the cliff's face)
  local seed=(D.BIOME_SEEDS :: {{number}})[s[5]]
  local into=Vector3.new(b.Z-a.Z,0,a.X-b.X).Unit
  if seed and into:Dot(Vector3.new(seed[1],D.GROUND,seed[2])-(a+b)/2)<0 then into=-into end
  local p=Instance.new('Part')
  p.Name='BorderBlock';p.Anchored=true;p.CanCollide=true;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Transparency=1;p.Locked=true
  -- a little past each end, so the corners where borders meet are closed
  p.Size=Vector3.new((b-a).Magnitude+B.THICK,B.BLOCK,B.THICK)
  local mid=(a+b)/2+into*(B.THICK/2)
  p.CFrame=CFrame.lookAt(mid,mid+into)
  p.Parent=root
  table.insert(blocks,p)
 end
 if B.TERRACES and tfolder then
  local want=wantedLifts()
  for k,tr in pairs(terraces) do
   local goal=want[k] or 0
   if goal>tr.lift+.01 then
    -- higher than it stands (not a thing an unlock does): built again
    tr.model:Destroy();terraces[k]=nil
   elseif math.abs(goal-tr.goal)>.01 then
    tr.from,tr.goal,tr.t=tr.lift,goal,0
   end
  end
  queue={}
  for k in pairs(want) do if not terraces[k] then table.insert(queue,k) end end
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
 local tf=Instance.new('Folder');tf.Name='Terraces';tf.Parent=folder
 tfolder=tf
 B.refresh()
 local warned=false
 local conn: RBXScriptConnection
 conn=RunService.Heartbeat:Connect(function(dt)
  if not folder.Parent then conn:Disconnect();return end
  local ok,why=pcall(function()
   if B.VEIL then step(dt) end
   if B.TERRACES then stepTerraces(dt,focus()) end
  end)
  if not ok and not warned then warned=true;warn('[Border] '..tostring(why)) end
 end)
end

return B
