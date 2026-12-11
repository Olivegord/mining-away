-- The Deco Shop and building on your plot (Shops.Decor; owner, Dec 8:
-- "get some decorations like potted plants ... also add a rotating deco
-- shop like grow a garden").
--
-- The shop (the pink greenhouse in the hub, E): over the blurred world its
-- name rides a pink bar, then every decoration as a card, the way Grow a
-- Garden lists its whole shop: what is on this round's shelf is bright with
-- its stock, the rest dimmed NO STOCK, and the clock to the next restock.
-- A card is its rarity's colour running down into pale paper, the thing
-- standing still at its best angle with a grey figure your size beside it
-- (so you see how big it is), its name, and a price button you press twice
-- (BUY, then SURE?).
--
-- Building (the HUD's DECOR square, on your plot): no screen over the
-- world. A tray along the bottom holds what is in your box; pick one and it
-- follows the mouse over your plot as a see-through ghost, green where it
-- fits and red where it does not; click (or PLACE on a touch screen) stands
-- it there, R (or TURN) turns it. With nothing picked, a click on something
-- standing on your plot picks it up again and hands it to you to move.
local UIS=game:GetService('UserInputService')
local GS=game:GetService('GuiService')
local RS=game:GetService('RunService')
local CS=game:GetService('CollectionService')
local Flat=Shops.Flat
local Decor=Shops.Decor
local V={}
local INK=Color3.fromRGB(24,22,30)
local PALE=Color3.fromRGB(246,242,236)
local WHITE=Color3.new(1,1,1)
local PINK=Color3.fromRGB(246,140,178)
local GOLD=Flat.VIVID.cash
local GO=Flat.VIVID.go
local BAD=Flat.VIVID.strain
local CW,CH,GAP,R=196,300,12,18
local COLS=4
local BAR_H,LINE_H=72,34
local function tierColor(t)
 local tier=Shops.STOCK_TIERS[t] or Shops.STOCK_TIERS[1]
 return Color3.fromRGB(tier.color[1],tier.color[2],tier.color[3])
end
local function fall(color)
 return ColorSequence.new({ColorSequenceKeypoint.new(0,color:Lerp(WHITE,.25)),ColorSequenceKeypoint.new(.55,color:Lerp(WHITE,.55)),
  ColorSequenceKeypoint.new(1,PALE)})
end
local function clock(sec)
 sec=math.max(0,math.floor(sec))
 return string.format('%d:%02d',sec//60,sec%60)
end
local function now() return workspace:GetServerTimeNow() end

-- Moving decor, on every client: turbines and dishes turn, mushroom caps
-- throw you up. (One shared world: the server builds them still.)
local spinBase=setmetatable({},{__mode='k'})
local function startMotion(player)
 RS.Heartbeat:Connect(function()
  local t=os.clock()
  for _,m in ipairs(CS:GetTagged('MA_DecorSpin')) do
   if m:IsA('Model') and m:IsDescendantOf(workspace) then
    local base=spinBase[m]
    if not base then base=m:GetPivot();spinBase[m]=base end
    local a=t*(m:GetAttribute('SpinRate') or .5)
    m:PivotTo(base*(m:GetAttribute('SpinAxis')=='Y' and CFrame.Angles(0,a,0) or CFrame.Angles(0,0,a)))
   end
  end
 end)
 local hooked=setmetatable({},{__mode='k'})
 local lastBounce=0
 local function hook(cap)
  if hooked[cap] or not cap:IsA('BasePart') then return end
  hooked[cap]=true
  cap.Touched:Connect(function(hit)
   local ch=player.Character
   if not ch or not hit:IsDescendantOf(ch) or os.clock()-lastBounce<.35 then return end
   local hr=ch:FindFirstChild('HumanoidRootPart')
   if not hr or hr.Position.Y<cap.Position.Y then return end
   lastBounce=os.clock()
   local v=hr.AssemblyLinearVelocity
   hr.AssemblyLinearVelocity=Vector3.new(v.X,cap:GetAttribute('Bounce') or 100,v.Z)
  end)
 end
 for _,cap in ipairs(CS:GetTagged('MA_DecorBounce')) do hook(cap) end
 CS:GetInstanceAddedSignal('MA_DecorBounce'):Connect(hook)
end

function V.new(o: any)
 local self={cards={},selected=nil,yaw=0,building=false}
 local Bay=o.bay
 startMotion(o.player)

 ---------------------------------------------------------------- the shop
 local gui=Flat.new('ScreenGui',o.parent,{Name='DecoShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=Flat.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Flat.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=Flat.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ZIndex=2})
 local scale=Flat.new('UIScale',panel,{})
 local bar=Flat.bar(panel,PINK,{Name='Bar',Size=UDim2.new(1,-80,0,BAR_H),ZIndex=3})
 Flat.barText(bar.root,'DECO SHOP',40,{Name='Title',Position=UDim2.fromOffset(24,0),Size=UDim2.new(1,-48,1,0)})
 local close=Flat.button(panel,{size=UDim2.fromOffset(72,BAR_H),color=Flat.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,Flat.C.bone,4);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
 local line=Flat.text(panel,'',20,INK,{Name='Line',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(4,BAR_H+4),Size=UDim2.new(1,0,0,LINE_H-4),ZIndex=3})
 local grid=Flat.new('ScrollingFrame',panel,{Name='Grid',BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(0,BAR_H+LINE_H+6),
  ScrollBarThickness=6,ScrollBarImageColor3=INK,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=3,ClipsDescendants=true,
  VerticalScrollBarInset=Enum.ScrollBarInset.ScrollBar})
 for i,item in ipairs(Decor.LIST) do
  local color=tierColor(item.tier)
  local cell=Flat.new('Frame',grid,{Name=item.id,Size=UDim2.fromOffset(CW,CH),BackgroundColor3=PALE,ZIndex=4,ClipsDescendants=true})
  Flat.round(cell,R)
  local face=Flat.mesh(cell,'paper',nil,true)
  Flat.new('UIGradient',face,{Rotation=90,Color=fall(color)})
  for k,side in ipairs({0,1}) do
   local dots=Flat.new('ImageLabel',cell,{Name='Halftone',BackgroundTransparency=1,Image=Flat.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(110,110),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.new(.5,0,0,CH-80),
    Rotation=k==2 and 180 or 0,ImageTransparency=.55,ImageColor3=color:Lerp(WHITE,.5),ZIndex=4,Active=false})
   Flat.round(dots,R)
   Flat.new('UIGradient',dots,{Rotation=k==2 and -90 or 90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.6,0),NumberSequenceKeypoint.new(1,1)})})
  end
  local edge=Flat.new('Frame',cell,{Name='Border',BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),ZIndex=11,Active=false})
  Flat.round(edge,R-3)
  Flat.new('UIStroke',edge,{Thickness=2,Color=Flat.INK,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  local card={item=item,cell=cell,index=i}
  card.view=Bay.viewport(cell,6,{Name='View',Position=UDim2.fromOffset(10,40),Size=UDim2.new(1,-20,0,136)})
  card.name=Flat.text(cell,item.name,20,INK,{Name='Name',FontFace=Flat.HEAVY,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-74,0,26),ZIndex=8,TextScaled=true})
  -- The stock, big, at the top right; the rarity, tiny, under the picture.
  card.stock=Flat.text(cell,'',26,INK,{Name='Stock',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
   Position=UDim2.new(1,-12,0,6),Size=UDim2.fromOffset(60,30),ZIndex=8})
  card.tier=Flat.text(cell,string.upper(Shops.STOCK_TIERS[item.tier].name),Flat.SIZE.tiny+2,INK,{Name='Tier',FontFace=Flat.HEAVY,
   Position=UDim2.fromOffset(14,180),Size=UDim2.new(.5,-14,0,16),ZIndex=8})
  card.have=Flat.text(cell,'',Flat.SIZE.tiny+2,INK,{Name='Have',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,
   AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,180),Size=UDim2.new(.5,-14,0,16),ZIndex=8})
  card.buy=Flat.button(cell,{text=Flat.money(item.price),textSize=24,size=UDim2.new(1,-20,0,52),mesh='gold',font=Flat.HEAVY,depth=false,
   onClick=function() self:press(card) end})
  card.buy.root.AnchorPoint=Vector2.new(.5,1);card.buy.root.Position=UDim2.new(.5,0,1,-12);card.buy.root.ZIndex=9;card.buy.label.ZIndex=12
  -- (Owner, Dec 9: in stock, it can be paid in Robux: the gold Robux button
  -- over the price. Hidden while its product is not made.)
  card.robux=Presentation.Robux.pill(cell,UDim2.new(1,-20,0,36),function() self:robux(card) end)
  card.robux.root.AnchorPoint=Vector2.new(.5,1);card.robux.root.Position=UDim2.new(.5,0,1,-70);card.robux.root.ZIndex=9
  card.dim=Flat.new('Frame',cell,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=PALE,BackgroundTransparency=1,ZIndex=10,Active=false})
  Flat.round(card.dim,R)
  self.cards[i]=card
 end
 local function layout()
  local v,short=Flat.view(gui)
  -- (Owner, Dec 10: "optimize all ui for phone". Two rows and a peek were
  -- drawn at .43 on a phone on its side. There it is one row to slide
  -- along, the cards nearly twice as large.)
  if self.oneRow~=short then self.round=nil end -- (the cards are placed again)
  self.oneRow=short
  if short then
   local n=#self.cards
   local H=BAR_H+LINE_H+6+CH+8
   local k=math.min(1,(v.Y-32)/H)
   local all=n*(CW+GAP)-GAP
   local W=math.max(COLS*CW*.6,math.min(all,math.floor((v.X-24)/k)))
   panel.Size=UDim2.fromOffset(W,H);scale.Scale=k
   grid.ScrollingDirection=Enum.ScrollingDirection.X;grid.ScrollBarThickness=0
   grid.Size=UDim2.new(1,0,0,CH+8);grid.CanvasSize=UDim2.fromOffset(all,0)
   return
  end
  grid.ScrollingDirection=Enum.ScrollingDirection.Y;grid.ScrollBarThickness=6
  local W=COLS*CW+(COLS-1)*GAP+14
  local rows=math.ceil(#self.cards/COLS)
  local gridH=math.min(rows,2)*CH+GAP+CH*.35 -- two rows and a peek of the third: there is more below
  local H=BAR_H+LINE_H+6+gridH
  local s=math.min(1,(v.X-32)/W,(v.Y-32)/H)
  panel.Size=UDim2.fromOffset(W,H);scale.Scale=s
  grid.Size=UDim2.new(1,0,0,gridH)
  grid.CanvasSize=UDim2.fromOffset(0,rows*(CH+GAP))
 end
 -- In stock first, then by price; the rest after, dimmed.
 local function order(round)
  local shelf=Decor.shelf(round)
  local list={}
  for _,c in ipairs(self.cards) do table.insert(list,c) end
  table.sort(list,function(a,b)
   local sa,sb=(shelf[a.item.id] or 0)>0,(shelf[b.item.id] or 0)>0
   if sa~=sb then return sa end
   return a.index<b.index
  end)
  for k,c in ipairs(list) do
   c.cell.Position=self.oneRow and UDim2.fromOffset((k-1)*(CW+GAP),0) or UDim2.fromOffset(((k-1)%COLS)*(CW+GAP),math.floor((k-1)/COLS)*(CH+GAP))
  end
 end
 local function card_robux(c,can)
  c.robux.show(Shops.Robux.tierFor(c.item.price),can,self.robuxAt~=nil and self.robuxId==c.item.id)
 end
 function self:robux(card)
  local p=o.profile();if not p or card.pending or self.robuxAt then return end
  local round=Decor.round(now())
  local left,why=Decor.left(p,round,card.item.id)
  if left<1 then if o.notify then o.notify(why or 'Not in stock') end;return end
  if o.robux and o.robux('Decor',card.item.id,round) then
   self.robuxAt=os.clock();self.robuxId=card.item.id
   if o.audio then o.audio:play('click') end
   task.delay(20,function() self.robuxAt=nil end)
   self:paint(p)
  end
 end
 game:GetService('MarketplaceService').PromptProductPurchaseFinished:Connect(function()
  self.robuxAt=nil;local p=o.profile();if p and gui.Enabled then self:paint(p) end
 end)
 function self:paint(p)
  if not p then return end
  local t=now()
  local round=Decor.round(t)
  if self.round~=round then
   self.round=round;order(round)
   for _,c in ipairs(self.cards) do c.ask=nil end
  end
  line.Text='New stock in '..clock(Decor.leftIn(t))..'   ·   rare things are seldom in'
  local cash=Shops.balance(p,'Quartz')
  for _,c in ipairs(self.cards) do
   local id=c.item.id
   local onShelf=Decor.shelf(round)[id] or 0
   local left,why=Decor.left(p,round,id)
   c.stock.Text=onShelf>0 and (left..'X') or ''
   local have=Decor.have(p,id)
   for _,e in ipairs(Decor.placedOf(p)) do if e.id==id then have+=1 end end
   c.have.Text=have>0 and ('YOU HAVE '..have) or ''
   c.dim.BackgroundTransparency=onShelf>0 and 1 or .42
   if c.pending and os.clock()-c.pending>5 then c.pending=nil end
   if c.ask and os.clock()-c.ask>3 then c.ask=nil end
   local text,on,mesh
   if c.pending then text,on='···',false
   elseif onShelf<=0 then text,on='NO STOCK',false
   elseif left<=0 then text,on=string.upper(why or 'SOLD OUT'),false
   elseif cash<c.item.price then text,on=Flat.money(c.item.price),false
   elseif c.ask then text,on,mesh='SURE? '..Flat.money(c.item.price),true,'mint'
   else text,on,mesh=Flat.money(c.item.price),true,'gold' end
   card_robux(c,onShelf>0 and left>0 and not c.pending and not self.robuxAt)
   local key=text..tostring(on)..tostring(mesh)
   if c.key~=key then
    c.key=key
    if on then c.buy.set(text,nil,Flat.ON_MESH[mesh],true,mesh) else c.buy.set(text,Flat.C.stone,INK,false) end
   end
  end
 end
 function self:press(card)
  local p=o.profile();if not p or card.pending then return end
  local round=Decor.round(now())
  local left,why=Decor.left(p,round,card.item.id)
  if left<1 then if o.notify then o.notify(why or 'Not in stock') end;return end
  if Shops.balance(p,'Quartz')<card.item.price then
   if o.notify then o.notify('Need '..Flat.money(card.item.price)) end
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   return
  end
  if not card.ask then card.ask=os.clock();if o.audio then o.audio:play('click') end;self:paint(p);return end
  card.ask=nil
  if o.buy(card.item.id,round) then card.pending=os.clock();self:paint(p) end
 end
 -- A buy landed (MA_DecorBought): the card flashes, a chime.
 o.player:GetAttributeChangedSignal('MA_DecorBought'):Connect(function()
  local raw=o.player:GetAttribute('MA_DecorBought')
  local id=type(raw)=='string' and raw:match('^(%w+):')
  for _,c in ipairs(self.cards) do
   if c.item.id==id then
    c.pending=nil
    local flash=Flat.new('Frame',c.cell,{Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BackgroundTransparency=.1,ZIndex=13,Active=false})
    Flat.round(flash,R);Flat.tween(flash,.6,{BackgroundTransparency=1});task.delay(.7,function() flash:Destroy() end)
   end
  end
  if o.audio then o.audio:play('sale_credit',nil,{level=.5}) end
  local p=o.profile();if p and gui.Enabled then self:paint(p) end
 end)
 function self:isOpen() return gui.Enabled or self.building end
 function self:open()
  local p=o.profile();if not p then return end
  if self.building then self:stopBuilding() end
  local was=gui.Enabled
  gui.Enabled=true
  layout()
  -- (The models are made the first time the shop opens, then kept.)
  for _,c in ipairs(self.cards) do
   if not c.shown then
    c.shown=true
    local m=Decor.build(c.item.id)
    if m then Decor.figure(m);c.view.angle=.6;Bay.show(c.view,m) end
   end
  end
  self:paint(p)
  if not was then
   veil.BackgroundTransparency=1;Flat.tween(veil,.35,{BackgroundTransparency=.3});Flat.blur(true,.35)
   panel.Position=UDim2.new(.5,0,.5,24);Flat.tween(panel,.3,{Position=UDim2.fromScale(.5,.5)})
   grid.CanvasPosition=Vector2.zero
   if o.audio then o.audio:play('click') end
  end
  -- (Aimed once the cards have their size: Bay.turn by nothing.)
  task.defer(function() for _,c in ipairs(self.cards) do Bay.turn(c.view,0) end end)
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  Flat.tween(veil,.14,{BackgroundTransparency=1});Flat.blur(false,.2)
  Flat.tween(panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;panel.Position=UDim2.fromScale(.5,.5)
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 veil.Activated:Connect(function()
  local m=UIS:GetMouseLocation()
  local a,s=panel.AbsolutePosition,panel.AbsoluteSize
  if m.X>=a.X-8 and m.X<=a.X+s.X+8 and m.Y>=a.Y-8 and m.Y<=a.Y+s.Y+8 then return end
  self:close()
 end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if gui.Enabled then layout() end end)

 ---------------------------------------------------------------- building
 local build=Flat.new('ScreenGui',o.parent,{Name='DecorBuild',ResetOnSpawn=false,DisplayOrder=24,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 local hint=Flat.label(build,'',22,WHITE,{Name='Hint',AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,96),Size=UDim2.fromOffset(700,30),ZIndex=2})
 local why=Flat.label(build,'',22,BAD,{Name='Why',AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-170),Size=UDim2.fromOffset(600,28),ZIndex=2})
 local TRAY_H,SLOT=132,104
 local tray=Flat.new('Frame',build,{Name='Tray',AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-16),Size=UDim2.fromOffset(760,TRAY_H),BackgroundTransparency=1,ZIndex=2})
 local trayScale=Flat.new('UIScale',tray,{})
 local shelf=Flat.new('ScrollingFrame',tray,{Name='Box',BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.new(1,-152,1,0),ScrollBarThickness=4,
  ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarImageColor3=INK,ZIndex=3,ClipsDescendants=true})
 local empty=Flat.label(shelf,'Your decor box is empty. Buy decor at the Deco Shop',22,WHITE,{Size=UDim2.fromScale(1,1),ZIndex=4,Visible=false})
 local turnB=Flat.button(tray,{text='TURN',textSize=22,size=UDim2.fromOffset(140,(TRAY_H-8)/3),mesh='paper',font=Flat.HEAVY,onClick=function() self:turn() end})
 turnB.root.AnchorPoint=Vector2.new(1,0);turnB.root.Position=UDim2.new(1,0,0,0);turnB.root.ZIndex=3
 local placeB=Flat.button(tray,{text='PLACE',textSize=22,size=UDim2.fromOffset(140,(TRAY_H-8)/3),mesh='mint',font=Flat.HEAVY,onClick=function() self:commit() end})
 placeB.root.AnchorPoint=Vector2.new(1,.5);placeB.root.Position=UDim2.new(1,0,.5,0);placeB.root.ZIndex=3
 local doneB=Flat.button(tray,{text='DONE',textSize=22,size=UDim2.fromOffset(140,(TRAY_H-8)/3),mesh='ember',font=Flat.HEAVY,onClick=function() self:stopBuilding() end})
 doneB.root.AnchorPoint=Vector2.new(1,1);doneB.root.Position=UDim2.new(1,0,1,0);doneB.root.ZIndex=3
 local slots={}
 local ghost,ghostId,ghostLight,hoverLight=nil,nil,nil,nil
 local spot=nil -- {x,z,ok,why}
 local touchAt=nil
 local function myPlot()
  local index=o.player:GetAttribute('MA_Plot')
  if type(index)~='number' then return nil end
  if self.plot and self.plot.Parent and self.plot:GetAttribute('PlotIndex')==index then return self.plot end
  local ring=o.world and o.world:FindFirstChild('PlotRing',true)
  self.plot=nil
  for _,plot in ipairs(ring and ring:GetChildren() or {}) do if plot:GetAttribute('PlotIndex')==index then self.plot=plot end end
  return self.plot
 end
 local function floorOf(plot)
  local f=plot:FindFirstChild('Decor')
  local y=f and f:GetAttribute('Floor')
  if type(y)=='number' then return y end
  local c=plot:GetAttribute('Center');return typeof(c)=='Vector3' and c.Y or 0
 end
 local function clearGhost()
  if ghost then ghost:Destroy() end
  ghost,ghostId,ghostLight=nil,nil,nil
 end
 local function makeGhost(id)
  clearGhost()
  local m=Decor.build(id);if not m then return end
  for _,d in ipairs(m:GetDescendants()) do
   if d:IsA('BasePart') then d.Transparency=math.max(d.Transparency,.45);d.CanCollide=false;d.CanQuery=false;d.CanTouch=false;d.CastShadow=false
   elseif d:IsA('ParticleEmitter') or d:IsA('Fire') or d:IsA('Light') then d.Enabled=false
   elseif d:IsA('Seat') then d.Disabled=true end
  end
  for _,d in ipairs(m:GetDescendants()) do if CS:HasTag(d,'MA_DecorSpin') or CS:HasTag(d,'MA_DecorBounce') then CS:RemoveTag(d,'MA_DecorSpin');CS:RemoveTag(d,'MA_DecorBounce') end end
  ghostLight=Instance.new('Highlight');ghostLight.FillTransparency=.7;ghostLight.OutlineTransparency=0;ghostLight.DepthMode=Enum.HighlightDepthMode.Occluded
  ghostLight.Parent=m
  m.Parent=workspace.CurrentCamera
  ghost,ghostId=m,id
 end
 local function paintTray(p)
  local box=type(p.decor)=='table' and type(p.decor.box)=='table' and p.decor.box or {}
  local n=0
  for _,item in ipairs(Decor.LIST) do
   local count=tonumber(box[item.id]) or 0
   local s=slots[item.id]
   if count>0 then
    if not s then
     s={}
     s.root=Flat.new('TextButton',shelf,{Name=item.id,Text='',AutoButtonColor=false,Size=UDim2.fromOffset(SLOT,TRAY_H-12),BackgroundColor3=PALE,ZIndex=4})
     Flat.round(s.root,14)
     local face=Flat.mesh(s.root,'paper',nil,true)
     Flat.new('UIGradient',face,{Rotation=90,Color=fall(tierColor(item.tier))})
     s.stroke=Flat.new('UIStroke',s.root,{Thickness=2,Color=Flat.INK,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round})
     s.view=Bay.viewport(s.root,5,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,78)})
     local m=Decor.build(item.id);if m then s.view.angle=.6;Bay.show(s.view,m) end
     s.name=Flat.text(s.root,item.name,14,INK,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,86),Size=UDim2.new(1,-8,0,16),ZIndex=7,TextScaled=true})
     s.count=Flat.text(s.root,'',20,INK,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,4),Size=UDim2.fromOffset(50,22),ZIndex=7})
     s.root.Activated:Connect(function() self:pick(item.id) end)
     slots[item.id]=s
     task.defer(function() Bay.turn(s.view,0) end)
    end
    s.root.Position=UDim2.fromOffset(n*(SLOT+8),6)
    s.count.Text=count..'X'
    s.stroke.Thickness=self.selected==item.id and 4 or 2
    s.stroke.Color=self.selected==item.id and GO or Flat.INK
    n+=1
   elseif s then s.root:Destroy();slots[item.id]=nil end
  end
  shelf.CanvasSize=UDim2.fromOffset(n*(SLOT+8),0)
  empty.Visible=n==0
 end
 function self:pick(id)
  if self.selected==id then self.selected=nil;clearGhost() else self.selected=id;self.yaw=self.yaw or 0;makeGhost(id) end
  if o.audio then o.audio:play('click') end
  local p=o.profile();if p then paintTray(p) end
 end
 function self:turn()
  self.yaw=((self.yaw or 0)+45)%360
  if o.audio then o.audio:play('click') end
 end
 function self:commit()
  if not (self.selected and spot) then return end
  if not spot.ok then
   if o.notify then o.notify(spot.why or 'It does not fit there') end
   if o.audio then o.audio:play('geode_reject',nil,{level=.3}) end
   return
  end
  o.fire('PlaceDecor',{id=self.selected,x=spot.x,z=spot.z,yaw=self.yaw})
  self.placedAt=os.clock()
  if o.audio then o.audio:play('sale_credit',nil,{level=.3}) end
 end
 function self:startBuilding()
  local plot=myPlot()
  if not plot then if o.notify then o.notify('You need a plot') end;return end
  if gui.Enabled then gui.Enabled=false;Flat.blur(false,.1);veil.BackgroundTransparency=1 end
  self.building=true;build.Enabled=true
  self.selected=nil;clearGhost()
  local v=build.AbsoluteSize
  trayScale.Scale=math.min(1,(v.X-24)/760)
  placeB.root.Visible=UIS.TouchEnabled and not UIS.MouseEnabled
  local p=o.profile();if p then paintTray(p) end
  if o.onVisibility then o.onVisibility() end
 end
 function self:stopBuilding()
  if not self.building then return end
  self.building=false;build.Enabled=false
  self.selected=nil;clearGhost();spot=nil
  if hoverLight then hoverLight:Destroy();hoverLight=nil end
  if o.onVisibility then o.onVisibility() end
 end
 function self:toggleBuilding() if self.building then self:stopBuilding() else self:startBuilding() end end
 -- What is under the pointer on your plot: a point on the deck, and a
 -- placed thing (its key and id) if there is one.
 local function pointer(plot,floor)
  local cam=workspace.CurrentCamera;if not cam then return nil end
  local at=touchAt or UIS:GetMouseLocation()
  local ray=cam:ViewportPointToRay(at.X,at.Y)
  local folder=plot:FindFirstChild('Decor')
  local hitKey,hitId,m
  if folder then
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={folder}
   local hit=workspace:Raycast(ray.Origin,ray.Direction*600,params)
   m=hit and hit.Instance
   while m and m.Parent~=folder do m=m.Parent end
   if m then hitKey,hitId=m:GetAttribute('DecorKey'),m:GetAttribute('DecorId') end
   if not hitKey then m=nil end
  end
  if math.abs(ray.Direction.Y)<1e-3 then return nil,m,hitId end
  local t=(floor-ray.Origin.Y)/ray.Direction.Y
  if t<0 then return nil,m,hitId end
  return ray.Origin+ray.Direction*t,m,hitId
 end
 RS.RenderStepped:Connect(function()
  if not self.building then return end
  local plot=myPlot()
  local p=o.profile()
  if not plot or not p then self:stopBuilding();return end
  local frame=Decor.frame(plot);if not frame then return end
  local floor=floorOf(plot)
  -- (Walk away from your plot and it stops.)
  local root=o.root()
  if root and (Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(frame.X,0,frame.Z)).Magnitude>110 then self:stopBuilding();return end
  local point,hitModel=pointer(plot,floor)
  -- (Nothing picked: what you point at lights up to pick up.)
  local want=not self.selected and hitModel or nil
  if want then
   if not hoverLight or hoverLight.Parent~=want then
    if hoverLight then hoverLight:Destroy() end
    hoverLight=Instance.new('Highlight');hoverLight.FillTransparency=1;hoverLight.OutlineColor=GOLD;hoverLight.OutlineTransparency=0;hoverLight.Parent=want
   end
  elseif hoverLight then hoverLight:Destroy();hoverLight=nil end
  if self.selected then
   if Decor.have(p,self.selected)<=0 and not (self.placedAt and os.clock()-self.placedAt<1.5) and not (self.pickedAt and os.clock()-self.pickedAt<2) then
    self.selected=nil;clearGhost();paintTray(p)
   end
  end
  if self.selected and ghostId~=self.selected then makeGhost(self.selected) end
  if self.selected and ghost and point then
   local lp=frame:PointToObjectSpace(point)
   local x,z,yaw=Decor.snap(lp.X,lp.Z,self.yaw)
   local ok,reason=Decor.canPlace(Decor.placedOf(p),self.selected,x,z)
   spot={x=x,z=z,ok=ok,why=reason}
   ghost:PivotTo(Decor.cframe(frame,floor,x,z,yaw))
   ghostLight.FillColor=ok and GO or BAD;ghostLight.OutlineColor=ok and GO or BAD
   why.Text=ok and '' or (reason or '')
  else
   spot=nil;why.Text=''
   if ghost then ghost:PivotTo(CFrame.new(0,-1e4,0)) end
  end
  local touch=UIS.TouchEnabled and not UIS.MouseEnabled
  -- (Release playtest, Dec 9: not "Esc when done". Esc always opens
  -- Roblox's own menu as well, which then takes the next keys; the tray's
  -- DONE button ends building. Esc still does too.)
  hint.Text=self.selected and (touch and 'Tap your plot, then PLACE' or 'Click to place  ·  R to turn')
   or (touch and 'Pick from your box, or tap a thing to pick it up' or 'Pick from your box, or click a thing to pick it up')
 end)
 UIS.InputBegan:Connect(function(input,processed)
  if input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB then
   if gui.Enabled then self:close() elseif self.building then self:stopBuilding() end
   return
  end
  if not self.building or processed then return end
  if input.KeyCode==Enum.KeyCode.R then self:turn();return end
  local click=input.UserInputType==Enum.UserInputType.MouseButton1
  local tap=input.UserInputType==Enum.UserInputType.Touch
  if not (click or tap) then return end
  if tap then touchAt=Vector2.new(input.Position.X,input.Position.Y+GS:GetGuiInset().Y) end
  local plot=myPlot();if not plot then return end
  if self.selected then
   if click then self:commit() end
   return
  end
  local _,hitModel,hitId=pointer(plot,floorOf(plot))
  if hitModel and hitId then
   o.fire('PickDecor',{k=hitModel:GetAttribute('DecorKey')})
   -- (It comes back into your hand to move.)
   self.selected=hitId;self.pickedAt=os.clock();makeGhost(hitId)
   if o.audio then o.audio:play('click') end
  end
 end)

 ---------------------------------------------------------------- both
 function self:update(p)
  if gui.Enabled then self:paint(p) end
  if self.building then paintTray(p) end
 end
 local last=0
 RS.Heartbeat:Connect(function()
  if not gui.Enabled or os.clock()-last<.5 then return end
  last=os.clock()
  local p=o.profile();if p then self:paint(p) end
  -- (Walk away from the shop and it shuts, as the shell shop does.)
  local root,station=o.root(),o.station()
  if root and station and (root.Position-station.Position).Magnitude>28 then self:close() end
 end)
 return self
end
return V
