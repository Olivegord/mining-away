-- The research station's screen (owner, Dec 8: "you unlock the research
-- station in the hub. this has slots in a ui you open and you can drag in
-- the researhc thing. on like a 5 min timer it generates that thing for you
-- and then you cna take it and it goes into you inventory"; Items.lab, the
-- server's Lab action, ShopStands.researchStation). It opens at the station
-- (Interaction 'Research') and closes when you walk away.
--   * CHAMBERS: one card a chamber you own (Shops 'chamber'). Drag a formula
--     onto one and it starts: the formula's vial stands in it, the item it
--     makes under it, a pill meter and the time left. A full rack holds it
--     at done (RACK FULL in red). Drag a chamber onto another to swap them;
--     its small x takes the formula out (its time is lost). While you own
--     fewer than Items.LAB_MAX, a pale card says more are sold in the shops.
--   * FORMULAS: the formulas you hold and no chamber or research drone has,
--     one square a kind with its count. Drag one to a chamber, or tap it for
--     the first empty one.
--   * RACK: what the station has made, one square each, as many places as
--     the rack holds (Shops 'rack'). Tap one to take it, or TAKE ALL; what
--     your toolbar has no room for stays.
-- The soft kit (Flat): a title bar with its name, rounded cards, words big
-- or tiny, nothing glows; viewports stand still. Changes apply to the
-- profile copy at once and go to the server (Lab {op ...}).
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local L={};L.__index=L

local SHEET_W,SHEET_H=1000,620
local MIN_W,MAX_W=1000,1320
local BAR_H=64
local TOP=BAR_H+14
local RACK_W=304
local CARD_W,CARD_H=156,282 -- (232 until Dec 9: the dust button under the time)
local SQUARE=104
local RACK_CELL=66
local GAP=12
local RADIUS=18
local DIV_H=28
local INK=Color3.fromRGB(24,22,30)
local SOFT=Color3.fromRGB(96,90,104)
local GREY=Color3.fromRGB(214,210,206)
local GLASS=Color3.fromRGB(220,236,232)
local SOOT=Color3.fromRGB(70,66,66)
local GREEN=Color3.fromRGB(96,200,120)
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
local function clock(s)
 s=math.max(0,math.ceil(s))
 return string.format('%d:%02d',math.floor(s/60),s%60)
end

------------------------------------------------------------------ 3d
local function block(parent,size,color,cf,material,transparency)
 local p=Instance.new('Part');p.Anchored=true;p.CanCollide=false;p.CastShadow=false;p.Size=size;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Transparency=transparency or 0;p.CFrame=cf or CFrame.new()
 p.Parent=parent
 return p
end
-- A formula's vial (as the bay draws it), or an empty one (color nil).
local function vial(color)
 local m=Instance.new('Model')
 block(m,Vector3.new(1.1,1.6,1.1),GLASS,CFrame.new(),Enum.Material.Glass,.55)
 if color then
  block(m,Vector3.new(.8,1.15,.8),color,CFrame.new(0,-.15,0),Enum.Material.Neon)
  block(m,Vector3.new(.86,.08,.86),color:Lerp(Color3.new(1,1,1),.5),CFrame.new(0,.44,0),Enum.Material.Neon)
 end
 block(m,Vector3.new(1.25,.3,1.25),SOOT,CFrame.new(0,.92,0))
 return m
end

