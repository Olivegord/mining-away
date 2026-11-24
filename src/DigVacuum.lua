-- The rock vacuum (owner, Nov 23: "lets try the vacuum. make it a cone shaped
-- tool"). Take it out from the dig toolbar (CrewView; 1 / V, gamepad D-pad
-- left) and it runs until you put it away (owner, Nov 24: "no need to hold").
--
-- Reworked (owner, Nov 24: "the vacuum effect itself is very sloppy, and
-- should only look forward, not up and down. it should have a nice looping
-- sound, and not randomly pause. its behavior needs to be reworked quite a
-- bit as it is NOT fun to use currently ... these tools need much more FUN
-- and impact"):
--  * forward only: the tool, its cone and what it catches follow the
--    camera's heading, never its pitch. The catch is a flat fan in front of
--    you (RANGE studs, ANGLE either side) that reaches down into a pit
--    (DROP) and a little up (RISE); the cone is drawn wide and flat, its
--    floor never below your feet.
--  * a clean cone: a solid rim, four edge lines and air streaks flowing
--    straight in to the mouth (no twisting ribbons, no dashed ring, no
--    spiralling specks)
--  * power: it spins up as it comes out, and a run of pieces drives it
--    harder (DRIVE_RUN pieces to full): it pulls faster, takes more at once,
--    the streaks race, the cone brightens, the hum climbs and a whine
--    comes in, and the camera eases in a little
--  * a river of rock, not a queue: every piece in the fan is taken, nearest
--    first, several at once (DigCubeView: vacuumDust, stepPull); each skids
--    along the ground toward you and is flung up into the mouth at the end
--  * it never stalls waiting for the server: a piece goes in when it gets
--    there and its pile keeps being asked for. With a full backpack it takes
--    nothing: the cone turns red, the motor chokes and the counter says FULL
--  * one steady loop (Soundscape vac_loop, "Hair Dryer 1") that survives a
--    hitch, under on / off sounds; the run counter and the gulp (lip bulge,
--    recoil, canister glow, rumble) stay
--  * every player sees everyone's vacuum (the server's Vacuuming attribute)
local MILESTONES={[10]=true,[25]=true,[50]=true,[100]=true}
-- Client-only drawing; the server decides what is collected.
local Players=game:GetService('Players')
local Vac={}
Vac.__index=Vac
Vac.RANGE=18 -- studs (flat) the fan reaches from the mouth
Vac.ANGLE=math.rad(34) -- either side of straight ahead
Vac.DROP=14 -- studs below your feet it still reaches (down into a pit)
Vac.RISE=5 -- studs above your feet
Vac.TILT=math.rad(-6) -- the tool and cone point this much down, always
local VERT=math.rad(9) -- the drawn cone's half-height (a wide, flat fan)
local COS=math.cos(Vac.ANGLE)
local MOUTH=Color3.fromRGB(120,226,214)
local BODY=Color3.fromRGB(58,66,92)
local TRIM=Color3.fromRGB(255,214,120)
local AIR=Color3.fromRGB(214,250,244)
local CHOKE=Color3.fromRGB(255,120,104)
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
-- player the tool was a small blob on the hip. It is half as big again and
-- held out to the right and forward, so the mouth and what goes into it are
-- in view.
local TOOL=1.5
local TAIL=.55 -- seconds the vacuum spins down after it is put away
local SPIN_UP=.45 -- seconds to working power
local DRIVE_RUN=40 -- pieces in a run to full drive
local RIM=32 -- segments of the rim
local STREAKS=30
local FOV_PULL=2.5 -- degrees the camera eases in at full power
local GRIP=Vector3.new(1.35,-.15,-1.5)

-- Still taking in what is already on its way (on, or spinning down).
function Vac:live(now: number): boolean
 return self.on or now<(self.tail or 0)
