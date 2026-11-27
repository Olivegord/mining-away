-- Draws the buried gems (GemNodes) on this client. The server owns each gem
-- as an invisible block in workspace.GemNodes (anchored in the rock, later a
-- heavy loose physics part); here the ore's own faceted crystal
-- (GemAppearance, the gem you dig) follows that block every frame.
--
-- What it shows (owner, Nov 26):
--  * Grip 2 (two cells left holding it): it shivers in the rock.
--  * Loose: it fell out. Each pickaxe hit (HitSerial) knocks it a little,
--    flashes it and throws glinting chips.
--  * The OLD three stages (75/50/25% health), but instead of the crystal
--    shrinking and blackening it cracks more each stage: glowing crack lines
--    on its facets, a brighter inner light and more sparkles. Each stage
--    jolts it (the old stages turned the rock up to 40 degrees) with the
--    crack sound.
--  * The break (BrokenAt): the client freeze while the crystal shakes and
--    blazes (Nodes.breakHold), then a camera shake, a flash that lights the
--    pit, a burst of sparks and glass shards, as the server sends all its
--    gems out at once in the fountain arc (more the bigger it was).
--  * Drones the server sent at a gem (GemTarget) beam it.
local Nodes=require('./GemNodes')
local GV={};GV.__index=GV
GV.Nodes=Nodes
local Lighting=game:GetService('Lighting')
local Players=game:GetService('Players')
local WHITE=Color3.new(1,1,1)
local SPARKLE='rbxasset://textures/particles/sparkles_main.dds'
-- By stage 0..3: the inner light, the glow core's transparency, sparkles a
-- second, the cracks' brightness (share toward white).
GV.GLOW={light={0,1.2,2.6,4.6},core={1,.8,.58,.34},rate={0,4,11,24},crack={.25,.45,.7,.95}}
GV.CRACKS={4,6,8} -- new crack lines at stages 1, 2 and 3
GV.HIT_KICK=.07 -- radians a pickaxe hit knocks the crystal
GV.STAGE_KICK=.24 -- radians a stage jolts it
GV.FAR=260 -- studs: farther gems are not stepped
GV.NEAR_BREAK=70 -- studs: breaks this close shake your camera

local function plain(parent,name,color,material)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Color=color;p.Material=material or Enum.Material.Neon;p.Parent=parent
 return p
end
local function emitter(parent,name)
 local e=Instance.new('ParticleEmitter');e.Name=name;e.Rate=0;e.LightInfluence=0;e.Parent=parent
 return e
end
local function seq(a,b) return NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(1,b)}) end

