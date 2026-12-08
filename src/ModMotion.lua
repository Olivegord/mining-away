-- Motion graphics for a modifier landing on the pull's roll (owner, Nov 28:
-- "get some motion graphics animation on different modifiers"). Client
-- only; ModMotion(Mods) returns the module. GeodeGame starts one when a
-- roll lands, on the landed name (its word art) inside the roll, and steps
-- it every frame after the word art has stepped (so it can add to the
-- letters' motion and colour).
--
-- Each modifier's look (OreMods fx) has its own short piece, about the
-- length of the hold:
--  heavy (Big, Massive, Titan): the word falls in heavy and STOMPS: the roll
--    shakes, a square shockwave and dust along its feet, a crack under it,
--    and the word swells to its size (bigger for Massive, biggest for Titan).
--  spark (Charged): lightning bolts snap round the word, the letters
--    twitch, sparks fly.
--  frost (Frosted): the word freezes letter by letter, left to right, ice
--    chips pop off it and snow drifts down.
--  rime (Rimed): the outline turns ice teal and icicles grow under the
--    letters.
--  ash (Ashen): the letters char, ash flakes and smoke rise off it.
--  ion (Ionized): three electrons orbit the word with trails; a pulse runs
--    along the letters.
--  aurora (Aurora): ribbons of green-to-violet light wave behind the word,
--    which waves with them.
--  wind (Windswept): the word is blown in from the left (GeodeGame's
--    'blow' entrance), streaks whoosh across, the letters flutter.
--  flawless (Flawless): a white flash, quick glints and four-point stars
--    twinkling round it.
--  prism (Prismatic): rainbow rays turn behind the word, rainbow squares
--    burst out.
-- Everything is square and flat (the UI language): squares, lines, square
-- rings, no circles.
return function(Mods)
 local MM={}
 local Debris=game:GetService('Debris')
 local WHITE=Color3.new(1,1,1)
 local INK=Color3.fromRGB(34,24,44)
 local ICE=Color3.fromRGB(190,232,255)
 local TEAL=Color3.fromRGB(0,222,214)
 local CHAR=Color3.fromRGB(86,78,96)
 local RAINBOW={Color3.fromRGB(255,92,120),Color3.fromRGB(255,190,64),Color3.fromRGB(250,246,96),Color3.fromRGB(96,236,140),
  Color3.fromRGB(96,170,255),Color3.fromRGB(206,112,255)}
 local function clamp01(u) return math.clamp(u,0,1) end
 local function bounceOut(u)
  u=clamp01(u)
  if u<1/2.75 then return 7.5625*u*u
  elseif u<2/2.75 then u-=1.5/2.75;return 7.5625*u*u+.75
  elseif u<2.5/2.75 then u-=2.25/2.75;return 7.5625*u*u+.9375 end
  u-=2.625/2.75;return 7.5625*u*u+.984375
 end
 -- How much bigger a size modifier's word gets (Big < Massive < Titan).
 local GROW={Big=1.08,Massive=1.18,Titan=1.32}
 MM.GROW=GROW
 -- How the word comes in for each look (Art styles in GeodeGame).
 MM.ENTRANCE={heavy='drop',wind='blow'}

 local live=nil -- the piece playing now
 local parts={} -- UI particles
 local now=os.clock() -- the clock of the frame being stepped
 local function frame(parent,color,w,h,z)
  local f=Instance.new('Frame');f.BorderSizePixel=0;f.BackgroundColor3=color or WHITE;f.AnchorPoint=Vector2.new(.5,.5)
  f.Size=UDim2.fromOffset(w,h);f.ZIndex=z or 9;f.Parent=parent
  return f
 end
 -- A particle: a square (or a line along its velocity, a plus-shaped
 -- star, a square ring) that moves, spins, grows and fades.
 -- o: at (Vector2), vel, acc, drag, life, size (start), to (end size
 -- factor), spin, rot, color, fade0 (start transparency), kind, z, delay.
 local function spawn(layer,o)
  local kind=o.kind or 'square'
  local size=o.size or 8
  local f
  if kind=='ring' then
   f=frame(layer,WHITE,size,size,o.z);f.BackgroundTransparency=1
   local s=Instance.new('UIStroke');s.Color=o.color or WHITE;s.Thickness=o.thick or 4;s.LineJoinMode=Enum.LineJoinMode.Round;s.Parent=f
   do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(1,0);c.Parent=f end
  elseif kind=='star' then
   f=frame(layer,WHITE,size,size,o.z);f.BackgroundTransparency=1
   local a=frame(f,o.color or WHITE,size,math.max(2,size*.18),o.z);a.Position=UDim2.fromScale(.5,.5)
   local b=frame(f,o.color or WHITE,math.max(2,size*.18),size,o.z);b.Position=UDim2.fromScale(.5,.5)
  elseif kind=='line' then
   f=frame(layer,o.color or WHITE,size,o.thick or 3,o.z)
  else
   f=frame(layer,o.color or WHITE,size,size,o.z)
   if o.ink then local s=Instance.new('UIStroke');s.Color=INK;s.Thickness=1.5;s.LineJoinMode=Enum.LineJoinMode.Round;s.Parent=f end
   do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(.28,0);c.Parent=f end
  end
  local p={f=f,kind=kind,at=o.at,vel=o.vel or Vector2.zero,acc=o.acc or Vector2.zero,drag=o.drag or 0,life=o.life or .6,born=now+(o.delay or 0),
   size=size,to=o.to or 1,spin=o.spin or 0,rot=o.rot or 0,fade0=o.fade0 or 0,thick=o.thick,h=o.h,hGrow=o.hGrow,growIn=o.growIn}
  -- (Where it is born, before its first step.)
  f.Position=UDim2.fromOffset(math.floor(p.at.X+.5),math.floor(p.at.Y+.5));f.Rotation=p.rot
  f.Visible=(o.delay or 0)<=0
  table.insert(parts,p)
  return p
 end
 local function stepParts(clock,dt)
  for i=#parts,1,-1 do
   local p=parts[i]
   local age=clock-p.born
   if age>=p.life or not p.f.Parent then
    p.f:Destroy();table.remove(parts,i)
   elseif age>=0 then
    p.f.Visible=true
    p.vel+=p.acc*dt;p.vel*=math.max(0,1-p.drag*dt);p.at+=p.vel*dt;p.rot+=p.spin*dt
    local u=age/p.life
    local s=p.size*(1+(p.to-1)*u)
    local fade=p.fade0+(1-p.fade0)*u*u
    p.f.Position=UDim2.fromOffset(math.floor(p.at.X+.5),math.floor(p.at.Y+.5))
    if p.kind=='line' then
     -- (A streak lies along its motion.)
     p.f.Size=UDim2.fromOffset(math.max(2,math.floor(s+.5)),p.thick or 3)
     if p.vel.Magnitude>1 then p.f.Rotation=math.deg(math.atan2(p.vel.Y,p.vel.X)) end
     p.f.BackgroundTransparency=fade
    elseif p.kind=='ring' then
     p.f.Size=UDim2.fromOffset(math.floor(s+.5),math.floor((p.h and p.h*(1+(p.to-1)*u) or s)+.5));p.f.Rotation=p.rot
     local st=p.f:FindFirstChildOfClass('UIStroke');if st then st.Transparency=fade end
    elseif p.kind=='star' then
     -- (A twinkle: it grows and shrinks again over its life.)
     local tw=s*math.sin(u*math.pi)
     local thin=math.max(2,math.floor(tw*.18+.5))
     p.f.Size=UDim2.fromOffset(math.floor(tw+.5),math.floor(tw+.5));p.f.Rotation=p.rot
     local arms=p.f:GetChildren()
     if arms[1] then arms[1].Size=UDim2.fromOffset(math.floor(tw+.5),thin);arms[1].BackgroundTransparency=fade*.6 end
     if arms[2] then arms[2].Size=UDim2.fromOffset(thin,math.floor(tw+.5));arms[2].BackgroundTransparency=fade*.6 end
    else
     local height=p.h and (p.hGrow and p.h*(1+(p.to-1)*u) or p.h) or s
     if p.growIn then height*=clamp01(age/p.growIn) end
     p.f.Size=UDim2.fromOffset(math.max(1,math.floor(s+.5)),math.max(1,math.floor(height+.5)));p.f.Rotation=p.rot
     p.f.BackgroundTransparency=fade
     local st=p.f:FindFirstChildOfClass('UIStroke');if st then st.Transparency=fade end
    end
   end
  end
 end
 -- A lightning bolt: a jagged line of segments from a to b, a soft wide
 -- glow under a white core; gone in a blink.
 local function bolt(layer,a,b,color,life)
  local n=5
  local pts={a}
  local d=b-a
  local side=Vector2.new(-d.Y,d.X).Unit
  for k=1,n-1 do table.insert(pts,a+d*(k/n)+side*math.random(-14,14)) end
  table.insert(pts,b)
  for k=1,#pts-1 do
   local p0,p1=pts[k],pts[k+1]
   local mid=(p0+p1)/2;local len=(p1-p0).Magnitude;local rot=math.deg(math.atan2(p1.Y-p0.Y,p1.X-p0.X))
   for _,layerDef in ipairs({{thick=9,color=color,fade=.55},{thick=3,color=WHITE,fade=0}}) do
    local p=spawn(layer,{kind='square',at=mid,size=len+2,h=layerDef.thick,color=layerDef.color,life=life or .12,fade0=layerDef.fade,rot=rot})
    p.f.Size=UDim2.fromOffset(math.floor(len+2),layerDef.thick)
   end
  end
 end
 -- The word's centre and width in the roll.
 local function geom(art)
  local f=art.frame
  return Vector2.new(f.Position.X.Offset,f.Position.Y.Offset),f.Size.X.Offset,f.Size.Y.Offset
 end
 local function letterAt(art,i)
  local L=art.letters[i]
  local c,w,h=geom(art)
  return Vector2.new(c.X-w/2+L.x,c.Y),L
 end

 -- Start the piece for modifier `m` on the landed word `art` in `roll`
 -- (back: a layer behind the word; front: in front of it).
 function MM.start(m,roll,art,back,front,clock,reduced)
  MM.clear()
  now=clock
  live={m=m,fx=m.fx,roll=roll,art=art,back=back,front=front,at=clock,reduced=reduced,next=clock,done={},base=roll.Position,
   grow=GROW[m.name] or 1,color=Mods.color(m),own={}}
  for _,L in ipairs(art.letters) do L.frozen=nil;L.base=nil end
  local s=art.frame:FindFirstChild('Grow')
  if not s then s=Instance.new('UIScale');s.Name='Grow';s.Parent=art.frame end
  s.Scale=1
  live.scale=s
 end
 function MM.clear()
  if live then
   live.roll.Position=live.base
   if live.scale then live.scale.Scale=1 end
   for _,f in ipairs(live.own) do f:Destroy() end
  end
  live=nil
  for _,p in ipairs(parts) do p.f:Destroy() end
  parts={}
 end
 function MM.step(clock,dt)
  now=clock
  dt=math.min(dt or 1/60,1/20)
  stepParts(clock,dt)
  local S=live
  if not S then return end
  local art=S.art
  if not art.frame.Visible then MM.clear();return end
  local t=clock-S.at
  local c,w,h=geom(art)
  local fx=S.fx
  local color=S.color
  local back,front=S.back,S.front
  local rnd=Random.new()
  local function once(key,at) if not S.done[key] and t>=at then S.done[key]=true;return true end return false end
  local function every(gap)
   if clock>=S.next then S.next=clock+gap;return true end
   return false
  end
  if S.reduced then
   -- (Reduced motion: only the colour changes, no flying bits.)
   if fx=='heavy' then S.scale.Scale=S.grow end
   return
  end
  if fx=='heavy' then
   -- The stomp: when the letters hit (the drop lands at about .3 s), the
   -- roll jolts, a shockwave and dust run along its feet, a crack opens.
   if once('stomp',.28) then
    local k=S.grow
    S.shakeAt=clock
    spawn(back,{kind='ring',at=c+Vector2.new(0,h*.38),size=w*.5,h=18,to=2.4*k,life=.45,color=color,thick=5,z=3})
    for i=1,math.floor(14*k) do
     local side=i%2==0 and 1 or -1
     spawn(front,{at=c+Vector2.new(side*rnd:NextNumber(0,w*.45),h*.42),vel=Vector2.new(side*rnd:NextNumber(90,260),-rnd:NextNumber(40,170)),
      acc=Vector2.new(0,420),drag=1.5,life=rnd:NextNumber(.45,.75),size=rnd:NextNumber(6,13)*k,to=.3,spin=rnd:NextNumber(-300,300),
      color=Color3.fromRGB(214,196,170):Lerp(color,.25),ink=true})
    end
    local crack=spawn(back,{at=c+Vector2.new(0,h*.5),size=8,h=4,to=w*1.1/8,life=.9,color=INK,z=3})
    crack.f.BackgroundColor3=INK
   end
   -- It swells to its size with a bounce, the roll shaking.
   local u=clamp01((t-.28)/.45)
   S.scale.Scale=1+(S.grow-1)*bounceOut(u)+(t>.28 and math.max(0,.12*(1-u*3)) or 0)
   if S.shakeAt then
    local k=math.max(0,1-(clock-S.shakeAt)/.35)
    local amp=10*S.grow*k
    S.roll.Position=S.base+UDim2.fromOffset(math.floor(math.noise(clock*45,.3)*amp+.5),math.floor(math.noise(.6,clock*41)*amp+.5))
   end
  elseif fx=='spark' then
   -- Bolts snap round it, letters twitch, sparks spray.
   if t<1 and every(rnd:NextNumber(.06,.14)) then
    local side=rnd:NextNumber()<.5 and -1 or 1
    local a=c+Vector2.new(side*rnd:NextNumber(w*.2,w*.5),rnd:NextNumber(-h*.4,h*.4))
    local b=a+Vector2.new(side*rnd:NextNumber(50,120),rnd:NextNumber(-70,70))
    bolt(front,a,b,color,.1)
    for _=1,3 do spawn(front,{kind='line',at=a,vel=(b-a).Unit*rnd:NextNumber(200,420)+Vector2.new(rnd:NextNumber(-80,80),rnd:NextNumber(-80,80)),
     drag=3,life=.3,size=14,to=.2,thick=3,color=WHITE:Lerp(color,.3)}) end
   end
   if t<1.1 then
    for i=1,art.n do
     local L=art.letters[i]
     if rnd:NextNumber()<.12 then L.label.Rotation+=rnd:NextNumber(-12,12);L.holder.Position+=UDim2.fromOffset(rnd:NextInteger(-3,3),rnd:NextInteger(-3,3)) end
    end
   end
  elseif fx=='frost' then
   -- The freeze runs left to right; each letter goes ice pale as it
   -- passes, with a chip of ice popping off it.
   local sweep=(t-.15)*art.n/.5
   local changed=false
   for i=1,art.n do
    local L=art.letters[i]
    local k=clamp01(sweep-(i-1))
    if k>0 and (L.frozen or 0)<k then
     if not L.frozen then
      local p=letterAt(art,i)
      for _=1,2 do spawn(front,{at=p+Vector2.new(0,-h*.3),vel=Vector2.new(rnd:NextNumber(-60,60),-rnd:NextNumber(80,160)),acc=Vector2.new(0,360),
       life=.55,size=rnd:NextNumber(6,10),to=.4,rot=45,spin=rnd:NextNumber(-200,200),color=ICE,ink=true}) end
     end
     L.frozen=k;L.color=(L.base or L.color);L.base=L.base or L.color
     L.color=L.base:Lerp(ICE,.75*k);changed=true
    end
   end
   if changed then art:paint(nil) end
   if t<1.2 and every(.07) then
    spawn(front,{kind='star',at=c+Vector2.new(rnd:NextNumber(-w*.6,w*.6),-h*.7),vel=Vector2.new(rnd:NextNumber(-15,15),rnd:NextNumber(35,70)),
     life=1.1,size=rnd:NextNumber(8,14),spin=rnd:NextNumber(-90,90),color=WHITE})
   end
  elseif fx=='rime' then
   -- An ice-teal outline, and icicles growing under the letters.
   if once('rim',.1) then
    for i=1,art.n do
     local L=art.letters[i]
     L.ink.Color=TEAL;L.ink.Thickness+=1
     if L.label.Text~=' ' and rnd:NextNumber()<.75 then
      local p=letterAt(art,i)
      local len=rnd:NextNumber(14,30)
      local ic=spawn(back,{at=p+Vector2.new(rnd:NextNumber(-4,4),h*.38),size=5,h=len,growIn=.3,life=1.3,color=WHITE:Lerp(TEAL,.4),fade0=.1,z=5,delay=(i-1)*.03})
      ic.f.AnchorPoint=Vector2.new(.5,0)
     end
    end
   end
   if t<1.2 and every(.18) then
    local i=rnd:NextInteger(1,math.max(1,art.n))
    local p=letterAt(art,i)
    spawn(front,{kind='star',at=p+Vector2.new(rnd:NextNumber(-10,10),rnd:NextNumber(-h*.35,h*.2)),life=.45,size=16,color=WHITE})
   end
  elseif fx=='ash' then
   -- The letters char from the bottom up; flakes and smoke rise.
   local k=clamp01((t-.1)/.6)
   local changed=false
   for i=1,art.n do
    local L=art.letters[i]
    L.base=L.base or L.color
    local want=L.base:Lerp(CHAR,.7*k)
    if want~=L.color then L.color=want;changed=true end
   end
   if changed then art:paint(nil) end
   if t<1.2 and every(.05) then
    local x=rnd:NextNumber(-w*.45,w*.45)
    spawn(front,{at=c+Vector2.new(x,-h*.2),vel=Vector2.new(rnd:NextNumber(-25,25),-rnd:NextNumber(40,90)),drag=.5,life=rnd:NextNumber(.8,1.3),
     size=rnd:NextNumber(4,8),to=.4,spin=rnd:NextNumber(-160,160),color=Color3.fromRGB(70,64,78)})
    if rnd:NextNumber()<.35 then
     spawn(back,{at=c+Vector2.new(x,0),vel=Vector2.new(rnd:NextNumber(-10,10),-rnd:NextNumber(30,55)),life=1.2,size=rnd:NextNumber(22,40),to=2.2,
      color=Color3.fromRGB(120,112,128),fade0=.6,z=3,spin=rnd:NextNumber(-30,30)})
    end
   end
  elseif fx=='ion' then
   -- Three electrons on tilted orbits round the word, a trail behind each;
   -- a pulse runs along the letters.
   S.orbit=S.orbit or {}
   if #S.orbit==0 then
    for k=1,3 do
     local e=frame(front,Color3.fromRGB(200,170,255),10,10,10);table.insert(S.own,e)
     local st=Instance.new('UIStroke');st.Color=INK;st.Thickness=1.5;st.LineJoinMode=Enum.LineJoinMode.Round;st.Parent=e
     do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(1,0);c.Parent=e end
     table.insert(S.orbit,{f=e,tilt=(k-1)*math.pi/3})
    end
   end
   local fadeOut=clamp01((t-1.1)/.25)
   for k,o in ipairs(S.orbit) do
    local a=t*7+k*2.1
    local x,y=math.cos(a)*w*.58,math.sin(a)*h*.55
    local p=c+Vector2.new(x*math.cos(o.tilt)-y*math.sin(o.tilt)*.4,y*math.cos(o.tilt)+x*math.sin(o.tilt)*.25)
    o.f.Position=UDim2.fromOffset(math.floor(p.X+.5),math.floor(p.Y+.5));o.f.BackgroundTransparency=fadeOut;o.f.Rotation=math.deg(a)
    local st=o.f:FindFirstChildOfClass('UIStroke');if st then st.Transparency=fadeOut end
    if fadeOut<1 then spawn(back,{at=p,life=.25,size=7,to=.2,color=color,fade0=.3,z=4}) end
   end
   for i=1,art.n do
    local L=art.letters[i]
    local pulse=math.max(0,math.sin(t*9-i*.6))^6
    L.scale.Scale*=1+.16*pulse
   end
  elseif fx=='aurora' then
   -- Ribbons of light wave behind; the word waves with them.
   S.ribbons=S.ribbons or {}
   if #S.ribbons==0 then
    for k=1,3 do
     local r=frame(back,WHITE,w*1.5,18,3);table.insert(S.own,r)
     local g=Instance.new('UIGradient')
     g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(40,230,140)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(0,222,214)),ColorSequenceKeypoint.new(1,Color3.fromRGB(170,110,255))})
     g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.25),NumberSequenceKeypoint.new(.7,.25),NumberSequenceKeypoint.new(1,1)})
     g.Parent=r
     table.insert(S.ribbons,{f=r,g=g,k=k})
    end
   end
   local vis=clamp01(t/.25)*(1-clamp01((t-1.05)/.3))
   for _,r in ipairs(S.ribbons) do
    local y=c.Y+(r.k-2)*h*.42+math.sin(t*3+r.k*1.7)*12
    r.f.Position=UDim2.fromOffset(math.floor(c.X+math.sin(t*1.3+r.k)*24+.5),math.floor(y+.5));r.f.Rotation=math.sin(t*2+r.k)*4
    r.f.BackgroundTransparency=1-vis*.75
    r.g.Offset=Vector2.new(math.sin(t*1.7+r.k)*.25,0)
   end
   for i=1,art.n do
    local L=art.letters[i]
    L.holder.Position+=UDim2.fromOffset(0,math.floor(math.sin(t*6-i*.55)*h*.08+.5))
   end
  elseif fx=='wind' then
   -- Streaks whoosh across; the letters flutter as they pass.
   if t<1.1 and every(.04) then
    spawn(front,{kind='line',at=c+Vector2.new(-w*.8,rnd:NextNumber(-h*.55,h*.55)),vel=Vector2.new(rnd:NextNumber(900,1400),rnd:NextNumber(-30,30)),
     life=.4,size=rnd:NextNumber(40,90),to=.6,thick=rnd:NextInteger(2,4),color=WHITE:Lerp(color,.35),fade0=.25})
   end
   for i=1,art.n do
    local L=art.letters[i]
    L.label.Rotation+=math.sin(t*14-i*.9)*7*math.max(0,1-t/1.3)
   end
  elseif fx=='flawless' then
   -- A white flash behind, then stars twinkle round it.
   if once('flash',0) then
    spawn(back,{at=c,size=w*1.05,h=h*1.1,hGrow=true,to=1.5,life=.4,color=WHITE,fade0=.15,z=3})
   end
   if t<1.2 and every(.09) then
    spawn(front,{kind='star',at=c+Vector2.new(rnd:NextNumber(-w*.55,w*.55),rnd:NextNumber(-h*.6,h*.6)),life=rnd:NextNumber(.35,.6),
     size=rnd:NextNumber(14,26),rot=rnd:NextNumber(0,45),color=rnd:NextNumber()<.3 and Color3.fromRGB(255,232,150) or WHITE})
   end
  elseif fx=='prism' then
   -- Rainbow rays turning behind the word; rainbow squares burst out.
   S.rays=S.rays or {}
   if #S.rays==0 then
    -- (Each ray is a bar through the middle: a frame turns about its own
    -- centre, so six bars make twelve rays round the word.)
    for k=1,6 do
     local r=frame(back,RAINBOW[(k-1)%#RAINBOW+1],w*1.4,7,2);table.insert(S.own,r)
     table.insert(S.rays,r)
    end
    for k=1,22 do
     local a=k/22*math.pi*2
     spawn(front,{at=c,vel=Vector2.new(math.cos(a),math.sin(a)*.6)*rnd:NextNumber(220,420),drag=2.5,life=.7,size=rnd:NextNumber(7,12),to=.3,
      spin=rnd:NextNumber(-300,300),color=RAINBOW[(k-1)%#RAINBOW+1],ink=true})
    end
   end
   local vis=clamp01(t/.2)*(1-clamp01((t-1.05)/.3))
   for k,r in ipairs(S.rays) do
    r.Position=UDim2.fromOffset(math.floor(c.X+.5),math.floor(c.Y+.5));r.Rotation=(k-1)*30+t*40
    r.BackgroundTransparency=1-vis*.5
   end
  end
 end
 return MM
end
