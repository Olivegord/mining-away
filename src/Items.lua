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
-- Pure and shared: the profile's `items` (optional; older saves have none
-- until their first find), the rolls and the limits.
local I={}
I.ORDER={'Sticky'}
I.ITEMS={
 Sticky={name='Sticky Bomb',short='Sticky',source='Sticky Formula',color={120,220,90},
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
}
I.STACK=5          -- a few at most: they are for using, not hoarding
I.RESEARCH=30      -- seconds a research drone takes to copy one item (owner, Nov 29: "2x faster")
I.THROW=46         -- studs: how far one can be thrown (CrewView aims within it)
I.PICKUP=6         -- studs: walk this close to a dropped item to take it
I.LOOSE_LIFE=40    -- seconds before a dropped item flies to you on its own
-- Drop chances per break: your own pickaxe finds them more often than the
-- crew does. A dry streak guarantees one (DRY breaks of your own).
I.CHANCE_PICK=.07
I.CHANCE_CREW=.015
I.DRY=18
I.FIRST=4          -- the very first one comes by your fourth pickaxe break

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
 for k,v in pairs(s.counts) do if not I.ITEMS[k] or not integer(v,I.STACK) then return false,'Invalid item count' end end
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
   if body.gadget~=nil then
    if not I.ITEMS[body.gadget] or body.shell~='Research' then return false,'Invalid gadget' end
    used[body.gadget]=(used[body.gadget] or 0)+1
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
 if s.kit~=nil and not integer(s.kit,10) then return false,'Invalid test kit' end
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
 return I.ITEMS[kind]~=nil and I.count(profile,kind)+(coming or 0)<I.STACK
end
-- One break: whether it knocks an item loose. `mine` is your own pickaxe.
-- Only your own breaks count toward the dry streak (the crew's are many).
function I.roll(profile,mine,u,coming)
 local s=I.state(profile)
 local kind=I.ORDER[1]
 if not I.room(profile,kind,coming) then return nil end
 if mine then s.dry+=1 end
 local hit
 if s.found==0 then hit=mine and s.dry>=I.FIRST
 else hit=u<(mine and I.CHANCE_PICK or I.CHANCE_CREW) or (mine and s.dry>=I.DRY) end
 if not hit then return nil end
 s.dry=0
 return kind
end
function I.add(profile,kind)
 if not I.room(profile,kind) then return false end
 local s=I.state(profile)
 s.counts[kind]+=1;s.found+=1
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
I.MAX_BODIES=16
I.HELPER_ORDER={'Vacuum','Seller','Charger','Research'}
I.HELPER_SHELL={Vacuum=true,Seller=true,Charger=true,Research=true}
I.SHELLS={Vacuum={color={124,214,96}},Seller={color={255,196,64}},Charger={color={90,200,255}},Research={color={120,220,90}},Mining={color={174,170,165}}}
-- Shells bought, per kind: `level(id)` is the Gear Shop level of an entry.
function I.gearShells(level)
 return {Vacuum=1+level('vacbot'),Seller=1+level('seller'),Charger=level('charger'),Research=1+level('research')}
end
-- Every helper shell owned (bought and spare).
function I.ownedShells(profile,gear)
 local s=I.state(profile)
 local out={}
 for _,k in ipairs(I.HELPER_ORDER) do out[k]=(gear[k] or 0)+(type(s.extra)=='table' and s.extra[k] or 0) end
 return out
end
-- The bodies, made to match what was bought: one body per bought shell,
-- each new one wearing a shell from the backpack. Old saves are laid out
-- in the order above, their research slots' formulas kept.
function I.bodies(profile,gear)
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
-- Shells in the backpack: helper shells owned and on no body, and one mining
-- shell per bare miner (`fleet`: the fleet's ids, when known).
function I.looseShells(profile,gear,fleet)
 local s=I.state(profile)
 local owned=I.ownedShells(profile,gear)
 local worn={}
 for _,body in ipairs(type(s.bodies)=='table' and s.bodies or {}) do if body.shell then worn[body.shell]=(worn[body.shell] or 0)+1 end end
 local out={}
 for _,k in ipairs(I.HELPER_ORDER) do out[k]=math.max(0,owned[k]-(worn[k] or 0)) end
 local mining=0
 if type(s.bare)=='table' then
  for id in pairs(s.bare) do if not fleet or fleet[id] then mining+=1 end end
 end
 out.Mining=mining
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
 return body and body.shell=='Research' and body.gadget or nil
end
-- Formulas of `kind` in the backpack (held, in no body).
function I.free(profile,kind,gear)
 local n=I.sources(profile,kind)
 for _,body in ipairs(I.bodies(profile,gear)) do if body.gadget==kind then n-=1 end end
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
  if b and b.shell~='Research' then return false end
  if a and b then
   if not a.gadget then return false end
   if a.shell~='Research' then return false end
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
  if from and not (fromBody or fromMiner) then return false end
  if to and not (toBody or toMiner) then return false end
  -- Off into the backpack.
  if to==nil then
   if fromBody then if not fromBody.shell then return false end;fromBody.shell=nil;fromBody.gadget=nil;return true end
   if s.bare[fromMiner] then return false end
   s.bare[fromMiner]=true;return true
  end
  -- Between two bodies: they swap (a miner's only with a miner's: no-op).
  if from~=nil then
   if fromBody and toBody then
    if not fromBody.shell then return false end
    fromBody.shell,toBody.shell=toBody.shell,fromBody.shell
    if fromBody.shell~='Research' then fromBody.gadget=nil end
    if toBody.shell~='Research' then toBody.gadget=nil end
    return true
   end
   if fromMiner and toMiner then
    if s.bare[fromMiner] or not s.bare[toMiner] then return false end
    s.bare[fromMiner]=true;s.bare[toMiner]=nil;return true
   end
   return false
  end
  -- From the backpack.
  local loose=I.looseShells(profile,gear,fleet)
  if (loose[kind] or 0)<1 then return false end
  if kind=='Mining' then
   if not toMiner or not s.bare[toMiner] then return false end
   s.bare[toMiner]=nil
   return true
  end
  if not toBody or not I.HELPER_SHELL[kind] then return false end
  toBody.shell=kind
  if kind~='Research' then toBody.gadget=nil end
  return true
 end
 return false
end
-- A few things to try the bay with, once per profile (Studio only: Server
-- scene.itemKit): bombs, formulas and two spare shells.
I.KIT={counts={Sticky=3},sources={Sticky=2},extra={Research=1,Vacuum=1}}
function I.kit(profile)
 local s=I.state(profile)
 if s.kit then return false end
 s.kit=1
 for k,n in pairs(I.KIT.counts) do s.counts[k]=math.min(I.STACK,(s.counts[k] or 0)+n) end
 for k,n in pairs(I.KIT.sources) do s.sources[k]=(s.sources[k] or 0)+n end
 s.extra=type(s.extra)=='table' and s.extra or {}
 for k,n in pairs(I.KIT.extra) do s.extra[k]=(s.extra[k] or 0)+n end
 return true
end
return I
