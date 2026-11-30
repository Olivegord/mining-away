-- The drone bay (owner, Nov 29: "each drone should be in a visual grid in
-- this ui. you can press on a drone for a sidebar with shell and gadget.
-- there is also a scrollable backpack section with all the stuff you have.
-- everything is squares sort of like minecraft inventory. you can drag a
-- square from your research thingy inventory into the gadget section, and
-- they switch spots ... responsive, fun, and simple without ANY explanatory
-- text"; "use viewport frames to show the actual drones and 3d models of
-- stuff"; "viewport models are VERY laggy. also make sure you can drag off
-- shells, and start the inventory out with a few test items").
--
-- One screen in the Flat language (the Gear Shop's: blurred world, ore mesh
-- panel, dusk head, ember close), no words at all:
--   * the grid: a square per drone body you own, each a ViewportFrame with
--     a copy of that drone's real model off the field (the crew's View_<id>,
--     the helpers' hulls). A research drone wears a small square of its
--     formula's colour and a bar of its copy's progress.
--   * the sidebar (press a drone): the drone big, its shell and its gadget.
--   * the backpack (scrollable squares, stacks with counts): shells on no
--     body, formulas in no drone, and your items.
-- Drag anything from a slot to a slot (Items.move, server BayMove): a shell
-- onto a body (a miner's mining shell only onto a miner, the others only
-- onto a helper), a formula onto a research drone's gadget; what was there
-- comes back to the backpack, two drones swap, and onto the backpack takes
-- it off. A tap on a backpack square puts it on the drone in the sidebar; a
-- tap on a filled sidebar slot takes it off. Opens with its square at the
-- top right, or B.
--
-- Cheap to draw: a ViewportFrame redraws only when its camera or contents
-- change, so every square stands still at a three-quarter view; only the
-- big drone in the sidebar and the square in your hand turn. Copies keep
-- at most MAX_PARTS of a model's largest visible parts.
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('ReplicatedStorage')
local B={};B.__index=B

local HEAD,PAD,GAP=48,16,8
local CELL=104 -- a drone's square
local SLOT=68 -- a backpack square
local SIDE=264 -- the sidebar
local MAX_PARTS=48
local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
local ORDER={Research=1,Vacuum=2,Seller=3,Charger=4,Bare=5}

------------------------------------------------------------------ 3d
-- A copy of a model's visible parts (the largest MAX_PARTS), anchored, with
-- nothing that moves or glows on its own.
local function copyParts(src)
 local list={}
 for _,p in ipairs(src:IsA('BasePart') and {src} or src:GetDescendants()) do
  if p:IsA('BasePart') and p.Transparency<.98 and p.Size.Magnitude<40 and p.Size.Magnitude>.08 then table.insert(list,p) end
 end
 if #list==0 then return nil end
 table.sort(list,function(a,b) return a.Size.Magnitude>b.Size.Magnitude end)
 local m=Instance.new('Model')
 for i=1,math.min(#list,MAX_PARTS) do
  local ok,c=pcall(function() return list[i]:Clone() end)
  if ok and c then
   for _,ch in ipairs(c:GetChildren()) do
    if not (ch:IsA('SpecialMesh') or ch:IsA('Decal') or ch:IsA('Texture') or ch:IsA('SurfaceAppearance')) then ch:Destroy() end
   end
   c.Anchored=true;c.CanCollide=false;c.CastShadow=false;c.LocalTransparencyModifier=0;c.Parent=m
  end
 end
 return m
end
local function block(parent,size,color,cf,material,transparency,shape)
 local p=Instance.new('Part');p.Anchored=true;p.CanCollide=false;p.CastShadow=false;p.Size=size;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Transparency=transparency or 0;p.CFrame=cf or CFrame.new()
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- The small dark core every drone is under its shell.
local function core()
 local m=Instance.new('Model')
 block(m,Vector3.one*1.3,SOOT)
 block(m,Vector3.new(.9,.12,.05),Color3.fromRGB(150,236,200),CFrame.new(0,.15,-.66),Enum.Material.Neon)
 return m
end
-- A formula: a glass vial, lit inside in its item's colour, a dark cap.
local function vial(color)
 local m=Instance.new('Model')
 block(m,Vector3.new(1.1,1.6,1.1),Color3.fromRGB(220,236,232),CFrame.new(),Enum.Material.Glass,.55)
 block(m,Vector3.new(.8,1.15,.8),color,CFrame.new(0,-.15,0),Enum.Material.Neon)
 block(m,Vector3.new(1.25,.3,1.25),SOOT,CFrame.new(0,.92,0))
 return m
end
-- A sticky bomb: a ball, a fuse, a lit tip.
local function bomb(color)
 local m=Instance.new('Model')
 block(m,Vector3.one*1.4,color,CFrame.new(),Enum.Material.SmoothPlastic,0,Enum.PartType.Ball)
 block(m,Vector3.new(.18,.5,.18),SOOT,CFrame.new(0,.85,0))
 block(m,Vector3.one*.26,Color3.fromRGB(255,176,64),CFrame.new(0,1.15,0),Enum.Material.Neon,0,Enum.PartType.Ball)
 return m
end
-- A shell on its own: the helpers' modelled ones (DroneMeshes), else the
-- grey cube, marked by what it does.
local function shell(kind)
 local meshes=RS:FindFirstChild('DroneMeshes')
 local t=meshes and (kind=='Vacuum' or kind=='Seller') and meshes:FindFirstChild(kind=='Seller' and 'Puller' or 'Vacuum')
 local m=t and copyParts(t)
 if m then return m end
 m=Instance.new('Model')
 block(m,Vector3.one*2.1,GREY)
 if kind=='Research' then
  block(m,Vector3.new(.9,.7,.9),Color3.fromRGB(220,236,232),CFrame.new(0,1.4,0),Enum.Material.Glass,.5)
 elseif kind=='Charger' then
  block(m,Vector3.new(.5,.5,.5),SOOT,CFrame.new(0,-1.3,0))
 end
 return m
end
-- A ViewportFrame looking at a model from a three-quarter view.
local function viewport(parent,z,props)
 local vp=Instance.new('ViewportFrame');vp.BackgroundTransparency=1;vp.BorderSizePixel=0
 vp.Size=UDim2.fromScale(1,1);vp.ZIndex=z;vp.Ambient=Color3.fromRGB(176,170,184);vp.LightColor=Color3.new(1,1,1)
 vp.LightDirection=Vector3.new(-.6,-1,-.4)
 for k,v in pairs(props or {}) do vp[k]=v end
 local cam=Instance.new('Camera');cam.FieldOfView=28;cam.Parent=vp;vp.CurrentCamera=cam
 vp.Parent=parent
 return {vp=vp,cam=cam,angle=.75,speed=.5}
end
local function aim(v,tilt)
 if not v.model then return end
 local d=v.radius/math.tan(math.rad(14))*1.02
 v.cam.CFrame=CFrame.lookAt(v.center+Vector3.new(math.sin(v.angle)*d,d*(tilt or .42),math.cos(v.angle)*d),v.center)
end
local function show(v,model)
 if v.model then v.model:Destroy() end
 v.model=model
 if not model then return end
 model.Parent=v.vp
 local cf,size=model:GetBoundingBox()
 v.center=cf.Position;v.radius=math.max(.6,size.Magnitude*.5)
 aim(v)
end
local function turn(v,dt,tilt)
 if not v.model then return end
 v.angle+=dt*v.speed
 aim(v,tilt)
end

------------------------------------------------------------------ build
function B.new(ctx)
 local F=ctx.flat
 local self=setmetatable({ctx=ctx,F=F,cells={},bag={},open=false},B)
 local gui=F.new('ScreenGui',ctx.parent,{Name='DroneBay',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,
  ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 self.gui=gui
 local veil=F.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=F.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 -- (Only a press outside the panel closes it. The screen ignores the top
 -- bar inset, as GetMouseLocation does.)
 veil.Activated:Connect(function() if not self:inside(self.panel,UIS:GetMouseLocation()) then self:close() end end)
 self.veil=veil
 local panel=F.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=F.C.bone,ZIndex=2,ClipsDescendants=true})
 F.mesh(panel,'ore',nil,true)
 self.panel=panel
 local head=F.block(panel,F.C.soot,{Name='Head',Size=UDim2.new(1,0,0,HEAD),ZIndex=3});F.mesh(head,'dusk',nil,true)
 local close=F.button(head,{size=UDim2.fromOffset(HEAD,HEAD),color=F.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);F.cross(close.root,F.C.bone,2)
 -- In the head: a square per drone you own, lit for the one in the sidebar.
 self.pips=F.new('Frame',head,{BackgroundTransparency=1,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(1,-HEAD-PAD*2,1,0),ZIndex=4})
 local band=F.block(panel,Color3.new(1,1,1),{Position=UDim2.fromOffset(0,HEAD),Size=UDim2.new(1,0,0,4),ZIndex=3})
 F.linear(band,F.SPECTRUM)
 -- The drones.
 local grid=F.new('ScrollingFrame',panel,{Name='Drones',BackgroundTransparency=1,ZIndex=3,ScrollingDirection=Enum.ScrollingDirection.Y,
  ScrollBarThickness=4,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false})
 F.new('UIGridLayout',grid,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(CELL,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',grid,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 self.grid=grid
 -- The sidebar: the drone big, its shell and its gadget.
 local side=F.new('Frame',panel,{Name='Side',BackgroundColor3=F.C.soot,ZIndex=6,ClipsDescendants=true,Visible=false})
 F.mesh(side,'dusk',nil,true)
 self.side=side
 self.big=viewport(side,8,{Name='Drone'});self.big.speed=.45
 local function slot(name)
  local s=F.new('TextButton',side,{Name=name,Text='',AutoButtonColor=false,BackgroundColor3=F.C.coal,ZIndex=8,Selectable=false})
  local inner=F.new('Frame',s,{BackgroundColor3=F.C.soot,BackgroundTransparency=.35,Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),ZIndex=8})
  local v=viewport(s,10,{Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8)})
  F.new('UIScale',s,{})
  return {button=s,inner=inner,view=v}
 end
 self.shellSlot=slot('Shell')
 self.gadgetSlot=slot('Gadget')
 -- (A slot a drone does not have: crossed out.)
 self.gadgetCross=F.cross(self.gadgetSlot.button,F.C.ash,3);self.gadgetCross.ZIndex=12
 for _,c in ipairs(self.gadgetCross:GetChildren()) do c.ZIndex=12 end
 -- The copy's progress, along the gadget slot's foot.
 self.gadgetBar=F.block(self.gadgetSlot.button,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,4,1,-4),Size=UDim2.new(0,0,0,6),ZIndex=11})
 self:hookDrag(self.shellSlot.button,function() return self:slotPick('shell') end)
 self:hookDrag(self.gadgetSlot.button,function() return self:slotPick('gadget') end)
 -- The backpack.
 local bag=F.new('ScrollingFrame',panel,{Name='Backpack',BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=3,
  ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false})
 F.new('UIGridLayout',bag,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(SLOT,SLOT),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',bag,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 self.bagFrame=bag
 -- What you drag, above everything.
 local held=F.new('Frame',gui,{Name='Held',BackgroundColor3=F.C.soot,Size=UDim2.fromOffset(SLOT,SLOT),AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=40})
 F.mesh(held,'dusk',{ZIndex=40},true)
 F.new('UIStroke',held,{Color=F.C.bone,Thickness=3,LineJoinMode=Enum.LineJoinMode.Miter})
 F.new('UIScale',held,{})
 self.held=held;self.heldView=viewport(held,42);self.heldView.speed=2.4
 -- The launcher: a square of four squares beside the sound button.
 if ctx.hud then
  local l=F.new('TextButton',ctx.hud,{Name='DroneBay',Text='',AutoButtonColor=false,BackgroundColor3=F.C.bone,Size=UDim2.fromOffset(40,40),
   Position=UDim2.new(1,-132,0,16),ZIndex=5})
  for i=0,3 do
   F.block(l,F.C.soot,{Position=UDim2.fromOffset(10+(i%2)*11,10+math.floor(i/2)*11),Size=UDim2.fromOffset(9,9),ZIndex=6})
  end
  local ls=F.new('UIScale',l,{})
  l.MouseEnter:Connect(function() F.tween(ls,.2,{Scale=1.08}) end)
  l.MouseLeave:Connect(function() F.tween(ls,.2,{Scale=1}) end)
  l.Activated:Connect(function() self:toggle() end)
  self.launcher=l
 end
 UIS.InputBegan:Connect(function(input,processed)
  if input.KeyCode==Enum.KeyCode.Escape and self.open then self:close();return end
  if processed then return end
  if input.KeyCode==Enum.KeyCode.B and (self.open or not (ctx.blocked and ctx.blocked())) then self:toggle() end
 end)
 UIS.InputChanged:Connect(function(input) self:dragMove(input) end)
 UIS.InputEnded:Connect(function(input) self:dragEnd(input) end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if self.open then self:layout() end end)
 return self
end
function B:inside(o,point)
 local p,s=o.AbsolutePosition,o.AbsoluteSize
 return o.Visible and point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y
end
function B:play(name,opts) if self.ctx.audio then self.ctx.audio:play(name,nil,opts) end end
function B:pop(o,k)
 local s=o:FindFirstChildOfClass('UIScale') or self.F.new('UIScale',o,{})
 s.Scale=k or 1.18;self.F.tween(s,.35,{Scale=1},Enum.EasingStyle.Back)
end
function B:shake(o)
 for i,r in ipairs({8,-6,4,-2,0}) do task.delay(.04*i,function() if o.Parent then o.Rotation=r end end) end
end

------------------------------------------------------------------ data
function B:gear(p)
 local Shops=self.ctx.shops
 return self.ctx.items.gearShells(function(id) return Shops.gearLevel(p,id) end)
end
function B:fleetSet(p)
 local out={}
 for _,e in ipairs(p.fleet or {}) do if type(e)=='table' and e.id then out[e.id]=true end end
 return out
end
-- Your drones: the helper bodies (research shells first), then the crew's
-- miners. ref: what the server calls it ('B<i>' or 'C<id>').
function B:drones(p)
 local Items=self.ctx.items
 local me=Players.LocalPlayer
 local out={}
 local bodies=Items.bodies(p,self:gear(p))
 local folder=self.ctx.net and self.ctx.net:FindFirstChild('Helpers')
 local confs={}
 if folder and me then
  for _,conf in ipairs(folder:GetChildren()) do
   if conf:GetAttribute('Owner')==me.UserId then confs[conf:GetAttribute('Index') or 0]=conf end
  end
 end
 for i,body in ipairs(bodies) do
  local kind=body.shell or 'Bare'
  local conf=confs[i]
  table.insert(out,{key='B'..i..':'..kind,ref='B'..i,helper=true,index=i,kind=kind,shell=body.shell,gadget=body.gadget,
   research=body.shell=='Research',conf=conf and conf:GetAttribute('Kind')==kind and conf or nil,order=(ORDER[kind] or 6)*100+i})
 end
 local bare=type(p.items)=='table' and type(p.items.bare)=='table' and p.items.bare or {}
 for i,e in ipairs(p.fleet or {}) do
  if type(e)=='table' and e.id then
   local off=bare[e.id]==true
   table.insert(out,{key='C'..e.id..(off and ':bare' or ''),ref='C'..e.id,crew=true,id=e.id,kind=off and 'Bare' or 'Mining',
    shell=not off and 'Mining' or nil,order=1000+i})
  end
 end
 table.sort(out,function(a,b) return a.order<b.order end)
 return out
end
function B:droneModel(d)
 local fx=self.ctx.localFX
 local src
 if fx and d.shell then
  if d.crew then src=fx:FindFirstChild('View_'..tostring(d.id))
  elseif d.conf then
   local f=fx:FindFirstChild('HelperDrones')
   local m=f and f:FindFirstChild('Helper_'..d.conf.Name)
   src=m and (m:FindFirstChild('Hull') or m)
  end
 end
 local model=src and copyParts(src)
 if model then return model end
 if not d.shell then return core() end
 return shell(d.shell)
end
function B:thingModel(t)
 if t.what=='shell' then return shell(t.kind) end
 local item=self.ctx.items.ITEMS[t.kind]
 local color=item and Color3.fromRGB(item.color[1],item.color[2],item.color[3]) or GREY
 return t.what=='gadget' and vial(color) or bomb(color)
end

------------------------------------------------------------------ cells
function B:cell(d,i)
 local F=self.F
 local c=self.cells[d.key]
 if not c then
  local b=F.new('TextButton',self.grid,{Name=d.key,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=4,Selectable=false})
  local v=viewport(b,5)
  local stroke=F.new('UIStroke',b,{Color=F.VIVID.go,Thickness=0,LineJoinMode=Enum.LineJoinMode.Miter})
  local scale=F.new('UIScale',b,{Scale=0})
  -- A research drone's gadget: a square of its formula's colour (hollow
  -- when empty) and the copy's bar.
  local badge=F.block(b,SOOT,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-6,1,-12),Size=UDim2.fromOffset(18,18),ZIndex=7,Visible=false})
  local hole=F.block(badge,F.C.paper,{Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(10,10),ZIndex=8})
  local bar=F.block(b,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,6,1,-4),Size=UDim2.new(0,0,0,4),ZIndex=7,Visible=false})
  c={d=d,button=b,view=v,stroke=stroke,scale=scale,badge=badge,hole=hole,bar=bar}
  self:hookDrag(b,function() return self:cellPick(c) end)
  self.cells[d.key]=c
  show(v,self:droneModel(d))
  -- (They turn in one after another as the bay opens.)
  task.delay(.03*i,function() if b.Parent then F.tween(scale,.45,{Scale=1},Enum.EasingStyle.Back) end end)
 end
 c.d=d
 c.button.LayoutOrder=i
 return c
