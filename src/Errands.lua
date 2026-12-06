-- Foreman's board and the hub supply crate. Pure rules shared by profile
-- validation, the server and tests. Rewards are Quartz worth about one pack
-- at the player's current pack price, so they stay useful at every stage
-- without counting toward prestige (only sold Quartz does).
local E={HOURLY=3600,DAILY=20*3600,STREAK_RESET=48*3600,MAX_STREAK=7,MAX_STEP=100000,MIN_REWARD=10}
-- kind 'count': progress since the job became active. kind 'reach': a level
-- the player has reached at any time (deepest dig layer, prestiges).
E.STATS={'sold','packs','breaks','deepest'}
E.JOBS={
 {stat='breaks',goal=10,title='Break 10 rocks',hint='Pin a spot near rock and let your drones work.',reward=.6},
 {stat='sold',goal=40,title='Sell 40 Quartz',hint='Carry ore back to the counter, or let Emptiers do it.',reward=.8},
 {stat='packs',goal=1,title='Buy your first pack',hint='The Pack Counter is in the hub.',reward=1},
 {stat='deepest',kind='reach',goal=2,title='Dig down to layer 2',hint='Keep your crew on one spot to go deeper.',reward=1},
 {stat='breaks',goal=60,title='Break 60 rocks',hint='More drones on one spot break rock faster.',reward=1},
 {stat='sold',goal=160,title='Sell 160 Quartz',hint='Deeper layers pay more per haul.',reward=1},
 {stat='packs',goal=3,title='Buy 3 packs',hint='Stacked upgrades get stronger each time.',reward=1},
 {stat='prestiges',kind='reach',goal=1,title='Earn a prestige drone',hint='Reach the Next drone goal, then visit the beacon.',reward=2},
 {stat='deepest',kind='reach',goal=4,title='Dig down to layer 4',hint='Each layer holds a richer ore.',reward=1.5},
 {stat='breaks',goal=250,title='Break 250 rocks',hint='Bigger crews clear more at once.',reward=1.5},
 {stat='sold',goal=1000,title='Sell 1,000 Quartz',hint='Gems from deep layers sell for the most.',reward=2},
 {stat='packs',goal=10,title='Buy 10 packs',hint='',reward=2},
 {stat='prestiges',kind='reach',goal=2,title='Earn a second prestige drone',hint='',reward=3},
 {stat='deepest',kind='reach',goal=7,title='Dig down to layer 7',hint='',reward=2},
}
-- After the authored chain the board keeps offering bigger repeat jobs.
E.REPEAT={
 {stat='breaks',goal=300,title='Break %s rocks',grow=1.35},
 {stat='sold',goal=1500,title='Sell %s Quartz',grow=1.35},
 {stat='packs',goal=6,title='Buy %s packs',grow=1.2},
}
local function integer(n,max) return type(n)=='number' and n==n and n>=0 and n%1==0 and n<=(max or 1e14) end
local function commas(n)
 local s=tostring(math.floor(n));local out=s:reverse():gsub('(%d%d%d)','%1,'):reverse()
 return (out:gsub('^,',''))
end
E.commas=commas
function E.fresh()
 return {step=1,start=0,stats={sold=0,packs=0,breaks=0,deepest=0},hourlyAt=0,dailyAt=0,streak=0}
end
function E.validate(s)
 if type(s)~='table' or type(s.stats)~='table' then return false,'Missing foreman board' end
 if not integer(s.step,E.MAX_STEP) or s.step<1 or not integer(s.start) then return false,'Invalid foreman job' end
 for _,key in ipairs(E.STATS) do if not integer(s.stats[key]) then return false,'Invalid foreman stat' end end
 for key in pairs(s.stats) do if not table.find(E.STATS,key) then return false,'Unknown foreman stat' end end
 if not integer(s.hourlyAt) or not integer(s.dailyAt) or not integer(s.streak,E.MAX_STREAK) then return false,'Invalid supply crate state' end
 return true
