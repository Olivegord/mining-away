-- The daily reward (owner, Dec 8: "there should be daily reward as a ui
-- square"). Seven days in a row, one claim a day (UTC, the same day as the
-- daily orders, Shops.Orders). Claim on each day in a row to walk the row;
-- miss a day and it starts again at day 1; after day 7 it starts again too.
-- Cash grows with you: it is a share of what your next Drone costs at the
-- Shell Shop (Shops.GEAR 'ball'), so it is worth the same few minutes of
-- play at any point. Dust is your best open ground's (Shops.areas), the
-- dust the better shops ask for. Day 7 is a free Drone (a bare body in the
-- bay, a drone core) and cash; with the bay full, double the cash instead.
-- Pure and shared: the server claims (scene.claimDaily, through transact),
-- the client draws the row (Presentation.Daily) from the published profile.
local Shops=require('./Shops')
local D={}
D.SECONDS=86400
-- (A missed day starts the row again. True keeps your place instead.)
D.KEEP_ON_MISS=false
D.FLOOR=500 -- the least a cash share is taken of
D.DAYS={
 {kind='cash',share=.5},
 {kind='dust',amount=100},
 {kind='cash',share=1},
 {kind='dust',amount=200},
 {kind='cash',share=1.5},
 {kind='dust',amount=300},
 {kind='drone',share=1,full=2},
}
function D.today(t: number?): number return math.floor((t or os.time())/D.SECONDS) end
-- Seconds until the next day starts.
function D.leftIn(t: number): number return (D.today(t)+1)*D.SECONDS-t end
-- Where p stands at time t: the day to claim (or claimed today), whether it
-- can be claimed now, and how many days of the row are done.
function D.state(p: any,t: number)
 local d=type(p)=='table' and type(p.daily)=='table' and p.daily or nil
 local today=D.today(t)
 local last=d and tonumber(d.day) or nil
 local streak=d and tonumber(d.streak) or 0
 -- (A claim dated later than today, from a server whose clock ran ahead,
 -- counts as today's: never a second claim.)
 if last and last>=today then return {day=streak,ready=false,done=streak,left=D.leftIn(t)} end
 local day=1
 if last and (last==today-1 or D.KEEP_ON_MISS) then day=streak%#D.DAYS+1 end
 return {day=day,ready=true,done=day-1,left=0}
end
-- A round, readable amount: two figures ($18,740 is $19,000).
function D.nice(n: number): number
 n=math.max(0,n)
 if n<100 then return math.floor(n/5+.5)*5 end
 local m=10^(math.floor(math.log10(n))-1)
 return math.floor(n/m+.5)*m
end
-- What a cash share is taken of: your next Drone's price, at least FLOOR.
function D.base(p: any): number
 local ball=Shops.GEAR_BY_ID.ball
 return math.max(D.FLOOR,Shops.gearPrice(ball,Shops.gearLevel(p,'ball')))
end
-- Day `day`'s reward for p: {kind, cash, ore, amount}.
function D.reward(p: any,day: number)
 local e=D.DAYS[math.clamp(math.floor(day),1,#D.DAYS)]
 if e.kind=='dust' then return {kind='dust',ore=Shops.areas(p),amount=e.amount} end
 return {kind=e.kind,cash=D.nice(D.base(p)*e.share),full=e.full and D.nice(D.base(p)*e.full) or nil}
end
function D.validate(d: any)
 if d==nil then return true end
 if type(d)~='table' then return false,'Invalid daily reward' end
 local day,streak=d.day,d.streak
 if type(day)~='number' or day%1~=0 or day<0 or day>1e7 then return false,'Invalid daily day' end
 if type(streak)~='number' or streak%1~=0 or streak<1 or streak>#D.DAYS then return false,'Invalid daily streak' end
 return true
end
-- Claims today's reward on p at time t. Repeating a transaction id returns
-- its first result (receipts), as every purchase does.
function D.claim(p: any,t: number,tx: string,expectedRun: string)
 if type(tx)~='string' or #tx<1 or #tx>128 then return false,'Invalid transaction ID' end
 if expectedRun~=p.run.id then return false,'Stale run' end
 for i=#p.receipts,1,-1 do local receipt=p.receipts[i]
  if receipt.operation=='Daily' and receipt.id==tx then return true,receipt.result end
 end
 local s=D.state(p,t)
 if not s.ready then return false,'Come back tomorrow' end
 local r=D.reward(p,s.day)
 local result={day=s.day,kind=r.kind,cash=0,runId=p.run.id}
 if r.kind=='dust' then
  result.ore=r.ore;result.amount=Shops.addDust(p,r.ore,r.amount)
 else
  local cash=r.cash
  if r.kind=='drone' then
   result.drone=Shops.Items.addBall(p)
   if not result.drone then cash=r.full or cash end
  end
  p.run.wallet.Quartz=math.min(2^50,(p.run.wallet.Quartz or 0)+cash);p.run.credits=p.run.wallet.Quartz
  result.cash=cash
 end
 p.daily={day=D.today(t),streak=s.day}
 table.insert(p.receipts,{operation='Daily',id=tx,runId=p.run.id,result=result})
 while #p.receipts>64 do table.remove(p.receipts,1) end
 return true,result
end
return D
