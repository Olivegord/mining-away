-- The drone bay (owner, Nov 29: "each drone should be in a visual grid in
-- this ui. you can press on a drone for a sidebar with shell and gadget.
-- there is also a scrollable backpack section with all the stuff you have.
-- everything is squares sort of like minecraft inventory. you can drag a
-- square from your research thingy inventory into the gadget section, and
-- they switch spots ... responsive, fun, and simple without ANY explanatory
-- text"; "use viewport frames to show the actual drones and 3d models of
-- stuff").
--
-- One screen in the Flat language (the Gear Shop's: blurred world, ore mesh
-- panel, dusk head, ember close), no words at all:
--   * the grid: one square per drone you own, each a ViewportFrame with a
--     copy of that drone's real model off the field (the crew's View_<id>,
--     the helpers' hulls), turning slowly. A research drone wears a small
--     square of its formula's colour and a bar of its copy's progress.
--   * the sidebar (press a drone): the drone big, and two slots: its shell
--     (the body it wears) and its gadget (a research shell's formula).
--   * the backpack (scrollable squares): every formula not in a slot, and
--     your items with their count.
-- Drag a formula onto a gadget slot (the sidebar's, or a research drone's
-- square in the grid) and it goes in; what was there comes back. Drag a
-- gadget out onto the backpack to take it off; between two drones they
-- swap. A tap on a backpack formula puts it in the selected drone. Server:
-- SetGadget (Items.move). Opens with its square at the top right, or B.
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('ReplicatedStorage')
local B={};B.__index=B

local HEAD,PAD,GAP=48,16,8
local CELL=104 -- a drone's square
local SLOT=68 -- a backpack square
local SIDE=264 -- the sidebar
local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
local ORDER={Research=1,Vacuum=2,Seller=3,Charger=4}

------------------------------------------------------------------ 3d
-- A copy of a live model's visible parts, anchored, with nothing that moves
-- or glows on its own (emitters, beams, scripts).
local function copyParts(src)
 local m=Instance.new('Model')
 local list=src:IsA('BasePart') and {src} or src:GetDescendants()
 for _,p in ipairs(list) do
  if p:IsA('BasePart') and p.Transparency<.98 and p.Size.Magnitude<40 then
   local ok,c=pcall(function() return p:Clone() end)
   if ok and c then
    for _,ch in ipairs(c:GetChildren()) do
     if not (ch:IsA('SpecialMesh') or ch:IsA('Decal') or ch:IsA('Texture') or ch:IsA('SurfaceAppearance')) then ch:Destroy() end
    end
    c.Anchored=true;c.CanCollide=false;c.LocalTransparencyModifier=0;c.Parent=m
   end
  end
 end
 return #m:GetChildren()>0 and m or (m:Destroy() or nil)
end
local function block(parent,size,color,cf,material,transparency,shape)
 local p=Instance.new('Part');p.Anchored=true;p.CanCollide=false;p.Size=size;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Transparency=transparency or 0;p.CFrame=cf or CFrame.new()
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- The plain grey cube every drone is (DroneNap.plainCube), when no live
-- model is near enough to copy.
local function cube()
 local m=Instance.new('Model')
 block(m,Vector3.one*2.1,GREY)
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
-- A ViewportFrame looking at a model, its camera circling it.
local function viewport(parent,z,props)
 local vp=Instance.new('ViewportFrame');vp.BackgroundTransparency=1;vp.BorderSizePixel=0
 vp.Size=UDim2.fromScale(1,1);vp.ZIndex=z;vp.Ambient=Color3.fromRGB(176,170,184);vp.LightColor=Color3.new(1,1,1)
 vp.LightDirection=Vector3.new(-.6,-1,-.4)
 for k,v in pairs(props or {}) do vp[k]=v end
 local cam=Instance.new('Camera');cam.FieldOfView=28;cam.Parent=vp;vp.CurrentCamera=cam
 vp.Parent=parent
 return {vp=vp,cam=cam,phase=math.random()*6.28,speed=.55}
end
local function show(v,model)
 if v.model then v.model:Destroy() end
 v.model=model
 if not model then return end
 model.Parent=v.vp
 local cf,size=model:GetBoundingBox()
 v.center=cf.Position;v.radius=math.max(.6,size.Magnitude*.5)
end
local function turn(v,t,tilt)
 if not v.model then return end
 local d=v.radius/math.tan(math.rad(14))*1.02
 local a=v.phase+t*v.speed
 v.cam.CFrame=CFrame.lookAt(v.center+Vector3.new(math.sin(a)*d,d*(tilt or .42),math.cos(a)*d),v.center)
end

------------------------------------------------------------------ build
function B.new(ctx)
 local F=ctx.flat
 local self=setmetatable({ctx=ctx,F=F,cells={},bag={},views={},open=false,shown={}},B)
 local gui=F.new('ScreenGui',ctx.parent,{Name='DroneBay',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,
  ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 self.gui=gui
 local veil=F.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=F.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 veil.Activated:Connect(function()
  -- (Only a press outside the panel closes it. The screen ignores the top
  -- bar inset, as GetMouseLocation does.)
  if not self:inside(self.panel,UIS:GetMouseLocation()) then self:close() end
 end)
 self.veil=veil
 local panel=F.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=F.C.bone,ZIndex=2,ClipsDescendants=true})
 F.mesh(panel,'ore')
 self.panel=panel
 local head=F.block(panel,F.C.soot,{Name='Head',Size=UDim2.new(1,0,0,HEAD),ZIndex=3});F.mesh(head,'dusk')
 local close=F.button(head,{size=UDim2.fromOffset(HEAD,HEAD),color=F.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);F.cross(close.root,F.C.bone,2)
 -- In the head: a square per drone you own, lit for the one in the sidebar.
 self.pips=F.new('Frame',head,{BackgroundTransparency=1,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(1,-HEAD-PAD*2,1,0),ZIndex=4})
 local band=F.grainBlock(panel,Color3.new(1,1,1),.25,{Position=UDim2.fromOffset(0,HEAD),Size=UDim2.new(1,0,0,4),ZIndex=3})
 F.linear(band,F.SPECTRUM)
 -- The drones.
 local grid=F.new('ScrollingFrame',panel,{Name='Drones',BackgroundTransparency=1,ZIndex=3,ScrollingDirection=Enum.ScrollingDirection.Y,
  ScrollBarThickness=4,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false})
 F.new('UIGridLayout',grid,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(CELL,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',grid,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 self.grid=grid
 -- The sidebar: the drone big, its shell and its gadget.
 local side=F.new('Frame',panel,{Name='Side',BackgroundColor3=F.C.soot,ZIndex=6,ClipsDescendants=true})
 F.mesh(side,'dusk')
 self.side=side
 self.big=viewport(side,8,{Name='Drone'});self.big.speed=.4
 local function slot(name)
  local s=F.new('TextButton',side,{Name=name,Text='',AutoButtonColor=false,BackgroundColor3=F.C.coal,ZIndex=8,Selectable=false})
  local inner=F.new('Frame',s,{BackgroundColor3=F.C.soot,BackgroundTransparency=.35,Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),ZIndex=8})
  local v=viewport(s,10,{Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8)})
  local scale=F.new('UIScale',s,{})
  return {button=s,inner=inner,view=v,scale=scale}
 end
 self.shellSlot=slot('Shell')
 self.gadgetSlot=slot('Gadget')
 -- (A slot a drone does not have: crossed out.)
 self.gadgetCross=F.cross(self.gadgetSlot.button,F.C.ash,3);self.gadgetCross.ZIndex=12
 for _,c in ipairs(self.gadgetCross:GetChildren()) do c.ZIndex=12 end
 -- The copy's progress, along the gadget slot's foot.
 self.gadgetBar=F.block(self.gadgetSlot.button,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,4,1,-4),Size=UDim2.new(0,0,0,6),ZIndex=11})
 self:hookDrag(self.gadgetSlot.button,function() return self:gadgetPick() end)
 self.gadgetSlot.button.Activated:Connect(function() end)
 -- The backpack.
 local bag=F.new('ScrollingFrame',panel,{Name='Backpack',BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=3,
  ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false})
 F.grain(bag,.05,3)
 F.new('UIGridLayout',bag,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(SLOT,SLOT),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',bag,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 self.bagFrame=bag
 -- What you drag, above everything.
 local drag=F.new('Frame',gui,{Name='Held',BackgroundColor3=F.C.soot,Size=UDim2.fromOffset(SLOT,SLOT),AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=40})
 F.mesh(drag,'dusk',{ZIndex=40})
 F.new('UIStroke',drag,{Color=F.C.bone,Thickness=3,LineJoinMode=Enum.LineJoinMode.Miter})
 self.held=drag;self.heldView=viewport(drag,42);self.heldView.speed=2.2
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
 return point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y
end
function B:play(name,opts) if self.ctx.audio then self.ctx.audio:play(name,nil,opts) end end
function B:pop(o,k)
 local s=o:FindFirstChildOfClass('UIScale') or self.F.new('UIScale',o,{})
 s.Scale=k or 1.18;self.F.tween(s,.35,{Scale=1},Enum.EasingStyle.Back)
end
function B:shake(o)
 local base=o.Rotation
 for i,r in ipairs({8,-6,4,-2,0}) do task.delay(.04*i,function() if o.Parent then o.Rotation=base+r end end) end
end

------------------------------------------------------------------ data
function B:shells(p)
 local Shops=self.ctx.shops
 return 1+(Shops and Shops.gearLevel(p,'research') or 0)
end
-- Your drones: research shells first (they hold gadgets), the other
-- helpers, then the crew.
function B:drones(p)
 local Items=self.ctx.items
 local me=Players.LocalPlayer
 local out={}
 local folder=self.ctx.net and self.ctx.net:FindFirstChild('Helpers')
 if folder and me then
  for _,conf in ipairs(folder:GetChildren()) do
   if conf:GetAttribute('Owner')==me.UserId then
    local kind=conf:GetAttribute('Kind') or 'Vacuum'
    local index=conf:GetAttribute('Index') or 1
    table.insert(out,{key=conf.Name,kind=kind,conf=conf,order=(ORDER[kind] or 5)*100+index,
     slot=kind=='Research' and Items.slotKey(index) or nil})
   end
  end
 end
 local fleet=p and (p.activeFleet or p.fleet) or {}
 for i,e in ipairs(fleet) do
  if type(e)=='table' and e.id then table.insert(out,{key='crew:'..e.id,crew=true,id=e.id,kind=e.role or 'Miner',order=1000+i}) end
 end
 table.sort(out,function(a,b) return a.order<b.order end)
 return out
end
function B:droneModel(d)
 local fx=self.ctx.localFX
 local src
 if fx then
  if d.crew then src=fx:FindFirstChild('View_'..tostring(d.id))
  else
   local f=fx:FindFirstChild('HelperDrones')
   local m=f and f:FindFirstChild('Helper_'..d.key)
   src=m and (m:FindFirstChild('Hull') or m)
  end
 end
 local model=src and copyParts(src)
 if not model and not d.crew then
  -- (A helper's modelled shell, straight from the meshes the server loads.)
  local meshes=RS:FindFirstChild('DroneMeshes')
  local t=meshes and meshes:FindFirstChild(d.kind=='Seller' and 'Puller' or d.kind)
  model=t and copyParts(t)
 end
 return model or cube()
end
function B:itemModel(kind,source)
 local Items=self.ctx.items
 local item=Items.ITEMS[kind]
 local color=item and Color3.fromRGB(item.color[1],item.color[2],item.color[3]) or GREY
 return source and vial(color) or bomb(color)
end
function B:gadgets(p)
 return self.ctx.items.gadgets(p,self:shells(p))
end

------------------------------------------------------------------ cells
function B:cell(d,i)
 local F=self.F
 local c=self.cells[d.key]
 if not c then
  local b=F.new('TextButton',self.grid,{Name=d.key,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=4,Selectable=false})
  local _,grain=F.grain(b,0,4)
  local v=viewport(b,5)
  local stroke=F.new('UIStroke',b,{Color=F.VIVID.go,Thickness=0,LineJoinMode=Enum.LineJoinMode.Miter})
  local scale=F.new('UIScale',b,{Scale=0})
  -- A research drone's gadget: a square of its formula's colour (hollow
  -- when empty) and the copy's bar.
  local badge=F.block(b,SOOT,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-6,1,-12),Size=UDim2.fromOffset(18,18),ZIndex=7,Visible=false})
  local hole=F.block(badge,F.C.paper,{Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(10,10),ZIndex=8})
  local bar=F.block(b,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,6,1,-4),Size=UDim2.new(0,0,0,4),ZIndex=7,Visible=false})
  c={d=d,button=b,view=v,stroke=stroke,scale=scale,grain=grain,badge=badge,hole=hole,bar=bar,born=os.clock()}
  b.MouseEnter:Connect(function() grain.ImageTransparency=.82 end)
  b.MouseLeave:Connect(function() grain.ImageTransparency=1 end)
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
function B:select(key)
 if self.selected==key then return end
 self.selected=key
 self:play('click',{level=.6,pitch=1.2})
 local c=self.cells[key]
 if c then self:pop(c.button,1.1);show(self.big,self:droneModel(c.d)) end
 self.sideAt=os.clock()
 self:layout()