-- ctx: gems (GemAppearance), dig (DigCube), audio, freeze, beat, effects
-- (RoleVisuals), reduced (fn), primary (role -> Color3), parent.
function GV.new(ctx)
 local folder=Instance.new('Folder');folder.Name='GemNodeFX';folder.Parent=ctx.parent or workspace
 local self=setmetatable({ctx=ctx,folder=folder,records={},byId={},beams={},shards={},flashes={},connections={}},GV)
 task.spawn(function()
  -- The gem meshes are built once per client (GemAppearance.prepare, which
  -- yields): wait for them here, never inside a render step.
  local D=ctx.dig
  local deadline=os.clock()+60
  while ctx.gems and D and not self.closed do
   local probe=ctx.gems.make(D.ORES[#D.ORES].name,1,CFrame.new(0,-500,0))
   if probe then probe:Destroy();break end
   if os.clock()>deadline then warn('[GemNodes] gem meshes not ready');break end
   task.wait(.5)
  end
  local source=workspace:WaitForChild('GemNodes',120)
  if not source or self.closed then return end
  self.ready=true
  for _,part in ipairs(source:GetChildren()) do self:add(part) end
  table.insert(self.connections,source.ChildAdded:Connect(function(part) self:add(part) end))
  table.insert(self.connections,source.ChildRemoved:Connect(function(part) self:remove(part) end))
 end)
 return self
end
function GV:reduced()
 return self.ctx.reduced and self.ctx.reduced() or false
end
function GV:add(part)
 if not part:IsA('BasePart') or self.records[part] then return end
 -- (A gem already broken when this client first sees it is not replayed.)
 if (part:GetAttribute('BrokenAt') or 0)>0 then return end
 local D=self.ctx.dig
 local ore=D and D.ORES[part:GetAttribute('Tier') or 1]
 local color=ore and Color3.fromRGB(ore.color[1],ore.color[2],ore.color[3]) or WHITE
 local rec={part=part,id=part:GetAttribute('GemNode'),color=color,light=color:Lerp(WHITE,.45),r=part:GetAttribute('Radius') or 2,
  seed=part:GetAttribute('Seed') or 0,stage=0,hits=part:GetAttribute('HitSerial') or 0,cracks={},
  jolt=Vector3.zero,joltV=Vector3.zero,hop=0,hopV=0,retry=0}
 self.records[part]=rec
 if rec.id then self.byId[rec.id]=rec end
end
function GV:clear(rec)
 for _,c in ipairs(rec.cracks) do c.part:Destroy() end
 rec.cracks={}
 if rec.gem then rec.gem:Destroy();rec.gem=nil end
 if rec.core then rec.core:Destroy();rec.core=nil end
end
function GV:remove(part)
 local rec=self.records[part]
 if not rec then return end
 self.records[part]=nil
 if rec.id and self.byId[rec.id]==rec then self.byId[rec.id]=nil end
 self:clear(rec)
end
-- The crystal, its glow core, light and sparkles (once the meshes exist).
function GV:build(rec)
 local part=rec.part
 local gems=self.ctx.gems
 local gem=gems and gems.make(part:GetAttribute('Ore') or 'Quartz',rec.r*Nodes.VISUAL_HEIGHT,part.CFrame)
 if not gem then return false end
 -- No wider than its block allows (a round Amber nugget would be a boulder).
 local maxW=part.Size.X*1.35
 local w=math.max(gem.Size.X,gem.Size.Z)
 if w>maxW then local k=maxW/w;gem.Size=Vector3.new(gem.Size.X*k,gem.Size.Y,gem.Size.Z*k);gems.update(gem,1) end
 gem.Name='BuriedGem';gem.CastShadow=true
 gem.Parent=self.folder
 rec.gem=gem
 local core=plain(self.folder,'BuriedGemGlow',rec.light)
 core.Shape=Enum.PartType.Ball;core.Size=Vector3.one*math.min(gem.Size.X,gem.Size.Z)*.5;core.Transparency=1;core.CFrame=gem.CFrame
 rec.core=core
 local light=Instance.new('PointLight');light.Color=rec.light;light.Range=rec.r*4+6;light.Brightness=0;light.Shadows=false;light.Enabled=false;light.Parent=core
 rec.pl=light
 local sparkle=emitter(core,'Sparkle')
 sparkle.Texture=SPARKLE;sparkle.LightEmission=1;sparkle.Brightness=2;sparkle.Color=ColorSequence.new(WHITE,rec.light)
 sparkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.2,.28),NumberSequenceKeypoint.new(1,0)})
 sparkle.Lifetime=NumberRange.new(.5,1.1);sparkle.Speed=NumberRange.new(1,3.5);sparkle.SpreadAngle=Vector2.new(180,180)
 sparkle.Shape=Enum.ParticleEmitterShape.Sphere;sparkle.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
 sparkle.Drag=1.5;sparkle.Acceleration=Vector3.new(0,1.5,0);sparkle.Rotation=NumberRange.new(0,360);sparkle.RotSpeed=NumberRange.new(-90,90)
 rec.sparkle=sparkle
 local chips=emitter(core,'Chips')
 chips.Texture=SPARKLE;chips.LightEmission=1;chips.Brightness=2.4;chips.Color=ColorSequence.new(WHITE,rec.color)
 chips.Size=seq(.22,0);chips.Lifetime=NumberRange.new(.25,.55);chips.Speed=NumberRange.new(10,20);chips.SpreadAngle=Vector2.new(70,70)
 chips.Acceleration=Vector3.new(0,-40,0);chips.Drag=2;chips.EmissionDirection=Enum.NormalId.Top
 rec.chips=chips
 -- Stages it is already past (a late join sees its cracks, quietly).
 local stage=part:GetAttribute('Stage') or 0
 for s=1,stage do self:addCracks(rec,s) end
 rec.stage=stage
 return true
