--!strict
-- Little bits on each biome (owner, Nov 26: "add tiny little things to spice
-- up each zone. green zones can have some little RECTANGLE grass bits. some
-- others can have little boulders etc. keep these simple"). Client only,
-- scenery: plain blocks, no collision, never dug or vacuumed. The grass
-- round the hub gets small rectangle grass tufts (and a pebble now
-- and then), Amber and Ruby little boulders, Quartz flat ice chips, Violet
-- thin slivers.
-- Owner, Nov 26 later: "make the world more vibrant! the start area should
-- be grass ... other areas should have patches of flowers on little bits of
-- green. the starter area should be more welcoming". The grass round the
-- hub is thicker near spawn and carries flower clusters and little bushes;
-- every other biome now and then has a small square of green with a few
-- flowers on it.
--
-- Scattered over a grid of CELL-stud cells near the player, each cell's
-- bits fixed by the world seed (every client sees the same), built as you
-- come near and dropped as you leave. A bit over ground that has been dug
-- away hides (a short ray down finds no ground at the surface).
local Decor={}
-- Owner, Nov 27: "remove/hide the decorations for each zone. they are too
-- confusing for now". Off: start draws nothing. Set true to bring them back.
Decor.ENABLED=false
-- Biomes drawn even while ENABLED is off (owner, Nov 27: "diamond area deco can be little
-- tetrapods a tiny bit bured in little clusters"): the Diamond biome (DigCube.BIOMES[8]).
Decor.KINDS={[8]=true} :: {[number]:boolean}
Decor.TETRA_BURY=.3 -- share of a little tetrapod's lowest leg drop that is under the ground
Decor.CELL=28 -- studs per scatter cell
Decor.RADIUS=80 -- drawn within this of you
Decor.BUILD_PER_STEP=2 -- cells built per step (a carpet cell is several hundred blades)
Decor.STEP=.2 -- seconds between steps
Decor.CHECKS=200 -- bits checked for ground per step
-- Never on the hub ground: the round pad and the plot ring round it are one
-- plain grey stone (owner, Nov 27: the plots "should also just have the same
-- ground as the middle"; DigCube.HUB_GROUND_R).
Decor.HUB=204 -- DigCube.HUB_GROUND_R
Decor.NEAR=250 -- within this of the hub the grass is thicker (welcoming)
Decor.LUSH=110 -- studs: the size of the lush and bare stretches of grass
Decor.PATCH=.16 -- share of bits in an ore biome that are a flower patch

type Bit={model:Model,at:Vector3,shown:boolean}
type Piece={model:Model,at:Vector3}

local function part(parent: Instance,size: Vector3,cf: CFrame,color: Color3): Part
 local p=Instance.new('Part')
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Size=size;p.CFrame=cf;p.Color=color;p.Parent=parent
 return p
end
local function tilt(r: Random,deg: number): CFrame
 return CFrame.Angles(math.rad(r:NextNumber(-deg,deg)),r:NextNumber(0,math.pi*2),math.rad(r:NextNumber(-deg,deg)))
end
local function model(): Model
 local m=Instance.new('Model');m.Name='Decor'
 return m
end
local PEBBLE=Color3.fromRGB(164,158,150)
local PATCH=Color3.fromRGB(122,192,92)
local STEM=Color3.fromRGB(86,150,70)
local BUSH={Color3.fromRGB(96,168,82),Color3.fromRGB(112,184,90)}

-- Owner, Nov 27: "the cute little enviromental decorations are far too
-- small and predictable. like the grass and flowers. grass should overall
-- be a LOT higher and dense, and have clumps randing from just a few to a
-- decently big area". Grass comes in clumps, from a tuft or two to a
-- meadow several studs across (clumpRadius), taller in the middle than at
-- the rim, and how much grass a cell has follows a slow noise (lush
-- stretches and bare ones). A big clump is cut into pieces about PIECE
-- studs across, each hiding on its own over dug ground.
-- Same day, after tall plastic blades: "no that looks ugly. maybe try
-- billboard grass? where each blade is a gradient like the attatched ref";
-- then, at camera-facing tufts: "no those look ASS ... the ref has a bunch
-- of them facing in different directions, and they have liek gradient
-- colors and flowers". So every blade is its own flat card fixed in the
-- world at its own angle (random turn, a little lean), drawn both sides,
-- carrying one of the BLADES images (tools/grass_cards.py: a wide blade,
-- dark and cool at the foot, pale and warm at the tip) tinted per blade:
-- a clump leans to one hue (yellow-green, green, teal, lime) with the
-- others mixed in. Flowers are flat star flowers on thin stems
-- (FLOWERS, their own colours), turned up toward the sky.
-- Then: "your clusters are still far too thin and angled. look at teh ref
-- AGAIN". The blades are wide strips with flat or diagonally cut tops,
-- standing nearly upright (a few degrees of lean), and the grass biomes
-- are a carpet of them round you (carpet in Decor.start): density, height
-- and hue each follow their own slow noise, so there are taller, thinner,
-- yellower and tealer stretches, with flower patches at the grass tops.
Decor.BLADES={'rbxassetid://113059379791340','rbxassetid://82571779519287','rbxassetid://101444927265413','rbxassetid://118420551400729'}
Decor.FLOWERS={'rbxassetid://74764079560959','rbxassetid://118139739603828','rbxassetid://71880976189816','rbxassetid://112960699988235'}
Decor.BLADE_H={1.2,2.4} -- blade height at a clump's middle, min..max
Decor.BLADE_W={.55,.95} -- blade width
Decor.LEAN=4 -- degrees a blade may lean
Decor.DENSITY=1.2 -- blades per square stud in a clump
Decor.MAX_BLADES=300 -- per clump
Decor.PIECE=4
-- The carpet on grass biomes.
Decor.SPACING=1.2 -- studs between blades (jittered)
Decor.CARPET_H={1,2.3} -- blade height, short..tall stretches
Decor.CARPET_SCALE={dense=9,height=16,hue=34} -- studs: size of each noise's stretches
-- Owner, Nov 27: "nice but that is LAGGY. make it only appear in small
-- patches here and there". Grass grows only where the patch noise is over
-- PATCH_AT (about a seventh of the ground, patches a few studs across),
-- thinning over PATCH_EDGE at the rim.
-- Then "the grass is still super laggy" (about 5,200 cards): rarer,
-- smaller patches, blades a little farther apart, drawn less far: about
-- 1,200 cards round you on average (a fifth of before).
Decor.PATCH_AT=.72 -- (about 8% of the grass ground; .66 was 15%)
Decor.PATCH_EDGE=.07
Decor.FLOWER_PATCHES={0,1} -- flower patches per cell
local HUES={Color3.fromRGB(222,240,112),Color3.fromRGB(128,210,98),Color3.fromRGB(104,212,180),
 Color3.fromRGB(188,234,84),Color3.fromRGB(150,222,128)}

-- A flat card at `cf` (centre), size w x h, image on both faces.
local function card(parent: Instance,w: number,h: number,cf: CFrame,image: string,tint: Color3?): Part
 local p=Instance.new('Part')
 p.Name='Card';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Transparency=1;p.Size=Vector3.new(w,h,.02);p.CFrame=cf
 for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
  local d=Instance.new('Decal');d.Texture=image;d.Face=face
  if tint then d.Color3=tint end
  d.Parent=p
 end
 p.Parent=parent
 return p
end

-- A clump's radius: mostly small, sometimes medium, now and then big.
local function clumpRadius(r: Random,lush: number): number
 local u=r:NextNumber()
 if u<.35-lush*.2 then return r:NextNumber(.6,1.4) end
 if u<.72-lush*.2 then return r:NextNumber(1.8,3.8) end
 return r:NextNumber(4.5,9)
end

-- A clump of grass round `at`, radius `rad` (elliptical, turned), as one or
-- more pieces.
local function clump(r: Random,at: Vector3,rad: number,out: {Piece},flowerChance: number)
 local tall=r:NextNumber(Decor.BLADE_H[1],Decor.BLADE_H[2])
 local hue=HUES[r:NextInteger(1,#HUES)]
 local ex,ez=rad*r:NextNumber(.75,1.25),rad*r:NextNumber(.65,1.1)
 local turn=r:NextNumber(0,math.pi)
 local c,s=math.cos(turn),math.sin(turn)
 local n=math.clamp(math.floor(math.pi*ex*ez*Decor.DENSITY+.5),3,Decor.MAX_BLADES)
 local pieces: {[string]:Piece}={}
 local function pieceAt(p: Vector3): Model
  local key=math.floor(p.X/Decor.PIECE)..'_'..math.floor(p.Z/Decor.PIECE)
  local pc=pieces[key]
  if not pc then
   pc={model=model(),at=Vector3.new((math.floor(p.X/Decor.PIECE)+.5)*Decor.PIECE,at.Y,(math.floor(p.Z/Decor.PIECE)+.5)*Decor.PIECE)}
   pieces[key]=pc;table.insert(out,pc)
  end
  return pc.model
 end
 for _=1,n do
  -- A point in the ellipse (sqrt for an even spread).
  local a,d=r:NextNumber(0,math.pi*2),math.sqrt(r:NextNumber())
  local lx,lz=math.cos(a)*d*ex,math.sin(a)*d*ez
  local p=at+Vector3.new(lx*c-lz*s,0,lx*s+lz*c)
  local h=tall*(1-.4*d*d)*r:NextNumber(.7,1.15)
  local w=r:NextNumber(Decor.BLADE_W[1],Decor.BLADE_W[2])
  local tint=r:NextNumber()<.65 and hue or HUES[r:NextInteger(1,#HUES)]
  tint=tint:Lerp(Color3.new(1,1,1),r:NextNumber(0,.15))
  local cf=CFrame.new(p)*CFrame.Angles(0,r:NextNumber(0,math.pi*2),0)*CFrame.Angles(math.rad(r:NextNumber(-Decor.LEAN,Decor.LEAN)),0,math.rad(r:NextNumber(-Decor.LEAN,Decor.LEAN)))*CFrame.new(0,h*.5,0)
  card(pieceAt(p),w,h,cf,Decor.BLADES[r:NextInteger(1,#Decor.BLADES)],tint)
 end
 -- Flowers poke up through a bigger clump now and then.
 if rad>1.4 and r:NextNumber()<flowerChance then
  local m=model()
  Decor.flowers(m,r,at,r:NextInteger(3,math.floor(4+rad*2)),rad*.7,tall*.55)
  table.insert(out,{model=m,at=at})
 end
end

-- Flowers round `at`: a thin stem and a flat star flower turned up toward
-- the sky, mostly one kind per cluster so it reads as a patch, not
-- confetti. Sizes vary cluster to cluster.
function Decor.flowers(m: Model,r: Random,at: Vector3,count: number,spread: number,lift: number?)
 local a=Decor.FLOWERS[r:NextInteger(1,#Decor.FLOWERS)]
 local b=r:NextNumber()<.6 and a or Decor.FLOWERS[r:NextInteger(1,#Decor.FLOWERS)]
 local scale=r:NextNumber(.8,1.5)
 local top=lift or 0
 for _=1,count do
  local h=top+r:NextNumber(.4,1)*scale
  local ang,d=r:NextNumber(0,math.pi*2),math.sqrt(r:NextNumber())*spread
  local base=at+Vector3.new(math.cos(ang)*d,0,math.sin(ang)*d)
  part(m,Vector3.new(.08,h,.08),CFrame.new(base+Vector3.new(0,h*.5,0))*tilt(r,6),STEM)
  local sz=r:NextNumber(.7,1.1)*scale
  -- Face up (a card's front is -Z; turned back 50-80 degrees), any way round.
  local cf=CFrame.new(base+Vector3.new(0,h,0))*CFrame.Angles(0,r:NextNumber(0,math.pi*2),0)*CFrame.Angles(math.rad(r:NextNumber(50,80)),0,0)
  card(m,sz,sz,cf,r:NextNumber()<.6 and a or b)
 end
end

-- The bits at ground point `at` for biome kind `kind` (DigCube.BIOMES
-- index) in colour `tone`, added to `out`. `lush` 0..1: how grassy here.
-- Little tetrapods for the Diamond biome, in the landmark's night slate (StarSpires): four
-- square legs from one centre, a leg about half as thick as it is long, a little buried.
local TETRA={Vector3.new(1,1,1).Unit,Vector3.new(1,-1,-1).Unit,Vector3.new(-1,1,-1).Unit,Vector3.new(-1,-1,1).Unit}
local SLATE={Color3.fromRGB(16,18,30),Color3.fromRGB(24,28,44)}
local function tetrapods(r: Random,m: Model,at: Vector3)
 local n=r:NextInteger(2,4)
 local size=r:NextNumber(1.6,3.2)
 for k=1,n do
  local leg=size*(k==1 and 1 or r:NextNumber(.55,.9))
  local turn=CFrame.Angles(r:NextNumber(0,math.pi*2),r:NextNumber(0,math.pi*2),r:NextNumber(0,math.pi*2))
  local low=0
  for _,d in ipairs(TETRA) do low=math.min(low,turn:VectorToWorldSpace(d).Y) end
  -- packed round the first so they touch
  local a=r:NextNumber(0,math.pi*2)
  local off=k==1 and Vector3.zero or Vector3.new(math.cos(a),0,math.sin(a))*(size+leg)*.62
  local centre=at+off+Vector3.new(0,-low*leg*(1-Decor.TETRA_BURY),0)
  local color=SLATE[r:NextInteger(1,#SLATE)]
  for _,d in ipairs(TETRA) do
   local dir=turn:VectorToWorldSpace(d)
   local right=(math.abs(dir.Y)<.95 and Vector3.yAxis or Vector3.xAxis):Cross(dir).Unit
   local p=part(m,Vector3.new(leg*.55,leg,leg*.55),CFrame.fromMatrix(centre,right,dir)*CFrame.new(0,leg/2,0),color)
   p.CastShadow=true
  end
 end
end
local function build(r: Random,kind: number,tone: Color3,at: Vector3,near: boolean,lush: number,out: {Piece})
 local m=model()
 if kind==8 then
  tetrapods(r,m,at)
  table.insert(out,{model=m,at=at})
  return
 end
 local roll=r:NextNumber()
 if kind~=3 and kind~=4 and roll<Decor.PATCH then
  -- A bit of green with flowers and a clump of grass on it.
  local w,d=r:NextNumber(3,6.5),r:NextNumber(2.6,5.5)
  local turn=CFrame.Angles(0,r:NextNumber(0,math.pi/2),0)
  part(m,Vector3.new(w,.08,d),CFrame.new(at+Vector3.new(0,.04,0))*turn,PATCH:Lerp(tone,.08))
  Decor.flowers(m,r,at+Vector3.new(0,.08,0),r:NextInteger(3,9),math.min(w,d)*.4)
  table.insert(out,{model=m,at=at})
  if r:NextNumber()<.75 then clump(r,at+Vector3.new(r:NextNumber(-1.2,1.2),.08,r:NextNumber(-1.2,1.2)),r:NextNumber(.6,1.6),out,0) end
  return
 elseif kind==3 or kind==4 then
  -- Grass round the hub: clumps of every size, flowers (more near spawn)
  -- and the odd bush or pebble.
  local flower=near and .22 or .12
  local bush=near and .07 or .03
  if roll<flower then
   Decor.flowers(m,r,at,r:NextInteger(4,14),r:NextNumber(.8,2.6))
   if r:NextNumber()<.6 then clump(r,at,r:NextNumber(.6,1.8),out,0) end
  elseif roll<flower+bush then
   local s=r:NextNumber(1.6,3)
   local c=BUSH[r:NextInteger(1,#BUSH)]
   part(m,Vector3.new(s,s*.8,s),CFrame.new(at+Vector3.new(0,s*.4,0))*CFrame.Angles(0,r:NextNumber(0,math.pi/2),0),c)
   part(m,Vector3.new(s*.7,s*.6,s*.7),CFrame.new(at+Vector3.new(r:NextNumber(-.2,.2),s*.95,r:NextNumber(-.2,.2)))*CFrame.Angles(0,r:NextNumber(0,math.pi/2),0),c:Lerp(Color3.new(1,1,1),.1))
   if r:NextNumber()<.5 then Decor.flowers(m,r,at+Vector3.new(0,0,s*.7),r:NextInteger(2,4),.6) end
   clump(r,at,s*.8,out,0)
  elseif roll<.95 then
   clump(r,at,clumpRadius(r,lush),out,near and .35 or .2)
  else
   local s=r:NextNumber(.35,.8)
   part(m,Vector3.new(s*1.3,s*.6,s),CFrame.new(at+Vector3.new(0,s*.2,0))*tilt(r,10),PEBBLE:Lerp(tone,.2))
  end
 elseif kind==1 or kind==2 then
  -- Little boulders: a block or two of the biome's rock, half sunk.
  local base=tone:Lerp(Color3.fromRGB(120,110,104),.45)
  for i=1,r:NextInteger(1,2) do
   local s=r:NextNumber(.7,1.8)/i
   local off=Vector3.new(r:NextNumber(-.8,.8),s*.25,r:NextNumber(-.8,.8))
   part(m,Vector3.new(s*r:NextNumber(.9,1.3),s*r:NextNumber(.7,1),s),CFrame.new(at+off)*tilt(r,18),base:Lerp(Color3.new(0,0,0),r:NextNumber(0,.12)))
  end
 elseif kind==5 then
  -- Flat ice chips.
  local ice=tone:Lerp(Color3.fromRGB(236,246,255),.55)
  for _=1,r:NextInteger(2,3) do
   local w=r:NextNumber(.6,1.3)
   part(m,Vector3.new(w,.18,w*r:NextNumber(.5,.9)),CFrame.new(at+Vector3.new(r:NextNumber(-.9,.9),.06,r:NextNumber(-.9,.9)))*tilt(r,9),ice)
  end
 else
  -- Thin slivers standing up.
  local glow=tone:Lerp(Color3.fromRGB(236,222,255),.3)
  for _=1,r:NextInteger(2,3) do
   local h=r:NextNumber(.8,1.9)
   part(m,Vector3.new(.26,h,.26),CFrame.new(at+Vector3.new(r:NextNumber(-.6,.6),h*.4,r:NextNumber(-.6,.6)))*tilt(r,16),glow)
  end
 end
 if #m:GetChildren()>0 then table.insert(out,{model=m,at=at}) else m:Destroy() end
end

-- ctx: dig (DigCube, its biomes made), seed (the world seed), parent.
function Decor.start(ctx: any)
 if not Decor.ENABLED and not next(Decor.KINDS) then return end
 local D=ctx.dig
 local folder=Instance.new('Folder');folder.Name='BiomeDecor';folder.Parent=ctx.parent or workspace
 local cells: {[string]:{Bit}}={}
 local bits: {Bit}={}
 local cursor=1
 local top=D.GROUND+.03
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude
 local players=game:GetService('Players')
 local function excludeList(): {Instance}
  local list: {Instance}={folder}
  for _,p in ipairs(players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
  return list
 end
 local seed=ctx.seed%100000
 -- On locked ground a bit stands on its terrace (DigCube.terraceLift,
 -- BorderField): lifted whole; its height, where it checks for ground.
 local function settle(m: Model,px: number,pz: number): number
  local lift=D.terraceLift and D.terraceLift(px,pz) or 0
  if lift>0 then m:PivotTo(m:GetPivot()+Vector3.new(0,lift,0)) end
  return top+lift
 end
 local function keep(pc: Piece,out: {Bit})
  local px,pz=pc.at.X,pc.at.Z
  if px*px+pz*pz<Decor.HUB*Decor.HUB or D.inLandmark(px,pz,4) then pc.model:Destroy();return end
  local y=settle(pc.model,px,pz)
  pc.model.Parent=folder
  local bit={model=pc.model,at=Vector3.new(px,y,pz),shown=true}
  table.insert(out,bit);table.insert(bits,bit)
 end
 -- The grass carpet over cell i,j: blades on a jittered grid wherever the
 -- ground is a grass biome (not the hub), thinned, sized and tinted by
 -- slow noises; then a few flower patches at the grass tops.
 local function carpet(i: number,j: number,r: Random,out: {Bit})
  local C,S,P=Decor.CELL,Decor.SPACING,Decor.PIECE
  local sc=Decor.CARPET_SCALE
  local pieces: {[string]:Piece}={}
  local list: {Piece}={}
  local steps=math.floor(C/S)
  for a=0,steps-1 do
   for b=0,steps-1 do
    local x=(i*C)+(a+r:NextNumber(.1,.9))*S
    local z=(j*C)+(b+r:NextNumber(.1,.9))*S
    local dense=math.clamp((D.noise3(x/sc.dense,7.7,z/sc.dense,seed)-Decor.PATCH_AT)/Decor.PATCH_EDGE,0,1)
    if dense>0 and r:NextNumber()<dense and x*x+z*z>=Decor.HUB*Decor.HUB and not D.inLandmark(x,z,2)
     and math.abs(x)<D.GROUND_HALF-4 and math.abs(z)<D.GROUND_HALF-4
     and D.BIOMES[D.biomeAt(x,z)[3]].grass then
     local hn=math.clamp((D.noise3(x/sc.height,3.1,z/sc.height,seed)-.2)/.6,0,1)
     local h=(Decor.CARPET_H[1]+(Decor.CARPET_H[2]-Decor.CARPET_H[1])*hn)*r:NextNumber(.8,1.15)
     local w=r:NextNumber(Decor.BLADE_W[1],Decor.BLADE_W[2])
     -- Hue along the palette by a slow noise, a fifth picked at random.
     local tint
     if r:NextNumber()<.2 then tint=HUES[r:NextInteger(1,#HUES)]
     else
      local f=math.clamp((D.noise3(x/sc.hue,9.3,z/sc.hue,seed)-.15)/.7,0,.999)*(#HUES-1)
      local k=math.floor(f)
      tint=HUES[k+1]:Lerp(HUES[k+2],f-k)
     end
     tint=tint:Lerp(Color3.new(1,1,1),r:NextNumber(0,.12))
     local key=math.floor(x/P)..'_'..math.floor(z/P)
     local pc=pieces[key]
     if not pc then
      pc={model=model(),at=Vector3.new((math.floor(x/P)+.5)*P,top,(math.floor(z/P)+.5)*P)}
      pieces[key]=pc;table.insert(list,pc)
     end
     local cf=CFrame.new(x,top,z)*CFrame.Angles(0,r:NextNumber(0,math.pi*2),0)
      *CFrame.Angles(math.rad(r:NextNumber(-Decor.LEAN,Decor.LEAN)),0,math.rad(r:NextNumber(-Decor.LEAN,Decor.LEAN)))*CFrame.new(0,h*.5,0)
     card(pc.model,w,h,cf,Decor.BLADES[r:NextInteger(1,#Decor.BLADES)],tint)
    end
   end
  end
  for _,pc in ipairs(list) do keep(pc,out) end
  for _=1,r:NextInteger(Decor.FLOWER_PATCHES[1],Decor.FLOWER_PATCHES[2]) do
   local x,z=(i+r:NextNumber())*C,(j+r:NextNumber())*C
   if x*x+z*z>=Decor.HUB*Decor.HUB and D.BIOMES[D.biomeAt(x,z)[3]].grass then
    local hn=math.clamp((D.noise3(x/sc.height,3.1,z/sc.height,seed)-.2)/.6,0,1)
    local h=Decor.CARPET_H[1]+(Decor.CARPET_H[2]-Decor.CARPET_H[1])*hn
    local m=model()
    Decor.flowers(m,r,Vector3.new(x,top,z),r:NextInteger(4,12),r:NextNumber(1,2.6),h*.75)
    keep({model=m,at=Vector3.new(x,top,z)},out)
   end
  end
 end
 local function fill(i: number,j: number): {Bit}
  local out: {Bit}={}
  local C=Decor.CELL
  local r=Random.new((ctx.seed%1000003)*7919+i*73856093+j*19349663)
  local cx,cz=(i+.5)*C,(j+.5)*C
  local near=cx*cx+cz*cz<Decor.NEAR*Decor.NEAR
  -- Lush stretches and bare ones (a slow noise over the map).
  local lush=math.clamp((D.noise3(cx/Decor.LUSH,4.2,cz/Decor.LUSH,ctx.seed%100000)-.3)/.45,0,1)
  local kind=D.biomeAt(cx,cz)[3]
  -- With the decor off, only the biomes in KINDS are drawn.
  if not Decor.ENABLED and not Decor.KINDS[kind] then return out end
  local grassy=D.BIOMES[kind].grass
  local n
  if kind==8 then
   n=r:NextNumber()<.4 and 1 or 0 -- a little cluster in about every other cell
  elseif grassy then
   carpet(i,j,r,out)
   n=r:NextNumber()<.12 and 1 or 0 -- the odd bush or pebble
  else
   n=near and r:NextInteger(2,4) or r:NextInteger(0,2)
  end
  for _=1,n do
   local x,z=(i+r:NextNumber())*C,(j+r:NextNumber())*C
   local inField=math.abs(x)<D.GROUND_HALF-4 and math.abs(z)<D.GROUND_HALF-4
   local onHub=x*x+z*z<Decor.HUB*Decor.HUB or D.inLandmark(x,z,4)
   if inField and not onHub then
    local s=D.biomeAt(x,z)
    if not Decor.ENABLED and not Decor.KINDS[s[3]] then continue end
    local pieces: {Piece}={}
    build(r,s[3],Color3.fromRGB(s[5],s[6],s[7]),Vector3.new(x,top,z),near,lush,pieces)
    for _,pc in ipairs(pieces) do
     local px,pz=pc.at.X,pc.at.Z
     if px*px+pz*pz<Decor.HUB*Decor.HUB then
      pc.model:Destroy()
     else
      local y=settle(pc.model,px,pz)
      pc.model.Parent=folder
      local bit={model=pc.model,at=Vector3.new(px,y,pz),shown=true}
      table.insert(out,bit);table.insert(bits,bit)
     end
    end
   end
  end
  return out
 end
 local function step()
  local character=players.LocalPlayer.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if not root or not root:IsA('BasePart') or not D.BIOME_SEEDS then return end
  local p=root.Position
  local C,R=Decor.CELL,Decor.RADIUS
  local ci,cj=math.floor(p.X/C),math.floor(p.Z/C)
  local reach=math.ceil(R/C)
  -- Build the missing cells near you, nearest first.
  local want={}
  for i=ci-reach,ci+reach do
   for j=cj-reach,cj+reach do
    local dx,dz=(i+.5)*C-p.X,(j+.5)*C-p.Z
    local d=dx*dx+dz*dz
    if d<=R*R and not cells[i..'_'..j] then table.insert(want,{i,j,d}) end
   end
  end
  table.sort(want,function(a,b) return a[3]<b[3] end)
  for k=1,math.min(#want,Decor.BUILD_PER_STEP) do
   local w=want[k];cells[w[1]..'_'..w[2]]=fill(w[1],w[2])
  end
  -- Drop cells well behind you.
  local far=(R+C*2)^2
  for key,list in pairs(cells) do
   local i,j=string.match(key,'^(%-?%d+)_(%-?%d+)$')
   local dx,dz=(tonumber(i)::number+.5)*C-p.X,(tonumber(j)::number+.5)*C-p.Z
   if dx*dx+dz*dz>far then
    for _,b in ipairs(list) do b.model:Destroy();b.shown=false;b.model=nil::any end
    cells[key]=nil
   end
  end
  local live={}
  for _,b in ipairs(bits) do if b.model then table.insert(live,b) end end
  bits=live
  -- A bit over dug-away ground hides.
  if #bits>0 then
   ray.FilterDescendantsInstances=excludeList()
   for _=1,math.min(Decor.CHECKS,#bits) do
    if cursor>#bits then cursor=1 end
    local b=bits[cursor];cursor+=1
    local hit=workspace:Raycast(b.at+Vector3.new(0,1.5,0),Vector3.new(0,-2.2,0),ray)
    local ground=hit~=nil and hit.Position.Y>b.at.Y-.5
    if ground~=b.shown then
     b.shown=ground
     b.model.Parent=ground and folder or nil
    end
   end
  end
 end
 task.spawn(function()
  while folder.Parent do
   local ok,err=pcall(step)
   if not ok then warn('[Decor] '..tostring(err));task.wait(5) end
   task.wait(Decor.STEP)
  end
 end)
 return folder
end

return Decor
