-- The item loop's things in the world (Items; docs/ITEM_LOOP.md), drawn from
-- the parts the server keeps in workspace.ItemDrops (Server scene.itemRoll,
-- scene.itemUse, scene.itemBoom):
--   * a loose item pops out of the rock it came from (From), then bobs and
--     turns where it landed, a lit fuse on top, until someone walks over it
--     (TakenAt): then it flies into their hands;
--   * a thrown bomb (Bomb) arcs from the hand (From, ThrowAt) to where it
--     sticks (To, LandAt), squashes, and blinks faster and faster, ticking,
--     swells in its last moments and goes off (BoomAt / BoomedAt): the
--     bang (V:burst).
-- The bang (owner, Nov 29: "sticky grenades have a depressing animation.
-- they should always explode something, or at least launch parts somewhat
-- with force and have unique flashes for rock breaks and particle effects
-- (even if sticky bomb does not break something it should still look cool
-- and do some damage)"): a white flash frame, a green fireball, a dust ring
-- along the ground, sparks and smoke, goo flung out that splats where it
-- lands, chunks of the ground under it thrown with real physics, and every
-- loose piece of rubble near it blown away. Its rock breaking (DigCube Blast)
-- adds its own flash and blown-out rubble (DigCubeView ROLE_FX.J). Each item
-- gives its numbers (Items blast), so a later one is drawn the same way.
-- Only local changes: the server parts stay where the server put them.
local Players=game:GetService('Players')
local V={};V.__index=V
local SOOT=Color3.fromRGB(70,66,66)
local SPARK=Color3.fromRGB(255,176,64)
local WHITE=Color3.new(1,1,1)
local POP=.45 -- seconds a loose item takes to pop out of its rock
local SWELL=.32 -- seconds before the bang it starts to swell
local BLAST={flash={236,255,214},goo={120,220,90},chunks=16,splats=9,push=48,smoke=9,sparks=46}
local function rgb(c) return Color3.fromRGB(c[1],c[2],c[3]) end
local TAKE=.35 -- seconds it takes to fly into your hands
-- The newer items' looks and shows (Nov 30), filled in at the end.
local MODELS,STRIKES={},{}
-- (Owner, Dec 6: "make sure all the formulas and ITEMS have unique models.
-- dropped items and formulas should have the glow, the spinning things, and
-- particles that ores used to have when they dropped. overall should be lot
-- larger and float".) Each formula its own little thing (FORMULAS), the
-- Sticky Bomb lying loose too (LOOSE; thrown, it is still the server's
-- ball and fuse); loose, every one is drawn LOOSE_SCALE times bigger,
-- FLOAT studs up off the ground, bobbing and turning, in the dropped ore's
-- aura (V:aura: a breathing halo, a light, rising motes, twinkles, two
-- rings of lit beads spinning round it on tilted orbits, a comet of
-- sparkles while it pops out, a burst of twinkles as it lands).
local FORMULAS,LOOSE={},{}
local LOOSE_SCALE=2.1
local FLOAT=2.2

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function piece(parent,name,size,color,shape)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
local function arc(from,to,u)
 local height=3+.24*Vector3.new(to.X-from.X,0,to.Z-from.Z).Magnitude
 return from:Lerp(to,u)+Vector3.yAxis*height*4*u*(1-u)
end

function V.new(ctx)
 local self=setmetatable({ctx=ctx,views={},bursts={},afters={},shake=0,offset=Vector3.zero},V)
 local fx=Instance.new('Folder');fx.Name='ItemFX';fx.Parent=ctx.parent or workspace
 self.fx=fx
 return self
end
function V:reduced() return self.ctx.reduced~=nil and self.ctx.reduced()==true end
function V:play(name,at,opts) if self.ctx.audio then self.ctx.audio:play(name,at,opts) end end
function V:item(part)
 local Items=self.ctx.items
 return Items and Items.ITEMS[part:GetAttribute('ItemKind') or ''] or nil
end

function V:track(part)
 local item=self:item(part)
 local v={part=part,bomb=part:GetAttribute('Bomb')==true,home=part.Position,color=part.Color,size=part.Size,
  radius=part:GetAttribute('Radius') or (item and item.radius) or 6}
 -- The fuse: a short dark stub with a lit tip.
 v.stub=piece(self.fx,'Fuse',Vector3.new(.16,.45,.16),SOOT)
 v.tip=piece(self.fx,'Spark',Vector3.one*.24,SPARK,Enum.PartType.Ball);v.tip.Material=Enum.Material.Neon
 local glow=Instance.new('PointLight');glow.Color=v.color;glow.Range=8;glow.Brightness=.8;glow.Shadows=false;glow.Parent=v.tip
 v.glow=glow
 v.kind=part:GetAttribute('ItemKind')
 v.item=item
 -- The newer items are drawn as their own little things (MODELS); the
 -- server's ball stays put, unseen here. A formula and a loose Sticky Bomb
 -- have theirs too (FORMULAS, LOOSE).
 v.source=part:GetAttribute('Source')==true
 local model
 if v.source then model=FORMULAS[v.kind] or FORMULAS.Sticky
 elseif v.bomb then model=MODELS[v.kind]
 else model=LOOSE[v.kind] or MODELS[v.kind] end
 if model then
  v.bits=model(self,v)
  part.LocalTransparencyModifier=1
  v.stub.Transparency=1;v.tip.Transparency=1
 end
 if not v.bomb then v.aura=self:aura(v) end
 self.views[part]=v
 return v
end
function V:untrack(part,v)
 v.stub:Destroy();v.tip:Destroy()
 if v.aura then v.aura.anchor:Destroy();for _,r in ipairs(v.aura.rings) do r.part:Destroy() end end
 if v.puddle then v.puddle:Destroy() end
 if v.bits then for _,b in ipairs(v.bits) do b.part:Destroy() end end
 if v.s and v.s.trash then for _,x in ipairs(v.s.trash) do if typeof(x)=='Instance' then x:Destroy() end end end
 self.views[part]=nil
end
-- Puts the item (and its fuse, pointing `up`) at `cf`.
function V:place(v,cf,scale,clock)
 if v.bits then
  clock=clock or os.clock()
  local k=math.max(scale,.04)
  for _,b in ipairs(v.bits) do
   local off=b.off
   if b.spin then off=(b.tilt or CFrame.identity)*CFrame.Angles(0,clock*b.spin*(v.spinUp or 1),0)*off end
   if b.fin then off=off*CFrame.Angles(0,0,(v.open or 0)*b.fin) end
   b.part.Size=b.size*k
   b.part.CFrame=cf*CFrame.new(off.Position*k)*off.Rotation
  end
  return
 end
 local part=v.part
 part.Size=v.size*scale
 part.CFrame=cf
 local r=v.size.Y*scale*.5
 v.stub.Size=Vector3.new(.16,.45,.16)*math.max(scale,.05)
 v.stub.CFrame=cf*CFrame.new(0,r+.15*scale,0)
 v.tip.Size=Vector3.one*.24*math.max(scale,.05)
 v.tip.CFrame=cf*CFrame.new(0,r+.42*scale,0)
end

function V:stepLoose(v,serverNow,clock)
 local part=v.part
 -- (A formula from a geode is a glowing vial standing up: no fuse.)
 if part:GetAttribute('Source') then v.stub.Transparency=1;v.tip.Transparency=1 end
 local born=part:GetAttribute('BornAt') or serverNow
 local from=part:GetAttribute('From')
 local age=serverNow-born
 local taken=part:GetAttribute('TakenAt')
 local pos
 -- (It floats: FLOAT studs over where the server put it.)
 local home=v.home+Vector3.yAxis*FLOAT
 local flying=typeof(from)=='Vector3' and age<POP
 if flying then
  pos=arc(from,home,ease(age/POP))
 else
  local bob=self:reduced() and 0 or .35*math.sin(clock*2.4+v.home.X)
  pos=home+Vector3.yAxis*bob
 end
 if not flying and not v.settled then
  v.settled=true
  -- Landed in the air where it floats: a burst of twinkles and a chime.
  if v.aura and age<POP+.5 and not self:reduced() then v.aura.twinkle:Emit(16);v.aura.motes:Emit(8) end
  if age<POP+.5 then self:play('gem_land',pos,{level=.35,pitch=v.source and 1.1 or 1.5}) end
 end
 local scale=math.clamp(age/.2,.3,1)*LOOSE_SCALE
 local fade=0
 if taken and not v.toldTaken then
  v.toldTaken=true
  -- (Yours: the screen's toolbar or BAY button catches it, CrewView.)
  local who=Players:GetPlayerByUserId(part:GetAttribute('TakenBy') or 0)
  if who==Players.LocalPlayer and self.ctx.taken then pcall(self.ctx.taken,v.kind,v.source,pos,v.color) end
 end
 if taken then
  -- Into the taker's hands, shrinking.
  local u=math.clamp((serverNow-taken)/TAKE,0,1)
  local who=Players:GetPlayerByUserId(part:GetAttribute('TakenBy') or 0)
  local character=who and who.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if root then pos=pos:Lerp(root.Position+Vector3.yAxis*.5,ease(u)) end
  scale*=1-.8*u
  fade=u
  if not v.tookSound and part:GetAttribute('Source') then
   self:play('upgrade',pos,{level=who==Players.LocalPlayer and .8 or .3,pitch=1.1})
  end
  if not v.tookSound then
   v.tookSound=true
   local mine=who==Players.LocalPlayer
   self:play('crystal_release_tink',pos,{level=mine and .7 or .25,pitch=1.5})
  end
 end
 local spin=self:reduced() and 0 or clock*1.6
 self:place(v,CFrame.new(pos)*CFrame.Angles(0,spin,0),scale,clock)
 if v.aura then self:stepAura(v,pos,scale,clock,flying,fade) end
 if part:GetAttribute('Source') or v.bits then return end
 v.tip.Transparency=.5*(1+math.sin(clock*9))*.4
end

function V:stepBomb(v,serverNow,clock,dt)
 local part=v.part
 local item=self:item(part)
 if STRIKES[v.kind] then
  v.s=v.s or {trash={}}
  STRIKES[v.kind](self,v,serverNow,clock,dt or 1/60)
  return
 end
 local throwAt=part:GetAttribute('ThrowAt') or serverNow
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 local from=part:GetAttribute('From')
 local to=part:GetAttribute('To') or v.home
 if part:GetAttribute('BoomedAt') or serverNow>=boomAt then
  if not v.boomed then v.boomed=true;self:burst(to,v.radius,v.color,item and item.blast,part:GetAttribute('Normal'))
   if v.puddle then v.puddle:Destroy();v.puddle=nil end
  end
  part.Transparency=1;v.stub.Transparency=1;v.tip.Transparency=1;v.glow.Enabled=false
  return
 end
 if not v.thrown then
  v.thrown=true
  self:play('jav_whoosh',typeof(from)=='Vector3' and from or to,{level=.5,pitch=1.6})
 end
 if serverNow<landAt and typeof(from)=='Vector3' then
  local u=math.clamp((serverNow-throwAt)/math.max(.05,landAt-throwAt),0,1)
  local spin=clock*14
  self:place(v,CFrame.new(arc(from,to,u))*CFrame.Angles(spin,spin*.6,0),1)
  return
 end
 if not v.landed then
  v.landed=true;v.landedAt=clock
  self:play('jav_stick',to,{level=.6,pitch=1.4})
  self:play('tool_stick',to,{level=.7,pitch=.9})
  -- It splats as it sticks: a flat puddle of goo round it.
  local puddle=piece(self.fx,'Goo',Vector3.new(.08,.1,.1),v.color:Lerp(SOOT,.25),Enum.PartType.Cylinder)
  local floor=self:ground(to)
  puddle.CFrame=CFrame.new(floor+Vector3.yAxis*.09)*CFrame.Angles(0,0,math.rad(90))
  puddle.Transparency=.15
  v.puddle=puddle
 end
 -- Stuck: a squash on landing, then a blink that quickens to the bang.
 local since=clock-v.landedAt
 local squash=1-.3*math.exp(-since*9)*math.cos(since*30)
 local fuse=item and item.fuse or math.max(.1,boomAt-landAt)
 local k=math.clamp(1-(boomAt-serverNow)/fuse,0,1)
 local rate=2.5+9*k*k
 v.phase=(v.phase or 0)+rate*(clock-(v.lastClock or clock))
 v.lastClock=clock
 local lit=(v.phase%1)<.45
 if lit and not v.wasLit then
  self:play('click',to,{level=.35+.4*k,pitch=1.1+.9*k})
 end
 v.wasLit=lit
 part.Color=lit and v.color:Lerp(WHITE,.65) or v.color
 v.glow.Brightness=lit and 2.5 or .4
 -- Its last moments: it swells, near white, trembling, and whines up.
 local swell=math.clamp(1-(boomAt-serverNow)/SWELL,0,1)
 local grow=1+.75*swell*swell
 if swell>0 then
  if not v.swelled then v.swelled=true;self:play('ignite',to,{level=.75,pitch=1.3}) end
  part.Color=v.color:Lerp(WHITE,.35+.6*swell*((math.floor(clock*40)%2==0) and 1 or .5))
  v.glow.Brightness=2.5+6*swell;v.glow.Range=8+10*swell
 end
 if v.puddle then
  local d=math.min(2.6,.4+since*9)
  v.puddle.Size=Vector3.new(.08,d+.6*swell,d+.6*swell)
 end
 local shiver=swell>0 and not self:reduced() and Vector3.new(math.sin(clock*90),0,math.cos(clock*83))*.07*swell or Vector3.zero
 local cf=CFrame.new(to+shiver)*CFrame.new(0,v.size.Y*.5*squash*grow-.15,0)
 v.part.Size=Vector3.new(v.size.X*(2-squash),v.size.Y*squash,v.size.Z*(2-squash))*grow
 v.part.CFrame=cf
 local r=v.size.Y*squash*grow*.5
 v.stub.CFrame=cf*CFrame.new(0,r+.15,0)
 v.tip.CFrame=cf*CFrame.new(0,r+.42,0)
 v.tip.Transparency=lit and 0 or .4
end

-- The ground under a point: its surface and colour (rock, grass, a plot).
function V:ground(at)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={self.fx}
 local drops=workspace:FindFirstChild('ItemDrops');if drops then table.insert(skip,drops) end
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(skip,p.Character) end end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(at+Vector3.yAxis*4,Vector3.yAxis*-24,params)
 if hit then return hit.Position,hit.Instance.Color,hit.Normal end
 return at,SOOT,Vector3.yAxis
end
local function emitter(parent,spec)
 local e=Instance.new('ParticleEmitter');e.Rate=0;e.Enabled=true
 e.Texture=spec.texture or 'rbxasset://textures/particles/sparkles_main.dds'
 e.Color=spec.color;e.Size=spec.size;e.Transparency=spec.tr or NumberSequence.new(0,1)
 e.Lifetime=spec.life;e.Speed=spec.speed;e.SpreadAngle=Vector2.new(180,180)
 e.Acceleration=spec.accel or Vector3.zero;e.Drag=spec.drag or 0;e.LightEmission=spec.light or 0;e.LightInfluence=spec.light and 0 or 1
 e.RotSpeed=NumberRange.new(-120,120);e.Rotation=NumberRange.new(0,360)
 e.Parent=parent
 return e
end
function V:burst(at,radius,color,blast,normal)
 blast=blast or BLAST
 local reduced=self:reduced()
 local goo=blast.goo and rgb(blast.goo) or color
 local flash=blast.flash and rgb(blast.flash) or color:Lerp(WHITE,.7)
 local ground,groundColor=self:ground(at)
 local up=typeof(normal)=='Vector3' and normal.Magnitude>.5 and normal.Unit or Vector3.yAxis
 local clock=os.clock()
 local b={at=clock,pos=at,radius=radius,bits={},splats={},chunks={}}
 -- The flash frame: a white core bigger than the bomb, gone in a blink.
 b.core=piece(self.fx,'BlastCore',Vector3.one*radius*.9,flash,Enum.PartType.Ball)
 b.core.Material=Enum.Material.Neon;b.core.Position=at
 -- The fireball: the item's colour, swelling past its reach as it fades.
 b.ball=piece(self.fx,'Burst',Vector3.one,goo:Lerp(WHITE,.25),Enum.PartType.Ball)
 b.ball.Material=Enum.Material.Neon;b.ball.Position=at
 b.light=Instance.new('PointLight');b.light.Color=goo:Lerp(WHITE,.3);b.light.Range=math.min(60,radius*5);b.light.Brightness=10;b.light.Shadows=false;b.light.Parent=b.core
 -- A ring of dust and light running out along the ground.
 b.ring=piece(self.fx,'BlastRing',Vector3.new(.2,1,1),flash,Enum.PartType.Cylinder)
 b.ring.Material=Enum.Material.Neon;b.ring.CFrame=CFrame.new(ground+Vector3.yAxis*.25)*CFrame.Angles(0,0,math.rad(90))
 b.ground=ground
 -- Sparks and smoke, in one burst each.
 local holder=piece(self.fx,'BlastFX',Vector3.one*.2,goo);holder.Transparency=1;holder.Position=at+up*.4
 b.holder=holder
 if not reduced then
  local sparks=emitter(holder,{color=ColorSequence.new(WHITE,goo),size=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,0)}),
   life=NumberRange.new(.35,.8),speed=NumberRange.new(28,62),accel=Vector3.new(0,-45,0),drag=2.5,light=1})
  sparks:Emit(blast.sparks or 40)
  local smoke=emitter(holder,{texture='rbxasset://textures/particles/smoke_main.dds',color=ColorSequence.new(goo:Lerp(SOOT,.55),SOOT:Lerp(WHITE,.35)),
   size=NumberSequence.new({NumberSequenceKeypoint.new(0,radius*.35),NumberSequenceKeypoint.new(1,radius*.9)}),
   tr=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,1)}),life=NumberRange.new(1.1,1.9),speed=NumberRange.new(4,10),accel=Vector3.new(0,5,0),drag=2.2})
  smoke:Emit(blast.smoke or 8)
 end
 -- Goo flung out: blobs that fly, splat flat where they land and fade.
 for i=1,(reduced and 3 or blast.splats or 8) do
  local a=(i/(blast.splats or 8))*math.pi*2+math.random()*.6
  local blob=piece(self.fx,'GooBlob',Vector3.one*(.35+math.random()*.3),goo,Enum.PartType.Ball)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  table.insert(b.splats,{part=blob,pos=at+up*.5,vel=out*(12+math.random()*16)+Vector3.yAxis*(14+math.random()*14),size=blob.Size.X})
 end
 -- Chunks of the ground under it, thrown hard with real physics.
 local chunkColor=groundColor or SOOT
 for i=1,(reduced and 4 or blast.chunks or 12) do
  local s=.35+math.random()*.8
  local c=Instance.new('Part');c.Name='BlastChunk';c.Anchored=false;c.CanCollide=true;c.CanQuery=false;c.CanTouch=false
  c.Size=Vector3.new(s,s*(.6+math.random()*.6),s*(.7+math.random()*.5));c.Material=Enum.Material.Slate
  c.Color=(i%4==0 and goo or chunkColor):Lerp(SOOT,math.random()*.35);c.CastShadow=true
  c.CustomPhysicalProperties=PhysicalProperties.new(.6,.5,.25)
  local a=math.random()*math.pi*2
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  c.CFrame=CFrame.new(at+up*.6+out*math.random()*radius*.25)*CFrame.Angles(math.random()*6,math.random()*6,math.random()*6)
  c.Parent=self.fx
  c.AssemblyLinearVelocity=out*(14+math.random()*22)+Vector3.yAxis*(30+math.random()*26)
  c.AssemblyAngularVelocity=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*28
  table.insert(b.chunks,{part=c,size=c.Size})
 end
 -- It does something to what is near it: loose rubble and drops are
 -- blown away from it (only parts this client moves; the rest ignore it).
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={self.fx}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(skip,p.Character) end end
 params.FilterDescendantsInstances=skip
 local pushed=0
 local ok,near=pcall(function() return workspace:GetPartBoundsInRadius(at,radius*1.8,params) end)
 if ok then
  for _,part in ipairs(near) do
   if pushed>=60 then break end
   if not part.Anchored and part:IsA('BasePart') and part.AssemblyRootPart==part and part:GetMass()<200 then
    local d=part.Position-at
    local k=math.clamp(1-d.Magnitude/(radius*1.8),.25,1)
    local out=Vector3.new(d.X,0,d.Z)
    out=out.Magnitude>.05 and out.Unit or Vector3.xAxis
    part.AssemblyLinearVelocity+=(out*(blast.push or 40)*k+Vector3.yAxis*(blast.push or 40)*.9*k)
    part.AssemblyAngularVelocity+=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*20*k
    pushed+=1
   end
  end
 end
 table.insert(self.bursts,b)
 self:play('synth_explosion',at,{level=1,pitch=1.05})
 self:play('geode_break',at,{level=.9,pitch=.8})
 self:play('rock_clack',at,{level=.8,pitch=.6})
 self:play('wx_rock_fly',at,{level=.6,pitch=1.1})
 local me=Players.LocalPlayer
 local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
 if root and not reduced then
  local d=(root.Position-at).Magnitude
  self.shake=math.max(self.shake,math.clamp(1.4-d/(radius*4),0,1.4))
 end
