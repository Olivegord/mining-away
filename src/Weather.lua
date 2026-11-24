--!strict
-- Weather and the day-night cycle (owner, Nov 24: "add a weather system to
-- the game, with a litle bit of sci fi extreme conditions that are cool and
-- understated and not cartoony. use the current lighting presets as part of
-- a new day night cycle too, with weather that works on both. some weither
-- like rock storm reduces visibility and does damage, punishing you for
-- going too far from the base. of course there is like 20 seconds where the
-- effects start up until when you actually start taking damage").
--
-- The server owns the clock, the fronts and every hit; clients draw from
-- the replicated state (workspace attributes MA_DayStart / MA_DayLength /
-- MA_Weather and the WeatherStrike event). The rules here are pure so they
-- can be tested without the engine.
local W={}

W.RAMP=20 -- seconds a front builds up before it can hurt anyone
W.FADE=14 -- seconds it takes to clear after it ends
W.SAFE=210 -- studs (flat) from the base: sheltered, covers Plot 1
W.FAR=560 -- studs: fully exposed
W.DAY_LENGTH=16*60
W.CLEAR={60,140} -- seconds of open sky between fronts
W.FIRST={40,80} -- the first front after the server starts

-- harm: 'storm' hurts every exposed player over time, 'strike' aims
-- telegraphed discharges at exposed players, nil is weather only.
W.KINDS={
 dust={name='Rock storm',harm='storm',weight=3,duration={75,115}},
 ion={name='Ion front',harm='strike',weight=2,duration={65,100}},
 ash={name='Ashfall',weight=2,duration={90,140}},
 rime={name='Rime haze',weight=2,duration={90,140}},
}
W.ORDER={'dust','ion','ash','rime'}

-- Rock storm: damage per second at the edge of shelter and far out.
W.STORM_DPS={2,10}
-- Ion front: a strike lands ARM seconds after its mark appears, hits
-- within RADIUS, and an exposed player draws one every INTERVAL seconds
-- (sooner the farther out they are).
W.STRIKE={ARM=1.7,RADIUS=7,DAMAGE=34,INTERVAL={9,4.5},LEAD=1.1,SCATTER=5}

-- The day: the existing lighting presets in order (FunFX.LIGHTS: 1 Pastel
-- day, 2 Sunset, 3 Shadow day, 4 Night, 5 Dawn), holding at each and
-- blending between. clock runs on past 24 through the night (mod 24).
W.DAY={
 {at=0,light=5,clock=6.2},
 {at=.06,light=1,clock=8.2},
 {at=.36,light=1,clock=12.9},
 {at=.44,light=3,clock=14.5},
 {at=.56,light=3,clock=16.1},
 {at=.63,light=2,clock=17.2},
 {at=.69,light=2,clock=17.6}, -- never later than the owner's Sunset (17.6)
 {at=.77,light=4,clock=21},
 {at=.93,light=4,clock=27.5},
 {at=1,light=5,clock=30.2},
}
-- Where a new server starts the day: mid morning.
W.START_PHASE=.12

local function smooth(t: number): number
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
W.smooth=smooth

function W.phase(now: number,start: number,length: number): number
 if length<=0 then return W.START_PHASE end
 return ((now-start)/length)%1
end

-- The two presets to blend at this phase, the blend (0 = all a) and the
-- clock time (0..24).
function W.dayAt(phase: number): (number,number,number,number)
 phase=phase%1
 local days=W.DAY
 for i=1,#days-1 do
  local a,b=days[i],days[i+1]
  if phase>=a.at and phase<b.at then
   local u=(phase-a.at)/(b.at-a.at)
   local clock=(a.clock+(b.clock-a.clock)*u)%24
   return a.light,b.light,(a.light==b.light) and 0 or smooth(u),clock
  end
 end
 local last=days[#days]
 return last.light,last.light,0,last.clock%24
end

function W.isNight(phase: number): boolean
 local a,b,t=W.dayAt(phase)
 return (a==4 and t<.5) or (b==4 and t>=.5)
end

-- 0 inside shelter, rising smoothly to 1 at FAR.
function W.exposure(distance: number): number
 return smooth((distance-W.SAFE)/(W.FAR-W.SAFE))
end

function W.flatDistance(a: Vector3,b: Vector3): number
 local d=a-b
 return math.sqrt(d.X*d.X+d.Z*d.Z)
end

-- How strong a front is now: builds over RAMP, holds, clears over FADE.
function W.level(state: any,now: number): number
 if type(state)~='table' or not state.kind then return 0 end
 if now<state.start then return 0 end
 if now<state.start+W.RAMP then return smooth((now-state.start)/W.RAMP) end
 if now<state.ending then return 1 end
 return 1-smooth((now-state.ending)/W.FADE)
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

-- A weighted pick that never repeats the previous front.
function W.pick(random: Random,previous: string?): string
 local total=0
 for _,key in ipairs(W.ORDER) do if key~=previous then total+=W.KINDS[key].weight end end
 local roll=random:NextNumber()*total
 for _,key in ipairs(W.ORDER) do
  if key~=previous then
   roll-=W.KINDS[key].weight
   if roll<=0 then return key end
  end
 end
 for _,key in ipairs(W.ORDER) do if key~=previous then return key end end
 return W.ORDER[1]
end

-- Server: one front at a time, shared by every player.
-- ctx: players (profiles), root(p) -> HumanoidRootPart?, home, hazards
-- (PlayerHazards), random, publish(key,value), strike(position,at),
-- ground(position) -> Vector3, force() -> string? (a front to start now).
local Server={};Server.__index=Server
W.Server=Server
function W.server(ctx: any,now: number)
 local self=setmetatable({ctx=ctx,random=ctx.random or Random.new(),state=nil,strikes={},nextStormAt=0},Server)
 self.dayStart=now-W.START_PHASE*W.DAY_LENGTH
 self.nextAt=now+self.random:NextNumber(W.FIRST[1],W.FIRST[2])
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
  value=string.format('{"kind":"%s","start":%.3f,"ending":%.3f,"wind":%.4f,"safe":%d,"far":%d,"hx":%.2f,"hz":%.2f}',
   s.kind,s.start,s.ending,s.wind,W.SAFE,W.FAR,home.X,home.Z)
 end
 self.ctx.publish('MA_Weather',value)
end
function Server:begin(kind: string,now: number)
 local spec=W.KINDS[kind];if not spec then return end
 local duration=self.random:NextNumber(spec.duration[1],spec.duration[2])
 self.state={kind=kind,start=now,ending=now+W.RAMP+duration,wind=self.random:NextNumber(0,math.pi*2)}
 self.last=kind
 self.strikes={}
 for _,p in pairs(self.ctx.players) do p.wxStrikeAt=nil end
 self:publish()
end
function Server:finish(now: number)
 self.state=nil
 self.strikes={}
 self.nextAt=now+self.random:NextNumber(W.CLEAR[1],W.CLEAR[2])
 self:publish()
end
-- How exposed a player is (0 sheltered .. 1), and their root part.
function Server:exposed(p: any): (number,any)
 local hr=self.ctx.root(p)
 if not hr then return 0,nil end
 return W.exposure(W.flatDistance(hr.Position,self.ctx.home)),hr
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
  if now>=self.nextAt then self:begin(W.pick(self.random,self.last),now) end
  return
 end
 if now>=s.ending+W.FADE then self:finish(now);return end
 local spec=W.KINDS[s.kind]
 local harmful=W.harmful(s,now)
 if harmful and spec.harm=='storm' and now>=self.nextStormAt then
  self.nextStormAt=now+1
  for _,p in pairs(ctx.players) do
   local e,hr=self:exposed(p)
   if e>0 and hr and ctx.hazards then
    -- From high overhead: a roof or an overhang is cover.
    ctx.hazards:hit(p,W.stormDps(e),hr.Position+Vector3.new(0,70,0),'weather',.9)
   end
  end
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
