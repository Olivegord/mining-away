-- Crew ability buttons and their effects.
-- One big round button per drone type. Breaking rocks fills it from the
-- bottom; a full button bounces and sparkles until tapped (Q / F / G, or
-- gamepad X / Y / L1). Every player sees every crew's abilities in the world.
local Crew=require('./CrewAbilities')
local UIS=game:GetService('UserInputService')
local Players=game:GetService('Players')
local View={};View.__index=View
View.Abilities=Crew
local KEYS={{Enum.KeyCode.Q,Enum.KeyCode.ButtonX,'Q'},{Enum.KeyCode.F,Enum.KeyCode.ButtonY,'F'},{Enum.KeyCode.G,Enum.KeyCode.ButtonL1,'G'}}
local INK=Color3.fromRGB(16,18,32)
local WHITE=Color3.new(1,1,1)
local SIZE=84

local function corner(parent,radius)
 local c=Instance.new('UICorner');c.CornerRadius=radius or UDim.new(1,0);c.Parent=parent;return c
end
local function label(parent,text,size,color)
 local l=Instance.new('TextLabel');l.BackgroundTransparency=1;l.Text=text;l.Font=Enum.Font.GothamBlack
 l.TextColor3=color or WHITE;l.TextScaled=true;l.TextStrokeColor3=INK;l.TextStrokeTransparency=.35;l.Parent=parent
 local limit=Instance.new('UITextSizeConstraint');limit.MaxTextSize=size;limit.MinTextSize=8;limit.Parent=l
 return l
end
local function pulse(age,duration)
 if age<0 or age>duration then return 0 end
 return math.sin(age/duration*math.pi)*(1-age/duration)
end
local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end

-- True while the character stands on a square mining field.
function View.inField(world,position)
 local map=world and world:FindFirstChild('Map')
 local run=map and map:FindFirstChild('CrystalRun')
 if not run or not position then return false end
 for _,folder in ipairs(run:GetChildren()) do
  local part=folder:FindFirstChild('Field')
  if part and part:IsA('BasePart') and part:GetAttribute('WholeField') then
   local p=part.CFrame:PointToObjectSpace(position)
   if math.abs(p.X)<=part.Size.X*.5+3 and math.abs(p.Z)<=part.Size.Z*.5+3 and p.Y>-3 and p.Y<14 then return true end
  end
 end
 return false
end

-- The dig toolbar (owner, Nov 24: "it should be part of a toolbar system. so
-- you just press the button and its held, no need to hold. the plot selecter
-- is now part of this system too, where it is a sort of object you throw with
-- an arc, and then it places the plot"). Two slots while you are on the dig
-- field. Press one (tap, 1 / 2, V / E, gamepad D-pad left / down) to take that
-- tool out; press it again to put it away. One tool at a time.
--  * VACUUM: out means running (DigVacuum); nothing to hold down
--  * PLOT: you hold a marker stake. A dotted arc shows where it would land
--    and a faint square the plot it would stamp; aim with the mouse (the
--    camera on gamepad / touch), click / R2 / tap in the world to throw. It
--    flies the arc, sticks in the ground, and the plot is stamped round it
--    (server: DigPlot {point}). The marked plot is a solid outline the crew
--    digs out (MA_DigPlot 'x0,z0,x1,z1,serial'; size and ground height in
--    MA_DigPlotSize / MA_DigGround).
local PLOT_COLOR=Color3.fromRGB(255,226,160)
local VACUUM_COLOR=Color3.fromRGB(120,226,214)
local TOOLS={
 {id='vacuum',name='VACUUM',color=VACUUM_COLOR,keys={Enum.KeyCode.One,Enum.KeyCode.V,Enum.KeyCode.DPadLeft},hint='1'},
 {id='plot',name='PLOT',color=PLOT_COLOR,keys={Enum.KeyCode.Two,Enum.KeyCode.E,Enum.KeyCode.DPadDown},hint='2'},
}
local SLOT=72
local THROW_RANGE=46 -- studs (the server allows DigCube.PLOT.throw)
local THROW_MIN=8
local ARC_DOTS=18
local function plotStrips(folder,name)
 local strips={}
 for i=1,4 do
  local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=PLOT_COLOR;p.Transparency=1;p.Parent=folder
  strips[i]=p
 end
 return strips
end
local function placeStrips(strips,x0,z0,x1,z1,y,width,transparency)
 local cx,cz=(x0+x1)*.5,(z0+z1)*.5
 local w,d=x1-x0,z1-z0
 local spec={{cx,z0,w+width,width},{cx,z1,w+width,width},{x0,cz,width,d+width},{x1,cz,width,d+width}}
 for i,s in ipairs(spec) do
  strips[i].Size=Vector3.new(s[3],.2,s[4]);strips[i].CFrame=CFrame.new(s[1],y,s[2]);strips[i].Transparency=transparency
 end
end
local function fxPart(parent,name,color,shape)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color;p.Transparency=1
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- The marker stake: a post with a flag and a glowing tip. Owner, Nov 24:
-- "it should be overall larger" (STAKE times the first one).
local STAKE=1.8
local function stake(parent,trail)
 local post=fxPart(parent,'MarkerPost',Color3.fromRGB(120,92,70));post.Material=Enum.Material.Wood;post.Size=Vector3.new(.22,2.2,.22)*STAKE
 local flag=fxPart(parent,'MarkerFlag',PLOT_COLOR);flag.Material=Enum.Material.Fabric;flag.Size=Vector3.new(.06,.6,.9)*STAKE
 local tip=fxPart(parent,'MarkerTip',PLOT_COLOR,Enum.PartType.Ball);tip.Size=Vector3.one*.42*STAKE
 if trail then
  -- A ribbon of light behind it in flight.
  local a0=Instance.new('Attachment');a0.Position=Vector3.new(0,.35,0);a0.Parent=tip
  local a1=Instance.new('Attachment');a1.Position=Vector3.new(0,-.35,0);a1.Parent=tip
  local t=Instance.new('Trail');t.Attachment0=a0;t.Attachment1=a1;t.Lifetime=.3;t.LightEmission=.5
  t.Color=ColorSequence.new(PLOT_COLOR);t.FaceCamera=true
  t.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,1)})
  t.Parent=tip
 end
 return {post=post,flag=flag,tip=tip}