end
local function fade(u) return math.clamp(u,0,1) end
function V:stepBursts(clock,dt)
 for i=#self.bursts,1,-1 do
  local b=self.bursts[i]
  local age=clock-b.at
  -- The flash frame: full for two frames, gone in a tenth of a second.
  if b.core then
   local u=fade((age-.035)/.09)
   b.core.Size=Vector3.one*b.radius*(.9+.4*u)
   b.core.Transparency=u
   b.light.Brightness=10*(1-fade(age/.45))
   if age>.5 then b.core:Destroy();b.core=nil end
  end
  if b.ball then
   local u=fade(age/.42)
   b.ball.Size=Vector3.one*(1+(b.radius*2.3-1)*ease(u))
   b.ball.Transparency=.1+.9*u
   if u>=1 then b.ball:Destroy();b.ball=nil end
  end
  if b.ring then
   local u=fade(age/.5)
   local d=1+b.radius*3.4*ease(u)
   b.ring.Size=Vector3.new(.12,d,d)
   b.ring.Transparency=.25+.75*u
   if u>=1 then b.ring:Destroy();b.ring=nil end
  end
  for _,g in ipairs(b.splats) do
   if not g.landed then
    g.vel+=Vector3.new(0,-70,0)*dt
    local pos=g.pos+g.vel*dt
    if g.vel.Y<0 and pos.Y<=b.ground.Y+.12 then
     -- Splat: flat on the ground where it came down.
     g.landed=clock;pos=Vector3.new(pos.X,b.ground.Y+.07+math.random()*.03,pos.Z)
     g.part.Shape=Enum.PartType.Cylinder
     g.part.Size=Vector3.new(.06,g.size*2.4,g.size*2.4)
     g.part.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.rad(90))
    else
     g.pos=pos;g.part.CFrame=CFrame.new(pos)
    end
   else
    g.part.Transparency=fade((clock-g.landed-1.6)/1.4)
   end
  end
  for _,c in ipairs(b.chunks) do
   local u=fade((age-2.6)/.8)
   if u>0 and c.part.Parent then c.part.Size=c.size*math.max(.05,1-u) end
  end
  if age>3.6 then
   if b.core then b.core:Destroy() end
   if b.ball then b.ball:Destroy() end
   if b.ring then b.ring:Destroy() end
   b.holder:Destroy()
   for _,g in ipairs(b.splats) do g.part:Destroy() end
   for _,c in ipairs(b.chunks) do c.part:Destroy() end
   table.remove(self.bursts,i)
  end
 end
 -- The shake, as a difference on the camera offset (other code moves it too).
 local me=Players.LocalPlayer
 local humanoid=me and me.Character and me.Character:FindFirstChildOfClass('Humanoid')
 local want=Vector3.zero
 if self.shake>.01 then
  local k=self.shake*.55
  want=Vector3.new(math.sin(clock*61)*k,math.sin(clock*53+1)*k,math.sin(clock*47+2)*k*.5)
  self.shake*=math.exp(-dt*6)
 else self.shake=0 end
 if humanoid then
  if self.shook and self.shook~=humanoid then self.offset=Vector3.zero end
  humanoid.CameraOffset+=want-self.offset
  self.offset=want;self.shook=humanoid
 end
