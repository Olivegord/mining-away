-- The Quartz Workshop and Star Shop rows (opened from menus only since the
-- Gear Shop took the stands) and the Gear Shop below, all in the Flat kit
-- (rounded, white, Roblox-minimal).
local V={}
local INK=Shops.Flat.C.coal
local BLUE=Shops.Flat.C.blue
local WHITE=Shops.Flat.C.white
local function rounded(U,parent,pos,size,color,edge)
 return Shops.Flat.round(U.frame(parent,pos,size,color),Shops.Flat.R.cell)
end
local function label(U,parent,pos,size,text,pixels,bold)
 local t=U.text(parent,pos,size,text,pixels,INK,bold)
 t.FontFace=bold and Shops.Flat.MONO_BOLD or Shops.Flat.SANS
 return t
end
local function action(U,parent,pos,size,text,callback,enabled,color)
 local F=Shops.Flat
 local b=U.button(parent,pos,size,text,callback,F.C.green)
 U.setEnabled(b,enabled);b.BackgroundColor3=enabled and F.C.green or F.C.paper
 b.TextColor3=enabled and F.C.white or F.C.taupe
 b.TextStrokeTransparency=1;b.FontFace=F.HEAVY;b.TextSize=15;b.TextWrapped=true
 return b
end
local function percent(value) return string.format('%g%%',value*100) end
function V.effect(c)
 local e=c.effects;local parts={}
 if e.doubleBeam then return 'Two lasers cut the same crystal for 2× damage' end
 if e.twinThrusters then return 'Two thrusters double top flight speed' end
 if e.oreDuplicator then return '2× cargo value from this miner' end
 if e.compactor then return 'Presses loose ore into one equal-value block' end
 if e.batchPress then return 'Press a full batch with one fewer rock' end
 if e.denserPacking then return '+'..e.denserPacking..' rocks per full block' end
 if e.cargoRack then return '+'..e.cargoRack..' cargo mount per Emptier' end
 if e.battery then table.insert(parts,'+'..e.battery..' battery') end
 if e.plotAuto then table.insert(parts,'Auto retarget in side fields') end
 if e.aftershock then table.insert(parts,'Cracks hit one weak rock.\n'..percent(e.aftershock)..' of source HP.') end
 if e.reclaim then table.insert(parts,Workshop.reclaimDescription(e.reclaim)) end
 if e.liveWire then table.insert(parts,'+'..percent(e.liveWire)..' laser damage above half battery') end
 if e.shiftRelay then table.insert(parts,Workshop.shiftDescription(e.shiftRelay)) end
 if e.earlyDrop then table.insert(parts,(Workshop.LOOSE_SEAMS_TEXT:gsub('\n',' '))) end
 if e.fieldCharge then table.insert(parts,'Recharge at the pin · '..e.fieldCharge..' battery/s') end
 if e.deepCut then table.insert(parts,'+'..percent(e.deepCut)..' laser damage in Ruby through Emerald') end
 if e.magnetRange then table.insert(parts,'+'..e.magnetRange..' studs of ore pickup reach') end
 for _,k in ipairs({'mining','startup','capacity','speed','yield','fork'}) do
  if e[k] then
   local names={mining='mining power',startup='startup rate',capacity='backpack',speed='flight speed',yield='ore yield',fork='nearby damage'}
   table.insert(parts,(k=='fork' and '' or '+')..percent(e[k])..' '..names[k])
  end
 end
 return table.concat(parts,' · ')
end
local function nextEffect(row)
 local r=row.next and row.next.preview and row.next.preview[1]
 if not r then return row.reason or 'Fully stacked' end
 local unit=r.unit or '';if unit~='' and unit~='%' and unit~='×' then unit=' '..unit end
 return string.format('Next: %s %g → %g%s',r.label,r.before,r.after,unit)
end
function V.decorate(U,sheet,title,subtitle,close)
 local F=Shops.Flat
 F.flatten(sheet);sheet.BackgroundColor3=F.C.bone;F.round(sheet,F.R.panel)
 title.FontFace=F.HEAVY;title.Text='Workshop';title.TextSize=22
 title.TextColor3=F.C.coal;title.TextStrokeTransparency=1
 subtitle.TextColor3=F.C.ash;subtitle.FontFace=F.SANS_BOLD;subtitle.TextSize=14
 F.flatten(close);close.BackgroundColor3=F.C.red;close.TextColor3=F.C.white;close.FontFace=F.HEAVY;close.TextSize=18;close.TextStrokeTransparency=1;F.round(close,F.R.button)
