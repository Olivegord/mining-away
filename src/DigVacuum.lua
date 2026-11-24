-- The rock vacuum (owner, Nov 23: "lets try the vacuum. make it a cone shaped
-- tool"). Take it out from the dig toolbar (CrewView; 1 / V, gamepad D-pad
-- left) and it runs until you put it away (owner, Nov 24: "no need to hold"):
--  * you hold a cone-shaped tool, its wide mouth forward, and turn to face
--    where the camera looks
--  * no visible wind (owner, Nov 24: the air rings and streaks "just look
--    like a whirlwind. not good at all"): the cone shows only through what
--    it grabs. The mouth is a dark hole with a rim that flares as each piece
--    goes in; a hum spins up
--  * your own rubble in the cone is lifted and sucked in, faster the closer
--    it gets (DigCubeView: vacuumDust, stepPull). Each pile it touches is
--    asked for through CollectRubble, as a touch is; a piece only goes in
--    once the server has credited its pile, so with a full backpack the
--    pieces clog and rattle at the mouth and drop when you let go
--  * every player sees everyone's vacuum (the server's Vacuuming attribute)
-- More satisfying (owner, Nov 24): each piece that goes in bulges the lip,
-- kicks the tool and lifts the hum; the canister glows in the rock's color;
-- a run of pieces counts up over the tool (x12, x13...) and a long run
-- swells the count and the hum.
-- Juice pass (owner, Nov 24: "look up how to make stuff like that satisfying
-- and just make it really super satisfying"), after the usual game-feel
-- advice: anticipation before the action, squash and stretch, layered
-- sounds with a little pitch variation, resistance before release (a big
-- piece jams the mouth and the tool strains before it goes in), rumble,
-- milestone rewards, and the camera kept for the big moments only:
--  * start: a whoosh as it spins up; stop: a sputter
--  * gulp: the canister squashes and the tool recoils and twists; a big piece
--    strains first (Vac:strain), then goes in with a heavier thunk
--  * gamepads (and phones that support it) rumble: a low purr while it
--    runs, a tick per piece, a thump per big piece
--  * runs of 10, 25, 50, 100 pieces flash the counter with a deep knock
local MILESTONES={[10]=true,[25]=true,[50]=true,[100]=true}
-- Client-only drawing; the server decides what is collected.
local Players=game:GetService('Players')
local Vac={}
Vac.__index=Vac
Vac.RANGE=16
Vac.ANGLE=math.rad(30)
local COS=math.cos(Vac.ANGLE)
local MOUTH=Color3.fromRGB(120,226,214)
local BODY=Color3.fromRGB(58,66,92)
local TRIM=Color3.fromRGB(255,214,120)
local AIR=Color3.fromRGB(214,250,244)
-- The tool along its aim (x): a canister, a neck, then the funnel stepped out
-- in widening rings to a lip. (Roblox has no cone part.)
local FUNNEL={
 {x=-1.15,len=1.0,d=.78,c=BODY,name='Canister'},
 {x=-.5,len=.3,d=.46,c=TRIM,name='Neck'},
 {x=-.22,len=.28,d=.66,c=MOUTH},
 {x=.04,len=.26,d=.94,c=MOUTH},
 {x=.28,len=.24,d=1.24,c=MOUTH},
 {x=.5,len=.22,d=1.56,c=MOUTH},
 {x=.7,len=.18,d=1.9,c=MOUTH},
 {x=.86,len=.12,d=2.1,c=TRIM,name='Lip'},
}
local MOUTH_X=.92
-- Owner, Nov 24 (seen in a recorded Play): from the usual camera behind the
-- player the tool was a small blob on the hip and everything it took went
-- in hidden behind the body. It is half as big again and held out to the
-- right and forward, so the mouth and what goes into it are in view.
local TOOL=1.5
local TAIL=.55 -- seconds the vacuum spins down after it is put away
local CONE_BEAMS=9
local CONE_MOTES=22
local CONE_RING=28 -- segments of the dashed ring round the end of the reach
local GRIP=Vector3.new(1.35,-.15,-1.5)

-- Still taking in what is already on its way (on, or spinning down).
function Vac:live(now: number): boolean
 return self.on or now<(self.tail or 0)
end
function Vac.new(ctx: any)
 return setmetatable({ctx=ctx,rigs={},on=false,sent=false,sendAt=0,boost=0,spin=0,chain=0,chainAt=-10,bulge=0,squash=0,strainV=0,rumbleV=0,startAt=-10},Vac)
end

-- Rumble: a gamepad (or a phone that supports it) gets a short buzz on top
-- of a low purr while the vacuum runs.
function Vac:rumble(amount: number)
 self.rumbleV=math.max(self.rumbleV,amount)
end
function Vac:stepRumble(dt: number)
 local UIS=game:GetService('UserInputService')
 local last=UIS.GetLastInputType and UIS:GetLastInputType()
 local pad=last and last.Name:match('^Gamepad')~=nil
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 self.rumbleV=math.max(0,self.rumbleV-dt*6)
 local level=(pad or touch) and math.min(1,(self.on and .06 or 0)+self.rumbleV+self.strainV*.25) or 0
 if math.abs(level-(self.rumbleSent or 0))<.02 and not (level==0 and (self.rumbleSent or 0)>0) then return end
 self.rumbleSent=level
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,pad and level or 0)
  haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,(touch and not pad) and level or 0)
 end)
