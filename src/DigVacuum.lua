-- The rock vacuum (owner, Nov 23: "lets try the vacuum. make it a cone shaped
-- tool"). Take it out from the dig toolbar (CrewView; 1 / V, gamepad D-pad
-- left) and it runs until you put it away (owner, Nov 24: "no need to hold"):
--  * you hold a cone-shaped tool, its wide mouth forward, and turn to face
--    where the camera looks
--  * rings of air run down a cone in front of the mouth (RANGE studs long,
--    ANGLE either side) and specks of dust stream in with them; a hum spins up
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
local RINGS=6
local SPECKS=16
local STREAKS=6

function Vac.new(ctx: any)
 return setmetatable({ctx=ctx,rigs={},on=false,sent=false,sendAt=0,boost=0,spin=0,chain=0,chainAt=-10,bulge=0},Vac)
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
 local rings,specks={},{}
 for n=1,RINGS do
  local p=part(model,'Air',AIR,true);p.Transparency=1;rings[n]=p
 end
 for n=1,SPECKS do
  local p=part(model,'Speck',AIR);p.Size=Vector3.one*.16;p.Transparency=1
  specks[n]={part=p,a=n*2.399,f=.35+.6*((n*.618)%1),o=n/SPECKS}
 end
 -- Long thin streaks of wind along the cone's edge.
 local streaks={}
 for n=1,STREAKS do
  local p=part(model,'Streak',AIR);p.Material=Enum.Material.Neon;p.Transparency=1
  streaks[n]={part=p,a=n*(math.pi*2/STREAKS)+.4,o=(n*.37)%1}
 end
 -- A glowing band on the canister: the color of what went in last.
 local glow=part(model,'Glow',MOUTH,true);glow.Material=Enum.Material.Neon;glow.Size=Vector3.new(.5,.84,.84)
 r={model=model,parts=parts,rings=rings,specks=specks,streaks=streaks,glow=glow,glowColor=MOUTH,weight=0,shown=false}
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
function Vac:inCone(position: Vector3): boolean
 if not self.on or not self.mouth or not self.aim then return false end
 local apex=self.mouth-self.aim*1.5
 local v=position-apex
 local d=v.Magnitude
 if d>Vac.RANGE+1.5 then return false end
 if d<2.4 then return true end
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

