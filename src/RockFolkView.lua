-- The rock folk on this client (Shops.RockFolk; owner, Dec 8: "rock npcs,
-- one per zone ... they should look like the image (minus the antenna)
-- where they are floating rocks with eyes"; "make them based off of the
-- rock design of that area with contrasting eyes. for the diamond zone.
-- replace the rainbow sort of diamond with the star rocks already in that
-- area").
--
-- The reference: a fat faceted stone, pale plates all round, a lid that
-- overhangs and a ledge at its middle like a half-open shell, a dark
-- starry hollow down its front narrowing to a little point at the bottom,
-- two round glowing eyes in the hollow, an ink outline. Here each one is
-- that shape built from wedge triangles (Facets' two right wedges a
-- triangle), in its own ground's rock:
--  * the plates in its biome's three tones (DigCube.BIOME_COLORS: light on
--    top, deep below) and its ground's material (wood for Amber, salt for
--    Quartz: DigCube.GROUNDS);
--  * the hollow in its ground's deep tone (DigCube.BIOME_DEEP), darkened,
--    with a few specks;
--  * the meadow's Pebble is dirt under a grass cap;
--  * Glint, the Diamond zone's, is the zone's star rock (the StarSpires
--    landmark and its little tetrapods): night slate, a starry hollow, and
--    two small stellated stars nestled on it (a Neon core, fourteen square
--    pyramid points), not the glassy Diamond;
--  * eyes in a colour that stands against both (RockFolk.ROCKS eye), Neon,
--    with a small light of their colour.
-- It floats over its perch (RockFolk.hover), bobs, tips a little, turns to
-- look at you when you come near, and blinks. Over it: a gold "!" when it
-- has a quest for you, a green one when yours is done (Bee Swarm's bears
-- do the same). Talk (E): it hops, says its line in a bubble over itself,
-- and the quest's card shows at the foot of the screen; a turn-in spins it
-- round once. Built on this client only (nothing replicated); the server
-- checks you are there (scene.rockTalk).
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local Http=game:GetService('HttpService')
local Flat=Shops.Flat
local RF=Shops.RockFolk
local V={}
V.INK=Color3.fromRGB(24,22,30)
V.ANIMATE_NEAR=360 -- studs from the camera: closer ones move
V.OUTLINE_NEAR=130 -- studs: the ink outline (a Highlight) on the nearest within this
V.LOOK_NEAR=40 -- studs: it turns to look at you
V.BUBBLE_FAR=110 -- studs: its words are read from this far
V.MARK_FAR=600 -- studs: the "!" over it is seen from this far
V.CARD_SECONDS=10
V.CARD_W=340
V.TYPE_RATE=40 -- letters a second as it talks
local WHITE=Color3.new(1,1,1)
local GOLD=Flat.VIVID.cash
local GO=Flat.VIVID.go
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
-- The star rock's colours (tools/studio_star_spires.lua, BiomeDecor tetrapods).
local STAR={slab=Color3.fromRGB(24,28,44),slab2=Color3.fromRGB(16,18,30),mid=Color3.fromRGB(20,23,37),
 hollow=Color3.fromRGB(7,8,15),star=Color3.fromRGB(236,242,255),core=Color3.fromRGB(214,228,255)}

------------------------------------------------------------------ shape
-- The body in unit space (-Z is its front): a top point, five rings of
-- `sides` points (each turned half a step from the last, so the facets
-- are triangles), a point at the bottom, then stretched by the rock's
-- shape (RockFolk.SHAPES). An outline is its rings {y, radius} and its
-- top and bottom points.
-- (First look, Dec 8: a long point under it read as a cut gem; then
-- "make them bigger, and different shapes": a fat body each, its own.)
V.PROFILES={
 lump={rings={{.86,.58},{.52,.98},{.1,1.04},{-.38,1},{-.76,.68}},top=1,bottom=-1.04},
 loaf={rings={{.8,.72},{.5,1},{.06,1.06},{-.42,1.02},{-.8,.64}},top=.9,bottom=-.98},
 egg={rings={{.82,.44},{.5,.84},{.06,1.02},{-.42,1.06},{-.8,.72}},top=1.04,bottom=-1},
 block={rings={{.9,.84},{.62,1},{.1,1.02},{-.46,1},{-.86,.82}},top=.96,bottom=-.98},
 pear={rings={{.86,.42},{.58,.72},{.12,.96},{-.38,1.06},{-.78,.76}},top=1.06,bottom=-1},
}
-- The dark hollow down its front, by band (1 the top fan, 2..5 between
-- rings, 6 the bottom fan): the widest angle (radians) either side of the
-- front a face's outward normal may turn and still be hollow, so it is a
-- V from under the lid to the point. The lid (bands 1, 2) is always shell.
local HOLLOW={-1,-1,math.rad(52),math.rad(42),math.rad(34),math.rad(28)}

local function rand(seed: number)
 local s=math.floor(math.abs(seed))%2147483646+1
 return function(a: number?,b: number?): number
  s=(s*48271)%2147483647
  local u=(s-1)/2147483646
  if a and b then return a+(b-a)*u end
  return u
 end