------------------------------------------------------------------ build
function L.new(ctx)
 local F=ctx.flat
 local self=setmetatable({ctx=ctx,F=F,cards={},squares={},racks={},open=false},L)
 local gui=F.new('ScreenGui',ctx.parent,{Name='ResearchStation',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,
  ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 self.gui=gui
 local veil=F.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=F.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 veil.Activated:Connect(function(input)
  local at=input and Vector2.new(input.Position.X,input.Position.Y)
  if at and not self:inside(self.panel,at,8) then self:close() end
 end)
 self.veil=veil
 local panel=F.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(SHEET_W,SHEET_H),
  BackgroundTransparency=1,ZIndex=2})
 self.panel=panel
 self.scale=F.new('UIScale',panel,{})
 -- The title bar, in the station's green: its name and what to do.
 local bar=F.bar(panel,GREEN,{Name='Bar',Size=UDim2.new(1,-72,0,BAR_H),ZIndex=3})
 self.title=F.barText(bar.root,'RESEARCH STATION',34,{Name='Title',Position=UDim2.fromOffset(20,0),Size=UDim2.new(0,360,1,0)})
 self.hint=F.barText(bar.root,'Drag a formula into a chamber',20,{Name='Hint',Position=UDim2.fromOffset(390,0),Size=UDim2.new(1,-406,1,0),
  TextXAlignment=Enum.TextXAlignment.Right})
 local close=F.button(panel,{size=UDim2.fromOffset(BAR_H,BAR_H),color=F.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=F.cross(close.root,F.C.bone,3);x.Position=UDim2.new(.5,0,.5,0);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
 -- The left: chambers, then formulas, one scrolling column.
 local left=F.new('ScrollingFrame',panel,{Name='Left',BackgroundTransparency=1,ZIndex=3,ScrollingDirection=Enum.ScrollingDirection.Y,
  Position=UDim2.fromOffset(0,TOP),Size=UDim2.fromOffset(SHEET_W-RACK_W-24,SHEET_H-TOP),ScrollBarThickness=6,ScrollBarImageColor3=SOFT,
  CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false,VerticalScrollBarInset=Enum.ScrollBarInset.Always})
 F.new('UIListLayout',left,{Padding=UDim.new(0,14),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',left,{PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,10),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,16)})
 self.left=left
 local function section(parent,key,caption,order,cell)
  local sec=F.new('Frame',parent,{Name=key,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order,ZIndex=3})
  F.new('UIListLayout',sec,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
  local div=F.new('Frame',sec,{Name='Divider',Size=UDim2.new(1,0,0,DIV_H),BackgroundTransparency=1,LayoutOrder=1,ZIndex=4})
  local cap=F.text(div,caption,20,INK,{Name='Caption',FontFace=F.HEAVY,AutomaticSize=Enum.AutomaticSize.X,Position=UDim2.fromOffset(4,0),Size=UDim2.new(0,0,1,0),ZIndex=5})
  local line=F.new('Frame',div,{Name='Line',BackgroundColor3=INK,BackgroundTransparency=.55,BorderSizePixel=0,AnchorPoint=Vector2.new(0,.5),
   Position=UDim2.new(0,4,.5,0),Size=UDim2.new(1,-8,0,2),ZIndex=4})
  local function fit() local x=cap.AbsoluteSize.X/math.max(.05,self.scale.Scale);line.Position=UDim2.new(0,x+16,.5,0);line.Size=UDim2.new(1,-(x+20),0,2) end
  cap:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit);fit()
  local grid=F.new('Frame',sec,{Name='Squares',BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=2,ZIndex=3})
  F.new('UIGridLayout',grid,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=cell,SortOrder=Enum.SortOrder.LayoutOrder})
  F.new('UIPadding',grid,{PaddingLeft=UDim.new(0,4),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4)})
  local empty=F.text(sec,'',20,SOFT,{Name='Empty',FontFace=F.SANS_BOLD,Size=UDim2.new(1,-16,0,28),LayoutOrder=3,TextWrapped=true,Visible=false,ZIndex=4})
  return {section=sec,caption=cap,grid=grid,empty=empty}
 end
 self.chambers=section(left,'Chambers','CHAMBERS',1,UDim2.fromOffset(CARD_W,CARD_H))
 self.formulas=section(left,'Formulas','FORMULAS',2,UDim2.fromOffset(SQUARE,SQUARE))
 -- The right: the rack and the one button.
 local right=F.new('Frame',panel,{Name='Right',BackgroundTransparency=1,Position=UDim2.fromOffset(SHEET_W-RACK_W,TOP),Size=UDim2.fromOffset(RACK_W,SHEET_H-TOP),ZIndex=3})
 self.right=right
 local rack=section(right,'Rack','RACK',1,UDim2.fromOffset(RACK_CELL,RACK_CELL))
 rack.section.Size=UDim2.new(1,0,0,0)
 self.rack=rack
 self.take=F.button(right,{text='TAKE ALL',textSize=26,size=UDim2.fromOffset(RACK_W,64),mesh='mint',font=F.HEAVY,onClick=function() self:takeAll() end})
 self.take.root.Name='TakeAll';self.take.root.AnchorPoint=Vector2.new(0,1);self.take.root.Position=UDim2.new(0,0,1,0);self.take.root.ZIndex=4
 F.new('UIScale',self.take.root,{})
 self.rackNote=F.text(right,'',18,SOFT,{Name='Note',FontFace=F.SANS_BOLD,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,4,1,-74),Size=UDim2.new(1,-8,0,48),
  TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Bottom,ZIndex=4})
 -- What you drag: its vial, rimmed in white.
 local Bay=ctx.bay
 local held=F.new('Frame',gui,{Name='Held',BackgroundTransparency=1,Size=UDim2.fromOffset(96,96),AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=40})
 F.new('UIScale',held,{})
 self.held=held;self.heldView=Bay.viewport(held,42)
 UIS.InputBegan:Connect(function(input)
  if self.open and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then self:close() end
 end)
 UIS.InputChanged:Connect(function(input) self:dragMove(input) end)
 UIS.InputEnded:Connect(function(input) self:dragEnd(input) end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if self.open then self:layout() end end)
 -- A made item pulses the rack (server MA_LabMade 'kind|serial|count').
 local me=Players.LocalPlayer
 if me then me:GetAttributeChangedSignal('MA_LabMade'):Connect(function() self.madeAt=os.clock();if self.open then self:play('crystal_release_tink',{level=.4,pitch=1.5}) end end) end
 return self
end
function L:inside(o,point,slack)
 local p,s=o.AbsolutePosition,o.AbsoluteSize
 local k=slack or 0
 return o.Visible and point.X>=p.X-k and point.X<=p.X+s.X+k and point.Y>=p.Y-k and point.Y<=p.Y+s.Y+k
end
function L:play(name,opts) if self.ctx.audio then self.ctx.audio:play(name,nil,opts) end end
function L:pop(o,k)
 local s=o:FindFirstChildOfClass('UIScale') or self.F.new('UIScale',o,{})
 s.Scale=k or 1.06;self.F.tween(s,.4,{Scale=1})
end
function L:nudge(o)
 if not o or o:GetAttribute('Nudging') then return end
 o:SetAttribute('Nudging',true)
 local base=o.Position
 for i,dx in ipairs({-5,4,-2,0}) do
  task.delay(.035*i,function()
   if o.Parent then o.Position=base+UDim2.fromOffset(dx,0) end
   if dx==0 then o:SetAttribute('Nudging',nil) end
  end)
 end
end
function L:refuse(o) self:nudge(o);self:play('geode_reject',{level=.25}) end

------------------------------------------------------------------ data
function L:gear(p)
 local Shops=self.ctx.shops
 return self.ctx.items.gearShells(function(id) return Shops.gearLevel(p,id) end,p.introNoFree)
end
function L:size(p)
 local Shops=self.ctx.shops
 return Shops.gearValue(p,'chamber'),Shops.gearValue(p,'rack')
end
-- The station as the profile has it (a copy laid out for your chambers).
function L:state(p)
 local Items=self.ctx.items
 local chambers,rack=self:size(p)
 local lab=type(p.items)=='table' and type(p.items.lab)=='table' and p.items.lab or {}
 local slots={}
 for i=1,chambers do
  local s=type(lab.slots)=='table' and lab.slots[i]
  slots[i]=type(s)=='table' and s.k and Items.ITEMS[s.k] and s or {}
 end
 local out={}
 for i,k in ipairs(type(lab.out)=='table' and lab.out or {}) do if Items.ITEMS[k] then out[i]=k end end
 return slots,out,chambers,rack
end

------------------------------------------------------------------ squares
-- A card's face: grey paper, the colour rising from its foot and round its
-- edge (the bay's squares), the soft depth.
local function face(F,b,color)
 local foot=b:FindFirstChild('Foot')
 if not foot then
  F.round(b,RADIUS)
  F.vivid(b,GREY,true)
  foot=F.new('Frame',b,{Name='Foot',BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=b.ZIndex,Active=false})
  F.fillCorner(foot,b)
  F.new('UIGradient',foot,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,.94),
   NumberSequenceKeypoint.new(.7,.66),NumberSequenceKeypoint.new(1,.18)})})
  local edge=F.new('Frame',b,{Name='ColorEdge',BackgroundTransparency=1,Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),ZIndex=b.ZIndex+1,Active=false})
  F.round(edge,RADIUS-6)
  F.new('UIStroke',edge,{Name='Line',Thickness=3,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  F.depth(b,{pattern=false,color=GREY,line=1.5})
 end
 foot.BackgroundColor3=color or GREY;foot.Visible=color~=nil
 local edge=b:FindFirstChild('ColorEdge')
 if edge then edge.Line.Color=color or GREY;edge.Line.Transparency=color and 0 or 1 end
end
-- A view of a vial (Bay.viewport: still, ink rim).
function L:vialView(parent,props,color)
 local Bay=self.ctx.bay
 local v=Bay.viewport(parent,parent.ZIndex+2,props)
 Bay.show(v,vial(color))
 Bay.rim(v,self.F.INK,0)
 Bay.turn(v,0,.3)
 return v
end
function L:card(i)
 local F=self.F
 local c=self.cards[i]
 if c then return c end
 local b=F.new('TextButton',self.chambers.grid,{Name='Chamber'..i,Text='',AutoButtonColor=false,BackgroundColor3=GREY,ZIndex=4,Selectable=false,LayoutOrder=i})
 face(F,b,nil)
 local num=F.text(b,'CHAMBER '..i,16,SOFT,{Name='Number',FontFace=F.HEAVY,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-50,0,20),ZIndex=8})
 local holder=F.new('Frame',b,{Name='Vial',BackgroundTransparency=1,Position=UDim2.fromOffset(22,30),Size=UDim2.new(1,-44,0,104),ZIndex=6})
 local name=F.text(b,'',18,INK,{Name='Item',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,138),Size=UDim2.new(1,-16,0,22),
  TextScaled=true,ZIndex=8})
 F.new('UITextSizeConstraint',name,{MaxTextSize=18,MinTextSize=12})
 local meter=F.meter(b,{Position=UDim2.fromOffset(16,170),Size=UDim2.new(1,-32,0,10),ZIndex=8},{height=10,colors={F.VIVID.go,F.VIVID.go:Lerp(Color3.new(1,1,1),.35)}})
 local time=F.text(b,'',26,INK,{Name='Time',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,188),Size=UDim2.new(1,-16,0,32),ZIndex=8})
 local empty=F.text(b,'DRAG A\nFORMULA\nHERE',18,SOFT,{Name='Empty',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,150),
  Size=UDim2.new(1,-16,0,66),ZIndex=8})
 -- Its formula out (the time is lost): a small x, top right.
 local out=F.new('TextButton',b,{Name='Out',Text='',AutoButtonColor=false,BackgroundColor3=F.C.soot,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-8,0,8),Size=UDim2.fromOffset(26,26),ZIndex=9,Selectable=false})
 F.round(out,'pill')
 do local x=F.cross(out,F.C.bone,2);x.Position=UDim2.fromScale(.5,.5);x.Size=UDim2.fromOffset(12,12);x.ZIndex=10
  for _,k in ipairs(x:GetChildren()) do k.ZIndex=10 end end
 out.Activated:Connect(function() self:takeOut(i) end)
 -- Dust finishes the print now (owner, Dec 9: "make sure dust has a use";
 -- Shops.dustFinishCost, paid from your biggest pile): a pill in that
 -- dust's colour, what it costs under its words. Grey when no pile covers it.
 local dust=F.new('TextButton',b,{Name='Dust',Text='',AutoButtonColor=false,BackgroundColor3=GREY,AnchorPoint=Vector2.new(.5,0),
  Position=UDim2.new(.5,0,0,226),Size=UDim2.new(1,-20,0,46),ZIndex=9,Selectable=false,Visible=false})
 F.round(dust,'pill')
 local dustTop=F.text(dust,'FINISH NOW',17,INK,{Name='Word',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,4),Size=UDim2.new(1,0,0,22),ZIndex=10})
 local dustCost=F.text(dust,'',13,INK,{Name='Cost',FontFace=F.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,24),Size=UDim2.new(1,0,0,16),ZIndex=10})
 dust.Activated:Connect(function() self:dustFinish(i,dust) end)
 -- Where what you hold can go: a green ring.
 local mark=F.new('Frame',b,{Name='Ring',BackgroundTransparency=1,Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),ZIndex=11,Visible=false})
 F.round(mark,RADIUS-4)
 local ring=F.new('UIStroke',mark,{Thickness=4,Color=F.VIVID.go,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 F.new('UIScale',b,{})
 c={button=b,num=num,holder=holder,name=name,meter=meter,time=time,empty=empty,out=out,mark=mark,ring=ring,index=i,dust=dust,dustTop=dustTop,dustCost=dustCost}
 self:hookDrag(b,function()
  local p=self.ctx.profile()
  local slots=p and self:state(p)
  local s=slots and slots[i]
  if s and s.k then return {drag={kind=s.k,from=i}} end
  return nil
 end)
 self.cards[i]=c
 return c
end
-- The pale card that says where more chambers come from.
function L:moreCard()
 local F=self.F
 if self.more then return self.more end
 local b=F.new('Frame',self.chambers.grid,{Name='More',BackgroundColor3=F.C.paper,BackgroundTransparency=.35,ZIndex=4,LayoutOrder=99})
 F.round(b,RADIUS)
 F.hairline(b,2,INK,.75)
 F.text(b,'+',64,SOFT,{Name='Plus',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,0,70),ZIndex=5})
 F.text(b,'MORE\nCHAMBERS\nIN THE SHOPS',16,SOFT,{Name='Words',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,130),
  Size=UDim2.new(1,-16,0,66),ZIndex=5})
 self.more=b
 return b
