-- Appended to the real server bundle. API doubles: no Studio visuals or networking.
local checks=0;local uid=93000
local E=Consumables.Errands
local function check(name,fn) local ok,err=pcall(fn);assert(ok,name..': '..tostring(err));checks+=1;print('PASS errands server '..name) end
local function advance(seconds) for _=1,math.ceil(seconds*60) do realTime+=1/60;heartbeat:Fire(1/60) end end
local function fixture()
 uid+=1;local pl=player(uid);players.PlayerAdded:Fire(pl);local p=assert(profiles[uid]);advance(.1);return pl,p
end
local function fire(pl,action,payload)
 local p=profiles[pl.UserId];p.tokens=7;p.bucketAt=now
 command.OnServerEvent:Fire(pl,action,payload);advance(.2)
end
check('the published profile carries the board view',function()
 local pl,p=fixture();p.publishDirty=true;publish(p)
 local view=Http:JSONDecode(pl:GetAttribute('MA_Profile')).errandsView
 local stats=assert(pl:FindFirstChild('leaderstats'))
 assert(stats:FindFirstChild('Drones').Value==#data(p).fleet and stats:FindFirstChild('Jobs').Value==0 and stats:FindFirstChild('Prestiges').Value==0)
 assert(view and view.step==1 and view.title==E.JOBS[1].title and view.complete==false and view.hourlyIn==0)
end)
check('breaks and sales count; a finished job hands in once for Quartz',function()
 local pl,p=fixture();local before=data(p).run.wallet.Quartz
 for _=1,10 do scene.errandCount(p,'breaks',1) end
 fire(pl,'ClaimJob',{step=1})
 local price=Ca.price(data(p));local reward=E.reward(E.JOBS[1],price)
 assert(data(p).errands.step==2,'step '..data(p).errands.step)
 -- The pack price can move with the wallet; the reward used the price before the claim.
 assert(data(p).run.wallet.Quartz>before and data(p).run.credits==data(p).run.wallet.Quartz)
 local after=data(p).run.wallet.Quartz
 fire(pl,'ClaimJob',{step=1});fire(pl,'ClaimJob',{step=2})
 assert(data(p).run.wallet.Quartz==after and data(p).errands.step==2)
 assert(reward>=E.MIN_REWARD)
 scene.sendSaleReceipt(p,'sale-test',{runId=data(p).run.id,quartz=17,units=1,cargo={}},false)
 assert(data(p).errands.stats.sold==17)
end)
check('malformed claims are ignored',function()
 local pl,p=fixture();for _=1,10 do scene.errandCount(p,'breaks',1) end
 for _,payload in ipairs({nil,'x',{step=0},{step=1.5},{step=1e9},{kind='weekly'}}) do fire(pl,'ClaimJob',payload) end
 fire(pl,'ClaimCrate',{kind='weekly'});fire(pl,'ClaimCrate','hourly')
 assert(data(p).errands.step==1 and data(p).errands.hourlyAt==0)
 scene.errandCount(p,'bogus',3);scene.errandCount(p,'breaks',-1);scene.errandCount(p,'breaks',.5)
 assert(data(p).errands.stats.breaks==10 and Pro.validate(data(p),uid))
end)
check('hourly and daily crates pay once per cooldown',function()
 local pl,p=fixture();local q=data(p).run.wallet.Quartz
 fire(pl,'ClaimCrate',{kind='hourly'});local afterHourly=data(p).run.wallet.Quartz
 assert(afterHourly>q and data(p).errands.hourlyAt>0)
 fire(pl,'ClaimCrate',{kind='hourly'});assert(data(p).run.wallet.Quartz==afterHourly)
 fire(pl,'ClaimCrate',{kind='daily'});assert(data(p).errands.streak==1 and data(p).run.wallet.Quartz>afterHourly)
 assert(Pro.validate(data(p),uid))
end)
check('overclock tokens drop from breaks, are collected by walking in, and boost damage for a while',function()
 local pl,p=fixture();local O=E.Overclock;local chance=O.CHANCE;O.CHANCE=1
 local hr=pl.Character.HumanoidRootPart
 local d=assert(p.drones[1]);assert(scene.overclock(d)==1)
 scene.overclockDrop(p,hr.Position+Vector3.new(30,0,0))
 local token=assert(root:FindFirstChild('OverclockTokens'):FindFirstChild('OverclockToken'))
 assert(token:GetAttribute('OwnerUserId')==pl.UserId and p.overclock.tokens==1)
 for _=1,5 do scene.overclockDrop(p,hr.Position+Vector3.new(30,0,0)) end
 assert(p.overclock.tokens==O.MAX_TOKENS,'tokens capped')
 advance(.2);assert(not pl:GetAttribute('MA_Overclock'),'too far away to collect')
 pl.Character:PivotTo(CFrame.new(hr.Position+Vector3.new(30,0,0)));advance(.2)
 assert(pl:GetAttribute('MA_Overclock')==O.MAX_TOKENS and p.overclock.tokens==0,tostring(pl:GetAttribute('MA_Overclock')))
 assert(math.abs(scene.overclock(d)-(1+O.PER_STACK*O.MAX_TOKENS))<1e-9)
 local _,other=fixture();assert(scene.overclock(other.drones[1])==1,'boost belongs to one player')
 p.overclock.untilAt=now;advance(.1) -- jump to the end of the boost instead of simulating 30 s
 assert(scene.overclock(d)==1 and pl:GetAttribute('MA_Overclock')==nil)
 scene.overclockDrop(p,hr.Position+Vector3.new(300,0,0));scene.overclockTokens[#scene.overclockTokens].expiresAt=now;advance(.1)
 assert(p.overclock.tokens==0 and #scene.overclockTokens==0,'unclaimed tokens expire')
 O.CHANCE=chance
end)
print(checks..' errands server checks; not Studio visual, networking or fun evidence')