end
function V.render(U,parent,options)
 local p,width=options.profile,options.width
 local pending=p.run.pendingOffer
 local balance=Shops.balance(p,'Quartz')
 local narrow=width<560
 local header=rounded(U,parent,UDim2.fromOffset(2,2),UDim2.fromOffset(width-4,76),WHITE)
 label(U,header,UDim2.fromOffset(12,7),UDim2.fromOffset(width-26,28),balance..' Quartz available',19,true)
 label(U,header,UDim2.fromOffset(12,36),UDim2.fromOffset(width-26,30),'Stack installed cards here. Find new cards at the Pack Counter.',15,false)
 local y=88
 label(U,parent,UDim2.fromOffset(4,y),UDim2.fromOffset(width-8,29),'Installed upgrades · this run',18,true)
 y+=34

 local rows=p.workshop or {}
 if #rows==0 then
  label(U,parent,UDim2.fromOffset(4,y),UDim2.fromOffset(width-12,40),'Pick an upgrade from a pack to install it. Buy more stacks here.',15,false)
 end
 for _,row in ipairs(rows) do
  local c=row.card
  local entry=Workshop.BY_ID[c.cardId]
  local color=Color3.fromRGB(unpack(entry.color))
  local h=narrow and 144 or 106
  local card=rounded(U,parent,UDim2.fromOffset(2,y),UDim2.fromOffset(width-4,h),WHITE);card.Name='Upgrade_'..entry.id
  local icon=rounded(U,card,UDim2.fromOffset(10,12),UDim2.fromOffset(42,42),color:Lerp(WHITE,.65),color)
  U.icon(icon,entry.icon,UDim2.fromOffset(4,4),UDim2.fromOffset(34,34),color)
  local copyWidth=width-(narrow and 76 or 228)
  local hardware=Workshop.isHardware(c)
  label(U,card,UDim2.fromOffset(62,6),UDim2.fromOffset(copyWidth,28),entry.title..(hardware and '' or ('  '..c.level..'×')),18,true)
  local effectSize=narrow and (c.effects.shiftRelay or c.effects.reclaim or c.effects.aftershock) and 13 or 15
  label(U,card,UDim2.fromOffset(62,34),UDim2.fromOffset(copyWidth,43),V.effect(c),effectSize,false)
  label(U,card,UDim2.fromOffset(narrow and 12 or 62,narrow and 77 or 76),
   UDim2.fromOffset(narrow and width-28 or copyWidth,20),hardware and ('Fitted to '..(c.targetName or 'miner')) or nextEffect(row),14,false)
  local cost=row.next and ('Add stack · '..row.cost..' Quartz') or (hardware and 'Installed' or 'Maxed')
  local b=action(U,card,UDim2.fromOffset(narrow and 12 or width-154,narrow and 101 or 30),UDim2.fromOffset(narrow and width-28 or 140,36),
   cost,function() options.onBuy(c,c.level) end,options.canBuy and not pending and row.next~=nil and balance>=row.cost)
  b.Name='AddStack_'..entry.id
  y+=h+9
 end
end
function V.renderStars(U,parent,options)
 local p,width=options.profile,options.width
 local balance=p.run.stars or 0
 label(U,parent,UDim2.fromOffset(4,4),UDim2.fromOffset(width-8,44),'Choose a pack upgrade to earn Stars. Buy travel and automation perks here for this run.',15,false)
 local y=55
 for _,entry in ipairs(Workshop.STAR_CATALOG) do
  local level=Workshop.starLevel(p,entry.id)
  if entry.legacy and level==0 then continue end
  local price=Workshop.starPrice(entry,level)
  local card=rounded(U,parent,UDim2.fromOffset(3,y),UDim2.fromOffset(width-6,102),WHITE)
  label(U,card,UDim2.fromOffset(12,7),UDim2.fromOffset(width-26,24),entry.title,19,true)
  local detail=entry.description
  label(U,card,UDim2.fromOffset(12,33),UDim2.fromOffset(width-26,21),detail,15,false)
  label(U,card,UDim2.fromOffset(12,57),UDim2.fromOffset(width-146,36),level..' / '..entry.max..' owned',14,true)
  action(U,card,UDim2.fromOffset(width-124,57),UDim2.fromOffset(104,36),level>=entry.max and 'MAX' or price..' Stars',
   function() options.onBuy(entry.id,level) end,options.canBuy and not entry.legacy and level<entry.max and balance>=price,Color3.fromRGB(255,218,102))
  y+=111
 end
