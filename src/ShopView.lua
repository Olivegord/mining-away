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
-- Gear Shop, second look (owner, Nov 25: "look at catch a brainrot ui again
-- and figure out what REALLY makes it pop. its a little 3d, it has
-- reflective edges, many layers"). Everything is built from one layered
-- piece, the slab, back to front:
--   1 drop shadow    (same shape, dark, offset down)
--   2 side           (a darker shade offset down: the 3D thickness)
--   3 face           (top-lit gradient, dark outline)
--   4 reflective rim (a thin bright stroke inset inside the outline)
--   5 gloss          (a white sheen over the top half, fading down)
-- Text is white with a thick dark outline and a dark copy dropped under it.
-- Buttons press down into their side. Own ScreenGui above the HUD; the
-- server owns prices.
local TS=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('RunService')
local GS=game:GetService('GuiService')
local P={ink=Color3.fromRGB(26,14,64),edge=Color3.fromRGB(26,14,64),
 frame=Color3.fromRGB(122,82,255),deep=Color3.fromRGB(84,46,214),well=Color3.fromRGB(58,30,160),
 row=Color3.fromRGB(250,248,255),rowSide=Color3.fromRGB(176,164,226),muted=Color3.fromRGB(116,104,168),
 buy=Color3.fromRGB(88,226,92),poor=Color3.fromRGB(150,140,200),max=Color3.fromRGB(255,206,58),
 red=Color3.fromRGB(255,72,96),gold=Color3.fromRGB(255,206,58),white=Color3.new(1,1,1),
 shell=Color3.fromRGB(26,14,64),rim=Color3.fromRGB(176,156,255),
 tab={Vacuum=Color3.fromRGB(52,196,255),Crew=Color3.fromRGB(255,138,52)}}
local TITLE,BODY=Enum.Font.LuckiestGuy,Enum.Font.FredokaOne
local function tween(o,t,props,style,dir) local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,dir or Enum.EasingDirection.Out),props);x:Play();return x end
local function new(class,parent,props)
 local o=Instance.new(class);for k,v in pairs(props or {}) do o[k]=v end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 o.Parent=parent;return o
end
local function round(o,r) new('UICorner',o,{CornerRadius=r and r<=1 and UDim.new(r,0) or UDim.new(0,math.max(0,r or 12))});return o end
local function outline(o,color,thick,alpha) return new('UIStroke',o,{Color=color or P.edge,Thickness=thick or 3,Transparency=alpha or 0,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round}) end
local function inner(r,k) return r<=1 and r or math.max(2,r-k) end
local function darker(c,k) return c:Lerp(Color3.new(0,0,0),k or .36) end
local function lighter(c,k) return c:Lerp(Color3.new(1,1,1),k or .3) end
local function money(n)
 n=math.floor(tonumber(n) or 0)
 if n>=1e6 then return (string.format('$%.1fM',n/1e6):gsub('%.0M','M')) end
 if n>=1e4 then return (string.format('$%.1fK',n/1e3):gsub('%.0K','K')) end
 local r=(tostring(n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''));return '$'..r
