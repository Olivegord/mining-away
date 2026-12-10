-- The SHOP square's screen (Shops.Robux; owner, Dec 9: "there should be a
-- shop ui square where you can buy money with robux"). Like the daily
-- reward: over the blurred, paled world, SHOP rides a gold bar (cash is
-- gold), then the money packs as cards in one row: a coin stack, the pack's
-- name, the money it gives big (a share of your next Drone's price, so it
-- keeps its worth as you go), and its Robux price as the card's button.
-- A pack whose product is not made yet shows no price and cannot be pressed.
-- Also gives the shops their Robux button (V.pill): a small gold pill with
-- Roblox's mark and the price, beside the cash BUY.
local UIS=game:GetService('UserInputService')
local GS=game:GetService('GuiService')
local RS=game:GetService('RunService')
local Flat=Shops.Flat
local Robux=Shops.Robux
local V={}
local INK=Color3.fromRGB(24,22,30)
local PALE=Color3.fromRGB(246,242,236)
local WHITE=Color3.new(1,1,1)
local GOLD=Flat.VIVID.cash
local CW,CH,GAP,R=176,236,14,18
local BAR_H,LINE_H=72,34
-- The shops' Robux button: gold, the mark and the price. `set(tier)` shows
-- a price (hidden while its product is not made), `on(bool)` greys it.
function V.pill(parent: Instance,size: UDim2,onClick: ()->())
 local b=Flat.button(parent,{text='',textSize=24,size=size,mesh='gold',font=Flat.HEAVY,onClick=onClick})
 b.root.Name='Robux'
 local self={root=b.root,button=b,tier=nil,enabled=nil}
 function self.show(tier: number?,enabled: boolean,busy: boolean?)
  local visible=tier~=nil and Robux.on(tier)
  b.root.Visible=visible
  if not visible then return end
  local text=busy and '···' or Robux.text(tier)
  if self.text==text and self.enabled==enabled then return end
  self.text,self.enabled=text,enabled
  if enabled then b.set(text,nil,Flat.ON_MESH.gold,true) else b.set(text,Flat.C.stone,Flat.C.ash,false) end
 end
 return self
end
local function coins(parent: Instance,n: number)
 for k=1,n do
  local c=Flat.block(parent,GOLD,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,(k%2==0 and 6 or -6)*(k>1 and 1 or 0),1,-(k-1)*10),
   Size=UDim2.fromOffset(60,18),ZIndex=parent.ZIndex+k})
  Flat.round(c,'pill');Flat.hairline(c,2,INK,.1)
 end
