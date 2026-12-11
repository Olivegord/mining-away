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
-- The Gear Shop, fourth look (owner, Dec 6: "shops are HORRIBLE. they just
-- have a bunch of slop squares and unreadible upgrades for a roblox game ...
-- take inspiratin from bee swarm simulator"). Research in docs/SHOPS.md.
-- Bee Swarm's shops show ONE thing at a time, the thing itself, big, with
-- its name, a few "+N" lines and one Purchase button, and arrows to walk
-- along the counter. Readable-shop research says the same in other words:
-- a list of small tiles (the thing and its price, nothing else) beside one
-- big detail; the one number that matters for the slot as old -> new with a
-- green "+N"; no level squares; buttons a thumb can hit.
-- So, over the blurred world (no panel):
--   * top: a bar in the shop's colour (Flat.bar: the depth stack, dots at
--     its ends) with the shop's name and your cash on it, the close square
--     beside it. (Owner, Dec 6, later: "the main thing needs a bar".)
--   * the stage: the thing itself (ShopArt: a little model of what it is,
--     black outlined, standing still) on a card of its colour, an ink
--     border round it and dots in from its sides, slow beams lit only at
--     their ends, an arrow either side. IN USE / OWNED stamped on it.
--   * beside it: what kind of thing (PICKAXE), its name, one plain line of
--     what that kind does, then its numbers as big lines, each with a green
--     "+N" over what you hold now; then one big BUY $n. A first press arms
--     it (SURE? $n), a second buys (owner, Dec 6 of the Shell Shop: "money
--     should not be red, should be confirm prompt after").
--   * the counter: every thing in this shop as a square of its colour with
--     its model, in Bee Swarm's order (by slot, then price), a small gap
--     between slots; a tick on what you own. Press one to look at it.
-- Arrow keys, the D-pad and the bumpers walk the counter. Same API as the
-- third look (open, close, update, isOpen, store); the server is unchanged
-- (Shops.buyGear). No shop sells a drone (Dec 6: "no buying drones in these
-- shops"), so there is no MAX; and a shop your cores have not opened does
-- not open at all (its prompt is off: TutorialView).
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
-- How many levels the wallet covers from here, and what they cost together.
-- (Geode dust, Shops.DUST: a thing that costs dust is not affordable
-- without it, whatever the money; `p` is the profile.)
local function affordable(e,level,bal,p)
 local n,total=0,0
 -- (A recipe, Shops.DUST_COST: every dust it takes, and its meteorite.)
 if p and Shops.recipeWhy and Shops.recipeWhy(e,p) then return 0,0 end
 while level+n<e.max do
  local price=Shops.gearPrice(e,level+n)
  if total+price>bal then break end
  total+=price;n+=1
 end
 return n,total
end
V.affordable=affordable
-- A recipe's ingredients in order: {color, need, have, rock} (rock: a
-- meteorite, drawn as a diamond).
local function recipe(e,p)
 local out={}
 for _,d in ipairs(e.dust or {}) do
  local c=Shops.DUST[d.ore].color
  table.insert(out,{color=Color3.fromRGB(c[1],c[2],c[3]),need=d.amount,have=Shops.dust(p,d.ore),name=Shops.dustName(d.ore)})
 end
 if e.rock then
  local c=Shops.ROCKS[e.rock].color
  table.insert(out,{color=Color3.fromRGB(c[1],c[2],c[3]),need=1,have=Shops.meteorites(p,e.rock),rock=true,name=Shops.ROCKS[e.rock].name})
 end
 return out
end
V.recipe=recipe
-- One ingredient's mark: a square of its colour (a diamond for a
-- meteorite), outlined in ink.
local function chip(parent,size,color,rock,z)
 local holder=Instance.new('Frame');holder.BackgroundTransparency=1;holder.Size=UDim2.fromOffset(size,size);holder.ZIndex=z
 local sq=Instance.new('Frame');sq.Name='Mark';sq.AnchorPoint=Vector2.new(.5,.5);sq.Position=UDim2.fromScale(.5,.5);sq.BorderSizePixel=0
 sq.Size=rock and UDim2.fromScale(.72,.72) or UDim2.fromScale(1,1);sq.Rotation=rock and 45 or 0;sq.BackgroundColor3=color;sq.ZIndex=z;sq.Parent=holder
 -- (Soft, Dec 7: softly rounded, a thin edge.)
 Shops.Flat.round(sq,math.max(2,math.floor(size*(rock and .18 or .28))))
 local ink=Instance.new('UIStroke');ink.Name='Ink';ink.Color=Shops.Flat.INK;ink.Thickness=math.max(1,math.floor(size/12));ink.LineJoinMode=Enum.LineJoinMode.Round;ink.Parent=sq
 holder.Parent=parent
 return holder,sq,ink
