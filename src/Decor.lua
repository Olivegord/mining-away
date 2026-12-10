-- Plot decor (owner, Dec 8: "brainstorm ideas for what to fill player plots
-- with. get some decorations like potted plants. your main issue with
-- modeling is makign things TOO small and not imposing enough. dont make
-- this mistake for models for deco. also add a rotating deco shop like grow
-- a garden").
--
-- Things you buy at the Deco Shop and stand on your plot, the way Grow a
-- Garden's cosmetics go in your garden. The shop's shelf rolls again every
-- five minutes (Grow a Garden's seed and gear shops do); rarer things are
-- seldom on it. What you buy goes in your decor box; on your plot you take
-- one out and stand it where you like, turn it, pick it up again. Nothing
-- here earns anything: it is how your plot looks to you and to everyone who
-- walks past it.
--
-- Big on purpose. A player is about 5 studs tall: the smallest thing here is
-- taller than you (the cairn, 9), a potted plant is 10 to 19, a tree 25, the
-- turbine 38, the rocket 33 with its gantry. Each is made of plain parts in
-- the game's flat colours, built the same on the server (the world) and the
-- client (the shop's cards and the ghost you place), from one random seed
-- per thing, so every copy is the same shape.
--
-- Shared (bound as Shops.Decor in both bundles; no requires). Saved per
-- player as profile.decor = {box={[id]=n}, placed={{k,id,x,z,yaw}...},
-- next=k, shop={round,bought={[id]=n}}}; D.state repairs it in place, so a
-- bad entry is dropped and never fails the profile (as Orders.state does).
local D={}

D.EVERY=300          -- seconds between restocks (Grow a Garden's seed shop)
D.SALT=8122026
D.MAX_PLACED=40      -- things standing on one plot
D.MAX_BOX=99         -- of one kind in the box
D.EDGE=39.5          -- half a plot (Map.PlotRing PlotSize 80), less a hair
D.FLOOR_LIFT=.02     -- over the deck, so a base never shares its plane

------------------------------------------------------------------ the parts
local SMOOTH=Enum.Material.SmoothPlastic
local NEON=Enum.Material.Neon
local GLASS=Enum.Material.Glass
local UP=CFrame.Angles(0,0,math.pi/2) -- a cylinder's axis is X: this stands it up
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local S={solid=true}

local function mk(m,class,shape,size,cf,color,o)
 local p=Instance.new(class)
 if shape then p.Shape=shape end
 p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=o and o.mat or SMOOTH
 p.Anchored=true;p.CanCollide=o~=nil and o.solid==true;p.CanTouch=false;p.CanQuery=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CastShadow=not (o and o.noShadow)
 if o and o.t then p.Transparency=o.t end
 if o and o.name then p.Name=o.name end
 p.Parent=m
 return p
end
local function box(m,size,cf,color,o) return mk(m,'Part',Enum.PartType.Block,size,cf,color,o) end
local function ball(m,d,cf,color,o) return mk(m,'Part',Enum.PartType.Ball,Vector3.one*d,cf,color,o) end
-- An upright cylinder `h` tall, `d` across, its middle at cf.
local function cyl(m,h,d,cf,color,o) return mk(m,'Part',Enum.PartType.Cylinder,Vector3.new(h,d,d),cf*UP,color,o) end
-- A cylinder whose axis lies along `axis` (a unit vector), its middle at `at`.
local function disc(m,h,d,at,axis,color,o)
 local cf
 if math.abs(axis.Y)>.999 then cf=CFrame.new(at)*UP
 else cf=CFrame.lookAt(at,at+axis)*CFrame.Angles(0,math.pi/2,0) end
 return mk(m,'Part',Enum.PartType.Cylinder,Vector3.new(h,d,d),cf,color,o)
end
-- A rod (a cylinder) from a to b, `d` across, a hair longer to close its joints.
local function rod(m,a,b,d,color,o)
 local len=(b-a).Magnitude
 return disc(m,len+d*.2,d,(a+b)/2,(b-a)/len,color,o)
end
-- An ellipsoid: a block drawn as a sphere (caps, clouds, canopy, stones).
local function blob(m,size,cf,color,o)
 local p=box(m,size,cf,color,o)
 local mesh=Instance.new('SpecialMesh');mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
 return p
end
local function wedge(m,size,cf,color,o) return mk(m,'WedgePart',nil,size,cf,color,o) end
-- A flat board from a to b, w wide, t thick, lying as flat as it can.
local function slab(m,a,b,w,t,color,o)
 local len=(b-a).Magnitude
 local dir=(b-a)/len
 local cf
 if math.abs(dir.Y)>.999 then cf=CFrame.new((a+b)/2)*CFrame.Angles(math.pi/2,0,0)
 else cf=CFrame.lookAt((a+b)/2,b) end
 return box(m,Vector3.new(w,t,len+.15),cf,color,o)
end
-- A chain of boards out from `start` toward `yaw`, each at its own pitch
-- (radians up from level): a frond, a fern leaf, a palm leaf.
local function frond(m,start,yaw,pitches,lens,widths,t,color)
 local pos=start
 local fwd=Vector3.new(math.cos(yaw),0,math.sin(yaw))
 for i,p in ipairs(pitches) do
  local dir=fwd*math.cos(p)+Vector3.yAxis*math.sin(p)
  local b=pos+dir*lens[i]
  slab(m,pos,b,widths[i],t,color)
  pos=b
 end
 return pos
end
-- A gable point: two wedges back to back, a ridge along local X at the top.
-- (A WedgePart's full face is its back, +Z; its slope falls to the front.)
local function ridge(m,w,d,h,cf,color,o)
 wedge(m,Vector3.new(w,h,d/2),cf*CFrame.new(0,0,-d/4),color,o)
 wedge(m,Vector3.new(w,h,d/2),cf*CFrame.new(0,0,d/4)*CFrame.Angles(0,math.pi,0),color,o)
end
-- A crystal: a long block with a ridged point, lit from inside.
local function crystal(m,base,dir,len,w,color,o)
 o=o or {}
 local up=dir.Unit
 local side=math.abs(up.Y)>.99 and Vector3.xAxis or up:Cross(Vector3.yAxis).Unit
 local cf=CFrame.fromMatrix(base+up*len/2,side,up)
 box(m,Vector3.new(w,len,w),cf,color,{mat=GLASS,t=o.t or .12,noShadow=true})
 box(m,Vector3.new(w*.45,len*.8,w*.45),cf,o.core or color:Lerp(Color3.new(1,1,1),.35),{mat=NEON,noShadow=true})
 ridge(m,w,w,w*1.1,cf*CFrame.new(0,len/2+w*.55,0),color,{mat=GLASS,t=o.t or .12,noShadow=true})
end
local function light(part,color,range,bright)
 local l=Instance.new('PointLight');l.Color=color;l.Range=range;l.Brightness=bright or 1;l.Shadows=false;l.Parent=part
 return l
end
local function seat(m,size,cf,color,o)
 local s=mk(m,'Seat',nil,size,cf,color,{solid=true,t=o and o.t,name='Seat'})
 s.CanTouch=true
 return s
end
local CIRCLE='rbxasset://textures/ui/VR/circleWhite.png'
local SPARK='rbxasset://textures/particles/sparkles_main.dds'
local SMOKE='rbxasset://textures/particles/smoke_main.dds'
-- An invisible part to hang a light, a fire or particles on.
local function anchor(m,size,cf,name)
 local p=box(m,size,cf,Color3.new(1,1,1),{t=1,noShadow=true,name=name or 'Emitter'})
 p.CanQuery=false
 return p
end
local function emitter(part,o)
 local e=Instance.new('ParticleEmitter')
 e.Texture=o.texture or CIRCLE;e.Rate=o.rate or 4
 e.Lifetime=NumberRange.new(o.life[1],o.life[2]);e.Speed=NumberRange.new(o.speed[1],o.speed[2])
 e.SpreadAngle=o.spread or Vector2.new(0,0);e.Acceleration=o.accel or Vector3.zero
 e.Size=NumberSequence.new(o.size[1],o.size[2]);e.Color=ColorSequence.new(o.color)
 e.Transparency=NumberSequence.new(o.alpha and o.alpha[1] or 0,o.alpha and o.alpha[2] or 1)
 e.LightEmission=o.glow or 0;e.Drag=o.drag or 0;e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-90,90)
 if o.shape then e.EmissionDirection=Enum.NormalId.Top end
 e.Parent=part
 return e
end

------------------------------------------------------------------ the colours
local TERRA,TERRA_D=rgb(206,116,84),rgb(168,88,64)
local CREAM,CREAM_D=rgb(240,232,216),rgb(212,202,184)
local SLATE,SLATE_D=rgb(86,90,106),rgb(62,65,78)
local SOIL=rgb(92,66,50)
local LEAF={rgb(54,140,82),rgb(76,164,94),rgb(118,196,106),rgb(40,112,70)}
local BARK,BARK_D=rgb(124,88,62),rgb(98,68,50)
local STONE,STONE_D=rgb(222,218,210),rgb(184,180,174)
local STONES={rgb(206,202,196),rgb(178,174,170),rgb(226,222,214),rgb(156,154,152)}
local METAL,STEEL=rgb(62,64,72),rgb(200,204,212)
local WHITE=rgb(244,244,240)
local WARM=rgb(255,212,150)
local PINK={rgb(255,186,210),rgb(250,160,192),rgb(255,210,226),rgb(240,140,180)}
local GOLD=rgb(255,200,72)
local ORE={rgb(255,176,60),rgb(232,64,92),rgb(110,196,255),rgb(172,112,255),rgb(228,246,255)}

------------------------------------------------------------------ the things
-- Each builds into model m, in local space: its foot's middle at the origin
-- on the floor, its front to -Z (toward the hub when it stands unturned).
-- R is its own Random, the same seed every time. Solid parts (pots, trunks,
-- stones, plinths) block you; leaves, flowers and canopies do not.
local B={}

-- A pot: a foot, a body, a rim and its soil; returns the soil's height.
local function pot(m,d,h,color,dark)
 cyl(m,1,d*.82,CFrame.new(0,.5,0),dark,S)
 cyl(m,h,d,CFrame.new(0,1+h/2,0),color,S)
 cyl(m,.8,d+.8,CFrame.new(0,1+h-.1,0),dark,S)
 cyl(m,.2,d-.4,CFrame.new(0,1+h+.25,0),SOIL)
 return 1+h+.35
end

-- Fern Urn (Common): a wide clay urn and a ring of arching fronds, the young
-- ones standing up in the middle. 10 tall, 16 across.
B.fern=function(m,R)
 local top=Vector3.new(0,pot(m,7.6,3.2,TERRA,TERRA_D),0)
 for i=0,15 do
  local yaw=i/16*math.pi*2+R:NextNumber(-.1,.1)
  frond(m,top,yaw,{math.rad(58),math.rad(24),math.rad(-12),math.rad(-44)},{2.8,2.6,2.4,2}, {2.3,2.6,2,1.1},.38,LEAF[i%2+1])
 end
 for i=0,6 do
  frond(m,top,i/7*math.pi*2+.3,{math.rad(80),math.rad(66),math.rad(44)},{2.8,2.4,1.8},{1.8,1.6,1},.34,LEAF[3])
 end
end

-- Snake Plant (Common): a tall cream planter and nine sword leaves edged in
-- yellow, the tallest near 19 studs.
B.snake=function(m,R)
 box(m,Vector3.new(5.4,5.6,5.4),CFrame.new(0,2.8,0),CREAM,S)
 box(m,Vector3.new(5.7,.8,5.7),CFrame.new(0,1.1,0),CREAM_D,S)
 box(m,Vector3.new(6,.5,6),CFrame.new(0,5.55,0),CREAM_D,S)
 box(m,Vector3.new(4.8,.2,4.8),CFrame.new(0,5.85,0),SOIL)
 for i=1,9 do
  local x=((i-1)%3-1)*1.3+R:NextNumber(-.3,.3)
  local z=(math.floor((i-1)/3)-1)*1.3+R:NextNumber(-.3,.3)
  local h=R:NextNumber(8,11.5)
  local w=R:NextNumber(1.4,1.8)
  local base=CFrame.new(x,5.8,z)*CFrame.Angles(0,R:NextNumber(0,math.pi),0)*CFrame.Angles(math.rad(R:NextNumber(-11,11)),0,math.rad(R:NextNumber(-11,11)))
  box(m,Vector3.new(w,h,.42),base*CFrame.new(0,h/2,0),i%2==0 and LEAF[4] or LEAF[1])
  box(m,Vector3.new(w+.26,h*.94,.3),base*CFrame.new(0,h*.47,0),rgb(204,212,110))
  -- the point: two wedges, their tall faces meeting on the leaf's middle
  local tip=w*1.1
  wedge(m,Vector3.new(.42,tip,w/2),base*CFrame.new(-w/4,h+tip/2,0)*CFrame.Angles(0,math.pi/2,0),i%2==0 and LEAF[4] or LEAF[1])
  wedge(m,Vector3.new(.42,tip,w/2),base*CFrame.new(w/4,h+tip/2,0)*CFrame.Angles(0,-math.pi/2,0),i%2==0 and LEAF[4] or LEAF[1])
 end
end

-- Lamp Post (Common): a dark post with a warm lantern on top, lit day and
-- night. 21 tall.
B.lamp=function(m,R)
 cyl(m,.8,3.4,CFrame.new(0,.4,0),METAL,S)
 cyl(m,1.4,2.4,CFrame.new(0,1.5,0),METAL,S)
 cyl(m,14,.95,CFrame.new(0,8.2,0),METAL,S)
 cyl(m,.5,1.7,CFrame.new(0,6.2,0),METAL)
 cyl(m,.5,1.7,CFrame.new(0,12.6,0),METAL)
 cyl(m,.7,2.2,CFrame.new(0,15.3,0),METAL)
 local L=CFrame.new(0,17.6,0)
 for i=0,3 do
  local a=i*math.pi/2+math.pi/4
  box(m,Vector3.new(.32,3.8,.32),L*CFrame.new(math.cos(a)*1.45,0,math.sin(a)*1.45),METAL)
 end
 local core=box(m,Vector3.new(2.1,3.3,2.1),L,WARM,{mat=NEON,noShadow=true,name='Lantern'})
 light(core,WARM,24,1.2)
 box(m,Vector3.new(3.4,.45,3.4),L*CFrame.new(0,-2.05,0),METAL)
 box(m,Vector3.new(3.4,.45,3.4),L*CFrame.new(0,2.05,0),METAL)
 box(m,Vector3.new(2.5,.5,2.5),L*CFrame.new(0,2.5,0),METAL)
 box(m,Vector3.new(1.5,.5,1.5),L*CFrame.new(0,2.95,0),METAL)
 ball(m,.9,L*CFrame.new(0,3.55,0),WARM,{mat=NEON,noShadow=true})
end

-- Park Bench (Common): wide and chunky, two seats you can sit on.
B.bench=function(m,R)
 local WOOD,WOOD_D=rgb(184,124,80),rgb(152,100,64)
 for _,x in ipairs({-5.6,5.6}) do
  box(m,Vector3.new(.7,2.5,3.6),CFrame.new(x,1.25,0),METAL,S)
  box(m,Vector3.new(.7,4.2,.7),CFrame.new(x,4.4,1.55)*CFrame.Angles(math.rad(-10),0,0),METAL,S)
  box(m,Vector3.new(.8,.55,3.4),CFrame.new(x,3.7,-.1),METAL)
 end
 for _,x in ipairs({-2.75,2.75}) do seat(m,Vector3.new(5.4,.5,3.2),CFrame.new(x,2.75,0),WOOD) end
 box(m,Vector3.new(.2,.52,3.2),CFrame.new(0,2.75,0),WOOD_D)
 for i,y in ipairs({3.8,4.85,5.9}) do
  box(m,Vector3.new(11.6,.8,.4),CFrame.new(0,y,1.62+(i-1)*.19)*CFrame.Angles(math.rad(-10),0,0),i%2==0 and WOOD_D or WOOD,S)
 end
end

-- Stone Cairn (Common): seven smooth stones stacked just so. 10 tall.
B.cairn=function(m,R)
 local y=0
 for i,dh in ipairs({{7.6,1.9},{6.6,1.8},{5.6,1.7},{4.8,1.6},{4,1.5},{3.2,1.4},{2.4,1.3}}) do
  local d,h=dh[1],dh[2]
  blob(m,Vector3.new(d,h*1.25,d*.86),CFrame.new(R:NextNumber(-.3,.3),y+h*.6,R:NextNumber(-.3,.3))*CFrame.Angles(math.rad(R:NextNumber(-5,5)),R:NextNumber(0,6.28),math.rad(R:NextNumber(-5,5))),STONES[R:NextInteger(1,#STONES)],S)
  y+=h*.95
 end
 blob(m,Vector3.new(2.6,1.4,2.2),CFrame.new(-3.6,.6,1.2)*CFrame.Angles(0,.6,0),STONES[2],S)
 blob(m,Vector3.new(1.8,1,1.6),CFrame.new(3.4,.45,-1.6)*CFrame.Angles(0,-.3,0),STONES[1],S)
end

-- Monstera (Uncommon): a cream pot and nine huge heart-shaped leaves on long
-- stems, held out and down. 16 tall, 18 across.
B.monstera=function(m,R)
 local soil=pot(m,7.6,5.2,CREAM,CREAM_D)
 local stemBase=Vector3.new(0,soil,0)
 for i=0,8 do
  local yaw=i/9*math.pi*2+R:NextNumber(-.18,.18)
  local reach=R:NextNumber(1.6,3.8)
  local h=soil+R:NextNumber(4,9.5)
  local at=Vector3.new(math.cos(yaw)*reach,h,math.sin(yaw)*reach)
  rod(m,stemBase+Vector3.new(math.cos(yaw)*.6,0,math.sin(yaw)*.6),at,.38,LEAF[4])
  -- The leaf: its stem end at `at`, running out along +Z of L, tipped down.
  local L=CFrame.new(at)*CFrame.Angles(0,-yaw+math.pi/2,0)*CFrame.Angles(math.rad(R:NextNumber(26,44)),0,0)
  local c=LEAF[i%3+1]
  for _,lobe in ipairs({{-1.25,1.7,4.4},{1.25,1.7,4.4},{0,3.3,4},{0,4.9,2.6}}) do
   disc(m,.3,lobe[3],(L*CFrame.new(lobe[1],0,lobe[2])).Position,L.UpVector,c)
  end
  box(m,Vector3.new(.28,.12,5.4),L*CFrame.new(0,.2,2.9),LEAF[3]:Lerp(Color3.new(1,1,1),.25))
 end
end

-- Sky Palm (Uncommon): a big clay pot, a ringed trunk leaning as it climbs,
-- a crown of drooping fronds and three coconuts. 26 tall.
B.palm=function(m,R)
 local soil=pot(m,8,5.4,TERRA,TERRA_D)
 local prev=Vector3.new(0,soil-.3,0)
 for i=1,9 do
  local f=i/9
  local at=Vector3.new(3.4*f^1.6,soil+i*2.15,.6*math.sin(f*2.4))
  local d=1.9-f*.7
  rod(m,prev,at,d,i%2==0 and BARK or BARK_D,S)
  ball(m,d+.25,CFrame.new(at),i%2==0 and BARK_D or BARK)
  prev=at
 end
 local crown=prev+Vector3.new(0,.4,0)
 ball(m,2.2,CFrame.new(crown),LEAF[4])
 ball(m,3,CFrame.new(crown+Vector3.new(0,.3,0)),LEAF[1])
 for i=0,11 do
  local yaw=i/12*math.pi*2+R:NextNumber(-.1,.1)
  local up=i%2==0 and 0 or math.rad(14)
  frond(m,crown,yaw,{math.rad(30)+up,math.rad(6)+up,math.rad(-20),math.rad(-46)},{3.8,3.8,3.4,2.8},{3.4,3.8,3,1.6},.36,LEAF[i%3+1])
 end
 for k=0,2 do
  local a=k/3*math.pi*2+.4
  ball(m,1.4,CFrame.new(crown+Vector3.new(math.cos(a)*1.1,-1.3,math.sin(a)*1.1)),rgb(110,78,52))
 end
end

-- Ivy Arch (Uncommon): two stone pillars and a round arch you walk under,
-- grown over with ivy and flowers. 20 tall, 14 wide.
B.arch=function(m,R)
 for _,x in ipairs({-5.8,5.8}) do
  box(m,Vector3.new(2.6,12,2.6),CFrame.new(x,6,0),STONE,S)
  box(m,Vector3.new(3.4,.8,3.4),CFrame.new(x,.4,0),STONE_D,S)
  box(m,Vector3.new(3.2,.8,3.2),CFrame.new(x,12.3,0),STONE_D,S)
 end
 local rise=12.7
 for k=0,8 do
  local a=(k+.5)/9*math.pi
  box(m,Vector3.new(2.5,2.4,2.6),CFrame.new(math.cos(a)*5.8,rise+math.sin(a)*5.8,0)*CFrame.Angles(0,0,a),STONE,S)
 end
 local FLOWERS={rgb(255,150,190),rgb(255,246,240),rgb(255,214,90),rgb(190,150,255)}
 local function spot()
  local t=R:NextNumber()
  if t<.55 then
   local a=R:NextNumber(0,math.pi)
   local r=5.8+R:NextNumber(.6,1.6)*(R:NextNumber()<.5 and -1 or 1)
   return Vector3.new(math.cos(a)*r,rise+math.sin(a)*r,R:NextNumber(-1.5,1.5))
  end
  local x=(R:NextNumber()<.5 and -5.8 or 5.8)+R:NextNumber(-1.6,1.6)
  return Vector3.new(x,R:NextNumber(2,12),(R:NextNumber()<.5 and -1 or 1)*R:NextNumber(1,1.6))
 end
 for _=1,36 do
  local s=R:NextNumber(1.1,1.9)
  box(m,Vector3.new(s,s*.8,s),CFrame.new(spot())*CFrame.Angles(R:NextNumber(0,6),R:NextNumber(0,6),R:NextNumber(0,6)),LEAF[R:NextInteger(1,4)])
 end
 for k=1,14 do ball(m,R:NextNumber(.8,1.15),CFrame.new(spot()),FLOWERS[k%#FLOWERS+1]) end
end

-- Fire Pit (Uncommon): a ring of stones, crossed logs, a real fire and two
-- log seats. Warm light at night.
B.firepit=function(m,R)
 for k=0,11 do
  local a=k/12*math.pi*2
  blob(m,Vector3.new(2.4,1.7,1.9),CFrame.new(math.cos(a)*4.3,.75,math.sin(a)*4.3)*CFrame.Angles(0,-a,0),STONES[k%#STONES+1],S)
 end
 cyl(m,.3,7.4,CFrame.new(0,.15,0),rgb(58,52,52))
 for k=0,3 do
  local a=k/4*math.pi*2+.4
  rod(m,Vector3.new(math.cos(a)*2.8,.4,math.sin(a)*2.8),Vector3.new(0,3.8,0),.9,k%2==0 and BARK or BARK_D,S)
 end
 local heart=anchor(m,Vector3.new(2,1,2),CFrame.new(0,1.8,0),'Fire')
 local fire=Instance.new('Fire');fire.Size=9;fire.Heat=12;fire.Color=rgb(255,138,40);fire.SecondaryColor=rgb(255,222,120);fire.Parent=heart
 light(heart,rgb(255,160,80),28,1.6)
 emitter(heart,{texture=SPARK,rate=5,life={1.5,3},speed={4,8},spread=Vector2.new(25,25),size={.35,0},color=rgb(255,170,70),glow=1,accel=Vector3.new(0,2,0)})
 for _,a in ipairs({math.pi*.5,math.pi*1.5}) do
  local at=Vector3.new(math.cos(a)*7.6,1,math.sin(a)*7.6)
  local along=Vector3.new(-math.sin(a),0,math.cos(a))
  rod(m,at-along*3,at+along*3,2,BARK,S)
  seat(m,Vector3.new(5,.3,1.6),CFrame.lookAt(at+Vector3.new(0,1.05,0),at+Vector3.new(0,1.05,0)+along)*CFrame.Angles(0,math.pi/2,0),BARK,{t=1})
 end
end

-- Bounce Mushrooms (Rare): three giant glowing mushrooms, 9, 13 and 17 tall.
-- Jump on a cap and it throws you up (the client: MA_DecorBounce).
B.mushroom=function(m,R)
 local CAPS={rgb(182,120,240),rgb(120,108,232),rgb(236,120,200)}
 for i,s in ipairs({{-2.8,1.8,9,8},{3.2,1,13,10.5},{-.4,-3.4,17,12.5}}) do
  local x,z,h,cap=s[1],s[2],s[3],s[4]
  local stem=cap*.26
  blob(m,Vector3.new(stem*1.6,2,stem*1.6),CFrame.new(x,.8,z),rgb(236,228,214),S)
  cyl(m,h,stem,CFrame.new(x,h/2,z)*CFrame.Angles(math.rad(R:NextNumber(-3,3)),0,math.rad(R:NextNumber(-3,3))),rgb(242,234,220),S)
  local y=h+cap*.12
  blob(m,Vector3.new(cap*.94,cap*.16,cap*.94),CFrame.new(x,y-cap*.08,z),rgb(250,226,240))
  local capPart=blob(m,Vector3.new(cap,cap*.46,cap),CFrame.new(x,y,z),CAPS[i],S)
  capPart.Name='Cap';capPart.CanTouch=true;capPart:SetAttribute('Bounce',95+i*8)
  game:GetService('CollectionService'):AddTag(capPart,'MA_DecorBounce')
  for k=1,7 do
   local a=R:NextNumber(0,math.pi*2);local e=R:NextNumber(.35,1.1)
   local p=Vector3.new(x+math.cos(e)*math.cos(a)*cap*.47,y+math.sin(e)*cap*.22,z+math.cos(e)*math.sin(a)*cap*.47)
   ball(m,R:NextNumber(.8,1.5),CFrame.new(p),rgb(255,244,255),{mat=NEON,noShadow=true})
  end
  if i==3 then light(capPart,CAPS[1],22,.9) end
 end
end

-- Cloud Bonsai (Rare): a slate tray, a twisting old trunk and flat cloud
-- pads of needles. Big for a bonsai: 17 tall.
B.bonsai=function(m,R)
 box(m,Vector3.new(13,1.6,8.4),CFrame.new(0,1.6,0),SLATE,S)
 for _,c in ipairs({{-5.6,-3.4},{5.6,-3.4},{-5.6,3.4},{5.6,3.4}}) do box(m,Vector3.new(1.4,.8,1.4),CFrame.new(c[1],.4,c[2]),SLATE_D,S) end
 box(m,Vector3.new(12.2,.2,7.6),CFrame.new(0,2.45,0),SOIL)
 blob(m,Vector3.new(4,.8,3),CFrame.new(-3.2,2.6,1.4),LEAF[2])
 blob(m,Vector3.new(2.2,1.4,1.8),CFrame.new(4.4,2.8,-1.8),STONES[3],S)
 local pts={Vector3.new(1.5,2.3,0),Vector3.new(2.7,4.8,.4),Vector3.new(1,7.2,-.2),Vector3.new(-1.3,9.4,.3),Vector3.new(-.6,11.8,0),Vector3.new(.8,13.6,-.3)}
 local ds={2.7,2.4,2.1,1.8,1.5}
 for i=1,#pts-1 do rod(m,pts[i],pts[i+1],ds[i],i%2==0 and BARK_D or BARK,S);ball(m,ds[i]+.1,CFrame.new(pts[i+1]),BARK) end
 for _,b in ipairs({{3,Vector3.new(5,8.8,1),1.1},{4,Vector3.new(-5.2,10.6,-.6),1},{5,Vector3.new(3.6,14,.8),.9}}) do rod(m,pts[b[1]],b[2],b[3],BARK_D) end
 local NEEDLE={rgb(46,120,74),rgb(62,140,84),rgb(36,100,64)}
 for _,c in ipairs({Vector3.new(5.6,9.4,1),Vector3.new(-5.8,11.2,-.6),Vector3.new(3.8,14.6,.8),Vector3.new(.8,16,-.3),Vector3.new(-2.8,14.8,1.2)}) do
  for _=1,4 do
   blob(m,Vector3.new(R:NextNumber(3.2,4.8),R:NextNumber(1.8,2.5),R:NextNumber(3,4.2)),CFrame.new(c+Vector3.new(R:NextNumber(-1.4,1.4),R:NextNumber(-.3,.5),R:NextNumber(-1.2,1.2))),NEEDLE[R:NextInteger(1,3)])
  end
 end
end

-- Tiered Fountain (Rare): a wide stone basin, two bowls pouring curtains of
-- water into it, a spray at the top and coins in the water. 14 tall, 17 across.
B.fountain=function(m,R)
 local WATER=rgb(120,196,240)
 cyl(m,2.6,17,CFrame.new(0,1.3,0),STONE,S)
 for k=0,11 do
  local a=(k+.5)/12*math.pi*2
  box(m,Vector3.new(1,1.1,4.6),CFrame.new(math.cos(a)*8.1,3.1,math.sin(a)*8.1)*CFrame.Angles(0,-a,0),STONE_D,S)
 end
 cyl(m,.3,15.6,CFrame.new(0,2.75,0),WATER,{mat=GLASS,t=.2,noShadow=true})
 for k=1,7 do
  local a,r=R:NextNumber(0,6.28),R:NextNumber(4.6,7)
  cyl(m,.12,.9,CFrame.new(math.cos(a)*r,2.62,math.sin(a)*r),GOLD,{mat=NEON,noShadow=true})
 end
 cyl(m,5,2.4,CFrame.new(0,5.1,0),STONE,S)
 cyl(m,1.1,8.4,CFrame.new(0,8.1,0),STONE_D,S)
 cyl(m,.25,7.6,CFrame.new(0,8.75,0),WATER,{mat=GLASS,t=.2,noShadow=true})
 cyl(m,5.9,8.7,CFrame.new(0,5.75,0),WATER,{mat=GLASS,t=.74,noShadow=true,name='Curtain'})
 cyl(m,3.2,1.6,CFrame.new(0,10.3,0),STONE,S)
 cyl(m,.9,5.2,CFrame.new(0,11.9,0),STONE_D,S)
 cyl(m,.25,4.6,CFrame.new(0,12.45,0),WATER,{mat=GLASS,t=.2,noShadow=true})
 cyl(m,3.6,5.5,CFrame.new(0,10.6,0),WATER,{mat=GLASS,t=.74,noShadow=true,name='Curtain'})
 cyl(m,1.2,.8,CFrame.new(0,13,0),STONE)
 ball(m,1.5,CFrame.new(0,13.9,0),STONE)
 local spout=anchor(m,Vector3.new(.4,.4,.4),CFrame.new(0,14.6,0))
 emitter(spout,{rate=40,life={.9,1.2},speed={9,12},spread=Vector2.new(14,14),accel=Vector3.new(0,-30,0),size={.45,.15},color=rgb(200,232,255),alpha={.15,.6},glow=.3,shape=true})
end

-- Wind Turbine (Rare): a white tower and three long blades turning slowly
-- in the high wind (the client turns its Rotor). 38 to a blade's tip.
B.turbine=function(m,R)
 cyl(m,1,5.2,CFrame.new(0,.5,0),STEEL,S)
 cyl(m,9,2.7,CFrame.new(0,5.5,0),WHITE,S)
 cyl(m,9,2.25,CFrame.new(0,14.5,0),WHITE,S)
 cyl(m,8,1.85,CFrame.new(0,23,0),WHITE,S)
 box(m,Vector3.new(2.4,2.4,5.2),CFrame.new(0,28,.7),WHITE,S)
 box(m,Vector3.new(2.5,.5,5.3),CFrame.new(0,26.9,.7),STEEL)
 local hub=Vector3.new(0,28,-2.3)
 local rotor=Instance.new('Model');rotor.Name='Rotor'
 ball(rotor,2.3,CFrame.new(hub),WHITE)
 for k=0,2 do
  local a=math.rad(90+k*120)
  local dir=Vector3.new(math.cos(a),math.sin(a),0)
  local perp=Vector3.new(-dir.Y,dir.X,0)
  box(rotor,Vector3.new(5.4,1.5,.4),CFrame.fromMatrix(hub+dir*3.6,dir,perp),WHITE)
  box(rotor,Vector3.new(5.2,.95,.3),CFrame.fromMatrix(hub+dir*8.6,dir,perp),WHITE)
 end
 rotor.WorldPivot=CFrame.new(hub)
 rotor:SetAttribute('SpinRate',.7);rotor:SetAttribute('SpinAxis','Z')
 game:GetService('CollectionService'):AddTag(rotor,'MA_DecorSpin')
 rotor.Parent=m
end

-- Blossom Tree (Epic): a stone planter, a thick trunk splitting into
-- branches and a big pink canopy dropping petals all day. 27 tall, 22 across.
B.cherry=function(m,R)
 box(m,Vector3.new(12,2.4,12),CFrame.new(0,1.2,0),STONE,S)
 for k=0,3 do
  local a=k*math.pi/2
  box(m,Vector3.new(12.8,.7,1.2),CFrame.Angles(0,a,0)*CFrame.new(0,2.75,5.8),STONE_D,S)
 end
 box(m,Vector3.new(10.6,.2,10.6),CFrame.new(0,2.5,0),SOIL)
 local p={Vector3.new(0,2.4,0),Vector3.new(.6,6,.3),Vector3.new(-.2,9.6,-.2),Vector3.new(.4,13,.2)}
 for i,d in ipairs({3.1,2.7,2.3}) do rod(m,p[i],p[i+1],d,i%2==0 and BARK_D or BARK,S) end
 local ends={}
 for _,b in ipairs({{3,Vector3.new(-5.4,15.4,1.6),1.4},{3,Vector3.new(5,15.8,-1.8),1.4},{4,Vector3.new(1.2,18.4,3.8),1.2},{4,Vector3.new(-1.4,18.8,-3.8),1.2},{4,Vector3.new(.2,17.6,0),1.7}}) do
  rod(m,p[b[1]],b[2],b[3],BARK_D);table.insert(ends,b[2])
 end
 for k=1,20 do
  local e=ends[(k-1)%#ends+1]
  local at=e+Vector3.new(R:NextNumber(-3.4,3.4),R:NextNumber(.6,4.2),R:NextNumber(-3.4,3.4))
  blob(m,Vector3.new(R:NextNumber(6,9.5),R:NextNumber(4.2,6.2),R:NextNumber(5.6,8.6)),CFrame.new(at)*CFrame.Angles(0,R:NextNumber(0,3),0),PINK[R:NextInteger(1,#PINK)])
 end
 local fall=anchor(m,Vector3.new(16,1,16),CFrame.new(0,19,0),'Petals')
 emitter(fall,{rate=7,life={5,7},speed={.4,1},spread=Vector2.new(180,180),accel=Vector3.new(.4,-1.4,0),drag=.4,size={.35,.25},color=PINK[1],alpha={0,.3}})
end

-- Amethyst Cluster (Epic): a heap of dark rock with purple crystals as tall
-- as three of you breaking out of it, lit from inside.
B.amethyst=function(m,R)
 local ROCK={rgb(76,72,88),rgb(94,90,106),rgb(64,60,74)}
 for k=1,7 do
  local a=k/7*math.pi*2+R:NextNumber(-.3,.3);local r=k==1 and 0 or R:NextNumber(1.6,3.4)
  box(m,Vector3.new(R:NextNumber(5,8.5),R:NextNumber(3,5.2),R:NextNumber(4.6,7.6)),CFrame.new(math.cos(a)*r,R:NextNumber(1.4,2.6),math.sin(a)*r)*CFrame.Angles(math.rad(R:NextNumber(-14,14)),R:NextNumber(0,6.28),math.rad(R:NextNumber(-14,14))),ROCK[k%3+1],S)
 end
 local VIOLET=rgb(176,110,255)
 for k=1,10 do
  local a=R:NextNumber(0,math.pi*2);local r=k<=2 and R:NextNumber(0,.8) or R:NextNumber(1,3.6)
  local lean=k<=2 and R:NextNumber(0,.18) or R:NextNumber(.25,.7)
  local dir=Vector3.new(math.cos(a)*lean,1,math.sin(a)*lean).Unit
  local len=k<=2 and R:NextNumber(12,15) or R:NextNumber(4.5,9.5)
  crystal(m,Vector3.new(math.cos(a)*r,3.2,math.sin(a)*r),dir,len,k<=2 and 2.4 or R:NextNumber(1.2,1.9),k%3==0 and rgb(214,160,255) or VIOLET)
 end
 local glow=anchor(m,Vector3.new(1,1,1),CFrame.new(0,8,0),'Glow')
 light(glow,VIOLET,26,1.2)
 emitter(glow,{texture=SPARK,rate=3,life={1.5,2.5},speed={.5,1.5},spread=Vector2.new(180,180),size={.5,0},color=rgb(220,180,255),glow=1})
end

-- Star Dish (Epic): a big white dish on a turntable, listening to the sky;
-- its head turns slowly round (the client turns its Head).
B.dish=function(m,R)
 cyl(m,1.2,8.4,CFrame.new(0,.6,0),STEEL,S)
 box(m,Vector3.new(2.6,5.2,2.6),CFrame.new(0,3.8,0),METAL,S)
 cyl(m,.8,4.4,CFrame.new(0,6.8,0),STEEL,S)
 local head=Instance.new('Model');head.Name='Head'
 local pivot=Vector3.new(0,7.2,0)
 for _,x in ipairs({-2.4,2.4}) do box(head,Vector3.new(.7,4.2,1.2),CFrame.new(x,9.2,0),METAL) end
 rod(head,Vector3.new(-2.4,10.4,0),Vector3.new(2.4,10.4,0),.9,METAL)
 local n=Vector3.new(0,math.sin(math.rad(38)),-math.cos(math.rad(38)))
 local c=Vector3.new(0,10.6,0)+n*.8
 for i,s in ipairs({{0,13,.5},{-.55,10.4,.5},{-.95,7.6,.5},{-1.25,4.6,.5},{-1.45,2,.5}}) do
  disc(head,s[3],s[2],c+n*s[1],n,i%2==1 and WHITE or rgb(226,228,234))
 end
 local feed=c+n*5
 for k=0,2 do
  local a=k/3*math.pi*2
  local side=n:Cross(Vector3.xAxis).Unit
  local up=n:Cross(side).Unit
  local rim=c+(side*math.cos(a)+up*math.sin(a))*6
  rod(head,rim,feed,.3,METAL)
 end
 ball(head,1.3,CFrame.new(feed),WHITE)
 ball(head,.7,CFrame.new(feed+n*.7),rgb(120,232,190),{mat=NEON,noShadow=true})
 head.WorldPivot=CFrame.new(pivot)
 head:SetAttribute('SpinRate',.22);head:SetAttribute('SpinAxis','Y')
 game:GetService('CollectionService'):AddTag(head,'MA_DecorSpin')
 head.Parent=m
end

-- Drone Statue (Legendary): your drone in marble and gold: a stepped plinth
-- and on it a grey cube drone three times your height, its green eye lit.
B.statue=function(m,R)
 local MARBLE,MARBLE_D=rgb(242,240,234),rgb(214,210,204)
 box(m,Vector3.new(11.4,1.2,11.4),CFrame.new(0,.6,0),MARBLE_D,S)
 box(m,Vector3.new(9.8,1.2,9.8),CFrame.new(0,1.8,0),MARBLE,S)
 box(m,Vector3.new(7.8,6,7.8),CFrame.new(0,5.4,0),MARBLE,S)
 box(m,Vector3.new(8.1,.5,8.1),CFrame.new(0,7.7,0),GOLD,{mat=SMOOTH})
 box(m,Vector3.new(8.8,.8,8.8),CFrame.new(0,8.8,0),MARBLE_D,S)
 box(m,Vector3.new(3.8,1.3,.25),CFrame.new(0,5.2,-3.95),GOLD)
 local D0=CFrame.new(0,13.4,0)*CFrame.Angles(math.rad(-7),math.rad(18),math.rad(5))
 box(m,Vector3.new(7.2,7.2,7.2),D0,rgb(132,136,148),S)
 box(m,Vector3.new(7.3,.4,7.3),D0*CFrame.new(0,-1.6,0),rgb(108,112,124))
 box(m,Vector3.new(4.8,1.1,.4),D0*CFrame.new(0,1,-3.65),rgb(40,200,104),{mat=NEON,noShadow=true})
 cyl(m,2.4,.35,D0*CFrame.new(-2,4.6,0),METAL)
 ball(m,.8,D0*CFrame.new(-2,5.9,0),rgb(40,200,104),{mat=NEON,noShadow=true})
 for _,c in ipairs({{-2.6,-2.6},{2.6,-2.6},{-2.6,2.6},{2.6,2.6}}) do box(m,Vector3.new(.4,1.2,.4),D0*CFrame.new(c[1],4.2,c[2]),METAL) end
 cyl(m,.4,8.6,D0*CFrame.new(0,4.95,0),rgb(64,66,76))
 for k=0,2 do box(m,Vector3.new(7.8,.2,1),D0*CFrame.new(0,5.25,0)*CFrame.Angles(0,k*math.pi/3,0),rgb(90,92,104)) end
end

-- Prism Tree (Legendary): a dark tree whose branches end in crystals of
-- every ore, Amber to Diamond, glowing. 25 tall.
B.prism=function(m,R)
 cyl(m,2,10.4,CFrame.new(0,1,0),rgb(52,50,62),S)
 cyl(m,.6,11.2,CFrame.new(0,2.1,0),rgb(40,38,48),S)
 local DARK=rgb(66,60,80)
 local p={Vector3.new(0,2.2,0),Vector3.new(.5,7,.3),Vector3.new(-.3,11.5,-.2),Vector3.new(.2,15,0)}
 for i,d in ipairs({2.7,2.2,1.8}) do rod(m,p[i],p[i+1],d,DARK,S) end
 local tips={{3,Vector3.new(-6,15.6,1.4)},{3,Vector3.new(5.6,16.2,-1.6)},{4,Vector3.new(2.2,19.4,4.4)},{4,Vector3.new(-2.6,19.8,-4.2)},{4,Vector3.new(.2,20.5,0)}}
 for i,t in ipairs(tips) do
  rod(m,p[t[1]],t[2],1.1,DARK)
  local color=ORE[i]
  for k=1,3 do
   local a=R:NextNumber(0,6.28)
   local dir=Vector3.new(math.cos(a)*R:NextNumber(.3,.8),1,math.sin(a)*R:NextNumber(.3,.8))
   crystal(m,t[2],dir,k==1 and R:NextNumber(4.4,5.6) or R:NextNumber(2.6,3.8),k==1 and 1.7 or 1.2,color)
  end
 end
 local glow=anchor(m,Vector3.new(1,1,1),CFrame.new(0,17,0),'Glow')
 light(glow,rgb(236,232,255),28,1.1)
 emitter(glow,{texture=SPARK,rate=4,life={1.5,2.5},speed={.6,1.6},spread=Vector2.new(180,180),size={.55,0},color=rgb(255,250,230),glow=1})
end

-- Moon Rocket (Mythic): a white rocket on its launch pad beside an orange
-- gantry, its engine glowing and steaming a little. 33 tall.
B.rocket=function(m,R)
 local ACCENT=rgb(64,200,190)
 local GANTRY=rgb(236,112,72)
 cyl(m,1.2,15,CFrame.new(0,.6,0),rgb(70,72,82),S)
 cyl(m,.1,13.8,CFrame.new(0,1.25,0),WHITE)
 cyl(m,.12,12.4,CFrame.new(0,1.27,0),rgb(56,58,66))
 for k=0,2 do
  local a=k/3*math.pi*2+math.pi/6
  rod(m,Vector3.new(math.cos(a)*5.6,1.2,math.sin(a)*5.6),Vector3.new(math.cos(a)*2.6,5.4,math.sin(a)*2.6),.7,METAL,S)
 end
 cyl(m,2.2,3.8,CFrame.new(0,2.7,0),rgb(54,56,64),S)
 local glow=cyl(m,.2,3,CFrame.new(0,1.5,0),rgb(255,150,70),{mat=NEON,noShadow=true})
 light(glow,rgb(255,150,70),18,1.4)
 emitter(glow,{texture=SMOKE,rate=2,life={2,3.5},speed={1,2.5},spread=Vector2.new(60,60),size={2.5,6},color=rgb(240,240,240),alpha={.5,1},accel=Vector3.new(0,1.2,0)})
 cyl(m,20,6,CFrame.new(0,13.8,0),WHITE,S)
 cyl(m,1.2,6.12,CFrame.new(0,6.2,0),ACCENT)
 cyl(m,1.2,6.12,CFrame.new(0,21.4,0),ACCENT)
 disc(m,.3,2.6,Vector3.new(0,17.2,-3),Vector3.zAxis,rgb(54,56,64))
 disc(m,.35,1.9,Vector3.new(0,17.2,-3.04),Vector3.zAxis,rgb(150,220,255),{mat=NEON,noShadow=true})
 local y=23.8
 for i,s in ipairs({{5.2,1.6},{4.2,1.6},{3.1,1.5},{2,1.4},{1,1.2}}) do
  cyl(m,s[2],s[1],CFrame.new(0,y+s[2]/2,0),i==4 and ACCENT or WHITE,S)
  y+=s[2]
 end
 ball(m,.9,CFrame.new(0,y+.2,0),ACCENT)
 for k=0,2 do
  local a=k/3*math.pi*2+math.pi/2
  local outward=Vector3.new(math.cos(a),0,math.sin(a))
  local at=outward*5.1+Vector3.new(0,7.4,0)
  wedge(m,Vector3.new(.7,7.6,4.4),CFrame.lookAt(at,at+outward),k==0 and ACCENT or WHITE,S)
 end
 local gx=9.6
 for _,c in ipairs({{-1.4,-1.4},{1.4,-1.4},{-1.4,1.4},{1.4,1.4}}) do box(m,Vector3.new(.55,27,.55),CFrame.new(gx+c[1],14.7,c[2]),GANTRY,S) end
 for k=0,6 do
  local yy=3+k*3.9
  box(m,Vector3.new(3.4,.4,.4),CFrame.new(gx,yy,-1.4),GANTRY);box(m,Vector3.new(3.4,.4,.4),CFrame.new(gx,yy,1.4),GANTRY)
  box(m,Vector3.new(.4,.4,3.4),CFrame.new(gx-1.4,yy+1.95,0),GANTRY);box(m,Vector3.new(.4,.4,3.4),CFrame.new(gx+1.4,yy+1.95,0),GANTRY)
 end
 box(m,Vector3.new(4.2,.6,4.2),CFrame.new(gx,28.4,0),GANTRY,S)
 box(m,Vector3.new(5.6,.8,1.4),CFrame.new(gx-4.4,22.6,0),GANTRY,S)
 ball(m,.8,CFrame.new(gx,29.2,0),rgb(255,240,200),{mat=NEON,noShadow=true})
end

------------------------------------------------------------------ the catalog
-- tier: its rarity (Shops.STOCK_TIERS: Common, Uncommon, Rare, Epic,
-- Legendary, Mythic); chance: how often a round's shelf has it; qty: how
-- many when it does; r: its foot, a circle in studs (nothing else stands
-- in it, and it stays on the plot); h: about how tall.
D.LIST={
 {id='fern',name='Fern Urn',tier=1,price=250,chance=.9,qty={2,4},r=4.6,h=10,blurb='A big soft fern in a clay urn'},
 {id='cairn',name='Stone Cairn',tier=1,price=300,chance=.85,qty={2,4},r=4,h=10,blurb='Smooth stones, stacked just so'},
 {id='snake',name='Snake Plant',tier=1,price=400,chance=.8,qty={2,3},r=3.6,h=19,blurb='Tall, tough and hard to kill'},
 {id='bench',name='Park Bench',tier=1,price=500,chance=.7,qty={1,3},r=6,h=6,blurb='Two seats. Sit and watch the clouds'},
 {id='lamp',name='Lamp Post',tier=1,price=600,chance=.75,qty={2,4},r=2,h=21,blurb='A warm light for the night'},
 {id='firepit',name='Fire Pit',tier=2,price=1800,chance=.5,qty={1,2},r=8.6,h=8,blurb='Crackles all night. Two log seats'},
 {id='monstera',name='Monstera',tier=2,price=2500,chance=.55,qty={1,2},r=4.4,h=16,blurb='Huge leaves, big mood'},
 {id='arch',name='Ivy Arch',tier=2,price=3200,chance=.45,qty={1,2},r=7.4,h=20,blurb='Walk under it. Flowers included'},
 {id='palm',name='Sky Palm',tier=2,price=4000,chance=.45,qty={1,2},r=4.6,h=26,blurb='A palm, up in the sky'},
 {id='mushroom',name='Bounce Mushrooms',tier=3,price=15000,chance=.3,qty={1,2},r=7,h=20,blurb='Jump on the caps'},
 {id='turbine',name='Wind Turbine',tier=3,price=22000,chance=.28,qty={1,1},r=3,h=38,blurb='Turns slowly in the high wind'},
 {id='bonsai',name='Cloud Bonsai',tier=3,price=28000,chance=.25,qty={1,1},r=6.8,h=17,blurb='An old tree, kept small. Still big'},
 {id='fountain',name='Tiered Fountain',tier=3,price=40000,chance=.22,qty={1,1},r=8.8,h=15,blurb='Make a wish'},
 {id='dish',name='Star Dish',tier=4,price=120000,chance=.15,qty={1,1},r=4.4,h=17,blurb='Listens to the stars'},
 {id='cherry',name='Blossom Tree',tier=4,price=150000,chance=.14,qty={1,1},r=6.8,h=27,blurb='Petals fall all day'},
 {id='amethyst',name='Amethyst Cluster',tier=4,price=240000,chance=.12,qty={1,1},r=5.6,h=18,blurb='Purple crystals, three of you tall'},
 {id='statue',name='Drone Statue',tier=5,price=1800000,chance=.06,qty={1,1},r=5.8,h=19,blurb='Your drone, in marble and gold'},
 {id='prism',name='Prism Tree',tier=5,price=4500000,chance=.05,qty={1,1},r=5.6,h=25,blurb='Crystals of every ore'},
 {id='rocket',name='Moon Rocket',tier=6,price=40000000,chance=.025,qty={1,1},r=11,h=33,blurb='Ready for launch'},
}
D.BY_ID={}
for i,item in ipairs(D.LIST) do item.index=i;item.seed=i*7717+31;D.BY_ID[item.id]=item end

-- Its model, in local space (see B). Nil for an unknown id.
function D.build(id)
 local item=D.BY_ID[id]
 local make=item and B[id]
 if not make then return nil end
 local m=Instance.new('Model');m.Name=item.name
 make(m,Random.new(item.seed))
 m.WorldPivot=CFrame.new()
 m:SetAttribute('DecorId',id)
 return m
end

-- A person for scale (the shop's cards): a plain grey figure 5 studs tall
-- standing at the thing's left, so a card shows how big the thing is.
function D.figure(m)
 local cf,size=m:GetBoundingBox()
 local x=cf.Position.X-size.X/2-1.6
 local z=cf.Position.Z-size.Z*.2
 local f=Instance.new('Model');f.Name='Figure'
 local G,G2=rgb(150,152,160),rgb(122,124,132)
 for _,lx in ipairs({-.5,.5}) do box(f,Vector3.new(.9,2.1,.9),CFrame.new(x+lx,1.05,z),G2) end
 box(f,Vector3.new(2,2,1),CFrame.new(x,3.1,z),G)
 for _,ax in ipairs({-1.45,1.45}) do box(f,Vector3.new(.85,2,.85),CFrame.new(x+ax,3.1,z),G2) end
 box(f,Vector3.new(1.15,1.15,1.15),CFrame.new(x,4.7,z),G)
 for _,p in ipairs(f:GetChildren()) do p.CastShadow=false end
 f.Parent=m
 return f
end

------------------------------------------------------------------ the shop
local shelfCache={}
function D.round(t) return math.floor((t or os.time())/D.EVERY) end
-- Seconds to the next restock at time t.
function D.leftIn(t) return D.EVERY-(t%D.EVERY) end
-- The shelf of round `round`: {[id]=qty} (0: not this time). From the
-- round's number alone, so every server and client shows the same shelf.
-- Never fewer than three things: the Commons fill in.
function D.shelf(round)
 local hit=shelfCache[round]
 if hit then return hit end
 local R=Random.new(round*6151+D.SALT)
 local shelf,n={},0
 for _,item in ipairs(D.LIST) do
  local q=0
  if R:NextNumber()<item.chance then q=R:NextInteger(item.qty[1],item.qty[2]) end
  shelf[item.id]=q
  if q>0 then n+=1 end
 end
 for _,item in ipairs(D.LIST) do
  if n>=3 then break end
  if item.tier==1 and shelf[item.id]==0 then shelf[item.id]=item.qty[1];n+=1 end
 end
 if #shelfCache>4 then table.clear(shelfCache) end
 shelfCache[round]=shelf
 return shelf
end
-- The rarest thing on a round's shelf (for the server's shout), or nil.
function D.highlight(round)
 local best
 for _,item in ipairs(D.LIST) do
  if (D.shelf(round)[item.id] or 0)>0 and (not best or item.tier>best.tier) then best=item end
 end
 return best
end

------------------------------------------------------------------ the save
local function num(v) return type(v)=='number' and v==v and v>-1e9 and v<1e9 end
-- profile.decor, made or repaired in place.
function D.state(p)
 local s=p.decor
 if type(s)~='table' then s={};p.decor=s end
 if type(s.box)~='table' then s.box={} end
 for id,n in pairs(s.box) do
  if type(id)~='string' or not D.BY_ID[id] or not num(n) or n<1 then s.box[id]=nil
  else s.box[id]=math.min(math.floor(n),D.MAX_BOX) end
 end
 if type(s.placed)~='table' then s.placed={} end
 local keep,seen={},{}
 for _,e in ipairs(s.placed) do
  if #keep>=D.MAX_PLACED then break end
  if type(e)=='table' and type(e.id)=='string' and D.BY_ID[e.id] and num(e.x) and num(e.z) and math.abs(e.x)<=D.EDGE and math.abs(e.z)<=D.EDGE and num(e.k) and not seen[e.k] then
   e.yaw=num(e.yaw) and (math.floor(e.yaw/15+.5)*15)%360 or 0
   seen[e.k]=true
   table.insert(keep,e)
  end
 end
 s.placed=keep
 if not num(s.next) or s.next<1 then s.next=1 end
 s.next=math.floor(s.next)
 for _,e in ipairs(keep) do if e.k>=s.next then s.next=math.floor(e.k)+1 end end
 local shop=s.shop
 if type(shop)~='table' or not num(shop.round) or type(shop.bought)~='table' then s.shop={round=-1,bought={}} end
 return s
end
-- How many of id you have in the box (works on the client's copy too).
function D.have(p,id)
 local s=type(p)=='table' and p.decor
 local box=type(s)=='table' and type(s.box)=='table' and s.box
 return box and tonumber(box[id]) or 0
end
function D.placedOf(p)
 local s=type(p)=='table' and p.decor
 return type(s)=='table' and type(s.placed)=='table' and s.placed or {}
end
-- Bought this round, per thing.
function D.bought(p,round,id)
 local s=type(p)=='table' and type(p.decor)=='table' and p.decor.shop
 if type(s)~='table' or s.round~=round or type(s.bought)~='table' then return 0 end
 return tonumber(s.bought[id]) or 0
end
-- What profile p can still buy of id this round, and why not.
function D.left(p,round,id)
 local item=D.BY_ID[id]
 if not item then return 0,'Unknown' end
 local have=D.shelf(round)[id] or 0
 if have<=0 then return 0,'Not in stock' end
 local left=have-D.bought(p,round,id)
 if left<=0 then return 0,'Sold out' end
 if D.have(p,id)>=D.MAX_BOX then return 0,'Your box is full' end
 return left,nil
end
-- One thing off the shelf into your box. `round` is the server's own; the
-- client's must match it (a buy sent just before a restock is refused).
-- robux: paid in Robux (Shops.Robux); `round` is the one the prompt went up in.
function D.buy(p,id,round,seenRound,tx,expectedRun,robux)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Decor' and receipt.id==tx then
   if receipt.result.id~=id then return false,'Transaction ID already used' end
   return true,receipt.result
  end
 end
 local item=type(id)=='string' and D.BY_ID[id]
 if not item then return false,'Unknown decoration' end
 if seenRound~=round then return false,'Restocked; look again' end
 local left,why=D.left(p,round,id)
 if left<1 then return false,why end
 local price=robux and 0 or item.price
 if Shops.balance(p,'Quartz')<price then return false,'Need $'..price end
 local s=D.state(p)
 if not (robux and type(s.shop.round)=='number' and s.shop.round>round) then
  if s.shop.round~=round then s.shop={round=round,bought={}} end
  s.shop.bought[id]=(tonumber(s.shop.bought[id]) or 0)+1
 end
 s.box[id]=(s.box[id] or 0)+1
 p.run.wallet.Quartz-=price;p.run.credits=p.run.wallet.Quartz
 local result={id=id,name=item.name,tier=item.tier,cost=price,round=round,runId=p.run.id}
 table.insert(p.receipts,{operation='Decor',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end

------------------------------------------------------------------ the plot
-- A plot's frame: its centre on the deck, -Z toward the hub. Plot-local x
-- runs across the plot, z out from the hub (+z the far edge).
function D.frame(plot)
 local c=plot:GetAttribute('Center')
 local deg=plot:GetAttribute('AngleDegrees')
 if typeof(c)~='Vector3' or type(deg)~='number' then return nil end
 local a=math.rad(deg)
 local out=Vector3.new(math.cos(a),0,math.sin(a))
 return CFrame.lookAt(c,c-out)
end
-- Where a placed entry stands in the world (floorY: the deck's top).
function D.cframe(frame,floorY,x,z,yaw)
 local at=frame*CFrame.new(x,0,z)
 return CFrame.new(at.X,floorY+D.FLOOR_LIFT,at.Z)*frame.Rotation*CFrame.Angles(0,math.rad(yaw or 0),0)
end
-- Kept clear on every plot (plot-local x, z): the ore shelf and its board,
-- the area table and the kindness jar (Config.PlotDisplays, nine in from the
-- inner edge), the way in from the gate past the orbital storage, and the
-- drone printers' kiosk in the far corner.
D.RESERVED={
 {x0=9,x1=33,z0=-40,z1=-23},
 {x0=-30,x1=-12,z0=-40,z1=-22},
 {x0=-7,x1=7,z0=-40,z1=-18},
 {x0=34.5,x1=40,z0=29,z1=35}, -- the printers' pay kiosk (Server printersStep)
}
local function hitsRect(x,z,r,q)
 local cx,cz=math.clamp(x,q.x0,q.x1),math.clamp(z,q.z0,q.z1)
 return (x-cx)^2+(z-cz)^2<r*r
end
-- Whether id can stand at (x, z) among `placed` (ignoring the entry keyed
-- `ignore`), and why not.
function D.canPlace(placed,id,x,z,ignore)
 local item=D.BY_ID[id]
 if not item then return false,'Unknown' end
 if not (num(x) and num(z)) then return false,'Off your plot' end
 local r=item.r
 if math.abs(x)+r>D.EDGE+.01 or math.abs(z)+r>D.EDGE+.01 then return false,'Off your plot' end
 for _,q in ipairs(D.RESERVED) do if hitsRect(x,z,r,q) then return false,'Keep the way in clear' end end
 local n=0
 for _,e in ipairs(placed or {}) do
  if e.k~=ignore then
   n+=1
   local o=D.BY_ID[e.id]
   if o and (e.x-x)^2+(e.z-z)^2<(o.r+r-.3)^2 then return false,'Too close to your '..o.name end
  end
 end
 if n>=D.MAX_PLACED then return false,'Your plot is full' end
 return true,nil
end
-- Snapped to the half-stud grid and the 15-degree turn.
function D.snap(x,z,yaw)
 return math.floor(x*2+.5)/2,math.floor(z*2+.5)/2,(math.floor((tonumber(yaw) or 0)/15+.5)*15)%360
end
-- Takes one of id out of the box and stands it at (x, z) turned yaw.
function D.place(p,id,x,z,yaw)
 local s=D.state(p)
 if not D.BY_ID[id] then return false,'Unknown' end
 if (s.box[id] or 0)<1 then return false,'You have none left' end
 if not (num(x) and num(z)) then return false,'Off your plot' end
 x,z,yaw=D.snap(x,z,yaw)
 local ok,why=D.canPlace(s.placed,id,x,z)
 if not ok then return false,why end
 local e={k=s.next,id=id,x=x,z=z,yaw=yaw}
 s.next+=1
 s.box[id]-=1
 if s.box[id]<=0 then s.box[id]=nil end
 table.insert(s.placed,e)
 return true,e
end
-- Picks the entry keyed k up, back into the box.
function D.pick(p,k)
 local s=D.state(p)
 for i,e in ipairs(s.placed) do
  if e.k==k then
   table.remove(s.placed,i)
   s.box[e.id]=math.min(D.MAX_BOX,(s.box[e.id] or 0)+1)
   return true,e
  end
 end
 return false,'Not found'
end
-- A short string that changes when anything placed changes.
function D.signature(placed)
 local t={}
 for _,e in ipairs(placed or {}) do table.insert(t,e.k..':'..e.id..':'..e.x..':'..e.z..':'..e.yaw) end
 return table.concat(t,'|')
end
-- The drone printers' places (Server scene.printSpot): rows of seven from the
-- plot's far edge inward, as they always stood, skipping any place a
-- decoration or the way in takes. A packed plot puts the rest back where
-- they would have stood. Plot-local {x, z}, one per printer.
function D.printerSlots(placed,count)
 local free,taken={},{}
 for row=0,8 do
  local z=32-row*8
  for col=0,6 do
   local x=29-col*8
   local hit=false
   for _,q in ipairs(D.RESERVED) do if hitsRect(x,z,4.2,q) then hit=true;break end end
   if not hit then
    for _,e in ipairs(placed or {}) do
     local o=D.BY_ID[e.id]
     if o and (e.x-x)^2+(e.z-z)^2<(o.r+3.6)^2 then hit=true;break end
    end
   end
   table.insert(hit and taken or free,Vector2.new(x,z))
   if #free>=count then return free end
  end
 end
 for _,v in ipairs(taken) do
  if #free>=count then break end
  table.insert(free,v)
 end
 return free
end
-- A clear spot to wake on (Server scene.plotWake): the plot's middle, or
-- the nearest place round it that nothing stands on.
function D.freeSpot(placed)
 local function clear(x,z)
  for _,e in ipairs(placed or {}) do
   local o=D.BY_ID[e.id]
   if o and (e.x-x)^2+(e.z-z)^2<(o.r+2.5)^2 then return false end
  end
  return true
 end
 for ring=0,6 do
  local n=ring==0 and 1 or ring*6
  for k=0,n-1 do
   local a=k/n*math.pi*2
   local x,z=math.cos(a)*ring*5,math.sin(a)*ring*5
   if clear(x,z) then return x,z end
  end
 end
 return 0,0
end
return D