end
-- Pose a stake: `frame` is its foot, pointing up its UpVector. `squash`
-- (-1 to 1) makes the post short and fat (or long and thin) for a moment.
local function poseStake(s,frame,transparency,wave,squash)
 local q=squash or 0
 local size=Vector3.new(.22*(1+.5*q),2.2*(1-.25*q),.22*(1+.5*q))*STAKE
 if s.post.Size~=size then s.post.Size=size end
 local h=1.1*STAKE*(1-.25*q)
 s.post.CFrame=frame*CFrame.new(0,h,0)
 s.flag.CFrame=frame*CFrame.new(0,h*1.68,.48*STAKE)*CFrame.Angles(0,math.sin(wave or 0)*.3,0)
 s.tip.CFrame=frame*CFrame.new(0,h*2.05,0)
 s.post.Transparency=transparency;s.flag.Transparency=transparency;s.tip.Transparency=transparency
end
function View:buildTools()
 local refs=self.refs
 local bar=Instance.new('Frame');bar.Name='DigToolbar';bar.BackgroundTransparency=1;bar.Visible=false
 bar.AnchorPoint=Vector2.new(.5,1);bar.Size=UDim2.fromOffset(#TOOLS*(SLOT+10)-10,SLOT+8);bar.Parent=refs.gui
 local slots={}
 for i,tool in ipairs(TOOLS) do
  local holder=Instance.new('Frame');holder.Name='Slot_'..tool.id;holder.BackgroundTransparency=1
  holder.Size=UDim2.fromOffset(SLOT,SLOT);holder.Position=UDim2.fromOffset((i-1)*(SLOT+10),0);holder.Parent=bar
  local ring=Instance.new('TextButton');ring.Name='Button';ring.Text='';ring.AutoButtonColor=false
  ring.Size=UDim2.fromOffset(SLOT,SLOT);ring.BackgroundColor3=INK;ring.BackgroundTransparency=.15;ring.Parent=holder;corner(ring,UDim.new(0,16))
  local scale=Instance.new('UIScale');scale.Parent=ring
  local stroke=Instance.new('UIStroke');stroke.Thickness=2;stroke.Color=tool.color;stroke.Transparency=.35;stroke.Parent=ring
  if tool.id=='vacuum' then
   -- A little funnel: a wide mouth over a narrow neck.
   local mouth=Instance.new('Frame');mouth.AnchorPoint=Vector2.new(.5,.5);mouth.Position=UDim2.fromScale(.5,.26)
   mouth.Size=UDim2.fromOffset(28,6);mouth.BackgroundColor3=tool.color;mouth.BorderSizePixel=0;mouth.Parent=ring;corner(mouth,UDim.new(0,3))
   local neck=Instance.new('Frame');neck.AnchorPoint=Vector2.new(.5,.5);neck.Position=UDim2.fromScale(.5,.4)
   neck.Size=UDim2.fromOffset(11,11);neck.BackgroundColor3=tool.color;neck.BorderSizePixel=0;neck.Rotation=45;neck.Parent=ring
  else
   -- A little stake with a flag.
   local post=Instance.new('Frame');post.AnchorPoint=Vector2.new(.5,.5);post.Position=UDim2.fromScale(.44,.36)
   post.Size=UDim2.fromOffset(4,28);post.BackgroundColor3=Color3.fromRGB(200,170,140);post.BorderSizePixel=0;post.Parent=ring
   local flag=Instance.new('Frame');flag.AnchorPoint=Vector2.new(0,.5);flag.Position=UDim2.fromScale(.47,.26)
   flag.Size=UDim2.fromOffset(15,11);flag.BackgroundColor3=tool.color;flag.BorderSizePixel=0;flag.Parent=ring
  end
  local name=label(ring,tool.name,13);name.Name='Name';name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.fromScale(.5,.76);name.Size=UDim2.fromScale(.9,.3)
  local key=label(ring,tool.hint,12,Color3.fromRGB(200,205,235));key.Name='Key';key.AnchorPoint=Vector2.new(0,0);key.Position=UDim2.fromOffset(6,3);key.Size=UDim2.fromOffset(14,14)
  ring.Activated:Connect(function() self:equip(tool.id) end)
  slots[tool.id]={holder=holder,ring=ring,scale=scale,stroke=stroke,name=name,key=key,tool=tool}
 end
 local folder=Instance.new('Folder');folder.Name='DigPlot';folder.Parent=refs.localFX or workspace
 local dots={}
 for n=1,ARC_DOTS do
  local d=fxPart(folder,'ArcDot',PLOT_COLOR,Enum.PartType.Ball);d.Size=Vector3.one*.3;dots[n]=d
 end
 local landing=fxPart(folder,'ArcLanding',PLOT_COLOR,Enum.PartType.Cylinder);landing.Size=Vector3.new(.08,2.4,2.4)
 self.bar=bar;self.slots=slots
 self.plot={folder=folder,ghost=plotStrips(folder,'PlotGhost'),mark=plotStrips(folder,'PlotEdge'),dots=dots,landing=landing,
  held=stake(folder),throws={},name=slots.plot.name}
end
-- Take a tool out, or put it away (pressing the one in your hand).
function View:equip(id)
 if not self.bar or not self.bar.Visible then return end
 if os.clock()<(self.equipAt or -10)+.12 then return end
 self.equipAt=os.clock()
 local was=self.tool
 self.tool=(was~=id) and id or nil
 self.refs.audio:play('click',nil,{level=.7,pitch=self.tool and 1.25 or .8})
end
-- True while the vacuum is out (Client hands this to DigVacuum).
function View:vacuumHeld(): boolean
 return self.tool=='vacuum' and self.bar~=nil and self.bar.Visible
end
-- The javelin throw (owner, Nov 24: "it should be sorta like a javelin. you
-- hold down and the arc gets longer, and when you let go it launches in the
-- direction of the camera"). With the flag out you strafe (you face where
-- the camera faces, so you can walk one way and throw another); press and
-- hold (mouse, touch, R2) to draw it back: the arc stretches from THROW_MIN
-- to THROW_RANGE over CHARGE_TIME; let go to throw it along the camera.
local CHARGE_TIME=1.1
-- How far a throw at `power` (0 to 1) goes, along the camera's heading.
function View:throwTarget(root,power,ground)
 local camera=workspace.CurrentCamera
 local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<1e-3 then flat=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
 flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
 local e=1-(1-math.clamp(power,0,1))^2
 local at=root.Position+flat*(THROW_MIN+(THROW_RANGE-THROW_MIN)*e)
 local y=ground
 if workspace.Raycast and RaycastParams then
  -- The ground where it will land (down into a pit, up onto a rim).
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={self.refs.player.Character,self.refs.localFX,self.plot.folder}
  local r=workspace:Raycast(Vector3.new(at.X,root.Position.Y+30,at.Z),Vector3.new(0,-120,0),params)
  if r then y=r.Position.Y end
 end
 return Vector3.new(at.X,y,at.Z)
end
-- The throw's arc from your hand to `to` (u from 0 to 1).
local function arcAt(from,to,u)
 local h=2.5+(to-from).Magnitude*.22
 return from:Lerp(to,u)+Vector3.yAxis*h*4*u*(1-u)
end
local function handOf(root)
 return root.CFrame:PointToWorldSpace(Vector3.new(1.1,1.4,-.2))
end
-- Charge strength now (0 to 1), or nil when not drawing back.
function View:power()
 if not self.charging then return nil end
 return math.clamp((os.clock()-self.charging)/CHARGE_TIME,0,1)
end
-- Mouse / touch / R2 down in the world: start drawing back. True if used.
function View:press()
 if self.tool~='plot' or not self.bar or not self.bar.Visible or not self.root then return false end
 if not self.charging and os.clock()>=(self.plot.firedAt or 0)+.4 then
  self.charging=os.clock()
  self.refs.audio:play('flag_charge',nil,{level=.8})
 end
 return true
end
-- Let go: throw it (whatever the charge). True if a throw was drawn back.
function View:release()
 local power=self:power()
 if not power then return false end
 self.charging=nil
 self:throwPlot(power)
 return true
end
-- A world tap / click while the flag is out belongs to the throw (Client
-- asks first so it does not also command drones).
function View:click()
 return (self.tool=='plot' and self.bar~=nil and self.bar.Visible) or os.clock()<(self.plot and self.plot.firedAt or -10)+.3
end
function View:throwPlot(power)
 local plot=self.plot
 local root=self.root
 if not plot or not root or self.tool~='plot' then return end
 local ground=self.ground or (root.Position.Y-3)
 local to=self:throwTarget(root,power,ground)
 local from=handOf(root)
 plot.firedAt=os.clock()
 local dist=(to-from).Magnitude
 table.insert(plot.throws,{from=from,to=to,at=os.clock(),T=.42+dist*.0095,stake=stake(plot.folder,true),root=root,power=power})
 self.tool=nil
 self.refs.audio:play('flag_throw',from,{level=.7+.3*power,pitch=1.1-.15*power})
end
-- Owner, Nov 24: "make it slow the movement speed when holding items". A
-- tool in hand takes TOOL_SLOW studs/s off your walk speed while it is out
-- (added on top of whatever else changes the speed, and given back exactly).
local TOOL_SLOW={vacuum=6,plot=3}
function View:stepToolSlow()
 local character=self.refs.player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if self.slowHumanoid and self.slowHumanoid~=humanoid then self.slow=nil;self.slowHumanoid=nil end
 local want=self.tool and TOOL_SLOW[self.tool] or 0
 local have=self.slow or 0
 if humanoid and want~=have then
  humanoid.WalkSpeed=math.max(0,humanoid.WalkSpeed-want+have)
  self.slow=want>0 and want or nil;self.slowHumanoid=want>0 and humanoid or nil
 end
end
function View:stepPlot(now,root)
 local plot=self.plot
 if not plot then return end
 local player=self.refs.player
 local digging=player:GetAttribute('MA_Digging')==true
 local size=tonumber(player:GetAttribute('MA_DigPlotSize'))
 local ground=tonumber(player:GetAttribute('MA_DigGround'))
 local raw=player:GetAttribute('MA_DigPlot')
 local x0,z0,x1,z1,serial
 if type(raw)=='string' then
  local a,b,c,d,e=string.match(raw,'^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%d+)$')
  x0,z0,x1,z1,serial=tonumber(a),tonumber(b),tonumber(c),tonumber(d),tonumber(e)
 end
 local show=digging and size~=nil and root~=nil and not self.refs.hidden()
 self.root=root;self.ground=ground
 self.bar.Visible=show
 if not show then self.tool=nil end
 self:stepToolSlow()
 local clock=os.clock()
 if show then
  local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
  self.bar.Position=UDim2.new(.5,0,1,touch and -20 or -14)
  for id,s in pairs(self.slots) do
   local out=self.tool==id
   s.key.Visible=not touch
   s.ring.BackgroundColor3=out and s.tool.color:Lerp(INK,.45) or INK
   s.stroke.Thickness=out and 4 or 2;s.stroke.Transparency=out and 0 or .35
   local pop=pulse(clock-(self.equipAt or -10),.22)
   s.scale.Scale=(out and 1.08 or 1)+(out and .12*pop or 0)
  end
  if self.tool=='vacuum' then self.slots.vacuum.scale.Scale=1.08+.025*math.sin(now*30) end
  -- While a plot is dug its slot shows how far along it is and what the
  -- haul is worth so far (paid once, when the plot is finished).
  local progress=tonumber(player:GetAttribute('MA_DigPlotProgress'))
  local haul=tonumber(player:GetAttribute('MA_DigHaul'))
  if x0 and progress then
   plot.name.Text=string.format('%d%%%s',progress,(haul and haul>0) and string.format(' $%d',haul) or '')
  else plot.name.Text='PLOT' end
 end
 local y=(ground or (root and root.Position.Y-3) or 0)+.14
 -- The marked plot: once the flag has settled the server stamps it, and the
 -- square appears (owner, Nov 24: "with the old beam and particles to
 -- signify it is placed with a little bit of screenshake"): its outline
 -- snaps out from the flag while walls of light rise off all four edges
 -- (the square selector's old reveal) with sparkles along them, and fade.
 if x0 and serial then
  if serial~=plot.serial then
   if plot.serial~=nil or #plot.throws>0 then self:revealPlot(x0,z0,x1,z1,y,now) end
   plot.serial=serial;plot.stampedAt=clock
  end
  local age=clock-(plot.stampedAt or -10)
  local grow=age<.32 and 1-(1-age/.32)^3 or 1
  local cx,cz=(x0+x1)*.5,(z0+z1)*.5
  local hx,hz=(x1-x0)*.5*grow,(z1-z0)*.5*grow
  local flash=pulse(age,.7)
  placeStrips(plot.mark,cx-hx,cz-hz,cx+hx,cz+hz,y,.7+.9*flash,.12)
 else
  plot.serial=nil
  for _,p in ipairs(plot.mark) do p.Transparency=1 end
 end
 self:stepReveal(clock)
 -- Holding the flag: you face where the camera faces (strafe), the flag is
 -- held up like a javelin and drawn back as you charge, and a dotted arc,
 -- a landing ring and the square it would stamp stretch out with it.
 local aiming=show and self.tool=='plot' and root~=nil
 local character=root and root.Parent
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if aiming and humanoid then
  local camera=workspace.CurrentCamera
  local look=camera and camera.CFrame.LookVector
  local flat=look and Vector3.new(look.X,0,look.Z)
  if flat and flat.Magnitude>1e-3 then
   if humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
   root.CFrame=CFrame.lookAt(root.Position,root.Position+flat.Unit)
  end
 elseif self.turned then
  if self.turned.Parent and self.tool~='vacuum' then self.turned.AutoRotate=true end
  self.turned=nil
 end
 if not aiming then self.charging=nil end
 if aiming and size then
  local power=self:power() or 0
  local to=self:throwTarget(root,power,ground or root.Position.Y-3)
  local from=handOf(root)
  local charging=self.charging~=nil
  for n,d in ipairs(plot.dots) do
   local u=((n-1)+(now*2.2)%1)/ARC_DOTS
   d.CFrame=CFrame.new(arcAt(from,to,u))
   d.Size=Vector3.one*(.22+.16*u)
   d.Transparency=(charging and .1 or .45)+.5*u*u
  end
  plot.landing.CFrame=CFrame.new(to+Vector3.yAxis*.12)*CFrame.Angles(0,0,math.pi/2)
  local beat=1+.12*math.sin(now*6)
  plot.landing.Size=Vector3.new(.08,2.4*beat,2.4*beat);plot.landing.Transparency=charging and .25 or .5
  local cx,cz=math.floor(to.X/2+.5)*2,math.floor(to.Z/2+.5)*2
  local half=size*.5
  placeStrips(plot.ghost,cx-half,cz-half,cx+half,cz+half,to.Y+.14,.35,(charging and .45 or .65)+.08*math.sin(now*3))
  -- In hand: held up over the shoulder, point forward, drawn back and
  -- trembling a little as the charge fills.
  local fwd=Vector3.new(to.X-from.X,0,to.Z-from.Z)
  fwd=fwd.Magnitude>1e-3 and fwd.Unit or Vector3.zAxis
  local e=1-(1-power)^2
  local shake=power>=1 and Vector3.new(math.sin(now*47),math.sin(now*53),0)*.03 or Vector3.zero
  local grip=from-fwd*(1.3*e)+Vector3.yAxis*(.3*e)+shake
  -- The post lies along the throw, tipped up 20-35 degrees.
  local tilt=math.rad(20+15*e)
  local along=(fwd*math.cos(tilt)+Vector3.yAxis*math.sin(tilt)).Unit
  local frame=CFrame.lookAt(grip,grip+along)*CFrame.Angles(-math.pi/2,0,0)
  poseStake(plot.held,frame*CFrame.new(0,-1.1*STAKE,0),0,now*5)
 else
  for _,d in ipairs(plot.dots) do d.Transparency=1 end
  plot.landing.Transparency=1
  for _,p in ipairs(plot.ghost) do p.Transparency=1 end
  poseStake(plot.held,CFrame.new(0,-500,0),1)
 end
 self:stepThrows(now,clock,size)
end
-- Owner, Nov 24: "make the flag much more satisfying when it lands ... stick
-- in the ground with an elastic wiggle, with some rock and dust particles.
-- after the flag lands, there is a beat for it to settle". In flight it
-- flies point first like a javelin; it sticks in at the angle it came in,
-- squashes, then springs back and forth (a damped wobble) while dirt, dust
-- and rock chips fly out; SETTLE seconds later the dust has dropped, the
-- plot is asked for (server stamps it; the square appears, revealPlot) and
-- the flag stays planted a while, then sinks away.
local SETTLE=.5
local CHIP_COLOR=Color3.fromRGB(128,112,98)
function View:landBurst(t)
 local folder=self.plot.folder
 t.chips={}
 if self.refs.reduced and self.refs.reduced() then return end
 local puff=fxPart(folder,'MarkerPuff',PLOT_COLOR);puff.Size=Vector3.one*.2;puff.CFrame=CFrame.new(t.to)
 local dirt=Instance.new('ParticleEmitter');dirt.Rate=0;dirt.Speed=NumberRange.new(9,18);dirt.SpreadAngle=Vector2.new(50,50)
 dirt.Lifetime=NumberRange.new(.35,.7);dirt.Acceleration=Vector3.new(0,-50,0);dirt.Drag=2
 dirt.Color=ColorSequence.new(Color3.fromRGB(150,120,92),Color3.fromRGB(110,92,78))
 dirt.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)})
 dirt.EmissionDirection=Enum.NormalId.Top;dirt.Parent=puff
 local dust=Instance.new('ParticleEmitter');dust.Rate=0;dust.Speed=NumberRange.new(2,5);dust.SpreadAngle=Vector2.new(80,80)
 dust.Texture='rbxasset://textures/particles/smoke_main.dds';dust.Lifetime=NumberRange.new(.8,1.3);dust.Drag=3
 dust.Color=ColorSequence.new(Color3.fromRGB(214,200,182));dust.LightInfluence=1
 dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.2),NumberSequenceKeypoint.new(1,3.6)})
 dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,1)})
 dust.EmissionDirection=Enum.NormalId.Top;dust.Parent=puff
 if dirt.Emit then dirt:Emit(26);dust:Emit(10) end
 t.puff=puff
 -- Rock chips: little wedges flung out, tumbling, falling back.
 for n=1,9 do
  local chip=Instance.new('WedgePart');chip.Name='MarkerChip';chip.Anchored=true;chip.CanCollide=false;chip.CanQuery=false;chip.CanTouch=false
  chip.CastShadow=false;chip.Material=Enum.Material.Slate;chip.Color=CHIP_COLOR:Lerp(Color3.new(1,1,1),math.random()*.25)
  chip.Size=Vector3.new(.25+math.random()*.35,.2+math.random()*.3,.25+math.random()*.35);chip.Parent=folder
  local a=n/9*math.pi*2+math.random()*.5
  table.insert(t.chips,{part=chip,pos=t.to+Vector3.yAxis*.3,vel=Vector3.new(math.cos(a)*(5+math.random()*6),9+math.random()*8,math.sin(a)*(5+math.random()*6)),
   rot=CFrame.Angles(math.random()*6,math.random()*6,math.random()*6),spin=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*16})
 end
