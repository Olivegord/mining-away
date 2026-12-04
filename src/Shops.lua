-- Pure mineral economy. Catalog prices are provisional playtest tuning;
-- ownership, quoted levels, spending and receipts are server transactions.
local Workshop=require('./Workshop')
local S={ORDER={'Quartz','Ruby','Cobalt','Violet','Emerald'},PACK_CURRENCY='Quartz',PACKS_FREE=false}
function S.packPromptText(price)
 return 'Open Quartz Workshop'
end
S.COLORS={Quartz={180,225,213},Ruby={226,75,112},Cobalt={89,150,234},Violet={166,115,217},Emerald={70,184,139}}
local function item(id,shop,title,description,info,cost,max,effects,unlock,role)
 return {id=id,shop=shop,title=title,description=description,info=info,cost=cost,max=max or 1,effects=effects or {},unlock=unlock,role=role}
end
S.CATALOG={
 item('quartz_power','Quartz','Mining power','+50% base mining power per level','Adds 50% of base mining power to every mining drone per level. Four levels; stacks with cards up to the 4× run cap. Permanent prestige power applies on top. Resets on prestige.',20,4,{mining=.5}),
 item('quartz_scanner','Quartz','Auto target','Miners choose the next rock nearby','Earn automatic target selection. Click a rock once. Assigned workers keep choosing ready rocks until you recall or leave. Does not empty your backpack.',40,1,{plotAuto=1}),
 item('quartz_backpack','Quartz','Bigger backpack','+20 ore capacity per level','Adds 50% of the starting 40-unit backpack per level. Shared with capacity cards; total capacity is capped at 120. Whole final crystal drops are preserved.',30,3,{capacity=.5}),
 item('quartz_ruby','Quartz','Unlock Ruby','Opens the Ruby field and shop','Spend Quartz once to open Ruby for this run. Ruby purchases then spend Ruby. Guard clearances remain permanent.',80,1,nil,'Ruby'),
 item('ruby_cobalt','Ruby','Unlock Cobalt','Opens the Cobalt field and shop','Opens Cobalt this run. Its pyramid guard must still be defeated before mining; buying access never bypasses combat.',144,1,nil,'Cobalt'),
 item('ruby_pack_speed','Ruby','Fast pack reveal','2× faster card reveal','Halves the reveal and stagger of your three saved cards. Does not change prices, odds, saved choices or network/save time. You still choose one.',48,1,{packSpeed=1}),
 item('ruby_rotors','Ruby','Faster drones','+25% flight speed per level','Faster travel and courier trips, with the original eased arrival. Adds to speed cards up to the existing 3× flight cap.',36,2,{speed=.25}),
 item('cobalt_violet','Cobalt','Unlock Violet','Opens the Violet field and shop','Opens Violet this run. Its stronger guards remain a separate fleet challenge.',180,1,nil,'Violet'),
 item('cobalt_orbital','Cobalt','Orbital laser','Strike the biggest ready rock','Unlocks a mining ability. Charge above a cleared field, then automatically melt its biggest ready rock over four seconds. Server cooldown and field limits apply.',60,1,{orbitalLaser=1}),
 item('cobalt_pack_discount','Cobalt','Rich extraction','+25% ore yield per level','Every mining drone recovers 25% more ore per level. Stacks with cards up to double yield. Existing levels of the old pack discount carry over.',45,2,{yield=.25,packDiscount=.15}),
 item('cobalt_relay','Cobalt','Split beam','Deal 15% damage to a nearby rock','Splits 15% of a mining tick into one eligible nearby crystal. Stacks with fork cards up to the existing 20% fork cap; no recursive hits.',75,1,{fork=.15}),
 item('violet_emerald','Violet','Unlock Emerald','Opens the Emerald field and shop','Opens the deepest field this run. Its guards and harder crystals require a developed fleet.',240,1,nil,'Emerald'),
 item('violet_scrap','Violet','Scrap-bot swarm','Deploy mining bots for 10s','Unlocks a short-lived mining ability. A miniature swarm works on ready rocks in your cleared field for ten seconds, then disappears. No permanent drones are consumed.',80,1,{scrapSwarm=1}),
 item('violet_courier','Violet','Faster couriers','Couriers fly delivery trips 2× faster','Adds 100% courier travel speed, capped with courier cards. Requires a permanent Courier. Couriers collect small real parcels, fly to storage and return.',48,1,{fullAuto=1}),
 item('emerald_orbital_cycle','Emerald','Rapid orbital laser','Orbital strike every 30s','A complete orbital ability, usable without another upgrade. Charge and automatically strike the biggest ready rock. Cleared-field gates still apply.',80,1,{orbitalLaser=1,orbitalCycle=1}),
 item('emerald_relay','Emerald','Wide split beam','Deal 20% damage within 12 studs','A complete mining behavior: split 20% damage into one eligible nearby crystal within 12 studs. Works without Beam relay. Does not increase command radius or recurse.',60,1,{fork=.20,forkRange=6}),
 item('quartz_miner_focus','Quartz','Faster miner laser','Half the laser warmup for Miners','Striker/Miner hardware only: adds 100% of base startup rate, halving laser warmup on its own. Stacks with startup cards; does not accelerate travel, breaker windup or healing.',35,1,{startup=1},nil,'Striker'),
 item('ruby_courier_hold','Ruby','Bigger courier loads','Couriers carry 32 ore per trip','Courier hardware carries up to 32 real ore instead of 8 per trip. It collects from your backpack, flies to orbital storage, then returns. Requires a Courier; resets on prestige.',55,1,{courierCapacity=3},nil,'Courier'),
 item('ruby_breaker_head','Ruby','Stronger breaker','+80% geode damage for Breakers','Charger/Breaker hardware only: +80% damage against geode shells and cores. Its windup, physical dive and recovery still happen.',65,1,{geode=.8},nil,'Charger'),
 item('cobalt_scout_memory','Cobalt','Faster planting','Cultivators plant every 2.5s','Cultivator hardware only: halves planting cooldown from 5 to 2.5 seconds. Requires an empty rock slot, a depleted-rock replacement and a cleared field. Preserves rock health, yield and two-second growth.',50,1,{scanDuration=1},nil,'Dart'),
 item('violet_repair_kit','Violet','Stronger repairs','Healers repair 20 hull per pulse','Medic/Healer hardware only: restores 20 instead of 10 hull every two seconds. Keeps the existing healer flight and attached repair beam.',65,1,{healPower=1},nil,'Medic'),
 item('emerald_swarm_bay','Emerald','Bigger swarms','Fabricators deploy 2 extra bots','Scrapper hardware only: six bots per ten-second deployment instead of four. Same shared saved cooldown; no permanent drone is consumed.',85,1,{scrapBots=2},nil,'Scrapper'),
 item('emerald_pack_speed','Emerald','Rapid pack reveal','4× faster card reveal','Four times the original reveal speed on its own. Does not require the Ruby upgrade. Every offer still has three saved choices and explicit selection; reveal speed caps at 4×.',100,1,{packSpeed=2}),
}
S.BY_ID={};for _,entry in ipairs(S.CATALOG) do S.BY_ID[entry.id]=entry end
local function integer(n) return type(n)=='number' and n==n and n>=0 and n<1e14 and n%1==0 end
function S.fresh(run)
 run.resources={}
 run.wallet={};for _,key in ipairs(S.ORDER) do run.wallet[key]=0 end
 run.shops={Quartz=true};run.shopLevels={}