end
-- New crack lines for `stage`: each a jagged line across one facet of the
-- crystal (GemAppearance.faces), standing a hair off it, in a light that
-- brightens with every stage.
function GV:addCracks(rec,stage)
 local gem=rec.gem
 if not gem then return end
 local faces=self.ctx.gems.faces and self.ctx.gems.faces(gem)
 local R=Random.new(math.floor(rec.seed*1000)+stage*7919)
 local size=gem.Size
 local n=GV.CRACKS[stage] or 4
 local width=math.clamp(rec.r*.05,.05,.16)*(1+.25*(stage-1))
 for _=1,n do
  local a,b,c
  if faces and #faces>0 then
   local f=faces[R:NextInteger(1,#faces)]
   a,b,c=f[1]*size,f[2]*size,f[3]*size
  else
   -- (no facet data: a patch on the ellipsoid in its box)
   local d=R:NextUnitVector()*.42
   a=d*size;b=(d+R:NextUnitVector()*.12)*size;c=(d+R:NextUnitVector()*.12)*size
  end
  local normal=(b-a):Cross(c-a)
  if normal.Magnitude<1e-4 then continue end
  normal=normal.Unit
  if normal:Dot((a+b+c)/3)<0 then normal=-normal end
  -- Points inside the triangle (random barycentric), joined in a zigzag.
  local function inside()
   local u,v=R:NextNumber(),R:NextNumber()
   if u+v>1 then u,v=1-u,1-v end
   return a+(b-a)*u+(c-a)*v
  end
  local points={inside()}
  local steps=R:NextInteger(2,4)
  for _=1,steps do table.insert(points,inside()) end
  for k=1,#points-1 do
   local p0,p1=points[k]+normal*.03,points[k+1]+normal*.03
   local length=(p1-p0).Magnitude
   if length>.05 then
    local seg=plain(self.folder,'GemCrack',rec.light:Lerp(WHITE,GV.GLOW.crack[stage+1]))
    seg.Size=Vector3.new(width,.02,length)
    local rel=CFrame.lookAt((p0+p1)*.5,p1,normal)
    seg.CFrame=gem.CFrame*rel
    table.insert(rec.cracks,{part=seg,rel=rel,stage=stage})
   end
  end
 end
 -- Earlier cracks burn brighter too.
 for _,crack in ipairs(rec.cracks) do crack.part.Color=rec.light:Lerp(WHITE,GV.GLOW.crack[stage+1]) end
end
function GV:kick(rec,amount,hop)
 local R=Random.new()
 rec.joltV+=Vector3.new(R:NextNumber(-1,1),R:NextNumber(-.5,.5),R:NextNumber(-1,1))*amount*14
 rec.hopV+=hop*12
 rec.flashAt=os.clock()
end
function GV:hit(rec)
 if not rec.gem then return end
 self:kick(rec,GV.HIT_KICK,.08)
 local at=rec.gem.Position
 if rec.chips and not self:reduced() then rec.chips:Emit(8+rec.stage*3) end
 if rec.sparkle then rec.sparkle:Emit(4+rec.stage*2) end
 local audio=self.ctx.audio
 if audio then
  audio:play('gravel_clink',at,{level=.55,pitch=1.35+math.random()*.15})
  audio:play('gem_land',at,{level=.32+.06*rec.stage,pitch=1.25+.08*rec.stage+math.random()*.06})
 end
end
function GV:stageUp(rec,stage)
 if not rec.gem then return end
 self:addCracks(rec,stage)
 self:kick(rec,GV.STAGE_KICK,.28)
 local at=rec.gem.Position
 if rec.sparkle then rec.sparkle:Emit(10*stage) end
 if rec.chips and not self:reduced() then rec.chips:Emit(14+6*stage) end
 local audio=self.ctx.audio
 if audio then audio:play('geode_crack',at,{level=.75+.1*stage,pitch=.95+.12*stage}) end
 local camera=workspace.CurrentCamera
 if self.ctx.beat and camera and (camera.CFrame.Position-at).Magnitude<GV.NEAR_BREAK*.6 then
  pcall(self.ctx.beat,'Split',at,workspace:GetServerTimeNow(),.45+.15*stage)
 end
end
-- The break (owner, Nov 27: "use the client freeze not just a regular
-- pause"): for Nodes.breakHold the whole game freezes for the one who broke
-- it and anyone beside it (the client hit-stop: world, drones, particles,
-- you and the camera), with the crystal shaking hard, its cracks blazing
-- and its light swelling; then it bursts, as the server sends every gem
-- out at once. Farther away there is no freeze, only the same shake.
function GV:breaking(rec)
 if rec.broken then return end
 local clock=os.clock()
 if not rec.breakAt then
  rec.breakAt=clock;rec.holdFor=Nodes.breakHold(rec.r)
  local ctx=self.ctx
  local share=Nodes.share(rec.r)
  local at=rec.gem and rec.gem.Position or rec.part.Position
  local player=Players.LocalPlayer
  local mine=player~=nil and rec.part:GetAttribute('BreakBy')==player.UserId
  local camera=workspace.CurrentCamera
  if ctx.audio then
   ctx.audio:play('crystal_split',at,{level=.6+.5*share,rockSize=9})
   ctx.audio:play('geode_crack',at,{level=1,pitch=.8})
  end
  if ctx.freeze and not self:reduced() and (mine or (camera and (camera.CFrame.Position-at).Magnitude<30)) then
   pcall(ctx.freeze,rec.holdFor,{tint=rec.color,shake=.12+.1*share,punch=2.5+3*share,onFrame=function(u) self:tense(rec,u) end})
  end
 end
 local u=(clock-rec.breakAt)/rec.holdFor
 if u>=1 then self:shatter(rec);return end
 self:tense(rec,u)
end
-- The crystal through the break's hold (u 0..1): a hard shake settling a
-- little, cracks white-hot, light and glow swelling.
function GV:tense(rec,u)
 if rec.broken or not rec.gem then return end
 local t=os.clock()*60+rec.seed
 local amp=(.09+.05*(1-u))*(self:reduced() and .3 or 1)
 local shake=CFrame.new(math.noise(t,.5)*amp*rec.r*.4,math.noise(.9,t)*amp*rec.r*.3,math.noise(t,2.3)*amp*rec.r*.4)
  *CFrame.Angles(math.noise(t,1.3)*amp,math.noise(2.7,t)*amp,math.noise(t,4.1)*amp)
 local cf=rec.part.CFrame*shake
 rec.gem.CFrame=cf
 if rec.core then rec.core.CFrame=cf;rec.core.Transparency=math.clamp(.3-.3*u,0,1) end
 if rec.pl then rec.pl.Enabled=true;rec.pl.Brightness=5+6*u end
 for _,c in ipairs(rec.cracks) do c.part.CFrame=cf*c.rel;c.part.Transparency=0;c.part.Color=rec.light:Lerp(WHITE,.95) end
end
-- The burst, right after the freeze (GV:breaking): the crystal is gone at once.
function GV:shatter(rec)
 if rec.broken then return end
 rec.broken=true
 local gem=rec.gem
 local at=gem and gem.Position or rec.part.Position
 local frame=gem and gem.CFrame or rec.part.CFrame
 local size=gem and gem.Size or rec.part.Size
 self:clear(rec)
 local share=Nodes.share(rec.r)
 local reduced=self:reduced()
 local serverNow=workspace:GetServerTimeNow()
 local ctx=self.ctx
 local camera=workspace.CurrentCamera
 local near=camera~=nil and (camera.CFrame.Position-at).Magnitude<GV.NEAR_BREAK
 -- Sound first, on the frame of the break.
 if ctx.audio then
  ctx.audio:play('geode_break',at,{level=.85+.25*share,pitch=1.08-.22*share})
  ctx.audio:play('gem_reveal',at,{level=.55+.2*share,pitch=1.1-.15*share})
 end
 if ctx.beat and near and not reduced then pcall(ctx.beat,'HeavySplit',at,serverNow,.8+.7*share) end
 -- The pit lights up.
 local holder=plain(self.folder,'GemBurst',rec.light);holder.Transparency=1;holder.Size=Vector3.one;holder.Position=at
 local flash=Instance.new('PointLight');flash.Color=rec.light;flash.Range=rec.r*7+14;flash.Brightness=9;flash.Shadows=false;flash.Parent=holder
 table.insert(self.flashes,{light=flash,at=os.clock(),life=.9,peak=9})
 if not reduced then
  local grade=Instance.new('ColorCorrectionEffect');grade.Name='GemBreakFlash';grade.Brightness=.07+.05*share;grade.TintColor=WHITE:Lerp(rec.light,.12)
  grade.Parent=Lighting
  table.insert(self.flashes,{grade=grade,at=os.clock(),life=.45,peak=grade.Brightness})
 end
 -- Sparks, streaks and glitter that hangs in the air.
 local weight=.6+.9*share
 local quick=emitter(holder,'BurstSparks')
 quick.Texture=SPARKLE;quick.LightEmission=1;quick.Brightness=2.6;quick.Color=ColorSequence.new(WHITE,rec.color)
 quick.Size=seq(.3,0);quick.Lifetime=NumberRange.new(.2,.45);quick.Speed=NumberRange.new(30,60);quick.SpreadAngle=Vector2.new(180,180)
 quick.Drag=4;quick.Acceleration=Vector3.new(0,-24,0);quick.Shape=Enum.ParticleEmitterShape.Sphere
 quick:Emit(math.floor(70*weight))
 local streaks=emitter(holder,'BurstStreaks')
 streaks.Texture=SPARKLE;streaks.LightEmission=1;streaks.Brightness=2;streaks.Color=ColorSequence.new(WHITE,rec.color)
 streaks.Squash=NumberSequence.new(-2.2);streaks.Orientation=Enum.ParticleOrientation.VelocityParallel
 streaks.Size=seq(.2,0);streaks.Lifetime=NumberRange.new(.3,.6);streaks.Speed=NumberRange.new(24,44);streaks.SpreadAngle=Vector2.new(180,180);streaks.Drag=3
 streaks:Emit(math.floor(40*weight))
 local glitter=emitter(holder,'BurstGlitter')
 glitter.Texture=SPARKLE;glitter.LightEmission=1;glitter.Brightness=1.6;glitter.Color=ColorSequence.new(rec.light,rec.color)
 glitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.1,.14),NumberSequenceKeypoint.new(.8,.09),NumberSequenceKeypoint.new(1,0)})
 glitter.Lifetime=NumberRange.new(2,3.6);glitter.Speed=NumberRange.new(5,14);glitter.SpreadAngle=Vector2.new(180,180)
 glitter.Drag=3;glitter.Acceleration=Vector3.new(0,-.8,0);glitter.Rotation=NumberRange.new(0,360);glitter.RotSpeed=NumberRange.new(-120,120)
 glitter:Emit(math.floor(60*weight))
 task.delay(4,function() holder:Destroy() end)
 if ctx.effects then
  pcall(ctx.effects.ImpactParticles,at,rec.color,.6+.6*share,'CrystalBreak',nil,rec.light,nil,1.3)
  pcall(ctx.effects.Pulse,at-Vector3.yAxis*size.Y*.4,rec.light,.5,(8+10*share)*(reduced and .6 or 1),.6)
 end
 -- Shards of the crystal fly out and fall.
 if not reduced then
  local R=Random.new()
  for _=1,math.floor(8+12*share) do
   local s=rec.r*R:NextNumber(.18,.38)
   local shard=plain(self.folder,'GemShard',rec.color:Lerp(WHITE,R:NextNumber(0,.3)),Enum.Material.Glass)
   shard.Size=Vector3.new(s*R:NextNumber(.5,1),s*R:NextNumber(.8,1.6),s*R:NextNumber(.3,.7));shard.Transparency=.15
   local from=frame:PointToWorldSpace(R:NextUnitVector()*size*.3)
   local out=(from-at).Magnitude>.05 and (from-at).Unit or R:NextUnitVector()
   table.insert(self.shards,{part=shard,pos=from,vel=out*R:NextNumber(14,26)+Vector3.new(0,R:NextNumber(10,18),0),
    spin=R:NextUnitVector()*R:NextNumber(6,14),rot=CFrame.Angles(R:NextNumber(0,6),R:NextNumber(0,6),R:NextNumber(0,6)),born=os.clock(),life=R:NextNumber(.9,1.4),size=shard.Size})
  end
 end
