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
--     and blows out a small crater (Server scene.itemBoom), its rock paying
--     like any break and rolling for more bombs.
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
  fuse=1.6},  -- seconds from sticking to the bang
}
I.STACK=5          -- a few at most: they are for using, not hoarding
I.RESEARCH=60      -- seconds a research drone takes to copy one item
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
 if s.gadgets~=nil then
  if type(s.gadgets)~='table' then return false,'Invalid gadgets' end
  local used={}
  for key,kind in pairs(s.gadgets) do
   local index=type(key)=='string' and tonumber(string.match(key,'^Research:(%d+)$'))
   if not index or index<1 or index>I.MAX_SHELLS or not I.ITEMS[kind] then return false,'Invalid gadget' end
   used[kind]=(used[kind] or 0)+1
  end
  for kind,n in pairs(used) do if n>(tonumber(s.sources[kind]) or 0) then return false,'Gadget without a formula' end end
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
-- Gadgets (the drone bay, DroneBayView): each research shell has one gadget
-- slot ('Research:<index>') holding a formula, or nothing; the formulas not
-- in a slot are in the backpack. A save from before the bay has no table:
-- its formulas go into the first shells in order (I.gadgets).
I.MAX_SHELLS=8
function I.slotKey(index) return 'Research:'..index end
function I.gadgets(profile,shells)
 local s=I.state(profile)
 if s.gadgets==nil then
  s.gadgets={}
  local index=0
  for _,k in ipairs(I.ORDER) do
   for _=1,I.sources(profile,k) do
    index+=1
    if index<=math.min(shells or 1,I.MAX_SHELLS) then s.gadgets[I.slotKey(index)]=k end
   end
  end
 end
 return s.gadgets
end
-- The formula in research shell `index`, if any.
function I.sourceFor(profile,index,shells)
 return I.gadgets(profile,shells)[I.slotKey(index)]
end
-- Formulas of `kind` in the backpack (held, not in a slot).
function I.free(profile,kind,shells)
 local n=I.sources(profile,kind)
 for _,k in pairs(I.gadgets(profile,shells)) do if k==kind then n-=1 end end
 return math.max(0,n)
end
-- Move a formula (the bay's drag): `from` a slot key or nil (the backpack),
-- `to` a slot key or nil (the backpack), `kind` the formula when it comes
-- from the backpack. Two slots swap; a slot filled from the backpack sends
-- what it held back there. `shells`: research shells the player has.
function I.move(profile,from,to,kind,shells)
 local g=I.gadgets(profile,shells)
 local function valid(key)
  local index=type(key)=='string' and tonumber(string.match(key,'^Research:(%d+)$'))
  return index~=nil and index>=1 and index<=math.min(shells,I.MAX_SHELLS)
 end
 if from~=nil and not valid(from) then return false end
 if to~=nil and not valid(to) then return false end
 if from==nil and to==nil then return false end
 if from~=nil and to~=nil then
  if from==to or g[from]==nil then return false end
  g[from],g[to]=g[to],g[from]
  return true
 end
 if from~=nil then
  if g[from]==nil then return false end
  g[from]=nil
  return true
 end
 if not I.ITEMS[kind] or I.free(profile,kind,shells)<1 then return false end
 g[to]=kind
 return true
end
return I
