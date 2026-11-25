-- Compact Roblox-style upgrade rows: recognizable icon, stack count, effect and price.
local V={}
local INK=Color3.fromRGB(29,48,74)
local BLUE=Color3.fromRGB(29,132,211)
local WHITE=Color3.fromRGB(255,255,255)
local function rounded(U,parent,pos,size,color,edge)
 local box=U.frame(parent,pos,size,color);U.corner(box,12);U.stroke(box,edge or Color3.fromRGB(170,197,218),2)
 return box
end
local function label(U,parent,pos,size,text,pixels,bold)
 local t=U.text(parent,pos,size,text,pixels,INK,bold)
 t.Font=bold and Enum.Font.FredokaOne or Enum.Font.SourceSansSemibold
 return t
end
local function action(U,parent,pos,size,text,callback,enabled,color)
 local b=U.button(parent,pos,size,text,callback,color or Color3.fromRGB(124,227,69))
 U.unskin(b);U.corner(b,10);U.stroke(b,Color3.fromRGB(48,95,47),2)
 U.setEnabled(b,enabled);b.BackgroundColor3=enabled and (color or Color3.fromRGB(124,227,69)) or Color3.fromRGB(224,232,238)
 b.TextColor3=enabled and Color3.fromRGB(28,66,37) or Color3.fromRGB(94,115,131)
 b.TextStrokeTransparency=1;b.Font=Enum.Font.FredokaOne;b.TextSize=15;b.TextWrapped=true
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
 U.unskin(sheet);sheet.BackgroundColor3=Color3.fromRGB(247,252,255);U.corner(sheet,20);U.stroke(sheet,INK,4)
 title.Font=Enum.Font.FredokaOne;title.Text='Quartz Workshop';title.TextSize=22
 title.TextColor3=BLUE;title.TextStrokeTransparency=1
 subtitle.TextColor3=INK;subtitle.Font=Enum.Font.SourceSansSemibold;subtitle.TextSize=16
 U.unskin(close);U.corner(close,10);U.stroke(close,Color3.fromRGB(116,34,58),3)
 close.BackgroundColor3=Color3.fromRGB(244,78,113);close.TextColor3=WHITE;close.Font=Enum.Font.FredokaOne;close.TextSize=25;close.TextStrokeTransparency=1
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
  local card=rounded(U,parent,UDim2.fromOffset(3,y),UDim2.fromOffset(width-6,102),Color3.fromRGB(255,250,226),Color3.fromRGB(218,186,99))
  label(U,card,UDim2.fromOffset(12,7),UDim2.fromOffset(width-26,24),entry.title,19,true)
  local detail=entry.description
  label(U,card,UDim2.fromOffset(12,33),UDim2.fromOffset(width-26,21),detail,15,false)
  label(U,card,UDim2.fromOffset(12,57),UDim2.fromOffset(width-146,36),level..' / '..entry.max..' owned',14,true)
  action(U,card,UDim2.fromOffset(width-124,57),UDim2.fromOffset(104,36),level>=entry.max and 'MAX' or price..' Stars',
   function() options.onBuy(entry.id,level) end,options.canBuy and not entry.legacy and level<entry.max and balance>=price,Color3.fromRGB(255,218,102))
  y+=111
 end
end
-- Gear Shop (owner, Nov 25: "get an amazing shop ui going that is simple and
-- minimal, yet also super cool"). A chunky violet tray in the spirit of the
-- 2026 Roblox collector shops: thick dark rim, light inner rim, a diagonal
-- stripe pattern (not studs), light item rows with a big outlined icon, level
-- pips, and a fat green price button with a lip. Everything pops, squashes
-- and celebrates. Own ScreenGui above the HUD; the server owns prices.
local TS=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('RunService')
local GS=game:GetService('GuiService')
local P={shell=Color3.fromRGB(30,16,82),frame=Color3.fromRGB(118,86,255),deep=Color3.fromRGB(78,46,212),rim=Color3.fromRGB(176,156,255),
 row=Color3.fromRGB(248,246,255),edge=Color3.fromRGB(40,24,104),ink=Color3.fromRGB(38,26,88),muted=Color3.fromRGB(124,114,168),
 buy=Color3.fromRGB(92,236,104),buyLip=Color3.fromRGB(30,132,58),poor=Color3.fromRGB(150,138,206),poorLip=Color3.fromRGB(94,80,150),
 max=Color3.fromRGB(255,212,72),maxLip=Color3.fromRGB(190,128,20),red=Color3.fromRGB(255,86,108),redLip=Color3.fromRGB(150,26,54),
 white=Color3.new(1,1,1),up=Color3.fromRGB(46,186,82),tab={Vacuum=Color3.fromRGB(64,200,236),Crew=Color3.fromRGB(255,146,72)}}
local TITLE,BODY=Enum.Font.LuckiestGuy,Enum.Font.FredokaOne
local function tween(o,t,props,style,dir) local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,dir or Enum.EasingDirection.Out),props);x:Play();return x end
local function new(class,parent,props)
 local o=Instance.new(class);for k,v in pairs(props or {}) do o[k]=v end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 o.Parent=parent;return o