end
function B:selectedCell()
 for _,c in pairs(self.cells) do if c.d.ref==self.selected then return c end end
 return nil
end
function B:select(ref)
 if self.selected==ref and self.side.Visible then return end
 self.selected=ref
 self:play('click',{level=.6,pitch=1.2})
 self.shownBig=nil
 self:refresh()
 self:layout()
 local c=self:selectedCell()
 if c then self:pop(c.button,1.1) end
end

------------------------------------------------------------------ drag
-- Squares you can press (a tap) or pick up (a drag). pick() returns
-- {tap=fn, drag={what, kind, from}} (either may be nil).
function B:hookDrag(button,pick)
 button.InputBegan:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  if self.press then return end
  local what=pick()
  if not what then return end
  self.press={input=input,start=self:pointer(input),what=what,button=button,at=os.clock()}
 end)
end
-- Input positions leave out the top bar; this screen (ScreenInsets None)
-- does not.
function B:pointer(input)
 local inset=game:GetService('GuiService'):GetGuiInset()
 return Vector2.new(input.Position.X,input.Position.Y)+inset
end
function B:dragMove(input)
 local pr=self.press
 if not pr then return end
 if input.UserInputType~=Enum.UserInputType.MouseMovement and input~=pr.input then return end
 local at=self:pointer(input)
 if not pr.dragging and pr.what.drag and (at-pr.start).Magnitude>6 then
  pr.dragging=true
  self.held.Visible=true
  show(self.heldView,self:thingModel(pr.what.drag))
  self.held.Rotation=0;self:pop(self.held,1.25)
  self:play('click',{level=.5,pitch=1.5})
 end
 if pr.dragging then
  -- It leans the way it is swung.
  local last=pr.last or at
  pr.lean=(pr.lean or 0)*.7+(at.X-last.X)*.9
  pr.last=at
  self.held.Position=UDim2.fromOffset(at.X,at.Y)
  self.held.Rotation=math.clamp(pr.lean,-24,24)
  self.hover=self:dropTarget(at,pr.what.drag)
 end