end

function V:update()
 local clock=os.clock()
 local dt=math.clamp(clock-(self.clock or clock),0,1/20);self.clock=clock
 local folder=self.folder
 if not folder or not folder.Parent then folder=workspace:FindFirstChild('ItemDrops');self.folder=folder end
 local serverNow=workspace:GetServerTimeNow()
 local seen={}
 if folder then
  for _,part in ipairs(folder:GetChildren()) do
   if part:IsA('BasePart') then
    seen[part]=true
    local v=self.views[part] or self:track(part)
    if v.bomb then self:stepBomb(v,serverNow,clock,dt) else self:stepLoose(v,serverNow,clock) end
   end
  end
 end
 for part,v in pairs(self.views) do if not seen[part] then self:untrack(part,v) end end
 self:stepAfters(clock,dt)
 self:stepBursts(clock,dt)
end
------------------------------------------------------------------ newer items
-- The newer items (Items; owner, Nov 30: "add more items ... make sure they
-- look and feel phenonomal. add the orabital laser and ramiels laser as
-- functionally different items, and alos others ... mainly focus and
-- particles and feel"). Research: docs/ITEM_FEEL.md. Each is a small thing
-- of its own (MODELS) and a show in beats (STRIKES), timed off the server's
-- LandAt/BoomAt so the ground the server breaks goes on the beat drawn:
--   anticipation (pumps, wind-up, charge, a sight), one sharp hit (a flash
--   frame and a light spike, never a full-screen flash), follow-through
--   (dust, embers, glow cooling, rubble left behind).
-- Shake is a trauma that decays, felt only near it (V:kick).
local STEEL=Color3.fromRGB(96,100,108)
local DARK=Color3.fromRGB(40,42,50)
local COPPER=Color3.fromRGB(206,132,76)
local VOID=Color3.fromRGB(14,8,22)
local FIRE='rbxasset://textures/particles/fire_main.dds'
local SMOKE='rbxasset://textures/particles/smoke_main.dds'
local SPARKLE='rbxasset://textures/particles/sparkles_main.dds'
local VERTICAL=CFrame.Angles(0,0,math.pi/2) -- a cylinder standing up
local function neon(parent,name,size,color,shape)
 local p=piece(parent,name,size,color,shape);p.Material=Enum.Material.Neon;return p
end
local function bit(list,part,off,size,extra)
 local b={part=part,off=off,size=size}
 if extra then for k,x in pairs(extra) do b[k]=x end end
 table.insert(list,b)
 return b
end
local function smooth(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local function pulse(t,len) if t<0 or t>len then return 0 end;return 1-t/len end

-- Little things, about a stud and a half across, centred on their middle.
MODELS.Quake=function(self,v)
 local b={}
 bit(b,piece(self.fx,'StakeShaft',Vector3.one,STEEL,Enum.PartType.Cylinder),VERTICAL,Vector3.new(1.5,.3,.3))
 bit(b,piece(self.fx,'StakeHead',Vector3.one,DARK,Enum.PartType.Cylinder),CFrame.new(0,.8,0)*VERTICAL,Vector3.new(.28,.76,.76))
 v.glowBit=bit(b,neon(self.fx,'StakeBand',Vector3.one,v.color,Enum.PartType.Cylinder),CFrame.new(0,.28,0)*VERTICAL,Vector3.new(.16,.4,.4))
 bit(b,neon(self.fx,'StakeBand2',Vector3.one,v.color,Enum.PartType.Cylinder),CFrame.new(0,-.1,0)*VERTICAL,Vector3.new(.1,.38,.38))
 bit(b,piece(self.fx,'StakeTip',Vector3.one,STEEL),CFrame.new(0,-.78,0)*CFrame.Angles(math.rad(45),0,math.rad(45)),Vector3.new(.24,.24,.24))
 return b
end
MODELS.Tesla=function(self,v)
 local b={}
 bit(b,piece(self.fx,'CoilBase',Vector3.one,DARK),CFrame.new(0,-.5,0),Vector3.new(.9,.2,.9))
 bit(b,piece(self.fx,'CoilColumn',Vector3.one,COPPER,Enum.PartType.Cylinder),CFrame.new(0,-.05,0)*VERTICAL,Vector3.new(.8,.26,.26))
 v.rings={}
 for i=1,3 do
  local r=piece(self.fx,'CoilWinding',Vector3.one,COPPER,Enum.PartType.Cylinder);r.Material=Enum.Material.Metal
  bit(b,r,CFrame.new(0,-.3+i*.17,0)*VERTICAL,Vector3.new(.07,.52,.52))
  v.rings[i]=r
 end
 bit(b,piece(self.fx,'CoilCrown',Vector3.one,COPPER,Enum.PartType.Ball),CFrame.new(0,.5,0),Vector3.new(.62,.3,.62))
 v.spark=neon(self.fx,'CoilSpark',Vector3.one,v.color,Enum.PartType.Ball)
 bit(b,v.spark,CFrame.new(0,.72,0),Vector3.one*.18)
 return b
end
MODELS.Gravity=function(self,v)
 local b={}
 local core=piece(self.fx,'WellCore',Vector3.one,VOID,Enum.PartType.Ball);core.Reflectance=.25
 v.core=core
 bit(b,core,CFrame.identity,Vector3.one*.78)
 for ring=1,2 do
  local n=ring==1 and 12 or 9
  local radius=ring==1 and .64 or .54
  local tilt=ring==1 and CFrame.Angles(math.rad(22),0,0) or CFrame.Angles(math.rad(-58),0,math.rad(20))
  for i=1,n do
   local a=(i/n)*math.pi*2
   local seg=neon(self.fx,'WellRing',Vector3.one,ring==1 and v.color or v.color:Lerp(WHITE,.4))
   bit(b,seg,CFrame.new(math.cos(a)*radius,0,math.sin(a)*radius)*CFrame.Angles(0,-a,0),Vector3.new(.07,.05,radius*.5),{spin=ring==1 and 2.2 or -3,tilt=tilt})
  end
 end
 return b
end
MODELS.Ramiel=function(self,v)
 local b={}
 local proto=game:GetService('ReplicatedStorage'):FindFirstChild('RamielHull')
 local hull
 if proto and proto:IsA('BasePart') then
  hull=proto:Clone();hull.Anchored=true;hull.CanCollide=false;hull.CanQuery=false;hull.CanTouch=false;hull.Parent=self.fx
  bit(b,hull,CFrame.identity,proto.Size*.42,{spin=.8})
 else
  hull=piece(self.fx,'RamielShard',Vector3.one,Color3.fromRGB(40,110,240),Enum.PartType.Ball);hull.Material=Enum.Material.Glass;hull.Transparency=.15
  bit(b,hull,CFrame.identity,Vector3.new(1,1.4,1),{spin=.8})
 end
 v.hull=hull
 bit(b,neon(self.fx,'RamielSpark',Vector3.one,Color3.fromRGB(255,35,72),Enum.PartType.Ball),CFrame.identity,Vector3.one*.2)
 return b
end
MODELS.Orbital=function(self,v)
 local b={}
 bit(b,piece(self.fx,'BeaconPuck',Vector3.one,DARK,Enum.PartType.Cylinder),VERTICAL,Vector3.new(.34,1,1))
 bit(b,neon(self.fx,'BeaconRim',Vector3.one,v.color,Enum.PartType.Cylinder),CFrame.new(0,.18,0)*VERTICAL,Vector3.new(.04,.8,.8))
 bit(b,piece(self.fx,'BeaconCap',Vector3.one,STEEL,Enum.PartType.Cylinder),CFrame.new(0,.2,0)*VERTICAL,Vector3.new(.06,.62,.62))
 v.lens=neon(self.fx,'BeaconLens',Vector3.one,v.color,Enum.PartType.Ball)
 bit(b,v.lens,CFrame.new(0,.26,0),Vector3.one*.3)
 bit(b,piece(self.fx,'BeaconAntenna',Vector3.one,STEEL,Enum.PartType.Cylinder),CFrame.new(.3,.5,0)*VERTICAL,Vector3.new(.6,.05,.05))
 v.tipLight=neon(self.fx,'BeaconTip',Vector3.one,v.color,Enum.PartType.Ball)
 bit(b,v.tipLight,CFrame.new(.3,.82,0),Vector3.one*.11)
 for i=1,3 do
  local a=i/3*math.pi*2
  bit(b,piece(self.fx,'BeaconFin',Vector3.one,STEEL),CFrame.Angles(0,a,0)*CFrame.new(.48,-.05,0),Vector3.new(.08,.3,.36),{fin=-1.1})
 end
 return b
end

-- After a thing is gone: a step function run every frame until it says done.
function V:after(step)
 table.insert(self.afters,{step=step,at=os.clock()})
end
function V:stepAfters(clock,dt)
 for i=#self.afters,1,-1 do
  local a=self.afters[i]
  local ok,done=pcall(a.step,clock-a.at,dt)
  if not ok or done then table.remove(self.afters,i) end
 end
end
-- Shake: trauma near `at` (felt to `range` studs), decayed by stepBursts.
function V:kick(at,amount,range)
 if self:reduced() then return end
 local me=Players.LocalPlayer
 local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
 if not root then return end
 local d=(root.Position-at).Magnitude
 local k=math.clamp(1-d/(range or 60),0,1)
 self.shake=math.max(self.shake,amount*k)
end
-- A flat ring of light on the ground that opens out and fades.
function V:ring(at,size,life,color,start)
 local r=neon(self.fx,'ItemRing',Vector3.one,color,Enum.PartType.Cylinder)
 self:after(function(age)
  local u=math.clamp(age/life,0,1)
  local d=.5+size*2*(1-(1-u)^3)
  r.Size=Vector3.new(.08,d,d);r.CFrame=CFrame.new(at+Vector3.yAxis*.1)*VERTICAL
  r.Transparency=(start or .3)+(1-(start or .3))*u
  if u>=1 then r:Destroy();return true end
 end)
end
-- A puff of dust here.
function V:dust(at,n,color,size)
 if self:reduced() then return end
 local holder=piece(self.fx,'ItemDust',Vector3.one*.2,SOOT);holder.Transparency=1;holder.Position=at+Vector3.yAxis*.3
 local e=emitter(holder,{texture=SMOKE,color=ColorSequence.new(color or Color3.fromRGB(214,200,180)),
  size=NumberSequence.new({NumberSequenceKeypoint.new(0,size or 1.2),NumberSequenceKeypoint.new(1,(size or 1.2)*2.6)}),
  tr=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,1)}),life=NumberRange.new(.8,1.4),speed=NumberRange.new(4,9),accel=Vector3.new(0,2,0),drag=3})
 e.SpreadAngle=Vector2.new(80,10);e.EmissionDirection=Enum.NormalId.Top
 e:Emit(n)
 game:GetService('Debris'):AddItem(holder,2)
