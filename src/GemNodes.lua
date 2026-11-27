--!strict
-- Buried gems (owner, Nov 26: "rework gems/ores! these puppies should be
-- buried in the ground at various sizes. they are connected to voronoi cells
-- touching them. they are firmly anchored if at least 3 cells are touching
-- them. when there is one or less cell overlapping, it becomes a physical
-- object and falls. you can then start hitting it with pickaxe ... and it
-- has a lot of health. your drones can join in and this uses the OLD three
-- stage breaking thing, except instead of getting smaller and blacker it
-- just gets more cracks and glows brighter more particles. it then drops a
-- bunch of ores DEPENDING on its size ... when they drop their mass is
-- really big so even though they are physical, you can barely budge them.
-- these can be buried, or sticking out a little").
--
-- This replaces the secret per-cell gems (DigCube.placeGems, CELL_GEMS off):
-- every gem is now a real crystal set in the rock of a dig chunk.
--
-- Each node is a ball of radius r (its size) at a point in the chunk's cube
-- (cube-local x,y,z). The cells it touches are the Voronoi prisms whose
-- footprint comes within the ball's slice at that layer (plus PAD). While
-- HOLD or more of them are still there it is held fast; at two it shivers;
-- at FALL or fewer the server lets it go as a heavy physics part.
--
-- Pure: the server places and tracks nodes with it, the client reads the
-- tuning (sizes, stages, the look). Takes the DigCube module as an
-- argument (no require, so the bundles stay small).
local N={}
N.CELL_GEMS=false -- the old secret gems in cells (DigCube.placeGems)
N.PER_CHUNK={4,7} -- nodes in a chunk's cube (deposits add one each)
N.RADIUS={min=1.4,max=4.6,skew=1.7} -- studs; r = min+(max-min)*u^skew (most are small)
N.DEPTH_GROW=.25 -- the deepest are up to this much bigger
N.PROTRUDE=.35 -- share that stick out of the ground
N.OUT={.25,.55} -- share of the radius that shows above the ground
N.PAD=.45 -- studs: a cell this close to the ball touches it
N.HOLD=3 -- held fast while this many touching cells remain
N.FALL=1 -- let go at this many or fewer
N.APART=1.5 -- studs between two nodes' balls
N.EDGE=3 -- studs from the chunk's sides
N.TRIES=120
-- Health (in rock work: a drone beam does miningDPS*DRONE_SHARE a second,
-- a pickaxe bite BITE). About 9 bites for the smallest alone, up to about
-- 40 for the biggest; with a crew of three it is a few seconds.
N.HP={base=90,k=55,pow=1.5,tier=.08}
N.BITE=20
N.DRONE_SHARE=.5
N.FOCUS=5 -- seconds a bite holds the crew's focus; once on it they stay until it breaks (Server gemDrone)
N.LEAVE=40 -- studs past mine reach: walking this far from the gem calls the crew off
-- The OLD three stages (docs/ORIGINAL_FEEL_PARITY.md): a change at 75%,
-- 50% and 25% health left, then the break.
N.STAGES={.75,.5,.25}
-- Gems out on the break: from the smallest node to the biggest.
N.DROPS={min=2,max=10,pow=1.1}
-- The break (owner, Nov 27: "ALL the ores should come out at the same time
-- ... use the client freeze"): the whole game freezes this long (the
-- client hit-stop) with the crystal shaking, then it bursts and every gem
-- flies out together (the server launches them all at this delay).
N.BREAK_HOLD={min=.3,max=.5}
-- The physics part (a block inside the ball, the crystal drawn round it):
-- half its sides as shares of r. Density 100 (Roblox's most): a big one
-- weighs thousands, a player cannot shove it.
N.COLLIDER=Vector3.new(.58,.92,.58)
N.DENSITY=100
N.FRICTION=1.4
N.VISUAL_HEIGHT=2.05 -- the crystal's length, in r
N.TILT=.55 -- radians a node leans at most

-- Size from a roll, a little bigger with depth (0 top .. 1 bottom).
function N.size(u: number,depth: number?): number
 local R=N.RADIUS
 local r=R.min+(R.max-R.min)*u^R.skew
 return math.min(R.max*1.1,r*(1+N.DEPTH_GROW*(depth or 0)))
end
-- 0 (smallest) .. 1 (biggest).
function N.share(r: number): number
 local R=N.RADIUS
 return math.clamp((r-R.min)/(R.max-R.min),0,1)
end
function N.hp(r: number,tier: number): number
 local H=N.HP
 return math.floor((H.base+H.k*r^H.pow)*(1+H.tier*(math.max(1,tier)-1)))
end
function N.drops(r: number): number
 local D=N.DROPS
 return D.min+math.floor((D.max-D.min)*N.share(r)^D.pow+.5)
end
-- Stages passed (0..3) at hp of maxHp.
function N.stage(hp: number,maxHp: number): number
 local left=maxHp>0 and hp/maxHp or 0
 local s=0
 for _,at in ipairs(N.STAGES) do if left<=at then s+=1 end end
 return s
end
function N.breakHold(r: number): number
 local H=N.BREAK_HOLD
 return H.min+(H.max-H.min)*N.share(r)
end
function N.colliderSize(r: number): Vector3
 return N.COLLIDER*2*r
end

-- Horizontal distance from x,z to a convex polygon (0 inside it).
local function polyDistance(poly: {{number}},x: number,z: number): number
 local n=#poly
 local pos,neg=false,false
 local best=math.huge
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local ex,ez=b[1]-a[1],b[2]-a[2]
  local side=ex*(z-a[2])-ez*(x-a[1])
  if side>1e-9 then pos=true elseif side<-1e-9 then neg=true end
  local len=ex*ex+ez*ez
  local t=len>1e-12 and math.clamp(((x-a[1])*ex+(z-a[2])*ez)/len,0,1) or 0
  local dx,dz=a[1]+ex*t-x,a[2]+ez*t-z
  best=math.min(best,dx*dx+dz*dz)
 end
 if not (pos and neg) then return 0 end
 return math.sqrt(best)
end
N.polyDistance=polyDistance

-- Every cell of `cube` a ball at x,y,z (cube-local) of radius r touches.
function N.touching(cube: any,x: number,y: number,z: number,r: number): {number}
 local out={}
 local R=r+N.PAD
 for _,layer in ipairs(cube.layers) do
  local dy=0
  if y<layer.y0 then dy=layer.y0-y elseif y>layer.y1 then dy=y-layer.y1 end
  if dy<R then
   local rr=math.sqrt(R*R-dy*dy)
   for _,id in ipairs(layer.cells) do
    local c=cube.cells[id]
    if c.maxX>x-rr and c.minX<x+rr and c.maxZ>z-rr and c.minZ<z+rr and polyDistance(c.poly,x,z)<rr then
     table.insert(out,id)
    end
   end
  end
 end
 return out
end
-- How many of a node's cells are still in the rock.
function N.grip(cube: any,cells: {number}): number
 local n=0
 for _,id in ipairs(cells) do if not cube.removed[id] then n+=1 end end
 return n
end

-- Place a chunk's nodes. `D` is DigCube, `random` a uniform roll, `ox,oz`
-- the cube's world corner (for the ground's ore lean). Each node:
-- {x,y,z (cube-local centre), r, tier, cells, tilt (CFrame rotation
-- angles: ax, ay, az), seed}. Never in rock that is never dug, never where
-- it would not start held fast (HOLD cells), never two in one place.
function N.place(D: any,cube: any,random: () -> number,ox: number,oz: number): {any}
 local nodes={}
 local W=cube.width
 local top=cube.height
 local fixed=cube.fixed or {}
 local function try(x: number,y: number,z: number,r: number,tier: number?): boolean
  if x<N.EDGE+r or x>W-N.EDGE-r or z<N.EDGE+r or z>W-N.EDGE-r or y-r<.3 then return false end
  for _,o in ipairs(nodes) do
   if (o.x-x)^2+(o.y-y)^2+(o.z-z)^2<(o.r+r+N.APART)^2 then return false end
  end
  local cells=N.touching(cube,x,y,z,r)
  if #cells<N.HOLD then return false end
  for _,id in ipairs(cells) do if fixed[id] then return false end end
  -- The ore: the cell at its middle's vein, else by depth; then the
  -- ground's lean (red Ruby ground holds Ruby, and so on).
  if not tier then
   local L=D.layerAt(cube,y)
   local id=D.cellAt(cube,L,x,z)
   local c=id and cube.cells[id]
   if c and c.ore>0 then tier=c.ore
   else
    local t=(L-1)/math.max(1,D.LAYERS-1)
    tier=math.clamp(math.floor(1+t*4.2+random()*1.4-.7),1,#D.ORES)
   end
  end
  tier=D.groundGemTier(x+ox,z+oz,tier :: number,random(),random())
  table.insert(nodes,{x=x,y=y,z=z,r=r,tier=tier,cells=cells,
   tilt={(random()*2-1)*N.TILT,random()*math.pi*2,(random()*2-1)*N.TILT},seed=random()*1000})
  return true
 end
 -- A deposit (an ore outcrop you can see) holds one big node at its axis.
 for _,dep in ipairs(cube.deposits or {}) do
  local L=math.clamp(dep.layers or 1,1,D.LAYERS)
  local layer=cube.layers[L]
  for _=1,12 do
   local r=N.size(.55+random()*.45,(L-1)/math.max(1,D.LAYERS-1))
   local x=dep.lx+(dep.dx or 0)*(L-1)+(random()*2-1)*2
   local z=dep.lz+(dep.dz or 0)*(L-1)+(random()*2-1)*2
   local y=layer and (layer.y0+layer.y1)*.5 or top*.5
   if try(x,y,z,r,dep.tier) then break end
  end
 end
 local want=N.PER_CHUNK[1]+math.floor(random()*(N.PER_CHUNK[2]-N.PER_CHUNK[1]+1))
 -- Each node decides first whether it sticks out, then looks for a spot
 -- (one sticking out needs three top cells: near where cells meet).
 for _=1,want do
  local protrude=random()<N.PROTRUDE
  for _=1,math.floor(N.TRIES/want) do
   local u=random()
   local x,z=random()*W,random()*W
   local y,r
   if protrude then
    r=N.size(u,0)
    local out=N.OUT[1]+(N.OUT[2]-N.OUT[1])*random()
    y=top-r*(1-out)
   else
    local depth=random()
    r=N.size(u,depth)
    local lo,hi=r+.4,top-r-.6
    if hi<lo then continue end
    y=hi-(hi-lo)*depth
   end
   if try(x,y,z,r,nil) then break end
  end
 end
 return nodes
end

-- A node's frame in the world: `origin` the cube's bottom corner.
function N.frame(node: any,origin: Vector3): CFrame
 local t=node.tilt
 return CFrame.new(origin+Vector3.new(node.x,node.y,node.z))*CFrame.Angles(0,t[2],0)*CFrame.Angles(t[1],0,t[3])
end

return N
