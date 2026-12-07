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
-- Geodes on a rope (owner, Nov 27: "remove the large ores stickign out of
-- fields and rework buried ores. they are currently super frustrating
-- because you see most of it and hitting it does nothing. new idea, as soon
-- as you uncover one, you can attath a rope to it (all your drones throw
-- ropes too ...) you can then make the line taut by walking away from your
-- field (behing the scenes this means at least a few studs away from the
-- nearest hole. then you hold a button to pull ... it has the three stages
-- with a pause and then finnaly it flys out with an arc landing right where
-- the player's position is ... the buried ores should have a shell around
-- them made of rock, like a geode with small cracks, this shell falls away
-- with the three stages and particles"). Nothing sticks out of the ground
-- now (PROTRUDE 0) and the pickaxe no longer works on a gem: once one of its
-- cells is dug (Exposed) you rope it (ROPE), back out of the pit until the
-- line is taut, and hold to pull. Each stage drops a third of the rock
-- shell; after the last it flies to where you stand, lands, and bursts into
-- its gems (the old break, N.drops by size).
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
N.PROTRUDE=0 -- share that stick out of the ground (none since the rope pull; was .35)
N.OUT={.25,.55} -- share of the radius that shows above the ground
N.PAD=.45 -- studs: a cell this close to the ball touches it
N.HOLD=3 -- held fast while this many touching cells remain
N.FALL=1 -- let go at this many or fewer
N.APART=1.5 -- studs between two nodes' balls
N.EDGE=3 -- studs from the chunk's sides
N.TRIES=120
-- The OLD three stages (docs/ORIGINAL_FEEL_PARITY.md), now pulled: each
-- drops a third of the shell, with a pause, then it flies.
N.STAGES={.75,.5,.25}
-- The rope pull. All times in seconds, distances in studs.
N.ROPE={
 -- (Owner, Nov 27: "you dont want to be able to rope it when you jsut see
 -- the stop"; "do gate".) It can be roped once this share of the cells
 -- round its shell is dug, one of them reaching below its middle (its side
 -- is open, not just its top). Until then it is plain stone (N.uncovered).
 UNCOVER=.5,
 PROMPT=26, -- a geode dug out that far, this close (and in sight), shows its rope chip
 MAX=150, -- the rope snaps past this
 CLEAR=5, -- stand at least this far from the nearest hole for the line to go taut
 MIN=6, -- and at least this far (flat, past its radius) from the geode
 STAGE={1.4,3}, -- pulling a stage takes this long alone, smallest .. biggest
 CREW=.15, -- each drone on a rope pulls this much faster
 CREW_MAX=8,
 PAUSE={.45,.55,.75}, -- the pull rests after stage 1, 2 and 3 (after the last it flies)
 SLIP=.35, -- progress a second slipping back to the last stage when you let go
 WALK=2.6, -- studs a second you back away while pulling
 -- (Owner, Nov 28 latest: "the rock arc is now much slower and in the air
 -- it cycles through various sizes and outlines and effects".)
 FLY={min=2.1,max=2.9,per=.03}, -- seconds in the air, by distance
 APEX={base=11,per=.35}, -- studs over the straight line at the top of the arc
 AHEAD=.4, -- it lands this far short of where your feet were (toward where it came from), plus half its radius: you slide back out of its way
 REST=.55, -- landed, its middle is this many radii over the ground
 SETTLE=.4, -- landed, it lies there this long (and through its reveal, N.revealTime), then becomes the ore
 -- The pull minigame (GeodeGame; Server scene.geodeCommand). Since Nov 28
 -- (latest: "remove the three stages"; "your drones give stars ... this can
 -- happen as many times as you have drones") there are no breaks and no
 -- pauses: each full bar is a star, given by one of your drones, and each
 -- star is one modifier, revealed once it has landed.
 STARS=8, -- the most stars a pull can give (one a working drone; at least 1)
 STAR_GAP=.7, -- seconds the server wants between two stars
 CHARGE=2.4, -- every clover in: the charge, time slowing while the clovers merge into your luck, the crack, then it flies
 YANK=1.5, -- the line gave (full strain): the strain, the slide, the slow moment and the yank, before it flies
 GAME_MAX=120, -- a pull left running this long ends on its own
 -- Tugs, not stages (owner, Dec 6: "make chunks fly off during succesful
 -- pulls! instead of it being staged. you just have an amount of time (not
 -- shown) and every tug pulls off random bits"): a pull lasts a time the
 -- server keeps to itself (Server scene.geodePullTime: TIME_BASE, TIME_STAR
 -- a clover it can give, TIME_R a stud of radius, give or take TIME_SPREAD),
 -- then out it comes. Every tug in the green knocks random bits of the
 -- shell off (TUG_BITS, GemNodeView tugChip); the server counts them no
 -- closer than TUG_GAP.
 TIME_BASE=4,TIME_STAR=1.6,TIME_R=.6,TIME_SPREAD=.12,TIME_MIN=6,TIME_MAX=20,
 TUG_GAP=.3,TUG_BITS={0,2},
 -- The reveal on the ground (owner: "when it lands the cycling stops and it
 -- just has the star ui, then in multiple stages based on the stars it
 -- collects modifiers"): the first modifier REVEAL.FIRST after it lands,
 -- then one every REVEAL.STEP, a beat at the end (the last one's look and
 -- the stars together), then it becomes the ore.
 REVEAL={FIRST=.85,STEP=1.05,END=.9},
}
-- When modifier k (1, 2, ...) lands on it, in seconds after it lands.
function N.revealAt(k: number): number
 local V=N.ROPE.REVEAL
 return V.FIRST+V.STEP*(k-1)
end
-- How long after landing it stays a geode, for `n` stars (none: a beat).
function N.revealTime(n: number): number
 local V=N.ROPE.REVEAL
 if n<=0 then return V.END*.5 end
 return N.revealAt(n)+V.END
end
-- The ore it becomes (owner, Nov 28: "what dropped IS the ore"): its weight
-- (kg, the gem price per kg; about what its old burst of gems weighed) and
-- the size its pickup is made so it draws about as big as the crystal was
-- (PickupView draws a rare dig gem about 1.95x its part).
function N.oreKg(r: number): number
 return math.floor((1.6+8*N.share(r)^1.1)*10+.5)/10
end
function N.oreSize(r: number): Vector3
 return Vector3.new(.55,1.05,.55)*r
end
function N.stageTime(r: number,crew: number): number
 local R=N.ROPE
 return (R.STAGE[1]+(R.STAGE[2]-R.STAGE[1])*N.share(r))/(1+R.CREW*math.clamp(crew,0,R.CREW_MAX))
end
function N.flyTime(distance: number): number
 local F=N.ROPE.FLY
 return math.clamp(F.min+F.per*distance,F.min,F.max)
end
function N.apex(distance: number): number
 return N.ROPE.APEX.base+N.ROPE.APEX.per*distance
end
-- Where it is on its flight at u (0..1): a parabola `apex` over the line.
function N.arc(from: Vector3,to: Vector3,apex: number,u: number): Vector3
 return from:Lerp(to,u)+Vector3.yAxis*(4*apex*u*(1-u))
end
-- How it lies once landed (the server and every client the same).
function N.landFrame(seed: number,at: Vector3): CFrame
 return CFrame.new(at)*CFrame.Angles(0,seed%(math.pi*2),0)*CFrame.Angles(.75,0,.3)
end
-- Gems out on the break: from the smallest node to the biggest.
N.DROPS={min=2,max=10,pow=1.1}
-- The break (owner, Nov 27: "ALL the ores should come out at the same time
-- ... use the client freeze"): the whole game freezes this long (the
-- client hit-stop) with the crystal shaking, then it bursts and every gem
-- flies out together (the server launches them all at this delay).
N.BREAK_HOLD={min=.3,max=.5}
-- The rock shell round the crystal (drawn by the clients): a lumpy egg of
-- PIECES blocks, these many radii across its middle and up its length,
-- THICK radii thick, in a dark stone with small cracks of the ore's light,
-- round a solid stone core that fills the gaps until the first stage.
-- REACH: its blocks stand out past the egg by up to this share (their
-- corners and jitter), for keeping it buried and for when it is uncovered.
-- CRACKS: about this many blocks crack (owner, Nov 27: "FULLY covered in
-- stone so no particles or glowing beams until that threshold, then a few
-- cracks appear with the prompt"): hidden, dark and still until Ready.
N.SHELL={PIECES=26,ACROSS=.98,UP=1.2,THICK=.34,REACH=1.08,CRACKS=5,COLOR={112,101,94}}
-- The cells round its shell: dig any of them and you can see it (Exposed).
function N.shellCells(cube: any,node: any): {number}
 return N.touching(cube,node.x,node.y,node.z,math.max(0,node.r*N.SHELL.UP*N.SHELL.REACH-N.PAD))
end
-- Dug out far enough to rope (ROPE.UNCOVER): `y` is its middle (cube-local).
-- Also how many of those cells are dug.
function N.uncovered(cube: any,shell: {number},y: number): (boolean,number)
 local dug,low=0,false
 for _,id in ipairs(shell) do
  if cube.removed[id] then
   dug+=1
   if cube.cells[id].y0<y then low=true end
  end
 end
 return low and dug>=math.max(1,math.ceil(#shell*N.ROPE.UNCOVER)),dug
end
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
function N.drops(r: number): number
 local D=N.DROPS
 return D.min+math.floor((D.max-D.min)*N.share(r)^D.pow+.5)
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
    -- Its whole shell under the ground's top (and over the cube's bottom):
    -- nothing of it shows until it is dug to.
    local reach=r*N.SHELL.UP*N.SHELL.REACH
    local lo,hi=math.max(r+.4,reach+.3),top-reach-.5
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