end
-- Sparks from a point (one burst).
function V:sparks(at,n,color,speed)
 if self:reduced() then n=math.ceil(n/4) end
 local holder=piece(self.fx,'ItemSparks',Vector3.one*.2,SOOT);holder.Transparency=1;holder.Position=at
 local e=emitter(holder,{color=ColorSequence.new(WHITE,color),size=NumberSequence.new({NumberSequenceKeypoint.new(0,.32),NumberSequenceKeypoint.new(1,0)}),
  life=NumberRange.new(.25,.6),speed=NumberRange.new((speed or 30)*.5,speed or 30),accel=Vector3.new(0,-40,0),drag=3,light=1})
 e:Emit(n)
 game:GetService('Debris'):AddItem(holder,1.2)
end
-- A hot point flash: a neon ball spike and a light, two frames full then gone.
function V:flash(at,size,color,bright)
 local core=neon(self.fx,'ItemFlash',Vector3.one*size,color:Lerp(WHITE,.6),Enum.PartType.Ball);core.Position=at
 local light=Instance.new('PointLight');light.Color=color;light.Range=size*5;light.Brightness=bright or 6;light.Shadows=false;light.Parent=core
 self:after(function(age)
  local u=math.clamp((age-.035)/.16,0,1)
  core.Size=Vector3.one*size*(1+.6*u);core.Transparency=u;light.Brightness=(bright or 6)*(1-u)
  if u>=1 then core:Destroy();return true end
 end)
end
-- Physical chunks of the ground thrown from `at`.
function V:chunks(at,n,color,up,out)
 if self:reduced() then n=math.min(n,3) end
 for i=1,n do
  local sz=.3+math.random()*.6
  local c=Instance.new('Part');c.Name='ItemChunk';c.Anchored=false;c.CanCollide=true;c.CanQuery=false;c.CanTouch=false
  c.Size=Vector3.new(sz,sz*(.6+math.random()*.5),sz*(.7+math.random()*.4));c.Material=Enum.Material.Slate
  c.Color=color:Lerp(SOOT,math.random()*.35);c.CustomPhysicalProperties=PhysicalProperties.new(.6,.5,.25)
  local a=math.random()*math.pi*2
  local dir=Vector3.new(math.cos(a),0,math.sin(a))
  c.CFrame=CFrame.new(at+Vector3.yAxis*.6+dir*.4)*CFrame.Angles(math.random()*6,math.random()*6,math.random()*6)
  c.Parent=self.fx
  c.AssemblyLinearVelocity=dir*(out or 14)*(.5+math.random())+Vector3.yAxis*(up or 26)*(.6+math.random()*.6)
  c.AssemblyAngularVelocity=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*24
  local size=c.Size
  self:after(function(age)
   local u=math.clamp((age-2.2)/.7,0,1)
   if c.Parent then c.Size=size*math.max(.05,1-u) end
   if u>=1 then c:Destroy();return true end
  end)
 end
end
-- Loose parts near `at` pushed out (k>0) or drawn in with a swirl (k<0).
function V:shove(at,radius,k,swirl)
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(skip,p.Character) end end
 params.FilterDescendantsInstances=skip
 local ok,near=pcall(function() return workspace:GetPartBoundsInRadius(at,radius,params) end)
 if not ok then return end
 local n=0
 for _,part in ipairs(near) do
  if n>=80 then break end
  if not part.Anchored and part.AssemblyRootPart==part and part:GetMass()<200 then
   local d=part.Position-at
   local dist=math.max(.5,d.Magnitude)
   local w=math.clamp(1-dist/radius,.2,1)
   local dir=d/dist
   local v=dir*k*w
   if swirl then v+=Vector3.yAxis:Cross(dir)*swirl*w+Vector3.yAxis*math.abs(k)*.25*w end
   part.AssemblyLinearVelocity=part.AssemblyLinearVelocity:Lerp(v,k<0 and .18 or 1)
   n+=1
  end
 end
end
-- A thrown item in the air: true while it flies (the model arcs, spinning).
function V:flying(v,serverNow,clock)
 local part=v.part
 local throwAt=part:GetAttribute('ThrowAt') or serverNow
 local landAt=part:GetAttribute('LandAt') or serverNow
 local from=part:GetAttribute('From')
 local to=part:GetAttribute('To') or v.home
 if not v.thrown then
  v.thrown=true
  self:play('jav_whoosh',typeof(from)=='Vector3' and from or to,{level=.5,pitch=1.4})
 end
 if serverNow<landAt and typeof(from)=='Vector3' then
  local u=math.clamp((serverNow-throwAt)/math.max(.05,landAt-throwAt),0,1)
  local spin=clock*12
  self:place(v,CFrame.new(arc(from,to,u))*CFrame.Angles(spin,spin*.6,0),1,clock)
  return true
 end
 return false
end
-- A jagged bolt (midpoint displacement, three levels), drawn as thin neon
-- sticks with a faint wide twin: re-cut every few frames while it lives.
local function boltPoints(a,b,rough)
 local pts={a,b}
 local off=(b-a).Magnitude*(rough or .22)
 for _=1,3 do
  local out={pts[1]}
  for i=1,#pts-1 do
   local p,q=pts[i],pts[i+1]
   local m=(p+q)/2+Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*2*off
   table.insert(out,m);table.insert(out,q)
  end
  pts=out;off*=.5
 end
 return pts
