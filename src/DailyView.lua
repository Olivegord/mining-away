-- The daily reward screen (Shops.Daily; owner, Dec 8: "there should be
-- daily reward as a ui square"). The HUD's DAILY square opens it anywhere;
-- the square wears the green dot while today's reward waits. Like the shell
-- shop: over the blurred, paled world, the name rides a gold bar (cash and
-- luck are gold), then the seven days as cards in one row (two on a tall
-- screen), the seventh twice as wide because it is the big one, and one big
-- CLAIM button. A card is its reward's colour running down into pale paper,
-- with an ink border and the dots in from its sides: DAY n, a drawn mark
-- (a coin, a pinch of dust, a drone), the amount big. Days done this row
-- are dimmed with a green tick; today's stands up with a TODAY chip; with
-- today claimed, tomorrow's says NEXT and the button counts down to it.
-- A claim (MA_DailyClaim) flashes its card and floats the reward up.
local UIS=game:GetService('UserInputService')
local GS=game:GetService('GuiService')
local RS=game:GetService('RunService')
local Flat=Shops.Flat
local Daily=Shops.Daily
local V={}
local INK=Color3.fromRGB(24,22,30)
local PALE=Color3.fromRGB(246,242,236)
local WHITE=Color3.new(1,1,1)
local GOLD=Flat.VIVID.cash
local GO=Flat.VIVID.go
-- (Day 7 is the prize: the Epic shells' purple, Shops.STOCK_TIERS, not
-- the grey of a Common one; first look, Dec 8.)
local DRONE=Color3.fromRGB(184,110,255)
local CW,CH,GAP,R=128,188,12,18
local BAR_H,LINE_H,BUTTON_H=72,34,72
local WIDE=CW*2+GAP -- day 7
local function clock(sec)
 sec=math.max(0,math.floor(sec))
 return string.format('%d:%02d:%02d',sec//3600,(sec//60)%60,sec%60)
end
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
-- A reward's colour: gold for cash, the dust's own, slate for the drone.
local function tint(kind,ore)
 if kind=='dust' then local d=Shops.DUST[ore];return d and rgb(d.color) or GOLD end
 if kind=='drone' then return DRONE end
 return GOLD
end
local function fall(color)
 return ColorSequence.new({ColorSequenceKeypoint.new(0,color:Lerp(WHITE,.3)),ColorSequenceKeypoint.new(.5,color),
  ColorSequenceKeypoint.new(1,color:Lerp(PALE,.6))})
end
local function amountText(r)
 if r.kind=='dust' then return tostring(r.amount) end
 if r.kind=='drone' then return 'DRONE' end
 return Flat.money(r.cash)
end
local function subText(r)
 if r.kind=='dust' then return Shops.dustName(r.ore) end
 if r.kind=='drone' then return '+ '..Flat.money(r.cash) end
 return ''
end
-- The marks, drawn from blocks in a 64 px square (no icons, no glyphs but $).
local function coin(parent)
 local c=Flat.block(parent,GOLD,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(56,56),ZIndex=parent.ZIndex+1})
 Flat.round(c,'pill');Flat.hairline(c,2,INK,.1)
 local inner=Flat.block(c,GOLD:Lerp(WHITE,.35),{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(40,40),ZIndex=c.ZIndex+1})
 Flat.round(inner,'pill')
 Flat.text(inner,'$',30,INK,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=inner.ZIndex+1})
end
local function dust(parent,color)
 for _,m in ipairs({{14,30,22},{34,22,18},{40,42,14},{22,46,12},{50,12,8},{8,14,8}}) do
  local d=Flat.block(parent,color,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(m[1]+4,m[2]+4),Size=UDim2.fromOffset(m[3],m[3]),ZIndex=parent.ZIndex+1})
  Flat.round(d,'pill');Flat.hairline(d,1.5,INK,.2)
 end
end
local function drone(parent)
 local body=Flat.block(parent,Color3.fromRGB(200,204,214),{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,6),Size=UDim2.fromOffset(52,44),ZIndex=parent.ZIndex+1})
 Flat.round(body,12);Flat.hairline(body,2,INK,.1)
 local eye=Flat.block(body,Color3.fromRGB(40,200,104),{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(28,8),ZIndex=body.ZIndex+1})
 Flat.round(eye,'pill')
 Flat.round(Flat.block(parent,INK,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,4),Size=UDim2.fromOffset(4,10),ZIndex=parent.ZIndex+1}),'pill')
 Flat.round(Flat.block(parent,INK,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,2),Size=UDim2.fromOffset(40,4),ZIndex=parent.ZIndex+1}),'pill')
