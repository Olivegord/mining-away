-- Draws the buried gems (GemNodes) on this client. The server owns each gem
-- as an invisible block in workspace.GemNodes; here the ore's own faceted
-- crystal (GemAppearance, the gem you dig) sits inside a rock shell and
-- follows that block.
--
-- Geodes (owner, Nov 27: "the buried ores should have a shell around them
-- made of rock, like a geode with small cracks, this shell falls away with
-- the three stages and particles. overall this should be one of the most
-- fun parts of the game"):
--  * a lumpy egg of dark stone blocks (Nodes.SHELL) round the crystal;
--    nothing is built for a gem deep in the rock until you dig near it
--    (Exposed, or PREBUILD from the camera). It is plain stone (no cracks,
--    light, sparkles or sound) until it is dug out far enough to rope
--    (Ready, Nodes.ROPE.UNCOVER); then a few cracks of the ore's light open
--    with a glint and a chime, as its rope chip shows (GeodeRope).
--  * Grip 2 (two cells left holding it): it shivers in the rock.
--  * Roped and pulled (GeodeRope, embedded below): it shakes harder as the
--    pull builds, leans and creeps toward you, its cracks burn brighter.
--  * Tugs (since Dec 6, in place of a few pieces a clover): every tug in
--    the green tears random bits of the shell off (Tugs, tugChip); each
--    clover a drone gives is a knock and sparkles, and its cracks burn
--    brighter with the clovers it has.
--  * It flies (FlyAt): a slow, high arc to just short of your feet,
--    tumbling, cycling sizes, outlines and effects (GeodeLook.lookCycle); it
--    lands (LandAt) with a thump, a camera shake, a short freeze, dust, and
--    rock slabs and chunks knocked out of the ground. Then one modifier a
--    star lands on it in turn (Nodes.revealAt), each with its look.
--  * The break (BrokenAt), a moment later: the client freeze while the
--    crystal shakes and blazes (Nodes.breakHold), then a camera shake, a
--    flash that lights the ground and a burst of sparks and glass shards, as
--    the server sends all its gems out at once in the fountain arc.
local Nodes=require('./GemNodes')
-- The modifiers a pull rolls and their looks (OreMods, OreModFX; the ore
-- pickup uses the same looks: PickupView.modFX).
local Mods=require('./OreMods')
local ModFX=require('./OreModFX')(Mods)
local GV={};GV.__index=GV
GV.Nodes=Nodes;GV.Mods=Mods;GV.ModFX=ModFX
local Lighting=game:GetService('Lighting')
local Players=game:GetService('Players')
local WHITE=Color3.new(1,1,1)
local SPARKLE='rbxasset://textures/particles/sparkles_main.dds'
local SMOKE='rbxasset://textures/particles/smoke_main.dds'
-- By stage 0..3: the inner light, the glow core's transparency, sparkles a
-- second, the cracks' brightness (share toward white).
GV.GLOW={light={0,1.2,2.6,4.6},core={1,.8,.58,.34},rate={0,4,11,24},crack={.15,.4,.65,.9}}
GV.STAGE_KICK=.42 -- radians a break jolts it (owner, Nov 28: "it needs more force, more of a pause, and more rock displacement beneath it")
GV.FAR=260 -- studs: farther gems are not stepped
GV.PREBUILD=45 -- studs: a still-buried gem this close to the camera is built ahead of being dug to
GV.NEAR_BREAK=70 -- studs: breaks and landings this close shake your camera
GV.GRAVITY=-70 -- studs/s^2 on falling shell pieces and knocked-out rock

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
local function ease(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
local R_CHARGE=Nodes.ROPE.CHARGE

-- ctx: gems (GemAppearance), dig (DigCube), audio, freeze, beat, effects
-- (RoleVisuals), reduced (fn), primary (role -> Color3), parent, net (the
-- Command remote), mesh (Flat.mesh, the chip's gradient), flat (Flat: the
-- vivid words, tiles and keys of the rope, the pull and the ore's label).
function GV.new(ctx)
 local folder=Instance.new('Folder');folder.Name='GemNodeFX';folder.Parent=ctx.parent or workspace
 if ctx.flat then ModFX.flat=ctx.flat end
 local self=setmetatable({ctx=ctx,folder=folder,records={},byId={},shards={},debris={},slabs={},flashes={},connections={},
  moveParts={},moveFrames={}},GV)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.IgnoreWater=true
 self.floorParams=params
 self:ropeInit()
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
  self.source=source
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
 local S=Nodes.SHELL
 local rec={part=part,id=part:GetAttribute('GemNode'),color=color,light=color:Lerp(WHITE,.45),r=part:GetAttribute('Radius') or 2,
  seed=part:GetAttribute('Seed') or 0,stage=0,pieces={},stone=Color3.fromRGB(S.COLOR[1],S.COLOR[2],S.COLOR[3]),
  jolt=Vector3.zero,joltV=Vector3.zero,hop=0,hopV=0,retry=0,tension=0}
 self.records[part]=rec
 if rec.id then self.byId[rec.id]=rec end
end
function GV:clear(rec)
 if rec.inner then rec.inner:Destroy();rec.inner=nil end
 if rec.modFX then rec.modFX.destroy();rec.modFX=nil end
 if rec.prize then rec.prize.destroy();rec.prize=nil end
 self:lookClear(rec)
 for _,pc in ipairs(rec.pieces) do
  if not pc.gone then pc.part:Destroy() end
  for _,c in ipairs(pc.cracks) do c.part:Destroy() end
 end
 rec.pieces={}
 if rec.gem then rec.gem:Destroy();rec.gem=nil end
 if rec.core then rec.core:Destroy();rec.core=nil end
 if rec.model then rec.model:Destroy();rec.model=nil end
 rec.base=nil;rec.scale=nil
end
function GV:remove(part)
 local rec=self.records[part]
 if not rec then return end
 self.records[part]=nil
 if rec.id and self.byId[rec.id]==rec then self.byId[rec.id]=nil end
 self:clear(rec)
end
-- The crystal, its glow core, light, sparkles and dust, and its shell.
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
 -- (The whole geode in one model, so one outline goes round all of it:
 -- GeodeLook.)
 local model=Instance.new('Model');model.Name='Geode';model.Parent=self.folder
 rec.model=model
 gem.Parent=model
 rec.gem=gem
 local core=plain(model,'BuriedGemGlow',rec.light)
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
 -- Rock dust when the shell cracks off.
 local dust=emitter(core,'ShellDust')
 dust.Texture=SMOKE;dust.LightEmission=0;dust.LightInfluence=.7;dust.Color=ColorSequence.new(rec.stone:Lerp(WHITE,.35),rec.stone:Lerp(WHITE,.15))
 dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,rec.r*.3),NumberSequenceKeypoint.new(1,rec.r*1.1)})
 dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(.4,.7),NumberSequenceKeypoint.new(1,1)})
 dust.Lifetime=NumberRange.new(.7,1.4);dust.Speed=NumberRange.new(3,9);dust.SpreadAngle=Vector2.new(180,180);dust.Drag=3.5
 dust.Acceleration=Vector3.new(0,1,0);dust.Shape=Enum.ParticleEmitterShape.Sphere;dust.Rotation=NumberRange.new(0,360);dust.RotSpeed=NumberRange.new(-40,40)
 rec.dust=dust
 -- (Already dug out when built: its cracks show at once, quietly.)
 rec.ready=part:GetAttribute('Ready')==true
 self:buildShell(rec)
 -- Its modifiers' looks (none yet; a late join sees the rolled ones at once).
 rec.modFX=ModFX.attach(gem,0,{size=gem.Size})
 -- Stages it is already past (a late join sees them off, quietly).
 local stage=part:GetAttribute('Stage') or 0
 for s=1,stage do self:shellStage(rec,s,true) end
 rec.stage=stage
 rec.placedAt=nil
 return true