end
V.chip=chip
-- More Power (Shops.THINGS dig1..dig3; owner, Dec 8: one per shop, "just
-- call it more power (and say another layer)"; Dec 8 before: "an important
-- upgrade that should be visually unique in the shop, but still in the
-- shop"). It is the one thing on a shelf that shows the ground itself: a
-- cut-away of the dig's layers, top to bottom, in their own colours
-- (DigCube's ramp at full strength, so they read on a coloured card). The
-- layers you can dig are solid, the one this opens has an ink rim, the
-- ones below are faint. On a pale plate with a hairline, nothing glowing.
local RAMP={{238,208,142},{242,170,92},{228,122,86},{216,106,130},{180,110,192},{122,126,216},{88,162,216},{80,184,168}}
local function layerColors(dig)
 local n=dig and dig.LAYERS or 4
 local hues=dig and dig.LAYER_HUES or RAMP
 local span=math.max(2,math.min(#hues,dig and dig.LAYER_SPAN or #RAMP))
 local out={}
 for L=1,n do
  local f=1+((L-1)/math.max(1,n-1))*(span-1)
  local i=math.min(span-1,math.floor(f));local t=f-i
  local a,b=hues[i],hues[i+1]
  out[L]=Color3.fromRGB(a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t)
 end
 return out
end
-- o: {size (px), position, anchor, z, pad, gap, numbers (tiny layer numbers),
-- dig (DigCube, for the colours)}. Returns {root, paint(have, give, owned), pop(L)}.
local function strata(parent,o)
 local Flat=Shops.Flat
 local colors=layerColors(o.dig)
 local n=#colors
 local w,h=o.size.X,o.size.Y
 local pad,gap=o.pad or 6,o.gap or 4
 local root=Instance.new('Frame');root.Name='Layers';root.BorderSizePixel=0;root.ZIndex=o.z
 root.Size=UDim2.fromOffset(w,h);root.Position=o.position or UDim2.new();root.AnchorPoint=o.anchor or Vector2.zero
 root.BackgroundColor3=Color3.fromRGB(246,242,236)
 Flat.round(root,math.max(6,math.floor(math.min(w,h)*.18)));Flat.hairline(root,o.line or 2)
 local bh=(h-pad*2-gap*(n-1))/n
 local bands={}
 for L=1,n do
  local b=Instance.new('Frame');b.Name='Layer'..L;b.BorderSizePixel=0;b.ZIndex=o.z+1
  b.Position=UDim2.fromOffset(pad,pad+(L-1)*(bh+gap));b.Size=UDim2.fromOffset(w-pad*2,bh)
  b.BackgroundColor3=colors[L]
  Flat.round(b,math.max(3,math.floor(math.min(bh,w)*.32)))
  local rim=Flat.hairline(b,1,Flat.INK,.55)
  local s=Instance.new('UIScale');s.Parent=b
  local num
  if o.numbers then
   num=Flat.text(b,tostring(L),Flat.SIZE.tiny+3,Flat.INK,{Name='Number',ZIndex=o.z+2,Size=UDim2.fromScale(1,1),
    TextXAlignment=Enum.TextXAlignment.Center,FontFace=Flat.SANS_BOLD})
  end
  b.Parent=root
  bands[L]={frame=b,rim=rim,scale=s,num=num}
 end
 local self={root=root}
 -- have: the layers you can dig now; give: what this thing digs to;
 -- owned: it is yours (nothing to point at).
 function self.paint(have,give,owned)
  for L,band in ipairs(bands) do
   local open=L<=have or (owned and L<=give)
   local new=not owned and L>have and L<=give
   band.frame.BackgroundTransparency=(open or new) and 0 or .68
   band.rim.Thickness=new and (o.rim or 3) or 1
   band.rim.Transparency=new and 0 or (open and .55 or .8)
   if band.num then band.num.TextTransparency=(open or new) and .25 or .7 end
  end
 end
 function self.pop(L)
  local band=bands[L];if not band then return end
  band.scale.Scale=1.35
  game:GetService('TweenService'):Create(band.scale,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 end
 root.Parent=parent
 return self
end
V.strata=strata

------------------------------------------------------------------ the things
-- Each thing as a little model of what it is (ShopArt: a pod, a tank with
-- its hose, a hand scanner, a tether reel), so the stage and the counter show the
-- thing and not a square with words in it.
local Art=require('./ShopArt')
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
local function thingModel(e) return Art.model(e) end
-- A thing standing still in a view, seen from its own best side (owner,
-- Dec 6: "dont animate the viewports, it looks laggy").
local function stand(Bay,view,e)
 Bay.show(view,thingModel(e));Bay.rim(view,Flat.INK,0)
 view.angle=Art.angle(e);view.speed=0
 Bay.turn(view,0,Art.tilt(e))
end

------------------------------------------------------------------ the words
-- What each kind of thing does, in a few plain words.
local DOES={Pickaxe='Break rock in fewer hits',Vacuum='Sucks up loose rock',Filter='More dust from geodes and meteor rock',Backpack='Carry more before you sell',
 Boots='Walk faster',['Drill bits']='Your drones dig faster',Rotors='Your drones fly faster',Scanner='Every sale pays more',
 Tether='Tether gems from further away',Beacons='Your drones dig a wider patch',['Dig tool']='Deeper rock pays more',
 Javelin='Throw it and your drones start first',Chamber='The research station works more formulas at once',
 Rack='The research station holds more before you take them',
 Teleporter='Hold its pad in the zone to fly back up to the station',Glider='Your drones glide down to you on little wings'}
local SHAPES={one='Breaks one cell',cross='Breaks a cross of 5',ring='Breaks a ring of 9',wide='Breaks two rings'}
local function num(n)
 if math.abs(n-math.floor(n))<1e-6 then return Flat.money(n):gsub('^%$','') end
 return string.format('%g',n)
end
-- The thing's numbers as lines: {words, plus} where plus is "+200" over
-- what you hold now (nil if nothing to say), or a "-" line when yours is better.
local function lines(p,e)
 local out={}
 local function stat(have,give,fmt,unitPlus,pct)
  local d=give-have
  local plus=nil
  if d>1e-6 then plus='+'..num(d)..(unitPlus or '') elseif d<-1e-6 then plus='-'..num(-d)..(unitPlus or '') end
  table.insert(out,{text=string.format(fmt,num(give)),plus=plus,worse=d<-1e-6})
 end
 if e.line=='pick' then
  local k=e.pick;local cur=Shops.pick(p)
  stat(cur.power,k.power,'%sx power','x')
  table.insert(out,{text=SHAPES[k.shape] or ''})
  if k.every then table.insert(out,{text='Every '..k.every..'th hit bursts',small=true}) end
  return out
 end
 if e.line=='boots' then stat(Shops.current(p,e),e.give,'Walk speed %s');return out end
 local have=Shops.gearValue(p,e.main)
 local g=e.gives
 if e.slot=='Vacuum' then
  stat(have,g.reach,'Reaches %s studs')
  stat(Shops.gearValue(p,'mouth'),g.mouth,'%s° wide','°')
  -- (Dec 10: the Vortex Tank brings the streak; the two after hold it longer.)
  if g.streak and Shops.gearValue(p,'streak')<1 then table.insert(out,{text='Counts vacuum streaks',plus='NEW'}) end
  if g.hold then stat(Shops.gearValue(p,'hold'),g.hold,'Streak holds +%ss','s') end
 elseif e.slot=='Backpack' then stat(have,e.give,'Holds %s rock')
 elseif e.slot=='Drill bits' then stat(have/100,e.give/100,'Drones dig %sx','x')
 elseif e.slot=='Rotors' then stat(have/100,e.give/100,'Drones fly %sx','x')
 elseif e.slot=='Scanner' then stat(have,e.give,'Sales pay +%s%%','%')
 elseif e.slot=='Tether' then stat(have,e.give,'Reaches %s studs')
 elseif e.slot=='Beacons' then stat(have,e.give,'Patch %s studs wide')
 elseif e.slot=='Dig tool' then stat(have,e.give,'Digs %s layers down')
 elseif e.slot=='Filter' then stat(have,e.give,'+%s%% dust','%')
 elseif e.slot=='Chamber' then stat(have,e.give,'%s formulas at once')
 elseif e.slot=='Rack' then stat(have,e.give,'Holds %s made')
 elseif e.slot=='Teleporter' then table.insert(out,{text='Opens the '..(e.title:gsub(' Teleporter',''))..' pad'})
 elseif e.slot=='Javelin' then table.insert(out,{text='Throws '..num(e.value(1))..' studs'})
 elseif e.slot=='Glider' then table.insert(out,{text='Drones glide in after a drop'});table.insert(out,{text='No crash, up at once',small=true})
 else table.insert(out,{text=e.blurb or ''}) end
 return out
end

------------------------------------------------------------------ the screen
function V.gear(o)
 local self={store='Basic',rows={},pending={},pick={}}
 local Bay=o.bay
 local gui=fnew('ScreenGui',o.parent,{Name='GearShop',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 local veil=fnew('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=FC.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 -- Laid out on one 960 x 640 sheet and scaled to fit (never above 1).
 local W,H=960,640
 local panel=fnew('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(W,H),BackgroundTransparency=1,ZIndex=2})
 local scale=fnew('UIScale',panel,{})
 self.gui,self.holder=gui,panel
 -- (Owner, Dec 4: every shop's words are near-black, no outline, larger.)
 local INK=Color3.fromRGB(24,22,30)
 local SOFT=Color3.fromRGB(96,90,104)
 local GREEN=Color3.fromRGB(24,150,78)
 local WHITE=Color3.new(1,1,1)
 local PALE=Color3.fromRGB(246,242,236)
 local function words(parent,text,size,props)
  local t=Flat.text(parent,text,size,INK,props);t.FontFace=props and props.FontFace or Flat.HEAVY
  return t
 end
 -- Top: a bar in the shop's colour with its name and your cash, and close.
 local BAR_H=72
 local bar=Flat.bar(panel,rgb(Shops.STORES[1].color),{Name='Bar',Size=UDim2.fromOffset(W-80,BAR_H),ZIndex=3})
 local title=Flat.barText(bar.root,'BASIC SHOP',40,{Name='Title',Position=UDim2.fromOffset(24,0),Size=UDim2.new(1,-360,1,-12)})
 local wallet=Flat.barText(bar.root,'$0',36,{Name='Wallet',TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-24,0,0),Size=UDim2.new(0,320,1,-12)})
 local close=Flat.button(panel,{size=UDim2.fromOffset(72,BAR_H),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,FC.bone,4);x.Position=UDim2.new(.5,0,.5,-5);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end

 -- The stage: the thing on a card of its colour inside an ink border, dots
 -- in from both sides (Flat.depth, repainted with the thing's colour), and
 -- beams turning behind it. (Owner, Dec 6: "the beams in the bg are super
 -- ugly if you see behind. make them a gradient where they are NOT colored
 -- in the middle -- only the ends": each is clear across the middle of the
 -- card, where the thing stands, and lit only out toward the border.)
 local SX,SY,SW,SH=72,BAR_H+24,400,356
 local stage=fnew('Frame',panel,{Name='Stage',Position=UDim2.fromOffset(SX,SY),Size=UDim2.fromOffset(SW,SH),BackgroundColor3=PALE,ZIndex=4,ClipsDescendants=true})
 -- (Soft, Dec 7: a rounded card; its layers, beams and flash take the corner.)
 local STAGE_R=28
 Flat.round(stage,STAGE_R)
 Flat.mesh(stage,'paper');stage.BackgroundColor3=PALE
 local stageFall=fnew('UIGradient',stage:FindFirstChild('Mesh'),{Rotation=90})
 local beamLayer=fnew('CanvasGroup',stage,{Name='Beams',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=4,Active=false})
 Flat.round(beamLayer,STAGE_R)
 local hub=fnew('Frame',beamLayer,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.46),Size=UDim2.fromOffset(2,2)})
 do
  local R=Random.new(4417)
  local a=R:NextNumber(0,180)
  local LONG=620 -- past the card's corners at every turn
  for _=1,6 do
   a+=30*R:NextNumber(.6,1.4)
   local beam=fnew('Frame',hub,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(R:NextNumber(22,60),LONG),Rotation=a,BackgroundColor3=WHITE})
   local t=R:NextNumber(.5,.7)
   -- (Clear within about 100 px of the middle, full by 230 px out.)
   fnew('UIGradient',beam,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,t),NumberSequenceKeypoint.new(.13,t),
    NumberSequenceKeypoint.new(.34,1),NumberSequenceKeypoint.new(.66,1),NumberSequenceKeypoint.new(.87,t),NumberSequenceKeypoint.new(1,t)})})
  end
 end
 local view=Bay and Bay.viewport(stage,6,{Name='Thing',Position=UDim2.fromOffset(28,22),Size=UDim2.fromOffset(SW-56,SH-84)}) or nil
 if view then view.aspect=(SW-56)/(SH-84) end
 local stamp=words(stage,'',30,{Name='Stamp',TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,12),
  Size=UDim2.fromOffset(240,36),ZIndex=9})
 local flash=fnew('Frame',stage,{Name='Flash',Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BackgroundTransparency=1,ZIndex=12,Active=false})
 Flat.round(flash,STAGE_R)
 local count=words(stage,'',22,{Name='Count',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,1),
  Position=UDim2.new(.5,0,1,-22),Size=UDim2.fromOffset(200,26),TextColor3=INK,TextTransparency=.35,ZIndex=9})
 -- More Power's cut-away of the layers, down the stage's right side
 -- (strata); the thing stands to its left.
 local GAUGE_W=72
 local stageLayers=strata(stage,{size=Vector2.new(GAUGE_W,SH-120),anchor=Vector2.new(1,.5),position=UDim2.new(1,-22,.5,-6),z=8,pad=8,gap=7,numbers=true,dig=o.dig})
 stageLayers.root.Visible=false
 local function isPower(e) return e and e.slot=='Dig tool' end
 -- The arrows either side of the stage.
 local function arrow(dir)
  local b=Flat.button(panel,{size=UDim2.fromOffset(56,112),color=FC.soot,mesh='dusk',depth=true,pattern=false,onClick=function() self:step(dir) end})
  b.root.Name=dir<0 and 'Prev' or 'Next';b.root.ZIndex=5
  b.root.AnchorPoint=Vector2.new(dir<0 and 1 or 0,.5)
  b.root.Position=UDim2.fromOffset(dir<0 and SX-8 or SX+SW+8,SY+SH/2)
  -- A chevron of two bars.
  for k,s in ipairs({-1,1}) do
   fnew('Frame',b.root,{Name='Bar'..k,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,-dir*2,.5,s*9),Size=UDim2.fromOffset(26,7),
    Rotation=-s*dir*45,BackgroundColor3=WHITE,ZIndex=b.root.ZIndex+3})
  end
  return b
 end
 local prev,nxt=arrow(-1),arrow(1)

 -- Beside the stage: kind, name, what it does, the numbers, BUY.
 local IX,IW=SX+SW+88,W-(SX+SW+88)
 local kind=words(panel,'',22,{Name='Kind',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(IX,SY),Size=UDim2.fromOffset(IW,26),TextColor3=SOFT,ZIndex=4})
 local name=words(panel,'',46,{Name='ThingName',Position=UDim2.fromOffset(IX,SY+24),Size=UDim2.fromOffset(IW,56),TextScaled=true,ZIndex=4})
 fnew('UITextSizeConstraint',name,{MaxTextSize=46,MinTextSize=24})
 local does=words(panel,'',22,{Name='Does',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(IX,SY+80),Size=UDim2.fromOffset(IW,28),TextColor3=SOFT,ZIndex=4})
 local statRows={}
 for i=1,3 do
  local y=SY+124+(i-1)*44
  local t=words(panel,'',32,{Name='Stat'..i,Position=UDim2.fromOffset(IX,y),Size=UDim2.fromOffset(IW,40),ZIndex=4,AutomaticSize=Enum.AutomaticSize.None})
  local plus=words(panel,'',30,{Name='Plus'..i,Position=UDim2.fromOffset(IX,y),Size=UDim2.fromOffset(160,40),TextColor3=GREEN,ZIndex=4})
  statRows[i]={text=t,plus=plus,y=y}
 end
 local BY=SY+SH-88
 -- (Owner, Dec 9: every shop thing has a Robux price too: the gold button
 -- beside BUY, Presentation.Robux.pill. Hidden while its product is not made.)
 local RW=124
 local buyB=Flat.button(panel,{text='BUY',textSize=34,size=UDim2.fromOffset(IW-RW-8,88),mesh='mint',font=Flat.HEAVY,onClick=function() self:press() end})
 buyB.root.Name='Buy';buyB.root.Position=UDim2.fromOffset(IX,BY);buyB.root.ZIndex=5
 local robuxB=Presentation.Robux.pill(panel,UDim2.fromOffset(RW,88),function() self:robux() end)
 robuxB.root.Position=UDim2.fromOffset(IX+IW-RW,BY);robuxB.root.ZIndex=5
 fnew('UIScale',buyB.root,{})
 -- Under BUY: how much more you need, or why not.
 local note=words(panel,'',22,{Name='Note',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(IX,BY-30),
  Size=UDim2.fromOffset(IW,26),TextColor3=SOFT,ZIndex=4})

 -- The recipe, on the stage's foot: each dust's square and how much
 -- (have / need while short), a meteorite's diamond.
 local strip=fnew('Frame',stage,{Name='Recipe',BackgroundTransparency=1,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-12),Size=UDim2.new(1,-28,0,30),ZIndex=7})
 fnew('UIListLayout',strip,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,14),SortOrder=Enum.SortOrder.LayoutOrder})
 function self:recipe(e,p,st)
  for _,c in ipairs(strip:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  strip.Visible=st==nil and (e.dust~=nil or e.rock~=nil)
  if not strip.Visible then return end
  for k,g in ipairs(recipe(e,p)) do
   local item=fnew('Frame',strip,{Name='Need'..k,BackgroundTransparency=1,Size=UDim2.fromOffset(0,30),AutomaticSize=Enum.AutomaticSize.X,LayoutOrder=k,ZIndex=7})
   fnew('UIListLayout',item,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
   local short=g.have<g.need
   local holder,sq=chip(item,22,g.color,g.rock,7);holder.LayoutOrder=1
   if short then sq.BackgroundTransparency=.45 end
   local text=short and (num(g.have)..'/'..num(g.need)) or num(g.need)
   local t=Flat.label(item,text,22,short and g.color:Lerp(WHITE,.25) or g.color,{Name='Amount',Size=UDim2.fromOffset(0,30),AutomaticSize=Enum.AutomaticSize.X,LayoutOrder=2,ZIndex=7})
   t.TextXAlignment=Enum.TextXAlignment.Left
  end
 end
 -- The counter: every thing in the shop, by slot then price.
 local CY,TILE=SY+SH+36,88
 local counter=fnew('ScrollingFrame',panel,{Name='Counter',Position=UDim2.fromOffset(0,CY),Size=UDim2.fromOffset(W,TILE+28),BackgroundTransparency=1,ZIndex=4,
  ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=5,ScrollBarImageColor3=SOFT,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.None,
  ElasticBehavior=Enum.ElasticBehavior.Never,Selectable=false,ClipsDescendants=true})

 local shownMoney=0
 local function balance() local p=o.profile();return p and Shops.balance(p,'Quartz') or 0 end
 local function near()
  local root=o.root();if not root then return false end
  local st=o.station(self.store)
  return st~=nil and (st.Position-root.Position).Magnitude<20
 end
 local function storeOpen() return Shops.storeOpen(self.store,o.drones()) end
 -- A thing's state for you: 'use' (the one in use), 'own', 'worse' (what you
 -- hold beats it), or nil.
 local function state(p,e)
  local level=Shops.gearLevel(p,e.id)
  if e.give==nil then return level>=1 and 'use' or nil end
  if level>=1 then return e.give>=Shops.current(p,e) and 'use' or 'own' end
  if e.give<=Shops.current(p,e) then return 'worse' end
  return nil
 end
 local function layout()
  local cam=workspace.CurrentCamera;local v=gui.AbsoluteSize
  if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
  -- (Kept clear of Roblox's top bar; at least 1 at a desk.)
  scale.Scale=math.min(1,(v.X-24)/W,(v.Y-72)/H)
 end
 local function current() return self.rows[self.index or 1] end
 function self:paintTiles(p)
  for i,row in ipairs(self.rows) do
   local st=state(p,row.entry)
   local on=i==self.index
   row.tick.Visible=st=='use' or st=='own'
   row.tick.BackgroundColor3=st=='use' and GREEN or SOFT
   row.ring.Visible=on
   row.tile.Position=UDim2.fromOffset(row.x,on and 0 or 10)
   row.dim.BackgroundTransparency=(st=='worse' or (st=='own')) and .55 or 1
   local price=Shops.gearPrice(row.entry,Shops.gearLevel(p,row.entry.id))
   row.price.Text=(st=='use' and 'IN USE') or (st=='own' and 'OWNED') or Flat.money(price)
   if row.layers then row.layers.paint(Shops.gearValue(p,'depth'),row.entry.give,st=='use' or st=='own') end
   -- (Its recipe too, a square of each dust's colour, while it is still
   -- to buy: solid once you have enough of it.)
   if row.dust then
    row.dust.Visible=st==nil
    for k,g in ipairs(recipe(row.entry,p)) do
     local m=row.marks[k]
     if m then local short=g.have<g.need;m.sq.BackgroundTransparency=short and .55 or 0;m.ink.Transparency=short and .5 or 0 end
    end
   end
  end
 end
 -- Paint the stage and the words for the thing you are looking at.
 function self:paint(p,celebrate)
  local row=current();if not row or not p then return end
  local e=row.entry
  local level=Shops.gearLevel(p,e.id)
  local st=state(p,e)
  local color=rgb(e.color or {200,200,200})
  stageFall.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,color:Lerp(WHITE,.35)),ColorSequenceKeypoint.new(.6,color),ColorSequenceKeypoint.new(1,color:Lerp(INK,.25))})
  stage.BackgroundColor3=color
  -- (Its border, side and dots take the card's colour.)
  if self.stageColor~=color then self.stageColor=color;Flat.depth(stage,{color=color,tile=190,dots=.5,radius=STAGE_R,line=2}) end
  kind.Text=isPower(e) and 'ANOTHER LAYER' or string.upper(e.slot or '')
  stageLayers.root.Visible=isPower(e)
  if isPower(e) then stageLayers.paint(Shops.gearValue(p,'depth'),e.give,st=='use' or st=='own') end
  name.Text=e.title
  does.Text=DOES[e.slot or ''] or (e.blurb or '')
  stamp.Text=(st=='use' and 'IN USE') or (st=='own' and 'OWNED') or ''
  count.Text=string.format('%d / %d',self.index,#self.rows)
  local ls=lines(p,e)
  for i,r in ipairs(statRows) do
   local l=ls[i]
   r.text.Visible=l~=nil;r.plus.Visible=false
   if l then
    r.text.Text=l.text;r.text.TextSize=l.small and 24 or 32
    r.text.TextColor3=l.small and SOFT or INK
    if l.plus and not (st=='use' or st=='own') then
     r.plus.Text=l.plus;r.plus.TextColor3=l.worse and SOFT or GREEN;r.plus.Visible=true
     -- (the "+N" sits right after the words)
     local w=r.text.TextBounds.X/math.max(.05,scale.Scale)
     r.plus.Position=UDim2.fromOffset(IX+w+14,r.y)
    end
   end
  end
  -- The buttons.
  local n=affordable(e,level,balance(),p)
  local price=Shops.gearPrice(e,level)
  local why=(e.dust or e.rock) and Shops.recipeWhy(e,p) or nil
  self:recipe(e,p,st)
  local function setB(b,text,on,mesh)
   if on then b.set(text,nil,nil,true,b.mesh~=mesh and mesh or nil) else b.set(text,FC.stone,FC.ash,false) end
  end
  local armed=self.armed and self.armed.id==e.id and os.clock()<self.armed.at+3
  note.Text=''
  -- The Robux price: the same thing, while you could buy it but for money.
  local sellable=st~='use' and st~='own' and level<e.max and why==nil
  robuxB.show(Shops.Robux.tierFor(price),sellable and not self.pending[e.id] and not self.robuxAt,self.robuxAt~=nil)
  if st=='use' then setB(buyB,'IN USE',false)
  elseif st=='own' then setB(buyB,'OWNED',false)
  else
   if self.pending[e.id] then setB(buyB,'···',true,'mint')
   elseif armed then setB(buyB,'SURE? '..Flat.money(price),true,'gold')
   -- (Playtest, Dec 9: it stayed green with the dust missing. Grey until
   -- you can buy it; a press still says why, and the note under it.)
   else setB(buyB,'BUY  '..Flat.money(price),n>=1,'mint') end
   note.TextColor3=SOFT
   if n<1 and balance()<price then note.Text='Need '..Flat.money(price-balance())..' more'
   elseif why then
    -- (A recipe: the first thing it still lacks, and where that comes from:
    -- geodes of that ore burst into dust; meteor rock is vacuumed.)
    local ore,short=Shops.dustMissing(e,p)
    if ore then
     local c=Shops.DUST[ore].color
     note.TextColor3=Color3.fromRGB(c[1],c[2],c[3]):Lerp(Flat.INK,.4)
     note.Text='Need '..Flat.money(short):sub(2)..' more '..Shops.dustName(ore)..' · '..Shops.dustFrom(ore)
    else
     local c=Shops.ROCKS[e.rock].color
     note.TextColor3=Color3.fromRGB(c[1],c[2],c[3]):Lerp(Flat.INK,.4)
     note.Text='Need a '..Shops.ROCKS[e.rock].name..' · where one lands'
    end
   elseif n<1 then note.Text='Need '..Flat.money(price-balance())..' more'
   elseif st=='worse' then note.Text='Yours is better'
   elseif armed then note.Text='Press again to buy'
   elseif e.dust or e.rock then
    note.Text='Takes the dust shown, and the money'
   end
  end
  if view and self.shown~=e.id then
   self.shown=e.id
   -- (More Power stands left of its cut-away.)
   local vw=isPower(e) and SW-56-GAUGE_W-8 or SW-56
   view.holder.Size=UDim2.fromOffset(vw,SH-84);view.aspect=vw/(SH-84)
   stand(Bay,view,e)
  end
  if celebrate then self:celebrate() end
 end
 function self:celebrate()
  flash.BackgroundTransparency=.1;tween(flash,.7,{BackgroundTransparency=1})
  -- (More Power: the layer it opened drops into place.)
  local row=current()
  if row and isPower(row.entry) then stageLayers.pop(row.entry.give) end
  stamp.TextSize=60;tween(stamp,.35,{TextSize=30},Enum.EasingStyle.Back)
  if o.audio then o.audio:play('sale_gem',nil,{level=.55});task.delay(.1,function() o.audio:play('sale_credit',nil,{level=.55}) end) end
 end
 function self:select(i,quiet)
  if #self.rows==0 then return end
  i=((i-1)%#self.rows)+1
  if self.index~=i then self.armed=nil end
  self.index=i;self.pick[self.store]=self.rows[i].entry.id
  local p=o.profile();if not p then return end
  self:paintTiles(p);self:paint(p,false)
  -- Keep the picked tile in sight.
  local row=self.rows[i]
  local x=counter.CanvasPosition.X
  if row.x<x+8 then x=row.x-24 elseif row.x+row.w>x+W-8 then x=row.x+row.w-W+24 end
  tween(counter,.25,{CanvasPosition=Vector2.new(math.max(0,x),0)})
  if not quiet and o.audio then o.audio:play('click') end
 end
 function self:step(dir) self:select((self.index or 1)+dir) end
 -- The gold Robux button: Roblox's prompt is the confirmation, so one press.
 function self:robux()
  local p=o.profile();local row=current();if not p or not row or self.robuxAt then return end
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  if level>=e.max or self.pending[e.id] then return end
  if not storeOpen() then self:close();return end
  if not near() then o.notify('Walk back to the shop');shake(robuxB.root);return end
  if o.robux and o.robux('Gear',e.id,nil,self.store) then
   self.robuxAt=os.clock();if o.audio then o.audio:play('click') end
   task.delay(20,function() self.robuxAt=nil end)
  end
  self:paint(p,false)
 end
 game:GetService('MarketplaceService').PromptProductPurchaseFinished:Connect(function()
  self.robuxAt=nil;local p=o.profile();if p and self:isOpen() then self:paint(p,false) end
 end)
 function self:press()
  local p=o.profile();local row=current();if not p or not row then return end
  local e=row.entry;local level=Shops.gearLevel(p,e.id)
  local b=buyB
  if level>=e.max or self.pending[e.id] then return end
  if not storeOpen() then self:close();return end
  if not near() then o.notify('Walk back to the shop');shake(b.root);return end
  local n=affordable(e,level,balance(),p)
  if n<1 then
   shake(b.root);shake(wallet)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   local why=Shops.recipeWhy(e,p)
   if why and balance()>=Shops.gearPrice(e,level) then o.notify(why);return end
   o.notify('Need '..Flat.money(Shops.gearPrice(e,level)-balance())..' more');return
  end
  -- First press arms it, a second within three seconds buys.
  if not (self.armed and self.armed.id==e.id and os.clock()<self.armed.at+3) then
   self.armed={id=e.id,at=os.clock()}
   local s=b.root:FindFirstChildOfClass('UIScale');if s then s.Scale=.94;tween(s,.25,{Scale=1},Enum.EasingStyle.Back) end
   if o.audio then o.audio:play('click') end
   self:paint(p,false);return
  end
  self.armed=nil
  if o.send(e.id,level,1) then self.pending[e.id]=os.clock() end
  self:paint(p,false)
 end
 local function buildTile(e,i,x)
  -- (More Power is twice as wide: the thing, then its cut-away of the layers.)
  local wide=isPower(e)
  local TW=wide and TILE*2+8 or TILE
  local tile=fnew('TextButton',counter,{Name=e.id,Text='',AutoButtonColor=false,Position=UDim2.fromOffset(x,10),Size=UDim2.fromOffset(TW,TILE),
   BackgroundColor3=rgb(e.color or {200,200,200}),ZIndex=5,Selectable=true})
  Flat.round(tile,18)
  Flat.vivid(tile,rgb(e.color or {200,200,200}),true)
  local row={entry=e,tile=tile,x=x,w=TW}
  row.view=Bay and Bay.viewport(tile,6,{Name='Thing',Position=UDim2.fromOffset(6,2),Size=UDim2.fromOffset(TILE-12,TILE-26)}) or nil
  if row.view then row.view.aspect=(TILE-12)/(TILE-26);stand(Bay,row.view,e) end
  if wide then row.layers=strata(tile,{size=Vector2.new(TW-TILE-6,TILE-30),position=UDim2.fromOffset(TILE-2,8),z=8,pad=5,gap=3,line=1.5,rim=2,dig=o.dig}) end
  row.price=words(tile,'',18,{Name='Price',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(0,1),
   Position=UDim2.new(0,0,1,-2),Size=UDim2.new(1,0,0,20),ZIndex=8})
  row.dim=fnew('Frame',tile,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=PALE,BackgroundTransparency=1,ZIndex=9,Active=false})
  Flat.round(row.dim,18)
  -- Its recipe over the price (Shops.DUST_COST): a small square of each
  -- dust's colour, a diamond for a meteorite.
  if e.dust or e.rock then
   row.dust=fnew('Frame',tile,{Name='Dust',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-21),Size=UDim2.new(1,-8,0,11),ZIndex=8})
   fnew('UIListLayout',row.dust,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
   row.marks={}
   for k,g in ipairs(recipe(e,nil)) do
    local holder,sq,ink=chip(row.dust,11,g.color,g.rock,8);holder.LayoutOrder=k
    row.marks[k]={sq=sq,ink=ink}
   end
  end
  -- Owned: a tick in the corner (green on the one in use).
  row.tick=fnew('Frame',tile,{Name='Tick',AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-4,0,4),Size=UDim2.fromOffset(22,22),BackgroundColor3=GREEN,ZIndex=10,Visible=false})
  Flat.round(row.tick,'pill')
  fnew('Frame',row.tick,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(8,13),Size=UDim2.fromOffset(8,3),Rotation=45,BackgroundColor3=WHITE,ZIndex=11})
  fnew('Frame',row.tick,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(14,11),Size=UDim2.fromOffset(13,3),Rotation=-50,BackgroundColor3=WHITE,ZIndex=11})
  -- The picked one: lifted, an ink ring.
  row.ring=fnew('Frame',tile,{Name='Ring',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=12,Visible=false})
  Flat.round(row.ring,18)
  fnew('UIStroke',row.ring,{Thickness=3,Color=Flat.INK,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  tile.Activated:Connect(function() self:select(i) end)
  tile.SelectionGained:Connect(function() if self.index~=i then self:select(i,true) end end)
  return row
 end
 function self:shownSet(p)
  local out={}
  for _,e in ipairs(Shops.shelf(self.store,p)) do table.insert(out,e.id) end
  return table.concat(out,',')..(storeOpen() and '+' or '-')
 end
 function self:setTab(store)
  self.store=Shops.STORE_BY_ID[store] and store or 'Basic'
  local s=Shops.STORE_BY_ID[self.store]
  title.Text=string.upper(s.title)
  bar.set(rgb(s.color))
  -- (The Master Shop is black and gold.)
  title.TextColor3=self.store=='Master' and Color3.fromRGB(255,206,84) or WHITE
  for _,row in ipairs(self.rows) do row.tile:Destroy() end
  table.clear(self.rows)
  local p=o.profile()
  self.shownKey=self:shownSet(p)
  local x,lastSlot=12,nil
  for _,e in ipairs(Shops.shelf(self.store,p)) do
   local slot=e.slot or ''
   if lastSlot and slot~=lastSlot then x+=16 end
   lastSlot=slot
   local row=buildTile(e,#self.rows+1,x)
   table.insert(self.rows,row)
   x+=row.w+8
  end
  counter.CanvasSize=UDim2.fromOffset(x+4,0)
  layout()
  -- Open on the thing you last looked at here, else the first you could
  -- still buy and afford, else the first you do not have.
  local want,firstNew=nil,nil
  if p then
   for i,row in ipairs(self.rows) do
    if row.entry.id==self.pick[self.store] then want=i end
    local st=state(p,row.entry)
    if not st and not firstNew then firstNew=i end
    if not st and not want and Shops.gearPrice(row.entry,Shops.gearLevel(p,row.entry.id))<=balance() then want=want or i end
   end
  end
  self.index=nil;self.shown=nil
  counter.CanvasPosition=Vector2.zero
  self:select(want or firstNew or 1,true)
 end
 function self:update(p)
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil end end
  if not p then return end
  if gui.Enabled and not self.closing and self.shownKey~=self:shownSet(p) then self:setTab(self.store) end
  local row=current()
  local celebrate=false
  if row then
   local level=Shops.gearLevel(p,row.entry.id)
   if row.level and level>row.level then celebrate=true;self.pending[row.entry.id]=nil end
   row.level=level
  end
  for _,r in ipairs(self.rows) do if r~=row then r.level=Shops.gearLevel(p,r.entry.id) end end
  if gui.Enabled then self:paintTiles(p);self:paint(p,celebrate) end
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
  -- (A shop your cores have not opened does not open: owner, Dec 6. Its
  -- prompt is off too, TutorialView; this is for any other way in.)
  local st=Shops.STORE_BY_ID[tab or self.store]
  if st and not Shops.storeOpen(st.id,o.drones()) then
   o.notify('The '..st.title..' needs '..st.drones..' drone cores · you have '..o.drones());return
  end
  local was=gui.Enabled
  gui.Enabled=true;shownMoney=Shops.balance(p,'Quartz');wallet.Text=Flat.money(shownMoney)
  if not was or tab~=self.store or #self.rows==0 then self:setTab(tab or self.store) else layout() end
  if not was then
   veil.BackgroundTransparency=1;tween(veil,.35,{BackgroundTransparency=.35});Flat.blur(true,.35)
   panel.Position=UDim2.new(.5,0,.5,24);tween(panel,.3,{Position=UDim2.fromScale(.5,.5)})
   if o.audio then o.audio:play('click') end
   if UIS.GamepadEnabled then GS.SelectedObject=buyB.root end
  end
  if o.onVisibility then o.onVisibility() end
 end
 function self:close()
  if not gui.Enabled or self.closing then return end
  self.closing=true;self.armed=nil
  tween(veil,.14,{BackgroundTransparency=1});Flat.blur(false,.2)
  tween(panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
   gui.Enabled=false;self.closing=false;panel.Position=UDim2.fromScale(.5,.5)
   if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
   if o.onVisibility then o.onVisibility() end
  end)
 end
 -- Only a click outside the sheet closes it.
 veil.Activated:Connect(function()
  local m=UIS:GetMouseLocation()
  local a,s=panel.AbsolutePosition,panel.AbsoluteSize
  if m.X>=a.X-8 and m.X<=a.X+s.X+8 and m.Y>=a.Y-8 and m.Y<=a.Y+s.Y+8 then return end
  self:close()
 end)
 UIS.InputBegan:Connect(function(input)
  if not gui.Enabled then return end
  local k=input.KeyCode
  if k==Enum.KeyCode.Escape or k==Enum.KeyCode.ButtonB then self:close()
  elseif k==Enum.KeyCode.Left or k==Enum.KeyCode.ButtonL1 then self:step(-1)
  elseif k==Enum.KeyCode.Right or k==Enum.KeyCode.ButtonR1 then self:step(1) end
 end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if gui.Enabled then layout() end end)
 -- Each frame the beams turn. The thing stands still (owner, Dec 6: "dont
 -- animate the viewports, it looks laggy").
 RS.RenderStepped:Connect(function(dt)
  if not gui.Enabled then return end
  hub.Rotation=(hub.Rotation+dt*6)%360
 end)
 -- Walking away closes it; a purchase the server never answered clears;
 -- an armed BUY disarms after three seconds.
 local last=0
 RS.Heartbeat:Connect(function()
  if not gui.Enabled or os.clock()-last<.2 then return end
  last=os.clock()
  local p=o.profile()
  if self.armed and os.clock()>self.armed.at+3 then self.armed=nil;if p then self:paint(p,false) end end
  for id,at in pairs(self.pending) do if os.clock()-at>4 then self.pending[id]=nil;if p then self:paint(p,false) end end end
  if not self.closing and (not near() or not storeOpen()) then self:close() end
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
 local CW,CH,GAP,PAD,TOP,STAGE=216,336,16,14,112,168
 local CARD_R=24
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
 -- (Owner, Dec 6: "the main thing needs a bar"; "MOST main ui in the game
 -- needs to have the patterned dot effect": the name and your cash ride a
 -- bar in the shop's blue, Flat.bar, dots at its ends.)
 local BAR_H=72
 local bar=Flat.bar(panel,Color3.fromRGB(70,160,240),{Name='Bar',Size=UDim2.new(1,-80,0,BAR_H),ZIndex=3})
 local title=Flat.barText(bar.root,'SHELL SHOP',40,{Name='Title',Position=UDim2.fromOffset(24,0),Size=UDim2.new(1,-200,1,-12)})
 local wallet=Flat.barText(bar.root,'$0',32,{Name='Wallet',TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-24,0,0),Size=UDim2.new(0,220,1,-12)})
 -- "Restocks in 4:32", under the bar.
 local timer=plain(panel,'',20,INK,{Name='Restock',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(2,BAR_H+6),Size=UDim2.new(1,0,0,26),ZIndex=3})
 local close=Flat.button(panel,{size=UDim2.fromOffset(72,BAR_H),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,FC.bone,4);x.Position=UDim2.new(.5,0,.5,-5);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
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
  -- (Owner, Dec 8: every shell is on the shelf; one you have not opened is
  -- a black shape, paint. Before, a shell that needed merged cores was off
  -- the shelf until you could merge.)
  local list={}
  for _,row in ipairs(self.rows) do
   row.cell.Visible=true
   table.insert(list,row)
  end
  local n=math.max(1,#list)
  -- (Dec 6: nine shells: past five they are two rows.)
  local narrow=v.X<v.Y or v.X<560
  local cols=narrow and 2 or (n>5 and math.ceil(n/2) or n)
  local lines=math.ceil(n/cols)
  local W,H=cols*CW+(cols-1)*GAP,TOP+lines*CH+(lines-1)*GAP
  panel.Size=UDim2.fromOffset(W,H)
  scale.Scale=math.min(1,(v.X-32)/W,(v.Y-32)/H)
  title.TextSize=narrow and 26 or 40
  wallet.Size=UDim2.new(0,narrow and 130 or 220,1,-12);wallet.TextSize=narrow and 22 or 32
  for i,row in ipairs(list) do
   row.base=UDim2.fromOffset(((i-1)%cols)*(CW+GAP),TOP+((i-1)//cols)*(CH+GAP))
   row.cell.Position=row.base
  end
 end
 -- (Owner, Dec 8: "cant buy first drone ... no message. i just click and
 -- nothing happens". A press that is turned away says why here, on the
 -- shop's own line under its bar (the HUD's notice sits under the shop),
 -- and in the Output ([Shell Shop]); a press that errors says so too.)
 local said=plain(panel,'',20,Color3.fromRGB(200,40,60),{Name='Said',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Right,
  AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-2,0,BAR_H+6),Size=UDim2.new(1,0,0,26),ZIndex=3})
 local saidSerial=0
 local function say(text)
  print('[Shell Shop] '..text)
  said.Text=text;saidSerial+=1
  local mine=saidSerial
  task.delay(3,function() if saidSerial==mine then said.Text='' end end)
  o.notify(text)
 end
 -- (The server's word on a press, MA_Notice, under the open shop too.)
 do
  local me=game:GetService('Players').LocalPlayer
  if me then me:GetAttributeChangedSignal('MA_Notice'):Connect(function()
   local text=me:GetAttribute('MA_Notice')
   if gui.Enabled and type(text)=='string' and text~='' then
    said.Text=text;saidSerial+=1
    local mine=saidSerial
    task.delay(3,function() if saidSerial==mine then said.Text='' end end)
   end
  end) end
 end
 local function buy(row)
  local p=o.profile();if not p then say('Your save has not loaded yet');return end
  local line=row.line
  if self.pending[line.id] then say('Buying…');return end
  if not near() then say('Walk back to the shop');shake(row.buy.root);return end
  local round=Shops.stockRound(now())
  local left,why=Shops.stockLeft(p,round,line.id)
  if left<1 then
   shake(row.buy.root)
   local before=why=='Locked' and Shops.stockBefore(line.id)
   say(before and ('Buy a '..before.title..' first') or why or 'Sold out');return
  end
  local price=Shops.stockPrice(p,line)
  -- (Owner, Dec 9: in stock, it can be paid in Robux: the prompt opens with
  -- BUY greyed and the gold Robux button.)
  if balance()<price and Shops.Robux.on(Shops.Robux.tierFor(price)) then self:ask(row,price,true);return end
  if balance()<price then
   shake(row.buy.root);shake(wallet)
   if o.audio then o.audio:play('geode_reject',nil,{level=.35}) end
   say('Need '..Flat.money(price-balance())..' more');return
  end
  -- (Owner, Dec 6: "should be confirm prompt after".)
  print('[Shell Shop] asking to buy '..line.id..' for '..price)
  self:ask(row,price)
 end
 local function press(row)
  local ok,err=pcall(buy,row)
  if not ok then warn('[Shell Shop] '..tostring(err));say('Could not buy: '..tostring(err):sub(1,60)) end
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
  -- (Soft, Dec 7: a rounded card; every layer in it takes the corner.)
  Flat.round(cell,CARD_R)
  local face=Flat.mesh(cell,'paper');cell.BackgroundColor3=PALE
  local grad=fnew('UIGradient',face,{Rotation=90,Color=fall(color)})
  local row={line=line,cell=cell,face=face,grad=grad,color=color,spin=0,seed=i*1.7,on=true,halftones={}}
  -- (Owner, Dec 6: "the thing holding the item viewport should have a
  -- border, more of the patterned dot effects": an ink border round the
  -- card, and the halftone in from both sides behind the shell, fading out
  -- before the words.)
  for k,side in ipairs({0,1}) do
   local dots=fnew('ImageLabel',cell,{Name='Halftone',BackgroundTransparency=1,Image=Flat.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(130,130),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.fromOffset(CW/2,STAGE+72),
    Rotation=k==2 and 180 or 0,ImageColor3=color:Lerp(WHITE,.6),ImageTransparency=.45,ZIndex=4,Active=false})
   Flat.round(dots,CARD_R)
   table.insert(row.halftones,dots)
   fnew('UIGradient',dots,{Rotation=k==2 and -90 or 90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.6,0),NumberSequenceKeypoint.new(1,1)})})
  end
  do
   local edge=fnew('Frame',cell,{Name='Border',BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),ZIndex=11,Active=false})
   Flat.round(edge,CARD_R-3)
   fnew('UIStroke',edge,{Thickness=2,Color=Flat.INK,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  end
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
   Flat.round(fx,CARD_R)
   row.life=fx
   local hub=fnew('Frame',fx,{Name='Beams',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(CW/2,36+STAGE/2),Size=UDim2.fromOffset(2,2)})
   local beams=2+line.tier
   local angle=R:NextNumber(0,180)
   for _=1,beams do
    angle+=180/beams*R:NextNumber(.55,1.45)
    local beam=fnew('Frame',hub,{Name='Beam',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(R:NextNumber(8,36),620),
     Rotation=angle,BackgroundColor3=WHITE,BorderSizePixel=0})
    -- (Owner, Dec 6: "make them a gradient where they are NOT colored in
    -- the middle -- only the ends": clear behind the shell, lit only out
    -- toward the card's edges.)
    local t=R:NextNumber(.6,.78)
    fnew('UIGradient',beam,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,t),NumberSequenceKeypoint.new(.08,t),
     NumberSequenceKeypoint.new(.31,1),NumberSequenceKeypoint.new(.69,1),NumberSequenceKeypoint.new(.92,t),NumberSequenceKeypoint.new(1,t)})})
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
  row.title=plain(cell,(line.title:gsub(' Shell$','')),32,WHITE,{Name='Title',Position=UDim2.fromOffset(PAD,STAGE+28),Size=UDim2.new(1,-PAD*2,0,36),ZIndex=8}) -- (bigger: owner, Dec 6)
  row.blurb=plain(cell,line.blurb,15,INK,{Name='Blurb',FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(PAD,STAGE+68),Size=UDim2.new(1,-PAD*2,0,34),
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
   b.Activated:Connect(function() press(row) end)
   -- (Owner, Dec 6: "money should not be red": one look whatever you hold;
   -- pressing a price you cannot pay shakes it and says how much more.)
   grad.Color=ColorSequence.new(INK,color:Lerp(Color3.new(0,0,0),.55))
   row.buy={root=b,label=label,set=function(text) if text then label.Text=text end end}
   -- (Agent playtest, Dec 9: the intro's "Buy your first shell" sends you
   -- here, and the first click lands on the shell, the card's biggest thing:
   -- nothing happened, as only the price took it. The whole card presses
   -- the same as its price while the price is there; it stays without a
   -- button's look.)
   local whole=fnew('TextButton',cell,{Name='Press',Text='',AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=7,Selectable=false})
   whole.Activated:Connect(function() if b.Visible then press(row) end end)
  end
  -- Why you cannot buy one that is there (locked, you have the most): plain words where the button was.
  row.why=plain(cell,'',17,INK,{Name='Why',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(0,1),
   Position=UDim2.new(0,PAD,1,-PAD),Size=UDim2.new(1,-PAD*2,0,44),TextWrapped=true,ZIndex=8,Visible=false})
  row.dim=fnew('Frame',cell,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(20,18,28),BackgroundTransparency=1,ZIndex=11,Active=false})
  Flat.round(row.dim,CARD_R)
  -- (A buy, a restock: the card flashes white.)
  row.flash=fnew('Frame',cell,{Name='Flash',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=12,Active=false})
  Flat.round(row.flash,CARD_R)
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
  Size=UDim2.fromOffset(384,292),BackgroundColor3=PALE,ZIndex=31,Selectable=false})
 Flat.round(askBox,28);Flat.hairline(askBox,1.5,INK,.75)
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
  local p=o.profile();if p and balance()<Shops.stockPrice(p,line) then o.notify('Need '..Flat.money(Shops.stockPrice(p,line)-balance())..' more');return end
  if not near() then o.notify('Walk back to the shop');return end
  if o.send(line.id,Shops.stockRound(now())) then self.pending[line.id]=os.clock();row.buy.set('···');print('[Shell Shop] sent '..line.id)
  else o.notify('Still saving, try again') end
 end})
 askYes.root.Name='Yes';askYes.root.Position=UDim2.fromOffset(148,136);askYes.root.ZIndex=32;askYes.label.ZIndex=34
 askYes.set('BUY',DEEP,Flat.ON_MESH.mint,true)
 -- Or in Robux (owner, Dec 9): the gold button under the two; Roblox's own
 -- prompt confirms it.
 local askRobux=Presentation.Robux.pill(askBox,UDim2.fromOffset(336,56),function()
  local row=asking
  askClose()
  if not row or self.pending[row.line.id] then return end
  if not near() then o.notify('Walk back to the shop');return end
  if o.robux and o.robux('Stock',row.line.id,Shops.stockRound(now())) then self.pending[row.line.id]=os.clock();row.buy.set('···')
  else o.notify('Still saving, try again') end
 end)
 askRobux.root.Position=UDim2.fromOffset(24,208);askRobux.root.ZIndex=32
 askVeil.Activated:Connect(askClose)
 function self:ask(row,price,short)
  asking=row
  askTitle.Text='Buy '..(row.line.title:gsub(' Shell$',''))..'?'
  askPrice.Text=Flat.money(price)
  if short then askYes.set('NEED '..Flat.money(price-balance()),FC.stone,FC.ash,false) else askYes.set('BUY',DEEP,Flat.ON_MESH.mint,true) end
  askRobux.show(Shops.Robux.tierFor(price),true)
  -- No Robux button (its product not made yet): the box ends under BUY and
  -- NO instead of leaving an empty band below them (playtest, Dec 9).
  askBox.Size=UDim2.fromOffset(384,askRobux.root.Visible and 292 or 216)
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
    -- (Owner, Dec 6: "give all the models a black outline too". A shell
    -- not yet open is a black shape with none: paint.)
    Bay.rim(row.view,(not row.hidden) and OUTLINE_INK or nil,0)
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
 -- A shell you have not opened (owner, Dec 8: "shells you have not unlcoked
 -- in the shell shop only show a completely black silloueete of the drone
 -- shape and not text. so suspense without knowing what it is"): one that
 -- waits on cores (Shops.stockShown) or, for a new start, on the shell
 -- before it (Shops.stockLocked). Its card is plain grey, no rarity, no
 -- light; the shell is drawn all black (the viewport's image tinted black)
 -- with no rim; no name, words, cores, stock or price. When it opens the
 -- card flashes and everything comes back.
 local SHADOW=Color3.fromRGB(176,174,182)
 local function hide(row,hidden)
  if row.hidden==hidden then return end
  local was=row.hidden
  row.hidden=hidden
  local color=hidden and SHADOW or row.color
  row.grad.Color=fall(color)
  for _,dots in ipairs(row.halftones) do dots.ImageColor3=color:Lerp(WHITE,.6);dots.Visible=not hidden end
  if row.life then row.life.Visible=not hidden end
  row.title.Visible=not hidden;row.blurb.Visible=not hidden
  if row.view then
   row.view.vp.ImageColor3=hidden and Color3.new(0,0,0) or WHITE
   Bay.rim(row.view,(not hidden) and OUTLINE_INK or nil,0)
  end
  if was==true and not hidden and gui.Enabled then flash(row);if o.audio then o.audio:play('sale_gem',nil,{level=.45}) end end
 end
 function self:paint(p)
  local round=Shops.stockRound(now())
  local merging=Shops.mergeOpen(p)
  for _,row in ipairs(self.rows) do
   local line=row.line
   local hidden=not Shops.stockShown(p,line) or Shops.stockLocked(p,line.id)
   hide(row,hidden)
   if hidden then
    row.cores.root.Visible=false;row.left.Text='';row.buy.root.Visible=false;row.why.Visible=false
    if row.dimmed~=false then row.dimmed=false;tween(row.dim,.3,{BackgroundTransparency=1}) end
    continue
   end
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
    local before=Shops.stockBefore(line.id)
    if before then whyText='BUY '..string.upper((before.title:gsub(' Shell$','')))..' FIRST' end
   end
   if not self.pending[line.id] then row.buy.set(on and Flat.money(price) or '') end
   row.buy.root.Visible=on
   local gone=why=='Not in stock' or why=='Sold out'
   row.why.Visible=not on and not gone
   row.why.Text=(on or gone) and '' or whyText
   -- (Nothing for you this round: the card goes grey, the shell faint.)
   if row.dimmed~=not on then
    row.dimmed=not on
    -- (Dimmed, not grey: its rarity's colour is still there.)
    tween(row.dim,.3,{BackgroundTransparency=on and 1 or .5})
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
    -- In the intro the next step ("Equip it at the drone bay") is under
    -- the open shop: close it once the buy has flashed (playtest, Dec 9).
    if type(game:GetService('Players').LocalPlayer:GetAttribute('MA_Tutorial'))=='number' then
     task.delay(.9,function() if gui.Enabled and not self.closing then self:close() end end)
    end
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
   -- (Only the cards on the shelf: a hidden one, such as a merged-core shell
   -- before you can merge, has no place yet, and reading it threw here on
   -- every open, skipping the click, the gamepad's first card and the touch
   -- controls stepping aside. Seen in play, Dec 7.)
   local k=0
   for _,row in ipairs(self.rows) do
    if row.cell.Visible and row.base then
     k+=1
     row.cell.Position=row.base+UDim2.fromOffset(0,32+k*8);tween(row.cell,.3+k*.05,{Position=row.base})
    end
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
 -- Each frame while it is open: the cards' beams turn and their motes drift.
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
   -- (The shell stands still: owner, Dec 6, "dont animate the viewports,
   -- it looks laggy". Its tilt is set once, when it is shown.)
   local v=row.view
   if v.aimed~=v.model then v.aimed=v.model;v.speed=0;Bay.turn(v,0,.34) end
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
 -- (Owner, Dec 6: "the main thing needs a bar": the name rides a bar in the
 -- shield's blue, Flat.bar, dots at its ends.)
 do
  local bar=Flat.bar(panel,Flat.VIVID.sky,{Name='Bar',Size=UDim2.new(1,-64,0,56),ZIndex=3})
  Flat.barText(bar.root,'SHIELD SHOP',30,{Name='Title',Position=UDim2.fromOffset(16,0),Size=UDim2.new(1,-24,1,-10)})
 end
 plain(panel,'Wild ground hurts. Drone cores power a shield over it.',20,INK,{Name='Why',FontFace=Flat.SANS_BOLD,TextWrapped=true,
  TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.fromOffset(1,62),Size=UDim2.new(1,0,0,52),ZIndex=3})
 local close=Flat.button(panel,{size=UDim2.fromOffset(56,56),color=FC.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=Flat.cross(close.root,FC.bone,3);x.Position=UDim2.new(.5,0,.5,-4);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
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
  Flat.round(row.swatch,'pill')
  row.name=plain(side,string.upper(info.ground or info.name),30,INK,{Position=UDim2.fromOffset(40,y),Size=UDim2.new(1,-40,0,40),ZIndex=4})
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
   -- (Playtest, Dec 6: "NOT ENOUGH CORES" gave no target. How many more.)
   local short=math.max(1,(need or 0)-have)
   act.set(not nextOre and 'EVERY AREA IS OPEN' or can and ('UNLOCK '..string.upper(D.ORES[nextOre].ground or D.ORES[nextOre].name)) or ('NEED '..short..' MORE '..(short==1 and 'CORE' or 'CORES')))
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
  word.Text=string.upper(info.ground or info.name);word.TextColor3=WHITE;Flat.shine(word,color:Lerp(WHITE,.15))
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
  -- You step out of the picture while it is over the map (playtest, Dec 9:
  -- your own hat covered a corner of it), and back on closing.
  local me=game:GetService('Players').LocalPlayer.Character
  if on and me then
   self.hiddenMe=self.hiddenMe or {}
   for _,part in ipairs(me:GetDescendants()) do
    if (part:IsA('BasePart') or part:IsA('Decal')) and self.hiddenMe[part]==nil then
     self.hiddenMe[part]=part.LocalTransparencyModifier;part.LocalTransparencyModifier=1
    end
   end
  elseif not on and self.hiddenMe then
   for part,was in pairs(self.hiddenMe) do if part.Parent then part.LocalTransparencyModifier=was end end
   self.hiddenMe=nil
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
  -- (Not through the intro: the Shield Shop is grey and shut then, and its
  -- map in colour was the one bright thing on the deck. First look, Dec 10.)
  if type(game:GetService('Players').LocalPlayer:GetAttribute('MA_Tutorial'))=='number' then
   if self.holo then self.holo:Destroy();self.holo=nil;self.builtFor=nil end
  elseif not (self.holo and self.holo.Parent) and p and build() then self.shownOpen=self.shownOpen or Shops.areas(p);self:paint(p) end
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