end
function V:bolt(a,b,color,width,life,fork)
 local sticks={}
 local function stick(w,t)
  local s=neon(self.fx,'Bolt',Vector3.one,color:Lerp(WHITE,t==0 and .55 or 0))
  s.Transparency=t;table.insert(sticks,{part=s,w=w,t=t})
  return s
 end
 local pts
 local cutAt=-1
 local n=8
 for i=1,n do stick(width,0) end
 for i=1,n do stick(width*3.2,.72) end
 local forks={}
 if fork and not self:reduced() then
  for f=1,fork do forks[f]={at=math.random(2,6),dir=Vector3.new(math.random()-.5,math.random()-.2,math.random()-.5).Unit*(1.5+math.random()*2.5)} end
 end
 local forkSticks={}
 for f=1,#forks do for i=1,4 do forkSticks[#forkSticks+1]=stick(width*.6,0) end end
 self:after(function(age)
  local u=age/life
  if u>=1 then for _,s in ipairs(sticks) do s.part:Destroy() end;return true end
  if age-cutAt>.045 and age<life*.6 then
   cutAt=age;pts=boltPoints(a,b,.2)
   for f,fk in ipairs(forks) do
    local base=pts[math.min(#pts,fk.at)]
    fk.pts=boltPoints(base,base+fk.dir,.3)
   end
  end
  local fade=u<.5 and 0 or (u-.5)/.5
  for i=1,n do
   local p,q=pts[i],pts[i+1]
   for j,k in ipairs({i,i+n}) do
    local s=sticks[k]
    local len=(q-p).Magnitude
    s.part.Size=Vector3.new(s.w,s.w,len+s.w)
    s.part.CFrame=CFrame.lookAt((p+q)/2,q)
    s.part.Transparency=s.t+(1-s.t)*fade
   end
  end
  local k=0
  for _,fk in ipairs(forks) do
   for i=1,4 do
    k+=1
    local s=forkSticks[k]
    local fp=fk.pts
    local p,q=fp[math.min(#fp,i*2-1)],fp[math.min(#fp,i*2+1)]
    s.Size=Vector3.new(width*.6,width*.6,(q-p).Magnitude+.05);s.CFrame=CFrame.lookAt((p+q)/2,q)
    s.Transparency=math.min(1,fade*1.4+.1)
   end
  end
 end)
end
-- A ring of `n` segments laid on the ground round `at` (for waves), re-laid
-- each frame at radius r; each segment sits on the ground under it.
function V:groundRing(n,color)
 local segs={}
 for i=1,n do segs[i]=neon(self.fx,'WaveSeg',Vector3.one,color) end
 return segs
end
function V:layRing(segs,at,r,height,trans,floorY)
 local n=#segs
 for i,s in ipairs(segs) do
  local a=(i/n)*math.pi*2
  local x,z=at.X+math.cos(a)*r,at.Z+math.sin(a)*r
  s.Size=Vector3.new(.35,height,2*math.pi*r/n+.25)
  s.CFrame=CFrame.new(x,(floorY or at.Y)+height*.5,z)*CFrame.Angles(0,-a,0)
  s.Transparency=trans
 end
end

------------------------------------------------------------------ Quake Stake
-- Thrown, it bites in point first. Three pumps, quicker and harder each
-- time (a thud, a puff of dust, a ring, a small shake), then the slam: a
-- flash, a hard shake, and a wall of dust runs out along the ground with
-- the ring; every top cell it passes heaves up and breaks (Server ring,
-- DigCubeView K).
STRIKES.Quake=function(self,v,serverNow,clock,dt)
 local item=v.item
 if self:flying(v,serverNow,clock) then return end
 local part,s=v.part,v.s
 local to=part:GetAttribute('To') or v.home
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 if not s.floor then
  s.floor=self:ground(to)
  self:play('tool_stick',s.floor,{level=.8,pitch=.75});self:play('metal_land',s.floor,{level=.6,pitch=.9})
  self:dust(s.floor,4)
 end
 local floor=s.floor
 local t=serverNow-landAt
 local push=0
 for i,f in ipairs({.2,.47,.72}) do
  local k=t-item.fuse*f
  if k>=0 and not s['p'..i] then
   s['p'..i]=true
   self:play('metal_land',floor,{level=.45+.18*i,pitch=.55+.12*i})
   self:play('stone_land',floor,{level=.5+.15*i,pitch=.6+.1*i})
   self:ring(floor,2+i*1.4,.4,v.color,.35)
   self:dust(floor,2+2*i)
   self:kick(floor,.08+.07*i,40)
  end
  push=math.max(push,pulse(k,.16))
 end
 local slam=serverNow>=boomAt
 if slam and not s.slam then
  s.slam=true
  self:flash(floor+Vector3.yAxis*.6,3,v.color,8)
  self:burst(floor,3.5,v.color,item.blast,Vector3.yAxis)
  self:kick(floor,.75,80)
  self:play('wx_dome_thud',floor,{level=1,pitch=.7});self:play('wx_thunder_near',floor,{level=.7,pitch=.55})
  self:play('rock_clack',floor,{level=.9,pitch=.5})
  -- The wave: a ring of light and a wall of dust running out on the ground.
  local segs=self:groundRing(28,v.color:Lerp(WHITE,.3))
  local dustSegs=self:groundRing(28,Color3.fromRGB(214,196,170))
  for _,d in ipairs(dustSegs) do d.Material=Enum.Material.SmoothPlastic end
  local run=item.radius/item.speed
  local nextPuff=0
  self:after(function(age,_)
   local u=math.clamp(age/run,0,1)
   local r=.8+item.radius*u
   self:layRing(segs,floor,r,.14,.15+.75*u,floor.Y)
   self:layRing(dustSegs,floor,r*.96,1.6*(1-u)+.4,.55+.45*u,floor.Y-.2)
   if age>=nextPuff and u<1 then
    nextPuff=age+.07
    local a=math.random()*math.pi*2
    local at=floor+Vector3.new(math.cos(a)*r,0,math.sin(a)*r)
    self:dust(at,2,nil,1.4)
    if math.random()<.5 then self:chunks(at,1,Color3.fromRGB(150,130,110),20,4) end
   end
   if age>=run+.15 then
    for _,x in ipairs(segs) do x:Destroy() end
    for _,x in ipairs(dustSegs) do x:Destroy() end
    return true
   end
  end)
 end
 -- The stake: bitten in, knocked down a little with each pump, its band
 -- lit on the beat; driven into the ground at the slam, then sinking away.
 local since=slam and serverNow-boomAt or 0
 local sink=slam and math.min(1,since/.08)*.45+math.clamp((since-1)/1.2,0,1)*1.4 or 0
 local tremble=(not slam and t>item.fuse*.75 and not self:reduced()) and Vector3.new(math.sin(clock*80),0,math.cos(clock*71))*.05 or Vector3.zero
 local cf=CFrame.new(floor+tremble+Vector3.yAxis*(.6-.28*push-sink))
 local glow=math.max(push,slam and math.max(0,1-since*1.5) or 0)
 if v.glowBit then v.glowBit.part.Color=v.color:Lerp(WHITE,.6*glow) end
 self:place(v,cf,1,clock)
end

------------------------------------------------------------------ Tesla Coil
-- It lands on its base. Wind-up: its windings light one by one, little arcs
-- crawl over its crown and a whine climbs. Then lightning: a bolt from the
-- crown to the first rock, and on, hop to hop (the server's Hops), each a
-- jagged bolt re-cut every few frames with a fork or two, a white flash and
-- a crack higher than the last. Then it fizzles and folds away.
STRIKES.Tesla=function(self,v,serverNow,clock,dt)
 local item=v.item
 if self:flying(v,serverNow,clock) then return end
 local part,s=v.part,v.s
 local to=part:GetAttribute('To') or v.home
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 if not s.floor then
  s.floor=self:ground(to)
  self:play('metal_land',s.floor,{level=.7,pitch=1.2});self:play('coil_load',s.floor,{level=.8,pitch=1})
 end
 local floor=s.floor
 local crown=floor+Vector3.yAxis*1.3
 local wind=math.clamp((serverNow-landAt)/item.fuse,0,1)
 for i,r in ipairs(v.rings or {}) do
  local lit=wind>=(i-1)/3 or serverNow>=boomAt
  r.Material=lit and Enum.Material.Neon or Enum.Material.Metal
  r.Color=lit and v.color or COPPER
 end
 if v.spark then v.spark.Color=v.color:Lerp(WHITE,.5*wind) end
 -- Crawling arcs on the crown while it winds up.
 if serverNow<boomAt and wind>.2 and clock>=(s.arcAt or 0) and not self:reduced() then
  s.arcAt=clock+.09-.05*wind
  local a=math.random()*math.pi*2
  self:bolt(crown,crown+Vector3.new(math.cos(a)*(.8+wind),math.random()*.6-.4,math.sin(a)*(.8+wind)),v.color,.06,.12,0)
  if math.random()<.5 then self:play('crystal_electric',crown,{level=.25+.3*wind,pitch=1+wind}) end
 end
 -- The hops.
 local hops=s.hops
 if not hops then
  local text=part:GetAttribute('Hops')
  if type(text)=='string' then
   hops={}
   for x,y,z in string.gmatch(text,'(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)') do table.insert(hops,Vector3.new(tonumber(x),tonumber(y),tonumber(z))) end
   s.hops=hops;s.done=0
  end
 end
 if hops then
  while s.done<#hops and serverNow>=boomAt+s.done*item.gap do
   s.done+=1
   local i=s.done
   local from=i==1 and crown or hops[i-1]
   local at=hops[i]
   self:bolt(from,at+Vector3.yAxis*.2,v.color,.14,.4,math.random(1,2))
   self:flash(at+Vector3.yAxis*.3,1.6,v.color,7)
   self:sparks(at+Vector3.yAxis*.3,18,v.color,36)
   self:play('coil_hit',at,{level=.85,pitch=.85+.07*i})
   self:play('crystal_electric',at,{level=.6,pitch=1.1+.05*i})
   self:kick(at,.22,45)
  end
 elseif serverNow>=boomAt and not s.flashed then
  s.flashed=true
  self:flash(crown,2,v.color,6)
 end
 local over=serverNow>=boomAt+item.hops*item.gap+.2
 local fold=over and math.clamp((serverNow-(boomAt+item.hops*item.gap+.2))/.5,0,1) or 0
 if fold>0 and not s.fizz then s.fizz=true;self:sparks(crown,14,v.color,14);self:play('laser_stop',crown,{level=.4,pitch=1.4}) end
 local shiver=(serverNow>=boomAt and not over and not self:reduced()) and Vector3.new(math.sin(clock*90),0,math.cos(clock*77))*.04 or Vector3.zero
 self:place(v,CFrame.new(floor+shiver+Vector3.yAxis*.6*(1-fold)),1-fold*.95,clock)
end

------------------------------------------------------------------ Gravity Well
-- It lands, hops up into the air and its rings spin up. It opens: a black
-- sphere swells with a little overshoot inside a violet rim, a disc of light
-- whirls round it, dust streams in from all round, and the loose rubble
-- near it spirals in. The ground falls in from the edge inward (Server
-- well, DigCubeView W). At the end it pinches to a point, a beat of
-- nothing, then pops: a flash, a ring and everything thrown back out.
STRIKES.Gravity=function(self,v,serverNow,clock,dt)
 local item=v.item
 if self:flying(v,serverNow,clock) then return end
 local part,s=v.part,v.s
 local to=part:GetAttribute('To') or v.home
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 local popAt=boomAt+item.pull
 if not s.floor then
  s.floor=self:ground(to)
  self:play('metal_land',s.floor,{level=.6,pitch=.7})
 end
 local floor=s.floor
 local lift=smooth((serverNow-landAt)/math.max(.1,item.fuse))
 local center=floor+Vector3.yAxis*(.6+2.4*lift)
 v.spinUp=1+6*lift
 local open=serverNow>=boomAt
 if open and not s.opened then
  s.opened=true
  self:play('grow_charge',center,{level=.9,pitch=.55});self:play('orbital_charge',center,{level=.6,pitch=.5})
  self:flash(center,2,v.color,5)
  local void=piece(self.fx,'WellVoid',Vector3.one,VOID,Enum.PartType.Ball);void.Reflectance=0
  local rim=piece(self.fx,'WellRim',Vector3.one,v.color,Enum.PartType.Ball);rim.Material=Enum.Material.ForceField
  local light=Instance.new('PointLight');light.Color=v.color;light.Range=18;light.Brightness=1.2;light.Shadows=false;light.Parent=rim
  local disc=self:groundRing(22,v.color:Lerp(WHITE,.35))
  local field=piece(self.fx,'WellField',Vector3.one*item.radius*2.2,v.color,Enum.PartType.Ball);field.Transparency=1
  local inward
  if not self:reduced() then
   inward=Instance.new('ParticleEmitter');inward.Texture=SPARKLE
   inward.Shape=Enum.ParticleEmitterShape.Sphere;inward.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
   inward.ShapeInOut=Enum.ParticleEmitterShapeInOut.Inward
   inward.Color=ColorSequence.new(v.color:Lerp(WHITE,.5),v.color);inward.LightEmission=1;inward.LightInfluence=0
   inward.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.6,.25),NumberSequenceKeypoint.new(1,0)})
   inward.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.1),NumberSequenceKeypoint.new(1,.4)})
   inward.Speed=NumberRange.new(item.radius*1.1,item.radius*1.4);inward.Lifetime=NumberRange.new(.7,.85)
   inward.Rate=90;inward.Parent=field
   local haze=Instance.new('ParticleEmitter');haze.Texture=SMOKE
   haze.Shape=Enum.ParticleEmitterShape.Sphere;haze.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
   haze.ShapeInOut=Enum.ParticleEmitterShapeInOut.Inward
   haze.Color=ColorSequence.new(Color3.fromRGB(70,40,90));haze.LightInfluence=1
   haze.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,2.2),NumberSequenceKeypoint.new(1,.4)})
   haze.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.4,.75),NumberSequenceKeypoint.new(1,.9)})
   haze.Speed=NumberRange.new(item.radius*1.2);haze.Lifetime=NumberRange.new(.8);haze.Rate=18;haze.Parent=field
  end
  for _,x in ipairs({void,rim,field}) do table.insert(s.trash,x) end
  for _,x in ipairs(disc) do table.insert(s.trash,x) end
  s.void,s.rim,s.disc,s.field,s.light=void,rim,disc,field,light
 end
 if s.void then
  local age=serverNow-boomAt
  local grow=1+.25*math.sin(math.min(1,age/.35)*math.pi)*(1-math.min(1,age/.6))
  local pinch=1-smooth((serverNow-(popAt-.22))/.2)
  local size=2.4*math.min(1,age/.3)*grow*pinch
  s.void.Size=Vector3.one*math.max(.05,size);s.void.Position=center
  s.rim.Size=Vector3.one*math.max(.05,size*1.22);s.rim.Position=center
  s.rim.Transparency=.15+.1*math.sin(clock*12)
  s.light.Brightness=1.4*pinch
  s.field.Position=center
  -- The disc of light whirling round it, tipped a little.
  local n=#s.disc
  local r=size*.95+.4
  for i,seg in ipairs(s.disc) do
   local a=(i/n)*math.pi*2+clock*7
   local p=center+CFrame.Angles(math.rad(18),0,math.rad(8)):VectorToWorldSpace(Vector3.new(math.cos(a)*r,0,math.sin(a)*r))
   seg.Size=Vector3.new(.12,.06,2*math.pi*r/n*.85);seg.CFrame=CFrame.lookAt(p,p+CFrame.Angles(math.rad(18),0,math.rad(8)):VectorToWorldSpace(Vector3.new(-math.sin(a),0,math.cos(a))))
   seg.Transparency=pinch<.5 and 1 or .1
  end
  -- Loose rubble round it drawn in, spiralling.
  if serverNow<popAt-.2 then
   s.shoveAt=(s.shoveAt or 0)-dt
   if s.shoveAt<=0 then s.shoveAt=.05;self:shove(center,item.draw,-26,16) end
   self.shake=math.max(self.shake,.08)
  end
  if serverNow>=popAt-.22 and not s.pinched then s.pinched=true;self:play('vac_off',center,{level=.7,pitch=.5}) end
 end
 if serverNow>=popAt and not s.popped then
  s.popped=true
  for _,x in ipairs(s.trash) do x:Destroy() end
  s.trash={};s.void=nil
  self:burst(center,item.radius*.7,v.color,item.blast,Vector3.yAxis)
  self:ring(floor,item.radius*1.3,.6,v.color,.2)
  self:shove(center,item.radius*2.2,46,0)
  self:kick(center,.55,70)
  self:play('cinematic_boom',center,{level=.8,pitch=1.2});self:play('crystal_split',center,{level=.8,pitch=.7})
 end
 if s.popped then
  for _,b in ipairs(v.bits) do b.part.Transparency=1 end
  return
 end
 local hide=open and 1 or 0
 for _,b in ipairs(v.bits) do b.part.Transparency=hide end
 self:place(v,CFrame.new(center)*CFrame.Angles(0,clock*2,0),1,clock)
end

------------------------------------------------------------------ Ramiel Laser
-- Not thrown. The little blue diamond lifts off your hand and grows into
-- the glass Ramiel over you (DroneConfig.ramielRig, the drone's own rig and
-- its filmed transformation): it pinches, opens into its firing star and
-- its red core gathers light, with a thin pink sight down the line it will
-- cut and a mark where it starts. Then the beam (HeavyBeamFX, the drone's
-- own beam layers, kept fine): its contact runs out along the ground at the
-- trench's speed, sparks and a hot light riding it, the cut glowing behind
-- it and cooling. The glass closes, and the diamond pops into shards.
function V:ramielRig(v,at)
 local dc=self.ctx.droneConfig
 if not dc or v.s.noRig then return nil end
 local ok,rig=pcall(function()
  local model=Instance.new('Model');model.Name='RamielItem'
  local body=Instance.new('Part');body.Name='Body';body.Size=Vector3.one;body.Anchored=true;body.CanCollide=false;body.CanQuery=false;body.CanTouch=false
  body.Transparency=1;body.Parent=model;model.PrimaryPart=body
  model:PivotTo(CFrame.new(at));model.Parent=self.fx
  model:ScaleTo(1.9)
  dc.decorate(model,'Ramiel',nil,true)
  local glass=model:FindFirstChild('RamielGlass')
  for _,x in ipairs(model:GetDescendants()) do
   if x:IsA('BasePart') and not (glass and x:IsDescendantOf(glass)) then x.Transparency=1 end
  end
  local r=dc.ramielRig(model)
  if not r then model:Destroy();error('no rig') end
  table.insert(v.s.trash,model)
  v.s.model=model
  return r
 end)
 if not ok then v.s.noRig=true;return nil end
 return rig
