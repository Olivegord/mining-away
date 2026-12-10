-- The gem tether (owner, Nov 25: "picking up gems is not satisfying. there
-- has to be a better way. perhaps when you see a gem, there is a prompt to
-- tether to it, which attaches a rope to the gem"). It replaces the
-- vacuum's hold-aim / jiggle / jam / pop for dig gems; the vacuum now takes
-- rubble only.
--
-- Simple, physical, tactile:
--  * one prompt, on the one gem of yours you are looking at: in reach
--    (PROMPT), on screen and not hidden behind rock. E (gamepad D-pad up), a
--    click or a tap on its small chip fires the rope.
--  * the hook flies out on a little arc paying the rope out behind it (a
--    real rope: NODES points under gravity, slack until it is pulled), bites
--    with a clink and yanks the gem up out of its spot.
--  * then it reels in, faster and faster. The gem is dragged by the rope:
--    it falls, bounces and skids on the rock, swings when it hangs below a
--    ledge and scrapes up over a step, spinning as it goes.
--  * (owner, Nov 25, later: "the tether should just have them be dragged
--    behind you and then you have to drop them off at a sell station"; "i
--    like the animation for the tether quite a bit though") the reel stops
--    a rope's length from your backpack (TOW, a little longer for each gem) and the
--    gem is towed: it drags, bounces and tumbles behind you wherever you go.
--  * walk up to a sell station (the server's own stations and radii: the
--    Workshop counter, SELL ORE) and the server takes the towed gems and
--    sells them with your backpack (TowGems). Each lets go of its rope and
--    flies into the counter with a pop, a ding that climbs through the run
--    and a small field of view kick.
--  * the ropes tell the server every TOW_PING seconds which gems you are
--    towing, so they never expire on the way. Lose the rope (die, wander
--    off the map) and the gem lies back where it was found.
--  * up to MAX ropes at once: tether one, then the next.
-- Client-only drawing; the server decides what is collected.
local Players=game:GetService('Players')
local T={}
T.__index=T
T.REACH=40 -- studs a rope may stretch before it is lost (with the margin in step)
-- (Owner, Nov 25: "make tether e, and the prompt much smaller and only when
-- you get closer".) E tethers while the prompt shows; CrewView (PLOT) and
-- Client's other E actions stand aside while the LocalPlayer attribute
-- MA_TetherReady is set.
T.PROMPT=16 -- studs from you a gem shows the prompt
T.MAX=8 -- gems on ropes at once (the server's TOW_MAX; a deposit's haul in one trip)
T.KEY=Enum.KeyCode.E
T.PAD=Enum.KeyCode.DPadUp
local NODES=10 -- points along a rope
local ROPE=Color3.fromRGB(214,190,140)
local ROPE_TAUT=Color3.fromRGB(255,236,190)
local GRAVITY=-80 -- studs/s^2 on the gem and the rope
local REEL_START,REEL_ACCEL,REEL_MAX=7,70,52 -- studs/s, studs/s^2, studs/s
-- (Owner, Nov 25: "the tether should be the backpack not the hand, it
-- should also be longer and more stretchy".)
local TOW,TOW_STEP=10,2.5 -- studs of rope a towed gem trails on (each later gem a little further back); was 5, 1.6
local SPRING=55 -- the rope is elastic: pull back (studs/s^2) per stud it is stretched
local DAMP=5 -- how fast its outward speed is taken off while stretched
local STRETCH_MAX=1.6 -- it never stretches past this times its length
local TOW_PING=.8 -- seconds between telling the server what you tow (the server allows about 3 commands a second, shared with the vacuum)
local DELIVER=.45 -- seconds a delivered gem takes to fly into the counter
local SPARK_TEX='rbxasset://textures/particles/sparkles_main.dds'

function T.new(ctx: any)
 local self=setmetatable({ctx=ctx,ropes={},runAt=-10,run=0,fovApplied=0,fovKick=0},T)
 local folder=Instance.new('Folder');folder.Name='GemTether';folder.Parent=workspace;self.folder=folder
 -- The prompt sits on an invisible anchor moved to the chosen gem.
 local anchor=Instance.new('Part');anchor.Name='TetherPrompt';anchor.Anchored=true;anchor.CanCollide=false
 anchor.CanQuery=false;anchor.CanTouch=false;anchor.Transparency=1;anchor.Size=Vector3.one*.2;anchor.Parent=folder
 local prompt=Instance.new('ProximityPrompt');prompt.Name='Tether';prompt.ActionText='Tether';prompt.ObjectText=''
 prompt.KeyboardKeyCode=T.KEY;prompt.GamepadKeyCode=T.PAD;prompt.HoldDuration=0
 prompt.MaxActivationDistance=T.PROMPT+6;prompt.RequiresLineOfSight=false;prompt.ClickablePrompt=false
 prompt.Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow;prompt.Style=Enum.ProximityPromptStyle.Custom
 prompt.Enabled=false;prompt.Parent=anchor
 self.anchor=anchor;self.prompt=prompt
 self.triggered=prompt.Triggered:Connect(function() self:fire(os.clock()) end)
 -- Its look (the prompt's own is hidden): a small key chip and a word just
 -- over the gem; a click or a tap on it fires too.
 local me=Players.LocalPlayer
 local gui=Instance.new('BillboardGui');gui.Name='TetherChip';gui.Size=UDim2.fromOffset(110,32);gui.StudsOffsetWorldSpace=Vector3.new(0,1.6,0)
 gui.AlwaysOnTop=true;gui.LightInfluence=0;gui.Active=true;gui.ResetOnSpawn=false;gui.Enabled=false;gui.Adornee=anchor
 -- Flat (owner, Nov 25 UI overhaul): a bone key square on a soot block.
 local mono=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
 local button=Instance.new('TextButton');button.BackgroundColor3=Color3.fromRGB(78,73,72);button.BackgroundTransparency=0;button.BorderSizePixel=0
 button.Size=UDim2.fromScale(1,1);button.AutoButtonColor=false;button.Text='';button.Parent=gui
 -- A dusk mesh gradient under the key and the price (Nov 26 gradients).
 local flat=Shops and Shops.Flat
 if flat then flat.mesh(button,'dusk',{ZIndex=1});if flat.depth then flat.depth(button,{tone='dark',pattern=false,outline=2,color=flat.MESH_BASE.dusk}) end end
 local key=Instance.new('TextLabel');key.BackgroundColor3=Color3.fromRGB(246,244,243);key.BorderSizePixel=0;key.Size=UDim2.fromOffset(32,32);key.Position=UDim2.fromOffset(0,0);key.ZIndex=3
 key.FontFace=mono;key.TextSize=17;key.TextColor3=Color3.fromRGB(78,73,72);key.Text='E';key.Parent=button
 local word=Instance.new('TextLabel');word.BackgroundTransparency=1;word.Size=UDim2.new(1,-42,1,0);word.Position=UDim2.fromOffset(42,0)
 word.FontFace=mono;word.TextSize=16;word.TextColor3=Color3.fromRGB(246,244,243);word.TextXAlignment=Enum.TextXAlignment.Left
 word.RichText=true;word.Text='Tether';word.ZIndex=3;word.Parent=button
 local holder=me and me:FindFirstChildOfClass('PlayerGui')
 gui.Parent=holder or folder
 self.chip=gui;self.chipKey=key;self.chipWord=word
 self.clicked=button.Activated:Connect(function() self:fire(os.clock()) end)
 -- Sparkles for the hook's bite and the catch.
 local burst=Instance.new('Part');burst.Name='TetherBurst';burst.Anchored=true;burst.CanCollide=false;burst.CanQuery=false
 burst.CanTouch=false;burst.Transparency=1;burst.Size=Vector3.one*.2;burst.Parent=folder
 local spark=Instance.new('ParticleEmitter');spark.Texture=SPARK_TEX;spark.Rate=0;spark.LightEmission=.7;spark.LightInfluence=0
 spark.Lifetime=NumberRange.new(.2,.45);spark.Speed=NumberRange.new(5,12);spark.SpreadAngle=Vector2.new(180,180);spark.Drag=6
 spark.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.4),NumberSequenceKeypoint.new(1,0)})
 spark.Parent=burst
 self.burst=burst;self.spark=spark
 return self
end

local function rootOf(player: Player?): BasePart?
 local character=player and player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end
-- The rope's near end: your backpack (the back of your torso). (The name
-- handOf is kept from when it was your right hand.)
local function handOf(player: Player): Vector3?
 local character=player.Character
 if not character then return nil end
 local torso=character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso')
 if torso and torso:IsA('BasePart') then return torso.CFrame:PointToWorldSpace(Vector3.new(0,.3,.75)) end
 local root=rootOf(player)
 return root and root.CFrame:PointToWorldSpace(Vector3.new(1.2,.2,-.6)) or nil
end
function T:reduced(): boolean
 return self.ctx.reduced~=nil and self.ctx.reduced()==true
end
-- The ground under a point: the dig rock where it is drawn, else whatever
-- is under it (the hub, the paths to the counter).
function T:floorAt(at: Vector3): number?
 local f=self.ctx.surfaceY
 local y=f and f(at)
 if y then return y end
 local params=self.floorParams
 if not params then params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;self.floorParams=params end
 local me=Players.LocalPlayer
 local skip={self.folder}
 if me and me.Character then table.insert(skip,me.Character) end
 local view=self.ctx.pickups and self.ctx.pickups.parent
 if view then table.insert(skip,view) end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(at+Vector3.yAxis*8,Vector3.yAxis*-80,params)
 return hit and hit.Position.Y or nil
end
function T:puff(at: Vector3,color: Color3,count: number)
 if self:reduced() then return end
 self.burst.CFrame=CFrame.new(at)
 self.spark.Color=ColorSequence.new(Color3.new(1,1,1),color)
 self.spark:Emit(count)
end
function T:play(name: string,at: Vector3?,opts: any)
 if self.ctx.audio then self.ctx.audio:play(name,at,opts) end
end

-- A gem you can see: in front of the camera, on screen, and no dig rock
-- between it and the camera.
function T:visible(camera: Camera,at: Vector3): (boolean,number)
 local point,onScreen=camera:WorldToViewportPoint(at)
 if not onScreen or point.Z<=0 then return false,math.huge end
 local size=camera.ViewportSize
 local off=Vector2.new(point.X/size.X-.5,point.Y/size.Y-.5).Magnitude
 local rock=self.ctx.rock and self.ctx.rock()
 if rock then
  local params=self.params
  if not params then params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;self.params=params end
  params.FilterDescendantsInstances={rock}
  local from=camera.CFrame.Position
  local to=at-from
  if to.Magnitude>.5 then
   local hit=workspace:Raycast(from,to-to.Unit*.6,params)
   if hit then return false,math.huge end
  end
 end
 return true,off
end
function T:tethered(r: any): boolean
 for _,rope in ipairs(self.ropes) do if rope.r==r then return true end end
 return false
end
-- Picks the gem the prompt goes on: the one nearest the middle of the screen
-- (and a little, the nearest to you).
function T:stepPrompt(now: number)
 local me=Players.LocalPlayer
 local root=rootOf(me)
 local camera=workspace.CurrentCamera
 local pickups=self.ctx.pickups
 if not root or not camera or not pickups or not pickups.digGems or #self.ropes>=T.MAX then
  self.target=nil;self:show(false);return
 end
 if now<(self.scanAt or 0) then
  if self.target and self.target.r.view.Parent then self.anchor.CFrame=CFrame.new(self.target.r.drawPosition or self.target.r.pos) end
  return
 end
 self.scanAt=now+.1
 -- Long Rope gear (Shops.GEAR): the server publishes the lasso distance.
 local lasso=me:GetAttribute('MA_RopeReach')
 if type(lasso)=='number' and lasso~=T.PROMPT then
  T.PROMPT=math.clamp(lasso,8,40);T.REACH=math.max(40,T.PROMPT*2.2);self.prompt.MaxActivationDistance=T.PROMPT+6
 end
 local best,bestScore
 for _,c in ipairs(pickups:digGems(me.UserId)) do
  local at=c.r.drawPosition or c.r.pos
  if at and not self:tethered(c.r) and (at-root.Position).Magnitude<=T.PROMPT then
   local seen,off=self:visible(camera,at)
   if seen then
    local score=off+(at-root.Position).Magnitude/T.PROMPT*.25
    if not bestScore or score<bestScore then best,bestScore=c,score end
   end
  end
 end
 self.target=best
 if best then
  self.anchor.CFrame=CFrame.new(best.r.drawPosition or best.r.pos)
  -- Say what it is and what it pays (its cargo key holds the price, weather marks included).
  local key=best.source:GetAttribute('Mineral')
  if key~=self.chipFor then
   self.chipFor=key
   local ok,item=pcall(function() return Workshop.saleItem(key) end)
   if ok and item then
    local c=item.color or {255,255,255}
    local tint=string.format('#%02X%02X%02X',math.min(255,c[1]+40),math.min(255,c[2]+40),math.min(255,c[3]+40))
    -- A rolled gem says its weight too (Nov 26 gem rolls): "$84 2.4kg".
    local kg=best.source:GetAttribute('GemWeight')
    local weight=type(kg)=='number' and string.format('%.1fkg',kg) or ''
    self.chipWord.Text=string.format('<font color="%s">$%d</font>',tint,item.cash)..(weight~='' and '  <font transparency="0.35">'..weight..'</font>' or '')
    self.chip.Size=UDim2.fromOffset(42+#tostring(item.cash)*10+14+(weight~='' and #weight*9+8 or 0),32)
   else self.chipWord.Text='Tether';self.chip.Size=UDim2.fromOffset(110,32) end
  end
 end
 self:show(best~=nil)
end
function T:show(on: boolean)
 -- (Dec 6: no tether during the intro; Dec 9, nor before the geode rung of
 -- the ladder after it: MA_Opened, Server scene.OPENS.)
 if on and Players.LocalPlayer and type(Players.LocalPlayer:GetAttribute('MA_Tutorial'))=='number' then on=false end
 local opened=Players.LocalPlayer and Players.LocalPlayer:GetAttribute('MA_Opened')
 if on and type(opened)=='string' and not string.find(','..opened..',',',geodes,',1,true) then on=false end
 self.prompt.Enabled=on
 if self.chip then
  self.chip.Enabled=on
  if on then
   local UIS=game:GetService('UserInputService')
   local last=UIS:GetLastInputType()
   self.chipKey.Text=last.Name:match('^Gamepad') and '↑' or 'E'
   self.chipKey.Visible=not (UIS.TouchEnabled and not UIS.KeyboardEnabled)
  end
 end
 local me=Players.LocalPlayer
 if me and (me:GetAttribute('MA_TetherReady')==true)~=on then me:SetAttribute('MA_TetherReady',on or nil) end
end

-- Fires a rope at the prompted gem.
function T:fire(now: number)
 local c=self.target
 local me=Players.LocalPlayer
 local pickups=self.ctx.pickups
 if not c or not me or not pickups or #self.ropes>=T.MAX or self:tethered(c.r) then return end
 local hand=handOf(me)
 if not hand or not c.r.view.Parent then return end
 local at=c.r.drawPosition or c.r.pos
 pickups:vacuumTake(c.r)
 local dist=(at-hand).Magnitude
 -- (Where no dig rock is drawn under it, the gem's own landing floor.)
 local landed=c.source:GetAttribute('FloorY')
 local base=type(landed)=='number' and landed-.22-(c.r.sink or 0) or at.Y-.5
 -- Its place in the train: the first free slot.
 local slot=1
 while true do
  local used=false
  for _,o in ipairs(self.ropes) do if o.slot==slot then used=true;break end end
  if not used then break end
  slot+=1
 end
 local rope={base=base,slot=slot,tow=TOW+TOW_STEP*(slot-1),c=c,r=c.r,phase='shoot',at=now,from=hand,gem=at,rot=c.r.view.CFrame.Rotation,vel=Vector3.zero,
  spin=Vector3.zero,color=c.r.color or Color3.new(1,1,1),flight=.1+dist/110,length=dist*1.05,nodes={},prev={},floors={}}
 -- The rope: NODES points, all at your hand to start.
 local holder=Instance.new('Part');holder.Name='Rope';holder.Anchored=true;holder.CanCollide=false;holder.CanQuery=false
 holder.CanTouch=false;holder.Transparency=1;holder.Size=Vector3.one*.1;holder.CFrame=CFrame.new();holder.Parent=self.folder
 local atts,beams={},{}
 for i=1,NODES do
  rope.nodes[i]=hand;rope.prev[i]=hand
  local a=Instance.new('Attachment');a.Parent=holder;atts[i]=a
 end
 for i=1,NODES-1 do
  local b=Instance.new('Beam');b.Attachment0=atts[i];b.Attachment1=atts[i+1];b.FaceCamera=true;b.Segments=1
  b.Width0=.13;b.Width1=.13;b.LightInfluence=.6;b.LightEmission=.15;b.Color=ColorSequence.new(ROPE)
  b.Transparency=NumberSequence.new(0);b.Parent=holder;beams[i]=b
 end
 rope.holder=holder;rope.atts=atts;rope.beams=beams
 table.insert(self.ropes,rope)
 self.scanAt=0
 self:play('flag_swish',hand,{level=1.1,pitch=1.5})
 self:play('jav_whoosh',hand,{level=.4,pitch=1.6})
end

-- The rope, by verlet: gravity on the inner points, kept to its length,
-- both ends pinned, never through the rock.
-- taut: 0 slack to 1 stretched to the full (the rope thins and pales).
function T:stepRope(rope: any,hand: Vector3,tip: Vector3,dt: number,taut: number)
 local n=NODES
 local nodes,prev=rope.nodes,rope.prev
 local seg=rope.length/(n-1)
 local g=Vector3.yAxis*GRAVITY*dt*dt
 nodes[1]=hand;prev[1]=hand
 nodes[n]=tip;prev[n]=tip
 for i=2,n-1 do
  local p=nodes[i]
  local v=(p-prev[i])*.96
  prev[i]=p
  nodes[i]=p+v+g
 end
 for _=1,8 do
  for i=1,n-1 do
   local a,b=nodes[i],nodes[i+1]
   local d=b-a
   local m=d.Magnitude
   if m>seg and m>1e-4 then
    local fix=d*((m-seg)/m)
    if i==1 then nodes[i+1]=b-fix
    elseif i+1==n then nodes[i]=a+fix
    else nodes[i]=a+fix*.5;nodes[i+1]=b-fix*.5 end
   end
  end
 end
 -- Lies on the rock rather than through it (each point's floor is looked
 -- up a few times a second).
 rope.floorAt=rope.floorAt or 0
 local look=os.clock()>=rope.floorAt
 if look then rope.floorAt=os.clock()+.08 end
 for i=2,n-1 do
  if look then rope.floors[i]=self:floorAt(nodes[i]) end
  local f=rope.floors[i]
  if f and nodes[i].Y<f+.08 then
   local p=nodes[i]
   nodes[i]=Vector3.new(p.X,f+.08,p.Z)
   -- (drag along the ground)
   prev[i]=prev[i]:Lerp(nodes[i],.3)
  end
 end
 for i=1,n do rope.atts[i].Position=nodes[i] end
 local color=ColorSequence.new(ROPE:Lerp(ROPE_TAUT,taut))
 local width=.13*(1-.55*taut)
 for _,b in ipairs(rope.beams) do b.Color=color;b.Width0=width;b.Width1=width end
end

function T:dropRope(rope: any,keepGem: boolean?)
 if rope.holder then rope.holder:Destroy();rope.holder=nil end
 if not keepGem and rope.phase~='deliver' and self.ctx.pickups then self.ctx.pickups:vacuumRelease(rope.r) end
end

function T:step(now: number)
 local dt=math.clamp(now-(self.stepAt or now),0,1/20);self.stepAt=now
 self:stepPrompt(now)
 -- (Loot pillars are off: owner, Nov 25, "you cant see the rocks anymore
 -- because all the effects". T:stepPillars stays for a later look.)
 local me=Players.LocalPlayer
 local pickups=self.ctx.pickups
 local hand=me and handOf(me)
 local root=me and rootOf(me)
 self.fovKick*=math.exp(-dt*8)
 self:stepFov(self:reduced() and 0 or self.fovKick)
 for i=#self.ropes,1,-1 do
  local rope=self.ropes[i]
  local r=rope.r
  local source=rope.c.source
  local collected=(source:GetAttribute('CollectedAt') or 0)>0
  local gone=not r.view.Parent or not pickups
  if rope.phase~='deliver' then
   -- (Taken elsewhere without a delivery, expired, or the rope is lost.)
   if not source.Parent and not collected then gone=true end
   if not hand or not root or (rope.gem-root.Position).Magnitude>T.REACH+25 then gone=true end
  end
  if gone then self:dropRope(rope);table.remove(self.ropes,i);continue end
  if collected and rope.phase~='deliver' then self:deliver(rope,now) end
  if rope.phase=='shoot' then
   -- The hook flies out on a little arc, paying the rope out behind it.
   local u=math.clamp((now-rope.at)/rope.flight,0,1)
   local d=(rope.gem-hand).Magnitude
   local tip=hand:Lerp(rope.gem,u)+Vector3.yAxis*math.sin(u*math.pi)*math.min(4,d*.12)
   rope.length=math.max(1,(tip-hand).Magnitude*1.12)
   self:stepRope(rope,hand,tip,dt,0)
   if u>=1 then
    -- Bites: a clink, a spark, and the gem is yanked up out of its spot.
    rope.phase='reel';rope.reelAt=now;rope.speed=REEL_START
    rope.length=d*1.02
    local to=hand-rope.gem
    local flat=Vector3.new(to.X,0,to.Z)
    flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.zero
    rope.vel=flat*6+Vector3.yAxis*14
    rope.spin=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*14
    self:puff(rope.gem,rope.color,6)
    self:play('jav_stick',rope.gem,{level=.5,pitch=1.7})
    self:play('gem_land',rope.gem,{level=.9,pitch=1.25})
    self:rumble(.4)
    self.pingAt=0
   end
  elseif rope.phase=='reel' or rope.phase=='tow' then
   if rope.phase=='reel' then
    -- Reels in, faster and faster, down to its towing length.
    rope.speed=math.min(REEL_MAX,rope.speed+REEL_ACCEL*dt)
    rope.length=math.max(rope.tow,rope.length-rope.speed*dt)
    if rope.length<=rope.tow then
     -- Reeled in: a tug, and it is in tow.
     rope.phase='tow';rope.speed=0
     self:play('jav_stick',hand,{level=.35,pitch=1.2})
     self:rumble(.35)
    end
   end
   local v=rope.vel+Vector3.yAxis*GRAVITY*dt
   local p=rope.gem+v*dt
   -- The rope only pulls (never pushes), and it is elastic: past its
   -- length it stretches and pulls back the harder the further it goes
   -- (SPRING), its outward speed eased off (DAMP), up to STRETCH_MAX; plus
   -- a tug while reeling.
   local d=p-hand
   local m=d.Magnitude
   local taut=0
   if m>rope.length and m>1e-3 then
    local out=d/m
    local limit=rope.length*STRETCH_MAX
    if m>limit then
     p=hand+out*limit;m=limit
     local away=v:Dot(out)
     if away>0 then v-=out*away end
    end
    local stretch=m-rope.length
    v-=out*stretch*SPRING*dt
    local away=v:Dot(out)
    if away>0 then v-=out*away*math.min(1,dt*DAMP) end
    v-=out*rope.speed*.12
    taut=math.clamp(stretch/(limit-rope.length),0,1)
   end
   -- The ground: it bounces and skids; against a step it scrapes up over the lip.
   local floor=self:floorAt(p) or rope.base
   if floor then
    local bottom=floor+.35
    if p.Y<bottom then
     local climb=bottom-p.Y
     if climb>1.2 then
      p=Vector3.new(p.X,p.Y+math.min(climb,30*dt),p.Z)
      v=Vector3.new(v.X*.6,math.max(v.Y,10),v.Z*.6)
     else
      if v.Y< -6 and now>=(rope.clinkAt or 0) then
       rope.clinkAt=now+.12
       self:play('crystal_fall_tink',p,{level=math.clamp(-v.Y/30,.3,1),pitch=1.2+math.random()*.2})
      end
      p=Vector3.new(p.X,bottom,p.Z)
      -- (towed, it scrapes along with more friction than when flung)
      local grip=rope.phase=='tow' and .85 or .92
      v=Vector3.new(v.X*grip,v.Y<0 and -v.Y*.35 or v.Y,v.Z*grip)
     end
    end
   end
   rope.vel=v;rope.gem=p
   -- It tumbles as it goes (rolling along the way it moves).
   local flatV=Vector3.new(v.X,0,v.Z)
   if flatV.Magnitude>.2 then
    rope.spin=rope.spin:Lerp(Vector3.yAxis:Cross(flatV.Unit)*flatV.Magnitude*.6,math.min(1,dt*6))
   else rope.spin*=math.exp(-dt*4) end
   if rope.spin.Magnitude>1e-3 then rope.rot=CFrame.fromAxisAngle(rope.spin.Unit,rope.spin.Magnitude*dt)*rope.rot end
   pickups:vacuumPose(r,CFrame.new(p)*rope.rot,1)
   self:stepRope(rope,hand,p,dt,taut)
  else
   -- Delivered: off the rope and into the counter on an arc, then a pop.
   local u=math.clamp((now-rope.deliverAt)/DELIVER,0,1)
   local pos=rope.from:Lerp(rope.to,u)+Vector3.yAxis*math.sin(u*math.pi)*3
   rope.rot=CFrame.fromAxisAngle(Vector3.new(1,.4,.2).Unit,dt*14)*rope.rot
   pickups:vacuumPose(r,CFrame.new(pos)*rope.rot,1)
   if u>=1 then
    pickups:vacuumPopped(r)
    self.run=now-self.runAt<3 and math.min(8,self.run+1) or 0;self.runAt=now
    self:puff(rope.to,rope.color,18)
    self:play('gem_pop',rope.to,{level=1})
    self:play('sale_gem',rope.to,{level=.9,pitch=1.25+self.run*.08})
    self.fovKick+=1.6
    self:rumble(.6)
    table.remove(self.ropes,i)
   end
  end
 end
 -- Tell the server what you tow (it keeps them, and takes them at a
 -- station).
 if now>=(self.pingAt or 0) then
  self.pingAt=now+TOW_PING
  local ids={}
  for _,rope in ipairs(self.ropes) do
   if (rope.phase=='reel' or rope.phase=='tow') and type(rope.c.id)=='number' then table.insert(ids,rope.c.id) end
  end
  if #ids>0 and self.ctx.command then pcall(function() self.ctx.command:FireServer('TowGems',{ids=ids}) end) end
 end
 self:stepWaypoint(now)
end
-- Loot pillars (Nov 25 ore pass): a soft beam of light in the ore's colour
-- stands over each of your gems waiting in the rock, so a gem is never lost
-- in the rubble. It thins out as you come close (you can see it then) and
-- goes when the gem is on a rope or gone.
local PILLAR_HEIGHT=9
local PILLAR_NEAR,PILLAR_FAR=7,140
function T:stepPillars(now: number)
 local me=Players.LocalPlayer
 local pickups=self.ctx.pickups
 local root=rootOf(me)
 self.pillars=self.pillars or {}
 local seen={}
 if pickups and pickups.digGems and me and root and not self:reduced() then
  for _,c in ipairs(pickups:digGems(me.UserId)) do
   local at=c.r.drawPosition or c.r.pos
   if at and not self:tethered(c.r) then
    seen[c.source]=true
    local pillar=self.pillars[c.source]
    if not pillar then
     local color=c.r.color or Color3.new(1,1,1)
     local part=Instance.new('Part');part.Name='GemPillar';part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
     part.Transparency=1;part.Size=Vector3.one*.1;part.CastShadow=false;part.Parent=self.folder
     local a0=Instance.new('Attachment');a0.Parent=part
     local a1=Instance.new('Attachment');a1.Position=Vector3.yAxis*PILLAR_HEIGHT;a1.Parent=part
     local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.Segments=1
     beam.Width0=.7;beam.Width1=.25;beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=1.6
     beam.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.35),color);beam.Parent=part
     local core=beam:Clone();core.Width0=.18;core.Width1=.06;core.Color=ColorSequence.new(Color3.new(1,1,1));core.Parent=part
     pillar={part=part,beam=beam,core=core,born=now}
     self.pillars[c.source]=pillar
    end
    pillar.part.CFrame=CFrame.new(at+Vector3.yAxis*.4)
    local d=(at-root.Position).Magnitude
    local fade=math.clamp((d-PILLAR_NEAR)/6,0,1)*math.clamp((PILLAR_FAR-d)/30,0,1)*math.clamp((now-pillar.born)/.5,0,1)
    local k=1-fade
    pillar.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25+.75*k),NumberSequenceKeypoint.new(.55,.62+.38*k),NumberSequenceKeypoint.new(1,1)})
    pillar.core.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35+.65*k),NumberSequenceKeypoint.new(.7,.8+.2*k),NumberSequenceKeypoint.new(1,1)})
   end
  end
 end
 for source,pillar in pairs(self.pillars) do
  if not seen[source] then pillar.part:Destroy();self.pillars[source]=nil end
 end