end
function L:square(kind)
 local F=self.F
 local s=self.squares[kind]
 if s then return s end
 local item=self.ctx.items.ITEMS[kind]
 local color=rgb(item.color)
 local b=F.new('TextButton',self.formulas.grid,{Name=kind,Text='',AutoButtonColor=false,BackgroundColor3=GREY,ZIndex=4,Selectable=false})
 face(F,b,color)
 local v=self:vialView(b,{Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-20,1,-34)},color)
 local name=F.text(b,string.upper(item.short),16,Color3.new(1,1,1),{Name='Name',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,
  Position=UDim2.new(0,4,1,-28),Size=UDim2.new(1,-8,0,20),ZIndex=8})
 F.depthText(name,true)
 local count=F.text(b,'',18,INK,{Name='Count',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-10,0,6),Size=UDim2.fromOffset(40,20),ZIndex=8})
 F.new('UIScale',b,{})
 s={button=b,view=v,name=name,count=count,kind=kind,seed=math.random()*6}
 self:hookDrag(b,function() return {drag={kind=kind},tap=function() self:putFirst(kind,b) end} end)
 self.squares[kind]=s
 return s
end
function L:rackCell(i)
 local F=self.F
 local r=self.racks[i]
 if r then return r end
 local b=F.new('TextButton',self.rack.grid,{Name='Rack'..i,Text='',AutoButtonColor=false,BackgroundColor3=F.C.paper,ZIndex=4,Selectable=false,LayoutOrder=i})
 F.round(b,14)
 local fill=F.block(b,GREY,{Name='Fill',Size=UDim2.fromScale(1,1),ZIndex=5,Visible=false})
 F.round(fill,14)
 local shine=F.vivid(fill,GREY,true)
 local name=F.text(b,'',16,Color3.new(1,1,1),{Name='Name',FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=7})
 F.depthText(name,true)
 local line=F.new('UIStroke',b,{Name='Line',Color=INK,Thickness=1.5,Transparency=.7,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 F.new('UIScale',b,{})
 b.Activated:Connect(function() self:takeOne(i,b) end)
 r={button=b,fill=fill,shine=shine,name=name,line=line}
 self.racks[i]=r
 return r
end

------------------------------------------------------------------ paint
function L:refresh()
 local p=self.ctx.profile()
 if not p then return end
 local Items=self.ctx.items
 local slots,out,chambers,rack=self:state(p)
 self.slots,self.out,self.chamberCount,self.rackSize=slots,out,chambers,rack
 -- Chambers.
 for i=1,math.max(chambers,#self.cards) do
  local c=self:card(i)
  c.button.Visible=i<=chambers
  local s=slots[i]
  local kind=s and s.k
  if c.shown~=(kind or false) then
   c.shown=kind or false
   if c.view then c.view.holder:Destroy();c.view=nil end
   local item=kind and Items.ITEMS[kind]
   local color=item and rgb(item.color) or nil
   face(self.F,c.button,color)
   c.view=self:vialView(c.holder,{Size=UDim2.fromScale(1,1)},color)
   c.name.Text=item and string.upper(item.name) or ''
   c.name.Visible=item~=nil;c.meter.root.Visible=item~=nil;c.time.Visible=item~=nil;c.out.Visible=item~=nil
   c.empty.Visible=item==nil
  end
 end
 local more=self:moreCard()
 more.Visible=chambers<Items.LAB_MAX
 self.chambers.caption.Text='CHAMBERS '..chambers
 -- Formulas in the backpack.
 local gear=self:gear(p)
 local any=false
 for _,kind in ipairs(Items.ORDER) do
  local n=Items.free(p,kind,gear)
  local have=Items.sources(p,kind)>0
  if have or self.squares[kind] then
   local s=self:square(kind)
   s.button.Visible=n>0
   s.count.Text=n>1 and ('×'..n) or ''
   s.button.LayoutOrder=table.find(Items.ORDER,kind) or 9
   any=any or n>0
  end
 end
 self.formulas.empty.Visible=not any
 self.formulas.empty.Text='Every formula you hold is in a chamber or a research drone. Geodes give more'
 -- The rack.
 for i=1,math.max(rack,#self.racks) do
  local r=self:rackCell(i)
  r.button.Visible=i<=rack
  local kind=out[i]
  local item=kind and Items.ITEMS[kind]
  r.fill.Visible=item~=nil
  if item then
   local color=rgb(item.color)
   r.fill.BackgroundColor3=color;r.shine.ImageColor3=color
   r.name.Text=string.upper(item.short)
  else r.name.Text='' end
  r.line.Transparency=item and 1 or .7
 end
 self.rack.caption.Text='RACK '..#out..'/'..rack
 self.take.set(nil,nil,nil,#out>0)
 local full=#out>=rack
 self.rackNote.Text=full and 'The rack is full: the chambers wait until you take something' or (#out==0 and 'What the chambers make waits here' or '')
 self.rackNote.TextColor3=full and self.F.TAG_INK.strain or SOFT
end
function L:layout()
 local v,short=self.F.view(self.gui)
 -- (Owner, Dec 10: "optimize all ui for phone". Both sides scroll, so on a
 -- phone on its side the sheet is 440 high and drawn at about .72, not
 -- 620 at .51.)
 local SHEET_H=short and 440 or SHEET_H
 local k=math.min(1,(v.X-24)/MIN_W,(v.Y-(short and 66 or 72))/SHEET_H)
 self.scale.Scale=k
 local W=math.floor(math.clamp((v.X-40)/k,MIN_W,MAX_W))
 self.panel.Size=UDim2.fromOffset(W,SHEET_H)
 self.left.Size=UDim2.fromOffset(W-RACK_W-24,SHEET_H-TOP)
 self.right.Position=UDim2.fromOffset(W-RACK_W,TOP)
 self.right.Size=UDim2.fromOffset(RACK_W,SHEET_H-TOP)
end

------------------------------------------------------------------ actions
function L:send(payload)
 self.ctx.send('Lab',payload)
 self:refresh()
end
function L:now() return workspace:GetServerTimeNow() end
-- A formula into chamber `to` (from the backpack, or chamber `from`).
function L:drop(t,to,button)
 local p=self.ctx.profile()
 if not p or not t then return false end
 local Items=self.ctx.items
 local chambers=self:size(p)
 if t.from==nil then
  if not Items.labMove(p,'put',nil,to,t.kind,self:now(),chambers,self:gear(p)) then return false end
  self.ctx.send('Lab',{op='put',kind=t.kind,to=to})
 else
  if t.from==to then return true end
  if not Items.labMove(p,'move',t.from,to,nil,self:now(),chambers,self:gear(p)) then return false end
  self.ctx.send('Lab',{op='move',from=t.from,to=to})
 end
 if button then self:pop(button,1.05) end
 self:play('parcel_latch',{level=.5,pitch=1.15})
 self:play('crystal_release_tink',{level=.35,pitch=1.4})
 self:refresh()
 return true
end
function L:takeOut(i)
 local p=self.ctx.profile()
 if not p then return end
 local chambers=self:size(p)
 if not self.ctx.items.labMove(p,'out',i,nil,nil,self:now(),chambers,self:gear(p)) then return end
 self.ctx.send('Lab',{op='out',from=i})
 self:play('click',{level=.5,pitch=.9})
 self:refresh()
end
-- A tap on a formula: into the first empty chamber.
function L:putFirst(kind,button)
 local slots=self.slots or {}
 for i=1,#slots do
  if not slots[i].k then
   if self:drop({kind=kind},i,self.cards[i] and self.cards[i].button) then return end
  end
 end
 self:refuse(button)
end
function L:takeOne(i,button)
 local p=self.ctx.profile()
 if not p or not (self.out and self.out[i]) then return end
 local taken=self.ctx.items.labTake(p,i)
 if #taken==0 then self:refuse(button);self.ctx.notify('No room in your toolbar for that');return end
 self.ctx.send('Lab',{op='take',at=i})
 self:pop(self.rack.grid,1.03)
 self:play('crystal_release_tink',{level=.45,pitch=1.2})
 self:refresh()
end
function L:takeAll()
 local p=self.ctx.profile()
 if not p or not (self.out and #self.out>0) then return end
 local taken=self.ctx.items.labTake(p,nil)
 if #taken==0 then self:refuse(self.take.root);self.ctx.notify('No room in your toolbar for these');return end
 self.ctx.send('Lab',{op='take'})
 self:pop(self.take.root,1.04)
 self:play('parcel_latch',{level=.5,pitch=1.3})
 self:refresh()
end

------------------------------------------------------------------ drag
function L:hookDrag(button,pick)
 button.InputBegan:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  if self.press then return end
  local what=pick()
  if not what then return end
  self.press={input=input,start=Vector2.new(input.Position.X,input.Position.Y),what=what,button=button,at=os.clock()}
 end)
end
-- What lies under the pointer: a chamber's index, 'bag' (the formulas), or nil.
function L:dropTarget(at)
 for i,c in ipairs(self.cards) do
  if i<=(self.chamberCount or 0) and c.button.Visible and self:inside(c.button,at,6) then return i,c.button end
 end
 if self:inside(self.formulas.section,at) then return 'bag' end
 return nil
end
function L:dragMove(input)
 local pr=self.press
 if not pr then return end
 if input.UserInputType~=Enum.UserInputType.MouseMovement and input~=pr.input then return end
 local at=Vector2.new(input.Position.X,input.Position.Y)
 if not pr.dragging and pr.what.drag and (at-pr.start).Magnitude>6 then
  pr.dragging=true
  self.left.ScrollingEnabled=false
  self.held.Visible=true
  local item=self.ctx.items.ITEMS[pr.what.drag.kind]
  local Bay=self.ctx.bay
  Bay.show(self.heldView,vial(item and rgb(item.color) or GREEN))
  Bay.rim(self.heldView,Color3.new(1,1,1),.15)
  Bay.turn(self.heldView,0,.3)
  local s=self.held:FindFirstChildOfClass('UIScale');s.Scale=.8;self.F.tween(s,.25,{Scale=1})
  self:play('click',{level=.4,pitch=1.4})
 end
 if pr.dragging then
  local origin=self.gui.AbsolutePosition
  self.held.Position=UDim2.fromOffset(at.X-origin.X,at.Y-origin.Y)
  self.hover=self:dropTarget(at)
 end
end
function L:dragEnd(input)
 local pr=self.press
 if not pr then return end
 if input~=pr.input and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 self.press=nil
 if pr.dragging then
  self.held.Visible=false
  self.left.ScrollingEnabled=true
  local target,button=self:dropTarget(Vector2.new(input.Position.X,input.Position.Y))
  self.hover=nil
  local t=pr.what.drag
  if target=='bag' then
   if t.from then self:takeOut(t.from) end
  elseif type(target)=='number' then
   if not self:drop(t,target,button) then self:refuse(pr.button) end
  else self:refuse(pr.button) end
 elseif pr.what.tap and os.clock()-pr.at<.6 then
  pr.what.tap()
 end
end

------------------------------------------------------------------ frame
function L:near()
 local st=self.station
 local me=Players.LocalPlayer
 local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
 return not (st and st.Parent and root) or (root.Position-st.Position).Magnitude<30
end
function L:update()
 if not self.open then return end
 local now=os.clock()
 if now>=(self.refreshAt or 0) then
  self.refreshAt=now+.3;self:refresh()
  if not self.closing and not self:near() then self:close();return end
 end
 local Items=self.ctx.items
 local t=self:now()
 local full=self.out and self.rackSize and #self.out>=self.rackSize
 for i,c in ipairs(self.cards) do
  local s=self.slots and self.slots[i]
  if not (s and s.k and c.button.Visible) and c.dust then c.dust.Visible=false end
  if s and s.k and c.button.Visible then
   local done,left=Items.labProgress(s,t)
   c.meter.set(done)
   if done>=1 then
    c.time.Text=full and 'RACK FULL' or 'DONE'
    c.time.TextColor3=full and self.F.TAG_INK.strain or self.F.TAG_INK.go
    c.time.TextSize=full and 20 or 26
   else
    c.time.Text=clock(left);c.time.TextColor3=INK;c.time.TextSize=26
   end
   self:dustButton(c,done<1 and not full and left or nil)
  end
 end
 -- While you hold a formula, the chambers it can go in wear a green ring.
 local pr=self.press
 local holding=pr and pr.dragging and pr.what.drag or nil
 local glow=holding and .5+.5*math.sin(now*6) or 0
 for i,c in ipairs(self.cards) do
  local can=holding~=nil and holding.from~=i
  c.mark.Visible=can
  c.ring.Thickness=can and (self.hover==i and 7 or 4+math.floor(glow*2+.5)) or 4
 end
 self.formulas.caption.TextColor3=(holding and holding.from and self.hover=='bag') and self.F.VIVID.go:Lerp(INK,.3) or INK
 -- Something just made: the rack's caption lifts.
 if self.madeAt and now-self.madeAt<.1 then self.madeAt=nil;self:refresh();self:pop(self.rack.grid,1.05) end
end
-- A chamber's dust button: what finishing it costs now and from which pile
-- (`left`: seconds still to go; nil hides it).
function L:dustButton(c,left)
 local Shops=self.ctx.shops
 if not left or not Shops or not Shops.dustFinishCost then c.dust.Visible=false;return end
 local p=self.ctx.profile()
 local need=Shops.dustFinishCost(left)
 local ore=p and Shops.dustPayer(p,need)
 c.dust.Visible=true
 c.dustNeed=need;c.dustOre=ore
 if ore then
  local d=Shops.DUST[ore]
  local color=rgb(d.color)
  c.dust.BackgroundColor3=color:Lerp(Color3.new(1,1,1),.18)
  local on=self.F.onColor and self.F.onColor(color) or INK
  c.dustTop.TextColor3=on;c.dustCost.TextColor3=on
  c.dustCost.Text=need..' '..string.upper(d.name)..' DUST'
 else
  c.dust.BackgroundColor3=GREY
  c.dustTop.TextColor3=SOFT;c.dustCost.TextColor3=SOFT
  c.dustCost.Text='NEEDS '..need..' DUST'
 end
end
function L:dustFinish(i,button)
 local c=self.cards[i]
 if not c or not c.dustOre then self:refuse(button);return end
 self:pop(button,1.12)
 self:play('crystal_release_tink',{level=.5,pitch=1.2})
 self.ctx.send('Lab',{op='dust',from=i})
end
function L:isOpen() return self.open end
function L:openLab(station)
 local p=self.ctx.profile()
 if not p or self.open then return end
 local F=self.F
 self.station=station
 self.open=true;self.gui.Enabled=true
 self.left.CanvasPosition=Vector2.zero
 self:layout()
 self:refresh()
 self.veil.BackgroundTransparency=1;F.tween(self.veil,.35,{BackgroundTransparency=.35});F.blur(true,.35)
 self.panel.Position=UDim2.new(.5,0,.5,18);F.tween(self.panel,.28,{Position=UDim2.fromScale(.5,.5)})
 -- (They come up one after another.)
 for i,c in ipairs(self.cards) do
  local s=c.button:FindFirstChildOfClass('UIScale')
  if s then s.Scale=.88;task.delay(.04*i,function() if c.button.Parent then F.tween(s,.35,{Scale=1},Enum.EasingStyle.Back) end end) end
 end
 self:play('click',{level=.6,pitch=1})
 if self.ctx.onVisibility then self.ctx.onVisibility() end
end
function L:close()
 if not self.open or self.closing then return end
 local F=self.F
 self.closing=true
 self.press=nil;self.held.Visible=false;self.hover=nil;self.left.ScrollingEnabled=true
 F.tween(self.veil,.14,{BackgroundTransparency=1});F.blur(false,.2)
 F.tween(self.panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
  self.gui.Enabled=false;self.open=false;self.closing=false;self.panel.Position=UDim2.fromScale(.5,.5)
  if self.ctx.onVisibility then self.ctx.onVisibility() end
 end)
 self:play('click',{level=.45,pitch=.8})
end
return L
