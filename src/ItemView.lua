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
 local self=setmetatable({ctx=ctx,views={},bursts={},shake=0,offset=Vector3.zero},V)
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
 self.views[part]=v
 return v
end
function V:untrack(part,v)
 v.stub:Destroy();v.tip:Destroy()
 if v.puddle then v.puddle:Destroy() end
 self.views[part]=nil
end
-- Puts the item (and its fuse, pointing `up`) at `cf`.
function V:place(v,cf,scale)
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
 if typeof(from)=='Vector3' and age<POP then
  pos=arc(from,v.home,ease(age/POP))
 else
  local bob=self:reduced() and 0 or .22*math.sin(clock*3+v.home.X)
  pos=v.home+Vector3.yAxis*(.15+bob)
 end
 local scale=math.clamp(age/.2,.3,1)
 if taken then
  -- Into the taker's hands, shrinking.
  local u=math.clamp((serverNow-taken)/TAKE,0,1)
  local who=Players:GetPlayerByUserId(part:GetAttribute('TakenBy') or 0)
  local character=who and who.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if root then pos=pos:Lerp(root.Position+Vector3.yAxis*.5,ease(u)) end
  scale*=1-.8*u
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
 self:place(v,CFrame.new(pos)*CFrame.Angles(0,spin,0),scale)
 if part:GetAttribute('Source') then return end
 v.tip.Transparency=.5*(1+math.sin(clock*9))*.4
end

function V:stepBomb(v,serverNow,clock)
 local part=v.part
 local item=self:item(part)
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
    if v.bomb then self:stepBomb(v,serverNow,clock) else self:stepLoose(v,serverNow,clock) end
   end
  end
 end
 for part,v in pairs(self.views) do if not seen[part] then self:untrack(part,v) end end
 self:stepBursts(clock,dt)
end
return V