end
-- A green tick: two pill bars.
local function tick(parent)
 local h=Flat.new('Frame',parent,{Name='Tick',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(56,56),ZIndex=parent.ZIndex+1,Visible=false})
 local a=Flat.block(h,GO,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(18,34),Size=UDim2.fromOffset(26,10),Rotation=45,ZIndex=h.ZIndex})
 local b=Flat.block(h,GO,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(36,26),Size=UDim2.fromOffset(46,10),Rotation=-50,ZIndex=h.ZIndex})
 for _,f in ipairs({a,b}) do Flat.round(f,'pill');Flat.hairline(f,2,INK,0) end
 return h
end

function V.new(o: any)
 local self={cards={},pending=nil,serial=nil}
 local popGui
 local gui=Flat.new('ScreenGui',o.parent,{Name='DailyReward',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=Flat.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Flat.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=Flat.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ZIndex=2})
 local scale=Flat.new('UIScale',panel,{})
 local bar=Flat.bar(panel,GOLD,{Name='Bar',Size=UDim2.new(1,-80,0,BAR_H),ZIndex=3})
 Flat.barText(bar.root,'DAILY REWARD',40,{Name='Title',Position=UDim2.fromOffset(24,0),Size=UDim2.new(1,-48,1,0)})
 local close=Flat.button(panel,{size=UDim2.fromOffset(72,BAR_H),color=Flat.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,Flat.C.bone,4);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
 local line=Flat.text(panel,'A reward every day. Miss a day and it starts over.',20,INK,{Name='Line',FontFace=Flat.SANS_BOLD,
  Position=UDim2.fromOffset(4,BAR_H+4),Size=UDim2.new(1,0,0,LINE_H-4),ZIndex=3})
 local claim=Flat.button(panel,{text='CLAIM',textSize=30,size=UDim2.fromOffset(340,BUTTON_H),mesh='mint',font=Flat.HEAVY,onClick=function() self:claim() end})
 claim.root.Name='Claim';claim.root.AnchorPoint=Vector2.new(.5,1);claim.root.Position=UDim2.new(.5,0,1,0);claim.root.ZIndex=3;claim.label.ZIndex=6
 -- The cards.
 for day=1,#Daily.DAYS do
  local w=day==#Daily.DAYS and WIDE or CW
  local cell=Flat.new('Frame',panel,{Name='Day'..day,Size=UDim2.fromOffset(w,CH),BackgroundColor3=PALE,ZIndex=4,ClipsDescendants=true})
  Flat.round(cell,R)
  local face=Flat.mesh(cell,'paper');cell.BackgroundColor3=PALE
  local grad=Flat.new('UIGradient',face,{Rotation=90})
  local card={day=day,cell=cell,face=face,grad=grad,w=w}
  -- (The dots in from both sides, fading out before the words: Dec 6.)
  card.dots={}
  for k,side in ipairs({0,1}) do
   local dots=Flat.new('ImageLabel',cell,{Name='Halftone',BackgroundTransparency=1,Image=Flat.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(110,110),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.new(.5,0,0,CH-60),
    Rotation=k==2 and 180 or 0,ImageTransparency=.5,ZIndex=4,Active=false})
   Flat.round(dots,R)
   Flat.new('UIGradient',dots,{Rotation=k==2 and -90 or 90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.6,0),NumberSequenceKeypoint.new(1,1)})})
   card.dots[k]=dots
  end
  do
   local edge=Flat.new('Frame',cell,{Name='Border',BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),ZIndex=11,Active=false})
   Flat.round(edge,R-3)
   card.edge=Flat.new('UIStroke',edge,{Thickness=2,Color=Flat.INK,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  end
  card.dayLabel=Flat.text(cell,'DAY '..day,20,INK,{Name='DayWord',FontFace=Flat.HEAVY,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,26),ZIndex=8})
  -- TODAY / NEXT: a small chip at the top right.
  card.chip=Flat.chip(cell,'TODAY',{size=Flat.SIZE.tiny+3,color=INK,font=Flat.HEAVY})
  card.chip.AnchorPoint=Vector2.new(1,0);card.chip.Position=UDim2.new(1,-10,0,12);card.chip.ZIndex=9;card.chip.Visible=false
  Flat.round(card.chip,'pill')
  card.mark=Flat.new('Frame',cell,{Name='Mark',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,40),Size=UDim2.fromOffset(64,64),ZIndex=6})
  card.amount=Flat.text(cell,'',30,INK,{Name='Amount',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(6,112),Size=UDim2.new(1,-12,0,36),ZIndex=8,TextScaled=false})
  card.sub=Flat.text(cell,'',16,INK,{Name='Sub',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(6,148),Size=UDim2.new(1,-12,0,22),ZIndex=8})
  card.dim=Flat.new('Frame',cell,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=PALE,BackgroundTransparency=1,ZIndex=10,Active=false})
  Flat.round(card.dim,R)
  card.tick=tick(Flat.new('Frame',cell,{Name='TickHolder',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=12,Active=false}))
  card.flash=Flat.new('Frame',cell,{Name='Flash',Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BackgroundTransparency=1,ZIndex=13,Active=false})
  Flat.round(card.flash,R)
  self.cards[day]=card
 end
 local function now() return workspace:GetServerTimeNow() end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  -- One row, or two (days 1-4, then 5-7) when that shows the cards bigger.
  local n=#Daily.DAYS
  local oneW=(n-1)*(CW+GAP)+WIDE
  local top=BAR_H+LINE_H+8
  local oneH=top+CH+20+BUTTON_H
  local twoW=4*CW+3*GAP
  local twoH=top+CH*2+GAP+20+BUTTON_H
  local s1=math.min(1,(v.X-32)/oneW,(v.Y-32)/oneH)
  local s2=math.min(1,(v.X-32)/twoW,(v.Y-32)/twoH)
  local two=s2>s1+.02
  local W,H=two and twoW or oneW,two and twoH or oneH
  panel.Size=UDim2.fromOffset(W,H);scale.Scale=two and s2 or s1
  local x,y=0,top
  for day,card in ipairs(self.cards) do
   if two and day==5 then x=0;y+=CH+GAP end
   card.base=UDim2.fromOffset(x,y);card.cell.Position=card.base;card.want=nil
   x+=card.w+GAP
  end
 end
 local function flash(card)
  card.flash.BackgroundTransparency=.1;Flat.tween(card.flash,.6,{BackgroundTransparency=1})
 end
 function self:paint(p)
  if not p then return end
  local t=now()
  local s=Daily.state(p,t)
  for day,card in ipairs(self.cards) do
   local r=Daily.reward(p,day)
   local key=r.kind..':'..tostring(r.ore)
   if card.kind~=key then
    card.kind=key
    for _,c in ipairs(card.mark:GetChildren()) do c:Destroy() end
    local color=tint(r.kind,r.ore)
    if r.kind=='dust' then dust(card.mark,color) elseif r.kind=='drone' then drone(card.mark) else coin(card.mark) end
    card.grad.Color=fall(color)
    for _,d in ipairs(card.dots) do d.ImageColor3=color:Lerp(WHITE,.6) end
   end
   card.amount.Text=amountText(r);card.sub.Text=subText(r)
   local done=day<s.day or (day==s.day and not s.ready)
   local today=day==s.day and s.ready
   local nextUp=not s.ready and day==(s.day%#Daily.DAYS+1)
   card.tick.Visible=done
   card.dim.BackgroundTransparency=done and .45 or 1
   card.chip.Visible=today or nextUp
   card.chip.Text=today and 'TODAY' or 'NEXT'
   card.chip.BackgroundColor3=today and INK or Flat.C.soot
   card.edge.Thickness=today and 3.5 or 2
   if card.base then
    local want=card.base+UDim2.fromOffset(0,today and -8 or 0)
    if card.want~=want then card.want=want;Flat.tween(card.cell,.25,{Position=want}) end
   end
  end
  if self.pending and os.clock()-self.pending>5 then self.pending=nil end
  -- (Set only when it changes: a set repaints the button.)
  local text,on=self.pending and '···' or (s.ready and 'CLAIM DAY '..s.day) or 'NEXT IN '..clock(s.left),s.ready and not self.pending
  if text~=self.claimText or on~=self.claimOn then
   self.claimText,self.claimOn=text,on
   if on then claim.set(text,nil,Flat.ON_MESH.mint,true) else claim.set(text,Flat.C.stone,INK,false) end
  end
 end
 function self:claim()
  local p=o.profile();if not p or self.pending then return end
  local s=Daily.state(p,now())
  if not s.ready then
   if o.notify then o.notify('Come back tomorrow') end
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   return
  end
  if o.send() then self.pending=os.clock();self:paint(p) end
 end
 -- A claim landed (the server's MA_DailyClaim): the card flashes, a chime,
 -- and the reward floats up in the middle (a big moment: outlined words).
 local function landed(raw)
  local day,kind,cash,ore,amount,gotDrone=string.match(raw,'^(%d+)|(%a+)|(%d+)|(%d+)|(%d+)|(%d)|')
  day=tonumber(day);if not day then return end
  self.pending=nil
  local card=self.cards[day]
  if card then flash(card) end
  if o.audio then o.audio:play('sale_credit',nil,{level=.55}) end
  local words=kind=='dust' and ('+'..amount..' '..Shops.dustName(tonumber(ore)))
   or ((gotDrone=='1' and 'A FREE DRONE  ' or '')..'+'..Flat.money(tonumber(cash)))
  -- (Over the bar while the screen is open: at a third of the way down it
  -- sat on the cards. First look, Dec 8.)
  local y=gui.Enabled and .1 or .3
  local pop=Flat.new('Frame',popGui,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,y,0),Size=UDim2.fromOffset(700,120),ZIndex=40})
  local name=Flat.label(pop,'DAY '..day,50,WHITE,{Size=UDim2.new(1,0,0,60),ZIndex=41})
  Flat.shine(name,GOLD)
  local pay=Flat.label(pop,words,30,tint(kind,tonumber(ore)),{Size=UDim2.new(1,0,0,36),Position=UDim2.fromOffset(0,64),ZIndex=41})
  local grow=Flat.new('UIScale',pop,{Scale=.6})
  Flat.tween(grow,.22,{Scale=1},Enum.EasingStyle.Back,Enum.EasingDirection.Out)
  task.delay(1.6,function()
   if not pop.Parent then return end
   Flat.tween(pop,.5,{Position=UDim2.new(.5,0,y-.06,0)})
   for _,t in ipairs({name,pay}) do
    Flat.tween(t,.5,{TextTransparency=1})
    local stroke=t:FindFirstChildOfClass('UIStroke');if stroke then Flat.tween(stroke,.5,{Transparency=1}) end
   end
   task.delay(.55,function() pop:Destroy() end)
  end)
  local p=o.profile();if p and gui.Enabled then self:paint(p) end
 end
 -- (Its own layer over the screen, so it shows open or shut.)
 popGui=Flat.new('ScreenGui',o.parent,{Name='DailyPop',ResetOnSpawn=false,DisplayOrder=31,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 o.player:GetAttributeChangedSignal('MA_DailyClaim'):Connect(function()
  local raw=o.player:GetAttribute('MA_DailyClaim')
  if type(raw)=='string' and raw~=self.serial then self.serial=raw;landed(raw) end
 end)
 function self:update(p) if gui.Enabled then self:paint(p) end end
 function self:isOpen() return gui.Enabled end
 -- Whether today's reward waits (the HUD square's green dot).
 function self.ready()
  local p=o.profile()
  return p~=nil and Daily.state(p,now()).ready
 end
 function self:open()
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true
  layout()
  self:paint(p)
  if not was then
   veil.BackgroundTransparency=1;Flat.tween(veil,.35,{BackgroundTransparency=.3});Flat.blur(true,.35)
   -- (The cards come up one after another, today's to its lifted place.)
   for k,card in ipairs(self.cards) do
    local want=card.want or card.base
    card.cell.Position=want+UDim2.fromOffset(0,32+k*8);Flat.tween(card.cell,.3+k*.05,{Position=want})
   end
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled then GS.SelectedObject=claim.root end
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
 -- Once a second while open: the countdown, and a new day turning over.
 local last=0
 RS.Heartbeat:Connect(function()
  if not gui.Enabled or os.clock()-last<1 then return end
  last=os.clock()
  local p=o.profile();if p then self:paint(p) end
 end)
 return self
end
return V