end
-- The Gear Shop (owner, Nov 25: "a nice scrollable grid shop with buy 1x,
-- buy max buttons"; then, last: "this is roblox for kids", "i do like the
-- grid pattern and the whites", "roblox and minimal"). A white panel with a
-- faint grid pattern, rounded white tiles on a grid: a name, the levels as
-- rounded squares (blue: owned), what the next level gives, the price with a
-- coin, and two buttons you press down: 1x (green) and MAX (gold). Own
-- ScreenGui above the HUD; the server owns prices and buys several levels in
-- one receipt (Shops.buyGear count).
local TS=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('RunService')
local GS=game:GetService('GuiService')
local Flat=Shops.Flat
local FC=Flat.C
local fnew=Flat.new
V.money=Flat.money
V.flat=Flat
V.TITLE=Enum.Font.BuilderSansBold;V.BODY=Enum.Font.BuilderSans
local function tween(o,t,props,style,dir) local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quint,dir or Enum.EasingDirection.Out),props);x:Play();return x end
local function shake(o)
 if o:GetAttribute('Shaking') then return end
 o:SetAttribute('Shaking',true)
 local base=o.Position
 task.spawn(function()
  for _,dx in ipairs({-6,5,-4,3,-2,0}) do o.Position=base+UDim2.fromOffset(dx,0);task.wait(.03) end
  o.Position=base;o:SetAttribute('Shaking',nil)
 end)
end
-- The HUD's small chrome in the same language: rounded; light=true for the
-- white buttons (mute, crew), otherwise a dark rounded chip.
function V.skin(o,_radius,alpha,light)
 Flat.flatten(o)
 o.BackgroundColor3=light and FC.bone or FC.coal
 o.BackgroundTransparency=alpha or (light and 0 or .12)
 Flat.round(o,Flat.R.button)
 if o:IsA('GuiButton') then o:SetAttribute('EnabledColor',o.BackgroundColor3) end
 if o:IsA('TextLabel') or o:IsA('TextButton') then o.FontFace=Flat.HEAVY;o.TextColor3=light and FC.coal or FC.white;o.TextStrokeTransparency=1 end
 return o
end
local SHORT={[' studs']='',['%']='%',['°']='°',['/s']='/s',['']=''}
local function unit(e) local u=SHORT[e.unit];if u==nil then u=e.unit end;return u end
local function hex(c) return string.format('#%02X%02X%02X',math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5)) end
local GREEN_TEXT=Color3.fromRGB(28,160,64)
local function delta(e,from,to)
 return string.format('%g%s → <font color="%s">%g%s</font>',e.value(from),unit(e),hex(GREEN_TEXT),e.value(to),unit(e))
end
-- How many levels the wallet covers from here, and what they cost together.
local function affordable(e,level,bal)
 local n,total=0,0
 while level+n<e.max do
  local price=Shops.gearPrice(e,level+n)
  if total+price>bal then break end
  total+=price;n+=1
 end
 return n,total