end
-- A drone the server sent at a gem: a beam from it to the crystal while it
-- mines, a thin flicker while it warms up. `from` is where it is drawn.
function GV:droneBeam(source,from)
 local id=source:GetAttribute('DroneId')
 if type(id)~='string' then return end
 local target=source:GetAttribute('GemTarget')
 local state=source:GetAttribute('State')
 local rec=type(target)=='string' and target~='' and self.byId[target] or nil
 local b=self.beams[id]
 if not rec or not rec.gem or rec.broken or (state~='Mine' and state~='Warmup') then
  if b and b.on then b.on=false;b.core.Enabled=false;b.glow.Enabled=false;b.sparks.Enabled=false end
  return
 end
 local color=rec.color
 if self.ctx.primary then local ok,c=pcall(self.ctx.primary,source:GetAttribute('Role'));if ok and typeof(c)=='Color3' then color=c end end
 if not b then
  local root=plain(self.folder,'GemBeam',color);root.Transparency=1;root.Size=Vector3.one*.1
  local a0=Instance.new('Attachment');a0.Parent=root
  local a1=Instance.new('Attachment');a1.Parent=root
  local function line(width,t0,t1)
   local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.Segments=1
   beam.Width0=width;beam.Width1=width;beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=2;beam.Transparency=seq(t0,t1);beam.Enabled=false;beam.Parent=root
   return beam
  end
  local sparks=emitter(a1,'GemBeamSparks')
  sparks.Texture=SPARKLE;sparks.LightEmission=1;sparks.Brightness=2;sparks.Size=seq(.25,0)
  sparks.Lifetime=NumberRange.new(.2,.4);sparks.Speed=NumberRange.new(6,12);sparks.SpreadAngle=Vector2.new(80,80);sparks.Acceleration=Vector3.new(0,-26,0);sparks.Drag=2
  b={root=root,a0=a0,a1=a1,core=line(.16,0,.1),glow=line(.7,.55,.75),sparks=sparks,on=false}
  self.beams[id]=b
 end
 b.seen=os.clock()
 local center=rec.gem.Position
 local dir=from-center
 local to=center+(dir.Magnitude>.1 and dir.Unit or Vector3.yAxis)*math.min(rec.gem.Size.X,rec.gem.Size.Z)*.35
 b.a0.WorldPosition=from;b.a1.WorldPosition=to
 local mining=state=='Mine'
 b.on=true
 b.core.Color=ColorSequence.new(WHITE,color:Lerp(WHITE,.4));b.glow.Color=ColorSequence.new(color,rec.color)
 b.core.Enabled=true
 b.core.Width0=mining and .16 or .04;b.core.Width1=b.core.Width0
 b.glow.Enabled=mining
 b.sparks.Color=ColorSequence.new(WHITE,rec.color)
 b.sparks.Enabled=mining and not self:reduced()
 b.sparks.Rate=mining and 16 or 0
 b.core.Transparency=mining and seq(0,.1) or seq(.4+.4*math.random(),.8)