end
function Vac.new(ctx: any)
 return setmetatable({ctx=ctx,rigs={},on=false,sent=false,sendAt=0,boost=0,spin=0,drive=0,power=0,chain=0,chainAt=-10,bulge=0,squash=0,strainV=0,rumbleV=0,startAt=-10,full=false,chokeAt=-10,fovApplied=0},Vac)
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
 local level=(pad or touch) and math.min(1,(self.on and .05+.06*self.power or 0)+self.rumbleV+self.strainV*.25) or 0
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
local function beam(parent: Instance,a0: Attachment,a1: Attachment,width: number,emission: number): Beam
 local b=Instance.new('Beam');b.Attachment0=a0;b.Attachment1=a1;b.FaceCamera=true;b.Segments=1
 b.LightEmission=emission;b.LightInfluence=0;b.Width0=width;b.Width1=width;b.Enabled=false;b.Parent=parent
 return b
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
 -- The cone (your own only): a rim round the end of the reach, four edge
 -- lines from the mouth to it, and air streaks flowing straight in.
 local cone
 if player==Players.LocalPlayer then
  local anchor=part(model,'ConeAnchor',AIR);anchor.Transparency=1;anchor.Size=Vector3.one*.1;anchor.CFrame=CFrame.new()
  local mouthAt=Instance.new('Attachment');mouthAt.Name='ConeMouth';mouthAt.Parent=anchor
  local rimAt,rimBeams={},{}
  for n=1,RIM do
   local a=Instance.new('Attachment');a.Name='ConeRim';a.Parent=anchor;rimAt[n]=a
  end
  for n=1,RIM do rimBeams[n]=beam(anchor,rimAt[n],rimAt[n%RIM+1],.13,.6) end
  local edges={}
  for n=1,4 do
   local e=beam(anchor,mouthAt,rimAt[(n-1)*RIM/4+1],.08,.5);e.Width1=.14
   edges[n]=e
  end
  local streaks={}
  for n=1,STREAKS do
   local p=part(model,'Streak',AIR);p.Material=Enum.Material.Neon;p.Transparency=1;p.Size=Vector3.new(.07,.07,1)
   streaks[n]={part=p,a=(n*.618)%1,r=.25+.75*((n*.377)%1),o=n/STREAKS,v=.85+.3*((n*.731)%1)}
  end
  cone={anchor=anchor,mouthAt=mouthAt,rimAt=rimAt,rimBeams=rimBeams,edges=edges,streaks=streaks}
 end
 r={model=model,parts=parts,hole=hole,flare=flare,glow=glow,cone=cone,glowColor=MOUTH,weight=0,shown=false,hum={},whine={}}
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

