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
-- Two ranges (owner, Nov 30: "the forcefield appears abruptly ... make it
-- fade in when you are decently close. so the entire wall just appears
-- within a large radius. then, when you get even closer, it lights up like
-- it currently does with a SMALL radius. so you can still see further
-- because the distant forcefield is decently transparent, but the close
-- behavior still stays"): every border within FAR shows whole and faint
-- (at most FAR_ALPHA), fading in over FAR_FADE studs by how far its nearest
-- point is; within REACH the bubble lights it up as before. Each point of a
-- wall shows the stronger of the two.
-- Every border also had an invisible solid wall (BLOCK studs tall) that
-- stopped your character. Owner, Dec 3: "keep the border gradients, but you
-- can pass through now. instead you start to take damage with a pulsing
-- vignette. the damage increase over time. and it starts with very little
-- damage as a warning": SOLID is off, the veils stay, and past them the
-- server raises your strain (Server scene.zoneStep, MA_Strain and
-- MA_StrainRate); the vignette below draws it: red at the screen's edges,
-- deeper as strain rises, pulsing like a heartbeat that quickens as the
-- damage grows.
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')

local B={}
B.ENABLED=true
B.REACH=18 -- studs: the bright bubble's radius (was 30; owner: "a SMALL radius")
B.FAR=150 -- studs: a border whose nearest point is this close starts to show, whole and faint
B.FAR_FADE=55 -- studs over which it fades in (fully faint from FAR-FAR_FADE in)
B.FAR_ALPHA=.3 -- the faint wall's opacity at most: you see the land through it
B.WALL=20 -- studs tall (its upper part fades); keep in step with tools/border_veil.py
B.SINK=1 -- studs of it below the ground's top; also in tools/border_veil.py
B.SOLID=false -- the solid walls (off since Dec 3: you can pass through)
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

type Wall={beam:Beam,ax:number,az:number,ex:number,ez:number,len:number,level:number,c:number,d:number,shown:number,k:number}

local D: any=nil
local walls: {Wall}={}
local blocks: {Part}={}
local root: Folder?=nil
local holder: Part?=nil
local running=false

local function tint(k: number?): Color3
 local s=k and D.BIOME_SEEDS and (D.BIOME_SEEDS :: {{number}})[k]
 local c=s and Color3.fromRGB(s[5],s[6],s[7]) or Color3.new(.85,.9,1)
 return c:Lerp(Color3.new(1,1,1),B.TINT)
end

local function wall(s: {number}): Wall
 local y=D.GROUND-B.SINK+B.WALL/2
 local a=Vector3.new(s[1],y,s[2])
 local b=Vector3.new(s[3],y,s[4])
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
 return {beam=beam,ax=s[1],az=s[2],ex=s[3]-s[1],ez=s[4]-s[2],len=len,level=0,c=math.huge,d=math.huge,shown=-1,k=s[5]}
end

local function focus(): Vector3?
 local ch=Players.LocalPlayer and Players.LocalPlayer.Character
 local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
 if hr then return hr.Position end
 local cam=workspace.CurrentCamera
 return cam and cam.CFrame.Position
end

-- The faint whole wall: by how far its nearest point is (dist).
local function farLevel(dist: number): number
 local t=math.clamp((B.FAR-dist)/B.FAR_FADE,0,1)
 return B.FAR_ALPHA*t*t*(3-2*t)
end

-- One wall's transparency: c studs along it is the point beside you, d
-- your distance out from its line. Everywhere at least the faint level
-- (far); inside the bubble each point u shows by how near it is to you
-- (r), in a soft bell, (1-r^2)^2, gone at REACH. Both scaled by level
-- (the fade in after a respawn).
local function veil(w: Wall,c: number,d: number,level: number): NumberSequence?
 local over=math.max(0,-c,c-w.len)
 local far=farLevel(math.sqrt(d*d+over*over))
 local R=B.REACH
 local half=math.sqrt(math.max(R*R-d*d,0))
 local u0,u1=math.max(0,c-half),math.min(w.len,c+half)
 if u1-u0<.05 then
  if far*level<.002 then return nil end
  return NumberSequence.new(1-far*level)
 end
 local edge=1-far*level
 local keys={}
 local first,last=u0<=.01,u1>=w.len-.01
 if not first then table.insert(keys,NumberSequenceKeypoint.new(0,edge)) end
 local n=B.SAMPLES
 for i=0,n-1 do
  local u=u0+(u1-u0)*i/(n-1)
  local t=math.clamp(u/w.len,0,1)
  if i==0 and first then t=0 end
  if i==n-1 and last then t=1 end
  local r2=(d*d+(u-c)*(u-c))/(R*R)
  local o=math.max(far,r2<1 and (1-r2)*(1-r2) or 0)*level
  table.insert(keys,NumberSequenceKeypoint.new(t,1-o))
 end
 if not last then table.insert(keys,NumberSequenceKeypoint.new(1,edge)) end
 return NumberSequence.new(keys)
end

-- The sign on a locked border (owner, Dec 1: drone count opens the rings):
-- the area's name in its colour, on the stretch of wall beside you.
-- (Owner, Dec 4 later: "make the text on border walls a surface gui that is
-- only when you get close": it was a BillboardGui floating over the wall,
-- seen from 46 studs. Now the words are painted flat on the wall itself (a
-- SurfaceGui on a thin clear panel in the wall's plane, turned to face your
-- side), and come up only within SIGN studs, fading in over SIGN_FADE.
-- The Far Lands' wall says FAR LANDS.)
B.SIGN=28
B.SIGN_FADE=10
B.SIGN_W,B.SIGN_H=44,7 -- studs: the panel the words are painted on
local sign: any=nil
local function signShow(w: Wall?,c: number,dist: number)
 local at=focus()
 if not w or not root or not at then
  if sign and sign.gui.Enabled then sign.gui.Enabled=false end
  return
 end
 if not sign then
  local part=Instance.new('Part')
  part.Name='BorderSign';part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false
  part.Transparency=1;part.Size=Vector3.new(B.SIGN_W,B.SIGN_H,.05);part.Parent=root
  local gui=Instance.new('SurfaceGui')
  gui.Name='Sign';gui.Face=Enum.NormalId.Front;gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=30
  gui.AlwaysOnTop=false;gui.LightInfluence=0;gui.MaxDistance=B.SIGN+20;gui.ResetOnSpawn=false
  gui.Adornee=part;gui.Parent=part
  local t=Instance.new('TextLabel')
  t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1)
  t.Font=Enum.Font.BuilderSansExtraBold;t.TextScaled=true;t.TextColor3=Color3.new(1,1,1)
  local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(20,22,30);stroke.Thickness=5;stroke.Parent=t
  t.Parent=gui
  sign={part=part,gui=gui,name=t,text=''}
 end
 local seed=D.BIOME_SEEDS[w.k]
 local biome=seed and D.BIOMES[seed[3]]
 if not (biome and (biome.ore or biome.far or (biome.label and not biome.grass))) then sign.gui.Enabled=false;return end
 -- (Owner, Dec 4: "dont have it say how much it costs to unlock a new
 -- area, just say the area name on it, like ruby or whatever".)
 if sign.text~=w.k then
  sign.text=w.k
  sign.name.Text=string.upper(biome.label or biome.name);sign.name.TextColor3=Color3.fromRGB(seed[5],seed[6],seed[7]):Lerp(Color3.new(1,1,1),.25)
 end
 local fade=1-math.clamp((B.SIGN-dist)/B.SIGN_FADE,0,1)
 sign.name.TextTransparency=fade
 local stroke=sign.name:FindFirstChildOfClass('UIStroke');if stroke then stroke.Transparency=fade end
 -- in the wall's plane, its face turned to your side of it
 local ux,uz=w.ex/w.len,w.ez/w.len
 local px,pz=w.ax+ux*c,w.az+uz*c
 local nx,nz=uz,-ux
 if (at.X-px)*nx+(at.Z-pz)*nz<0 then nx,nz=-nx,-nz end
 local pos=Vector3.new(px+nx*.15,D.GROUND+B.SIGN_H*.5+1.5,pz+nz*.15)
 sign.part.CFrame=CFrame.lookAt(pos,pos+Vector3.new(nx,0,nz))
 sign.gui.Enabled=fade<.99
end

local function hide(w: Wall)
 w.level=0;w.shown=-1
 if w.beam.Enabled then w.beam.Enabled=false end
end

local function step(dt: number)
 local at=focus()
 if not at then
  for _,w in ipairs(walls) do hide(w) end
  signShow(nil,0,0)
  return
 end
 local R=math.max(B.REACH,B.FAR)
 local nearW: Wall?,nearC: number,nearDist: number=nil,0,B.SIGN
 for _,w in ipairs(walls) do
  -- along (c, unclamped) and out (d) from the wall's line
  local px,pz=at.X-w.ax,at.Z-w.az
  local c=(px*w.ex+pz*w.ez)/w.len
  local d=math.abs(px*w.ez-pz*w.ex)/w.len
  if d>=R or c<-R or c>w.len+R then
   if w.level>0 then hide(w) end
   continue
  end
  do
   local over=math.max(0,-c,c-w.len)
   local dist=math.sqrt(d*d+over*over)
   if dist<nearDist then nearW,nearC,nearDist=w,math.clamp(c,0,w.len),dist end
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
 signShow(nearW,nearC,nearDist)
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
  table.insert(walls,wall(s))
  if not B.SOLID then continue end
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

-- The strain vignette: four red edges fading inward (UIGradient), corners
-- deepest where two overlap. Edge opacity: VIG_BASE + VIG_DEEP*strain, plus a
-- beat (a sharp sine) whose size and speed grow with the damage rate.
-- Steady (no beat) with reduced motion.
B.VIG_COLOR=Color3.fromRGB(255,84,92) -- Flat.VIVID.strain
B.VIG_BASE,B.VIG_DEEP,B.VIG_MAX=.12,.5,.85
B.VIG_REACH,B.VIG_REACH_DEEP=.14,.16 -- share of the screen each edge reaches in, + with strain
B.BEAT_HZ,B.BEAT_HZ_FAST=.8,2.4 -- beats a second at the first step in, + at the full rate
B.BEAT,B.BEAT_FAST=.16,.24 -- the beat's size, + at the full rate
type Vig={gui:ScreenGui,edges:{{frame:Frame,grad:UIGradient,horizontal:boolean}},shown:number,phase:number}
local vig: Vig?=nil
local function makeVignette(): Vig?
 local player=Players.LocalPlayer
 local pg=player and player:FindFirstChildOfClass('PlayerGui')
 if not pg then return nil end
 local gui=Instance.new('ScreenGui');gui.Name='BorderStrain';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=-5;gui.Enabled=false
 local edges={}
 -- {anchor, position, rotation (0 of the gradient at the screen edge), horizontal (a top/bottom band)}
 for _,e in ipairs({{Vector2.new(0,0),UDim2.fromScale(0,0),90,true},{Vector2.new(0,1),UDim2.fromScale(0,1),270,true},
  {Vector2.new(0,0),UDim2.fromScale(0,0),0,false},{Vector2.new(1,0),UDim2.fromScale(1,0),180,false}}) do
  local f=Instance.new('Frame');f.BorderSizePixel=0;f.BackgroundColor3=B.VIG_COLOR;f.BackgroundTransparency=0
  f.AnchorPoint=e[1];f.Position=e[2];f.Active=false;f.Parent=gui
  local g=Instance.new('UIGradient');g.Rotation=e[3];g.Parent=f
  table.insert(edges,{frame=f,grad=g,horizontal=e[4]})
 end
 gui.Parent=pg
 return {gui=gui,edges=edges,shown=0,phase=0}
end
local function reduced(): boolean
 local p=Players.LocalPlayer
 if p and (p:GetAttribute('ReducedMotion')==true or p:GetAttribute('MA_ReducedMotion')==true) then return true end
 local ok,on=pcall(function() return game:GetService('GuiService').ReducedMotionEnabled end)
 return ok and on==true
end
local function vignetteStep(dt: number)
 local p=Players.LocalPlayer;if not p then return end
 local strain=tonumber(p:GetAttribute('MA_Strain')) or 0
 local pace=tonumber(p:GetAttribute('MA_StrainRate')) or 0
 local want=(strain>0 or pace>0) and 1 or 0
 if not vig then
  if want==0 then return end
  vig=makeVignette();if not vig then return end
 end
 local v=vig :: Vig
 if not v.gui.Parent then vig=nil;return end
 v.shown+=(want-v.shown)*math.min(1,dt*4) -- in and out softly
 if v.shown<.01 and want==0 then v.gui.Enabled=false;return end
 v.gui.Enabled=true
 local beat=0
 if not reduced() then
  v.phase=(v.phase+dt*(B.BEAT_HZ+B.BEAT_HZ_FAST*pace))%1
  beat=math.max(0,math.sin(v.phase*math.pi*2))^3*(B.BEAT+B.BEAT_FAST*pace)
 end
 local alpha=math.clamp((B.VIG_BASE+B.VIG_DEEP*strain+beat)*v.shown,0,B.VIG_MAX)
 local reach=B.VIG_REACH+B.VIG_REACH_DEEP*strain
 local seq=NumberSequence.new({NumberSequenceKeypoint.new(0,1-alpha),NumberSequenceKeypoint.new(.55,1-alpha*.3),NumberSequenceKeypoint.new(1,1)})
 for _,e in ipairs(v.edges) do
  e.frame.Size=e.horizontal and UDim2.fromScale(1,reach) or UDim2.fromScale(reach,1)
  e.grad.Transparency=seq
 end
end

-- ctx: dig (DigCube, its biomes made from WorldSeed); parent (optional).
-- The Far Lands' dust (owner, Dec 4: "after the last biomes ... there is nothing
-- there except for like lots of dust particles"): pale motes on a slow wind in a
-- box that goes with you, thicker the nearer the map's edge you are and thickest
-- out past it. Nothing is made until you first come near.
B.DUST_NEAR=260 -- studs inside the map's circle where the first dust shows
B.DUST_RATE=420
local dust: {part:Part,motes:ParticleEmitter,haze:ParticleEmitter}?=nil
local function dustStep()
 local at=focus()
 local level=0
 if at and D and D.MAP_R and at.Y<D.GROUND+320 then
  local d=math.sqrt(at.X*at.X+at.Z*at.Z)
  level=math.clamp((d-(D.MAP_R-B.DUST_NEAR))/B.DUST_NEAR,0,1)
  if D.farAt and D.farAt(at.X,at.Z) then level=1 end
  -- (Dec 6: it comes in with your height, 320 down to 120 over the ground, not at a line)
  level*=math.clamp((D.GROUND+320-at.Y)/200,0,1)
 end
 if level<=0 then
  if dust then dust.motes.Rate=0;dust.haze.Rate=0 end
  return
 end
 if not dust then
  local p=Instance.new('Part');p.Name='FarDust';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  p.Transparency=1;p.Size=Vector3.new(220,50,220);p.Parent=root
  local function emitter(name,texture,size,life,speed,alpha)
   local e=Instance.new('ParticleEmitter');e.Name=name;e.Texture=texture
   e.Color=ColorSequence.new(Color3.fromRGB(232,220,198));e.LightEmission=0;e.LightInfluence=1
   e.Size=size;e.Lifetime=life;e.Speed=speed
   e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,alpha),NumberSequenceKeypoint.new(.8,alpha),NumberSequenceKeypoint.new(1,1)})
   e.EmissionDirection=Enum.NormalId.Right;e.SpreadAngle=Vector2.new(14,8)
   e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-20,20)
   e.Acceleration=Vector3.new(0,.6,0);e.Rate=0;e.Parent=p
   return e
  end
  dust={part=p,
   motes=emitter('Motes','rbxasset://textures/particles/sparkles_main.dds',NumberSequence.new(.35,.15),NumberRange.new(4,8),NumberRange.new(8,20),.35),
   haze=emitter('Haze','rbxasset://textures/particles/smoke_main.dds',NumberSequence.new(14,26),NumberRange.new(6,10),NumberRange.new(6,12),.86)}
 end
 local d=dust :: any
 d.part.CFrame=CFrame.new((at :: Vector3).X,D.GROUND+22,(at :: Vector3).Z)
 d.motes.Rate=B.DUST_RATE*level*level
 d.haze.Rate=26*level*level
end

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
 local warned=false
 local conn: RBXScriptConnection
 conn=RunService.Heartbeat:Connect(function(dt)
  if not folder.Parent then conn:Disconnect();return end
  local ok,why=pcall(step,dt)
  if ok then ok,why=pcall(vignetteStep,dt) end
  if ok then ok,why=pcall(dustStep) end
  if not ok and not warned then warned=true;warn('[Border] '..tostring(why)) end
 end)
end

return B