end

------------------------------------------------------------------ drag
-- Squares you can press (a tap) or pick up (a drag). pick() returns what is
-- under the finger: {tap=fn, drag={kind, from, model}} (either may be nil).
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
  show(self.heldView,pr.what.drag.model())
  self.held.Rotation=0;self:pop(self.held,1.25)
  self:play('click',{level=.5,pitch=1.5})
 end
 if pr.dragging then
  -- It leans the way it is swung.
  local last=pr.last or at
  pr.lean=((pr.lean or 0)*.7+(at.X-last.X)*.9)
  pr.last=at
  self.held.Position=UDim2.fromOffset(at.X,at.Y)
  self.held.Rotation=math.clamp(pr.lean,-24,24)
  self.hover=self:dropTarget(at)
 end
end
function B:dragEnd(input)
 local pr=self.press
 if not pr then return end
 if input~=pr.input and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 self.press=nil
 if pr.dragging then
  self.held.Visible=false
  local at=self:pointer(input)
  local target=self:dropTarget(at)
  self.hover=nil
  if not self:drop(pr.what.drag,target) then
   self:shake(pr.button);self:play('geode_reject',{level=.3})
  end
 elseif pr.what.tap and os.clock()-pr.at<.6 then
  pr.what.tap()
 end
end
-- What lies under the pointer: a gadget slot (a research drone's), the
-- backpack, or nothing. {slot=key} or {bag=true}.
function B:dropTarget(at)
 local p=at
 if self.side.Visible and self:inside(self.gadgetSlot.button,p) then
  local c=self.cells[self.selected or '']
  if c and c.d.slot then return {slot=c.d.slot,button=self.gadgetSlot.button} end
  return nil
 end
 if self:inside(self.bagFrame,p) then return {bag=true,button=self.bagFrame} end
 for _,c in pairs(self.cells) do
  if c.d.slot and c.button.Parent and self:inside(c.button,p) and self:inside(self.grid,p) then return {slot=c.d.slot,button=c.button} end
 end
 return nil
end
-- Carry it out: locally at once (the profile copy), then to the server.
function B:drop(drag,target)
 if not drag or not target then return false end
 local p=self.ctx.profile()
 if not p then return false end
 if drag.kind==nil then return false end
 local from=drag.from
 local to=target.slot
 if target.bag then to=nil;if from==nil then return true end end
 if to==nil and from==nil then return false end
 if not drag.source then return false end -- (an item, not a formula: it stays in the backpack)
 if from~=nil and from==to then return true end
 local Items=self.ctx.items
 if not Items.move(p,from,to,drag.kind,self:shells(p)) then return false end
 self.ctx.send('SetGadget',{from=from,to=to,kind=drag.kind})
 self:pop(target.button,1.15)
 self:play('parcel_latch',{level=.6,pitch=1.2})
 self:play('crystal_release_tink',{level=.4,pitch=1.4})
 self.dirty=true
 self:refresh()
 return true
end
function B:cellPick(c)
 local d=c.d
 local what={tap=function() self:select(d.key) end}
 local p=self.ctx.profile()
 if d.slot and p then
  local kind=self:gadgets(p)[d.slot]
  if kind then what.drag={kind=kind,from=d.slot,source=true,model=function() return self:itemModel(kind,true) end} end
 end
 return what
end
function B:gadgetPick()
 local c=self.cells[self.selected or '']
 local p=self.ctx.profile()
 if not c or not c.d.slot or not p then return nil end
 local kind=self:gadgets(p)[c.d.slot]
 if not kind then return nil end
 local slot=c.d.slot
 return {drag={kind=kind,from=slot,source=true,model=function() return self:itemModel(kind,true) end},
  tap=function() self:drop({kind=kind,from=slot,source=true},{bag=true,button=self.bagFrame}) end}
end

------------------------------------------------------------------ backpack
function B:bagSquare(i)
 local F=self.F
 local s=self.bag[i]
 if not s then
  local b=F.new('TextButton',self.bagFrame,{Name='Slot'..i,Text='',AutoButtonColor=false,BackgroundColor3=F.C.soot,LayoutOrder=i,ZIndex=4,Selectable=false})
  local face=F.mesh(b,'dusk',{ZIndex=4})
  local v=viewport(b,6,{Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8)})
  local count=F.label(b,'',16,F.C.white,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-5,1,-3),Size=UDim2.fromOffset(30,18),
   TextXAlignment=Enum.TextXAlignment.Right,ZIndex=8})
  s={button=b,face=face,view=v,count=count}
  self:hookDrag(b,function() return self:bagPick(s) end)
  self.bag[i]=s
 end
 return s