end
V.money=money
local function coins(n) return (money(n):sub(2)) end
-- The layered piece. o: {size=Vector2, pos=UDim2, anchor=Vector2, color, radius,
-- depth, z, button=true, outline=Color3, gloss=number (0 none), rimAlpha}.
local function slab(parent,o)
 local d=o.depth or 6;local r=o.radius or 16;local z=o.z or 2
 local w,h=o.size.X,o.size.Y
 local root=new('Frame',parent,{Name=o.name or 'Slab',Position=o.pos or UDim2.new(),AnchorPoint=o.anchor or Vector2.zero,Size=UDim2.fromOffset(w,h+d),BackgroundTransparency=1,ZIndex=z})
 local s={root=root,depth=d,color=o.color}
 if o.shadow~=false then
  s.shadow=new('Frame',root,{Position=UDim2.fromOffset(0,d+4),Size=UDim2.fromOffset(w,h),BackgroundColor3=P.ink,BackgroundTransparency=.55,ZIndex=z});round(s.shadow,r)
 end
 s.side=new('Frame',root,{Position=UDim2.fromOffset(0,d),Size=UDim2.fromOffset(w,h),BackgroundColor3=darker(o.color,.38),ZIndex=z});round(s.side,r)
 outline(s.side,o.outline or P.edge,o.stroke or 3)
 local class=o.button and 'TextButton' or 'Frame'
 s.face=new(class,root,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(w,h),BackgroundColor3=P.white,ZIndex=z+1})
 if o.button then s.face.Text='';s.face.AutoButtonColor=false;s.face.Selectable=true end
 round(s.face,r);outline(s.face,o.outline or P.edge,o.stroke or 3)
 s.grad=new('UIGradient',s.face,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,lighter(o.color,.28)),ColorSequenceKeypoint.new(.5,o.color),ColorSequenceKeypoint.new(1,darker(o.color,.12))})})
 -- Reflective rim: a thin bright stroke just inside the outline.
 s.rim=new('Frame',s.face,{Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),BackgroundTransparency=1,ZIndex=z+2})
 round(s.rim,inner(r,3));outline(s.rim,P.white,o.rimThick or 2,o.rimAlpha or .45)
 -- Gloss over the top half.
 if (o.gloss or .5)>0 then
  s.gloss=new('Frame',s.face,{Position=UDim2.fromOffset(5,4),Size=UDim2.new(1,-10,o.gloss or .46,-4),BackgroundColor3=P.white,ZIndex=z+2})
  round(s.gloss,inner(r,4))
  new('UIGradient',s.gloss,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,o.glossAlpha or .55),NumberSequenceKeypoint.new(1,1)})})
 end
 s.content=new('Frame',s.face,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=z+3})
 function s.paint(color)
  s.color=color;s.side.BackgroundColor3=darker(color,.38)
  s.grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,lighter(color,.28)),ColorSequenceKeypoint.new(.5,color),ColorSequenceKeypoint.new(1,darker(color,.12))})
 end
 function s.resize(nw,nh)
  w,h=nw,nh;root.Size=UDim2.fromOffset(w,h+d)
  for _,f in ipairs({s.shadow,s.side,s.face}) do if f then f.Size=UDim2.fromOffset(w,h) end end
 end
 return s
end
-- Shouty text: white fill, thick dark outline, a dark copy dropped under it.
local function shout(parent,text,size,z,color,align,drop)
 local holder=new('Frame',parent,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=z})
 local function one(offset,fill,zz)
  local t=new('TextLabel',holder,{BackgroundTransparency=1,Position=UDim2.fromOffset(0,offset),Size=UDim2.fromScale(1,1),Text=text,TextSize=size,Font=TITLE,
   TextColor3=fill,TextXAlignment=align or Enum.TextXAlignment.Center,ZIndex=zz})
  new('UIStroke',t,{Color=P.ink,Thickness=math.max(2,size/9),ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round})
  return t
 end
 local back=one(drop or math.max(2,math.floor(size/10)),P.ink,z)
 local front=one(0,color or P.white,z+1)
 local o={holder=holder,front=front,back=back}
 function o.set(t) front.Text=t;back.Text=t end
 return o
end
local function body(parent,text,size,color,z)
 return new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text,TextSize=size,Font=BODY,TextColor3=color or P.ink,
  TextXAlignment=Enum.TextXAlignment.Left,ZIndex=z})
end
-- Panel pattern: soft diamonds in rows (not studs), clipped by a CanvasGroup.
local function pattern(parent,radius,z)
 local g=new('CanvasGroup',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z,GroupTransparency=.86});round(g,radius)
 for row=0,13 do
  for col=0,15 do
   local x=col*.068+(row%2)*.034-.02;local y=row*.08-.02
   local f=new('Frame',g,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(14,14),Rotation=45,BackgroundColor3=P.white,ZIndex=z})
   round(f,3)
  end
 end
 return g