-- A piece went in: the lip bulges, the tool kicks, the hum lifts, the
-- canister takes the rock's color and the run counts up.
function Vac:gulp(color: Color3?)
 local now=os.clock()
 self.boost=math.min(1,self.boost+.35)
 self.bulge=1
 if now-self.chainAt>.9 then self.chain=0 end
 self.chain+=1;self.chainAt=now
 local r=self.rigs[Players.LocalPlayer]
 if r then
  r.kick=1
  if color then r.glowColor=color;r.glowAt=now end
  if r.count then r.count.punch=1 end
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
  self.on=true;self.spin=0
  if self.ctx.audio then self.ctx.audio:play('ignite',nil,{level=.55,pitch=1.35}) end
 elseif not held and self.on then
  self.on=false
  if self.ctx.audio then self.ctx.audio:stopLoop(self) end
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
 if not self.on then self.chain=0 end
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
   if active and near then r.weight=math.min(1,r.weight+dt/.1) else r.weight=math.max(0,r.weight-dt/.12) end
   if r.weight<=0 and not active then
    r.model:Destroy();self.rigs[player]=nil
    if not local_ and self.ctx.audio then self.ctx.audio:stopLoop(r) end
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
 -- Held at the right hip, pointing along the aim; pops to size as it comes out.
 local grip=root.CFrame:PointToWorldSpace(Vector3.new(.75,-.15,-1.2))
 local kick=(r.kick or 0);r.kick=math.max(0,kick-.12)
 local axis=CFrame.lookAt(grip,grip+aim)*CFrame.Angles(0,math.pi/2,0)*CFrame.new(-.12*kick,0,0)
 local w=r.weight
 local pop=w<1 and (1-(1-w)^3)*(1+.15*math.sin(w*math.pi)) or 1
 local wobble=math.sin(now*55)*.025*w
 for _,q in ipairs(r.parts) do
  q.part.CFrame=axis*CFrame.new(q.x*pop,wobble,0)*CFrame.Angles(now*(q.part.Name=='Canister' and 0 or 6),0,0)
  q.part.Transparency=w>.02 and 0 or 1
 end
 -- The lip bulges with each gulp and settles back.
 local bulge=mine and self.bulge or 0
 local size=pop*1000+math.floor(bulge*40)
 if size~=r.size then
  r.size=size
  for n,q in ipairs(r.parts) do
   local s=FUNNEL[n]
   local b=q.mouth and 1+.22*bulge*(q.x+.3) or 1
   q.part.Size=Vector3.new(s.len,s.d*pop*b,s.d*pop*b)
  end
 end
 -- The canister band glows in the color of the last rock in, then cools.
 local age=os.clock()-(r.glowAt or -10)
 local heat=math.clamp(1-age/1.2,0,1)
 r.glow.CFrame=axis*CFrame.new(-1.15*pop,wobble,0)
 r.glow.Size=Vector3.new(.5,(.84+.08*heat)*pop,(.84+.08*heat)*pop)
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
   c.text.TextColor3=Color3.new(1,1,1):Lerp(TRIM,math.min(1,run/30))
   c.scale.Scale=(.8+math.min(.6,run*.015))*(1+.35*c.punch)
  else c.text.TextTransparency=1;c.text.TextStrokeTransparency=1 end
 end
 local mouth=axis:PointToWorldSpace(Vector3.new(MOUTH_X*pop,0,0))
 if mine then self.mouth=mouth end
 local right=aim:Cross(Vector3.yAxis)
 right=right.Magnitude>.01 and right.Unit or Vector3.xAxis
 local up=right:Cross(aim).Unit
 local spread=math.tan(Vac.ANGLE)
 -- Rings of air running down the cone into the mouth.
 local run=mine and math.min(1,self.chain/25) or 0
 local speed=1.8+1.6*(mine and self.boost or 0)+.8*run
 for n,ring in ipairs(r.rings) do
  if reduced or w<.05 then ring.Transparency=1;continue end
  local phase=(now*speed+n/RINGS)%1
  local along=Vac.RANGE*.8*(1-phase)^1.4+.3
  local d=(spread*along+1)*2
  ring.Size=Vector3.new(.06,d,d)
  ring.CFrame=CFrame.lookAt(mouth+aim*along,mouth+aim*along+aim)*CFrame.Angles(0,math.pi/2,0)
  ring.Transparency=1-(.22*math.sin(phase*math.pi))*w
 end
 -- Streaks of wind racing in along the cone's edge, spiralling.
 for _,s in ipairs(r.streaks) do
  if reduced or w<.05 then s.part.Transparency=1;continue end
  local phase=(now*speed*1.6+s.o)%1
  local along=Vac.RANGE*.85*(1-phase)^1.6+.6
  local a=s.a+phase*2.5
  local off=(right*math.cos(a)+up*math.sin(a))*(spread*along+.4)*.9
  local at=mouth+aim*along+off
  local len=1.2+3*(1-phase)
  s.part.Size=Vector3.new(.07,.07,len)
  s.part.CFrame=CFrame.lookAt(at,mouth)*CFrame.new(0,0,-len*.5)
  s.part.Transparency=1-.45*math.sin(phase*math.pi)*w
 end
 -- Specks of dust streaming in, curling a little as they go.
 for _,s in ipairs(r.specks) do
  if reduced or w<.05 then s.part.Transparency=1;continue end
  local phase=(now*speed*1.3+s.o)%1
  local along=Vac.RANGE*.75*(1-phase)^2
  local a=s.a+phase*4
  local off=(right*math.cos(a)+up*math.sin(a))*spread*along*s.f
  s.part.CFrame=CFrame.new(mouth+aim*along+off)*CFrame.Angles(phase*9,phase*7,0)
  s.part.Transparency=1-.75*math.sin(phase*math.pi)*w
 end
 -- The hum: spins up, and lifts while pieces go in.
 if self.ctx.audio and w>.5 then
  local key=mine and self or r
  self.ctx.audio:setLoop(key,'cutting_hum',mouth,(mine and .9+.3*run or .5)*w,.85+.3*(mine and self.spin or 1)+.25*(mine and self.boost or 0)+.2*run)
 elseif self.ctx.audio then self.ctx.audio:stopLoop(mine and self or r) end
end

function Vac:destroy()
 if self.turned and self.turned.Parent then self.turned.AutoRotate=true end
 if self.ctx.audio then
  self.ctx.audio:stopLoop(self)
  for _,r in pairs(self.rigs) do self.ctx.audio:stopLoop(r) end
 end
 if self.folder then self.folder:Destroy() end
 self.rigs={}
end

return Vac