end
function View:stepThrows(now,clock,size)
 local plot=self.plot
 for i=#plot.throws,1,-1 do
  local t=plot.throws[i]
  local age=clock-t.at
  local u=age/t.T
  local dt=math.clamp(clock-(t.step or clock),0,.05);t.step=clock
  if u<1 then
   -- Point first along the arc, the flag flapping.
   local pos=arcAt(t.from,t.to,u)
   local ahead=arcAt(t.from,t.to,math.min(1,u+.02))
   local dir=ahead-pos
   t.dir=dir.Magnitude>1e-3 and dir.Unit or (t.dir or Vector3.zAxis)
   local frame=CFrame.lookAt(pos,pos+t.dir)*CFrame.Angles(-math.pi/2,0,0)
   poseStake(t.stake,frame*CFrame.new(0,-1.1*STAKE,0),0,now*16,-.15)
  else
   local after=age-t.T
   if not t.landed then
    t.landed=true
    self.refs.audio:play('flag_land',t.to,{level=.8+.2*(t.power or 0)})
    if self.refs.presentation then self.refs.presentation:cameraBeat('Pop',t.to,workspace:GetServerTimeNow(),.4) end
    self:landBurst(t)
    -- Stuck in at the angle it came in (half of it, so it reads upright).
    local inDir=t.dir or Vector3.new(0,-1,0)
    local up=(-inDir):Lerp(Vector3.yAxis,.55).Unit
    t.lean=up
    local side=Vector3.yAxis:Cross(up)
    t.wobAxis=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
   end
   if not t.asked and after>=SETTLE then
    t.asked=true
    self.refs.audio:play('flag_settle',t.to,{level=.8})
    self.refs.command:FireServer('DigPlot',{point=t.to})
   end
   -- Elastic: a hard squash, then a damped spring back and forth.
   local wob=math.exp(-after*4.2)*math.sin(after*24)*.55
   local squash=math.exp(-after*9)*math.cos(after*30)*.9
   local stay=after>4.5 and (after-4.5)/.6 or 0
   local base=CFrame.lookAt(t.to,t.to+t.lean)*CFrame.Angles(-math.pi/2,0,0)
   local frame=CFrame.fromAxisAngle(t.wobAxis,wob)*base.Rotation+(t.to-t.lean*(.9+2.6*stay))
   poseStake(t.stake,frame,stay>.6 and (stay-.6)/.4 or 0,now*6*math.exp(-after),math.clamp(squash,-.6,1))
   -- Rock chips fly and fall, then fade.
   for _,c in ipairs(t.chips or {}) do
    c.vel+=Vector3.new(0,-55,0)*dt
    c.pos+=c.vel*dt
    if c.pos.Y<t.to.Y and c.vel.Y<0 then c.pos=Vector3.new(c.pos.X,t.to.Y,c.pos.Z);c.vel=Vector3.new(c.vel.X*.4,-c.vel.Y*.25,c.vel.Z*.4) end
    c.rot=c.rot*CFrame.Angles(c.spin.X*dt,c.spin.Y*dt,c.spin.Z*dt)
    c.part.CFrame=CFrame.new(c.pos)*c.rot
    c.part.Transparency=math.clamp((after-.9)/.4,0,1)
   end
   if stay>=1 then
    for _,p in pairs(t.stake) do p:Destroy() end
    for _,c in ipairs(t.chips or {}) do c.part:Destroy() end
    if t.puff then t.puff:Destroy() end
    table.remove(plot.throws,i)
   end
  end
 end