end
-- Item glyphs: chunky white shapes with dark outlines, a dropped shadow.
local function glyph(tile,kind,z)
 local function s(x,y,w,h,r,turn,color,hollow)
  local f=new('Frame',tile,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=color or P.white,Rotation=turn or 0,ZIndex=z,
   BackgroundTransparency=hollow and 1 or 0});round(f,r or .3);outline(f,hollow and P.white or P.edge,hollow and 5 or 2.6);return f
 end
 if kind=='reach' then
  s(.1,.41,.52,.18,.5);s(.56,.28,.18,.44,.3);s(.79,.31,.12,.07,.5);s(.81,.465,.13,.07,.5);s(.79,.62,.12,.07,.5)
 elseif kind=='mouth' then
  for _,a in ipairs({-34,0,34}) do
   local r=math.rad(a);local f=s(0,0,.42,.12,.5,a)
   f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(.32+math.cos(r)*.3,.5+math.sin(r)*.3)
  end
  s(.1,.36,.28,.28,.35)
 elseif kind=='rope' then
  s(.12,.12,.5,.5,1,nil,nil,true);s(.54,.52,.3,.3,.15,45,Color3.fromRGB(255,110,170));s(.36,.58,.24,.09,.5,40)
 elseif kind=='drill' then
  s(.32,.1,.36,.56,.14);s(.39,.6,.22,.22,.2,45);s(.2,.24,.6,.11,.5);s(.2,.43,.6,.11,.5)
 elseif kind=='plot' then
  s(.16,.16,.68,.68,.14,nil,nil,true);s(.4,.4,.2,.2,1)
 else
  s(.14,.14,.72,.72,1,nil,P.gold);local t=shout(tile,'$',30,z+1);t.holder.Position=UDim2.fromOffset(0,-1)
 end
end
-- A pressable slab: hover grows, press sinks the face into its side.
local function pressable(s,onClick)
 local scale=new('UIScale',s.root)
 local face=s.face
 local function up() tween(face,.12,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Back) end
 face.MouseEnter:Connect(function() tween(scale,.14,{Scale=1.06},Enum.EasingStyle.Back) end)
 face.MouseLeave:Connect(function() tween(scale,.12,{Scale=1});up() end)
 face.SelectionGained:Connect(function() tween(scale,.14,{Scale=1.06},Enum.EasingStyle.Back) end)
 face.SelectionLost:Connect(function() tween(scale,.12,{Scale=1}) end)
 face.MouseButton1Down:Connect(function() tween(face,.05,{Position=UDim2.fromOffset(0,s.depth-1)}) end)
 face.MouseButton1Up:Connect(up)
 face.Activated:Connect(function() up();onClick(s) end)
 s.scale=scale
 return s
end
local function shake(o)
 local base=o.Position
 task.spawn(function()
  for _,dx in ipairs({-9,8,-6,5,-3,0}) do o.Position=base+UDim2.fromOffset(dx,0);task.wait(.035) end
  o.Position=base
 end)
