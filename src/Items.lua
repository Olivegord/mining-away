-- The item loop's first build (docs/ITEM_LOOP.md section 9; owner, Nov 29:
-- "there are 'objects' that drop. these enter your toolbar and are one
-- offs ... if you find a geode, you pull the SOURCE of the item ... one of
-- these shells could be research shell, which you give one of these items,
-- and then every say minute it drops you the item").
--
-- One item, one source, one shell, end to end:
--   * Breaking rock now and then knocks loose a Sticky Bomb (Server
--     scene.itemRoll in digBreak). It pops out of the rock; walk over it to
--     pick it up, and it goes into the toolbar (key 3).
--   * Throw it (CrewView: 3, then click): it sticks where it lands, ticks,
--     swells and blows out a small crater (Server scene.itemBoom), its rock
--     paying like any break and rolling for more bombs. It is never a dud:
--     with nothing open in reach the nearest rock breaks, and the bang
--     always throws real chunks and pushes loose rubble (ItemView).
--   * Every geode you pull also gives a Sticky Formula, the bomb's source
--     (Server scene.geodeOre).
--   * A research drone (Helpers 'Research') holds one formula and drops you a
--     bomb every RESEARCH seconds. You get one free research shell; more are
--     bought (Shops.GEAR 'research'). A shell works only with a formula in it.
--
-- The research station (owner, Dec 8: "the research shell is just one thing
-- you unlock later. the main use of research is after you find your first
-- thing that cna be used for research, you unlock the research station in
-- the hub. this has slots in a ui you open and you can drag in the researhc
-- thing. on like a 5 min timer it generates that thing for you and then you
-- cna take it"): I.lab below. Research shells are a later shell.
--
-- Pure and shared: the profile's `items` (optional; older saves have none
-- until their first find), the rolls and the limits.
local I={}
I.ORDER={'Sticky','Quake','Tesla','Gravity','Ramiel','Orbital'}
-- Each item breaks ground in its own shape (docs/ITEM_LOOP.md 4.2; owner,
-- Nov 30: "add more items, and with them the research tools that generate
-- them ... add the orabital laser and ramiels laser as functionally
-- different items, and alos others ... they shouild have a chance to be
-- found naturally and in geodes"):
--   crater  Sticky Bomb   sticks and blows a bowl (the first, Nov 29)
--   ring    Quake Stake   thumps three times, then a wave runs out along
--                         the ground and lifts off the top layer, wide
--   chain   Tesla Coil    winds up, then lightning hops rock to rock
--   well    Gravity Well  a little black hole: pulls the rubble round it in
--                         and eats a deep bowl from the edge inward, pops
--   line    Ramiel Laser  rises off your hand as a blue glass diamond, opens,
--                         charges and cuts a long straight trench where you aim
--   column  Orbital Laser a beacon you throw; a red sight from the sky, then
--                         the beam drills a shaft to the bottom of the dig
-- Every item has a source (its research tool) that a research drone copies
-- into the item. Rarer items: fewer from rock, a larger share from geodes,
-- a slower copy and a smaller stack. Timings (seconds) are shared by the
-- server's breaks and the client's drawing, so they land together.
--   stack     most you can carry
--   research  seconds a research drone takes to copy one
--   lab       seconds the research station takes to make one (I.lab)
--   rock      weight among items when a break knocks one loose
--   geode     weight among sources (and bonus items) a geode gives
--   fuse      landing -> the moment it goes off
I.ITEMS={
 Sticky={name='Sticky Bomb',short='Sticky',source='Sticky Formula',color={120,220,90},shape='crater',
  stack=5,research=30,lab=300,rock=60,geode=30,
  radius=7.5, -- studs round where it sticks: the crater's reach
  depth=2,    -- layers it can blow through at its middle (one at its edge)
  fuse=1.6,   -- seconds from sticking to the bang
  vial={.85,1,.85}, -- its formula's vial (studs, w h d): a research twin opens to hold it
  -- Never a dud (owner, Nov 29: "they should always explode something, or
  -- at least launch parts somewhat with force ... even if sticky bomb does
  -- not break something it should still look cool and do some damage").
  -- Nothing open in its reach: the nearest `least` cells within `reach`
  -- studs break instead (Server scene.itemBoom).
  least=3,reach=12,
  -- The bang as drawn (ItemView V:burst): flash and goo colours, chunks of
  -- ground thrown with real physics, goo splats, and how hard loose parts
  -- round it are pushed (studs/s). A later item gives its own.
  blast={flash={236,255,214},goo={120,220,90},chunks=16,splats=9,push=48,smoke=9,sparks=46}},
 -- Three pumps, quicker each time, then the slam: a ring of dust runs out
 -- at `speed` studs/s and every top cell it passes jumps and breaks.
 Quake={name='Quake Stake',short='Quake',source='Quake Blueprint',color={255,140,56},shape='ring',
  stack=4,research=45,lab=360,rock=18,geode=22,
  radius=20,depth=1,fuse=1.25,speed=26,least=4,reach=16,vial={.7,1.15,.7},
  blast={flash={255,236,200},goo={255,160,80},chunks=22,splats=0,push=40,smoke=14,sparks=30}},
 -- Winds up `fuse`, then jumps `hops` times, `gap` apart, each to rock
 -- open to the air up to `hop` studs on; each strike breaks what is within
 -- `splash` studs of it (cells are about 10 studs across). Never the same rock twice.
 Tesla={name='Tesla Coil',short='Tesla',source='Coil Schematic',color={96,220,255},shape='chain',
  stack=4,research=45,lab=360,rock=12,geode=20,
  radius=18,fuse=.95,hops=10,hop=18,gap=.13,splash=7,least=1,reach=18,vial={.8,.95,.8},
  blast={flash={230,250,255},goo={120,230,255},chunks=8,splats=0,push=30,smoke=4,sparks=60}},
 -- Opens `fuse` after landing and pulls for `pull`: rubble and loose
 -- drops round it spiral in, and the ground goes from the edge to the
 -- middle, `depth` layers at the heart. Then it pops.
 Gravity={name='Gravity Well',short='Gravity',source='Singularity Seed',color={214,96,255},shape='well',
  stack=3,research=60,lab=480,rock=6,geode=14,
  radius=10,depth=3,fuse=.45,pull=2.2,draw=30,least=4,reach=14,vial={.95,.95,.95},
  blast={flash={250,225,255},goo={200,110,255},chunks=18,splats=0,push=58,smoke=8,sparks=50}},
 -- Not thrown: it lifts off your hand to hover `lift` studs over you,
 -- opens and charges for `fuse`, then fires toward where you aimed: the
 -- beam runs out at `speed` studs/s to `length`, cutting a trench `width`
 -- studs either side of it, `depth` layers down its middle, for `beam`.
 Ramiel={name='Ramiel Laser',short='Ramiel',source='Ramiel Core',color={70,140,255},beamColor={255,35,72},shape='line',use='aim',
  stack=2,research=90,lab=600,rock=2.5,geode=8,
  radius=5,width=5,length=64,depth=2,lift=7,rise=.55,fuse=2.3,beam=1.4,speed=62,least=4,reach=20,vial={.9,1.2,.9},
  blast={flash={255,220,235},goo={255,60,100},chunks=10,splats=0,push=36,smoke=6,sparks=40}},
 -- A beacon you throw. It lands and calls: a thin red sight down from the
 -- sky and a ring closing on it for `fuse`, then the beam for `burn`,
 -- drilling `depth` layers (the whole dig) `radius` studs across.
 Orbital={name='Orbital Laser',short='Orbital',source='Orbital Key Codes',color={255,96,72},shape='column',
  stack=2,research=120,lab=720,rock=1.5,geode=6,
  radius=7,depth=4,fuse=2.1,burn=1.9,least=6,reach=14,vial={.6,1.3,.6},
  blast={flash={255,240,250},goo={255,84,217},chunks=24,splats=0,push=52,smoke=12,sparks=60}},
}
I.STACK=5          -- (the largest stack; each item has its own)
I.RESEARCH=30      -- (the quickest copy; each item has its own)
I.THROW=46         -- studs: how far one can be thrown (CrewView aims within it)
I.PICKUP=6         -- studs: walk this close to a dropped item to take it
I.LOOSE_LIFE=40    -- seconds before a dropped item flies to you on its own
-- Drop chances per break: your own pickaxe finds them more often than the
-- crew does. A dry streak guarantees one (DRY breaks of your own).
-- (Owner, Dec 8: "make finding single use items in the world rarer": the
-- research station makes them now. Were .07, .015 and 18; a geode's bonus
-- item .5.)
I.CHANCE_PICK=.035
I.CHANCE_CREW=.006
I.DRY=45
I.FIRST=4          -- the very first one comes by your fourth pickaxe break
-- A geode's luck (its pull's stars) flattens the odds toward the rare
-- sources: each weight is raised to 1/(1+GEODE_LUCK*stars).
I.GEODE_LUCK=.35
-- Items that spill out of a geode beside its source: one at BONUS (+
-- BONUS_STAR a star), a second at SECOND with three stars or more.
I.BONUS=.3;I.BONUS_STAR=.08;I.SECOND=.25

function I.stack(kind)
 local item=I.ITEMS[kind]
 return item and (item.stack or I.STACK) or 0
end
function I.researchTime(kind)
 local item=kind and I.ITEMS[kind]
 return item and item.research or I.RESEARCH
end
-- When it goes off and when it is done, from when it lands (seconds).
function I.span(kind)
 local item=I.ITEMS[kind]
 if not item then return 0 end
 if item.shape=='line' then return item.fuse+item.beam
 elseif item.shape=='column' then return item.fuse+item.burn
 elseif item.shape=='well' then return item.fuse+item.pull
 elseif item.shape=='chain' then return item.fuse+item.hops*item.gap
 elseif item.shape=='ring' then return item.fuse+item.radius/item.speed end
 return item.fuse
end
-- A weighted pick among `kinds` by `field` ('rock' or 'geode'), each
-- weight raised to `power` (1 unless a geode's luck flattens it). u in [0,1).
function I.pick(kinds,field,u,power)
 local total=0
 for _,k in ipairs(kinds) do total+=(I.ITEMS[k][field] or 0)^(power or 1) end
 if total<=0 then return kinds[1] end
 local x=math.clamp(u,0,.999999)*total
 for _,k in ipairs(kinds) do
  x-=(I.ITEMS[k][field] or 0)^(power or 1)
  if x<0 then return k end
 end
 return kinds[#kinds]
end
-- The source a geode pulled with `stars` gives.
function I.geodeSource(u,stars)
 return I.pick(I.ORDER,'geode',u,1/(1+I.GEODE_LUCK*math.max(0,stars or 0)))
end
-- How many items spill out of it beside the source.
function I.geodeBonus(u1,u2,stars)
 stars=math.max(0,stars or 0)
 local n=0
 if u1<I.BONUS+I.BONUS_STAR*stars then n+=1 end
 if stars>=3 and u2<I.SECOND then n+=1 end
 return n
end

local function integer(n,max)
 return type(n)=='number' and n==n and n>=0 and n%1==0 and n<=(max or 1e9)
end
function I.fresh()
 local s={counts={},sources={},found=0,dry=0}
 for _,k in ipairs(I.ORDER) do s.counts[k]=0;s.sources[k]=0 end
 return s
end
function I.validate(s)
 if s==nil then return true end
 if type(s)~='table' or type(s.counts)~='table' or type(s.sources)~='table' then return false,'Invalid item toolbar' end
 for k,v in pairs(s.counts) do if not I.ITEMS[k] or not integer(v,I.stack(k)) then return false,'Invalid item count' end end
 for k,v in pairs(s.sources) do if not I.ITEMS[k] or not integer(v,1e6) then return false,'Invalid item source' end end
 if not integer(s.found) or not integer(s.dry,1e6) then return false,'Invalid item progress' end
 -- (Old saves from the bay's first day: research slots by index. Read once
 -- into bodies, I.bodies.)
 if s.gadgets~=nil and type(s.gadgets)~='table' then return false,'Invalid gadgets' end
 local used={}
 if s.bodies~=nil then
  if type(s.bodies)~='table' or #s.bodies>I.MAX_BODIES then return false,'Invalid drone bodies' end
  for i,body in pairs(s.bodies) do
   if type(i)~='number' or i<1 or i>#s.bodies or i%1~=0 or type(body)~='table' then return false,'Invalid drone body' end
   if body.shell~=nil and not I.HELPER_SHELL[body.shell] then return false,'Invalid shell' end
   if body.core~=nil and (type(body.core)~='number' or body.core%1~=0 or body.core<1 or body.core>#I.CORES) then return false,'Invalid drone core' end
   if body.crew~=nil and (type(body.crew)~='string' or #body.crew>120) then return false,'Invalid drone body link' end
   if body.gadget~=nil then
    if not I.ITEMS[body.gadget] or I.job(body.shell)~='Research' then return false,'Invalid gadget' end
    used[body.gadget]=(used[body.gadget] or 0)+1
   end
  end
 end
 if s.lab~=nil then
  local lab=s.lab
  if type(lab)~='table' then return false,'Invalid research station' end
  if lab.slots~=nil then
   if type(lab.slots)~='table' or #lab.slots>I.LAB_MAX then return false,'Invalid research chambers' end
   for i,slot in pairs(lab.slots) do
    if type(i)~='number' or i<1 or i>#lab.slots or i%1~=0 or type(slot)~='table' then return false,'Invalid research chamber' end
    if slot.k~=nil then
     if not I.ITEMS[slot.k] then return false,'Invalid research chamber' end
     used[slot.k]=(used[slot.k] or 0)+1
    end
    if slot.t~=nil and (type(slot.t)~='number' or slot.t~=slot.t) then return false,'Invalid research timer' end
   end
  end
  if lab.out~=nil then
   if type(lab.out)~='table' or #lab.out>I.RACK_MAX then return false,'Invalid research rack' end
   for i,k in pairs(lab.out) do
    if type(i)~='number' or i<1 or i>#lab.out or i%1~=0 or not I.ITEMS[k] then return false,'Invalid research rack item' end
   end
  end
 end
 for kind,n in pairs(used) do if n>(tonumber(s.sources[kind]) or 0) then return false,'Gadget without a formula' end end
 if s.extra~=nil then
  if type(s.extra)~='table' then return false,'Invalid spare shells' end
  for k,n in pairs(s.extra) do if not I.SHELLS[k] or not integer(n,100) then return false,'Invalid spare shell' end end
 end
 if s.bare~=nil then
  if type(s.bare)~='table' then return false,'Invalid bare drones' end
  for k,v in pairs(s.bare) do if type(k)~='string' or #k>120 or v~=true then return false,'Invalid bare drone' end end
 end
 if s.mining~=nil and not integer(s.mining,1000) then return false,'Invalid mining shells' end
 if s.v2~=nil and s.v2~=true then return false,'Invalid drone bay version' end
 if s.kit~=nil and not integer(s.kit,10) then return false,'Invalid test kit' end
 if s.seen~=nil then
  if type(s.seen)~='table' then return false,'Invalid items seen' end
  for k,v in pairs(s.seen) do if not I.ITEMS[k] or v~=true then return false,'Invalid item seen' end end
 end
 return true
end
-- The profile's item state, made on first use.
function I.state(profile)
 if type(profile.items)~='table' then profile.items=I.fresh() end
 local s=profile.items
 for _,k in ipairs(I.ORDER) do s.counts[k]=s.counts[k] or 0;s.sources[k]=s.sources[k] or 0 end
 return s
end
function I.count(profile,kind)
 local s=profile and profile.items
 return type(s)=='table' and type(s.counts)=='table' and tonumber(s.counts[kind]) or 0
end
function I.sources(profile,kind)
 local s=profile and profile.items
 return type(s)=='table' and type(s.sources)=='table' and tonumber(s.sources[kind]) or 0
end
-- Formulas you hold of any kind (what research shells can work with).
function I.totalSources(profile)
 local n=0
 for _,k in ipairs(I.ORDER) do n+=I.sources(profile,k) end
 return n
end
-- Room in the toolbar for one more, counting ones already on their way
-- (`coming`: dropped and not yet picked up, or in a drone's grip).
function I.room(profile,kind,coming)
 return I.ITEMS[kind]~=nil and I.count(profile,kind)+(coming or 0)<I.stack(kind)
end
-- Whether its slot is on the toolbar: one held, its source held, or one
-- ever found.
function I.known(profile,kind)
 local s=profile and profile.items
 if type(s)~='table' then return false end
 return I.count(profile,kind)>0 or I.sources(profile,kind)>0 or (type(s.seen)=='table' and s.seen[kind]==true)
  or (kind=='Sticky' and (tonumber(s.found) or 0)>0)
end
-- One break: whether it knocks an item loose, and which. `mine` is your
-- own pickaxe. Only your own breaks count toward the dry streak (the
-- crew's are many). `coming(kind)`: how many of that kind are on their way.
-- `u2` picks the kind by the items' rock weights; the very first is a
-- Sticky Bomb.
function I.roll(profile,mine,u,coming,u2)
 local s=I.state(profile)
 local function waiting(k) return type(coming)=='function' and coming(k) or type(coming)=='number' and k==I.ORDER[1] and coming or 0 end
 local open={}
 for _,k in ipairs(I.ORDER) do if I.room(profile,k,waiting(k)) then table.insert(open,k) end end
 if #open==0 then return nil end
 if mine then s.dry+=1 end
 local hit
 if s.found==0 then hit=mine and s.dry>=I.FIRST
 else hit=u<(mine and I.CHANCE_PICK or I.CHANCE_CREW) or (mine and s.dry>=I.DRY) end
 if not hit then return nil end
 s.dry=0
 if s.found==0 and table.find(open,'Sticky') then return 'Sticky' end
 return I.pick(open,'rock',u2 or u)
end
function I.add(profile,kind)
 if not I.room(profile,kind) then return false end
 local s=I.state(profile)
 s.counts[kind]+=1;s.found+=1
 s.seen=type(s.seen)=='table' and s.seen or {}
 s.seen[kind]=true
 return true
end
function I.take(profile,kind)
 if I.count(profile,kind)<1 then return false end
 local s=I.state(profile)
 s.counts[kind]-=1
 return true
end
function I.grantSource(profile,kind)
 if not I.ITEMS[kind] then return false end
 local s=I.state(profile)
 s.sources[kind]+=1
 return true
end
-- Bodies and shells (the drone bay, DroneBayView; owner, Nov 29: "there
-- are no drone types. all drones are just one body. but you buy them shells
-- ... make sure you can drag off shells"). Every helper drone is a body in
-- `items.bodies` ({shell, gadget}); its shell sets its job (Helpers kinds),
-- a body with none is bare and only follows you. Shells you own come from
-- the Gear Shop (I.gearShells) plus spares (`items.extra`); the ones on no
-- body lie in the backpack. Buying one brings a body wearing it. A research
-- shell's body holds one formula, its gadget. The crew's miners wear mining
-- shells: one dragged off leaves that miner bare (`items.bare`, its fleet
-- id) and parked; a mining shell only fits a miner's body, the others only
-- a helper's.
I.MAX_BODIES=32 -- (16 until Dec 4: a bare miner is a body now too)
-- Cores and merging (owner, Dec 6: "you unlock the merge machine after you
-- get like 4 drones. and it lets you merge drone cores into a different
-- colored core. so the first core is obviously white. then you get yellow,
-- red cores by merging ... the current shells only need 1 core. and then
-- later ones need 2, 4 etc"). Every body has a core (`body.core`, an index
-- into I.CORES; none saved is white). Two drones of one colour merge into
-- one of the next (I.merge), worth both: white 1, yellow 2, red 4. A shell
-- needs so many cores (I.SHELL[kind].cores) and fits only a body whose core
-- is worth that many. The merge machine opens at I.MERGE_AT cores.
I.CORES={{name='White',worth=1,color={255,255,255}},{name='Yellow',worth=2,color={255,208,56}},{name='Red',worth=4,color={255,86,72}}}
I.MERGE_AT=4
-- Every shell: its job (the helper it makes: Helpers kinds), how hard it
-- works at it (power: times the plain shell's pace), the cores it needs,
-- its Gear entry (how many you own) and its model (DroneMeshes).
-- (Dec 6: "add all the shells from blender into the shop": Cradle, Visor,
-- Split and Shard, the Dec 4 geometric drones, are stronger shells for the
-- jobs there already are.)
I.SHELL={
 Vacuum={job='Vacuum',power=1,cores=1,gear='vacbot',model='Vacuum'},
 Seller={job='Seller',power=1,cores=1,gear='seller',model='Puller'},
 -- (Owner, Dec 6: "replace the charger with the current 2x puller": the
 -- charger wears the Cradle; its old Plated shell is the Roller's.)
 Charger={job='Charger',power=1,cores=1,gear='charger',model='Cradle'},
 Research={job='Research',power=1,cores=1,gear='research',model='Twin'},
 Mining={job='Mining',power=1,cores=1,gear='mshell',model='Laser'},
 Cradle={job='Seller',power=2,cores=2,gear='cradle',model='Cradle',variant=true},
 Visor={job='Vacuum',power=2,cores=2,gear='visor',model='Visor',variant=true},
 Split={job='Research',power=2,cores=2,gear='split',model='Split',variant=true},
 Shard={job='Vacuum',power=4,cores=4,gear='shard',model='Shard',variant=true},
 -- (Owner, Dec 6: "use the current charger shell and make it a 2 core one.
 -- this will replace the hoverboard. this drone will be a very large drone
 -- that rolls on the ground and the player sits on top": no helper; a body
 -- wearing it gives you your Roller, Shops.RollerMount.)
 Roller={job='Roller',power=1,cores=2,gear='roller',model='Plated'},
}
I.HELPER_ORDER={'Vacuum','Seller','Charger','Research','Cradle','Visor','Split','Shard','Roller'}
I.HELPER_SHELL={Vacuum=true,Seller=true,Charger=true,Research=true,Cradle=true,Visor=true,Split=true,Shard=true,Roller=true}
I.SHELLS={Vacuum={color={124,214,96}},Seller={color={255,196,64}},Charger={color={90,200,255}},Research={color={120,220,90}},Mining={color={174,170,165}},
 Cradle={color={255,170,60}},Visor={color={96,226,140}},Split={color={150,236,120}},Shard={color={60,220,170}},Roller={color={236,236,232}}}
-- A shell's job ('Bare' for none).
function I.job(shell)
 local def=shell and I.SHELL[shell]
 return def and def.job or 'Bare'
end
function I.coreLevel(body)
 local c=body and tonumber(body.core) or 1
 return I.CORES[c] and c or 1
end
function I.worth(body) return I.CORES[I.coreLevel(body)].worth end
-- The core a shell needs: the first worth its cores.
function I.shellCore(kind)
 local need=I.SHELL[kind] and I.SHELL[kind].cores or 1
 for level,core in ipairs(I.CORES) do if core.worth>=need then return level end end
 return #I.CORES
end
-- Whether shell `kind` fits body `body` (its core is worth enough).
function I.shellFits(kind,body)
 local def=I.SHELL[kind]
 return def~=nil and I.worth(body)>=def.cores
end
-- Shells bought, per kind: `level(id)` is the Gear Shop level of an entry.
-- `noFree`: a new start (owner, Dec 3: "each next shell in the shell shop
-- is bought with money") gets no free Vacuum, Seller or Research shell; it
-- buys every shell, one at a time (Shops.stockLocked).
function I.gearShells(level,noFree)
 local free=noFree and 0 or 1
 return {Vacuum=free+level('vacbot'),Seller=free+level('seller'),Charger=level('charger'),Research=free+level('research'),
  Cradle=level('cradle'),Visor=level('visor'),Split=level('split'),Shard=level('shard'),Roller=level('roller')}
end
-- Every helper shell owned (bought and spare).
function I.ownedShells(profile,gear)
 local s=I.state(profile)
 local out={}
 for _,k in ipairs(I.HELPER_ORDER) do out[k]=(gear[k] or 0)+(type(s.extra)=='table' and s.extra[k] or 0) end
 return out
end
-- The bodies. (Owner, Dec 4 night: "buying a shell just gives it to you. you
-- should first have to buy DRONES THEMSELVES and then they are just balls
-- that follow you. you can then give them shells".) Until then a body was
-- made for every shell bought, wearing it. Now (s.v2):
--  * a drone is bought on its own (I.addBall): a body with no shell, a ball
--    that follows you;
--  * a shell bought lies in the backpack until you put it on a body at the
--    drone bay: a helper shell owned is its Gear level, a Mining Shell is
--    counted in s.mining;
--  * a Mining Shell on a body makes it a miner: the body goes and a miner of
--    your permanent fleet flies (I.move answers 'miner': the server deploys a
--    starter miner still waiting, else adds one). Taking a miner's shell off
--    parks that miner (s.bare) and leaves a body linked to it (body.crew), a
--    ball like any other: it can wear a helper shell meanwhile, and a Mining
--    Shell on it brings the same miner back.
-- A save from before is laid out once as it was (one body per shell bought,
-- each wearing one; a bare miner becomes a linked body, its shell in the
-- backpack) and is v2 from then on.
function I.bodies(profile,gear)
 local s=I.state(profile)
 if s.v2 and type(s.bodies)=='table' then return s.bodies end
 I.legacyBodies(profile,gear)
 s.v2=true
 s.mining=tonumber(s.mining) or 0
 if type(s.bare)=='table' then
  for id in pairs(s.bare) do
   if #s.bodies<I.MAX_BODIES then table.insert(s.bodies,{crew=id});s.mining+=1 else s.bare[id]=nil end
  end
 end
 return s.bodies
end
-- One more bare body (a drone bought). False when there is no room.
function I.addBall(profile)
 local s=I.state(profile)
 if not s.v2 or type(s.bodies)~='table' or #s.bodies>=I.MAX_BODIES then return false end
 table.insert(s.bodies,{})
 return true
end
function I.legacyBodies(profile,gear)
 local s=I.state(profile)
 local want=0
 for _,k in ipairs(I.HELPER_ORDER) do want+=gear[k] or 0 end
 want=math.min(want,I.MAX_BODIES)
 if type(s.bodies)~='table' then
  s.bodies={}
  local research=0
  for _,k in ipairs(I.HELPER_ORDER) do
   for _=1,(gear[k] or 0) do
    if #s.bodies>=want then break end
    local body={shell=k}
    if k=='Research' then
     research+=1
     local old=type(s.gadgets)=='table' and s.gadgets['Research:'..research]
     if old and I.ITEMS[old] then body.gadget=old end
    end
    table.insert(s.bodies,body)
   end
  end
  -- (Without the old slots, formulas go into research bodies in order.)
  if type(s.gadgets)~='table' then
   for _,kind in ipairs(I.ORDER) do
    local n=I.sources(profile,kind)
    for _,body in ipairs(s.bodies) do if n>0 and body.shell=='Research' and not body.gadget then body.gadget=kind;n-=1 end end
   end
  end
  s.gadgets=nil
 end
 while #s.bodies<want do
  -- (It wears what was just bought: the kind most bought over worn; else
  -- any shell in the backpack.)
  local loose=I.looseShells(profile,gear)
  local worn={}
  for _,body in ipairs(s.bodies) do if body.shell then worn[body.shell]=(worn[body.shell] or 0)+1 end end
  local kind,best=nil,0
  for _,k in ipairs(I.HELPER_ORDER) do
   local over=(gear[k] or 0)-(worn[k] or 0)
   if (loose[k] or 0)>0 and over>best then kind,best=k,over end
  end
  if not kind then for _,k in ipairs(I.HELPER_ORDER) do if (loose[k] or 0)>0 then kind=k;break end end end
  table.insert(s.bodies,{shell=kind})
 end
 -- (Fewer bought than bodies: the bare ones go first, then the last.)
 while #s.bodies>want do
  local cut=#s.bodies
  for i=#s.bodies,1,-1 do if s.bodies[i].shell==nil then cut=i;break end end
  table.remove(s.bodies,cut)
 end
 return s.bodies
end
-- Shells in the backpack: helper shells owned and on no body, and the Mining
-- Shells bought or taken off and not on a miner (s.mining).
function I.looseShells(profile,gear,fleet)
 local s=I.state(profile)
 local owned=I.ownedShells(profile,gear)
 local worn={}
 for _,body in ipairs(type(s.bodies)=='table' and s.bodies or {}) do if body.shell then worn[body.shell]=(worn[body.shell] or 0)+1 end end
 local out={}
 for _,k in ipairs(I.HELPER_ORDER) do out[k]=math.max(0,owned[k]-(worn[k] or 0)) end
 out.Mining=tonumber(s.mining) or 0
 return out
end
function I.bodyIndex(ref)
 local i=type(ref)=='string' and tonumber(string.match(ref,'^B(%d+)$'))
 return i
end
function I.crewId(ref)
 return type(ref)=='string' and string.match(ref,'^C(.+)$') or nil
end
-- The formula in helper body `index`, if it wears a research shell.
function I.gadgetOf(profile,index,gear)
 local body=I.bodies(profile,gear)[index]
 return body and I.job(body.shell)=='Research' and body.gadget or nil
end
-- Formulas of `kind` in the backpack (held, in no body and in no chamber
-- of the research station).
function I.free(profile,kind,gear)
 local n=I.sources(profile,kind)
 for _,body in ipairs(I.bodies(profile,gear)) do if body.gadget==kind then n-=1 end end
 local lab=type(profile.items)=='table' and profile.items.lab
 if type(lab)=='table' and type(lab.slots)=='table' then
  for _,slot in ipairs(lab.slots) do if type(slot)=='table' and slot.k==kind then n-=1 end end
 end
 return math.max(0,n)
end
-- The bay's drag. what: 'gadget' or 'shell'; from/to: 'B<i>' (a helper
-- body), 'C<fleet id>' (a miner) or nil (the backpack); kind: what comes
-- from the backpack. `fleet`: {[id]=true} of the miners you own. True if
-- it moved.
function I.move(profile,what,from,to,kind,gear,fleet)
 local s=I.state(profile)
 local bodies=I.bodies(profile,gear)
 local function body(ref) local i=I.bodyIndex(ref);return i and bodies[i] or nil end
 local function miner(ref) local id=I.crewId(ref);return id and fleet[id] and id or nil end
 if from==nil and to==nil then return false end
 if from~=nil and from==to then return false end
 if what=='gadget' then
  local a,b=from and body(from),to and body(to)
  if (from and not a) or (to and not b) then return false end
  if b and I.job(b.shell)~='Research' then return false end
  if a and b then
   if not a.gadget then return false end
   if I.job(a.shell)~='Research' then return false end
   a.gadget,b.gadget=b.gadget,a.gadget
   return true
  end
  if a then if not a.gadget then return false end;a.gadget=nil;return true end
  if not I.ITEMS[kind] or I.free(profile,kind,gear)<1 then return false end
  b.gadget=kind
  return true
 elseif what=='shell' then
  s.bare=type(s.bare)=='table' and s.bare or {}
  local fromBody,toBody=from and body(from),to and body(to)
  local fromMiner,toMiner=from and miner(from),to and miner(to)
  -- (A parked miner is its linked body, not a place of its own.)
  if fromMiner and s.bare[fromMiner] then fromMiner=nil end
  if toMiner and s.bare[toMiner] then toMiner=nil end
  if from and not (fromBody or fromMiner) then return false end
  if to and not (toBody or toMiner) then return false end
  -- Off into the backpack.
  if to==nil then
   if fromBody then if not fromBody.shell then return false end;fromBody.shell=nil;fromBody.gadget=nil;return true end
   -- A miner's: the miner is parked and a ball linked to it is left.
   if #bodies>=I.MAX_BODIES then return false end
   s.bare[fromMiner]=true;table.insert(bodies,{crew=fromMiner});s.mining=(tonumber(s.mining) or 0)+1
   return true
  end
  -- Between two bodies: they swap. (A miner's shell moves by taking it off.)
  if from~=nil then
   if fromBody and toBody then
    if not fromBody.shell then return false end
    -- (Each shell must fit the core it lands on.)
    if not I.shellFits(fromBody.shell,toBody) or (toBody.shell and not I.shellFits(toBody.shell,fromBody)) then return false end
    fromBody.shell,toBody.shell=toBody.shell,fromBody.shell
    -- (A formula goes with its research shell.)
    fromBody.gadget,toBody.gadget=toBody.gadget,fromBody.gadget
    if I.job(fromBody.shell)~='Research' then fromBody.gadget=nil end
    if I.job(toBody.shell)~='Research' then toBody.gadget=nil end
    return true
   end
   return false
  end
  -- From the backpack, onto a body.
  if not toBody then return false end
  local loose=I.looseShells(profile,gear,fleet)
  if (loose[kind] or 0)<1 then return false end
  if not I.shellFits(kind,toBody) then return false end
  if kind=='Mining' then
   -- (A miner is a white core: a merged drone would lose its colour.)
   if I.coreLevel(toBody)>1 then return false end
   -- The body becomes a miner: its own again if it is a parked miner's
   -- ball, else a new one (the caller's to add: 'miner').
   s.mining=math.max(0,(tonumber(s.mining) or 0)-1)
   local index=I.bodyIndex(to)
   local crew=toBody.crew
   table.remove(bodies,index)
   if crew and s.bare[crew] and (not fleet or fleet[crew]) then s.bare[crew]=nil;return true end
   return true,'miner'
  end
  if not I.HELPER_SHELL[kind] then return false end
  toBody.shell=kind
  if I.job(kind)~='Research' then toBody.gadget=nil end
  return true
 end
 return false
end
-- The merge machine. Bodies with a core of `level` that can merge: not a
-- parked miner's ball (that drone is one of your permanent miners).
function I.mergeable(profile,level,gear)
 local out={}
 for i,body in ipairs(I.bodies(profile,gear)) do
  if not body.crew and I.coreLevel(body)==level then table.insert(out,i) end
 end
 return out
end
-- Two drones of core `level` become one of the next: bare ones first, then
-- the last. What they wore lies in the backpack (shells and formulas are
-- counted by what you own, so nothing is lost). True and the new body's
-- index if it merged.
function I.merge(profile,level,gear)
 if type(level)~='number' or not I.CORES[level] or not I.CORES[level+1] then return false end
 local bodies=I.bodies(profile,gear)
 local list=I.mergeable(profile,level,gear)
 if #list<2 then return false end
 table.sort(list,function(a,b)
  local ba,bb=bodies[a].shell==nil,bodies[b].shell==nil
  if ba~=bb then return ba end
  return a>b
 end)
 local a,b=math.min(list[1],list[2]),math.max(list[1],list[2])
 table.remove(bodies,b)
 bodies[a]={core=level+1}
 return true,a
end
-- The research station (owner, Dec 8; ShopStands.researchStation, the
-- ResearchView screen). It opens in the hub with your first formula
-- (I.labOpen). Its chambers each hold one formula, dragged in from the
-- backpack; a chamber with a formula makes one of its item every
-- ITEMS[kind].lab seconds (five minutes for a Sticky Bomb) and puts it on
-- the rack, which holds so many. A full rack stops the chambers, each
-- holding at done until there is room. Take them off the rack into the
-- toolbar (room allowing). Two upgrades in the shops (Shops 'chamber' and
-- 'rack'): more chambers and a bigger rack. Times are the server's clock
-- (workspace:GetServerTimeNow, seconds since 1970), so the station keeps
-- working while you are away.
--   items.lab = {slots={{k=kind,t=start}|{} ...}, out={kind ...}}
I.LAB_CHAMBERS=1 -- chambers to start (Shops 'chamber': up to LAB_MAX)
I.LAB_RACK=2     -- rack to start (Shops 'rack': up to RACK_MAX)
I.LAB_MAX=5
I.RACK_MAX=12
function I.labTime(kind)
 local item=kind and I.ITEMS[kind]
 return item and item.lab or 300
end
-- Open once any formula has been found (formulas are never spent).
function I.labOpen(profile)
 return type(profile)=='table' and I.totalSources(profile)>0
end
-- The station's state, laid out for `chambers` (made on first use).
function I.lab(profile,chambers)
 local s=I.state(profile)
 local lab=type(s.lab)=='table' and s.lab or {}
 s.lab=lab
 lab.slots=type(lab.slots)=='table' and lab.slots or {}
 lab.out=type(lab.out)=='table' and lab.out or {}
 chambers=math.clamp(math.floor(tonumber(chambers) or I.LAB_CHAMBERS),1,I.LAB_MAX)
 while #lab.slots<chambers do table.insert(lab.slots,{}) end
 return lab
end
-- How far chamber `slot` is (0..1) at `now`, and seconds left.
function I.labProgress(slot,now)
 if type(slot)~='table' or not slot.k or not I.ITEMS[slot.k] then return 0,0 end
 local need=I.labTime(slot.k)
 local t=tonumber(slot.t) or now
 local done=math.clamp((now-t)/need,0,1)
 return done,math.max(0,need-(now-t))
end
-- Runs the station up to `now`: each chamber makes its item whenever its
-- time is up, the soonest first, while the rack has room. Returns the
-- kinds made (in order).
function I.labTick(profile,now,chambers,rack)
 local lab=I.lab(profile,chambers)
 rack=math.clamp(math.floor(tonumber(rack) or I.LAB_RACK),1,I.RACK_MAX)
 local made={}
 for _,slot in ipairs(lab.slots) do
  if slot.k and I.ITEMS[slot.k] then
   slot.t=math.min(tonumber(slot.t) or now,now)
  else slot.k=nil;slot.t=nil end
 end
 while #lab.out<rack do
  local best,bestAt
  for _,slot in ipairs(lab.slots) do
   if slot.k then
    local at=slot.t+I.labTime(slot.k)
    if at<=now and (not bestAt or at<bestAt) then best,bestAt=slot,at end
   end
  end
  if not best then break end
  table.insert(lab.out,best.k);table.insert(made,best.k)
  best.t=bestAt
 end
 -- (A full rack: each chamber holds at done.)
 if #lab.out>=rack then
  for _,slot in ipairs(lab.slots) do
   if slot.k then slot.t=math.max(slot.t,now-I.labTime(slot.k)) end
  end
 end
 return made
end
-- A drag at the station. op 'put': formula `kind` from the backpack into
-- chamber `to` (what was there goes back to the backpack); 'move': chamber
-- `from` and chamber `to` swap, timers and all; 'out': chamber `from`'s
-- formula back to the backpack. True if it changed.
function I.labMove(profile,op,from,to,kind,now,chambers,gear)
 local lab=I.lab(profile,chambers)
 local count=math.min(#lab.slots,math.clamp(math.floor(tonumber(chambers) or I.LAB_CHAMBERS),1,I.LAB_MAX))
 local function slot(i) return type(i)=='number' and i%1==0 and i>=1 and i<=count and lab.slots[i] or nil end
 if op=='put' then
  local b=slot(to)
  if not b or not I.ITEMS[kind] or b.k==kind then return false end
  if I.free(profile,kind,gear)<1 then return false end
  b.k=kind;b.t=now
  return true
 elseif op=='move' then
  local a,b=slot(from),slot(to)
  if not a or not b or a==b or not a.k then return false end
  a.k,b.k=b.k,a.k
  a.t,b.t=b.t,a.t
  return true
 elseif op=='out' then
  local a=slot(from)
  if not a or not a.k then return false end
  a.k=nil;a.t=nil
  return true
 end
 return false
end
-- Off the rack into the toolbar: the item at `index`, or all that fit
-- (index nil). `coming(kind)`: how many are already on their way. Returns
-- the kinds taken.
function I.labTake(profile,index,coming)
 local s=I.state(profile)
 local lab=type(s.lab)=='table' and s.lab
 local taken={}
 if not lab or type(lab.out)~='table' then return taken end
 local function on(k) return type(coming)=='function' and coming(k) or 0 end
 local i=1
 while i<=#lab.out do
  local k=lab.out[i]
  if (index==nil or index==i) and I.room(profile,k,on(k)) and I.add(profile,k) then
   table.remove(lab.out,i);table.insert(taken,k)
   if index~=nil then break end
  else i+=1 end
 end
 return taken
end
-- A few things to try the bay with (Studio only: Server scene.itemKit):
-- bombs, formulas and two spare shells; the second kit (Nov 30) one or two
-- of every newer item and a source of each.
I.KIT={counts={Sticky=3},sources={Sticky=2},extra={Research=1,Vacuum=1}}
I.KIT2={counts={Quake=3,Tesla=3,Gravity=2,Ramiel=2,Orbital=2},sources={Quake=1,Tesla=1,Gravity=1,Ramiel=1,Orbital=1},extra={Research=2}}
function I.kit(profile)
 local s=I.state(profile)
 local level=s.kit or 0
 if level>=2 then return false end
 local kits=level<1 and {I.KIT,I.KIT2} or {I.KIT2}
 s.kit=2
 s.extra=type(s.extra)=='table' and s.extra or {}
 s.seen=type(s.seen)=='table' and s.seen or {}
 for _,kit in ipairs(kits) do
  for k,n in pairs(kit.counts) do s.counts[k]=math.min(I.stack(k),(s.counts[k] or 0)+n);s.seen[k]=true end
  for k,n in pairs(kit.sources) do s.sources[k]=(s.sources[k] or 0)+n end
  for k,n in pairs(kit.extra) do s.extra[k]=(s.extra[k] or 0)+n end
 end
 return true
end
return I
