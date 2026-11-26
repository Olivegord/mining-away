-- Gear Shop 1x / MAX (Nov 25 UI overhaul: "a nice scrollable grid shop with
-- buy 1x, buy max buttons"): one receipt buys up to `count` levels, stops at
-- the first the wallet cannot cover, never passes the max, and replays once.
-- (Run in Studio Edit with the Shops bundle; ShopView.affordable, the shop's
-- preview, was checked against it there too.)
local Shops=require('../src/Shops')
local function profile(cash) return {run={id='r1',wallet={Quartz=cash}},receipts={},gear={}} end
local out={}
local function check(cond,msg) if not cond then error('FAIL '..msg) end;table.insert(out,'ok '..msg) end
local reach=Shops.GEAR_BY_ID.reach
local prices={};local sum=0
for l=0,reach.max-1 do prices[l]=Shops.gearPrice(reach,l) end
-- 1x
local p=profile(1000)
local ok,r=Shops.buyGear(p,'reach',0,'t1','r1',1)
check(ok and r.level==1 and r.levels==1 and p.run.wallet.Quartz==1000-prices[0],'1x buys one level')
-- replay
local ok2,r2=Shops.buyGear(p,'reach',0,'t1','r1',1)
check(ok2 and r2.level==1 and p.run.wallet.Quartz==1000-prices[0],'receipt replay charges once')
-- max with partial affordability
p=profile(prices[0]+prices[1]+prices[2]+5)
ok,r=Shops.buyGear(p,'reach',0,'t2','r1',reach.max)
check(ok and r.levels==3 and p.gear.reach==3 and p.run.wallet.Quartz==5,'MAX stops at what the wallet covers')
-- max with everything affordable, capped at max
p=profile(1e6)
ok,r=Shops.buyGear(p,'reach',0,'t3','r1',99)
check(ok and p.gear.reach==reach.max,'MAX never passes the max level')
-- cannot afford the first
p=profile(prices[0]-1)
ok,r=Shops.buyGear(p,'reach',0,'t4','r1',5)
check(not ok and p.run.wallet.Quartz==prices[0]-1 and (p.gear.reach or 0)==0,'nothing bought without the first price')
-- bad counts fall back to one
p=profile(1e6)
ok,r=Shops.buyGear(p,'reach',0,'t5','r1','lots')
check(ok and r.levels==1,'a non-number count buys one')
ok,r=Shops.buyGear(p,'reach',1,'t6','r1',-3)
check(not ok or r.levels==1,'a negative count buys at most one')
-- old callers (no count)
p=profile(1e6)
ok,r=Shops.buyGear(p,'mouth',0,'t7','r1')
check(ok and r.levels==1,'no count buys one')
-- stale level refused
ok,r=Shops.buyGear(p,'mouth',0,'t8','r1',3)
check(not ok,'a stale level is refused')
return table.concat(out,'\n')
