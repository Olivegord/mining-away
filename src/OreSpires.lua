--!strict
-- Ore spires (owner, Nov 26: "add large, shiny version of all the ores in
-- the newly created ore biomes sticking out, and not mineable").
--
-- The ore biomes are the ground's regions (DigCube, ground section: a kind,
-- Ruby, Amber, Sand, Moss, Quartz or Violet, and a tier, soft, firm or
-- hard). Every ore biome has a cluster of its ore standing out of the
-- ground near its middle: the same faceted gem you dig (GemAppearance),
-- drawn many times its size and set into the ground at a lean, so from
-- across the field you can see what each patch of ground holds. Soft
-- biomes (by the hub) have a small cluster, hard ones (the far field) a
-- tall one. Hard Sand and Moss, plain ground that can hold Diamond
-- (DigCube.groundGemTier), have a Diamond cluster.
--
-- They are scenery, not ore: nothing about them is dug, sold or picked up.
-- The server adds each cluster's footprint to the field's never-dug rects
-- (DigCube.markFixed), so the rock under it is never cut and, as a pit
-- opens around it, the cluster stands on its own pillar.
--
-- Pure and deterministic (a fixed seed and the biome table): the server
-- and every client get the same list without sending it. Takes the DigCube
-- module as an argument (no require, so the bundles stay small).
local S={}
-- Off (owner, Nov 27: "remove the large ores stickign out of fields"): no
-- cluster is drawn and no rock is kept for one; the code stays.
-- Back (owner, Dec 4: "for the old gems. place them in fields as decoration
-- as they used to be"; Dec 5, of a small scattered try: "i menat the REALLY
-- LARGE sparse ones ... they are decoration not tinty guys"): the towers
-- again, one cluster in each ore biome.
S.ON=true
S.PER_BIOME=1 -- clusters tried in each ore biome
S.SCATTER={36,130} -- studs from the biome's seed the others are thrown
S.APART=30 -- studs: no two clusters closer than this
S.SEED=26112026
S.HUB_CLEAR=248 -- studs: none this close to the hub (past the square plots' corners, 196 out)
S.EDGE=40 -- studs: none this close to the field's edge
S.DIAMOND_TOUGH=.86 -- toughness (DigCube.groundTough) of plain ground that shows Diamond
S.HEIGHT={20,42} -- studs: the main crystal's length, soft .. hard
S.DIAMOND_HEIGHT={28,36}
S.CRYSTALS={2,4} -- crystals in a cluster, soft .. hard
S.DIAMOND_CRYSTALS=3
S.SINK=.28 -- share of each crystal's length set into the ground
S.SEARCH={12,24,36,48,60,72,84,96} -- studs from the biome's seed tried for the cluster
-- Per ore tier (DigCube.ORES order): len, a length multiplier; slim, how
-- much narrower than the gem's own shape it is drawn (Amber and Ruby are
-- round nuggets: a giant one would be a boulder, slimmed it stands up);
-- width, the result as a share of length (GemGeometry aspect x / y / slim),
-- for the footprint; flip, drawn point up (the Diamond's brilliant cut has
-- its flat table on top, its point below).
S.SHAPE={
 {len=.86,slim=1.45,width=.54}, -- Amber
 {len=.86,slim=1.35,width=.63}, -- Ruby
 {len=1,slim=1,width=.55}, -- Quartz
 {len=1.22,slim=1,width=.16}, -- Violet (a needle)
 {len=1,slim=1,width=.46,flip=true}, -- Diamond
}

local cache: {any}?=nil

-- One cluster's crystals, from its own random stream R and toughness f
-- (0 soft .. 1 hard). Each: dx,dz (base offset from the site, studs), len
-- (studs, whole crystal, SINK of it underground), lean (radians from
-- upright), dir (the lean's compass angle), spin (radians about its axis).
-- Also returns how far the bases reach from the site.
local function crystals(R: (number?,number?) -> number,tier: number,f: number,diamond: boolean): ({any},number)
 local shape=S.SHAPE[math.clamp(tier,1,#S.SHAPE)]
 local tall,n
 if diamond then
  tall=R(S.DIAMOND_HEIGHT[1],S.DIAMOND_HEIGHT[2]);n=S.DIAMOND_CRYSTALS
 else
  tall=(S.HEIGHT[1]+(S.HEIGHT[2]-S.HEIGHT[1])*f)*R(.9,1.1)
  n=S.CRYSTALS[1]+math.floor(f*(S.CRYSTALS[2]-S.CRYSTALS[1])+.5)
 end
 tall*=shape.len
 local spin0=R(0,math.pi*2)
 local out={{dx=0,dz=0,len=tall,lean=R(.03,.16),dir=R(0,math.pi*2),spin=spin0}}
 local reach=tall*shape.width*.5
 for k=2,n do
  local a=spin0+(k-1)/(n-1)*math.pi*2+R(-.45,.45)
  local len=tall*R(.36,.68)
  local dist=tall*shape.width*.5+len*shape.width*R(.05,.3)
  table.insert(out,{dx=math.cos(a)*dist,dz=math.sin(a)*dist,len=len,lean=R(.32,.68),dir=a+R(-.25,.25),spin=R(0,math.pi*2)})
  reach=math.max(reach,dist+len*shape.width*.5)
 end
 return out,reach
end

-- Where biome k's cluster stands: its seed if the cluster fits there,
-- else the nearest fitting point tried outward (away from the hub first).
-- Fits: clear of the hub and the field's edge, and the whole footprint
-- (radius r) inside biome k. Nil if nowhere fits.
local function place(D: any,seed: {number},k: number,r: number): (number?,number?)
 local half=D.GROUND_HALF-S.EDGE
 local function fits(x: number,z: number): boolean
  if x*x+z*z<(S.HUB_CLEAR+r)^2 then return false end
  if math.abs(x)>half-r or math.abs(z)>half-r then return false end
  if D.inLandmark and D.inLandmark(x,z,r+24) then return false end -- clear of the landmarks
  if D.inExtract and D.inExtract(x,z,r+8) then return false end -- and of the zones' teleport pads (Dec 8)
  local _,at=D.biomeAt(x,z)
  if at~=k then return false end
  for i=0,7 do
   local a=i*math.pi/4
   local _,edge=D.biomeAt(x+math.cos(a)*r,z+math.sin(a)*r)
   if edge~=k then return false end
  end
  return true
 end
 local sx,sz=seed[1],seed[2]
 if fits(sx,sz) then return sx,sz end
 local away=math.atan2(sz,sx)
 for _,d in ipairs(S.SEARCH) do
  for i=0,7 do
   -- away from the hub first, then turning both ways round to toward it
   local turn=(i%2==0 and 1 or -1)*math.floor((i+1)/2)*math.pi/4
   local x,z=sx+math.cos(away+turn)*d,sz+math.sin(away+turn)*d
   if fits(x,z) then return x,z end
  end
 end
 return nil,nil
end

-- Every cluster on the field: {x,z (world, the main crystal's base), tier
-- (DigCube.ORES index), name, biome (its index in DigCube.BIOME_SEEDS),
-- kind (the biome's name), f (0 soft .. 1 hard), r (half the side of the
-- square of rock kept under it), crystals}. Cached after the first call.
function S.sites(D: any): {any}
 if cache then return cache end
 local out={}
 if not S.ON then cache=out;return out end
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then cache=out;return out end
 for k,seed in ipairs(D.BIOME_SEEDS) do
  local kind=D.BIOMES[seed[3]]
  local f=D.BIOME_TIERS[seed[4]].tough
  local tier,diamond=kind.ore,false
  if not tier and not kind.placeholder and f>=S.DIAMOND_TOUGH then tier,diamond=#D.ORES,true end
  if tier then
   local mine={}
   for c=1,S.PER_BIOME do
    local R=D.rng(S.SEED+k*7919+c*104729)
    local list,reach=crystals(R,tier,f,diamond)
    local r=math.max(7,reach+3)
    local from=seed
    if c>1 then
     local a,d=R(0,math.pi*2),R(S.SCATTER[1],S.SCATTER[2])
     from={seed[1]+math.cos(a)*d,seed[2]+math.sin(a)*d}
    end
    local x,z=place(D,from,k,r)
    local clear=x~=nil and z~=nil
    if clear then
     for _,o in ipairs(mine) do
      if (o.x-x)^2+(o.z-z)^2<S.APART^2 then clear=false;break end
     end
    end
    if clear then
     local site={x=x,z=z,tier=tier,name=D.ORES[tier].name,biome=k,kind=kind.name,f=f,r=r,crystals=list}
     table.insert(mine,site);table.insert(out,site)
    end
   end
  end
 end
 cache=out
 return out
end

-- The never-dug square under each cluster, in world x,z: {x0,z0,x1,z1}.
function S.rects(D: any): {{number}}
 local out={}
 for _,s in ipairs(S.sites(D)) do
  table.insert(out,{s.x-s.r,s.z-s.r,s.x+s.r,s.z+s.r})
 end
 return out
end

-- A crystal's frame: its middle, its long axis up the lean, turned by spin
-- about that axis. `ground` is the ground's height (DigCube.GROUND).
function S.frame(site: any,c: any,ground: number): CFrame
 local dir=Vector3.new(math.cos(c.dir),0,math.sin(c.dir))
 local axis=(Vector3.yAxis*math.cos(c.lean)+dir*math.sin(c.lean)).Unit
 local side=dir:Cross(axis)
 if side.Magnitude<1e-4 then side=Vector3.xAxis end
 side=CFrame.fromAxisAngle(axis,c.spin):VectorToWorldSpace(side.Unit)
 local base=Vector3.new(site.x+c.dx,ground,site.z+c.dz)
 local center=base+axis*(c.len*(.5-S.SINK))
 return CFrame.fromMatrix(center,side,axis)
end

return S