end
function B:dragEnd(input)
 local pr=self.press
 if not pr then return end
 if input~=pr.input and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 self.press=nil
 if pr.dragging then
  self.held.Visible=false
  local target=self:dropTarget(self:pointer(input),pr.what.drag)
  self.hover=nil
  if not self:drop(pr.what.drag,target) then self:shake(pr.button);self:play('geode_reject',{level=.3}) end
 elseif pr.what.tap and os.clock()-pr.at<.6 then
  pr.what.tap()
 end
end
-- Whether a thing could go on drone d.
local function fits(t,d)
 if t.what=='gadget' then return d.research==true end
 if t.what=='shell' then
  if t.kind=='Mining' then return d.crew==true end
  return d.helper==true
 end
 return false
end
-- What lies under the pointer: {ref, button} for a drone (or its sidebar
-- slot), {bag=true} for the backpack, or nil.
function B:dropTarget(at,t)
 if not t then return nil end
 local sel=self:selectedCell()
 if self.side.Visible and sel then
  local slot=t.what=='shell' and self.shellSlot or t.what=='gadget' and self.gadgetSlot or nil
  if slot and self:inside(slot.button,at) then return fits(t,sel.d) and {ref=sel.d.ref,button=slot.button} or nil end
  if self:inside(self.side,at) then return nil end
 end
 if self:inside(self.bagFrame,at) then return {bag=true,button=self.bagFrame} end
 if self:inside(self.grid,at) then
  for _,c in pairs(self.cells) do
   if self:inside(c.button,at) then return fits(t,c.d) and {ref=c.d.ref,button=c.button} or nil end
  end
 end
 return nil