end
-- The square appears: walls of light rise off the four edges and fade, with
-- sparkles along them, a soft low thud and a small screen shake.
local WALL_RISE,WALL_FADE,WALL_HEIGHT=.35,.9,4.5
function View:revealPlot(x0,z0,x1,z1,y,now)
 local plot=self.plot
 local cx,cz=(x0+x1)*.5,(z0+z1)*.5
 self.refs.audio:play('plot_reveal',Vector3.new(cx,y,cz),{level=1})
 if self.refs.presentation then self.refs.presentation:cameraBeat('Split',Vector3.new(cx,y,cz),workspace:GetServerTimeNow(),.6) end
 if plot.reveal then for _,w in ipairs(plot.reveal.walls) do w:Destroy() end end
 local walls={}
 if not (self.refs.reduced and self.refs.reduced()) then
  local spec={{cx,z0,x1-x0,.25},{cx,z1,x1-x0,.25},{x0,cz,.25,z1-z0},{x1,cz,.25,z1-z0}}
  for n,sp in ipairs(spec) do
   local w=fxPart(plot.folder,'PlotWall',PLOT_COLOR);w.Material=Enum.Material.Neon
   w.Size=Vector3.new(sp[3],.1,sp[4]);w.CFrame=CFrame.new(sp[1],y,sp[2])
   local g=Instance.new('ParticleEmitter');g.Texture='rbxasset://textures/particles/sparkles_main.dds';g.Rate=0
   g.Lifetime=NumberRange.new(.6,1.2);g.Speed=NumberRange.new(2,6);g.SpreadAngle=Vector2.new(25,25);g.Drag=2
   g.Acceleration=Vector3.new(0,3,0);g.LightEmission=.6;g.Color=ColorSequence.new(PLOT_COLOR,Color3.new(1,1,1))
   g.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)})
   g.EmissionDirection=Enum.NormalId.Top;g.Shape=Enum.ParticleEmitterShape.Box;g.Parent=w
   if g.Emit then g:Emit(30) end
   walls[n]={part=w,x=sp[1],z=sp[2],sx=sp[3],sz=sp[4]}
  end
 end
 plot.reveal={at=os.clock(),walls=walls,y=y}
