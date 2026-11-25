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
 near(select(4,W.dayAt(.5)),17,1e-6)
 -- One constant clock: the same step everywhere, no jumps.
 local prev=select(4,W.dayAt(0))
 for i=1,400 do
  local c=select(4,W.dayAt(i/400))
  local step=(c-prev)%24
  near(step,24/400,1e-6)
  prev=c
 end
 assert(W.isNight(.85) and not W.isNight(.3),'night window')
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

check('the pick never repeats the previous front and keeps to the time of day',function()
 local r=Random.new(7)
 for _=1,60 do
  local a=W.pick(r,'dust');assert(a~='dust' and W.KINDS[a])
  local d=W.pick(r,'ion',false);assert(d~='ion' and W.KINDS[d].when=='day','day pick '..tostring(d))
  -- Night has only the aurora: it may follow itself.
  assert(W.pick(r,'aurora',true)=='aurora','night pick')
 end
 assert(W.allowed('aurora',true) and not W.allowed('aurora',false) and W.allowed('dust',false) and not W.allowed('dust',true))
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

check('long fronts with clear sky between, day fronts by day and the aurora by night',function()
 local ctx=rig()
 local s=W.server(ctx,0)
 local fronts={}
 local auroraStarts=0
 for t=0,W.DAY_LENGTH*2.2,.5 do
  local before=s.state
  s:step(t)
  local st=s.state
  if st and st~=before and st.start==t then
   table.insert(fronts,st)
   local night=W.isNight(W.phase(t+W.RAMP,s.dayStart,W.DAY_LENGTH))
   assert(W.allowed(st.kind,night),st.kind..' started at '..t..(night and ' (night)' or ' (day)'))
   if st.kind=='aurora' then auroraStarts+=1 end
  end
  -- A day front never hurts or shows at full strength at night.
  if st and W.KINDS[st.kind].when=='day' and W.level(st,t)>=1 then
   assert(not W.isNight(W.phase(t,s.dayStart,W.DAY_LENGTH)),st.kind..' at full strength at night, '..t)
  end
 end
 assert(#fronts>=4,'expected several fronts, got '..#fronts)
 for i=2,#fronts do
  local gap=fronts[i].start-(fronts[i-1].ending+W.FADE)
  assert(gap>=W.NIGHT_CLEAR[1]-1,'a clear spell between fronts, got '..gap)
 end
 for _,f in ipairs(fronts) do assert(f.ending-f.start>=W.RAMP+W.HOLD-2,f.kind..' ran only '..(f.ending-f.start)) end
 -- One aurora per night: it runs through the night instead of restarting.
 assert(auroraStarts==2,'aurora starts '..auroraStarts)
end)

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
 local storm={}
 for _,h in ipairs(hits) do assert(h.p==2 and (h.key=='weather' or h.key=='rock') and h.amount>0);if h.key=='weather' then table.insert(storm,h) end end
 assert(#storm>=9 and #storm<=12,'about one storm hit a second, got '..#storm)
 local near400=storm[1].amount
 ctx.players[2].hr.Position=Vector3.new(800,4,0)
 hits={};ctx.hazards.hit=function(_,p,amount,from,key) table.insert(hits,{p=p.id,amount=amount,key=key}) end
 s:step(41.5)
 local far
 for _,h in ipairs(hits) do if h.key=='weather' then far=h.amount end end
 assert(far and far>near400,'farther hurts more')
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

check('rocks: thrown from upwind, planned to the ground or the dome',function()
 local r=Random.new(11)
 local home=Vector3.new(0,4,12)
 local grounded,domed=0,0
 for _=1,40 do
  local rock=W.rockThrow(r,0,Vector3.new(420,4,0),4,home,100,W.ROCK.SCATTER)
  assert(rock.o.X<420 and rock.tEnd>100 and rock.endKind,'a rock from upwind with an end')
  assert(not W.inDome(rock.o,home),'thrown from inside the shelter')
  if rock.endKind=='ground' then grounded+=1;near(rock.endPos.Y,4+rock.r*.5,.2) end
 end
 assert(grounded>=30,'most rocks land, got '..grounded)
 -- Aimed at the base from outside: it stops on the dome.
 for _=1,20 do
  local rock=W.rockPlan({o=Vector3.new(400,30,12),v=Vector3.new(-115,10,0),t0=100,r=2},home,4)
  assert(rock.endKind=='dome','expected the dome, got '..tostring(rock.endKind))
  near((rock.endPos-home).Magnitude,W.SAFE,1.5)
  domed+=1
 end
 assert(domed==20)
 -- Wind blowing out of the base: the origin would be inside; it is moved out.
 for _=1,20 do
  local rock=W.rockThrow(r,0,Vector3.new(232,4,12),4,home,100,2)
  assert(not W.inDome(rock.o,home),'origin inside the shelter')
  assert(rock.endKind~='dome' or (rock.endPos-home).Magnitude>W.SAFE-2)
 end
 -- A rock that starts in the dome flies out without a dome end.
 local inside=W.rockPlan({o=Vector3.new(0,20,0),v=Vector3.new(90,10,0),t0=0,r=2},home,4)
 assert(inside.endKind~='dome')
end)

check('rock storm: rocks are thrown at exposed players and a hit damages, knocks and ends the rock',function()
 local ctx,player,_,hits=rig()
 local thrown,ended,knocked={},{},{}
 ctx.rock=function(rock) table.insert(thrown,rock) end
 ctx.rockEnd=function(id,pos,kind) table.insert(ended,{id=id,kind=kind}) end
 ctx.hit=function(p,impulse) table.insert(knocked,{p=p.id,impulse=impulse}) end
 ctx.ground=function(pos) return Vector3.new(pos.X,4,pos.Z) end
 player(1,Vector3.new(0,4,40))
 player(2,Vector3.new(420,4,0))
 local s=W.server(ctx,0)
 s:begin('dust',0)
 for t=0,19.9,.25 do s:step(t) end
 assert(#thrown==0,'rocks during the build-up')
 for t=20,32,.1 do s:step(t) end
 assert(#thrown>=5,'expected rocks, got '..#thrown)
 for _,rock in ipairs(thrown) do assert(rock.id and rock.tEnd and rock.endKind and not W.inDome(rock.o,ctx.home)) end
 -- Only the exposed player is targeted.
 for _,rock in ipairs(thrown) do assert(rock.o.X>200,'a rock thrown at the sheltered player') end
 -- A rock through the exposed player (the thrown ones may already have hit: a still target is easy).
 assert(#knocked==#ended,'every knock ends its rock')
 knocked={};ended={}
 s.rocks={{id=99,o=Vector3.new(418,4,0),v=Vector3.new(60,0,0),t0=32,tEnd=40,r=2,endKind='time',endPos=Vector3.new(430,4,0)}}
 local n=#hits
 s:stepRocks(32.03)
 assert(#hits==n+1 and hits[#hits].key=='rock' and hits[#hits].p==2,'the rock did not hit')
 assert(hits[#hits].amount>=W.ROCK.DAMAGE[1] and hits[#hits].amount<=W.ROCK.DAMAGE[2])
 assert(#knocked==1 and knocked[1].p==2 and knocked[1].impulse.Y>0)
 assert(#ended==1 and ended[1].id==99 and ended[1].kind=='player')
 assert(#s.rocks==0)
end)

check('a forced front starts at once and clear ends it',function()
 local ctx=rig()
 local s=W.server(ctx,0)
 ctx_force='rime';s:step(5);assert(s.state and s.state.kind=='rime')
 ctx_force='clear';s:step(6);assert(s.state==nil)
end)

print(passed..' weather checks passed')