end
-- Carry it out: on the profile copy at once, then to the server.
function B:drop(t,target)
 if not t or not target then return false end
 if t.what=='item' then return target.bag==true end -- (items stay in the backpack)
 local p=self.ctx.profile()
 if not p then return false end
 local to=target.ref
 if target.bag then if t.from==nil then return true end;to=nil end
 if t.from~=nil and t.from==to then return true end
 local Items=self.ctx.items
 if not Items.move(p,t.what,t.from,to,t.kind,self:gear(p),self:fleetSet(p)) then return false end
 self.ctx.send('BayMove',{what=t.what,from=t.from,to=to,kind=t.kind})
 self:pop(target.button,1.15)
 self:play('parcel_latch',{level=.6,pitch=1.2})
 self:play('crystal_release_tink',{level=.4,pitch=t.what=='shell' and 1 or 1.4})
 self.shownBig=nil
 self:refresh()
 return true
end
function B:cellPick(c)
 local d=c.d
 local what={tap=function() self:select(d.ref) end}
 if d.shell then what.drag={what='shell',kind=d.shell,from=d.ref} end
 return what
end
function B:slotPick(which)
 local c=self:selectedCell()
 if not c then return nil end
 local d=c.d
 local kind=which=='shell' and d.shell or (d.research and d.gadget)
 if not kind then return nil end
 local t={what=which,kind=kind,from=d.ref}
 return {drag=t,tap=function() if not self:drop(t,{bag=true,button=self.bagFrame}) then self:shake(c.button) end end}