end

local function part(parent: Instance,name: string,color: Color3,cylinder: boolean?): BasePart
 local p=Instance.new('Part')
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 if cylinder then p.Shape=Enum.PartType.Cylinder end
 p.Material=Enum.Material.SmoothPlastic;p.Color=color
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end

function Vac:rig(player: Player): any
 local r=self.rigs[player]
 if r then return r end
 if not self.folder then
  local folder=Instance.new('Folder');folder.Name='DigVacuum';folder.Parent=workspace;self.folder=folder
 end
 local model=Instance.new('Model');model.Name='RockVacuum';model.Parent=self.folder
 local parts={}
 for _,s in ipairs(FUNNEL) do
  local p=part(model,s.name or 'Funnel',s.c,true);p.Size=Vector3.new(s.len,s.d,s.d)
  if s.c==MOUTH then p.Material=Enum.Material.Metal end
  table.insert(parts,{part=p,x=s.x,mouth=s.c==MOUTH or s.name=='Lip'})
 end
 -- The hole in the mouth, and a rim light that flares with each gulp.
 local hole=part(model,'Hole',Color3.fromRGB(14,16,24),true);hole.Material=Enum.Material.SmoothPlastic
 local flare=part(model,'Flare',AIR,true);flare.Material=Enum.Material.Neon;flare.Transparency=1
 -- A glowing band on the canister: the color of what went in last.
 local glow=part(model,'Glow',MOUTH,true);glow.Material=Enum.Material.Neon;glow.Size=Vector3.new(.5,.84,.84)
 -- The reach (owner, Nov 24: "remove the weird triangle indicator and
 -- replace it with a swirling almost transparent cone that pulls in effect
 -- particles"): CONE_BEAMS faint ribbons from the mouth out to a ring
 -- RANGE away, curved so the cone reads as a slow twist, turning round its
 -- axis; and CONE_MOTES specks drawn in along it into the mouth.
 local cone
 if player==Players.LocalPlayer then
  local anchor=part(model,'ConeAnchor',AIR);anchor.Transparency=1;anchor.Size=Vector3.one*.1;anchor.CFrame=CFrame.new()
  local inner=Instance.new('Attachment');inner.Name='ConeMouth';inner.Parent=anchor
  local beams,rims={},{}
  for n=1,CONE_BEAMS do
   local rim=Instance.new('Attachment');rim.Name='ConeRim';rim.Parent=anchor
   local beam=Instance.new('Beam');beam.Attachment0=inner;beam.Attachment1=rim;beam.FaceCamera=true;beam.Segments=14
   beam.LightEmission=.25;beam.LightInfluence=0;beam.Color=ColorSequence.new(MOUTH:Lerp(AIR,.35),MOUTH)
   beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.75),NumberSequenceKeypoint.new(.35,.9),NumberSequenceKeypoint.new(1,1)})
   beam.Width0=.18;beam.Width1=1.8;beam.Enabled=false;beam.Parent=anchor
   beams[n]=beam;rims[n]=rim
  end
  local motes={}
  for n=1,CONE_MOTES do
   local p=part(model,'Mote',AIR);p.Shape=Enum.PartType.Ball;p.Material=Enum.Material.Neon;p.Transparency=1
   motes[n]={part=p,a=n*2.399,r=.45+.55*((n*.618)%1),o=n/CONE_MOTES,s=.12+.1*((n*.37)%1)}
  end
  -- The end of the reach: a dashed ring (owner, Nov 24: "make sure the cone
  -- is much more visible and looks better so it is clear what you are
  -- vacuuming").
  local ringAt,ringBeams={},{}
  for n=1,CONE_RING do
   local a=Instance.new('Attachment');a.Name='ConeRing';a.Parent=anchor;ringAt[n]=a
  end
  for n=1,CONE_RING do
   local beam=Instance.new('Beam');beam.Attachment0=ringAt[n];beam.Attachment1=ringAt[n%CONE_RING+1];beam.FaceCamera=true;beam.Segments=1
   beam.LightEmission=.5;beam.LightInfluence=0;beam.Color=ColorSequence.new(AIR:Lerp(MOUTH,.4))
   beam.Width0=.16;beam.Width1=.16;beam.Enabled=false;beam.Parent=anchor
   ringBeams[n]=beam
  end
  cone={anchor=anchor,inner=inner,beams=beams,rims=rims,motes=motes,ringAt=ringAt,ringBeams=ringBeams}
 end
 r={model=model,parts=parts,hole=hole,flare=flare,glow=glow,cone=cone,glowColor=MOUTH,weight=0,shown=false}
 if player==Players.LocalPlayer then
  -- The run counter over the tool.
  local board=Instance.new('BillboardGui');board.Name='VacuumCount';board.Size=UDim2.fromOffset(120,46)
  board.StudsOffsetWorldSpace=Vector3.new(0,1.8,0);board.AlwaysOnTop=true;board.LightInfluence=0;board.Adornee=glow;board.Parent=model
  local text=Instance.new('TextLabel');text.BackgroundTransparency=1;text.Size=UDim2.fromScale(1,1);text.Font=Enum.Font.GothamBlack
  text.TextScaled=true;text.TextColor3=Color3.new(1,1,1);text.TextStrokeColor3=Color3.fromRGB(16,18,32);text.TextStrokeTransparency=.2
  text.TextTransparency=1;text.Text='';text.Parent=board
  local scale=Instance.new('UIScale');scale.Parent=text
  r.count={board=board,text=text,scale=scale}
 end
 self.rigs[player]=r
 return r
end

local function torsoRoot(player: Player): BasePart?
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end

-- The cone: from just behind the mouth, out RANGE studs, ANGLE either side.
-- Pieces right at the mouth count too.
-- Owner, Nov 24: "it sometimes sucks from the side and back". Only the
-- cone in front of the mouth counts now (no catch-all ball round the mouth),
-- and never anything behind the mouth.
function Vac:inCone(position: Vector3): boolean
 if not self.on or not self.mouth or not self.aim then return false end
 local apex=self.mouth-self.aim*.8
 local v=position-apex
 local d=v.Magnitude
 if d>Vac.RANGE+.8 or d<1e-3 then return false end
 if (position-self.mouth):Dot(self.aim)<-.3 then return false end
 return v:Dot(self.aim)/d>=COS
end

-- How close a position is to being caught (0 to 1): inside a wider,
-- longer cone around the real one. Pieces there quiver toward the mouth.
function Vac:near(position: Vector3): number
 if not self.on or not self.mouth or not self.aim then return 0 end
 local apex=self.mouth-self.aim*1.5
 local v=position-apex
 local d=v.Magnitude
 local reach=Vac.RANGE+7
 if d>reach or d<1e-3 then return d<1e-3 and 1 or 0 end
 local cos=v:Dot(self.aim)/d
 local edge=math.cos(math.min(math.pi*.5,Vac.ANGLE*1.8))
 if cos<edge then return 0 end
 return math.clamp((cos-edge)/(1-edge),0,1)*(1-d/reach)^.5
end

-- A big piece jammed in the mouth: the tool strains and shakes (and the
-- hum dips) until it goes in.
function Vac:strain()
 self.strainV=1
end
-- A piece went in: the lip bulges, the canister squashes, the tool kicks,
-- the hum lifts, the canister takes the rock's color and the run counts up.
function Vac:gulp(color: Color3?,big: boolean?)
 local now=os.clock()
 self.boost=math.min(1,self.boost+(big and .6 or .35))
 self.bulge=big and 1.5 or 1
 self.squash=big and 1 or math.max(self.squash,.6)
 self.strainV=0
 if now-self.chainAt>.9 then self.chain=0 end
 self.chain+=1;self.chainAt=now
 self:rumble(big and .55 or .22)
 local r=self.rigs[Players.LocalPlayer]
 local audio=self.ctx.audio
 if big and audio and self.mouth then
  audio:play('stone_land',self.mouth,{level=.7,pitch=.95+math.random()*.1})
  if self.ctx.beat then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.5) end
 end
 if r then
  r.kick=big and 1.6 or 1;r.twist=(math.random()<.5 and -1 or 1)*(big and 1 or .5)
  if color then r.glowColor=color;r.glowAt=now end
  if r.count then r.count.punch=big and 1.4 or 1 end
 end
 -- Milestone runs: a bright ding and a big flash of the counter.
 if MILESTONES[self.chain] then
  if r and r.count then r.count.punch=2.2;r.count.flash=now end
  if audio and self.mouth then audio:play('rubble_in',self.mouth,{level=1.4,pitch=.72});audio:play('gravel_clink',self.mouth,{level=1,pitch=.85}) end
  if self.ctx.beat and self.mouth then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.7) end
  self:rumble(.7)
 end