end
function GV:update()
 local clock=os.clock()
 local dt=math.min(.1,clock-(self.last or clock));self.last=clock
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position or Vector3.zero
 local reduced=self:reduced()
 for part,rec in pairs(self.records) do
  if not part.Parent then self:remove(part)
  elseif rec.broken then -- (gone; the record goes with its part)
  elseif (part.Position-eye).Magnitude>GV.FAR and not rec.gem then -- (built when someone comes near)
  elseif not rec.gem then
   if self.ready and clock>=rec.retry then rec.retry=clock+.5;self:build(rec) end
  elseif (part:GetAttribute('BrokenAt') or 0)>0 then self:breaking(rec)
  elseif (part.Position-eye).Magnitude<=GV.FAR then
   local stage=part:GetAttribute('Stage') or 0
   while rec.stage<stage do rec.stage+=1;self:stageUp(rec,rec.stage) end
   local hits=part:GetAttribute('HitSerial') or 0
   if hits~=rec.hits then rec.hits=hits;self:hit(rec) end
   local loose=part:GetAttribute('Loose')==true
   local grip=part:GetAttribute('Grip') or 3
   -- The knock springs back (stiff, a little bounce).
   rec.joltV+=(-rec.jolt*220-rec.joltV*15)*dt;rec.jolt+=rec.joltV*dt
   rec.hopV+=(-rec.hop*260-rec.hopV*16)*dt;rec.hop+=rec.hopV*dt
   local moving=rec.jolt.Magnitude>1e-3 or rec.joltV.Magnitude>1e-3 or math.abs(rec.hop)>1e-3
   local shiver=not loose and grip<=2 and not reduced
   if loose or shiver or moving or stage>0 or rec.placedAt~=part.CFrame then
    rec.placedAt=part.CFrame
    local wobble=CFrame.identity
    if shiver then
     -- Two cells left: it shivers, now and then a harder shudder.
     local t=clock*34+rec.seed
     local burst=math.max(0,math.sin(clock*2.1+rec.seed))^8
     local amp=.012+.05*burst
     wobble=CFrame.Angles(math.noise(t,1.3)*amp,math.noise(2.7,t)*amp,math.noise(t,4.1)*amp)
    end
    local cf=part.CFrame*CFrame.new(0,rec.hop,0)*CFrame.Angles(rec.jolt.X,rec.jolt.Y,rec.jolt.Z)*wobble
    rec.gem.CFrame=cf
    rec.core.CFrame=cf
    for _,c in ipairs(rec.cracks) do c.part.CFrame=cf*c.rel end
   end
   -- Glow by stage, breathing, flashing at each hit.
   local glow=GV.GLOW
   local flash=math.max(0,1-(clock-(rec.flashAt or -10))/.35)
   local breathe=.5+.5*math.sin(clock*(2+stage*1.6)+rec.seed)
   local bright=glow.light[stage+1]*(.8+.2*breathe)+flash*2.5*(stage+1)/2
   rec.pl.Enabled=bright>.02
   rec.pl.Brightness=bright
   rec.core.Transparency=math.clamp(glow.core[stage+1]-.08*breathe*math.min(stage,1)-flash*.35,0,1)
   rec.sparkle.Rate=reduced and 0 or glow.rate[stage+1]
   if stage>0 then
    local t=math.clamp(.25-.2*breathe-flash*.25,0,1)
    for _,c in ipairs(rec.cracks) do c.part.Transparency=t end
   end
  end
 end
 -- Shards: a hand-flown fall, spinning, shrinking away at the end.
 for i=#self.shards,1,-1 do
  local s=self.shards[i]
  local age=clock-s.born
  if age>=s.life then s.part:Destroy();table.remove(self.shards,i)
  else
   s.vel+=Vector3.new(0,-60,0)*dt;s.pos+=s.vel*dt
   s.rot=s.rot*CFrame.Angles(s.spin.X*dt,s.spin.Y*dt,s.spin.Z*dt)
   local k=math.clamp((s.life-age)/(s.life*.35),0,1)
   s.part.Size=s.size*k
   s.part.CFrame=CFrame.new(s.pos)*s.rot
  end
 end
 for i=#self.flashes,1,-1 do
  local f=self.flashes[i]
  local u=(clock-f.at)/f.life
  if u>=1 then
   if f.light then f.light.Brightness=0 end
   if f.grade then f.grade:Destroy() end
   table.remove(self.flashes,i)
  else
   local v=f.peak*(1-u)^2
   if f.light then f.light.Brightness=v end
   if f.grade then f.grade.Brightness=v end
  end
 end
 -- Beams of drones no longer drawn.
 for id,b in pairs(self.beams) do
  if clock-(b.seen or 0)>1 then b.root:Destroy();self.beams[id]=nil end
 end
end
function GV:destroy()
 self.closed=true
 for _,c in ipairs(self.connections) do c:Disconnect() end
 for part in pairs(self.records) do self:remove(part) end
 for _,f in ipairs(self.flashes) do if f.grade then f.grade:Destroy() end end
 self.folder:Destroy()
end

return GV