end
-- The shell: PIECES blocks round an egg (Nodes.SHELL) a little bigger than
-- the crystal, each turned about its own normal, overlapping into one lumpy
-- stone. A few (Nodes.SHELL.CRACKS, none facing down into the rock) carry a
-- small crack of the ore's light, hidden until the geode is Ready.
function GV:buildShell(rec)
 local S=Nodes.SHELL
 local r=rec.r
 local ax,ay=r*S.ACROSS,r*S.UP
 local thick=math.max(.3,r*S.THICK)
 local R=Random.new(math.floor(rec.seed*1000)+17)
 local pick=Random.new(math.floor(rec.seed*1000)+71)
 local n=S.PIECES
 for i=1,n do
  -- Even directions round a sphere (a Fibonacci spiral), a little jittered.
  local y=1-(i-.5)/n*2
  local ring=math.sqrt(math.max(0,1-y*y))
  local a=i*2.39996323+R:NextNumber(-.18,.18)
  local d=Vector3.new(math.cos(a)*ring,y,math.sin(a)*ring)
  local k=1/math.sqrt((d.X/ax)^2+(d.Y/ay)^2+(d.Z/ax)^2)
  local normal=Vector3.new(d.X/(ax*ax),d.Y/(ay*ay),d.Z/(ax*ax)).Unit
  local center=d*k*R:NextNumber(.97,1.04)-normal*thick*.5
  local up=math.abs(normal.Y)>.95 and Vector3.xAxis or Vector3.yAxis
  local rel=CFrame.lookAt(center,center+normal,up)*CFrame.Angles(0,0,R:NextNumber(0,math.pi*2))
  local shade=R:NextNumber(-.1,.12)
  local color=shade<0 and rec.stone:Lerp(Color3.new(0,0,0),-shade) or rec.stone:Lerp(Color3.fromRGB(170,150,128),shade)
  local piece=plain(rec.model or self.folder,'GeodeShell',color,Enum.Material.SmoothPlastic)
  piece.CastShadow=true
  local w,h=r*R:NextNumber(.9,1.12),r*R:NextNumber(.8,1.05)
  piece.Size=Vector3.new(w,h,thick*R:NextNumber(.9,1.15))
  local pc={part=piece,rel=rel,normal=normal,cracks={},gone=false}
  -- A small crack across its outer face (the front, along its normal).
  if normal.Y>-.3 and pick:NextNumber()<S.CRACKS/(n*.65) then
   local z=-piece.Size.Z*.5-.02
   local points={Vector3.new(R:NextNumber(-.35,.35)*w,R:NextNumber(-.35,.35)*h,z)}
   local heading=R:NextNumber(0,math.pi*2)
   for _=1,R:NextInteger(2,3) do
    heading+=R:NextNumber(-.9,.9)
    local step=r*R:NextNumber(.18,.3)
    local last=points[#points]
    table.insert(points,Vector3.new(math.clamp(last.X+math.cos(heading)*step,-w*.45,w*.45),math.clamp(last.Y+math.sin(heading)*step,-h*.45,h*.45),z))
   end
   local width=math.clamp(r*.06,.07,.16)
   for j=1,#points-1 do
    local q0,q1=points[j],points[j+1]
    local length=(q1-q0).Magnitude
    if length>.05 then
     local seg=plain(rec.model or self.folder,'GeodeCrack',rec.light:Lerp(WHITE,GV.GLOW.crack[1]))
     seg:SetAttribute('NoStuds',true)
     seg.Size=Vector3.new(width,.03,length+width);seg.Transparency=rec.ready and .35 or 1
     table.insert(pc.cracks,{part=seg,rel=rel*CFrame.lookAt((q0+q1)*.5,q1,Vector3.new(0,0,-1))})
    end
   end
  end
  table.insert(rec.pieces,pc)
 end
 -- The solid core: no glint of the crystal shows between the blocks until
 -- the first stage knocks the shell open.
 if (rec.part and rec.part:GetAttribute('Stage') or 0)==0 then
  local inner=plain(rec.model or self.folder,'GeodeCore',rec.stone:Lerp(Color3.new(0,0,0),.25),Enum.Material.SmoothPlastic)
  -- (An egg like the shell: a sphere mesh stretched to its block.)
  inner.Size=Vector3.new(ax,ay,ax)*2*.9
  local egg=Instance.new('SpecialMesh');egg.MeshType=Enum.MeshType.Sphere;egg.Parent=inner
  rec.inner=inner
 end
end
-- Where the puller of `rec` stands, flat from the geode (nil when it is on
-- no rope).
function GV:pullDir(rec)
 local by=rec.part:GetAttribute('RopedBy') or 0
 if by==0 then return nil end
 local player=Players:GetPlayerByUserId(by)
 local root=player and player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 if not root then return nil end
 local d=root.Position-rec.part.Position
 d=Vector3.new(d.X,0,d.Z)
 return d.Magnitude>.2 and d.Unit or nil
end
-- A stage: a third of the shell knocked off (the side toward the puller
-- and the top first), the last stage all of it. `quiet` for a late join.
function GV:shellStage(rec,stage,quiet,final)
 if rec.inner then rec.inner:Destroy();rec.inner=nil end
 local alive={}
 for _,pc in ipairs(rec.pieces) do if not pc.gone then table.insert(alive,pc) end end
 if #alive==0 and not final then return end
 -- Each break knocks off about a third of what is left; it flies (`final`)
 -- with the rest.
 local count=final and #alive or math.ceil(#alive*.34)
 local frame=rec.frame or rec.part.CFrame
 local toward=self:pullDir(rec)
 if not toward then
  local camera=workspace.CurrentCamera
  local d=camera and camera.CFrame.Position-frame.Position or Vector3.xAxis
  toward=d.Magnitude>.1 and d.Unit or Vector3.xAxis
 end
 local aim=(toward*.65+Vector3.yAxis*.35).Unit
 local R=Random.new(math.floor(rec.seed*100)+stage*31)
 for _,pc in ipairs(alive) do pc.score=frame:VectorToWorldSpace(pc.normal):Dot(aim)+R:NextNumber(0,.45) end
 table.sort(alive,function(a,b) return a.score>b.score end)
 for i=1,count do self:dropPiece(rec,alive[i],frame,quiet,R) end
 if quiet or not rec.gem then return end
 local reduced=self:reduced()
 local at=frame.Position
 self:kick(rec,GV.STAGE_KICK,.55)
 -- The ground under it heaves.
 self:heave(rec,final and 1.3 or 1)
 if rec.dust and not reduced then rec.dust:Emit(10+8*stage) end
 if rec.sparkle then rec.sparkle:Emit(10*stage) end
 -- Small stone bits with the big pieces.
 if not reduced then
  for _=1,3+2*stage do
   local s=rec.r*R:NextNumber(.1,.2)
   local bit=plain(self.folder,'GeodeChip',rec.stone:Lerp(Color3.new(0,0,0),R:NextNumber(0,.15)),Enum.Material.SmoothPlastic)
   bit.Size=Vector3.new(s,s*R:NextNumber(.6,1),s*R:NextNumber(.7,1.2))
   local out=(R:NextUnitVector()+aim).Unit
   self:fling(bit,CFrame.new(at+out*rec.r*.8),out*R:NextNumber(8,15)+Vector3.yAxis*R:NextNumber(6,12),R,1.1)
  end
 end
 local audio=self.ctx.audio
 if audio then
  audio:play('geode_crack',at,{level=.8+.1*stage,pitch=.95+.1*stage})
  audio:play('shovel_break',at,{level=.6+.1*stage,pitch=.85+.05*stage})
  if final then audio:play('geode_break',at,{level=1,pitch=.9});audio:play('gem_reveal',at,{level=.6,pitch=1.15}) end
 end
 local camera=workspace.CurrentCamera
 if self.ctx.beat and camera and (camera.CFrame.Position-at).Magnitude<GV.NEAR_BREAK then
  pcall(self.ctx.beat,'HeavySplit',at,workspace:GetServerTimeNow(),.7+.12*math.min(stage,6))
 end
end
-- Rock displacement under a geode being pulled: slabs of the ground round
-- its foot knocked up and tipped toward the pull, rubble thrown out, dust.
function GV:heave(rec,strength)
 if self:reduced() or not rec.gem then return end
 local frame=rec.frame or rec.part.CFrame
 local foot=frame.Position-Vector3.yAxis*rec.r*.7
 local hit=workspace:Raycast(foot+Vector3.yAxis*4,Vector3.yAxis*-16,self:floorFilter())
 local ground=hit and hit.Position or foot
 local soil=hit and hit.Instance:IsA('BasePart') and hit.Instance.Color or rec.stone
 local R=Random.new()
 local toward=self:pullDir(rec) or Vector3.xAxis
 local count=math.floor((5+3*Nodes.share(rec.r))*strength)
 for i=1,count do
  local a=i/count*math.pi*2+R:NextNumber(-.3,.3)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  local at=ground+out*(rec.r*R:NextNumber(.7,1.2))
  local size=Vector3.new(R:NextNumber(.8,1.6),R:NextNumber(.3,.6),R:NextNumber(.7,1.3))*(.7+.4*Nodes.share(rec.r))*strength
  local slab=plain(self.folder,'GeodeHeave',soil:Lerp(Color3.new(0,0,0),R:NextNumber(.05,.22)),Enum.Material.SmoothPlastic)
  slab.Size=size;slab.CastShadow=true
  local lean=(out+toward*.6).Unit
  local fr=CFrame.lookAt(at,at+lean)*CFrame.Angles(R:NextNumber(.4,.9),R:NextNumber(-.3,.3),R:NextNumber(-.2,.2))
  table.insert(self.slabs,{part=slab,frame=fr,born=os.clock(),hold=R:NextNumber(.9,1.4),depth=size.Y+.4})
  slab.CFrame=fr-Vector3.yAxis*(size.Y+.4)
 end
 for _=1,math.floor(6*strength) do
  local s=R:NextNumber(.3,.7)
  local chunk=plain(self.folder,'GeodeRubble',soil:Lerp(Color3.new(0,0,0),R:NextNumber(0,.2)),Enum.Material.SmoothPlastic)
  chunk.Size=Vector3.new(s,s*R:NextNumber(.6,1),s*R:NextNumber(.7,1.2))
  local a=R:NextNumber(0,math.pi*2)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  self:fling(chunk,CFrame.new(ground+out*rec.r*.8+Vector3.yAxis*.3),(out+toward*.5)*R:NextNumber(5,11)+Vector3.yAxis*R:NextNumber(9,16),R,1.4)
 end
 if rec.dust then rec.dust:Emit(math.floor(14*strength)) end
end
-- The modifiers it shows (owner, Nov 28 latest: "when it lands the cycling
-- stops and it just has the star ui, then in multiple stages based on the
-- stars it collects modifiers"): none until it has landed, then modifier k
-- from Nodes.revealAt(k) after LandAt (server time, so every client shows
-- the same stage at the same moment).
function GV:modsShown(rec,serverNow)
 local part=rec.part
 local landAt=part:GetAttribute('LandAt') or 0
 if (part:GetAttribute('FlyAt') or 0)<=0 or landAt<=0 or serverNow<landAt then return 0 end
 local mask=0
 for k,b in ipairs(Mods.parse(part:GetAttribute('Mods'))) do
  if serverNow>=landAt+Nodes.revealAt(k) then mask=bit32.bor(mask,b) else break end
 end
 return mask
end
-- A tug in the green (all clients, from Tugs): 0 to 2 random bits of the
-- shell torn off toward the puller (ROPE.TUG_BITS; the same ones on every
-- client, from the rock's seed and the tug's number), small stone chips and
-- a puff of dust with them. What is left bursts off as it flies.
function GV:tugChip(rec,tug,quiet)
 local alive={}
 for _,pc in ipairs(rec.pieces) do if not pc.gone then table.insert(alive,pc) end end
 local R=Random.new(math.floor(rec.seed*100)+tug*97)
 local bits=Nodes.ROPE.TUG_BITS
 local count=math.min(#alive,R:NextInteger(bits[1],bits[2]))
 if count<=0 then return end
 if rec.inner then rec.inner:Destroy();rec.inner=nil end
 local frame=rec.frame or rec.part.CFrame
 for _=1,count do
  local pc=table.remove(alive,R:NextInteger(1,#alive))
  if quiet then self:dropPiece(rec,pc,frame,true)
  else
   -- (Torn toward you: its own way out, plus your pull.)
   pc.gone=true
   for _,c in ipairs(pc.cracks) do c.part:Destroy() end
   pc.cracks={}
   pc.part.Parent=self.folder
   local toward=self:pullDir(rec) or Vector3.zero
   local out=frame:VectorToWorldSpace(pc.normal)
   self:fling(pc.part,frame*pc.rel,out*R:NextNumber(7,12)+toward*R:NextNumber(6,12)+Vector3.yAxis*R:NextNumber(7,13),R,1.6)
  end
 end
 if quiet or not rec.gem then return end
 local reduced=self:reduced()
 local at=frame.Position
 if not reduced then
  for _=1,2+count*2 do
   local s=rec.r*R:NextNumber(.08,.17)
   local bit=plain(self.folder,'GeodeChip',rec.stone:Lerp(Color3.new(0,0,0),R:NextNumber(0,.15)),Enum.Material.SmoothPlastic)
   bit.Size=Vector3.new(s,s*R:NextNumber(.6,1),s*R:NextNumber(.7,1.2))
   local out=R:NextUnitVector()
   out=Vector3.new(out.X,math.abs(out.Y),out.Z)
   self:fling(bit,CFrame.new(at+out*rec.r*.85),out*R:NextNumber(7,14)+Vector3.yAxis*R:NextNumber(5,10),R,1)
  end
  if rec.dust then rec.dust:Emit(4+3*count) end
 end
 local audio=self.ctx.audio
 if audio then
  audio:play('shovel_break',at,{level=.45+.1*count,pitch=.9+R:NextNumber(0,.25)})
  audio:play('geode_crack',at,{level=.3+.1*count,pitch=1.05+R:NextNumber(0,.2)})
 end
end
-- A clover given (all clovers): a knock, dust and sparkles. No pause.
function GV:starChip(rec,stars,starMax)
 local frame=rec.frame or rec.part.CFrame
 self:kick(rec,.16,.25)
 local reduced=self:reduced()
 if rec.dust and not reduced then rec.dust:Emit(8) end
 if rec.sparkle then rec.sparkle:Emit(reduced and 4 or 12) end
 rec.flashAt=os.clock()
 if self.ctx.audio then
  local at=frame.Position
  self.ctx.audio:play('geode_crack',at,{level=.55,pitch=1+.06*stars})
  self.ctx.audio:play('shovel_break',at,{level=.4,pitch=1.05})
 end
end
function GV:dropPiece(rec,pc,frame,quiet,R)
 pc.gone=true
 for _,c in ipairs(pc.cracks) do c.part:Destroy() end
 pc.cracks={}
 if quiet then pc.part:Destroy();return end
 pc.part.Parent=self.folder
 local out=frame:VectorToWorldSpace(pc.normal)
 self:fling(pc.part,frame*pc.rel,out*R:NextNumber(6,11)+Vector3.yAxis*R:NextNumber(5,10),R,1.6)
end
-- What a thrown piece lands on: everything but the gems, their effects and
-- the players.
function GV:floorFilter()
 local skip={self.folder}
 if self.source then table.insert(skip,self.source) end
 for _,player in ipairs(Players:GetPlayers()) do if player.Character then table.insert(skip,player.Character) end end
 self.floorParams.FilterDescendantsInstances=skip
 return self.floorParams
end
-- A piece thrown by hand: it flies, spins, lands on whatever is under it
-- (one ray, at the start), bounces once or twice and shrinks away.
function GV:fling(part,cf,velocity,R,life)
 local hit=workspace:Raycast(cf.Position+Vector3.yAxis*2,Vector3.yAxis*-60,self:floorFilter())
 part.CFrame=cf
 table.insert(self.debris,{part=part,pos=cf.Position,vel=velocity,rot=cf.Rotation,spin=R:NextUnitVector()*R:NextNumber(5,12),
  born=os.clock(),life=life,size=part.Size,floor=hit and hit.Position.Y or cf.Position.Y-40})
end
function GV:kick(rec,amount,hop)
 local R=Random.new()
 rec.joltV+=Vector3.new(R:NextNumber(-1,1),R:NextNumber(-.5,.5),R:NextNumber(-1,1))*amount*14
 rec.hopV+=hop*12
 rec.flashAt=os.clock()
end
-- Dug out far enough to rope (Ready): a few cracks open, a glint through
-- them and a soft chime, as the chip shows.
function GV:reveal(rec)
 if not rec.gem then return end
 rec.flashAt=os.clock();rec.readyAt=rec.flashAt;rec.heat=nil
 if rec.sparkle then rec.sparkle:Emit(8) end
 local camera=workspace.CurrentCamera
 local at=rec.part.Position
 if self.ctx.audio and camera and (camera.CFrame.Position-at).Magnitude<45 then
  self.ctx.audio:play('gem_ready',at,{level=.45,pitch=1.1})
 end
end
-- Moves the crystal, its glow, the shell and its cracks to `cf` at once.
-- (Drawn `rec.scale` times its size by a size modifier, GeodeLook: the
-- pieces sit that much farther out and it rises out of the ground by as
-- much; a Windswept one sways.)
local function scaled(rel,s)
 if s==1 then return rel end
 return rel-rel.Position+rel.Position*s
end
function GV:place(rec,cf)
 local parts,frames=self.moveParts,self.moveFrames
 table.clear(parts);table.clear(frames)
 local s=rec.scale or 1
 if s~=1 then cf=CFrame.new(0,(s-1)*rec.r*.55,0)*cf end
 local turn=rec.look and self:lookTurn(rec,os.clock())
 if turn then cf=cf*turn end
 table.insert(parts,rec.gem);table.insert(frames,cf)
 table.insert(parts,rec.core);table.insert(frames,cf)
 if rec.inner then table.insert(parts,rec.inner);table.insert(frames,cf) end
 for _,pc in ipairs(rec.pieces) do
  if not pc.gone then
   table.insert(parts,pc.part);table.insert(frames,cf*scaled(pc.rel,s))
   for _,c in ipairs(pc.cracks) do table.insert(parts,c.part);table.insert(frames,cf*scaled(c.rel,s)) end
  end
 end
 workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
 rec.frame=cf
end
-- One frame of a geode still in (or on) the ground: roped, pulled, shaken.
function GV:step(rec,clock,dt,serverNow,reduced)
 local part=rec.part
 if part:GetAttribute('Ready')==true and not rec.ready then rec.ready=true;self:reveal(rec) end
 local stage=part:GetAttribute('Stage') or 0
 while rec.stage<stage do rec.stage+=1;self:shellStage(rec,rec.stage,false) end
 -- Tugs (owner, Dec 6: "every tug pulls off random bits"): each knocks
 -- random bits of the shell off, the same ones on every client; a late
 -- join sees them off quietly.
 local tugs=part:GetAttribute('Tugs') or 0
 if (rec.tugs or 0)<tugs then
  local late=rec.tugs==nil
  for t=(rec.tugs or 0)+1,tugs do self:tugChip(rec,t,late) end
 end
 rec.tugs=tugs
 -- Clovers given: a knock and a sparkle (the shell comes off with the tugs).
 local stars=part:GetAttribute('Stars') or 0
 local starMax=part:GetAttribute('StarMax') or 0
 if (rec.stars or 0)<stars and rec.stars~=nil then
  for s=rec.stars+1,stars do self:starChip(rec,s,starMax) end
 end
 rec.stars=stars
 local roped=(part:GetAttribute('RopedBy') or 0)~=0
 local pulling=roped and part:GetAttribute('Pulling')==true
 local paused=serverNow<(part:GetAttribute('PauseUntil') or 0)
 -- How hard it fights: your own pull's bar (GeodeGame), else half while
 -- someone pulls it; the last charge shakes it hardest.
 local chargeAt=part:GetAttribute('ChargeAt') or 0
 local charge=chargeAt>0 and math.clamp((serverNow-chargeAt)/(part:GetAttribute('ChargeFor') or R_CHARGE),0,1) or 0
 local target=charge>0 and 1 or rec.localTension or (pulling and .5 or 0)
 rec.tension+=(target-rec.tension)*math.min(1,dt*(pulling and 6 or 3))
 rec.pulling=pulling
 if chargeAt>0 and not rec.charged then
  rec.charged=true
  local audio=self.ctx.audio
  if audio then audio:play('charge',part.Position,{level=1,pitch=.8});audio:play('geode_windup',part.Position,{level=.8,pitch=.75}) end
 end
 if charge>0 then
  -- Cracking all through the charge.
  rec.crackles=rec.crackles or 0
  if charge>=(rec.crackles+1)*.3 and rec.crackles<3 then
   rec.crackles+=1
   if self.ctx.audio then self.ctx.audio:play('geode_crack',part.Position,{level=.8+.1*rec.crackles,pitch=.85+.12*rec.crackles}) end
   self:kick(rec,.12,.15)
  end
 end
 -- While it is pulled the ground at its foot crumbles.
 if pulling and not paused and rec.tension>.35 and clock>=(rec.pebbleAt or 0) and not reduced then
  rec.pebbleAt=clock+.3/(.5+rec.tension)
  local R=Random.new()
  local at=(rec.frame or part.CFrame).Position-Vector3.yAxis*rec.r*.6
  local s=R:NextNumber(.2,.45)
  local bit=plain(self.folder,'GeodeChip',rec.stone:Lerp(Color3.new(0,0,0),R:NextNumber(0,.2)),Enum.Material.SmoothPlastic)
  bit.Size=Vector3.new(s,s*R:NextNumber(.6,1),s)
  local out=R:NextUnitVector()*Vector3.new(1,0,1)
  self:fling(bit,CFrame.new(at+out*rec.r),out*R:NextNumber(3,7)+Vector3.yAxis*R:NextNumber(5,9),R,1)
 end
 local shown=self:modsShown(rec,serverNow)
 if rec.modFX then rec.modFX.set(shown) end
 self:lookStep(rec,clock,dt,shown)
 -- The knock springs back (stiff, a little bounce).
 rec.joltV+=(-rec.jolt*220-rec.joltV*15)*dt;rec.jolt+=rec.joltV*dt
 rec.hopV+=(-rec.hop*260-rec.hopV*16)*dt;rec.hop+=rec.hopV*dt
 local moving=rec.jolt.Magnitude>1e-3 or rec.joltV.Magnitude>1e-3 or math.abs(rec.hop)>1e-3
 local loose=part:GetAttribute('Loose')==true
 local grip=part:GetAttribute('Grip') or 3
 local shiver=not loose and not roped and grip<=2 and not reduced
 if roped or loose or shiver or moving or rec.tension>1e-3 or rec.placedAt~=part.CFrame then
  rec.placedAt=part.CFrame
  local cf=part.CFrame
  -- On the rope it creeps out toward you a little each stage and leans
  -- into the pull.
  local dir=roped and self:pullDir(rec)
  if dir then
   local creep=math.min(.5,stage*.08+rec.tension*.12)*rec.r
   local lean=rec.tension*.18
   cf=CFrame.new(dir*creep)*cf
   if lean>1e-3 then cf=CFrame.new(cf.Position)*CFrame.fromAxisAngle(Vector3.yAxis:Cross(dir).Unit,lean)*cf.Rotation end
  end
  local wobble=CFrame.identity
  if (pulling and not paused) or charge>0 then
   -- Pulled: a hard shake that grows as the bar fills, hardest in the
   -- charge (on the time-scaled clock: it slows in the slow moment).
   local t=(self.tclock or clock)*38+rec.seed
   local amp=(.014+.05*rec.tension+.12*charge)*(reduced and .3 or 1)
   wobble=CFrame.new(math.noise(t,.5)*amp*rec.r,math.noise(.9,t)*amp*rec.r*.6,math.noise(t,2.3)*amp*rec.r)
    *CFrame.Angles(math.noise(t,1.3)*amp,math.noise(2.7,t)*amp,math.noise(t,4.1)*amp)
  elseif shiver then
   -- Two cells left: it shivers, now and then a harder shudder.
   local t=clock*34+rec.seed
   local burst=math.max(0,math.sin(clock*2.1+rec.seed))^8
   local amp=.012+.05*burst
   wobble=CFrame.Angles(math.noise(t,1.3)*amp,math.noise(2.7,t)*amp,math.noise(t,4.1)*amp)
  end
  self:place(rec,CFrame.new(0,rec.hop,0)*cf*CFrame.Angles(rec.jolt.X,rec.jolt.Y,rec.jolt.Z)*wobble)
 elseif rec.look and rec.look.sway then
  self:place(rec,part.CFrame)
 end
 -- Plain stone until it is dug out far enough to rope: no light, no
 -- sparkles, no cracks.
 if not rec.ready then
  if rec.pl.Enabled then rec.pl.Enabled=false end
  rec.core.Transparency=1;rec.sparkle.Rate=0
  return
 end
 -- Glow by stage and pull, breathing, flashing at a stage or a reveal.
 local glow=GV.GLOW
 local flash=math.max(0,1-(clock-(rec.flashAt or -10))/.35)
 local breathe=.5+.5*math.sin(clock*(2+stage*1.6)+rec.seed)
 -- (Lit by its stars: a third of them, two thirds, all.)
 local lit=math.max(math.min(stage,3),starMax>0 and math.min(3,math.ceil(stars/starMax*3-1e-6)) or 0)
 local bright=glow.light[lit+1]*(.8+.2*breathe)+flash*2.5*(lit+1)/2+rec.tension*2+charge*6
 rec.pl.Enabled=bright>.02
 rec.pl.Brightness=bright
 rec.core.Transparency=math.clamp(glow.core[lit+1]-.08*breathe*math.min(lit,1)-flash*.35-rec.tension*.2-charge*.3,0,1)
 rec.sparkle.Rate=reduced and 0 or glow.rate[lit+1]+rec.tension*10+charge*30
 local heat=math.clamp(glow.crack[lit+1]+rec.tension*.5+flash*.4+charge,0,1)
 -- The cracks open over .35 s when it turns Ready.
 local open=ease((clock-(rec.readyAt or -10))/.35)
 if open<1 or math.abs(heat-(rec.heat or -1))>.02 then
  rec.heat=open>=1 and heat or nil
  local color=rec.light:Lerp(WHITE,heat)
  local shown=1-(1-math.clamp(.4-heat*.4,0,1))*open
  for _,pc in ipairs(rec.pieces) do
   if not pc.gone then for _,c in ipairs(pc.cracks) do c.part.Color=color;c.part.Transparency=shown end end
  end
 end
end
-- In the air (FlyAt .. LandAt): the arc to your feet, tumbling, glittering;
-- then the landing (once), and it lies at the server's landed frame.
function GV:stepFlight(rec,clock,serverNow)
 local part=rec.part
 local dt=math.min(.1,clock-(rec.lookClock or clock));rec.lookClock=clock
 local flyAt=part:GetAttribute('FlyAt') or 0
 local flyFor=math.max(.05,part:GetAttribute('FlyFor') or 1)
 local from,to=part:GetAttribute('FlyFrom'),part:GetAttribute('FlyTo')
 if typeof(from)~='Vector3' or typeof(to)~='Vector3' then return end
 -- The rest of the shell bursts off as it leaves (quietly for a late join),
 -- and its dust comes out with it, where the rock broke (owner, Dec 6:
 -- "dust shuld come when the rock breaks").
 if not rec.flight then
  local late=(serverNow-flyAt)>.5
  local at=rec.gem and rec.gem.Position or part.Position
  self:shellStage(rec,rec.stage+1,late,true)
  if late then rec.dusted=true else self:dustBurst(rec,at) end
  self:prizeMake(rec)
 end
 local shown=self:modsShown(rec,serverNow)
 if rec.modFX then rec.modFX.set(shown) end
 local land=Nodes.landFrame(rec.seed,to)
 local u=(serverNow-flyAt)/flyFor
 if not rec.flight then
  local R=Random.new(math.floor(rec.seed*10))
  rec.flight={start=(rec.frame or part.CFrame).Rotation,axis=R:NextUnitVector(),turns=flyFor>1.1 and 2 or 1}
  if u<.5 and self.ctx.audio then self.ctx.audio:play('jav_whoosh',from,{level=.8,pitch=.75}) end
 end
 local f=rec.flight
 local prize=rec.prize
 if u<1 then
  -- In the air it cycles sizes, outlines and effects (GeodeLook); a
  -- formula just tumbles over, growing out of the rock.
  if not prize then self:lookCycle(rec,clock,dt,math.max(0,u)) end
  local pos=Nodes.arc(from,to,part:GetAttribute('FlyApex') or 8,math.max(0,u))
  local rot=f.start:Lerp(land.Rotation,ease(u))*CFrame.fromAxisAngle(f.axis,math.pi*2*f.turns*math.max(0,u))
  self:place(rec,CFrame.new(pos)*rot)
  if prize then
   -- (Whole turns, so it comes down standing.)
   local tumble=CFrame.fromAxisAngle(f.axis,math.pi*2*f.turns*math.max(0,u))
   prize.place(CFrame.new(pos)*CFrame.Angles(0,clock*1.6,0)*tumble,.45+.55*ease(math.max(0,u)/.35),clock)
  end
  rec.sparkle.Rate=self:reduced() and 0 or 45
  rec.pl.Enabled=true;rec.pl.Brightness=4.5
  rec.core.Transparency=prize and 1 or .35
 else
  -- Landed: the cycling stops; then its modifiers land one by one.
  if not rec.landed then rec.landed=true;self:lookCycleEnd(rec);self:land(rec,to) end
  if not prize then self:lookStep(rec,clock,dt,shown) end
  -- The knock of the landing springs out.
  local dt=math.min(.1,clock-(rec.lastLand or clock));rec.lastLand=clock
  rec.joltV+=(-rec.jolt*220-rec.joltV*15)*dt;rec.jolt+=rec.joltV*dt
  rec.hopV+=(-rec.hop*260-rec.hopV*16)*dt;rec.hop+=rec.hopV*dt
  self:place(rec,CFrame.new(0,rec.hop,0)*land*CFrame.Angles(rec.jolt.X,rec.jolt.Y,rec.jolt.Z))
  if prize then
   -- It rises to float where its vial will (ItemView: FLOAT over the
   -- vial, which stands 1.3 over the ground), bobbing and turning as it
   -- will there, so the handover at the break does not jump.
   local ground=to.Y-rec.r*Nodes.ROPE.REST
   local home=Vector3.new(to.X,ground+1.3+(rec.prizeFloat or 2.2),to.Z)
   local rise=ease((serverNow-(flyAt+flyFor))/.35)
   local bob=self:reduced() and 0 or .35*math.sin(clock*2.4+to.X)
   local pos=to:Lerp(home,rise)+Vector3.yAxis*(rec.hop+bob*rise)
   prize.place(CFrame.new(pos)*CFrame.Angles(0,clock*1.6,0)*CFrame.Angles(rec.jolt.X,0,rec.jolt.Z),1,clock)
  end
  -- It hums, brighter and faster, until it becomes the ore.
  local hum=.5+.5*math.sin(clock*(6+3*math.clamp(serverNow-(flyAt+flyFor),0,3)))
  rec.sparkle.Rate=self:reduced() and 0 or 18
  rec.pl.Enabled=true;rec.pl.Brightness=4+2.5*hum
  rec.core.Transparency=prize and 1 or .38-.18*hum
 end
end
-- What flies out is what the geode held (owner, Dec 8: "pulling something
-- from a geode should not use the old crystal models -- that is a bug"):
-- since Nov 29 that is a formula (the server rolls it as the geode leaves
-- the ground, scene.geodeFly: Source, SourceColor), drawn as its own model
-- (ItemView.formula, ctx.formula). The crystal stays, unseen, for where
-- things are; the light and sparkles take the formula's colour.
function GV:prizeMake(rec)
 local make=self.ctx.formula
 local kind=rec.part:GetAttribute('Source')
 if rec.prize or not make or type(kind)~='string' or not rec.model then return end
 local color=rec.part:GetAttribute('SourceColor')
 color=typeof(color)=='Color3' and color or rec.light
 local ok,prize=pcall(make,rec.model,kind,color)
 if not ok or type(prize)~='table' then return end
 rec.prize=prize
 rec.prizeFloat=self.ctx.formulaFloat
 if rec.gem then
  rec.gem.LocalTransparencyModifier=1
  for _,d in ipairs(rec.gem:GetDescendants()) do if d:IsA('BasePart') then d.LocalTransparencyModifier=1 end end
 end
 if rec.inner then rec.inner:Destroy();rec.inner=nil end
 if rec.modFX then rec.modFX.destroy();rec.modFX=nil end
 rec.pl.Color=color
 rec.sparkle.Color=ColorSequence.new(WHITE,color)
end
-- The thump: shake, a short freeze for the puller (and anyone right by it),
-- dust, and rock knocked out of the ground round it, in the ground's colour.
function GV:land(rec,to)
 local ctx=self.ctx
 local reduced=self:reduced()
 local share=Nodes.share(rec.r)
 local ground=to-Vector3.yAxis*rec.r*Nodes.ROPE.REST
 local hit=workspace:Raycast(ground+Vector3.yAxis*4,Vector3.yAxis*-12,self:floorFilter())
 local soil=hit and hit.Instance:IsA('BasePart') and hit.Instance.Color or rec.stone
 if hit then ground=hit.Position end
 local me=Players.LocalPlayer
 local mine=me~=nil and rec.part:GetAttribute('FlyBy')==me.UserId
 local camera=workspace.CurrentCamera
 local distance=camera and (camera.CFrame.Position-ground).Magnitude or 1e9
 if ctx.audio then
  ctx.audio:play('wx_rock_hit',ground,{level=1,pitch=.62+.12*(1-share)})
  ctx.audio:play('stone_land',ground,{level=.9,pitch=.8})
  ctx.audio:play('gem_land',ground,{level=.6,pitch=.75})
 end
 if ctx.beat and distance<GV.NEAR_BREAK and not reduced then pcall(ctx.beat,'HeavySplit',ground,workspace:GetServerTimeNow(),1+.6*share) end
 if ctx.freeze and not reduced and (mine or distance<25) then
  pcall(ctx.freeze,.09+.05*share,{tint=rec.color,shake=.2+.12*share,punch=3+2*share})
 end
 self:kick(rec,.12,.35)
 if ctx.effects then pcall(ctx.effects.Pulse,ground+Vector3.yAxis*.1,soil:Lerp(WHITE,.4),.5,(6+6*share)*(reduced and .6 or 1),.6) end
 -- Dust thrown out low round it.
 local holder=plain(self.folder,'GeodeLanding',soil);holder.Transparency=1;holder.Size=Vector3.new(rec.r*1.6,.1,rec.r*1.6);holder.Position=ground+Vector3.yAxis*.4
 local dust=emitter(holder,'LandingDust')
 dust.Texture=SMOKE;dust.LightEmission=0;dust.LightInfluence=.7;dust.Color=ColorSequence.new(soil:Lerp(WHITE,.35),soil:Lerp(WHITE,.15))
 dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.2),NumberSequenceKeypoint.new(1,3.6+2*share)})
 dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.5,.65),NumberSequenceKeypoint.new(1,1)})
 dust.Lifetime=NumberRange.new(.8,1.6);dust.Speed=NumberRange.new(10,22);dust.SpreadAngle=Vector2.new(80,8);dust.Drag=4.5
 dust.EmissionDirection=Enum.NormalId.Top;dust.Acceleration=Vector3.new(0,2,0);dust.Rotation=NumberRange.new(0,360);dust.RotSpeed=NumberRange.new(-30,30)
 dust.Shape=Enum.ParticleEmitterShape.Disc;dust.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface;dust.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward
 dust:Emit(reduced and 10 or math.floor(22+16*share))
 task.delay(2.5,function() holder:Destroy() end)
 if reduced then return end
 local R=Random.new()
 -- Slabs of the ground knocked up round it, tilted out, that sink back.
 local count=7+math.floor(4*share)
 local turn=R:NextNumber(0,math.pi*2)
 for i=1,count do
  local a=turn+i/count*math.pi*2+R:NextNumber(-.2,.2)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  local at=ground+out*(rec.r*.85+R:NextNumber(.6,1.8))
  local size=Vector3.new(R:NextNumber(1,1.9),R:NextNumber(.35,.7),R:NextNumber(.8,1.5))*(.75+.5*share)
  local slab=plain(self.folder,'GeodeSlab',soil:Lerp(Color3.new(0,0,0),R:NextNumber(.05,.2)),Enum.Material.SmoothPlastic)
  slab.Size=size;slab.CastShadow=true
  local frame=CFrame.lookAt(at,at+out)*CFrame.Angles(R:NextNumber(.35,.8),R:NextNumber(-.3,.3),R:NextNumber(-.2,.2))
  table.insert(self.slabs,{part=slab,frame=frame,born=os.clock(),hold=R:NextNumber(1.3,1.8),depth=size.Y+.4})
  slab.CFrame=frame-Vector3.yAxis*(size.Y+.4)
 end
 -- Chunks thrown up out of it.
 for _=1,8+math.floor(6*share) do
  local s=R:NextNumber(.35,.85)*(.8+.5*share)
  local chunk=plain(self.folder,'GeodeRubble',soil:Lerp(Color3.new(0,0,0),R:NextNumber(0,.18)),Enum.Material.SmoothPlastic)
  chunk.Size=Vector3.new(s,s*R:NextNumber(.6,1),s*R:NextNumber(.7,1.3))
  local a=R:NextNumber(0,math.pi*2)
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  self:fling(chunk,CFrame.new(ground+out*rec.r*.6+Vector3.yAxis*.3),out*R:NextNumber(7,15)+Vector3.yAxis*R:NextNumber(12,20),R,1.7)
 end