end

------------------------------------------------------------------ backpack
function B:bagSquare(i)
 local F=self.F
 local s=self.bag[i]
 if not s then
  local b=F.new('TextButton',self.bagFrame,{Name='Slot'..i,Text='',AutoButtonColor=false,BackgroundColor3=F.C.soot,LayoutOrder=i,ZIndex=4,Selectable=false})
  local face=F.mesh(b,'dusk',{ZIndex=4},true)
  local v=viewport(b,6,{Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8)})
  local count=F.label(b,'',16,F.C.white,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-5,1,-3),Size=UDim2.fromOffset(30,18),
   TextXAlignment=Enum.TextXAlignment.Right,ZIndex=8})
  F.new('UIScale',b,{})
  s={button=b,face=face,view=v,count=count}
  self:hookDrag(b,function() return self:bagPick(s) end)
  self.bag[i]=s
 end
 return s
end
function B:bagPick(s)
 local e=s.entry
 if not e then return nil end
 local t={what=e.what,kind=e.kind}
 return {drag=t,tap=function()
  -- A tap puts it on the drone in the sidebar.
  local c=self:selectedCell()
  if t.what~='item' and c and fits(t,c.d) then
   local slot=t.what=='shell' and self.shellSlot or self.gadgetSlot
   if self:drop(t,{ref=c.d.ref,button=slot.button}) then return end
  end
  self:shake(s.button);self:play('geode_reject',{level=.3})
 end}