end
function S.validate(run)
 if type(run.wallet)~='table' or type(run.shops)~='table' or type(run.shopLevels)~='table' then return false,'Missing mineral shop state' end
 for _,key in ipairs(S.ORDER) do if not integer(run.wallet[key]) then return false,'Invalid '..key..' balance' end end
 for key in pairs(run.wallet) do if not S.COLORS[key] then return false,'Unknown currency' end end
 if type(run.resources)~='table' then return false,'Missing sale resources' end
 for key,n in pairs(run.resources) do if not Workshop.RESOURCE_NAMES[key] or not integer(n) then return false,'Invalid sale resource' end end
 if run.shops.Quartz~=true then return false,'Quartz shop missing' end
 for key,value in pairs(run.shops) do if not S.COLORS[key] or value~=true then return false,'Invalid shop unlock' end end
 local locked=false
 for _,key in ipairs(S.ORDER) do if not run.shops[key] then locked=true elseif locked then return false,'Disconnected shop progression' end end
 for id,n in pairs(run.shopLevels) do
  local entry=S.BY_ID[id]
  if not entry or not integer(n) or n>entry.max or not run.shops[entry.shop] then return false,'Invalid shop level' end
  if n>0 and entry.unlock and not run.shops[entry.unlock] then return false,'Missing purchased shop' end
 end
 return true
end
function S.effects(p,role)
 local effects={}
 for id,n in pairs(p.run.shopLevels or {}) do
  local entry=S.BY_ID[id]
  if entry and (not entry.role or entry.role==role) then for key,value in pairs(entry.effects) do effects[key]=(effects[key] or 0)+n*value end end
 end
 return effects
end
function S.abilityUnlocked(p,kind,extra)
 local key=kind=='Orbital' and 'orbitalLaser' or 'scrapSwarm'
 if (S.effects(p)[key] or 0)>0 or (extra and (extra.effects[key] or 0)>0) then return true end
 for _,c in ipairs(p.run.cards) do if (c.effects[key] or 0)>0 then return true end end
 for _,d in ipairs(p.activeFleet or p.fleet) do if d.role==(kind=='Orbital' and 'Orbiter' or 'Scrapper') then return true end end
 return false