end
-- The same chrome for HUD pieces (card, hints, round buttons): dark violet,
-- a thick dark outline, the reflective rim and a gloss, so the whole screen
-- reads as one kit with the Gear Shop.
V.palette=P;V.TITLE=TITLE;V.BODY=BODY
function V.skin(o,radius,alpha)
 for _,c in ipairs(o:GetChildren()) do
  if c:IsA('UIGradient') or c.Name=='StudSurface' or c.Name=='KitRim' or c.Name=='KitGloss' then c:Destroy() end
 end
 o.BackgroundColor3=Color3.fromRGB(64,38,150);o.BackgroundTransparency=alpha or .08;o.BorderSizePixel=0
 if o:IsA('GuiButton') then o:SetAttribute('EnabledColor',o.BackgroundColor3) end
 local full=radius~=nil and radius<=1
 local r=radius or 16
 local function corner(k) return full and UDim.new(1,0) or UDim.new(0,math.max(0,r-k)) end
 local c=o:FindFirstChildOfClass('UICorner') or Instance.new('UICorner');c.CornerRadius=corner(0);c.Parent=o
 -- (Children sit inside any UIPadding; the rim and gloss reach back out to the edge.)
 local pad=o:FindFirstChildOfClass('UIPadding')
 local pl,pr,pt,pb=0,0,0,0
 if pad then pl,pr,pt,pb=pad.PaddingLeft.Offset,pad.PaddingRight.Offset,pad.PaddingTop.Offset,pad.PaddingBottom.Offset end
 local st=o:FindFirstChildOfClass('UIStroke') or Instance.new('UIStroke')
 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;st.Color=P.ink;st.Thickness=3;st.Transparency=0;st.Enabled=true;st.Parent=o
 new('UIGradient',o,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(150,140,190))})})
 local z=(o.ZIndex or 1)
 local rimF=new('Frame',o,{Name='KitRim',Position=UDim2.fromOffset(2-pl,2-pt),Size=UDim2.new(1,pl+pr-4,1,pt+pb-4),BackgroundTransparency=1,ZIndex=z,Active=false})
 local rc=Instance.new('UICorner');rc.CornerRadius=corner(2);rc.Parent=rimF
 outline(rimF,P.rim,1.6,.35)
 local gloss=new('Frame',o,{Name='KitGloss',Position=UDim2.fromOffset(4-pl,3-pt),Size=UDim2.new(1,pl+pr-8,.42,0),BackgroundColor3=P.white,ZIndex=z,Active=false})
 local gc=Instance.new('UICorner');gc.CornerRadius=corner(4);gc.Parent=gloss
 new('UIGradient',gloss,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.82),NumberSequenceKeypoint.new(1,1)})})
 return o
