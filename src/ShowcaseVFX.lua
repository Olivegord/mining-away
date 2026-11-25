-- Four drone attacks for the effects showcase (owner, Nov 25: "look at
-- examples of tuff roblox vfx ... and use the assets in this game to make a
-- few. use these with drones in the drone effect showcase area").
--
-- Built only from what the place already holds: the hand-drawn 8x8 flipbook
-- pack (Workspace.Model: lightning, strikes, hit sparks, flames, the 4x4
-- explosion), its stylised beam textures, and the brush-stroke shockwave
-- meshes of Workspace.VFX (drawn here through SpecialMesh by asset id, so
-- nothing has to be replicated). Every attack follows the same grammar the
-- well-liked showcases use: a readable anticipation that pulls in, an
-- instant release with a white-hot core, an impact frame (flipbook + light
-- flash + shockwave mesh + sparks), then a slow aftermath (embers, smoke,
-- crawling arcs) that fades well after the hit.
--
-- Local only, stationary: no gameplay, no rewards. Embedded in LaserShowcase
-- by tools/build.py (the client bundle has no room for another local).
local Debris=game:GetService('Debris')
local Fx={}

local ID={
 lightning={'10546855182','10546862157','10546888337','10546930830','10546953217'},
 strike={'10547087675','10547093732','10547111179','10547116955','10547122364','10762069832'},
 hit={'10536437810','10536326678','10536249118'},
 flame='10768400687',explosion='12782553831',glow='867619398',
 beamBold='5320395241',beamFlow='5830549480',beamThin='4537255327',
 smoke='rbxasset://textures/particles/smoke_main.dds',sparkle='rbxasset://textures/particles/sparkles_main.dds',
 square='rbxasset://textures/particles/SquareParticle.png',
}
-- Meshes from Workspace.VFX: id and the size the mesh is authored at.
local MESH={
 brush={'6026280687',Vector3.new(6.1,.6,6.1)},brush2={'6026279643',Vector3.new(6,.6,6.1)},brush3={'6026280813',Vector3.new(6.1,.5,6.2)},
 swirl={'5922911757',Vector3.new(3.1,1.5,3.5)},swirl2={'5922911934',Vector3.new(3.1,1.5,3.3)},swirl3={'5922912225',Vector3.new(3.3,1.5,3.4)},
 blade={'5697180112',Vector3.new(17.5,6.4,2.9)},spikes={'5926727048',Vector3.new(5.7,9.3,5.8)},
 inward={'6220387416',Vector3.new(1.9,2.1,2)},fireball={'6553027596',Vector3.new(2,2,2)},
}
Fx.ID=ID;Fx.MESH=MESH

local WHITE=Color3.new(1,1,1)
local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function easeIn(t) t=math.clamp(t,0,1);return t*t*t end
local function seq(...) local k={} for _,v in ipairs({...}) do table.insert(k,NumberSequenceKeypoint.new(v[1],v[2],v[3] or 0)) end return NumberSequence.new(k) end
local function holder(parent,name,position)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Transparency=1;p.Size=Vector3.one*.2;p.Position=position or Vector3.zero;p.Parent=parent
 return p
end
local function attachment(parent,name)
 local a=Instance.new('Attachment');a.Name=name;a.Parent=parent;return a
end
-- A one-shot hand-drawn flipbook: one particle plays its frames once over
-- its lifetime (OneShot ignores the frame rate), so `life` sets the speed.
local function flipbook(parent,id,size,color,life,grid4,upright)
 local p=Instance.new('ParticleEmitter');p.Name='Flipbook';p.Texture='rbxassetid://'..id
 p.FlipbookLayout=grid4 and Enum.ParticleFlipbookLayout.Grid4x4 or Enum.ParticleFlipbookLayout.Grid8x8
 p.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
 p.Lifetime=NumberRange.new(life);p.Rate=0;p.Enabled=false;p.Speed=NumberRange.new(0);p.LockedToPart=true
 p.Size=NumberSequence.new(size);p.Color=ColorSequence.new(color);p.LightEmission=1;p.LightInfluence=0;p.Brightness=3
 p.Orientation=upright and Enum.ParticleOrientation.FacingCameraWorldUp or Enum.ParticleOrientation.FacingCamera
 p.Rotation=upright and NumberRange.new(0) or NumberRange.new(-180,180);p.ZOffset=1.5;p.Transparency=NumberSequence.new(0)
 p.Parent=parent
 return p
end
-- Hard square sparks stretched along their velocity (the impact spray).
local function sparks(parent,color,speed,life,size)
 local p=Instance.new('ParticleEmitter');p.Name='Sparks';p.Texture=ID.square;p.Rate=0;p.Enabled=false
 p.Color=ColorSequence.new(WHITE,color);p.LightEmission=1;p.LightInfluence=0;p.Brightness=4
 p.Size=seq({0,size},{1,0});p.Lifetime=NumberRange.new(life*.5,life);p.Speed=NumberRange.new(speed*.4,speed)
 p.SpreadAngle=Vector2.new(70,70);p.Drag=3.5;p.Acceleration=Vector3.new(0,-40,0)
 p.Orientation=Enum.ParticleOrientation.VelocityParallel;p.Squash=NumberSequence.new(2.4);p.Parent=parent
 return p
end
-- Slow glowing motes that drift up and fade (the aftermath).
local function embers(parent,color,rate)
 local p=Instance.new('ParticleEmitter');p.Name='Embers';p.Texture=ID.sparkle;p.Rate=rate or 0;p.Enabled=rate~=nil
 p.Color=ColorSequence.new(WHITE,color);p.LightEmission=1;p.LightInfluence=0
 p.Size=seq({0,.35},{.5,.25},{1,0});p.Transparency=seq({0,.1},{.7,.3},{1,1});p.Lifetime=NumberRange.new(1.2,2.4)
 p.Speed=NumberRange.new(1.5,4);p.SpreadAngle=Vector2.new(60,60);p.Drag=1.2;p.Acceleration=Vector3.new(0,2.5,0)
 p.RotSpeed=NumberRange.new(-90,90);p.Parent=parent
 return p
end
local function smoke(parent,color,size)
 local p=Instance.new('ParticleEmitter');p.Name='Smoke';p.Texture=ID.smoke;p.Rate=0;p.Enabled=false
 p.Color=ColorSequence.new(color);p.LightEmission=0;p.LightInfluence=.6
 p.Size=seq({0,size*.5},{1,size*1.6});p.Transparency=seq({0,.55},{.4,.7},{1,1});p.Lifetime=NumberRange.new(1.6,2.6)
 p.Speed=NumberRange.new(2,6);p.SpreadAngle=Vector2.new(35,35);p.Drag=1.5;p.Acceleration=Vector3.new(0,3,0)
 p.Rotation=NumberRange.new(-180,180);p.RotSpeed=NumberRange.new(-25,25);p.Parent=parent
 return p
end
local function light(parent,color,range)
 local l=Instance.new('PointLight');l.Color=color;l.Range=range;l.Brightness=0;l.Shadows=false;l.Parent=parent;return l
end
local function beam(parent,a0,a1,id,color,light0)
 local b=Instance.new('Beam');b.Attachment0=a0;b.Attachment1=a1;b.FaceCamera=true;b.Segments=12
 if id then b.Texture='rbxassetid://'..id;b.TextureMode=Enum.TextureMode.Stretch;b.TextureLength=1 end
 b.Color=ColorSequence.new(color);b.LightEmission=light0 or 1;b.LightInfluence=0;b.Brightness=3
 b.Width0=0;b.Width1=0;b.Transparency=NumberSequence.new(0);b.Enabled=false;b.Parent=parent
 return b
end
-- A shockwave/brush mesh drawn at `size` studs (SpecialMesh by asset id).
local function mesh(parent,key,color)
 local spec=MESH[key]
 local p=holder(parent,'Shock_'..key);p.Material=Enum.Material.Neon;p.Color=color
 local m=Instance.new('SpecialMesh');m.MeshType=Enum.MeshType.FileMesh;m.MeshId='rbxassetid://'..spec[1];m.Scale=Vector3.zero;m.Parent=p
 return {part=p,mesh=m,native=spec[2]}
end
local function pose(m,cf,size,transparency)
 m.part.CFrame=cf;m.mesh.Scale=size/m.native;m.part.Transparency=transparency
end
local function hide(m) m.part.Transparency=1;m.mesh.Scale=Vector3.zero end
-- The struck rock flashes white for a few frames (the impact frame on the
-- target, not the whole screen; the owner rejected flashbang light).
local function flashRock(st,strength)
 if not st.rock then return end
 if not st.rockFlash then
  local h=Instance.new('Highlight');h.Name='ImpactFlash';h.FillColor=WHITE;h.OutlineColor=WHITE
  h.DepthMode=Enum.HighlightDepthMode.Occluded;h.FillTransparency=1;h.OutlineTransparency=1;h.Enabled=false;h.Adornee=st.rock;h.Parent=st.fx
  st.rockFlash=h
 end
 st.flashAt=os.clock();st.flashStrength=strength or 1
end
local function stepFlash(st,now)
 local h=st.rockFlash;if not h then return end
 local k=1-math.clamp((now-(st.flashAt or -9))/.12,0,1)
 h.Enabled=k>0;h.FillTransparency=1-.85*k*st.flashStrength;h.OutlineTransparency=1-k*st.flashStrength
end

-- ===== Shared station state =====
-- st: {fx=Folder, muzzle=function()->Vector3, top=Vector3 (rock top), pos=Vector3,
-- color=Color3, kick=number (drone recoil the showcase adds), random=Random}
local function fired(st,key,t,at)
 if t>=at and not st.fired[key] then st.fired[key]=true;return true end
 return false
end

-- ===== RAILGUN: rings drawn into the muzzle, a hitscan slug, a ring burst =====
local Railgun={name='RAILGUN',color=Color3.fromRGB(110,214,255),period=5.6,body='Lancer'}
function Railgun.build(st)
 local c=Railgun.color
 st.muzzlePart=holder(st.fx,'Muzzle');st.hitPart=holder(st.fx,'Impact',st.top)
 st.a0=attachment(st.muzzlePart,'A0');st.a1=attachment(st.hitPart,'A1')
 -- Three stacked layers: a soft wide outer glow, the textured slug, a white core.
 st.outer=beam(st.fx,st.a0,st.a1,nil,c);st.outer.ZOffset=-.02
 st.slug=beam(st.fx,st.a0,st.a1,ID.beamBold,c);st.core=beam(st.fx,st.a0,st.a1,nil,WHITE);st.core.ZOffset=.02
 st.rings={mesh(st.fx,'swirl',c),mesh(st.fx,'swirl2',c),mesh(st.fx,'swirl3',c)}
 st.burst={mesh(st.fx,'brush',c),mesh(st.fx,'brush2',WHITE)}
 st.intake=Instance.new('ParticleEmitter');st.intake.Name='Intake';st.intake.Texture=ID.sparkle
 st.intake.Shape=Enum.ParticleEmitterShape.Sphere;st.intake.ShapeInOut=Enum.ParticleEmitterShapeInOut.InAndOut
 st.intake.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface;st.intake.Speed=NumberRange.new(-9,-6)
 st.intake.Lifetime=NumberRange.new(.32,.42);st.intake.Size=seq({0,.12},{1,.32});st.intake.Color=ColorSequence.new(c,WHITE)
 st.intake.LightEmission=1;st.intake.LightInfluence=0;st.intake.Rate=0;st.intake.Parent=st.muzzlePart
 st.muzzlePart.Size=Vector3.one*5.5
 st.flash=flipbook(st.muzzlePart,ID.hit[1],4.5,c,.3)
 st.impact=flipbook(st.hitPart,ID.strike[3],11,c,.5)
 st.spray=sparks(st.hitPart,c,48,.45,.35);st.spray.EmissionDirection=Enum.NormalId.Top
 st.embers=embers(st.hitPart,c);st.smoke=smoke(st.hitPart,Color3.fromRGB(150,170,190),3)
 st.chargeLight=light(st.muzzlePart,c,10);st.hitLight=light(st.hitPart,c,14)
end
function Railgun.step(st,t,dt,now)
 local c=Railgun.color
 local muzzle=st.muzzle()
 st.muzzlePart.Position=muzzle;st.hitPart.Position=st.top
 local CHARGE,FIRE=1.35,1.35
 -- Anticipation: three swirl rings spin in around the muzzle, motes are
 -- pulled in, the light swells and the drone trembles.
 if t<CHARGE then
  local k=t/CHARGE
  for i,ring in ipairs(st.rings) do
   local lag=math.clamp(k*1.25-(i-1)*.12,0,1)
   local size=6.5-5.4*ease(lag)
   local spin=CFrame.Angles(0,now*(5+i*2)*(i%2==0 and -1 or 1),0)
   pose(ring,CFrame.new(muzzle-Vector3.yAxis*(.3+i*.35))*spin,Vector3.new(size,size*.5,size),.85-.65*lag)
  end
  st.intake.Rate=10+90*k
  st.chargeLight.Brightness=4*k*k
  st.shake=.06*k*k
 else
  for _,ring in ipairs(st.rings) do hide(ring) end
  st.intake.Rate=0;st.chargeLight.Brightness=math.max(0,st.chargeLight.Brightness-dt*30)
  st.shake=0
 end
 -- Release: the slug is instant and full width, then thins out fast.
 if fired(st,'fire',t,FIRE) then
  st.flash:Emit(1);st.impact:Emit(1);st.spray:Emit(36);st.smoke:Emit(4);flashRock(st,1)
  st.hitLight.Brightness=4.5;st.kickAt=now
 end
 local since=t-FIRE
 local slug=since>=0 and since<.42
 st.slug.Enabled=slug;st.core.Enabled=slug;st.outer.Enabled=slug
 if slug then
  local w=1-ease(since/.42)
  st.slug.Width0=2.6*w;st.slug.Width1=3.4*w;st.core.Width0=.7*w;st.core.Width1=.9*w
  st.outer.Width0=4.6*w;st.outer.Width1=6*w;st.outer.Transparency=NumberSequence.new(.72+.28*(since/.42))
  st.slug.TextureSpeed=6;st.slug.Transparency=NumberSequence.new(.1*since/.42)
 end
 st.hitLight.Brightness=math.max(0,st.hitLight.Brightness-dt*22)
 -- Impact rings: a colored brush ring and a white one a beat later, flat on the rock.
 for i,ring in ipairs(st.burst) do
  local u=(since-(i-1)*.07)/.55
  if u>=0 and u<1 then
   local size=2+15*ease(u)
   pose(ring,CFrame.new(st.top+Vector3.yAxis*(.15+i*.05))*CFrame.Angles(0,i*1.3,0),Vector3.new(size,1.2-.8*u,size),.05+.95*easeIn(u))
  else hide(ring) end
 end
 -- Aftermath: embers lift off the struck rock for a while.
 st.embers.Rate=(since>0 and since<2.2) and 14*(1-since/2.2) or 0
 st.kick=st.kickAt and math.max(0,1-(now-st.kickAt)/.5)^2*.9 or 0
end

-- ===== TESLA: crackling build-up, three living bolts, arcs crawl the rock =====
local Tesla={name='TESLA ARC',color=Color3.fromRGB(176,128,255),period=5.4,body='Resonator'}
function Tesla.build(st)
 local c=Tesla.color
 st.droneArc=holder(st.fx,'DroneArcs');st.droneArc.Size=Vector3.new(3,1,3)
 st.boltPart=holder(st.fx,'Bolt');st.hitPart=holder(st.fx,'Impact',st.top)
 st.crackle=flipbook(st.droneArc,ID.lightning[1],2.6,c,.22)
 st.crackle.Shape=Enum.ParticleEmitterShape.Box;st.crackle.LockedToPart=false
 st.bolts={}
 for i=1,3 do st.bolts[i]=flipbook(st.boltPart,ID.lightning[i+1],10,WHITE:Lerp(c,.35),.3,false,true) end
 st.a0=attachment(st.droneArc,'A0');st.a1=attachment(st.hitPart,'A1')
 st.arcs={}
 for i=1,2 do st.arcs[i]=beam(st.fx,st.a0,st.a1,ID.beamThin,i==1 and c or WHITE) end
 st.hit=flipbook(st.hitPart,ID.hit[2],6,c,.35)
 st.final=flipbook(st.hitPart,ID.strike[5],12,c,.55)
 st.crawl=flipbook(st.hitPart,ID.lightning[5],2,c,.2)
 st.crawl.Shape=Enum.ParticleEmitterShape.Box;st.hitPart.Size=Vector3.new(3.4,1.5,3.4);st.crawl.LockedToPart=false
 st.spray=sparks(st.hitPart,c,40,.4,.3)
 st.ring=mesh(st.fx,'swirl',c);st.wave=mesh(st.fx,'brush3',WHITE)
 st.embers=embers(st.hitPart,c)
 st.droneLight=light(st.droneArc,c,9);st.hitLight=light(st.hitPart,c,13)
end
function Tesla.step(st,t,dt,now)
 local c=Tesla.color
 local muzzle=st.muzzle()
 st.droneArc.Position=muzzle+Vector3.yAxis*.6;st.hitPart.Position=st.top+Vector3.yAxis*.4
 st.boltPart.Position=(muzzle+st.top)/2
 -- Anticipation: small arcs snap around the drone, faster and faster.
 local CHARGE=1.1
 if t<CHARGE then
  local k=t/CHARGE
  if now>=(st.crackleAt or 0) then st.crackleAt=now+.16-.11*k;st.crackle:Emit(1) end
  st.droneLight.Brightness=(1+3*k)*(st.random:NextNumber()<.5 and 1 or .35)
  st.shake=.03*k
 else st.droneLight.Brightness=math.max(0,st.droneLight.Brightness-dt*12);st.shake=0 end
 -- Three strikes, each a hand-drawn bolt between drone and rock with two
 -- live arcs that whip to a new curve every frame they show.
 local length=(muzzle-st.top).Magnitude
 for i,at in ipairs({CHARGE,CHARGE+.32,CHARGE+.62}) do
  if fired(st,'bolt'..i,t,at) then
   st.bolts[i].Size=NumberSequence.new(length*1.15);st.bolts[i]:Emit(1)
   st.hit:Emit(1);st.spray:Emit(18);st.hitLight.Brightness=3.5;st.arcUntil=now+.14;st.kickAt=now;flashRock(st,.6)
   st.ringAt=now
  end
 end
 local arcing=now<(st.arcUntil or 0)
 for i,arc in ipairs(st.arcs) do
  arc.Enabled=arcing
  if arcing then
   arc.CurveSize0=st.random:NextNumber(-4,4);arc.CurveSize1=st.random:NextNumber(-4,4)
   arc.Width0=i==1 and .55 or .18;arc.Width1=i==1 and .8 or .25;arc.TextureSpeed=8
  end
 end
 if fired(st,'final',t,CHARGE+.95) then st.final:Emit(1);st.hitLight.Brightness=5;st.waveAt=now;st.embers:Emit(10) end
 st.hitLight.Brightness=math.max(0,st.hitLight.Brightness-dt*20)
 local r=st.ringAt and (now-st.ringAt)/.3 or 2
 if r<1 then local s=1.5+4*ease(r);pose(st.ring,CFrame.new(st.top+Vector3.yAxis*.2)*CFrame.Angles(0,now*9,0),Vector3.new(s,1,s),.1+.9*r) else hide(st.ring) end
 local w=st.waveAt and (now-st.waveAt)/.6 or 2
 if w<1 then local s=2+14*ease(w);pose(st.wave,CFrame.new(st.top+Vector3.yAxis*.25),Vector3.new(s,1,s),.1+.9*easeIn(w)) else hide(st.wave) end
 -- Aftermath: leftover arcs crawl over the rock and die away.
 local after=t-(CHARGE+.95)
 if after>0 and after<1.8 and now>=(st.crawlAt or 0) then
  st.crawlAt=now+.08+.25*(after/1.8);st.crawl:Emit(1)
 end
 st.kick=st.kickAt and math.max(0,1-(now-st.kickAt)/.25)^2*.35 or 0
end

-- ===== METEOR: a flare up, a target that tightens, a fireball, a crater blast =====
local Meteor={name='METEOR',color=Color3.fromRGB(255,138,58),period=6.2,body='Starforge'}
function Meteor.build(st)
 local c=Meteor.color
 st.muzzlePart=holder(st.fx,'Muzzle');st.skyPart=holder(st.fx,'Sky')
 st.a0=attachment(st.muzzlePart,'A0');st.a1=attachment(st.skyPart,'A1')
 st.flare=beam(st.fx,st.a0,st.a1,ID.beamFlow,c)
 st.marker=mesh(st.fx,'brush',Color3.fromRGB(255,72,60));st.marker2=mesh(st.fx,'brush3',c)
 st.ball=holder(st.fx,'Fireball');st.ball.Shape=Enum.PartType.Ball;st.ball.Material=Enum.Material.Neon;st.ball.Color=Color3.fromRGB(255,214,150)
 st.ballMesh=mesh(st.fx,'fireball',c)
 st.flames=Instance.new('ParticleEmitter');st.flames.Name='Flames';st.flames.Texture='rbxassetid://'..ID.flame
 st.flames.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8;st.flames.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
 st.flames.Lifetime=NumberRange.new(.35,.5);st.flames.Size=seq({0,3.2},{1,1.4});st.flames.Color=ColorSequence.new(Color3.fromRGB(255,230,170),c)
 st.flames.LightEmission=1;st.flames.LightInfluence=0;st.flames.Speed=NumberRange.new(0,1);st.flames.Rate=0
 st.flames.Rotation=NumberRange.new(-180,180);st.flames.Parent=st.ball
 st.trailA=attachment(st.ball,'TrailTop');st.trailA.Position=Vector3.new(0,.9,0);st.trailB=attachment(st.ball,'TrailBottom');st.trailB.Position=Vector3.new(0,-.9,0)
 st.trail=Instance.new('Trail');st.trail.Attachment0=st.trailA;st.trail.Attachment1=st.trailB;st.trail.Lifetime=.28
 st.trail.Color=ColorSequence.new(Color3.fromRGB(255,240,200),Color3.fromRGB(255,80,40));st.trail.LightEmission=1;st.trail.LightInfluence=0
 st.trail.Transparency=seq({0,0},{1,1});st.trail.WidthScale=seq({0,1},{1,.1});st.trail.FaceCamera=true;st.trail.Enabled=false;st.trail.Parent=st.ball
 st.hitPart=holder(st.fx,'Impact',st.top)
 st.boom=flipbook(st.hitPart,ID.explosion,8.5,WHITE,.6,true)
 st.boom.LightEmission=.6;st.boom.Brightness=2
 st.strike=flipbook(st.hitPart,ID.strike[1],12,c,.45)
 st.crown={}
 for i=1,4 do st.crown[i]=mesh(st.fx,'blade',i%2==0 and WHITE or c) end
 st.rings={mesh(st.fx,'brush2',c),mesh(st.fx,'brush',WHITE)}
 st.spray=sparks(st.hitPart,c,60,.6,.45);st.spray.EmissionDirection=Enum.NormalId.Top;st.spray.SpreadAngle=Vector2.new(55,55)
 st.smoke=smoke(st.hitPart,Color3.fromRGB(70,62,58),4.5);st.embers=embers(st.hitPart,c)
 st.hitLight=light(st.hitPart,c,18);st.muzzleLight=light(st.muzzlePart,c,8)
 st.chunks={}
end
function Meteor.step(st,t,dt,now)
 local c=Meteor.color
 local muzzle=st.muzzle()
 st.muzzlePart.Position=muzzle;st.hitPart.Position=st.top
 -- The drone sends a flare straight up.
 local up=t/.5
 st.flare.Enabled=up>=0 and up<1
 if st.flare.Enabled then
  st.skyPart.Position=muzzle+Vector3.yAxis*(4+46*ease(up))
  st.flare.Width0=.5*(1-up);st.flare.Width1=1.4*(1-up);st.flare.TextureSpeed=-3
  st.muzzleLight.Brightness=3*(1-up)
  if fired(st,'kick',t,0) then st.kickAt=now end
 else st.muzzleLight.Brightness=0 end
 -- The target tightens on the rock until the fireball lands.
 local LAND=1.75
 local m=(t-.35)/(LAND-.35)
 if m>=0 and m<1 then
  local s=9-5.5*ease(m)
  local beat=.5+.5*math.sin(now*18)
  pose(st.marker,CFrame.new(st.top+Vector3.yAxis*.12)*CFrame.Angles(0,now*2,0),Vector3.new(s,.6,s),.55-.35*m-.1*beat)
  pose(st.marker2,CFrame.new(st.top+Vector3.yAxis*.14)*CFrame.Angles(0,-now*3,0),Vector3.new(s*.6,.5,s*.6),.7-.4*m)
 else hide(st.marker);hide(st.marker2) end
 -- The fireball drops on a steep slant, trailing flame.
 local f=(t-(LAND-.42))/.42
 local falling=f>=0 and f<1
 st.trail.Enabled=falling;st.flames.Rate=falling and 70 or 0
 if falling then
  local from=st.top+Vector3.new(-14,44,8)
  local at=from:Lerp(st.top,easeIn(f)*.85+f*.15)
  st.ball.Position=at;st.ball.Size=Vector3.one*1.6;st.ball.Transparency=0
  pose(st.ballMesh,CFrame.new(at)*CFrame.Angles(now*7,now*5,0),Vector3.one*3,.15)
 else st.ball.Transparency=1;hide(st.ballMesh) end
 -- Impact: the explosion frames, a strike, a crown of blades, two rings,
 -- spray, rubble, a big light; then smoke and embers for seconds.
 if fired(st,'land',t,LAND) then
  st.boom:Emit(1);st.strike:Emit(1);st.spray:Emit(50);st.smoke:Emit(10);st.embers:Emit(18)
  st.hitLight.Brightness=7;flashRock(st,1)
  for i=1,7 do
   local a=i/7*math.pi*2+st.random:NextNumber(-.3,.3)
   local piece=st.chunks[i] or holder(st.fx,'Rubble')
   piece.Transparency=0;piece.Material=Enum.Material.Slate;piece.Color=st.rockColor or Color3.fromRGB(120,112,122)
   piece.Size=Vector3.one*st.random:NextNumber(.45,.9);piece.CastShadow=true
   st.chunks[i]=piece
   piece:SetAttribute('vx',math.cos(a)*st.random:NextNumber(9,16));piece:SetAttribute('vz',math.sin(a)*st.random:NextNumber(9,16))
   piece:SetAttribute('vy',st.random:NextNumber(14,24))
  end
  st.landAt=now
 end
 st.hitLight.Brightness=math.max(0,st.hitLight.Brightness-dt*16)
 local since=st.landAt and now-st.landAt or 99
 for i,blade in ipairs(st.crown) do
  local u=(since-.02*i)/.5
  if u>=0 and u<1 then
   local h=1-ease(u)
   pose(blade,CFrame.new(st.top)*CFrame.Angles(0,i*math.pi/4+.3,0)*CFrame.Angles(0,0,0),Vector3.new(5+5*ease(u),2+5*ease(math.min(1,u*2.2))*h+.5,1.4),.05+.95*easeIn(u))
  else hide(blade) end
 end
 for i,ring in ipairs(st.rings) do
  local u=(since-(i-1)*.09)/.7
  if u>=0 and u<1 then local s=3+19*ease(u);pose(ring,CFrame.new(st.top+Vector3.yAxis*(.2+i*.05))*CFrame.Angles(0,i,0),Vector3.new(s,1.4-u,s),easeIn(u)*.95+.05)
  else hide(ring) end
 end
 for _,piece in ipairs(st.chunks) do
  if since<1.6 then
   local g=-60
   local x,z=piece:GetAttribute('vx')*since,piece:GetAttribute('vz')*since
   local y=math.max(-1.6,piece:GetAttribute('vy')*since+.5*g*since*since)
   piece.CFrame=CFrame.new(st.top+Vector3.new(x,y,z))*CFrame.Angles(since*7,since*5,0)
   piece.Transparency=math.clamp((since-1.1)/.5,0,1)
  else piece.Transparency=1 end
 end
 st.smoke.Rate=(since>0 and since<2.2) and 8*(1-since/2.2) or 0
 st.embers.Rate=(since>0 and since<2.6) and 12*(1-since/2.6) or 0
 st.shake=0
 st.kick=st.kickAt and math.max(0,1-(now-st.kickAt)/.4)^2*.6 or 0
end

-- ===== VORTEX: a drill of swirl rings screws down, sprays, then implodes and bursts =====
local Vortex={name='VORTEX DRILL',color=Color3.fromRGB(80,255,206),period=5.8,body='Singularity'}
function Vortex.build(st)
 local c=Vortex.color
 st.column={}
 for i=1,5 do st.column[i]=mesh(st.fx,i%2==0 and 'swirl2' or 'swirl',i%2==0 and WHITE or c) end
 st.hitPart=holder(st.fx,'Impact',st.top)
 st.spray=sparks(st.hitPart,c,34,.5,.3);st.spray.EmissionDirection=Enum.NormalId.Top;st.spray.SpreadAngle=Vector2.new(85,85)
 st.dust=smoke(st.hitPart,Color3.fromRGB(190,200,196),3)
 st.collapse=mesh(st.fx,'inward',c);st.blast=mesh(st.fx,'brush2',WHITE);st.blast2=mesh(st.fx,'brush',c)
 st.pop=flipbook(st.hitPart,ID.strike[4],12,c,.5);st.pop2=flipbook(st.hitPart,ID.hit[3],7,WHITE,.4)
 st.spikes=mesh(st.fx,'spikes',c)
 st.embers=embers(st.hitPart,c);st.hitLight=light(st.hitPart,c,14)
end
function Vortex.step(st,t,dt,now)
 local c=Vortex.color
 local muzzle=st.muzzle()
 st.hitPart.Position=st.top
 local DOWN,DRILL,BURST=.9,2.1,2.25
 -- The column screws down from the drone to the rock, then spins hard
 -- and tightens while the rock throws sparks; then it collapses.
 local reach=ease(t/DOWN)
 local tight=t<DRILL and 1-.45*ease((t-DOWN)/(DRILL-DOWN)) or 1
 for i,ring in ipairs(st.column) do
  local u=(i-1)/(#st.column-1)
  if t<BURST and u<=reach+.001 then
   local at=muzzle:Lerp(st.top+Vector3.yAxis*.4,u)
   local size=(1.6+2.6*u)*tight*(t<DOWN and (.6+.4*reach) or 1)
   local speed=t<DOWN and 6 or 16
   pose(ring,CFrame.new(at)*CFrame.Angles(0,now*speed*(i%2==0 and -1 or 1)+i,0),Vector3.new(size,size*.45,size),.15+.25*u)
  else hide(ring) end
 end
 local drilling=t>=DOWN and t<DRILL
 st.spray.Rate=drilling and 70 or 0
 if drilling then st.spray.Acceleration=Vector3.new(math.cos(now*14)*30,-40,math.sin(now*14)*30) end
 st.dust.Rate=drilling and 6 or 0
 st.hitLight.Brightness=drilling and 1.5+1*math.sin(now*30) or math.max(0,st.hitLight.Brightness-dt*14)
 st.shake=drilling and .05 or 0
 -- Collapse into the rock, then the burst.
 local k=(t-DRILL)/(BURST-DRILL)
 if k>=0 and k<1 then local s=4.5*(1-ease(k))+.5;pose(st.collapse,CFrame.new(st.top+Vector3.yAxis*.5)*CFrame.Angles(0,now*20,0),Vector3.one*s,.2) else hide(st.collapse) end
 if fired(st,'burst',t,BURST) then
  st.pop:Emit(1);st.pop2:Emit(1);st.spray:Emit(40);st.embers:Emit(16);st.dust:Emit(6)
  st.hitLight.Brightness=5.5;st.burstAt=now;st.kickAt=now;flashRock(st,.9)
 end
 local b=st.burstAt and (now-st.burstAt) or 99
 local u=b/.6
 if u>=0 and u<1 then
  local s=2+16*ease(u);pose(st.blast,CFrame.new(st.top+Vector3.yAxis*.3),Vector3.new(s,1.3-u,s),.05+.95*easeIn(u))
  local s2=1.5+11*ease(u);pose(st.blast2,CFrame.new(st.top+Vector3.yAxis*.35)*CFrame.Angles(0,1.2,0),Vector3.new(s2,1-u*.7,s2),.1+.9*easeIn(u))
 else hide(st.blast);hide(st.blast2) end
 local v=b/.45
 if v>=0 and v<1 then local h=ease(math.min(1,v*2.5))*(1-easeIn(v));pose(st.spikes,CFrame.new(st.top+Vector3.yAxis*(.8*h)),Vector3.new(3+2*v,3.2*h+.2,3+2*v),.3+.7*easeIn(v)) else hide(st.spikes) end
 st.embers.Rate=(b>0 and b<2) and 10*(1-b/2) or 0
 st.kick=st.kickAt and math.max(0,1-(now-st.kickAt)/.35)^2*.4 or 0
end

Fx.KINDS={Railgun=Railgun,Tesla=Tesla,Meteor=Meteor,Vortex=Vortex}
Fx.sparks=sparks;Fx.embers=embers
Fx.ORDER={'Railgun','Tesla','Meteor','Vortex'}

-- Build a station's effect objects. ctx: {parent=Folder, top=Vector3,
-- pos=Vector3, muzzle=function()->Vector3, rockColor=Color3?}
function Fx.new(kind,ctx)
 local def=assert(Fx.KINDS[kind],kind)
 local fx=Instance.new('Folder');fx.Name='ShowcaseFX_'..kind;fx.Parent=ctx.parent
 local st={def=def,fx=fx,top=ctx.top,pos=ctx.pos,muzzle=ctx.muzzle,rock=ctx.rock,rockColor=ctx.rockColor,fired={},random=Random.new(#kind*7919),kick=0,shake=0}
 def.build(st)
 return st
end
-- Advance one station: `now` is os.clock, `offset` staggers the stations.
-- Returns the drone's offset this frame (recoil up and a small tremble).
function Fx.step(st,now,dt,offset)
 local period=st.def.period
 local shifted=now+(offset or 0)
 local cycle=math.floor(shifted/period)
 local t=shifted-cycle*period
 if st.cycle~=cycle then st.cycle=cycle;st.fired={} end
 local ok,err=pcall(function() st.def.step(st,t,dt,now);stepFlash(st,now) end)
 if not ok and not st.warned then st.warned=true;warn('[ShowcaseVFX] '..tostring(err)) end
 local tremble=(st.shake or 0)>0 and Vector3.new(st.random:NextNumber(-1,1),0,st.random:NextNumber(-1,1))*st.shake or Vector3.zero
 return Vector3.yAxis*(st.kick or 0)+tremble
end
function Fx.destroy(st) if st and st.fx then st.fx:Destroy() end end
return Fx
