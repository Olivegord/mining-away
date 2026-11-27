--!strict
-- Artifacts: collectibles buried in the rock (owner, Nov 27: "add this as an
-- artifact in the game. these will be collectibles"). The look is a white
-- glowing pillar engraved with a labyrinth (a texture painted by
-- tools/draw_artifact_core.py) inside a loose shell of dark segmented blocks
-- (modelled from parts, src/ArtifactView.lua).
--
-- Some dig chunks hold one, buried like the gems (GemNodes): it is held by
-- the Voronoi cells round it, and once you dig it out (FREE or fewer of
-- them left) it rises out of the pit and hovers, turning slowly. Walk up to
-- it and it is yours: the count is saved in the profile (`artifacts`) and
-- survives prestige.
--
-- Pure: the server places and tracks artifacts with it; the client reads
-- the sizes. Takes DigCube and GemNodes as arguments (no require).
local A={}
A.CHANCE=.3 -- share of dig chunks that hold one
A.HEIGHT=4.4 -- studs: the glowing core
A.RADIUS=.9 -- studs: the core's corners (12 faces)
A.SHELL={inner=1.05} -- the shell rows' inside at the ends (ArtifactView bulges the middle out)
A.BALL=1.9 -- studs: the ball whose cells hold it
A.HOLD=3 -- placed only where this many cells touch it
A.FREE=1 -- let go at this many or fewer
A.PEEK=.45 -- share that show their top above the ground (a hint)
A.HOVER=3 -- studs over the ground (or the spot it was freed) once free
A.REACH=7 -- studs: walk this close to a free one and it is yours
A.SETTLE=1.4 -- seconds it rises before it can be taken
A.LIFE=600 -- seconds a free one waits for somebody
A.APART=1 -- studs clear of every gem
A.EDGE=3
A.TRIES=60

-- One artifact for a chunk's cube, or nil. `gems` are its GemNodes nodes
-- (kept apart). Returns {x,y,z (cube-local centre), cells, yaw, seed}.
function A.place(D: any,N: any,cube: any,random: () -> number,gems: {any}?): any
 local W=cube.width
 local top=cube.height
 local fixed=cube.fixed or {}
 local r=A.BALL
 local peek=random()<A.PEEK
 for _=1,A.TRIES do
  local x,z=A.EDGE+r+random()*(W-2*(A.EDGE+r)),A.EDGE+r+random()*(W-2*(A.EDGE+r))
  local y
  if peek then y=top-A.HEIGHT*.38
  else
   local lo,hi=r+.4,top-A.HEIGHT*.5-.8
   if hi<lo then continue end
   y=hi-(hi-lo)*random()
  end
  local clear=true
  for _,g in ipairs(gems or {}) do
   if (g.x-x)^2+(g.y-y)^2+(g.z-z)^2<(g.r+r+A.APART)^2 then clear=false;break end
  end
  if not clear then continue end
  local cells=N.touching(cube,x,y,z,r)
  if #cells<A.HOLD then continue end
  for _,id in ipairs(cells) do if fixed[id] then clear=false;break end end
  if clear then return {x=x,y=y,z=z,cells=cells,yaw=random()*math.pi*2,seed=math.floor(random()*1e6)} end
 end
 return nil
end

return A
