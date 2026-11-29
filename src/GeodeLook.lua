-- What each modifier does to the geode itself while you pull it (owner,
-- Nov 28: "for each modifer show something that happens to the rock (for
-- example size modifiers should change the size of the rock (there should
-- be various outlines and effects, just more fun)"). Client only; part of
-- GemNodeView (GeodeLook(GV, Mods) adds the methods). OreModFX still puts
-- its particles, glow and auras on the crystal inside; this is the whole
-- rock you are pulling, shell and all, from the moment its roll lands
-- (GV:modsShown) until it lands as the ore.
--
--  * An outline round the whole geode (one Highlight on its model) in the
--    rarest modifier's colour, flashing as each one lands and, with two or
--    more, stepping through all their colours; a rainbow for Prismatic.
--  * heavy (Big, Massive, Titan): it grows (OreMods.sizeOf), springing past
--    and back, with a thud, dust and the ground heaving round it.
--  * frost (Frosted): the shell frosts over from the top down, ice pale.
--  * rime (Rimed): ice-teal icicles grow down from its lower rim.
--  * ash (Ashen): the shell chars dark from the top down; smoke rises.
--  * spark (Charged): bolts of lightning crack off it now and then, the
--    outline flickering yellow with each.
--  * ion (Ionized): three bright electrons orbit it, trailing light.
--  * aurora (Aurora): a ring of green-to-violet lights circles it, rising
--    and falling.
--  * wind (Windswept): it sways in a wind.
--  * flawless (Flawless): the shell turns a glossy pearl white.
--  * prism (Prismatic): the outline runs the rainbow.
-- The ore it becomes is drawn at the same size (PickupView, OreMods.sizeOf).
-- Since Nov 28 latest they land one by one on the landed rock (one a star,
-- GemNodes.revealAt), not during the pull; in the air it cycles through
-- sizes, outlines and effects first (GV:lookCycle).
return function(GV,Mods)
 local TweenService=game:GetService('TweenService')
 local WHITE=Color3.new(1,1,1)
 local TINT={frost={color=Color3.fromRGB(200,236,255),k=.72,material=Enum.Material.Ice},
  ash={color=Color3.fromRGB(52,48,58),k=.82},flawless={color=Color3.fromRGB(250,248,255),k=.88,reflect=.22}}
 local RAINBOW={Color3.fromRGB(255,92,120),Color3.fromRGB(255,190,64),Color3.fromRGB(250,246,96),Color3.fromRGB(96,236,140),
  Color3.fromRGB(96,170,255),Color3.fromRGB(206,112,255)}
 local function rainbowAt(t)
  t=t%1
  local n=#RAINBOW;local f=t*n;local i=math.floor(f)
  return RAINBOW[i%n+1]:Lerp(RAINBOW[(i+1)%n+1],f-i)
 end
 local function neon(parent,name,color,size)
  local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Material=Enum.Material.Neon;p.Color=color;p.Size=size;p:SetAttribute('NoStuds',true);p.Parent=parent
  return p
 end

 -- The geode drawn `s` times its size: crystal, glow, core and every shell
 -- piece and crack (their places scale in GV:place).
 function GV:setScale(rec,s)
  local B=rec.base
  if not B then
   B={gem=rec.gem and rec.gem.Size,core=rec.core and rec.core.Size,inner=rec.inner and rec.inner.Size}
   for _,pc in ipairs(rec.pieces) do
    pc.size0=pc.part.Size
    for _,c in ipairs(pc.cracks) do c.size0=c.part.Size end
   end
   rec.base=B
  end
  rec.scale=s
  if rec.gem and B.gem then
   rec.gem.Size=B.gem*s
   local gems=self.ctx.gems
   if gems and gems.update then pcall(gems.update,rec.gem,1) end
  end
  if rec.core and B.core then rec.core.Size=B.core*s end
  if rec.inner and B.inner then rec.inner.Size=B.inner*s end
  for _,pc in ipairs(rec.pieces) do
   if not pc.gone and pc.size0 then
    pc.part.Size=pc.size0*s
    for _,c in ipairs(pc.cracks) do if c.size0 then c.part.Size=c.size0*s end end
   end
  end
 end

 -- One frame of its looks (from GV:step and GV:stepFlight, after it is
 -- placed): `mask` the modifiers it shows now.
 function GV:lookStep(rec,clock,dt,mask)
  if not rec.gem or not rec.model then return end
  dt=math.min(dt or 1/60,1/20)
  local L=rec.look
  if not L then
   L={mask=0,scale=rec.scale or 1,scaleV=0,extras={},next=0,cycle=0}
   rec.look=L
  end
  local reduced=self:reduced()
  if mask~=L.mask then
   -- (Its first: the size springs from where it is drawn now.)
   if L.mask==0 then L.scale=rec.scale or 1;L.scaleV=0 end
   local added=bit32.band(mask,bit32.bnot(L.mask))
   L.mask=mask
   for _,m in ipairs(Mods.ofMask(added)) do self:lookLand(rec,m,clock) end
  end
  if L.mask==0 then return end
  local mods=Mods.ofMask(L.mask)
  -- Size: a spring to its size, past it and back (heavy ones).
  local goal=Mods.sizeOf and Mods.sizeOf(L.mask) or 1
  if reduced then L.scale=goal;L.scaleV=0
  else
   L.scaleV+=((goal-L.scale)*150-L.scaleV*10)*dt;L.scale+=L.scaleV*dt
  end
  if math.abs(L.scale-(rec.scale or 1))>.002 then self:setScale(rec,L.scale) end
  -- (OreModFX's auras are sized to the crystal: redone once it has grown.)
  if rec.modFX and math.abs(L.scale-goal)<.01 and math.abs((L.fxScale or 1)-goal)>.01 then
   L.fxScale=goal
   rec.modFX.destroy();rec.modFX=self.ModFX.attach(rec.gem,L.mask,{size=rec.gem.Size})
  end
  -- Tints: each shell piece eases to its colour, top first.
  if L.tintAt then
   local any=false
   for _,pc in ipairs(rec.pieces) do
    if not pc.gone and pc.tint then
     local u=math.clamp((clock-L.tintAt-(1-pc.normal.Y)*.3)/.5,0,1)
     if u<1 then any=true end
     pc.part.Color=pc.color0:Lerp(pc.tint,u)
    end
   end
   if not any then L.tintAt=nil end
  end
  -- The outline: the rarest's colour, or stepping through all of them, or
  -- the rainbow; a flash as one lands, a flicker with each bolt.
  local hl=L.outline
  if hl then
   local prism=bit32.btest(L.mask,2048)
   local color
   if prism then color=rainbowAt(clock*.4)
   elseif #mods>1 then
    local f=(clock*.7)%#mods
    local i=math.floor(f)
    color=Mods.color(mods[i+1]):Lerp(Mods.color(mods[(i+1)%#mods+1]),math.clamp((f-i-.7)/.3,0,1))
   else color=Mods.color(mods[1]) end
   local flash=math.max(0,1-(clock-(L.flashAt or -10))/.6)
   hl.OutlineColor=color:Lerp(WHITE,flash*.7);hl.FillColor=color
   hl.OutlineTransparency=0
   hl.FillTransparency=.9-.5*flash
  end
  -- Extras follow the geode (its frame and size).
  local frame=rec.frame or rec.part.CFrame
  local s=L.scale
  local r=rec.r*s
  for i=#L.extras,1,-1 do
   local x=L.extras[i]
   if not x.part.Parent then table.remove(L.extras,i)
   elseif x.kind=='icicle' then
    local u=reduced and 1 or math.clamp((clock-x.born)/.45,0,1)
    local len=x.len*s*(1-(1-u)^3)
    x.part.Size=Vector3.new(x.w*s,math.max(.05,len),x.w*s)
    x.part.CFrame=CFrame.new(frame*(x.at*s))*CFrame.new(0,-len*.5,0)
   elseif x.kind=='electron' then
    local a=clock*x.speed+x.phase
    local p=Vector3.new(math.cos(a),0,math.sin(a))*r*1.55
    p=CFrame.fromAxisAngle(x.axis,x.tilt):VectorToWorldSpace(p)
    x.part.CFrame=CFrame.new(frame.Position+p)
   elseif x.kind=='light' then
    local a=clock*.9+x.phase
    local p=Vector3.new(math.cos(a)*r*1.5,math.sin(clock*2.2+x.phase*3)*r*.25+r*.35,math.sin(a)*r*1.5)
    x.part.CFrame=CFrame.new(frame.Position+p)*CFrame.Angles(0,-a,0)
    x.part.Color=x.c0:Lerp(x.c1,.5+.5*math.sin(clock*1.6+x.phase))
   elseif x.kind=='bolt' then
    if clock>x.die then x.part:Destroy();table.remove(L.extras,i) end
   end
  end
  -- Bolts now and then (Charged).
  if bit32.btest(L.mask,2) and not reduced and clock>=L.next then
   L.next=clock+math.random()*1.2+.5
   self:lookBolt(rec,clock)
  end
  -- Smoke from a charred one (Ashen).
  if L.smoke then L.smoke.Enabled=not reduced end
 end

 -- A bolt of lightning off the shell: a zigzag of thin neon, gone in a
 -- blink, the outline flashing yellow.
 function GV:lookBolt(rec,clock)
  local L=rec.look
  local frame=rec.frame or rec.part.CFrame
  local r=rec.r*(L.scale or 1)
  local R=Random.new()
  local dir=R:NextUnitVector();dir=Vector3.new(dir.X,math.abs(dir.Y)*.6+.2,dir.Z).Unit
  local a=frame.Position+dir*r*.9
  local b=a+(dir+R:NextUnitVector()*.5).Unit*r*R:NextNumber(1.2,2)
  local last=a
  for k=1,4 do
   local p=a:Lerp(b,k/4)+(k<4 and R:NextUnitVector()*r*.18 or Vector3.zero)
   local seg=neon(self.folder,'GeodeBolt',Color3.fromRGB(255,240,120),Vector3.new(.08,.08,(p-last).Magnitude))
   seg.CFrame=CFrame.lookAt((p+last)/2,p)
   table.insert(L.extras,{kind='bolt',part=seg,die=clock+.09})
   last=p
  end
  L.flashAt=clock
  local audio=self.ctx.audio
  if audio then audio:play('crystal_electric',frame.Position,{level=.6,pitch=1+R:NextNumber(0,.4)}) end
 end

 -- One modifier landing on the geode: its change, and a flash.
 function GV:lookLand(rec,m,clock)
  local L=rec.look
  local reduced=self:reduced()
  local frame=rec.frame or rec.part.CFrame
  local at=frame.Position
  local audio=self.ctx.audio
  L.flashAt=clock
  if not L.outline then
   local hl=Instance.new('Highlight');hl.Name='GeodeOutline';hl.Adornee=rec.model;hl.DepthMode=Enum.HighlightDepthMode.Occluded
   hl.OutlineTransparency=0;hl.FillTransparency=.9;hl.Parent=rec.model
   L.outline=hl
  end
  local fx=m.fx
  local R=Random.new()
  if fx=='heavy' then
   -- It grows (lookStep springs it): a thud, dust, the ground heaves.
   if audio then audio:play('wx_rock_land',at,{level=.8,pitch=.75});audio:play('flag_dirt',at,{level=.6,pitch=.8}) end
   if rec.dust and not reduced then rec.dust:Emit(24) end
   self:heave(rec,.8+.3*(Mods.sizeOf(m.bit)-1))
   self:kick(rec,.2,.6)
  elseif TINT[fx] then
   local T=TINT[fx]
   L.tintAt=clock
   for _,pc in ipairs(rec.pieces) do
    if not pc.gone then
     pc.color0=pc.part.Color
     pc.tint=pc.color0:Lerp(T.color,T.k)
     if T.material then pc.part.Material=T.material end
     if T.reflect then pc.part.Reflectance=T.reflect end
    end
   end
   if fx=='ash' then
    local e=Instance.new('ParticleEmitter');e.Name='GeodeSmoke';e.Texture='rbxasset://textures/particles/smoke_main.dds'
    e.Color=ColorSequence.new(Color3.fromRGB(90,84,96),Color3.fromRGB(150,144,156));e.LightInfluence=1;e.LightEmission=0
    e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,rec.r*.4),NumberSequenceKeypoint.new(1,rec.r*1.6)})
    e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)})
    e.Lifetime=NumberRange.new(1.6,2.6);e.Rate=5;e.Speed=NumberRange.new(1,2.5);e.SpreadAngle=Vector2.new(25,25)
    e.Acceleration=Vector3.new(0,2,0);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-30,30);e.Parent=rec.core
    L.smoke=e
    if audio then audio:play('flag_dirt',at,{level=.5,pitch=.7}) end
   elseif fx=='frost' then
    if audio then audio:play('crystal_release_tink',at,{level=.7,pitch=1.1});audio:play('crystal_snap',at,{level=.5,pitch=1.3}) end
   else
    if audio then audio:play('gem_reveal',at,{level=.5,pitch=1.4}) end
   end
  elseif fx=='rime' then
   -- Icicles round its lower rim, each growing down.
   local n=9
   for k=1,n do
    local a=k/n*math.pi*2+R:NextNumber(-.2,.2)
    local dirLocal=Vector3.new(math.cos(a)*.78,-.35,math.sin(a)*.78)
    local ice=neon(self.folder,'GeodeIcicle',Color3.fromRGB(150,240,236),Vector3.new(.1,.1,.1))
    ice.Material=Enum.Material.Glass;ice.Transparency=.15
    table.insert(L.extras,{kind='icicle',part=ice,at=dirLocal*rec.r,len=rec.r*R:NextNumber(.4,.75),w=rec.r*.09,born=clock+k*.03})
   end
   if audio then audio:play('crystal_release_tink',at,{level=.7,pitch=1.3}) end
  elseif fx=='spark' then
   for _=1,3 do self:lookBolt(rec,clock) end
   L.next=clock+.6
  elseif fx=='ion' then
   for k=1,3 do
    local e=neon(self.folder,'GeodeElectron',Color3.fromRGB(196,160,255),Vector3.one*math.max(.18,rec.r*.12))
    e.Shape=Enum.PartType.Ball
    local a0=Instance.new('Attachment');a0.Position=Vector3.new(0,.08,0);a0.Parent=e
    local a1=Instance.new('Attachment');a1.Position=Vector3.new(0,-.08,0);a1.Parent=e
    local trail=Instance.new('Trail');trail.Attachment0=a0;trail.Attachment1=a1;trail.Lifetime=.35;trail.LightEmission=1
    trail.Color=ColorSequence.new(Color3.fromRGB(200,170,255),Color3.fromRGB(140,96,255))
    trail.Transparency=NumberSequence.new(.2,1);trail.WidthScale=NumberSequence.new(1,0);trail.FaceCamera=true;trail.Parent=e
    table.insert(L.extras,{kind='electron',part=e,speed=4.5+k*.6,phase=k*2.1,axis=Vector3.new(math.cos(k*2.1),0,math.sin(k*2.1)),tilt=.35+.3*k})
   end
   if audio then audio:play('crystal_electric',at,{level=.7,pitch=.9}) end
  elseif fx=='aurora' then
   for k=1,10 do
    local c0=k%2==0 and Color3.fromRGB(40,230,140) or Color3.fromRGB(0,222,214)
    local light=neon(self.folder,'GeodeAurora',c0,Vector3.new(rec.r*.22,rec.r*.5,rec.r*.06))
    light.Transparency=.25
    table.insert(L.extras,{kind='light',part=light,phase=k/10*math.pi*2,c0=c0,c1=Color3.fromRGB(170,110,255)})
   end
   if audio then audio:play('pack_open',at,{level=.6,pitch=1.2}) end
  elseif fx=='wind' then
   L.sway=true
   if audio then audio:play('jav_whoosh',at,{level=.6,pitch=1.1}) end
  elseif fx=='prism' then
   if audio then audio:play('gem_reveal',at,{level=.7,pitch=1.5}) end
  end
 end
 -- In the air (owner, Nov 28 latest: "in the air it cycles through various
 -- sizes and outlines and effects"): like a slot machine, a quick pick of
 -- one modifier after another, slowing as it comes down (u: 0 .. 1 of the
 -- flight): springing to a size, its outline and a flash in that colour, a
 -- burst of sparkles in it, a tick; a bolt now and then.
 local SIZES={.82,1,1.18,1.36,1.6}
 function GV:lookCycle(rec,clock,dt,u)
  if not rec.gem or not rec.model then return end
  local C=rec.cycle
  if not C then
   C={next=clock,scale=rec.scale or 1,scaleV=0,goal=1,color=WHITE,flashAt=clock}
   rec.cycle=C
   local hl=Instance.new('Highlight');hl.Name='GeodeCycle';hl.Adornee=rec.model;hl.DepthMode=Enum.HighlightDepthMode.Occluded
   hl.OutlineTransparency=0;hl.FillTransparency=1;hl.Parent=rec.model
   C.hl=hl
   local e=Instance.new('ParticleEmitter');e.Name='CycleBurst';e.Texture='rbxasset://textures/particles/sparkles_main.dds';e.Rate=0
   e.LightEmission=1;e.LightInfluence=0;e.Brightness=2;e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.4),NumberSequenceKeypoint.new(1,0)})
   e.Lifetime=NumberRange.new(.25,.5);e.Speed=NumberRange.new(6,14);e.SpreadAngle=Vector2.new(180,180);e.Drag=4
   e.Shape=Enum.ParticleEmitterShape.Sphere;e.Parent=rec.core
   C.burst=e
  end
  local reduced=self:reduced()
  if clock>=C.next then
   -- (Fast at first, dragging as it comes down.)
   C.next=clock+.07+.3*u*u
   local m=Mods.LIST[math.random(1,#Mods.LIST)]
   if m==C.mod then m=Mods.LIST[(m.index%#Mods.LIST)+1] end
   C.mod=m
   C.color=Mods.color(m);C.flashAt=clock
   local goal=SIZES[math.random(1,#SIZES)]
   if goal==C.goal then goal=SIZES[(table.find(SIZES,goal) or 1)%#SIZES+1] end
   C.goal=goal
   if C.burst and not reduced then C.burst.Color=ColorSequence.new(WHITE,C.color);C.burst:Emit(6) end
   if m.fx=='spark' and rec.look and not reduced then self:lookBolt(rec,clock) end
   local audio=self.ctx.audio
   if audio then audio:play('click',nil,{level=.25+.15*(1-u),pitch=1.5-.5*u}) end
  end
  if reduced then C.scale=1 else
   C.scaleV+=((C.goal-C.scale)*220-C.scaleV*14)*math.min(dt,1/20);C.scale+=C.scaleV*math.min(dt,1/20)
  end
  if math.abs(C.scale-(rec.scale or 1))>.002 then self:setScale(rec,C.scale) end
  local color=C.mod and C.mod.fx=='prism' and rainbowAt(clock*1.5) or C.color
  local flash=math.max(0,1-(clock-C.flashAt)/.18)
  C.hl.OutlineColor=color:Lerp(WHITE,flash*.6);C.hl.FillColor=color;C.hl.FillTransparency=1-.45*flash
 end
 -- It lands: the cycling stops, back to its own size (the landing's dust
 -- and knock cover the step).
 function GV:lookCycleEnd(rec)
  local C=rec.cycle
  if not C then return end
  rec.cycle=nil
  if C.hl then C.hl:Destroy() end
  if C.burst then C.burst:Destroy() end
  if rec.gem and (rec.scale or 1)~=1 then self:setScale(rec,1) end
 end
 -- Windswept: a sway it carries (GV:place turns it by this).
 function GV:lookTurn(rec,clock)
  local L=rec.look
  if not L or not L.sway or self:reduced() then return nil end
  return CFrame.Angles(math.sin(clock*2.3+rec.seed)*.09,0,math.sin(clock*1.7+rec.seed*2)*.12)
 end
 function GV:lookClear(rec)
  self:lookCycleEnd(rec)
  local L=rec.look
  if not L then return end
  for _,x in ipairs(L.extras) do x.part:Destroy() end
  if L.outline then L.outline:Destroy() end
  if L.smoke then L.smoke:Destroy() end
  rec.look=nil
 end
end