end
function E.job(step)
 local authored=E.JOBS[step]
 if authored then return authored end
 local k=step-#E.JOBS-1
 local base=E.REPEAT[k%#E.REPEAT+1]
 local round=math.floor(k/#E.REPEAT)
 local goal=math.floor(base.goal*base.grow^round+.5)
 return {stat=base.stat,goal=goal,title=string.format(base.title,commas(goal)),hint='',reward=2,repeating=true}
end
local function value(s,profile,stat)
 if stat=='prestiges' then return profile and profile.prestiges or 0 end
 return s.stats[stat] or 0
end
function E.progress(s,profile)
 local job=E.job(s.step)
 local now=value(s,profile,job.stat)
 local done=job.kind=='reach' and now or math.max(0,now-s.start)
 return math.min(done,job.goal),job.goal,job
end
function E.complete(s,profile)
 local done,goal=E.progress(s,profile)
 return done>=goal
end
function E.reward(job,packPrice)
 local price=type(packPrice)=='number' and packPrice==packPrice and packPrice>0 and packPrice or 20
 return math.max(E.MIN_REWARD,math.ceil(price*(job.reward or 1)))
end
-- Counters only grow. 'deepest' keeps the highest value seen.
function E.count(s,stat,n)
 if type(s)~='table' or type(s.stats)~='table' or not table.find(E.STATS,stat) or not integer(n) then return false end
 if stat=='deepest' then
  if n<=s.stats.deepest then return false end
  s.stats.deepest=math.min(n,1e6)
 else
  if n==0 then return false end
  s.stats[stat]=math.min(s.stats[stat]+n,1e13)
 end
 return true
end
local function credit(profile,amount)
 local wallet=profile.run and profile.run.wallet
 if type(wallet)~='table' or not integer(wallet.Quartz) or not integer(wallet.Quartz+amount) or wallet.Quartz+amount>=1e14 then return false end
 wallet.Quartz+=amount;profile.run.credits=wallet.Quartz
 return true
end
-- expectedStep makes a repeated click (or a replayed request) harmless.
function E.claimJob(profile,expectedStep,packPrice)
 local s=profile.errands
 if type(s)~='table' then return false,'Board unavailable' end
 if expectedStep~=s.step then return false,'That job was already handed in' end
 if not E.complete(s,profile) then return false,'Job not finished yet' end
 local job=E.job(s.step)
 local amount=E.reward(job,packPrice)
 if not credit(profile,amount) then return false,'Wallet full' end
 s.step+=1
 local nextJob=E.job(s.step)
 s.start=nextJob.kind=='reach' and 0 or value(s,profile,nextJob.stat)
 return true,{quartz=amount,title=job.title,step=s.step}
end
function E.hourlyIn(s,now) return s.hourlyAt==0 and 0 or math.max(0,E.HOURLY-(now-s.hourlyAt)) end
function E.hourlyReady(s,now) return E.hourlyIn(s,now)==0 end
function E.dailyIn(s,now) return s.dailyAt==0 and 0 or math.max(0,E.DAILY-(now-s.dailyAt)) end
function E.dailyReady(s,now) return E.dailyIn(s,now)==0 end
-- The streak counts days in a row (each claim at least 20 h after the last);
-- missing more than 48 h starts it over. Day 7 repeats once reached.
function E.nextStreak(s,now)
 if s.dailyAt>0 and now-s.dailyAt<=E.STREAK_RESET then return math.min(E.MAX_STREAK,s.streak+1) end
 return 1
end
function E.supplyReward(kind,streak,packPrice)
 if kind=='hourly' then return E.reward({reward=.5},packPrice) end
 return E.reward({reward=1+.25*(math.clamp(streak,1,E.MAX_STREAK)-1)},packPrice)
end
function E.claimSupply(profile,kind,now,packPrice)
 local s=profile.errands
 if type(s)~='table' or not integer(now) then return false,'Crate unavailable' end
 if kind=='hourly' then
  if not E.hourlyReady(s,now) then return false,'The next crate is still on its way' end
  local amount=E.supplyReward('hourly',0,packPrice)
  if not credit(profile,amount) then return false,'Wallet full' end
  s.hourlyAt=now
  return true,{quartz=amount,kind=kind}
 elseif kind=='daily' then
  if not E.dailyReady(s,now) then return false,'Come back tomorrow for the next daily crate' end
  local streak=E.nextStreak(s,now)
  local amount=E.supplyReward('daily',streak,packPrice)
  if not credit(profile,amount) then return false,'Wallet full' end
  s.dailyAt=now;s.streak=streak
  return true,{quartz=amount,kind=kind,streak=streak}
 end
 return false,'Unknown crate'
end
-- What the client draws. Times are seconds left, so client clocks don't matter.
function E.view(profile,now,packPrice)
 local s=profile.errands
 if type(s)~='table' then return nil end
 local done,goal,job=E.progress(s,profile)
 local upcoming=E.nextStreak(s,now)
 return {step=s.step,title=job.title,hint=job.hint,done=done,goal=goal,complete=done>=goal,reward=E.reward(job,packPrice),
  hourlyIn=E.hourlyIn(s,now),hourlyReward=E.supplyReward('hourly',0,packPrice),
  dailyIn=E.dailyIn(s,now),dailyReward=E.supplyReward('daily',upcoming,packPrice),
  streak=s.streak,nextStreak=upcoming}
end
-- Overclock: breaks the player's crew makes sometimes leave a token. Walking
-- into it stacks a timed boost on the crew's mining damage. Runtime only
-- (not saved), like a short field buff.
E.Overclock={CHANCE=.07,MAX_TOKENS=3,TOKEN_LIFE=20,REACH=7,MAX_STACKS=10,PER_STACK=.06,DURATION=30}
local O=E.Overclock
function O.fresh() return {stacks=0,untilAt=0,tokens=0} end
function O.active(b,now) return b~=nil and b.stacks>0 and now<b.untilAt end
function O.multiplier(b,now) return O.active(b,now) and 1+O.PER_STACK*b.stacks or 1 end
function O.shouldDrop(b,roll) return b.tokens<O.MAX_TOKENS and roll<O.CHANCE end
function O.collect(b,now)
 b.stacks=(O.active(b,now) and b.stacks or 0)
 b.stacks=math.min(O.MAX_STACKS,b.stacks+1);b.untilAt=now+O.DURATION
 return b.stacks
end
function O.expire(b,now)
 if b.stacks>0 and now>=b.untilAt then b.stacks=0;return true end
 return false
end
return E