end
-- The break (owner, Nov 27: "use the client freeze not just a regular
-- pause"): for Nodes.breakHold the whole game freezes for the one who broke
-- it and anyone beside it (the client hit-stop: world, drones, particles,
-- you and the camera), with the crystal shaking hard and its light
-- swelling; then it bursts, as the server sends every gem out at once.
-- Farther away there is no freeze, only the same shake.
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
-- little, light and glow swelling.
function GV:tense(rec,u)
 if rec.broken or not rec.gem then return end
 local t=os.clock()*60+rec.seed
 local amp=(.09+.05*(1-u))*(self:reduced() and .3 or 1)
 local shake=CFrame.new(math.noise(t,.5)*amp*rec.r*.4,math.noise(.9,t)*amp*rec.r*.3,math.noise(t,2.3)*amp*rec.r*.4)
  *CFrame.Angles(math.noise(t,1.3)*amp,math.noise(2.7,t)*amp,math.noise(t,4.1)*amp)
 self:place(rec,rec.part.CFrame*shake)
 rec.core.Transparency=math.clamp(.3-.3*u,0,1)
 if rec.pl then rec.pl.Enabled=true;rec.pl.Brightness=5+6*u end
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
 -- The ground lights up.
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
-- It became the ore (owner, Nov 28: "dont split the ore any more"): the
-- server's pickup takes its place where it lies; a glint covers the swap.
function GV:keep(rec)
 if rec.broken then return end
 rec.broken=true
 local at=rec.gem and rec.gem.Position or rec.part.Position
 self:dustBurst(rec,at)
 local holder=plain(self.folder,'GeodeKept',rec.light);holder.Transparency=1;holder.Size=Vector3.one;holder.Position=at
 local glint=emitter(holder,'KeptGlint')
 glint.Texture=SPARKLE;glint.LightEmission=1;glint.Brightness=2;glint.Color=ColorSequence.new(WHITE,rec.light)
 glint.Size=seq(.45,0);glint.Lifetime=NumberRange.new(.3,.6);glint.Speed=NumberRange.new(4,10);glint.SpreadAngle=Vector2.new(180,180);glint.Drag=3
 glint:Emit(self:reduced() and 8 or 30)
 local flash=Instance.new('PointLight');flash.Color=rec.light;flash.Range=rec.r*5+10;flash.Brightness=5;flash.Shadows=false;flash.Parent=holder
 table.insert(self.flashes,{light=flash,at=os.clock(),life=.6,peak=5})
 task.delay(2,function() holder:Destroy() end)
 self:clear(rec)
 if self.ctx.audio then self.ctx.audio:play('gem_ready',at,{level=.7,pitch=1}) end
end
-- Its dust (owner, Dec 6: "when you get a geode add a bunch of dust
-- particles that fly out (circles with low opacity with HUGE range in
-- sizing) then some text that says like ruby dust or depending on where you
-- get it"). Server scene.geodeDust sets DustOre and DustAmount with the
-- break. Faint round discs of the ore's colour, from specks to discs bigger
-- than the geode, thrown out in every direction and drifting down slowly as
-- they thin out; then its name rises over it: "+120" and "RUBY DUST" in the
-- ore's colour, lit from above with the ink outline (Flat), and settles.
GV.DUST_DISC='rbxasset://textures/ui/VR/circleWhite.png'
function GV:dustBurst(rec,at)
 if rec.dusted then return end
 local part=rec.part
 local ore=tonumber(part:GetAttribute('DustOre'))
 local amount=tonumber(part:GetAttribute('DustAmount'))
 if not ore or not amount then return end
 rec.dusted=true
 local S=self.ctx.shops
 local def=S and S.DUST and S.DUST[ore]
 local color=def and Color3.fromRGB(def.color[1],def.color[2],def.color[3]) or rec.light or WHITE
 local name=def and def.name or 'Geode'
 local reduced=self:reduced()
 local holder=plain(self.folder,'GeodeDust',color);holder.Transparency=1;holder.Size=Vector3.one;holder.Position=at
 -- Three layers of the same round disc, so the sizes run from a speck to
 -- bigger than the geode: many small fast ones, middling ones, a few huge
 -- slow ones; all faint, all fading as they go.
 local layers={
  {n=70,size={.12,.9},speed={18,46},life={.9,1.8},alpha=.55,drag=3.2},
  {n=34,size={1,3.2},speed={9,26},life={1.4,2.6},alpha=.72,drag=2.4},
  {n=12,size={4,9},speed={4,12},life={2,3.4},alpha=.86,drag=1.6},
 }
 for i,l in ipairs(layers) do
  local e=emitter(holder,'Dust'..i)
  e.Texture=GV.DUST_DISC;e.Orientation=Enum.ParticleOrientation.FacingCamera
  e.LightEmission=.25;e.LightInfluence=.2;e.Brightness=1.1
  e.Color=ColorSequence.new(color:Lerp(WHITE,.35),color)
  local lo,hi=l.size[1],l.size[2]
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,(lo+hi)*.25,(hi-lo)*.25),NumberSequenceKeypoint.new(.2,(lo+hi)*.5,(hi-lo)*.5),NumberSequenceKeypoint.new(1,(lo+hi)*.62,(hi-lo)*.6)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.08,l.alpha),NumberSequenceKeypoint.new(.6,l.alpha+.06),NumberSequenceKeypoint.new(1,1)})
  e.Lifetime=NumberRange.new(l.life[1],l.life[2]);e.Speed=NumberRange.new(l.speed[1],l.speed[2])
  e.SpreadAngle=Vector2.new(180,180);e.Drag=l.drag;e.Acceleration=Vector3.new(0,-2.2,0)
  e.Shape=Enum.ParticleEmitterShape.Sphere;e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
  e.ZOffset=i*.1
  e:Emit(math.floor(l.n*(reduced and .35 or 1)))
 end
 if self.ctx.audio then
  self.ctx.audio:play('stone_land',at,{level=.6,pitch=1.35})
  self.ctx.audio:play('sale_credit',at,{level=.55,pitch=1.25})
 end
 -- The words, after the dust has come out.
 local F=self.ctx.flat
 -- (Not AlwaysOnTop: drawn that way it never showed at all in Play, Dec 6;
 -- it floats in open air over the burst, so nothing hides it.)
 local bill=Instance.new('BillboardGui');bill.Name='DustWords';bill.LightInfluence=0;bill.AlwaysOnTop=false
 bill.Size=UDim2.fromOffset(420,120);bill.StudsOffsetWorldSpace=Vector3.new(0,rec.r+2.4,0);bill.MaxDistance=160
 bill.Adornee=holder;bill.Parent=holder
 local function word(text,size,y)
  local t
  if F then t=F.label(bill,text,size,color,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,y),Size=UDim2.new(1,0,0,size+8)});F.shine(t,color)
  else
   t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Text=text;t.TextSize=size;t.TextColor3=color;t.Font=Enum.Font.GothamBlack
   t.AnchorPoint=Vector2.new(.5,.5);t.Position=UDim2.fromScale(.5,y);t.Size=UDim2.new(1,0,0,size+8);t.Parent=bill
  end
  t.TextTransparency=1
  local ink=t:FindFirstChild('Ink');if ink then ink.Transparency=1 end
  return t,ink
 end
 local plus,plusInk=word('+'..tostring(amount),44,.34)
 local dust,dustInk=word(string.upper(name)..' DUST',30,.74)
 local scale=Instance.new('UIScale');scale.Parent=bill
 local born=os.clock()
 local conn
 conn=game:GetService('RunService').RenderStepped:Connect(function()
  local t=os.clock()-born-.18
  if not bill.Parent then conn:Disconnect();return end
  if t<0 then return end
  -- In with a spring, a slow rise, then away after 2.2 s.
  local inK=math.clamp(t/.12,0,1)
  local spring=1+.45*math.exp(-7*t)*math.cos(t*18)
  local out=math.clamp((t-2.2)/.5,0,1)
  scale.Scale=math.max(.05,spring*(1-.3*out))
  bill.StudsOffsetWorldSpace=Vector3.new(0,rec.r+2.4+math.min(t,2.7)*.55,0)
  local a=1-inK*(1-out)
  plus.TextTransparency=a;dust.TextTransparency=math.clamp(a+(t<.12 and .5 or 0),0,1)
  if plusInk then plusInk.Transparency=a end
  if dustInk then dustInk.Transparency=dust.TextTransparency end
  if t>2.75 then conn:Disconnect() end
 end)
 task.delay(4,function() holder:Destroy() end)