end
function View:stepReveal(clock)
 local r=self.plot.reveal
 if not r then return end
 local age=clock-r.at
 if age>WALL_RISE+WALL_FADE then
  for _,w in ipairs(r.walls) do w.part:Destroy() end
  self.plot.reveal=nil
  return
 end
 local rise=math.min(1,age/WALL_RISE)
 local h=WALL_HEIGHT*(1-(1-rise)^3)
 local fade=math.clamp((age-WALL_RISE*.6)/WALL_FADE,0,1)
 for _,w in ipairs(r.walls) do
  w.part.Size=Vector3.new(w.sx,math.max(.1,h),w.sz)
  w.part.CFrame=CFrame.new(w.x,r.y+h*.5,w.z)
  -- (Faint: a recorded Play showed near-solid walls blanking the view.)
  w.part.Transparency=.72+.28*fade
 end
end

function View.new(refs)
 local self=setmetatable({refs=refs,buttons={},list={},effects={},shocks={},banners={},beams={}},View)
 local dock=Instance.new('Frame');dock.Name='CrewAbilities';dock.BackgroundTransparency=1
 dock.AnchorPoint=Vector2.new(1,1);dock.Size=UDim2.fromOffset(3*(SIZE+12),SIZE+30)
 dock.Parent=refs.gui
 local row=Instance.new('UIListLayout');row.FillDirection=Enum.FillDirection.Horizontal
 row.HorizontalAlignment=Enum.HorizontalAlignment.Right;row.VerticalAlignment=Enum.VerticalAlignment.Bottom
 row.Padding=UDim.new(0,12);row.SortOrder=Enum.SortOrder.LayoutOrder;row.Parent=dock
 self.dock=dock
 self:buildTools()
 self.input=UIS.InputBegan:Connect(function(input,processed)
  if processed then return end
  for i,keys in ipairs(KEYS) do
   if input.KeyCode==keys[1] or input.KeyCode==keys[2] then self:fire(i) end
  end
  for _,tool in ipairs(TOOLS) do
   for _,key in ipairs(tool.keys) do
    if input.KeyCode==key then self:equip(tool.id) end
   end
  end
  -- Gamepad: hold R2 to draw the flag back, let go to throw.
  if input.KeyCode==Enum.KeyCode.ButtonR2 then self:press() end
 end)
 if UIS.InputEnded then
  self.inputUp=UIS.InputEnded:Connect(function(input)
   if input.KeyCode==Enum.KeyCode.ButtonR2 then self:release() end
  end)
 end
 local net=game:GetService('ReplicatedStorage'):WaitForChild('MiningAway')
 local event=net:WaitForChild('CrewFX',10)
 if event then self.fxConnection=event.OnClientEvent:Connect(function(record) self:onFX(record) end) end
 return self
