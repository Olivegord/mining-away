-- The automation drones, drawn (owner, Nov 26: "overall it should be a fun
-- well oiled machine to watch"). Client only (bundled as
-- Presentation.Helpers); the server's Helpers module decides everything and
-- publishes each drone as a Configuration in ReplicatedStorage.MiningAway.
-- Helpers. Drones stay plain grey cubes (Nov 26 identity); what they do is
-- carried by their ropes (Rope, the gem tether's rope):
--  * Vacuum drone: a mini vacuum dangling on the ore cord (the gem tether's
--    rope). It drops onto a pile while it sips (each piece flies into its
--    nozzle, DigCubeView V.HOSES, and it swells a little), then the drone
--    comes beside you, the mini vacuum shudders and a packed cube of facets
--    falls out. Walk over it: it flies into your backpack (one square).
--  * Seller drone: a grappling hook fired into your backpack; the cell is
--    yanked out and reeled up, swings under the drone on its rope all the way
--    to the counter, is lowered in and let go: a pop, a ding and "+$N".
--  * Charger drone: a cable shot onto a sleeping drone, with pulses of charge
--    running down it until the sleeper wakes, then reeled back in.
--  * Backpack: every player wears one (drawn here). Its back is a grid of
--    the bag's twenty squares that light up as the bag fills (only a picture:
--    the HUD has the numbers), and its top holds the light drone.
--  * Light drone: part of the backpack (owner, Nov 26: "it comes out leaving
--    a small half circle hole in the top of the backpack when its dark, then
--    flickers on"). By day it sits in its socket on top of the pack; as it
--    gets dark it rises out, leaving the dark hole, flickers on with a beep
--    and follows above and to the side; at day it drops back into the hole.
--    Drawn for every player; it needs nothing from the server.
--  * Lamp drones: every lamp post around the hub holds the same light drone
--    in the same kind of socket (owner, Nov 26), rising and flickering on at
--    dusk one post after another (stepLamps).
local Players=game:GetService('Players')
local Rope=require('./Rope')
local HV={}
HV.__index=HV

local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
local HOSE=Color3.fromRGB(96,98,110)
local ROPE=Color3.fromRGB(214,190,140)
local CABLE=Color3.fromRGB(52,50,58)
local SPARK=Color3.fromRGB(176,236,255)
local WARM=Color3.fromRGB(255,214,158)
local SIZE={Vacuum=1.7,Seller=1.45,Charger=1.45}
local PACK=Color3.fromRGB(150,146,142)
local UNLIT=Color3.fromRGB(64,61,64)
local HOLE=Color3.fromRGB(22,20,24)
local BAG_COLS,BAG_ROWS=4,5
-- Server timings (Helpers.SELL / CHARGE), for the hook, reel and plug flights.
local HOOK,REEL,DROP=.34,.6,.55
local PLUG,UNPLUG=.42,.5
local CELL_HANG=3.2

local function part(parent: Instance,name: string,size: Vector3,color: Color3,shape: Enum.PartType?): BasePart
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.CastShadow=true
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- A player's backpack: the back of the torso (GemTether handOf).
local function backOf(player: Player?): Vector3?
 local character=player and player.Character
 if not character then return nil end
 local torso=character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso')
 -- (The back face of the worn pack: stepLights.)
 if torso and torso:IsA('BasePart') then return torso.CFrame:PointToWorldSpace(Vector3.new(0,.3,torso.Size.Z*.5+.72)) end
 local root=character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root.Position or nil
end
local function rootOf(player: Player): BasePart?
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end
local function ease(u: number): number u=math.clamp(u,0,1);return u*u*(3-2*u) end

function HV.new(ctx: any)
 local self=setmetatable({ctx=ctx,views={},lights={},beads={},texts={},cubes={},scanAt=0,me=Players.LocalPlayer},HV)
 local fx=Instance.new('Folder');fx.Name='HelperDrones';fx.Parent=ctx.parent or workspace
 self.fx=fx
 -- The pieces of a pile fly to a vacuum drone's nozzle (DigCubeView).
 if ctx.dig then
  ctx.hoses=ctx.dig.HOSES
  ctx.dig.onHose=function(key,color,at) self:onHose(key,color,at) end
 end
 return self
end
function HV:reduced(): boolean return self.ctx.reduced~=nil and self.ctx.reduced()==true end
function HV:play(name: string,at: Vector3?,opts: any)
 if self.ctx.audio then self.ctx.audio:play(name,at,opts) end
end
function HV:mine(v: any): boolean return self.me~=nil and v.owner==self.me.UserId end

------------------------------------------------------------------ views
function HV:scan()
 local folder=self.ctx.net and self.ctx.net:FindFirstChild('Helpers')
 local seen={}
 if folder then
  for _,conf in ipairs(folder:GetChildren()) do
   if conf:IsA('Configuration') then
    seen[conf]=true
    if not self.views[conf] then self.views[conf]=self:build(conf) end
   end
  end
 end
 for conf,v in pairs(self.views) do
  if not seen[conf] then self:drop(v);self.views[conf]=nil end
 end
end
function HV:build(conf: Configuration): any
 local kind=conf:GetAttribute('Kind') or 'Vacuum'
 local size=SIZE[kind] or 1.5
 local model=Instance.new('Model');model.Name='Helper_'..conf.Name;model.Parent=self.fx
 local body=part(model,'Body',Vector3.one*size,GREY)
 local v={conf=conf,kind=kind,key=conf.Name,owner=conf:GetAttribute('Owner'),model=model,body=body,size=size,
  yaw=0,lean=Vector3.zero,serial=conf:GetAttribute('Serial') or 0,sales=conf:GetAttribute('Sales') or 0,state='Follow',tipFree=true}
 if kind=='Vacuum' then
  -- The ore cord (the tether's rope) and a mini vacuum on its end: a grey
  -- canister and a dark nozzle pointing down.
  v.rope=Rope.new(model,{nodes=9,width=.11,color=ROPE,name='Cord',damp=.93})
  v.tool=part(model,'MiniVacuum',Vector3.new(.72,.52,.52),GREY,Enum.PartType.Cylinder)
  v.nozzle=part(model,'Nozzle',Vector3.new(.3,.3,.3),SOOT,Enum.PartType.Cylinder)
  v.band=part(model,'Band',Vector3.new(.1,.56,.56),HOSE,Enum.PartType.Cylinder)
  v.free=2.2
 elseif kind=='Seller' then
  v.rope=Rope.new(model,{nodes=10,width=.11,color=ROPE,name='Grapple'})
  v.tool=part(model,'Hook',Vector3.new(.34,.34,.52),SOOT)
  v.cell=part(model,'Cell',Vector3.one*1.05,GREY)
  v.cell.Transparency=1;v.cell.CastShadow=false
  v.free=1.3
 else
  v.rope=Rope.new(model,{nodes=10,width=.16,color=CABLE,name='Cable',damp=.94})
  v.tool=part(model,'Plug',Vector3.new(.42,.42,.42),SOOT)
  local glow=Instance.new('PointLight');glow.Color=SPARK;glow.Range=7;glow.Brightness=0;glow.Shadows=false;glow.Parent=v.tool
  v.glow=glow
  v.free=1.6
 end
 return v
end
function HV:drop(v: any)
 if v.rope then v.rope:destroy() end
 local hoses=self.ctx.hoses
 if hoses then hoses[v.key]=nil end
 v.model:Destroy()
end

------------------------------------------------------------------ motion
-- Where the server has it now (its last snapshot carried forward a little),
-- reached by a soft spring so 10 Hz snapshots never read as steps.
function HV:move(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local pos=conf:GetAttribute('Pos')
 if typeof(pos)~='Vector3' then return end
 local vel=conf:GetAttribute('Vel');vel=typeof(vel)=='Vector3' and vel or Vector3.zero
 local at=conf:GetAttribute('At') or serverNow
 local target=pos+vel*math.clamp(serverNow-at,0,.25)
 if not v.pos or (target-v.pos).Magnitude>40 then v.pos=target;v.vel=vel end
 local w,z=8,.9
 local acc=(target-v.pos)*w*w-(v.vel-vel)*2*z*w
 v.vel+=acc*dt
 v.pos+=v.vel*dt
 local flat=Vector3.new(v.vel.X,0,v.vel.Z)
 if flat.Magnitude>1.2 then
  local want=math.atan2(-flat.X,-flat.Z)
  v.yaw+=math.atan2(math.sin(want-v.yaw),math.cos(want-v.yaw))*math.min(1,dt*5)
 end
 -- It leans into where it is going (a little bank), and bobs.
 local lean=Vector3.yAxis:Cross(flat)*.028
 if lean.Magnitude>.32 then lean=lean.Unit*.32 end
 v.lean=v.lean:Lerp(lean,math.min(1,dt*6))
 local t=os.clock()
 local cf=CFrame.new(v.pos+Vector3.yAxis*math.sin(t*2.1+#v.key)*.08)
 if v.lean.Magnitude>1e-3 then cf*=CFrame.fromAxisAngle(v.lean.Unit,v.lean.Magnitude) end
 v.body.CFrame=cf*CFrame.Angles(0,v.yaw,0)*CFrame.Angles(math.sin(t*1.7+v.size)*.04,0,math.sin(t*1.3)*.05)
end
-- The rope's top: under the cube.
function HV:anchor(v: any): Vector3
 return v.body.Position-Vector3.yAxis*(v.size*.5)
end
-- Rope with its end held at `tip` (or free with the given length), and the
-- tool at its end, turned along it.
function HV:hang(v: any,tip: Vector3?,length: number?,dt: number)
 local top=self:anchor(v)
 if not v.ropeReset then v.ropeReset=true;v.rope:reset(top) end
 local end_=v.rope:step(top,tip,length or v.free,dt)
 local dir=v.rope:tipDir()
 local look=math.abs(dir.Y)>.99 and Vector3.new(0,0,-1) or Vector3.yAxis
 local cf=CFrame.lookAt(end_,end_+dir,look)
 if v.kind=='Vacuum' then
  -- (+X of the canister points down the cord, away from the drone.)
  local swell=1+.18*(v.gulp or 0)+(v.packSwell or 0)
  local body=cf*CFrame.Angles(0,math.pi/2,0)*CFrame.new(.36,0,0)*(v.shake or CFrame.identity)
  v.tool.Size=Vector3.new(.72,.52*swell,.52*swell)
  v.tool.CFrame=body
  v.band.CFrame=body*CFrame.new(-.12,0,0)
  v.nozzle.CFrame=body*CFrame.new(.48,0,0)
  v.mouth=body:PointToWorldSpace(Vector3.new(.66,0,0))
 else v.tool.CFrame=cf end
 return end_
end

------------------------------------------------------------------ beads
-- A lump running along a rope: t from `from` to `to` (0 the drone, 1 the
-- end) in `time` seconds.
function HV:bead(v: any,color: Color3,from: number,to: number,time: number,size: number?,neon: boolean?,done: (() -> ())?)
 if self:reduced() and not done then return end
 local b=part(self.fx,'Bead',Vector3.one*(size or .42),color,Enum.PartType.Ball)
 b.CastShadow=false
 if neon then b.Material=Enum.Material.Neon end
 table.insert(self.beads,{part=b,v=v,from=from,to=to,at=os.clock(),time=time,done=done})
end
function HV:stepBeads()
 local now=os.clock()
 for i=#self.beads,1,-1 do
  local b=self.beads[i]
  local u=(now-b.at)/b.time
  if u>=1 or not b.v.model.Parent then
   b.part:Destroy();table.remove(self.beads,i)
   if b.done and b.v.model.Parent then b.done() end
  else
   local t=b.from+(b.to-b.from)*u
   b.part.Position=b.v.rope:at(t)
  end
 end
end
-- A piece of a pile went in at a vacuum drone's nozzle: a lump up the hose.
function HV:onHose(key: string,color: Color3,at: Vector3)
 for _,v in pairs(self.views) do
  if v.key==key then
   local now=os.clock()
   if now>=(v.gulpAt or 0) then
    v.gulpAt=now+.09
    local mine=self:mine(v)
    self:play('rubble_in',at,{pitch=1.35+math.random()*.1,level=mine and .45 or .2})
   end
   v.gulp=1
   return
  end
 end
end

------------------------------------------------------------------ kinds
function HV:stepVacuum(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local tip,length=nil,nil
 local hoses=self.ctx.hoses
 v.gulp=math.max(0,(v.gulp or 0)-dt*5)
 v.shake=nil;v.packSwell=0
 if state=='Suck' then
  local pile=conf:FindFirstChild('Pile')
  local at=pile and pile.Value and pile.Value:IsA('BasePart') and pile.Value.Position or conf:GetAttribute('Target')
  if typeof(at)=='Vector3' then
   local floor=pile and pile.Value and pile.Value:GetAttribute('FloorY')
   local goal=Vector3.new(at.X,(type(floor)=='number' and floor or at.Y)+1.3,at.Z)
   -- The mini vacuum snuffles about over the pile.
   local t=os.clock()
   goal+=Vector3.new(math.sin(t*2.3)*.5,math.sin(t*5.1)*.15,math.cos(t*1.9)*.5)
   v.tipGoal=v.tipGoal and v.tipGoal:Lerp(goal,math.min(1,dt*9)) or v.rope:tip():Lerp(goal,.2)
   tip=v.tipGoal;length=(tip-self:anchor(v)).Magnitude*1.1
  end
 elseif state=='Pack' then
  -- Lowered a little, it shudders harder and harder as it packs the cube.
  local u=math.clamp(phase/.95,0,1)
  length=v.free+.5*ease(u/.3)
  if not self:reduced() then
   local k=.04+.16*u*u
   local t=os.clock()*40
   v.shake=CFrame.Angles(math.sin(t)*k,math.sin(t*1.3)*k,math.cos(t*.9)*k)
  end
  v.packSwell=.12*u
 end
 if not tip then v.tipGoal=nil end
 self:hang(v,tip,length,dt)
 local mouth=v.mouth or v.rope:tip()
 if hoses then
  if state=='Suck' then hoses[v.key]={mouth=mouth};v.hoseUntil=os.clock()+1.5
  elseif v.hoseUntil and os.clock()<v.hoseUntil then hoses[v.key]={mouth=mouth}
  else hoses[v.key]=nil end
 end
 if state~=v.lastState then
  if state=='Pack' then
   self:play('rubble_in',mouth,{level=self:mine(v) and .45 or .15,pitch=.7})
  end
  v.lastState=state
 end
end

------------------------------------------------------------------ cubes
-- Packed cubes (Helpers): a pop when one drops; when its owner picks it up
-- it flies into their backpack and shrinks into it.
function HV:stepCubes(now: number)
 local folder=workspace:FindFirstChild('PackedCubes')
 if not folder then return end
 local seen={}
 for _,model in ipairs(folder:GetChildren()) do
  if not model:IsA('Model') or not model.PrimaryPart then continue end
  seen[model]=true
  local c=self.cubes[model]
  if not c then
   c={model=model,owner=model:GetAttribute('Owner')}
   self.cubes[model]=c
   local mine=self.me~=nil and c.owner==self.me.UserId
   self:play('gem_pop',model.PrimaryPart.Position,{level=mine and .7 or .25,pitch=1.05})
  end
  local taken=model:GetAttribute('TakenAt')
  if taken and not c.flyAt then
   c.flyAt=now;c.from=model:GetPivot();c.scale=model:GetScale()
   local owner=Players:GetPlayerByUserId(c.owner or 0)
   c.player=owner
   self:play('rubble_in',c.from.Position,{level=owner==self.me and .9 or .3,pitch=.8})
  end
  if c.flyAt then
   local u=math.clamp((now-c.flyAt)/.38,0,1)
   local back=backOf(c.player) or c.from.Position
   local e=u*u*(3-2*u)
   local at=c.from.Position:Lerp(back,e)+Vector3.yAxis*math.sin(u*math.pi)*1.6
   local spin=CFrame.Angles(u*4,u*6,0)
   pcall(function()
    model:ScaleTo(math.max(.05,c.scale*(1-.85*e)))
    model:PivotTo(CFrame.new(at)*c.from.Rotation*spin)
   end)
   if u>=1 and not c.landed then
    c.landed=true
    for _,d in ipairs(model:GetDescendants()) do if d:IsA('BasePart') then d.Transparency=1 end end
    self:play('gravel_clink',back,{level=c.player==self.me and .8 or .25,pitch=.9})
    local l=c.player and self.lights[c.player]
    if l then l.cubeAt=now end
   end
  end
 end
 for model in pairs(self.cubes) do if not seen[model] then self.cubes[model]=nil end end
end

function HV:stepSeller(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local owner=Players:GetPlayerByUserId(v.owner)
 local mine=self:mine(v)
 local top=self:anchor(v)
 local cell=v.cell
 local hasCell=(conf:GetAttribute('Cell') or 0)>0
 if state=='Hook' then
  -- The hook flies at your backpack on a little arc, paying the rope out.
  local back=backOf(owner)
  if back then
   local u=math.clamp(phase/HOOK,0,1)
   local d=(back-top).Magnitude
   local tip=top:Lerp(back,ease(u))+Vector3.yAxis*math.sin(u*math.pi)*math.min(2.5,d*.2)
   self:hang(v,tip,math.max(.5,(tip-top).Magnitude*1.08),dt)
   if u>=1 and not v.bit then
    v.bit=true
    self:play('jav_stick',back,{level=mine and .6 or .25,pitch=1.75})
    self:play('flag_swish',top,{level=mine and .5 or .2,pitch=1.6})
   end
  else self:hang(v,nil,v.free,dt) end
  cell.Transparency=1
 elseif state=='Reel' or state=='Carry' or state=='Drop' then
  if not v.cellPos then
   -- Yanked out of the bag: it pops out of your backpack.
   local back=backOf(owner) or top-Vector3.yAxis*4
   v.cellPos=back;v.cellVel=(top-back).Unit*6+Vector3.yAxis*10;v.cellRot=CFrame.identity;v.cellLen=(top-back).Magnitude
   v.cellBorn=os.clock()
   cell.Color=conf:GetAttribute('CellColor') or GREY
   self:play('gem_land',back,{level=mine and .8 or .3,pitch=1.15})
   if mine then self:play('rubble_in',back,{level=.9,pitch=.85}) end
  end
  local want=CELL_HANG
  if state=='Reel' then
   want=math.max(CELL_HANG,(v.cellLen or CELL_HANG)-(v.cellLen or CELL_HANG)*ease(phase/REEL))
  elseif state=='Drop' then
   local station=conf:GetAttribute('Station')
   if typeof(station)=='Vector3' then want=CELL_HANG+math.max(0,(top.Y-station.Y)-CELL_HANG-.8)*ease(phase/DROP) end
  end
  v.cellLen=state=='Reel' and v.cellLen or want
  -- The cell is a weight on an elastic rope (the towed gem's rope): it
  -- swings, lags behind on turns and settles under the drone.
  local p,vel=v.cellPos,v.cellVel+Vector3.yAxis*-60*dt
  p+=vel*dt
  local d=p-top
  local m=d.Magnitude
  if m>want and m>1e-3 then
   local out=d/m
   local limit=want*1.35
   if m>limit then p=top+out*limit;m=limit end
   vel-=out*(m-want)*70*dt
   local away=vel:Dot(out)
   if away>0 then vel-=out*away*math.min(1,dt*6) end
  end
  vel*=math.exp(-dt*.8)
  v.cellPos,v.cellVel=p,vel
  local flatV=Vector3.new(vel.X,0,vel.Z)
  if flatV.Magnitude>.3 then v.cellRot=CFrame.fromAxisAngle(Vector3.yAxis:Cross(flatV.Unit),flatV.Magnitude*dt*.35)*v.cellRot end
  local grow=math.clamp((os.clock()-(v.cellBorn or 0))/.18,0,1)
  cell.Size=Vector3.one*1.05*(.4+.6*ease(grow))
  cell.CFrame=CFrame.new(p)*v.cellRot
  cell.Transparency=0;cell.CastShadow=true
  self:hang(v,p+Vector3.yAxis*.5,want,dt)
 else
  -- Dangling hook; a cell let go at the counter falls in and pops.
  if v.cellPos and not hasCell then self:letGo(v,serverNow) end
  self:hang(v,nil,v.free,dt)
  if not v.falling then cell.Transparency=1 end
 end
 if state~='Hook' then v.bit=nil end
 if state~='Reel' and state~='Carry' and state~='Drop' and not v.falling then v.cellPos=nil end
 self:stepFall(v)
 -- A sale: "+$N" over the counter.
 local sales=conf:GetAttribute('Sales') or 0
 if sales~=v.sales then
  local more=sales>v.sales
  v.sales=sales
  if more then
   local station=conf:GetAttribute('Station')
   local cash=conf:GetAttribute('SaleCash') or 0
   if typeof(station)=='Vector3' then self:saleText(station,cash,mine) end
  end
 end
end
-- The cell drops into the counter: a short fall, shrinking, then a pop.
function HV:letGo(v: any,serverNow: number)
 local station=v.conf:GetAttribute('Station')
 v.falling={from=v.cellPos,to=typeof(station)=='Vector3' and station or v.cellPos-Vector3.yAxis*3,at=os.clock(),rot=v.cellRot}
 v.cellPos=nil
end
function HV:stepFall(v: any)
 local f=v.falling
 if not f then return end
 local u=(os.clock()-f.at)/.3
 if u>=1 then
  v.falling=nil;v.cell.Transparency=1
  self:play('gem_pop',f.to,{level=self:mine(v) and .8 or .3,pitch=1.2})
  return
 end
 v.cell.Transparency=0
 v.cell.Size=Vector3.one*1.05*(1-.75*u*u)
 v.cell.CFrame=CFrame.new(f.from:Lerp(f.to,u*u))*f.rot*CFrame.Angles(u*3,u*2,0)
end
function HV:saleText(at: Vector3,cash: number,mine: boolean)
 self:play('sale_gem',at,{level=mine and .9 or .3,pitch=1.2+math.random()*.1})
 if not mine and (workspace.CurrentCamera.CFrame.Position-at).Magnitude>120 then return end
 local anchor=part(self.fx,'SaleAt',Vector3.one*.2,GREY);anchor.Transparency=1;anchor.Position=at+Vector3.yAxis*2.5
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(120,44);gui.AlwaysOnTop=true;gui.LightInfluence=0
 gui.MaxDistance=180;gui.Adornee=anchor;gui.Parent=anchor
 local chip=Instance.new('Frame');chip.BorderSizePixel=0;chip.AnchorPoint=Vector2.new(.5,.5);chip.Position=UDim2.fromScale(.5,.5)
 chip.Size=UDim2.fromOffset(0,40);chip.BackgroundColor3=Color3.fromRGB(255,206,96);chip.ClipsDescendants=true;chip.Parent=gui
 local mesh=self.ctx.mesh and self.ctx.mesh(chip,'gold')
 local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1);label.ZIndex=5
 label.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold);label.TextSize=22
 label.TextColor3=Color3.fromRGB(78,52,40);label.Text='+$'..tostring(cash);label.Parent=chip
 local width=24+#label.Text*12
 game:GetService('TweenService'):Create(chip,TweenInfo.new(.45,Enum.EasingStyle.Exponential),{Size=UDim2.fromOffset(width,40)}):Play()
 table.insert(self.texts,{anchor=anchor,gui=gui,chip=chip,label=label,mesh=mesh,at=os.clock(),from=anchor.Position})
end
function HV:stepTexts()
 local now=os.clock()
 for i=#self.texts,1,-1 do
  local t=self.texts[i]
  local u=(now-t.at)/1.6
  if u>=1 then t.anchor:Destroy();table.remove(self.texts,i)
  else
   t.anchor.Position=t.from+Vector3.yAxis*(2.2*(1-(1-u)^3))
   local fade=math.clamp((u-.7)/.3,0,1)
   t.chip.BackgroundTransparency=fade;t.label.TextTransparency=fade
   if t.mesh then t.mesh.ImageTransparency=fade end
  end
 end
end

function HV:stepCharger(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local hulls=self.ctx.hulls
 local hull=hulls and hulls[conf:GetAttribute('Sleeper') or '']
 local mine=self:mine(v)
 local top=self:anchor(v)
 local plugAt=hull and hull.Parent and (hull.Position+Vector3.yAxis*1.15) or nil
 if not plugAt then
  local at=conf:GetAttribute('Target')
  if typeof(at)=='Vector3' then plugAt=at+Vector3.yAxis*2.2 end
 end
 v.glow.Brightness=0
 if (state=='Plug' or state=='Charge') and plugAt then
  local u=state=='Plug' and math.clamp(phase/PLUG,0,1) or 1
  local d=(plugAt-top).Magnitude
  local tip=top:Lerp(plugAt,ease(u))+Vector3.yAxis*math.sin(u*math.pi)*math.min(2,d*.25)
  local length=state=='Charge' and d*1.18 or math.max(.5,(tip-top).Magnitude*1.06)
  self:hang(v,tip,length,dt)
  if state=='Charge' then
   if not v.plugged then
    v.plugged=true
    self:play('jav_stick',plugAt,{level=mine and .5 or .2,pitch=1.9})
    if self.ctx.audio and self.ctx.audio.beeps then self.ctx.audio:beeps(top,{{1.5,0},{2,.09}},.66,mine and .6 or .25) end
   end
   -- Charge runs down the cable in pulses, faster as the sleeper fills.
   local charge=conf:GetAttribute('Charge') or 0
   local now=os.clock()
   if now>=(v.pulseAt or 0) then
    v.pulseAt=now+.26-.1*charge
    self:bead(v,SPARK,0,1,.28,.24,true)
   end
   v.glow.Brightness=.8+1.2*(.5+.5*math.sin(now*14))
  end
 elseif state=='Unplug' then
  local u=math.clamp(phase/UNPLUG,0,1)
  local from=v.lastPlug or top
  local tip=from:Lerp(top-Vector3.yAxis*v.free,ease(u))
  self:hang(v,tip,math.max(v.free,(tip-top).Magnitude*1.05),dt)
  if v.plugged then
   v.plugged=nil
   self:play('flag_swish',from,{level=mine and .45 or .2,pitch=1.8})
  end
 else
  self:hang(v,nil,v.free,dt)
  v.plugged=nil
 end
 if plugAt and state~='Unplug' then v.lastPlug=plugAt end
end

------------------------------------------------------------------ backpack and light drone
-- Every player's backpack: a grey pack on the back, its back face a grid of
-- the bag's squares, a round socket in its top for the light drone.
function HV:buildPack(player: Player): any
 local folder=Instance.new('Folder');folder.Name='Pack_'..player.UserId;folder.Parent=self.fx
 local pack=part(folder,'Pack',Vector3.new(1.6,1.9,.7),PACK)
 local hole=part(folder,'Socket',Vector3.new(.04,.7,.7),HOLE,Enum.PartType.Cylinder)
 hole.CastShadow=false
 local squares={}
 for i=1,BAG_COLS*BAG_ROWS do
  local sq=part(folder,'Square',Vector3.new(.27,.27,.05),UNLIT)
  sq.CastShadow=false
  squares[i]=sq
 end
 local ball=part(folder,'LightDrone',Vector3.one*.62,GREY,Enum.PartType.Ball)
 ball.CastShadow=false
 local light=Instance.new('PointLight');light.Color=WARM;light.Range=22;light.Brightness=0;light.Shadows=false;light.Parent=ball
 return {folder=folder,pack=pack,hole=hole,squares=squares,ball=ball,light=light,docked=true,
  pos=nil,vel=Vector3.zero,k=0,on=false,seed=player.UserId%97,lit={},fill=0}
end
-- How full a player's bag is, 0..1 (yours with the pieces the server has not
-- counted yet, as the HUD shows it).
function HV:bagFill(player: Player): number
 local units=tonumber(player:GetAttribute('BackpackUnits')) or 0
 local capacity=tonumber(player:GetAttribute('BackpackCapacity')) or 0
 if capacity<=0 or capacity>=1e8 then return 0 end
 if player==self.me then
  local server=tonumber(player:GetAttribute('MA_RubbleUnits')) or 0
  local mine=tonumber(player:GetAttribute('MA_RubbleMine')) or server
  units+=math.max(0,mine-server)
 end
 return math.clamp(units/capacity,0,1)
end
function HV:stepLights(now: number,dt: number)
 local dark=self.ctx.darkness and self.ctx.darkness() or 0
 local camera=workspace.CurrentCamera
 local spectrum=self.ctx.spectrum
 local reduced=self:reduced()
 local seen={}
 for _,player in ipairs(Players:GetPlayers()) do
  local character=player.Character
  local torso=character and (character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso'))
  local root=rootOf(player)
  local far=root and camera and player~=self.me and (root.Position-camera.CFrame.Position).Magnitude>260
  if not (torso and torso:IsA('BasePart') and root) or far then continue end
  seen[player]=true
  local l=self.lights[player]
  if not l then l=self:buildPack(player);self.lights[player]=l end
  -- The pack rides on the back of the torso.
  local depth=torso.Size.Z*.5+.35
  local packCF=torso.CFrame*CFrame.new(0,-.05,depth)
  -- (Hidden with your own character in first person.)
  local hidden=torso.LocalTransparencyModifier>.9
  l.pack.CFrame=packCF
  l.pack.LocalTransparencyModifier=hidden and 1 or 0
  local top=packCF*CFrame.new(0,.95+.01,.02)
  l.hole.CFrame=top*CFrame.Angles(0,0,math.pi/2)
  l.hole.LocalTransparencyModifier=hidden and 1 or 0
  -- The squares: bottom row first, left to right, each lighting as the bag
  -- passes it (the newest one flashes white as it lights).
  local fill=self:bagFill(player)*#l.squares
  l.fill+=(fill-l.fill)*math.min(1,dt*10)
  local cubeFlash=l.cubeAt and math.clamp(1-(now-l.cubeAt)/.5,0,1) or 0
  for i,sq in ipairs(l.squares) do
   local col,row=(i-1)%BAG_COLS,math.floor((i-1)/BAG_COLS)
   sq.CFrame=packCF*CFrame.new((col-(BAG_COLS-1)/2)*.34,-.72+row*.34,.35+.02)
   local amount=math.clamp(l.fill-(i-1),0,1)
   local lit=spectrum and spectrum((i-1)/(#l.squares-1)) or WARM
   if amount>=.999 and not l.lit[i] then l.lit[i]=now elseif amount<.999 then l.lit[i]=nil end
   local flash=l.lit[i] and math.clamp(1-(now-l.lit[i])/.35,0,1) or 0
   local color=UNLIT:Lerp(lit,amount*.85):Lerp(Color3.new(1,1,1),math.max(flash,amount>.999 and cubeFlash or 0)*.7)
   sq.Color=color
   sq.Material=(amount>.999 and dark>.3) and Enum.Material.Neon or Enum.Material.SmoothPlastic
   sq.LocalTransparencyModifier=hidden and 1 or 0
  end
  -- The light drone: in its socket by day; out and lit when it gets dark.
  local socket=top.Position
  local want=l.on and dark>.05 or (not l.on and dark>.12)
  if want~=l.on then
   self:switchLight(l,want,socket,top.UpVector,now)
   if want and player==self.me and self.ctx.audio and self.ctx.audio.beeps then
    self.ctx.audio:beeps(socket,{{1.5,0},{2,.08},{2.5,.16}},.7,.4)
   end
  end
  -- Out: above and to the side, behind your shoulder.
  local goal=root.CFrame:PointToWorldSpace(Vector3.new(2.3,3.3,.7))+Vector3.yAxis*math.sin(now*1.6+l.seed)*.18
  local k,docked=self:flyLight(l,socket,goal,dt,now,reduced)
  if docked and player==self.me then self:play('gravel_clink',socket,{level=.35,pitch=1.6}) end
  self:paintLight(l,k,1.7)
  l.ball.Position=l.pos
  l.ball.LocalTransparencyModifier=(hidden and l.docked) and 1 or 0
 end
 for player,l in pairs(self.lights) do
  if not seen[player] then l.folder:Destroy();self.lights[player]=nil end
 end
end

-- One light drone, wherever it lives (on every backpack, on every lamp post
-- around the hub): the same ball, the same socket, the same dusk. Docked in
-- its socket by day; switched on it leaves the socket, stays dark .3 s,
-- flickers irregularly for .6 s and settles lit, then hangs at its goal on a
-- slow soft spring; switched off it heads home and drops in. Returns the glow
-- (0..1) and true on the frame it docks.
function HV:switchLight(l: any,on: boolean,socket: Vector3,up: Vector3,now: number)
 l.on=on;l.switchAt=now
 if on then l.docked=false;l.pos=socket;l.vel=up*9 end
end
function HV:flyLight(l: any,socket: Vector3,goal: Vector3,dt: number,now: number,reduced: boolean): (number,boolean)
 local docked=false
 if l.docked then
  l.pos=socket;l.vel=Vector3.zero
 else
  local target=l.on and goal or socket
  local w,z=l.on and 3.6 or 6,l.on and .74 or 1
  local acc=(target-l.pos)*w*w-l.vel*2*z*w
  l.vel+=acc*dt;l.pos+=l.vel*dt
  if (target-l.pos).Magnitude>30 then l.pos=target;l.vel=Vector3.zero end
  if not l.on and (socket-l.pos).Magnitude<.18 then l.docked=true;docked=true;l.pos=socket end
 end
 l.k+=((l.on and 1 or 0)-l.k)*math.min(1,dt*(l.on and 2.2 or 3))
 local k=l.k
 if l.on and l.switchAt and now-l.switchAt<.9 and not reduced then
  -- It rises dark, then flickers on: irregular blinks that settle.
  local t=now-l.switchAt
  if t<.3 then k=0
  else
   local blink=math.floor((t-.3)*22)
   k=(blink%3==0 or blink%5==1) and .9 or .08
  end
 end
 return k,docked
end
function HV:paintLight(l: any,k: number,brightness: number)
 if math.abs(k-(l.painted or -1))<.01 then return end
 l.painted=k
 l.ball.Material=k>.05 and Enum.Material.Neon or Enum.Material.SmoothPlastic
 l.ball.Color=GREY:Lerp(WARM,k)
 l.light.Brightness=brightness*k;l.light.Enabled=k>.02
end

-- The lamp posts around the hub hold light drones too (owner, Nov 26: the
-- hub lamps become light-drone balls in sockets that rise and flicker on at
-- dusk, like yours). The balls and sockets are authored in the map
-- (Map.LampDrones, tools/studio_lamp_drones.lua; each Ball has the attribute
-- LampDrone). At dusk each one wakes on its own small delay from where it
-- stands, so dusk walks around the hub, rises out of its post, flickers on
-- and hovers over it; at dawn it drops back in with a click. The cap under it
-- no longer glows itself (WeatherView stepLamps skips a cap marked
-- MA_DroneLamp).
HV.LAMP={HOVER=1.55,BOB=.12,RANGE=20,BRIGHT=1.25,HEAR=60}
function HV:scanLamps(): boolean
 local root=workspace:FindFirstChild('MiningAway')
 local map=root and root:FindFirstChild('Map')
 local folder=map and map:FindFirstChild('LampDrones')
 if not folder then return false end
 local caps={}
 for _,d in ipairs(map:GetDescendants()) do
  if d:IsA('BasePart') and d:GetAttribute('CozyLamp') then table.insert(caps,d) end
 end
 local lamps={}
 for _,ball in ipairs(folder:GetDescendants()) do
  if ball:IsA('BasePart') and ball:GetAttribute('LampDrone')==true then
   local at=ball.Position
   -- The cap it sits in stops glowing on its own (this client only).
   for _,cap in ipairs(caps) do
    local flat=Vector3.new(cap.Position.X-at.X,0,cap.Position.Z-at.Z)
    if flat.Magnitude<.5 and at.Y>cap.Position.Y then cap:SetAttribute('MA_DroneLamp',true) end
   end
   -- The same stable 0..1 from its place as WeatherView's lamps.
   local h=(math.floor(at.X*7.31+at.Z*3.17)%97)/96
   local light=Instance.new('PointLight');light.Name='LampGlow';light.Color=WARM;light.Range=HV.LAMP.RANGE
   light.Brightness=0;light.Shadows=false;light.Enabled=false;light.Parent=ball
   table.insert(lamps,{ball=ball,light=light,socket=at,delay=.16*h,seed=h*6.283,
    pos=at,vel=Vector3.zero,k=0,on=false,docked=true,color=ball.Color,material=ball.Material})
  end
 end
 self.lamps=lamps
 return #lamps>0
end
function HV:stepLamps(now: number,dt: number)
 if not self.lamps then
  if now<(self.lampScanAt or 0) then return end
  self.lampScanAt=now+3
  if not self:scanLamps() then self.lamps=nil;return end
  self.lampQuietAt=now+2 -- (no chorus of beeps on joining at night)
 end
 local dark=self.ctx.darkness and self.ctx.darkness() or 0
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 local reduced=self:reduced()
 local audio=self.ctx.audio
 for _,l in ipairs(self.lamps) do
  if not l.ball.Parent then continue end
  local line=.08+l.delay
  local want=l.on and dark>line-.02 or (not l.on and dark>line+.02)
  local near=eye~=nil and (l.socket-eye).Magnitude<HV.LAMP.HEAR
  if want~=l.on then
   self:switchLight(l,want,l.socket,Vector3.yAxis,now)
   if want and near and now>=(self.lampQuietAt or 0) and audio and audio.beeps then audio:beeps(l.socket,{{1.5,0},{2,.08},{2.5,.16}},.62,.22) end
  end
  if l.docked and not l.on and (l.painted or 0)<=0 then continue end -- asleep
  local goal=l.socket+Vector3.yAxis*(HV.LAMP.HOVER+math.sin(now*1.3+l.seed)*HV.LAMP.BOB)
  local k,docked=self:flyLight(l,l.socket,goal,dt,now,reduced)
  if docked and near then self:play('gravel_clink',l.socket,{level=.22,pitch=1.5}) end
  l.ball.Position=l.pos
  self:paintLight(l,k,HV.LAMP.BRIGHT)
  if l.docked and not l.on and k<.02 then
   -- Home: exactly as authored.
   l.ball.Color=l.color;l.ball.Material=l.material;l.light.Enabled=false;l.painted=0
  end
 end
end

------------------------------------------------------------------ step
function HV:update()
 local now=os.clock()
 local dt=math.clamp(now-(self.at or now),0,1/20);self.at=now
 if now>=self.scanAt then self.scanAt=now+.5;self:scan() end
 local serverNow=workspace:GetServerTimeNow()
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 for _,v in pairs(self.views) do
  self:move(v,serverNow,dt)
  if v.pos and eye and (v.pos-eye).Magnitude>420 then continue end
  v.state=v.conf:GetAttribute('State') or 'Follow'
  if v.kind=='Vacuum' then self:stepVacuum(v,serverNow,dt)
  elseif v.kind=='Seller' then self:stepSeller(v,serverNow,dt)
  else self:stepCharger(v,serverNow,dt) end
 end
 self:stepBeads()
 self:stepTexts()
 self:stepCubes(now)
 self:stepLights(now,dt)
 self:stepLamps(now,dt)
end

function HV:destroy()
 for _,v in pairs(self.views) do self:drop(v) end
 self.views={}
 self.fx:Destroy()
end

return HV