end
-- Whether a gem should be built now: dug to, loose, on a rope or flying,
-- or still buried but close to the camera (so a fresh dig never shows an
-- empty hole while its shell is made).
function GV:wanted(part,distance)
 return part:GetAttribute('Exposed')==true or part:GetAttribute('Loose')==true or (part:GetAttribute('RopedBy') or 0)~=0
  or (part:GetAttribute('FlyAt') or 0)>0 or distance<=GV.PREBUILD
end
function GV:update()
 local clock=os.clock()
 local dt=math.min(.1,clock-(self.last or clock));self.last=clock
 -- (A clock that runs slow in the pull's slow moment: GeodeGame sets timeScale.)
 self.tclock=(self.tclock or clock)+dt*(self.timeScale or 1)
 local serverNow=workspace:GetServerTimeNow()
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position or Vector3.zero
 local reduced=self:reduced()
 for part,rec in pairs(self.records) do
  if not part.Parent then self:remove(part)
  elseif rec.broken then -- (gone; the record goes with its part)
  elseif not rec.gem then
   local distance=(part.Position-eye).Magnitude
   if self.ready and clock>=rec.retry and distance<=GV.FAR and self:wanted(part,distance) then rec.retry=clock+.5;self:build(rec) end
  elseif (part:GetAttribute('BrokenAt') or 0)>0 then if part:GetAttribute('Kept')==true then self:keep(rec) else self:breaking(rec) end
  elseif (part:GetAttribute('FlyAt') or 0)>0 then self:stepFlight(rec,clock,serverNow)
  elseif (part.Position-eye).Magnitude<=GV.FAR or (part:GetAttribute('RopedBy') or 0)~=0 then self:step(rec,clock,dt,serverNow,reduced)
  end
 end
 self:stepRope(clock,dt,serverNow)
 -- Hand-flown pieces: shell, chips and knocked-out rock fly, spin, land
 -- with a bounce or two, then shrink away.
 for i=#self.debris,1,-1 do
  local s=self.debris[i]
  local age=clock-s.born
  if age>=s.life or not s.part.Parent then s.part:Destroy();table.remove(self.debris,i)
  else
   s.vel+=Vector3.new(0,GV.GRAVITY,0)*dt;s.pos+=s.vel*dt
   local bottom=s.floor+s.size.Y*.4
   if s.pos.Y<bottom then
    s.pos=Vector3.new(s.pos.X,bottom,s.pos.Z)
    if s.vel.Y<-3 then s.vel=Vector3.new(s.vel.X*.5,-s.vel.Y*.3,s.vel.Z*.5);s.spin*=.5
    else s.vel=Vector3.new(s.vel.X*.8,0,s.vel.Z*.8);s.spin*=.85 end
   end
   s.rot=s.rot*CFrame.Angles(s.spin.X*dt,s.spin.Y*dt,s.spin.Z*dt)
   local k=math.clamp((s.life-age)/(s.life*.3),0,1)
   s.part.Size=s.size*k
   s.part.CFrame=CFrame.new(s.pos)*s.rot
  end
 end
 -- Knocked-up slabs: up out of the ground at once, a hold, then sink away.
 for i=#self.slabs,1,-1 do
  local s=self.slabs[i]
  local age=clock-s.born
  if age>=s.hold+.9 then s.part:Destroy();table.remove(self.slabs,i)
  else
   local rise=1-(1-math.clamp(age/.08,0,1))^2
   local sink=ease((age-s.hold)/.9)
   s.part.CFrame=s.frame-Vector3.yAxis*(s.depth*(1-rise)+s.depth*sink)
  end
 end
 -- Crystal shards of a break: a hand-flown fall, spinning, shrinking away.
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
end
function GV:destroy()
 self.closed=true
 if self.focusDestroy then self:focusDestroy() end
 for _,c in ipairs(self.connections) do c:Disconnect() end
 self:ropeDestroy()
 if self.poseMute then self.poseMute:Disconnect();self.poseMute=nil end
 for part in pairs(self.records) do self:remove(part) end
 for _,f in ipairs(self.flashes) do if f.grade then f.grade:Destroy() end end
 self.folder:Destroy()
end

-- The rope, the chip, the puller's pose and the crew's ropes (GeodeRope);
-- the pull minigame, its camera and the modifier carousel (GeodeGame).
local installRope=require('./GeodeRope')
local installGame=require('./GeodeGame')
local installLook=require('./GeodeLook')
local installFocus=require('./PullFocus')
installRope(GV,Nodes)
installGame(GV,Nodes,Mods,ModFX)
-- The pull's focus: you, your drones, the rock and the ropes drawn over a
-- dark, grey world (PullFocus).
installFocus(GV)
-- What each modifier does to the rock itself (GeodeLook).
installLook(GV,Mods)

return GV