end

-- Aim: the camera's heading, pitched down toward the ground in front.
local function aimFrom(root: BasePart): Vector3
 local camera=workspace.CurrentCamera
 local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<.05 then flat=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
 flat=flat.Unit
 local pitch=math.clamp(math.asin(math.clamp(look.Y,-1,1))*.6-math.rad(12),math.rad(-40),math.rad(-8))
 return (flat*math.cos(pitch)+Vector3.yAxis*math.sin(pitch)).Unit
end

function Vac:step(now: number)
 local dt=math.clamp(now-(self.stepAt or now),0,.1);self.stepAt=now
 local me=Players.LocalPlayer
 local root=me and torsoRoot(me)
 local held=self.ctx.vacuum~=nil and self.ctx.vacuum()==true and root~=nil
 local humanoid=root and root.Parent and root.Parent:FindFirstChildOfClass('Humanoid')
 if held and not self.on then
  self.on=true;self.spin=0;self.startAt=os.clock()
  if self.ctx.audio then
   self.ctx.audio:play('vac_on',nil,{level=.5})
  end
  self:rumble(.35)
 elseif not held and self.on then
  -- Owner, Nov 24: "make the vacuum sound fade out when you switch tools
  -- (and ... those particles suddenly drop)". It spins down over TAIL: the
  -- hum fades and drops in pitch with the tool, the specks still in the cone
  -- finish their way in, and pieces already flying in still go in.
  self.on=false;self.strainV=0;self.tail=os.clock()+TAIL
  if self.ctx.audio then self.ctx.audio:play('vac_off',nil,{level=.45}) end
 end
 -- Face the cone's way while it runs (and give turning back when it stops).
 if self.on and root then
  self.aim=aimFrom(root)
  local flat=Vector3.new(self.aim.X,0,self.aim.Z).Unit
  if humanoid and humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
  root.CFrame=CFrame.lookAt(root.Position,root.Position+flat)
 elseif self.turned then
  if self.turned.Parent then self.turned.AutoRotate=true end
  self.turned=nil
 end
 -- Everyone sees it (throttled; the last state is always sent).
 if self.sent~=self.on and now>=self.sendAt and self.ctx.command then
  self.sent=self.on;self.sendAt=now+.15
  pcall(function() self.ctx.command:FireServer('Vacuum',{on=self.on}) end)
 end
 self.spin=math.min(1,self.spin+dt/.35)
 self.boost=math.max(0,self.boost-dt*2.2)
 self.bulge=math.max(0,self.bulge-dt*7)
 self.squash=math.max(0,self.squash-dt*6)
 self.strainV=math.max(0,self.strainV-dt*2.5)
 if not self.on then self.chain=0 end
 self:stepRumble(dt)
 local camera=workspace.CurrentCamera
 local reduced=self.ctx.reduced~=nil and self.ctx.reduced()==true
 for _,player in ipairs(Players:GetPlayers()) do
  local proot=torsoRoot(player)
  local local_=player==me
  local active=proot~=nil and (local_ and self.on or (not local_ and player:GetAttribute('Vacuuming')==true))
  local near=proot~=nil and (not camera or (camera.CFrame.Position-proot.Position).Magnitude<120)
  local r=self.rigs[player]
  if (active and near) or r then
   r=r or self:rig(player)
   if active and near then r.weight=math.min(1,r.weight+dt/.1) else r.weight=math.max(0,r.weight-dt/(local_ and TAIL or .2)) end
   if r.weight<=0 and not active then
    r.model:Destroy();self.rigs[player]=nil
    if self.ctx.audio then self.ctx.audio:stopLoop(local_ and self or r) end
    continue
   end
   local aim=local_ and self.aim or nil
   if not aim and proot then
    local f=proot.CFrame.LookVector
    local flat=Vector3.new(f.X,0,f.Z)
    flat=flat.Magnitude>.05 and flat.Unit or Vector3.zAxis
    aim=(flat*math.cos(math.rad(-18))+Vector3.yAxis*math.sin(math.rad(-18))).Unit
   end
   if not proot or not aim then continue end
   self:draw(r,player,proot,aim,now,reduced,local_)
  end
 end
 for player,r in pairs(self.rigs) do
  if not player.Parent then r.model:Destroy();self.rigs[player]=nil end
 end
