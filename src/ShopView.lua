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
  s.shadow=new('Frame',root,{Position=UDim2.fromOffset(0,d+5),Size=UDim2.fromOffset(w,h),BackgroundColor3=P.ink,BackgroundTransparency=.78,ZIndex=z});round(s.shadow,r)
 end
 s.side=new('Frame',root,{Position=UDim2.fromOffset(0,d),Size=UDim2.fromOffset(w,h),BackgroundColor3=darker(o.color,.38),ZIndex=z});round(s.side,r)
 local edge=o.outline or darker(o.color,.62)
 outline(s.side,edge,o.stroke or 2.5)
 local class=o.button and 'TextButton' or 'Frame'
 s.face=new(class,root,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(w,h),BackgroundColor3=P.white,ZIndex=z+1})
 if o.button then s.face.Text='';s.face.AutoButtonColor=false;s.face.Selectable=true end
 round(s.face,r);s.faceStroke=outline(s.face,edge,o.stroke or 2.5)
 s.grad=new('UIGradient',s.face,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,lighter(o.color,.14)),ColorSequenceKeypoint.new(1,darker(o.color,.06))})})
 -- The light catching the top edge: one thin line inside the outline.
 s.rim=new('Frame',s.face,{Position=UDim2.new(0,math.max(6,math.min(r,14)),0,3),Size=UDim2.new(1,-2*math.max(6,math.min(r,14)),0,2),BackgroundColor3=P.white,
  BackgroundTransparency=o.rimAlpha or .45,ZIndex=z+2});round(s.rim,1)
 if (o.gloss or 0)>0 then
  s.gloss=new('Frame',s.face,{Position=UDim2.fromOffset(5,4),Size=UDim2.new(1,-10,o.gloss or .46,-4),BackgroundColor3=P.white,ZIndex=z+2})
  round(s.gloss,inner(r,4))
  new('UIGradient',s.gloss,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,o.glossAlpha or .55),NumberSequenceKeypoint.new(1,1)})})
 end
 s.content=new('Frame',s.face,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=z+3})
 function s.paint(color)
  s.color=color;s.side.BackgroundColor3=darker(color,.38)
  s.grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,lighter(color,.14)),ColorSequenceKeypoint.new(1,darker(color,.06))})
  if not o.outline then local e=darker(color,.62);s.faceStroke.Color=e;s.side:FindFirstChildOfClass('UIStroke').Color=e end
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
  new('UIStroke',t,{Color=P.ink,Thickness=math.max(1.5,size/13),ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round})
  return t
 end
 local back=one(drop or math.max(2,math.floor(size/12)),P.ink,z)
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

 -- The item models (owner, Nov 25: "these are viewport images; they let the
 -- models speak, and rely on barely any text"). Built from the game's own
 -- shapes: the rock vacuum (DigVacuum's funnel), your drone, the crystal.
 local function piece(model,name,size,cf,color,shape,material)
  local q=Instance.new('Part');q.Name=name;q.Size=size;q.CFrame=cf;q.Color=color;q.Anchored=true;q.CanCollide=false
  q.Material=material or Enum.Material.SmoothPlastic;if shape then q.Shape=shape end;q.TopSurface=Enum.SurfaceType.Smooth;q.BottomSurface=Enum.SurfaceType.Smooth
  q.Parent=model;return q
 end
 local CYL=Enum.PartType.Cylinder
 local VBODY,VTRIM,VMOUTH=Color3.fromRGB(58,66,92),Color3.fromRGB(255,214,120),Color3.fromRGB(120,226,214)
 local function vacuum(model,stretch,widen)
  local spec={{-1.15,1,.78,VBODY},{-.5,.3,.46,VTRIM},{-.22,.28,.66,VMOUTH},{.04,.26,.94,VMOUTH},{.28,.24,1.24,VMOUTH},{.5,.22,1.56,VMOUTH},{.7,.18,1.9,VMOUTH},{.86,.12,2.1,VTRIM}}
  for i,s in ipairs(spec) do
   local x=s[1]+(i>=3 and stretch or 0);local d=i>=3 and s[3]*(1+widen*math.min(i-2,5)/10) or s[3]
   piece(model,'F'..i,Vector3.new(s[2],d,d),CFrame.new(x,0,0)*CFrame.Angles(0,0,0),s[4],CYL,i>=3 and i<8 and Enum.Material.Metal or nil)
  end
  if stretch>0 then piece(model,'Hose',Vector3.new(stretch+.3,.4,.4),CFrame.new(-.5+stretch/2+.15,0,0),VTRIM,CYL) end
  piece(model,'Glow',Vector3.new(.5,.84,.84),CFrame.new(-1.15,0,0),VMOUTH,CYL,Enum.Material.Neon)
  piece(model,'Handle',Vector3.new(.9,.22,.22),CFrame.new(-1.2,.55,0),VBODY)
 end
 local function crystal(model,cf,scale)
  local src=workspace:FindFirstChild('Crystal');local mesh=src and src:FindFirstChild('Mesh')
  if mesh and mesh:IsA('BasePart') then
   local c=mesh:Clone();c.Anchored=true
   local k=scale/math.max(c.Size.X,c.Size.Y,c.Size.Z)
   pcall(function() c.Size=c.Size*k end)
   c.CFrame=cf;c.Color=Color3.fromRGB(232,70,96);c.Parent=model;return c
  end
  local c=piece(model,'Gem',Vector3.new(.9,1.6,.9)*scale/1.6,cf*CFrame.Angles(0,math.rad(45),0),Color3.fromRGB(232,70,96),nil,Enum.Material.Glass);return c
 end
 local function drone(model)
  -- The crew's cube drone (blue hull, dark visor, glowing belly) with a drill.
  local blue=Color3.fromRGB(46,128,236)
  piece(model,'Hull',Vector3.new(1.9,1.5,1.9),CFrame.new(0,.7,0),blue)
  piece(model,'Top',Vector3.new(1.5,.25,1.5),CFrame.new(0,1.55,0),blue:Lerp(Color3.new(1,1,1),.25))
  piece(model,'Visor',Vector3.new(1.4,.42,.12),CFrame.new(0,.85,-.97),Color3.fromRGB(18,20,32))
  piece(model,'Eye',Vector3.new(.9,.12,.05),CFrame.new(0,.86,-1.04),Color3.fromRGB(120,230,255),nil,Enum.Material.Neon)
  piece(model,'Belly',Vector3.new(1.2,.12,1.2),CFrame.new(0,-.08,0),Color3.fromRGB(120,230,255),nil,Enum.Material.Neon)
  for i,x in ipairs({-1.15,1.15}) do piece(model,'Rotor'..i,Vector3.new(.14,1,1),CFrame.new(x,1.1,0)*CFrame.Angles(0,0,0),Color3.fromRGB(30,34,52),CYL) end
  for i=1,4 do piece(model,'Bit'..i,Vector3.new(.32,.95-.2*i,.95-.2*i),CFrame.new(0,-.3-.3*i,0)*CFrame.Angles(0,0,math.rad(90)),Color3.fromRGB(210,214,228),CYL,Enum.Material.Metal) end
 end
 local function backpack(model)
  local purple=Color3.fromRGB(150,110,255)
  piece(model,'Bag',Vector3.new(1.7,2,1.1),CFrame.new(0,0,0),purple)
  piece(model,'Pocket',Vector3.new(1.2,.8,.3),CFrame.new(0,-.45,-.65),purple:Lerp(Color3.new(1,1,1),.2))
  piece(model,'Flap',Vector3.new(1.75,.35,1.15),CFrame.new(0,1,0),purple:Lerp(Color3.new(0,0,0),.25))
  piece(model,'Buckle',Vector3.new(.3,.3,.1),CFrame.new(0,.75,-.6),Color3.fromRGB(255,206,58),nil,Enum.Material.Metal)
  for i,x in ipairs({-.5,.5}) do piece(model,'Strap'..i,Vector3.new(.22,1.9,.12),CFrame.new(x,0,.6),Color3.fromRGB(70,50,140)) end
  local rocks={Color3.fromRGB(196,140,96),Color3.fromRGB(232,206,150),Color3.fromRGB(122,104,128),Color3.fromRGB(196,140,96)}
  for i,c in ipairs(rocks) do piece(model,'Rock'..i,Vector3.new(.55,.45,.5),CFrame.new(-.45+i*.25,1.35+(i%2)*.18,(i%2)*.2-.1)*CFrame.Angles(i,i*2,i*.5),c) end
  crystal(model,CFrame.new(.35,1.55,0)*CFrame.Angles(0,0,math.rad(-15)),.9)
 end
 local MODELS={
  suction=function(m)
   vacuum(m,.3,.2)
   for i=1,3 do
    local ring=piece(m,'Swirl'..i,Vector3.new(.08,1.4+i*.45,1.4+i*.45),CFrame.new(1.4+i*.45,0,0),Color3.fromRGB(255,120,160),CYL,Enum.Material.Neon)
    ring.Transparency=.15+i*.18
   end
  end,
  backpack=backpack,
  rotors=function(m)
   drone(m)
   for i,x in ipairs({-1.3,1.3}) do
    for k=0,1 do piece(m,'Blade'..i..k,Vector3.new(1.9,.06,.28),CFrame.new(x,1.62,0)*CFrame.Angles(0,math.rad(k*90+20),0),Color3.fromRGB(230,236,250)) end
    piece(m,'Hub'..i,Vector3.new(.3,.25,.3),CFrame.new(x,1.55,0),Color3.fromRGB(30,34,52))
   end
  end,
  reach=function(m) vacuum(m,1.2,0) end,
  mouth=function(m) vacuum(m,0,.9) end,
  rope=function(m)
   crystal(m,CFrame.new(0,0,0),2.6)
   for i=1,18 do local a=i/18*math.pi*2
    piece(m,'Rope'..i,Vector3.new(.5,.16,.16),CFrame.new(math.cos(a)*.75,.35,math.sin(a)*.75)*CFrame.Angles(0,-a+math.pi/2,0),Color3.fromRGB(214,190,140),CYL)
   end
   for i=1,3 do piece(m,'Tail'..i,Vector3.new(.4,.15,.15),CFrame.new(.75+i*.3,.35+i*.1,0)*CFrame.Angles(0,0,math.rad(18)),Color3.fromRGB(214,190,140),CYL) end
  end,
  drill=drone,
  plot=function(m)
   local layers={Color3.fromRGB(232,206,150),Color3.fromRGB(196,140,96),Color3.fromRGB(122,104,128)}
   for i,c in ipairs(layers) do piece(m,'Layer'..i,Vector3.new(2.6,.55,2.6),CFrame.new(0,.6-(i-1)*.58,0),c) end
   piece(m,'Pit',Vector3.new(1.1,.3,1.1),CFrame.new(-.45,.75,-.45),Color3.fromRGB(150,108,80))
   piece(m,'Pole',Vector3.new(.1,1.5,.1),CFrame.new(.7,1.6,.7),Color3.fromRGB(240,240,250))
   piece(m,'Flag',Vector3.new(.06,.5,.7),CFrame.new(.7,2.05,.38),Color3.fromRGB(255,96,120))
   crystal(m,CFrame.new(-.45,1.15,-.45),.8)
  end,
  appraise=function(m)
   for i=0,4 do piece(m,'Coin'..i,Vector3.new(.22,1.3,1.3),CFrame.new(.55,-.6+i*.24,0)*CFrame.Angles(0,0,math.rad(90))*CFrame.Angles(math.rad(i*7),0,0),Color3.fromRGB(255,200,60),CYL,Enum.Material.Metal) end
   piece(m,'Coin5',Vector3.new(.22,1.3,1.3),CFrame.new(-.75,-.3,.4)*CFrame.Angles(math.rad(70),0,math.rad(20)),Color3.fromRGB(255,200,60),CYL,Enum.Material.Metal)
   crystal(m,CFrame.new(-.75,.1,-.6)*CFrame.Angles(0,0,math.rad(-12)),1.9)
  end,
 }
 local function viewport(parent,entry,z)
  local vf=new('ViewportFrame',parent,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=z,Ambient=Color3.fromRGB(120,120,140),
   LightColor=Color3.fromRGB(255,250,236),LightDirection=Vector3.new(-.5,-1,-.8)})
  local world=new('WorldModel',vf)
  local model=Instance.new('Model');model.Name=entry.id
  pcall(MODELS[entry.icon] or MODELS.appraise,model)
  model.Parent=world
  local cf,size=model:GetBoundingBox()
  local pivot=new('Part',model,{Name='Pivot',Size=Vector3.one*.1,Transparency=1,Anchored=true,CFrame=CFrame.new(cf.Position)})
  model.PrimaryPart=pivot
  local cam=new('Camera',vf,{FieldOfView=26})
  local dist=math.max(size.X,size.Y,size.Z)*1.75+.6
  cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(0,dist*.32,dist),cf.Position)
  vf.CurrentCamera=cam
  return {frame=vf,model=model,base=model:GetPivot()}
 end
 -- Built per open/resize, at the right size (one stage, replaced whole).
 -- (Turning the screen on resizes it, which fired a second build in the
 -- middle of the first; the first then finished on a stage already thrown
 -- away and the cards went nowhere. Builds never nest now.)
 local building=false
 local lastSize=Vector2.zero
 local function build()
  if building then return end
  building=true
  if parts.stage then parts.stage:Destroy() end
  table.clear(self.rows)
  local stage=new('Frame',holder,{Name='Stage',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2});parts.stage=stage
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  local W=math.floor(math.min(780,v.X-40))
  local compact=W<600;self.compact=compact
  local pad=compact and 16 or 26;local gap=compact and 12 or 20
  local header=compact and 58 or 74;local footer=compact and 40 or 52
  -- Three cards and a sliver of the next, so it reads as a row to scroll.
  local cw=math.floor((W-pad*2-gap*2)/3.25)
  local ch=math.floor(math.min(cw*1.36,v.Y-80-header-footer-pad))
  local H=header+ch+footer+pad
  holder.Size=UDim2.fromOffset(W,H)
  parts.cw,parts.ch,parts.pad,parts.gap,parts.header=cw,ch,pad,gap,header
  -- The panel: quiet, dark, one light line on top.
  local panel=slab(stage,{size=Vector2.new(W,H),color=Color3.fromRGB(34,34,52),radius=28,depth=6,z=2,stroke=3,outline=Color3.fromRGB(8,8,16),rimAlpha=.75})
  parts.panel=panel
  -- Title: pixel letters, silver, spaced.
  local titleF=new('Frame',panel.content,{Position=UDim2.fromOffset(pad,0),Size=UDim2.new(1,-pad*2,0,header),BackgroundTransparency=1,ZIndex=10})
  local title=new('TextLabel',titleF,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',Font=Enum.Font.Arcade,TextSize=compact and 26 or 34,
   TextColor3=P.white,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=11})
  new('UIGradient',title,{Rotation=90,Color=ColorSequence.new(P.white,Color3.fromRGB(170,176,200))})
  new('UIStroke',title,{Color=Color3.fromRGB(8,8,16),Thickness=3})
  parts.plaque={root=titleF};parts.title=title
  -- Money, top left; close, top right.
  local mh=compact and 34 or 40
  local pill=slab(panel.content,{size=Vector2.new(compact and 104 or 132,mh),pos=UDim2.fromOffset(pad,(header-mh)/2),color=Color3.fromRGB(20,20,32),radius=1,depth=3,z=12,stroke=2,outline=Color3.fromRGB(8,8,16),shadow=false,rimAlpha=.85})
  local coin=slab(pill.content,{size=Vector2.new(mh-10,mh-10),pos=UDim2.fromOffset(5,5),color=P.gold,radius=1,depth=2,z=16,shadow=false,stroke=2})
  shout(coin.content,'$',compact and 15 or 18,20)
  local wallet=new('Frame',pill.content,{Position=UDim2.fromOffset(mh,0),Size=UDim2.new(1,-mh-8,1,0),BackgroundTransparency=1,ZIndex=16})
  parts.wallet=shout(wallet,coins(shownMoney),compact and 18 or 22,18,P.gold,Enum.TextXAlignment.Left)
  parts.pill=pill
  local cs=mh
  local close=pressable(slab(panel.content,{size=Vector2.new(cs,cs),pos=UDim2.new(1,-pad-cs,0,(header-cs)/2),color=Color3.fromRGB(236,64,82),radius=12,depth=4,z=12,button=true}),function() self:close() end)
  shout(close.content,'X',compact and 18 or 22,20)
  -- The cards' shelf.
  -- (Owner, Nov 25: "the crew shop etc should be scrollable".) Cards in a
  -- row that scrolls sideways; room above and below for the glow.
  local shelf=new('ScrollingFrame',panel.content,{Position=UDim2.fromOffset(0,header-14),Size=UDim2.new(1,0,0,ch+28),BackgroundTransparency=1,ZIndex=8,
   ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=compact and 4 or 6,ScrollBarImageColor3=Color3.fromRGB(120,120,160),
   CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,VerticalScrollBarInset=Enum.ScrollBarInset.None,ElasticBehavior=Enum.ElasticBehavior.Always,Selectable=false})
  new('UIListLayout',shelf,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center})
  new('UIPadding',shelf,{PaddingLeft=UDim.new(0,pad),PaddingRight=UDim.new(0,pad)})
  parts.list=shelf
  -- One quiet line: what the card under your pointer does.
  local infoF=new('Frame',panel.content,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-10),Size=UDim2.new(1,-pad*2,0,footer-14),BackgroundTransparency=1,ZIndex=12})
  parts.info=new('TextLabel',infoF,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',RichText=true,Font=BODY,TextSize=compact and 15 or 18,
   TextColor3=Color3.fromRGB(200,200,222),ZIndex=12})
  parts.tabs={}
  lastSize=gui.AbsoluteSize
  building=false
 end
 -- One tall card per gear item (owner, Nov 25: compare the Catch a Brainrot
 -- egg cards): the model fills it, a bright rim and colour bloom around it,
 -- dark edges falling to a lit middle, a spiky aura, and only a price.
 local function info(row)
  local e=row.entry;local p=o.profile();local level=p and Shops.gearLevel(p,e.id) or 0
  local stat=level>=e.max and string.format('%s %g%s · max',e.stat,e.value(level),e.unit)
   or string.format('%s %g%s <font color="#7CF08A">→ %g%s</font>',e.stat,e.value(level),e.unit,e.value(level+1),e.unit)
  parts.info.Text=string.format('<b>%s</b>   %s',e.title,stat)
 end
 local function buildCard(entry,index)
  local cw,ch=parts.cw,parts.ch
  local color=Color3.fromRGB(table.unpack(entry.color))
  local wrap=new('Frame',parts.list,{Size=UDim2.fromOffset(cw,ch),BackgroundTransparency=1,LayoutOrder=index,ZIndex=9})
  local slide=new('Frame',wrap,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=9})
  local sc=new('UIScale',slide)
  local r=20
  -- Bloom: the card's colour bleeding out in three soft steps.
  for _,spec in ipairs({{22,.9},{12,.8},{5,.6}}) do
   local h=new('Frame',slide,{Position=UDim2.fromOffset(-spec[1]/2,-spec[1]/2),Size=UDim2.new(1,spec[1],1,spec[1]),BackgroundColor3=lighter(color,.15),BackgroundTransparency=spec[2],ZIndex=9})
   round(h,r+spec[1]/2)
  end
  local card=new('TextButton',slide,{Size=UDim2.fromScale(1,1),BackgroundColor3=darker(color,.5),Text='',AutoButtonColor=false,ZIndex=10,Selectable=true})
  round(card,r);outline(card,darker(color,.82),3)
  local inside=new('CanvasGroup',card,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=11});round(inside,r)
  -- A lit middle on dark edges.
  for k,f in ipairs({{1.5,.55},{1.1,.4},{.75,.3},{.45,.2}}) do
   local glow=new('Frame',inside,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.4),Size=UDim2.fromOffset(cw*f[1],cw*f[1]),BackgroundColor3=lighter(color,.08*k),BackgroundTransparency=f[2]+.15,ZIndex=11})
   round(glow,1)
  end
  -- The spiky aura: thin rays, bright at the middle, turning.
  local spin=new('Frame',inside,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.4),Size=UDim2.fromOffset(cw*1.9,cw*1.9),BackgroundTransparency=1,ZIndex=12})
  for i=0,17 do
   local ray=new('Frame',spin,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(0,i%2==0 and cw*.07 or cw*.035,1,0),Rotation=i*10,BackgroundColor3=lighter(color,.6),BackgroundTransparency=.55,ZIndex=12})
   new('UIGradient',ray,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.42,.35),NumberSequenceKeypoint.new(.5,1),NumberSequenceKeypoint.new(.58,.35),NumberSequenceKeypoint.new(1,1)})})
  end
  -- Dark band along the inside edge (vignette), darker still at the bottom for the price.
  local vig=new('Frame',inside,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=13});round(vig,r)
  outline(vig,darker(color,.7),math.floor(cw*.09),.35)
  local foot=new('Frame',inside,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,.32,0),BackgroundColor3=darker(color,.8),ZIndex=13})
  new('UIGradient',foot,{Rotation=90,Transparency=NumberSequence.new(1,.25)})
  -- Sparkles: little four-point stars.
  local sparks={}
  for i=1,5 do
   local st=new('Frame',inside,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(({.16,.84,.22,.8,.5})[i],({.18,.24,.6,.56,.1})[i]),Size=UDim2.fromOffset(14,14),BackgroundTransparency=1,ZIndex=16})
   for k=0,1 do local bar=new('Frame',st,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(k==0 and 1 or .22,k==0 and .22 or 1),BackgroundColor3=P.white,ZIndex=16});round(bar,1) end
   sparks[i]=st
  end
  -- The bright rim and the light catching its top edge.
  local rimF=new('Frame',card,{Position=UDim2.fromOffset(2,2),Size=UDim2.new(1,-4,1,-4),BackgroundTransparency=1,ZIndex=18});round(rimF,r-2)
  local rimStroke=outline(rimF,lighter(color,.55),3.5,0)
  local line=new('Frame',card,{Position=UDim2.new(0,18,0,6),Size=UDim2.new(1,-36,0,2),BackgroundColor3=P.white,BackgroundTransparency=.25,ZIndex=19});round(line,1)
  -- The model, big.
  local vfHolder=new('Frame',card,{Position=UDim2.fromOffset(2,ch*.03),Size=UDim2.new(1,-4,0,ch*.72),BackgroundTransparency=1,ZIndex=15})
  local vp=viewport(vfHolder,entry,15)
  -- Tiny level tag, top right.
  local tagF=new('Frame',card,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,8),Size=UDim2.fromOffset(60,20),BackgroundTransparency=1,ZIndex=20})
  local tag=new('TextLabel',tagF,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',Font=Enum.Font.Arcade,TextSize=16,TextColor3=P.white,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=20})
  new('UIStroke',tag,{Color=darker(color,.8),Thickness=2})
  -- The price: a coin and pixel numbers.
  local priceF=new('Frame',card,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-10),Size=UDim2.new(1,-16,0,ch*.15),BackgroundTransparency=1,ZIndex=20})
  new('UIListLayout',priceF,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
  local ps=math.floor(ch*.11)
  local coin=new('Frame',priceF,{Size=UDim2.fromOffset(ps,ps),BackgroundColor3=P.gold,LayoutOrder=1,ZIndex=20});round(coin,1);outline(coin,Color3.fromRGB(110,70,6),2.5)
  local cm=new('TextLabel',coin,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='$',Font=TITLE,TextSize=ps*.7,TextColor3=Color3.fromRGB(150,96,10),ZIndex=21})
  local price=new('TextLabel',priceF,{BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,ps+4),Text='',Font=Enum.Font.Arcade,TextSize=math.floor(ps*1.15),
   TextColor3=P.white,LayoutOrder=2,ZIndex=20})
  new('UIStroke',price,{Color=Color3.fromRGB(10,8,20),Thickness=3})
  local dim=new('Frame',card,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,ZIndex=17});round(dim,r)
  local row={entry=entry,root=wrap,slide=slide,scale=sc,card=card,level=-1,vp=vp,spin=spin,sparks=sparks,color=color,tag=tag,price=price,coin=coin,dim=dim,rim=rimStroke}
  row.tile={root=vfHolder};row.tileScale=new('UIScale',vfHolder)
  row.button={root=wrap,face=card}
  local function focus(on)
   tween(sc,.14,{Scale=on and 1.05 or 1},Enum.EasingStyle.Back)
   rimStroke.Color=on and P.white or lighter(color,.55)
   if on then info(row) end
  end
  card.MouseEnter:Connect(function() focus(true) end);card.MouseLeave:Connect(function() focus(false) end)
  card.SelectionGained:Connect(function() focus(true) end);card.SelectionLost:Connect(function() focus(false) end)
  card.MouseButton1Down:Connect(function() tween(sc,.06,{Scale=.96}) end)
  card.Activated:Connect(function()
   tween(sc,.16,{Scale=1.05},Enum.EasingStyle.Back);info(row)
   local p=o.profile();if not p then return end
   local level=Shops.gearLevel(p,entry.id)
   if level>=entry.max or self.pending[entry.id] then return end
   local cost=Shops.gearPrice(entry,level)
   if not near() then o.notify('Walk back to the shop');shake(wrap);return end
   if balance()<cost then
    shake(wrap);shake(parts.pill.root);if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
    o.notify('Need '..money(cost-balance())..' more');return
   end
   if o.send(entry.id,level) then self.pending[entry.id]=os.clock();price.Text='...' end
  end)
  return row
 end
 function self:paintRow(row,p,celebrate)
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  if level>=e.max then
   row.tag.Text='MAX';row.price.Text='MAX';row.price.TextColor3=P.gold;row.coin.Visible=false;row.dim.BackgroundTransparency=1;row.affordable=false
  else
   row.tag.Text=level>0 and ('LV'..level) or ''
   local cost=Shops.gearPrice(e,level)
   local afford=balance()>=cost
   row.coin.Visible=true
   if not self.pending[e.id] then row.price.Text=coins(cost) end
   row.price.TextColor3=afford and P.white or Color3.fromRGB(255,150,160)
   row.dim.BackgroundTransparency=afford and 1 or .62
   row.affordable=afford
  end
  if celebrate and row.level>=0 and level>row.level then self:celebrate(row,level);info(row) end
  row.level=level
 end
 function self:celebrate(row,level)
  row.tileScale.Scale=1.3;tween(row.tileScale,.5,{Scale=1},Enum.EasingStyle.Back)
  row.spinBoost=os.clock()
  local flash=new('Frame',row.card,{Size=UDim2.fromScale(1,1),BackgroundColor3=P.white,BackgroundTransparency=.1,ZIndex=40});round(flash,20)
  tween(flash,.5,{BackgroundTransparency=1}).Completed:Connect(function() flash:Destroy() end)
  local origin=row.card.AbsolutePosition+row.card.AbsoluteSize*Vector2.new(.5,.4)-gui.AbsolutePosition
  for i=1,18 do
   local bit=new('Frame',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y),Size=UDim2.fromOffset(10,10),
    BackgroundColor3=({row.color,P.gold,P.white})[i%3+1],Rotation=45,ZIndex=60});round(bit,2)
   local a=math.rad(i/18*360);local d=math.random(80,150)
   tween(bit,.6,{Position=UDim2.fromOffset(origin.X+math.cos(a)*d,origin.Y+math.sin(a)*d),Size=UDim2.fromOffset(3,3),BackgroundTransparency=.3},
    Enum.EasingStyle.Quint).Completed:Connect(function() bit:Destroy() end)
  end
  local plus=new('TextLabel',gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(origin.X,origin.Y),Size=UDim2.fromOffset(220,44),BackgroundTransparency=1,
   Text='LEVEL '..level,Font=Enum.Font.Arcade,TextSize=30,TextColor3=P.gold,ZIndex=61})
  new('UIStroke',plus,{Color=Color3.fromRGB(10,8,20),Thickness=3})
  local ps=new('UIScale',plus,{Scale=.4})
  tween(ps,.3,{Scale=1},Enum.EasingStyle.Back)
  tween(plus,.8,{Position=UDim2.fromOffset(origin.X,origin.Y-80)},Enum.EasingStyle.Quint)
  task.delay(.55,function() tween(ps,.2,{Scale=0},Enum.EasingStyle.Back,Enum.EasingDirection.In) end)
  task.delay(.85,function() plus:Destroy() end)
  if o.audio then o.audio:play('sale_gem',nil,{level=.6});task.delay(.12,function() o.audio:play('sale_credit',nil,{level=.6}) end) end
 end
 function self:setTab(name,animate)
  self.tab=name
  -- Two shops, one per stand (owner, Nov 25: "they should be seperate shops").
  parts.title.Text=name=='Crew' and 'C R E W   S H O P' or 'V A C U U M   S H O P'
  local g=parts.title:FindFirstChildOfClass('UIGradient')
  if g then g.Color=ColorSequence.new(P.white,lighter(P.tab[name] or P.white,.35)) end
  for _,row in ipairs(self.rows) do row.root:Destroy() end
  table.clear(self.rows)
  local p=o.profile()
  local i=0
  for _,entry in ipairs(Shops.GEAR) do
   if entry.tab==name then
    i+=1;local row=buildCard(entry,i);table.insert(self.rows,row)
    if p then self:paintRow(row,p,false) end
    if animate~=false then
     row.slide.Position=UDim2.fromOffset(60,0);row.scale.Scale=.85
     task.delay((i-1)*.07,function()
      if row.slide.Parent then tween(row.slide,.36,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Back);tween(row.scale,.36,{Scale=1},Enum.EasingStyle.Back) end
     end)
    end
   end
  end
  if self.rows[1] then info(self.rows[1]) end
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
   dim.BackgroundTransparency=1;tween(dim,.2,{BackgroundTransparency=.4})
   pop.Scale=.5;tween(pop,.36,{Scale=1},Enum.EasingStyle.Back)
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
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
  task.defer(function()
   if gui.Enabled and not building and (gui.AbsoluteSize-lastSize).Magnitude>40 then build();self:setTab(self.tab,false) end
  end)
 end)
 -- Idle life: the shine sweeps, the coin and icons bob; walking away closes.
 local t0=os.clock()
 RS.Heartbeat:Connect(function()
  if not gui.Enabled then return end
  local t=os.clock()-t0
  for i,row in ipairs(self.rows) do
   -- The model turns and bobs; the rays turn; sparkles twinkle.
   local boost=row.spinBoost and math.max(0,1-(os.clock()-row.spinBoost)/.8) or 0
   row.turn=(row.turn or i*1.3)+(.012+boost*.25)
   row.vp.model:PivotTo(row.vp.base*CFrame.new(0,math.sin(t*1.6+i)*.08,0)*CFrame.Angles(0,row.turn,0))
   row.spin.Rotation=(t*8+i*20)%360
   for k,sp in ipairs(row.sparks) do local a=math.max(0,math.sin(t*1.8+k*1.9+i*.7));sp.Size=UDim2.fromOffset(2+a*16,2+a*16);sp.Rotation=t*40+k*30 end
   if self.pending[row.entry.id] and os.clock()-self.pending[row.entry.id]>4 then self.pending[row.entry.id]=nil;local p=o.profile();if p then self:paintRow(row,p,false) end end
  end
  if not self.closing and not near() then self:close() end
 end)
 return self
end
return V