-- The catch: a flat fan in front of the mouth (owner, Nov 24: "only look
-- forward, not up and down"; earlier "it sometimes sucks from the side and
-- back"). Measured flat from a point just behind the mouth: within RANGE,
-- within ANGLE of the heading, in front of the mouth, and from DROP below
-- your feet to RISE above them.
function Vac:fan(position: Vector3,range: number,cos: number): number?
 if not self.mouth or not self.flat or not self.feet then return nil end
 local apex=self.mouth-self.flat*1.6
 local d=Vector3.new(position.X-apex.X,0,position.Z-apex.Z)
 local m=d.Magnitude
 if m>range+1.6 or m<1e-3 then return nil end
 local dy=position.Y-self.feet
 if dy< -Vac.DROP or dy>Vac.RISE then return nil end
 local along=d:Dot(self.flat)
 if along<1 then return nil end
 local c=along/m
 if c<cos then return nil end
 return m
end
function Vac:inCone(position: Vector3): boolean
 if not self.on then return false end
 return self:fan(position,Vac.RANGE,COS)~=nil
end
-- How close a position is to being caught (0 to 1): inside a wider, longer
-- fan around the real one. Pieces there quiver toward the mouth.
local NEAR_COS=math.cos(math.min(math.pi*.45,Vac.ANGLE*1.5))
function Vac:near(position: Vector3): number
 if not self.on or self.full then return 0 end
 local m=self:fan(position,Vac.RANGE+6,NEAR_COS)
 if not m then return 0 end
 local apex=self.mouth-self.flat*1.6
 local d=Vector3.new(position.X-apex.X,0,position.Z-apex.Z)
 local c=d:Dot(self.flat)/math.max(1e-3,m)
 return math.clamp((c-NEAR_COS)/(1-NEAR_COS),0,1)*(1-m/(Vac.RANGE+8))^.5*(.5+.5*self.power)
end
-- Seconds between pieces it takes, and how many may be on their way at
-- once: faster and more as it works up to full power.
function Vac:grabGap(): number
 return .055-.037*self.power
end
function Vac:flyMax(): number
 return math.floor(8+22*self.power)
end
-- With a full backpack it takes nothing: there was something to take, so
-- the motor chokes (DigCubeView calls this).
function Vac:choke(now: number)
 if now-self.chokeAt>1.4 then
  self.chokeAt=now
  if self.ctx.audio then self.ctx.audio:play('vac_off',self.mouth,{level=.35,pitch=1.25}) end
  self:rumble(.3)
 end
end

-- A big piece jammed in the mouth: the tool strains and shakes (and the
-- hum dips) until it goes in.
function Vac:strain()
 self.strainV=1
end
-- A piece went in: the lip bulges, the canister squashes, the tool kicks,
-- the hum lifts, the canister takes the rock's color and the run counts up
-- (and drives the vacuum harder).
function Vac:gulp(color: Color3?,big: boolean?)
 local now=os.clock()
 self.boost=math.min(1,self.boost+(big and .45 or .18))
 self.bulge=math.max(self.bulge,big and 1.5 or .8)
 self.squash=big and 1 or math.max(self.squash,.5)
 self.strainV=0
 if now-self.chainAt>1.1 then self.chain=0 end
 self.chain+=1;self.chainAt=now
 self:rumble(big and .5 or .16)
 local r=self.rigs[Players.LocalPlayer]
 local audio=self.ctx.audio
 if big and audio and self.mouth then
  audio:play('stone_land',self.mouth,{level=.7,pitch=.95+math.random()*.1})
  if self.ctx.beat then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.35) end
 end
 if r then
  r.kick=math.max(r.kick or 0,big and 1.6 or .7);r.twist=(math.random()<.5 and -1 or 1)*(big and 1 or .4)
  if color then r.glowColor=color;r.glowAt=now end
  if r.count then r.count.punch=big and 1.4 or 1 end
 end
 -- Milestone runs: a deep knock and a big flash of the counter.
 if MILESTONES[self.chain] then
  if r and r.count then r.count.punch=2.2;r.count.flash=now end
  if audio and self.mouth then audio:play('rubble_in',self.mouth,{level=1.4,pitch=.72});audio:play('gravel_clink',self.mouth,{level=1,pitch=.85}) end
  if self.ctx.beat and self.mouth then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.6) end
  self:rumble(.7)
 end
end

-- Aim: the camera's heading only (never its pitch), tipped down by TILT.
local function headingFrom(root: BasePart): Vector3
 local camera=workspace.CurrentCamera
 local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<.05 then flat=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
 return flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
end
local function tilted(flat: Vector3): Vector3
 return (flat*math.cos(Vac.TILT)+Vector3.yAxis*math.sin(Vac.TILT)).Unit
end

-- The camera eases in a little as it pulls hard. Added on top of whatever
-- else sets the field of view, and given back exactly.
function Vac:stepFov(want: number)
 local camera=workspace.CurrentCamera
 if not camera or camera.CameraType==Enum.CameraType.Scriptable then return end
 local d=want-self.fovApplied
 if math.abs(d)<.01 then return end
 camera.FieldOfView=math.clamp(camera.FieldOfView+d,20,110)
 self.fovApplied=want
end

