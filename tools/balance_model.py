#!/usr/bin/env python3
"""Dig loop balance model: per-layer economics and a progression timeline.

Runs the real DigCube, Workshop and Shops modules in the Luau CLI:
  python3 tools/balance_model.py [luau-dir] [--overrides file.lua]

1. Layer table: thickness, rock HP per cubic stud, ore share, rock value per
   drop, gems per 1000 cubic studs and Quartz per HP, from the real build and
   gem placement (averaged over a few seeds).
2. Timeline: a crew of Strikers (3 at the start, one more per prestige) digs
   around a fixed focus with the real pick, chunk, hp, rock-drop and gem rules.
   The player sells when the bag is full (a fixed 20 s round trip; drones stop
   while the player is away), buys packs (Power/Cargo/Wide cut in turn) and the
   Quartz shop's power and backpack greedily, and prestiges at the goal.
   It is an ideal player: real play is slower (expect about 2x). It is a
   model, not a playtest. See docs/BALANCE.md.
"""
import re,subprocess,sys,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
args=[a for a in sys.argv[1:]]
over=''
if '--overrides' in args:
    i=args.index('--overrides');over=Path(args[i+1]).read_text();del args[i:i+2]
luau=Path(args[0] if args else '/private/tmp/mining-away-luau')/'luau'
dig=(root/'src/DigCube.lua').read_text().replace('--!strict\n','')
ws=(root/'src/Workshop.lua').read_text().replace('--!strict\n','')
shops=(root/'src/Shops.lua').read_text().replace('--!strict\n','').replace("require('./Workshop')",'W')
cap=re.search(r'BASE_CAPACITY=(\d+)',(root/'src/Cards.lua').read_text()).group(1)
layers=r"""
Vector3={new=function() return {} end}
local W=(function() """+ws+r""" end)()
local D=(function() """+dig+r""" end)()
local seeds=tonumber(...) or 3
local agg={}
for L=1,D.LAYERS do agg[L]={cells=0,vol=0,hp=0,ore=0,gems=0,gemValue=0,thick=0} end
for s=1,seeds do
 local cube=D.build(1000+s*7919)
 local R=D.rng(s*31)
 local gems=D.placeGems(cube,R)
 for id,c in ipairs(cube.cells) do
  local a=agg[c.layer];local v=c.area*(c.y1-c.y0)
  a.cells+=1;a.vol+=v;a.hp+=c.hp;if c.ore>0 then a.ore+=1 end
  local g=gems[id]
  if g then
   local mat=W.CRYSTAL_BY_MATERIAL[D.ORES[g.tier].material]
   local val=math.clamp(math.floor(8*mat.value*D.gemSize(v)+.5),1,1e6)
   a.gems+=g.count;a.gemValue+=val*g.count
  end
 end
 for L,layer in ipairs(cube.layers) do agg[L].thick+=layer.thickness end
end
print('L,thick,cells,vol,hpPerVol,orePct,tier,rockValue,rockValPerVol,gemsPer1000,gemValPerVol,totalValPerVol,valuePerHP')
for L=1,D.LAYERS do
 local a=agg[L]
 local tier=D.layerTier(L);local mat=W.CRYSTAL_BY_MATERIAL[D.ORES[tier].material]
 local rv=D.rockValue and D.rockValue(L) or math.max(1,math.floor(mat.value*.5+.5))
 local rvv=rv/D.ROCK_PER_UNIT
 local gvv=a.gemValue/a.vol
 print(string.format('%d,%.2f,%d,%.0f,%.3f,%.1f,%s,%d,%.4f,%.2f,%.4f,%.4f,%.4f',L,a.thick/seeds,a.cells/seeds,a.vol/seeds,a.hp/a.vol,100*a.ore/a.cells,D.ORES[tier].name,rv,rvv,1000*a.gems/a.vol,gvv,rvv+gvv,(rvv+gvv)/(a.hp/a.vol)))
end
"""
timeline=r"""
Vector3={new=function() return {} end}
local W=(function() """+ws+r""" end)()
local D=(function() """+dig+r""" end)()
local S=(function() """+shops+r""" end)()
local SIM={SELL_TRIP=20,OVERHEAD=1.6,BASE_CAP="""+cap+r""",DPS=30,HORIZON=3600,RUNS=4}
"""+over+r"""
local function rockValue(L)
 local mat=W.CRYSTAL_BY_MATERIAL[D.ORES[D.layerTier(L)].material]
 if D.rockValue then return D.rockValue(L) end
 return math.max(1,math.floor(mat.value*.5+.5))
end
local function gemValue(tier,vol)
 local mat=W.CRYSTAL_BY_MATERIAL[D.ORES[tier].material]
 return math.clamp(math.floor(8*mat.value*D.gemSize(vol)+.5),1,1e6)
end
local tGlobal=0
local log={}
local function event(run,t,what) table.insert(log,string.format('run%d %6.1fmin %s',run,(t)/60,what)) end
local fleet=3
for run=1,SIM.RUNS do
 local cube=D.build(4242+run*17)
 local gems=D.placeGems(cube,D.rng(run*5))
 local W0=D.WIDTH
 local focusX,focusZ=W0*.5,W0*.5
 local rnd=D.rng(99+run)
 local mining=0;local capacity=0;local cut=0
 local packs=0;local cards={}
 local shopLv={quartz_power=0,quartz_backpack=0}
 local wallet,earned,bag,bagValue=0,0,0,0
 local t=0;local deepest=1
 local goal=W.prestigeGoal(run-1)
 local perm=W.permanentMiningBonus(run-1)
 local drones={}
 for i=1,fleet do drones[i]={free=0,slot=i} end
 local claims={}
 local nextReport=300
 local firstPack=nil
 local function cap() return math.floor(SIM.BASE_CAP*math.clamp(1+capacity,.25,3)+1e-6) end
 local function spend()
  local bought=true
  while bought do
   bought=false
   -- packs first (cards are the run's main growth), then Quartz shop items
   local price=W.price({run={packIndex=packs}})
   local pickPower=(cards.Q_POWER or 0)<6 and mining<3
   if wallet>=price and (pickPower or (cards.Q_CARGO or 0)<4 or (cards.Q_WIDE_CUT or 0)<3) then
    wallet-=price;packs+=1;bought=true
    if not firstPack then firstPack=t;event(run,t,'first pack ('..price..' Q)') end
    -- greedy pick: alternate power / cargo / wide cut
    local order=packs%3==1 and {'Q_POWER','Q_CARGO','Q_WIDE_CUT'} or (packs%3==2 and {'Q_CARGO','Q_POWER','Q_WIDE_CUT'} or {'Q_WIDE_CUT','Q_POWER','Q_CARGO'})
    for _,id in ipairs(order) do
     local n=cards[id] or 0
     if id=='Q_POWER' and n<6 and mining<3 then cards[id]=n+1;mining+=.5;break end
     if id=='Q_CARGO' and n<4 and capacity<2 then cards[id]=n+1;capacity+=.5;break end
     if id=='Q_WIDE_CUT' and n<3 then cards[id]=n+1;cut+=.35;break end
    end
   end
   for _,id in ipairs({'quartz_power','quartz_backpack'}) do
    local e=S.BY_ID[id];local lv=shopLv[id]
    if lv<e.max then local c=S.cost(e,lv)
     if wallet>=c and ((id=='quartz_power' and mining<3) or (id=='quartz_backpack' and capacity<2)) then
      wallet-=c;shopLv[id]=lv+1;bought=true
      if id=='quartz_power' then mining+=.5 else capacity+=.5 end
     end
    end
   end
  end
 end
 local prestiged=false;local pendU,pendV,sellTime,trips=0,0,0,0
 while t<SIM.HORIZON do
  -- next free drone
  local d=drones[1];for _,x in ipairs(drones) do if x.free<d.free then d=x end end
  t=math.max(t,d.free)
  local taken={};for _,ids in pairs(claims) do for _,id in ipairs(ids) do taken[id]=true end end
  local seed=D.pick(cube,{focusX=focusX,focusZ=focusZ,taken=taken,random=rnd,now=t})
  if not seed then misses=(misses or 0)+1;if misses>40 then cube=D.build(t+run);gems=D.placeGems(cube,D.rng(t));claims={};misses=0;event(run,t,'chunk exhausted, moved to a fresh chunk') end;focusX=(focusX+23)%W0;focusZ=(focusZ+37)%W0;continue end
  local cs=D.CHUNK_SIZES[D.STRIKER_CHUNKS[(d.slot-1)%4+1]]*(1+math.clamp(cut,0,2))
  local ids=D.chunk(cube,seed,cs,taken,rnd)
  local hp=D.chunkHp(cube,ids,cs)
  local dps=SIM.DPS*math.clamp(1+mining,.1,4)*(1+perm)
  local dur=hp/dps+SIM.OVERHEAD
  for _,id in ipairs(ids) do D.remove(cube,id) end
  local vol=D.volume(cube,ids)
  local L=cube.cells[ids[1]].layer;deepest=math.max(deepest,L)
  local units=D.rockDrops(vol);local value=units*rockValue(L)
  for _,id in ipairs(ids) do local g=gems[id];if g then local c=cube.cells[id];units+=g.count;value+=g.count*gemValue(g.tier,c.area*(c.y1-c.y0)) end end
  d.free=t+dur
  -- bag: take what fits (the rest is lost here; in game it waits up to 150 s)
  pendU+=units;pendV+=value
  local take=math.min(pendU,cap()-bag)
  if take>0 then local share=pendV*take/pendU;bag+=take;bagValue+=share;pendU-=take;pendV-=share end
  if bag>=cap() then
   t=t+SIM.SELL_TRIP;sellTime+=SIM.SELL_TRIP;trips+=1
   for _,x in ipairs(drones) do x.free=math.max(x.free,t) end
   wallet+=math.floor(bagValue);earned+=math.floor(bagValue);bag=0;bagValue=0
   spend()
   if earned>=goal and not prestiged then
    event(run,t,string.format('PRESTIGE goal %d; deepest L%d; packs %d; mining x%.2f; bag %d; %d sell trips (%.0f%% of time)',goal,deepest,packs,(1+mining)*(1+perm),cap(),trips,100*sellTime/t))
    prestiged=true;break
   end
  end
  if t>=nextReport then event(run,t,string.format('earned %d Q, deepest L%d, packs %d, next pack %d, bag cap %d, mining x%.2f',earned,deepest,packs,W.price({run={packIndex=packs}}),cap(),(1+mining)*(1+perm)));nextReport+=300 end
 end
 if not prestiged then event(run,t,'no prestige within horizon; earned '..earned);break end
 fleet+=1
end
for _,l in ipairs(log) do print(l) end
"""
def run(script,*extra):
    with tempfile.NamedTemporaryFile('w',suffix='.lua',delete=False) as f: f.write(script)
    r=subprocess.run([str(luau),f.name,*extra],capture_output=True,text=True)
    if r.returncode: sys.exit(r.stdout+r.stderr[-3000:])
    return r.stdout
print('Layer economics (4 seeds):')
print(run(layers,'-a','4'))
print('Progression timeline (ideal player):')
print(run(timeline))