end

function Vac:draw(r: any,player: Player,root: BasePart,aim: Vector3,now: number,reduced: boolean,mine: boolean)
 -- Held at the right hip, pointing along the aim; pops to size as it comes
 -- out. Each gulp recoils it back and twists it; a jammed piece shakes it.
 local grip=root.CFrame:PointToWorldSpace(GRIP)
 local kick=(r.kick or 0);r.kick=math.max(0,kick-.14)
 local twist=(r.twist or 0);r.twist=twist*.82
 local strain=mine and self.strainV or 0
 local shake=strain>0 and Vector3.new(0,math.sin(now*90)*.06,math.cos(now*77)*.06)*strain or Vector3.zero
 -- (Owner, Nov 24: "it is angled weird". The tool points exactly where its
 -- cone goes: along the aim.)
 local look=aim
 local axis=CFrame.lookAt(grip,grip+look)*CFrame.Angles(0,math.pi/2,0)*CFrame.new(Vector3.new(-.16*kick,0,0)+shake)*CFrame.Angles(twist*.12*kick,0,.08*kick)
 local w=r.weight
 local pop=(w<1 and (1-(1-w)^3)*(1+.15*math.sin(w*math.pi)) or 1)*TOOL
 local wobble=math.sin(now*55)*.025*w
 for _,q in ipairs(r.parts) do
  q.part.CFrame=axis*CFrame.new(q.x*pop,wobble,0)*CFrame.Angles(now*(q.part.Name=='Canister' and 0 or 6),0,0)
  q.part.Transparency=w>.02 and 0 or 1
 end
 -- The lip bulges with each gulp and settles back.
 local bulge=mine and self.bulge or 0
 local squash=mine and self.squash or 0
 local size=pop*1000+math.floor(bulge*40)+math.floor(squash*20)*.001
 if size~=r.size then
  r.size=size
  for n,q in ipairs(r.parts) do
   local s=FUNNEL[n]
   local b=q.mouth and 1+.22*bulge*(q.x+.3) or 1
   -- The canister squashes short and fat as a piece lands in it.
   local long,fat=1,1
   if q.part.Name=='Canister' then long,fat=1-.22*squash,1+.2*squash end
   q.part.Size=Vector3.new(s.len*long*TOOL,s.d*pop*b*fat,s.d*pop*b*fat)
  end
 end
 -- The canister band glows in the color of the last rock in, then cools.
 local age=os.clock()-(r.glowAt or -10)
 local heat=math.clamp(1-age/1.2,0,1)
 r.glow.CFrame=axis*CFrame.new(-1.15*pop,wobble,0)
 r.glow.Size=Vector3.new(.5*TOOL,(.84+.08*heat)*pop,(.84+.08*heat)*pop)
 r.glow.Color=MOUTH:Lerp(r.glowColor or MOUTH,.35+.65*heat)
 r.glow.Transparency=w>.02 and .55-.5*heat or 1
 if r.count then
  local run=mine and self.chain or 0
  local fresh=os.clock()-self.chainAt
  local show=run>=3 and fresh<1.1 and w>.5
  local c=r.count
  c.punch=math.max(0,(c.punch or 0)-.12)
  if show then
   c.text.Text='x'..run
   c.text.TextTransparency=math.clamp((fresh-.8)/.3,0,1)
   c.text.TextStrokeTransparency=.2+.8*c.text.TextTransparency
   local flash=math.clamp(1-(os.clock()-(c.flash or -10))/.5,0,1)
   c.text.TextColor3=Color3.new(1,1,1):Lerp(TRIM,math.min(1,run/30)):Lerp(MOUTH,flash)
   c.scale.Scale=(.8+math.min(.6,run*.015))*(1+.35*c.punch)
  else c.text.TextTransparency=1;c.text.TextStrokeTransparency=1 end
 end
 local mouth=axis:PointToWorldSpace(Vector3.new(MOUTH_X*pop,0,0))
 if mine then self.mouth=mouth end
 local run=mine and math.min(1,self.chain/25) or 0
 -- The mouth: a dark hole, and a rim that flares as a piece goes in.
 local lip=FUNNEL[#FUNNEL].d*pop
 r.hole.Size=Vector3.new(.04,lip*.82,lip*.82)
 r.hole.CFrame=axis*CFrame.new((MOUTH_X-.03)*pop,wobble,0)
 r.hole.Transparency=w>.02 and 0 or 1
 local flash=reduced and 0 or math.min(1,bulge)
 r.flare.Size=Vector3.new(.05,lip*(1.02+.25*flash),lip*(1.02+.25*flash))
 r.flare.CFrame=axis*CFrame.new((MOUTH_X+.02)*pop,wobble,0)
 r.flare.Transparency=(w>.02 and flash>.02) and 1-.8*flash or 1
 -- The cone: slowly twisting ribbons and specks pulled in to the mouth.
 local cone=r.cone
 if cone then
  local show=not reduced and w>.02
  for _,beam in ipairs(cone.beams) do beam.Enabled=show end
  for _,beam in ipairs(cone.ringBeams) do beam.Enabled=show end
  if not show then
   for _,m in ipairs(cone.motes) do m.part.Transparency=1 end
  else
   local side=aim:Cross(Vector3.yAxis)
   side=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
   local upv=side:Cross(aim).Unit
   local len=Vac.RANGE -- (the visible cone ends where the catch does)
   local radius=len*math.tan(Vac.ANGLE)
   local fade=w
   local spin=now*.7
   cone.inner.WorldCFrame=CFrame.lookAt(mouth+aim*.3,mouth+aim)
   for n,rim in ipairs(cone.rims) do
    local a=spin+n*(math.pi*2/CONE_BEAMS)
    local out=side*math.cos(a)+upv*math.sin(a)
    local at=mouth+aim*len+out*radius
    -- Facing along the ring, so each ribbon bends round the axis (the twist).
    -- (a Beam curves along its attachment's Axis, the X direction)
    local tangent=out:Cross(aim).Unit
    rim.WorldCFrame=CFrame.fromMatrix(at,tangent,aim)
    local beam=cone.beams[n]
    beam.CurveSize1=radius*.55
    beam.Width1=radius*2*math.pi/CONE_BEAMS*1.25
    -- Visible all the way to the end of the reach (it used to fade out
    -- before it got there), a touch brighter at the mouth and on a gulp.
    beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1-.42*fade-.12*flash),NumberSequenceKeypoint.new(.5,1-.26*fade),NumberSequenceKeypoint.new(1,1-.34*fade)})
   end
   -- The dashed ring at the end of the reach, turning slowly.
   local turn=now*.35
   for n,a in ipairs(cone.ringAt) do
    local ang=turn+n*(math.pi*2/CONE_RING)
    a.WorldPosition=mouth+aim*len+(side*math.cos(ang)+upv*math.sin(ang))*radius
   end
   for n,beam in ipairs(cone.ringBeams) do
    beam.Transparency=NumberSequence.new(n%2==0 and 1-.6*fade or 1-.25*fade)
   end
   -- Specks drawn in along a tightening spiral, faster near the mouth.
   for _,m in ipairs(cone.motes) do
    local phase=(now*(.55+.25*self.boost)+m.o)%1
    local along=len*(1-phase)^1.6
    local a=m.a+spin*1.5+phase*3
    local off=(side*math.cos(a)+upv*math.sin(a))*(along*math.tan(Vac.ANGLE))*m.r
    m.part.Size=Vector3.one*m.s*(.4+.6*(1-phase))
    m.part.CFrame=CFrame.new(mouth+aim*along+off)
    m.part.Transparency=1-.8*math.sin(phase*math.pi)*fade
   end
  end
 end
 -- The hum: spins up, and lifts while pieces go in.
 -- (Fades with the tool, and drops in pitch as it spins down.)
 if self.ctx.audio and w>.02 then
  local key=mine and self or r
  -- (Owner, Nov 24: "the vacuum noise needs to go. it has these nasty
  -- sucking noises": no running hum; the pieces going in are the sound.)
  self.ctx.audio:stopLoop(key)
 elseif self.ctx.audio then self.ctx.audio:stopLoop(mine and self or r) end
end

function Vac:destroy()
 if self.turned and self.turned.Parent then self.turned.AutoRotate=true end
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,0)
  haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,0)
 end)
 if self.ctx.audio then
  self.ctx.audio:stopLoop(self)
  for _,r in pairs(self.rigs) do self.ctx.audio:stopLoop(r) end
 end
 if self.folder then self.folder:Destroy() end
 self.rigs={}
end

return Vac