end

function View:button(i)
 local b=self.buttons[i]
 if b then return b end
 local holder=Instance.new('Frame');holder.Name='Ability'..i;holder.BackgroundTransparency=1
 holder.Size=UDim2.fromOffset(SIZE,SIZE+26);holder.LayoutOrder=i;holder.Parent=self.dock
 local ring=Instance.new('TextButton');ring.Name='Button';ring.Text='';ring.AutoButtonColor=false
 ring.Size=UDim2.fromOffset(SIZE,SIZE);ring.BackgroundColor3=INK;ring.BackgroundTransparency=.15
 ring.ClipsDescendants=false;ring.Parent=holder;corner(ring)
 local scale=Instance.new('UIScale');scale.Parent=ring
 local stroke=Instance.new('UIStroke');stroke.Thickness=3;stroke.Color=WHITE;stroke.Transparency=.4;stroke.Parent=ring
 -- The fill is a full circle; a gradient hides everything above the level,
 -- so it stays round (Roblox does not clip children to rounded corners).
 local fill=Instance.new('Frame');fill.Name='Fill';fill.BorderSizePixel=0;fill.Size=UDim2.fromScale(1,1)
 fill.BackgroundTransparency=0;fill.Parent=ring;corner(fill)
 local wave=Instance.new('UIGradient');wave.Rotation=-90;wave.Parent=fill
 local name=label(ring,'',17);name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.fromScale(.5,.5);name.Size=UDim2.fromScale(.86,.4)
 name.TextWrapped=true;name.ZIndex=3
 local key=label(holder,'',15,Color3.fromRGB(230,232,255));key.Size=UDim2.new(1,0,0,20);key.Position=UDim2.new(0,0,1,-20)
 ring.Activated:Connect(function() self:fire(i) end)
 b={holder=holder,ring=ring,scale=scale,stroke=stroke,fill=fill,wave=wave,name=name,key=key,readyAt=nil,shown=0}
 self.buttons[i]=b
 return b
end

