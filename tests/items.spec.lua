-- The item rules (src/Items.lua): run with `python3 tools/test_items.py`
-- (in Studio's Luau, read-only: nothing in the place changes).
local I=Items
local fails={}
local function check(ok,msg) if not ok then table.insert(fails,msg) end end
local function profile() return {items=nil} end
-- Every item is whole.
for _,k in ipairs(I.ORDER) do
 local it=I.ITEMS[k]
 check(it and it.name and it.source and it.color and it.shape and it.stack and it.research and it.rock and it.geode and it.fuse,'item '..k..' incomplete')
 check(I.span(k)>=it.fuse,'span '..k)
end
check(#I.ORDER==6,'six items')
-- Shapes are all different.
local shapes={}
for _,k in ipairs(I.ORDER) do check(not shapes[I.ITEMS[k].shape],'shape repeats '..k);shapes[I.ITEMS[k].shape]=true end
check(I.ITEMS.Ramiel.use=='aim' and I.ITEMS.Orbital.use==nil,'ramiel aimed, orbital thrown')
-- Rarer: fewer from rock, slower to copy, smaller stack.
check(I.ITEMS.Orbital.rock<I.ITEMS.Sticky.rock and I.ITEMS.Orbital.research>I.ITEMS.Sticky.research and I.stack('Orbital')<I.stack('Sticky'),'rarity')
-- The first find is a Sticky Bomb on the fourth pickaxe break.
local p=profile()
local got
for n=1,4 do got=I.roll(p,true,.99,0,.99) end
check(got=='Sticky','first find sticky, got '..tostring(got))
I.add(p,got)
check(I.known(p,'Sticky') and not I.known(p,'Orbital'),'known')
-- Rock odds by weight (10000 rolls through I.pick).
local seen={}
local rng=Random.new(1)
for _=1,20000 do local k=I.pick(I.ORDER,'rock',rng:NextNumber());seen[k]=(seen[k] or 0)+1 end
local total=0;for _,k in ipairs(I.ORDER) do total+=I.ITEMS[k].rock end
for _,k in ipairs(I.ORDER) do
 local want=I.ITEMS[k].rock/total
 check(math.abs((seen[k] or 0)/20000-want)<.02,'rock odds '..k)
end
-- A geode's stars lean the source rare.
local function share(stars)
 local n=0;local r=Random.new(2)
 for _=1,20000 do local k=I.geodeSource(r:NextNumber(),stars);if k=='Orbital' or k=='Ramiel' then n+=1 end end
 return n/20000
end
local s0,s4=share(0),share(4)
check(s4>s0*1.4,'stars lean rare '..s0..' '..s4)
check(I.geodeBonus(.99,.99,0)==0 and I.geodeBonus(0,0,3)==2 and I.geodeBonus(.35,.99,1)==1 and I.geodeBonus(.45,.99,1)==0,'geode bonus')
-- (Dec 8: items are rarer in the world; the research station makes them.)
check(I.CHANCE_PICK<=.035 and I.CHANCE_CREW<=.006 and I.DRY>=45,'rarer from rock')
-- Stacks: full stops the roll for that kind only.
local q=profile();I.state(q).found=1
for _=1,I.stack('Orbital') do I.state(q).counts.Orbital+=1 end
check(not I.room(q,'Orbital') and I.room(q,'Sticky'),'room per kind')
for _=1,500 do local k=I.roll(q,true,0,0,rng:NextNumber());check(k~='Orbital','rolled a full kind') end
-- Coming counts per kind (a function).
local c=profile();I.state(c).found=1
check(I.roll(c,false,0,function(k) return k=='Sticky' and 5 or 0 end,0)~='Sticky','coming per kind')
-- Research time per kind; the Studio kit gives everything once, and an
-- old profile with the first kit gets the second.
check(I.researchTime('Orbital')==120 and I.researchTime(nil)==I.RESEARCH,'research time')
local k=profile()
check(I.kit(k) and not I.kit(k),'kit once')
for _,kind in ipairs(I.ORDER) do check(I.count(k,kind)>0 and I.sources(k,kind)>0 and I.known(k,kind),'kit '..kind) end
local old=profile();I.state(old).kit=1
check(I.kit(old) and I.count(old,'Orbital')==2 and I.count(old,'Sticky')==0,'kit2 for old kit')
-- Validation: counts within each stack; seen.
check(I.validate(k.items),'valid kit profile')
local bad=profile();I.state(bad).counts.Orbital=I.stack('Orbital')+1
check(not I.validate(bad.items),'over stack invalid')
local bad2=profile();I.state(bad2).seen={Nope=true}
check(not I.validate(bad2.items),'bad seen invalid')
-- Research bodies take any kind's formula.
local b=profile();I.grantSource(b,'Ramiel')
local gear={Vacuum=0,Seller=0,Charger=0,Research=1}
local bodies=I.bodies(b,gear)
check(I.gadgetOf(b,1,gear)=='Ramiel','ramiel formula in a research body')
check(I.move(b,'gadget','B1',nil,nil,gear,{}) and I.free(b,'Ramiel',gear)==1,'formula off')
check(I.move(b,'gadget',nil,'B1','Ramiel',gear,{}) and I.gadgetOf(b,1,gear)=='Ramiel','formula back on')
-- Cores and merging (Dec 6): two whites make a yellow, two yellows a red;
-- a shell fits only a core worth its cores; what a merged drone wore lies
-- in the backpack; a parked miner's ball never merges.
do
 local m={items=nil}
 local g={Vacuum=1,Seller=0,Charger=0,Research=0,Cradle=0,Visor=1,Split=0,Shard=1}
 local s=I.state(m);s.v2=true;s.mining=1
 s.bodies={{shell='Vacuum'},{},{},{},{crew='x'}}
 check(I.validate(s),'bodies valid')
 check(not I.move(m,'shell',nil,'B2','Visor',g,{}),'visor needs a yellow core')
 check(#I.mergeable(m,1,g)==4,'four whites merge, not the linked ball')
 local ok,at=I.merge(m,1,g)
 check(ok and #s.bodies==4 and I.coreLevel(s.bodies[at])==2 and s.bodies[at].shell==nil,'two bare whites make a yellow')
 check(s.bodies[1].shell=='Vacuum','the bare ones merge first')
 check(I.move(m,'shell',nil,'B'..at,'Visor',g,{}) and s.bodies[at].shell=='Visor','visor fits yellow')
 check(not I.move(m,'shell',nil,'B'..at,'Mining',g,{}),'a miner is a white core')
 check(not I.move(m,'shell','B'..at,'B1',nil,g,{}),'visor does not swap onto a white core')
 check(I.merge(m,1,g) and #s.bodies==3,'the vacuum drone and the last white merge')
 check(I.looseShells(m,g).Vacuum==1,'its vacuum shell is in the backpack')
 check(not I.merge(m,1,g),'no whites left to merge')
 local ok2,at2=I.merge(m,2,g)
 check(ok2 and I.coreLevel(s.bodies[at2])==3 and I.worth(s.bodies[at2])==4,'two yellows make a red worth 4')
 check(I.looseShells(m,g).Visor==1,'the visor shell is back in the backpack')
 check(I.move(m,'shell',nil,'B'..at2,'Shard',g,{}),'shard fits red')
 check(not I.merge(m,3,g),'red is the last core')
 check(I.validate(s),'merged bodies valid')
 s.bodies[1].core=9;check(not I.validate(s),'a core out of range is invalid')
 check(I.job('Shard')=='Vacuum' and I.job('Split')=='Research' and I.job(nil)=='Bare','jobs')
 for k,def in pairs(I.SHELL) do check(I.CORES[I.shellCore(k)].worth>=def.cores,'core for '..k) end
end
-- The research station (Dec 8): opens with a formula; chambers hold
-- formulas, each makes its item every ITEMS[kind].lab seconds onto the
-- rack; a full rack holds them at done; taking fills the toolbar.
do
 local r=profile()
 check(not I.labOpen(r),'station shut with no formula')
 I.grantSource(r,'Sticky');I.grantSource(r,'Quake')
 check(I.labOpen(r),'station open with a formula')
 local g={}
 check(I.labTime('Sticky')==300 and I.labTime('Orbital')>I.labTime('Sticky'),'five minutes a sticky, rarer slower')
 local t0=1000
 check(I.labMove(r,'put',nil,1,'Sticky',t0,1,g),'put a formula in')
 check(I.free(r,'Sticky',g)==0 and I.free(r,'Quake',g)==1,'a formula in a chamber is not free')
 check(not I.labMove(r,'put',nil,1,'Sticky',t0,1,g),'no second sticky formula')
 check(not I.labMove(r,'put',nil,2,'Quake',t0,1,g),'only the chambers you own')
 check(#I.labTick(r,t0+299,1,2)==0,'not yet')
 local made=I.labTick(r,t0+300,1,2)
 check(#made==1 and made[1]=='Sticky','one at five minutes')
 -- Away for an hour with a rack of 2: two made, then it holds at done.
 made=I.labTick(r,t0+3900,1,2)
 check(#made==1 and #I.lab(r,1).out==2,'rack full at 2, got '..#made)
 local done=I.labProgress(I.lab(r,1).slots[1],t0+3900)
 check(done==1,'holds at done when full')
 check(I.validate(r.items),'lab state valid')
 -- Take: into the toolbar, the stack allowing.
 local took=I.labTake(r,nil)
 check(#took==2 and I.count(r,'Sticky')==2 and #I.lab(r,1).out==0,'take all')
 made=I.labTick(r,t0+3901,1,2)
 check(#made==1,'a held chamber makes at once when there is room')
 -- Two chambers: the soonest first; swap keeps timers; out frees the formula.
 check(I.labMove(r,'put',nil,2,'Quake',t0+3901,2,g),'second chamber')
 check(I.labMove(r,'move',1,2,nil,t0+3902,2,g) and I.lab(r,2).slots[1].k=='Quake' and I.lab(r,2).slots[2].k=='Sticky','swap')
 check(I.labMove(r,'out',1,nil,nil,t0+3903,2,g) and I.free(r,'Quake',g)==1,'out to the backpack')
 -- A full toolbar leaves it on the rack.
 for _=1,I.stack('Sticky') do I.add(r,'Sticky') end
 I.lab(r,2).out={'Sticky'}
 check(#I.labTake(r,1)==0 and #I.lab(r,2).out==1,'no room: stays on the rack')
 -- Invalid saves.
 local bad=table.clone(r.items);bad.lab={slots={{k='Nope'}},out={}}
 check(not I.validate(bad),'unknown formula in a chamber')
 bad.lab={slots={{k='Orbital'}},out={}}
 check(not I.validate(bad),'a chamber needs a formula you hold')
 bad.lab={slots={},out={'Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky','Sticky'}}
 check(not I.validate(bad),'rack over its most')
end
if #fails==0 then return 'PASS items ('..#I.ORDER..' items)' end
return 'FAIL\n'..table.concat(fails,'\n')