end
STRIKES.Ramiel=function(self,v,serverNow,clock,dt)
 local item=v.item
 local part,s=v.part,v.s
 local throwAt=part:GetAttribute('ThrowAt') or serverNow
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 local from=part:GetAttribute('From') or v.home
 local hover=part:GetAttribute('Hover') or v.home
 local start=part:GetAttribute('Start') or v.home
 local dir=part:GetAttribute('Dir') or Vector3.zAxis
 local finish=part:GetAttribute('To') or start+dir*item.length
 local beamColor=Color3.fromRGB(item.beamColor[1],item.beamColor[2],item.beamColor[3])
 local bob=self:reduced() and 0 or .18*math.sin(clock*1.3)
 local at=hover+Vector3.yAxis*bob
 if serverNow<landAt then
  -- Off the hand, up over you, growing.
  local u=smooth((serverNow-throwAt)/math.max(.05,landAt-throwAt))
  if not s.lifted then s.lifted=true;self:play('ramiel_latch',from,{level=.7,pitch=1.2});self:play('crystal_release_tink',from,{level=.6,pitch=1.6}) end
  self:place(v,CFrame.new(from:Lerp(hover,u)+Vector3.yAxis*math.sin(u*math.pi)*1.2)*CFrame.Angles(0,clock*3,0),.6+1.4*u,clock)
  return
 end
 if not s.rig and not s.noRig then
  s.rig=self:ramielRig(v,at)
  self:play('prism_charge',at,{level=1,pitch=1})
 end
 local charge=math.clamp((serverNow-landAt)/item.fuse,0,1)
 local firing=serverNow>=boomAt
 local since=serverNow-boomAt
 local aim=start
 if s.rig then
  for _,b in ipairs(v.bits) do b.part.Transparency=1 end
  local ok=pcall(self.ctx.droneConfig.poseRamiel,s.rig,CFrame.new(at),aim,charge,firing and since or nil,0,self:reduced(),item.beam)
  if not ok then s.rig=nil;s.noRig=true end
 end
 if not s.rig then
  -- (No glass rig: the little diamond itself, swelling and spinning.)
  self:place(v,CFrame.new(at)*CFrame.Angles(0,clock*(1+6*charge),0),2+.6*charge,clock)
 end
 local core=at
 -- The sight: a thin pink line down the cut while it charges, brighter as
 -- it builds, and a mark where it will start.
 if not firing then
  if not s.sight then
   local root=piece(self.fx,'RamielSight',Vector3.one*.1,beamColor);root.Transparency=1
   local a0=Instance.new('Attachment');a0.Parent=root
   local a1=Instance.new('Attachment');a1.Parent=root
   local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.LightEmission=1;beam.LightInfluence=0
   beam.Color=ColorSequence.new(Color3.fromRGB(255,140,190));beam.Width0=.05;beam.Width1=.05;beam.Parent=root
   local mark=neon(self.fx,'RamielMark',Vector3.one,beamColor,Enum.PartType.Cylinder)
   s.sight={root=root,a0=a0,a1=a1,beam=beam,mark=mark}
   table.insert(s.trash,root);table.insert(s.trash,mark)
  end
  local k=smooth((charge-.25)/.7)
  s.sight.a0.WorldPosition=core;s.sight.a1.WorldPosition=finish
  s.sight.beam.Transparency=NumberSequence.new(1-.7*k)
  s.sight.beam.Width0=.03+.06*k;s.sight.beam.Width1=.03+.06*k
  local d=.6+1.4*k+.15*math.sin(clock*20)
  s.sight.mark.Size=Vector3.new(.06,d,d);s.sight.mark.CFrame=CFrame.new(start+Vector3.yAxis*.12)*VERTICAL
  s.sight.mark.Transparency=1-.8*k
  if charge>.75 then self.shake=math.max(self.shake,.06*(charge-.75)/.25) end
  return
 end
 if s.sight then s.sight.root:Destroy();s.sight.mark:Destroy();s.sight=nil end
 -- Fire.
 local reach=math.min(item.length,math.max(0,since)*item.speed)
 local contact=start+dir*reach
 local hit=self:ground(contact)
 contact=Vector3.new(contact.X,hit.Y,contact.Z)
 if not s.fired then
  s.fired=true
  self:play('prism_fire',core,{level=1,pitch=1});self:play('ramiel_blast',start,{level=.9,pitch=1})
  self:flash(core,2.4,beamColor,8)
  self:kick(core,.45,80)
  local root=piece(self.fx,'RamielBeam',Vector3.one*.1,beamColor);root.Transparency=1;root.Position=core
  table.insert(s.trash,root)
  s.beamRoot=root
  s.layers=HeavyBeamFX and HeavyBeamFX.surface(root,false) or nil
  -- A plain fine beam too (and alone when the layered one is off).
  local a0=Instance.new('Attachment');a0.Parent=root
  local a1=Instance.new('Attachment');a1.Parent=root
  local core1=Instance.new('Beam');core1.Attachment0=a0;core1.Attachment1=a1;core1.FaceCamera=true;core1.LightEmission=1;core1.LightInfluence=0
  core1.Color=ColorSequence.new(Color3.fromRGB(255,235,240),beamColor);core1.Width0=.22;core1.Width1=.16;core1.Parent=root
  s.core={a0=a0,a1=a1,beam=core1}
  -- What rides the contact: sparks, embers and a hot light.
  local tip=piece(self.fx,'RamielContact',Vector3.one*.2,beamColor);tip.Transparency=1
  table.insert(s.trash,tip)
  local light=Instance.new('PointLight');light.Color=beamColor;light.Range=16;light.Brightness=4;light.Shadows=false;light.Parent=tip
  if not self:reduced() then
   local sp=emitter(tip,{color=ColorSequence.new(WHITE,beamColor),size=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,0)}),
    life=NumberRange.new(.3,.7),speed=NumberRange.new(18,40),accel=Vector3.new(0,-50,0),drag=2,light=1})
   sp.Rate=140;sp.EmissionDirection=Enum.NormalId.Top;sp.SpreadAngle=Vector2.new(70,70)
   local smoke=emitter(tip,{texture=SMOKE,color=ColorSequence.new(Color3.fromRGB(60,40,46)),size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,3)}),
    tr=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)}),life=NumberRange.new(.8,1.4),speed=NumberRange.new(2,5),accel=Vector3.new(0,4,0),drag=1.5})
   smoke.Rate=24
   s.emitters={sp,smoke}
  end
  s.tip,s.tipLight=tip,light
  if HeavyBeamFX then pcall(HeavyBeamFX.impact,self.fx,contact,Vector3.yAxis,1.1,serverNow,false,contact) end
  -- The cut glows behind the beam and cools.
  local glowLine=neon(self.fx,'RamielCut',Vector3.one,Color3.fromRGB(255,150,90))
  s.cut=glowLine
  local cool=nil
  self:after(function(age)
   if not glowLine.Parent then return true end
   local len=s.reach or 0
   if len>.5 then
    local mid=start+dir*(len*.5)
    glowLine.Size=Vector3.new(item.width*.7,.12,len);glowLine.CFrame=CFrame.lookAt(mid+Vector3.yAxis*-.2,mid+Vector3.yAxis*-.2+dir)
   else glowLine.Transparency=1 end
   if s.beamOver then cool=cool or age end
   if cool then
    local u=math.clamp((age-cool)/2.6,0,1)
    glowLine.Color=Color3.fromRGB(255,150,90):Lerp(Color3.fromRGB(80,30,30),u)
    glowLine.Transparency=.2+.8*u
    if u>=1 then glowLine:Destroy();return true end
   else glowLine.Transparency=.2 end
  end)
 end
 s.reach=reach
 local alive=since<item.beam
 local fade=alive and 1 or math.max(0,1-(since-item.beam)/.25)
 if s.layers and HeavyBeamFX then HeavyBeamFX.poseSurface(s.layers,core,contact,.55,since,fade) end
 if s.core then
  s.core.a0.WorldPosition=core;s.core.a1.WorldPosition=contact
  s.core.beam.Enabled=fade>.01
  s.core.beam.Width0=.22*fade;s.core.beam.Width1=.16*fade
 end
 if s.tip then
  s.tip.Position=contact+Vector3.yAxis*.3
  s.tipLight.Brightness=4*fade
  if s.emitters then for _,e in ipairs(s.emitters) do e.Enabled=alive end end
 end
 if alive then self.shake=math.max(self.shake,.12) end
 if not alive and not s.beamOver then
  s.beamOver=true
  self:play('laser_stop',core,{level=.7,pitch=.8})
 end
 -- The glass closes after the beam, then the diamond pops into shards.
 local popAt=boomAt+item.beam+1.0
 if serverNow>=popAt and not s.popped then
  s.popped=true
  if s.model then s.model:Destroy();s.model=nil;s.rig=nil end
  for _,b in ipairs(v.bits) do b.part.Transparency=1 end
  s.noRig=true
  self:flash(core,1.6,Color3.fromRGB(110,170,255),4)
  self:play('crystal_split',core,{level=.7,pitch=1.4});self:play('crystal_fall_tink',core,{level=.6,pitch=1.3})
  for i=1,(self:reduced() and 4 or 12) do
   local w=Instance.new('WedgePart');w.Name='RamielShard';w.Anchored=false;w.CanCollide=true;w.CanQuery=false;w.CanTouch=false
   w.Size=Vector3.new(.1,.3+math.random()*.4,.3+math.random()*.4);w.Material=Enum.Material.Glass;w.Transparency=.15
   w.Color=Color3.fromRGB(40,110,240):Lerp(Color3.fromRGB(140,200,255),math.random())
   w.CFrame=CFrame.new(core)*CFrame.Angles(math.random()*6,math.random()*6,math.random()*6);w.Parent=self.fx
   local a=math.random()*math.pi*2
   w.AssemblyLinearVelocity=Vector3.new(math.cos(a),0,math.sin(a))*(6+math.random()*8)+Vector3.yAxis*(6+math.random()*8)
   w.AssemblyAngularVelocity=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*20
   local size=w.Size
   self:after(function(age)
    local u=math.clamp((age-1.6)/.6,0,1)
    if w.Parent then w.Size=size*math.max(.05,1-u) end
    if u>=1 then w:Destroy();return true end
   end)
  end
 end
end