end
-- While gems are in tow, a waypoint stands over the sell counter with what
-- they will fetch (their cargo keys hold the price, weather marks included),
-- and the HUD's hint line says the same (LocalPlayer MA_TowValue).
function T:stepWaypoint(now: number)
 local value,count=0,0
 for _,rope in ipairs(self.ropes) do
  if rope.phase=='reel' or rope.phase=='tow' then
   count+=1
   local key=rope.c.source:GetAttribute('Mineral')
   local ok,item=pcall(function() return Workshop.saleItem(key) end)
   if ok and item then value+=item.cash end
  end
 end
 local me=Players.LocalPlayer
 local want=count>0 and value or nil
 if me and me:GetAttribute('MA_TowValue')~=want then me:SetAttribute('MA_TowValue',want) end
 -- The bag nearly full shows the way too (owner, Nov 25: "you should get
 -- full of rock and have to sell").
 local units=me and me:GetAttribute('BackpackUnits') or 0
 local capacity=me and me:GetAttribute('BackpackCapacity') or 0
 local bagRatio=(type(units)=='number' and type(capacity)=='number' and capacity>0 and capacity<1e8) and units/capacity or 0
 local worth=me and me:GetAttribute('MA_BagWorth') or 0
 -- (The giant Sell billboard over the counter is gone: owner, Nov 29 later.)
 local needed=false and (count>0 or bagRatio>=.8)
 local counter=workspace:FindFirstChild('Converter')
 if not self.waypoint then
  if not needed or not counter or not counter:IsA('BasePart') then return end
  -- Flat (owner, Nov 25 UI overhaul): a bone block saying SELL over a soot
  -- block with the value, and a small square bobbing under them.
  local mono=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
  local gui=Instance.new('BillboardGui');gui.Name='SellWaypoint';gui.Size=UDim2.fromOffset(132,84);gui.AlwaysOnTop=true;gui.LightInfluence=0
  gui.MaxDistance=1200;gui.StudsOffsetWorldSpace=Vector3.new(0,counter.Size.Y*.5+6,0);gui.Adornee=counter;gui.ResetOnSpawn=false
  local title=Instance.new('TextLabel');title.BackgroundColor3=Color3.fromRGB(246,244,243);title.BorderSizePixel=0;title.Size=UDim2.new(1,0,0,34);title.FontFace=mono
  title.TextSize=20;title.TextColor3=Color3.fromRGB(78,73,72);title.Text='Sell';title.TextStrokeTransparency=1;title.Parent=gui
  local sub=Instance.new('TextLabel');sub.BackgroundColor3=Color3.fromRGB(78,73,72);sub.BorderSizePixel=0;sub.Position=UDim2.fromOffset(0,34);sub.Size=UDim2.new(1,0,0,28)
  sub.FontFace=mono;sub.TextSize=17;sub.TextColor3=Color3.fromRGB(246,244,243);sub.TextStrokeTransparency=1;sub.Parent=gui
  local arrow=Instance.new('TextLabel');arrow.BackgroundColor3=Color3.fromRGB(246,244,243);arrow.BorderSizePixel=0;arrow.AnchorPoint=Vector2.new(.5,0)
  arrow.Position=UDim2.new(.5,0,0,70);arrow.Size=UDim2.fromOffset(10,10);arrow.Text='';arrow.TextStrokeTransparency=1;arrow.Parent=gui
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  self.waypoint={gui=gui,title=title,sub=sub,arrow=arrow,shown=0}
 end
 local w=self.waypoint
 local target=needed and 1 or 0
 w.shown+=(target-w.shown)*math.min(1,(now-(w.at or now))*6);w.at=now
 if w.shown<.01 and not needed then w.gui:Destroy();self.waypoint=nil;return end
 if count>0 then w.sub.Text=string.format('$%d',value+(type(worth)=='number' and worth or 0))
 elseif needed then w.sub.Text=string.format('$%d',type(worth)=='number' and worth or 0) end
 local bob=math.sin(now*3)*3
 w.arrow.Position=UDim2.new(.5,0,0,70+bob)
 for _,t in ipairs({w.title,w.sub,w.arrow}) do t.TextTransparency=1-w.shown;t.BackgroundTransparency=1-w.shown end
end

-- The server took a towed gem at a sell station: the rope lets go of it and
-- it flies to the counter (CollectedPosition), staggered down the train.
function T:deliver(rope: any,now: number)
 rope.phase='deliver'
 rope.deliverAt=now+.08*(rope.slot-1)
 rope.from=rope.gem
 local to=rope.c.source:GetAttribute('CollectedPosition')
 rope.to=typeof(to)=='Vector3' and to or rope.gem+Vector3.yAxis*2
 if rope.holder then rope.holder:Destroy();rope.holder=nil end
 self:play('flag_swish',rope.gem,{level=.8,pitch=1.7})
end

-- A small field of view kick on a delivery; added on top of whatever else
-- sets it and given back exactly.
function T:stepFov(want: number)
 local camera=workspace.CurrentCamera
 if not camera or camera.CameraType==Enum.CameraType.Scriptable then return end
 local d=want-self.fovApplied
 if math.abs(d)<.01 then return end
 camera.FieldOfView=math.clamp(camera.FieldOfView+d,20,110)
 self.fovApplied=want
end
function T:rumble(amount: number)
 local UIS=game:GetService('UserInputService')
 local last=UIS.GetLastInputType and UIS:GetLastInputType()
 if not (last and last.Name:match('^Gamepad')) then return end
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,amount)
  task.delay(.12,function() pcall(function() haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,0) end) end)
 end)
end

function T:destroy()
 for _,rope in ipairs(self.ropes) do self:dropRope(rope) end
 self.ropes={}
 self:stepFov(0)
 if self.triggered then self.triggered:Disconnect() end
 if self.clicked then self.clicked:Disconnect() end
 if self.chip then self.chip:Destroy() end
 if self.waypoint then self.waypoint.gui:Destroy();self.waypoint=nil end
 self:show(false)
 self.folder:Destroy()
end

return T