end
-- Stacks: shells on no body, formulas in no drone, items.
function B:bagEntries(p)
 local Items=self.ctx.items
 local gear=self:gear(p)
 local list={}
 local loose=Items.looseShells(p,gear,self:fleetSet(p))
 for _,k in ipairs({'Research','Vacuum','Seller','Charger','Mining'}) do
  if (loose[k] or 0)>0 then table.insert(list,{what='shell',kind=k,count=loose[k]}) end
 end
 for _,kind in ipairs(Items.ORDER) do
  local n=Items.free(p,kind,gear)
  if n>0 then table.insert(list,{what='gadget',kind=kind,count=n}) end
 end
 for _,kind in ipairs(Items.ORDER) do
  local n=Items.count(p,kind)
  if n>0 then table.insert(list,{what='item',kind=kind,count=n}) end
 end
 return list
end

------------------------------------------------------------------ layout
function B:layout()
 local v=self.gui.AbsoluteSize
 local cam=workspace.CurrentCamera
 if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
 local W=math.floor(math.min(940,v.X-24))
 local H=math.floor(math.min(660,v.Y-72))
 self.panel.Size=UDim2.fromOffset(W,H)
 -- The backpack: two rows of squares (one on a short screen), full width.
 local rows=H>=460 and 2 or 1
 local BH=PAD*2+rows*SLOT+(rows-1)*GAP
 local top=HEAD+4
 local TH=H-top-BH
 local hasSide=self:selectedCell()~=nil
 -- Narrow: the sidebar lies over the grid instead of beside it.
 local over=W<620
 local sw=over and W or SIDE
 self.grid.Position=UDim2.fromOffset(0,top)
 self.grid.Size=UDim2.fromOffset((hasSide and not over) and W-sw or W,TH)
 local wasShown=self.side.Visible
 self.side.Visible=hasSide
 self.side.Size=UDim2.fromOffset(sw,TH)
 if hasSide and not wasShown then
  self.side.Position=UDim2.fromOffset(W,top);self.F.tween(self.side,.4,{Position=UDim2.fromOffset(W-sw,top)})
 else self.side.Position=UDim2.fromOffset(W-sw,top) end
 -- In the sidebar: the drone as big as fits over its two slots.
 local slot=math.floor(math.min(104,(sw-PAD*3)/2))
 local big=math.max(80,math.min(sw-PAD*2,TH-PAD*3-slot))
 self.big.vp.Size=UDim2.fromOffset(big,big)
 self.big.vp.Position=UDim2.fromOffset(math.floor((sw-big)/2),PAD)
 local y=PAD*2+big
 local x0=math.floor((sw-(slot*2+PAD))/2)
 self.shellSlot.button.Size=UDim2.fromOffset(slot,slot);self.shellSlot.button.Position=UDim2.fromOffset(x0,y)
 self.gadgetSlot.button.Size=UDim2.fromOffset(slot,slot);self.gadgetSlot.button.Position=UDim2.fromOffset(x0+slot+PAD,y)
 self.bagFrame.Position=UDim2.fromOffset(0,H-BH)
 self.bagFrame.Size=UDim2.fromOffset(W,BH)
 self.bagCols=math.max(1,math.floor((W-PAD*2+GAP)/(SLOT+GAP)))
 self.bagRows=rows
 self.pips.Visible=W>=420