end
function B:bagPick(s)
 local e=s.entry
 if not e then return nil end
 local what={}
 if e.source then
  what.drag={kind=e.kind,source=true,model=function() return self:itemModel(e.kind,true) end}
  -- A tap puts it in the drone in the sidebar.
  what.tap=function()
   local c=self.cells[self.selected or '']
   if c and c.d.slot then self:drop(what.drag,{slot=c.d.slot,button=self.gadgetSlot.button})
   else self:shake(s.button);self:play('geode_reject',{level=.3}) end
  end
 else
  what.drag={kind=e.kind,source=false,model=function() return self:itemModel(e.kind,false) end}
 end
 return what
end
function B:bagEntries(p)
 local Items=self.ctx.items
 local list={}
 for _,kind in ipairs(Items.ORDER) do
  for _=1,Items.free(p,kind,self:shells(p)) do table.insert(list,{kind=kind,source=true,key='f'..kind}) end
 end
 for _,kind in ipairs(Items.ORDER) do
  local n=Items.count(p,kind)
  if n>0 then table.insert(list,{kind=kind,source=false,count=n,key='i'..kind}) end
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
 local hasSide=self.selected~=nil and self.cells[self.selected]~=nil
 -- Narrow: the sidebar lies over the grid instead of beside it.
 local over=W<620
 local sw=over and W or SIDE
 self.grid.Position=UDim2.fromOffset(0,top)
 self.grid.Size=UDim2.fromOffset((hasSide and not over) and W-sw or W,TH)
 self.side.Visible=hasSide
 self.side.Size=UDim2.fromOffset(sw,TH)
 local k=hasSide and math.clamp((os.clock()-(self.sideAt or 0))/.01,0,1) or 0
 self.side.Position=UDim2.fromOffset(W-sw,top)
 if hasSide and self.sideAt and os.clock()-self.sideAt<.05 then
  self.side.Position=UDim2.fromOffset(W,top);self.F.tween(self.side,.4,{Position=UDim2.fromOffset(W-sw,top)})
 end
 local _=k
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
 -- On a narrow screen the pips in the head go (they would crowd the close).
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
  if not seen[key] then c.button:Destroy();self.cells[key]=nil;if self.selected==key then self.selected=nil;self:layout() end end
 end
 local gadgets=self:gadgets(p)
 for key,c in pairs(self.cells) do
  local d=c.d
  c.stroke.Thickness=self.selected==key and 3 or 0
  c.badge.Visible=d.slot~=nil
  local kind=d.slot and gadgets[d.slot]
  local item=kind and Items.ITEMS[kind]
  if d.slot then
   c.hole.BackgroundColor3=item and Color3.fromRGB(item.color[1],item.color[2],item.color[3]) or F.C.paper
   c.hole.BackgroundTransparency=item and 0 or .6
  end
  c.kind=kind
 end
 -- The head's pips: one per drone.
 local n=0
 for _,d in ipairs(list) do
  n+=1
  local pip=self.pips:FindFirstChild('P'..n) or F.block(self.pips,F.C.bone,{Name='P'..n,Size=UDim2.fromOffset(10,10),AnchorPoint=Vector2.new(0,.5),ZIndex=5})
  pip.Position=UDim2.new(0,(n-1)*14,.5,0)
  pip.BackgroundColor3=d.key==self.selected and F.VIVID.go or F.C.bone
  pip.BackgroundTransparency=d.key==self.selected and 0 or .4
 end
 for _,pip in ipairs(self.pips:GetChildren()) do
  local i=tonumber(string.match(pip.Name,'^P(%d+)$'))
  if i and i>n then pip:Destroy() end
 end
 -- The sidebar's slots.
 local c=self.cells[self.selected or '']
 if c then
  local d=c.d
  if self.shellFor~=d.key then self.shellFor=d.key;show(self.shellSlot.view,self:droneModel(d)) end
  local kind=d.slot and gadgets[d.slot] or nil
  if self.gadgetShows~=(d.key..':'..tostring(kind)) then
   self.gadgetShows=d.key..':'..tostring(kind)
   show(self.gadgetSlot.view,kind and self:itemModel(kind,true) or nil)
   if kind then self:pop(self.gadgetSlot.button,1.12) end
  end
  self.gadgetCross.Visible=d.slot==nil
  self.gadgetSlot.inner.BackgroundTransparency=d.slot and .35 or .7
 end
 -- The backpack: its things first, then empty squares to fill the rows.
 local entries=self:bagEntries(p)
 local cols=self.bagCols or 8
 local total=math.max(#entries,cols*(self.bagRows or 2))
 total=math.ceil(total/cols)*cols
 for i=1,math.max(total,#self.bag) do
  local s=self:bagSquare(i)
  local e=entries[i]
  s.button.Visible=i<=total
  local key=e and (e.key..':'..i) or nil
  if s.key~=key then
   s.key=key;s.entry=e
   show(s.view,e and self:itemModel(e.kind,e.source) or nil)
   if e then self:pop(s.button,1.1) end
  end
  s.entry=e
  s.count.Text=(e and not e.source and e.count>1) and tostring(e.count) or ''
  s.face.ImageTransparency=e and 0 or .55
  s.button.BackgroundTransparency=e and 0 or .45
 end
end

------------------------------------------------------------------ frame
function B:update()
 if not self.open then return end
 local now=os.clock()
 if now>=(self.refreshAt or 0) then self.refreshAt=now+.25;self:refresh() end
 local Items=self.ctx.items
 for _,c in pairs(self.cells) do
  turn(c.view,now)
  -- A research drone's copy: its bar.
  local conf=c.d.conf
  if c.d.slot and conf then
   local r=c.kind and (conf:GetAttribute('Research') or 0) or 0
   c.bar.Visible=c.kind~=nil
   c.bar.Size=UDim2.new(r,-12*r,0,4)
   local ready=conf:GetAttribute('State')=='Ready'
   c.bar.BackgroundColor3=ready and self.F.VIVID.cash or self.F.VIVID.go
  end
 end
 turn(self.big,now,.3)
 turn(self.shellSlot.view,now)
 turn(self.gadgetSlot.view,now)
 for _,s in ipairs(self.bag) do if s.button.Visible then turn(s.view,now) end end
 if self.held.Visible then turn(self.heldView,now) end
 -- The gadget slot's bar, and a glow while something you hold can go in.
 local c=self.cells[self.selected or '']
 local conf=c and c.d.conf
 local r=(c and c.d.slot and c.kind and conf) and (conf:GetAttribute('Research') or 0) or 0
 self.gadgetBar.Size=UDim2.new(r,-8*r,0,6)
 local pr=self.press
 local holding=pr and pr.dragging and pr.what.drag and pr.what.drag.source
 local glow=holding and .5+.5*math.sin(now*10) or 0
 self.gadgetSlot.button.BackgroundColor3=(holding and c and c.d.slot) and self.F.C.coal:Lerp(self.F.VIVID.go,glow) or self.F.C.coal
 for _,cell in pairs(self.cells) do
  local target=self.hover and self.hover.button==cell.button
  cell.button.BackgroundTransparency=target and 0 or .3
  if holding and cell.d.slot then cell.badge.BackgroundColor3=SOOT:Lerp(self.F.VIVID.go,glow) else cell.badge.BackgroundColor3=SOOT end
 end
 self.bagFrame.BackgroundTransparency=(self.hover and self.hover.bag) and .1 or .3
 local _=Items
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
 self:layout()
 self.veil.BackgroundTransparency=1;F.tween(self.veil,.35,{BackgroundTransparency=.7});F.blur(true,.35)
 self.panel.Position=UDim2.new(.5,0,.5,24);F.tween(self.panel,.32,{Position=UDim2.fromScale(.5,.5)})
 -- (Fresh copies of the drones as they are now.)
 for _,c in pairs(self.cells) do c.button:Destroy() end
 table.clear(self.cells)
 self.shellFor=nil;self.gadgetShows=nil
 local was=self.selected
 self.selected=nil
 self:refresh()
 -- (The drone you had open, else the first.)
 local first=self:drones(p)[1]
 local pick=(was and self.cells[was]) and was or (first and first.key)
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