end
function V.new(o: any)
 local self={cards={},pending=nil}
 local gui=Flat.new('ScreenGui',o.parent,{Name='RobuxShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=Flat.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Flat.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=Flat.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ZIndex=2})
 local scale=Flat.new('UIScale',panel,{})
 local bar=Flat.bar(panel,GOLD,{Name='Bar',Size=UDim2.new(1,-80,0,BAR_H),ZIndex=3})
 Flat.barText(bar.root,'SHOP',40,{Name='Title',Position=UDim2.fromOffset(24,0),Size=UDim2.new(1,-48,1,0)})
 local close=Flat.button(panel,{size=UDim2.fromOffset(72,BAR_H),color=Flat.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,Flat.C.bone,4);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
 Flat.text(panel,'Money for Robux. Every pack grows with your next drone\'s price.',20,INK,{Name='Line',FontFace=Flat.SANS_BOLD,
  Position=UDim2.fromOffset(4,BAR_H+4),Size=UDim2.new(1,0,0,LINE_H-4),ZIndex=3})
 for i,pack in ipairs(Robux.CASH) do
  local cell=Flat.new('Frame',panel,{Name=pack.id,Size=UDim2.fromOffset(CW,CH),BackgroundColor3=PALE,ZIndex=4,ClipsDescendants=true})
  Flat.round(cell,R)
  local face=Flat.mesh(cell,'paper');cell.BackgroundColor3=PALE
  Flat.new('UIGradient',face,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,GOLD:Lerp(WHITE,.3)),ColorSequenceKeypoint.new(.5,GOLD),
   ColorSequenceKeypoint.new(1,GOLD:Lerp(PALE,.6))})})
  for k,side in ipairs({0,1}) do
   local dots=Flat.new('ImageLabel',cell,{Name='Halftone',BackgroundTransparency=1,Image=Flat.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(110,110),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.new(.5,0,0,CH-80),
    Rotation=k==2 and 180 or 0,ImageTransparency=.5,ImageColor3=GOLD:Lerp(WHITE,.6),ZIndex=4,Active=false})
   Flat.round(dots,R)
   Flat.new('UIGradient',dots,{Rotation=k==2 and -90 or 90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.6,0),NumberSequenceKeypoint.new(1,1)})})
  end
  do
   local edge=Flat.new('Frame',cell,{Name='Border',BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),ZIndex=11,Active=false})
   Flat.round(edge,R-3)
   Flat.new('UIStroke',edge,{Thickness=2,Color=Flat.INK,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  end
  Flat.text(cell,string.upper(pack.title),20,INK,{Name='PackName',FontFace=Flat.HEAVY,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,26),ZIndex=8})
  local mark=Flat.new('Frame',cell,{Name='Mark',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,36),Size=UDim2.fromOffset(80,72),ZIndex=6})
  coins(mark,math.min(5,i+1))
  local amount=Flat.text(cell,'',30,INK,{Name='Amount',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(6,116),Size=UDim2.new(1,-12,0,36),ZIndex=8})
  local pill=V.pill(cell,UDim2.fromOffset(CW-28,56),function() self:buy(pack) end)
  pill.root.AnchorPoint=Vector2.new(.5,1);pill.root.Position=UDim2.new(.5,0,1,-14);pill.root.ZIndex=9
  self.cards[i]={pack=pack,cell=cell,amount=amount,pill=pill,tier=Robux.tierOf(pack.robux)}
 end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local n=#self.cards
  local W=n*CW+(n-1)*GAP
  local H=BAR_H+LINE_H+8+CH+12
  panel.Size=UDim2.fromOffset(W,H);scale.Scale=math.min(1,(v.X-32)/W,(v.Y-32)/H)
  for i,card in ipairs(self.cards) do card.cell.Position=UDim2.fromOffset((i-1)*(CW+GAP),BAR_H+LINE_H+8) end
 end
 function self:paint(p: any)
  if not p then return end
  if self.pending and os.clock()-self.pending>20 then self.pending=nil end
  for _,card in ipairs(self.cards) do
   card.amount.Text=Flat.money(Robux.cashAmount(Shops,p,card.pack))
   card.pill.show(card.tier,self.pending==nil,self.pending~=nil and self.pendingId==card.pack.id)
  end
 end
 function self:buy(pack: any)
  local p=o.profile();if not p or self.pending then return end
  if o.send('Cash',pack.id) then self.pending=os.clock();self.pendingId=pack.id;self:paint(p) end
 end
 -- (Roblox's prompt closed: bought or not, the buttons come back.)
 game:GetService('MarketplaceService').PromptProductPurchaseFinished:Connect(function()
  self.pending=nil;local p=o.profile();if p and gui.Enabled then self:paint(p) end
 end)
 function self:update(p) if gui.Enabled then self:paint(p) end end
 function self:isOpen() return gui.Enabled end
 function self:open()
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true;layout();self:paint(p)
  if not was then
   veil.BackgroundTransparency=1;Flat.tween(veil,.35,{BackgroundTransparency=.3});Flat.blur(true,.35)
   for k,card in ipairs(self.cards) do
    local want=card.cell.Position
    card.cell.Position=want+UDim2.fromOffset(0,32+k*8);Flat.tween(card.cell,.3+k*.05,{Position=want})
   end
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.cards[1] then GS.SelectedObject=self.cards[1].pill.root end
  end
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
 UIS.InputBegan:Connect(function(input)
  if gui.Enabled and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then self:close() end
 end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if gui.Enabled then layout();local p=o.profile();if p then self:paint(p) end end end)
 local last=0
 RS.Heartbeat:Connect(function()
  if not gui.Enabled or os.clock()-last<1 then return end
  last=os.clock();local p=o.profile();if p then self:paint(p) end
 end)
 return self
end
return V