end

------------------------------------------------------------------ refresh
function B:refresh()
 local p=self.ctx.profile()
 if not p or not self.open then return end
 local F=self.F
 local Items=self.ctx.items
 local list=self:drones(p)
 local seen={}
 for i,d in ipairs(list) do seen[d.key]=true;self:cell(d,i) end
 for key,c in pairs(self.cells) do
  if not seen[key] then c.button:Destroy();self.cells[key]=nil end
 end
 -- (A drone that came back with a new shell: its copy once it has a body.)
 for _,c in pairs(self.cells) do
  if c.d.helper and c.d.conf and not c.live then
   local fx=self.ctx.localFX;local f=fx and fx:FindFirstChild('HelperDrones')
   if f and f:FindFirstChild('Helper_'..c.d.conf.Name) then c.live=true;show(c.view,self:droneModel(c.d)) end
  end
 end
 local hasSide=self:selectedCell()~=nil
 if hasSide~=self.side.Visible then self:layout() end
 for _,c in pairs(self.cells) do
  local d=c.d
  c.badge.Visible=d.research==true
  local item=d.gadget and Items.ITEMS[d.gadget]
  if d.research then
   c.hole.BackgroundColor3=item and Color3.fromRGB(item.color[1],item.color[2],item.color[3]) or F.C.paper
   c.hole.BackgroundTransparency=item and 0 or .6
  end
  c.button.BackgroundTransparency=d.shell and .3 or .6
 end
 -- The head's pips: one per drone.
 local n=0
 for _,d in ipairs(list) do
  n+=1
  local pip=self.pips:FindFirstChild('P'..n) or F.block(self.pips,F.C.bone,{Name='P'..n,Size=UDim2.fromOffset(10,10),AnchorPoint=Vector2.new(0,.5),ZIndex=5})
  pip.Position=UDim2.new(0,(n-1)*14,.5,0)
  pip.BackgroundColor3=d.ref==self.selected and F.VIVID.go or F.C.bone
  pip.BackgroundTransparency=d.ref==self.selected and 0 or (d.shell and .4 or .8)
 end
 for _,pip in ipairs(self.pips:GetChildren()) do
  local i=tonumber(string.match(pip.Name,'^P(%d+)$'))
  if i and i>n then pip:Destroy() end
 end
 -- The sidebar.
 local c=self:selectedCell()
 if c then
  local d=c.d
  local key=d.key..':'..tostring(c.live)
  if self.shownBig~=key then
   self.shownBig=key
   show(self.big,self:droneModel(d))
   show(self.shellSlot.view,d.shell and shell(d.shell) or nil)
   self.shownGadget=nil
  end
  local g=d.research and d.gadget or nil
  if self.shownGadget~=tostring(g)..d.key then
   self.shownGadget=tostring(g)..d.key
   show(self.gadgetSlot.view,g and self:thingModel({what='gadget',kind=g}) or nil)
  end
  self.gadgetCross.Visible=not d.research
  self.gadgetSlot.inner.BackgroundTransparency=d.research and .35 or .7
 end
 -- The backpack: its stacks first, then empty squares to fill the rows.
 local entries=self:bagEntries(p)
 local cols=self.bagCols or 8
 local total=math.max(#entries,cols*(self.bagRows or 2))
 total=math.ceil(total/cols)*cols
 for i=1,math.max(total,#self.bag) do
  local s=self:bagSquare(i)
  local e=entries[i]
  s.button.Visible=i<=total
  local key=e and (e.what..':'..e.kind) or ''
  if s.key~=key then
   s.key=key
   show(s.view,e and self:thingModel(e) or nil)
   if e then self:pop(s.button,1.1) end
  elseif e and s.entry and s.entry.count~=e.count then self:pop(s.button,1.08) end
  s.entry=e
  s.count.Text=(e and e.count>1) and tostring(e.count) or ''
  s.face.ImageTransparency=e and 0 or .55
  s.button.BackgroundTransparency=e and 0 or .45
 end
end

------------------------------------------------------------------ frame
function B:update()
 if not self.open then return end
 local now=os.clock()
 local dt=math.clamp(now-(self.clock or now),0,.1);self.clock=now
 if now>=(self.refreshAt or 0) then self.refreshAt=now+.3;self:refresh() end
 for _,c in pairs(self.cells) do
  local conf=c.d.conf
  if c.d.research and conf then
   local r=c.d.gadget and (conf:GetAttribute('Research') or 0) or 0
   c.bar.Visible=c.d.gadget~=nil
   c.bar.Size=UDim2.new(r,-12*r,0,4)
   c.bar.BackgroundColor3=conf:GetAttribute('State')=='Ready' and self.F.VIVID.cash or self.F.VIVID.go
  else c.bar.Visible=false end
 end
 -- Only these two turn (a turning ViewportFrame redraws every frame).
 turn(self.big,dt,.3)
 if self.held.Visible then turn(self.heldView,dt) end
 local c=self:selectedCell()
 local conf=c and c.d.conf
 local r=(c and c.d.research and c.d.gadget and conf) and (conf:GetAttribute('Research') or 0) or 0
 self.gadgetBar.Size=UDim2.new(r,-8*r,0,6)
 -- While you hold something, where it can go glows green.
 local pr=self.press
 local t=pr and pr.dragging and pr.what.drag or nil
 local glow=t and .5+.5*math.sin(now*10) or 0
 local F=self.F
 self.shellSlot.button.BackgroundColor3=(t and c and t.what=='shell' and fits(t,c.d)) and F.C.coal:Lerp(F.VIVID.go,glow) or F.C.coal
 self.gadgetSlot.button.BackgroundColor3=(t and c and t.what=='gadget' and fits(t,c.d)) and F.C.coal:Lerp(F.VIVID.go,glow) or F.C.coal
 for _,cell in pairs(self.cells) do
  local can=t~=nil and fits(t,cell.d) and cell.d.ref~=t.from
  cell.stroke.Color=can and F.VIVID.go:Lerp(F.C.white,glow*.5) or F.VIVID.go
  cell.stroke.Thickness=(cell.d.ref==self.selected or (self.hover and self.hover.button==cell.button)) and 3 or (can and 2 or 0)
 end
 self.bagFrame.BackgroundTransparency=(self.hover and self.hover.bag) and .1 or .3
end

------------------------------------------------------------------ open / close
function B:isOpen() return self.open end
function B:toggle() if self.open then self:close() else self:openBay() end end
function B:openBay()
 local p=self.ctx.profile()
 if not p or self.open then return end
 local F=self.F
 self.open=true;self.gui.Enabled=true
 if self.launcher then self.launcher.Visible=false end
 -- (Fresh copies of the drones as they are now.)
 for _,c in pairs(self.cells) do c.button:Destroy() end
 table.clear(self.cells)
 self.shownBig=nil;self.shownGadget=nil
 local was=self.selected
 self.selected=nil
 self.side.Visible=false
 self:layout()
 self.veil.BackgroundTransparency=1;F.tween(self.veil,.35,{BackgroundTransparency=.7});F.blur(true,.35)
 self.panel.Position=UDim2.new(.5,0,.5,24);F.tween(self.panel,.32,{Position=UDim2.fromScale(.5,.5)})
 self:refresh()
 -- (The drone you had open, else the first.)
 local list=self:drones(p)
 local pick=list[1] and list[1].ref
 for _,d in ipairs(list) do if d.ref==was then pick=was end end
 if pick then self:select(pick) end
 self:play('click',{level=.7,pitch=1})
 if self.ctx.onVisibility then self.ctx.onVisibility() end
end
function B:close()
 if not self.open or self.closing then return end
 local F=self.F
 self.closing=true
 self.press=nil;self.held.Visible=false
 F.tween(self.veil,.14,{BackgroundTransparency=1});F.blur(false,.2)
 F.tween(self.panel,.14,{Position=UDim2.new(.5,0,.5,14)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
  self.gui.Enabled=false;self.open=false;self.closing=false;self.panel.Position=UDim2.fromScale(.5,.5)
  if self.launcher then self.launcher.Visible=true end
  if self.ctx.onVisibility then self.ctx.onVisibility() end
 end)
 self:play('click',{level=.5,pitch=.8})
end
return B
