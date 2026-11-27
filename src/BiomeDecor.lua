--!strict
-- Little bits on each biome (owner, Nov 26: "add tiny little things to spice
-- up each zone. green zones can have some little RECTANGLE grass bits. some
-- others can have little boulders etc. keep these simple"). Client only,
-- scenery: plain blocks, no collision, never dug or vacuumed. The plain
-- stone round the hub gets small rectangle grass tufts (and a pebble now
-- and then), Amber and Ruby little boulders, Quartz flat ice chips, Violet
-- thin slivers.
--
-- Scattered over a grid of CELL-stud cells near the player, each cell's
-- bits fixed by the world seed (every client sees the same), built as you
-- come near and dropped as you leave. A bit over ground that has been dug
-- away hides (a short ray down finds no ground at the surface).
local Decor={}
Decor.CELL=28 -- studs per scatter cell
Decor.RADIUS=170 -- drawn within this of you
Decor.BUILD_PER_STEP=14 -- cells built per step
Decor.STEP=.4 -- seconds between steps
Decor.CHECKS=80 -- bits checked for ground per step
Decor.HUB={54,52} -- never on the hub pad (half sizes in x and z)

type Bit={model:Model,at:Vector3,shown:boolean}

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
local GRASS={Color3.fromRGB(128,190,104),Color3.fromRGB(150,206,118),Color3.fromRGB(108,172,96)}
local PEBBLE=Color3.fromRGB(164,158,150)

-- One bit at ground point `at` for biome kind `kind` (DigCube.BIOMES index)
-- in colour `tone`.
local function build(parent: Instance,r: Random,kind: number,tone: Color3,at: Vector3): Model
 local m=Instance.new('Model');m.Name='Decor'
 if kind==3 or kind==4 then
  if r:NextNumber()<.82 then
   -- A tuft: a few thin rectangle blades.
   for _=1,r:NextInteger(3,5) do
    local h=r:NextNumber(.45,1.05)
    local off=Vector3.new(r:NextNumber(-.35,.35),h*.5,r:NextNumber(-.35,.35))
    part(m,Vector3.new(.16,h,.06),CFrame.new(at+off)*tilt(r,14),GRASS[r:NextInteger(1,#GRASS)])
   end
  else
   local s=r:NextNumber(.35,.7)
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
 m.Parent=parent
 return m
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
  local n=r:NextInteger(0,2)
  for _=1,n do
   local x,z=(i+r:NextNumber())*C,(j+r:NextNumber())*C
   local inField=math.abs(x)<D.GROUND_HALF-4 and math.abs(z)<D.GROUND_HALF-4
   local onHub=math.abs(x)<Decor.HUB[1] and math.abs(z)<Decor.HUB[2]
   if inField and not onHub then
    local s=D.biomeAt(x,z)
    -- (Grass is a touch thicker: an extra tuft now and then.)
    local kind=s[3]
    local at=Vector3.new(x,top,z)
    local m=build(folder,r,kind,Color3.fromRGB(s[5],s[6],s[7]),at)
    local bit={model=m,at=at,shown=true}
    table.insert(out,bit);table.insert(bits,bit)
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