------------------------------------------------------------------ Orbital Laser
-- A beacon you throw. It lands, its fins snap open and its lens blinks,
-- quicker and quicker. The call: a thin red sight from the sky stands on
-- it and a ring closes in on the spot, rings of pressure come down the
-- sight. Then the beam: a flash where it lands, a hard shake, and the
-- column (HeavyBeamFX, the Orbital drone's own beam, fine) stands on the
-- floor as it melts down layer by layer (the contact follows the floor),
-- embers boiling up out of the shaft. It thins out to nothing, and the
-- shaft's rim glows and cools, smoking.
STRIKES.Orbital=function(self,v,serverNow,clock,dt)
 local item=v.item
 if self:flying(v,serverNow,clock) then return end
 local part,s=v.part,v.s
 local to=part:GetAttribute('To') or v.home
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 local endAt=boomAt+item.burn
 local skyH=220
 if not s.floor then
  s.floor=self:ground(to)
  self:play('metal_land',s.floor,{level=.7,pitch=1.3});self:play('orbital_charge',s.floor,{level=.9,pitch=1})
  self:play('beep',s.floor,{level=.6,pitch=1.2})
 end
 local floor=s.floor
 local call=math.clamp((serverNow-landAt)/item.fuse,0,1)
 v.open=smooth(math.min(1,(serverNow-landAt)/.18))
 -- The lens blinks, quicker as the call goes on.
 s.phase=(s.phase or 0)+dt*(2+10*call*call)
 local lit=(s.phase%1)<.5
 if lit and not s.wasLit and serverNow<boomAt then self:play('click',floor,{level=.3+.3*call,pitch=1.2+.8*call}) end
 s.wasLit=lit
 if v.lens then v.lens.Color=lit and v.color:Lerp(WHITE,.5) or v.color:Lerp(SOOT,.4) end
 if v.tipLight then v.tipLight.Color=v.lens and v.lens.Color or v.color end
 if serverNow<boomAt then
  if not s.sight then
   local root=piece(self.fx,'OrbitalSight',Vector3.one*.1,v.color);root.Transparency=1
   local a0=Instance.new('Attachment');a0.Parent=root
   local a1=Instance.new('Attachment');a1.Parent=root
   local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.LightEmission=1;beam.LightInfluence=0
   beam.Color=ColorSequence.new(Color3.fromRGB(255,60,70));beam.Width0=.06;beam.Width1=.3;beam.Parent=root
   local closing=self:groundRing(26,Color3.fromRGB(255,70,80))
   local rings={}
   s.sight={root=root,a0=a0,a1=a1,beam=beam,closing=closing,rings=rings}
   table.insert(s.trash,root)
   for _,x in ipairs(closing) do table.insert(s.trash,x) end
  end
  local k=smooth(call*1.4)
  s.sight.a0.WorldPosition=floor;s.sight.a1.WorldPosition=floor+Vector3.yAxis*skyH
  s.sight.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2+.5*(1-k)),NumberSequenceKeypoint.new(1,1)})
  s.sight.beam.Width0=.05+.12*call+(lit and .04 or 0)
  -- A ring closing in on the spot, from twice its reach to its reach.
  self:layRing(s.sight.closing,floor,item.radius*(2.4-1.4*smooth(call)),.08,.2+.5*(1-k),floor.Y+.05)
  -- Pressure rings coming down the sight, quicker as the call ends.
  if clock>=(s.ringAt or 0) and not self:reduced() then
   s.ringAt=clock+.5-.35*call
   local ring=neon(self.fx,'OrbitalPressure',Vector3.one,Color3.fromRGB(255,120,200),Enum.PartType.Cylinder)
   local top=floor.Y+60
   local life=.55
   self:after(function(age)
    local u=math.clamp(age/life,0,1)
    local y=top+(floor.Y+.2-top)*u*u
    local d=item.radius*(.6+1.4*u)
    ring.Size=Vector3.new(.06,d,d);ring.CFrame=CFrame.new(floor.X,y,floor.Z)*VERTICAL
    ring.Transparency=.35+.65*u
    if u>=1 then ring:Destroy();return true end
   end)
  end
  if call>.8 then self.shake=math.max(self.shake,.05) end
  self:place(v,CFrame.new(floor+Vector3.yAxis*.2),1,clock)
  return
 end
 if s.sight then
  s.sight.root:Destroy()
  for _,x in ipairs(s.sight.closing) do x:Destroy() end
  s.sight=nil
 end
 -- The beam.
 local since=serverNow-boomAt
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={self.fx}
 local drops=workspace:FindFirstChild('ItemDrops');if drops then table.insert(skip,drops) end
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(skip,p.Character) end end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(floor+Vector3.yAxis*6,Vector3.yAxis*-40,params)
 local bottom=hit and hit.Position or floor
 s.bottom=s.bottom and Vector3.new(floor.X,math.min(s.bottom.Y,bottom.Y),floor.Z):Lerp(Vector3.new(floor.X,bottom.Y,floor.Z),.3) or bottom
 local contact=s.bottom
 if not s.struck then
  s.struck=true
  for _,b in ipairs(v.bits) do b.part.Transparency=1 end
  self:play('orbital',floor,{level=1,pitch=1});self:play('cinematic_boom',floor,{level=.9,pitch=.9})
  self:play('orbital_hum',floor,{level=.7,pitch=1})
  self:flash(floor+Vector3.yAxis*1.5,item.radius,Color3.fromRGB(255,120,220),9)
  self:ring(floor,item.radius*2.2,.5,Color3.fromRGB(255,140,230),.1)
  self:kick(floor,.8,90)
  self:chunks(floor,self:reduced() and 2 or 10,(select(2,self:ground(to))) or SOOT,34,10)
  if HeavyBeamFX then pcall(HeavyBeamFX.impact,self.fx,floor,Vector3.yAxis,1.5,serverNow,true,floor) end
  local root=piece(self.fx,'OrbitalBeam',Vector3.one*.1,v.color);root.Transparency=1;root.Position=floor
  table.insert(s.trash,root)
  s.layers=HeavyBeamFX and HeavyBeamFX.surface(root,true) or nil
  local a0=Instance.new('Attachment');a0.Parent=root
  local a1=Instance.new('Attachment');a1.Parent=root
  local white=Instance.new('Beam');white.Attachment0=a0;white.Attachment1=a1;white.FaceCamera=true;white.LightEmission=1;white.LightInfluence=0
  white.Color=ColorSequence.new(WHITE,Color3.fromRGB(255,170,240));white.Parent=root
  s.white={a0=a0,a1=a1,beam=white}
  -- Embers boiling up out of the shaft, and a hot light at its foot.
  local foot=piece(self.fx,'OrbitalFoot',Vector3.one*.2,v.color);foot.Transparency=1
  table.insert(s.trash,foot)
  local light=Instance.new('PointLight');light.Color=Color3.fromRGB(255,110,220);light.Range=24;light.Brightness=5;light.Shadows=false;light.Parent=foot
  if not self:reduced() then
   local up=emitter(foot,{color=ColorSequence.new(WHITE,Color3.fromRGB(255,84,217)),size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,0)}),
    life=NumberRange.new(.5,1.1),speed=NumberRange.new(20,46),accel=Vector3.new(0,-30,0),drag=1.2,light=1})
   up.Rate=160;up.EmissionDirection=Enum.NormalId.Top;up.SpreadAngle=Vector2.new(28,28)
   local smoke=emitter(foot,{texture=SMOKE,color=ColorSequence.new(Color3.fromRGB(80,50,90),Color3.fromRGB(50,40,60)),size=NumberSequence.new({NumberSequenceKeypoint.new(0,2),NumberSequenceKeypoint.new(1,5)}),
    tr=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)}),life=NumberRange.new(1.2,2),speed=NumberRange.new(6,12),accel=Vector3.new(0,6,0),drag=1})
   smoke.Rate=26;smoke.EmissionDirection=Enum.NormalId.Top;smoke.SpreadAngle=Vector2.new(30,30)
   s.emitters={up,smoke}
  end
  s.foot,s.footLight=foot,light
 end
 local alive=serverNow<endAt
 -- It thins out to nothing first, then its glow goes (research: core first).
 local thin=alive and 1 or math.max(0,1-(serverNow-endAt)/.35)
 local glow=alive and 1 or math.max(0,1-(serverNow-endAt)/.6)
 local width=(1.25+.08*math.sin(clock*30))*(alive and math.min(1,since/.08) or 1)
 if s.layers and HeavyBeamFX then HeavyBeamFX.poseSurface(s.layers,contact+Vector3.yAxis*skyH,contact,width*thin,since,glow) end
 if s.white then
  s.white.a0.WorldPosition=contact+Vector3.yAxis*skyH;s.white.a1.WorldPosition=contact
  s.white.beam.Enabled=thin>.01
  s.white.beam.Width0=.5*thin;s.white.beam.Width1=.3*thin
 end
 if s.foot then
  s.foot.Position=contact+Vector3.yAxis*.4
  s.footLight.Brightness=5*glow
  if s.emitters then for _,e in ipairs(s.emitters) do e.Enabled=alive end end
 end
 if alive then
  self.shake=math.max(self.shake,.14)
  if clock>=(s.pressAt or 0) and not self:reduced() then
   s.pressAt=clock+.22
   self:ring(contact,item.radius*1.1,.35,Color3.fromRGB(255,150,230),.3)
  end
 end
 if not alive and not s.over then
  s.over=true
  self:play('laser_stop',floor,{level=.8,pitch=.7})
  -- The rim glows hot and cools, smoking.
  local rim=self:groundRing(24,Color3.fromRGB(255,170,90))
  for _,x in ipairs(rim) do x.Material=Enum.Material.Neon end
  self:after(function(age)
   local u=math.clamp(age/3,0,1)
   self:layRing(rim,floor,item.radius*.95,.12,.2+.8*u,floor.Y-.1)
   for _,x in ipairs(rim) do x.Color=Color3.fromRGB(255,170,90):Lerp(Color3.fromRGB(70,40,40),u) end
   if u>=1 then for _,x in ipairs(rim) do x:Destroy() end;return true end
  end)
  self:dust(floor,10,Color3.fromRGB(120,100,110),2)
 end
end

------------------------------------------------------------------ loose looks
-- The dropped ore's aura (PickupView makeAura), on a loose item or formula:
-- a soft halo that breathes, a light, motes rising, twinkles, a comet while
-- it is thrown out, and (the spinning things) two rings of lit beads turning
-- round it on tilted orbits, opposite ways.
local AURA_GLOW='rbxasset://textures/ui/AvatarExperience/glowLight.png'
local DISC='rbxasset://textures/ui/VR/circleWhite.png'
local RING_BEADS={10,7}
function V:aura(v)
 local color=v.color
 local anchor=piece(self.fx,'ItemAura',Vector3.one*.2,color);anchor.Transparency=1
 local at=Instance.new('Attachment');at.Parent=anchor
 local function em(name)
  local e=Instance.new('ParticleEmitter');e.Name=name;e.Rate=0;e.LightInfluence=0
  e.Color=ColorSequence.new(color:Lerp(WHITE,.55),color);e.Parent=at
  return e
 end
 local motes=em('Motes')
 motes.Texture=DISC;motes.LightEmission=.6;motes.Brightness=1.3
 motes.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.32,.12),NumberSequenceKeypoint.new(1,0)})
 motes.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
 motes.Lifetime=NumberRange.new(1.2,2.2);motes.Speed=NumberRange.new(1,2.4);motes.SpreadAngle=Vector2.new(35,35)
 motes.EmissionDirection=Enum.NormalId.Top;motes.Acceleration=Vector3.new(0,.6,0);motes.Drag=.8
 motes.Shape=Enum.ParticleEmitterShape.Sphere;motes.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
 motes.Rate=7
 local twinkle=em('Twinkle')
 twinkle.Texture=SPARKLE;twinkle.LightEmission=1;twinkle.Brightness=2
 twinkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.35,1.3),NumberSequenceKeypoint.new(1,0)})
 twinkle.Lifetime=NumberRange.new(.4,.75);twinkle.Speed=NumberRange.new(0,.8);twinkle.SpreadAngle=Vector2.new(180,180)
 twinkle.Shape=Enum.ParticleEmitterShape.Sphere;twinkle.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
 twinkle.Rotation=NumberRange.new(0,360);twinkle.RotSpeed=NumberRange.new(-120,120);twinkle.Rate=6
 local comet=em('Comet')
 comet.Texture=SPARKLE;comet.LightEmission=.8;comet.Brightness=1.6
 comet.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,0)})
 comet.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,1)})
 comet.Lifetime=NumberRange.new(.35,.7);comet.Speed=NumberRange.new(.5,2.5);comet.SpreadAngle=Vector2.new(180,180)
 comet.Drag=3;comet.Acceleration=Vector3.new(0,-4,0);comet.Rotation=NumberRange.new(0,360);comet.RotSpeed=NumberRange.new(-180,180)
 local halo=Instance.new('BillboardGui');halo.Name='ItemHalo';halo.LightInfluence=0;halo.Brightness=2
 halo.Size=UDim2.fromScale(5,5);halo.MaxDistance=120;halo.Parent=at
 local image=Instance.new('ImageLabel');image.BackgroundTransparency=1;image.Image=AURA_GLOW;image.ImageColor3=color
 image.Size=UDim2.fromScale(1,1);image.ImageTransparency=.5;image.Parent=halo
 local light=Instance.new('PointLight');light.Color=color;light.Range=12;light.Brightness=.8;light.Shadows=false;light.Parent=at
 local rings={}
 for ring,n in ipairs(RING_BEADS) do
  for i=1,n do
   local bead=piece(self.fx,'AuraBead',Vector3.one,ring==1 and color or color:Lerp(WHITE,.5),Enum.PartType.Ball)
   bead.Material=Enum.Material.Neon
   table.insert(rings,{part=bead,ring=ring,a=i/n*math.pi*2})
  end
 end
 return {anchor=anchor,motes=motes,twinkle=twinkle,comet=comet,halo=halo,image=image,light=light,rings=rings,seed=math.random()*10}
