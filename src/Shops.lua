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
 -- (Dec 4 night: drones and their shells are bought apart, S.STOCK. `ball`
 -- counts the bare drones bought and `mshell` the Mining Shells, each its own
 -- price ladder; `miner` is now how many of a new start's starter miners
 -- have been given a Mining Shell and fly.)
 -- (Dec 6, the progression rework: 1.8 a drone, was 1.9, so the 25th and
 -- 30th drones cost what the Master Shop's things do: see S.STORES.)
 {id='ball',tab='Vacuum',hidden=true,title='Drone',blurb='A bare drone',stat='Drones',unit='',icon='drill',color={174,170,165},max=32,cost=10,growth=1.8,soft=24,softGrowth=1.5,value=function(l) return l end,show=function() return false end},
 -- (Owner, Dec 8: "Yes, soften it". After the 25th Drone each costs 1.5
 -- times the last, not 1.8: the 26th to the 30th, the cores Diamond ground
 -- takes, were $538M together at the Master Shop's income, about five times
 -- the wait of any gate before; now about $265M. The first 25 are as they were.)
 {id='mshell',tab='Vacuum',hidden=true,title='Mining Shell',blurb='Digs the rock beside you',stat='Shells',unit='',icon='drill',color={86,190,255},max=60,cost=15,growth=1.6,value=function(l) return l end,show=function() return false end},
 {id='miner',tab='Vacuum',hidden=true,title='Mining Drone',blurb='A drone that digs beside you',stat='Drones',unit='',icon='drill',color={86,190,255},max=4,cost=10,growth=6,value=function(l) return l end,show=function(p) return p and p.newStart==true end},
 -- Owner, Dec 1: "there should be an upgrade that makes it so you can dig to
 -- the next layer (you start at only the top)". value = the deepest layer
 -- your pickaxe and crew cut (DigCube.LAYERS is 4, so three levels). Deeper
 -- rock pays more and holds the better gems. Items still blast any depth.
 {id='depth',hidden=true,tab='Vacuum',title='Deep Dig',blurb='Dig one layer deeper',stat='Depth',unit=' layers',icon='drill',color={255,150,60},max=3,cost=150,growth=4,value=function(l) return 1+l end},
 {id='backpack',hidden=true,tab='Vacuum',title='Big Backpack',blurb='Carry more rock per trip',stat='Bag',unit='',icon='backpack',color={150,110,255},max=20,cost=80,growth=1.5,value=function(l) return 100+100*l end}, -- (value(0) is the starting bag, Cards.BASE_CAPACITY: 300 until Dec 4)
 {id='reach',hidden=true,tab='Vacuum',title='Long Nozzle',blurb='Your vacuum reaches further',stat='Reach',unit=' studs',icon='reach',color={64,196,222},max=5,cost=40,growth=2.15,value=function(l) return 18+3*l end},
 {id='mouth',hidden=true,tab='Vacuum',title='Wide Mouth',blurb='A wider suction cone',stat='Cone',unit='°',icon='mouth',color={124,214,96},max=4,cost=70,growth=2.3,value=function(l) return 60+10*l end},
 -- (The vacuums' streak hold, S.THINGS vac2..4: seconds a vacuum streak
 -- lasts past DigCube.VAC_KEEP between pieces; nothing on the ladder.)
 {id='hold',hidden=true,tab='Vacuum',title='Streak hold',blurb='Your vacuum streak lasts longer',stat='Hold',unit='s',icon='suction',color={64,196,222},max=0,cost=1,growth=1,value=function(l) return 0 end},
 -- (The Filters' stat, S.THINGS sieve1..4: extra dust, percent; nothing on the ladder.)
 {id='sieve',hidden=true,tab='Vacuum',title='Filter',blurb='More dust',stat='Dust',unit='%',icon='suction',color={255,150,90},max=0,cost=1,growth=1,value=function(l) return 0 end},
 -- (The research station's, S.THINGS lab1..4 and rack1..4: its chambers and
 -- its rack, Items.LAB_CHAMBERS and LAB_RACK to start.)
 {id='chamber',hidden=true,tab='Vacuum',title='Research Chamber',blurb='Research more formulas at once',stat='Chambers',unit='',icon='rotors',color={120,220,90},max=0,cost=1,growth=1,value=function(l) return 1 end},
 {id='rack',hidden=true,tab='Vacuum',title='Research Rack',blurb='The station holds more',stat='Rack',unit='',icon='rotors',color={96,220,255},max=0,cost=1,growth=1,value=function(l) return 2 end},
 -- (The zones' teleporters, S.THINGS tele1..5: how many zones' pads, in
 -- zone order, lift you. 0 to start: only the middle pad.)
 {id='pads',hidden=true,tab='Vacuum',title='Teleporters',blurb='Zone pads that lift you',stat='Teleporters',unit='',icon='rotors',color={120,232,164},max=0,cost=1,growth=1,value=function(l) return 0 end},
 -- (Paragliders' stat, S.THINGS glide1: 1 once your drones glide in after you.)
 {id='glider',hidden=true,tab='Crew',title='Paragliders',blurb='Drones glide in after you',stat='Gliders',unit='',icon='rotors',color={110,215,255},max=0,cost=1,growth=1,value=function(l) return 0 end},
 {id='rope',hidden=true,tab='Vacuum',title='Long Rope',blurb='Lasso gems from further away',stat='Lasso',unit=' studs',icon='rope',color={232,170,92},max=4,cost=110,growth=2.4,value=function(l) return 16+5*l end},
 -- The endless ladder (owner, Dec 3: "work on endless ladder";
 -- docs/FINAL_LOOP.md 4.1). Bee Swarm's money never runs out of things to
 -- buy; here everything once maxed at about $58,000. The crew, Sharp Drills,
 -- Appraiser and Big Backpack now run to 20-30 levels on a gentle growth, so
 -- each level is a small step and the top costs tens of millions; deeper
 -- rings pay more for rock (DigCube.RING_PAY) so the income keeps up.
 -- More miners (owner, Dec 1: drone count opens the ore rings,
 -- DigCube.RING_DRONES). Each level adds a permanent mining drone to the
 -- fleet (Server scene.buyGear, Profile.addMiner).
 -- (Owner, Dec 6: "no buying drones in these shops". Off every shelf: a
 -- drone is bought at the Shell Shop, S.STOCK's Drone, and nowhere else.
 -- Kept hidden so saved levels load; the miners it gave stay in the fleet.)
 {id='crew',tab='Crew',hidden=true,title='Mining Drone',blurb='Another drone that digs beside you',stat='Extra miners',unit='',icon='drill',color={86,190,255},max=26,cost=400,growth=1.42,value=function(l) return l end},
 {id='drill',hidden=true,tab='Crew',title='Sharp Drills',blurb='Your crew digs faster',stat='Dig speed',unit='%',icon='drill',color={242,120,84},max=30,cost=90,growth=1.55,value=function(l) return 100+20*l end},
 {id='rotors',hidden=true,tab='Crew',title='Fast Rotors',blurb='Drones fly faster',stat='Speed',unit='%',icon='rotors',color={90,200,255},max=8,cost=120,growth=2,value=function(l) return 100+15*l end},
 {id='plot',hidden=true,tab='Crew',title='Big Plots',blurb='Your crew digs a wider patch',stat='Plot',unit=' studs',icon='plot',color={166,122,232},max=6,cost=220,growth=2.2,value=function(l) return 48+8*l end},
 -- Owner, Nov 26: the old plot marker "is then going to be a later gear
 -- upgrade for javelin shovel where you throw it and have to pick it up to
 -- start mining again, but it lets your drones get a head start". value is
 -- how far it can be thrown (CrewView; the server allows DigCube.PLOT.throw).
 {id='javelin',store='Advanced',slot='Javelin',tab='Crew',title='Javelin Pickaxe',blurb='Throw it, the crew starts first',stat='Throw',unit=' studs',icon='plot',color={255,0,0},max=1,cost=3000,growth=1,value=function(l) return l>0 and 46 or 0 end},
 {id='appraise',hidden=true,tab='Crew',title='Appraiser',blurb='Every sale pays more',stat='Sale bonus',unit='%',icon='coin',color={255,196,64},max=30,cost=150,growth=1.55,value=function(l) return 10*l end},
 -- Automation drones (owner, Nov 26; server Helpers). Everyone starts with
 -- one vacuum drone (value = 1 + level); sellers and chargers are bought.
 {id='vacbot',tab='Crew',title='Vacuum Drone',blurb='Another drone that vacuums rock for you',stat='Vacuum drones',unit='',icon='suction',color={124,214,96},max=2,cost=300,growth=3,value=function(l) return 1+l end},
 {id='seller',tab='Crew',title='Seller Drone',blurb='Another drone that hooks full cells out of your bag and sells them',stat='Sellers',unit='',icon='coin',color={255,196,64},max=3,cost=240,growth=3.2,value=function(l) return 1+l end},
 {id='charger',tab='Crew',title='Charger Drone',blurb='Cables sleeping drones and charges them fast',stat='Chargers',unit='',icon='rotors',color={90,200,255},max=2,cost=420,growth=3,value=function(l) return l end},
 -- The item loop (Items, docs/ITEM_LOOP.md): a research shell holds one source
 -- from a geode and drops you its item every minute. One is free (value =
 -- 1 + level); it only works once you have pulled a formula for it.
 {id='research',tab='Crew',title='Research Shell',blurb='Another drone that copies a formula into items for you',stat='Research shells',unit='',icon='rotors',color={120,220,90},max=3,cost=500,growth=3,value=function(l) return 1+l end},
 -- (Dec 6: the stronger shells, Items.SHELL: bought at the shell shop only.)
 {id='cradle',tab='Crew',title='Cradle Shell',blurb='Carries cells to the counter twice as fast',stat='Cradle shells',unit='',icon='coin',color={255,170,60},max=3,cost=1200,growth=1,value=function(l) return l end},
 {id='visor',tab='Crew',title='Visor Shell',blurb='Vacuums rock twice as fast',stat='Visor shells',unit='',icon='suction',color={96,226,140},max=3,cost=1800,growth=1,value=function(l) return l end},
 {id='split',tab='Crew',title='Split Shell',blurb='Copies a formula twice as fast',stat='Split shells',unit='',icon='rotors',color={150,236,120},max=3,cost=4000,growth=1,value=function(l) return l end},
 {id='shard',tab='Crew',title='Shard Shell',blurb='Vacuums rock four times as fast',stat='Shard shells',unit='',icon='suction',color={60,220,170},max=2,cost=12000,growth=1,value=function(l) return l end},
 -- (Dec 6: the big ball you ride, in place of the hover bike: Shops.RollerMount.)
 {id='roller',tab='Crew',title='Roller Shell',blurb='A big ball drone you ride',stat='Roller shells',unit='',icon='rotors',color={236,236,232},max=1,cost=2500,growth=1,value=function(l) return l end},
}
-- The shops (owner, Dec 3: "rework the shops. taking a page from the
-- beeswarm research ... the items are BOUGHT in the shops and are the
-- upgrades. so there is the basic shop, advanced shop etc. and there are
-- DIFFERENT selections of items in there"; docs/research/beeswarm/6_shops.md,
-- docs/SHOPS.md). Bee Swarm's Noob, Pro and Mountain Top shops are one
-- building in three colours, each opened by a bee count and each selling
-- its own row of named tools, bags and boots: buy one and it is yours,
-- used at once if it beats what you hold. Here four stations on the sky
-- station, opened by drone count like the rings. Every upgrade is a named
-- thing bought once (pickaxes, vacuums, backpacks, boots, drill bits,
-- rotors, scales, lassos, claim stakes, dig tools). No shop sells a drone.
--
-- The ladder (owner, Dec 6: "the second shop should not be 10 drones!
-- rework the whole progression thing"). One number, your drone cores, and
-- one way to raise it: a Drone from the Shell Shop ($10, 1.8 times more
-- each: S.GEAR 'ball'). Something opens every few cores, a shop and then
-- the ground whose dust that shop's better things cost, so the next thing
-- is never far and a shop shows what its ground is for:
--   cores  opens                     that drone costs about
--     0    Basic Shop, Amber ground
--     4    the Merge Machine (Items.MERGE_AT)      $60
--     5    Advanced Shop                           $105
--     8    Ruby ground                             $610
--    12    Quartz ground                           $6,400
--    15    Expert Shop                             $37,000
--    20    Violet ground                           $710,000
--    25    Master Shop                             $13M
--    30    Diamond ground                          $100M (Dec 8: was $250M; 1.5 a Drone past the 25th)
-- (The grounds: DigCube.RING_DRONES. Before: Advanced and Ruby both at 10,
-- Quartz 16, Expert and Violet 24, Master and Diamond 32, so the Advanced
-- Shop's $1,700 Duffel sat behind about $7,000 of drones.) A shop you
-- cannot use does not open: its prompt is off and its kiosk grey until
-- your cores reach it (TutorialView, as the intro shuts buildings).
S.STORES={
 {id='Basic',title='Basic Shop',drones=0,color={92,196,120}},
 {id='Advanced',title='Advanced Shop',drones=5,color={236,186,48}},
 {id='Expert',title='Expert Shop',drones=15,color={150,104,228}},
 {id='Master',title='Master Shop',drones=25,color={40,40,48}},
}
S.STORE_BY_ID={};for i,st in ipairs(S.STORES) do st.index=i;S.STORE_BY_ID[st.id]=st end
-- What a slot is called on the shelf, in shelf order.
-- (Blind playtest, Dec 5: the second order says "Buy a Trench Spade" and it was the
-- last cell of the Basic Shop, below the fold: dig tools, now More Power, sit right
-- after the pickaxes.)
-- (Owner, Dec 6: "the upgrades and models are futuristic! dont do model
-- vacuums. do like vacuum cell ... or like magnetic boots"; "the scale and
-- lassos make no sense, along with magnifiying glass. like why are they old
-- timy". So the things are tech: a Vacuum Cell, Magnetic Boots, a Pocket
-- Scanner, a Tether Reel, Survey Beacons. Ids and numbers are as they were;
-- the slots Scale, Lasso and Stakes are Scanner, Tether and Beacons.)
S.SLOTS={'Pickaxe','Dig tool','Teleporter','Vacuum','Filter','Backpack','Boots','Drill bits','Rotors','Glider','Scanner','Tether','Beacons','Chamber','Rack','Javelin'}
S.SLOT_ORDER={};for i,k in ipairs(S.SLOTS) do S.SLOT_ORDER[k]=i end
-- Pickaxes: power multiplies every blow (fewer blows a cell); shape is what
-- else a breaking blow takes with it (Server scene.pickShape: 'one', a
-- 'cross' of four, a 'ring' of eight, 'wide' two rings); every `every`th
-- cell you break bursts: the rock within `burst` studs goes with it.
-- (Ids pick1..pick10 and boots1..boots6 are kept: saves hold them.)
-- (Dec 8, the pickaxe audit: powers were 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 8
-- against rock that took 2 to 4 blows anywhere. A Copper Pick still took two
-- blows to the soft rock a new player digs, and nothing past 4x was felt.
-- Rock now takes more blows the farther its ground, DigCube.RING_HITS, and
-- each power is set against the ground you are in when you can buy it:
-- Copper one-shots soft Amber rock; a pick bought for its ground breaks
-- that ground's plain rock in one or two blows and the next ground's in
-- two or three; the Star Pick one-shots everything.)
S.PICKS={
 {title='Copper Pick',store='Basic',price=250,power=2,shape='one',color={214,128,76}},
 {title='Iron Pick',store='Basic',price=1500,power=2.5,shape='cross',color={168,176,188}},
 {title='Amber Pick',store='Basic',price=8000,power=3,shape='cross',every=12,burst=9,beat='splinter',color={255,170,60}},
 {title='Ruby Pick',store='Advanced',price=40000,power=4,shape='ring',every=10,burst=11,beat='shock',color={226,75,112}},
 {title='Cobalt Pick',store='Advanced',price=200000,power=5,shape='ring',every=10,burst=13,beat='cross',color={89,150,234}},
 {title='Violet Pick',store='Expert',price=1000000,power=6,shape='ring',every=8,burst=14,beat='spiral',color={166,115,217}},
 {title='Emerald Pick',store='Expert',price=5000000,power=8,shape='wide',every=8,burst=16,beat='chain',color={70,184,139}},
 {title='Diamond Pick',store='Master',price=25000000,power=9,shape='wide',every=6,burst=16,beat='star',color={150,230,255}},
 {title='Prism Pick',store='Master',price=125000000,power=10,shape='wide',every=6,burst=18,beat='fan',color={255,120,220}},
 {title='Star Pick',store='Master',price=600000000,power=12,shape='wide',every=4,burst=19,beat='starfall',color={255,230,90}},
}
-- The beats (owner, Dec 9: "yes do picks"; BEESWARM_DEEP §4.2, Bee Swarm's
-- Porcelain Dipper: every Nth swing calls something you can see). Each pick
-- from the Amber Pick up counts its breaking blows, and every `every`th
-- releases its own named shape of breaks around the cell (Server
-- scene.PICK_BEATS; `burst` is its size in studs). The count shows as a
-- thin bar on the pickaxe's toolbar square and the release floats its name
-- (CrewView).
--   splinter  a line straight ahead
--   shock     a hollow ring round the blow
--   cross     four long lines out from it
--   spiral    a spiral winding out from it
--   chain     every cell of the same ground joined to it
--   star      six lines, a star
--   fan       three lines fanning out ahead
--   starfall  five small craters dropped round you
S.PICK_BEATS={
 splinter={name='Splinter',color={255,170,60}},
 shock={name='Shock Ring',color={226,75,112}},
 cross={name='Fault Cross',color={89,150,234}},
 spiral={name='Spiral',color={166,115,217}},
 chain={name='Vein Chain',color={70,184,139}},
 star={name='Shatter Star',color={150,230,255}},
 fan={name='Prism Fan',color={255,120,220}},
 starfall={name='Starfall',color={255,230,90}},
}
-- Boots: walk faster (studs a second on top of 16).
S.BOOTS={
 {title='Grip Boots',store='Basic',price=300,speed=3,color={176,132,92}},
 {title='Magnetic Boots',store='Basic',price=2500,speed=6,color={120,160,90}},
 {title='Spike Boots',store='Advanced',price=20000,speed=9,color={90,140,200}},
 {title='Dash Boots',store='Advanced',price=150000,speed=12,color={255,120,80}},
 {title='Rocket Boots',store='Expert',price=1200000,speed=16,color={255,84,92}},
 {title='Comet Boots',store='Master',price=10000000,speed=20,color={190,150,255}},
}
-- Everything else: what it sets (`gives`, by the old ladder's stat id, so a
-- saved ladder level still counts: S.gearValue takes the better of the two)
-- and the number the shelf compares (`main`).
local function thing(id,store,slot,title,price,main,gives,color,icon,stat,unit,blurb)
 return {id=id,store=store,slot=slot,title=title,price=price,main=main,gives=gives,color=color,icon=icon,stat=stat,unit=unit,blurb=blurb}
end
S.THINGS={
 -- Vacuums: reach and cone together (was Long Nozzle and Wide Mouth).
 -- (Owner, Dec 9: "also do vacuum upgrades but nothing crazy". Past the
 -- first, each also holds your vacuum streak a little longer between pieces
 -- (`hold`, seconds on DigCube.VAC_KEEP: DigVacuum), so a better vacuum
 -- keeps a run alive across a gap in the rubble.)
 thing('vac1','Basic','Vacuum','Vacuum Cell',150,'reach',{reach=21,mouth=70},{124,214,96},'suction','Reach',' studs','Reaches 21 studs, 70° wide'),
 thing('vac2','Advanced','Vacuum','Vortex Tank',2000,'reach',{reach=27,mouth=80,hold=.35},{64,196,222},'suction','Reach',' studs','Reaches 27 studs, 80° wide, streaks hold longer'),
 thing('vac3','Expert','Vacuum','Cyclone Turbine',400000,'reach',{reach=30,mouth=90,hold=.7},{255,96,132},'suction','Reach',' studs','Reaches 30 studs, 90° wide, streaks hold longer'),
 thing('vac4','Master','Vacuum','Storm Core',12000000,'reach',{reach=33,mouth=100,hold=1.1},{120,150,255},'suction','Reach',' studs','Reaches 33 studs, 100° wide, streaks hold longest'),
 -- Filters (owner, Dec 6: "some upgrades should include like finer vacuum
 -- +10% dust etc."): more of every dust, the geodes' and the meteors'
 -- (S.dustBonus; Server scene.geodeDust, scene.meteorDust).
 thing('sieve1','Basic','Filter','Fine Mesh',600,'sieve',{sieve=10},{214,206,190},'suction','Dust','%','+10% dust'),
 thing('sieve2','Advanced','Filter','Nano Filter',12000,'sieve',{sieve=25},{255,150,90},'suction','Dust','%','+25% dust'),
 thing('sieve3','Expert','Filter','Cyclone Filter',900000,'sieve',{sieve=50},{255,78,190},'suction','Dust','%','+50% dust'),
 thing('sieve4','Master','Filter','Star Sieve',40000000,'sieve',{sieve=100},{80,210,255},'suction','Dust','%','+100% dust'),
 -- Backpacks (was Big Backpack).
 thing('bag1','Basic','Backpack','Storage Pod',100,'backpack',{backpack=400},{214,190,140},'backpack','Bag','','Holds 400 rock'),
 thing('bag2','Basic','Backpack','Field Pack',450,'backpack',{backpack=600},{150,110,255},'backpack','Bag','','Holds 600 rock'),
 thing('bag3','Advanced','Backpack','Cargo Tube',1700,'backpack',{backpack=900},{90,160,230},'backpack','Bag','','Holds 900 rock'),
 thing('bag4','Advanced','Backpack','Ore Crate',6000,'backpack',{backpack=1200},{200,140,80},'backpack','Bag','','Holds 1,200 rock'),
 thing('bag5','Expert','Backpack','Cargo Pack',300000,'backpack',{backpack=1700},{120,200,120},'backpack','Bag','','Holds 1,700 rock'),
 thing('bag6','Expert','Backpack','Mine Cart Pack',2000000,'backpack',{backpack=2200},{140,140,160},'backpack','Bag','','Holds 2,200 rock'),
 thing('bag7','Master','Backpack','Hauler',15000000,'backpack',{backpack=2800},{255,170,60},'backpack','Bag','','Holds 2,800 rock'),
 thing('bag8','Master','Backpack','Star Vault',80000000,'backpack',{backpack=3500},{255,230,90},'backpack','Bag','','Holds 3,500 rock'),
 -- Drill bits: the crew digs faster (was Sharp Drills).
 thing('bits1','Basic','Drill bits','Steel Bits',250,'drill',{drill=140},{168,176,188},'drill','Dig speed','%','Crew digs at 140%'),
 thing('bits2','Basic','Drill bits','Titanium Bits',1500,'drill',{drill=200},{214,128,76},'drill','Dig speed','%','Crew digs at 200%'),
 thing('bits3','Advanced','Drill bits','Carbide Bits',9000,'drill',{drill=280},{120,120,140},'drill','Dig speed','%','Crew digs at 280%'),
 thing('bits4','Advanced','Drill bits','Tungsten Bits',50000,'drill',{drill=360},{90,150,234},'drill','Dig speed','%','Crew digs at 360%'),
 thing('bits5','Expert','Drill bits','Diamond Bits',450000,'drill',{drill=460},{150,230,255},'drill','Dig speed','%','Crew digs at 460%'),
 thing('bits6','Expert','Drill bits','Laser Bits',4000000,'drill',{drill=560},{255,84,92},'drill','Dig speed','%','Crew digs at 560%'),
 thing('bits7','Master','Drill bits','Plasma Bits',25000000,'drill',{drill=700},{190,150,255},'drill','Dig speed','%','Crew digs at 700%'),
 thing('bits8','Master','Drill bits','Star Bits',150000000,'drill',{drill=900},{255,230,90},'drill','Dig speed','%','Crew digs at 900%'),
 -- Rotors: drones fly faster (was Fast Rotors).
 thing('rot1','Basic','Rotors','Light Rotors',400,'rotors',{rotors=130},{90,200,255},'rotors','Speed','%','Drones fly at 130%'),
 thing('rot2','Advanced','Rotors','Fast Rotors',3000,'rotors',{rotors=160},{255,150,60},'rotors','Speed','%','Drones fly at 160%'),
 thing('rot3','Expert','Rotors','Jet Rotors',500000,'rotors',{rotors=190},{255,96,132},'rotors','Speed','%','Drones fly at 190%'),
 thing('rot4','Master','Rotors','Comet Rotors',20000000,'rotors',{rotors=220},{190,150,255},'rotors','Speed','%','Drones fly at 220%'),
 -- Paragliders (owner, Dec 8: "there should be an upgrade that is
 -- paragliders for drones. self explanatory but still pretty funny"): after
 -- you drop from the station your drones glide in on little wings and are
 -- up again at once, instead of slamming down and lying there a moment
 -- (SkyStation.GLIDE; Server scene.hasGliders).
 thing('glide1','Basic','Glider','Paragliders',750,'glider',{glider=1},{110,215,255},'rotors','Gliders','','Your drones glide in after you'),
 -- Scales: every sale pays more (was Appraiser).
 thing('scale1','Basic','Scanner','Pocket Scanner',400,'appraise',{appraise=20},{255,214,120},'coin','Sale bonus','%','Sales pay +20%'),
 thing('scale2','Basic','Scanner','Ore Scanner',2500,'appraise',{appraise=50},{214,170,76},'coin','Sale bonus','%','Sales pay +50%'),
 thing('scale3','Advanced','Scanner','Laser Gauge',14000,'appraise',{appraise=90},{255,196,64},'coin','Sale bonus','%','Sales pay +90%'),
 thing('scale4','Advanced','Scanner','Assay Kit',80000,'appraise',{appraise=130},{226,75,112},'coin','Sale bonus','%','Sales pay +130%'),
 thing('scale5','Expert','Scanner','Spectrometer',750000,'appraise',{appraise=180},{255,200,40},'coin','Sale bonus','%','Sales pay +180%'),
 thing('scale6','Expert','Scanner','Assay Lab',6500000,'appraise',{appraise=230},{70,184,139},'coin','Sale bonus','%','Sales pay +230%'),
 thing('scale7','Master','Scanner','Prism Scanner',40000000,'appraise',{appraise=300},{150,230,255},'coin','Sale bonus','%','Sales pay +300%'),
 thing('scale8','Master','Scanner','Star Appraiser',200000000,'appraise',{appraise=400},{255,230,90},'coin','Sale bonus','%','Sales pay +400%'),
 -- Lassos: gems from further away (was Long Rope).
 thing('lasso1','Basic','Tether','Tether Reel',120,'rope',{rope=21},{232,170,92},'rope','Tether',' studs','Tethers gems 21 studs away'),
 thing('lasso2','Advanced','Tether','Mag Tether',2500,'rope',{rope=26},{176,132,92},'rope','Tether',' studs','Tethers gems 26 studs away'),
 thing('lasso3','Expert','Tether','Grapple Line',350000,'rope',{rope=31},{168,176,188},'rope','Tether',' studs','Tethers gems 31 studs away'),
 thing('lasso4','Master','Tether','Star Tether',10000000,'rope',{rope=36},{255,230,90},'rope','Tether',' studs','Tethers gems 36 studs away'),
 -- Claim stakes: the crew digs a wider patch (was Big Plots).
 thing('stakes1','Basic','Beacons','Survey Beacons',250,'plot',{plot=56},{166,122,232},'plot','Plot',' studs','Crew patch 56 studs'),
 thing('stakes2','Advanced','Beacons','Holo Flags',4000,'plot',{plot=72},{226,75,112},'plot','Plot',' studs','Crew patch 72 studs'),
 thing('stakes3','Expert','Beacons','Wide Claim',600000,'plot',{plot=88},{89,150,234},'plot','Plot',' studs','Crew patch 88 studs'),
 thing('stakes4','Master','Beacons','Grand Claim',30000000,'plot',{plot=96},{255,230,90},'plot','Plot',' studs','Crew patch 96 studs'),
 -- More Power: another layer down (was Deep Dig, then the Plasma Spade,
 -- Shaft Drill and Core Borer). (Owner, Dec 8: "these should be like one
 -- per shop. not 2 in the first shop! just call it more power (and say
 -- another layer)".) One in each shop that has a layer left to open: the
 -- dig is 4 layers (DigCube.LAYERS), so Basic opens the 2nd, Advanced the
 -- 3rd, Expert the bottom, and the Master Shop has none. Ids are kept
 -- (saves hold them; scene.ALL_LAYERS gives all three leaving the intro).
 -- The shelf draws them apart from everything else (ShopView: a wide tile
 -- and a cut-away of the layers).
 thing('dig1','Basic','Dig tool','More Power',150,'depth',{depth=2},{255,150,60},'drill','Depth',' layers','Another layer: dig 2 down'),
 thing('dig2','Advanced','Dig tool','More Power',2400,'depth',{depth=3},{226,120,60},'drill','Depth',' layers','Another layer: dig 3 down'),
 thing('dig3','Expert','Dig tool','More Power',100000,'depth',{depth=4},{200,90,60},'drill','Depth',' layers','Another layer: dig all 4'),
 -- The research station (owner, Dec 8: "this introduces some upgrades: make
 -- space for how many research items in the machine, and how many it can
 -- hold in the output"; Items.lab). Chambers: formulas worked at once.
 -- Racks: items it holds made before you take them. On the shelves once the
 -- station is open (your first formula).
 thing('lab1','Basic','Chamber','Twin Chamber',1200,'chamber',{chamber=2},{120,220,90},'rotors','Chambers','','Research 2 formulas at once'),
 thing('lab2','Advanced','Chamber','Tri Chamber',20000,'chamber',{chamber=3},{96,220,255},'rotors','Chambers','','Research 3 formulas at once'),
 thing('lab3','Expert','Chamber','Quad Chamber',1500000,'chamber',{chamber=4},{214,96,255},'rotors','Chambers','','Research 4 formulas at once'),
 thing('lab4','Master','Chamber','Penta Chamber',40000000,'chamber',{chamber=5},{255,96,72},'rotors','Chambers','','Research 5 formulas at once'),
 thing('rack1','Basic','Rack','Holding Rack',700,'rack',{rack=4},{96,220,255},'rotors','Rack','','The station holds 4 made'),
 thing('rack2','Advanced','Rack','Stasis Rack',8000,'rack',{rack=6},{120,220,90},'rotors','Rack','','The station holds 6 made'),
 thing('rack3','Expert','Rack','Cryo Rack',700000,'rack',{rack=9},{150,230,255},'rotors','Rack','','The station holds 9 made'),
 thing('rack4','Master','Rack','Vault Rack',25000000,'rack',{rack=12},{255,230,90},'rotors','Rack','','The station holds 12 made'),
 -- The zones' teleporters (owner, Dec 8: "make sure that you unlock the
 -- teleport stations in the shop for each zone one by one. more upgrades").
 -- Each opens one zone's pad (DigCube.EXTRACT, placed in the heart of that
 -- zone) so it lifts you back up to the station; the middle pad is always
 -- open. One by one: each is on the shelf only once you own the one before
 -- it (below). Coloured as their zone's ore.
 thing('tele1','Basic','Teleporter','Copperleaf Teleporter',600,'pads',{pads=1},{255,153,20},'rotors','Teleporters','','Opens the Copperleaf pad'),
 thing('tele2','Advanced','Teleporter','Cindrite Teleporter',5000,'pads',{pads=2},{226,62,78},'rotors','Teleporters','','Opens the Cindrite pad'),
 thing('tele3','Advanced','Teleporter','Quartzite Teleporter',30000,'pads',{pads=3},{97,177,224},'rotors','Teleporters','','Opens the Quartzite pad'),
 thing('tele4','Expert','Teleporter','Prismium Teleporter',900000,'pads',{pads=4},{152,98,222},'rotors','Teleporters','','Opens the Prismium pad'),
 thing('tele5','Master','Teleporter','Starsteel Teleporter',30000000,'pads',{pads=5},{236,226,246},'rotors','Teleporters','','Opens the Starsteel pad'),
}
local SHAPE_WORD={one='one cell',cross='a cross',ring='a ring',wide='two rings'}
S.LINES={pick={},boots={}}
-- A one-time thing: one level, max 1; value(l) is its main number once owned.
local function once(e) e.max=1;e.growth=1;e.cost=e.price;e.tab=e.store;e.once=true;return e end
for i,k in ipairs(S.PICKS) do
 local beat=k.beat and S.PICK_BEATS[k.beat]
 local words=k.power..'x power, breaks '..SHAPE_WORD[k.shape]..(k.every and (', every '..k.every..'th: '..(beat and beat.name or 'a burst')) or '')
 local e=once({id='pick'..i,store=k.store,slot='Pickaxe',line='pick',step=i,title=k.title,blurb=words,stat='Power',unit='x',icon='drill',
  color=k.color,price=k.price,give=k.power,value=function(l) return k.power end,pick=k})
 table.insert(S.LINES.pick,e);table.insert(S.GEAR,e)
end
for i,k in ipairs(S.BOOTS) do
 local e=once({id='boots'..i,store=k.store,slot='Boots',line='boots',step=i,title=k.title,blurb='Walk '..(16+k.speed)..' studs a second',
  stat='Walk',unit='',icon='rotors',color=k.color,price=k.price,give=16+k.speed,value=function(l) return 16+k.speed end,boots=k})
 table.insert(S.LINES.boots,e);table.insert(S.GEAR,e)
end
S.GIVERS={}
for _,e in ipairs(S.THINGS) do
 once(e);e.give=e.gives[e.main];e.value=function(l) return e.give end
 if e.main=='chamber' or e.main=='rack' then e.show=function(p) return S.Items~=nil and S.Items.labOpen(p) end end
 -- (A teleporter shows once the zone before it is yours: one by one.)
 if e.main=='pads' then e.show=function(p) return S.gearValue(p,'pads')>=e.give-1 end end
 for stat in pairs(e.gives) do S.GIVERS[stat]=S.GIVERS[stat] or {};table.insert(S.GIVERS[stat],e) end
 table.insert(S.GEAR,e)
end
S.GEAR_BY_ID={};for _,entry in ipairs(S.GEAR) do S.GEAR_BY_ID[entry.id]=entry end
-- Geode dust (owner, Dec 6: "when you get a geode add a bunch of dust
-- particles that fly out ... then some text that says like ruby dust or
-- depending on where you get it"; "you use this dust for various upgrades!
-- like some upgrades require you to get like 1k ruby dust in better
-- shops"). A geode bursts into dust of its ore (Server scene.geodeDust);
-- the profile keeps it (geodeDust, by ore, DigCube.ORES order) across
-- prestige. Some things in the Advanced, Expert and Master Shops cost dust
-- as well as money (`dust`: which ore, how much). The Basic Shop costs none.
-- (Dec 6, meteors: Meteors. Three more dusts, 6 to 8, vacuumed out of the
-- rock where a meteor lands rather than burst from a geode: owner, "meteor
-- dust (functions as any other dust, but instead of getting from ores you
-- vacuum it)". `from` says where each comes from on the shop's note.)
S.DUST={
 {name='Amber',color={255,153,20},from='Amber geodes'},
 {name='Ruby',color={226,62,78},from='Ruby geodes'},
 {name='Quartz',color={97,177,224},from='Quartz geodes'},
 {name='Violet',color={152,98,222},from='Violet geodes'},
 {name='Diamond',color={236,226,246},from='Diamond geodes'},
 {name='Meteor',color={255,120,48},from='vacuum meteor rock',meteor=1},
 {name='Nebula',color={255,78,190},from='vacuum nebula meteor rock',meteor=2},
 {name='Comet',color={80,210,255},from='vacuum comet rock',meteor=3},
}
-- Recipes (owner, Dec 6: "this dust ALONG with the other dust is used for
-- recipes for items ... all shops should have a few just straight cash
-- items. but as you progress, more require different combiniations of DUST
-- to get good items. this requires some luck"). Each is a list of {dust,
-- amount}; `rock` is a meteorite it takes as well (S.ROCKS: 1 Meteorite, 2
-- Nebula, 3 Comet). The Basic Shop is all cash; about half of the Advanced
-- Shop takes one dust (meteor dust for two); the Expert Shop's good things
-- take two dusts, a geode's and a meteor's; the Master Shop's three, and
-- the best of them a meteorite. Nebula and Comet meteors are the rare ones
-- (Meteors.KINDS weight), so the top of every line waits on the sky.
S.DUST_COST={
 -- Advanced
 pick4={{2,500}},pick5={{3,1000},{6,150}},boots4={{1,400}},bag4={{1,300}},bits4={{2,600},{6,120}},scale4={{3,500}},
 sieve2={{6,200}},lab2={{2,400}},tele3={{2,300}},
 -- Expert
 pick6={{4,1500},{6,300}},pick7={{3,2000},{7,200}},boots5={{2,1000},{6,250}},bits6={{2,2000},{7,150}},bag6={{1,1200},{6,250}},
 scale6={{3,1500},{4,500}},vac3={{4,800},{6,300}},sieve3={{4,800},{7,300}},lab3={{3,1200},{6,300}},rack3={{4,600},{6,200}},
 tele4={{3,900},{6,200}},
 -- Master
 pick8={{5,2500},{7,400},{6,600}},pick9={{5,5000},{8,300},{4,2000}},pick10={{5,10000},{8,800},{7,800},rock=3},
 boots6={{4,3000},{8,200},{6,500}},bits8={{4,5000},{7,600},{6,800},rock=2},bag8={{3,4000},{6,1000},{7,300}},
 scale8={{2,5000},{8,400},{6,600},rock=1},vac4={{5,2000},{7,500},{6,800}},sieve4={{5,2000},{8,500},{7,400},rock=3},
 lab4={{5,3000},{7,500},{6,800}},rack4={{5,1500},{8,300},{6,500}},tele5={{4,2500},{7,400},{6,600}},
}
for id,d in pairs(S.DUST_COST) do
 local e=S.GEAR_BY_ID[id]
 if e then
  e.dust={};for _,x in ipairs(d) do table.insert(e.dust,{ore=x[1],amount=x[2]}) end
  e.rock=d.rock
 end
end
function S.dust(p,ore) local d=p and p.geodeDust;local n=type(d)=='table' and d[ore];return type(n)=='number' and n or 0 end
function S.dustName(ore) local d=S.DUST[ore];return d and d.name..' Dust' or 'Dust' end
function S.dustFrom(ore) local d=S.DUST[ore];return d and d.from or '' end
-- All the dust a recipe still lacks (0: none).
function S.dustShort(e,p)
 local short=0
 for _,d in ipairs(e.dust or {}) do short+=math.max(0,d.amount-S.dust(p,d.ore)) end
 return short
end
-- The first dust a recipe lacks and how much (nil, 0: none).
function S.dustMissing(e,p)
 for _,d in ipairs(e.dust or {}) do
  local short=d.amount-S.dust(p,d.ore)
  if short>0 then return d.ore,short end
 end
 return nil,0
end
-- The Filters' extra dust, percent (S.THINGS sieve1..4).
function S.dustBonus(p) return S.gearValue(p,'sieve') end
-- Dust at the research station (owner, Dec 9: "make sure dust has a use"):
-- any dust finishes a chamber's print now, one dust for every DUST_SECONDS
-- it still had to go (a whole Sticky Bomb, five minutes, is 100). It is
-- paid from your biggest pile, so the dust you are saving for a recipe in
-- a smaller pile is left alone; the screen says which. Every dust works from
-- the first geode on, long before the shops' recipes ask for it.
S.DUST_SECONDS=3
function S.dustFinishCost(left) return math.max(1,math.ceil((tonumber(left) or 0)/S.DUST_SECONDS)) end
-- The pile that pays `need` (the biggest that covers it), or nil.
function S.dustPayer(p,need)
 local best,bestN=nil,0
 for ore in ipairs(S.DUST) do
  local n=S.dust(p,ore)
  if n>=need and n>bestN then best,bestN=ore,n end
 end
 return best
end
function S.addDust(p,ore,n)
 if not S.DUST[ore] or type(n)~='number' or n<=0 then return 0 end
 n=math.floor(n)
 p.geodeDust=type(p.geodeDust)=='table' and p.geodeDust or {}
 for i=#p.geodeDust+1,#S.DUST do p.geodeDust[i]=0 end
 p.geodeDust[ore]=math.min(1e9,(p.geodeDust[ore] or 0)+n)
 return n
end
-- Meteorites (Meteors): the stone a meteor leaves where it lands, picked up
-- once by each player near it and kept by kind across prestige
-- (profile.meteorites). The best recipes take one (`rock`).
S.ROCKS={
 {name='Meteorite',color={255,120,48}},
 {name='Nebula Meteorite',color={255,78,190}},
 {name='Comet Meteorite',color={80,210,255}},
}
function S.meteorites(p,kind) local m=p and p.meteorites;local n=type(m)=='table' and m[kind];return type(n)=='number' and n or 0 end
function S.addMeteorite(p,kind,n)
 if not S.ROCKS[kind] then return 0 end
 n=math.floor(n or 1)
 if n<=0 then return 0 end
 p.meteorites=type(p.meteorites)=='table' and p.meteorites or {}
 for i=#p.meteorites+1,#S.ROCKS do p.meteorites[i]=0 end
 p.meteorites[kind]=math.min(1e6,(p.meteorites[kind] or 0)+n)
 return n
end
function S.validateMeteorites(m)
 if m==nil then return true end
 if type(m)~='table' or #m>#S.ROCKS then return false,'Invalid meteorites' end
 for k,v in pairs(m) do if type(k)~='number' or k<1 or k>#m or k%1~=0 or not integer(v) or v>1e6 then return false,'Invalid meteorites' end end
 return true
end
function S.rockShort(e,p) return e.rock and math.max(0,1-S.meteorites(p,e.rock)) or 0 end
-- Why a recipe cannot be paid yet (nil: it can).
function S.recipeWhy(e,p)
 local ore,short=S.dustMissing(e,p)
 if ore then return 'Need '..short..' more '..S.dustName(ore) end
 if S.rockShort(e,p)>0 then return 'Need a '..S.ROCKS[e.rock].name end
 return nil
end
function S.validateDust(d)
 if d==nil then return true end
 if type(d)~='table' or #d>#S.DUST then return false,'Invalid geode dust' end
 for k,v in pairs(d) do if type(k)~='number' or k<1 or k>#d or k%1~=0 or not integer(v) or v>1e9 then return false,'Invalid geode dust' end end
 return true
end
-- The best of a line owned (nil before any): the highest step you own,
-- whichever you bought first (Bee Swarm: you can skip to the Vacuum).
function S.lineBest(p,line)
 local best
 for _,e in ipairs(S.LINES[line]) do if S.gearLevel(p,e.id)>=1 then best=e end end
 return best
end
function S.lineOwned(p,line) local e=S.lineBest(p,line);return e and e.step or 0 end
-- The pickaxe in hand: its power, shape and burst (the bare pick: 1x, one cell).
S.BARE_PICK={title='Pickaxe',power=1,shape='one'}
function S.pick(p) local e=S.lineBest(p,'pick');return e and e.pick or S.BARE_PICK end
function S.bootSpeed(p) local e=S.lineBest(p,'boots');return e and e.boots.speed or 0 end
-- What a one-time thing's number is for you now (to compare on the shelf).
function S.current(p,e)
 if e.line=='pick' then return S.pick(p).power end
 if e.line=='boots' then return 16+S.bootSpeed(p) end
 if e.main then return S.gearValue(p,e.main) end
 return e.value(S.gearLevel(p,e.id))
end
-- Which shops sell an entry; the most a shop sells of it.
function S.sells(store,e)
 if e.caps then return e.caps[store]~=nil end
 return e.store==store
end
function S.gearMax(e,store) return e.caps and store and e.caps[store] or e.max end
-- Whether a shop is open to someone with this many drones.
function S.storeOpen(store,drones) local st=S.STORE_BY_ID[store];return st~=nil and (drones or 0)>=st.drones end
-- The next thing your cores open: how many it takes and what it is called
-- (nil: everything is open). `rings` is DigCube.RING_DRONES and `ores` the
-- ore names (DigCube.ORES), `areas` the last ore area you have shielded.
function S.nextGate(cores,rings,ores,areas)
 cores=cores or 0
 local need,name=nil,nil
 local function offer(n,what) if n>cores and (not need or n<need) then need,name=n,what end end
 offer(S.Items.MERGE_AT,'the Merge Machine')
 -- (A shell not yet open is a black shape at the Shell Shop: its name kept.)
 for _,line in ipairs(S.STOCK) do if line.opens then offer(line.opens,'a new shell') end end
 for _,st in ipairs(S.STORES) do offer(st.drones,'the '..st.title) end
 for ore,n in ipairs(rings or {}) do
  if ore>(areas or 1) and ores and ores[ore] then offer(n,(ores[ore].ground or ores[ore].name)..' ground') end
 end
 return need,name
end
-- The cheapest shop selling an entry (for "ready at the ... Shop").
function S.storeOf(e)
 for _,st in ipairs(S.STORES) do if S.sells(st.id,e) then return st end end
 return nil
end
-- (No order inside a slot: any thing on an open shelf can be bought.)
function S.gearLocked(_p,_entry) return false end
-- Whether a profile sees a gear entry on a shop's shelf (store nil: any).
-- (Shells are sold at the Stock Shop, S.STOCK below, not here.)
function S.gearShown(entry,p,store)
 if entry.hidden or entry.stock or (entry.show~=nil and not entry.show(p)) then return false end
 if not (entry.store or entry.caps) then return false end
 if store then return S.sells(store,entry) end
 return true
end
-- A shop's shelf, in Bee Swarm's order: by slot, then price.
function S.shelf(store,p)
 local out={}
 for _,e in ipairs(S.GEAR) do if S.gearShown(e,p,store) then table.insert(out,e) end end
 table.sort(out,function(a,b)
  local sa,sb=S.SLOT_ORDER[a.slot or 'Drones'] or 99,S.SLOT_ORDER[b.slot or 'Drones'] or 99
  if sa~=sb then return sa<sb end
  return (a.cost or 0)<(b.cost or 0)
 end)
 return out
end
function S.gearLevel(p,id) local g=p and p.gear;local n=type(g)=='table' and g[id];return type(n)=='number' and n or 0 end
-- (`soft`: past that many bought, each costs `softGrowth` times the last
-- instead of `growth`: the Drone, below.)
function S.gearPrice(entry,level)
 level=level or 0
 local steep=entry.soft and math.min(level,entry.soft) or level
 return math.floor(entry.cost*entry.growth^steep*(entry.softGrowth or 1)^(level-steep)/5+.5)*5
end
function S.gearValue(p,id)
 local e=S.GEAR_BY_ID[id];local v=e.value(math.min(e.max,S.gearLevel(p,id)))
 for _,t in ipairs(S.GIVERS[id] or {}) do if S.gearLevel(p,t.id)>=1 and t.gives[id]>v then v=t.gives[id] end end
 return v
end
-- How many zones' teleport pads lift you (S.THINGS tele1..5; 0: the middle pad only).
function S.padsOpen(p) return S.gearValue(p,'pads') end
-- The next More Power (S.THINGS dig1..dig3) for someone: the first that
-- digs deeper than they can now (nil once they reach the bottom).
function S.depthNext(p)
 local have=S.gearValue(p,'depth')
 for _,e in ipairs(S.GIVERS.depth or {}) do if e.give>have then return e end end
 return nil
end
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
-- robux: paid in Robux (Robux.lua): one level, every other check the same, no money taken.
function S.buyGear(p,id,level,tx,expectedRun,count,store,drones,robux)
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
 if type(store)~='string' or not S.STORE_BY_ID[store] or not S.sells(store,entry) then return false,'Not sold here' end
 if not S.storeOpen(store,drones) then return false,'The '..S.STORE_BY_ID[store].title..' opens at '..S.STORE_BY_ID[store].drones..' drone cores' end
 p.gear=type(p.gear)=='table' and p.gear or {}
 local owned=S.gearLevel(p,id)
 local most=S.gearMax(entry,store)
 if not integer(level) or level~=owned then return false,'Price changed; refresh the shop' end
 if owned>=most then return false,entry.caps and ('The next one is sold at a bigger shop') or 'Already owned' end
 count=robux and 1 or (integer(count) and math.clamp(count,1,most) or 1)
 local first=S.gearPrice(entry,owned)
 if not robux and S.balance(p,'Quartz')<first then return false,'Need $'..first end
 -- (A recipe, dust and a meteorite: a one-time thing, so one level.)
 local why=S.recipeWhy(entry,p)
 if why then return false,why end
 if entry.dust or entry.rock then
  for _,d in ipairs(entry.dust or {}) do p.geodeDust[d.ore]-=d.amount end
  if entry.rock then p.meteorites[entry.rock]-=1 end
  count=1
 end
 local cost,bought=0,0
 while bought<count and owned+bought<most do
  local price=robux and 0 or S.gearPrice(entry,owned+bought)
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
-- tier: its rarity, an index into STOCK_TIERS (the first six of
-- OreMods.TIERS: odds wear their rarity's colour).
-- (Owner, Dec 6: "give each drone a rarity, regardless of this. so even if
-- they require the same amount of cores it can still be rarer. look at grow
-- a garden shop for this": a shell's rarity is how seldom the shelf has it,
-- its own thing; `cores` is the cores its drone needs, Items.SHELL. The
-- shells that need more than one core are on the shelf once the merge
-- machine is open, S.mergeOpen.)
-- (Dec 3, the intro; owner: "each next shell in the shell shop is bought
-- with money, so they are greyed out and not overwhelming".) The first line,
-- the Mining Shell, is a new start's only (`starter`): always there, priced
-- by the `miner` Gear entry ($10, $60 ...), never on the rolled shelf. For a
-- new start the shells open in this order, each once you own one of the
-- shell before it (stockLocked).
S.STOCK={
 -- (Owner, Dec 4 night: "you should first have to buy DRONES THEMSELVES and
 -- then they are just balls that follow you. you can then give them shells":
 -- the Drone is a bare body, Items.addBall; every shell bought lies in the
 -- drone bay's backpack until you put it on one.)
  -- (Owner, Dec 5: "the shells should be bought in the shell shop . drones
 -- from elsewhere": the Drone is bought at the drone bay, `at='bay'`, with
 -- the bay's own button; it is never a card on the shell shop's shelf.)
 -- (Dec 6: the bay's button went ("remove that buy drone thing? thatas just
 -- the shop") and nothing sold a drone: a new start's intro stopped at "Buy
 -- your first drone". The Drone is the shell shop's first card again.)
 -- (Owner, Dec 8: "make the mining shell the first thing. you simply start
 -- out with a drone": a new start has its drone (Server scene.introDrone),
 -- so the Mining Shell is the first card and the first buy; more Drones
 -- come after it.)
 {id='Mining',gear='mshell',grant='mining',title='Mining Shell',blurb='Put it on a drone: it digs the rock beside you',price=15,starter=true,tier=1},
 {id='Drone',gear='ball',grant='ball',title='Drone',blurb='A bare drone. It follows you until you give it a shell',price=10,starter=true,tier=1},
 -- (Owner, Dec 8: "make sure the shop is always stocked for the starter
 -- stuff". `always`: on the shelf every round, as many as you may still own
 -- (S.stockShelf); a new start opens these two right after the Mining Shell,
 -- and a round without the Vacuum Shell stopped the whole row for ten
 -- minutes. The rarer shells are still rolled.)
 {id='Vacuum',gear='vacbot',after='Mining',title='Vacuum Shell',blurb='Vacuums rock into your bag',price=300,chance=.85,qty={1,3},tier=1,always=true},
 {id='Seller',gear='seller',title='Seller Shell',blurb='Carries full cells to the counter',price=240,chance=.7,qty={1,2},tier=2,always=true},
 {id='Charger',gear='charger',title='Charger Shell',blurb='Cables sleeping drones to charge',price=420,chance=.4,qty={1,2},tier=3},
 -- (Owner, Dec 8: "the research shell is just one thing you unlock later":
 -- the research station in the hub makes items first. The research shells
 -- open at `opens` cores; the lines after them no longer wait on them.)
 {id='Research',gear='research',opens=12,title='Research Shell',blurb='Copies a formula into items',price=500,chance=.25,qty={1,1},tier=4},
 {id='Cradle',cores=2,gear='cradle',after='Charger',title='Cradle Shell',blurb='Carries cells to the counter twice as fast',price=1200,chance=.6,qty={1,2},tier=2},
 {id='Visor',cores=2,gear='visor',title='Visor Shell',blurb='Vacuums rock twice as fast',price=1800,chance=.4,qty={1,2},tier=3},
 {id='Split',cores=2,gear='split',opens=12,title='Split Shell',blurb='Copies a formula twice as fast',price=4000,chance=.12,qty={1,1},tier=5},
 {id='Shard',cores=4,gear='shard',after='Visor',title='Shard Shell',blurb='Vacuums rock four times as fast',price=12000,chance=.06,qty={1,1},tier=6},
 -- (after: the shell whose first purchase opens it, instead of the line above.)
 {id='Roller',cores=2,gear='roller',after='Charger',title='Roller Shell',blurb='A big ball drone you ride. It rolls after you',price=2500,chance=.5,qty={1,1},tier=3},
}
S.STOCK_TIERS={{name='Common',color={255,255,255}},{name='Uncommon',color={96,232,110}},{name='Rare',color={76,182,255}},{name='Epic',color={184,110,255}},
 {name='Legendary',color={255,196,56}},{name='Mythic',color={255,92,196}}}
-- (cores: as Items.SHELL's; Items loads after this module, so they are written here too.)
-- Your drone cores: every drone has one, and a merged one is worth what
-- went into it (Items.CORES). The miners flying or parked (a new start's
-- starter miners count once their Mining Shell is bought) and every other
-- body in the bay. Server and client count alike from the profile.
function S.cores(p)
 local n=0
 if type(p)~='table' then return 0 end
 local starters=p.newStart==true and (tonumber(p.starterDrones) or 0) or 0
 local bought=p.newStart==true and S.gearLevel(p,'miner') or math.huge
 for i in ipairs(type(p.fleet)=='table' and p.fleet or {}) do
  if i>starters or i<=bought then n+=1 end
 end
 local items=type(p.items)=='table' and p.items
 if items and type(items.bodies)=='table' then
  for _,body in ipairs(items.bodies) do
   if type(body)=='table' and not body.crew then n+=S.Items.worth(body) end
  end
 end
 return n
end
-- The merge machine (the drone bay's MERGE) opens at Items.MERGE_AT cores.
function S.mergeOpen(p) return S.cores(p)>=S.Items.MERGE_AT end
S.STOCK_BY_ID={};for _,line in ipairs(S.STOCK) do S.STOCK_BY_ID[line.id]=line;S.GEAR_BY_ID[line.gear].stock=line.id end
function S.stockRound(t) return math.floor((t or os.time())/S.STOCK_EVERY) end
-- Seconds until the next restock at time t.
function S.stockLeftIn(t) return S.STOCK_EVERY-(t%S.STOCK_EVERY) end
-- The shelf of round `round`: {[id]=qty} (0: not in stock). Never empty:
-- a round that rolls nothing has one of the first line. An `always` line is
-- rolled like the rest (so the others' rolls stay as they were) and then
-- stocked in full: its Gear entry's max, so only what you own limits it.
local shelfCache={}
function S.stockShelf(round)
 local hit=shelfCache[round]
 if hit then return hit end
 local R=Random.new(round*7919+S.STOCK_SALT)
 local shelf,any={},false
 for _,line in ipairs(S.STOCK) do
  local n=0
  if not line.starter and R:NextNumber()<line.chance then n=R:NextInteger(line.qty[1],line.qty[2]) end
  if line.always then n=S.GEAR_BY_ID[line.gear].max end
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
 -- (The Drone and the Mining Shell are always on the shelf for everyone since
 -- Dec 4 night; before, the starter line was a new start's only.)
 -- (Dec 6: a shell that needs a merged core is not shown until you can
 -- merge, or own one already.)
 -- (Dec 8: a line with `opens` waits for that many cores, or one owned.)
 if S.gearLevel(p,line.gear)>0 then return true end
 if line.opens and S.cores(p)<line.opens then return false end
 if (line.cores or 1)>1 then return S.mergeOpen(p) end
 return true
end
-- A line's price for p (the Mining Shell climbs with each one bought).
function S.stockPrice(p,line)
 if line.starter then return S.gearPrice(S.GEAR_BY_ID[line.gear],S.gearLevel(p,line.gear)) end
 return line.price
end
-- A new start meets the shells one at a time: a line is locked until you
-- own one of the line before it.
-- The line a new start must own one of first (`after`, or the one above).
function S.stockBefore(id)
 for i,line in ipairs(S.STOCK) do
  if line.id==id then return line.after and S.STOCK_BY_ID[line.after] or S.STOCK[i-1] end
 end
 return nil
end
function S.stockLocked(p,id)
 if not (p and p.newStart==true) then return false end
 local before=S.stockBefore(id)
 return before~=nil and S.gearLevel(p,before.gear)<1
end
-- What profile p can still buy of line `id` this round, and why not.
function S.stockLeft(p,round,id)
 local line=S.STOCK_BY_ID[id]
 if not line then return 0,'Unknown' end
 if not S.stockShown(p,line) then return 0,'Not in stock' end
 if S.stockLocked(p,id) then return 0,'Locked' end
 if line.starter then
  local entry=S.GEAR_BY_ID[line.gear]
  local room=entry.max-S.gearLevel(p,line.gear)
  if room<=0 then return 0,'You have the most' end
  -- (A drone needs room in the bay.)
  if line.grant=='ball' then
   local items=type(p.items)=='table' and p.items
   local n=items and type(items.bodies)=='table' and #items.bodies or 0
   if n>=S.Items.MAX_BODIES then return 0,'No room' end
   room=math.min(room,S.Items.MAX_BODIES-n)
  end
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
-- robux: paid in Robux (Robux.lua). `round` is then the round the prompt went
-- up in: it was in stock then, so a restock while paying does not refuse it.
function S.buyStock(p,id,round,seenRound,tx,expectedRun,robux)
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
 local price=robux and 0 or S.stockPrice(p,line)
 if S.balance(p,'Quartz')<price then return false,'Need $'..price end
 p.gear=type(p.gear)=='table' and p.gear or {}
 -- (A Robux buy from a round already gone counts in no round's tally.)
 local older=robux and type(p.stock)=='table' and integer(p.stock.round) and p.stock.round>round
 if not older then
  if type(p.stock)~='table' or p.stock.round~=round then p.stock={round=round,bought={}} end
  p.stock.bought[id]=(tonumber(p.stock.bought[id]) or 0)+1
 end
 p.run.wallet.Quartz-=price;p.run.credits=p.run.wallet.Quartz
 if line.grant=='ball' then
  if not S.Items.addBall(p) then return false,'No room' end
 elseif line.grant=='mining' then
  local items=S.Items.state(p)
  items.mining=(tonumber(items.mining) or 0)+1
 end
 p.gear[line.gear]=S.gearLevel(p,line.gear)+1
 local result={id=id,gear=line.gear,level=p.gear[line.gear],cost=price,title=line.title,round=round,runId=p.run.id}
 table.insert(p.receipts,{operation='Stock',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
-- The Shield Shop (owner, Dec 3: "add the means by which to unlock new
-- areas. this should be a shop that requires drones ofc ... you can unlock
-- it for free in this shop if you have the correct amount of drone points
-- ... of course this needs an in game explanation ... to explain unlocking
-- areas that damage you"). Every drone has a core, and cores are the
-- points: one each for now (merged drones will make coloured cores worth
-- more; S.CORE_KINDS is where they go). The explanation is a shield: the
-- wild ground hurts, your cores power a shield against it, and a bigger
-- area takes more cores to cover. So nothing is spent: with enough cores
-- (the gates: DigCube.RING_DRONES, one per ore, Amber open from the start)
-- you extend the shield at the shop, one ore area after another, and it is
-- kept for good (profile.areas: the last ore area open, 1 Amber .. 5
-- Diamond). The map's cells differ on every server, so what is saved is
-- the ore, not the cells. Before this the rings opened by themselves at
-- the same counts; saves from then have no `areas` and start at Amber
-- (their drones still count, so the shop opens theirs at once).
S.AREA_FIRST=1
-- (Dec 6: the core kinds are Items.CORES: white, yellow, red; merged at the drone bay. The count: S.cores.)
function S.areas(p)
 local a=p and tonumber(p.areas)
 if not a or a~=a then return S.AREA_FIRST end
 return math.max(S.AREA_FIRST,math.floor(a))
end
function S.validateAreas(a)
 if a==nil then return true end
 if type(a)~='number' or a%1~=0 or a<S.AREA_FIRST or a>16 then return false,'Invalid areas' end
 return true
end
-- The next ore area and the cores it takes (nil: every one is open).
function S.areaNext(p,gates)
 local ore=S.areas(p)+1
 local need=gates[ore]
 if not need then return nil end
 return ore,need
end
-- Extends the shield over ore area `ore` (free; the next one only).
function S.unlockArea(p,ore,cores,gates,tx,expectedRun)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Area' and receipt.id==tx then
   if receipt.result.ore~=ore then return false,'Transaction ID already used' end
   return true,receipt.result
  end
 end
 local nextOre,need=S.areaNext(p,gates)
 if not nextOre then return false,'Every area is open' end
 if type(ore)~='number' or ore~=nextOre then return false,'Open the areas in order' end
 cores=tonumber(cores) or 0
 if cores<need then return false,'Need '..(need-cores)..' more drone cores' end
 p.areas=ore
 local result={ore=ore,need=need,runId=p.run.id}
 table.insert(p.receipts,{operation='Area',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
return S