end
local function body(R: (number?,number?) -> number,shape: any): ({{Vector3}},{any})
 local profile=V.PROFILES[shape.profile] or V.PROFILES.lump
 local N=shape.sides
 local stretch=Vector3.new(shape.w,shape.h,shape.d)
 local TOP,BOTTOM=Vector3.new(0,profile.top,0)*stretch,Vector3.new(0,profile.bottom,0)*stretch
 local rings={}
 for k,ring in ipairs(profile.rings) do
  local list={}
  local half=k%2==1 and .5 or 0
  for i=0,N-1 do
   local th=(i+half+R(-.1,.1))*math.pi*2/N
   local s,c=math.sin(th),math.cos(th)
   local r=ring[2]*(1+R(-.07,.07))
   local y=ring[1]+R(-.04,.04)
   if k==3 and math.abs(s)>.8 then r*=1.08 end -- the ledge at its middle, out to the sides
   if k==2 and c>.6 then r*=1.1;y-=.08 end -- the lid overhangs the hollow
   table.insert(list,Vector3.new(s*r,y,-c*r)*stretch)
  end
  rings[k]=list
 end
 local faces={}
 local function add(a: Vector3,b: Vector3,c: Vector3,band: number) table.insert(faces,{a,b,c,band}) end
 for i=1,N do
  local j=i%N+1
  add(TOP,rings[1][i],rings[1][j],1)
 end
 for k=1,#rings-1 do
  local A,B=rings[k],rings[k+1]
  for i=1,N do
   local j=i%N+1
   if k%2==1 then
    -- A_i sits between B_i and B_{i+1}
    add(A[i],B[i],B[j],k+1);add(A[i],B[j],A[j],k+1)
   else
    -- B_i sits between A_i and A_{i+1}
    add(A[i],A[j],B[i],k+1);add(B[i],A[j],B[j],k+1)
   end
  end
 end
 local last=rings[#rings]
 for i=1,N do
  local j=i%N+1
  add(BOTTOM,last[j],last[i],#rings+1)
 end
 return rings,faces
end
-- Where a ray from `o` along `d` meets triangle abc (its distance), or nil.
local function hit(o: Vector3,d: Vector3,a: Vector3,b: Vector3,c: Vector3): number?
 local e1,e2=b-a,c-a
 local h=d:Cross(e2)
 local det=e1:Dot(h)
 if math.abs(det)<1e-6 then return nil end
 local f=1/det
 local s=o-a
 local u=f*s:Dot(h)
 if u<0 or u>1 then return nil end
 local q=s:Cross(e1)
 local v=f*d:Dot(q)
 if v<0 or u+v>1 then return nil end
 local t=f*e2:Dot(q)
 return t>0 and t or nil
end

------------------------------------------------------------------ parts
local function weld(part: BasePart,root: BasePart)
 local w=Instance.new('WeldConstraint');w.Part0=root;w.Part1=part;w.Parent=part
end
local function bare(part: BasePart)
 part.Anchored=false;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
 part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
end
-- Triangle abc (world points) as two right wedges, welded to root.
local function triangle(model: Model,root: BasePart,a: Vector3,b: Vector3,c: Vector3,color: Color3,material: Enum.Material)
 local ab,ac,bc=b-a,c-a,c-b
 if ab:Dot(ab)>ac:Dot(ac) and ab:Dot(ab)>bc:Dot(bc) then c,a=a,c
 elseif ac:Dot(ac)>bc:Dot(bc) then a,b=b,a end
 ab,ac,bc=b-a,c-a,c-b
 local cross=ac:Cross(ab)
 if cross.Magnitude<1e-4 then return end
 local right=cross.Unit;local back=bc.Unit;local up=bc:Cross(right).Unit
 local height=math.abs(ab:Dot(up))
 local function wedge(position: Vector3,normal: Vector3,axis: Vector3,length: number)
  if length<.01 or height<.01 then return end
  local part=Instance.new('WedgePart');part.Name='Facet'
  bare(part);part.CastShadow=true
  part.Size=Vector3.new(.2,height+.03,length+.03);part.CFrame=CFrame.fromMatrix(position,normal,up,axis)
  part.Color=color;part.Material=material
  weld(part,root);part.Parent=model
 end
 wedge((a+b)/2,right,back,math.abs(ab:Dot(back)))
 wedge((a+c)/2,-right,-back,math.abs(ac:Dot(back)))
end
-- A frame at `at` whose up is `dir`.
local function along(at: Vector3,dir: Vector3): CFrame
 local right=(math.abs(dir.Y)<.95 and Vector3.yAxis or Vector3.xAxis):Cross(dir).Unit
 return CFrame.fromMatrix(at,right,dir)
end
-- A square pyramid point (four corner wedges), base b, height h, standing
-- on `frame` (the StarSpires stars' points).
local function spike(model: Model,root: BasePart,frame: CFrame,b: number,h: number,color: Color3)
 for _,q in ipairs({{1,1},{1,-1},{-1,1},{-1,-1}}) do
  local want=Vector3.new(-q[1],0,-q[2]).Unit
  local best,bestDot=0,-2
  for k=0,3 do
   local v=CFrame.Angles(0,k*math.pi/2,0):VectorToWorldSpace(Vector3.new(1,0,-1).Unit)
   local dot=v:Dot(want)
   if dot>bestDot then best,bestDot=k,dot end
  end
  local p=Instance.new('CornerWedgePart');p.Name='StarPoint'
  bare(p);p.CastShadow=true
  p.Size=Vector3.new(b/2,h,b/2);p.CFrame=frame*CFrame.new(q[1]*b/4,h/2,q[2]*b/4)*CFrame.Angles(0,best*math.pi/2,0)
  p.Color=color;p.Material=Enum.Material.SmoothPlastic
  weld(p,root);p.Parent=model
 end
end
local DIAG={Vector3.new(1,1,1),Vector3.new(1,1,-1),Vector3.new(1,-1,1),Vector3.new(1,-1,-1),
 Vector3.new(-1,1,1),Vector3.new(-1,1,-1),Vector3.new(-1,-1,1),Vector3.new(-1,-1,-1)}
local AXES={Vector3.xAxis,-Vector3.xAxis,Vector3.yAxis,-Vector3.yAxis,Vector3.zAxis,-Vector3.zAxis}
-- A little stellated star (radius r) at `at`, turned by `turn`.
local function star(model: Model,root: BasePart,at: Vector3,r: number,turn: CFrame)
 local core=Instance.new('Part');core.Name='StarCore'
 bare(core);core.CastShadow=false;core.Material=Enum.Material.Neon;core.Color=STAR.core
 core.Size=Vector3.one*r*.66;core.CFrame=CFrame.new(at)*turn*CFrame.Angles(math.pi/4,0,math.pi/4)
 weld(core,root);core.Parent=model
 for _,d in ipairs(DIAG) do spike(model,root,along(at,turn:VectorToWorldSpace(d.Unit))*CFrame.new(0,r*.18,0),r*.5,r*.82,STAR.star) end
 for _,d in ipairs(AXES) do spike(model,root,along(at,turn:VectorToWorldSpace(d))*CFrame.new(0,r*.2,0),r*.34,r*.5,STAR.star) end
end

-- Rock `site.rock`'s look in its zone: plate tones (light, mid, deep), the
-- hollow, the material, and for the meadow its grass.
function V.look(rock: any,D: any): any
 local kind=rock.kinds[1]
 local tones=D.BIOME_COLORS[kind]
 local look={eye=rgb(rock.eye),material=Enum.Material.SmoothPlastic,specks=7}
 if rock.look=='star' then
  look.tones={STAR.slab,STAR.mid,STAR.slab2};look.hollow=STAR.hollow;look.specks=20;look.speck=STAR.star;look.bar=STAR.slab
  look.stars=true
  return look
 end
 if rock.look=='meadow' then
  local dirt=D.DIRT or {{164,116,76},{142,100,68},{118,86,64}}
  look.tones={rgb(dirt[1]),rgb(dirt[2]),rgb(dirt[3])}
  look.grass={rgb(tones[1]),rgb(tones[2])}
  look.hollow=rgb(dirt[3]):Lerp(Color3.new(0,0,0),.72)
  look.bar=rgb(tones[2])
 else
  look.tones={rgb(tones[1]),rgb(tones[2]),rgb(tones[3])}
  local deep=D.BIOME_DEEP and D.BIOME_DEEP[kind]
  look.hollow=(deep and rgb(deep) or rgb(tones[3])):Lerp(Color3.new(0,0,0),.62)
  local g=D.BIOMES[kind].ground
  local ground=g and D.GROUNDS and D.GROUNDS[g]
  if ground and g~='glass' then look.material=ground.material end
  look.bar=rgb(tones[2])
 end
 look.speck=look.eye:Lerp(WHITE,.55)
 return look
end

-- One rock as a Model round an anchored root at `cf`; S is its radius.
function V.build(site: any,D: any,cf: CFrame): (Model,any)
 local rock=site.rock
 local shape=RF.SHAPES[rock.id]
 local S=shape.size
 local look=V.look(rock,D)
 local R=rand(RF.SALT+rock.index*104729)
 local model=Instance.new('Model');model.Name='Rock'..rock.name
 model:SetAttribute('RockFolk',rock.id)
 local root=Instance.new('Part');root.Name='Root'
 root.Anchored=true;root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.Transparency=1
 root.Size=Vector3.one;root.CFrame=cf;root.Parent=model
 model.PrimaryPart=root
 local _,faces=body(R,shape)
 local dark={}
 for _,f in ipairs(faces) do
  local a,b,c,band=f[1],f[2],f[3],f[4]
  local n=(b-a):Cross(c-a)
  if n.Magnitude<1e-6 then continue end
  n=n.Unit
  local mid=(a+b+c)/3
  if n:Dot(mid)<0 then n=-n end
  local turn=math.abs(math.atan2(n.X,-n.Z))
  local color,material
  if turn<HOLLOW[band] then
   color=look.hollow;material=Enum.Material.SmoothPlastic
   table.insert(dark,{a,b,c,n})
  else
   material=look.material
   if look.grass and mid.Y>.52*shape.h then
    color=n.Y>.5 and look.grass[1] or look.grass[2]
    material=Enum.Material.SmoothPlastic
   else
    color=n.Y>.45 and look.tones[1] or n.Y<-.35 and look.tones[3] or look.tones[2]
   end
   color=color:Lerp(R()<.5 and WHITE or Color3.new(0,0,0),R(0,.05))
  end
  triangle(model,root,cf*(a*S),cf*(b*S),cf*(c*S),color,material)
 end
 -- Specks in the hollow (the reference's starry dark).
 for _=1,look.specks do
  local f=dark[1+math.floor(R()*#dark)]
  if not f then break end
  local u,v=R(),R()
  if u+v>1 then u,v=1-u,1-v end
  local p=f[1]+(f[2]-f[1])*u+(f[3]-f[1])*v+f[4]*.035
  local s=Instance.new('Part');s.Name='Speck'
  bare(s);s.CastShadow=false;s.Material=Enum.Material.Neon;s.Color=look.speck;s.Transparency=R(.05,.4)
  s.Size=Vector3.one*R(.06,.13)*S/3;s.CFrame=cf*CFrame.new(p*S)*CFrame.Angles(R(0,3),R(0,3),R(0,3))
  weld(s,root);s.Parent=model
 end
 -- The eyes, as in the reference: two small upright ovals very close
 -- together just under the lid, on a fat body. Each stands flat to the
 -- front, a little proud of every facet round it, so no facet edge cuts
 -- across one (the first ones were sunk half into the hollow and a facet
 -- slanted through them: they looked cross).
 local eyes={}
 local EW,EH,GAP=.15,.21,.06 -- across and up (of a radius), and the gap between them
 local ey=.2*shape.h
 for k,side in ipairs({-1,1}) do
  local x=side*(GAP/2+EW/2)
  local front=nil
  for _,dx in ipairs({-EW/2,0,EW/2}) do
   for _,dy in ipairs({-EH/2,0,EH/2}) do
    local o=Vector3.new(x+dx,ey+dy,-4)
    for _,f in ipairs(faces) do
     local d=hit(o,Vector3.zAxis,f[1],f[2],f[3])
     if d and (not front or d<front) then front=d end
    end
   end
  end
  local z=front and (-4+front) or -.9
  local eye=Instance.new('Part');eye.Name='Eye'
  bare(eye);eye.CastShadow=false;eye.Material=Enum.Material.Neon;eye.Color=look.eye
  eye.Size=Vector3.new(EW,EH,.1)*S
  eye.CFrame=cf*CFrame.new(Vector3.new(x,ey,z-.02)*S)
  local mesh=Instance.new('SpecialMesh');mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=eye
  if k==1 then
   local light=Instance.new('PointLight');light.Color=look.eye;light.Range=10;light.Brightness=1;light.Shadows=false;light.Parent=eye
  end
  weld(eye,root);eye.Parent=model
  eyes[k]=mesh
 end
 -- Glint: two little stars nestled on it, as in its zone's rock.
 if look.stars then
  star(model,root,cf*(Vector3.new(-.78*shape.w,.62*shape.h,-.18)*S),.3*S,CFrame.Angles(.4,.9,.2))
  star(model,root,cf*(Vector3.new(.86*shape.w,-.5*shape.h,.12)*S),.22*S,CFrame.Angles(1.1,.3,.7))
 end
 return model,{root=root,eyes=eyes,look=look}
end

------------------------------------------------------------------ view
------------------------------------------------------------------ alive
-- (Owner, Dec 9: "rock folk animation is a great idea. they should be VERY
-- expressive even without talking and seem alive".) A small mind for each
-- rock, drawn on this client only, all in its float, its lean and its eyes
-- (the eye meshes move in their sockets and widen, narrow and droop):
--  * alone, it glances about: the eyes dart first and the body follows a
--    little, sometimes up at the sky;
--  * you come near (NOTICE): a beat, then a double take: eyes wide, a hop,
--    leaning back; then it watches you, eyes leading the body;
--  * you stand still in front of it (TILT_AFTER): it tilts its head, one
--    way and then the other the next time, like a curious dog;
--  * it has a quest for you (or yours is done) and you are close (EXCITE):
--    it can't keep still, little bounces and a wiggle;
--  * you rush at it (FLINCH_SPEED within FLINCH_R): it flinches back;
--  * you jump near it (COPY_R): it hops too, a beat later;
--  * you leave (LEAVE): it droops, eyes half shut, and watches you go;
--  * nobody about for DOZE seconds: it dozes, eyes shut, floating low and
--    slow, and wakes with a start when someone comes;
--  * talking: it chatters up and down as its words type out; thanked
--    (a turn-in), squinting happy eyes and a few hops.
V.ALIVE={NOTICE=55,LEAVE=75,ALONE=120,DOZE=25,TILT_AFTER=2.2,TILT=.26,EXCITE=40,FLINCH_SPEED=20,FLINCH_R=16,COPY_R=40,HAPPY=2.6}
local function rnd(a: number,b: number): number return a+math.random()*(b-a) end
local function ease(x: number,want: number,rate: number,dt: number): number return x+(want-x)*(1-math.exp(-rate*dt)) end
-- One frame of a rock's mind: sets r.mind (its pose bits) and r.eyeX,
-- r.eyeY (eye scale); moves the eyes in their sockets. me, vel: you.
function V.alive(r: any,t: number,dt: number,me: Vector3?,vel: Vector3?)
 local A=V.ALIVE
 local m=r.mind
 if not m then
  m={gx=0,gy=0,tx=0,ty=0,glanceAt=t+rnd(.5,2),wide=1,lid=1,pitch=0,roll=0,back=0,sink=0,yawAdd=0,doze=0,
   seen=false,aloneSince=t,tiltSide=1,flinchAt=-1e9,lastVy=0,bounceAt=0,happyUntil=0}
  r.mind=m
 end
 local s=r.site
 local d=me and Vector3.new(me.X-s.x,0,me.Z-s.z).Magnitude or math.huge
 local wide,lid,pitch,roll,back,sink,yawAdd=1,1,0,0,0,0,0
 -- you come and go
 if d<A.ALONE then m.aloneSince=t end
 if not m.seen and d<A.NOTICE then
  m.seen=true;m.noticeAt=t;m.startle=m.doze>.5 and 1.6 or 1;m.took=false
 elseif m.seen and d>A.LEAVE then
  m.seen=false;m.leftAt=t
 end
 local dozing=not m.seen and t-m.aloneSince>A.DOZE
 m.doze=ease(m.doze,dozing and 1 or 0,dozing and .6 or 6,dt)
 -- where its eyes go: you, or a glance about
 local look=nil
 local since=m.noticeAt and t-m.noticeAt or 99
 if me and (m.seen and since>.4 or (m.leftAt and t-m.leftAt<4.5)) then look=me+Vector3.yAxis*1.5 end
 if look then
  local v=r.root.CFrame:PointToObjectSpace(look)
  local ahead=math.max(2,-v.Z)
  m.tx=math.clamp(v.X/ahead*1.6,-1,1);m.ty=math.clamp(v.Y/ahead*1.6,-1,1)
 elseif t>=m.glanceAt then
  m.glanceAt=t+rnd(1.2,3.6)
  if math.random()<.22 then m.tx,m.ty=rnd(-.3,.3),.85 else m.tx,m.ty=rnd(-.95,.95),rnd(-.45,.5) end
 end
 if not look and m.doze<.5 then yawAdd=m.tx*.28 end
 -- the double take
 if m.seen and since>.4 and since<1.6 then
  local k=1-(since-.4)/1.2
  wide*=1+.5*k*m.startle;pitch+=.2*k*m.startle
  if not m.took then m.took=true;r.hop=math.max(r.hop,.9*m.startle) end
 end
 -- a curious tilt while you stand still in front of it
 local speed=vel and Vector3.new(vel.X,0,vel.Z).Magnitude or 0
 if m.seen and d<26 and speed<1.5 and since>1.6 then
  m.stillSince=m.stillSince or t
  if t-m.stillSince>A.TILT_AFTER then
   if not m.tilting then m.tilting=true;m.tiltSide=-m.tiltSide end
   roll+=A.TILT*m.tiltSide;wide*=1.12
  end
 else m.stillSince=nil;m.tilting=false end
 -- a quest for you: it can't keep still
 if (r.mood=='new' or r.mood=='ready') and d<A.EXCITE and m.seen then
  if t>=m.bounceAt then m.bounceAt=t+.72;r.hop=math.max(r.hop,.32) end
  roll+=math.sin(t*8.5)*.07;wide*=1.14
 end
 -- you rush at it: a flinch
 if me and vel and d<A.FLINCH_R and t-m.flinchAt>3 then
  local to=Vector3.new(s.x-me.X,0,s.z-me.Z)
  if to.Magnitude>.1 and vel:Dot(to.Unit)>A.FLINCH_SPEED then m.flinchAt=t end
 end
 local fl=t-m.flinchAt
 if fl<.9 then local k=math.sin(math.pi*fl/.9);pitch+=.32*k;back+=1.3*k;wide*=1+.5*k end
 -- you jump: it hops too, a beat later
 if vel and d<A.COPY_R then
  if vel.Y>16 and m.lastVy<=8 then m.copyAt=t+.3 end
  m.lastVy=vel.Y
 end
 if m.copyAt and t>=m.copyAt then m.copyAt=nil;r.hop=math.max(r.hop,.8) end
 -- you leave: it droops
 if m.leftAt and t-m.leftAt<4.5 and not m.seen then
  local k=math.min(1,(t-m.leftAt)/.6)*math.min(1,(4.5-(t-m.leftAt))/1)
  sink-=.5*k;pitch-=.16*k;lid*=1-.45*k
 end
 -- thanked: happy squints and hops
 if r.spin and r.spin~=m.spinSeen then m.spinSeen=r.spin;m.happyUntil=t+A.HAPPY;m.happyHop=t+.9 end
 if t<m.happyUntil then
  lid*=.45;m.ty=.5
  if t>=m.happyHop then m.happyHop=t+.5;r.hop=math.max(r.hop,.5) end
 end
 -- talking: it chatters as the words type out
 if r.bubble.Enabled and r.words.MaxVisibleGraphemes~=-1 then sink+=math.abs(math.sin(t*15))*.12;pitch+=math.sin(t*15)*.03 end
 -- asleep
 sink-=.6*m.doze;lid*=1-.88*m.doze;roll+=math.sin(t*.45+r.phase)*.06*m.doze
 -- smooth it all
 m.gx=ease(m.gx,m.tx,22,dt);m.gy=ease(m.gy,m.ty,22,dt)
 m.wide=ease(m.wide,wide,9,dt);m.lid=ease(m.lid,lid,m.doze>.3 and 2 or 10,dt)
 m.pitch=ease(m.pitch,pitch,7,dt);m.roll=ease(m.roll,roll,5,dt);m.back=ease(m.back,back,8,dt)
 m.sink=ease(m.sink,sink,6,dt);m.yawAdd=ease(m.yawAdd,yawAdd,2.2,dt)
 r.eyeX,r.eyeY=m.wide,m.wide*m.lid
 for _,mesh in ipairs(r.eyes) do
  local part=mesh.Parent
  if part and part:IsA('BasePart') then
   mesh.Offset=Vector3.new(m.gx*part.Size.X*.38,m.gy*part.Size.Y*.3,0)
  end
 end
end

function V.start(o: any)
 local player=o.player or Players.LocalPlayer
 local D=o.dig
 local self={rocks={},byId={}}
 local folder=Instance.new('Folder');folder.Name='RockFolk';folder.Parent=o.parent or workspace
 local pub,areas=nil,1
 local function readState()
  local raw=player:GetAttribute('MA_Rocks')
  local ok,state=pcall(function() return Http:JSONDecode(raw) end)
  pub=ok and type(state)=='table' and state or nil
  local open=player:GetAttribute('MA_Rings')
  areas=type(open)=='number' and open or 1
 end
 readState()
 -- (Asleep during the intro, and until the folk rung of the ladder after it
 -- opens: MA_Opened, Server scene.OPENS, Dec 9.)
 local function intro(): boolean
  if player:GetAttribute('MA_Tutorial')~=nil then return true end
  local opened=player:GetAttribute('MA_Opened')
  return type(opened)=='string' and not string.find(','..opened..',',',folk,',1,true)
 end

 -- The card at the foot of the screen: the rock's name on a bar in its
 -- colour, the quest's name, its tasks as pill bars, what it pays.
 local gui=Flat.new('ScreenGui',player:WaitForChild('PlayerGui'),{Name='RockTalk',ResetOnSpawn=false,DisplayOrder=4,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 local card=Flat.new('Frame',gui,{Name='Card',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-118),
  Size=UDim2.fromOffset(V.CARD_W,300),Visible=false})
 local cardScale=Instance.new('UIScale');cardScale.Parent=card
 local cardBody=Flat.new('Frame',card,{Name='Body',BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
 local cardFor,cardUntil=nil,0
 local function hideCard()
  if not card.Visible then return end
  card.Visible=false;cardFor=nil
 end
 local function showCard(entry: any)
  cardBody:ClearAllChildren()
  local rock,def=entry.rock,entry.def
  local look=self.byId[rock.id] and self.byId[rock.id].look
  local color=look and look.bar or Flat.C.soot
  local y=0
  local bar=Flat.bar(cardBody,color,{Size=UDim2.fromOffset(V.CARD_W,52),ZIndex=3},{sheet=false})
  Flat.barText(bar.root,string.upper(rock.name),30,{Position=UDim2.fromOffset(20,0),Size=UDim2.new(1,-40,1,0)})
  y+=60
  local title=Flat.label(cardBody,def.title,26,WHITE,{Size=UDim2.fromOffset(V.CARD_W,32),Position=UDim2.fromOffset(0,y),TextXAlignment=Enum.TextXAlignment.Left})
  Flat.tag(title)
  y+=40
  for i,task in ipairs(def.tasks) do
   local need=entry.need[i] or task.n
   local have=math.min(need,math.floor(entry.prog[i] or 0))
   local shownHave,shownN=have,need
   if task.kind=='depth' then shownHave,shownN=have>=need and 1 or 0,1 end
   local track=Flat.block(cardBody,Color3.fromRGB(20,22,30),{Size=UDim2.fromOffset(V.CARD_W,36),Position=UDim2.fromOffset(0,y),BackgroundTransparency=.3})
   Flat.round(track,'pill')
   if shownHave>0 then
    local fill=Flat.block(track,shownHave>=shownN and GO or Color3.fromRGB(40,170,96),{Size=UDim2.new(shownHave/shownN,0,1,0)})
    Flat.round(fill,'pill')
   end
   Flat.text(track,RF.text(task),18,WHITE,{FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-100,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=track.ZIndex+2})
   local count=shownN>=10000 and (Flat.money(shownHave)..'/'..Flat.money(shownN)) or string.format('%d/%d',shownHave,shownN)
   if task.kind=='sell' then count=Flat.money(shownHave)..'/'..Flat.money(shownN) end
   Flat.text(track,count,18,WHITE,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-98,0,0),Size=UDim2.fromOffset(84,36),ZIndex=track.ZIndex+2})
   y+=42
  end
  -- What it pays.
  local reward=def.reward or {}
  local bits={}
  if (entry.cash or 0)>0 then table.insert(bits,Flat.money(entry.cash)) end
  local item=reward.item and Shops.Items.ITEMS[reward.item]
  if item then table.insert(bits,(reward.count or 1)..' '..item.short) end
  if reward.dust and RF.ORE[rock.ground] then table.insert(bits,reward.dust..' '..Shops.dustName(RF.ORE[rock.ground])) end
  if reward.drone then table.insert(bits,'a Drone') end
  if #bits>0 then
   local pays=Flat.label(cardBody,(entry.done and 'Turn in: ' or 'Pays ')..table.concat(bits,'  +  '),18,WHITE,{Size=UDim2.fromOffset(V.CARD_W,26),Position=UDim2.fromOffset(0,y),
    TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
   Flat.tag(pays,{tint=GOLD})
   y+=32
  end
  card.Size=UDim2.fromOffset(V.CARD_W,y)
  card.Visible=true;cardFor=rock.id;cardUntil=os.clock()+V.CARD_SECONDS
  cardScale.Scale=.85
  Flat.tween(cardScale,.22,{Scale=1},Enum.EasingStyle.Back,Enum.EasingDirection.Out)
 end
 local function entryFor(id: string): any?
  for _,e in ipairs(RF.list(pub,player.UserId)) do if e.rock.id==id then return e end end
  return nil
 end

 -- The marker over a rock and its bubble.
 local function marker(r: any)
  local mood=intro() and 'locked' or RF.mood(pub,r.rock.id,areas,player.UserId)
  if r.mood==mood then return end
  r.mood=mood
  local show=mood=='new' or mood=='ready'
  r.mark.Enabled=show
  if show then
   r.markChip.BackgroundColor3=mood=='ready' and GO or GOLD
  end
  r.prompt.Enabled=not intro()
 end
 local function say(r: any,text: string)
  local label=r.words
  label.Text=text
  label.MaxVisibleGraphemes=0
  r.bubble.Enabled=true
  r.sayAt=os.clock()
  r.sayUntil=os.clock()+#text/V.TYPE_RATE+3.5+#text/24
 end

 local function talk(r: any)
  if intro() then return end
  r.hop=math.max(r.hop,1)
  if o.audio then pcall(function() o.audio:play('click') end) end
  if o.send then o.send('RockTalk',{id=r.rock.id}) end
 end

 -- Build each rock (one a frame) at its site.
 local sites=RF.sites(D,o.spires)
 for _,site in ipairs(sites) do
  local yaw=math.atan2(-site.face[1],-site.face[2])
  local cf=CFrame.new(site.x,site.y,site.z)*CFrame.Angles(0,yaw,0)
  local ok,model,parts=pcall(V.build,site,D,cf)
  if not ok then warn('[RockFolk] '..tostring(model));continue end
  local root=parts.root
  local r={rock=site.rock,site=site,model=model,root=root,eyes=parts.eyes,look=parts.look,yaw=yaw,home=yaw,
   phase=site.rock.index*1.7,hop=0,hopY=0,hopV=0,spin=nil,blinkAt=os.clock()+math.random()*4,mood=nil,sayUntil=0}
  -- The ink outline (the reference's), only on the nearest.
  local outline=Instance.new('Highlight');outline.Name='Outline';outline.Adornee=model
  outline.FillTransparency=1;outline.OutlineColor=V.INK;outline.OutlineTransparency=.12
  outline.DepthMode=Enum.HighlightDepthMode.Occluded;outline.Enabled=false;outline.Parent=model
  r.outline=outline
  -- Talk (E).
  local prompt=Instance.new('ProximityPrompt');prompt.Name='RockTalk'
  prompt.ActionText='Talk';prompt.ObjectText=site.rock.name
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
  prompt.HoldDuration=0;prompt.MaxActivationDistance=RF.REACH;prompt.RequiresLineOfSight=false
  prompt.Exclusivity=Enum.ProximityPromptExclusivity.OneGlobally;prompt.Parent=root
  prompt.Triggered:Connect(function() talk(r) end)
  r.prompt=prompt
  -- The "!" (gold: a quest for you; green: yours is done).
  local mark=Flat.new('BillboardGui',root,{Name='Mark',Size=UDim2.fromOffset(44,44),StudsOffset=Vector3.new(0,RF.top(site.rock)+1.8,0),
   AlwaysOnTop=false,LightInfluence=0,MaxDistance=V.MARK_FAR,Enabled=false,ResetOnSpawn=false})
  local chip=Flat.new('TextLabel',mark,{Name='Chip',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(38,38),
   BackgroundColor3=GOLD,Text='!',TextSize=30,FontFace=Flat.HEAVY,TextColor3=V.INK,TextXAlignment=Enum.TextXAlignment.Center})
  Flat.round(chip,'pill');Flat.hairline(chip,2,V.INK,.1)
  r.mark,r.markChip=mark,chip
  -- Its words, typed out on a glass tag over it.
  local bubble=Flat.new('BillboardGui',root,{Name='Bubble',Size=UDim2.fromOffset(320,140),StudsOffset=Vector3.new(0,RF.top(site.rock)+3.8,0),
   AlwaysOnTop=false,LightInfluence=0,MaxDistance=V.BUBBLE_FAR,Enabled=false,ResetOnSpawn=false})
  -- (Playtest, Dec 9: the glass was sized from a guess at the font, so a
  -- second line ran out of it. The words are their own glass now, measured
  -- in their real font and wrapped at 290 (Flat.fitTag); a list layout
  -- keeps them centred at the bubble's foot.)
  Flat.new('UIListLayout',bubble,{HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Bottom,SortOrder=Enum.SortOrder.LayoutOrder})
  local words=Flat.label(bubble,'',22,V.INK,{Name='Words',Size=UDim2.fromOffset(0,0),TextWrapped=true})
  Flat.tag(words,{alpha=.25})
  Flat.fitTag(words,290)
  r.bubble,r.words=bubble,words
  model.Parent=folder
  table.insert(self.rocks,r);self.byId[site.rock.id]=r
  marker(r)
  task.wait()
 end

 -- What the server said (MA_RockTalk: {id, event, say, serial, ...}).
 local lastSerial=nil
 player:GetAttributeChangedSignal('MA_RockTalk'):Connect(function()
  local ok,msg=pcall(function() return Http:JSONDecode(player:GetAttribute('MA_RockTalk')) end)
  if not ok or type(msg)~='table' or msg.serial==lastSerial then return end
  lastSerial=msg.serial
  local r=self.byId[msg.id]
  if not r then return end
  local text=tostring(msg.say or '')
  if msg.event=='locked' then
   local need=D.RING_DRONES and D.RING_DRONES[r.rock.gate]
   if need then text=text..' '..need..' drone cores at the Shield Shop.' end
  end
  say(r,text)
  r.hop=math.max(r.hop,1.4)
  if msg.event=='done' then
   r.spin=os.clock()
   if o.audio then pcall(function() o.audio:play('sale_credit',nil,{level=.55}) end) end
  end
  -- (The new quest's card once MA_Rocks has it: the same frame or soon.)
  if msg.event~='locked' then
   task.delay(.05,function()
    readState()
    local e=entryFor(msg.id)
    if e then showCard(e) end
   end)
  else hideCard() end
 end)
 player:GetAttributeChangedSignal('MA_Rocks'):Connect(function()
  readState()
  for _,r in ipairs(self.rocks) do marker(r) end
  if cardFor and card.Visible then
   local e=entryFor(cardFor)
   if e then local left=cardUntil;showCard(e);cardUntil=left;cardScale.Scale=1 else hideCard() end
  end
 end)
 for _,name in ipairs({'MA_Rings','MA_Tutorial','MA_Opened'}) do
  player:GetAttributeChangedSignal(name):Connect(function()
   readState()
   for _,r in ipairs(self.rocks) do r.mood=nil;marker(r) end
  end)
 end

 -- Every frame: bob, tip, turn to you, hop, spin, blink; the outline on
 -- the nearest; the bubble types out and fades; the card goes when you do.
 local function shortest(a: number,b: number): number return (b-a+math.pi)%(math.pi*2)-math.pi end
 RunService.RenderStepped:Connect(function(dt)
  dt=math.min(dt,.1)
  local cam=workspace.CurrentCamera
  if not cam then return end
  local eye=cam.CFrame.Position
  local char=player.Character
  local hr=char and char:FindFirstChild('HumanoidRootPart')
  local me=hr and hr.Position
  local t=os.clock()
  local nearest,nearD=nil,V.OUTLINE_NEAR
  for _,r in ipairs(self.rocks) do
   local s=r.site
   local far=(Vector3.new(s.x,s.y,s.z)-eye).Magnitude
   if far<nearD then nearest,nearD=r,far end
   if far>V.ANIMATE_NEAR then continue end
   -- turn to look at you, or back to the way it faces
   local want=r.home
   if me then
    local dx,dz=me.X-s.x,me.Z-s.z
    if dx*dx+dz*dz<V.LOOK_NEAR*V.LOOK_NEAR and dx*dx+dz*dz>1 then want=math.atan2(-dx,-dz) end
   end
   r.yaw+=shortest(r.yaw,want)*math.min(1,dt*3)
   -- a springy hop when talked to
   if r.hop>0 then r.hopV+=r.hop*9;r.hop=0 end
   r.hopV+=(-r.hopY*60-r.hopV*7)*dt
   r.hopY+=r.hopV*dt
   local spin=0
   if r.spin then
    local u=(t-r.spin)/.9
    if u>=1 then r.spin=nil else spin=math.pi*2*(1-(1-u)^3) end
   end
   -- its mind (V.alive): where it looks, how it leans, how open its eyes are
   V.alive(r,t,dt,me,hr and hr.AssemblyLinearVelocity)
   local mind=r.mind
   local doze=mind.doze
   local bob=math.sin(t*(1.1-.5*doze)+r.phase)*(.35+.15*doze)
   local tip=CFrame.Angles(math.sin(t*.8+r.phase)*.05,0,math.sin(t*.63+r.phase)*.045)
   r.root.CFrame=CFrame.new(s.x,s.y+bob+r.hopY+mind.sink,s.z)*CFrame.Angles(0,r.yaw+spin+mind.yawAdd,0)
    *CFrame.new(0,0,mind.back)*CFrame.Angles(mind.pitch,0,mind.roll)*tip
   -- blink (now and then a double; not while it dozes)
   local shut=false
   if t>=r.blinkAt and doze<.5 then
    local e=t-r.blinkAt
    shut=e<.11 or (r.double and e>.2 and e<.31)
    if e>(r.double and .31 or .11) then r.double=math.random()<.25;r.blinkAt=t+2.5+((r.phase*977+t*13)%1)*4 end
   end
   for _,m in ipairs(r.eyes) do m.Scale=Vector3.new(r.eyeX or 1,(r.eyeY or 1)*(shut and .12 or 1),1) end
   -- the words
   if r.bubble.Enabled then
    local shown=math.floor((t-(r.sayAt or t))*V.TYPE_RATE)
    if r.words.MaxVisibleGraphemes~=-1 then
     if shown>=utf8.len(r.words.Text) then r.words.MaxVisibleGraphemes=-1 else r.words.MaxVisibleGraphemes=shown end
    end
    if t>r.sayUntil then r.bubble.Enabled=false end
   end
  end
  for _,r in ipairs(self.rocks) do
   local on=r==nearest
   if r.outline.Enabled~=on then r.outline.Enabled=on end
  end
  if card.Visible then
   local r=cardFor and self.byId[cardFor]
   local away=r and me and ((me.X-r.site.x)^2+(me.Z-r.site.z)^2>(RF.REACH+24)^2)
   if t>cardUntil or away or not r then hideCard() end
  end
 end)
 return self
end
return V
