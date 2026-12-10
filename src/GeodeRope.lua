-- The geode rope (owner, Nov 27: "as soon as you uncover one, you can
-- attath a rope to it (all your drones throw ropes too (same rope for
-- pulling ores) you can then make the line taut by walking away from your
-- field ... then you hold a button to pull (when you do your drones start
-- pulling and shaking and your character starts slowly walking away and the
-- rock starts shaking ... finnaly it flys out with an arc landing right
-- where the player's position is. luckily, because the player was pulling
-- and the tension is gone there is an animation where the player falls on
-- their behind and the drones also fly back a bit before settling").
--
-- Part of GemNodeView (GeodeRope(GV, Nodes) adds these methods). Client
-- only; the server decides (Server scene.geode*), this draws and asks:
--  * the chip: over the nearest geode dug out far enough (Ready: half the
--    rock round it, its side open, Nodes.ROPE.UNCOVER) in reach and in sight,
--    "E Rope"; once roped "Back up" until the line is taut, then "Hold",
--    with three squares filling as the pull goes (the stages). E (gamepad
--    D-pad up) or a click / touch on the chip. MA_RopeReady tells the
--    pickaxe key and the other E actions to stand aside.
--  * the ropes: the tether's own rope (Rope, a verlet line), thrown from
--    your hands and from each drone of yours that the server put on it
--    (the drone's GeodeRope); slack and sagging until taut, then straight
--    and pale. When it flies they let go and whip back.
--  * the puller (on every client): leaning back, arms out on the rope while
--    pulling; when it flies, a fall onto their behind, a bounce, getting up.
--    Drawn by turning the joints' C0, so it sits on any animation.
--  * your own character while you pull: it faces the geode and backs away
--    slowly (ROPE.WALK); on the fall it slides back a step and holds still.
--  * the crew: drones on a rope lean back and shake while the pull is on,
--    and are thrown back a few studs when it comes out, then settle.
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local Rope=require('./Rope')
local ROPE=Color3.fromRGB(214,190,140) -- the tether's rope
local ROPE_TAUT=Color3.fromRGB(255,236,190)
local HOOK=Color3.fromRGB(70,66,64)
local BONE=Color3.new(1,1,1)
local GO=Color3.fromRGB(64,226,120) -- Flat.VIVID.go
local INK=Color3.fromRGB(34,24,44) -- Flat.INK
local THROW=.32 -- seconds a rope takes to fly out to the geode
-- A failed pull's tumble (GV:dronePose): seconds going over, lying on its
-- back and flipping up; studs thrown back, its arc, how far it sinks on
-- its back, the hop as it rights itself.
local TUMBLE={over=.6,lie=1,up=.55,back=5,arc=2,sink=.6,hop=1.2}
local LET_GO=.9 -- seconds a rope let go of hangs before it is gone
local KEYS={[Enum.KeyCode.E]=true,[Enum.KeyCode.DPadUp]=true}
-- Poses: radians each joint turns about its parent's x (forward is +: the
-- body back, the arms and legs forward; the knee bends with -), `drop` the
-- studs the body sinks. The fall's drop is measured to sit on the ground.
local PULL={root=.3,drop=.35,waist=.08,rs=1.25,ls=1.25,rh=.2,lh=.2,rk=-.35,lk=-.35}
local FALL={root=.55,waist=.15,rs=-.85,ls=-.85,rh=1,lh=1,rk=-.45,lk=-.45}
-- (Owner, Nov 28 latest: "your character pulls extra hard and slides back a
-- bit and time slows down and then they yank (these all need animation)".)
-- HARD: leaning right back, sunk low, knees deep, arms straight out on the
-- line. YANK: the arms ripped down and in, the body thrown back further.
local HARD={root=.62,drop=.8,waist=.18,rs=1.5,ls=1.5,rh=.6,lh=.6,rk=-.85,lk=-.85}
-- (Owner, Nov 28 latest: "have the characters pull with a vibrate and then
-- get pulled back a bit by the tension ... the playaer should have their
-- hands on the rope and have a pulling animation".) HEAVE: a heave on the
-- rope, hands hauled in toward the chest, thrown back, knees driving. DRAG:
-- out of the green the rock drags you: arms pulled straight out, body
-- tipped forward over the line.
local HEAVE={root=.55,drop=.6,waist=.24,rs=.62,ls=.62,rh=.45,lh=.45,rk=-.7,lk=-.7}
local DRAG={root=.1,drop=.22,waist=-.06,rs=1.5,ls=1.5,rh=.08,lh=.08,rk=-.22,lk=-.22}
-- A heave, t seconds after it began (0..1): hauled back fast, held a beat,
-- then dragged most of the way back by the line.
local function heaveAt(t)
 if t<0 then return 0 end
 if t<.12 then local u=t/.12;return 1-(1-u)*(1-u) end
 if t<.2 then return 1 end
 if t<.5 then local u=(t-.2)/.3;return 1-.65*u*u*(3-2*u) end
 return math.max(0,.35*(1-(t-.5)/.3))
end
local HEAVE_EVERY=.5 -- (others' pulls: a heave this often while they pull)
local YANK={root=.92,drop=.72,waist=.34,rs=.1,ls=.1,rh=.75,lh=.75,rk=-.6,lk=-.6}
-- How far you slide back in the strain (the line gave) and in the brace
-- (every star in), studs.
local STRAIN_SLIDE=1.9
local BRACE_SLIDE=.6
local JOINTS={
 root={{'LowerTorso','Root'},{'HumanoidRootPart','RootJoint'}},
 waist={{'UpperTorso','Waist'}},
 rs={{'RightUpperArm','RightShoulder'},{'Torso','Right Shoulder'}},
 ls={{'LeftUpperArm','LeftShoulder'},{'Torso','Left Shoulder'}},
 rh={{'RightUpperLeg','RightHip'},{'Torso','Right Hip'}},
 lh={{'LeftUpperLeg','LeftHip'},{'Torso','Left Hip'}},
 rk={{'RightLowerLeg','RightKnee'}},
 lk={{'LeftLowerLeg','LeftKnee'}},
 -- (Dec 6: elbows, for the hand over hand.)
 re={{'RightLowerArm','RightElbow'}},
 le={{'LeftLowerArm','LeftElbow'}},
}
-- The pull itself, animated (owner, Dec 6: "make sure the player actually
-- has a pulling animation"). The poses above were set on the joints' C0
-- while Roblox's own walk and idle kept playing on top through the joints'
-- Transform: walking back on the line ran the walk cycle forwards and the
-- arms swung, so the pose hardly read. Now, while a character is posed, its
-- posed joints' Transform is eased to nothing every frame after the
-- animator has run (PreSimulation), so the pose IS the animation, and the
-- pose moves: hand over hand on the rope (one arm reaching out along it
-- while the other hauls in to the chest, elbow bent, swapping HAND_HZ times
-- a second, quicker in a heave), heels dug in with short backward steps as
-- you go back (STRIDE radians a step, by the distance walked), the body
-- rocking with each haul.
local HAND_HZ=1.6
local HAND_REACH=.5 -- radians each arm swings either side of the pose
local ELBOW={pull=.35,haul=.9} -- radians: an arm out, an arm hauled in
local STRIDE=.42
local STEP_LEN=1.1 -- studs a step
-- The fall (owner, Nov 28: "have the player slide some really out of the
-- way"): you slide back FALL_SLIDE studs (plus a share of the geode's size)
-- over FALL_TIME, quick at first and slowing to a stop.
local FALL_SLIDE=6
local FALL_TIME=.55
-- The leash (owner, Nov 28: "the line should go taut after you walk some
-- distance from the hole, you can currently just keep going"): once your
-- line goes taut you cannot walk farther from the geode than where it went
-- taut (plus LEASH_GIVE); it holds you, a little give in it.
local LEASH_GIVE=.6
local function ease(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
local function flat(v) return Vector3.new(v.X,0,v.Z) end

-- Where a character holds the rope: between its hands.
local function handsOf(character)
 local r=character:FindFirstChild('RightHand');local l=character:FindFirstChild('LeftHand')
 if r and l then return (r.Position+l.Position)*.5 end
 local arm=character:FindFirstChild('Right Arm')
 if arm then return arm.CFrame:PointToWorldSpace(Vector3.new(0,-1,0)) end
 local root=character:FindFirstChild('HumanoidRootPart')
 return root and root.CFrame:PointToWorldSpace(Vector3.new(0,0,-1.5)) or nil
end

return function(GV,Nodes)
 local R=Nodes.ROPE

 function GV:ropeInit()
  self.ropes={} -- key -> {rope, hook, rec, born, bit, released}
  self.crew={} -- drone id -> {rec, seen, from, phase, view}
  self.waiting={} -- drone id -> {rec, seen, from, view}: by you in a pull, waiting to give its star
  self.recoils={} -- drone id -> {at, away}
  self.poses={} -- character -> pose
  self.holding=false
  -- (Dec 6: the posed joints' animation eased out after the animator runs:
  -- see HAND_HZ.)
  local run=game:GetService('RunService')
  local signal=run.PreSimulation or run.Stepped
  self.poseMute=signal:Connect(function() self:muteAnimation() end)
  local folder=Instance.new('Folder');folder.Name='GeodeRopes';folder.Parent=self.folder
  self.ropeFolder=folder
  -- The chip sits on an invisible anchor moved to the geode.
  local anchor=Instance.new('Part');anchor.Name='GeodeChipAnchor';anchor.Anchored=true;anchor.CanCollide=false
  anchor.CanQuery=false;anchor.CanTouch=false;anchor.Transparency=1;anchor.Size=Vector3.one*.2;anchor.Parent=folder
  self.chipAnchor=anchor
  local gui=Instance.new('BillboardGui');gui.Name='GeodeChip';gui.Size=UDim2.fromOffset(160,40)
  gui.AlwaysOnTop=true;gui.LightInfluence=0;gui.Active=true;gui.ResetOnSpawn=false;gui.Enabled=false;gui.Adornee=anchor
  -- (Nov 28, vivid, like every key prompt: a green key square and the word
  -- beside it, outlined; no dusk block. "Back up" is an instruction, not a
  -- key: the word alone.)
  local flat=self.ctx.flat
  local heavy=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  local function outline(label)
   if flat then flat.outline(label,2) else label.TextStrokeTransparency=0;label.TextStrokeColor3=INK end
  end
  local button=Instance.new('TextButton');button.BackgroundTransparency=1;button.BorderSizePixel=0
  button.Size=UDim2.fromScale(1,1);button.AutoButtonColor=false;button.Text='';button.Parent=gui
  local key=Instance.new('Frame');key.Name='Key';key.BackgroundColor3=GO;key.BorderSizePixel=0;key.Size=UDim2.fromOffset(40,40);key.ZIndex=2;key.Parent=button
  if flat then pcall(flat.vivid,key,GO,true);if flat.depth then flat.depth(key,{outline=2}) end end
  local letter=Instance.new('TextLabel');letter.BackgroundTransparency=1;letter.Size=UDim2.fromScale(1,1);letter.ZIndex=4
  letter.FontFace=heavy;letter.TextSize=20;letter.TextColor3=BONE;letter.Text='E';letter.Parent=key
  outline(letter)
  if flat and flat.depthText then flat.depthText(letter) end
  local word=Instance.new('TextLabel');word.BackgroundTransparency=1;word.Size=UDim2.new(1,-50,1,0);word.Position=UDim2.fromOffset(50,0)
  word.FontFace=heavy;word.TextSize=20;word.TextColor3=BONE;word.TextXAlignment=Enum.TextXAlignment.Left;word.Text='Rope';word.ZIndex=4;word.Parent=button
  outline(word)
  local me=Players.LocalPlayer
  local holder=me and me:FindFirstChildOfClass('PlayerGui')
  gui.Parent=holder or folder
  self.chip=gui;self.chipKey=key;self.chipWord=word
  local function pointer(input)
   return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
  end
  self.ropeInputs={
   button.InputBegan:Connect(function(input) if pointer(input) then self:ropePress() end end),
   button.InputEnded:Connect(function(input) if pointer(input) then self:ropeRelease() end end),
   UIS.InputBegan:Connect(function(input,processed)
    if not KEYS[input.KeyCode] or UIS:GetFocusedTextBox() then return end
    -- (A prompt that took the key wins over a new rope, not over a pull.)
    if processed and not (self.chipState and self.chipState.kind~='rope') then return end
    self:ropePress()
   end),
   UIS.InputEnded:Connect(function(input) if KEYS[input.KeyCode] then self:ropeRelease() end end),
   UIS.WindowFocusReleased:Connect(function() self:ropeRelease() end),
  }
 end

 -- E (or the chip) pressed: rope the geode it shows; on a taut line, start
 -- the pull (GeodeGame, which then takes E as its grip).
 function GV:ropePress()
  local state=self.chipState
  if not state then return end
  local net=self.ctx.net
  if state.kind=='rope' then
   if net then net:FireServer('GeodeRope',{id=state.rec.id}) end
   if self.ctx.audio then self.ctx.audio:play('flag_throw',state.rec.part.Position,{level=.7,pitch=1.1}) end
   self.threwAt=os.clock()
  elseif state.kind=='pull' and self.gameStart then
   self:gameStart(state.rec)
  end
 end
 function GV:ropeRelease() end

 -- A rope from `a` (hands or a drone) to the geode's shell, facing `a`.
 function GV:ropeEnd(rec,a)
  local at=rec.frame and rec.frame.Position or rec.part.Position
  local d=a-at
  local shell=rec.r*(Nodes.SHELL.ACROSS*.92-.12*math.min(rec.stage,3))
  return at+(d.Magnitude>.1 and d.Unit or Vector3.yAxis)*shell
 end
 function GV:ropeMake(key,rec,a,width,quiet)
  local rope=Rope.new(self.ropeFolder,{nodes=10,width=width,color=ROPE,name='GeodeRope'})
  rope:reset(a)
  local hook=Instance.new('Part');hook.Name='GeodeHook';hook.Anchored=true;hook.CanCollide=false;hook.CanQuery=false;hook.CanTouch=false
  hook.CastShadow=false;hook.Material=Enum.Material.Metal;hook.Color=HOOK;hook.Size=Vector3.new(.32,.32,.5)*(width/.13);hook.CFrame=CFrame.new(a)
  hook.Parent=self.ropeFolder
  local rp={rope=rope,hook=hook,rec=rec,born=os.clock(),quiet=quiet,droneId=quiet and string.sub(key,2) or nil}
  self.ropes[key]=rp
  return rp
 end
 -- One frame of a rope held at `a`: thrown out on a little arc, then slack
 -- (sagging) or taut (straight and pale).
 function GV:ropeHold(rp,a,taut,clock,dt)
  local b=self:ropeEnd(rp.rec,a)
  local distance=(b-a).Magnitude
  -- (A drone's grapple is shot in hard: owner, Nov 28, "shooting their
  -- grapple hooks with force".)
  local u=(clock-rp.born)/(rp.quiet and .16 or THROW)
  local tip,length=b,taut and distance or distance*1.12+1.5
  -- In your pull: taut only while you heave (your clover in the green); out
  -- of it the rock wins a little and the line sags.
  local g=self.game
  local mine=g~=nil and rp.rec==g.rec and (g.phase=='play' or g.phase=='done')
  if taut and mine and not g.pullTaut then length=distance*1.04+.6 end
  if u<1 then
   local k=1-(1-u)^2
   tip=a:Lerp(b,k)+Vector3.yAxis*(distance*(rp.quiet and .06 or .22)*4*k*(1-k))
   length=(tip-a).Magnitude*1.05+.5
  elseif not rp.bit then
   rp.bit=true
   if self.ctx.audio then self.ctx.audio:play('claw_snap',b,{level=rp.quiet and .9 or .6,pitch=rp.quiet and .9 or 1.2}) end
   if rp.quiet then self:grappleHit(rp.rec,b,(b-a).Unit,rp.droneId) end
  end
  rp.rope:style(taut and u>=1 and ROPE_TAUT or ROPE)
  if taut and u>=1 and (not mine or g.pullTaut) then
   -- Taut: straight, shivering as each heave bites.
   local dir=tip-a
   local side=dir.Magnitude>.01 and dir.Unit:Cross(Vector3.yAxis) or Vector3.zero
   side=side.Magnitude>.01 and side.Unit or Vector3.xAxis
   rp.rope:straight(a,tip,(mine and (g.shiver or 0) or .15)*(rp.quiet and .14 or .1),side,clock+(rp.quiet and 1.7 or 0))
  else rp.rope:step(a,tip,length,dt) end
  local dir=tip-a
  rp.hook.CFrame=CFrame.lookAt(tip,tip+(dir.Magnitude>.01 and dir.Unit or Vector3.zAxis))
  rp.last=a;rp.length=length
 end
 -- Let go (it flew, or snapped): the far end whips back toward `a` and
 -- falls, the line hangs a moment and is gone.
 function GV:ropeLetGo(key,snap)
  local rp=self.ropes[key]
  if not rp or rp.released then return end
  rp.released=os.clock()
  local rope=rp.rope
  local a=rp.last or rope.nodes[1]
  local back=a-rope.nodes[rope.n]
  local whip=back.Magnitude>.1 and back.Unit*(snap and 1.4 or .8) or Vector3.zero
  for i=2,rope.n do rope.prev[i]=rope.nodes[i]-whip*((i-1)/(rope.n-1)) end
  rp.hook.Transparency=1
  if snap and self.ctx.audio then self.ctx.audio:play('flag_swish',a,{level=.8,pitch=1.2}) end
 end
 -- A drone's grapple biting: sparks and a knock on the geode. In your pull
 -- it is that drone giving its star (GeodeGame).
 function GV:grappleHit(rec,at,dir,droneId)
  if self.gameStarHit then self:gameStarHit(rec,droneId) end
  if self:reduced() then return end
  local holder=Instance.new('Part');holder.Name='GrappleHit';holder.Anchored=true;holder.CanCollide=false;holder.CanQuery=false;holder.CanTouch=false
  holder.Transparency=1;holder.Size=Vector3.one*.2;holder.CFrame=CFrame.lookAt(at,at-dir);holder.Parent=self.ropeFolder
  local e=Instance.new('ParticleEmitter');e.Texture='rbxasset://textures/particles/sparkles_main.dds';e.Rate=0;e.LightEmission=1;e.LightInfluence=0
  e.Color=ColorSequence.new(Color3.new(1,1,1),rec.light);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,0)})
  e.Lifetime=NumberRange.new(.15,.35);e.Speed=NumberRange.new(12,24);e.SpreadAngle=Vector2.new(50,50);e.Drag=4
  e.Orientation=Enum.ParticleOrientation.VelocityParallel;e.Squash=NumberSequence.new(-1.5);e.Parent=holder
  e:Emit(18)
  self:kick(rec,.08,.12)
  task.delay(1,function() holder:Destroy() end)
 end
 function GV:ropeDrop(key)
  local rp=self.ropes[key]
  if not rp then return end
  rp.rope:destroy();rp.hook:Destroy()
  self.ropes[key]=nil
 end

 -- Each drone's frame (Client, while it draws the crew): which geode it is
 -- roped to (GeodeRope) and where it is, for its rope and its pose; or which
 -- pull it is waiting by to give its star (GeodeWait). `view` is its drawn
 -- model (lit and outlined in the focus, GeodeGame).
 function GV:droneBeam(source,from,view)
  local id=source:GetAttribute('DroneId')
  if type(id)~='string' then return end
  local target=source:GetAttribute('GeodeRope')
  local rec=type(target)=='string' and target~='' and self.byId[target] or nil
  local c=self.crew[id]
  local clock=os.clock()
  if rec and rec.gem then
   if not c or c.rec~=rec then c={rec=rec,phase=math.random()*100};self.crew[id]=c end
   c.seen=clock;c.from=from;c.view=view
  elseif c then c.from=from end
  local wait=source:GetAttribute('GeodeWait')
  local waitRec=type(wait)=='string' and wait~='' and self.byId[wait] or nil
  if waitRec then
   local w=self.waiting[id]
   if not w or w.rec~=waitRec then w={rec=waitRec};self.waiting[id]=w end
   w.seen=clock;w.from=from;w.view=view
  elseif self.waiting[id] and clock-(self.waiting[id].seen or 0)>2 then self.waiting[id]=nil end
 end
 -- A drone's drawn frame: straining on a rope being pulled, thrown back a
 -- little (and settling) when its geode comes out; and while you pull, kept
 -- out of the view (GV:droneDodge).
 function GV:dronePose(source,pose)
  local id=source:GetAttribute('DroneId')
  if type(id)~='string' then return pose end
  local clock=os.clock()
  local rc=self.recoils[id]
  -- A pull that failed (owner, Dec 8: "tumbling is great"): the line gives
  -- and the drone goes over backwards, lies on its back a moment, rocking,
  -- then flips itself the right way up with a hop and floats back in.
  if rc and rc.tumble then
   local t=clock-rc.at
   local T=TUMBLE
   if t>T.over+T.lie+T.up then self.recoils[id]=nil
   else
    local back,h,ang
    if t<T.over then
     local u=t/T.over
     back=T.back*(1-(1-u)^2);h=T.arc*math.sin(math.pi*u)-T.sink*u;ang=math.pi*u*u*(3-2*u)
    elseif t<T.over+T.lie then
     local u=(t-T.over)/T.lie
     back=T.back;h=-T.sink;ang=math.pi+math.sin(u*math.pi*3)*.12*(1-u)
     if not rc.landed then rc.landed=true;if self.ctx.audio then self.ctx.audio:play('flag_dirt',pose.Position,{level=.45,pitch=1.5}) end end
    else
     local u=(t-T.over-T.lie)/T.up
     local e=u*u*(3-2*u)
     back=T.back*(1-e);h=-T.sink*(1-e)+T.hop*math.sin(math.pi*u);ang=math.pi*(1+e)
     if not rc.flipped then rc.flipped=true;if self.ctx.audio then self.ctx.audio:play('pack_step',pose.Position,{level=.35,pitch=1.6}) end end
    end
    local axis=Vector3.yAxis:Cross(rc.away)
    if axis.Magnitude<.01 then axis=Vector3.xAxis end
    local at=pose.Position+rc.away*back+Vector3.yAxis*h
    pose=CFrame.new(at)*CFrame.fromAxisAngle(axis.Unit,ang)*pose.Rotation
    return self:droneDodge(source,id,pose,clock)
   end
  end
  if rc and not rc.tumble then
   local t=clock-rc.at
   if t>1.5 then self.recoils[id]=nil
   else
    local k=(1-math.exp(-14*t))*math.exp(-3*t)*1.3
    pose=CFrame.new(rc.away*3.4*k+Vector3.yAxis*.8*k)*pose
    pose=CFrame.new(pose.Position)*CFrame.fromAxisAngle(Vector3.yAxis:Cross(rc.away).Unit,.5*k)*pose.Rotation
    return self:droneDodge(source,id,pose,clock)
   end
  end
  local c=self.crew[id]
  if not c or not c.rec.pulling or clock-(c.seen or 0)>.3 then return self:droneDodge(source,id,pose,clock) end
  local at=c.rec.frame and c.rec.frame.Position or c.rec.part.Position
  local away=flat(pose.Position-at)
  if away.Magnitude<.1 then return self:droneDodge(source,id,pose,clock) end
  away=away.Unit
  -- Straining (owner, Nov 28 latest: "make sure the ropes from drones are
  -- taut and they are straining to pull"): leant well back from the rock,
  -- trembling, and heaving back on the line in tugs, harder as the bar
  -- fills (on the time-scaled clock: it all slows in the slow moment).
  -- On your pull's beat (GeodeGame): each heave they haul back hard,
  -- shaking, and the line drags them most of the way back; out of the
  -- green they are dragged toward the rock. Others' pulls: a steady beat.
  local tc=self.tclock or clock
  local t=tc*30+c.phase
  local tension=c.rec.tension
  local reduced=self:reduced()
  local g=self.game
  local e,shiver,slack
  if g and c.rec==g.rec and (g.phase=='play' or g.phase=='done') then e,shiver,slack=g.heaveE or 0,g.shiver or 0,g.slackK or 0
  else
   local beat=(tc+c.phase*.01)%HEAVE_EVERY
   e,shiver,slack=heaveAt(beat),math.max(0,1-beat/.4),0
  end
  local amp=(.05+.32*shiver+.08*tension)*(reduced and .3 or 1)
  local shake=Vector3.new(math.noise(t,.3),math.noise(.6,t)*.5,math.noise(t,1.7))*amp
  local tug=reduced and 0 or (.15+1*e-.7*slack)
  local lean=.3+.38*e-.2*slack+math.noise(t*.3,2.2)*.05
  pose=CFrame.new(pose.Position+shake+away*tug)*CFrame.fromAxisAngle(Vector3.yAxis:Cross(away).Unit,lean)*pose.Rotation
  return self:droneDodge(source,id,pose,clock)
 end
 -- While you pull (until the camera is back), none of your drones may hang
 -- between the camera and you or the rock: one that drifts into either
 -- sightline is eased out of it, sideways, by as much as it is in.
 local DODGE_YOU=3.8 -- studs kept clear round the line to you (a drone is about 3 across)
 function GV:droneDodge(source,id,pose,clock)
  local g=self.game
  local me=Players.LocalPlayer
  if not g or g.out or not me or source:GetAttribute('Owner')~=me.UserId then
   local d=self.dodges and self.dodges[id]
   if d and d.Magnitude>.01 then self.dodges[id]=d*.85;return CFrame.new(d*.85)*pose end
   return pose
  end
  local camera=workspace.CurrentCamera
  local root=me.Character and me.Character:FindFirstChild('HumanoidRootPart')
  if not camera or not root then return pose end
  self.dodges=self.dodges or {}
  local eye=camera.CFrame.Position
  local x=pose.Position
  local push=Vector3.zero
  local rec=g.rec
  local rock=rec.frame and rec.frame.Position or rec.part.Position
  for _,target in ipairs({{root.Position+Vector3.yAxis*.8,DODGE_YOU},{rock,rec.r*(rec.scale or 1)*1.35+3}}) do
   local to=target[1]-eye
   local len=to.Magnitude
   if len>.1 then
    local u=math.clamp((x-eye):Dot(to)/(len*len),0,1)
    local near=eye+to*u
    local off=x-near
    local dist=off.Magnitude
    if dist<target[2] and u>.05 then
     -- (Out sideways from the line; straight up from it if it sits on it.)
     local out=dist>.05 and off.Unit or camera.CFrame.RightVector*(x:Dot(camera.CFrame.RightVector)>=eye:Dot(camera.CFrame.RightVector) and 1 or -1)
     push+=out*(target[2]-dist)
    end
   end
  end
  local d=self.dodges[id] or Vector3.zero
  d=d:Lerp(push,math.min(1,(clock-(self.dodgeAt or clock)+1/60)*10))
  self.dodges[id]=d
  return CFrame.new(d)*pose
 end

 -- Poses (on every client): `pose` is per character.
 function GV:poseOf(character)
  local st=self.poses[character]
  if st then return st end
  st={character=character,joints={},pull=0,goal=0,hands=0,stride=0}
  for name,options in pairs(JOINTS) do
   for _,o in ipairs(options) do
    local holder=character:FindFirstChild(o[1])
    local joint=holder and holder:FindFirstChild(o[2])
    -- A classic joint (Motor6D: its C0) or an upgraded one (AnimationConstraint,
    -- Roblox's avatar joint upgrade: the attachment on its first part).
    if joint and joint:IsA('Motor6D') then st.joints[name]={motor=joint,base=joint.C0};break end
    if joint and joint:IsA('AnimationConstraint') and joint.Attachment0 then
     st.joints[name]={motor=joint,attachment=joint.Attachment0,base=joint.Attachment0.CFrame};break
    end
   end
  end
  self.poses[character]=st
  return st
 end
 function GV:muteAnimation()
  for character,st in pairs(self.poses) do
   local w=math.clamp(st.weight or 0,0,1)
   if w>.01 and character.Parent then
    for _,j in pairs(st.joints) do
     local m=j.motor
     if m.Parent then
      pcall(function() m.Transform=m.Transform:Lerp(CFrame.identity,w) end)
     end
    end
   end
  end
 end
 function GV:poseRestore(st)
  for _,j in pairs(st.joints) do
   if j.attachment then if j.attachment.Parent then j.attachment.CFrame=j.base end
   elseif j.motor.Parent then j.motor.C0=j.base end
  end
  self.poses[st.character]=nil
 end
 -- The fall onto your behind, from `at` (server time): down in .2 s, a
 -- little bounce, sitting until 1.15 s, up again by 1.6 s. Its weight 0..1,
 -- a bounce (studs up) and whether it is over.
 local function fallCurve(t)
  if t<0 then return 0,0,false end
  if t<.2 then local u=t/.2;return u*u,0,false end
  if t<.4 then return 1,math.sin((t-.2)/.2*math.pi)*.18,false end
  if t<1.15 then return 1,0,false end
  if t<1.6 then return 1-ease((t-1.15)/.45),0,false end
  return 0,0,true
 end
 function GV:poseFall(character,at)
  local st=self:poseOf(character)
  local root=character:FindFirstChild('HumanoidRootPart')
  local body=character:FindFirstChild('LowerTorso') or character:FindFirstChild('Torso')
  local drop=1.6
  if root and body then
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={character,self.folder}
   local hit=workspace:Raycast(root.Position,Vector3.yAxis*-12,params)
   local humanoid=character:FindFirstChildOfClass('Humanoid')
   local ground=hit and hit.Position.Y or root.Position.Y-((humanoid and humanoid.HipHeight or 2)+root.Size.Y*.5)
   drop=math.clamp(body.Position.Y-body.Size.Y*.5-ground-.2,.5,3.2)
  end
  st.fall={at=at,drop=drop};st.goal=0;st.pull=0
 end
 -- The end of a pull, from its part (server time): how far into the strain
 -- (or the brace) and into the yank, 0..1 each. The line gave (Failed): the
 -- strain at once, held; every star in: a brace building over the charge.
 -- Both end with the yank just before it flies (FlyAt).
 local function endWeights(part,serverNow)
  local at=part:GetAttribute('ChargeAt') or 0
  if at<=0 then return 0,0 end
  local hold=part:GetAttribute('ChargeFor') or R.CHARGE
  local t=serverNow-at
  local hard=part:GetAttribute('Failed')==true and ease(t/.18) or .75*ease(t/(hold*.7))
  return hard,ease((t-(hold-.2))/.16)
 end
 function GV:stepPoses(serverNow,dt)
  local want,ends,heaves={},{},{}
  for _,rec in pairs(self.byId) do
   local part=rec.part
   local by=part:GetAttribute('RopedBy') or 0
   if by~=0 and (part:GetAttribute('FlyAt') or 0)==0 then
    local player=Players:GetPlayerByUserId(by)
    local character=player and player.Character
    if character then
     want[character]=part:GetAttribute('Pulling')==true and 1 or (part:GetAttribute('Taut')==true and .35 or 0)
     local h,y=endWeights(part,serverNow)
     if h>0 or y>0 then ends[character]={h,y} end
     -- Heaves: your own on your pull's beat (GeodeGame); someone else's
     -- pulling on a steady beat.
     local g=self.game
     if g and g.rec==rec and player==Players.LocalPlayer then
      heaves[character]={g.heaveE or 0,g.slackK or 0,g.shiver or 0}
     elseif part:GetAttribute('Pulling')==true and (part:GetAttribute('ChargeAt') or 0)==0 then
      heaves[character]={heaveAt(os.clock()%HEAVE_EVERY),0,math.max(0,1-(os.clock()%HEAVE_EVERY)/.4)}
     end
    end
   end
  end
  for character,goal in pairs(want) do if goal>0 or ends[character] then self:poseOf(character).goal=goal end end
  local clock=os.clock()
  for character,st in pairs(self.poses) do
   if not character.Parent then self.poses[character]=nil
   else
    if not want[character] then st.goal=0 end
    st.pull+=(st.goal-st.pull)*math.min(1,dt*6)
    -- (Snapping into the strain and the yank; out of them quickly as it flies.)
    local hv=heaves[character]
    st.heave=hv and hv[1] or 0;st.drag=(st.drag or 0)+((hv and hv[2] or 0)-(st.drag or 0))*math.min(1,dt*8);st.shiver=hv and hv[3] or 0
    local e=ends[character]
    local hGoal,yGoal=e and e[1] or 0,e and e[2] or 0
    local h0,y0=st.hard or 0,st.yank or 0
    st.hard=h0+(hGoal-h0)*math.min(1,dt*(hGoal>h0 and 30 or 8))
    st.yank=y0+(yGoal-y0)*math.min(1,dt*(yGoal>y0 and 40 or 7))
    local fw,bounce,done=0,0,false
    if st.fall then
     fw,bounce,done=fallCurve(serverNow-st.fall.at)
     if done then st.fall=nil;fw=0 end
    end
    if st.pull<.01 and st.hard<.01 and st.yank<.01 and not st.fall then self:poseRestore(st)
    else
     local pw=st.pull
     -- (A tremble as the line bites, hardest in the strain.)
     local strain=(math.noise(clock*9,st.pull)*(.04+.09*st.hard)*math.max(pw,st.hard)+math.noise(clock*26,1.7)*.07*st.shiver*pw)*(1-fw)
     -- Hand over hand, and steps back (see HAND_HZ). The hands run faster
     -- in a heave and stop in the strain, the yank and the fall.
     local free=pw*(1-st.hard)*(1-st.yank)*(1-fw)
     st.hands+=dt*math.pi*2*HAND_HZ*(1+1.6*st.heave)
     local hand=math.sin(st.hands)
     local root=character:FindFirstChild('HumanoidRootPart')
     if root then
      local v=root.AssemblyLinearVelocity
      local speed=Vector3.new(v.X,0,v.Z).Magnitude
      st.stride+=speed*dt/STEP_LEN*math.pi
      st.walk=(st.walk or 0)+((math.min(1,speed/4))-(st.walk or 0))*math.min(1,dt*8)
     end
     local step=math.sin(st.stride)*(st.walk or 0)
     -- The extra swing each joint takes this frame.
     local extra={
      rs=HAND_REACH*hand*free,ls=-HAND_REACH*hand*free,
      re=free*(ELBOW.pull+(ELBOW.haul-ELBOW.pull)*(.5-.5*hand)),le=free*(ELBOW.pull+(ELBOW.haul-ELBOW.pull)*(.5+.5*hand)),
      rh=STRIDE*step*free,lh=-STRIDE*step*free,
      rk=-.35*math.max(0,step)*free,lk=-.35*math.max(0,-step)*free,
      waist=.06*math.abs(hand)*free,
     }
     st.weight=math.max(pw,st.hard,st.yank,fw)
     for name,j in pairs(st.joints) do
      if j.motor.Parent then
       local angle=pw*(PULL[name] or 0)
       angle+=pw*st.drag*((DRAG[name] or 0)-angle)
       angle+=pw*st.heave*((HEAVE[name] or 0)-angle)
       angle+=st.hard*((HARD[name] or 0)-angle)
       angle+=st.yank*((YANK[name] or 0)-angle)
       angle=angle*(1-fw)+fw*(FALL[name] or 0)
       angle+=extra[name] or 0
       local drop=0
       if name=='root' then
        angle+=strain+bounce*.4
        local d=pw*PULL.drop
        d+=pw*st.drag*(DRAG.drop-d)
        d+=pw*st.heave*(HEAVE.drop-d)
        d+=st.hard*(HARD.drop-d)
        d+=st.yank*(YANK.drop-d)
        drop=d*(1-fw)+(st.fall and fw*st.fall.drop or 0)-bounce
       end
       local base=j.base
       local posed=CFrame.new(base.Position-Vector3.yAxis*drop)*CFrame.Angles(angle,0,0)*base.Rotation
       if j.attachment then j.attachment.CFrame=posed else j.motor.C0=posed end
      end
     end
    end
   end
  end
 end
 -- Dust kicked up at your feet as you skid back in the strain.
 function GV:skidDust(root)
  if self:reduced() then return end
  local now=os.clock()
  if now<(self.skidAt or 0) then return end
  self.skidAt=now+.06
  local e=self.skidEmitter
  if not e or not e.Parent then
   local holder=Instance.new('Part');holder.Name='SkidDust';holder.Anchored=true;holder.CanCollide=false;holder.CanQuery=false;holder.CanTouch=false
   holder.Transparency=1;holder.Size=Vector3.new(1,.1,1);holder.Parent=self.ropeFolder
   e=Instance.new('ParticleEmitter');e.Texture='rbxasset://textures/particles/smoke_main.dds';e.Rate=0;e.LightInfluence=.8;e.LightEmission=0
   e.Color=ColorSequence.new(Color3.fromRGB(196,182,160));e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,2.4)})
   e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,1)})
   e.Lifetime=NumberRange.new(.5,.9);e.Speed=NumberRange.new(2,5);e.SpreadAngle=Vector2.new(70,20);e.Drag=3;e.Acceleration=Vector3.new(0,1.5,0)
   e.Rotation=NumberRange.new(0,360);e.Parent=holder
   self.skidEmitter=e
  end
  local character=root.Parent
  local humanoid=character and character:FindFirstChildOfClass('Humanoid')
  local below=(humanoid and humanoid.HipHeight or 2)+root.Size.Y*.5
  e.Parent.CFrame=CFrame.new(root.Position-Vector3.yAxis*below)
  e:Emit(3)
 end

 -- Your own character: facing the geode and backing away while you pull,
 -- sliding back and sitting still through the fall. Walk speed and turning
 -- are changed by the amounts taken, given back after (like the bag's
 -- other slow-downs).
 function GV:takeControl(humanoid,speed)
  if humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
  local have=self.walkSlow or 0
  local base=humanoid.WalkSpeed+have
  local slow=math.max(0,base-speed)
  if math.abs(slow-have)>1e-3 then humanoid.WalkSpeed=base-slow;self.walkSlow=slow;self.walkHumanoid=humanoid end
 end
 function GV:releaseControl()
  if self.turned then if self.turned.Parent then self.turned.AutoRotate=true end;self.turned=nil end
  local have=self.walkSlow or 0
  if have>0 and self.walkHumanoid and self.walkHumanoid.Parent then self.walkHumanoid.WalkSpeed+=have end
  self.walkSlow=0;self.walkHumanoid=nil
 end
 local function face(root,dir,dt)
  if dir.Magnitude<.1 then return end
  local want=CFrame.lookAt(root.Position,root.Position+dir.Unit)
  root.CFrame=root.CFrame:Lerp(want,math.min(1,dt*12))
 end
 function GV:stepMine(mine,serverNow,dt)
  local me=Players.LocalPlayer
  local character=me and me.Character
  local humanoid=character and character:FindFirstChildOfClass('Humanoid')
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if not humanoid or not root or humanoid.Health<=0 then self.myFall=nil;self:releaseControl();return end
  local fall=self.myFall
  if fall then
   local t=serverNow-fall.at
   if t<1.5 then
    self:takeControl(humanoid,0)
    humanoid:Move(Vector3.zero,false);humanoid.Jump=false
    if t<FALL_TIME then root.CFrame+=fall.away*(2*(fall.slide or FALL_SLIDE)/FALL_TIME)*(1-t/FALL_TIME)*dt end
    face(root,-fall.away,dt)
    return
   end
   self.myFall=nil
  end
  -- In the pull (GeodeGame): face the geode, back away while you grip,
  -- stand during a break.
  local g=self.game
  -- The leash: set where your line first goes taut; it holds you there
  -- (not in the pull itself, which walks you back).
  local rec=mine and mine.rec
  if not rec or (self.leash and self.leash.rec~=rec) then self.leash=nil end
  if rec and not g and rec.part.Parent then
   local at=rec.frame and rec.frame.Position or rec.part.Position
   local away=flat(root.Position-at)
   local d=away.Magnitude
   if not self.leash and rec.part:GetAttribute('Taut')==true then self.leash={rec=rec,len=d+LEASH_GIVE} end
   local leash=self.leash
   if leash and d>leash.len and d>.1 then
    local dir=away/d
    root.CFrame-=dir*(d-leash.len)*math.min(1,dt*30)
    local v=root.AssemblyLinearVelocity
    local out=v:Dot(dir)
    if out>0 then root.AssemblyLinearVelocity=v-dir*out end
    -- (A creak as you lean into it, now and then.)
    local now=os.clock()
    if self.ctx.audio and now>=(leash.creakAt or 0) then
     leash.creakAt=now+1.2
     self.ctx.audio:play('flag_charge',root.Position,{level=.5,pitch=.7})
    end
   end
  end
  local part=g and g.rec.part
  if part and part.Parent and (g.phase=='play' or g.phase=='done') then
   -- Locked for the whole pull (owner: "have the player controller locked
   -- while in this state"): you stand where it began, set back by what your
   -- heaves have won (g.drift), each heave throwing you back and the line
   -- dragging you most of the way again, the rock tugging you forward while
   -- you are out of the green.
   local toward=flat((g.rec.frame and g.rec.frame.Position or part.Position)-root.Position)
   self:takeControl(humanoid,0)
   face(root,toward,dt)
   humanoid:Move(Vector3.zero,false)
   humanoid.Jump=false
   if not g.stand then g.stand=root.Position;g.standDir=toward.Magnitude>.1 and -toward.Unit or -flat(root.CFrame.LookVector).Unit end
   local back=(g.drift or 0)+.55*(g.heaveE or 0)-.4*(g.slackK or 0)
   local d=flat(g.stand+g.standDir*back-root.Position)
   if d.Magnitude>1e-3 then root.CFrame+=d*math.min(1,dt*20) end
  elseif g and part and g.phase=='finale' and not g.out and not g.aborted then
   -- The end: you hold your ground facing it. In the strain (the line gave)
   -- you skid back a bit, in the brace (every star in) a little; through
   -- its flight and its reveal you stay and watch (the fall is above).
   self:takeControl(humanoid,0)
   humanoid:Move(Vector3.zero,false);humanoid.Jump=false
   local alive=part.Parent~=nil
   local flyAt=alive and (part:GetAttribute('FlyAt') or 0) or 0
   local to=alive and part:GetAttribute('FlyTo')
   local at=(flyAt>0 and typeof(to)=='Vector3') and to or (g.rec.frame and g.rec.frame.Position or part.Position)
   local toward=flat(at-root.Position)
   face(root,toward,dt)
   local chargeAt=alive and (part:GetAttribute('ChargeAt') or 0) or 0
   if chargeAt>0 and flyAt==0 and toward.Magnitude>.1 then
    local t=serverNow-chargeAt
    local failed=part:GetAttribute('Failed')==true
    local want=failed and STRAIN_SLIDE*(1-(1-math.clamp((t-.05)/.55,0,1))^3) or BRACE_SLIDE*ease(t/(part:GetAttribute('ChargeFor') or R.CHARGE))
    local step=want-(g.slid or 0)
    if step>1e-3 then
     root.CFrame-=toward.Unit*step;g.slid=want
     if failed and t<.65 then self:skidDust(root) end
    end
   end
  else
   self:releaseControl()
  end
 end

 -- Which geode to offer: the nearest uncovered one in reach, on screen and
 -- not behind rock (a ray against the dig's rock only, a few times a second).
 function GV:rocks(clock)
  if self.rockList and clock<(self.rockAt or 0) then return self.rockList end
  local list={}
  local world=workspace:FindFirstChild('MiningAway')
  local field=world and world:FindFirstChild('DigField')
  if field then for _,holder in ipairs(field:GetChildren()) do local rock=holder:FindFirstChild('Rock');if rock then table.insert(list,rock) end end end
  local params=self.rockParams or RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=list
  self.rockParams=params;self.rockList=list;self.rockAt=clock+2
  return list
 end
 function GV:inSight(rec,camera,clock)
  if clock<(rec.sightAt or 0) then return rec.sight end
  rec.sightAt=clock+.15
  local at=rec.frame and rec.frame.Position or rec.part.Position
  local _,onScreen=camera:WorldToViewportPoint(at)
  if not onScreen then rec.sight=false;return false end
  self:rocks(clock)
  local from=camera.CFrame.Position
  local hit=workspace:Raycast(from,at-from,self.rockParams)
  local clear=not hit or (hit.Position-at).Magnitude<rec.r*1.4
  -- (A geode deep in a pit lost its chip when the camera, up and behind
  -- you, looked at it over the pit's rim; what your head sees counts too.)
  if not clear then
   local me=Players.LocalPlayer
   local head=me and me.Character and me.Character:FindFirstChild('Head')
   if head and head:IsA('BasePart') then
    local h=workspace:Raycast(head.Position,at-head.Position,self.rockParams)
    clear=not h or (h.Position-at).Magnitude<rec.r*1.4
   end
  end
  rec.sight=clear
  return rec.sight
 end
 function GV:stepChip(mine,clock,serverNow)
  local me=Players.LocalPlayer
  local state=nil
  if mine then
   local part=mine.rec.part
   state={kind=part:GetAttribute('Taut')==true and 'pull' or 'back',rec=mine.rec}
  -- (Owner, Dec 6: "make sure you cant pull ores when you are in tutorial": no rope prompt while the intro runs; Server scene.geodeRope refuses it too.)
  elseif me and me:GetAttribute('MA_TetherReady')~=true and not self.myFall and type(me:GetAttribute('MA_Tutorial'))~='number'
   -- (Dec 9: and the geode rung is open, Server scene.OPENS.)
   and (type(me:GetAttribute('MA_Opened'))~='string' or string.find(','..me:GetAttribute('MA_Opened')..',',',geodes,',1,true)~=nil) then
   local root=me.Character and me.Character:FindFirstChild('HumanoidRootPart')
   local camera=workspace.CurrentCamera
   if root and camera then
    local best,score=nil,R.PROMPT
    for _,rec in pairs(self.byId) do
     local part=rec.part
     if rec.gem and not rec.broken and part:GetAttribute('Ready')==true and (part:GetAttribute('RopedBy') or 0)==0
      and (part:GetAttribute('FlyAt') or 0)==0 and (part:GetAttribute('BrokenAt') or 0)==0 then
      local d=(part.Position-root.Position).Magnitude
      if d<score and self:inSight(rec,camera,clock) then best,score=rec,d end
     end
    end
    if best then state={kind='rope',rec=best} end
   end
  end
  self.chipState=state
  if me and (me:GetAttribute('MA_RopeReady')==true)~=(state~=nil) then me:SetAttribute('MA_RopeReady',state~=nil or nil) end
  -- (Studio test hook, for a harness whose key presses do not arrive: the
  -- LocalPlayer attribute GeodeAutoStart ropes the geode the chip offers and
  -- starts the pull once the line is taut, as E would.)
  if state and state.kind~='back' and not self.game and me and me:GetAttribute('GeodeAutoStart')==true
   and game:GetService('RunService'):IsStudio() and clock>=(self.autoStartAt or 0) then
   self.autoStartAt=clock+1.2
   self:ropePress()
  end
  local gui=self.chip
  if not state or state.kind=='pull' or self.game then if gui.Enabled then gui.Enabled=false end;return end
  local rec=state.rec
  local at=rec.frame and rec.frame.Position or rec.part.Position
  self.chipAnchor.Position=at+Vector3.yAxis*(rec.r*Nodes.SHELL.UP+1.6)
  local word='Rope'
  if state.kind=='back' then
   -- (In the hole you dug it out of, backing up does nothing: the line goes
   -- taut only on open ground a few studs from any hole. Server Slack.)
   word=rec.part:GetAttribute('Slack')=='hole' and 'Climb out' or 'Back up'
  end
  if self.chipWord.Text~=word then self.chipWord.Text=word end
  local keyed=state.kind~='back'
  if self.chipKey.Visible~=keyed then
   self.chipKey.Visible=keyed
   self.chipWord.Position=UDim2.fromOffset(keyed and 50 or 0,0);self.chipWord.Size=UDim2.new(1,keyed and -50 or 0,1,0)
   self.chipWord.TextXAlignment=keyed and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
  end
  gui.Enabled=true
 end

 -- Everything the rope draws and asks for, once a frame (GV:update).
 function GV:stepRope(clock,dt,serverNow)
  local me=Players.LocalPlayer
  local mine=nil
  local live={}
  for _,rec in pairs(self.byId) do
   local part=rec.part
   local by=part:GetAttribute('RopedBy') or 0
   local flyAt=part:GetAttribute('FlyAt') or 0
   -- Out it comes: the puller falls, the crew is thrown back, ropes let go.
   if flyAt>0 and not rec.fallSeen then
    rec.fallSeen=true
    if serverNow-flyAt<1 then
     local player=Players:GetPlayerByUserId(part:GetAttribute('FlyBy') or 0)
     local character=player and player.Character
     if character then
      self:poseFall(character,flyAt)
      local root=character:FindFirstChild('HumanoidRootPart')
      -- (The bump as you land on it.)
      if root and self.ctx.audio then local audio=self.ctx.audio;task.delay(.18,function() audio:play('flag_dirt',root.Position,{level=.7,pitch=.9}) end) end
      if player==me and root then
       local from=part:GetAttribute('FlyFrom')
       local away=typeof(from)=='Vector3' and flat(root.Position-from) or Vector3.zero
       self.myFall={at=flyAt,away=away.Magnitude>.1 and away.Unit or -root.CFrame.LookVector,slide=FALL_SLIDE+rec.r*1.4}
      end
     end
     for id,c in pairs(self.crew) do
      if c.rec==rec then
       local away=c.from and flat(c.from-(rec.frame and rec.frame.Position or part.Position)) or Vector3.zero
       if away.Magnitude>.1 then self.recoils[id]={at=clock,away=away.Unit,tumble=part:GetAttribute('Failed')==true} end
      end
     end
    end
   end
   if by~=0 and flyAt==0 and rec.gem then
    local player=Players:GetPlayerByUserId(by)
    local character=player and player.Character
    local a=character and handsOf(character)
    if a then
     local key='p'..rec.id
     local rp=self.ropes[key]
     if rp and rp.released then self:ropeDrop(key);rp=nil end
     if not rp then
      rp=self:ropeMake(key,rec,a,.13,false)
      -- (Your own throw was heard when you pressed.)
      if player~=me and self.ctx.audio then self.ctx.audio:play('flag_throw',a,{level=.6,pitch=1.1}) end
     end
     local taut=part:GetAttribute('Taut')==true
     if player==me then
      mine={rec=rec}
      if taut and not rec.wasTaut and self.ctx.audio then self.ctx.audio:play('parcel_latch',a,{level=.6,pitch=1.15}) end
     end
     if rec.pulling and not rec.wasPulling and self.ctx.audio then self.ctx.audio:play('geode_windup',rec.part.Position,{level=.5,pitch=.9}) end
     rec.wasTaut=taut;rec.wasPulling=rec.pulling
     self:ropeHold(rp,a,taut,clock,dt)
     live[key]=true
    end
   end
  end
  -- The crew's ropes, from each drone the server put on one.
  for id,c in pairs(self.crew) do
   local key='d'..id
   if c.seen and clock-c.seen<.3 and c.from and (c.rec.part:GetAttribute('FlyAt') or 0)==0 and (c.rec.part:GetAttribute('RopedBy') or 0)~=0 then
    local rp=self.ropes[key]
    if rp and (rp.released or rp.rec~=c.rec) then self:ropeDrop(key);rp=nil end
    if not rp then rp=self:ropeMake(key,c.rec,c.from,.09,true) end
    self:ropeHold(rp,c.from,c.rec.part:GetAttribute('Taut')==true,clock,dt)
    live[key]=true
   elseif not c.seen or clock-c.seen>2 then self.crew[id]=nil end
  end
  -- Ropes no longer held: let go, hang, gone.
  for key,rp in pairs(self.ropes) do
   if not live[key] then
    if not rp.released then self:ropeLetGo(key,(serverNow-(rp.rec.part:GetAttribute('SnapAt') or 0))<.5) end
    local age=clock-rp.released
    if age>LET_GO then self:ropeDrop(key)
    else
     local a=rp.last or rp.rope.nodes[1]
     rp.rope:step(a,nil,rp.length or 6,dt)
     local fade=NumberSequence.new(math.clamp((age-.35)/(LET_GO-.35),0,1))
     for _,beam in ipairs(rp.rope.beams) do beam.Transparency=fade end
    end
   end
  end
  if self.gameStep then self:gameStep(mine,clock,dt,serverNow) end
  self:stepMine(mine,serverNow,dt)
  self:stepPoses(serverNow,dt)
  self:stepChip(mine,clock,serverNow)
 end

 function GV:ropeDestroy()
  for _,c in ipairs(self.ropeInputs or {}) do c:Disconnect() end
  self:ropeRelease()
  self:releaseControl()
  for _,st in pairs(self.poses) do self:poseRestore(st) end
  for key in pairs(self.ropes) do self:ropeDrop(key) end
  if self.skidEmitter and self.skidEmitter.Parent then self.skidEmitter.Parent:Destroy() end
  local me=Players.LocalPlayer
  if me then me:SetAttribute('MA_RopeReady',nil) end
  if self.chip then self.chip:Destroy() end
 end
end