function View:fire(i)
 local entry=self.list[i]
 local profile=self.refs.profile()
 if not entry or not profile or not self.visible then return end
 local b=self.buttons[i]
 if entry.charge<entry.need then
  if b then b.denyAt=os.clock() end
  self.refs.audio:play('click',nil,{level=.5,pitch=.7})
  return
 end
 if b then b.firedAt=os.clock() end
 self.refs.command:FireServer('CrewAbility',{role=entry.role,runId=profile.run.id})
end

-- Big centered payoff word for the player who fired it.
function View:banner(text,color)
 local card=label(self.refs.gui,text,72,color);card.AnchorPoint=Vector2.new(.5,.5)
 card.Position=UDim2.fromScale(.5,.24);card.Size=UDim2.new(.8,0,0,84);card.TextStrokeTransparency=.05
 local scale=Instance.new('UIScale');scale.Parent=card
 table.insert(self.banners,{gui=card,scale=scale,start=os.clock()})
end

function View:onFX(record)
 if type(record)~='table' then return end
 local mine=record.owner==self.refs.player.UserId
 local color=typeof(record.color)=='Color3' and record.color or WHITE
 if mine then self:banner(string.upper(tostring(record.name or 'Ability'))..'!',color) end
 if record.kind=='Barrage' and type(record.shots)=='table' then
  if mine then self.refs.audio:play('charge',nil,{level=.8,pitch=1.4}) end
  for _,shot in ipairs(record.shots) do
   if type(shot)=='table' and typeof(shot.position)=='Vector3' and type(shot.at)=='number' then
    table.insert(self.beams,{drone=tostring(shot.drone),position=shot.position,at=shot.at,color=color,mine=mine,start=workspace:GetServerTimeNow()})
   end
  end
 elseif record.kind=='Shockwave' and typeof(record.position)=='Vector3' then
  self:shockwave(record.position,color,tonumber(record.radius) or 12,tonumber(record.impact) or .42,mine)
 end
end

local function beamPart(folder,name,color)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color;p.Shape=Enum.PartType.Cylinder;p.Parent=folder
 return p
end
local function stretch(part,from,to,width)
 local d=(to-from).Magnitude
 part.Size=Vector3.new(math.max(.05,d),width,width)
 part.CFrame=CFrame.lookAt((from+to)/2,to)*CFrame.Angles(0,math.pi/2,0)
end
-- Barrage: each drone glows while it charges, then fires one thick beam.
function View:stepBeams(serverNow)
 for i=#self.beams,1,-1 do
  local b=self.beams[i]
  local view=self.refs.localFX:FindFirstChild('View_'..b.drone)
  local hull=view and (view.PrimaryPart or view:FindFirstChildWhichIsA('BasePart',true))
  local from=hull and hull.Position or b.position+Vector3.new(0,18,0)
  local left=b.at-serverNow
  if left>0 then
   -- Charging: a bright orb grows under the drone and a thin aim line appears.
   b.orb=b.orb or beamPart(self.refs.localFX,'CrewCharge',WHITE:Lerp(b.color,.4))
   b.orb.Shape=Enum.PartType.Ball
   local t=1-math.clamp(left/.7,0,1)
   local d=.4+t*1.6
   b.orb.Size=Vector3.new(d,d,d);b.orb.CFrame=CFrame.new(from-Vector3.yAxis*1.4);b.orb.Transparency=.3-.25*t
   b.aim=b.aim or beamPart(self.refs.localFX,'CrewAim',b.color)
   stretch(b.aim,from,b.position,.08+t*.12);b.aim.Transparency=.7-.4*t
  else
   if not b.fired then
    b.fired=true
    if b.orb then b.orb:Destroy();b.orb=nil end
    if b.aim then b.aim:Destroy();b.aim=nil end
    b.beam=beamPart(self.refs.localFX,'CrewBeam',WHITE:Lerp(b.color,.25))
    b.glow=beamPart(self.refs.localFX,'CrewBeamGlow',b.color);b.glow.Transparency=.55
    RoleVisuals.ImpactParticles(b.position+Vector3.yAxis*1.2,b.color,1.6,'CrystalBreak')
    self.refs.audio:play('prism_fire',b.position,{level=b.mine and .9 or .5})
    if self.refs.presentation then self.refs.presentation:cameraBeat('Split',b.position,os.clock(),b.mine and 1 or .4) end
   end
   local age=-left
   local t=math.clamp(age/.32,0,1)
   stretch(b.beam,from,b.position,1.1*(1-t)+.05)
   stretch(b.glow,from,b.position,2.6*(1-t)+.1)
   b.beam.Transparency=t;b.glow.Transparency=.55+.45*t
   if t>=1 then b.beam:Destroy();b.glow:Destroy();table.remove(self.beams,i) end
  end
 end
end

-- A glowing ring sweeps in, then everything inside it bursts.
function View:shockwave(position,color,radius,impact,mine)
 local folder=self.refs.localFX
 local ring=Instance.new('Part');ring.Name='CrewShockwave';ring.Anchored=true;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false
 ring.Shape=Enum.PartType.Cylinder;ring.Material=Enum.Material.Neon;ring.Color=color;ring.CastShadow=false
 ring.Size=Vector3.new(.25,radius*2,radius*2);ring.CFrame=CFrame.new(position+Vector3.yAxis*.4)*CFrame.Angles(0,0,math.pi/2)
 ring.Transparency=.55;ring.Parent=folder
 local core=ring:Clone();core.Name='CrewShockCore';core.Size=Vector3.new(.3,1,1);core.Transparency=.1;core.Color=WHITE:Lerp(color,.4);core.Parent=folder
 local attachment=Instance.new('Attachment');attachment.Parent=core
 local sparks=Instance.new('ParticleEmitter');sparks.Name='Gather';sparks.Color=ColorSequence.new(WHITE,color)
 sparks.LightEmission=.8;sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)})
 sparks.Lifetime=NumberRange.new(.3,.45);sparks.Speed=NumberRange.new(-radius*2.2,-radius*1.6);sparks.SpreadAngle=Vector2.new(180,10)
 sparks.Rate=0;sparks.Shape=Enum.ParticleEmitterShape.Sphere;sparks.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
 sparks.Parent=attachment
 if not self.refs.reduced() then sparks:Emit(mine and 36 or 18) end
 table.insert(self.shocks,{ring=ring,core=core,position=position,color=color,radius=radius,impact=impact,start=os.clock(),mine=mine})
 self.refs.audio:play('geode_windup',position,{level=mine and .9 or .5,pitch=1.25})