function Vac:step(now: number)
 local dt=math.clamp(now-(self.stepAt or now),0,.1);self.stepAt=now
 local me=Players.LocalPlayer
 local root=me and torsoRoot(me)
 local held=self.ctx.vacuum~=nil and self.ctx.vacuum()==true and root~=nil
 local humanoid=root and root.Parent and root.Parent:FindFirstChildOfClass('Humanoid')
 if held and not self.on then
  self.on=true;self.spin=0;self.startAt=os.clock()
  if self.ctx.audio then self.ctx.audio:play('vac_on',nil,{level=.5}) end
  self:rumble(.35)
 elseif not held and self.on then
  -- Owner, Nov 24: "make the vacuum sound fade out when you switch tools".
  -- It spins down over TAIL: the hum fades and drops in pitch with the
  -- tool, and pieces already flying in still go in.
  self.on=false;self.strainV=0;self.tail=os.clock()+TAIL
  if self.ctx.audio then self.ctx.audio:play('vac_off',nil,{level=.45}) end
 end
 self.full=self.on and self.ctx.bagFull~=nil and self.ctx.bagFull()==true
 -- Face the heading while it runs (and give turning back when it stops).
 if self.on and root then
  self.flat=headingFrom(root)
  self.aim=tilted(self.flat)
  self.feet=root.Position.Y-(humanoid and humanoid.HipHeight+root.Size.Y*.5 or 3)
  if humanoid and humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
  root.CFrame=CFrame.lookAt(root.Position,root.Position+self.flat)
 elseif self.turned then
  if self.turned.Parent then self.turned.AutoRotate=true end
  self.turned=nil
 end
 -- Everyone sees it (throttled; the last state is always sent).
 if self.sent~=self.on and now>=self.sendAt and self.ctx.command then
  self.sent=self.on;self.sendAt=now+.15
  pcall(function() self.ctx.command:FireServer('Vacuum',{on=self.on}) end)
 end
 -- Power: spin-up, then a run of pieces drives it harder. A full backpack
 -- holds it at a choked idle.
 if self.on then self.spin=math.min(1,self.spin+dt/SPIN_UP) else self.spin=math.max(0,self.spin-dt/TAIL) end
 if os.clock()-self.chainAt>1.1 then self.chain=0 end
 local wantDrive=self.on and not self.full and math.min(1,self.chain/DRIVE_RUN) or 0
 self.drive+=(wantDrive-self.drive)*math.min(1,dt*(wantDrive>self.drive and 3 or 1.2))
 local s=1-(1-self.spin)^2
 self.power=s*(self.full and .3 or .55+.45*self.drive)
 self.boost=math.max(0,self.boost-dt*2.2)
 self.bulge=math.max(0,self.bulge-dt*7)
 self.squash=math.max(0,self.squash-dt*6)
 self.strainV=math.max(0,self.strainV-dt*2.5)
 self:stepRumble(dt)
 local reduced=self.ctx.reduced~=nil and self.ctx.reduced()==true
 self:stepFov((self.on and not reduced and not self.full) and -FOV_PULL*self.power*(.4+.6*self.drive) or 0)
 local camera=workspace.CurrentCamera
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
    if self.ctx.audio then self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
    continue
   end
   local flat=local_ and self.flat or nil
   if not flat and proot then
    local f=proot.CFrame.LookVector
    flat=Vector3.new(f.X,0,f.Z)
    flat=flat.Magnitude>.05 and flat.Unit or Vector3.zAxis
   end
   if not proot or not flat then continue end
   self:draw(r,player,proot,flat,now,reduced,local_)
  end
 end
 for player,r in pairs(self.rigs) do
  if not player.Parent then
   r.model:Destroy();self.rigs[player]=nil
   if self.ctx.audio then self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
  end
 end
end

