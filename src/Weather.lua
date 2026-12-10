--!strict
-- Weather and the day-night cycle (owner, Nov 24: "add a weather system to
-- the game, with a litle bit of sci fi extreme conditions that are cool and
-- understated and not cartoony. use the current lighting presets as part of
-- a new day night cycle too, with weather that works on both. some weither
-- like rock storm reduces visibility and does damage, punishing you for
-- going too far from the base. of course there is like 20 seconds where the
-- effects start up until when you actually start taking damage").
-- Then (Nov 24, later): skyboxes and lighting must change with it, 90 s per
-- preset for testing, far more danger and scale: giant distant lightning,
-- rocks flying in the wind that can hit and ragdoll you, and a visible
-- shelter dome at the base that rocks thud against; inside it the storm is
-- muffled.
--
-- The server owns the clock, the fronts, every rock that can hit and every
-- hit; clients draw from the replicated state (workspace attributes
-- MA_DayStart / MA_DayLength / MA_Weather and the WeatherStrike /
-- WeatherRock / WeatherRockEnd / WeatherHit events). The rules here are pure
-- so they can be tested without the engine.
local W={}

W.RAMP=20 -- seconds a front builds up before it can hurt anyone
W.FADE=14 -- seconds it takes to clear after it ends
-- Owner, Nov 26: "the shield wall should be smaller, only protecting the
-- shop area". It covered Plot 1 (210); now it is the hub plaza, the shops,
-- the sell stations, the benches and the lamps (the farthest lamp stands 71
-- studs from DepotHome), and the dig field is outside it.
W.SAFE=78 -- studs from the base: the shelter dome's radius
W.FAR=560 -- studs: fully exposed
W.BLEND=14 -- seconds a preset spends blending into the next
W.CLEAR={40,75} -- seconds of open sky between fronts (unused while PERIOD is set)
W.FIRST={20,40} -- the first front after the server starts (unused while PERIOD is set)
W.HOLD=80 -- seconds at full strength a front must have before dusk or dawn to start
W.NIGHT_CLEAR={15,30} -- a shorter clear spell into the night: the night is short and is the aurora's
-- Owner, Nov 24: "make the weather also change every minute". While set, a
-- new front begins every PERIOD seconds, in W.ORDER, with no clear spell:
-- it builds for RAMP, holds, and clears in the last FADE. nil restores the
-- random fronts with clear sky between them. Owner, Nov 25: "make weather
-- events last longer, and also have a period of break in between them":
-- back to fronts of their own length with a clear spell (W.CLEAR) between.
W.PERIOD=nil

-- harm: 'storm' throws rocks at exposed players (a hit ragdolls them),
-- 'strike' aims telegraphed discharges at exposed players (a hit knocks them
-- over), nil is weather only. Nobody is hurt (owner, Nov 26: "no dying").
-- when: 'day' or 'night' (owner, Nov 25: "queue some weather events for
-- only day and night. for example night should only have aurora for now").
W.KINDS={
 dust={name='Rock storm',harm='storm',weight=3,duration={120,170},when='day'},
 ion={name='Ion front',harm='strike',weight=2,duration={110,160},when='day'},
 ash={name='Ashfall',weight=2,duration={140,200},when='day'},
 rime={name='Rime haze',weight=2,duration={140,200},when='day'},
 -- Rain (owner, Dec 9: "add rain ... make sure it is good and not sloppy
 -- and not distracting and subtle but also rainy"): a soft steady day rain,
 -- harmless; the drones shake it off after (DroneAntics A.SHAKE).
 rain={name='Rain',weight=3,duration={120,170},when='day'},
 -- Owner, Nov 24: "one can be aurora borealis and stuff with really no haze and just nice auroras".
 aurora={name='Aurora',weight=2,duration={120,180},when='night'},
}
W.ORDER={'dust','ion','rain','ash','rime','aurora'}

-- Rock storm: damage per second at the edge of shelter and far out.
W.STORM_DPS={2,8}
-- Rocks in the wind (server-thrown at exposed players; the clients also draw
-- their own harmless ones). G is the drop, SPEED the wind carry, EVERY the
-- seconds between throws at one player, HIT the radius added to the rock's.
W.ROCK={G=-16,SPEED={58,88},EVERY={1.4,2.6},FROM={95,140},HEIGHT={5,22},SIZE={1.2,3},
 AIM=.45,SCATTER=9,LEAD=.9,HIT=2.6,DAMAGE={12,26},IMPULSE=46,LIFE=4.5,STEP=.05}
-- Ion front: a strike lands ARM seconds after its mark appears, hits
-- within RADIUS, and an exposed player draws one every INTERVAL seconds
-- (sooner the farther out they are).
W.STRIKE={ARM=1.7,RADIUS=7,DAMAGE=34,INTERVAL={9,4.5},LEAD=1.1,SCATTER=5}

-- The day: the clock runs at ONE constant rate (owner, Nov 24: "make sure
-- the day night cycle does not have giant jumps in the sun and moon, but
-- rather a constant cycling speed"), 24 hours over DAY_LENGTH seconds from
-- CLOCK0. The lighting presets (FunFX.LIGHTS: 1 Pastel day, 2 Sunset,
-- 3 Shadow day, 4 Night, 5 Dawn) are windows of that clock, each blending
-- into the next over the last BLEND seconds of its window.
-- (Owner, Dec 8: "add the day night cycle back, make it like 10 minutes in
-- the real game, but for now make it every 1 min": DAY_LENGTH is 60 while
-- the owner tests it; DAY_LENGTH_GAME is the real game's, put it in its
-- place when the test is over. Owner, Dec 9: the release fixes, so the real
-- game's 10 minutes. Set DAY_LENGTH to 60 again for a quick look at a day.)
W.DAY_LENGTH_GAME=600
W.DAY_LENGTH=W.DAY_LENGTH_GAME
-- Calm (owner, Nov 26: "disable all weather events for now and just make it
-- day"): no fronts start. Set false to bring the weather back.
W.CALM=true
-- The clock stands still at CALM_PHASE (11:00, inside Clear day) while
-- DAY_STILL is set; since Dec 8 it runs again (the weather stays calm).
W.DAY_STILL=false
W.CALM_PHASE=(11-5)/24
W.CLOCK0=5
-- {light, from clock, to clock, blend hours (optional)}. (Owner, Nov 25:
-- "somehow dusk is the darkest, then night hits, and it suddenly becomes
-- bright": Sunset was held until 19:00, an hour after Roblox's sun sets at
-- 18:00, so dusk lost its sun and went dark, then blended up into a Night
-- lit more than the day. Sunset now hands over to Night across the sunset
-- itself, 17.3 to 18.3, so the fill rises as the sun goes and the total
-- keeps falling; Night is lit below dusk, Dawn above Night.)
-- The day's own slot is Clear day (6, Nov 26: readable, not a flashbang);
-- the Pastel day (1) is still on the lamp.
W.DAY_ORDER={{5,5,7.5},{6,7.5,13.5},{3,13.5,16.5},{2,16.5,18.3,1},{4,18.3,29}}
W.DAY={}
do
 for _,entry in ipairs(W.DAY_ORDER) do
  -- (BLEND was tuned on a 450 s day: a share of the day, so a shorter or
  -- longer day blends the same way.)
  local blend=entry[4] and entry[4]/24 or W.BLEND/450
  local at,to=(entry[2]-W.CLOCK0)/24,(entry[3]-W.CLOCK0)/24
  table.insert(W.DAY,{at=at,light=entry[1]})
  table.insert(W.DAY,{at=math.max(at,to-blend),light=entry[1]})
 end
 table.insert(W.DAY,{at=1,light=W.DAY_ORDER[1][1]})
end
function W.clockAt(phase: number): number
 return (W.CLOCK0+(phase%1)*24)%24
end
-- Where a new server starts the day: the pastel morning.
W.START_PHASE=1/#W.DAY_ORDER

local function smooth(t: number): number
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
W.smooth=smooth

function W.phase(now: number,start: number,length: number): number
 if W.DAY_STILL then return W.CALM_PHASE end
 if length<=0 then return W.START_PHASE end
 return ((now-start)/length)%1
end

-- The two presets to blend at this phase, the blend (0 = all a) and the
-- clock time (0..24).
function W.dayAt(phase: number): (number,number,number,number)
 phase=phase%1
 local days=W.DAY
 local clock=W.clockAt(phase)
 for i=1,#days-1 do
  local a,b=days[i],days[i+1]
  if phase>=a.at and phase<b.at then
   local u=(phase-a.at)/(b.at-a.at)
   return a.light,b.light,(a.light==b.light) and 0 or smooth(u),clock
  end
 end
 local last=days[#days]
 return last.light,last.light,0,clock
end

function W.isNight(phase: number): boolean
 local a,b,t=W.dayAt(phase)
 return (a==4 and t<.5) or (b==4 and t>=.5)
end

-- 0 inside the shelter, rising smoothly to 1 at FAR.
function W.exposure(distance: number): number
 return smooth((distance-W.SAFE)/(W.FAR-W.SAFE))
end

function W.flatDistance(a: Vector3,b: Vector3): number
 local d=a-b
 return math.sqrt(d.X*d.X+d.Z*d.Z)
end

-- The shelter dome is a sphere of radius SAFE centred on the base at
-- ground level: half of it stands over the base.
function W.inDome(position: Vector3,home: Vector3): boolean
 local d=position-home
 return d.X*d.X+d.Y*d.Y+d.Z*d.Z<W.SAFE*W.SAFE
end

-- How strong a front is now: builds over RAMP, holds, clears over FADE.
function W.level(state: any,now: number): number
 if type(state)~='table' or not state.kind then return 0 end
 if now<state.start then return 0 end
 if now<state.start+W.RAMP then return smooth((now-state.start)/W.RAMP) end
 if now<state.ending then return 1 end
 return 1-smooth((now-state.ending)/W.FADE)
end

-- The front whose mark ore takes now (Workshop.WEATHER_MODS): from halfway
-- through its build-up until it has half cleared. nil under a clear sky.
W.MARK_LEVEL=.5
function W.mark(state: any,now: number): string?
 if type(state)~='table' or not state.kind or not W.KINDS[state.kind] then return nil end
 return W.level(state,now)>=W.MARK_LEVEL and state.kind or nil
end

-- True once the build-up is over and until the front ends.
function W.harmful(state: any,now: number): boolean
 if type(state)~='table' or not state.kind then return false end
 local kind=W.KINDS[state.kind]
 return kind~=nil and kind.harm~=nil and now>=state.start+W.RAMP and now<state.ending
end

function W.stormDps(exposure: number): number
 if exposure<=0 then return 0 end
 local lo,hi=W.STORM_DPS[1],W.STORM_DPS[2]
 return lo+(hi-lo)*exposure^1.2
end

function W.strikeInterval(exposure: number): number
 local a,b=W.STRIKE.INTERVAL[1],W.STRIKE.INTERVAL[2]
 return a+(b-a)*math.clamp(exposure,0,1)
end

-- A weighted pick among the fronts allowed now (night: true/false; nil
-- allows all) that never repeats the previous one unless it is the only one.
function W.pick(random: Random,previous: string?,night: boolean?): string?
 local keys={}
 for _,key in ipairs(W.ORDER) do
  if night==nil or W.allowed(key,night) then table.insert(keys,key) end
 end
 if #keys==0 then return nil end
 if #keys>1 then
  for i=#keys,1,-1 do if keys[i]==previous then table.remove(keys,i) end end
 end
 local total=0
 for _,key in ipairs(keys) do total+=W.KINDS[key].weight end
 local roll=random:NextNumber()*total
 for _,key in ipairs(keys) do
  roll-=W.KINDS[key].weight
  if roll<=0 then return key end
 end
 return keys[#keys]
end

-- Rocks: a rock is {o=origin, v=velocity, t0=start, r=radius}; its path is
-- a throw under W.ROCK.G. plan() walks the path and sets where it ends:
-- tEnd and endKind 'dome' (it hits the shelter) or 'ground' (it lands on
-- groundY) or 'time' (it flew its LIFE). The server and every client plan
-- the same rock the same way.
function W.rockAt(rock: any,t: number): Vector3
 local u=math.max(0,t-rock.t0)
 return Vector3.new(rock.o.X+rock.v.X*u,rock.o.Y+rock.v.Y*u+.5*W.ROCK.G*u*u,rock.o.Z+rock.v.Z*u)
end
function W.rockPlan(rock: any,home: Vector3,groundY: number)
 local step=W.ROCK.STEP
 local startInside=W.inDome(rock.o,home)
 local last=rock.o
 for i=1,math.ceil(W.ROCK.LIFE/step) do
  local t=rock.t0+i*step
  local p=W.rockAt(rock,t)
  if not startInside and W.inDome(p,home) then
   -- The hit point: where the line from the last sample crosses the sphere.
   local d=p-last
   local lo,hi=0,1
   for _=1,10 do
    local mid=(lo+hi)/2
    if W.inDome(last+d*mid,home) then hi=mid else lo=mid end
   end
   local hit=last+d*lo
   rock.tEnd=t-step+step*lo;rock.endKind='dome';rock.endPos=hit
   return rock
  end
  if p.Y<=groundY+rock.r*.5 then
   local u=(last.Y-(groundY+rock.r*.5))/math.max(1e-3,last.Y-p.Y)
   rock.tEnd=t-step+step*math.clamp(u,0,1);rock.endKind='ground';rock.endPos=Vector3.new(last.X+(p.X-last.X)*u,groundY+rock.r*.5,last.Z+(p.Z-last.Z)*u)
   return rock
  end
  last=p
 end
 rock.tEnd=rock.t0+W.ROCK.LIFE;rock.endKind='time';rock.endPos=last
 return rock
end
-- A throw from upwind of `target`, arriving there at about `speed`.
-- `random` is any object with NextNumber(a,b). scatter is the miss radius.
function W.rockThrow(random: any,wind: number,target: Vector3,groundY: number,home: Vector3,t0: number,scatter: number): any
 local R=W.ROCK
 local dir=Vector3.new(math.cos(wind),0,math.sin(wind))
 local side=Vector3.new(-dir.Z,0,dir.X)
 local from=random:NextNumber(R.FROM[1],R.FROM[2])
 local o=target-dir*from+side*random:NextNumber(-30,30)+Vector3.new(0,random:NextNumber(R.HEIGHT[1],R.HEIGHT[2]),0)
 -- Never from inside the shelter: an origin that lands in it is moved out
 -- radially, so the rock leaves from just outside the shell.
 if W.inDome(o,home) then
  local out=Vector3.new(o.X-home.X,0,o.Z-home.Z)
  local u=out.Magnitude>1 and out.Unit or -dir
  o=Vector3.new(home.X+u.X*(W.SAFE+18),o.Y,home.Z+u.Z*(W.SAFE+18))
 end
 local angle=random:NextNumber(0,math.pi*2)
 local miss=random:NextNumber(0,scatter)
 local aim=target+Vector3.new(math.cos(angle),0,math.sin(angle))*miss
 local flat=Vector3.new(aim.X-o.X,0,aim.Z-o.Z)
 local distance=math.max(1,math.sqrt(flat.X*flat.X+flat.Z*flat.Z))
 local speed=random:NextNumber(R.SPEED[1],R.SPEED[2])
 local T=distance/speed
 local vy=(aim.Y-o.Y-.5*R.G*T*T)/T
 local v=Vector3.new(flat.X/distance*speed,vy,flat.Z/distance*speed)
 local rock={o=o,v=v,t0=t0,r=random:NextNumber(R.SIZE[1],R.SIZE[2]),spin=random:NextNumber(0,1000)}
 return W.rockPlan(rock,home,groundY)
end

-- Server: one front at a time, shared by every player.
-- ctx: players (profiles), root(p) -> HumanoidRootPart?, home, hazards
-- (PlayerHazards), random, publish(key,value), strike(position,at),
-- rock(rock), rockEnd(id,position,kind), hit(p,impulse), ground(position)
-- -> Vector3, force() -> string? (a front to start now).
local Server={};Server.__index=Server
W.Server=Server
function W.server(ctx: any,now: number)
 local self=setmetatable({ctx=ctx,random=ctx.random or Random.new(),state=nil,strikes={},rocks={},rockSerial=0,nextStormAt=0},Server)
 self.dayStart=now-W.START_PHASE*W.DAY_LENGTH
 self.nextAt=W.PERIOD and now+8 or now+self.random:NextNumber(W.FIRST[1],W.FIRST[2])
 self.orderIndex=0
 ctx.publish('MA_DayStart',self.dayStart)
 ctx.publish('MA_DayLength',W.DAY_LENGTH)
 self:publish()
 return self
end
function Server:publish()
 local s=self.state
 local home=self.ctx.home
 local value=''
 if s then
  value=string.format('{"kind":"%s","start":%.3f,"ending":%.3f,"wind":%.4f,"safe":%d,"far":%d,"hx":%.2f,"hy":%.2f,"hz":%.2f}',
   s.kind,s.start,s.ending,s.wind,W.SAFE,W.FAR,home.X,home.Y,home.Z)
 end
 self.ctx.publish('MA_Weather',value)
end
function Server:begin(kind: string,now: number)
 local spec=W.KINDS[kind];if not spec then return end
 local duration=W.PERIOD and (W.PERIOD-W.RAMP-W.FADE-1) or self.random:NextNumber(spec.duration[1],spec.duration[2])
 -- A day front has cleared by nightfall (and the reverse): it is cut short
 -- where the time of day turns, never under 30 s at full strength.
 if spec.when then
  local night=spec.when=='night'
  for t=now+W.RAMP,now+W.RAMP+duration+W.FADE,2 do
   if self:nightAt(t)~=night then duration=math.max(30,t-now-W.RAMP-W.FADE);break end
  end
 end
 self.state={kind=kind,start=now,ending=now+W.RAMP+duration,wind=self.random:NextNumber(0,math.pi*2)}
 self.periodAt=now+(W.PERIOD or 0)
 self.last=kind
 self.strikes={};self.rocks={}
 for _,p in pairs(self.ctx.players) do p.wxStrikeAt=nil;p.wxRockAt=nil end
 self:publish()
end
-- In W.ORDER while PERIOD is set (so a test sees each in turn), else random;
-- either way only the fronts allowed for the time of day once it has built
-- up. nil: none fits (stays clear).
function Server:nextKind(now: number): string?
 if W.CALM then return nil end
 local night=self:nightAt(now+W.RAMP)
 -- Too close to dusk or dawn for a front to build and hold a while (HOLD
 -- seconds at full strength): the sky stays clear until the turn.
 if self:nightAt(now+W.RAMP+W.HOLD+W.FADE)~=night then return nil end
 if W.PERIOD then
  for _=1,#W.ORDER do
   self.orderIndex=(self.orderIndex or 0)%#W.ORDER+1
   local key=W.ORDER[self.orderIndex]
   if W.allowed(key,night) then return key end
  end
  return nil
 end
 return W.pick(self.random,self.last,night)
end
function Server:finish(now: number)
 self.state=nil
 self.strikes={};self.rocks={}
 if W.PERIOD then
  self.nextAt=math.max(now,self.periodAt or now)
 else
  local wait=self.random:NextNumber(W.CLEAR[1],W.CLEAR[2])
  if self:nightAt(now+wait) then wait=self.random:NextNumber(W.NIGHT_CLEAR[1],W.NIGHT_CLEAR[2]) end
  self.nextAt=now+wait
 end
 self:publish()
end
-- Whether a front may start when it is (or is not) night.
function W.allowed(kind: string,night: boolean): boolean
 local spec=W.KINDS[kind]
 if not spec then return false end
 if spec.when=='night' then return night end
 if spec.when=='day' then return not night end
 return true
end
-- Night at server time `now` for a day that started at dayStart.
function Server:nightAt(now: number): boolean
 return W.isNight(W.phase(now,self.dayStart,W.DAY_LENGTH))
end
-- How exposed a player is (0 sheltered .. 1), and their root part.
function Server:exposed(p: any): (number,any)
 local hr=self.ctx.root(p)
 if not hr then return 0,nil end
 if W.inDome(hr.Position,self.ctx.home) then return 0,hr end
 return W.exposure(W.flatDistance(hr.Position,self.ctx.home)),hr
end
function Server:throwRock(p: any,hr: any,now: number)
 local ctx=self.ctx
 local v=hr.AssemblyLinearVelocity
 local target=hr.Position+Vector3.new(v.X,0,v.Z)*W.ROCK.LEAD
 local groundY=(ctx.ground and ctx.ground(target) or Vector3.new(target.X,target.Y-3,target.Z)).Y
 local tight=self.random:NextNumber()<W.ROCK.AIM
 local rock=W.rockThrow(self.random,self.state.wind,target,groundY,ctx.home,now,tight and 1.5 or W.ROCK.SCATTER)
 self.rockSerial+=1
 rock.id=self.rockSerial
 table.insert(self.rocks,rock)
 if ctx.rock then ctx.rock(rock) end
end
function Server:stepRocks(now: number)
 local ctx=self.ctx
 for i=#self.rocks,1,-1 do
  local rock=self.rocks[i]
  if now>=rock.tEnd then
   table.remove(self.rocks,i)
  else
   local pos=W.rockAt(rock,now)
   for _,p in pairs(ctx.players) do
    local e,hr=self:exposed(p)
    if e>0 and hr then
     local d=hr.Position-pos
     if d.Magnitude<rock.r+W.ROCK.HIT then
      local size=(rock.r-W.ROCK.SIZE[1])/(W.ROCK.SIZE[2]-W.ROCK.SIZE[1])
      local damage=W.ROCK.DAMAGE[1]+(W.ROCK.DAMAGE[2]-W.ROCK.DAMAGE[1])*size
      local flat=Vector3.new(rock.v.X,0,rock.v.Z)
      local away=flat.Magnitude>.01 and flat.Unit or Vector3.new(1,0,0)
      if ctx.hazards then ctx.hazards:hit(p,damage,pos,'rock',.4) end
      if ctx.hit then ctx.hit(p,away*W.ROCK.IMPULSE*(.7+.5*size)+Vector3.new(0,W.ROCK.IMPULSE*.45,0)) end
      if ctx.rockEnd then ctx.rockEnd(rock.id,pos,'player') end
      table.remove(self.rocks,i)
      break
     end
    end
   end
  end
 end
end
function Server:step(now: number)
 local ctx=self.ctx
 local forced=ctx.force and ctx.force()
 if forced=='clear' then
  if self.state then self:finish(now) end
 elseif forced and W.KINDS[forced] then
  self:begin(forced,now)
 end
 local s=self.state
 if not s then
  if now>=self.nextAt then
   local kind=self:nextKind(now)
   if kind then self:begin(kind,now) else self.nextAt=now+5 end
  end
  return
 end
 -- A night front runs on through the night instead of fading out and
 -- building again each period (the aurora would blink every minute).
 if now>=s.ending and now<s.ending+1 and W.KINDS[s.kind].when=='night' and self:nightAt(now+W.RAMP) then
  s.ending+=(W.PERIOD or 60)
  self.periodAt=(self.periodAt or now)+(W.PERIOD or 0)
  self:publish()
 end
 if now>=s.ending+W.FADE then self:finish(now);return end
 local spec=W.KINDS[s.kind]
 local harmful=W.harmful(s,now)
 if harmful and spec.harm=='storm' then
  -- No damage over time any more (owner, Nov 26: "no dying"); only a
  -- rock that actually hits you knocks you over.
  for _,p in pairs(ctx.players) do
   local e,hr=self:exposed(p)
   if e>0 and hr then
    if not p.wxRockAt then p.wxRockAt=now+self.random:NextNumber(.5,1.5)
    elseif now>=p.wxRockAt then
     p.wxRockAt=now+self.random:NextNumber(W.ROCK.EVERY[1],W.ROCK.EVERY[2])*(1.3-.5*e)
     self:throwRock(p,hr,now)
    end
   else
    p.wxRockAt=nil
   end
  end
  self:stepRocks(now)
 elseif harmful and spec.harm=='strike' then
  for _,p in pairs(ctx.players) do
   local e,hr=self:exposed(p)
   if e>0 and hr then
    if not p.wxStrikeAt then
     p.wxStrikeAt=now+self.random:NextNumber(1,3)
    elseif now>=p.wxStrikeAt then
     p.wxStrikeAt=now+W.strikeInterval(e)*self.random:NextNumber(.8,1.2)
     -- Aimed where they are heading, a little off: keep moving and it misses.
     local v=hr.AssemblyLinearVelocity
     local lead=Vector3.new(v.X,0,v.Z)*W.STRIKE.LEAD
     local angle=self.random:NextNumber(0,math.pi*2)
     local off=Vector3.new(math.cos(angle),0,math.sin(angle))*self.random:NextNumber(0,W.STRIKE.SCATTER)
     local point=hr.Position+lead+off
     point=ctx.ground and ctx.ground(point) or point
     local at=now+W.STRIKE.ARM
     table.insert(self.strikes,{position=point,at=at})
     if ctx.strike then ctx.strike(point,at) end
    end
   else
    p.wxStrikeAt=nil
   end
  end
 end
 for i=#self.strikes,1,-1 do
  local strike=self.strikes[i]
  if now>=strike.at then
   table.remove(self.strikes,i)
   if ctx.hazards then ctx.hazards:blast(strike.position+Vector3.new(0,2,0),W.STRIKE.RADIUS,W.STRIKE.DAMAGE,'ionstrike') end
  end
 end
end

return W