end

function View:stepShocks(now)
 for i=#self.shocks,1,-1 do
  local s=self.shocks[i]
  local age=now-s.start
  if age<s.impact then
   local t=ease(age/s.impact)
   local d=s.radius*2*(1-t*.92)
   s.ring.Size=Vector3.new(.25,d,d);s.ring.Transparency=.55-.35*t
   local c=1+t*2.2;s.core.Size=Vector3.new(.3,c,c)
  elseif not s.burst then
   s.burst=true
   s.ring.Size=Vector3.new(.25,1,1)
   local scale=1.4+s.radius*.09
   RoleVisuals.ImpactParticles(s.position+Vector3.yAxis*.8,s.color,scale,'CrystalBreak')
   self.refs.audio:play('geode_break',s.position,{level=s.mine and 1 or .55})
   self.refs.audio:play('prism_blast',s.position,{level=s.mine and .55 or .3})
   if self.refs.presentation then self.refs.presentation:cameraBeat('HeavySplit',s.position,os.clock(),s.mine and 1 or .5) end
  else
   local t=math.clamp((age-s.impact)/.55,0,1)
   local d=2+s.radius*2.6*ease(t)
   s.ring.Size=Vector3.new(.2,d,d);s.ring.Transparency=.25+.75*t
   s.core.Transparency=.1+.9*math.clamp(t*2,0,1)
   if t>=1 then s.ring:Destroy();s.core:Destroy();table.remove(self.shocks,i) end
  end
 end
end

function View:update(now)
 now=now or os.clock()
 local serverNow=workspace:GetServerTimeNow()
 local player=self.refs.player
 local raw=player:GetAttribute('MA_Crew')
 if raw~=self.raw then
  self.raw=raw
  local ok,decoded=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
  self.list=ok and type(decoded)=='table' and decoded or {}
 end
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 -- Not in the dig field (owner, Nov 23: "FAR too cluttered"): one button there, MARK PLOT.
 self.visible=#self.list>0 and root~=nil and View.inField(self.refs.world,root.Position) and not self.refs.hidden()
 self.dock.Visible=self.visible
 -- Leave room for the touch jump button on phones.
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 self.dock.Position=touch and UDim2.new(1,-150,1,-18) or UDim2.new(1,-20,1,-20)
 for i=1,math.max(#self.list,#self.buttons) do
  local entry=self.list[i]
  local b=entry and self:button(i) or self.buttons[i]
  if b then
   b.holder.Visible=entry~=nil
   if entry then
    local color=Color3.fromRGB(table.unpack(entry.color or {255,255,255}))
    local ratio=math.clamp((entry.charge or 0)/math.max(1,entry.need or 1),0,1)
    local active=false
    b.shown+=(ratio-b.shown)*.2
    b.fill.BackgroundColor3=color
    -- Rotation -90 runs bottom (0) to top (1): opaque up to the level.
    local level=math.clamp(b.shown,0,1)
    if level<=.001 then b.wave.Transparency=NumberSequence.new(1)
    elseif level>=.999 then b.wave.Transparency=NumberSequence.new(.05)
    else b.wave.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(level,.05),
     NumberSequenceKeypoint.new(math.min(.999,level+.001),1),NumberSequenceKeypoint.new(1,1)}) end
    b.name.Text=entry.name or ''
    local ready=ratio>=1 and not active
    if ready and not b.readyAt then b.readyAt=now;self.refs.audio:play('sale_credit',nil,{level=.7,pitch=1.5}) end
    if not ready then b.readyAt=nil end
    local bounce=ready and (.06*math.sin((now-b.readyAt)*7)+.12*pulse(now-b.readyAt,.35)) or 0
    local deny=b.denyAt and -.08*pulse(now-b.denyAt,.25) or 0
    local fired=b.firedAt and .25*pulse(now-b.firedAt,.3) or 0
    b.scale.Scale=1+bounce+deny+fired
    b.stroke.Color=ready and WHITE or color;b.stroke.Thickness=ready and 4+2*math.sin(now*9) or 3
    b.stroke.Transparency=ready and 0 or .45
    b.ring.BackgroundColor3=INK:Lerp(color,ready and .25 or .05)
    local keys=KEYS[i]
    b.key.Text=touch and '' or (ready and ('Press '..keys[3]) or keys[3])
    b.key.TextColor3=ready and WHITE or Color3.fromRGB(170,175,205)
   end
  end
 end
 for i=#self.banners,1,-1 do
  local banner=self.banners[i]
  local age=now-banner.start
  banner.scale.Scale=.6+.5*ease(age/.18)-.1*ease((age-.18)/.3)
  local fade=math.clamp((age-1.1)/.35,0,1)
  banner.gui.TextTransparency=fade;banner.gui.TextStrokeTransparency=.05+.95*fade
  banner.gui.Visible=not self.refs.hidden()
  if age>1.5 then banner.gui:Destroy();table.remove(self.banners,i) end
 end
 self:stepShocks(now)
 self:stepBeams(serverNow)
 self:stepPlot(now,root)
end

function View:blocks(point)
 local bar=self.bar
 if bar and bar.Visible then
  local p,s=bar.AbsolutePosition,bar.AbsoluteSize
  if point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y then return true end
 end
 if not self.dock.Visible then return false end
 local p,s=self.dock.AbsolutePosition,self.dock.AbsoluteSize
 return point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y
end

function View:destroy()
 if self.input then self.input:Disconnect() end

 if self.fxConnection then self.fxConnection:Disconnect() end
 self.tool=nil;self:stepToolSlow()
 if self.inputUp then self.inputUp:Disconnect() end
 if self.bar then self.bar:Destroy() end
 if self.plot then self.plot.folder:Destroy() end
 self.dock:Destroy()
end
return View