function Vac:draw(r: any,player: Player,root: BasePart,flat: Vector3,now: number,reduced: boolean,mine: boolean)
 local aim=tilted(flat)
 -- Held at the right hip, pointing along the aim; pops to size as it comes
 -- out. Each gulp recoils it back and twists it; a jammed piece shakes it;
 -- a full backpack makes it judder.
 local grip=root.CFrame:PointToWorldSpace(GRIP)
 local kick=(r.kick or 0);r.kick=math.max(0,kick-.16)
 local twist=(r.twist or 0);r.twist=twist*.8
 local strain=mine and self.strainV or 0
 local power=mine and self.power or .6
 local choke=mine and self.full
 local shake=Vector3.zero
 if strain>0 then shake=Vector3.new(0,math.sin(now*90)*.06,math.cos(now*77)*.06)*strain end
 if choke then shake+=Vector3.new(0,math.sin(now*23)*.03,0)*(math.sin(now*5)>.3 and 1 or 0) end
 local axis=CFrame.lookAt(grip,grip+aim)*CFrame.Angles(0,math.pi/2,0)*CFrame.new(Vector3.new(-.16*kick,0,0)+shake)*CFrame.Angles(twist*.12*kick,0,.08*kick)
 local w=r.weight
 local pop=(w<1 and (1-(1-w)^3)*(1+.15*math.sin(w*math.pi)) or 1)*TOOL
 -- A fine buzz that rises with power.
 local wobble=math.sin(now*(40+30*power))*(.012+.02*power)*w
 local turn=now*(4+10*power)
 for _,q in ipairs(r.parts) do
  q.part.CFrame=axis*CFrame.new(q.x*pop,wobble,0)*CFrame.Angles(q.part.Name=='Canister' and 0 or turn,0,0)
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
 r.glow.Color=(choke and CHOKE or MOUTH):Lerp(r.glowColor or MOUTH,choke and 0 or .35+.65*heat)
 r.glow.Transparency=w>.02 and .55-.5*math.max(heat,choke and .5 or 0) or 1
 if r.count then
  local run=mine and self.chain or 0
  local fresh=os.clock()-self.chainAt
  local c=r.count
  c.punch=math.max(0,(c.punch or 0)-.12)
  if choke and w>.5 then
   c.text.Text='FULL';c.text.TextTransparency=0;c.text.TextStrokeTransparency=.2
   c.text.TextColor3=CHOKE;c.scale.Scale=.85+.05*math.sin(now*8)
  elseif run>=3 and fresh<1.1 and w>.5 then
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
 -- The mouth: a dark hole, and a rim that flares as a piece goes in.
 local lip=FUNNEL[#FUNNEL].d*pop
 r.hole.Size=Vector3.new(.04,lip*.82,lip*.82)
 r.hole.CFrame=axis*CFrame.new((MOUTH_X-.03)*pop,wobble,0)
 r.hole.Transparency=w>.02 and 0 or 1
 local flash=reduced and 0 or math.min(1,bulge)
 r.flare.Size=Vector3.new(.05,lip*(1.02+.25*flash),lip*(1.02+.25*flash))
 r.flare.CFrame=axis*CFrame.new((MOUTH_X+.02)*pop,wobble,0)
 r.flare.Transparency=(w>.02 and flash>.02) and 1-.8*flash or 1
 self:drawCone(r,mouth,flat,aim,now,reduced,w,power,choke)
 -- The hum: one steady loop that spins up with the tool, climbs with power
 -- and with each gulp, chokes with a full backpack, and fades and drops in
 -- pitch as it spins down. The whine comes in with the drive.
 local audio=self.ctx.audio
 if audio then
  if w>.02 then
   local level=w*(mine and 1 or .55)*(.8+.25*self.boost*(mine and 1 or 0))
   local pitch=(.82+.26*power+.05*(mine and self.boost or 0)-.08*strain)*(.7+.3*w)
   if choke then pitch*=.92+.06*math.sin(now*9) end
   audio:setLoop(r.hum,'vac_loop',mouth,level,pitch)
   local drive=mine and self.drive or 0
   if drive>.05 and w>.5 then audio:setLoop(r.whine,'vac_turbo',mouth,w*drive,.9+.3*drive) else audio:stopLoop(r.whine) end
  else
   audio:stopLoop(r.hum);audio:stopLoop(r.whine)
  end
 end
end

-- The cone, drawn the way it catches: forward and flat, its floor never
-- below your feet. A rim at the end of the reach, four edge lines and air
-- streaks flowing straight in to the mouth,
-- faster the harder it pulls. Red and stuttering with a full backpack.
function Vac:drawCone(r: any,mouth: Vector3,flat: Vector3,aim: Vector3,now: number,reduced: boolean,w: number,power: number,choke: boolean?)
 local cone=r.cone
 if not cone then return end
 local show=not reduced and w>.02
 for _,b in ipairs(cone.rimBeams) do b.Enabled=show end
 for _,b in ipairs(cone.edges) do b.Enabled=show end
 if not show then
  for _,s in ipairs(cone.streaks) do s.part.Transparency=1 end
  return
 end
 local side=aim:Cross(Vector3.yAxis)
 side=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
 local upv=side:Cross(aim).Unit
 local len=Vac.RANGE
 local rh=len*math.tan(Vac.ANGLE)
 local rv=len*math.tan(VERT)
 local floor=(self.feet or mouth.Y-2.6)+.2
 local function rimPoint(a: number): Vector3
  local p=mouth+aim*len+side*math.cos(a)*rh+upv*math.sin(a)*rv
  if p.Y<floor then p=Vector3.new(p.X,floor,p.Z) end
  return p
 end
 local color=choke and CHOKE or AIR:Lerp(MOUTH,.35)
 -- The rim grows out from the mouth as it comes out.
 local grow=1-(1-math.min(1,w))^3
 local function at(p: Vector3): Vector3 return mouth:Lerp(p,grow) end
 cone.mouthAt.WorldCFrame=CFrame.new(mouth+aim*.2)
 for n,a in ipairs(cone.rimAt) do a.WorldPosition=at(rimPoint((n-1)/RIM*math.pi*2)) end
 local bright=.35+.45*power
 local rimT=NumberSequence.new(1-w*bright*(choke and (.6+.4*math.sin(now*12)) or 1))
 for _,b in ipairs(cone.rimBeams) do b.Transparency=rimT;b.Color=ColorSequence.new(color) end
 local edgeT=NumberSequence.new({NumberSequenceKeypoint.new(0,1-w*.25*bright),NumberSequenceKeypoint.new(1,1-w*.8*bright)})
 for _,b in ipairs(cone.edges) do b.Transparency=edgeT;b.Color=ColorSequence.new(color) end
 -- Streaks: each starts somewhere across the far part of the fan and runs
 -- straight in, accelerating, stretched along its run; faster with power,
 -- stuttering when choked.
 local rate=choke and .35 or (.45+1.1*power)
 local dt=math.clamp(now-(cone.t or now),0,.05);cone.t=now
 for _,s in ipairs(cone.streaks) do
  s.phase=((s.phase or s.o)+dt*rate*s.v)%1
  local u=s.phase
  local e=u*u
  local start=mouth:Lerp(rimPoint(s.a*math.pi*2),.45+.55*s.r)
  local pos=start:Lerp(mouth,e)
  local ahead=start:Lerp(mouth,math.min(1,e+.06+.1*power))
  local dir=ahead-pos
  local l=dir.Magnitude
  if l<.05 or (choke and math.sin(now*12+s.a*20)<0) then
   s.part.Transparency=1
  else
   s.part.Size=Vector3.new(.06+.03*power,.06+.03*power,math.clamp(l,.3,3.2))
   s.part.CFrame=CFrame.lookAt(pos+dir*.5,ahead)
   s.part.Color=color
   s.part.Transparency=1-w*(.25+.5*power)*math.sin(u*math.pi)
  end
 end
end

function Vac:destroy()
 if self.turned and self.turned.Parent then self.turned.AutoRotate=true end
 self:stepFov(0)
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,0)
  haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,0)
 end)
 if self.ctx.audio then
  for _,r in pairs(self.rigs) do self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
 end
 if self.folder then self.folder:Destroy() end
 self.rigs={}
end

return Vac