end
local function box(parent,x,y,w,h,color,z) return new('Frame',parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color or P.white,ZIndex=z or 1}) end
local function round(o,r) new('UICorner',o,{CornerRadius=r and r<=1 and UDim.new(r,0) or UDim.new(0,r or 12)});return o end
local function rim(o,color,thick) return new('UIStroke',o,{Color=color or P.edge,Thickness=thick or 3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round}) end
local function words(parent,text,size,color,font,z,outline,thick)
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Text=text,TextSize=size,TextColor3=color or P.ink,Font=font or BODY,ZIndex=z or 2,
  TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,Size=UDim2.fromScale(1,1)})
 if outline then new('UIStroke',t,{Color=outline,Thickness=thick or 2.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round}) end
 return t
end
local function shade(o,top,bottom) return new('UIGradient',o,{Rotation=90,Color=ColorSequence.new(top,bottom)}) end
local function money(n)
 n=math.floor(tonumber(n) or 0)
 if n>=1e6 then return (string.format('$%.1fM',n/1e6):gsub('%.0M','M')) end
 if n>=1e4 then return (string.format('$%.1fK',n/1e3):gsub('%.0K','K')) end
 local r=(tostring(n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''));return '$'..r
end
V.money=money
local function coins(n) return (money(n):sub(2)) end
-- Diagonal candy stripes: a CanvasGroup clips the rotated bands to the rounded face.
local function stripes(parent,radius,z)
 local g=new('CanvasGroup',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z,GroupTransparency=0});round(g,radius)
 for i=0,26 do
  new('Frame',g,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(-.35+i*.065,.5),Size=UDim2.new(0,16,2.4,0),Rotation=32,
   BackgroundColor3=P.white,BackgroundTransparency=.9,ZIndex=z})
 end
 return g
end
-- Item glyphs, drawn from rounded shapes (white with a dark outline).
local function glyph(tile,kind,z)
 local function s(x,y,w,h,r,turn,color,hollow)
  local f=new('Frame',tile,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=color or P.white,Rotation=turn or 0,ZIndex=z,
   BackgroundTransparency=hollow and 1 or 0});round(f,r or .3);rim(f,hollow and P.white or P.edge,hollow and 4 or 2.2);return f
 end
 if kind=='reach' then
  s(.12,.42,.5,.17,.5);s(.58,.3,.16,.4,.25);s(.78,.33,.1,.06,.5);s(.8,.47,.12,.06,.5);s(.78,.61,.1,.06,.5)
 elseif kind=='mouth' then
  for _,a in ipairs({-34,0,34}) do
   local r=math.rad(a);local f=s(.0,.0,.42,.11,.5,a)
   f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(.3+math.cos(r)*.32,.5+math.sin(r)*.32)
  end
  s(.1,.36,.28,.28,.3)
 elseif kind=='rope' then
  s(.14,.16,.48,.48,1,nil,nil,true);s(.56,.54,.26,.26,.15,45,Color3.fromRGB(255,120,170));s(.36,.6,.26,.08,.5,40)
 elseif kind=='drill' then
  s(.33,.12,.34,.56,.12,0);s(.4,.6,.2,.22,.2,45);s(.22,.24,.56,.1,.5);s(.22,.42,.56,.1,.5)
 elseif kind=='plot' then
  s(.18,.18,.64,.64,.12,nil,nil,true);s(.42,.42,.16,.16,1)
 else
  s(.16,.16,.68,.68,1,nil,P.max);local t=words(tile,'$',30,P.white,TITLE,z+1,P.edge,2.5);t.TextXAlignment=Enum.TextXAlignment.Center
 end