end
V.affordable=affordable
-- Each shop's own colour and letter, on its badge (the world's stands: the
-- Vacuum stand red, the Crew stand blue).
local SHOPS={Vacuum={name='Vacuum Shop',color=FC.red,letter='V'},Crew={name='Crew Shop',color=FC.blue,letter='C'}}
function V.gear(o)
 local self={tab='Vacuum',rows={},pending={}}
 local gui=fnew('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 -- Behind it the world is blurred and dimmed; a click there closes it.
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=FC.coal,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=FC.bone,ZIndex=3})
 Flat.round(panel,Flat.R.panel)
 local shade=Flat.shadow(panel,8,.7)
 local pop=Flat.pop(panel,.01,1)
 local shadePop=Flat.pop(shade,.01,1)
 self.gui,self.holder=gui,panel
 local PAD,GAP,CELL,BADGE=16,12,156,44
 local TOP=PAD+BADGE+PAD
 -- Header: the shop's badge and name, the wallet, a red close button.
 local badge=Flat.block(panel,FC.red,{Name='Badge',Position=UDim2.fromOffset(PAD,PAD),Size=UDim2.fromOffset(BADGE,BADGE),ZIndex=5},12)
 local letter=Flat.text(badge,'V',26,FC.white,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=6})
 local title=Flat.text(panel,'',26,FC.coal,{FontFace=Flat.HEAVY,Position=UDim2.fromOffset(PAD+BADGE+12,PAD),Size=UDim2.new(.5,-PAD-BADGE-12,0,BADGE),ZIndex=5})
 local walletPill=Flat.pill(panel,FC.paper,{Name='WalletPill',AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-PAD-BADGE-10,0,PAD+4),Size=UDim2.fromOffset(0,36),
  AutomaticSize=Enum.AutomaticSize.X,ZIndex=5})
 fnew('UIPadding',walletPill,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,14)})
 fnew('UIListLayout',walletPill,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
 local coin=Flat.coin(walletPill,22,{LayoutOrder=1,ZIndex=6})
 local wallet=Flat.text(walletPill,'$0',20,FC.coal,{Name='Wallet',FontFace=Flat.HEAVY,Size=UDim2.fromOffset(0,36),AutomaticSize=Enum.AutomaticSize.X,LayoutOrder=2,ZIndex=6})
 local close=Flat.button(panel,{size=UDim2.fromOffset(BADGE,BADGE+4),color=FC.red,onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,-PAD,0,PAD-2)
 Flat.cross(close.face,FC.white,4)
 -- The grid area: a faint grid pattern under the tiles.
 local field=Flat.block(panel,FC.bone,{Name='Field',Position=UDim2.fromOffset(PAD,TOP),Size=UDim2.new(1,-PAD*2,1,-TOP-PAD),ZIndex=4},0)
 Flat.gridPattern(field,24,FC.paper,0,4)
 local list=fnew('ScrollingFrame',panel,{Name='Grid',Position=UDim2.fromOffset(0,TOP-4),Size=UDim2.new(1,0,1,-TOP+4-PAD+4),BackgroundTransparency=1,ZIndex=5,
  ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=6,ScrollBarImageColor3=FC.taupe,CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,VerticalScrollBarInset=Enum.ScrollBarInset.None,Selectable=false})
 local grid=fnew('UIGridLayout',list,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(200,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
 fnew('UIPadding',list,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,8)})
 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  for _,st in ipairs(o.stations()) do if st and (st.Position-root.Position).Magnitude<20 then return true end end
  return false
 end
 local function count(tab) local n=0;for _,e in ipairs(Shops.GEAR) do if e.tab==tab and not e.hidden then n+=1 end end;return n end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local W=math.floor(math.min(780,v.X-32))
  local cols=W>=620 and 3 or W>=400 and 2 or 1
  local cw=math.floor((W-PAD*2-(cols-1)*GAP)/cols)
  grid.CellSize=UDim2.fromOffset(cw,CELL)
  local rows=math.max(1,math.ceil(count(self.tab)/cols))
  local H=math.min(TOP+rows*CELL+(rows-1)*GAP+PAD+8,math.floor(v.Y-96))
  panel.Size=UDim2.fromOffset(W,H)
  title.Visible=W>=440
 end
 local function buy(row,which)
  local p=o.profile();if not p then return end
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  if level>=e.max or self.pending[e.id] then return end
  local b=which=='max' and row.max or row.one
  if not near() then o.notify('Walk back to the shop');shake(b.root);return end
  local n=affordable(e,level,balance())
  if n<1 then
   shake(b.root);shake(walletPill)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   o.notify('Need '..Flat.money(Shops.gearPrice(e,level)-balance())..' more');return
  end
  if o.send(e.id,level,which=='max' and n or 1) then self.pending[e.id]=os.clock();row.price.Text='···' end
 end
 local function buildCell(e,index)
  -- A white tile on a darker lip, like a button that is not pressed.
  local cell=fnew('Frame',list,{Name=e.id,BackgroundTransparency=1,LayoutOrder=index,ZIndex=6})
  Flat.block(cell,FC.stone,{Name='Lip',Position=UDim2.fromOffset(0,4),Size=UDim2.new(1,0,1,-4),ZIndex=6},Flat.R.cell)
  local face=Flat.block(cell,FC.white,{Name='Face',Size=UDim2.new(1,0,1,-4),ZIndex=7},Flat.R.cell)
  local scale=fnew('UIScale',cell,{Scale=1})
  local row={entry=e,cell=cell,face=face,scale=scale,level=-1}
  row.title=Flat.text(face,e.title,18,FC.coal,{FontFace=Flat.HEAVY,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,22),
   TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=8})
  local strip=fnew('Frame',face,{BackgroundTransparency=1,Position=UDim2.fromOffset(14,38),Size=UDim2.new(1,-28,0,14),ZIndex=8})
  row.squares=Flat.squares(strip,e.max,14,5,FC.paper)
  for _,sq in ipairs(row.squares) do sq.ZIndex=8;fnew('UIScale',sq,{Scale=1}) end
  row.stat=Flat.text(face,'',15,FC.ash,{RichText=true,Position=UDim2.fromOffset(14,58),Size=UDim2.new(1,-28,0,20),ZIndex=8})
  local priceRow=fnew('Frame',face,{BackgroundTransparency=1,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-12),Size=UDim2.new(1,-150,0,32),ZIndex=8})
  fnew('UIListLayout',priceRow,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
  row.coin=Flat.coin(priceRow,18,{LayoutOrder=1,ZIndex=9})
  row.price=Flat.text(priceRow,'',21,FC.coal,{FontFace=Flat.HEAVY,Size=UDim2.new(1,-24,1,0),LayoutOrder=2,ZIndex=9,TextTruncate=Enum.TextTruncate.AtEnd})
  row.maxBadge=Flat.pill(face,FC.green,{Name='Maxed',AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-14),Size=UDim2.fromOffset(76,30),Visible=false,ZIndex=9})
  Flat.text(row.maxBadge,'MAX',16,FC.white,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=10})
  row.max=Flat.button(face,{text='MAX',textSize=15,color=FC.gold,size=UDim2.fromOffset(62,40),onClick=function() buy(row,'max') end})
  row.max.root.Name='BuyMax';row.max.root.AnchorPoint=Vector2.new(1,1);row.max.root.Position=UDim2.new(1,-12,1,-10)
  row.one=Flat.button(face,{text='1x',textSize=16,color=FC.green,size=UDim2.fromOffset(50,40),onClick=function() buy(row,'one') end})
  row.one.root.Name='BuyOne';row.one.root.AnchorPoint=Vector2.new(1,1);row.one.root.Position=UDim2.new(1,-12-62-6,1,-10)
  -- Pointing at a button previews what it buys: the squares it would
  -- fill, the value after, and (for MAX) the whole price.
  for which,b in pairs({one=row.one,max=row.max}) do
   b.root.MouseEnter:Connect(function() row.hover=which;local p=o.profile();if p then self:paintRow(row,p,false) end end)
   b.root.SelectionGained:Connect(function() row.hover=which;local p=o.profile();if p then self:paintRow(row,p,false) end end)
   local function leave() if row.hover==which then row.hover=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end end
   b.root.MouseLeave:Connect(leave);b.root.SelectionLost:Connect(leave)
  end
  return row
 end
 local PREVIEW=FC.blue:Lerp(FC.white,.55)
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  local maxed=level>=e.max
  local n,total=affordable(e,level,balance())
  local reach=maxed and 0 or (row.hover=='max' and math.max(1,n) or 1)
  -- Owned levels are blue; the ones a click would buy are light blue
  -- (grey when you cannot pay for them yet). A maxed tile's squares go green.
  for i,sq in ipairs(row.squares) do
   local nextOne=i>level and i<=level+reach
   sq.BackgroundColor3=maxed and FC.green or i<=level and FC.blue or nextOne and (n>0 and PREVIEW or FC.stone) or FC.paper
  end
  row.one.root.Visible=not maxed;row.max.root.Visible=not maxed
  row.maxBadge.Visible=maxed;row.price.Parent.Visible=not maxed
  if maxed then
   row.stat.Text=string.format('%g%s',e.value(level),unit(e))
   row.stat.TextColor3=FC.soot
  else
   row.stat.Text=delta(e,level,level+reach)
   row.stat.TextColor3=FC.ash
   if not self.pending[e.id] then row.price.Text=Flat.money(row.hover=='max' and n>1 and total or Shops.gearPrice(e,level)) end
   local on=n>0
   row.price.TextColor3=on and FC.coal or FC.ash
   row.one.set(nil,on and FC.green or FC.paper,on and FC.white or FC.taupe,on)
   row.max.set(nil,on and FC.gold or FC.paper,on and FC.coal or FC.taupe,on)
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,row.level,level) end
  row.level=level
 end
 function self:celebrate(row,from,to)
  -- The tile hops; the new squares pop in one by one.
  local maxed=to>=row.entry.max
  row.scale.Scale=1.06;tween(row.scale,.45,{Scale=1},Enum.EasingStyle.Back)
  row.face.BackgroundColor3=maxed and Color3.fromRGB(226,250,232) or Color3.fromRGB(226,240,255)
  tween(row.face,.6,{BackgroundColor3=FC.white})
  for i=from+1,to do
   local sq=row.squares[i];local s=sq and sq:FindFirstChildOfClass('UIScale')
   if s then
    s.Scale=.2
    task.delay((i-from-1)*.06,function() if s.Parent then tween(s,.35,{Scale=1},Enum.EasingStyle.Back) end end)
   end
  end
  if o.audio then o.audio:play('sale_gem',nil,{level=.5});task.delay(.1,function() o.audio:play('sale_credit',nil,{level=.5}) end) end
 end
 function self:setTab(name)
  self.tab=name
  -- Two shops, one per stand (owner, Nov 25: "they should be seperate shops").
  local look=SHOPS[name] or SHOPS.Vacuum
  title.Text=look.name;badge.BackgroundColor3=look.color;letter.Text=look.letter
  for _,row in ipairs(self.rows) do row.cell:Destroy() end
  table.clear(self.rows)
  local p=o.profile()
  local i=0
  for _,e in ipairs(Shops.GEAR) do
   if e.tab==name and not e.hidden then
    i+=1;local row=buildCell(e,i);table.insert(self.rows,row)
    if p then self:paintRow(row,p,false) end
   end
  end
  layout()
  list.CanvasPosition=Vector2.zero
 end
 function self:update(p)
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  if not p then return end
  for _,row in ipairs(self.rows) do
   if self.pending[row.entry.id] and Shops.gearLevel(p,row.entry.id)~=row.level then self.pending[row.entry.id]=nil end
   self:paintRow(row,p,true)
  end
  local target=Shops.balance(p,'Quartz')
  if target~=shownMoney then
   local from=shownMoney;shownMoney=target
   if gui.Enabled then
    local value=Instance.new('NumberValue');value.Value=from
    value.Changed:Connect(function(v) wallet.Text=Flat.money(v) end)
    tween(value,.45,{Value=target}).Completed:Connect(function() wallet.Text=Flat.money(target);value:Destroy() end)
   else wallet.Text=Flat.money(target) end
  end
 end
 function self:isOpen() return gui.Enabled end
 function self:open(tab)
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true;shownMoney=Shops.balance(p,'Quartz');wallet.Text=Flat.money(shownMoney)
  if not was or tab~=self.tab or #self.rows==0 then self:setTab(tab or self.tab) else layout() end
  if not was then
   veil.BackgroundTransparency=1;tween(veil,.3,{BackgroundTransparency=.62});Flat.blur(true,.3)
   for _,sc in ipairs({pop,shadePop}) do sc.Scale=.9;tween(sc,.4,{Scale=1},Enum.EasingStyle.Back) end
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.rows[1] then GS.SelectedObject=self.rows[1].one.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  tween(veil,.14,{BackgroundTransparency=1});Flat.blur(false,.2)
  tween(shadePop,.14,{Scale=.94},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
  tween(pop,.14,{Scale=.94},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;pop.Scale=1;shadePop.Scale=1
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 -- Only a click outside the panel closes it.
 veil.Activated:Connect(function()
  local m=UIS:GetMouseLocation()
  local a,s=panel.AbsolutePosition,panel.AbsoluteSize
  if m.X>=a.X-8 and m.X<=a.X+s.X+8 and m.Y>=a.Y-8 and m.Y<=a.Y+s.Y+8 then return end
  self:close()
 end)
 UIS.InputBegan:Connect(function(input)
  if gui.Enabled and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then self:close() end
 end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if gui.Enabled then layout() end end)
 -- Walking away closes it; a purchase the server never answered clears.
 local last=0
 RS.Heartbeat:Connect(function()
  if not gui.Enabled or os.clock()-last<.2 then return end
  last=os.clock()
  for _,row in ipairs(self.rows) do
   if self.pending[row.entry.id] and os.clock()-self.pending[row.entry.id]>4 then self.pending[row.entry.id]=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end
  end
  if not self.closing and not near() then self:close() end
 end)
 return self
end
return V
