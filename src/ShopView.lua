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
-- A long ladder (Dec 3, the endless ladder: up to 30 levels) shows ten
-- squares at a time: the block of ten the next level is in, and its number.
local BLOCK=10
local function squareCount(e) return math.min(e.max,BLOCK) end
local function blockBase(e,level)
 if e.max<=BLOCK then return 0 end
 return math.clamp(math.floor(level/BLOCK)*BLOCK,0,e.max-BLOCK)
end
V.blockBase=blockBase
function V.gear(o)
 local self={store='Basic',rows={},pending={}}
 local gui=fnew('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 -- The world behind goes warm grey, under grain that never holds still.
 -- (Owner, Nov 25 later: "get the old shop back. this new one makes no
 -- sense" — this is that grid shop again, with the two notes made about it:
 -- "there should be static elements of ui, not just the bg blur (which
 -- should not be static)". Behind it the world is blurred under a pale tint,
 -- no grain; the grain is on the shop's own blocks.)
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=FC.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=FC.bone,ZIndex=2})
 self.gui,self.holder=gui,panel
 local HEAD,PAD,GAP,CELL=48,16,8,128
 -- (Owner, Dec 4, of the Shield Shop and then "all shop panels": "just maek
 -- the text black with no outline and larger". The cells' words were soot
 -- and ash at 12 to 14 px; they are black and a size or two up.)
 local INK=Color3.fromRGB(24,22,30)
 -- (Owner, Nov 26: gradients everywhere, real mesh gradients.) The panel is
 -- the ground's pastel rainbow, the header dusk, the cells frosted white over
 -- it; buying is mint, MAX is gold, closing is ember.
 Flat.mesh(panel,'ore')
 local head=Flat.block(panel,FC.soot,{Name='Head',Size=UDim2.new(1,0,0,HEAD),ZIndex=3})
 Flat.mesh(head,'dusk');Flat.depth(head,{pattern='gears',tone='dark',outline=false}) -- (Dec 4: the title bar wears what the screen is about.)
 local title=Flat.text(head,'',18,Flat.ON_MESH.dusk,{FontFace=Flat.MONO_BOLD,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(.5,-PAD,1,0),ZIndex=4})
 Flat.depthText(title)
 local wallet=Flat.text(head,'$0',24,Color3.fromRGB(255,214,120),{Name='Wallet',FontFace=Flat.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Right,
  Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,-HEAD-PAD,1,0),ZIndex=4})
 local close=Flat.button(head,{size=UDim2.fromOffset(HEAD,HEAD),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0)
 Flat.cross(close.root,FC.bone,2)
 -- A thin band under the header: the spectrum, drawn as a linear gradient.
 local band=Flat.grainBlock(panel,Color3.new(1,1,1),.25,{Name='Band',Position=UDim2.fromOffset(0,HEAD),Size=UDim2.new(1,0,0,4),ZIndex=3})
 Flat.linear(band,Flat.SPECTRUM)
 local list=fnew('ScrollingFrame',panel,{Name='Grid',Position=UDim2.fromOffset(0,HEAD+4),Size=UDim2.new(1,0,1,-HEAD-4),BackgroundTransparency=1,ZIndex=3,
  ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=FC.ash,CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,VerticalScrollBarInset=Enum.ScrollBarInset.None,Selectable=false})
 local grid=fnew('UIGridLayout',list,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(200,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
 fnew('UIPadding',list,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  local st=o.station(self.store)
  return st~=nil and (st.Position-root.Position).Magnitude<20
 end
 -- (The shops, Shops.STORES: whether this one is open to your drones.)
 local function storeOpen() return Shops.storeOpen(self.store,o.drones()) end
 local function count(store) return #Shops.shelf(store,o.profile()) end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local W=math.floor(math.min(760,v.X-32))
  local cols=W>=600 and 3 or W>=380 and 2 or 1
  local cw=math.floor((W-PAD*2-(cols-1)*GAP)/cols)
  grid.CellSize=UDim2.fromOffset(cw,CELL)
  local rows=math.max(1,math.ceil(count(self.store)/cols))
  local H=math.min(HEAD+4+PAD*2+rows*CELL+(rows-1)*GAP,math.floor(v.Y-96))
  panel.Size=UDim2.fromOffset(W,H)
 end
 local function buy(row,which)
  local p=o.profile();if not p then return end
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  if level>=e.max or self.pending[e.id] then return end
  local b=which=='max' and row.max or row.one
  if not storeOpen() then local st=Shops.STORE_BY_ID[self.store];shake(b.root);o.notify('The '..st.title..' opens at '..st.drones..' drones');return end
  if not near() then o.notify('Walk back to the shop');shake(b.root);return end
  local n=affordable(e,level,balance())
  if n<1 then
   shake(b.root);shake(wallet)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   o.notify('Need '..Flat.money(Shops.gearPrice(e,level)-balance())..' more');return
  end
  if o.send(e.id,level,which=='max' and n or 1) then self.pending[e.id]=os.clock();row.price.Text='···' end
 end
 local function buildCell(e,index)
  local cell=fnew('Frame',list,{Name=e.id,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,LayoutOrder=index,ZIndex=4,ClipsDescendants=true})
  local _,cellGrain=Flat.grain(cell,.05,4)
  local row={entry=e,cell=cell,level=-1,grain=cellGrain}
  Flat.text(cell,string.upper(e.title),17,INK,{FontFace=Flat.MONO_BOLD,Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,22),
   TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=5})
  local strip=fnew('Frame',cell,{BackgroundTransparency=1,Position=UDim2.fromOffset(12,34),Size=UDim2.new(1,-24,0,12),ZIndex=5})
  -- A one-time thing (Shops.once): its slot in its colour where a ladder has squares.
  if e.once then
   local swatch=fnew('Frame',strip,{BackgroundColor3=Color3.fromRGB(table.unpack(e.color)),Size=UDim2.fromOffset(12,12),ZIndex=5})
   Flat.flatten(swatch)
   row.slot=Flat.text(strip,string.upper(e.slot or ''),14,INK,{FontFace=Flat.MONO_BOLD,Position=UDim2.fromOffset(18,-2),Size=UDim2.new(1,-18,0,16),ZIndex=5})
  end
  row.squares=e.once and {} or Flat.squares(strip,squareCount(e),12,4,FC.stone)
  -- On a long ladder the level number sits after the squares.
  if e.max>BLOCK then row.lv=Flat.text(strip,'',14,INK,{FontFace=Flat.MONO_BOLD,Position=UDim2.fromOffset(BLOCK*16,-2),Size=UDim2.fromOffset(64,16),ZIndex=5}) end
  row.grains={}
  for i,sq in ipairs(row.squares) do sq.ZIndex=5;local _,img=Flat.grain(sq,0,6);row.grains[i]=img end
  row.stat=Flat.text(cell,'',15,INK,{Position=UDim2.fromOffset(12,54),Size=UDim2.new(1,-24,0,20),ZIndex=5})
  row.price=Flat.text(cell,'',24,INK,{FontFace=Flat.MONO_BOLD,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,12,1,-12),Size=UDim2.new(1,-140,0,32),ZIndex=5,
   TextTruncate=Enum.TextTruncate.AtEnd})
  row.max=Flat.button(cell,{text='MAX',textSize=13,size=UDim2.fromOffset(56,32),mesh='gold',onClick=function() buy(row,'max') end})
  row.max.root.Name='BuyMax';row.max.root.AnchorPoint=Vector2.new(1,1);row.max.root.Position=UDim2.new(1,-12,1,-12)
  row.one=Flat.button(cell,{text=e.once and 'BUY' or '1x',textSize=13,size=UDim2.fromOffset(44,32),mesh='mint',onClick=function() buy(row,'one') end})
  row.one.root.Name='BuyOne';row.one.root.AnchorPoint=Vector2.new(1,1);row.one.root.Position=e.once and UDim2.new(1,-12,1,-12) or UDim2.new(1,-12-56-4,1,-12)
  if e.once then row.one.root.Size=UDim2.fromOffset(64,32) end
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
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  local maxed=level>=e.max
  local locked=not storeOpen()
  local n,total=affordable(e,level,balance())
  if locked then n,total=0,0 end
  local reach=maxed and 0 or (row.hover=='max' and math.max(1,n) or 1)
  local base=blockBase(e,level)
  if row.lv then row.lv.Text='LV '..level end
  for k,sq in ipairs(row.squares) do
   local i=base+k
   local nextOne=i>level and i<=level+reach
   sq.BackgroundColor3=i<=level and FC.soot or nextOne and FC.taupe or FC.stone
   row.grains[k].ImageTransparency=nextOne and (n>0 and .4 or .82) or 1
  end
  -- A one-time thing says what it changes for you: "Power 2x -> 3x"; once
  -- owned IN USE (or OWNED, when something better is); faint when what you
  -- hold already beats it.
  row.price.TextSize=24
  local cur=e.once and Shops.current(p,e)
  local beaten=e.once and not maxed and e.give<=cur
  row.one.root.Visible=not maxed and not locked;row.max.root.Visible=not maxed and not e.once and not locked
  row.cell.BackgroundTransparency=(locked or beaten) and .65 or .3
  if e.once and maxed then
   row.stat.Text=e.give>=cur and 'IN USE' or 'OWNED'
   row.price.Text='';row.price.TextColor3=FC.ash
  elseif maxed then
   row.stat.Text=string.format('%g%s',e.value(level),unit(e))
   local more=e.caps and self.store~='Master'
   row.price.Text=more and 'MORE AT THE NEXT SHOP' or 'MAX';row.price.TextColor3=FC.ash
   row.price.TextSize=more and 14 or 24
  else
   if e.once then
    row.stat.Text=beaten and string.format('%s %g%s · yours is better',e.stat,e.give,unit(e)) or string.format('%s %g → %g%s',e.stat,cur,e.give,unit(e))
   else row.stat.Text=delta(e,level,level+reach) end
   if not self.pending[e.id] then row.price.Text=Flat.money(row.hover=='max' and n>1 and total or Shops.gearPrice(e,level)) end
   local on=n>0
   row.price.TextColor3=on and INK or FC.ash
   row.one.set(nil,on and FC.soot or FC.stone,on and Flat.ON_MESH.mint or FC.ash,on)
   row.max.set(nil,on and FC.soot or FC.stone,on and Flat.ON_MESH.gold or FC.ash,on)
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,row.level,level) end
  row.level=level
 end
 function self:celebrate(row,from,to)
  row.cell.BackgroundTransparency=0;tween(row.cell,.6,{BackgroundTransparency=.3})
  local base=blockBase(row.entry,to)
  for i=math.max(from+1,base+1),to do
   local sq=row.squares[i-base]
   if sq then
    sq.BackgroundColor3=FC.bone
    task.delay((i-math.max(from,base)-1)*.07,function() if sq.Parent then tween(sq,.3,{BackgroundColor3=FC.soot}) end end)
   end
  end
  if o.audio then o.audio:play('sale_gem',nil,{level=.5});task.delay(.1,function() o.audio:play('sale_credit',nil,{level=.5}) end) end
 end
 function self:shownSet(p)
  local out={}
  for _,e in ipairs(Shops.shelf(self.store,p)) do table.insert(out,e.id) end
  return table.concat(out,',')..(storeOpen() and '+' or '-')
 end
 function self:setTab(store)
  self.store=Shops.STORE_BY_ID[store] and store or 'Basic'
  local st=Shops.STORE_BY_ID[self.store]
  -- Its name, and until your drones open it, how many it needs.
  title.Text=string.upper(st.title)..(storeOpen() and '' or ('  ·  '..st.drones..' DRONES TO OPEN ('..o.drones()..')'))
  Flat.linear(band,{Color3.fromRGB(table.unpack(st.color)),Color3.fromRGB(table.unpack(st.color))})
  for _,row in ipairs(self.rows) do row.cell:Destroy() end
  table.clear(self.rows)
  local p=o.profile()
  self.shownKey=self:shownSet(p)
  for i,e in ipairs(Shops.shelf(self.store,p)) do
   -- (The Mining Drone is sold at every shop, each up to its own cap.)
   local view=e.caps and setmetatable({max=Shops.gearMax(e,self.store)},{__index=e}) or e
   local row=buildCell(view,i);table.insert(self.rows,row)
   if p then self:paintRow(row,p,false) end
  end
  layout()
  list.CanvasPosition=Vector2.zero
 end
 function self:update(p)
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  if not p then return end
  -- (A ladder moved on: the next step comes onto the shelf.)
  if gui.Enabled and not self.closing and self.shownKey~=self:shownSet(p) then
   local scroll=list.CanvasPosition
   self:setTab(self.store);list.CanvasPosition=scroll
  end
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
  if not was or tab~=self.store or #self.rows==0 then self:setTab(tab or self.store) else layout() end
  if not was then
   veil.BackgroundTransparency=1;tween(veil,.35,{BackgroundTransparency=.7});Flat.blur(true,.35)
   panel.Position=UDim2.new(.5,0,.5,18);tween(panel,.28,{Position=UDim2.fromScale(.5,.5)})
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.rows[1] then GS.SelectedObject=self.rows[1].one.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  tween(veil,.14,{BackgroundTransparency=1});Flat.blur(false,.2)
  tween(panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;panel.Position=UDim2.fromScale(.5,.5)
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
-- The Stock Shop (Shops.STOCK; owner, Nov 29: a shop "that updates every 10
-- mins", like Grow a Garden's; Dec 1: "show all shells and have stock").
-- Third look (owner, Dec 3: "the shell shop should look a LOT better. it is
-- really ugly rn and does not show the shell"). No panel: over the blurred,
-- dimmed world float the shop's name, the countdown to the restock and your
-- cash, and under them one card per shell, every shell always there. A card
-- is one vivid block in its rarity's colour holding the shell itself (the
-- drone bay's models, DroneBayView, in a viewport: it floats, and turns
-- while you point at it), how many this round left you (x3), its name, what
-- it does and one button that says the price. Out of stock the card goes
-- grey and the shell faint. A buy or a restock flashes the card and spins
-- the shell. Laid out at one size and scaled to fit; two columns when the
-- screen is tall. Over the kiosk a floating word counts down for everyone.
local OUTLINE_INK=Color3.fromRGB(26,24,30)
local function clock(sec)
 sec=math.max(0,math.floor(sec))
 return string.format('%d:%02d',sec//60,sec%60)
end
function V.stock(o)
 local self={rows={},pending={},round=-1}
 local Bay=o.bay
 local gui=fnew('ScreenGui',o.parent,{Name='StockShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=FC.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ZIndex=2})
 local scale=fnew('UIScale',panel,{})
 local CW,CH,GAP,PAD,TOP,STAGE=216,336,16,14,92,168
 local WHITE=Color3.new(1,1,1)
 local DEEP=Color3.fromRGB(26,20,44)
 -- (Fourth look, owner, Dec 3: "this looks pretttttty ugly ... i dont think
 -- the outline around all text is neede. needs rarities etc. cool gradient
 -- bgs. and should have better heirarchy". What shop cards are advised to
 -- do: the thing itself is the largest; then its name; the rarity smaller
 -- than the name, as colour more than as words; few colours; a price that
 -- goes red when you cannot pay. So: no outlined words. A card is its
 -- rarity's colour running down into dark (the paper mesh under a linear
 -- fall, so the light end still shifts), the shell large on the light end,
 -- white words on the dark end: the name big, what it does small and
 -- faint, how many you own, and the price on the one button.)
 -- (Owner, Dec 4, of the Shield Shop and then "all shop panels": "just maek
 -- the text black with no outline and larger". So the world behind goes
 -- pale, not dark; a card runs from its rarity's colour down into pale
 -- paper, not into dark; and every word is black, a size up.)
 local INK=Color3.fromRGB(24,22,30)
 local PALE=Color3.fromRGB(246,242,236)
 local function plain(parent,text,size,_color,props)
  local t=Flat.text(parent,text,size,INK,props)
  t.FontFace=props and props.FontFace or Flat.HEAVY
  return t
 end
 local title=plain(panel,'SHELL SHOP',40,INK,{Name='Title',Size=UDim2.new(1,-290,0,48),ZIndex=3})
 -- "Restocks in 4:32".
 local timer=plain(panel,'',20,INK,{Name='Restock',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(1,50),Size=UDim2.new(1,0,0,26),ZIndex=3})
 local close=Flat.button(panel,{size=UDim2.fromOffset(48,48),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 Flat.cross(close.root,FC.bone,2)
 local wallet=plain(panel,'$0',32,INK,{Name='Wallet',TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-64,0,0),Size=UDim2.fromOffset(220,48),ZIndex=3})
 local shownMoney=0
 local function now() return workspace:GetServerTimeNow() end
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root,st=o.root(),o.station()
  return root and st and (st.Position-root.Position).Magnitude<20 or false
 end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  -- (Dec 3, the intro: the Mining Shell is a new start's only card.)
  local p=o.profile()
  local list={}
  for _,row in ipairs(self.rows) do
   local on=Shops.stockShown(p or {},row.line) and row.line.at==nil -- (the Drone is sold at the drone bay)
   row.cell.Visible=on
   if on then table.insert(list,row) end
  end
  local n=math.max(1,#list)
  -- (Dec 6: nine shells: past five they are two rows.)
  local narrow=v.X<v.Y or v.X<560
  local cols=narrow and 2 or (n>5 and math.ceil(n/2) or n)
  local lines=math.ceil(n/cols)
  local W,H=cols*CW+(cols-1)*GAP,TOP+lines*CH+(lines-1)*GAP
  panel.Size=UDim2.fromOffset(W,H)
  scale.Scale=math.min(1,(v.X-32)/W,(v.Y-32)/H)
  title.TextSize=narrow and 28 or 40
  wallet.Size=UDim2.fromOffset(narrow and 150 or 220,48);wallet.TextSize=narrow and 24 or 32
  for i,row in ipairs(list) do
   row.base=UDim2.fromOffset(((i-1)%cols)*(CW+GAP),TOP+((i-1)//cols)*(CH+GAP))
   row.cell.Position=row.base
  end
 end
 local function buy(row)
  local p=o.profile();if not p then return end
  local line=row.line
  if self.pending[line.id] then return end
  if not near() then o.notify('Walk back to the shop');shake(row.buy.root);return end
  local round=Shops.stockRound(now())
  local left,why=Shops.stockLeft(p,round,line.id)
  if left<1 then shake(row.buy.root);o.notify(why=='Locked' and (line.id=='Mining' and 'Buy a drone first' or 'Buy the shell before it first') or why or 'Sold out');return end
  local price=Shops.stockPrice(p,line)
  if balance()<price then
   shake(row.buy.root);shake(wallet)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   o.notify('Need '..Flat.money(price-balance())..' more');return
  end
  -- (Owner, Dec 6: "should be confirm prompt after".)
  self:ask(row,price)
 end
 -- A card's fall of colour: its rarity light at the top, itself, then dark.
 local function fall(color)
  -- (Dec 6: the card's colour is its rarity and nothing else says it, so
  -- the colour holds most of the way down.)
  return ColorSequence.new({ColorSequenceKeypoint.new(0,color:Lerp(WHITE,.3)),ColorSequenceKeypoint.new(.5,color),
   ColorSequenceKeypoint.new(1,color:Lerp(PALE,.6))})
 end
 local SLATE=Color3.fromRGB(150,158,178)
 for i,line in ipairs(Shops.STOCK) do
  local tier=Shops.STOCK_TIERS[line.tier]
  -- (Common's white would be a white card: it is slate.)
  local color=line.tier==1 and SLATE or Color3.fromRGB(unpack(tier.color))
  local cell=fnew('Frame',panel,{Name=line.id,Size=UDim2.fromOffset(CW,CH),BackgroundColor3=PALE,ZIndex=4,ClipsDescendants=true})
  local face=Flat.mesh(cell,'paper');cell.BackgroundColor3=PALE
  local grad=fnew('UIGradient',face,{Rotation=90,Color=fall(color)})
  local row={line=line,cell=cell,face=face,grad=grad,color=color,spin=0,seed=i*1.7,on=true}
  -- The card's own light (owner, Dec 6: "maek the bgs more instersting.
  -- particles perharps. the beams. (no repeating pattern here)"): behind
  -- the shell a few soft beams of light cross at it and turn slowly, and
  -- motes drift up the card. Each card's are its own (their number, widths,
  -- angles and pace picked from its place on the shelf), more of both the
  -- rarer it is; nothing is tiled. A CanvasGroup holds them, since a turned
  -- frame is not clipped by its card otherwise.
  do
   local R=Random.new(i*977+13)
   local fx=fnew('CanvasGroup',cell,{Name='Life',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=4,Active=false})
   local hub=fnew('Frame',fx,{Name='Beams',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(CW/2,36+STAGE/2),Size=UDim2.fromOffset(2,2)})
   local beams=2+line.tier
   local angle=R:NextNumber(0,180)
   for _=1,beams do
    angle+=180/beams*R:NextNumber(.55,1.45)
    local beam=fnew('Frame',hub,{Name='Beam',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(R:NextNumber(8,36),620),
     Rotation=angle,BackgroundColor3=WHITE,BorderSizePixel=0})
    local t=R:NextNumber(.7,.86)
    fnew('UIGradient',beam,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,t),NumberSequenceKeypoint.new(1,1)})})
   end
   row.beams=hub;row.beamTurn=R:NextNumber(0,360);row.beamSpeed=(R:NextNumber()<.5 and -1 or 1)*R:NextNumber(4,9)
   row.motes={}
   for k=1,3+line.tier*2 do
    local size=R:NextInteger(3,7)
    local f=fnew('Frame',fx,{Name='Mote',AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(size,size),Rotation=45,BackgroundColor3=WHITE,BorderSizePixel=0,BackgroundTransparency=1})
    row.motes[k]={f=f,x=R:NextNumber(8,CW-8),y=R:NextNumber(0,CH),v=R:NextNumber(8,26),sway=R:NextNumber(4,14),ph=R:NextNumber(0,6.28),hz=R:NextNumber(.3,.9),a=R:NextNumber(.35,.7)}
   end
  end
  -- The shell.
  if Bay then
   row.view=Bay.viewport(cell,5,{Name='Shell',Position=UDim2.fromOffset(8,36),Size=UDim2.fromOffset(CW-16,STAGE)})
   row.view.angle=.75+i*.2
   row.view.aspect=(CW-16)/STAGE
  end
  -- (Fifth look, owner, Dec 6: "shell shop is too darn complicated. this is
  -- roblox ... too many elements. for example there should be NO cell for
  -- rarity. just the bg should denote that. it should never say none or 2
  -- left in the top right. if out of stock, just dont have that cell, and
  -- if in stock it should be large borderless text that says like 5X for
  -- the stock. also dont make them grey if they are out of stock. just
  -- dimmed so you can still see rarity". A card is its rarity's colour, the
  -- shell, the cores it needs, its name, one line, and the price. In stock
  -- it says how many, 5X, large, top right; out of stock it says nothing,
  -- has no button and is dimmed, its colour still there.)
  -- The cores its drone needs (owner, Dec 6: "after you unlock drone merging
  -- in the shell shop the amount of cores each drone needs is shown there
  -- with large circles"): as many circles, in the colour of the core that
  -- is worth them (Items.CORES), at the foot of the shell. Shown once the
  -- merge machine is open (paint).
  do
   local Items=Shops.Items
   local need=line.cores or 1
   local core=Items.CORES[Items.shellCore(line.id)] or Items.CORES[1]
   local colors={}
   for k=1,need do colors[k]=Color3.fromRGB(unpack(core.color)) end
   row.cores=Flat.cores(cell,{Name='Cores',Position=UDim2.fromOffset(PAD,12),Size=UDim2.fromOffset(0,26),ZIndex=9,Visible=false}) -- (top left: owner, Dec 6)
   row.cores.set(need,24,CW-PAD*2,nil,colors)
  end
  -- What this round left you.
  row.left=plain(cell,'',30,INK,{Name='Stock',TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
   Position=UDim2.new(1,-PAD,0,8),Size=UDim2.fromOffset(96,34),ZIndex=9})
  plain(cell,(line.title:gsub(' Shell$','')),32,WHITE,{Name='Title',Position=UDim2.fromOffset(PAD,STAGE+28),Size=UDim2.new(1,-PAD*2,0,36),ZIndex=8}) -- (bigger: owner, Dec 6)
  plain(cell,line.blurb,15,INK,{Name='Blurb',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(PAD,STAGE+68),Size=UDim2.new(1,-PAD*2,0,34),
   TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=8})
  -- The price (owner, Dec 6: "remove the border on the price text and just
  -- make it bigger and have a gradient"): no block, large words that run
  -- from ink down into the card's own colour, deep; red when you cannot
  -- pay. The words are the button.
  do
   local b=fnew('TextButton',cell,{Name='Buy',Text='',AutoButtonColor=false,BackgroundTransparency=1,AnchorPoint=Vector2.new(0,1),
    Position=UDim2.new(0,PAD,1,-PAD+6),Size=UDim2.new(1,-PAD*2,0,52),ZIndex=8,Selectable=true})
   local label=plain(b,'',40,WHITE,{Name='Price',Size=UDim2.fromScale(1,1),ZIndex=10})
   label.TextColor3=WHITE
   local grad=fnew('UIGradient',label,{Rotation=90})
   fnew('UIScale',b,{})
   b.Activated:Connect(function() buy(row) end)
   -- (Owner, Dec 6: "money should not be red": one look whatever you hold;
   -- pressing a price you cannot pay shakes it and says how much more.)
   grad.Color=ColorSequence.new(INK,color:Lerp(Color3.new(0,0,0),.55))
   row.buy={root=b,label=label,set=function(text) if text then label.Text=text end end}
  end
  -- Why you cannot buy one that is there (locked, you have the most): plain words where the button was.
  row.why=plain(cell,'',14,INK,{Name='Why',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(0,1),
   Position=UDim2.new(0,PAD,1,-PAD),Size=UDim2.new(1,-PAD*2,0,44),TextWrapped=true,ZIndex=8,Visible=false})
  row.dim=fnew('Frame',cell,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(20,18,28),BackgroundTransparency=1,ZIndex=11,Active=false})
  -- (A buy, a restock: the card flashes white.)
  row.flash=fnew('Frame',cell,{Name='Flash',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=12,Active=false})
  local function point(on) row.hover=on;tween(cell,.2,{Position=row.base+UDim2.fromOffset(0,on and -8 or 0)}) end
  cell.MouseEnter:Connect(function() point(true) end);cell.MouseLeave:Connect(function() point(false) end)
  row.buy.root.SelectionGained:Connect(function() point(true) end);row.buy.root.SelectionLost:Connect(function() point(false) end)
  self.rows[i]=row
 end
 -- The confirm prompt: the shell's name, its price, BUY and NO, over the
 -- dimmed cards. BUY sends the purchase; NO, a press outside or leaving
 -- the shop drops it.
 local askVeil=fnew('TextButton',gui,{Name='Confirm',Text='',AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(20,18,28),
  BackgroundTransparency=.45,ZIndex=30,Visible=false,Selectable=false})
 local askBox=fnew('TextButton',askVeil,{Name='Box',Text='',AutoButtonColor=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
  Size=UDim2.fromOffset(384,216),BackgroundColor3=PALE,ZIndex=31,Selectable=false})
 fnew('UIScale',askBox,{})
 local askTitle=plain(askBox,'',30,INK,{Name='Title',TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,24),Size=UDim2.new(1,0,0,36),ZIndex=32})
 local askPrice=plain(askBox,'',44,INK,{Name='Price',TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,62),Size=UDim2.new(1,0,0,52),ZIndex=32})
 local asking
 local function askClose() askVeil.Visible=false;asking=nil end
 local askNo=Flat.button(askBox,{text='NO',textSize=20,size=UDim2.fromOffset(112,56),color=FC.soot,font=Flat.HEAVY,onClick=askClose})
 askNo.root.Name='No';askNo.root.Position=UDim2.fromOffset(24,136);askNo.root.ZIndex=32;askNo.label.ZIndex=34
 local askYes=Flat.button(askBox,{text='BUY',textSize=24,size=UDim2.fromOffset(212,56),mesh='mint',font=Flat.HEAVY,onClick=function()
  local row=asking
  askClose()
  if not row then return end
  local line=row.line
  if self.pending[line.id] then return end
  if not near() then o.notify('Walk back to the shop');return end
  if o.send(line.id,Shops.stockRound(now())) then self.pending[line.id]=os.clock();row.buy.set('···') end
 end})
 askYes.root.Name='Yes';askYes.root.Position=UDim2.fromOffset(148,136);askYes.root.ZIndex=32;askYes.label.ZIndex=34
 askYes.set('BUY',DEEP,Flat.ON_MESH.mint,true)
 askVeil.Activated:Connect(askClose)
 function self:ask(row,price)
  asking=row
  askTitle.Text='Buy '..(row.line.title:gsub(' Shell$',''))..'?'
  askPrice.Text=Flat.money(price)
  askVeil.Visible=true
  if o.audio then o.audio:play('click') end
  if UIS.GamepadEnabled then GS.SelectedObject=askYes.root end
 end
 self.askClose=askClose
 -- The shells' models (the drone bay's): made when the shop first opens, and
 -- again once the modelled drones have come from the server.
 local function models()
  if not Bay then return end
  local meshes=game:GetService('ReplicatedStorage'):FindFirstChild('DroneMeshes')
  local done=meshes~=nil and meshes:FindFirstChild('Done')~=nil
  for _,row in ipairs(self.rows) do
   if not row.view.model or (done and not row.modelled) then
    Bay.show(row.view,Bay.shellModel(row.line.id));row.modelled=done
    -- (Owner, Dec 6: "give all the models a black outline too".)
    Bay.rim(row.view,OUTLINE_INK,0)
   end
  end
 end
 local function flash(row,delay)
  task.delay(delay or 0,function()
   if not row.cell.Parent then return end
   row.spin=1
   row.flash.BackgroundTransparency=.15;tween(row.flash,.6,{BackgroundTransparency=1})
  end)
 end
 local RED=Color3.fromRGB(255,138,138)
 local OFF=Color3.fromRGB(96,96,110)
 function self:paint(p)
  local round=Shops.stockRound(now())
  local merging=Shops.mergeOpen(p)
  for _,row in ipairs(self.rows) do
   local line=row.line
   local left,why=Shops.stockLeft(p,round,line.id)
   local on=left>0
   local price=Shops.stockPrice(p,line)
   row.cores.root.Visible=merging
   -- (A new start's shells open one at a time: a locked one is grey, its
   -- shell faint, and says so.)
   local locked=why=='Locked'
   -- (How many the shelf has for you, 5X; the always-there Mining Shell says nothing.)
   row.left.Text=(on and not line.starter) and (left..'X') or ''
   local afford=on and balance()>=price
   -- The button is the price: mint when you can pay, dark with the price in
   -- red when you cannot, and why when there is none for you.
   -- (Blind playtest, Dec 5: five of six cards said LOCKED and nothing said
   -- why. A locked shell opens once you own the one before it: say which.)
   local whyText=string.upper(why or 'No stock')
   if locked then
    for i,l in ipairs(Shops.STOCK) do
     if l.id==line.id and Shops.STOCK[i-1] then whyText='BUY '..string.upper((Shops.STOCK[i-1].title:gsub(' Shell$','')))..' FIRST' end
    end
   end
   if not self.pending[line.id] then row.buy.set(on and Flat.money(price) or '') end
   row.buy.root.Visible=on
   local gone=why=='Not in stock' or why=='Sold out'
   row.why.Visible=not on and not gone
   row.why.Text=(on or gone) and '' or whyText
   -- (Nothing for you this round: the card goes grey, the shell faint.)
   if row.on~=on then
    row.on=on
    -- (Dimmed, not grey: its rarity's colour is still there.)
    tween(row.dim,.3,{BackgroundTransparency=on and 1 or .5})
    if row.view then Bay.rim(row.view,OUTLINE_INK,0) end
   end
  end
 end
 -- A new round: the cards flash in turn and a soft chime.
 function self:restocked()
  for k,row in ipairs(self.rows) do flash(row,(k-1)*.07) end
  if o.audio then o.audio:play('sale_credit',nil,{level=.4}) end
 end
 function self:update(p)
  if not p then return end
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  for _,row in ipairs(self.rows) do
   local id=row.line.id
   local mark=Shops.stockBought(p,Shops.stockRound(now()),id)..':'..Shops.gearLevel(p,row.line.gear)
   if row.mark and row.mark~=mark and self.pending[id] then
    self.pending[id]=nil
    flash(row)
    if o.audio then o.audio:play('sale_gem',nil,{level=.5}) end
   end
   row.mark=mark
  end
  if gui.Enabled then self:paint(p) end
  local target=Shops.balance(p,'Quartz')
  if target~=shownMoney then shownMoney=target;wallet.Text=Flat.money(target) end
 end
 function self:isOpen() return gui.Enabled end
 function self:open()
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true;shownMoney=Shops.balance(p,'Quartz');wallet.Text=Flat.money(shownMoney)
  layout();models();self:paint(p)
  if not was then
   veil.BackgroundTransparency=1;tween(veil,.35,{BackgroundTransparency=.3});Flat.blur(true,.35)
   -- (The cards come up one after another.)
   for k,row in ipairs(self.rows) do
    row.cell.Position=row.base+UDim2.fromOffset(0,32+k*8);tween(row.cell,.3+k*.05,{Position=row.base})
   end
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.rows[1] then GS.SelectedObject=self.rows[1].buy.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  if self.askClose then self.askClose() end
  self.closing=true
  tween(veil,.14,{BackgroundTransparency=1});Flat.blur(false,.2)
  tween(panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;panel.Position=UDim2.fromScale(.5,.5)
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 -- Each frame while it is open: the shells float (moving a viewport's frame
 -- redraws nothing); the one you point at turns, and one just bought or
 -- restocked spins down.
 RS.RenderStepped:Connect(function(dt)
  if not gui.Enabled or not Bay then return end
  local t=os.clock()
  for _,row in ipairs(self.rows) do
   -- (the card's beams turn and its motes drift up)
   row.beamTurn=(row.beamTurn+row.beamSpeed*dt)%360
   row.beams.Rotation=row.beamTurn
   for _,m in ipairs(row.motes) do
    m.y-=m.v*dt
    if m.y<-8 then m.y=CH+8;m.x=8+math.random()*(CW-16) end
    m.f.Position=UDim2.fromOffset(m.x+math.sin(t*m.hz+m.ph)*m.sway,m.y)
    m.f.BackgroundTransparency=1-m.a*(.6+.4*math.sin(t*m.hz*2.3+m.ph))
   end
   local v=row.view
   v.holder.Position=UDim2.fromOffset(8,36+math.floor(math.sin(t*1.5+row.seed)*3+.5))
   row.spin=math.max(0,row.spin-dt*1.4)
   if row.hover or row.spin>0 then v.speed=.9+row.spin*row.spin*12;Bay.turn(v,dt,.34) end
  end
 end)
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
 -- Over the kiosk: the countdown, a floating outlined word.
 -- (Owner, Dec 3: "why does stock have its own ui": at a fixed size on
 -- screen it sat in the HUD's column like a HUD thing. It is sized in studs
 -- now, so it is a sign on the kiosk that shrinks with distance, and it is
 -- only there when you are near.)
 local sign=fnew('BillboardGui',o.parent,{Name='StockRestock',Size=UDim2.fromScale(11,3.2),StudsOffsetWorldSpace=Vector3.new(0,9,0),
  LightInfluence=0,MaxDistance=70,ResetOnSpawn=false,Enabled=false})
 local signTitle=Flat.label(sign,'SHELLS',26,Flat.VIVID.sky,{Size=UDim2.new(1,0,.55,0),TextScaled=true})
 Flat.shine(signTitle,Flat.VIVID.sky)
 local signTime=Flat.label(sign,'',18,FC.white or Color3.new(1,1,1),{Position=UDim2.fromScale(0,.58),Size=UDim2.new(1,0,.4,0),TextScaled=true})
 -- Each fifth of a second: the countdown, the restock, walking away.
 local last=0
 RS.Heartbeat:Connect(function()
  if os.clock()-last<.2 then return end
  last=os.clock()
  local t=now()
  local left=clock(Shops.stockLeftIn(t))
  timer.Text='Restocks in '..left;signTime.Text='Restock in '..left
  local st=o.station()
  -- (Gone, owner Dec 3: "why does stock have its own ui". In studs it was
  -- huge from the spawn, in pixels it sat on the HUD. The countdown is in
  -- the shop.)
  sign.Adornee=st;sign.Enabled=false
  local round=Shops.stockRound(t)
  if round~=self.round then
   local first=self.round<0
   self.round=round
   if not first and gui.Enabled then self:restocked() end
   local p=o.profile();if p and gui.Enabled then self:paint(p) end
  end
  if not gui.Enabled then return end
  for _,row in ipairs(self.rows) do
   if self.pending[row.line.id] and os.clock()-self.pending[row.line.id]>4 then self.pending[row.line.id]=nil end
  end
  if not self.closing and not near() then self:close() end
 end)
 return self
end
-- The Shield Shop (Shops.unlockArea; owner, Dec 3: "in the unlock shop, it
-- shows a map of the area with the cells and then you can unlock it for free
-- in this shop if you have the correct amount of drone points. there is then
-- a nice animation and those cells turn from grey to their correct color").
-- The map is not on the screen: it is a hologram over the shop's war table
-- (owner: "it should be a replica of the map"; "we dont even need viewport
-- then ... a war table thing where it is a hologram"; "because it is actual
-- 3d pieces, you can make the pieces in the hologram move downwards a bit
-- along with being colored so the uncolored cells form walls"). It is the
-- map's cells as columns standing on the shop's slab, north to the north
-- (below). An unlock turns that area's walls white and sinks them level
-- with the open ground as they take their colour, nearest first. It is
-- each client's own (what is locked differs by player), built once you
-- are on the server and always there to walk past.
-- Opening the shop turns the camera down onto the table and floats beside
-- it the shop's name, one line saying what a shield is, your drone cores
-- as circles (Flat.cores: whole ones you have, hollow ones the next area
-- still needs), the ore areas in order and one button that says what it
-- will do. The next area's blocks thin and thicken while it is open.
function V.areas(o)
 local self={cells={},rows={}}
 local D=o.dig
 local gui=fnew('ScreenGui',o.parent,{Name='ShieldShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 -- (Nothing dims or blurs: the table is what you are looking at. The veil
 -- only takes a press outside the words, which closes.)
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local SIDE,TOP,LIST=340,116,68+5*40+16+60
 local W,H=SIDE,TOP+LIST
 local REST=UDim2.new(1,-48,.5,0)
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(1,.5),Position=REST,Size=UDim2.fromOffset(W,H),BackgroundTransparency=1,ZIndex=2})
 local scale=fnew('UIScale',panel,{})
 local WHITE=Color3.new(1,1,1)
 local DEEP=Color3.fromRGB(26,20,44)
 local RED=Color3.fromRGB(255,138,138)
 local SHUT=Color3.fromRGB(112,112,124)
 -- (Owner, Dec 4: "the text in the war table thing is issentially
 -- unreadible. just maek the text black with no outline and larger": white
 -- outlined words over the pale deck. Black, heavy, no outline, a size up,
 -- and the whole side grows with the screen: `layout`.)
 local INK=Color3.fromRGB(24,22,30)
 local function plain(parent,text,size,_color,props)
  local t=Flat.text(parent,text,size,INK,props)
  t.FontFace=props and props.FontFace or Flat.HEAVY
  return t
 end
 plain(panel,'SHIELD SHOP',40,INK,{Name='Title',Size=UDim2.new(1,-56,0,48),ZIndex=3})
 plain(panel,'Wild ground hurts. Drone cores power a shield over it.',20,INK,{Name='Why',FontFace=Flat.SANS_BOLD,TextWrapped=true,
  TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.fromOffset(1,54),Size=UDim2.new(1,0,0,56),ZIndex=3})
 local close=Flat.button(panel,{size=UDim2.fromOffset(48,48),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 Flat.cross(close.root,FC.bone,2)
 -- An unlock's words, over the table's side of the screen.
 local word=Flat.label(gui,'',52,WHITE,{Name='Word',ZIndex=9,TextTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.38,.2),Size=UDim2.fromOffset(600,64)})
 local wordSub=Flat.label(gui,'SHIELDED',20,WHITE,{Name='WordSub',ZIndex=9,TextTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.38,0,.2,46),Size=UDim2.fromOffset(600,26)})
 word.Ink.Transparency=1;wordSub.Ink.Transparency=1
 local wordScale=fnew('UIScale',word,{})
 local function oreColor(ore) local c=D.ORES[ore].color;return Color3.fromRGB(c[1],c[2],c[3]) end
 -- (A locked cell keeps its biome's colour, darkened: owner, Dec 3, "you
 -- can keep the colors of not unlocked ones, just make sure they are
 -- DARKENNED". First each had its own grey, then all one grey.)
 -- (Then: "make everything else darker ... i cant really tell at all. and
 -- also a bit transparent too": far darker, and a third see-through.)
 local LOCKED_T=.35
 local function dark(c) return c:Lerp(Color3.fromRGB(10,9,16),.82) end
 -- The hologram (owner, Dec 3, later: "remove the war table, and just have
 -- it be the pieces extending all the way down. also remove all the texture
 -- variation within the cells. each cell of each rock type should be one
 -- color"). Every cell is one column from the slab up (DigCube.biomePoly), in
 -- its biome's one colour; a cell you have not opened is that colour
 -- darkened and stands
 -- WALL taller, so locked ground is walls round the open ground. A few
 -- hundred parts in all (the colour patches were about 6,700).
 local WALL=.7
 local function piece(w,at,color,parent)
  local part=Instance.new('WedgePart')
  part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false
  part.Material=Enum.Material.SmoothPlastic;part.Color=color
  part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
  part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  part.CFrame=CFrame.fromMatrix(at+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  part.Parent=parent
  return part
 end
 -- A biome's one colour (both meadows the same green).
 local function kindColor(kind)
  local b=D.BIOMES[kind]
  local c=D.BIOME_COLORS[b and b.grass and 3 or kind]
  c=c and c[2] or {150,152,156}
  return Color3.fromRGB(c[1],c[2],c[3])
 end
 local function build()
  if not D.BIOME_SEEDS then local seed=o.seed();if type(seed)=='number' then D.useBiomes(seed) end end
  local stand=o.station()
  if not D.BIOME_SEEDS or not stand then return false end
  if self.builtFor==D.biomeSeed and self.holo and self.holo.Parent then return true end
  self.builtFor=D.biomeSeed
  if self.holo then self.holo:Destroy() end
  for k in pairs(self.cells) do self.cells[k]=nil end
  local across=stand:GetAttribute('HoloSize') or 10
  local depth=stand:GetAttribute('HoloDepth') or 3.2
  local at=stand.Position+Vector3.new(0,stand:GetAttribute('HoloY') or 1.6,0)
  -- (the map is the circle D.MAP_R; the Far Lands round it are not drawn)
  local k0=across/((D.MAP_R+70)*2)
  self.center,self.across,self.k0=at,across,k0
  local holo=Instance.new('Folder');holo.Name='ShieldHologram'
  self.holo=holo
  -- Where you are: a small white block.
  local you=Instance.new('Part');you.Name='You';you.Anchored=true;you.CanCollide=false;you.CanQuery=false;you.CanTouch=false;you.CastShadow=false
  you.Material=Enum.Material.Neon;you.Color=WHITE;you.Size=Vector3.new(.18,.18,.18);you.CFrame=CFrame.new(at);you.Parent=holo
  self.you=you
  -- Under it all, one near-black slab the size of the map. A locked cell is
  -- a see-through sheet; over the pale deck it washed out light and every
  -- seam showed. Over this it reads as dark glass, one flat tone a cell.
  local base=Instance.new('Part');base.Name='Base';base.Anchored=true;base.CanCollide=false;base.CanQuery=false;base.CanTouch=false;base.CastShadow=false
  base.Material=Enum.Material.SmoothPlastic;base.Color=Color3.fromRGB(10,9,16)
  base.Size=Vector3.new(across-.02,.1,across-.02);base.CFrame=CFrame.new(at+Vector3.new(0,-.11,0));base.Parent=holo
  -- What you have opened is outlined (owner, Dec 3: "make the area you have
  -- unlocked have an outline"; then "only highlight the top faces. that
  -- looks confusing": with the columns under it the line ran down their
  -- sides too). Each cell has a paper-thin cap on its top face; the caps of
  -- open cells sit in one Model under a Highlight, which draws a white line
  -- round them all together, hidden where a wall stands in front. A cell's
  -- cap joins as it opens (`stand`).
  local opened=Instance.new('Model');opened.Name='Open';opened.Parent=holo
  local shut=Instance.new('Folder');shut.Name='Locked';shut.Parent=holo
  local line=Instance.new('Highlight');line.Name='Outline';line.FillTransparency=1;line.OutlineColor=WHITE;line.OutlineTransparency=0
  line.DepthMode=Enum.HighlightDepthMode.Occluded;line.Parent=opened
  self.opened,self.shut=opened,shut
  local edges={}
  for k,seed in ipairs(D.BIOME_SEEDS) do
   local b=D.BIOMES[seed[3]]
   local poly=D.biomePoly(k)
   if #poly>=3 and not (b and b.far) then
    local cell={parts={},rest={},caps={},ore=b and b.ore or 0,color=kindColor(seed[3]),grey=dark(kindColor(seed[3])),dist=math.sqrt(seed[1]*seed[1]+seed[2]*seed[2])}
    local small={}
    for i,pt in ipairs(poly) do small[i]={pt[1]*k0,pt[2]*k0} end
    -- A cell is a shell: a thin flat top and one thin wall along each edge,
    -- nothing inside. Solid wedges showed every face between them once the
    -- locked cells went see-through (a mess of triangles), and fusing them
    -- did not hide it. Walls sit just inside the edge so two neighbours'
    -- walls never share a plane.
    cell.whole=true;cell.twin={}
    local TOP,THIN=.012,.03
    for _,w in ipairs(D.polyWedges(small,-TOP,0)) do
     local part=piece(w,at,cell.color,shut)
     table.insert(cell.parts,part);table.insert(cell.rest,part.CFrame)
    end
    cell.tops=#cell.parts
    local cx,cz=0,0
    for _,pt in ipairs(small) do cx+=pt[1];cz+=pt[2] end
    cx/=#small;cz/=#small
    for i,pa in ipairs(small) do
     local pb=small[i%#small+1]
     local dx,dz=pb[1]-pa[1],pb[2]-pa[2]
     local len=math.sqrt(dx*dx+dz*dz)
     if len>.01 then
      dx/=len;dz/=len
      local nx,nz=-dz,dx
      local mx,mz=(pa[1]+pb[1])*.5,(pa[2]+pb[2])*.5
      if nx*(cx-mx)+nz*(cz-mz)<0 then nx,nz=-nx,-nz end
      local wall=Instance.new('Part');wall.Anchored=true;wall.CanCollide=false;wall.CanQuery=false;wall.CanTouch=false;wall.CastShadow=false
      wall.Material=Enum.Material.SmoothPlastic;wall.Color=cell.color
      wall.TopSurface=Enum.SurfaceType.Smooth;wall.BottomSurface=Enum.SurfaceType.Smooth
      wall.Size=Vector3.new(len,depth-TOP,THIN)
      local mid=at+Vector3.new(mx+nx*THIN*.5,-TOP-(depth-TOP)*.5,mz+nz*THIN*.5)
      wall.CFrame=CFrame.fromMatrix(mid,Vector3.new(dx,0,dz),Vector3.yAxis)
      wall.Parent=shut
      table.insert(cell.parts,wall);table.insert(cell.rest,wall.CFrame)
      -- The cell on the other side of this edge, if any (same midpoint).
      local key=math.floor(mx/.03+.5)..','..math.floor(mz/.03+.5)
      local other=edges[key]
      if other then cell.twin[#cell.parts]=other[1];other[1].twin[other[2]]=cell else edges[key]={cell,#cell.parts} end
     end
    end
    for _,w in ipairs(D.polyWedges(small,0,.02)) do table.insert(cell.caps,piece(w,at,cell.color,nil)) end
    table.insert(self.cells,cell)
   end
  end
  holo.Parent=o.fx
  return true
 end
 -- A cell as locked (grey, standing tall) or open (its colour, down).
 local RISE=Vector3.new(0,WALL,0)
 local function stand(cell,locked,color)
  for i,part in ipairs(cell.parts) do
   part.Color=color or (locked and cell.grey or cell.color)
   part.CFrame=locked and cell.rest[i]+RISE or cell.rest[i]
   -- Locked, a cell is one see-through sheet (its top). Its walls show only
   -- where the ground next door is open or the map ends, so nothing is seen
   -- through the sheet but the floor: no faces inside the locked ground.
   local t=0
   if locked and not color then
    if i<=cell.tops then t=LOCKED_T
    else local other=cell.twin[i];t=(other==nil or other.locked==false) and 0 or 1 end
   end
   part.Transparency=t
  end
  cell.locked=locked
  local home=(not locked) and self.opened or nil
  for _,cap in ipairs(cell.caps) do if cap.Parent~=home then cap.Parent=home end end
 end
 self.restand=function(cell) if not cell.busy then stand(cell,cell.locked==true) end end
 local function paintMap(open)
  for _,c in ipairs(self.cells) do
   if not c.busy then stand(c,c.ore>open) end
  end
  -- (again, now every neighbour's state is known, for the walls)
  for _,c in ipairs(self.cells) do
   if not c.busy and c.locked then stand(c,true) end
  end
 end
 self.paintMap=paintMap
 -- The side: your cores, the areas, the button.
 local side=fnew('Frame',panel,{Name='Side',BackgroundTransparency=1,Position=UDim2.fromOffset(0,TOP),Size=UDim2.fromOffset(SIDE,LIST),ZIndex=3})
 local cores=Flat.cores(side,{Position=UDim2.fromOffset(2,2),Size=UDim2.fromOffset(0,18),ZIndex=4})
 local coresText=plain(side,'',24,INK,{Name='CoreCount',Position=UDim2.fromOffset(0,28),Size=UDim2.new(1,0,0,30),ZIndex=4})
 -- (Owner, Dec 4: an area says its name and no price; the row is the
 -- swatch and the name, nothing at the far end.)
 for ore,info in ipairs(D.ORES) do
  local y=68+(ore-1)*40
  local row={}
  row.swatch=fnew('Frame',side,{Name=info.name,Position=UDim2.fromOffset(2,y+8),Size=UDim2.fromOffset(24,24),BackgroundColor3=SHUT,ZIndex=4})
  Flat.outline(row.swatch,2)
  row.name=plain(side,string.upper(info.name),30,INK,{Position=UDim2.fromOffset(40,y),Size=UDim2.new(1,-40,0,40),ZIndex=4})
  self.rows[ore]=row
 end
 local function near()
  local root,st=o.root(),o.station()
  return root and st and (st.Position-root.Position).Magnitude<24 or false
 end
 local act
 local function press()
  local p=o.profile();if not p then return end
  local ore,need=Shops.areaNext(p,D.RING_DRONES)
  if not ore or (self.pending and os.clock()-self.pending<4) then return end
  if not near() then o.notify('Walk back to the table');shake(act.root);return end
  local have=o.cores()
  if have<need then
   shake(act.root)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   o.notify('Not enough drone cores');return
  end
  if o.send(ore) then self.pending=os.clock();act.set('···') end
 end
 act=Flat.button(side,{text='',textSize=22,size=UDim2.new(1,0,0,60),mesh='mint',font=Flat.HEAVY,onClick=press})
 act.root.Name='Unlock';act.root.AnchorPoint=Vector2.new(0,1);act.root.Position=UDim2.new(0,0,1,0);act.root.ZIndex=4
 function self:paint(p)
  local open=Shops.areas(p)
  local have=o.cores()
  local nextOre,need=Shops.areaNext(p,D.RING_DRONES)
  self.next,self.have=nextOre,have
  self.ready=nextOre~=nil and have>=need
  paintMap(open)
  if not gui.Enabled then return end
  -- (Owner, Dec 3, later: "you are saying n/10 like 3 different places ...
  -- just show only the circles you have". What an area takes is on its row.)
  cores.set(have,18,SIDE-4)
  coresText.Text='Drone cores: '..have
  for ore,row in ipairs(self.rows) do
   local isOpen=ore<=open
   local c=oreColor(ore)
   row.swatch.BackgroundColor3=isOpen and c or SHUT
   row.name.TextTransparency=(isOpen or ore==nextOre) and 0 or .55
  end
  -- The button says what it will do: mint when you have the cores, dark with
  -- what is missing in red when you do not.
  local can=self.ready
  if self.pending and os.clock()-self.pending>4 then self.pending=nil end
  if not self.pending then
   act.set(not nextOre and 'EVERY AREA IS OPEN' or can and ('UNLOCK '..string.upper(D.ORES[nextOre].name)) or 'NOT ENOUGH CORES')
  end
  act.set(nil,DEEP,can and Flat.ON_MESH.mint or (nextOre and RED or WHITE),can)
  act.root.BackgroundTransparency=can and 0 or .2
 end
 -- An area opens: its walls go white and sink level with the open ground
 -- into their colour, the nearest first; its name lands on the screen; rising ticks
 -- and a chime.
 function self:reveal(ore)
  local info=D.ORES[ore];if not info then return end
  local color=oreColor(ore)
  local first,last=math.huge,0
  for _,c in ipairs(self.cells) do if c.ore==ore then first=math.min(first,c.dist);last=math.max(last,c.dist) end end
  for _,c in ipairs(self.cells) do
   if c.ore==ore then
    c.busy=true
    stand(c,true)
    task.delay(.3+(c.dist-first)/math.max(1,last-first)*1.3,function()
     stand(c,true,WHITE)
     for i,part in ipairs(c.parts) do
      tween(part,.85,{CFrame=c.rest[i]},Enum.EasingStyle.Quad,Enum.EasingDirection.InOut)
      tween(part,.85,{Color=c.color},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
     end
     task.delay(.95,function() c.busy=nil;stand(c,false);for _,n in pairs(c.twin) do if n.locked and not n.busy then stand(n,true) end end end)
    end)
   end
  end
  if not gui.Enabled then return end
  word.Text=string.upper(info.name);word.TextColor3=WHITE;Flat.shine(word,color:Lerp(WHITE,.15))
  for _,t in ipairs({word,wordSub}) do t.TextTransparency=0;t.Ink.Transparency=0 end
  wordScale.Scale=.55;tween(wordScale,.55,{Scale=1},Enum.EasingStyle.Back)
  self.wordSerial=(self.wordSerial or 0)+1
  local serial=self.wordSerial
  task.delay(2.6,function()
   if serial~=self.wordSerial then return end
   for _,t in ipairs({word,wordSub}) do tween(t,.6,{TextTransparency=1});tween(t.Ink,.6,{Transparency=1}) end
  end)
  if o.audio then
   for i=0,7 do task.delay(.3+i*.17,function() if gui.Enabled then o.audio:play('sale_gem',nil,{level=.4,pitch=.9+i*.09}) end end) end
   task.delay(1.75,function() o.audio:play('sale_credit',nil,{level=.6}) end)
  end
 end
 function self:update(p)
  if not p then return end
  local open=Shops.areas(p)
  if self.shownOpen and open>self.shownOpen then
   self.pending=nil
   for ore=self.shownOpen+1,open do self:reveal(ore) end
  end
  self.shownOpen=open
  self:paint(p)
 end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  scale.Scale=math.clamp(math.min((v.X*.34)/W,(v.Y-48)/H),.5,1.7)
 end
 -- The camera comes down over the table, from the station's middle, the
 -- table a little left of centre (the words are on the right), and goes
 -- back to you on closing.
 local function focus(on)
  local cam=workspace.CurrentCamera
  if not cam then return end
  if on then
   local c=self.center;if not c then return end
   if not self.camWas then self.camWas=cam.CameraType end
   cam.CameraType=Enum.CameraType.Scriptable
   local out=Vector3.new(-c.X,0,-c.Z)
   out=out.Magnitude>1 and out.Unit or Vector3.zAxis
   local right=Vector3.yAxis:Cross(out)
   local look=c+right*(self.across*.3)
   tween(cam,.6,{CFrame=CFrame.lookAt(look+out*(self.across*.62)+Vector3.new(0,self.across*1.15,0),look)})
  elseif self.camWas then
   cam.CameraType=self.camWas;self.camWas=nil
  end
 end
 function self:isOpen() return gui.Enabled end
 function self:open()
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true
  layout();build()
  self.shownOpen=Shops.areas(p)
  self:paint(p)
  if not was then
   focus(true)
   panel.Position=REST+UDim2.fromOffset(32,0);tween(panel,.35,{Position=REST})
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled then GS.SelectedObject=act.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  focus(false)
  tween(panel,.14,{Position=REST+UDim2.fromOffset(24,0)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;panel.Position=REST
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   local p=o.profile();if p then paintMap(Shops.areas(p)) end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 -- While it is open: the next area's walls warm toward their colour and
 -- back (more once you have the cores).
 RS.RenderStepped:Connect(function()
  if not gui.Enabled or not self.next then return end
  local k=(self.ready and .6 or .22)*(.5+.5*math.sin(os.clock()*(self.ready and 3.2 or 1.8)))
  for _,c in ipairs(self.cells) do
   if c.ore==self.next and not c.busy then
    local color=c.grey:Lerp(c.color,k)
    for _,part in ipairs(c.parts) do part.Color=color end
   end
  end
 end)
 -- Each fifth of a second: the hologram once it can be made, the block
 -- that is you, your cores, walking away.
 local last=0
 RS.Heartbeat:Connect(function()
  if os.clock()-last<.2 then return end
  last=os.clock()
  local p=o.profile()
  if not (self.holo and self.holo.Parent) and p and build() then self.shownOpen=self.shownOpen or Shops.areas(p);self:paint(p) end
  local root=o.root()
  if self.you and self.you.Parent and root then
   local half=D.MAP_R+70
   self.you.CFrame=CFrame.new(self.center+Vector3.new(math.clamp(root.Position.X,-half,half)*self.k0,.14,math.clamp(root.Position.Z,-half,half)*self.k0))
  end
  if not gui.Enabled then return end
  if p and (o.cores()~=self.have or (self.pending and os.clock()-self.pending>4)) then self:paint(p) end
  if not self.closing and not near() then self:close() end
 end)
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
 return self
end
return V
