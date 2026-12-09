-- The things on the shops' shelves, as small models (owner, Dec 6: "every
-- model in the shop makes no sense, and looks ugly"). Before, one maker a
-- slot drew every thing in it the same and only the colour changed: the
-- Hand Vac, the Shop Vac and the Storm Vac were one bin with a row of loose
-- cubes for a hose; every backpack was one box. Now each thing is the thing
-- its name says. And the things are futuristic (owner, Dec 6, later: "the
-- upgrades and models are futuristic! dont do model vacuums. do like
-- vacuum cell ... or like magnetic boots"; "the scale and lassos make no
-- sense, along with magnifiying glass. like why are they old timy"): a
-- Storage Pod is a capsule with a lit window, a scanner throws a fan of
-- light or floats its sample over a lit pad, a tether is a reel of cable
-- with a magnet or a claw on its line, a beacon is a steel post with a lit
-- head. No cloth sacks, balances, magnifying glasses, ropes or wood. Each is built
-- from a few plain solids (blocks, cylinders, balls, wedges, round blobs)
-- in the thing's own colour with wood, steel and dark trim, chunky like a
-- toy, so the black outline the shop draws round it (DroneBayView's rim)
-- reads at 88 px on the counter and at 400 on the stage. Nothing here
-- moves. Front is +Z, up is +Y; A.model(e) returns the Model for a Gear
-- entry (Shops.GEAR: its slot, id, colour, pick, step), A.angle(e) the side
-- the shop's camera stands on.
-- Inlined into ShopView by tools/build.py (as CrewAbilities is into CrewView).
local A={}
local WHITE,BLACK=Color3.new(1,1,1),Color3.new(0,0,0)
local function C(r,g,b) return Color3.fromRGB(r,g,b) end
local WOOD,WOOD_D=C(178,126,80),C(122,84,56)
local DARK=C(58,54,64)
local STEEL,STEEL_D=C(208,214,226),C(132,138,154)
local GOLD=C(255,204,72)
local ROCK=C(150,146,152)
local RED=C(236,70,72)
local GLASS=C(190,232,246)
local SMOOTH,NEON=Enum.Material.SmoothPlastic,Enum.Material.Neon
local PI=math.pi
local V=Vector3.new
local function tint(c,k) return k>=0 and c:Lerp(WHITE,k) or c:Lerp(BLACK,-k) end
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end

------------------------------------------------------------------ solids
local function part(m,class,size,cf,color,mat)
 local p=Instance.new(class);p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or SMOOTH;p.Parent=m
 return p
end
local function at(x,y,z) return CFrame.new(x or 0,y or 0,z or 0) end
local function rot(x,y,z) return CFrame.Angles(math.rad(x or 0),math.rad(y or 0),math.rad(z or 0)) end
local function box(m,x,y,z,cf,color,mat) return part(m,'Part',V(x,y,z),cf,color,mat) end
-- A cylinder `d` across and `len` long, along cf's X.
local function rod(m,d,len,cf,color,mat)
 local p=part(m,'Part',V(len,d,d),cf,color,mat);p.Shape=Enum.PartType.Cylinder;return p
end
local STAND=CFrame.Angles(0,0,PI/2)
local AHEAD=CFrame.Angles(0,PI/2,0)
-- The same standing up (along cf's Y) and lying front to back (along cf's Z).
local function post(m,d,h,cf,color,mat) return rod(m,d,h,cf*STAND,color,mat) end
local function axle(m,d,len,cf,color,mat) return rod(m,d,len,cf*AHEAD,color,mat) end
local function ball(m,d,cf,color,mat)
 local p=part(m,'Part',V(d,d,d),cf,color,mat);p.Shape=Enum.PartType.Ball;return p
end
-- A round blob of any proportions.
local function blob(m,x,y,z,cf,color,mat)
 local p=part(m,'Part',V(x,y,z),cf,color,mat)
 local s=Instance.new('SpecialMesh');s.MeshType=Enum.MeshType.Sphere;s.Parent=p
 return p
end
-- A right triangle `thick` deep: its square corner at p, its legs a and b.
local function tri(m,p,a,b,thick,color,mat)
 local y,z=a.Unit,-b.Unit
 return part(m,'WedgePart',V(thick,a.Magnitude,b.Magnitude),CFrame.fromMatrix(p+a/2+b/2,y:Cross(z),y,z),color,mat)
end
-- A cylinder from a to b; a run of them through points, a ball at each bend.
local function link(m,a,b,d,color,mat)
 local v=b-a
 if v.Magnitude<1e-3 then return end
 rod(m,d,v.Magnitude,CFrame.lookAt((a+b)/2,b)*AHEAD,color,mat)
end
local function pipe(m,pts,d,color,mat)
 for i=1,#pts-1 do link(m,pts[i],pts[i+1],d,color,mat) end
 for i=2,#pts-1 do ball(m,d,CFrame.new(pts[i]),color,mat) end
end
-- A hoop `R` round of rope `d` thick, lying in cf's XZ plane (from..to in
-- turns of a circle: all of it by default).
local function ring(m,cf,R,d,n,color,mat,from,to)
 from,to=from or 0,to or 1
 local pts={}
 for i=0,n do
  local a=(from+(to-from)*i/n)*PI*2
  pts[i+1]=(cf*CFrame.new(math.cos(a)*R,0,math.sin(a)*R)).Position
 end
 pipe(m,pts,d,color,mat)
 if to-from>=1 then ball(m,d,CFrame.new(pts[1]),color,mat) end
end
-- A cut gem: a cube stood on its corner, lit.
local function gem(m,s,cf,color)
 return box(m,s,s,s,cf*CFrame.Angles(math.rad(45),0,math.rad(35.26)),color,NEON)
end
-- A four-point star, lit, facing cf's Z: eight slivers round its middle.
local function star(m,s,cf,color)
 local L,W=s*.56,s*.17
 local o=cf.Position
 for i=0,3 do
  local a=cf:VectorToWorldSpace(V(math.cos(i*PI/2),math.sin(i*PI/2),0))
  local b=cf:VectorToWorldSpace(V(-math.sin(i*PI/2),math.cos(i*PI/2),0))
  tri(m,o,a*L,b*W,s*.14,color,NEON);tri(m,o,a*L,-b*W,s*.14,color,NEON)
 end
end
-- A lump of rock or ore.
local function lump(m,s,cf,color,mat)
 return box(m,s,s*.8,s*.9,cf*rot(18,34,12),color,mat)
end

-- Lean the whole thing: every part turned about the origin. (Not PivotTo:
-- a model with no primary part pivots about its bounding box, whose turn
-- is its first part's, so two things leaned the same came out differently.)
local function lean(m,cf)
 for _,p in ipairs(m:GetDescendants()) do
  if p:IsA('BasePart') then p.CFrame=cf*p.CFrame end
 end
end
local MAKE={}
------------------------------------------------------------------ pickaxes
-- A pick head across the top of a shaft at height `top`: two arms curving
-- down from the eye, each narrowing to a point.
local function pickHead(m,c,top,R,reach,fat)
 box(m,.72,.78,.62,at(0,top,0),tint(c,-.32))
 local n=5
 for s=-1,1,2 do
  for i=1,n do
   local t=(i-.5)/n
   local th=reach*t
   local tangent=V(s*math.cos(th),-math.sin(th),0)
   local normal=V(s*math.sin(th),math.cos(th),0)
   local pos=V(s*R*math.sin(th),top+.08+R*math.cos(th)-R,0)
   local len=R*reach/n*1.22
   local w=(.62-.36*t)*fat
   local deep=.48-.2*t
   if i<n then
    box(m,len,w,deep,CFrame.fromMatrix(pos,tangent,normal),c)
   else
    tri(m,pos-tangent*len*.5-normal*w*.5,normal*w,tangent*len*1.7,deep,tint(c,.28))
   end
  end
 end
end
MAKE.Pickaxe=function(m,c,e)
 local k=e.pick or {shape='one'}
 local long=e.slot=='Javelin'
 local wide=k.shape=='wide'
 local H=long and 6.2 or 4.6
 local head=long and STEEL or c
 post(m,.36,H,at(0,0,0),WOOD)
 post(m,.47,1,at(0,-H/2+.8,0),WOOD_D)
 post(m,.58,.24,at(0,-H/2+.12,0),DARK)
 local top=H/2-.45
 pickHead(m,head,top,wide and 3 or 2.7,math.rad(wide and 46 or 40),wide and 1.18 or 1)
 post(m,.52,.26,at(0,H/2+.02,0),tint(head,-.32))
 -- (A cross-breaking pick has a third point, up through the eye.)
 if k.shape~='one' and not long then
  for s=-1,1,2 do tri(m,V(0,top+.36,-.2),V(0,.75,0),V(s*.3,0,0),.4,tint(head,.28)) end
 end
 -- (One that bursts carries a lit stone in the eye, both faces.)
 if k.every then
  gem(m,.46,at(0,top,.34),tint(c,.6));gem(m,.46,at(0,top,-.34),tint(c,.6))
 end
 if wide then
  for s=-1,1,2 do tri(m,V(s*.62,top+.3,-.18),V(0,.42,0),V(s*.34,0,0),.36,tint(head,.28)) end
 end
 if long then
  -- The Javelin: a throwing flag under the head, a spike for a foot.
  tri(m,V(.18,top-1.5,-.04),V(0,.95,0),V(1.5,0,0),.08,WHITE)
  for s=-1,1,2 do tri(m,V(0,-H/2,-.15),V(0,-.7,0),V(s*.24,0,0),.3,STEEL) end
 end
 lean(m,rot(0,0,-26))
end
MAKE.Javelin=MAKE.Pickaxe

------------------------------------------------------------------ dig tools
-- A stepped screw: rings narrowing to a point, in two tones.
local function screw(m,c,cf,d,step,n,glow)
 for i=0,n-1 do
  local w=d*(1-i/(n+.6))
  post(m,w,step*.96,cf*at(0,-step*i,0),i%2==0 and c or tint(c,-.3))
  box(m,w*.36,step*.9,w*.36,cf*CFrame.Angles(0,i*1.05,0)*at(w*.44,-step*i,0),tint(c,.3))
 end
 post(m,d*.16,step*.9,cf*at(0,-step*n+step*.1,0),glow or tint(c,.4),glow and NEON or nil)
end
local DIG={}
-- Plasma Spade: a D-handle, a shaft, a pointed blade with a lit edge.
DIG.dig1=function(m,c)
 post(m,.3,3,at(0,.75,0),STEEL_D)
 box(m,1.15,.26,.32,at(0,2.85,0),DARK);box(m,1.15,.24,.32,at(0,2.2,0),DARK)
 for s=-1,1,2 do box(m,.24,.5,.32,at(s*.46,2.52,0),DARK) end
 post(m,.46,.75,at(0,-.85,0),tint(c,-.3))
 box(m,1.6,.2,.34,at(0,-1.22,0),tint(c,-.3))
 box(m,1.6,1.2,.18,at(0,-1.9,0),c)
 box(m,.2,1.5,.24,at(0,-1.9,.06),tint(c,.6),NEON)
 for s=-1,1,2 do
  tri(m,V(0,-2.5,-.09),V(0,-.9,0),V(s*.8,0,0),.18,c)
  link(m,V(s*.8,-2.5,.02),V(0,-3.4,.02),.14,tint(c,.6),NEON)
 end
 lean(m,rot(0,0,20))
end
-- Shaft Drill: two grips, a motor, a long screw.
DIG.dig2=function(m,c)
 box(m,1.5,1.2,1.2,at(0,1.7,0),c)
 box(m,1.6,.26,1.3,at(0,1.2,0),tint(c,-.3))
 box(m,.9,.4,.9,at(0,2.5,0),DARK)
 for s=-1,1,2 do
  rod(m,.26,1,at(s*1.2,1.9,0),STEEL_D);rod(m,.42,.8,at(s*1.9,1.9,0),DARK)
 end
 post(m,.6,.5,at(0,.85,0),DARK)
 post(m,.3,.5,at(0,.45,0),STEEL_D)
 screw(m,STEEL,at(0,.1,0),1.45,.42,7)
 lean(m,rot(0,0,14))
end
-- Core Borer: a wide toothed barrel under a motor, a crossbar to turn it.
DIG.dig3=function(m,c)
 post(m,1.7,2.2,at(0,-.5,0),c)
 post(m,1.84,.3,at(0,.5,0),tint(c,-.3));post(m,1.84,.3,at(0,-1.55,0),DARK)
 for i=0,7 do
  local cf=CFrame.Angles(0,i*PI/4,0)*at(.74,-1.9,0)
  box(m,.3,.5,.4,cf,STEEL)
 end
 post(m,1.1,.26,at(0,-1.75,0),ROCK)
 post(m,1.05,.8,at(0,1.05,0),DARK)
 post(m,.5,.5,at(0,1.7,0),STEEL_D)
 rod(m,.28,3.4,at(0,1.85,0),STEEL)
 for s=-1,1,2 do rod(m,.46,.8,at(s*1.55,1.85,0),tint(c,-.3)) end
 lean(m,rot(0,0,10))
end
MAKE['Dig tool']=function(m,c,e) (DIG[e.id] or DIG.dig1)(m,c,e) end

------------------------------------------------------------------ vacuums
-- A blower: a barrel with a flared mouth at the front and the pull lit inside.
local function turbine(m,c,x,d,len)
 axle(m,d,len,at(x,0,0),c)
 axle(m,d+.22,.32,at(x,0,len/2-.55),tint(c,-.3))
 axle(m,d+.22,.32,at(x,0,-len/2+.45),tint(c,-.3))
 axle(m,d+.5,.36,at(x,0,len/2+.1),DARK)
 axle(m,d+.95,.26,at(x,0,len/2+.38),DARK)
 axle(m,d+.4,.08,at(x,0,len/2+.5),tint(c,.6),NEON)
 axle(m,d*.34,.34,at(x,0,len/2+.5),DARK)
 axle(m,d*.78,.4,at(x,0,-len/2-.18),DARK)
 axle(m,d*.5,.36,at(x,0,-len/2-.5),STEEL_D)
end
local VAC={}
-- Vacuum Cell: a stubby hand-held cell with a flat mouth and a loop to hold.
VAC.vac1=function(m,c)
 axle(m,1.5,2.1,at(0,0,-.35),c)
 axle(m,1.62,.4,at(0,0,-1.5),DARK)
 axle(m,1.25,.5,at(0,0,.9),tint(c,-.3))
 box(m,1,.62,1.3,at(0,-.22,1.6)*rot(14,0,0),DARK)
 box(m,1.7,.3,.5,at(0,-.55,2.3),DARK)
 box(m,1.5,.1,.3,at(0,-.55,2.5),tint(c,.6),NEON)
 pipe(m,{V(0,.6,-1.25),V(0,1.4,-1),V(0,1.4,.15),V(0,.65,.45)},.32,DARK)
 box(m,.34,.16,.42,at(0,1.58,-.35),tint(c,.5))
 for i=-1,1 do box(m,.1,.5,.12,at(.76,0,-.6+i*.3),DARK) end
end
-- Vortex Tank: a drum on casters, a lid with a motor, a hose to its mouth.
VAC.vac2=function(m,c)
 post(m,2.3,2,at(0,0,0),c)
 post(m,2.42,.24,at(0,-.5,0),tint(c,-.3))
 post(m,2.46,.5,at(0,1.2,0),DARK)
 post(m,1.3,.5,at(0,1.65,0),DARK)
 post(m,.9,.16,at(0,1.95,0),tint(c,.4))
 pipe(m,{V(-.95,1.4,0),V(-.95,2.15,0),V(.95,2.15,0),V(.95,1.4,0)},.22,STEEL_D)
 for i=0,2 do
  local cf=CFrame.Angles(0,i*PI*2/3+.5,0)*at(.9,-1.22,0)
  ball(m,.6,cf,DARK)
 end
 axle(m,.7,.4,at(0,.35,1.2),DARK)
 pipe(m,{V(0,.35,1.3),V(0,1,2),V(.25,1.05,2.75),V(.5,.3,3.3),V(.6,-.75,3.45)},.4,STEEL_D)
 box(m,.5,.5,.5,at(.6,-1,3.45),DARK)
 box(m,1.6,.34,.7,at(.6,-1.3,3.55),c)
 box(m,1.4,.1,.5,at(.6,-1.5,3.55),DARK)
end
-- Cyclone Turbine: one big blower with a grip under it and a bar on top.
VAC.vac3=function(m,c)
 turbine(m,c,0,1.7,2.5)
 box(m,.5,1.1,.6,at(0,-1.2,-.4)*rot(-14,0,0),DARK)
 box(m,.56,.3,.9,at(0,-1.75,-.3),DARK)
 pipe(m,{V(0,.8,-.9),V(0,1.45,-.7),V(0,1.45,.5),V(0,.8,.7)},.28,STEEL_D)
 for s=-1,1,2 do tri(m,V(s*.86,.05,-1.2),V(0,0,.9),V(s*.5,0,0),.14,tint(c,-.3)) end
end
-- Storm Core: two blowers side by side under a lit mast.
VAC.vac4=function(m,c)
 turbine(m,c,-.85,1.35,2.5);turbine(m,c,.85,1.35,2.5)
 box(m,.7,.7,2,at(0,.3,0),DARK)
 box(m,.5,1.1,.6,at(0,-1.05,-.4)*rot(-14,0,0),DARK)
 box(m,.56,.3,.9,at(0,-1.6,-.3),DARK)
 post(m,.2,1,at(0,1.1,-.3),STEEL_D)
 ball(m,.6,at(0,1.75,-.3),tint(c,.6),NEON)
 ring(m,at(0,1.75,-.3),.62,.1,10,STEEL)
end
MAKE.Vacuum=function(m,c,e) (VAC[e.id] or VAC.vac1)(m,c,e) end

------------------------------------------------------------------ backpacks
local BAG={}
-- Storage Pod: a capsule with two dark bands, a lit window, a handle.
BAG.bag1=function(m,c)
 post(m,2.1,1.5,at(0,-.1,0),c)
 ball(m,2.1,at(0,.65,0),c);ball(m,2.1,at(0,-.85,0),tint(c,-.16))
 post(m,2.2,.26,at(0,.6,0),DARK);post(m,2.2,.26,at(0,-.8,0),DARK)
 box(m,1,.9,.3,at(0,-.1,.95),DARK)
 box(m,.8,.7,.3,at(0,-.1,1),WHITE,NEON)
 pipe(m,{V(-.5,1.5,0),V(-.5,2,0),V(.5,2,0),V(.5,1.5,0)},.2,DARK)
end
-- Field Pack: a round-topped pack, a pocket on the front, a roll on top.
BAG.bag2=function(m,c)
 box(m,2.1,2,1.25,at(0,-.3,0),c)
 rod(m,1.25,2.1,at(0,.7,0),c)
 box(m,2.16,.5,1.3,at(0,.55,.02),tint(c,-.28))
 box(m,1.4,1,.36,at(0,-.65,.76),tint(c,.2))
 box(m,1.46,.3,.42,at(0,-.25,.76),tint(c,-.28))
 box(m,.34,.3,.12,at(0,.45,.7),GOLD)
 box(m,.24,.5,.1,at(0,.2,.68),tint(c,-.4))
 rod(m,.75,2.5,at(0,1.6,0),tint(c,-.34))
 for s=-1,1,2 do
  rod(m,.84,.2,at(s*.75,1.6,0),DARK)
  box(m,.36,2.3,.2,at(s*.6,-.2,-.7),DARK)
 end
end
-- Cargo Tube: a long round bag, two bands, two handles.
BAG.bag3=function(m,c)
 rod(m,1.8,3.4,at(0,0,0),c)
 for s=-1,1,2 do
  rod(m,1.9,.2,at(s*1.75,0,0),tint(c,-.34))
  rod(m,1.88,.24,at(s*.85,0,0),DARK)
  pipe(m,{V(-.85,.85,s*.3),V(-.6,1.5,s*.3),V(.6,1.5,s*.3),V(.85,.85,s*.3)},.2,DARK)
 end
 box(m,1,.5,.16,at(0,-.15,.86),tint(c,.26))
 box(m,3,.12,.16,at(0,.55,.74),tint(c,.5))
 box(m,.4,.3,.08,at(1.25,-.35,.84)*rot(0,0,12),WHITE)
end
-- Ore Crate: a slatted crate heaped with ore, straps to carry it.
BAG.bag4=function(m,c)
 box(m,2.5,1.9,1.9,at(0,-.3,0),c)
 for i=-1,1 do box(m,2.56,.12,1.96,at(0,-.3+i*.62,0),tint(c,-.34)) end
 for sx=-1,1,2 do for sz=-1,1,2 do box(m,.3,2.06,.3,at(sx*1.16,-.3,sz*.86),tint(c,-.42)) end end
 box(m,2.6,.2,2,at(0,.66,0),tint(c,-.42))
 box(m,2.1,.1,1.5,at(0,.7,0),DARK)
 lump(m,.95,at(-.55,1,.2),ROCK);lump(m,.8,at(.5,.95,-.25),tint(ROCK,-.2))
 lump(m,.7,at(.35,1.05,.45),ROCK);lump(m,.6,at(-.2,1.35,-.2),tint(ROCK,.2))
 gem(m,.52,at(.1,1.5,.25),C(255,170,60));gem(m,.4,at(-.75,1.3,-.35),C(226,75,112))
end
-- Cargo Pack: a frame pack, two stacked bags, pouches, a roll below.
BAG.bag5=function(m,c)
 box(m,2,1.7,1.15,at(0,-.25,0),c)
 box(m,1.8,1,1.05,at(0,1.15,0),tint(c,.22))
 box(m,1.86,.26,1.1,at(0,1.55,.02),tint(c,-.3))
 for s=-1,1,2 do
  box(m,.5,1.1,.85,at(s*1.25,-.4,.05),tint(c,-.2))
  box(m,.54,.24,.9,at(s*1.25,.05,.05),tint(c,-.42))
  pipe(m,{V(s*.8,-1.9,-.7),V(s*.8,2.1,-.7)},.16,STEEL_D)
 end
 link(m,V(-.8,2.1,-.7),V(.8,2.1,-.7),.16,STEEL_D)
 rod(m,.8,2.4,at(0,-1.55,.1),tint(c,-.34))
 for s=-1,1,2 do rod(m,.88,.18,at(s*.7,-1.55,.1),DARK) end
 box(m,.9,.6,.14,at(0,-.35,.62),tint(c,.3))
end
-- Mine Cart Pack: a little ore cart, heaped.
BAG.bag6=function(m,c)
 box(m,2.5,1.25,1.7,at(0,-.2,0),c)
 box(m,2.8,.24,2,at(0,.5,0),tint(c,-.34))
 for s=-1,1,2 do box(m,.2,1.25,1.76,at(s*.8,-.2,0),tint(c,-.2)) end
 box(m,2.2,.1,1.4,at(0,.56,0),DARK)
 for sx=-1,1,2 do for sz=-1,1,2 do
  rod(m,.85,.26,at(sx*.8,-1.15,sz*.75)*CFrame.Angles(0,PI/2,0),DARK)
  rod(m,.36,.3,at(sx*.8,-1.15,sz*.75)*CFrame.Angles(0,PI/2,0),STEEL)
 end end
 box(m,2.2,.2,.3,at(0,-1,0),STEEL_D)
 lump(m,1,at(-.5,.9,.15),ROCK);lump(m,.85,at(.55,.85,-.2),tint(ROCK,-.2));lump(m,.7,at(.1,1.3,.1),tint(ROCK,.15))
 gem(m,.5,at(.6,1.3,.3),C(150,230,255));gem(m,.4,at(-.6,1.4,-.2),C(166,115,217))
 box(m,.5,.4,.2,at(0,-.2,.95),STEEL_D)
end
-- Hauler: a ribbed hard case with a tank down each side.
BAG.bag7=function(m,c)
 box(m,2.3,2.7,1.5,at(0,0,0),c)
 for s=-1,1,2 do
  box(m,.24,2.76,1.56,at(s*.75,0,0),tint(c,-.3))
  post(m,.75,2.1,at(s*1.5,-.1,0),STEEL)
  post(m,.8,.24,at(s*1.5,.9,0),DARK);post(m,.8,.24,at(s*1.5,-1.1,0),DARK)
  ball(m,.75,at(s*1.5,.95,0),STEEL)
 end
 box(m,2.36,.3,1.56,at(0,1.25,0),DARK);box(m,2.36,.3,1.56,at(0,-1.25,0),DARK)
 box(m,1,1,.14,at(0,.1,.78),tint(c,.3))
 ring(m,at(0,.1,.9)*CFrame.Angles(PI/2,0,0),.3,.12,10,DARK)
 pipe(m,{V(-.5,1.4,0),V(-.5,1.85,0),V(.5,1.85,0),V(.5,1.4,0)},.2,DARK)
end
-- Star Hold: a banded chest with a round lid and a star on its lock.
BAG.bag8=function(m,c)
 box(m,2.7,1.3,1.8,at(0,-.55,0),c)
 rod(m,1.8,2.7,at(0,.1,0),tint(c,.12))
 for s=-1,1,2 do
  box(m,.3,1.36,1.86,at(s*.95,-.55,0),tint(c,-.45));rod(m,1.88,.3,at(s*.95,.1,0),tint(c,-.45))
 end
 box(m,2.76,.18,1.86,at(0,.1,0),tint(c,-.45))
 box(m,2.76,.24,1.86,at(0,-1.2,0),tint(c,-.45))
 box(m,.6,.7,.2,at(0,-.05,.94),DARK)
 star(m,.95,at(0,-.05,1.08),WHITE)
end
MAKE.Backpack=function(m,c,e) (BAG[e.id] or BAG.bag2)(m,c,e) end

------------------------------------------------------------------ boots
-- One boot standing at cf, toe toward +Z. o: h (how tall), sole (colour),
-- laces, spikes, stripe, jet, star.
local function boot(m,c,cf,o)
 local h=o.h
 box(m,1.08,.24,2.3,cf*at(0,.12,.2),o.sole or DARK)
 box(m,1.08,.22,.8,cf*at(0,-.1,-.55),o.sole or DARK)
 box(m,.96,.6,1.4,cf*at(0,.54,-.05),c)
 blob(m,1.02,.8,1.2,cf*at(0,.58,.82),tint(c,-.16))
 box(m,.92,h,1,cf*at(0,.8+h/2,-.3),c)
 box(m,1.02,.3,1.1,cf*at(0,.8+h-.1,-.3),o.cuff or tint(c,.34))
 if o.laces then
  for i=0,o.laces-1 do box(m,.6,.1,.12,cf*at(0,.95+i*.3,.22),tint(c,.6)) end
 end
 if o.spikes then
  for _,z in ipairs({-.6,.3,1}) do for s=-1,1,2 do
   tri(m,(cf*at(s*.4,-.2,z)).Position,V(0,-.36,0),cf:VectorToWorldSpace(V(0,0,.2)),.16,STEEL)
  end end
  tri(m,(cf*at(0,.1,1.35)).Position,cf:VectorToWorldSpace(V(0,0,.4)),V(0,.24,0),.5,STEEL)
 end
 if o.stripe then
  for s=-1,1,2 do box(m,.06,.2,1.5,cf*at(s*.5,.55,.2)*rot(-12,0,0),WHITE) end
 end
 if o.jet then
  post(m,.6,1,cf*at(0,.75,-1.05),STEEL)
  post(m,.72,.24,cf*at(0,.3,-1.05),DARK)
  post(m,.5,.4,cf*at(0,0,-1.05),C(255,214,90),NEON)
  post(m,.3,.4,cf*at(0,-.38,-1.05),C(255,140,60),NEON)
  tri(m,(cf*at(0,.8,-.82)).Position,V(0,.9,0),cf:VectorToWorldSpace(V(0,0,-.75)),.1,tint(c,-.3))
 end
 if o.star then
  for s=-1,1,2 do star(m,.62,cf*at(s*.5,1.2,-.3)*CFrame.Angles(0,PI/2,0),WHITE) end
  for i=0,2 do
   tri(m,(cf*at(0,.5+i*.5,-.82)).Position,V(0,.3,0),cf:VectorToWorldSpace(V(0,.2,-.9+i*.2)),.2,tint(c,.5),NEON)
  end
 end
end
local BOOTS={
 {h=.7},{h=1.3,laces=3},{h=1.5,laces=3,spikes=true,sole=STEEL_D},{h=.5,stripe=true,sole=WHITE,cuff=WHITE},
 {h=1.5,jet=true,sole=STEEL_D},{h=1.6,star=true,sole=C(120,90,200)},
}
MAKE.Boots=function(m,c,e)
 local o=BOOTS[e.step or 1] or BOOTS[1]
 boot(m,c,at(-.72,0,0)*rot(0,-10,0),o)
 boot(m,c,at(.72,0,.35)*rot(0,10,0),o)
end

------------------------------------------------------------------ drill bits
-- One bit standing point down: a shank, a collar, a stepped screw.
local function bit(m,c,cf,s,glow)
 post(m,.5*s,1.1*s,cf*at(0,1.95*s,0),STEEL_D)
 post(m,.9*s,.34*s,cf*at(0,1.3*s,0),DARK)
 screw(m,c,cf*at(0,.92*s,0),1.6*s,.42*s,6,glow)
end
-- How many stand in the set, and whether their points are lit.
local BITS={bits1={1},bits2={1,true},bits3={2},bits4={3},bits5={1,false,true},bits6={2,true,true},bits7={3,false,true},bits8={3,true,true}}
MAKE['Drill bits']=function(m,c,e)
 local o=BITS[e.id] or BITS.bits1
 local n,crown,lit=o[1],o[2],o[3]
 local glow=lit and tint(c,.6) or nil
 if n==1 then
  bit(m,c,at(0,0,0),1.15,glow)
  if crown then post(m,1.95,.2,at(0,1.2,0),tint(c,-.34));for i=0,5 do box(m,.3,.34,.3,CFrame.Angles(0,i*PI/3,0)*at(.9,1.2,0),STEEL) end end
 elseif n==2 then
  bit(m,c,at(-.85,0,0),1,glow);bit(m,c,at(.95,-.3,.2),.72,glow)
 else
  bit(m,c,at(0,0,-.2),1,glow);bit(m,c,at(-1.45,-.35,.25),.68,glow);bit(m,c,at(1.45,-.35,.25),.68,glow)
 end
 lean(m,rot(0,0,-12))
end

------------------------------------------------------------------ rotors
-- A drone's rotor: a motor, a hub, pitched blades; the faster ones ducted.
local ROTORS={rot1={2},rot2={3},rot3={4,true},rot4={5,true,true}}
MAKE.Rotors=function(m,c,e)
 local o=ROTORS[e.id] or ROTORS.rot1
 local n,duct,lit=o[1],o[2],o[3]
 post(m,.8,.9,at(0,-.3,0),DARK)
 post(m,1,.2,at(0,-.7,0),STEEL_D)
 post(m,.4,.3,at(0,.3,0),STEEL)
 post(m,1,.26,at(0,.55,0),tint(c,-.3))
 if lit then ball(m,.62,at(0,.75,0),tint(c,.6),NEON) else post(m,.5,.2,at(0,.75,0),STEEL) end
 local len=duct and 1.9 or 2.3
 for i=0,n-1 do
  local cf=CFrame.Angles(0,i*PI*2/n,0)
  box(m,len,.12,.7,cf*at(.45+len/2,.55,0)*rot(16,lit and -14 or 0,0),c)
  post(m,.7,.12,cf*at(.45+len,.55,0)*rot(16,0,0),c)
  box(m,.5,.16,.5,cf*at(.6,.55,0)*rot(16,0,0),tint(c,-.3))
 end
 if duct then
  ring(m,at(0,.55,0),2.75,.34,18,DARK)
  ring(m,at(0,.82,0),2.75,.12,18,tint(c,.2))
  for i=0,2 do
   local cf=CFrame.Angles(0,i*PI*2/3+.5,0)
   link(m,(cf*at(.4,-.3,0)).Position,(cf*at(2.7,.45,0)).Position,.18,STEEL_D)
  end
 end
 lean(m,rot(38,0,0))
end

------------------------------------------------------------------ scanners
-- (Owner, Dec 6: "the scale and lassos make no sense, along with
-- magnifiying glass. like why are they old timy": no balances, magnifying
-- glasses, loupes or ledgers. What tells you what your ore is worth is a
-- scanner.)
local function glow(p,t) if p then p.Transparency=t end;return p end
-- A hand scanner: a grip, a body with a lit screen on top, an emitter at
-- the front throwing a flat fan of light.
local function scanner(m,c,big)
 box(m,.62,1.5,.72,at(0,-1.15,-.35)*rot(-14,0,0),DARK)
 box(m,1.5,1,2.3,at(0,0,0),c)
 box(m,1.56,.22,2.36,at(0,-.3,0),tint(c,-.3))
 box(m,1.2,.12,1.15,at(0,.5,-.4),DARK)
 box(m,1,.08,.95,at(0,.56,-.4),tint(c,.6),NEON)
 axle(m,1.15,.5,at(0,0,1.35),DARK)
 axle(m,.8,.14,at(0,0,1.62),tint(c,.6),NEON)
 for s=-1,1,2 do glow(tri(m,V(0,0,1.7),V(0,0,1.9),V(s*1.25,0,0),.07,tint(c,.6),NEON),.35) end
 box(m,.3,.3,.3,at(.5,.56,.55),RED,NEON)
 if big then
  post(m,.16,1.1,at(-.5,1,-.9),STEEL_D);ball(m,.42,at(-.5,1.6,-.9),tint(c,.6),NEON)
  for s=-1,1,2 do box(m,.2,.7,1.4,at(s*.84,.05,-.2),DARK) end
 end
end
-- A scan pad: a lit plate, the sample floating over it in a column of
-- light, rings of light turning round it.
local function pad(m,c,rings,sample,starred)
 post(m,2.8,.4,at(0,-1.7,0),DARK)
 post(m,2.4,.14,at(0,-1.45,0),tint(c,.6),NEON)
 post(m,1.7,.16,at(0,-1.43,0),DARK)
 for i=0,2 do
  local cf=CFrame.Angles(0,i*PI*2/3+.4,0)*at(1.25,-1.2,0)
  box(m,.36,.6,.36,cf,c);box(m,.2,.16,.2,cf*at(0,.36,0),tint(c,.6),NEON)
 end
 glow(post(m,1.5,2.9,at(0,.1,0),tint(c,.6),NEON),.8)
 if starred then star(m,1.5,at(0,.3,0),WHITE) else gem(m,.95,at(0,.3,0),sample or C(255,170,60)) end
 ring(m,at(0,.3,0),1.35,.11,16,tint(c,.5),NEON)
 if rings>1 then ring(m,at(0,.3,0)*rot(62,0,24),1.6,.09,16,WHITE,NEON) end
 if rings>2 then ring(m,at(0,.3,0)*rot(-58,0,-30),1.85,.08,16,tint(c,.3),NEON) end
end
local SCALE={}
-- Pocket Scanner, Ore Scanner.
SCALE.scale1=function(m,c) scanner(m,c,false) end
SCALE.scale2=function(m,c) pad(m,c,1) end
-- Laser Gauge: a fork with a beam across it, the gem it measures in the beam.
SCALE.scale3=function(m,c)
 box(m,.7,1.5,.7,at(0,-1.5,0),DARK)
 box(m,2.7,.56,.86,at(0,-.5,0),c)
 box(m,1,.3,.08,at(0,-.5,.46),tint(c,.6),NEON)
 for s=-1,1,2 do
  box(m,.52,2,.86,at(s*1.09,.75,0),c)
  box(m,.58,.3,.92,at(s*1.09,1.65,0),tint(c,-.3))
  rod(m,.44,.3,at(s*.72,1.05,0),DARK)
 end
 rod(m,.16,1.5,at(0,1.05,0),RED,NEON)
 gem(m,.6,at(0,1.05,0),C(150,230,255))
end
-- Assay Kit: an open case, three vials standing in it.
SCALE.scale4=function(m,c)
 box(m,2.8,.7,1.9,at(0,-1.2,0),c)
 box(m,2.5,.1,1.6,at(0,-.84,0),DARK)
 box(m,2.8,1.9,.24,at(0,.05,-1.15)*rot(-14,0,0),c)
 box(m,2.4,1.5,.1,at(0,.08,-1.02)*rot(-14,0,0),tint(c,-.4))
 for s=-1,1,2 do box(m,.3,.2,.2,at(s*.9,-1.2,.98),GOLD) end
 for i,lit in ipairs({C(255,170,60),C(226,75,112),C(97,177,224)}) do
  local x=(i-2)*.82
  post(m,.5,1.5,at(x,-.15,.1),GLASS)
  post(m,.38,.8,at(x,-.45,.1),lit,NEON)
  post(m,.56,.2,at(x,.68,.1),DARK)
 end
 link(m,V(-1,-.7,.6),V(.9,-.75,.7),.12,STEEL)
end
-- Spectrometer: a box that splits what it sees into three lit beams.
SCALE.scale5=function(m,c)
 box(m,2.2,1.5,1.7,at(-.7,0,0),c)
 box(m,2.26,.26,1.76,at(-.7,-.5,0),tint(c,-.3))
 box(m,1.2,.1,.9,at(-.8,.78,0),tint(c,.6),NEON)
 for sz=-1,1,2 do box(m,.5,.24,.4,at(-.7,-.86,sz*.55),DARK) end
 rod(m,.9,.5,at(.6,0,0),DARK)
 gem(m,.7,at(1.15,0,0),WHITE)
 for i,lit in ipairs({C(255,84,92),GOLD,C(76,182,255)}) do
  link(m,V(1.2,0,0),V(3,(2-i)*.85,0),.17,lit,NEON)
 end
end
-- Assay Lab: a microscope over a lit sample.
SCALE.scale6=function(m,c)
 box(m,2,.36,2.2,at(0,-1.8,.1),DARK)
 box(m,.6,2.6,.6,at(0,-.5,-.75)*rot(-12,0,0),c)
 box(m,.6,.6,1.5,at(0,.75,-.2)*rot(-12,0,0),c)
 link(m,V(0,2.2,-.15),V(0,-.2,.55),.62,tint(c,-.3))
 link(m,V(0,2.2,-.15),V(0,2.75,-.3),.46,DARK)
 link(m,V(0,-.2,.55),V(0,-.6,.67),.36,STEEL)
 box(m,1.6,.14,1.4,at(0,-1,.6),STEEL_D)
 box(m,.7,.06,.4,at(0,-.9,.6),GLASS)
 gem(m,.3,at(0,-.78,.62),C(255,170,60))
 for s=-1,1,2 do rod(m,.5,.3,at(s*.45,-.3,-.75),STEEL) end
end
-- Prism Scanner: the pad with every ring lit, a star in its light.
SCALE.scale7=function(m,c) pad(m,c,3,nil,true) end
-- Star Appraiser: a slate of light on a stand, a star and its numbers on it.
SCALE.scale8=function(m,c)
 local lean=at(0,.3,0)*rot(-16,0,0)
 box(m,2.7,3.3,.3,lean,DARK)
 glow(box(m,2.4,3,.1,lean*at(0,0,.18),tint(c,.2),NEON),.15)
 star(m,1.5,lean*at(0,.55,.3),WHITE)
 for i=0,3 do box(m,.36,.3+i*.2,.08,lean*at(-.84+i*.56,-1.2+i*.1,.28),WHITE,NEON) end
 box(m,1.2,.3,1.3,at(0,-1.6,-.5),DARK)
 box(m,.4,1,.3,at(0,-1.2,-.7)*rot(20,0,0),STEEL_D)
end
MAKE.Scanner=function(m,c,e) (SCALE[e.id] or SCALE.scale1)(m,c,e) end

------------------------------------------------------------------ tethers
-- A tether reel: a spool of cable between two discs on a grip, the line
-- running out the front to its head (a loop, a magnet, a claw, a star).
local LASSO={lasso1={'loop'},lasso2={'magnet'},lasso3={'claw'},lasso4={'star',true}}
MAKE.Tether=function(m,c,e)
 local o=LASSO[e.id] or LASSO.lasso1
 local head,lit=o[1],o[2] and NEON or nil
 for s=-1,1,2 do
  rod(m,2.4,.3,at(s*.8,0,0),DARK)
  rod(m,1,.34,at(s*.8,0,0),tint(c,.6),NEON)
  box(m,.22,1.3,.5,at(s*1.02,-.75,0),DARK)
 end
 rod(m,1.6,1.3,at(0,0,0),c,lit)
 for i=-1,1 do rod(m,1.66,.1,at(i*.36,0,0),tint(c,-.3)) end
 rod(m,.5,2.5,at(0,0,0),STEEL_D)
 box(m,2.26,.3,.6,at(0,-1.35,0),DARK)
 box(m,.56,1.3,.66,at(0,-2,-.2)*rot(-12,0,0),DARK)
 local tip=V(.5,.55,2.9)
 pipe(m,{V(0,.75,.3),V(.15,1.05,1.6),tip},.2,c,lit)
 ball(m,.44,CFrame.new(tip),DARK)
 if head=='loop' then
  ring(m,CFrame.new(tip+V(.1,-.1,.5))*rot(70,0,0),.5,.16,10,STEEL)
 elseif head=='magnet' then
  local cf=CFrame.new(tip)*rot(-10,10,0)
  box(m,1.1,.4,.4,cf*at(0,0,.3),RED)
  for s=-1,1,2 do box(m,.36,.4,.7,cf*at(s*.37,0,.8),RED);box(m,.38,.42,.26,cf*at(s*.37,0,1.25),WHITE) end
 elseif head=='claw' then
  for i=0,2 do
   local cf=CFrame.new(tip)*rot(-10,10,0)*CFrame.Angles(0,0,i*PI*2/3)
   tri(m,(cf*at(0,.14,.1)).Position,cf:VectorToWorldSpace(V(0,0,1.1)),cf:VectorToWorldSpace(V(0,.5,0)),.22,STEEL)
  end
 else
  ball(m,.7,CFrame.new(tip+V(.1,0,.5)),tint(c,.6),NEON)
  star(m,1.5,CFrame.new(tip+V(.1,0,.55))*rot(0,20,0),WHITE)
 end
end

------------------------------------------------------------------ stakes
-- A beacon driven in at p: a steel post, a pointed foot, a lit head.
local function stakeAt(m,c,x,z,h)
 box(m,.34,h,.34,at(x,h/2,z),STEEL_D)
 box(m,.44,.14,.44,at(x,h-.5,z),DARK)
 box(m,.4,.44,.4,at(x,h-.2,z),tint(c,.5),NEON)
 for s=-1,1,2 do tri(m,V(x,0,z-.17),V(0,-.5,0),V(s*.17,0,0),.34,DARK) end
end
local STAKES={}
-- Survey Beacons: three beacons, a line of light run round them.
STAKES.stakes1=function(m,c)
 local pts={{-1.5,.9,2.2},{1.5,.8,2},{0,-1.1,2.6}}
 for _,p in ipairs(pts) do stakeAt(m,c,p[1],p[2],p[3]) end
 for i=1,3 do
  local a,b=pts[i],pts[i%3+1]
  link(m,V(a[1],a[3]-.2,a[2]),V(b[1],b[3]-.2,b[2]),.1,WHITE,NEON)
 end
end
-- Holo Flags: two poles, a pennant of light on each.
STAKES.stakes2=function(m,c)
 for i,p in ipairs({{-.9,.3,3.6},{1,-.5,2.7}}) do
  post(m,.2,p[3],at(p[1],p[3]/2,p[2]),STEEL)
  ball(m,.34,at(p[1],p[3],p[2]),WHITE,NEON)
  glow(tri(m,V(p[1]+.1,p[3]-1.15,p[2]-.04),V(0,1,0),V(1.6,0,0),.08,i==1 and tint(c,.3) or WHITE,NEON),.2)
  post(m,1.1,.3,at(p[1],.1,p[2]),DARK)
 end
end
-- Wide Claim: a sign on two posts, an arrow across it.
STAKES.stakes3=function(m,c)
 for s=-1,1,2 do
  box(m,.32,3.2,.32,at(s*1.2,1.6,0),STEEL_D)
  for k=-1,1,2 do tri(m,V(s*1.2,0,-.16),V(0,-.5,0),V(k*.16,0,0),.32,DARK) end
 end
 box(m,3.2,1.5,.24,at(0,2.5,.2),c)
 box(m,3.3,.16,.3,at(0,3.25,.2),tint(c,-.36));box(m,3.3,.16,.3,at(0,1.75,.2),tint(c,-.36))
 box(m,1.6,.3,.08,at(-.3,2.5,.36),WHITE,NEON)
 for k=-1,1,2 do tri(m,V(.5,2.5,.32),V(0,k*.55,0),V(.75,0,0),.08,WHITE,NEON) end
end
-- Grand Claim: a tall standard, a swallow-tailed banner under its crossbar.
STAKES.stakes4=function(m,c)
 post(m,.26,4.6,at(0,2.3,0),STEEL_D)
 gem(m,.6,at(0,4.9,0),GOLD)
 rod(m,.2,2.4,at(0,4.1,0),STEEL_D)
 for s=-1,1,2 do ball(m,.34,at(s*1.2,4.1,0),GOLD) end
 box(m,2,2.2,.1,at(0,2.9,.12),c)
 box(m,2,.24,.14,at(0,3.85,.12),tint(c,-.36))
 for s=-1,1,2 do tri(m,V(s*1,1.8,.07),V(0,-.9,0),V(-s*1,0,0),.1,c) end
 star(m,1.1,at(0,2.9,.22),WHITE)
 post(m,1.6,.4,at(0,.2,0),DARK);post(m,1.3,.12,at(0,.42,0),tint(c,.6),NEON)
end
MAKE.Beacons=function(m,c,e) (STAKES[e.id] or STAKES.stakes1)(m,c,e) end

-- Filters (sieve1..4, the meteors' "finer vacuum"): a cartridge. A lit core
-- shows between three bands of its colour, dark caps, a steel port on top.
MAKE.Filter=function(m,c)
 post(m,1.3,2.9,at(0,0,0),tint(c,.55),NEON)
 for i=-1,1 do post(m,2,.62,at(0,i*.86,0),c) end
 post(m,2.2,.5,at(0,1.55,0),DARK);post(m,2.2,.5,at(0,-1.55,0),DARK)
 post(m,.8,.5,at(0,2,0),STEEL_D)
end

-- The research station's upgrades (Shops lab1..4, rack1..4). A chamber set:
-- one glass tube a chamber (two to five) on a dark plinth, each with a lit
-- core of the thing's colour and steel caps. A rack: a dark frame with a lit
-- shelf a row and small lit vials standing on it, more rows up the line.
local STEP={lab1=2,lab2=3,lab3=4,lab4=5,rack1=1,rack2=2,rack3=3,rack4=4}
MAKE.Chamber=function(m,c,e)
 local n=STEP[e.id] or 2
 local gap=1.05
 local w=gap*(n-1)+1.2
 box(m,w,.5,1.4,at(0,-1.55,0),DARK)
 box(m,w-.3,.12,1.1,at(0,-1.24,0),tint(c,.2),NEON)
 for i=1,n do
  local x=(i-(n+1)/2)*gap
  post(m,.92,2.5,at(x,0,0),GLASS,Enum.Material.Glass).Transparency=.35
  post(m,.5,1.7*(.55+.45*((i%2==0) and .7 or 1)),at(x,-.35,0),tint(c,.1),NEON)
  post(m,1.04,.32,at(x,1.3,0),STEEL);post(m,1.04,.32,at(x,-1.18,0),STEEL_D)
 end
end
MAKE.Rack=function(m,c,e)
 local rows=STEP[e.id] or 1
 local h=.95*rows+.5
 for s=-1,1,2 do box(m,.28,h,1,at(s*1.45,h/2-1.4,0),DARK) end
 box(m,3.2,.24,1.1,at(0,-1.4,0),DARK)
 for r=1,rows do
  local y=-1.4+.95*r
  box(m,2.62,.1,.9,at(0,y-.62,0),tint(c,.15),NEON)
  for i=-1,1 do
   post(m,.42,.62,at(i*.82,y-.28,0),GLASS,Enum.Material.Glass).Transparency=.3
   post(m,.28,.42,at(i*.82,y-.34,0),tint(c,(r+i)%2==0 and .05 or .35),NEON)
  end
 end
 box(m,3.2,.24,1.1,at(0,h-1.4,0),DARK)
end

-- Paragliders (glide1): a little wing over a grey cube drone on its lines.
-- Seven panels in an arch, the thing's colour and white, a lit leading edge
-- in front; the drone a plain grey cube with a lit eye.
MAKE.Glider=function(m,c)
 local N,R=7,3.3
 local w=R*math.rad(16)*1.06
 local top=2.2
 local hip=V(0,-.95,0)
 for i=1,N do
  local k=i-(N+1)/2
  local a=math.rad(k*16)
  local cf=at(math.sin(a)*R,top+math.cos(a)*R-R,0)*CFrame.Angles(0,0,-a)
  box(m,w,.2,2,cf,i%2==0 and WHITE or c)
  box(m,w,.24,.24,cf*at(0,0,1),tint(c,.55),NEON)
  if i==1 or i==N or i==(N+1)/2 then
   for _,z in ipairs({-.75,.75}) do link(m,(cf*at(0,-.1,z)).Position,hip,.05,STEEL_D) end
  end
 end
 box(m,1.3,1.3,1.3,at(0,-1.6,0),C(176,178,184))
 box(m,.7,.22,.08,at(0,-1.48,.66),tint(c,.5),NEON)
 lean(m,rot(0,0,-10))
end

-- The zones' teleporters (Shops tele1..5): the pad itself, small. A grey
-- disc on a dark base with a lit ring of the zone's colour, a short steel
-- post at its edge, the ball of light floating over the post, and a thin
-- beam of the zone's colour going up from it.
MAKE.Teleporter=function(m,c,e)
 post(m,4.6,.36,at(0,-1.5,0),DARK)
 post(m,4,.24,at(0,-1.3,0),tint(c,.15),NEON)
 post(m,3.4,.3,at(0,-1.16,0),C(150,152,156))
 box(m,.55,1.7,.55,at(1.95,-.5,0),STEEL_D)
 box(m,.7,.14,.7,at(1.95,.38,0),tint(c,.2),NEON)
 ball(m,.78,at(1.95,1.05,0),tint(c,.55),NEON)
 local beam=post(m,.16,3.2,at(1.95,2.95,0),tint(c,.4),NEON);beam.Transparency=.35
end

------------------------------------------------------------------ out
function A.model(e)
 local m=Instance.new('Model')
 local c=rgb(e.color or {200,200,200})
 local make=MAKE[e.slot or '']
 if make then make(m,c,e) else box(m,2,2,2,at(0,0,0),c) end
 return m
end
-- Where the camera stands (radians round the thing from its front, toward
-- its right) and how high (the rise over the run).
local ANGLE={Teleporter=.5,Pickaxe=.3,Javelin=.3,['Dig tool']=.35,Vacuum=.95,Backpack=.6,Boots=.85,['Drill bits']=.45,Rotors=.4,Scanner=.7,Tether=.9,Beacons=.5,Filter=.5,Chamber=.45,Rack=.4,Glider=.45}
local TILT={Rotors=.3,Tether=.34,Boots=.42,Vacuum=.34,Scanner=.36}
function A.angle(e) return ANGLE[e.slot or ''] or .5 end
function A.tilt(e) return TILT[e.slot or ''] or .3 end
return A
