-- The Quartz Workshop and Star Shop rows (opened from menus only since the
-- Gear Shop took the stands) and the Gear Shop below, all in the Flat kit.
local V={}
local INK=Shops.Flat.C.soot
local BLUE=Shops.Flat.C.soot
local WHITE=Shops.Flat.C.paper
local function rounded(U,parent,pos,size,color,edge)
 return U.frame(parent,pos,size,color)
end
local function label(U,parent,pos,size,text,pixels,bold)
 local t=U.text(parent,pos,size,text,pixels,INK,bold)
 t.FontFace=bold and Shops.Flat.MONO_BOLD or Shops.Flat.SANS
 return t
end
local function action(U,parent,pos,size,text,callback,enabled,color)
 local F=Shops.Flat
 local b=U.button(parent,pos,size,text,callback,F.C.soot)
 U.setEnabled(b,enabled);b.BackgroundColor3=enabled and F.C.soot or F.C.stone
 b.TextColor3=enabled and F.C.bone or F.C.ash
 b.TextStrokeTransparency=1;b.FontFace=F.MONO_BOLD;b.TextSize=14;b.TextWrapped=true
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
 F.flatten(sheet);sheet.BackgroundColor3=F.C.bone
 title.FontFace=F.MONO_BOLD;title.Text='WORKSHOP';title.TextSize=18
 title.TextColor3=F.C.soot;title.TextStrokeTransparency=1
 subtitle.TextColor3=F.C.ash;subtitle.FontFace=F.SANS;subtitle.TextSize=14
 F.flatten(close);close.BackgroundColor3=F.C.soot;close.TextColor3=F.C.bone;close.FontFace=F.MONO_BOLD;close.TextSize=18;close.TextStrokeTransparency=1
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
-- The Gear Shop, third look (owner, Nov 25: "UI OVERHAUL ... make the shop
-- also more mature, less icons and big boxes, and just a nice scrollable
-- grid shop with buy 1x, buy max buttons"). One flat grid in the Flat
-- language (Shops.Flat): each cell is a name, the levels as a row of
-- squares, the next value, a price and two buttons. No models, rays,
-- sparkles or confetti. Behind it the world goes warm grey under live
-- grain. Own ScreenGui above the HUD; the server owns prices and buys
-- several levels in one receipt (Shops.buyGear count).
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
-- The HUD's chrome in the same language: flat, square, one colour.
-- light=true for the bone blocks, otherwise the dark soot ones.
function V.skin(o,_radius,alpha,light)
 Flat.flatten(o)
 o.BackgroundColor3=light and FC.bone or FC.soot
 o.BackgroundTransparency=alpha or 0
 if o:IsA('GuiButton') then o:SetAttribute('EnabledColor',o.BackgroundColor3) end
 if o:IsA('TextLabel') or o:IsA('TextButton') then o.FontFace=Flat.MONO_BOLD;o.TextColor3=light and FC.soot or FC.bone;o.TextStrokeTransparency=1 end
 return o
end
local SHORT={[' studs']='',['%']='%',['°']='°',['/s']='/s',['']=''}
local function unit(e) local u=SHORT[e.unit];if u==nil then u=e.unit end;return u end
local function delta(e,from,to)
 return string.format('%g → %g%s',e.value(from),e.value(to),unit(e))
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
function V.gear(o)
 -- Fourth look (owner, Nov 25 later: "far too crowded compared to the
 -- amazing boxes and grids of the exemplar ... needs to be GREAT not simply
 -- good, especially the shop ... more abstract and overall larger ...
 -- animate in with some of the curves and techniques in the video"). The
 -- world behind is blurred (no grain). The panel is a composition of big
 -- blocks on a stone ground with thin seams: a dark rail (the shop's name
 -- over live grain, the wallet, a square close, a block of pure grain) and a
 -- two-column grid of large tiles. A tile shows a name, its levels as
 -- squares, a price and two buttons; what the next level does appears only
 -- while you point at a button. Opening: the panel opens out from its
 -- middle, the rail's blocks extend like drawn bars, wipes uncover the
 -- tiles one after another, and the level squares turn in from 45 degrees.
 local self={tab='Vacuum',rows={},pending={}}
 local gui=fnew('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=FC.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=FC.stone,ZIndex=2,ClipsDescendants=true})
 self.gui,self.holder=gui,panel
 local GAP,PAD=8,24
 local parts={}
 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  for _,st in ipairs(o.stations()) do if st and (st.Position-root.Position).Magnitude<20 then return true end end
  return false
 end
 local function count(tab) local n=0;for _,e in ipairs(Shops.GEAR) do if e.tab==tab and not e.hidden then n+=1 end end;return n end
 local W,H,RAIL,compact=900,560,280,false
 local function measure()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  W=math.floor(math.min(1000,v.X-48));H=math.floor(math.min(600,v.Y-64))
  compact=W<760
  RAIL=compact and 0 or 280
 end
 -- Built whole each time it opens (sizes follow the screen).
 local function build()
  if parts.stage then parts.stage:Destroy() end
  table.clear(self.rows)
  measure()
  panel.Size=UDim2.fromOffset(W,H)
  local stage=fnew('Frame',panel,{Name='Stage',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=3});parts.stage=stage
  local top=compact and 96 or 0
  -- The rail (or, on a narrow screen, a strip across the top).
  local title,wallet,close
  if compact then
   local strip=Flat.block(stage,FC.soot,{Name='Title',Size=UDim2.new(1,-72-GAP,0,top-GAP),ZIndex=4})
   Flat.grain(strip,.06,5)
   title=Flat.text(strip,'',34,FC.bone,{FontFace=Flat.HEAVY,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(.5,-PAD,1,0),ZIndex=6})
   wallet=Flat.text(strip,'',30,FC.bone,{Name='Wallet',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,-PAD,1,0),ZIndex=6})
   close=Flat.button(stage,{size=UDim2.fromOffset(72,top-GAP),color=FC.coal,onClick=function() self:close() end})
   close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.fromScale(1,0)
   parts.anim={{strip,'x',0,.6,.05}}
  else
   local nameBlock=Flat.block(stage,FC.soot,{Name='Title',Size=UDim2.fromOffset(RAIL,196),ZIndex=4})
   Flat.grain(nameBlock,.07,5)
   -- The mark: three squares in three greys, one of them all grain.
   local marks={}
   for k,c in ipairs({FC.bone,FC.taupe,FC.stone}) do
    local m=Flat.block(nameBlock,c,{Position=UDim2.fromOffset(PAD+(k-1)*22,PAD),Size=UDim2.fromOffset(16,16),ZIndex=6})
    if k==2 then Flat.grain(m,.6,7) end
    marks[k]=m
   end
   title=Flat.text(nameBlock,'',46,FC.bone,{FontFace=Flat.HEAVY,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,PAD,1,-PAD+6),Size=UDim2.new(1,-PAD*2,0,52),ZIndex=6})
   local walletBlock=Flat.block(stage,FC.bone,{Name='WalletBlock',Position=UDim2.fromOffset(0,196+GAP),Size=UDim2.fromOffset(RAIL-72-GAP,104),ZIndex=4})
   wallet=Flat.text(walletBlock,'',36,FC.soot,{Name='Wallet',FontFace=Flat.HEAVY,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(1,-PAD,1,0),ZIndex=6})
   close=Flat.button(stage,{size=UDim2.fromOffset(72,104),color=FC.coal,onClick=function() self:close() end})
   close.root.Position=UDim2.fromOffset(RAIL-72,196+GAP)
   local static=Flat.block(stage,FC.taupe,{Name='Static',Position=UDim2.fromOffset(0,196+GAP+104+GAP),Size=UDim2.new(0,RAIL,1,-(196+GAP+104+GAP)),ZIndex=4})
   Flat.grain(static,.5,5)
   local foot=Flat.block(static,FC.coal,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,PAD,1,-PAD),Size=UDim2.fromOffset(24,24),ZIndex=6})
   parts.anim={{nameBlock,'y',0,.65,.04},{walletBlock,'x',0,.55,.14},{static,'y',0,.8,.2},{foot,'turn',nil,.6,.5}}
   for k,m in ipairs(marks) do table.insert(parts.anim,{m,'turn',nil,.5,.3+k*.07}) end
  end
  close.root.Name='Close'
  Flat.cross(close.root,FC.bone,2)
  table.insert(parts.anim,{close.root,'x',1,.5,.22})
  parts.title,parts.wallet=title,wallet
  -- The grid.
  local gx=compact and 0 or RAIL+GAP
  local list=fnew('ScrollingFrame',stage,{Name='Grid',Position=UDim2.fromOffset(gx,top),Size=UDim2.new(1,-gx,1,-top),BackgroundTransparency=1,ZIndex=4,
   ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=6,ScrollBarImageColor3=FC.soot,CanvasSize=UDim2.new(),
   AutomaticCanvasSize=Enum.AutomaticSize.Y,VerticalScrollBarInset=Enum.ScrollBarInset.None,Selectable=false})
  local cols=(W-gx)>=520 and 2 or 1
  parts.cols=cols;parts.tw=math.floor(((W-gx)-(cols-1)*GAP)/cols);parts.areaH=H-top
  parts.grid=fnew('UIGridLayout',list,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(parts.tw,180),SortOrder=Enum.SortOrder.LayoutOrder})
  parts.list=list
 end
 local function buy(row,which)
  local p=o.profile();if not p then return end
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  if level>=e.max or self.pending[e.id] then return end
  local b=which=='max' and row.max or row.one
  if not near() then o.notify('Walk back to the shop');shake(b.root);return end
  local n=affordable(e,level,balance())
  if n<1 then
   shake(b.root);shake(parts.wallet)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   o.notify('Need '..Flat.money(Shops.gearPrice(e,level)-balance())..' more');return
  end
  if o.send(e.id,level,which=='max' and n or 1) then self.pending[e.id]=os.clock();row.price.Text='...' end
 end
 local function buildTile(e,index)
  local h=parts.tileH
  local tile=fnew('Frame',parts.list,{Name=e.id,BackgroundColor3=FC.paper,LayoutOrder=index,ZIndex=5,ClipsDescendants=true})
  local _,tileGrain=Flat.grain(tile,.04,6)
  local row={entry=e,cell=tile,grain=tileGrain,level=-1}
  Flat.text(tile,e.title,24,FC.soot,{FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(PAD,18),Size=UDim2.new(1,-PAD*2,0,30),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=7})
  -- The levels are the tile's big shape: squares sized to the tile.
  local sz=h>=260 and 32 or h>=200 and 24 or 18
  local strip=fnew('Frame',tile,{BackgroundTransparency=1,Position=UDim2.fromOffset(PAD,62),Size=UDim2.new(1,-PAD*2,0,sz),ZIndex=7})
  row.squares={}
  row.grains={}
  for k=1,e.max do
   -- (Each square sits in a holder so it can turn in about its middle.)
   local slot=fnew('Frame',strip,{BackgroundTransparency=1,Position=UDim2.fromOffset((k-1)*(sz+sz//3),0),Size=UDim2.fromOffset(sz,sz),ZIndex=7})
   local sq=fnew('Frame',slot,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),BackgroundColor3=FC.stone,ZIndex=7})
   local _,img=Flat.grain(sq,0,8)
   row.squares[k]=sq;row.grains[k]=img
  end
  row.stat=Flat.text(tile,'',18,FC.ash,{Position=UDim2.fromOffset(PAD,62+sz+12),Size=UDim2.new(1,-PAD*2,0,22),ZIndex=7,TextTransparency=1})
  row.price=Flat.text(tile,'',32,FC.soot,{FontFace=Flat.HEAVY,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,PAD,1,-PAD+4),Size=UDim2.new(1,-PAD-170,0,40),ZIndex=7,
   TextTruncate=Enum.TextTruncate.AtEnd})
  row.max=Flat.button(tile,{text='MAX',textSize=17,font=Flat.SANS_BOLD,size=UDim2.fromOffset(84,52),onClick=function() buy(row,'max') end})
  row.max.root.Name='BuyMax';row.max.root.AnchorPoint=Vector2.new(1,1);row.max.root.Position=UDim2.new(1,-PAD+8,1,-PAD+8)
  row.one=Flat.button(tile,{text='1×',textSize=17,font=Flat.SANS_BOLD,size=UDim2.fromOffset(64,52),onClick=function() buy(row,'one') end})
  row.one.root.Name='BuyOne';row.one.root.AnchorPoint=Vector2.new(1,1);row.one.root.Position=UDim2.new(1,-PAD+8-84-6,1,-PAD+8)
  for which,b in pairs({one=row.one,max=row.max}) do
   local function enter() row.hover=which;local p=o.profile();if p then self:paintRow(row,p,false) end end
   local function leave() if row.hover==which then row.hover=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end end
   b.root.MouseEnter:Connect(enter);b.root.SelectionGained:Connect(enter)
   b.root.MouseLeave:Connect(leave);b.root.SelectionLost:Connect(leave)
  end
  return row
 end
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  local maxed=level>=e.max
  local n,total=affordable(e,level,balance())
  local reach=(maxed or not row.hover) and 0 or (row.hover=='max' and math.max(1,n) or 1)
  for k,sq in ipairs(row.squares) do
   local nextOne=k>level and k<=level+reach
   sq.BackgroundColor3=k<=level and FC.soot or nextOne and FC.taupe or FC.stone
   row.grains[k].ImageTransparency=nextOne and (n>0 and .35 or .8) or 1
  end
  row.one.root.Visible=not maxed;row.max.root.Visible=not maxed
  -- What the next level does shows only while you point at a button.
  local showStat=row.hover~=nil and not maxed
  row.stat.Text=showStat and delta(e,level,level+reach) or ''
  if (row.stat.TextTransparency<.5)~=showStat then Flat.tween(row.stat,.25,{TextTransparency=showStat and 0 or 1}) end
  if maxed then
   row.price.Text='Max';row.price.TextColor3=FC.ash
   row.cell.BackgroundColor3=FC.stone
  else
   if not self.pending[e.id] then row.price.Text=Flat.money(row.hover=='max' and n>1 and total or Shops.gearPrice(e,level)) end
   local on=n>0
   row.price.TextColor3=on and FC.soot or FC.ash
   row.one.set(nil,on and FC.soot or FC.stone,on and FC.bone or FC.ash,on)
   row.max.set(nil,on and FC.coal or FC.stone,on and FC.bone or FC.ash,on)
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,row.level,level) end
  row.level=level
 end
 function self:celebrate(row,from,to)
  -- The tile flares with grain, and the new squares turn in one by one.
  row.grain.ImageTransparency=.45;Flat.tween(row.grain,.9,{ImageTransparency=.96})
  for k=from+1,to do
   local sq=row.squares[k]
   if sq then sq.BackgroundColor3=FC.soot;Flat.turnIn(sq,.55,(k-from-1)*.09) end
  end
  if o.audio then o.audio:play('sale_gem',nil,{level=.5});task.delay(.1,function() o.audio:play('sale_credit',nil,{level=.5}) end) end
 end
 function self:setTab(name)
  self.tab=name
  -- Two shops, one per stand (owner, Nov 25: "they should be seperate shops").
  if parts.title then parts.title.Text=name=='Crew' and 'Crew' or 'Vacuum' end
  for _,row in ipairs(self.rows) do row.cell:Destroy() end
  table.clear(self.rows)
  for _,f in ipairs(parts.fillers or {}) do f:Destroy() end
  parts.fillers={}
  -- The tiles fill the panel's height (fewer rows, bigger boxes); a spare
  -- cell in the last row is an abstract block, so the grid stays whole.
  if parts.grid then
   local n=count(name);local rows=math.max(1,math.ceil(n/parts.cols))
   parts.tileH=math.max(150,math.floor((parts.areaH-(rows-1)*GAP)/rows))
   parts.grid.CellSize=UDim2.fromOffset(parts.tw,parts.tileH)
   for k=1,rows*parts.cols-n do
    local filler=Flat.block(parts.list,k%2==1 and FC.taupe or FC.soot,{Name='Filler',LayoutOrder=1000+k,ZIndex=5,ClipsDescendants=true})
    Flat.grain(filler,k%2==1 and .5 or .08,6)
    local mark=Flat.block(filler,k%2==1 and FC.coal or FC.bone,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(40,40),ZIndex=7})
    table.insert(parts.fillers,filler);filler:SetAttribute('Mark',true);parts.fillerMarks=parts.fillerMarks or {};parts.fillerMarks[filler]=mark
   end
  end
  local p=o.profile()
  local i=0
  for _,e in ipairs(Shops.GEAR) do
   if e.tab==name and not e.hidden then
    i+=1;local row=buildTile(e,i);table.insert(self.rows,row)
    if p then self:paintRow(row,p,false) end
   end
  end
  if parts.list then parts.list.CanvasPosition=Vector2.zero end
 end
 -- The film's entrance (see the header).
 local function animateIn()
  panel.Size=UDim2.fromOffset(0,H);Flat.tween(panel,.6,{Size=UDim2.fromOffset(W,H)})
  for _,a in ipairs(parts.anim or {}) do
   if a[2]=='turn' then Flat.turnIn(a[1],a[4],a[5]) else Flat.extend(a[1],a[2],a[3],a[4],a[5]) end
  end
  for i,row in ipairs(self.rows) do
   local col=(i-1)%2;local line=math.floor((i-1)/2)
   local delay=.22+.07*(line*2+col)
   Flat.wipe(row.cell,FC.stone,.6,delay,i%2==1 and 'right' or 'left')
   for k,sq in ipairs(row.squares) do Flat.turnIn(sq,.5,delay+.25+.05*k) end
  end
  for k,filler in ipairs(parts.fillers or {}) do
   local delay=.22+.07*(#self.rows+k)
   Flat.wipe(filler,FC.stone,.7,delay,'left')
   local mark=parts.fillerMarks and parts.fillerMarks[filler]
   if mark then Flat.turnIn(mark,.7,delay+.3) end
  end
 end
 function self:update(p)
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  if not p then return end
  for _,row in ipairs(self.rows) do
   if self.pending[row.entry.id] and Shops.gearLevel(p,row.entry.id)~=row.level then self.pending[row.entry.id]=nil end
   self:paintRow(row,p,true)
  end
  local target=Shops.balance(p,'Quartz')
  if target~=shownMoney and parts.wallet then
   local from=shownMoney;shownMoney=target
   if gui.Enabled then
    local value=Instance.new('NumberValue');value.Value=from
    value.Changed:Connect(function(v) if parts.wallet then parts.wallet.Text=Flat.money(v) end end)
    Flat.tween(value,.6,{Value=target}).Completed:Connect(function() if parts.wallet then parts.wallet.Text=Flat.money(target) end;value:Destroy() end)
   else parts.wallet.Text=Flat.money(target) end
  end
 end
 function self:isOpen() return gui.Enabled end
 function self:open(tab)
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true;self.closing=false
  if not was then build() end
  shownMoney=Shops.balance(p,'Quartz');parts.wallet.Text=Flat.money(shownMoney)
  if not was or tab~=self.tab or #self.rows==0 then self:setTab(tab or self.tab) end
  if not was then
   Flat.blur(true,.45)
   veil.BackgroundTransparency=1;Flat.tween(veil,.45,{BackgroundTransparency=.62})
   animateIn()
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.rows[1] then GS.SelectedObject=self.rows[1].one.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  Flat.blur(false,.25)
  Flat.tween(veil,.2,{BackgroundTransparency=1})
  Flat.tween(panel,.22,{Size=UDim2.fromOffset(0,H)},Enum.EasingStyle.Exponential,Enum.EasingDirection.In).Completed:Connect(function()
   if not self.closing then return end
   gui.Enabled=false;self.closing=false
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
 local lastSize=Vector2.zero
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
  task.defer(function()
   if gui.Enabled and not self.closing and (gui.AbsoluteSize-lastSize).Magnitude>40 then
    lastSize=gui.AbsoluteSize;build();self:setTab(self.tab);local p=o.profile();if p then parts.wallet.Text=Flat.money(Shops.balance(p,'Quartz')) end
   end
  end)
 end)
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