end
function V:stepAura(v,pos,scale,clock,flying,fade)
 local a=v.aura
 local reduced=self:reduced()
 local k=math.max(0,1-fade)
 a.anchor.CFrame=CFrame.new(pos)
 local breathe=.5+.5*math.sin(clock*2.6+a.seed)
 local size=(1.9+.35*breathe)*scale*k
 a.halo.Size=UDim2.fromScale(size,size)
 a.image.ImageTransparency=.42-.16*breathe+.58*fade
 a.light.Brightness=(.7+.5*breathe)*k
 a.motes.Enabled=not flying and fade==0 and not reduced
 a.twinkle.Enabled=not flying and fade==0 and not reduced
 a.comet.Rate=flying and not reduced and 80 or 0
 -- The rings: wide round it, tilted, turning; the beads swell and shrink
 -- a little as they go round.
 local r1,r2=.95*scale,.78*scale
 local t1=CFrame.Angles(math.rad(24),0,math.rad(10))
 local t2=CFrame.Angles(math.rad(-56),0,math.rad(-18))
 for _,b in ipairs(a.rings) do
  local first=b.ring==1
  local ang=b.a+(reduced and 0 or clock*(first and 1.8 or -2.6))
  local r=first and r1 or r2
  local off=(first and t1 or t2)*CFrame.new(math.cos(ang)*r,0,math.sin(ang)*r)
  local d=(first and .13 or .1)*scale*k*(1+.25*math.sin(ang*3+clock*4))
  b.part.Size=Vector3.one*math.max(.01,d)
  b.part.CFrame=CFrame.new(pos)*off
  b.part.Transparency=fade>0 and fade or 0
 end
end

-- A Sticky Bomb lying loose: a lumpy green ball of goo with a cap and a
-- lit fuse, drips hanging off it.
LOOSE.Sticky=function(self,v)
 local b={}
 bit(b,piece(self.fx,'GooBall',Vector3.one,v.color,Enum.PartType.Ball),CFrame.identity,Vector3.one*1.05)
 bit(b,piece(self.fx,'GooLump',Vector3.one,v.color:Lerp(WHITE,.15),Enum.PartType.Ball),CFrame.new(.32,.22,.18),Vector3.one*.55)
 bit(b,piece(self.fx,'GooLump2',Vector3.one,v.color:Lerp(SOOT,.15),Enum.PartType.Ball),CFrame.new(-.3,-.12,-.26),Vector3.one*.5)
 for i=1,3 do
  local a=i/3*math.pi*2+.4
  bit(b,piece(self.fx,'GooDrip',Vector3.one,v.color:Lerp(SOOT,.1),Enum.PartType.Ball),CFrame.new(math.cos(a)*.38,-.5,math.sin(a)*.38),Vector3.new(.2,.34,.2))
 end
 bit(b,piece(self.fx,'GooCap',Vector3.one,DARK,Enum.PartType.Cylinder),CFrame.new(0,.52,0)*VERTICAL,Vector3.new(.16,.4,.4))
 bit(b,piece(self.fx,'GooFuse',Vector3.one,SOOT,Enum.PartType.Cylinder),CFrame.new(0,.74,0)*VERTICAL,Vector3.new(.3,.1,.1))
 bit(b,neon(self.fx,'GooSpark',Vector3.one,SPARK,Enum.PartType.Ball),CFrame.new(0,.92,0),Vector3.one*.18)
 return b
end
-- The formulas, one thing each (Items .source names).
-- Sticky Formula: a round-bottomed flask of glowing green goo, corked.
FORMULAS.Sticky=function(self,v)
 local b={}
 local glass=piece(self.fx,'FlaskGlass',Vector3.one,WHITE,Enum.PartType.Ball);glass.Material=Enum.Material.Glass;glass.Transparency=.55
 bit(b,glass,CFrame.new(0,-.2,0),Vector3.one*1.1)
 bit(b,neon(self.fx,'FlaskGoo',Vector3.one,v.color,Enum.PartType.Ball),CFrame.new(0,-.3,0),Vector3.one*.82)
 local neck=piece(self.fx,'FlaskNeck',Vector3.one,WHITE,Enum.PartType.Cylinder);neck.Material=Enum.Material.Glass;neck.Transparency=.5
 bit(b,neck,CFrame.new(0,.5,0)*VERTICAL,Vector3.new(.55,.34,.34))
 bit(b,piece(self.fx,'FlaskCork',Vector3.one,COPPER,Enum.PartType.Cylinder),CFrame.new(0,.82,0)*VERTICAL,Vector3.new(.2,.38,.38))
 bit(b,neon(self.fx,'FlaskBubble',Vector3.one,v.color:Lerp(WHITE,.5),Enum.PartType.Ball),CFrame.new(.18,-.05,.1),Vector3.one*.14)
 return b
end
-- Quake Blueprint: a rolled blue sheet, its ends capped, a stake drawn on it.
FORMULAS.Quake=function(self,v)
 local b={}
 bit(b,piece(self.fx,'Scroll',Vector3.one,Color3.fromRGB(60,110,200),Enum.PartType.Cylinder),CFrame.Angles(0,0,0),Vector3.new(1.5,.5,.5))
 bit(b,piece(self.fx,'ScrollSheet',Vector3.one,Color3.fromRGB(90,150,236)),CFrame.new(0,-.3,.18)*CFrame.Angles(math.rad(-20),0,0),Vector3.new(1.3,.04,.7))
 for _,x in ipairs({-.8,.8}) do bit(b,piece(self.fx,'ScrollCap',Vector3.one,DARK,Enum.PartType.Cylinder),CFrame.new(x,0,0),Vector3.new(.12,.6,.6)) end
 bit(b,neon(self.fx,'ScrollMark',Vector3.one,v.color),CFrame.new(0,.26,0),Vector3.new(.08,.04,.5))
 bit(b,neon(self.fx,'ScrollMark2',Vector3.one,v.color),CFrame.new(0,.26,-.2),Vector3.new(.3,.04,.08))
 return b
end
-- Coil Schematic: a little board, lit traces, a copper coil standing on it.
FORMULAS.Tesla=function(self,v)
 local b={}
 bit(b,piece(self.fx,'Board',Vector3.one,Color3.fromRGB(26,60,52)),CFrame.identity,Vector3.new(1.3,.1,.9))
 for i=1,3 do bit(b,neon(self.fx,'Trace',Vector3.one,v.color),CFrame.new(-.35+i*.18,.06,0),Vector3.new(.04,.03,.75)) end
 bit(b,neon(self.fx,'TraceX',Vector3.one,v.color),CFrame.new(0,.06,.3),Vector3.new(1,.03,.04))
 bit(b,piece(self.fx,'Chip',Vector3.one,DARK),CFrame.new(-.38,.1,-.2),Vector3.new(.3,.08,.3))
 for i=1,3 do bit(b,piece(self.fx,'BoardCoil',Vector3.one,COPPER,Enum.PartType.Cylinder),CFrame.new(.35,.12+i*.13,0)*VERTICAL,Vector3.new(.07,.36,.36)) end
 bit(b,neon(self.fx,'BoardSpark',Vector3.one,v.color,Enum.PartType.Ball),CFrame.new(.35,.62,0),Vector3.one*.16)
 return b
end
-- Singularity Seed: a dark seed in a cage of three lit rings that turn.
FORMULAS.Gravity=function(self,v)
 local b={}
 local seed=piece(self.fx,'Seed',Vector3.one,VOID,Enum.PartType.Ball);seed.Reflectance=.3
 bit(b,seed,CFrame.identity,Vector3.new(.62,.8,.62))
 bit(b,neon(self.fx,'SeedEye',Vector3.one,v.color,Enum.PartType.Ball),CFrame.new(0,.1,0),Vector3.one*.2)
 for ring=1,3 do
  local tilt=CFrame.Angles(math.rad(ring*60),0,math.rad(ring*35))
  for i=1,10 do
   local a=i/10*math.pi*2
   bit(b,neon(self.fx,'SeedCage',Vector3.one,v.color:Lerp(WHITE,ring==2 and .4 or 0)),CFrame.new(math.cos(a)*.62,0,math.sin(a)*.62)*CFrame.Angles(0,-a,0),Vector3.new(.05,.05,.36),{spin=ring%2==0 and 1.6 or -1.2,tilt=tilt})
  end
 end
 return b
end
-- Ramiel Core: a blue glass octahedron with a red light inside.
FORMULAS.Ramiel=function(self,v)
 local b={}
 for _,up in ipairs({1,-1}) do
  local half=piece(self.fx,'CoreHalf',Vector3.one,Color3.fromRGB(40,110,240));half.Material=Enum.Material.Glass;half.Transparency=.2
  bit(b,half,CFrame.new(0,.36*up,0)*CFrame.Angles(math.rad(45),0,math.rad(45)),Vector3.one*.62,{spin=.6})
 end
 bit(b,neon(self.fx,'CoreHeart',Vector3.one,Color3.fromRGB(255,35,72),Enum.PartType.Ball),CFrame.identity,Vector3.one*.32)
 return b
end
-- Orbital Key Codes: a keycard with a lit stripe and a chip, a little dish on it.
FORMULAS.Orbital=function(self,v)
 local b={}
 bit(b,piece(self.fx,'Card',Vector3.one,Color3.fromRGB(236,236,232)),CFrame.Angles(0,0,math.rad(90)),Vector3.new(.08,1.4,.9))
 bit(b,neon(self.fx,'CardStripe',Vector3.one,v.color),CFrame.new(.05,.3,0),Vector3.new(.03,.16,.92))
 bit(b,piece(self.fx,'CardChip',Vector3.one,Color3.fromRGB(230,180,60)),CFrame.new(.05,-.2,-.22),Vector3.new(.03,.26,.22))
 bit(b,piece(self.fx,'CardDish',Vector3.one,STEEL,Enum.PartType.Cylinder),CFrame.new(.12,-.2,.2)*CFrame.Angles(0,0,0),Vector3.new(.06,.36,.36))
 bit(b,neon(self.fx,'CardBeam',Vector3.one,v.color,Enum.PartType.Ball),CFrame.new(.24,-.2,.2),Vector3.one*.1)
 return b
end

-- A formula on its own, for what flies out of a geode (GemNodeView; owner,
-- Dec 8: "pulling something from a geode should not use the old crystal
-- models -- that is a bug"): its model in `parent`, put at `cf` by
-- place(cf, k, clock) (k: share of its loose size), gone with destroy().
-- Loose, it floats FLOAT studs over the vial's spot, bobbing and turning
-- like this (V:stepLoose), so the handover at the break does not jump.
V.LOOSE_SCALE=LOOSE_SCALE
V.FLOAT=FLOAT
function V.formula(parent,kind,color)
 local v={color=color,kind=kind}
 v.bits=(FORMULAS[kind] or FORMULAS.Sticky)({fx=parent},v)
 return {
  place=function(cf,k,clock) V.place(nil,v,cf,(k or 1)*LOOSE_SCALE,clock) end,
  destroy=function() for _,b in ipairs(v.bits) do b.part:Destroy() end end,
 }
end

return V
