-- The looks of ore modifiers (owner, Nov 28: "each effect should come with
-- particle effects, glows, outlines, and auras that stack. additionally each
-- modifier should have a shorthand ui icon for it, and the final odds of the
-- ore too"). Client only; OreModFX(Mods) returns the module (Mods is
-- OreMods). Used on a geode while it is pulled (GemNodeView) and on the ore
-- it becomes (PickupView).
--
-- On a part, for every modifier it has (they stack):
--  * particles in that modifier's own style (sparks, frost, ash, wind ...);
--  * an aura: an egg of moving force field in its colour round the part,
--    each one a little bigger than the last (up to AURAS of them);
--  * the glow (a light) and the outline (a Highlight, the rarest's colour)
--    grow with how many it has.
-- A new modifier lands with a flash and a burst of its particles.
--
-- Icons: a flat square tile in the modifier's colour with its two letters
-- (Mods.LIST short), and a label of tiles over "1 in N" for an ore.
return function(Mods)
 local FX={}
 FX.Mods=Mods
 local TweenService=game:GetService('TweenService')
 local SPARKLE='rbxasset://textures/particles/sparkles_main.dds'
 local SMOKE='rbxasset://textures/particles/smoke_main.dds'
 local WHITE=Color3.new(1,1,1)
 local INK=Color3.fromRGB(34,24,44) -- Flat.INK
 FX.AURAS=4
 local function seq(points)
  local k={}
  for i,v in ipairs(points) do table.insert(k,NumberSequenceKeypoint.new((i-1)/math.max(1,#points-1),v)) end
  return NumberSequence.new(k)
 end
 -- Particle styles: texture, rate, sizes, life, speed, spread, pull, drag,
 -- light emission, transparency, streaks, spin.
 local STYLES={
  spark={tex=SPARKLE,rate=16,size={.32,.1,0},life={.12,.3},speed={7,14},spread=180,drag=5,emit=1,streak=true},
  heavy={tex=SMOKE,rate=4,size={.5,1.6},life={.9,1.6},speed={.4,1.2},spread=180,accel=Vector3.new(0,1.2,0),drag=1,emit=.15,trans={.55,.8,1}},
  frost={tex=SPARKLE,rate=10,size={0,.28,.1},life={1.2,2.2},speed={.4,1.6},spread=180,accel=Vector3.new(0,-.8,0),drag=1,emit=.8,spin=true},
  ash={tex=SMOKE,rate=8,size={.15,.35},life={1.4,2.2},speed={.2,.8},spread=180,accel=Vector3.new(0,-2.2,0),drag=.5,emit=0,trans={.35,.6,1}},
  rime={tex=SPARKLE,rate=9,size={0,.4,0},life={.4,.9},speed={0,.4},spread=180,emit=1},
  ion={tex=SPARKLE,rate=18,size={.2,0},life={.25,.5},speed={5,9},spread=180,drag=2,emit=1,streak=true},
  aurora={tex=SMOKE,rate=5,size={.8,2.4},life={1.6,2.6},speed={.6,1.4},spread=35,accel=Vector3.new(0,2.4,0),drag=.6,emit=1,trans={.8,.65,1}},
  wind={tex=SMOKE,rate=10,size={.25,.9},life={.35,.7},speed={9,15},spread=12,drag=1,emit=.2,trans={.55,1},streak=true},
  flawless={tex=SPARKLE,rate=7,size={0,.6,0},life={.5,.9},speed={0,.2},spread=180,emit=1,spin=true},
  prism={tex=SPARKLE,rate=20,size={.36,0},life={.6,1.2},speed={1,4},spread=180,drag=1,emit=1,rainbow=true,spin=true},
 }
 local RAINBOW=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,96,120)),ColorSequenceKeypoint.new(.2,Color3.fromRGB(255,190,80)),
  ColorSequenceKeypoint.new(.4,Color3.fromRGB(250,250,110)),ColorSequenceKeypoint.new(.6,Color3.fromRGB(110,240,150)),
  ColorSequenceKeypoint.new(.8,Color3.fromRGB(110,170,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(210,120,255))})
 local function emitterFor(m,scale)
  local s=STYLES[m.fx] or STYLES.spark
  local color=Mods.color(m)
  local e=Instance.new('ParticleEmitter');e.Name='Mod'..m.name
  e.Texture=s.tex;e.Rate=s.rate*math.clamp(scale,.8,2.4);e.LightEmission=s.emit or .5;e.LightInfluence=1-(s.emit or .5)
  e.Color=s.rainbow and RAINBOW or ColorSequence.new(WHITE:Lerp(color,.35),color)
  local size={}
  for i,v in ipairs(s.size) do size[i]=v*math.clamp(scale,.8,2) end
  e.Size=seq(size)
  e.Transparency=s.trans and seq(s.trans) or seq({0,0,1})
  e.Lifetime=NumberRange.new(s.life[1],s.life[2]);e.Speed=NumberRange.new(s.speed[1],s.speed[2])
  e.SpreadAngle=Vector2.new(s.spread,s.spread);e.Drag=s.drag or 0
  if s.accel then e.Acceleration=s.accel end
  if s.streak then e.Orientation=Enum.ParticleOrientation.VelocityParallel;e.Squash=NumberSequence.new(-1.6) end
  if s.spin then e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-140,140) end
  return e
 end
 -- The looks of `mask` on `part`. o: size (the part's drawn size, defaults
 -- to part.Size). Returns a handle: set(mask) to change it (a new modifier
 -- lands with a flash), destroy().
 function FX.attach(part,mask,o)
  o=o or {}
  local h={part=part,mask=-1,emitters={},auras={},tweens={}}
  local size=o.size or part.Size
  local scale=math.max(size.X,size.Y,size.Z)/3
  local light=Instance.new('PointLight');light.Name='ModGlow';light.Shadows=false;light.Brightness=0;light.Range=8;light.Enabled=false;light.Parent=part
  local outline=Instance.new('Highlight');outline.Name='ModOutline';outline.Adornee=part;outline.DepthMode=Enum.HighlightDepthMode.Occluded
  outline.FillTransparency=1;outline.OutlineTransparency=1;outline.Enabled=false;outline.Parent=part
  h.light=light;h.outline=outline
  local function clear()
   for _,e in ipairs(h.emitters) do e:Destroy() end
   for _,t in ipairs(h.tweens) do t:Cancel() end
   for _,a in ipairs(h.auras) do a:Destroy() end
   h.emitters,h.auras,h.tweens={},{},{}
  end
  function h.set(newMask)
   if newMask==h.mask then return end
   local added=h.mask>=0 and bit32.band(newMask,bit32.bnot(h.mask)) or 0
   h.mask=newMask
   clear()
   local mods=Mods.ofMask(newMask)
   local n=#mods
   light.Enabled=n>0;outline.Enabled=n>0
   if n==0 then return end
   -- Glow: the mean of their colours, brighter and wider with each.
   local r,g,b=0,0,0
   for _,m in ipairs(mods) do local c=Mods.color(m);r+=c.R;g+=c.G;b+=c.B end
   local mean=Color3.new(r/n,g/n,b/n)
   light.Color=mean;light.Brightness=1.2+.7*n;light.Range=size.Magnitude*.9+5+2.5*n
   -- Outline: the rarest one's colour (the list runs common to rare).
   local rarest=Mods.color(mods[n])
   outline.OutlineColor=rarest;outline.FillColor=rarest
   outline.OutlineTransparency=math.max(0,.35-.08*n);outline.FillTransparency=math.clamp(.94-.04*n,.75,.94)
   for i,m in ipairs(mods) do
    local e=emitterFor(m,scale);e.Parent=part;table.insert(h.emitters,e)
    -- Auras: the rarest few, each egg a little bigger than the last.
    if i>n-FX.AURAS then
     local k=n-i -- 0 for the rarest (innermost)
     local aura=Instance.new('Part');aura.Name='ModAura';aura.Anchored=false;aura.Massless=true;aura.CanCollide=false;aura.CanQuery=false;aura.CanTouch=false
     aura.CastShadow=false;aura.Material=Enum.Material.ForceField;aura.Color=Mods.color(m);aura.Transparency=0
     aura:SetAttribute('NoStuds',true)
     local grow=1.18+.16*k
     aura.Size=size*grow;aura.CFrame=part.CFrame
     local egg=Instance.new('SpecialMesh');egg.MeshType=Enum.MeshType.Sphere;egg.Parent=aura
     local weld=Instance.new('WeldConstraint');weld.Part0=part;weld.Part1=aura;weld.Parent=aura
     aura.Parent=part
     local t=TweenService:Create(egg,TweenInfo.new(.9+.25*k,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Scale=Vector3.one*1.07})
     t:Play();table.insert(h.tweens,t);table.insert(h.auras,aura)
    end
   end
   -- The one that just landed: a flash and a burst of its own particles.
   if added~=0 then
    for _,e in ipairs(h.emitters) do
     local m=Mods.BY_BIT[added]
     if m and e.Name=='Mod'..m.name then e:Emit(math.floor(24*math.clamp(scale,1,2))) end
    end
    light.Brightness+=6
    local t=TweenService:Create(light,TweenInfo.new(.6,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=1.2+.7*n})
    t:Play()
   end
  end
  function h.destroy()
   clear();light:Destroy();outline:Destroy()
  end
  h.set(mask or 0)
  return h
 end
 -- Words on the world: heavy, outlined in ink, no box (Nov 28, vivid; the
 -- same as Flat.label, kept here so the pickup's label needs nothing else).
 local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
 function FX.word(parent,text,size,color)
  local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1);label.FontFace=HEAVY
  label.TextSize=size;label.TextColor3=color or WHITE;label.Text=text
  local ink=Instance.new('UIStroke');ink.Name='Ink';ink.Color=INK;ink.Thickness=math.max(1.25,size/16);ink.Transparency=.12
  ink.LineJoinMode=Enum.LineJoinMode.Round;ink.Parent=label
  label.Parent=parent
  return label
 end
 -- A square tile: the modifier's strong colour (a still mesh gradient in it
 -- when FX.flat is set), its two letters in white, outlined.
 function FX.tile(parent,m,px)
  local tile=Instance.new('Frame');tile.Name='ModTile'..m.name;tile.BorderSizePixel=0;tile.BackgroundColor3=Mods.color(m)
  tile.Size=UDim2.fromOffset(px,px)
  if FX.flat and px>=28 then pcall(FX.flat.vivid,tile,Mods.color(m),true) end
  local label=FX.word(tile,m.short,math.floor(px*.46),WHITE);label.ZIndex=tile.ZIndex+2
  tile.Parent=parent
  return tile
 end
 -- "1 in N" as a word in its rarity tier's colour (OreMods.tier).
 function FX.odds(parent,n,size)
  local label=FX.word(parent,Mods.oddsText(n),size,WHITE)
  local color,rainbow=Mods.tierColor(n)
  label.TextColor3=color
  if rainbow and FX.flat then FX.flat.rainbow(label) end
  return label
 end
 -- Over an ore: its modifiers' tiles in a row and its odds under them.
 function FX.label(adornee,mask,odds)
  local mods=Mods.ofMask(mask)
  if #mods==0 then return nil end
  local gui=Instance.new('BillboardGui');gui.Name='OreModLabel';gui.Adornee=adornee;gui.AlwaysOnTop=true;gui.LightInfluence=0
  gui.Size=UDim2.fromOffset(math.max(140,#mods*32+8),64);gui.StudsOffsetWorldSpace=Vector3.new(0,adornee.Size.Y*.5+1.8,0);gui.MaxDistance=90
  local row=Instance.new('Frame');row.BackgroundTransparency=1;row.Size=UDim2.new(1,0,0,28);row.Parent=gui
  local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.HorizontalAlignment=Enum.HorizontalAlignment.Center
  list.Padding=UDim.new(0,4);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=row
  for i,m in ipairs(mods) do FX.tile(row,m,28).LayoutOrder=#mods-i end
  if odds and odds>1 then
   local holder=Instance.new('Frame');holder.BackgroundTransparency=1;holder.Position=UDim2.fromOffset(0,32);holder.Size=UDim2.new(1,0,0,30);holder.Parent=gui
   FX.odds(holder,odds,24)
  end
  gui.Parent=adornee
  return gui
 end
 -- The catch card (Fish It holds the catch over your head: the fish, "1 in
 -- N" in its rarity colour, its name and weight; Throw Food For Animals
 -- stacks name, size and value): over a pulled ore for a few seconds after
 -- it lands, then it settles into the small label (FX.label). No box: the
 -- ore's name big and lit in its colour, its modifier tiles, its odds in the
 -- tier colour, its weight and what it sells for. info: name, kg, value,
 -- odds, color, stars and starMax (owner, Nov 28 latest: "the final ui
 -- should show the stars and all the modifiers": the stars your drones gave
 -- over the name, gold, the ones missed hollow). Returns the BillboardGui.
 function FX.catch(adornee,mask,info)
  local F=FX.flat
  local mods=Mods.ofMask(mask)
  local gui=Instance.new('BillboardGui');gui.Name='OreCatch';gui.Adornee=adornee;gui.AlwaysOnTop=true;gui.LightInfluence=0
  gui.Size=UDim2.fromOffset(380,176);gui.StudsOffsetWorldSpace=Vector3.new(0,adornee.Size.Y*.5+3.4,0);gui.MaxDistance=160
  local root=Instance.new('Frame');root.Name='Card';root.BackgroundTransparency=1;root.AnchorPoint=Vector2.new(.5,1)
  root.Position=UDim2.fromScale(.5,1);root.Size=UDim2.fromScale(1,1);root.Parent=gui
  local pop=Instance.new('UIScale');pop.Scale=.25;pop.Parent=root
  local y=0
  local function line(h)
   local holder=Instance.new('Frame');holder.BackgroundTransparency=1;holder.Position=UDim2.fromOffset(0,y);holder.Size=UDim2.new(1,0,0,h);holder.Parent=root
   y+=h+4
   return holder
  end
  local starMax=math.clamp(math.floor(tonumber(info.starMax) or 0),0,12)
  if starMax>0 then
   local row=line(38)
   local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.HorizontalAlignment=Enum.HorizontalAlignment.Center
   list.Padding=UDim.new(0,2);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=row
   local given=math.clamp(math.floor(tonumber(info.stars) or 0),0,starMax)
   for i=1,starMax do
    local holder=Instance.new('Frame');holder.BackgroundTransparency=1;holder.Size=UDim2.fromOffset(38,38);holder.LayoutOrder=i;holder.Parent=row
    local star=FX.word(holder,'★',36,i<=given and WHITE or Color3.fromRGB(58,50,76))
    if i<=given then
     local grad=Instance.new('UIGradient');grad.Rotation=90
     grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,244,214)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(255,214,120)),ColorSequenceKeypoint.new(1,Color3.fromRGB(255,184,40))})
     grad.Parent=star
    else
     star.TextTransparency=.1
     local ink=star:FindFirstChild('Ink');if ink then ink.Color=Color3.fromRGB(246,242,255);ink.Transparency=.45 end
    end
   end
  end
  local name=FX.word(line(48),string.upper(info.name or 'Ore'),44,WHITE)
  if F and info.color then F.shine(name,info.color) end
  if #mods>0 then
   local row=line(30)
   local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.HorizontalAlignment=Enum.HorizontalAlignment.Center
   list.Padding=UDim.new(0,4);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=row
   for i,m in ipairs(mods) do FX.tile(row,m,30).LayoutOrder=#mods-i end
  end
  if info.odds and info.odds>1 then FX.odds(line(34),info.odds,30) end
  -- Weight in white, value in cash gold.
  local money=F and F.money and F.money(info.value or 0) or ('$'..tostring(math.floor(info.value or 0)))
  local facts=FX.word(line(28),'',24,WHITE);facts.RichText=true
  facts.Text=string.format('%.1f kg  <font color="#FFCC33">%s</font>',info.kg or 0,money)
  -- (Sized to what it holds; the card grows up from its foot.)
  gui.Size=UDim2.fromOffset(380,y)
  gui.Parent=adornee
  TweenService:Create(pop,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
  return gui
 end
 return FX
end
