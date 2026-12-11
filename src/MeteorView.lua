-- Meteors, drawn (client; bundled as Presentation.Meteors). The server's
-- meteors are Folders in ReplicatedStorage.Meteors (Server scene.meteor*;
-- the design is in Meteors.lua). For each one, by the server's clock:
--  * the glint (owner, Dec 6: "somewhere random in the sky a glint spawns
--    (use the drone mining lens flare ASSET not something custom) it will
--    nto actually appear in the sky -- for low end devices it needs to be
--    near. but use trickery and moving it so that it APPEARS like a distant
--    star. it flickers for a littel bit"): the drone mining star image
--    (Presentation MINING_STAR) on a fixed-pixel billboard. Its true place
--    is Meteors.SKY studs up the slanting line it will come down; it is drawn NEAR
--    studs from the camera on that same line of sight, moved every frame,
--    so it never parallaxes and reads as a far star while staying close
--    enough for any device to draw.
--  * the flight (owner, Dec 7: "once they get close enough they streak
--    across teh sky, not straight down and land at an angle ... a seamless
--    transitionla trick so that players can follow them"): the star itself
--    starts to slide and is the head all the way down a long low slant
--    (Meteors.flown), with a fiery tail of its last half second and a long
--    faint trail of the whole way, which stays a few seconds after it lands.
--    Every point is drawn by the same trick (a straight line between two
--    points looks the same as the line between any two points on the same
--    sight lines; a width is scaled by how much nearer it is drawn), so
--    nothing changes when it comes within NEAR: from there it is just where
--    it is. It lands throwing forward, the way it was going, and leaves a
--    scorched streak.
--  * the impact ("many layered particles and some new sounds and a flash
--    and a blur effect"): two flash balls, a light, two shock rings, a
--    ring of dust thrown out low, sparks, burning rocks with trails, fire,
--    rising embers and a smoke column; a colour flash and a blur on your
--    screen by how near you are, a camera kick and the boom.
--  * the meteorite: a charcoal lump with glowing cracks in the crater; walk
--    into it and it flies into you ("+1 COMET METEORITE").
--  * the meteor rock: glowing shards in the ground round it until the rock
--    under each is dug, and the rubble out of it tinted (DigCubeView claim).
--  * a Comet's chunks: the crater's rock split into Voronoi chunks thrown up
--    into zero gravity with drag, hanging with sparkles in the air round
--    them and blue sizzling arcs jumping between random chunks; a Nebula's:
--    chunks lifted into a tilted ring that turns slowly round the
--    meteorite, each trailing pink light, over a pink swirl. When someone
--    comes close (FallAt) they come back down into the very cells they were
--    broken out of, the way they lay (owner, Dec 7: "they should fill the
--    ground, tehse segments"), and become the rubble of the piles the server
--    makes (MeteorSlot; DigCubeView adoptPieces). The meteorite hangs in the
--    open middle of them, a fountain of its colour rising from it.
--  * the marker ("all of them should be marked in the map with the same
--    flare and beam as teleporters, but in the color of the metoerite"):
--    the pads' star and beam (SkyStation S.mount, S.padGlow) in its colour,
--    until you have taken its meteorite.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local TweenService=game:GetService('TweenService')
local Debris=game:GetService('Debris')
local MV={}
MV.__index=MV
MV.STAR='rbxassetid://77624818077620' -- the drone mining lens flare (Presentation MINING_STAR)
MV.GLOW='rbxasset://textures/ui/AvatarExperience/glowLight.png'
MV.DISC='rbxasset://textures/ui/VR/circleWhite.png'
MV.SPARK='rbxasset://textures/particles/sparkles_main.dds'
MV.SMOKE='rbxasset://textures/particles/smoke_main.dds'
MV.FIRE='rbxasset://textures/particles/fire_main.dds'
MV.NEAR=340 -- studs: anything farther is drawn this far out on its own line of sight
MV.STAR_PX=104 -- the glint's size on screen, px (it swells as the fall nears; 76 before Dec 8's "more visible")
MV.MARK={NEAR=60,FAR=150,star=1.3,beam=1.6,top=700}
MV.GAP=2.3 -- studs: the held rock's middle, left open for the meteorite
MV.SINK=.12 -- studs: how far under the ground round it a chunk's top lies when it is back
MV.WHITE=Color3.new(1,1,1)
MV.CHARCOAL=Color3.fromRGB(46,40,38)

local function part(parent,name,size,color,material,shape)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.Color=color;p.Material=material or Enum.Material.Neon
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
local function wedge(parent,size,color,material,variant)
 local p=Instance.new('WedgePart');p.Name='MeteorChunk';p.Size=size;p.Color=color;p.Material=material
 if type(variant)=='string' and variant~='' then p.MaterialVariant=variant end
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true
 p.Parent=parent
 return p
end
local function nseq(...)
 local a={...};local k={}
 for i=1,#a,2 do table.insert(k,NumberSequenceKeypoint.new(a[i],a[i+1])) end
 return NumberSequence.new(k)
end
local function emitter(parent,o)
 local e=Instance.new('ParticleEmitter');e.Enabled=false;e.Rate=0
 e.Texture=o.texture or MV.SPARK;e.LightEmission=o.light or 0;e.LightInfluence=o.influence or 0
 e.Color=o.color;e.Size=o.size;e.Transparency=o.tr or nseq(0,0,1,1)
 e.Lifetime=NumberRange.new(o.life[1],o.life[2]);e.Speed=NumberRange.new(o.speed[1],o.speed[2])
 e.SpreadAngle=o.spread or Vector2.new(180,180);e.Drag=o.drag or 0;e.Acceleration=o.accel or Vector3.zero
 e.RotSpeed=NumberRange.new(-(o.rot or 0),o.rot or 0);e.Rotation=NumberRange.new(0,360)
 e.EmissionDirection=o.dir or Enum.NormalId.Top
 if o.shape then e.Shape=o.shape;e.ShapeStyle=o.style or Enum.ParticleEmitterShapeStyle.Volume end
 if o.squash then e.Squash=o.squash end
 e.ZOffset=o.z or 0
 e.Parent=parent
 return e
end
local function fade(inst,props,time,style)
 TweenService:Create(inst,TweenInfo.new(time,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function smooth(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end

function MV.new(ctx)
 local self=setmetatable({ctx=ctx,M=ctx.meteors,recs={},player=ctx.player or Players.LocalPlayer,random=Random.new(),words={},bits={}},MV)
 local folder=Instance.new('Folder');folder.Name='Meteors';folder.Parent=ctx.parent or workspace
 self.folder=folder
 self.rays=RaycastParams.new();self.rays.FilterType=Enum.RaycastFilterType.Exclude;self.rays.IgnoreWater=true
 if ctx.field then ctx.field.meteorPile=function(view,p,entry) self:pile(view,p,entry) end end
 local function watch(f)
  for _,c in ipairs(f:GetChildren()) do self:add(c) end
  f.ChildAdded:Connect(function(c) self:add(c) end)
  f.ChildRemoved:Connect(function(c) self:remove(c) end)
 end
 local f=RS:FindFirstChild('Meteors')
 if f then watch(f)
 else
  local conn
  conn=RS.ChildAdded:Connect(function(c) if c.Name=='Meteors' and c:IsA('Folder') then conn:Disconnect();watch(c) end end)
 end
 self.player:GetAttributeChangedSignal('MA_MeteoriteGot'):Connect(function() self:got() end)
 self.player:GetAttributeChangedSignal('MA_MeteorDust'):Connect(function() self:dustGot() end)
 workspace:GetAttributeChangedSignal('MeteorShower'):Connect(function() pcall(self.shower,self) end)
 pcall(self.shower,self)
 RunService.RenderStepped:Connect(function(dt)
  local ok,err=pcall(self.step,self,math.min(dt,.1))
  if not ok and not self.warned then self.warned=true;warn('[Meteors] '..tostring(err)) end
 end)
 return self
end
function MV:reduced() return self.ctx.reduced and self.ctx.reduced()==true end
function MV:flashOff()
 local p=self.player
 return self:reduced() or p:GetAttribute('ReducedFlashing')==true
end
function MV:sound(cue,at,o)
 local audio=self.ctx.audio
 if audio then pcall(audio.play,audio,cue,at,o) end
end
function MV:loop(key,cue,at,level,pitch)
 local audio=self.ctx.audio
 if audio and audio.setLoop then pcall(audio.setLoop,audio,key,cue,at,level,pitch) end
end
function MV:stopLoop(key)
 local audio=self.ctx.audio
 if audio and audio.stopLoop then pcall(audio.stopLoop,audio,key) end
end
-- The ground under x,z (the dug rock, the plates), ignoring our own parts.
function MV:ground(at)
 local list={self.folder}
 local ch=self.player.Character
 if ch then table.insert(list,ch) end
 local fx=workspace:FindFirstChild('DigRockBits');if fx then table.insert(list,fx) end
 self.rays.FilterDescendantsInstances=list
 local hit=workspace:Raycast(at+Vector3.yAxis*40,-Vector3.yAxis*120,self.rays)
 return hit and hit.Position.Y or nil
end
-- `point` drawn NEAR studs from the camera on its own line of sight (when
-- it is farther), and the scale things there are drawn at.
function MV:far(cam,point)
 local o=cam.CFrame.Position
 local d=point-o
 local m=d.Magnitude
 if m<=MV.NEAR then return point,1 end
 return o+d*(MV.NEAR/m),MV.NEAR/m
end

------------------------------------------------------------------ records
function MV:add(f)
 if not f:IsA('Folder') or self.recs[f] then return end
 local M=self.M
 local kind=tonumber(f:GetAttribute('Kind')) or 1
 local k=M.KINDS[kind] or M.KINDS[1]
 local holder=Instance.new('Folder');holder.Name=tostring(f:GetAttribute('Id') or f.Name);holder.Parent=self.folder
 self.recs[f]={f=f,kind=kind,k=k,id=f:GetAttribute('Id') or f.Name,color=M.color(kind),hot=M.color(kind,'hot'),deep=M.color(kind,'deep'),
  holder=holder,chunks={},shards={},seed=self.random:NextNumber(0,100)}
end
function MV:remove(f)
 local rec=self.recs[f]
 if not rec then return end
 self.recs[f]=nil
 self:stopLoop('meteor'..rec.id)
 local field=self.ctx.field
 if rec.coated and field and field.meteorRock then field:meteorRock(rec.id,rec.target,self.M.ROCK,rec.color,nil,false) end
 for _,c in ipairs(rec.chunks) do if not c.adopted then for _,q in ipairs(c.parts) do q.part:Destroy() end end end
 rec.holder:Destroy()
end
-- How long a landed meteor's meteorite (Expires) or rock (RockUntil) lasts.
-- The server sets both at its impact, a moment after StrikeAt, and this
-- client lands it by the clock at StrikeAt: until they arrive it is fresh,
-- not over (seen Dec 7: most meteorites, their shards and their markers were
-- made and destroyed in the same frame, so only the scorch showed).
function MV:until_(rec,name)
 local v=rec.f:GetAttribute(name)
 return type(v)=='number' and v or math.huge
end
function MV:mine(rec)
 local taken=rec.f:GetAttribute('TakenBy')
 return type(taken)=='string' and string.find(taken,','..tostring(self.player.UserId)..',',1,true)~=nil
end
function MV:step(dt)
 local cam=workspace.CurrentCamera
 if not cam then return end
 local t=workspace:GetServerTimeNow()
 local now=os.clock()
 for f,rec in pairs(self.recs) do
  if not f.Parent then self:remove(f) else self:stepRec(rec,t,now,dt,cam) end
 end
 self:stepBits(dt)
 self:stepWords(now)
 self:stepSky(t,cam)
 -- The meteor rock's coats cool and fade (DigCubeView Field:meteorRockStep).
 local field=self.ctx.field
 if self.coats and field and field.meteorRockStep then self.coats=field:meteorRockStep() end
end
function MV:stepRec(rec,t,now,dt,cam)
 local f=rec.f;local M=self.M
 local target,sky=f:GetAttribute('Target'),f:GetAttribute('Sky')
 if typeof(target)~='Vector3' or typeof(sky)~='Vector3' then return end
 rec.target=target;rec.sky=sky
 local glintAt=f:GetAttribute('GlintAt') or 0
 local strikeAt=f:GetAttribute('StrikeAt') or 0
 local fallAt=strikeAt-M.FALL
 if t<glintAt then return end
 if t<fallAt then self:glint(rec,t-glintAt,fallAt-glintAt,cam,now)
 elseif t<strikeAt then self:fly(rec,(t-fallAt)/M.FALL,cam,now,t-glintAt)
 else
  if not rec.landed then self:land(rec,t-strikeAt,cam,now) end
  self:after(rec,t,now,dt,cam)
 end
end

------------------------------------------------------------------ the glint
function MV:starGui(rec)
 if rec.star then return rec.star end
 local anchor=part(rec.holder,'MeteorStar',Vector3.one*.1,rec.hot);anchor.Transparency=1
 local bb=Instance.new('BillboardGui');bb.Name='Glint';bb.Adornee=anchor;bb.LightInfluence=0;bb.AlwaysOnTop=false
 bb.Brightness=3;bb.MaxDistance=1e5;bb.Size=UDim2.fromOffset(MV.STAR_PX,MV.STAR_PX);bb.ResetOnSpawn=false;bb.ClipsDescendants=false
 local glow=Instance.new('ImageLabel');glow.Name='Glow';glow.BackgroundTransparency=1;glow.AnchorPoint=Vector2.new(.5,.5)
 glow.Position=UDim2.fromScale(.5,.5);glow.Size=UDim2.fromScale(1.7,1.7);glow.Image=MV.GLOW;glow.ImageColor3=rec.color;glow.ImageTransparency=1;glow.ZIndex=1;glow.Parent=bb
 local star=Instance.new('ImageLabel');star.Name='FourPointStar';star.BackgroundTransparency=1;star.AnchorPoint=Vector2.new(.5,.5)
 star.Position=UDim2.fromScale(.5,.5);star.Size=UDim2.fromScale(1,1);star.Image=MV.STAR;star.ImageColor3=rec.hot;star.ImageTransparency=1;star.ZIndex=2;star.Parent=bb
 bb.Parent=anchor
 rec.star={anchor=anchor,bb=bb,img=star,glow=glow}
 return rec.star
end
-- Its path (owner, Dec 8: "make its arc natural"): not a ruler line but a
-- gentle fall, a curve from the star to the ground whose bend point lies
-- ARC.along of the way across and ARC.drop of the way down, so it leaves
-- the star flatter and comes in steeper, the way a thrown body falls (in
-- one upright plane: seen from above it still goes straight). The star,
-- the head, the tail, the trail and the landing all read this one curve.
-- `s` is the share of its length flown (Meteors.flown), walked through a
-- table of the curve's length so the speed is the speed.
MV.ARC={along=.55,drop=.35,samples=48}
function MV:curve(rec)
 local c=rec.curve
 if c and c.target==rec.target and c.sky==rec.sky then return c end
 local p0=rec.target+rec.sky*self.M.SKY
 local p1=rec.target
 local d=p1-p0
 local ctl=p0+Vector3.new(d.X,0,d.Z)*MV.ARC.along+Vector3.new(0,d.Y,0)*MV.ARC.drop
 local n=MV.ARC.samples
 local lens={0}
 local prev=p0
 for i=1,n do
  local t=i/n;local v=1-t
  local q=p0*(v*v)+ctl*(2*v*t)+p1*(t*t)
  lens[i+1]=lens[i]+(q-prev).Magnitude;prev=q
 end
 c={target=rec.target,sky=rec.sky,p0=p0,p1=p1,ctl=ctl,lens=lens,total=math.max(1e-3,lens[n+1])}
 rec.curve=c
 return c
end
-- The curve's own parameter for `s` of its length.
function MV:curveT(c,s)
 local want=math.clamp(s,0,1)*c.total
 local lens=c.lens
 local lo,hi=1,#lens
 while hi-lo>1 do
  local mid=(lo+hi)//2
  if lens[mid]<want then lo=mid else hi=mid end
 end
 local a,b=lens[lo],lens[hi]
 return ((lo-1)+(b>a and (want-a)/(b-a) or 0))/(#lens-1)
end
-- Where it is `s` of the way down its path (0: the star, 1: the ground).
function MV:pathAt(rec,s)
 local c=self:curve(rec)
 local t=self:curveT(c,s);local v=1-t
 return c.p0*(v*v)+c.ctl*(2*v*t)+c.p1*(t*t)
end
-- The way it is going there (a unit vector).
function MV:pathDir(rec,s)
 local c=self:curve(rec)
 local t=self:curveT(c,s)
 local d=(c.ctl-c.p0)*(1-t)+(c.p1-c.ctl)*t
 return d.Magnitude>1e-6 and d.Unit or -rec.sky
end
-- It flickers: in over a moment, a twinkle of two slow waves, brighter and
-- quicker as it is about to move, a tink as it shows and again before it
-- goes.
function MV:glint(rec,age,span,cam,now)
 local s=self:starGui(rec)
 s.anchor.Position=self:far(cam,self:pathAt(rec,0))
 local u=math.clamp(age/math.max(.1,span),0,1)
 local inK=smooth(age/.35)
 local quick=1+2.2*u
 local w=math.noise(now*5*quick,rec.seed)+.6*math.noise(now*13*quick,rec.seed+4)
 local flick=self:reduced() and .75 or math.clamp(.6+.5*w+.2*u,.15,1.3)
 local px=MV.STAR_PX*(.5+.5*u+.3*flick)*inK
 s.bb.Size=UDim2.fromOffset(px,px)
 s.img.ImageTransparency=1-math.clamp(inK*(.3+.7*flick),0,1)
 -- (Its halo is the meteor's colour and strong: a white flare alone is lost on white cloud.)
 s.glow.ImageTransparency=1-math.clamp(inK*(.45+.4*flick),0,.85)
 rec.glintImg,rec.glintGlow=s.img.ImageTransparency,s.glow.ImageTransparency
 s.img.Rotation=age*8
 s.bb.Enabled=true
 rec.flick=flick
 if not rec.tink then rec.tink=1;self:sound('meteor_glint',nil,{level=.55,pitch=1}) end
 if rec.tink==1 and u>.72 then rec.tink=2;self:sound('meteor_glint',nil,{level=.75,pitch=1.25}) end
end

------------------------------------------------------------------ the flight
-- (owner, Dec 7: "while they keep they far in the sky effect, once they get
-- close enough they streak across teh sky, not straight down and land at an
-- angle ... a seamless transitionla trick so that players can follow
-- them".) The star does not go out: it starts to slide from where it
-- flickered and is the meteor's head all the way down its slanting path
-- (Meteors.flown: from rest, faster and faster). Everything is drawn by the
-- same trick as the star (MV:far): a point farther than NEAR is drawn NEAR
-- out on its own line of sight, and anything with a size there is scaled
-- by how much nearer it is drawn, so it looks exactly as the far thing
-- would; once the meteor is within NEAR it simply is where it is, so there
-- is no moment where it changes. Its fiery tail is the path of the last
-- half second, and a long faint trail stays along the whole way it came
-- for a while after it lands, so you can see where it went.
-- (Owner, Dec 8: "be more visible ... they should look better", then "make
-- sure to give the comet a long beam and particles". The head and the
-- trail are about half again as big and the trail stays longer; a soft
-- aura rides the head. The fiery tail is a long beam: the last TAIL
-- seconds of the path, never shorter than TAIL_STUDS (it slows near the
-- ground), drawn as BEAM.pieces pieces along the curve so it bends with
-- the path, wide and white-hot at the head and thinning to nothing at its
-- end. Sparks and embers shed off the head and hang behind it.)
MV.TAIL=1.6 -- seconds of path in the fiery tail (.5 before)
MV.TAIL_STUDS=260 -- studs at least (70 before)
MV.BEAM={pieces=10,glow=12,core=3.6}
MV.HEAD=4.6 -- studs, the head (3 before)
MV.TRAIL={pieces=12,width=4.4,linger=9}
function MV:fallParts(rec)
 if rec.fallen then return rec.fallen end
 local base=part(rec.holder,'MeteorFallBase',Vector3.one*.1,rec.hot);base.Transparency=1;base.Position=Vector3.zero
 -- The long beam: attachment 0 at the tail's end, BEAM.pieces at the head;
 -- each piece a soft glow of its colour and a white-hot core. Its colours
 -- and fades are fixed by where along the tail the piece is; only its ends
 -- and widths move.
 local B=MV.BEAM
 local atts,beams={},{}
 for i=0,B.pieces do
  local a=Instance.new('Attachment');a.Name='B'..i;a.Parent=base
  atts[i]=a
  if i>0 then
   local f0,f1=(i-1)/B.pieces,i/B.pieces
   for _,b in ipairs({{'Glow',.3,1.3},{'Core',0,1.9}}) do
    local function alpha(f) return b[2]+(1-b[2])*(1-f)^b[3] end
    local beam=Instance.new('Beam');beam.Name=b[1]..i;beam.Attachment0=atts[i-1];beam.Attachment1=a;beam.FaceCamera=true;beam.Segments=2
    if b[1]=='Glow' then beam.Color=ColorSequence.new(rec.color)
    else beam.Color=ColorSequence.new(rec.color:Lerp(rec.hot,f0),rec.color:Lerp(rec.hot,f1)) end
    beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=3
    beam.Transparency=NumberSequence.new(math.clamp(alpha(f0),0,1),math.clamp(alpha(f1),0,1))
    beam.Parent=base
    table.insert(beams,{beam=beam,i=i,w=b[1]=='Glow' and B.glow or B.core})
   end
  end
 end
 local head=part(rec.holder,'MeteorHead',Vector3.one*MV.HEAD,rec.hot,Enum.Material.Neon,Enum.PartType.Ball)
 local aura=part(rec.holder,'MeteorAura',Vector3.one*MV.HEAD*2,rec.color,Enum.Material.Neon,Enum.PartType.Ball);aura.Transparency=.72
 local light=Instance.new('PointLight');light.Color=rec.hot;light.Range=70;light.Brightness=0;light.Shadows=false;light.Parent=head
 local fire=emitter(head,{texture=MV.FIRE,light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,5,1,.8),tr=nseq(0,.1,1,1),
  life={.3,.6},speed={2,6},drag=2,z=1})
 local smoke=emitter(head,{texture=MV.SMOKE,color=ColorSequence.new(Color3.fromRGB(90,80,76)),size=nseq(0,2.6,1,9),tr=nseq(0,.55,1,1),
  life={1.4,2.6},speed={1,3},drag=1.5,rot=40,influence=1})
 -- Sparks and embers it sheds: left where it was, so they trail behind it.
 -- Sparks are quick and fine; embers glow longer and drift.
 local sparks=emitter(head,{light=1,color=ColorSequence.new(MV.WHITE,rec.color),size=nseq(0,.45,1,0),life={.7,1.4},speed={3,12},drag=1.2,
  accel=Vector3.new(0,-12,0),spread=Vector2.new(180,180),z=2})
 local embers=emitter(head,{light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,.75,.6,.5,1,0),tr=nseq(0,0,.7,.2,1,1),life={1.6,2.8},
  speed={.5,3},drag=.8,accel=Vector3.new(0,2.5,0),spread=Vector2.new(180,180),rot=60,z=1})
 rec.fallen={base=base,atts=atts,beams=beams,head=head,aura=aura,light=light,fire=fire,smoke=smoke,sparks=sparks,embers=embers}
 return rec.fallen
end
-- The long faint trail: TRAIL.pieces beams along the path flown so far,
-- each end drawn on its own line of sight (short pieces, so the drawing
-- stays true even where the path passes close overhead).
function MV:trailParts(rec)
 if rec.trail then return rec.trail end
 local T=MV.TRAIL
 local base=part(rec.holder,'MeteorTrail',Vector3.one*.1,rec.color);base.Transparency=1;base.Position=Vector3.zero
 local atts,beams={},{}
 for i=0,T.pieces do
  local a=Instance.new('Attachment');a.Name='T'..i;a.Parent=base
  atts[i]=a
  if i>0 then
   local beam=Instance.new('Beam');beam.Attachment0=atts[i-1];beam.Attachment1=a;beam.FaceCamera=true;beam.Segments=2
   beam.Color=ColorSequence.new(rec.color:Lerp(MV.WHITE,.35),rec.color:Lerp(MV.WHITE,.55));beam.LightEmission=.7;beam.LightInfluence=0;beam.Brightness=1.4
   beam.Parent=base
   beams[i]=beam
  end
 end
 rec.trail={base=base,atts=atts,beams=beams}
 return rec.trail
end
-- The trail from the star to `s`, at `k` of its strength (it fades after the landing).
function MV:trailStep(rec,s,cam,k)
 local T=MV.TRAIL
 local tr=self:trailParts(rec)
 local scale={}
 for i=0,T.pieces do
  local at,sc=self:far(cam,self:pathAt(rec,s*i/T.pieces))
  tr.atts[i].WorldPosition=at;scale[i]=sc
 end
 for i=1,T.pieces do
  local b=tr.beams[i]
  local w0=T.width*(.35+.65*(i-1)/T.pieces)
  b.Width0=w0*scale[i-1];b.Width1=T.width*(.35+.65*i/T.pieces)*scale[i]
  local alpha=1-(1-(.88-.46*i/T.pieces))*k
  b.Transparency=NumberSequence.new(math.clamp(alpha,0,1))
 end
end
function MV:fly(rec,u,cam,now,age)
 local M=self.M
 local F=self:fallParts(rec)
 u=math.clamp(u,0,1)
 if not rec.moving then rec.moving=true;self:sound('meteor_fall',nil,{level=.22,pitch=.42}) end
 local s=M.flown(u)
 local head=self:pathAt(rec,s)
 local hN,hs=self:far(cam,head)
 -- The long beam, along the curve from its end to the head (each point
 -- drawn on its own line of sight), thinning toward its end.
 local B=MV.BEAM
 local back=math.max(0,math.min(M.flown(u-MV.TAIL/M.FALL),s-MV.TAIL_STUDS/M.SKY))
 local scale={}
 for i=0,B.pieces do
  local at,sc
  if i==B.pieces then at,sc=hN,hs else at,sc=self:far(cam,self:pathAt(rec,back+(s-back)*i/B.pieces)) end
  F.atts[i].WorldPosition=at;scale[i]=sc
 end
 for _,b in ipairs(F.beams) do
  local f0,f1=(b.i-1)/B.pieces,b.i/B.pieces
  b.beam.Width0=b.w*(.06+.94*f0^1.4)*scale[b.i-1];b.beam.Width1=b.w*(.06+.94*f1^1.4)*scale[b.i]
 end
 F.head.Size=Vector3.one*MV.HEAD*hs;F.head.Position=hN
 -- (The aura breathes a little.)
 F.aura.Size=Vector3.one*MV.HEAD*hs*(2+.18*math.sin(now*11+rec.seed));F.aura.Position=hN
 local real=hs>=.999
 F.fire.Enabled=real;F.fire.Rate=real and 160 or 0
 F.smoke.Enabled=real;F.smoke.Rate=real and 44 or 0
 -- (Sparks and embers from about a thousand studs off, their size drawn
 -- down with the head's while it is drawn near.)
 local shed=hs>=.33 and not self:reduced()
 local k=math.floor(math.min(1,hs)*10+.5)/10
 if F.shedK~=k then F.shedK=k;F.sparks.Size=nseq(0,.45*k,1,0);F.embers.Size=nseq(0,.75*k,.6,.5*k,1,0) end
 F.sparks.Enabled=shed;F.sparks.Rate=shed and 70 or 0
 F.embers.Enabled=shed;F.embers.Rate=shed and 36 or 0
 F.light.Brightness=real and 8 or 0
 self:trailStep(rec,s,cam,smooth(u/.15))
 -- The star rides the head (a little toward you, so the ball never hides
 -- it), its twinkle steadying as it gets going, growing as it nears you.
 local st=self:starGui(rec)
 local eye=cam.CFrame.Position
 st.anchor.Position=hN+(eye-hN).Unit*math.min(2.5*hs,(eye-hN).Magnitude*.5)
 local d=(head-eye).Magnitude
 local grow=math.clamp((1100/math.max(d,1))^.5,1,3.4)
 -- (From exactly where the glint left off: MV:glint's size at its end.)
 local steady=smooth(u/.25)
 local w=math.noise(now*9,rec.seed)
 local flick=(1-steady)*(rec.flick or 1)+steady*(.9+.1*w)
 local px=MV.STAR_PX*grow*(1+.3*flick)
 st.bb.Size=UDim2.fromOffset(px,px)
 st.img.ImageTransparency=(1-steady)*(rec.glintImg or 0)
 st.glow.ImageTransparency=(1-steady)*(rec.glintGlow or .2)+steady*.2
 st.img.Rotation=age*8
 st.bb.Enabled=true
 if not rec.whoosh and M.FALL*(1-u)<1.8 then rec.whoosh=true;self:sound('meteor_fall',rec.target,{level=1,pitch=.9}) end
end

------------------------------------------------------------------ the impact
function MV:land(rec,age,cam,now)
 rec.landed=true
 if rec.star then rec.star.anchor:Destroy();rec.star=nil end
 if rec.fallen then
  local F=rec.fallen;rec.fallen=nil
  F.fire.Enabled=false;F.smoke.Enabled=false;F.sparks.Enabled=false;F.embers.Enabled=false
  F.base:Destroy();F.light:Destroy();F.head.Transparency=1;F.aura:Destroy()
  Debris:AddItem(F.head,2.5)
 end
 local late=age>2
 local at=rec.target
 rec.rest=at
 if not late then self:impact(rec,at,cam) end
 if not self:mine(rec) then self:meteorite(rec) end
 local rockUntil=self:until_(rec,'RockUntil')
 if workspace:GetServerTimeNow()<rockUntil then self:shardsMake(rec) end
 if rec.k.effect~='crater' and not rec.f:GetAttribute('FallAt') then self:raise(rec) end
 self:markerMake(rec)
end
function MV:impact(rec,at,cam)
 local reduced=self:reduced()
 local many=reduced and .4 or 1
 local h=rec.holder
 local up=Vector3.yAxis
 -- The way it was going (it came in low, at an angle, along its curve):
 -- what it throws goes on that way.
 local dir=self:pathDir(rec,1)
 local fwd=Vector3.new(dir.X,0,dir.Z)
 fwd=fwd.Magnitude>1e-3 and fwd.Unit or Vector3.xAxis
 local side=Vector3.new(-fwd.Z,0,fwd.X)
 -- Two flash balls, the white-hot one quick, its colour slower and wider.
 for i,b in ipairs({{rec.hot,4,26,.35},{rec.color,6,34,.7}}) do
  local ball=part(h,'MeteorFlash'..i,Vector3.one*b[2],b[1],Enum.Material.Neon,Enum.PartType.Ball)
  ball.Position=at+up*2;ball.Transparency=i==1 and 0 or .25
  fade(ball,{Size=Vector3.one*b[3],Transparency=1},b[4])
  Debris:AddItem(ball,b[4]+.1)
 end
 local lamp=part(h,'MeteorLight',Vector3.one*.2,rec.hot);lamp.Transparency=1;lamp.Position=at+up*4
 local light=Instance.new('PointLight');light.Color=rec.hot;light.Range=70;light.Brightness=14;light.Shadows=false;light.Parent=lamp
 fade(light,{Brightness=0,Range=30},1.4)
 Debris:AddItem(lamp,1.5)
 -- Shock rings on the ground: a hot one quick, a dust-coloured one slow.
 local flat=CFrame.Angles(0,0,math.pi/2)
 for i,r in ipairs({{rec.hot,Enum.Material.Neon,72,.7,.15},{Color3.fromRGB(196,184,170),Enum.Material.SmoothPlastic,52,1.3,.35}}) do
  local ring=part(h,'MeteorRing'..i,Vector3.new(.25,4,4),r[1],r[2],Enum.PartType.Cylinder)
  ring.CFrame=CFrame.new(at+up*(.3+i*.1))*flat;ring.Transparency=r[5]
  fade(ring,{Size=Vector3.new(.25,r[3],r[3]),Transparency=1},r[4])
  Debris:AddItem(ring,r[4]+.1)
 end
 -- The burst: one anchor, many layers.
 local burst=part(h,'MeteorBurst',Vector3.one*.2,rec.hot);burst.Transparency=1;burst.Position=at+up*1.5
 Debris:AddItem(burst,7)
 local sparks=emitter(burst,{light=1,color=ColorSequence.new(MV.WHITE,rec.hot),size=nseq(0,.45,1,0),life={.6,1.4},speed={40,95},drag=2,accel=Vector3.new(0,-46,0),spread=Vector2.new(80,80),z=2})
 sparks:Emit(math.floor(60*many))
 local ahead=Instance.new('Attachment');ahead.CFrame=CFrame.lookAt(Vector3.zero,fwd+up*.45);ahead.Parent=burst
 local spray=emitter(ahead,{light=1,color=ColorSequence.new(MV.WHITE,rec.hot),size=nseq(0,.5,1,0),life={.6,1.3},speed={55,120},drag=2,accel=Vector3.new(0,-46,0),
  spread=Vector2.new(28,22),dir=Enum.NormalId.Front,z=2})
 spray:Emit(math.floor(90*many))
 -- A scorched streak where it skidded in.
 local y=self:ground(at) or at.Y
 local scorch=part(h,'MeteorScorch',Vector3.new(4.2,.12,16),MV.CHARCOAL:Lerp(rec.deep,.25),Enum.Material.SmoothPlastic)
 scorch.CFrame=CFrame.lookAt(Vector3.new(at.X,y+.07,at.Z)-fwd*7,Vector3.new(at.X,y+.07,at.Z)+fwd);scorch.Transparency=.25
 local glowLine=part(h,'MeteorScorchGlow',Vector3.new(1.2,.14,13),rec.hot,Enum.Material.Neon)
 glowLine.CFrame=scorch.CFrame*CFrame.new(0,.02,.8);glowLine.Transparency=.1
 fade(glowLine,{Transparency=1},3.5)
 Debris:AddItem(glowLine,3.6)
 task.delay(18,function() if scorch.Parent then fade(scorch,{Transparency=1},6);Debris:AddItem(scorch,6.1) end end)
 local fire=emitter(burst,{texture=MV.FIRE,light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,4,1,9),tr=nseq(0,.15,1,1),life={.35,.8},speed={8,20},drag=3,rot=90,z=1})
 fire:Emit(math.floor(40*many))
 local embers=emitter(burst,{light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,.3,1,.05),life={1.6,3.2},speed={4,12},drag=.6,
  accel=Vector3.new(0,5,0),spread=Vector2.new(60,60),rot=200,shape=Enum.ParticleEmitterShape.Sphere})
 embers.Rate=reduced and 10 or 30;embers.Enabled=true
 task.delay(4,function() embers.Enabled=false end)
 local smoke=emitter(burst,{texture=MV.SMOKE,color=ColorSequence.new(Color3.fromRGB(88,80,78),Color3.fromRGB(150,142,136)),size=nseq(0,4,1,13),tr=nseq(0,.45,1,1),
  life={3,5},speed={6,11},drag=.4,accel=Vector3.new(0,2,0),spread=Vector2.new(14,14),rot=30,influence=1})
 smoke.Rate=reduced and 5 or 14;smoke.Enabled=true
 task.delay(3.2,function() smoke.Enabled=false end)
 -- A ring of dust thrown out low in every direction.
 local jets=reduced and 6 or 12
 for i=1,jets do
  local a=i/jets*math.pi*2
  local dir=Vector3.new(math.cos(a),.12,math.sin(a))
  local ahead=.5+.5*dir.Unit:Dot(fwd) -- more and farther the way it was going
  local att=Instance.new('Attachment');att.CFrame=CFrame.lookAt(Vector3.zero,dir);att.Parent=burst
  local dust=emitter(att,{texture=MV.SMOKE,color=ColorSequence.new(Color3.fromRGB(176,164,150)),size=nseq(0,2.5,1,8),tr=nseq(0,.35,1,1),
   life={1.2,2},speed={20+30*ahead,36+46*ahead},drag=3.2,spread=Vector2.new(22,6),dir=Enum.NormalId.Front,rot=40,influence=1})
  dust:Emit(3+math.floor(7*ahead))
 end
 -- Burning rocks thrown out on arcs, each with a fiery trail.
 for _=1,math.floor(14*many) do
  local size=self.random:NextNumber(.5,1.3)
  local rock=part(h,'MeteorBit',Vector3.new(size,size*.8,size*1.1),MV.CHARCOAL:Lerp(rec.hot,.35),Enum.Material.Basalt)
  rock.Position=at+up*1.5
  local t0=Instance.new('Attachment');t0.Position=Vector3.new(0,.25,0);t0.Parent=rock
  local t1=Instance.new('Attachment');t1.Position=Vector3.new(0,-.25,0);t1.Parent=rock
  local trail=Instance.new('Trail');trail.Attachment0=t0;trail.Attachment1=t1;trail.Lifetime=.35;trail.LightEmission=1
  trail.Color=ColorSequence.new(rec.hot,rec.color);trail.Transparency=nseq(0,.1,1,1);trail.WidthScale=nseq(0,1,1,.2);trail.Parent=rock
  local r=self.random
  local out=fwd*r:NextNumber(10,44)+side*r:NextNumber(-16,16)
  table.insert(self.bits,{part=rock,vel=out+Vector3.yAxis*r:NextNumber(22,44),age=0,life=r:NextNumber(1.2,2),
   spin=CFrame.fromAxisAngle(self.random:NextUnitVector(),self.random:NextNumber(6,14))})
 end
 -- Your screen: a flash of its colour and a blur, by how near you are.
 local d=(cam.CFrame.Position-at).Magnitude
 local w=math.clamp(1-(d-30)/260,0,1)
 if w>.02 and not self:flashOff() then
  local cc=Instance.new('ColorCorrectionEffect');cc.Name='MeteorFlash'
  cc.Brightness=.32*w;cc.Contrast=.12*w;cc.TintColor=MV.WHITE:Lerp(rec.hot,.35*w);cc.Parent=cam
  fade(cc,{Brightness=0,Contrast=0,TintColor=MV.WHITE},.7)
  Debris:AddItem(cc,.8)
  local blur=Instance.new('BlurEffect');blur.Name='MeteorBlur';blur.Size=20*w;blur.Parent=cam
  fade(blur,{Size=0},.55)
  Debris:AddItem(blur,.65)
 end
 if self.ctx.beat then pcall(self.ctx.beat,'Meteor',at,workspace:GetServerTimeNow(),1) end
 self:sound('meteor_boom',at,{level=1})
 self:sound('stone_land',at,{level=1.2,pitch=.55})
 if rec.k.effect=='float' then self:sound('crystal_electric',at,{level=1,pitch=.8})
 elseif rec.k.effect=='orbit' then self:sound('wx_dome_zap',at,{level=.8,pitch=.7}) end
end
-- Burning rocks: hand-flown arcs, shrinking away as they come down.
function MV:stepBits(dt)
 for i=#self.bits,1,-1 do
  local b=self.bits[i]
  b.age+=dt
  if b.age>=b.life or not b.part.Parent then
   if b.part.Parent then b.part:Destroy() end
   table.remove(self.bits,i)
  else
   b.vel+=Vector3.new(0,-70,0)*dt
   local cf=b.part.CFrame
   local rot=cf.Rotation:Lerp(cf.Rotation*b.spin,dt)
   b.part.CFrame=CFrame.new(cf.Position+b.vel*dt)*rot
   local k=b.age/b.life
   if k>.6 then b.part.Transparency=(k-.6)/.4 end
  end
 end
end

------------------------------------------------------------------ the meteorite
function MV:meteorite(rec)
 local h=rec.holder
 local model=Instance.new('Model');model.Name='Meteorite'
 local stone=MV.CHARCOAL:Lerp(rec.deep,.3)
 local core=part(model,'Core',Vector3.one*3.2,stone,Enum.Material.Basalt,Enum.PartType.Ball)
 local r=self.random
 for i=1,5 do
  local s=r:NextNumber(1.1,1.9)
  local lump=part(model,'Lump'..i,Vector3.new(s,s*r:NextNumber(.7,1),s*r:NextNumber(.8,1.2)),stone,Enum.Material.Basalt,i%2==0 and Enum.PartType.Ball or nil)
  lump.CFrame=CFrame.new(r:NextUnitVector()*.85)*CFrame.Angles(r:NextNumber(0,6),r:NextNumber(0,6),r:NextNumber(0,6))
 end
 local cracks={}
 for i=1,7 do
  local crack=part(model,'Crack'..i,Vector3.new(.14,.14,r:NextNumber(.9,1.8)),rec.color,Enum.Material.Neon)
  local dir=r:NextUnitVector()
  crack.CFrame=CFrame.lookAt(dir*1.25,dir*1.25+dir:Cross(r:NextUnitVector()))
  table.insert(cracks,crack)
 end
 model.PrimaryPart=core
 rec.offsets={}
 for _,p in ipairs(model:GetChildren()) do if p:IsA('BasePart') then rec.offsets[p]=p.CFrame end end
 local glow=Instance.new('BillboardGui');glow.Name='Glow';glow.Size=UDim2.fromScale(12,12);glow.LightInfluence=0;glow.Adornee=core;glow.MaxDistance=300
 local dot=Instance.new('ImageLabel');dot.BackgroundTransparency=1;dot.Size=UDim2.fromScale(1,1);dot.Image=MV.GLOW;dot.ImageColor3=rec.color;dot.ImageTransparency=.55;dot.Parent=glow
 glow.Parent=core
 local light=Instance.new('PointLight');light.Color=rec.color;light.Range=16;light.Brightness=2.5;light.Shadows=false;light.Parent=core
 local embers=emitter(core,{light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,.22,1,0),life={1.2,2.4},speed={1,3},accel=Vector3.new(0,3,0),spread=Vector2.new(40,40),
  shape=Enum.ParticleEmitterShape.Sphere})
 embers.Rate=self:reduced() and 2 or 6;embers.Enabled=true
 -- (owner, Dec 7: "more particles coming from the center of the metteorite
 -- to signify there is somethign there"): a fountain of its colour.
 local fountain=emitter(core,{light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,.5,.6,.35,1,0),tr=nseq(0,0,.7,.1,1,1),
  life={1.4,2.4},speed={10,18},drag=.5,accel=Vector3.new(0,-3,0),spread=Vector2.new(12,12),rot=90,z=1})
 fountain.Rate=self:reduced() and 10 or 30;fountain.Enabled=true
 local rise=emitter(core,{texture=MV.GLOW,light=1,color=ColorSequence.new(rec.color),size=nseq(0,1.6,1,.4),tr=nseq(0,.55,1,1),
  life={1,1.8},speed={5,9},drag=.3,spread=Vector2.new(6,6)})
 rise.Rate=self:reduced() and 3 or 7;rise.Enabled=true
 local plume=emitter(core,{texture=MV.SMOKE,color=ColorSequence.new(Color3.fromRGB(110,102,100),Color3.fromRGB(170,164,160)),size=nseq(0,1.6,1,6),tr=nseq(0,.55,1,1),
  life={3.5,5},speed={4,7},drag=.3,accel=Vector3.new(0,1.5,0),spread=Vector2.new(8,8),rot=25,influence=1})
 plume.Rate=self:reduced() and 1.5 or 4;plume.Enabled=true
 model.Parent=h
 rec.model=model;rec.cracks=cracks;rec.mlight=light;rec.mdot=dot;rec.restAt=0;rec.settle=0
 self:placeMeteorite(rec)
end
function MV:placeMeteorite(rec,bob,turn)
 if not rec.model or not rec.model.Parent then return end
 local spin=CFrame.Angles(0,rec.seed+(turn or 0),0)
 local base=CFrame.new(rec.rest+Vector3.yAxis*(1.2+(bob or 0)))*spin
 local parts,frames={},{}
 for p,off in pairs(rec.offsets) do table.insert(parts,p);table.insert(frames,base*off) end
 workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end

------------------------------------------------------------------ meteor rock
-- Glowing shards stuck in the rock round it (Meteors.ROCK): each drops and
-- fades once the rock under it is dug, and all go when it stops being
-- meteor rock.
function MV:shardsMake(rec)
 local M=self.M;local r=self.random
 local n=self:reduced() and 8 or 16
 for i=1,n do
  local a=r:NextNumber(0,math.pi*2)
  local d=math.sqrt(r:NextNumber(((M.CRATER+1.5)/M.ROCK)^2,1))*(M.ROCK-1)
  local at=rec.target+Vector3.new(math.cos(a)*d,0,math.sin(a)*d)
  local y=self:ground(at) or rec.target.Y
  local len=r:NextNumber(1.2,2.6)
  local shard=part(rec.holder,'MeteorShard',Vector3.new(r:NextNumber(.35,.6),len,r:NextNumber(.35,.6)),rec.color:Lerp(rec.hot,r:NextNumber(0,.35)),Enum.Material.Neon)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  local cf=CFrame.new(Vector3.new(at.X,y+len*.3,at.Z))*CFrame.fromAxisAngle(out:Cross(Vector3.yAxis).Unit,-r:NextNumber(.25,.6))*CFrame.Angles(0,r:NextNumber(0,6),0)
  shard.CFrame=cf;shard.Transparency=1
  fade(shard,{Transparency=.15},.4+i*.03)
  if i%4==0 then local l=Instance.new('PointLight');l.Color=rec.color;l.Range=7;l.Brightness=1.2;l.Shadows=false;l.Parent=shard end
  table.insert(rec.shards,{part=shard,y=y,at=at,checkAt=os.clock()+1+r:NextNumber(0,.5),phase=r:NextNumber(0,6)})
 end
end
function MV:shardsStep(rec,t,now)
 local gone=t>=self:until_(rec,'RockUntil')
 local field=self.ctx.field
 for i=#rec.shards,1,-1 do
  local s=rec.shards[i]
  if gone or not s.part.Parent then
   if s.part.Parent then fade(s.part,{Transparency=1,Size=s.part.Size*.3},.6);Debris:AddItem(s.part,.7) end
   table.remove(rec.shards,i)
  else
   if not self:reduced() then s.part.Transparency=.12+.18*(.5+.5*math.sin(now*2.2+s.phase)) end
   if now>=s.checkAt then
    s.checkAt=now+.5
    local y=field and field.surfaceY and field:surfaceY(s.at)
    if y and y<s.y-.7 then
     local p=s.part
     fade(p,{CFrame=p.CFrame-Vector3.yAxis*(s.y-y),Transparency=1},.6,Enum.EasingStyle.Quad)
     Debris:AddItem(p,.7)
     table.remove(rec.shards,i)
    end
   end
  end
 end
end

------------------------------------------------------------------ held rock
-- A Nebula's or Comet's crater rock, as chunks: the ground disc it was,
-- split into Voronoi cells (DigCube.voronoiSplit), each a slab of the
-- ground's own colour with a glowing heart under it.
function MV:raise(rec)
 local M=self.M;local D=self.ctx.dig;local r=self.random
 if not D then return end
 local at=rec.target
 local R=M.CRATER*.95
 local float=rec.k.effect=='float'
 local n=float and 18 or 13
 if self:reduced() then n=math.floor(n*.6) end
 local poly={}
 for i=1,16 do local a=i/16*math.pi*2;table.insert(poly,{at.X+math.cos(a)*R,at.Z+math.sin(a)*R}) end
 local cells=D.voronoiSplit(poly,n,function() return r:NextNumber() end)
 local mat,variant=Enum.Material.Slate,''
 if D.rockLook then local ok,m,v=pcall(D.rockLook);if ok and m then mat,variant=m,v or '' end end
 local tilt=CFrame.Angles(r:NextNumber(.25,.45),r:NextNumber(0,6),0)
 for _,cell in ipairs(cells) do
  local mx,mz=0,0
  for _,v in ipairs(cell) do mx+=v[1];mz+=v[2] end
  mx/=#cell;mz/=#cell
  -- (The cell under the meteorite stays open: it hangs there, MV:after.)
  if (mx-at.X)^2+(mz-at.Z)^2<MV.GAP^2 then continue end
  local small={}
  for _,v in ipairs(cell) do table.insert(small,{mx+(v[1]-mx)*.88,mz+(v[2]-mz)*.88}) end
  local h=r:NextNumber(1.2,2.2)
  local y1=at.Y;local y0=y1-h
  local mid=Vector3.new(mx,(y0+y1)*.5,mz)
  local base=CFrame.new(mid)
  local gr,gg,gb=D.groundAt(mx,mz)
  local color=Color3.fromRGB(gr,gg,gb):Lerp(rec.deep,.22)
  local parts={}
  for _,w in ipairs(D.polyWedges(small,y0,y1)) do
   local p=wedge(rec.holder,Vector3.new(w.size[1],w.size[2],w.size[3]),color,mat,variant)
   local frame=CFrame.fromMatrix(Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   table.insert(parts,{part=p,size=p.Size,rel=base:Inverse()*frame,frame=frame})
  end
  if #parts>0 then
   local heart=part(rec.holder,'MeteorHeart',Vector3.new(.9,.3,.9),rec.hot,Enum.Material.Neon)
   local a0=Instance.new('Attachment');a0.Name='Arc';a0.Parent=heart
   local c={parts=parts,base=base,pos=mid,home=mid,rot=CFrame.new(),heart=heart,heartRel=CFrame.new(0,-h*.5,0),arc=a0,h=h,
    vel=float and Vector3.new((mx-at.X)*r:NextNumber(1.6,3)+r:NextNumber(-6,6),r:NextNumber(12,36),(mz-at.Z)*r:NextNumber(1.6,3)+r:NextNumber(-6,6))
     or Vector3.new((mx-at.X)*r:NextNumber(.4,1.1),r:NextNumber(20,34),(mz-at.Z)*r:NextNumber(.4,1.1)),
    axis=r:NextUnitVector(),spin=r:NextNumber(2,5),drift=r:NextNumber(.2,.5),phase=r:NextNumber(0,6),freq=r:NextNumber(.6,1.1),born=os.clock()}
   if not float then
    -- (Its place in the ring: the angle it lies at, a radius and a height.)
    c.angle=math.atan2(mz-at.Z,mx-at.X);c.radius=r:NextNumber(6.5,10.5);c.height=r:NextNumber(5,8.5);c.from=mid
    local t0=Instance.new('Attachment');t0.Position=Vector3.new(0,.15,0);t0.Parent=heart
    local t1=Instance.new('Attachment');t1.Position=Vector3.new(0,-.15,0);t1.Parent=heart
    local trail=Instance.new('Trail');trail.Attachment0=t0;trail.Attachment1=t1;trail.Lifetime=.6;trail.LightEmission=1;trail.FaceCamera=true
    trail.Color=ColorSequence.new(rec.hot,rec.color);trail.Transparency=nseq(0,.2,1,1);trail.WidthScale=nseq(0,1,1,0);trail.Parent=heart
    heart.Size=Vector3.new(1.1,1.1,1.1);heart.Shape=Enum.PartType.Ball
   end
   if float and #rec.chunks%3==0 then local l=Instance.new('PointLight');l.Color=rec.color;l.Range=9;l.Brightness=1.6;l.Shadows=false;l.Parent=heart end
   table.insert(rec.chunks,c)
  end
 end
 rec.tilt=tilt
 -- The air round them.
 local air=part(rec.holder,'MeteorAir',float and Vector3.new(R*4.4,16,R*4.4) or Vector3.new(R*2.4,12,R*2.4),rec.color);air.Transparency=1;air.Position=at+Vector3.yAxis*(float and 11 or 9)
 if float then
  local motes=emitter(air,{light=1,color=ColorSequence.new(MV.WHITE,rec.color),size=nseq(0,.2,.5,.4,1,0),life={1.4,3},speed={.3,1.2},drag=.5,
   shape=Enum.ParticleEmitterShape.Box,rot=60})
  motes.Rate=self:reduced() and 10 or 40;motes.Enabled=true
  rec.arcs={}
  for i=1,(self:reduced() and 2 or 5) do
   local beam=Instance.new('Beam');beam.Name='Sizzle'..i;beam.FaceCamera=true;beam.Segments=14;beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=2.2
   beam.Color=ColorSequence.new(MV.WHITE,rec.color);beam.Enabled=false;beam.Parent=air
   table.insert(rec.arcs,{beam=beam,nextAt=os.clock()+i*.35})
  end
 else
  local swirl=emitter(air,{light=1,color=ColorSequence.new(rec.hot,rec.color),size=nseq(0,.5,.5,.9,1,0),tr=nseq(0,.3,1,1),life={2,3.5},speed={1,3},
   accel=Vector3.new(0,4,0),spread=Vector2.new(30,30),rot=180,shape=Enum.ParticleEmitterShape.Cylinder})
  swirl.Rate=self:reduced() and 6 or 20;swirl.Enabled=true
  local glow=Instance.new('PointLight');glow.Color=rec.color;glow.Range=26;glow.Brightness=2;glow.Shadows=false;glow.Parent=air
 end
 rec.air=air
 self:placeChunks(rec,os.clock())
end
function MV:placeChunks(rec,now)
 local parts,frames={},{}
 for _,c in ipairs(rec.chunks) do
  if not c.adopted then
   local bob=c.down and Vector3.zero or Vector3.yAxis*(math.sin(now*c.freq+c.phase)*c.drift*math.clamp((now-c.born-1)/1.5,0,1))
   c.base=CFrame.new(c.pos+bob)*c.rot
   for _,q in ipairs(c.parts) do table.insert(parts,q.part);table.insert(frames,c.base*q.rel) end
   if c.heart and c.heart.Parent then table.insert(parts,c.heart);table.insert(frames,c.base*c.heartRel) end
  end
 end
 if #parts>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end
-- Hanging: a Comet's chunks fly up and slow to a stop in zero gravity,
-- turning ever slower, bobbing; a Nebula's rise into their ring and turn
-- round the meteorite.
function MV:hold(rec,dt,now)
 local at=rec.target
 local float=rec.k.effect=='float'
 for _,c in ipairs(rec.chunks) do
  if float then
   c.pos+=c.vel*dt
   c.vel*=math.exp(-2.4*dt)
  else
   local age=now-c.born
   c.angle+=dt*.55
   local ring=rec.tilt*Vector3.new(math.cos(c.angle)*c.radius,0,math.sin(c.angle)*c.radius)
   local goal=at+Vector3.yAxis*c.height+ring
   c.pos=c.from:Lerp(goal,smooth(age/1.8))+Vector3.yAxis*(math.sin(math.clamp(age/1.8,0,1)*math.pi)*4)
  end
  c.spin+=(.3-c.spin)*(1-math.exp(-1.1*dt))
  c.rot=c.rot*CFrame.fromAxisAngle(c.axis,c.spin*dt)
 end
 self:placeChunks(rec,now)
 -- A Comet's arcs (owner, Dec 7: "less agressive and smaller adn change
 -- less frequently"): each joins two chunks near each other for a second
 -- or two, thin, its curve swaying slowly and its light breathing.
 if rec.arcs then
  local r=self.random
  for _,a in ipairs(rec.arcs) do
   if now>=a.nextAt and #rec.chunks>1 then
    a.nextAt=now+r:NextNumber(1,2.2)
    a.c0,a.c1=r:NextNumber(-1.6,1.6),r:NextNumber(-1.6,1.6);a.w=r:NextNumber(1.5,3);a.ph=r:NextNumber(0,6)
    a.width=r:NextNumber(.07,.16)
    local c1=rec.chunks[r:NextInteger(1,#rec.chunks)]
    local best,bd=nil,math.huge
    for _=1,6 do
     local c2=rec.chunks[r:NextInteger(1,#rec.chunks)]
     if c2~=c1 then local d=(c2.pos-c1.pos).Magnitude;if d<bd and d>2 then best,bd=c2,d end end
    end
    if best and bd<14 then
     a.beam.Attachment0=c1.arc;a.beam.Attachment1=best.arc;a.beam.Enabled=true
     if r:NextNumber()<.15 then self:sound('crystal_electric',c1.pos,{level=.22,pitch=r:NextNumber(1.2,1.5)}) end
    else a.beam.Enabled=false end
   end
   if a.beam.Enabled then
    local sway=math.sin(now*a.w+a.ph)
    a.beam.CurveSize0=a.c0+.5*sway;a.beam.CurveSize1=a.c1-.5*sway
    a.beam.Width0=a.width;a.beam.Width1=a.width*.8
    local tr=.3+.2*math.noise(now*3,a.ph)
    a.beam.Transparency=nseq(0,tr,.5,math.min(1,tr+.15),1,tr)
   end
  end
  self:loop('meteor'..rec.id,'meteor_sizzle',at+Vector3.yAxis*8,.8,1)
 else
  self:loop('meteor'..rec.id,'meteor_hiss',at+Vector3.yAxis*6,.7,1)
 end
end
-- They come down (FallAt): to the piles the server makes for whoever is
-- near (the same slots as Server scene.meteorFall), a Comet's dropping
-- like stones, a Nebula's flung out on arcs; then they lie there until
-- their pile takes them (MV:pile).
function MV:slots(rec)
 local M=self.M
 local sharers=rec.f:GetAttribute('Sharers')
 local n=0
 if type(sharers)=='string' then for _ in string.gmatch(sharers,'[^,]+') do n+=1 end end
 local out={}
 local slots=n*M.PILES
 local s=0
 for _=1,n do
  for j=1,M.PILES do
   s+=1
   local a=s/slots*math.pi*2+rec.kind
   local d=M.CRATER*(.3+.5*(j-1)/math.max(1,M.PILES-1))
   table.insert(out,rec.target+Vector3.new(math.cos(a)*d,0,math.sin(a)*d))
  end
 end
 return out
end
function MV:drop(rec,now)
 local M=self.M
 rec.dropping=true
 self:stopLoop('meteor'..rec.id)
 if rec.arcs then for _,a in ipairs(rec.arcs) do a.beam.Enabled=false end end
 if rec.air then
  for _,e in ipairs(rec.air:GetChildren()) do if e:IsA('ParticleEmitter') then e.Enabled=false end end
  Debris:AddItem(rec.air,4);rec.air=nil
 end
 local slots=self:slots(rec)
 local per=#slots>0 and math.ceil(#rec.chunks/#slots) or 0
 local used={}
 local r=self.random
 for _,c in ipairs(rec.chunks) do
  -- (owner, Dec 7: "when ... they go back, they should fill the ground,
  -- tehse segments"): back into the cell it was broken out of, the way it
  -- lay, its top a touch under the ground round it.
  local home=c.home or c.pos
  local land=Vector3.new(home.X,rec.target.Y-c.h*.5-MV.SINK,home.Z)
  if #slots>0 then
   local best,bd=nil,math.huge
   for i,p in ipairs(slots) do
    if (used[i] or 0)<per then local d=(p-home).Magnitude;if d<bd then best,bd=i,d end end
   end
   if best then used[best]=(used[best] or 0)+1;c.slot=best end
  end
  c.fallFrom=c.pos;c.fallRot=c.rot;c.landAt=land;c.dropAt=now;c.dropFor=M.DROP*r:NextNumber(.8,1.15)
 end
 self:sound('stone_land',rec.target,{level=1,pitch=.7})
end
function MV:falling(rec,dt,now)
 local M=self.M
 local float=rec.k.effect=='float'
 local done=true
 for _,c in ipairs(rec.chunks) do
  if not c.down and c.fallFrom then
   local u=math.clamp((now-c.dropAt)/(c.dropFor or M.DROP),0,1)
   local e=float and u*u or smooth(u)
   local goal=c.landAt
   c.pos=c.fallFrom:Lerp(goal,e)+Vector3.yAxis*((float and 1.5 or 6)*4*u*(1-u))
   c.rot=c.fallRot:Lerp(CFrame.new(),smooth(u))
   if u>=1 then
    c.down=true;c.downAt=now
    c.pos=goal;c.rot=CFrame.new()
    if c.heart then c.heart:Destroy();c.heart=nil end
    if self.random:NextNumber()<.3 then self:sound('stone_land',goal,{level=.6,pitch=self.random:NextNumber(.8,1.1)}) end
   else done=false end
  end
 end
 self:placeChunks(rec,now)
 for _,c in ipairs(rec.chunks) do
  if c.down and not c.adopted and c.adoptTo then self:handOver(c,c.adoptTo.view,c.adoptTo.entry) end
 end
 return done
end
-- A pile of a meteor's held rock reached this client (DigCubeView addDust,
-- Field.meteorPile): the chunks that fell to its slot are its pieces.
function MV:pile(view,p,entry)
 local id=p:GetAttribute('MeteorId');local slot=tonumber(p:GetAttribute('MeteorSlot'))
 for _,rec in pairs(self.recs) do
  if rec.id==id then
   for _,c in ipairs(rec.chunks) do
    if not c.adopted and (c.slot==slot or not slot) then
     if c.down then self:handOver(c,view,entry) else c.adoptTo={view=view,entry=entry} end
    end
   end
   return
  end
 end
end
function MV:handOver(c,view,entry)
 c.adopted=true;c.adoptTo=nil
 if c.heart then c.heart:Destroy();c.heart=nil end
 local parts={}
 for _,q in ipairs(c.parts) do q.part.CastShadow=true;table.insert(parts,{part=q.part,size=q.size,rel=q.rel}) end
 view:adoptPieces(entry,{{parts=parts,base=c.base}})
end

------------------------------------------------------------------ after it lands
function MV:after(rec,t,now,dt,cam)
 local f=rec.f;local M=self.M
 -- The crater gets carved a moment after the hit: the meteorite settles onto
 -- its floor. A held one (Nebula, Comet) hangs where the ground was, in the
 -- middle of its chunks, turning slowly, and stays there once they are back
 -- round it.
 if rec.model and rec.k.effect~='crater' and not rec.flying then
  local held=not f:GetAttribute('FallAt')
  rec.hang=(rec.hang or 0)+((held and 1 or 0)-(rec.hang or 0))*(1-math.exp(-2*dt))
  rec.rest=rec.target
  rec.turn=(rec.turn or 0)+rec.hang*dt*.4
  self:placeMeteorite(rec,rec.hang*(.5+.35*math.sin(now*1.3+rec.seed)),rec.turn)
 elseif rec.model and now>=rec.restAt and rec.settle<10 then
  rec.restAt=now+.35;rec.settle+=1
  local y=self:ground(rec.target)
  if y and math.abs(y-rec.rest.Y)>.05 then rec.rest=Vector3.new(rec.target.X,y,rec.target.Z);self:placeMeteorite(rec) end
 end
 local expires=self:until_(rec,'Expires')
 local taken=self:mine(rec)
 if rec.model and (t>=expires or (taken and not rec.flying)) then
  if taken and t<expires then self:flyIn(rec) else rec.model:Destroy();rec.model=nil end
 end
 if rec.model and rec.mlight and not rec.flying then
  local pulse=.5+.5*math.sin(now*2.4+rec.seed)
  rec.mlight.Brightness=1.8+1.4*pulse
  rec.mdot.ImageTransparency=.45-.17*pulse
 end
 self:shardsStep(rec,t,now)
 -- The rock round it changes colour (owner, Dec 8: "Acutally change the
 -- color fo the cells they hit, not just the debris"): DigCubeView
 -- Field:meteorRock, every half second from just after the hit while it
 -- is meteor rock, hot for the first two seconds, then faded.
 local field=self.ctx.field
 if field and field.meteorRock then
  local strikeAt=f:GetAttribute('StrikeAt') or t
  local alive=t<self:until_(rec,'RockUntil')
  if now>=(rec.coatAt or 0) and t>=strikeAt+.5 and (alive or rec.coated) then
   rec.coatAt=now+.5
   field:meteorRock(rec.id,rec.target,M.ROCK,rec.color,t<strikeAt+2 and rec.hot or nil,alive)
   rec.coated=alive;if alive then self.coats=true end
  end
 end
 -- The trail of the way it came fades out.
 if rec.trail then
  local k=1-smooth((t-(f:GetAttribute('StrikeAt') or t))/MV.TRAIL.linger)
  if k<=0 then rec.trail.base:Destroy();rec.trail=nil else self:trailStep(rec,1,cam,k) end
 end
 -- The held rock.
 if #rec.chunks>0 then
  local fallAt=f:GetAttribute('FallAt')
  if fallAt and t>=fallAt then
   if not rec.dropping then self:drop(rec,now-(t-fallAt)) end
   self:falling(rec,dt,now)
   -- Chunks nobody's pile took (no one near when they fell) crumble away.
   for i=#rec.chunks,1,-1 do
    local c=rec.chunks[i]
    if c.adopted then table.remove(rec.chunks,i)
    elseif c.down and now-c.downAt>8 then
     for _,q in ipairs(c.parts) do fade(q.part,{Transparency=1,Size=q.part.Size*.4},.8);Debris:AddItem(q.part,.9) end
     table.remove(rec.chunks,i)
    end
   end
  else
   self:hold(rec,dt,now)
  end
 end
 self:markerStep(rec,t,now,cam,taken)
end
function MV:flyIn(rec)
 rec.flying=true
 local model=rec.model;rec.model=nil
 local ch=self.player.Character
 local root=ch and ch:FindFirstChild('HumanoidRootPart')
 local from=model:GetPivot()
 local born=os.clock()
 local conn
 conn=RunService.RenderStepped:Connect(function()
  local u=math.clamp((os.clock()-born)/.45,0,1)
  if not model.Parent or u>=1 then
   conn:Disconnect()
   local at=model.Parent and model:GetPivot().Position or from.Position
   model:Destroy()
   local puff=part(rec.holder.Parent and rec.holder or self.folder,'MeteoritePuff',Vector3.one*.2,rec.hot);puff.Transparency=1;puff.Position=at
   local e=emitter(puff,{light=1,color=ColorSequence.new(MV.WHITE,rec.color),size=nseq(0,.4,1,0),life={.4,.9},speed={10,24},drag=3})
   e:Emit(self:reduced() and 10 or 28)
   Debris:AddItem(puff,1.2)
   return
  end
  local to=root and root.Position or from.Position
  local e=u*u
  model:PivotTo(CFrame.new(from.Position:Lerp(to,e)+Vector3.yAxis*3*math.sin(u*math.pi))*from.Rotation)
  model:ScaleTo(math.max(.05,1-.8*e))
 end)
end

------------------------------------------------------------------ the marker
-- The teleport pads' star and beam (SkyStation S.mount, S.padGlow), in the
-- meteor's colour: a beam up into the sky with a four-ray star at its foot
-- over the meteorite, fading out as you come near it.
function MV:markerMake(rec)
 local S=self.ctx.sky
 if not S or not S.PAD_STAR then return end
 local P=S.PAD_STAR;local K=MV.MARK
 local base=part(rec.holder,'BeamBase',Vector3.one*.2,rec.color);base.Transparency=1;base.Position=rec.rest or rec.target
 local h=math.max(60,K.top-base.Position.Y)
 local a0=Instance.new('Attachment');a0.Name='Foot';a0.Position=Vector3.new(0,P.y+P.up+2,0);a0.Parent=base
 local a1=Instance.new('Attachment');a1.Name='Head';a1.Position=Vector3.new(0,h,0);a1.Parent=base
 local beams={}
 for _,b in ipairs({{'Glow',1.3,rec.color,.88},{'Core',.4,rec.hot,.3}}) do
  local beam=Instance.new('Beam');beam.Name=b[1];beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.Segments=20
  beam.Width0=b[2]*K.beam;beam.Width1=b[2]*.5*K.beam;beam.Color=ColorSequence.new(b[3]);beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=2
  beam.Transparency=S.padBeamFade(b[4]);beam.Parent=base
  table.insert(beams,{beam=beam,t=b[4]})
 end
 local centre=Instance.new('Attachment');centre.Name='StarCentre';centre.Position=Vector3.new(0,P.y,0);centre.Parent=base
 local bb=Instance.new('BillboardGui');bb.Name='Core';bb.Size=UDim2.fromScale(P.core*K.star,P.core*K.star);bb.StudsOffsetWorldSpace=Vector3.new(0,P.y,0)
 bb.LightInfluence=0;bb.ResetOnSpawn=false;bb.Adornee=base
 local dot=Instance.new('ImageLabel');dot.Name='Fade';dot.BackgroundTransparency=1;dot.Size=UDim2.fromScale(1,1);dot.Image=MV.GLOW;dot.ImageColor3=rec.hot;dot.ImageTransparency=.35;dot.Parent=bb
 bb.Parent=base
 local rays={}
 for i,off in ipairs({Vector3.new(0,P.up,0),Vector3.new(0,-P.up,0),Vector3.new(P.side,0,0),Vector3.new(-P.side,0,0)}) do
  local tip=Instance.new('Attachment');tip.Name='StarTip'..i;tip.Position=centre.Position+off;tip.Parent=base
  local ray=Instance.new('Beam');ray.Name='Star'..i;ray.Attachment0=centre;ray.Attachment1=tip;ray.FaceCamera=true;ray.Segments=8
  ray.Width0=P.width*K.star;ray.Width1=0;ray.Color=ColorSequence.new(rec.hot);ray.LightEmission=1;ray.LightInfluence=0;ray.Brightness=1.6
  ray.Transparency=S.padRayFade(P.ray);ray.Parent=base
  table.insert(rays,{beam=ray,tip=tip,i=i})
 end
 rec.mark={base=base,beams=beams,rays=rays,centre=centre,bb=bb,dot=dot,shown=-1}
end
function MV:markerStep(rec,t,now,cam,taken)
 local m=rec.mark
 if not m then return end
 local S=self.ctx.sky;local P=S.PAD_STAR;local K=MV.MARK
 if taken or t>=self:until_(rec,'Expires') then
  m.base:Destroy();rec.mark=nil
  return
 end
 if rec.rest and (m.base.Position-rec.rest).Magnitude>.05 then m.base.Position=rec.rest end
 local d=(cam.CFrame.Position-m.base.Position).Magnitude
 local k=smooth((d-K.NEAR)/(K.FAR-K.NEAR))
 local changed=math.abs(m.shown-k)>.01
 if changed then m.shown=k end
 local far=math.clamp((d-K.FAR)/500,0,1)
 local w=math.noise(now*.9,rec.seed*7.3)+.5*math.noise(now*2.3,rec.seed*3.1+9)
 local dim=(.02+.05*far)*math.clamp(.5+w,0,1)
 local size=(1+(.01+.015*far)*w)*(1+(P.near-1)*math.clamp((600-d)/450,0,1))
 local right=cam.CFrame.RightVector
 for _,r in ipairs(m.rays) do
  r.beam.Enabled=k>.01
  if k>.01 then
   local off=r.i==1 and Vector3.yAxis*P.up or r.i==2 and -Vector3.yAxis*math.min(P.up,4/size) or r.i==3 and right*P.side or -right*P.side
   r.tip.WorldPosition=m.centre.WorldPosition+off*size
   r.beam.Transparency=S.padRayFade(1-(1-P.ray)*(1-dim)*k)
  end
 end
 if changed then
  for _,b in ipairs(m.beams) do
   b.beam.Enabled=k>.01
   b.beam.Transparency=S.padBeamFade(1-(1-b.t)*k)
  end
  m.bb.Enabled=k>.01
  m.dot.ImageTransparency=1-.65*k
 end
end

------------------------------------------------------------------ words
-- The words over what you got, outlined and lit in its colour (Flat).
function MV:word(at,big,small,color)
 local F=self.ctx.flat
 local anchor=part(self.folder,'MeteorWords',Vector3.one*.1,color);anchor.Transparency=1;anchor.Position=at
 local bill=Instance.new('BillboardGui');bill.Name='Words';bill.LightInfluence=0;bill.AlwaysOnTop=false;bill.MaxDistance=180
 bill.Size=UDim2.fromOffset(440,120);bill.Adornee=anchor;bill.Parent=anchor
 local function line(text,size,y)
  local l
  if F then l=F.label(bill,text,size,color,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,y),Size=UDim2.new(1,0,0,size+8)});F.shine(l,color)
  else
   l=Instance.new('TextLabel');l.BackgroundTransparency=1;l.Text=text;l.TextSize=size;l.TextColor3=color;l.Font=Enum.Font.GothamBlack
   l.AnchorPoint=Vector2.new(.5,.5);l.Position=UDim2.fromScale(.5,y);l.Size=UDim2.new(1,0,0,size+8);l.Parent=bill
  end
  return l
 end
 local w={anchor=anchor,bill=bill,big=line(big,44,.34),small=line(small,28,.74),born=os.clock(),from=at,scale=Instance.new('UIScale')}
 w.scale.Parent=bill
 table.insert(self.words,w)
 return w
end
function MV:stepWords(now)
 for i=#self.words,1,-1 do
  local w=self.words[i]
  local age=now-w.born
  if age>2.6 or not w.anchor.Parent then
   w.anchor:Destroy();table.remove(self.words,i)
  else
   local pop=age<.12 and age/.12 or 1+.18*math.exp(-(age-.12)*9)*math.sin((age-.12)*30)
   w.scale.Scale=pop
   w.anchor.Position=w.from+Vector3.yAxis*(1.2*age)
   local a=math.clamp((age-1.9)/.7,0,1)
   for _,l in ipairs({w.big,w.small}) do
    l.TextTransparency=a
    local ink=l:FindFirstChild('Ink');if ink then ink.Transparency=a end
   end
  end
 end
end
-- The meteor shower (Meteors.SHOWER; workspace MeteorShower 'start|end'),
-- told by the sky only (owner, Dec 10: "dont do warnings ... instead it
-- should be enviromental story telling"): far shooting stars cross it, all
-- out of one point (the radiant, the same for everyone: from the start
-- time), now and then at first, more and more up to the start, many while
-- it runs; when it ends they stop and the last ones finish. They never
-- land; the real meteors do. Only for a player the meteors reach (not in
-- the intro, the meteors rung open).
MV.SKY={lead={.12,1.1},rate=1.6,dist=MV.NEAR,width=1.1,life={.55,1.1},arc={9,20},color=Color3.fromRGB(255,240,214)}
function MV:shower()
 local v=workspace:GetAttribute('MeteorShower')
 if type(v)~='string' then self.showerOn=nil;return end
 local start,stop=string.match(v,'^([%d%.]+)|([%d%.]+)$')
 start,stop=tonumber(start),tonumber(stop)
 if not start or not stop then return end
 local t=workspace:GetServerTimeNow()
 -- (The radiant: high in the sky, its bearing from the start time.)
 local az=math.rad((start*137.5)%360)
 local el=math.rad(48+(start*7)%18)
 local radiant=Vector3.new(math.cos(az)*math.cos(el),math.sin(el),math.sin(az)*math.cos(el))
 self.showerOn={start=start,stop=stop,from=math.min(t,start-1),radiant=radiant,nextAt=t}
end
function MV:skyAllowed()
 local me=self.player
 if me:GetAttribute('MA_Tutorial')~=nil then return false end
 local opened=me:GetAttribute('MA_Opened')
 return not (type(opened)=='string' and not string.find(','..opened..',',',meteors,',1,true))
end
function MV:skyStreak(radiant)
 local S=MV.SKY
 local rng=self.random
 -- A direction near the radiant, and the arc it runs away from it.
 local up=math.abs(radiant.Y)<.95 and Vector3.yAxis or Vector3.xAxis
 local side=radiant:Cross(up).Unit
 local lift=side:Cross(radiant).Unit
 local a=rng:NextNumber()*math.pi*2
 local away=(side*math.cos(a)+lift*math.sin(a)).Unit
 local off=math.rad(rng:NextNumber(4,32))
 local from=(radiant*math.cos(off)+away*math.sin(off)).Unit
 local len=math.rad(rng:NextNumber(S.arc[1],S.arc[2]))
 local to=(radiant*math.cos(off+len)+away*math.sin(off+len)).Unit
 if to.Y<.08 then return end
 if not self.skyCarrier or not self.skyCarrier.Parent then
  local c=part(self.folder,'ShowerSky',Vector3.one*.1,S.color);c.Transparency=1;c.CFrame=CFrame.new();self.skyCarrier=c
 end
 local a0=Instance.new('Attachment');a0.Parent=self.skyCarrier
 local a1=Instance.new('Attachment');a1.Parent=self.skyCarrier
 local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.LightEmission=1;beam.LightInfluence=0
 beam.Color=ColorSequence.new(S.color);beam.Segments=1;beam.Width0=S.width*.15;beam.Width1=S.width
 beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.7,.35),NumberSequenceKeypoint.new(1,0)})
 beam.Parent=self.skyCarrier
 self.skyStreaks=self.skyStreaks or {}
 table.insert(self.skyStreaks,{from=from,to=to,born=os.clock(),life=rng:NextNumber(S.life[1],S.life[2]),a0=a0,a1=a1,beam=beam,bright=rng:NextNumber(.55,1)})
end
function MV:stepSky(t,cam)
 local S=MV.SKY
 local sh=self.showerOn
 if sh and t>sh.stop+1 then self.showerOn=nil;sh=nil end
 if sh and t>=sh.nextAt and self:skyAllowed() then
  -- Lead-up: from now and then to many, by how near the start is.
  local rate
  if t<sh.start then
   local k=math.clamp((t-sh.from)/math.max(1,sh.start-sh.from),0,1)
   rate=S.lead[1]+(S.lead[2]-S.lead[1])*k*k
  else rate=S.rate*(1-.6*math.clamp((t-(sh.stop-12))/12,0,1)) end
  if self:reduced() then rate*=.5 end
  sh.nextAt=t+self.random:NextNumber(.4,1.6)/rate
  self:skyStreak(sh.radiant)
 end
 local list=self.skyStreaks
 if not list then return end
 local o=cam.CFrame.Position
 local now=os.clock()
 for i=#list,1,-1 do
  local s=list[i]
  local u=(now-s.born)/s.life
  if u>=1 or not s.beam.Parent then
   s.a0:Destroy();s.a1:Destroy();s.beam:Destroy();table.remove(list,i)
  else
   -- The head runs the arc; the tail follows a third behind.
   local head=s.from:Lerp(s.to,u).Unit
   local tail=s.from:Lerp(s.to,math.max(0,u-.34)).Unit
   s.a0.WorldPosition=o+tail*S.dist
   s.a1.WorldPosition=o+head*S.dist
   local fade=math.min(1,u/.15,(1-u)/.3)
   s.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.7,1-.65*fade*s.bright),NumberSequenceKeypoint.new(1,1-fade*s.bright)})
  end
 end
end
-- Your meteorite (MA_MeteoriteGot: kind|serial|id).
function MV:got()
 local v=self.player:GetAttribute('MA_MeteoriteGot')
 if type(v)~='string' then return end
 local kind,_,id=string.match(v,'^(%d+)|(%d+)|(.+)$')
 kind=tonumber(kind)
 local k=kind and self.M.KINDS[kind]
 if not k then return end
 local at
 for _,rec in pairs(self.recs) do if rec.id==id then at=(rec.rest or rec.target) end end
 local ch=self.player.Character
 local root=ch and ch:FindFirstChild('HumanoidRootPart')
 at=root and root.Position+Vector3.yAxis*3.5 or at
 if not at then return end
 local shops=self.ctx.shops
 local name=shops and shops.ROCKS and shops.ROCKS[k.rock] and shops.ROCKS[k.rock].name or k.name
 self:word(at,'+1',string.upper(name),self.M.color(kind,'hot'):Lerp(self.M.color(kind),.5))
 self:sound('gem_pop',at,{level=.9,pitch=.8})
 self:sound('sale_credit',at,{level=.7,pitch=1.1})
end
-- Meteor dust (MA_MeteorDust: kind|amount|serial|x|y|z): one word a kind
-- that counts up while the dust keeps coming.
function MV:dustGot()
 local v=self.player:GetAttribute('MA_MeteorDust')
 if type(v)~='string' then return end
 local kind,n,_,x,y,z=string.match(v,'^(%d+)|(%d+)|(%d+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)$')
 kind=tonumber(kind);n=tonumber(n)
 local k=kind and self.M.KINDS[kind]
 if not k or not n then return end
 local shops=self.ctx.shops
 local dust=shops and shops.DUST and shops.DUST[k.dust]
 local name=string.upper((dust and dust.name or k.id)..' Dust')
 local color=self.M.color(kind)
 local now=os.clock()
 local w=self.dustWords and self.dustWords[kind]
 if w and w.anchor.Parent and now-w.born<1.4 then
  w.total+=n;w.big.Text='+'..w.total;w.from=w.anchor.Position;w.born=now-.12
 else
  local at=Vector3.new(tonumber(x) or 0,tonumber(y) or 0,tonumber(z) or 0)
  local ch=self.player.Character
  local root=ch and ch:FindFirstChild('HumanoidRootPart')
  if root then at=root.Position+Vector3.yAxis*4 end
  w=self:word(at,'+'..n,name,color)
  w.total=n
  self.dustWords=self.dustWords or {}
  self.dustWords[kind]=w
 end
end
return MV
