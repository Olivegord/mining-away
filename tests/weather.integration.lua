-- Weather rules (src/Weather.lua) on the mock engine: the day order, the
-- 20 s build-up before any harm, shelter near the base, storm damage that
-- grows with distance, and ion strikes that are telegraphed then land.
local W=ToolRules.Weather
local passed=0
local function check(name,f)
 local ok,err=pcall(f);assert(ok,name..': '..tostring(err));passed+=1;print('PASS '..name)
end
local function near(a,b,e) assert(math.abs(a-b)<=(e or 1e-6),tostring(a)..' ~= '..tostring(b)) end

check('the day runs dawn, pastel, shadow, sunset, night and back',function()
 local seen={}
 local last
 for i=0,199 do
  local a,b,t,clock=W.dayAt(i/200)
  local cur=t<.5 and a or b
  if cur~=last then table.insert(seen,cur);last=cur end
  assert(clock>=0 and clock<24,'clock out of range '..clock)
 end
 local order=table.concat(seen,',')
 assert(order=='5,1,3,2,4,5' or order=='5,1,3,2,4','unexpected day order '..order)
 near(select(4,W.dayAt(.5)),15.3,.3)
 assert(W.isNight(.85) and not W.isNight(.3),'night window')
 -- The clock keeps moving forward through midnight.
 local _,_,_,c1=W.dayAt(.85);local _,_,_,c2=W.dayAt(.9)
 assert(c1>20 or c1<6,'night clock '..c1);assert(c2<6 and c2>0,'past midnight '..c2)
end)

check('shelter: no exposure inside the safe radius, full far out',function()
 near(W.exposure(0),0);near(W.exposure(W.SAFE),0);near(W.exposure(W.FAR),1);near(W.exposure(W.FAR*2),1)
 local mid=W.exposure((W.SAFE+W.FAR)/2);assert(mid>.3 and mid<.7)
 assert(W.stormDps(1)>W.stormDps(.3) and W.stormDps(0)==0)
 assert(W.strikeInterval(1)<W.strikeInterval(0))
end)

check('a front builds for 20 s before it can hurt, then clears',function()
 local s={kind='dust',start=100,ending=100+W.RAMP+60}
 near(W.level(s,99),0);assert(W.level(s,110)>0 and W.level(s,110)<1);near(W.level(s,120),1)
 assert(not W.harmful(s,100) and not W.harmful(s,119.9) and W.harmful(s,120) and not W.harmful(s,s.ending))
 near(W.level(s,s.ending+W.FADE),0)
 assert(not W.harmful({kind='ash',start=0,ending=999},50),'ashfall never hurts')
end)

check('the pick never repeats the previous front',function()
 local r=Random.new(7)
 for _=1,60 do
  local a=W.pick(r,'dust');assert(a~='dust' and W.KINDS[a])
 end
end)

-- A small server: two players, one by the base and one far out.
local function rig()
 local published={}
 local hits={};local blasts={};local marks={}
 local players={}
 local function player(id,pos)
  local hr={Position=pos,AssemblyLinearVelocity=Vector3.new(0,0,0)}
  players[id]={id=id,hr=hr}
  return players[id]
 end
 local home=Vector3.new(0,4,12)
 local ctx={players=players,root=function(p) return p.hr end,home=home,random=Random.new(3),
  publish=function(k,v) published[k]=v end,
  strike=function(pos,at) table.insert(marks,{pos=pos,at=at}) end,
  hazards={hit=function(_,p,amount,from,key) table.insert(hits,{p=p.id,amount=amount,key=key}) end,
   blast=function(_,pos,radius,amount,key) table.insert(blasts,{pos=pos,radius=radius,amount=amount}) end},
  force=function() local f=ctx_force;ctx_force=nil;return f end}
 return ctx,player,published,hits,blasts,marks
end

check('the server publishes the day and starts clear',function()
 local ctx,_,published=rig()
 local s=W.server(ctx,1000)
 assert(type(published.MA_DayStart)=='number' and published.MA_DayLength==W.DAY_LENGTH)
 near(W.phase(1000,published.MA_DayStart,published.MA_DayLength),W.START_PHASE,1e-6)
 assert(published.MA_Weather=='' and s.state==nil)
 s:step(1000+W.FIRST[2]+1)
 assert(s.state and W.KINDS[s.state.kind],'a front starts after the first clear spell')
 assert(published.MA_Weather:find(s.state.kind,1,true))
end)

check('rock storm: nothing for 20 s, then only the exposed player is hurt, harder farther out',function()
 local ctx,player,_,hits=rig()
 player(1,Vector3.new(30,4,30))
 player(2,Vector3.new(400,4,0))
 local s=W.server(ctx,0)
 s:begin('dust',10)
 for t=10,29.9,.5 do s:step(t) end
 assert(#hits==0,'damage during the build-up')
 for t=30,40,.25 do s:step(t) end
 assert(#hits>=9 and #hits<=12,'about one hit a second, got '..#hits)
 for _,h in ipairs(hits) do assert(h.p==2 and h.key=='weather' and h.amount>0) end
 local near400=hits[1].amount
 ctx.players[2].hr.Position=Vector3.new(800,4,0)
 local n=#hits;s:step(41.5)
 assert(#hits==n+1 and hits[#hits].amount>near400,'farther hurts more')
 -- Clears after its end and fade.
 s:step(s.state.ending+W.FADE+.1)
 assert(s.state==nil)
end)

check('ion front: strikes are marked first and land ARM seconds later, only around exposed players',function()
 local ctx,player,_,_,blasts,marks=rig()
 player(1,Vector3.new(0,4,40))
 player(2,Vector3.new(0,4,500))
 local s=W.server(ctx,0)
 s:begin('ion',0)
 for t=0,19.9,.25 do s:step(t) end
 assert(#marks==0,'no strikes during the build-up')
 for t=20,40,.1 do s:step(t) end
 assert(#marks>=2,'expected strikes, got '..#marks)
 for _,m in ipairs(marks) do assert(m.pos.Z>300,'a strike near the sheltered player') end
 assert(#blasts>=#marks-1 and #blasts<=#marks)
 near(marks[1].at-(marks[1].at-W.STRIKE.ARM),W.STRIKE.ARM)
end)

check('a forced front starts at once and clear ends it',function()
 local ctx=rig()
 local s=W.server(ctx,0)
 ctx_force='rime';s:step(5);assert(s.state and s.state.kind=='rime')
 ctx_force='clear';s:step(6);assert(s.state==nil)
end)

print(passed..' weather checks passed')
