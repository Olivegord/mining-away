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
Decor.CELL=28 -- studs per scatter cell
Decor.RADIUS=150 -- drawn within this of you (170 before the grass got thick)
Decor.BUILD_PER_STEP=6 -- cells built per step (fewer since the grass got thick)
Decor.STEP=.4 -- seconds between steps
Decor.CHECKS=160 -- bits checked for ground per step
Decor.HUB=69 -- never on the round hub pad (its radius and rim)
Decor.NEAR=230 -- within this of the hub the grass is thicker (welcoming)
Decor.LUSH=110 -- studs: the size of the lush and bare stretches of grass
Decor.PATCH=.16 -- share of bits in an ore biome that are a flower patch

type Bit={model:Model,at:Vector3,shown:boolean,tufts:{any}?}
type Piece={model:Model,at:Vector3,tufts:{any}?}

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
local PETALS={Color3.fromRGB(255,214,74),Color3.fromRGB(255,138,170),Color3.fromRGB(255,250,240),
 Color3.fromRGB(176,140,255),Color3.fromRGB(255,150,92),Color3.fromRGB(120,196,255)}

-- Owner, Nov 27: "the cute little enviromental decorations are far too
-- small and predictable. like the grass and flowers. grass should overall
-- be a LOT higher and dense, and have clumps randing from just a few to a
-- decently big area". Grass comes in clumps, from a tuft or two to a
-- meadow several studs across (clumpRadius), taller in the middle than at
-- the rim, and how much grass a cell has follows a slow noise (lush
-- stretches and bare ones). A big clump is cut into pieces about PIECE
-- studs across, each hiding on its own over dug ground.
-- Same day, after tall plastic blades: "no that looks ugly. maybe try
-- billboard grass? where each blade is a gradient like the attatched ref".
-- Each tuft is now a billboard: an invisible card carrying one of the
-- TUFTS images (tools/grass_tufts.py: a few wide blades, dark green at the
-- foot, pale yellow-green at the tip), tinted a little per clump and per
-- tuft. Every card turns to face the camera (yaw), leaning back part of
-- the camera's pitch so the grass still reads from above (Decor.start,
-- one BulkMoveTo when the camera turns).
Decor.TUFTS={'rbxassetid://95127640060501','rbxassetid://94116453816744','rbxassetid://140182017854059','rbxassetid://106231765303986'}
Decor.TUFT_H={1.5,3.3} -- tuft height at a clump's middle, min..max
Decor.DENSITY=.7 -- tufts per square stud
Decor.MAX_TUFTS=90 -- per clump
Decor.PIECE=2.6
Decor.LEAN=.5 -- share of the camera's downward pitch the cards lean back
Decor.TURN_DEG=2 -- the cards turn again once the camera has turned this much
-- Tints (a Decal multiplies the image): near white, leaning teal, green,
-- yellow or a little darker, so a field is not one green.
local TINTS={Color3.fromRGB(255,255,255),Color3.fromRGB(214,246,236),Color3.fromRGB(232,255,214),
 Color3.fromRGB(255,246,196),Color3.fromRGB(206,228,204),Color3.fromRGB(196,240,250)}

type Tuft={part:Part,base:Vector3,h:number}
-- The cards' current turn (shared by every card), so new ones start facing you.
local face=CFrame.identity
local lean=0
local function tuftCFrame(t: Tuft): CFrame
 return CFrame.new(t.base)*face*CFrame.Angles(lean,0,0)*CFrame.new(0,t.h*.5,0)
end

-- A clump's radius: mostly small, sometimes medium, now and then big.
local function clumpRadius(r: Random,lush: number): number
 local u=r:NextNumber()
 if u<.5-lush*.25 then return r:NextNumber(.5,1.3) end
 if u<.86-lush*.2 then return r:NextNumber(1.5,3.2) end
 return r:NextNumber(3.6,6.5)
end