end
function S.packSpeed(p) return 2^math.min(2,S.effects(p).packSpeed or 0) end
function S.cost(entry,level) return math.floor(entry.cost*2^(level or 0)) end
function S.balance(p,key) return (p.run.wallet or {})[key] or 0 end
function S.unlocked(p,key) return p.run.shops and p.run.shops[key]==true end
local capped={
 quartz_power={'mining',3},ruby_rotors={'speed',2},cobalt_pack_discount={'yield',1},
 cobalt_relay={'fork',.2,miner=true},emerald_relay={'forkRange',6,miner=true},violet_courier={'fullAuto',2,role='Courier'},
 ruby_breaker_head={'geode',.8,role='Charger'},
}
local function roleOf(d)
 local role=d.role or d.type
 return ({Blue='Striker',Red='Charger',Green='Medic'})[role] or role
end
local function hasRoom(p,fleet,key,limit,role)
 for _,d in ipairs(fleet) do
  local actual=roleOf(d)
  local support=actual=='Dart' or actual=='Courier' or actual=='Medic' or actual=='Orbiter' or actual=='Scrapper'
  if (not role or actual==role) and not (support and (key=='mining' or key=='yield')) then
   local effects=S.effects(p,actual);local amount=effects[key] or 0
   for _,c in ipairs(p.run.cards) do
    if c.scope=='Fleet' or c.scope=='Tradeoff' or (c.scope=='Individual' and c.targetDroneId==d.id)
     or (c.scope=='Color' and c.type==d.type) or (c.scope=='Player' and key=='fullAuto' and actual=='Courier') then
     amount+=c.effects[key] or 0
    end
   end
   if amount<limit-1e-8 then return true end
  end
 end
 return false
end
function S.reason(p,entry,context)
 if not S.unlocked(p,entry.shop) then return 'Unlock '..entry.shop..' first' end
 local fleet=(context and context.fleet) or p.activeFleet or p.fleet
 if entry.id=='cobalt_orbital' and S.abilityUnlocked(p,'Orbital') then return 'Orbital laser already installed' end
 if entry.id=='violet_scrap' and S.abilityUnlocked(p,'Scrap') then return 'Scrap swarm already installed' end
 if entry.id=='ruby_pack_speed' and S.packSpeed(p)>=2 then return 'Pack reveal already accelerated' end
 if entry.id=='emerald_pack_speed' and S.packSpeed(p)>=4 then return 'Pack reveal already at full speed' end
 if entry.id=='quartz_scanner' then for _,c in ipairs(p.run.cards) do if (c.effects.plotAuto or 0)>0 then return 'Automatic targeting already installed' end end end
 if entry.id=='quartz_backpack' then
  local capacity=S.effects(p).capacity or 0
  for _,c in ipairs(p.run.cards) do capacity=capacity+(c.effects.capacity or 0) end
  if capacity>=2 then return 'Backpack already at 120 ore' end
 end
 if entry.role then
  local found=false
  for _,d in ipairs(fleet) do if roleOf(d)==entry.role then found=true;break end end
  local names={Striker='Miner',Charger='Breaker',Dart='Grower',Medic='Healer',Scrapper='Swarm Fabricator'}
  if not found then return 'Requires a '..(names[entry.role] or entry.role) end
 end
 if entry.id=='violet_courier' then
  local found=false;for _,d in ipairs(fleet) do if roleOf(d)=='Courier' then found=true;break end end
  if not found then return 'Requires a Courier drone' end
 end
 local cap=capped[entry.id]
 if cap then
  if cap.miner then
   local found=false;for _,d in ipairs(fleet) do if roleOf(d)=='Striker' then found=true;break end end
   if not found then return 'Requires a Miner' end
  end
  if not hasRoom(p,fleet,cap[1],cap[2],cap.miner and 'Striker' or cap.role)
   and not (entry.id=='emerald_relay' and hasRoom(p,fleet,'fork',.20,'Striker')) then return 'Already at the upgrade cap' end
 end
 return nil
end
function S.oreValue(prices,material)
 local _,cargoValue=Workshop.crystalCargo(material)
 if cargoValue then return cargoValue end
 local tier=Workshop.CRYSTAL_BY_MATERIAL[material]
 return tier and material~='Quartz' and tier.value or (prices and prices[material])
end
function S.quartzValue(material)
 local _,value=Workshop.crystalCargo(material)
 local tier=Workshop.CRYSTAL_BY_MATERIAL[material]
 return value or (tier and tier.value)
