-- Orders (owner, Dec 1: "yes, do order, and take a page from bee swarms
-- quests"). The page taken from Bee Swarm Simulator: quests come from a
-- named giver in a line, one after another; each has a few tasks with their
-- own counts; your log is always on screen; a finished one is turned in for
-- its reward and the next one starts; beside the line there are repeatable
-- ones that come back.
--  * The Foreman's line (O.STORY): ten orders that walk through the game as
--    it is (dig, vacuum, sell, Deep Dig, geodes, items, drones opening the
--    rings). It stands in for a tutorial and names the next thing to do.
--  * Daily orders (O.daily): three a day, the same day for everyone (UTC),
--    rolled from the day and the player, sized by the rings they have open
--    when the day starts for them.
-- Pure and shared: the server keeps the counts on the profile
-- (profile.orders) and pays; the client draws them from the attribute
-- MA_Orders and the same tables.
--
-- A task: {kind, n, text, ring?, layer?}
--   dig     cells of rock broken by you or your crew (ring: only in that
--           ore's ground; layer: only that deep or deeper)
--   rock    units of rock vacuumed into the bag
--   sell    money earned from sales
--   geode   geodes pulled
--   item    items used
--   drones  have this many drones (a level, not a count of events)
--   depth   be able to dig this many layers (a level)
local O={}

O.RINGS={'Amber','Ruby','Quartz','Violet','Diamond'}
O.GIVER='The Foreman'
O.STORY={
 {title='First Dig',say='Break some rock, vacuum it up and sell it at the counter.',
  -- (Owner, Dec 4 later: "rework the first missions to make them easier":
  -- a handful of rock and one small sale; the bag now starts at 100.)
  tasks={{kind='dig',n=5,text='Break rock'},{kind='rock',n=40,text='Vacuum rock'},{kind='sell',n=25,text='Earn money'}},
  reward={cash=100}},
 {title='Deeper',say='The good rock is under the top layer. More Power at the Basic Shop digs another layer.',
  tasks={{kind='depth',n=2,text='Buy More Power'},{kind='dig',n=8,layer=2,text='Break rock on layer 2'}},
  reward={cash=200,item='Sticky',count=2}},
 {title='What Is In There',say='Round stones in the rock are geodes. Dig one out, rope it and pull.',
  tasks={{kind='geode',n=1,text='Pull a geode'},{kind='item',n=1,text='Use an item'}},
  reward={cash=300}},
 {title='A Bigger Crew',say='Five drones open the Advanced Shop. Buy them at the Shell Shop.',
  tasks={{kind='drones',n=5,text='Have 5 drones'}},
  reward={cash=400}},
 {title='Red Ground',say='Eight drones shield Cindrite ground. It is harder and pays better.',
  tasks={{kind='drones',n=8,text='Have 8 drones'},{kind='dig',n=40,ring=2,text='Break rock in Cindrite ground'},{kind='sell',n=1500,text='Earn money'}},
  reward={cash=800,item='Quake',count=1}},
 {title='Down Again',say='More Power at the Advanced Shop digs another layer.',
  tasks={{kind='depth',n=3,text='Buy More Power'},{kind='dig',n=40,layer=3,text='Break rock on layer 3'}},
  reward={cash=1200}},
 {title='Blue Ground',say='Twelve drones shield Quartzite.',
  tasks={{kind='drones',n=12,text='Have 12 drones'},{kind='dig',n=60,ring=3,text='Break rock in Quartzite ground'}},
  reward={cash=6000,item='Tesla',count=1}},
 {title='The Bottom',say='Fifteen drones open the Expert Shop. Its More Power digs to the bottom.',
  tasks={{kind='depth',n=4,text='Buy More Power'},{kind='dig',n=60,layer=4,text='Break rock on layer 4'}},
  reward={cash=40000}},
 {title='Purple Ground',say='Twenty drones shield Prismium.',
  tasks={{kind='drones',n=20,text='Have 20 drones'},{kind='dig',n=80,ring=4,text='Break rock in Prismium ground'}},
  reward={cash=600000,item='Gravity',count=1}},
 {title='Night Ground',say='Twenty-five drones open the Master Shop. Thirty shield Starsteel.',
  tasks={{kind='drones',n=30,text='Have 30 drones'},{kind='dig',n=100,ring=5,text='Break rock in Starsteel ground'},{kind='geode',n=10,text='Pull geodes'}},
  reward={cash=100000000,item='Orbital',count=1}},
}
-- (Dec 8, the progression audit: the last three paid $10,000, $30,000 and
-- $120,000 where the next Drone costs about $67,000, $1.3M and $450M, so
-- turning them in could not be felt. Each now pays a fair part of the Drone
-- you are saving for, as the early ones do.)
O.DAILY_COUNT=3

local function rng(seed: number)
 local s=math.floor(seed)%2147483647
 if s<=0 then s+=2147483646 end
 return function(): number
  s=(s*48271)%2147483647
  return (s-1)/2147483646
 end
end
local function round(n: number,to: number): number return math.max(to,math.floor(n/to+.5)*to) end

-- A round, readable amount: two figures ($18,740 is $19,000).
local function nice(n: number): number
 if n<100 then return math.floor(n/5+.5)*5 end
 local m=10^(math.floor(math.log10(n))-1)
 return math.floor(n/m+.5)*m
end
-- What a daily order pays and asks, as shares of `base`, the price of your
-- next Drone when the day started (O.roll). (Dec 8, the progression audit:
-- pay and money goals grew only with the rings, $250 to $64,000, while a
-- Drone runs from $10 to $450M: with Diamond open, three orders paid less
-- than a second of digging and Pay Day asked for $12,500. The ring amounts
-- are still the least, so the early game is as it was.)
O.DAILY_PAY=.05   -- one order's cash (x .8 to 1.2)
O.DAILY_EARN=.04  -- Pay Day's money to earn
O.DAILY_SHIFT=.02 -- Long Shift's
-- The day's three orders for one player. tier: the rings they had open
-- (1..5); base: their next Drone's price that day (0: the ring amounts).
function O.daily(day: number,uid: number,tier: number,base: number?): {any}
 tier=math.clamp(math.floor(tier or 1),1,#O.RINGS)
 local drone=(type(base)=='number' and base==base and base>0) and math.min(base,1e12) or 0
 local roll=rng(day*7919+(math.abs(uid)%100003)*31+17)
 local ring=math.clamp(1+math.floor(roll()*tier),1,tier)
 local pool={
  {title=O.RINGS[ring]..' Haul',tasks={{kind='dig',n=round(40+30*tier,10),ring=ring,text='Break rock in '..O.RINGS[ring]..' ground'}}},
  {title='Full Bags',tasks={{kind='rock',n=round(900*tier,100),text='Vacuum rock'}}},
  {title='Pay Day',tasks={{kind='sell',n=math.max(round(500*tier*tier,100),nice(drone*O.DAILY_EARN)),text='Earn money'}}},
  {title='Rock Hound',tasks={{kind='geode',n=2+tier,text='Pull geodes'}}},
  {title='Fireworks',tasks={{kind='item',n=3,text='Use items'}}},
  {title='Long Shift',tasks={{kind='dig',n=round(80+50*tier,10),text='Break rock'},{kind='sell',n=math.max(round(300*tier*tier,100),nice(drone*O.DAILY_SHIFT)),text='Earn money'}}},
 }
 local out={}
 for i=1,O.DAILY_COUNT do
  local def=table.remove(pool,1+math.floor(roll()*#pool))
  local luck=.8+.4*roll()
  def.reward={cash=math.max(round(250*4^(tier-1)*luck,50),nice(drone*O.DAILY_PAY*luck))} -- the rings' pay (DigCube.RING_PAY) at the least
  if i==O.DAILY_COUNT then def.reward.item=({'Sticky','Sticky','Quake','Tesla','Gravity'})[tier];def.reward.count=1 end
  def.daily=true
  out[i]=def
 end
 return out
end

local function numbers(list: any,n: number): {number}
 local out={}
 for i=1,n do
  local v=type(list)=='table' and list[i]
  out[i]=(type(v)=='number' and v==v and v>=0) and math.min(v,1e12) or 0
 end
 return out
end
-- The saved state, repaired in place if anything in it is not as expected
-- (a bad field never stops a profile from loading: it starts that part over).
function O.state(profile: any): any
 local o=profile.orders
 if type(o)~='table' then o={};profile.orders=o end
 if type(o.story)~='number' or o.story~=o.story or o.story<1 then o.story=1 end
 o.story=math.min(math.floor(o.story),#O.STORY+1)
 local def=O.STORY[o.story]
 o.prog=numbers(o.prog,def and #def.tasks or 0)
 if type(o.day)~='number' or o.day~=o.day then o.day=0 end
 if type(o.tier)~='number' or o.tier~=o.tier then o.tier=1 end
 o.tier=math.clamp(math.floor(o.tier),1,#O.RINGS)
 if type(o.base)~='number' or o.base~=o.base or o.base<0 then o.base=0 end
 o.base=math.min(o.base,1e12)
 if type(o.daily)~='table' then o.daily={} end
 return o
end
-- A new day: three new daily orders (their counts start over).
function O.roll(profile: any,day: number,tier: number,base: number?): boolean
 local o=O.state(profile)
 if o.day==day and #o.daily==O.DAILY_COUNT then return false end
 o.day=day;o.tier=math.clamp(math.floor(tier or 1),1,#O.RINGS);o.daily={}
 o.base=(type(base)=='number' and base==base and base>0) and math.min(math.floor(base),1e12) or 0
 for i,def in ipairs(O.daily(day,profile.userId or 0,o.tier,o.base)) do o.daily[i]={prog=numbers(nil,#def.tasks),claimed=false} end
 return true
end
-- Every order in the log: {key, def, prog, claimed}. Works on the saved
-- state or on the copy the client was sent (uid for the dailies).
function O.list(o: any,uid: number): {any}
 local out={}
 local def=O.STORY[o.story]
 if def then table.insert(out,{key='story',def=def,prog=numbers(o.prog,#def.tasks),claimed=false}) end
 if type(o.daily)=='table' and #o.daily>0 then
  for i,d in ipairs(O.daily(o.day or 0,uid,o.tier or 1,o.base)) do
   local saved=o.daily[i]
   if type(saved)=='table' then table.insert(out,{key='d'..i,def=d,prog=numbers(saved.prog,#d.tasks),claimed=saved.claimed==true}) end
  end
 end
 return out
end
function O.complete(entry: any): boolean
 for i,task in ipairs(entry.def.tasks) do if (entry.prog[i] or 0)<task.n then return false end end
 return true
end
local LEVELS={drones=true,depth=true}
-- Something happened: `amount` of `kind` (ctx.ring, ctx.layer for a dig).
-- For a level (drones, depth) amount is the level now. True if a count moved.
function O.tick(profile: any,kind: string,amount: number,ctx: any?): boolean
 if type(amount)~='number' or amount~=amount or amount<=0 then return false end
 local o=O.state(profile)
 local changed=false
 local function apply(def: any,prog: {number})
  for i,task in ipairs(def.tasks) do
   if task.kind==kind and (prog[i] or 0)<task.n
    and (not task.ring or (ctx and ctx.ring==task.ring))
    and (not task.layer or (ctx and (ctx.layer or 0)>=task.layer)) then
    local now=LEVELS[kind] and math.max(prog[i] or 0,amount) or (prog[i] or 0)+amount
    now=math.min(task.n,now)
    if now~=prog[i] then prog[i]=now;changed=true end
   end
  end
 end
 local story=O.STORY[o.story]
 if story then apply(story,o.prog) end
 if #o.daily>0 then
  for i,def in ipairs(O.daily(o.day,profile.userId or 0,o.tier,o.base)) do
   local saved=o.daily[i]
   if type(saved)=='table' and saved.claimed~=true then
    saved.prog=numbers(saved.prog,#def.tasks)
    apply(def,saved.prog)
   end
  end
 end
 return changed
end
-- Turn one in. Returns its reward ({cash, item?, count?}) and its title, or
-- nil if it is not finished (or already paid).
function O.claim(profile: any,key: any): (any?,string?)
 local o=O.state(profile)
 for _,entry in ipairs(O.list(o,profile.userId or 0)) do
  if entry.key==key then
   if entry.claimed or not O.complete(entry) then return nil end
   if key=='story' then
    o.story+=1
    local nextDef=O.STORY[o.story]
    o.prog=numbers(nil,nextDef and #nextDef.tasks or 0)
   else
    o.daily[tonumber(string.sub(key,2)) :: number].claimed=true
   end
   return entry.def.reward,entry.def.title
  end
 end
 return nil
end
-- What the client is sent (small; the tables above give the rest).
function O.public(profile: any): any
 local o=O.state(profile)
 local daily={}
 for i,d in ipairs(o.daily) do daily[i]={prog=d.prog,claimed=d.claimed==true} end
 return {story=o.story,prog=o.prog,day=o.day,tier=o.tier,base=o.base,daily=daily}
end
return O