-- A clump of grass round `at`, radius `rad` (elliptical, turned), as one or
-- more pieces.
local function clump(r: Random,at: Vector3,rad: number,out: {Piece},flowerChance: number)
 local tall=r:NextNumber(Decor.TUFT_H[1],Decor.TUFT_H[2])
 local base=TINTS[r:NextInteger(1,#TINTS)]
 local ex,ez=rad*r:NextNumber(.75,1.25),rad*r:NextNumber(.65,1.1)
 local turn=r:NextNumber(0,math.pi)
 local c,s=math.cos(turn),math.sin(turn)
 local n=math.clamp(math.floor(math.pi*ex*ez*Decor.DENSITY+.5),2,Decor.MAX_TUFTS)
 local pieces: {[string]:Piece}={}
 local function pieceAt(p: Vector3): Piece
  local key=math.floor(p.X/Decor.PIECE)..'_'..math.floor(p.Z/Decor.PIECE)
  local pc=pieces[key]
  if not pc then
   pc={model=model(),at=Vector3.new((math.floor(p.X/Decor.PIECE)+.5)*Decor.PIECE,at.Y,(math.floor(p.Z/Decor.PIECE)+.5)*Decor.PIECE),tufts={}}
   pieces[key]=pc;table.insert(out,pc)
  end
  return pc
 end
 for _=1,n do
  -- A point in the ellipse (sqrt for an even spread).
  local a,d=r:NextNumber(0,math.pi*2),math.sqrt(r:NextNumber())
  local lx,lz=math.cos(a)*d*ex,math.sin(a)*d*ez
  local p=at+Vector3.new(lx*c-lz*s,0,lx*s+lz*c)
  local h=tall*(1-.45*d*d)*r:NextNumber(.75,1.15)
  local w=h*r:NextNumber(.85,1.2)
  local card=Instance.new('Part')
  card.Name='Tuft';card.Anchored=true;card.CanCollide=false;card.CanQuery=false;card.CanTouch=false;card.CastShadow=false
  card.Transparency=1;card.Size=Vector3.new(w,h,.05)
  local decal=Instance.new('Decal')
  decal.Texture=Decor.TUFTS[r:NextInteger(1,#Decor.TUFTS)];decal.Face=Enum.NormalId.Front
  decal.Color3=base:Lerp(TINTS[r:NextInteger(1,#TINTS)],r:NextNumber(0,.35))
  decal.Parent=card
  local pc=pieceAt(p)
  local t: Tuft={part=card,base=p,h=h}
  card.CFrame=tuftCFrame(t)
  card.Parent=pc.model
  table.insert(pc.tufts::{Tuft},t)
 end
 -- Flowers poke up through a bigger clump now and then.
 if rad>1.4 and r:NextNumber()<flowerChance then
  local m=model()
  Decor.flowers(m,r,at,r:NextInteger(3,math.floor(4+rad*2)),rad*.7,tall*.6)
  table.insert(out,{model=m,at=at})
 end
end

-- Flowers round `at`: a thin stem and a square head, one or two colours per
-- cluster so it reads as a patch, not confetti. Sizes vary a lot cluster to
-- cluster (Nov 27: "too small and predictable").
function Decor.flowers(m: Model,r: Random,at: Vector3,count: number,spread: number,lift: number?)
 local a=PETALS[r:NextInteger(1,#PETALS)]
 local b=r:NextNumber()<.5 and a or PETALS[r:NextInteger(1,#PETALS)]
 local scale=r:NextNumber(.8,1.7)
 local top=lift or 0
 for _=1,count do
  local h=(top+r:NextNumber(.5,1.1))*scale
  local ang,d=r:NextNumber(0,math.pi*2),math.sqrt(r:NextNumber())*spread
  local base=at+Vector3.new(math.cos(ang)*d,0,math.sin(ang)*d)
  part(m,Vector3.new(.1,h,.1),CFrame.new(base+Vector3.new(0,h*.5,0))*tilt(r,8),STEM)
  local sz=r:NextNumber(.3,.5)*scale
  part(m,Vector3.new(sz,sz*.55,sz),CFrame.new(base+Vector3.new(0,h,0))*CFrame.Angles(0,r:NextNumber(0,math.pi/2),0),r:NextNumber()<.5 and a or b)
 end
end

-- The bits at ground point `at` for biome kind `kind` (DigCube.BIOMES
-- index) in colour `tone`, added to `out`. `lush` 0..1: how grassy here.
local function build(r: Random,kind: number,tone: Color3,at: Vector3,near: boolean,lush: number,out: {Piece})
 local m=model()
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
 local function fill(i: number,j: number): {Bit}
  local out: {Bit}={}
  local C=Decor.CELL
  local r=Random.new((ctx.seed%1000003)*7919+i*73856093+j*19349663)
  local cx,cz=(i+.5)*C,(j+.5)*C
  local near=cx*cx+cz*cz<Decor.NEAR*Decor.NEAR
  -- Lush stretches and bare ones (a slow noise over the map).
  local lush=math.clamp((D.noise3(cx/Decor.LUSH,4.2,cz/Decor.LUSH,ctx.seed%100000)-.3)/.45,0,1)
  local grassy=D.BIOMES[D.biomeAt(cx,cz)[3]].grass
  local n
  if grassy then
   n=math.floor((near and 2 or 1)+lush*(near and 5 or 4)+r:NextNumber(0,2))
  else
   n=near and r:NextInteger(2,4) or r:NextInteger(0,2)
  end
  for _=1,n do
   local x,z=(i+r:NextNumber())*C,(j+r:NextNumber())*C
   local inField=math.abs(x)<D.GROUND_HALF-4 and math.abs(z)<D.GROUND_HALF-4
   local onHub=x*x+z*z<Decor.HUB*Decor.HUB
   if inField and not onHub then
    local s=D.biomeAt(x,z)
    local pieces: {Piece}={}
    build(r,s[3],Color3.fromRGB(s[5],s[6],s[7]),Vector3.new(x,top,z),near,lush,pieces)
    for _,pc in ipairs(pieces) do
     local px,pz=pc.at.X,pc.at.Z
     if px*px+pz*pz<Decor.HUB*Decor.HUB then
      pc.model:Destroy()
     else
      pc.model.Parent=folder
      local bit={model=pc.model,at=Vector3.new(px,top,pz),shown=true,tufts=pc.tufts}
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
    local ground=hit~=nil and hit.Position.Y>top-.5
    if ground~=b.shown then
     b.shown=ground
     b.model.Parent=ground and folder or nil
     if ground and b.tufts then for _,t in ipairs(b.tufts) do t.part.CFrame=tuftCFrame(t) end end
    end
   end
  end
 end
 -- Turn every shown card to face the camera when the camera has turned.
 local lastYaw,lastLean=math.huge,math.huge
 local parts: {BasePart}={}
 local frames: {CFrame}={}
 game:GetService('RunService').RenderStepped:Connect(function()
  local cam=workspace.CurrentCamera
  if not cam then return end
  local look=cam.CFrame.LookVector
  local flat=Vector3.new(look.X,0,look.Z)
  if flat.Magnitude<1e-3 then flat=Vector3.new(cam.CFrame.UpVector.X,0,cam.CFrame.UpVector.Z) end
  if flat.Magnitude<1e-3 then return end
  flat=flat.Unit
  local yaw=math.atan2(flat.X,flat.Z)
  local want=math.max(0,-math.asin(math.clamp(look.Y,-1,1)))*Decor.LEAN
  local step=math.rad(Decor.TURN_DEG)
  local dy=math.abs((yaw-lastYaw+math.pi)%(math.pi*2)-math.pi)
  if dy<step and math.abs(want-lastLean)<step then return end
  lastYaw,lastLean=yaw,want
  -- A card's front (-Z) points back at the camera.
  face=CFrame.lookAt(Vector3.zero,-flat);lean=want
  table.clear(parts);table.clear(frames)
  for _,b in ipairs(bits) do
   if b.model and b.shown and b.tufts then
    for _,t in ipairs(b.tufts) do table.insert(parts,t.part);table.insert(frames,tuftCFrame(t)) end
   end
  end
  if #parts>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
 end)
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