end
-- A chunky button: darker lip under a face; hover grows, press squashes.
local function chunky(parent,x,y,w,h,z,onClick)
 local root=new('Frame',parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h+5),BackgroundTransparency=1,ZIndex=z})
 local scale=new('UIScale',root)
 local lip=box(root,0,5,w,h,P.buyLip,z);round(lip,14);rim(lip,P.edge,3)
 local face=new('TextButton',root,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(w,h),BackgroundColor3=P.buy,AutoButtonColor=false,Text='',ZIndex=z+1,Selectable=true})
 round(face,14);rim(face,P.edge,3)
 local shine=new('UIGradient',face,{Rotation=20,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(222,222,222)),ColorSequenceKeypoint.new(.42,Color3.fromRGB(222,222,222)),
  ColorSequenceKeypoint.new(.5,P.white),ColorSequenceKeypoint.new(.58,Color3.fromRGB(222,222,222)),ColorSequenceKeypoint.new(1,Color3.fromRGB(222,222,222))}),Offset=Vector2.new(-1,0)})
 local label=words(face,'',24,P.white,TITLE,z+2,P.edge,2.6);label.TextXAlignment=Enum.TextXAlignment.Center;label.Position=UDim2.fromOffset(0,1)
 local b={root=root,face=face,lip=lip,label=label,scale=scale,shine=shine}
 face.MouseEnter:Connect(function() tween(scale,.12,{Scale=1.07},Enum.EasingStyle.Back) end)
 face.MouseLeave:Connect(function() tween(scale,.12,{Scale=1}) end)
 face.SelectionGained:Connect(function() tween(scale,.12,{Scale=1.07},Enum.EasingStyle.Back) end)
 face.SelectionLost:Connect(function() tween(scale,.12,{Scale=1}) end)
 face.MouseButton1Down:Connect(function() tween(scale,.06,{Scale=.92});tween(face,.06,{Position=UDim2.fromOffset(0,3)}) end)
 face.MouseButton1Up:Connect(function() tween(face,.1,{Position=UDim2.fromOffset(0,0)});tween(scale,.18,{Scale=1.07},Enum.EasingStyle.Back) end)
 face.Activated:Connect(function() tween(face,.1,{Position=UDim2.fromOffset(0,0)});onClick(b) end)
 function b.paint(color,lipColor,text) face.BackgroundColor3=color;lip.BackgroundColor3=lipColor;label.Text=text end
 return b
end
local function shake(o)
 local base=o.Position
 task.spawn(function()
  for i,dx in ipairs({-9,8,-6,5,-3,0}) do o.Position=base+UDim2.fromOffset(dx,0);task.wait(.035) end
  o.Position=base
 end)
end
-- The same dark violet chrome for HUD pieces (card, hints, round buttons),
-- so the whole screen reads as one kit with the Gear Shop.
V.palette=P;V.TITLE=TITLE;V.BODY=BODY
function V.skin(o,radius,alpha)
 for _,c in ipairs(o:GetChildren()) do if c:IsA('UIGradient') or c.Name=='StudSurface' then c:Destroy() end end
 o.BackgroundColor3=P.shell;o.BackgroundTransparency=alpha or .1;o.BorderSizePixel=0
 if o:IsA('GuiButton') then o:SetAttribute('EnabledColor',P.shell) end
 local c=o:FindFirstChildOfClass('UICorner') or Instance.new('UICorner');c.CornerRadius=radius and radius<=1 and UDim.new(radius,0) or UDim.new(0,radius or 16);c.Parent=o
 local st=o:FindFirstChildOfClass('UIStroke') or Instance.new('UIStroke')
 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;st.Color=P.rim;st.Thickness=2.5;st.Transparency=.1;st.Enabled=true;st.Parent=o
 new('UIGradient',o,{Rotation=90,Color=ColorSequence.new(P.white,Color3.fromRGB(190,184,214))})
 return o