end
function V.gear(o)
 local self={tab='Vacuum',rows={},pending={}}
 local gui=new('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
 local dim=new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(12,4,36),BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 local holder=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.53),BackgroundTransparency=1,ZIndex=2})
 local pop=new('UIScale',holder)
 self.gui,self.holder=gui,holder
 local parts={}
 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  for _,st in ipairs(o.stations()) do if st and (st.Position-root.Position).Magnitude<20 then return true end end
  return false
 end
 -- Built per open/resize, at the right size.
 local function build()
  for _,c in ipairs(holder:GetChildren()) do if not c:IsA('UIScale') then c:Destroy() end end
  table.clear(self.rows)
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local W=math.floor(math.min(660,v.X-40));local H=math.floor(math.min(560,v.Y-80))
  local compact=W<540;self.compact=compact
  holder.Size=UDim2.fromOffset(W,H)
  -- The tray: a thick violet slab with a deep well inside.
  local tray=slab(holder,{size=Vector2.new(W,H),color=P.frame,radius=30,depth=10,z=2,gloss=.18,glossAlpha=.7,stroke=4})
  parts.tray=tray
  local well=new('Frame',tray.content,{Position=UDim2.fromOffset(12,compact and 70 or 82),Size=UDim2.new(1,-24,1,compact and -84 or -100),BackgroundColor3=P.well,ZIndex=6})
  round(well,20);outline(well,P.ink,3)
  new('UIGradient',well,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(200,200,200),P.white)})
  pattern(well,20,7)
  -- Inner shadow along the well's top edge.
  local lid=new('Frame',well,{Size=UDim2.new(1,0,0,14),BackgroundColor3=P.ink,ZIndex=7});round(lid,20)
  new('UIGradient',lid,{Rotation=90,Transparency=NumberSequence.new(.45,1)})
  local list=new('ScrollingFrame',well,{Position=UDim2.fromOffset(0,4),Size=UDim2.new(1,0,1,-8),BackgroundTransparency=1,ScrollBarThickness=6,
   ScrollBarImageColor3=P.rim,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=8,Selectable=false})
  new('UIListLayout',list,{Padding=UDim.new(0,compact and 10 or 14),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center})
  new('UIPadding',list,{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,14)})
  parts.list=list;parts.listWidth=W-24-20
  -- Title plaque: a gold slab, tilted, over the top-left corner.
  local pw,ph=compact and 176 or 228,compact and 48 or 58
  local plaque=slab(holder,{size=Vector2.new(pw,ph),pos=UDim2.fromOffset(-14,compact and -30 or -36),color=P.gold,radius=18,depth=7,z=30,stroke=4})
  plaque.root.Rotation=-4
  shout(plaque.content,'GEAR SHOP',compact and 26 or 32,40)
  parts.plaque=plaque
  -- Close: a fat red slab over the top-right corner.
  local cs=compact and 48 or 56
  local close=pressable(slab(holder,{size=Vector2.new(cs,cs),pos=UDim2.fromOffset(W-cs+14,-22),color=P.red,radius=16,depth=6,z=30,button=true,stroke=4}),function() self:close() end)
  shout(close.content,'X',compact and 26 or 32,40)
  -- Tabs.
  parts.tabs={}
  local tw,th=compact and 104 or 128,compact and 40 or 46
  for i,name in ipairs(Shops.GEAR_TABS) do
   local t=pressable(slab(tray.content,{size=Vector2.new(tw,th),pos=UDim2.fromOffset(16+(i-1)*(tw+10),compact and 16 or 22),color=P.tab[name],radius=14,depth=5,z=10,button=true}),
    function() if self.tab~=name then self:setTab(name,true) end end)
   t.label=shout(t.content,name:upper(),compact and 18 or 22,14)
   parts.tabs[name]=t
  end
  -- Money pill: a dark slab with a gold coin slab.
  local mw,mh=compact and 122 or 156,compact and 40 or 46
  local pill=slab(tray.content,{size=Vector2.new(mw,mh),pos=UDim2.new(1,-mw-16,0,compact and 16 or 22),color=Color3.fromRGB(48,24,122),radius=1,depth=4,z=10,gloss=.4,glossAlpha=.75})
  local coin=slab(pill.content,{size=Vector2.new(mh-8,mh-8),pos=UDim2.fromOffset(4,4),color=P.gold,radius=1,depth=3,z=14,shadow=false,stroke=2.5})
  shout(coin.content,'$',compact and 18 or 22,18)
  local wallet=new('Frame',pill.content,{Position=UDim2.fromOffset(mh+2,0),Size=UDim2.new(1,-mh-10,1,0),BackgroundTransparency=1,ZIndex=14})
  parts.wallet=shout(wallet,coins(shownMoney),compact and 21 or 26,16,P.gold,Enum.TextXAlignment.Left)
  parts.pill=pill
  -- Footer line under the well.
  if H>380 then
   local foot=new('TextLabel',tray.content,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-2),Size=UDim2.new(1,-40,0,18),BackgroundTransparency=1,
    Text='Gear is permanent. It stays through every rebirth.',TextSize=14,Font=BODY,TextColor3=Color3.fromRGB(232,224,255),ZIndex=12})
   well.Size=UDim2.new(1,-24,1,compact and -92 or -106)
  end
 end
 -- One row per gear item.
 local function buildRow(entry,order)
  local compact=self.compact
  local W=parts.listWidth;local H=compact and 92 or 108
  local wrap=new('Frame',parts.list,{Size=UDim2.fromOffset(W,H+12),BackgroundTransparency=1,LayoutOrder=order,ZIndex=9})
  local slide=new('Frame',wrap,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=9})
  local sc=new('UIScale',slide)
  local card=slab(slide,{size=Vector2.new(W,H),color=P.row,radius=20,depth=6,z=10,gloss=.42,glossAlpha=.35,rimAlpha=.2})
  card.side.BackgroundColor3=P.rowSide
  local color=Color3.fromRGB(table.unpack(entry.color))
  local T=compact and 62 or 76
  local tile=slab(card.content,{size=Vector2.new(T,T),pos=UDim2.fromOffset(12,(H-T)/2-3),color=color,radius=18,depth=5,z=14,shadow=false})
  local tileScale=new('UIScale',tile.root)
  glyph(tile.content,entry.icon,20)
  local bw=compact and 104 or 136;local bh=compact and 46 or 54
  local x=T+28
  local nameF=new('Frame',card.content,{Position=UDim2.fromOffset(x,compact and 6 or 8),Size=UDim2.new(1,-x-bw-24,0,compact and 28 or 32),BackgroundTransparency=1,ZIndex=16})
  shout(nameF,entry.title,compact and 22 or 26,16,P.white,Enum.TextXAlignment.Left)
  local blurbF=new('Frame',card.content,{Position=UDim2.fromOffset(x,compact and 34 or 42),Size=UDim2.new(1,-x-bw-24,0,20),BackgroundTransparency=1,ZIndex=16})
  local blurb=body(blurbF,entry.blurb,compact and 14 or 16,P.muted,16);blurb.TextTruncate=Enum.TextTruncate.AtEnd
  local pipRow=new('Frame',card.content,{Position=UDim2.fromOffset(x,compact and 60 or 70),Size=UDim2.new(1,-x-bw-24,0,22),BackgroundTransparency=1,ZIndex=16})
  local pips={}
  local pw=compact and 15 or 19
  for i=1,entry.max do
   local pip=new('Frame',pipRow,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset((i-1)*(pw+5)+pw/2,11),Size=UDim2.fromOffset(pw,compact and 13 or 15),BackgroundColor3=Color3.fromRGB(224,220,244),ZIndex=17})
   round(pip,6);outline(pip,P.edge,2.2)
   local shine=new('Frame',pip,{Position=UDim2.fromOffset(3,2),Size=UDim2.new(1,-6,.35,0),BackgroundColor3=P.white,BackgroundTransparency=.45,ZIndex=18});round(shine,3)
   pips[i]=pip
  end
  local statX=entry.max*(pw+5)+8
  local stat=new('TextLabel',pipRow,{BackgroundTransparency=1,Position=UDim2.fromOffset(statX,0),Size=UDim2.new(1,-statX,1,0),Text='',RichText=true,
   TextSize=compact and 14 or 17,Font=BODY,TextColor3=P.ink,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=17,TextTruncate=Enum.TextTruncate.AtEnd})
  local row={entry=entry,root=wrap,slide=slide,scale=sc,card=card,tile=tile,tileScale=tileScale,pips=pips,stat=stat,level=-1}
  row.button=pressable(slab(card.content,{size=Vector2.new(bw,bh),pos=UDim2.new(1,-bw-14,0,(H-bh)/2-4),color=P.buy,radius=16,depth=6,z=20,button=true}),function(b)
   local p=o.profile();if not p then return end
   local level=Shops.gearLevel(p,entry.id)
   if level>=entry.max or self.pending[entry.id] then return end
   local price=Shops.gearPrice(entry,level)
   if not near() then o.notify('Walk back to a shop stand');shake(b.root);return end
   if balance()<price then
    shake(b.root);shake(parts.pill.root);if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
    o.notify('Need '..money(price-balance())..' more');return
   end
   if o.send(entry.id,level) then self.pending[entry.id]=os.clock();row.price.set('...') end
  end)
  row.price=shout(row.button.content,'',compact and 22 or 27,26)
  -- A shine band that sweeps across affordable buttons.
  local band=new('Frame',row.button.face,{Position=UDim2.fromScale(-.5,0),Size=UDim2.new(.28,0,1,0),BackgroundColor3=P.white,BackgroundTransparency=.55,ZIndex=24})
  new('UIGradient',band,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.2),NumberSequenceKeypoint.new(1,1)})})
  row.band=band
  row.button.face.ClipsDescendants=true
  return row
 end
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id);local color=Color3.fromRGB(table.unpack(e.color))
  for i,pip in ipairs(row.pips) do pip.BackgroundColor3=i<=level and color or Color3.fromRGB(224,220,244) end
  local now=e.value(level)
  if level>=e.max then
   row.stat.Text=string.format('%s <b>%g%s</b>  <font color="#C08A10"><b>MAX</b></font>',e.stat,now,e.unit)
   row.button.paint(P.max);row.price.set('MAX');row.band.Visible=false;row.affordable=false
  else
   row.stat.Text=string.format('%s %g%s <font color="#25A845"><b>→ %g%s</b></font>',e.stat,now,e.unit,e.value(level+1),e.unit)
   local price=Shops.gearPrice(e,level)
   local afford=balance()>=price
   row.button.paint(afford and P.buy or P.poor)
   if not self.pending[e.id] then row.price.set(money(price)) end
   row.band.Visible=afford;row.affordable=afford
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,level) end
  row.level=level
 end
 function self:celebrate(row,level)
  local pip=row.pips[level]
  if pip then local s=new('UIScale',pip,{Scale=0});tween(s,.35,{Scale=1},Enum.EasingStyle.Back);task.delay(.4,function() s:Destroy() end) end
  row.tileScale.Scale=1.3;tween(row.tileScale,.45,{Scale=1},Enum.EasingStyle.Back)
  local flash=new('Frame',row.card.face,{Size=UDim2.fromScale(1,1),BackgroundColor3=P.white,BackgroundTransparency=.05,ZIndex=40});round(flash,20)
  tween(flash,.5,{BackgroundTransparency=1}).Completed:Connect(function() flash:Destroy() end)
  local color=Color3.fromRGB(table.unpack(row.entry.color))
  local origin=row.button.root.AbsolutePosition+row.button.root.AbsoluteSize/2-gui.AbsolutePosition
  for i=1,16 do
   local bit=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y),Size=UDim2.fromOffset(12,12),
    BackgroundColor3=({color,P.gold,P.white,P.buy})[i%4+1],Rotation=math.random(0,90),ZIndex=60});round(bit,3);outline(bit,P.edge,2)
   local a=math.rad(math.random(195,345));local d=math.random(70,150)
   tween(bit,.6,{Position=UDim2.fromOffset(origin.X+math.cos(a)*d,origin.Y+math.sin(a)*d),Rotation=bit.Rotation+200,Size=UDim2.fromOffset(4,4)},
    Enum.EasingStyle.Quint).Completed:Connect(function() bit:Destroy() end)
  end
  local plus=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y-6),Size=UDim2.fromOffset(200,44),BackgroundTransparency=1,ZIndex=61})
  local ps=new('UIScale',plus,{Scale=.4})
  shout(plus,'LEVEL '..level..'!',30,62,P.gold)
  tween(ps,.3,{Scale=1},Enum.EasingStyle.Back)
  tween(plus,.8,{Position=UDim2.fromOffset(origin.X,origin.Y-74)},Enum.EasingStyle.Quint)
  task.delay(.55,function() tween(ps,.2,{Scale=0},Enum.EasingStyle.Back,Enum.EasingDirection.In) end)
  task.delay(.85,function() plus:Destroy() end)
  if o.audio then o.audio:play('sale_gem',nil,{level=.6});task.delay(.12,function() o.audio:play('sale_credit',nil,{level=.6}) end) end
 end
 function self:setTab(name,animate)
  self.tab=name
  for key,t in pairs(parts.tabs) do
   local on=key==name
   t.paint(on and P.tab[key] or darker(P.tab[key]:Lerp(P.deep,.5),.1))
   tween(t.scale,.16,{Scale=on and 1.06 or .94},Enum.EasingStyle.Back)
   t.label.front.TextColor3=on and P.white or Color3.fromRGB(214,206,250)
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
     row.slide.Position=UDim2.fromOffset(70,0);row.scale.Scale=.86
     task.delay((i-1)*.06,function()
      if row.slide.Parent then tween(row.slide,.34,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Back);tween(row.scale,.34,{Scale=1},Enum.EasingStyle.Back) end
     end)
    end
   end
  end
  parts.list.CanvasPosition=Vector2.zero
  if o.audio and animate then o.audio:play('click') end
 end
 function self:update(p)
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  if not p or not parts.list then return end
  for _,row in ipairs(self.rows) do
   if self.pending[row.entry.id] and Shops.gearLevel(p,row.entry.id)~=row.level then self.pending[row.entry.id]=nil end
   self:paintRow(row,p,true)
  end
  local target=Shops.balance(p,'Quartz')
  if target~=shownMoney then
   local from=shownMoney;shownMoney=target
   if gui.Enabled then
    local s=parts.pill.root:FindFirstChildOfClass('UIScale') or new('UIScale',parts.pill.root)
    s.Scale=1.14;tween(s,.3,{Scale=1},Enum.EasingStyle.Back)
    local value=Instance.new('NumberValue');value.Value=from
    value.Changed:Connect(function(v) parts.wallet.set(coins(v)) end)
    tween(value,.45,{Value=target}).Completed:Connect(function() parts.wallet.set(coins(target));value:Destroy() end)
   else parts.wallet.set(coins(target)) end
  end
 end
 function self:isOpen() return gui.Enabled end
 function self:open(tab)
  local p=o.profile();if not p then return end
  local was=gui.Enabled
  gui.Enabled=true;shownMoney=Shops.balance(p,'Quartz')
  if not was or not parts.list then build() end
  parts.wallet.set(coins(shownMoney))
  self:setTab(tab or self.tab,not was)
  if not was then
   dim.BackgroundTransparency=1;tween(dim,.2,{BackgroundTransparency=.45})
   pop.Scale=.5;tween(pop,.36,{Scale=1},Enum.EasingStyle.Back)
   parts.plaque.root.Rotation=-16;tween(parts.plaque.root,.6,{Rotation=-4},Enum.EasingStyle.Elastic)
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
 -- Only a click outside the panel closes it.
 dim.Activated:Connect(function()
  local m=UIS:GetMouseLocation()-GS:GetGuiInset()
  local a,z=holder.AbsolutePosition,holder.AbsoluteSize
  if m.X>=a.X-20 and m.X<=a.X+z.X+20 and m.Y>=a.Y-44 and m.Y<=a.Y+z.Y+20 then return end
  self:close()
 end)
 UIS.InputBegan:Connect(function(input)
  if gui.Enabled and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then self:close() end
 end)
 local lastSize=Vector2.zero
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
  if gui.Enabled and (gui.AbsoluteSize-lastSize).Magnitude>40 then lastSize=gui.AbsoluteSize;build();self:setTab(self.tab,false) end
 end)
 -- Idle life: the shine sweeps, the coin and icons bob; walking away closes.
 local t0=os.clock()
 RS.Heartbeat:Connect(function()
  if not gui.Enabled then return end
  local t=os.clock()-t0
  local sweep=(t*.6)%1.8
  for i,row in ipairs(self.rows) do
   if row.affordable then row.band.Position=UDim2.fromScale(-.5+sweep*1.1,0) end
   row.tile.root.Rotation=math.sin(t*2+i)*3
   if self.pending[row.entry.id] and os.clock()-self.pending[row.entry.id]>4 then self.pending[row.entry.id]=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end
  end
  if not self.closing and not near() then self:close() end
 end)
 return self
end
return V