end
-- Validate the complete mixed bag before touching any balance.
function S.deposit(run,bag)
 local deposit,resources={},{}
 for key,n in pairs(bag) do
  local quartz=S.quartzValue(key)
  if (not quartz and not S.COLORS[key]) or not integer(n) then return false,'Invalid mineral deposit' end
  local currency=quartz and 'Quartz' or key
  deposit[currency]=(deposit[currency] or 0)+n*(quartz or 1)
  local item=Workshop.saleItem(key)
  if item then
   resources[item.resource]=(resources[item.resource] or 0)+item.dust*n
   resources.Stone=(resources.Stone or 0)+item.stoneUnits*n
  end
 end
 for key,n in pairs(deposit) do
  if not integer(run.wallet[key]+n) then return false,'Invalid mineral deposit' end
 end
 for key,n in pairs(resources) do
  if not integer((run.resources[key] or 0)+n) then return false,'Resource limit exceeded' end
 end
 for key,n in pairs(deposit) do run.wallet[key]+=n end
 for key,n in pairs(resources) do run.resources[key]=(run.resources[key] or 0)+n end
 return true,deposit.Quartz or 0,resources
end
function S.buy(p,id,level,tx,expectedRun,context)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Shop' and receipt.id==tx then
   if receipt.result.id~=id or receipt.result.runId~=expectedRun then return false,'Transaction ID already used' end
   return true,receipt.result
  end
 end
 local entry=type(id)=='string' and S.BY_ID[id]
 if not entry then return false,'Unknown upgrade' end
 if not context or context.shop~=entry.shop or context.atShop~=true or context.activeEncounter then return false,'Visit this shop outside combat' end
 local why=S.reason(p,entry,context);if why then return false,why end
 local owned=p.run.shopLevels[id] or 0
 if not integer(level) or level~=owned then return false,'Price changed; refresh the shop' end
 if owned>=entry.max or (entry.unlock and S.unlocked(p,entry.unlock)) then return false,'Already complete' end
 local cost=S.cost(entry,owned)
 if S.balance(p,entry.shop)<cost then return false,'Need '..cost..' '..entry.shop end
 p.run.wallet[entry.shop]=p.run.wallet[entry.shop]-cost;p.run.shopLevels[id]=owned+1
 if entry.unlock then p.run.shops[entry.unlock]=true end
 local result={id=id,level=owned+1,currency=entry.shop,cost=cost,runId=p.run.id}
 table.insert(p.receipts,{operation='Shop',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
-- Gear: permanent upgrades bought with money (owner, Nov 25: "table the cards
-- for now and get an amazing shop ui going"). Levels live on the profile
-- (p.gear) and survive prestige. Each level costs more; each one is felt in
-- the dig loop: the vacuum, the gem rope, the crew's drills, plot size and
-- what a sale pays. value(level) is the stat at that level.
S.GEAR_TABS={'Vacuum','Crew'}
S.GEAR={
 -- (Turbo Suction is off the shelf: the vacuum takes rock at its old, full
 -- speed again. Kept so saved levels still load.)
 {id='suction',tab='Vacuum',hidden=true,title='Turbo Suction',blurb='Rock goes in faster',stat='Suction',unit='/s',icon='suction',color={255,96,132},max=5,cost=60,growth=2.2,value=function(l) return 3+l end},
 -- A new player's starter miners, one at a time (owner, Nov 27: "once you
 -- fill your two cell backpack, you can buy your first drone in the shop,
 -- which is super cheap"). Only profiles made since then (p.newStart) see
 -- it; older saves already fly their whole starter crew. value = miners out.
 -- (Dec 3, the intro: a new start's miners come as Mining Shells from the
 -- shell shop, S.STOCK's first line, priced by this entry; off the grid.)
 {id='miner',tab='Vacuum',hidden=true,title='Mining Drone',blurb='A drone that digs beside you',stat='Drones',unit='',icon='drill',color={86,190,255},max=4,cost=10,growth=6,value=function(l) return l end,show=function(p) return p and p.newStart==true end},
 -- Owner, Dec 1: "there should be an upgrade that makes it so you can dig to
 -- the next layer (you start at only the top)". value = the deepest layer
 -- your pickaxe and crew cut (DigCube.LAYERS is 4, so three levels). Deeper
 -- rock pays more and holds the better gems. Items still blast any depth.
 {id='depth',tab='Vacuum',title='Deep Dig',blurb='Dig one layer deeper',stat='Depth',unit=' layers',icon='drill',color={255,150,60},max=3,cost=150,growth=4,value=function(l) return 1+l end},
 {id='backpack',tab='Vacuum',title='Big Backpack',blurb='Carry more rock per trip',stat='Bag',unit='',icon='backpack',color={150,110,255},max=20,cost=80,growth=1.5,value=function(l) return 300+100*l end},
 {id='reach',tab='Vacuum',title='Long Nozzle',blurb='Your vacuum reaches further',stat='Reach',unit=' studs',icon='reach',color={64,196,222},max=5,cost=40,growth=2.15,value=function(l) return 18+3*l end},
 {id='mouth',tab='Vacuum',title='Wide Mouth',blurb='A wider suction cone',stat='Cone',unit='°',icon='mouth',color={124,214,96},max=4,cost=70,growth=2.3,value=function(l) return 60+10*l end},
 {id='rope',tab='Vacuum',title='Long Rope',blurb='Lasso gems from further away',stat='Lasso',unit=' studs',icon='rope',color={232,170,92},max=4,cost=110,growth=2.4,value=function(l) return 16+5*l end},
 -- The endless ladder (owner, Dec 3: "work on endless ladder";
 -- docs/FINAL_LOOP.md 4.1). Bee Swarm's money never runs out of things to
 -- buy; here everything once maxed at about $58,000. The crew, Sharp Drills,
 -- Appraiser and Big Backpack now run to 20-30 levels on a gentle growth, so
 -- each level is a small step and the top costs tens of millions; deeper
 -- rings pay more for rock (DigCube.RING_PAY) so the income keeps up.
 -- More miners (owner, Dec 1: drone count opens the ore rings,
 -- DigCube.RING_DRONES). Each level adds a permanent mining drone to the
 -- fleet (Server scene.buyGear, Profile.addMiner).
 {id='crew',tab='Crew',title='Mining Drone',blurb='Another drone that digs beside you',stat='Extra miners',unit='',icon='drill',color={86,190,255},max=26,cost=400,growth=1.42,value=function(l) return l end},
 {id='drill',tab='Crew',title='Sharp Drills',blurb='Your crew digs faster',stat='Dig speed',unit='%',icon='drill',color={242,120,84},max=30,cost=90,growth=1.55,value=function(l) return 100+20*l end},
 {id='rotors',tab='Crew',title='Fast Rotors',blurb='Drones fly faster',stat='Speed',unit='%',icon='rotors',color={90,200,255},max=8,cost=120,growth=2,value=function(l) return 100+15*l end},
 {id='plot',tab='Crew',title='Big Plots',blurb='Your crew digs a wider patch',stat='Plot',unit=' studs',icon='plot',color={166,122,232},max=6,cost=220,growth=2.2,value=function(l) return 48+8*l end},
 -- Owner, Nov 26: the old plot marker "is then going to be a later gear
 -- upgrade for javelin shovel where you throw it and have to pick it up to
 -- start mining again, but it lets your drones get a head start". value is
 -- how far it can be thrown (CrewView; the server allows DigCube.PLOT.throw).
 {id='javelin',tab='Crew',title='Javelin Pickaxe',blurb='Throw it, the crew starts first',stat='Throw',unit=' studs',icon='plot',color={255,0,0},max=1,cost=450,growth=1,value=function(l) return l>0 and 46 or 0 end},
 {id='appraise',tab='Crew',title='Appraiser',blurb='Every sale pays more',stat='Sale bonus',unit='%',icon='coin',color={255,196,64},max=30,cost=150,growth=1.55,value=function(l) return 10*l end},
 -- Automation drones (owner, Nov 26; server Helpers). Everyone starts with
 -- one vacuum drone (value = 1 + level); sellers and chargers are bought.
 {id='vacbot',tab='Crew',title='Vacuum Drone',blurb='Another drone that vacuums rock for you',stat='Vacuum drones',unit='',icon='suction',color={124,214,96},max=2,cost=300,growth=3,value=function(l) return 1+l end},
 {id='seller',tab='Crew',title='Seller Drone',blurb='Another drone that hooks full cells out of your bag and sells them',stat='Sellers',unit='',icon='coin',color={255,196,64},max=3,cost=240,growth=3.2,value=function(l) return 1+l end},
 {id='charger',tab='Crew',title='Charger Drone',blurb='Cables sleeping drones and charges them fast',stat='Chargers',unit='',icon='rotors',color={90,200,255},max=2,cost=420,growth=3,value=function(l) return l end},
 -- The item loop (Items, docs/ITEM_LOOP.md): a research shell holds one source
 -- from a geode and drops you its item every minute. One is free (value =
 -- 1 + level); it only works once you have pulled a formula for it.
 {id='research',tab='Crew',title='Research Shell',blurb='Another drone that copies a formula into items for you',stat='Research shells',unit='',icon='rotors',color={120,220,90},max=3,cost=500,growth=3,value=function(l) return 1+l end},
}
-- Ladders of named things (owner, Dec 3: "there are basically infinite things
-- to buy in beeswarm. our game is stagnant"). Each step is its own purchase,
-- one level, sold at the tools stand (tab Vacuum) in order: the stand shows
-- the next one and, greyed, the one after it (S.lineShown); a step can only
-- be bought once the one before it is owned (`after`, S.gearLocked).
-- Pickaxes: power multiplies every blow (fewer blows a cell); shape is what
-- else a breaking blow takes with it (Server scene.pickShape: 'one', a
-- 'cross' of four, a 'ring' of eight, 'wide' two rings); every `every`th
-- cell you break bursts: the rock within `burst` studs goes with it.
S.PICKS={
 {title='Copper Pick',price=250,power=1.5,shape='one',color={214,128,76}},
 {title='Iron Pick',price=1500,power=2,shape='cross',color={168,176,188}},
 {title='Amber Pick',price=8000,power=2.5,shape='cross',every=12,burst=9,color={255,170,60}},
 {title='Ruby Pick',price=40000,power=3,shape='ring',every=10,burst=10,color={226,75,112}},
 {title='Cobalt Pick',price=200000,power=3.5,shape='ring',every=10,burst=12,color={89,150,234}},
 {title='Violet Pick',price=1000000,power=4,shape='ring',every=8,burst=13,color={166,115,217}},
 {title='Emerald Pick',price=5000000,power=5,shape='wide',every=8,burst=14,color={70,184,139}},
 {title='Diamond Pick',price=25000000,power=6,shape='wide',every=6,burst=15,color={150,230,255}},
 {title='Prism Pick',price=125000000,power=7,shape='wide',every=6,burst=17,color={255,120,220}},
 {title='Star Pick',price=600000000,power=8,shape='wide',every=4,burst=19,color={255,230,90}},
}
-- Boots: walk faster (studs a second on top of 16).
S.BOOTS={
 {title='Trail Boots',price=300,speed=3,color={176,132,92}},
 {title='Hiking Boots',price=2500,speed=6,color={120,160,90}},
 {title='Climbing Boots',price=20000,speed=9,color={90,140,200}},
 {title='Runner Boots',price=150000,speed=12,color={255,120,80}},
 {title='Rocket Boots',price=1200000,speed=16,color={255,84,92}},
 {title='Comet Boots',price=10000000,speed=20,color={190,150,255}},
}
local SHAPE_WORD={one='one cell',cross='a cross',ring='a ring',wide='two rings'}
S.LINES={pick={},boots={}}
for i,k in ipairs(S.PICKS) do
 local prev=S.PICKS[i-1]
 local words=k.power..'x power, breaks '..SHAPE_WORD[k.shape]..(k.every and (', every '..k.every..'th bursts') or '')
 local e={id='pick'..i,tab='Vacuum',line='pick',step=i,after=i>1 and 'pick'..(i-1) or nil,title=k.title,blurb=words,stat='Power',unit='x',icon='drill',
  color=k.color,max=1,cost=k.price,growth=1,value=function(l) return l>0 and k.power or (prev and prev.power or 1) end,pick=k}
 table.insert(S.LINES.pick,e);table.insert(S.GEAR,e)
end
for i,k in ipairs(S.BOOTS) do
 local prev=S.BOOTS[i-1]
 local e={id='boots'..i,tab='Vacuum',line='boots',step=i,after=i>1 and 'boots'..(i-1) or nil,title=k.title,blurb='Walk '..(16+k.speed)..' studs a second',
  stat='Speed',unit='',icon='rotors',color=k.color,max=1,cost=k.price,growth=1,value=function(l) return 16+(l>0 and k.speed or (prev and prev.speed or 0)) end,boots=k}
 table.insert(S.LINES.boots,e);table.insert(S.GEAR,e)
end
S.GEAR_BY_ID={};for _,entry in ipairs(S.GEAR) do S.GEAR_BY_ID[entry.id]=entry end
-- How far along a ladder p is (its steps owned in a row from the first).
function S.lineOwned(p,line)
 local n=0
 for i,e in ipairs(S.LINES[line]) do if S.gearLevel(p,e.id)>=1 then n=i else break end end
 return n
end
-- The best step owned (nil before the first).
function S.lineBest(p,line)
 local n=S.lineOwned(p,line)
 return n>0 and S.LINES[line][n] or nil
end
-- The pickaxe in hand: its power, shape and burst (the bare pick: 1x, one cell).
S.BARE_PICK={title='Pickaxe',power=1,shape='one'}
function S.pick(p) local e=S.lineBest(p,'pick');return e and e.pick or S.BARE_PICK end
function S.bootSpeed(p) local e=S.lineBest(p,'boots');return e and e.boots.speed or 0 end
-- The stand shows a ladder's next step and the one after it (greyed), and
-- the last once all are owned.
function S.lineShown(entry,p)
 local n=S.lineOwned(p,entry.line);local last=#S.LINES[entry.line]
 return entry.step==n+1 or entry.step==n+2 or (n==last and entry.step==last)
end
function S.gearLocked(p,entry) return entry.after~=nil and S.gearLevel(p,entry.after)<1 end
-- Whether a profile sees a gear entry in the shop.
-- (Shells are sold at the Stock Shop now, S.STOCK below, not on the grid.)
function S.gearShown(entry,p)
 if entry.hidden or entry.stock or (entry.show~=nil and not entry.show(p)) then return false end
 if entry.line then return S.lineShown(entry,p or {}) end
 return true
end
function S.gearLevel(p,id) local g=p and p.gear;local n=type(g)=='table' and g[id];return type(n)=='number' and n or 0 end
function S.gearPrice(entry,level) return math.floor(entry.cost*entry.growth^(level or 0)/5+.5)*5 end
function S.gearValue(p,id) local e=S.GEAR_BY_ID[id];return e.value(math.min(e.max,S.gearLevel(p,id))) end
function S.validateGear(g)
 if g==nil then return true end
 if type(g)~='table' then return false,'Invalid gear' end
 for id,n in pairs(g) do local e=S.GEAR_BY_ID[id]
  if not e or type(n)~='number' or n%1~=0 or n<0 or n>e.max then return false,'Invalid gear level' end
 end
 return true
end
-- count: how many levels to buy in one go (1 for "1x", the max for "MAX");
-- it stops at the first level the wallet cannot cover, and needs at least one.
function S.buyGear(p,id,level,tx,expectedRun,count)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Gear' and receipt.id==tx then
   if receipt.result.id~=id then return false,'Transaction ID already used' end
   return true,receipt.result
  end
 end
 local entry=type(id)=='string' and S.GEAR_BY_ID[id]
 if not entry or entry.hidden or entry.stock then return false,'Unknown upgrade' end
 if entry.show and not entry.show(p) then return false,'Unknown upgrade' end
 if S.gearLocked(p,entry) then return false,'Buy the '..S.GEAR_BY_ID[entry.after].title..' first' end
 p.gear=type(p.gear)=='table' and p.gear or {}
 local owned=S.gearLevel(p,id)
 if not integer(level) or level~=owned then return false,'Price changed; refresh the shop' end
 if owned>=entry.max then return false,'Already maxed' end
 count=integer(count) and math.clamp(count,1,entry.max) or 1
 local first=S.gearPrice(entry,owned)
 if S.balance(p,'Quartz')<first then return false,'Need $'..first end
 local cost,bought=0,0
 while bought<count and owned+bought<entry.max do
  local price=S.gearPrice(entry,owned+bought)
  if S.balance(p,'Quartz')-cost<price then break end
  cost+=price;bought+=1
 end
 p.run.wallet.Quartz-=cost;p.run.credits=p.run.wallet.Quartz;p.gear[id]=owned+bought
 local result={id=id,level=owned+bought,levels=bought,cost=cost,title=entry.title,runId=p.run.id}
 table.insert(p.receipts,{operation='Gear',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
-- The Stock Shop (owner, Nov 29: "now that drone shells are deterministic.
-- the player needs a way to .... get them. taking the route of grow a
-- garden, there is a stock shop that updates every 10 mins"). Shells are
-- bought here, not on the Gear grid. Every STOCK_EVERY seconds of real time
-- the shelf restocks; what is on it comes only from the round's number
-- (os.time() // STOCK_EVERY), so every server, and every client, shows the
-- same shelf with nothing sent or saved. Each line is rolled: in stock at
-- all (chance), and how many (qty). The amount is per player: what one
-- player buys never empties another's shelf. A shell bought raises the same
-- Gear level it always did (`gear`), so bodies, saves and the per-kind cap
-- (that entry's max) carry on unchanged.
S.STOCK_EVERY=600
S.STOCK_SALT=29112026
-- Rarest last. tier: its rarity, an index into STOCK_TIERS (the first four
-- of OreMods.TIERS: odds wear their rarity's colour).
-- (Dec 3, the intro; owner: "each next shell in the shell shop is bought
-- with money, so they are greyed out and not overwhelming".) The first line,
-- the Mining Shell, is a new start's only (`starter`): always there, priced
-- by the `miner` Gear entry ($10, $60 ...), never on the rolled shelf. For a
-- new start the shells open in this order, each once you own one of the
-- shell before it (stockLocked).
S.STOCK={
 {id='Mining',gear='miner',title='Mining Shell',blurb='Digs the rock beside you',price=10,starter=true,tier=1},
 {id='Vacuum',gear='vacbot',title='Vacuum Shell',blurb='Vacuums rock into your bag',price=300,chance=.85,qty={1,3},tier=1},
 {id='Seller',gear='seller',title='Seller Shell',blurb='Carries full cells to the counter',price=240,chance=.7,qty={1,2},tier=2},
 {id='Charger',gear='charger',title='Charger Shell',blurb='Cables sleeping drones to charge',price=420,chance=.4,qty={1,2},tier=3},
 {id='Research',gear='research',title='Research Shell',blurb='Copies a formula into items',price=500,chance=.25,qty={1,1},tier=4},
}
S.STOCK_TIERS={{name='Common',color={255,255,255}},{name='Uncommon',color={96,232,110}},{name='Rare',color={76,182,255}},{name='Epic',color={184,110,255}}}
S.STOCK_BY_ID={};for _,line in ipairs(S.STOCK) do S.STOCK_BY_ID[line.id]=line;S.GEAR_BY_ID[line.gear].stock=line.id end
function S.stockRound(t) return math.floor((t or os.time())/S.STOCK_EVERY) end
-- Seconds until the next restock at time t.
function S.stockLeftIn(t) return S.STOCK_EVERY-(t%S.STOCK_EVERY) end
-- The shelf of round `round`: {[id]=qty} (0: not in stock). Never empty:
-- a round that rolls nothing has one of the first line.
local shelfCache={}
function S.stockShelf(round)
 local hit=shelfCache[round]
 if hit then return hit end
 local R=Random.new(round*7919+S.STOCK_SALT)
 local shelf,any={},false
 for _,line in ipairs(S.STOCK) do
  local n=0
  if not line.starter and R:NextNumber()<line.chance then n=R:NextInteger(line.qty[1],line.qty[2]) end
  shelf[line.id]=n;any=any or n>0
 end
 if not any then shelf.Vacuum=1 end
 table.clear(shelfCache);shelfCache[round]=shelf
 return shelf
end
-- Bought this round, per line (profile.stock = {round, bought}).
function S.stockBought(p,round,id)
 local s=p and p.stock
 if type(s)~='table' or s.round~=round or type(s.bought)~='table' then return 0 end
 return tonumber(s.bought[id]) or 0
end
-- Whether profile p sees line `line` (the Mining Shell: new starts only).
function S.stockShown(p,line)
 return not line.starter or (p~=nil and p.newStart==true)
end
-- A line's price for p (the Mining Shell climbs with each one bought).
function S.stockPrice(p,line)
 if line.starter then return S.gearPrice(S.GEAR_BY_ID[line.gear],S.gearLevel(p,line.gear)) end
 return line.price
end
-- A new start meets the shells one at a time: a line is locked until you
-- own one of the line before it.
function S.stockLocked(p,id)
 if not (p and p.newStart==true) then return false end
 for i,line in ipairs(S.STOCK) do
  if line.id==id then
   local before=S.STOCK[i-1]
   return before~=nil and S.gearLevel(p,before.gear)<1
  end
 end
 return false
end
-- What profile p can still buy of line `id` this round, and why not.
function S.stockLeft(p,round,id)
 local line=S.STOCK_BY_ID[id]
 if not line then return 0,'Unknown' end
 if not S.stockShown(p,line) then return 0,'Not in stock' end
 if S.stockLocked(p,id) then return 0,'Locked' end
 if line.starter then
  local entry=S.GEAR_BY_ID[line.gear]
  local room=math.min(entry.max,tonumber(p.starterDrones) or entry.max)-S.gearLevel(p,line.gear)
  if room<=0 then return 0,'You have the most' end
  return room,nil
 end
 local left=math.max(0,(S.stockShelf(round)[id] or 0)-S.stockBought(p,round,id))
 if left<=0 then return 0,(S.stockShelf(round)[id] or 0)>0 and 'Sold out' or 'Not in stock' end
 local entry=S.GEAR_BY_ID[line.gear]
 local room=entry.max-S.gearLevel(p,line.gear)
 if room<=0 then return 0,'You have the most' end
 return math.min(left,room),nil
end
function S.validateStock(s)
 if s==nil then return true end
 if type(s)~='table' or not integer(s.round) or type(s.bought)~='table' then return false,'Invalid stock' end
 for id,n in pairs(s.bought) do if not S.STOCK_BY_ID[id] or not integer(n) or n>99 then return false,'Invalid stock count' end end
 return true
end
-- One shell from the shelf. `round` is the server's own (the client's
-- must match it: a purchase sent just before a restock is refused).
function S.buyStock(p,id,round,seenRound,tx,expectedRun)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Stock' and receipt.id==tx then
   if receipt.result.id~=id then return false,'Transaction ID already used' end
   return true,receipt.result
  end
 end
 local line=type(id)=='string' and S.STOCK_BY_ID[id]
 if not line then return false,'Unknown shell' end
 if seenRound~=round then return false,'Restocked; look again' end
 local left,why=S.stockLeft(p,round,id)
 if left<1 then return false,why end
 local price=S.stockPrice(p,line)
 if S.balance(p,'Quartz')<price then return false,'Need $'..price end
 p.gear=type(p.gear)=='table' and p.gear or {}
 if type(p.stock)~='table' or p.stock.round~=round then p.stock={round=round,bought={}} end
 p.stock.bought[id]=(tonumber(p.stock.bought[id]) or 0)+1
 p.run.wallet.Quartz-=price;p.run.credits=p.run.wallet.Quartz
 p.gear[line.gear]=S.gearLevel(p,line.gear)+1
 local result={id=id,gear=line.gear,level=p.gear[line.gear],cost=price,title=line.title,round=round,runId=p.run.id}
 table.insert(p.receipts,{operation='Stock',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
return S
