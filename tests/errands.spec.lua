local E=require('../src/Errands')
local C=require('../src/Consumables')
local P=require('../src/Profile')
local passed=0
local function check(name,fn) local ok,err=pcall(fn);assert(ok,name..': '..tostring(err));passed+=1;print('PASS errands '..name) end
local function profile()
 local p=P.new(42,7);p.run.wallet.Quartz=0;p.run.credits=0;return p
end
check('new profiles carry a valid fresh board',function()
 local p=profile();assert(C.Errands==E or C.Errands~=nil)
 assert(p.errands and p.errands.step==1);assert(P.validate(p,42))
end)
check('older saves without a board migrate to a fresh one',function()
 local p=profile();p.errands=nil
 local m=assert(P.migrate(p,42));assert(m.errands.step==1 and E.validate(m.errands))
end)
check('a bad board fails closed instead of being replaced',function()
 local p=profile();p.errands.step=0;assert(not P.validate(p,42))
 p=profile();p.errands.stats.sold=-1;assert(not P.validate(p,42))
 p=profile();p.errands.stats.bogus=1;assert(not P.validate(p,42))
 p=profile();p.errands.streak=E.MAX_STREAK+1;assert(not P.migrate(p,42))
end)
check('a count job needs progress made after it became active',function()
 local p=profile();local s=p.errands
 assert(E.job(1).stat=='breaks')
 assert(not E.complete(s,p));assert(not E.claimJob(p,1,20))
 E.count(s,'sold',30) -- sold before job 2 is active: must not count
 for _=1,9 do E.count(s,'breaks',1) end
 assert(not E.complete(s,p));E.count(s,'breaks',1);assert(E.complete(s,p))
 local ok,result=E.claimJob(p,1,20);assert(ok and result.quartz==12,result and result.quartz)
 assert(p.run.wallet.Quartz==12 and p.run.credits==12 and s.step==2)
 -- Job 2 (sell 40) counts only Quartz sold after it became active.
 local done,goal=E.progress(s,p);assert(done==0 and goal==40)
 E.count(s,'sold',25);E.count(s,'sold',0);done=E.progress(s,p);assert(done==25)
 E.count(s,'sold',100);done=E.progress(s,p);assert(done==40)
 assert(P.validate(p,42))
end)
check('the same step cannot be handed in twice',function()
 local p=profile();local s=p.errands;E.count(s,'breaks',10)
 assert(E.claimJob(p,1,20));local q=p.run.wallet.Quartz
 assert(not E.claimJob(p,1,20));assert(p.run.wallet.Quartz==q)
end)
check('reach jobs use the best ever value',function()
 local p=profile();local s=p.errands;s.step=4
 assert(E.job(4).kind=='reach' and E.job(4).stat=='deepest')
 E.count(s,'deepest',3);assert(not E.count(s,'deepest',2) and s.stats.deepest==3)
 assert(E.complete(s,p))
 s.step=8;assert(E.job(8).stat=='prestiges' and not E.complete(s,p))
 p.prestiges=1;assert(E.complete(s,p))
end)
check('rewards follow the pack price and never drop below the floor',function()
 assert(E.reward({reward=1},49)==49);assert(E.reward({reward=.6},5)==E.MIN_REWARD);assert(E.reward({reward=2},nil)==40)
end)
check('the board never runs out of jobs',function()
 local last=0
 for step=#E.JOBS+1,#E.JOBS+30 do
  local j=E.job(step);assert(j.goal>0 and type(j.title)=='string' and j.repeating)
  if j.stat=='breaks' then assert(j.goal>last);last=j.goal end
 end
 assert(E.job(#E.JOBS+4).title=='Break 405 rocks',E.job(#E.JOBS+4).title)
end)
check('hourly crate has a one hour cooldown',function()
 local p=profile();local s=p.errands;local t=1000000
 local ok,r=E.claimSupply(p,'hourly',t,30);assert(ok and r.quartz==15)
 assert(not E.claimSupply(p,'hourly',t+E.HOURLY-1,30));assert(p.run.wallet.Quartz==15)
 assert(E.claimSupply(p,'hourly',t+E.HOURLY,30));assert(s.hourlyAt==t+E.HOURLY)
 assert(not E.claimSupply(p,'weekly',t+9e6,30))
end)
check('daily streak grows, caps at seven and resets after two days',function()
 local p=profile();local s=p.errands;local t=2000000
 local ok,r=E.claimSupply(p,'daily',t,20);assert(ok and r.streak==1 and r.quartz==20)
 assert(not E.claimSupply(p,'daily',t+3600,20))
 for day=2,9 do
  t+=E.DAILY;ok,r=E.claimSupply(p,'daily',t,20);assert(ok and r.streak==math.min(day,7))
 end
 assert(r.quartz==E.reward({reward=2.5},20))
 t+=E.STREAK_RESET+1;ok,r=E.claimSupply(p,'daily',t,20);assert(ok and r.streak==1)
 assert(P.validate(p,42))
end)
check('view reports time left and the next reward',function()
 local p=profile();local s=p.errands;local t=3000000
 local v=E.view(p,t,20);assert(v.hourlyIn==0 and v.dailyIn==0 and v.nextStreak==1 and v.title=='Break 10 rocks')
 E.claimSupply(p,'hourly',t,20);v=E.view(p,t+600,20);assert(v.hourlyIn==E.HOURLY-600)
end)
check('a full wallet refuses the reward without advancing',function()
 local p=profile();p.run.wallet.Quartz=1e14-5;E.count(p.errands,'breaks',10)
 assert(not E.claimJob(p,1,20));assert(p.errands.step==1)
end)
check('overclock stacks to ten, refreshes its timer and expires',function()
 local O=E.Overclock;local b=O.fresh()
 assert(O.multiplier(b,0)==1)
 assert(O.collect(b,100)==1 and math.abs(O.multiplier(b,100)-1.06)<1e-9)
 for i=2,12 do O.collect(b,100+i) end
 assert(b.stacks==O.MAX_STACKS and b.untilAt==112+O.DURATION)
 assert(not O.expire(b,111+O.DURATION));assert(O.expire(b,112+O.DURATION) and O.multiplier(b,112+O.DURATION)==1)
 -- After it lapses the next token starts over at one stack.
 assert(O.collect(b,500)==1)
end)
check('overclock tokens are capped per player',function()
 local O=E.Overclock;local b=O.fresh()
 assert(O.shouldDrop(b,0) and not O.shouldDrop(b,O.CHANCE))
 b.tokens=O.MAX_TOKENS;assert(not O.shouldDrop(b,0))
end)
print(string.format('PASS errands %d checks',passed))