end
function V.gear(o)
 local self={tab='Vacuum',rows={},pending={},shown=0}
 local gui=new('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
 local dim=new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(14,6,40),BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local holder=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.52),BackgroundTransparency=1,ZIndex=2})
 local pop=new('UIScale',holder)
 local shadow=new('Frame',holder,{Position=UDim2.fromOffset(0,8),Size=UDim2.fromScale(1,1),BackgroundColor3=P.shell,BackgroundTransparency=.45,ZIndex=2});round(shadow,32)
 local shell=new('Frame',holder,{Size=UDim2.fromScale(1,1),BackgroundColor3=P.shell,ZIndex=3,Active=true});round(shell,32)
 local face=new('Frame',shell,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),BackgroundColor3=P.white,ZIndex=4});round(face,27)
 shade(face,P.frame,P.deep);rim(face,P.rim,3)
 stripes(face,27,5)
 -- Title plaque, tilted, overhanging the top-left corner.
 local plaque=new('Frame',holder,{Position=UDim2.fromOffset(-10,-30),Size=UDim2.fromOffset(214,54),BackgroundColor3=P.white,Rotation=-3,ZIndex=20});round(plaque,16);rim(plaque,P.shell,4)
 shade(plaque,Color3.fromRGB(255,226,96),Color3.fromRGB(255,170,40))
 local title=words(plaque,'GEAR SHOP',30,P.white,TITLE,21,P.shell,3);title.TextXAlignment=Enum.TextXAlignment.Center;title.Position=UDim2.fromOffset(0,2)
 -- Close: a fat red square with a lip, overhanging the top-right corner.
 local close=chunky(holder,0,-18,52,50,22,function() self:close() end)
 close.paint(P.red,P.redLip,'X');close.label.TextSize=30;close.shine.Enabled=false
 -- Tabs and the money pill.
 local tabs={}
 local tabBar=new('Frame',face,{Position=UDim2.fromOffset(20,36),Size=UDim2.new(1,-40,0,46),BackgroundTransparency=1,ZIndex=8})
 for i,name in ipairs(Shops.GEAR_TABS) do
  local t=new('TextButton',tabBar,{Position=UDim2.fromOffset((i-1)*134,0),Size=UDim2.fromOffset(124,42),BackgroundColor3=P.tab[name],AutoButtonColor=false,Text='',ZIndex=9,Selectable=true})
  round(t,14);local st=rim(t,P.shell,3)
  local l=words(t,name:upper(),21,P.white,TITLE,10,P.shell,2.4);l.TextXAlignment=Enum.TextXAlignment.Center;l.Position=UDim2.fromOffset(0,1)
  local sc=new('UIScale',t)
  t.MouseEnter:Connect(function() if self.tab~=name then tween(sc,.1,{Scale=1.05}) end end)
  t.MouseLeave:Connect(function() if self.tab~=name then tween(sc,.1,{Scale=.94}) end end)
  t.Activated:Connect(function() if self.tab~=name then self:setTab(name,true) end end)
  tabs[name]={button=t,scale=sc,stroke=st,label=l}
 end
 local pill=new('Frame',face,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-20,0,38),Size=UDim2.fromOffset(150,40),BackgroundColor3=P.shell,BackgroundTransparency=.15,ZIndex=8});round(pill,1)
 local pillScale=new('UIScale',pill)
 local coin=new('Frame',pill,{Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(32,32),BackgroundColor3=P.max,ZIndex=9});round(coin,1);rim(coin,P.maxLip,2.5)
 local coinMark=words(coin,'$',22,P.white,TITLE,10,P.maxLip,2);coinMark.TextXAlignment=Enum.TextXAlignment.Center;coinMark.Position=UDim2.fromOffset(0,1)
 local wallet=new('TextLabel',pill,{BackgroundTransparency=1,Position=UDim2.fromOffset(42,0),Size=UDim2.new(1,-52,1,0),Text='$0',TextSize=24,Font=TITLE,TextColor3=P.max,
  TextXAlignment=Enum.TextXAlignment.Left,ZIndex=9});new('UIStroke',wallet,{Color=P.shell,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
 local list=new('ScrollingFrame',face,{Position=UDim2.fromOffset(14,94),Size=UDim2.new(1,-28,1,-128),BackgroundTransparency=1,ScrollBarThickness=6,
  ScrollBarImageColor3=P.rim,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=8,Selectable=false})
 new('UIListLayout',list,{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder})
 new('UIPadding',list,{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,10),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,10)})
 local foot=new('TextLabel',face,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-8),Size=UDim2.new(1,-40,0,22),BackgroundTransparency=1,
  Text='Gear is permanent. It stays through every rebirth.',TextSize=15,Font=BODY,TextColor3=Color3.fromRGB(226,218,255),ZIndex=8})
 self.gui,self.holder,self.list=gui,holder,list
 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  for _,st in ipairs(o.stations()) do if st and (st.Position-root.Position).Magnitude<20 then return true end end
  return false
 end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local w=math.min(640,v.X-36);local h=math.min(560,v.Y-64)
  self.compact=w<540
  holder.Size=UDim2.fromOffset(w,h)
  close.root.Position=UDim2.fromOffset(w-40,-18)
  plaque.Size=UDim2.fromOffset(self.compact and 172 or 214,self.compact and 46 or 54);title.TextSize=self.compact and 24 or 30
  for i,name in ipairs(Shops.GEAR_TABS) do
   local t=tabs[name].button;local tw=self.compact and 98 or 124
   t.Position=UDim2.fromOffset((i-1)*(tw+8),0);t.Size=UDim2.fromOffset(tw,self.compact and 36 or 42);tabs[name].label.TextSize=self.compact and 17 or 21
  end
  pill.Size=UDim2.fromOffset(self.compact and 116 or 150,self.compact and 36 or 40);wallet.TextSize=self.compact and 19 or 24
  coin.Size=UDim2.fromOffset(self.compact and 28 or 32,self.compact and 28 or 32)
  foot.Visible=h>360
  list.Size=UDim2.new(1,-28,1,foot.Visible and -128 or -104)
 end
 -- One row per gear item.
 local function buildRow(entry,order)
  local compact=self.compact
  local H=compact and 92 or 108
  local holderRow=new('Frame',list,{Size=UDim2.new(1,0,0,H+6),BackgroundTransparency=1,LayoutOrder=order,ZIndex=9})
  local slide=new('Frame',holderRow,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=9})
  local sc=new('UIScale',slide)
  local drop=new('Frame',slide,{Position=UDim2.fromOffset(0,6),Size=UDim2.new(1,0,0,H),BackgroundColor3=P.shell,BackgroundTransparency=.4,ZIndex=9});round(drop,20)
  local card=new('Frame',slide,{Size=UDim2.new(1,0,0,H),BackgroundColor3=P.row,ZIndex=10});round(card,20);rim(card,P.edge,3)
  shade(card,P.white,Color3.fromRGB(232,228,250))
  local color=Color3.fromRGB(table.unpack(entry.color))
  local T=compact and 64 or 78
  local tile=new('Frame',card,{Position=UDim2.fromOffset(12,(H-T)/2),Size=UDim2.fromOffset(T,T),BackgroundColor3=P.white,ZIndex=11});round(tile,18);rim(tile,P.edge,3)
  shade(tile,color:Lerp(P.white,.35),color:Lerp(P.ink,.12))
  local tileScale=new('UIScale',tile)
  glyph(tile,entry.icon,12)
  local bw=compact and 100 or 132
  local x=T+26
  local name=new('Frame',card,{Position=UDim2.fromOffset(x,compact and 8 or 10),Size=UDim2.new(1,-x-bw-20,0,28),BackgroundTransparency=1,ZIndex=11})
  local nameText=words(name,entry.title,compact and 21 or 25,P.ink,TITLE,12)
  local blurb=new('Frame',card,{Position=UDim2.fromOffset(x,compact and 34 or 40),Size=UDim2.new(1,-x-bw-20,0,20),BackgroundTransparency=1,ZIndex=11})
  local blurbText=words(blurb,entry.blurb,compact and 14 or 16,P.muted,BODY,12);blurbText.TextTruncate=Enum.TextTruncate.AtEnd
  local pipRow=new('Frame',card,{Position=UDim2.fromOffset(x,compact and 60 or 70),Size=UDim2.new(1,-x-bw-20,0,22),BackgroundTransparency=1,ZIndex=11})
  local pips={}
  local pw=compact and 14 or 18
  for i=1,entry.max do
   local pip=new('Frame',pipRow,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset((i-1)*(pw+5)+pw/2,11),Size=UDim2.fromOffset(pw,compact and 12 or 14),BackgroundColor3=Color3.fromRGB(226,222,244),ZIndex=12})
   round(pip,6);rim(pip,P.edge,2);pips[i]=pip
  end
  local statX=entry.max*(pw+5)+8
  local stat=new('TextLabel',pipRow,{BackgroundTransparency=1,Position=UDim2.fromOffset(statX,0),Size=UDim2.new(1,-statX,1,0),Text='',RichText=true,
   TextSize=compact and 14 or 17,Font=BODY,TextColor3=P.ink,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12,TextTruncate=Enum.TextTruncate.AtEnd})
  local row={entry=entry,root=holderRow,slide=slide,scale=sc,card=card,tile=tile,tileScale=tileScale,pips=pips,stat=stat,level=-1}
  row.button=chunky(card,0,(H-(compact and 46 or 52))/2-2,bw,compact and 46 or 52,13,function(b)
   local p=o.profile();if not p then return end
   local level=Shops.gearLevel(p,entry.id)
   if level>=entry.max then return end
   local price=Shops.gearPrice(entry,level)
   if self.pending[entry.id] then return end
   if not near() then o.notify('Walk back to a shop stand');shake(b.root);return end
   if balance()<price then
    shake(b.root);if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
    tween(wallet,.08,{TextColor3=P.red});task.delay(.35,function() tween(wallet,.25,{TextColor3=P.max}) end);shake(pill)
    o.notify('Need '..money(price-balance())..' more');return
   end
   if o.send(entry.id,level) then
    self.pending[entry.id]=os.clock();b.paint(P.buy,P.buyLip,'...')
   end
  end)
  row.button.root.AnchorPoint=Vector2.new(1,0);row.button.root.Position=UDim2.new(1,-14,0,(H-(compact and 46 or 52))/2-2)
  row.button.label.TextSize=compact and 20 or 24
  return row
 end
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id);local color=Color3.fromRGB(table.unpack(e.color))
  for i,pip in ipairs(row.pips) do pip.BackgroundColor3=i<=level and color or Color3.fromRGB(226,222,244) end
  local now=e.value(level)
  if level>=e.max then
   row.stat.Text=string.format('%s <b>%g%s</b>  <font color="#C08A10">MAX</font>',e.stat,now,e.unit)
   row.button.paint(P.max,P.maxLip,'MAX');row.button.shine.Enabled=false;row.button.face.Active=false
  else
   local nxt=e.value(level+1)
   row.stat.Text=string.format('%s %g%s <font color="#2EBA52"><b>→ %g%s</b></font>',e.stat,now,e.unit,nxt,e.unit)
   local price=Shops.gearPrice(e,level)
   local afford=balance()>=price
   if not self.pending[e.id] then
    row.button.paint(afford and P.buy or P.poor,afford and P.buyLip or P.poorLip,money(price))
   end
   row.button.shine.Enabled=afford;row.button.face.Active=true
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,level) end
  row.level=level
 end
 function self:celebrate(row,level)
  local pip=row.pips[level]
  if pip then
   local s=new('UIScale',pip,{Scale=0});tween(s,.35,{Scale=1},Enum.EasingStyle.Back)
   task.delay(.4,function() s:Destroy() end)
  end
  row.tileScale.Scale=1.25;tween(row.tileScale,.4,{Scale=1},Enum.EasingStyle.Back)
  local flash=new('Frame',row.card,{Size=UDim2.fromScale(1,1),BackgroundColor3=P.white,BackgroundTransparency=.1,ZIndex=30});round(flash,20)
  tween(flash,.45,{BackgroundTransparency=1}).Completed:Connect(function() flash:Destroy() end)
  local color=Color3.fromRGB(table.unpack(row.entry.color))
  local origin=row.button.root.AbsolutePosition+row.button.root.AbsoluteSize/2-gui.AbsolutePosition
  for i=1,14 do
   local bit=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y),Size=UDim2.fromOffset(10,10),
    BackgroundColor3=({color,P.max,P.white,P.buy})[i%4+1],Rotation=math.random(0,90),ZIndex=40});round(bit,3);rim(bit,P.edge,1.5)
   local a=math.rad(math.random(200,340));local d=math.random(60,130)
   tween(bit,.55,{Position=UDim2.fromOffset(origin.X+math.cos(a)*d,origin.Y+math.sin(a)*d),Rotation=bit.Rotation+180,Size=UDim2.fromOffset(4,4),BackgroundTransparency=1},
    Enum.EasingStyle.Quint).Completed:Connect(function() bit:Destroy() end)
  end
  local plus=new('TextLabel',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y-10),Size=UDim2.fromOffset(160,40),BackgroundTransparency=1,
   Text='LEVEL '..level..'!',TextSize=26,Font=TITLE,TextColor3=P.max,ZIndex=41});new('UIStroke',plus,{Color=P.shell,Thickness=3})
  tween(plus,.7,{Position=UDim2.fromOffset(origin.X,origin.Y-70)},Enum.EasingStyle.Quint)
  task.delay(.45,function() tween(plus,.3,{TextTransparency=1});local st=plus:FindFirstChildOfClass('UIStroke');if st then tween(st,.3,{Transparency=1}) end end)
  task.delay(.8,function() plus:Destroy() end)
  if o.audio then o.audio:play('sale_gem',nil,{level=.6});task.delay(.12,function() o.audio:play('sale_credit',nil,{level=.6}) end) end
 end
 function self:setTab(name,animate)
  self.tab=name
  for key,t in pairs(tabs) do
   local on=key==name
   tween(t.scale,.16,{Scale=on and 1.06 or .94},Enum.EasingStyle.Back)
   t.button.BackgroundColor3=on and P.tab[key] or P.tab[key]:Lerp(P.deep,.55)
   t.label.TextColor3=on and P.white or Color3.fromRGB(214,206,250)
   t.stroke.Thickness=on and 3.5 or 2.5
  end
  for _,row in ipairs(self.rows) do row.root:Destroy() end
  table.clear(self.rows)
  local p=o.profile()
  local i=0
  for _,entry in ipairs(Shops.GEAR) do
   if entry.tab==name then
    i+=1;local row=buildRow(entry,i);table.insert(self.rows,row)
    if p then self:paintRow(row,p,false) end
    if animate~=false then
     row.slide.Position=UDim2.fromOffset(60,0);row.scale.Scale=.9
     task.delay((i-1)*.05,function()
      if row.slide.Parent then tween(row.slide,.32,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Back);tween(row.scale,.32,{Scale=1},Enum.EasingStyle.Back) end
     end)
    end
   end
  end
  list.CanvasPosition=Vector2.zero
  if o.audio and animate then o.audio:play('click') end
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
    pillScale.Scale=1.12;tween(pillScale,.3,{Scale=1},Enum.EasingStyle.Back)
    local value=Instance.new('NumberValue');value.Value=from
    value.Changed:Connect(function(v) wallet.Text=coins(v) end)
    tween(value,.45,{Value=target}).Completed:Connect(function() wallet.Text=coins(target);value:Destroy() end)
   else wallet.Text=coins(target) end
  end
 end
 function self:isOpen() return gui.Enabled end
 function self:open(tab)
  local p=o.profile();if not p then return end
  layout()
  local was=gui.Enabled
  gui.Enabled=true;shownMoney=Shops.balance(p,'Quartz');wallet.Text=coins(shownMoney)
  self:setTab(tab or self.tab,not was)
  if not was then
   dim.BackgroundTransparency=1;tween(dim,.2,{BackgroundTransparency=.5})
   pop.Scale=.55;tween(pop,.34,{Scale=1},Enum.EasingStyle.Back)
   plaque.Rotation=-12;tween(plaque,.5,{Rotation=-3},Enum.EasingStyle.Elastic)
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled and self.rows[1] then GS.SelectedObject=self.rows[1].button.face end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true
  tween(dim,.14,{BackgroundTransparency=1})
  tween(pop,.14,{Scale=.8},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;pop.Scale=1
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 dim.Activated:Connect(function()
  local m=UIS:GetMouseLocation()-GS:GetGuiInset()
  local a,z=holder.AbsolutePosition,holder.AbsoluteSize
  if m.X>=a.X-8 and m.X<=a.X+z.X+8 and m.Y>=a.Y-36 and m.Y<=a.Y+z.Y+12 then return end
  self:close()
 end)
 UIS.InputBegan:Connect(function(input,processed)
  if not gui.Enabled then return end
  if input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB then self:close() end
 end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if gui.Enabled then layout();self:setTab(self.tab,false) end end)
 -- Shine sweeps across affordable buttons; walking away closes the shop.
 local sweep=0
 RS.Heartbeat:Connect(function(dt)
  if not gui.Enabled then return end
  sweep=(sweep+dt*.55)%1.6
  for _,row in ipairs(self.rows) do
   if row.button.shine.Enabled then row.button.shine.Offset=Vector2.new(-1+sweep*1.6,0) end
   if self.pending[row.entry.id] and os.clock()-self.pending[row.entry.id]>4 then self.pending[row.entry.id]=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end
  end
  if not self.closing and not near() then self:close() end
 end)
 return self
end
return V
