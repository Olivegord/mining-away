-- The rock folk (owner, Dec 8: "beeswarm simulator has bears that give you
-- quests. in addition to the daily quests there should be rock npcs, one per
-- zone that spawn and have a quest progression similar to beeswarm that
-- requires different fields and stuff"; "they should look like the image
-- (minus the antenna) where they are floating rocks with eyes"; then "make
-- them based off of the rock design of that area with contrasting eyes. for
-- the diamond zone. replace the rainbow sort of diamond with the star rocks
-- already in that area").
--
-- What is taken from Bee Swarm's bears (how they work, not their names):
--  * each giver lives in one place in the world, in its own zone, and you
--    walk to it and talk (E) to get a quest;
--  * one quest at a time from each giver; its counts start when you take
--    it, and you walk back to that giver to turn it in (no CLAIM button:
--    the trip back is the point);
--  * a line of quests that grows harder, whose tasks send you to other
--    fields (other grounds), deeper layers and geodes; the last one pays
--    something big (here a free Drone, as Bee Swarm's lines give eggs);
--  * after the line, endless smaller "favours" rolled from the giver's own
--    ground and its neighbours, like the repeatable bears;
--  * a giver in a zone you have not opened (the Shield Shop) waits there,
--    in sight, and only talks about the shield.
--
-- One rock per zone: Pebble (the meadow, open from the start), Burl
-- (Amber), Garnet (Ruby), Brine (Quartz), Dusk (Violet), Glint (Diamond).
-- Each is drawn in its ground's own rock, with eyes in a contrasting
-- colour (Presentation.Rocks); Glint is the Diamond zone's black star
-- rock, not the glassy Diamond.
--
-- Pure and shared (bundled as Shops.RockFolk): the server keeps the counts
-- on the profile (profile.rocks), checks the talk and pays; the client
-- draws the rocks, the talk and the log from the attribute MA_Rocks and
-- these tables. The rocks stand where R.sites puts them: the same spot on
-- the server and every client, from the server's WorldSeed, nothing sent.
--
-- A task: {kind, n, ground?, layer?, share?}
--   dig     cells of rock broken by you or your crew (ground: only in that
--           ground, a DigCube.BIOMES name; layer: that deep or deeper)
--   rock    units of rock vacuumed into the bag (ground: from that ground)
--   geode   geodes pulled (ground: dug out of that ground)
--   sell    money earned from sales (share: at least this share of your
--           next Drone's price when you take the quest)
--   item    items used
--   meteor  meteorites picked up
--   drones  have this many drones (a level)
--   depth   be able to dig this many layers (a level)
local R={}

R.REACH=20 -- studs from its middle: how near you stand to talk (the server allows a little more)
R.LIFT=2.4 -- studs: the gap under a rock's bottom as it floats
R.PERCH=9 -- studs: half the square of rock under each one that is never dug
-- Each rock's body (owner, Dec 8: "make them bigger, and different
-- shapes ... proportionally small [eyes] in a huge fat body"): its radius
-- in studs, its stretch across (w), up (h) and front to back (d), how
-- many sides it has, and its outline (RockFolkView.PROFILES).
R.SHAPES={
 pebble={size=5,w=1.32,h=.86,d=1.16,sides=8,profile='loaf'}, -- a fat round cushion
 burl={size=5.3,w=1.12,h=1.04,d=1.08,sides=6,profile='block'}, -- a six-sided stump
 garnet={size=5,w=1.2,h=1.06,d=1.12,sides=7,profile='egg'}, -- heavy at the bottom
 brine={size=5.2,w=1.3,h=.9,d=1.22,sides=5,profile='block'}, -- a squat salt chunk
 dusk={size=5,w=1.04,h=1.22,d=1.02,sides=8,profile='pear'}, -- tall, a round belly
 glint={size=5.4,w=1.28,h=.94,d=1.14,sides=9,profile='lump'}, -- a wide lump of star rock
}
-- How tall rock `rock` stands over its middle, and where its middle floats.
function R.top(rock: any): number local s=R.SHAPES[rock.id];return s.size*s.h*1.08 end
function R.hover(rock: any): number return R.top(rock)+R.LIFT end
R.CLEAR=150 -- studs: no rock nearer the middle of the map (the landing)
R.SALT=8122026
-- The thanks share of a line quest's cash: of your next Drone's price
-- (Shops.Daily.base) when you take it. A favour pays FAVOUR_SHARE.
R.FAVOUR_SHARE=.12
R.FAVOUR_ITEM_EVERY=3 -- every third favour also gives an item

local function t(kind: string,n: number,ground: string?,layer: number?): any
 return {kind=kind,n=n,ground=ground,layer=layer}
end
-- eye: the contrasting colour of its eyes. look: 'meadow' (dirt under a
-- grass cap) or 'star' (the Diamond zone's night-slate star rock); other
-- rocks wear their ground's colours and material (DigCube.BIOMES).
R.ROCKS={
 {id='pebble',name='Pebble',ground='Meadow',kinds={3,4},gate=0,eye={255,120,196},look='meadow',
  thanks='Oh, thank you! You are very kind.',nudge='Still digging? Take your time.',
  next={'Amber'},favourGround='Meadow',favourItem='Sticky',
  line={
   {title='Hello Up There',say='Oh! A digger. The grass here is soft. Break a little for me?',
    tasks={t('dig',10,'Meadow'),t('rock',60,'Meadow')},reward={share=.25}},
   {title='Next Door',say='Copperleaf ground starts past the grass. Bring me a bit of both.',
    tasks={t('dig',20,'Meadow'),t('dig',20,'Amber')},reward={share=.3,item='Sticky',count=1}},
   {title='Something Round',say='Round stones sleep in the rock. Wake one up for me.',
    tasks={t('geode',1),t('rock',150,'Meadow')},reward={share=.4}},
   {title='Under the Grass',say='There is dirt under the grass, and more under that.',
    tasks={t('depth',2),t('dig',25,'Meadow',2)},reward={share=.5,item='Quake',count=1}},
   {title='Pebble\'s Wish',say='One more, and I will give you something I found.',
    tasks={t('dig',60,'Meadow'),t('dig',60,'Amber'),t('item',1)},reward={share=.6,drone=true}},
  }},
 {id='burl',name='Burl',ground='Amber',kinds={2},gate=1,eye={70,224,255},
  thanks='Good work. Smells like fresh sawdust.',nudge='Not yet? The wood will wait.',
  next={'Meadow','Ruby'},favourGround='Amber',favourItem='Sticky',
  line={
   {title='Splinters',say='Mind the splinters. Copperleaf ground is half wood, like me.',
    tasks={t('dig',30,'Amber'),t('rock',200,'Amber')},reward={share=.25,dust=40}},
   {title='Growth Rings',say='Every layer is a year. Go and read the second one.',
    tasks={t('dig',30,'Amber',2),t('dig',20,'Meadow')},reward={share=.3,item='Sticky',count=2}},
   {title='Sap',say='Amber geodes hold the sweetest dust. Pull one out.',
    tasks={t('geode',1,'Amber'),t('item',1)},reward={share=.4,dust=80}},
   {title='Heartwood',say='The heart of the wood is deep down. Deeper than that.',
    tasks={t('depth',3),t('dig',30,'Amber',3)},reward={share=.5,item='Quake',count=1}},
   {title='Old Roots',say='My roots reach the red ground. Go and see where they end.',
    tasks={t('dig',80,'Amber'),t('dig',30,'Ruby'),t('rock',600)},reward={share=.6,drone=true}},
  }},
 {id='garnet',name='Garnet',ground='Ruby',kinds={1},gate=2,eye={92,255,164},
  thanks='Lovely. Warm and red, just right.',nudge='Not done? Red rock is stubborn.',
  next={'Amber','Quartz'},favourGround='Ruby',favourItem='Quake',
  line={
   {title='Red Dust',say='Everything here is red. Even me, a little.',
    tasks={t('dig',40,'Ruby'),t('rock',300,'Ruby')},reward={share=.25,dust=40}},
   {title='Warm Colours',say='Red next to orange. Bring me some of each.',
    tasks={t('dig',40,'Ruby'),t('dig',40,'Amber')},reward={share=.3,item='Quake',count=1}},
   {title='Pressure',say='Ruby is made under pressure. Dig down and find out.',
    tasks={t('dig',40,'Ruby',3),t('geode',1,'Ruby')},reward={share=.4,dust=80}},
   {title='Sparkle',say='Spend a little, earn a little more. That is how it goes.',
    tasks={t('item',2),{kind='sell',n=2000,share=.08}},reward={share=.5,item='Tesla',count=1}},
   {title='Old Friends',say='Brine lives in the blue salt. Go and say hello for me.',
    tasks={t('dig',120,'Ruby'),t('dig',40,'Quartz'),t('geode',3)},reward={share=.6,drone=true}},
  }},
 {id='brine',name='Brine',ground='Quartz',kinds={5},gate=3,eye={255,112,28},
  thanks='Salty. Perfect. Thank you.',nudge='Still out there? The salt keeps.',
  next={'Ruby','Violet'},favourGround='Quartz',favourItem='Tesla',
  line={
   {title='Salt',say='Salt keeps. Salt remembers. Bring me some.',
    tasks={t('dig',50,'Quartz'),t('rock',400,'Quartz')},reward={share=.25,dust=40}},
   {title='Tide Lines',say='The salt meets the red ground in wiggly lines. Dig both.',
    tasks={t('dig',50,'Quartz'),t('dig',50,'Ruby')},reward={share=.3,item='Tesla',count=1}},
   {title='Brine Pools',say='Under the salt there is more salt. And geodes.',
    tasks={t('dig',50,'Quartz',3),t('geode',1,'Quartz')},reward={share=.4,dust=80}},
   {title='The Bottom',say='Nobody I know has seen the bottom. Will you?',
    tasks={t('depth',4),t('dig',40,'Quartz',4)},reward={share=.5,item='Gravity',count=1}},
   {title='Deep Water',say='Take a little salt to every colour you know.',
    tasks={t('dig',150,'Quartz'),t('dig',60,'Amber'),t('dig',60,'Meadow')},reward={share=.6,drone=true}},
  }},
 {id='dusk',name='Dusk',ground='Violet',kinds={6},gate=4,eye={232,255,64},
  thanks='Mm. Nice and dark. Thank you.',nudge='Not yet? It is always nearly night here.',
  next={'Quartz','Diamond'},favourGround='Violet',favourItem='Gravity',
  line={
   {title='Evening',say='It is always nearly night here. I like it that way.',
    tasks={t('dig',60,'Violet'),t('rock',500,'Violet')},reward={share=.25,dust=40}},
   {title='Sunset',say='Blue, then purple, like the sky. Bring me both.',
    tasks={t('dig',60,'Violet'),t('dig',60,'Quartz')},reward={share=.3,item='Gravity',count=1}},
   {title='Night Layers',say='The bottom is the darkest. Bring me some of that.',
    tasks={t('dig',50,'Violet',4),t('geode',1,'Violet')},reward={share=.4,dust=80}},
   {title='Lanterns',say='Light a few things up for me. I like to watch.',
    tasks={t('item',3),t('geode',3)},reward={share=.5,item='Orbital',count=1}},
   {title='Into the Night',say='Past me the ground turns to glass and stars.',
    tasks={t('dig',200,'Violet'),t('dig',40,'Diamond')},reward={share=.6,drone=true}},
  }},
 {id='glint',name='Glint',ground='Diamond',kinds={8},gate=5,eye={236,244,255},look='star',
  thanks='Bright. Thank you, digger.',nudge='Shh. Take your time.',
  next={'Violet','Quartz'},favourGround='Diamond',favourItem='Orbital',
  line={
   {title='Starlight',say='Shh. The stars are sleeping in the rock.',
    tasks={t('dig',60,'Diamond'),t('rock',500,'Diamond')},reward={share=.25,dust=40}},
   {title='Every Colour',say='From out here I can see every colour. Bring me three.',
    tasks={t('dig',50,'Ruby'),t('dig',50,'Quartz'),t('dig',50,'Violet')},reward={share=.3,item='Orbital',count=1}},
   {title='Deep Night',say='The deepest glass is the clearest. Go all the way down.',
    tasks={t('dig',60,'Diamond',4),t('geode',1,'Diamond')},reward={share=.4,dust=80}},
   {title='Falling Star',say='Stars fall here sometimes. Catch one for me.',
    tasks={t('meteor',1),t('geode',3)},reward={share=.5,dust=120}},
   {title='All the Way Out',say='You have been everywhere now. One last thing.',
    tasks={t('dig',250,'Diamond'),t('dig',100,'Amber'),t('dig',100,'Meadow')},reward={share=.8,drone=true}},
  }},
}
R.BY_ID={}
for i,rock in ipairs(R.ROCKS) do rock.index=i;R.BY_ID[rock.id]=rock end
-- The ore of each ground (DigCube.ORES order: its dust, Shops.DUST).
R.ORE={Amber=1,Ruby=2,Quartz=3,Violet=4,Diamond=5}
-- How hard a favour is, per ground: cells to break; rock is 8 a cell.
R.FAVOUR_DIG={Meadow=30,Amber=40,Ruby=60,Quartz=80,Violet=100,Diamond=120}

local function rng(seed: number)
 local s=math.floor(math.abs(seed))%2147483646+1
 return function(): number
  s=(s*48271)%2147483647
  return (s-1)/2147483646
 end
end
local function round(n: number,to: number): number return math.max(to,math.floor(n/to+.5)*to) end
-- A round, readable amount: two figures ($18,740 is $19,000).
function R.nice(n: number): number
 n=math.max(0,n)
 if n<100 then return math.floor(n/5+.5)*5 end
 local m=10^(math.floor(math.log10(n))-1)
 return math.floor(n/m+.5)*m
end

-- What a task says.
-- What a player reads for a ground key (DigCube.BIOMES label; owner, Dec 8).
local GROUND_LABEL={Meadow='Slate Moss',Amber='Copperleaf',Ruby='Cindrite',Quartz='Quartzite',Violet='Prismium',Diamond='Starsteel',Rock='Moonglass'}
function R.text(task: any): string
 local g=task.ground and (GROUND_LABEL[task.ground] or task.ground)
 if task.kind=='dig' then
  if g and task.layer then return 'Break '..g..' rock on layer '..task.layer end
  if task.layer then return 'Break rock on layer '..task.layer end
  return g and ('Break rock in '..g..' ground') or 'Break rock'
 elseif task.kind=='rock' then return g and ('Vacuum '..g..' rock') or 'Vacuum rock'
 elseif task.kind=='geode' then
  if g then return task.n>1 and 'Pull geodes from '..g..' ground' or 'Pull a geode from '..g..' ground' end
  return task.n>1 and 'Pull geodes' or 'Pull a geode'
 elseif task.kind=='sell' then return 'Earn money'
 elseif task.kind=='item' then return task.n>1 and 'Use items' or 'Use an item'
 elseif task.kind=='meteor' then return task.n>1 and 'Pick up meteorites' or 'Pick up a meteorite'
 elseif task.kind=='drones' then return 'Have '..task.n..' drones'
 elseif task.kind=='depth' then return 'Buy More Power'
 end
 return task.kind
end

-- The n-th favour (1, 2, ...) from `rock` for player uid, after its line.
-- Rolled, not saved: the server and the client make the same one.
local favours: {[string]: any}={}
local favoursN=0
function R.favour(rock: any,n: number,uid: number): any
 local key=rock.index..':'..n..':'..uid
 local hit=favours[key]
 if hit then return hit end
 local roll=rng(R.SALT+rock.index*7919+n*104729+(math.abs(uid)%100003)*31)
 local g=rock.favourGround
 local grow=1+.15*math.min(math.max(0,n-1),20)
 local dig=round(R.FAVOUR_DIG[g]*grow,5)
 local other=rock.next[1+math.floor(roll()*#rock.next)]
 local deep=(rock.gate>=4) and 3 or 2
 local pool={
  {title='A Little Help',tasks={t('dig',dig,g)}},
  {title='Sweep Up',tasks={t('rock',round(dig*8,50),g)}},
  {title='Round Ones',tasks={t('geode',1+math.floor(n/6)%3,g),t('dig',round(dig*.5,5),g)}},
  {title='Deep Down',tasks={t('dig',round(dig*.6,5),g,deep)}},
  {title='Visiting',tasks={t('dig',round(dig*.6,5),g),t('dig',round(R.FAVOUR_DIG[other]*grow*.6,5),other)}},
 }
 local def=pool[1+math.floor(roll()*#pool)]
 def.say=({'Could you help me with something small?','I have another little job, if you like.','One more thing, if you have the time.'})[1+math.floor(roll()*3)]
 def.reward={share=R.FAVOUR_SHARE,dust=R.ORE[g] and round(30+10*math.min(n,12),10) or nil}
 if n%R.FAVOUR_ITEM_EVERY==0 then def.reward.item=rock.favourItem;def.reward.count=1 end
 def.favour=true
 if favoursN>256 then favours,favoursN={},0 end
 favours[key]=def;favoursN+=1
 return def
end
-- The quest a rock's state is on (nil: none).
function R.def(rock: any,st: any,uid: number): any?
 if type(st)~='table' or st.on==nil then return nil end
 if st.on>0 then return rock.line[st.on] end
 return R.favour(rock,(st.favours or 0)+1,uid)
end

local function numbers(list: any,n: number): {number}
 local out={}
 for i=1,n do
  local v=type(list)=='table' and list[i]
  out[i]=(type(v)=='number' and v==v and v>=0) and math.min(v,1e15) or 0
 end
 return out
end
local function finite(v: any,low: number,high: number,default: number): number
 if type(v)~='number' or v~=v then return default end
 return math.clamp(math.floor(v),low,high)
end
-- The saved state, repaired in place (a bad field never stops a profile
-- from loading: that rock starts over). Checked once per loaded table:
-- everything here writes it whole.
local repaired=setmetatable({},{__mode='k'})
function R.state(profile: any): any
 local all=profile.rocks
 if type(all)=='table' and repaired[all] then return all end
 if type(all)~='table' then all={};profile.rocks=all end
 for key in pairs(all) do if not R.BY_ID[key] then all[key]=nil end end
 for _,rock in ipairs(R.ROCKS) do
  local st=all[rock.id]
  if type(st)~='table' then st={};all[rock.id]=st end
  st.step=finite(st.step,1,#rock.line+1,1)
  st.favours=finite(st.favours,0,1e6,0)
  if st.on~=nil then
   st.on=finite(st.on,0,#rock.line,0)
   if st.on>0 and st.on~=st.step then st.on=nil end
   if st.on==0 and st.step<=#rock.line then st.on=nil end
  end
  local def=R.def(rock,st,profile.userId or 0)
  if def then
   st.prog=numbers(st.prog,#def.tasks)
   st.need=numbers(st.need,#def.tasks)
   for i,task in ipairs(def.tasks) do if st.need[i]<task.n then st.need[i]=task.n end end
   st.cash=finite(st.cash,0,1e15,0)
  else
   st.prog,st.need,st.cash=nil,nil,nil
  end
 end
 repaired[all]=true
 return all
end
function R.open(rock: any,areas: number): boolean return rock.gate<=(areas or 1) end
function R.complete(def: any,st: any): boolean
 if not def then return false end
 for i,task in ipairs(def.tasks) do if (st.prog and st.prog[i] or 0)<(st.need and st.need[i] or task.n) then return false end end
 return true
end
local LEVELS={drones=true,depth=true}
-- Something happened: `amount` of `kind` (ctx.ground, ctx.layer). For a
-- level (drones, depth) amount is the level now. True if a count moved.
function R.tick(profile: any,kind: string,amount: number,ctx: any?): boolean
 if type(amount)~='number' or amount~=amount or amount<=0 then return false end
 local all=R.state(profile)
 local changed=false
 for _,rock in ipairs(R.ROCKS) do
  local st=all[rock.id]
  local def=R.def(rock,st,profile.userId or 0)
  if def then
   for i,task in ipairs(def.tasks) do
    local need=st.need[i] or task.n
    if task.kind==kind and (st.prog[i] or 0)<need
     and (not task.ground or (ctx and ctx.ground==task.ground))
     and (not task.layer or (ctx and (ctx.layer or 0)>=task.layer)) then
     local now=LEVELS[kind] and math.max(st.prog[i] or 0,amount) or (st.prog[i] or 0)+amount
     now=math.min(need,now)
     if now~=st.prog[i] then st.prog[i]=now;changed=true end
    end
   end
  end
 end
 return changed
end
-- Start the next quest on st: the line's next, or a favour after it.
-- base: your next Drone's price (the cash and money goals are shares of
-- it, fixed now so the card says what you will get).
local function give(rock: any,st: any,base: number,uid: number)
 st.on=st.step<=#rock.line and st.step or 0
 local def=R.def(rock,st,uid) :: any
 st.prog=numbers(nil,#def.tasks)
 st.need={}
 for i,task in ipairs(def.tasks) do
  st.need[i]=task.share and math.max(task.n,R.nice(base*task.share)) or task.n
 end
 st.cash=R.nice(base*(def.reward.share or 0))
 return def
end
-- You talk to rock `id`. areas: the zones your shield covers
-- (Shops.areas); base: your next Drone's price (Shops.Daily.base); levels:
-- {drones, depth} now, so a level task you already meet starts met.
-- Returns what the rock says ({event, say, title?}) and, on a turn-in,
-- what it pays ({cash, item?, count?, ore?, dust?, drone?, title}).
--   event: locked (its zone is not shielded), new (a quest given), busy
--   (one under way), done (turned in; the next is given at once).
function R.talk(profile: any,id: string,areas: number,base: number,uid: number,levels: any?): (any?,any?)
 uid=tonumber(profile.userId) or uid -- (the same id R.tick rolls favours with)
 local rock=R.BY_ID[id]
 if not rock then return nil end
 if not R.open(rock,areas) then return {event='locked',say='Your shield does not reach me yet.'} end
 local st=R.state(profile)[rock.id]
 local def=R.def(rock,st,uid)
 local function start(event: string,say: string)
  local d=give(rock,st,base,uid)
  if levels then
   for i,task in ipairs(d.tasks) do
    if LEVELS[task.kind] and type(levels[task.kind])=='number' then st.prog[i]=math.min(st.need[i],math.max(0,levels[task.kind])) end
   end
  end
  return {event=event,say=say..(say~='' and ' ' or '')..d.say,title=d.title}
 end
 if not def then return start('new',''),nil end
 if not R.complete(def,st) then return {event='busy',say=rock.nudge,title=def.title},nil end
 local reward=def.reward or {}
 local pay={title=def.title,cash=st.cash or 0,item=reward.item,count=reward.count,drone=reward.drone==true}
 if reward.dust and R.ORE[rock.ground] then pay.ore=R.ORE[rock.ground];pay.dust=reward.dust end
 if st.on>0 then st.step=st.on+1 else st.favours+=1 end
 st.on=nil
 return start('done',rock.thanks),pay
end
-- What the client is sent (small; the tables above give the rest).
function R.public(profile: any): any
 local out={}
 for id,st in pairs(R.state(profile)) do
  out[id]={s=st.step,f=st.favours,on=st.on,p=st.prog,n=st.need,c=st.cash}
 end
 return out
end
-- The quests under way, for the log: {rock, def, prog, need, cash, done}.
function R.list(pub: any,uid: number): {any}
 local out={}
 if type(pub)~='table' then return out end
 for _,rock in ipairs(R.ROCKS) do
  local p=pub[rock.id]
  if type(p)=='table' and type(p.on)=='number' then
   local st={on=p.on,step=p.s or 1,favours=p.f or 0}
   local def=R.def(rock,st,uid)
   if def then
    st.prog=numbers(p.p,#def.tasks);st.need=numbers(p.n,#def.tasks)
    for i,task in ipairs(def.tasks) do if st.need[i]<=0 then st.need[i]=task.n end end
    table.insert(out,{rock=rock,def=def,prog=st.prog,need=st.need,cash=tonumber(p.c) or 0,done=R.complete(def,st)})
   end
  end
 end
 return out
end
-- What rock `id` has for you: 'ready' (a quest to turn in), 'new' (one to
-- give), 'busy', or 'locked'.
function R.mood(pub: any,id: string,areas: number,uid: number): string
 local rock=R.BY_ID[id]
 if not rock or not R.open(rock,areas) then return 'locked' end
 local p=type(pub)=='table' and pub[id]
 if type(p)~='table' or type(p.on)~='number' then return 'new' end
 for _,entry in ipairs(R.list({[id]=p},uid)) do return entry.done and 'ready' or 'busy' end
 return 'new'
end

-- Where each rock floats: {rock, x, z, y (its middle), face {x, z} (unit,
-- toward the middle of the map), perch {x0, z0, x1, z1}}. In the region of
-- its ground nearest the landing (clear of it), so each zone's rock is the
-- first thing you meet there; never on a landmark (D.inLandmark) or an ore
-- spire (`spires`: OreSpires.sites, the same list on both sides). D is
-- DigCube with its biomes made (D.useBiomes); empty before that.
local siteCache: {any}?=nil
local siteFor: number?=nil
function R.sites(D: any,spires: {any}?): {any}
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return {} end
 if siteCache and siteFor==D.biomeSeed then return siteCache end
 local out={}
 local half=D.GROUND_HALF-40
 local seeds=D.BIOME_SEEDS
 local function clearOf(x: number,z: number): boolean
  if x*x+z*z<R.CLEAR*R.CLEAR then return false end
  if math.abs(x)>half or math.abs(z)>half then return false end
  if D.inLandmark and D.inLandmark(x,z,R.PERCH+10) then return false end
  if D.farAt and D.farAt(x,z) then return false end
  for _,s in ipairs(spires or {}) do
   local r=(s.r or 10)+R.PERCH+8
   if math.abs(s.x-x)<r and math.abs(s.z-z)<r then return false end
  end
  for _,o in ipairs(out) do if (o.x-x)^2+(o.z-z)^2<120*120 then return false end end
  return true
 end
 for _,rock in ipairs(R.ROCKS) do
  local kinds={}
  for _,k in ipairs(rock.kinds) do kinds[k]=true end
  local regions={}
  for k,seed in ipairs(seeds) do
   if kinds[seed[3]] and k~=D.HUB_K then table.insert(regions,{k=k,d=seed[1]*seed[1]+seed[2]*seed[2]}) end
  end
  table.sort(regions,function(a,b) return a.d<b.d end)
  local placed=false
  for _,reg in ipairs(regions) do
   local sx,sz=seeds[reg.k][1],seeds[reg.k][2]
   local sd=math.max(1,math.sqrt(sx*sx+sz*sz))
   -- From the region's middle, slid toward the landing a step at a time
   -- (staying in the region, with room round it for the perch), then
   -- outward, so it stands near the side you come from.
   for _,slide in ipairs({0,20,40,60,-20,-40,-60}) do
    local x,z=sx-sx/sd*slide,sz-sz/sd*slide
    local _,at=D.biomeAt(x,z)
    local inside=at==reg.k
    if inside then
     for i=0,7 do
      local a=i*math.pi/4
      local _,edge=D.biomeAt(x+math.cos(a)*(R.PERCH+6),z+math.sin(a)*(R.PERCH+6))
      if edge~=reg.k then inside=false;break end
     end
    end
    if inside and clearOf(x,z) then
     local d=math.max(1,math.sqrt(x*x+z*z))
     table.insert(out,{rock=rock,x=x,z=z,y=D.GROUND+R.hover(rock),face={-x/d,-z/d},biome=reg.k,
      perch={x-R.PERCH,z-R.PERCH,x+R.PERCH,z+R.PERCH}})
     placed=true
     break
    end
   end
   if placed then break end
  end
 end
 siteCache,siteFor=out,D.biomeSeed
 return out
end
function R.site(D: any,spires: {any}?,id: string): any?
 for _,s in ipairs(R.sites(D,spires)) do if s.rock.id==id then return s end end
 return nil
end
return R
