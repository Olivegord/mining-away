-- The day-night cycle and the weather, drawn on this client from the
-- server's clock and fronts (Weather.lua). Owner, Nov 24: sci-fi extreme
-- conditions, "cool and understated and not cartoony", built on the
-- existing lighting presets, working by day and by night. Later the same
-- day: the sky and the lighting must change with it, far more danger and
-- scale (giant distant lightning, rocks flying in the wind that can hit and
-- ragdoll you), a visible shelter dome at the base that rocks thud against,
-- and a muffled storm inside it.
--
-- Every frame the day's two presets are blended (FunFX.lightValues), the
-- front's look is laid over them by its strength, and FunFX.writeLight
-- writes the result (the pit's shade goes on top there). The skybox, the
-- clouds and the sun rays follow the same state. The lamp by the dig field
-- can hold one preset; the weather still shows over it.
local Weather=require('./Weather')
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local TweenService=game:GetService('TweenService')
local Debris=game:GetService('Debris')
local Lighting=game:GetService('Lighting')
local V={};V.__index=V

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local function mul(a,b) return Color3.new(a.R*b.R,a.G*b.G,a.B*b.B) end
local function scale(c,k) return Color3.new(math.min(1,c.R*k),math.min(1,c.G*k),math.min(1,c.B*k)) end
local function lum(c) return .3*c.R+.59*c.G+.11*c.B end
local function ns(...) local t={} for i,v in ipairs({...}) do t[i]=NumberSequenceKeypoint.new(v[1],v[2],v[3] or 0) end return NumberSequence.new(t) end
-- Every round weather particle. Owner, Nov 26: "the circle ash particles
-- have a black outline. FIX THAT": Roblox's circleWhite.png keeps black in
-- its see-through pixels, so a particle that does not glow blends its edge
-- toward black. This soft dot (tools/soft_dot.py) is white in every pixel.
local DOT='rbxassetid://76952181097321'

-- Each front at full strength, laid over the day's light. air/decay are
-- daylight colors, darkened with the sky at night. Owner, Nov 25: "most of
-- the weather events are TOO opressive in their atmosphere effects. you
-- cant see anythign! they should be more of a tint then MEGA atmosohphere
-- ... keep fog for relevant ones, but make it distant ... use things liek
-- subtle screenshake, color grading etc ... never unreadible". Density stays
-- near the day's own (.28 authored), so the field and the base always read;
-- the fog only gathers far off (the rock storm and rime the most). Each
-- front is told apart by its grade, its sky, its particles and its motion
-- (V.MOTION), not by hiding the world.
V.LOOKS={
 -- Copper grit: a warm rust grade, a dusty horizon, gusts that shove the camera.
 dust={air=rgb(214,150,96),decay=rgb(130,80,46),density=.4,offset=.3,haze=2.4,glare=0,sun=.9,fill=.98,tint=rgb(255,214,170),bottom=rgb(90,40,10),
  exposure=.02,saturation=-.12,contrast=.08,sunTint=rgb(255,196,140),grade=rgb(255,226,196),hud=rgb(236,190,146),dome=rgb(255,196,140),
  cloud={cover=.72,density=.62,color=rgb(140,100,70)},bloom=.5,dof=.12},
 -- A charged violet cast, lightning walking the horizon, the ground steel-blue.
 ion={air=rgb(156,148,214),decay=rgb(70,60,120),density=.34,offset=.3,haze=1.6,glare=0,sun=.88,fill=.98,tint=rgb(226,228,255),bottom=rgb(20,16,70),
  exposure=0,saturation=-.12,contrast=.12,sunTint=rgb(198,204,255),grade=rgb(232,234,255),hud=rgb(180,194,255),dome=rgb(170,196,255),
  cloud={cover=.8,density=.66,color=rgb(70,68,104)},bloom=.8,dof=.1},
 -- Warm grey fallout drifting down: a faded, sepia-leaning grade.
 ash={air=rgb(184,172,160),decay=rgb(100,92,84),density=.32,offset=.28,haze=1.4,glare=0,sun=.9,fill=.98,tint=rgb(246,238,230),bottom=rgb(50,46,44),
  exposure=0,saturation=-.32,contrast=.02,sunTint=rgb(244,220,196),grade=rgb(246,236,224),hud=rgb(216,206,198),dome=rgb(236,222,210),
  cloud={cover=.76,density=.62,color=rgb(110,104,100)},bloom=.45,dof=.1},
 -- Cold and bright: a pale blue grade, ice glinting, mist far off.
 rime={air=rgb(214,228,244),decay=rgb(140,170,206),density=.36,offset=.3,haze=1.8,glare=.1,sun=.95,fill=1.02,tint=rgb(226,236,255),bottom=rgb(60,90,130),
  exposure=.06,saturation=-.2,contrast=0,sunTint=rgb(220,234,255),grade=rgb(226,238,255),hud=rgb(204,228,255),dome=rgb(200,232,255),
  cloud={cover=.8,density=.62,color=rgb(214,224,238)},bloom=.7,dof=.1},
 -- Rain (Dec 9; owner: "good and not sloppy and not distracting and subtle
 -- but also rainy"): a soft cool grey, the sun a little lower, the haze
 -- barely past the day's own so the field still reads; low grey cloud.
 rain={air=rgb(200,208,218),decay=rgb(122,134,150),density=.3,offset=.27,haze=1.2,glare=0,sun=.86,fill=.97,tint=rgb(234,240,248),bottom=rgb(62,72,88),
  exposure=-.02,saturation=-.14,contrast=.02,sunTint=rgb(216,226,242),grade=rgb(238,242,250),hud=rgb(200,214,232),dome=rgb(206,222,240),
  cloud={cover=.86,density=.6,color=rgb(152,160,172)},bloom=.4,dof=.1},
 -- Aurora (night only): no haze at all, the air clearer than the night's,
 -- curtains in the sky and their colour washing slowly over the ground.
 aurora={air=rgb(190,230,230),decay=rgb(110,160,190),density=0,offset=0,haze=0,glare=0,sun=1,fill=1,tint=rgb(232,255,246),bottom=rgb(20,60,70),
  exposure=0,saturation=.12,contrast=.06,sunTint=rgb(214,255,236),grade=rgb(232,252,246),hud=rgb(170,255,214),dome=rgb(150,255,210),
  cloud={cover=.08,density=.3,color=rgb(220,240,236)},clear=true,bloom=.6,dof=.08},
}
-- How each front moves the camera and the grade (owner: "subtle
-- screenshake"). Angles in radians, all tiny. rumble: a constant low
-- tremble while it is strong. gust: every gustEvery seconds a shove along
-- the wind that also dips the grade. shiver: a brief quick cold shudder.
V.MOTION={
 dust={rumble=.0009,gust=.0055,gustEvery={4,8},gustGrade={exposure=-.05,contrast=.05,saturation=-.05}},
 ion={rumble=.0004},
 rime={shiver=.0018,shiverEvery={7,13},shiverGrade={exposure=.05,saturation=-.06}},
}
local NIGHT_AIR=.8 -- the day sky's air brightness; darker skies darken the front
-- Skyboxes (free Creator Store skies, read in Edit on Nov 24 and deleted
-- again): "Sunset Dawn Skybox" (dearjournal), "Dark Night Sky" (Witkf1914)
-- The day keeps the authored sky. The fog takes its brightness from the
-- sky, so a dark storm skybox turned the fronts black (Play, Nov 24): the
-- rock storm runs under the warm sunset sky and colours the air itself.
V.SKIES={
 sunset={bk='rbxassetid://323494035',dn='rbxassetid://323494368',ft='rbxassetid://323494130',lf='rbxassetid://323494252',rt='rbxassetid://323494067',up='rbxassetid://323493360',stars=1200},
 -- Owner, Nov 26: "get a cartoon simple sky". Our own skybox
 -- (tools/cartoon_sky.py, assets/sky/ids.json): a saturated blue gradient
 -- with flat white puffs round the horizon. It is the day sky now.
 cartoon={bk='rbxassetid://82444544176856',dn='rbxassetid://84092119110528',ft='rbxassetid://114803307239449',lf='rbxassetid://128267417364621',rt='rbxassetid://82140226309804',up='rbxassetid://96315158658488',stars=0},
 night={bk='rbxassetid://116758234',dn='rbxassetid://116758314',ft='rbxassetid://116758367',lf='rbxassetid://116758446',rt='rbxassetid://116758478',up='rbxassetid://116758496',stars=3000},
}
-- The clear sky's clouds and sun rays by preset (FunFX.LIGHTS index).
V.MOON='rbxassetid://94591734930413' -- the image behind decal 82346446894327 (a Sky needs the image, not the decal)
V.MOON_SIZE=28
-- Bloom and far depth of field by preset (owner: "some dof, bloom in some
-- situations"): a little glow at dawn and dusk, more at night.
-- Cozy (Nov 26): softer glow everywhere, and night no longer the brightest
-- bloom (it lifted the whole screen into a wash).
V.DAY_FX={[1]={bloom=.35,dof=.06},[2]={bloom=.55,dof=.1},[3]={bloom=.3,dof=.06},[4]={bloom=.42,dof=.08},[5]={bloom=.5,dof=.1},
 -- Clear day (Nov 26, readable): barely any glow, so only lit things shine.
 [6]={bloom=.15,dof=.05}}
V.DAY_CLOUDS={
 [1]={cover=.36,density=.5,color=rgb(255,255,255),rays=.05},
 [2]={cover=.44,density=.55,color=rgb(255,196,170),rays=.18},
 [3]={cover=.3,density=.48,color=rgb(255,244,226),rays=.09},
 [4]={cover=.26,density=.5,color=rgb(112,122,160),rays=0},
 [5]={cover=.42,density=.55,color=rgb(255,214,214),rays=.14},
 -- Clear day under the cartoon sky: its clouds are painted on, so no
 -- volumetric ones over them.
 [6]={cover=0,density=.5,color=rgb(255,255,255),rays=0},
}

local function shield(e)
 -- FunFX restyles every emitter in the world; these keep their own look.
 e:SetAttribute('Randomized',true);e:SetAttribute('RoleParticle',true)
 return e
end
local function holder(name,parent)
 local part=Instance.new('Part');part.Name=name;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
 part.CastShadow=false;part.Transparency=1;part.Size=Vector3.new(1,1,1);part.Parent=parent
 return part
end
local function emitter(part,props)
 local e=shield(Instance.new('ParticleEmitter'))
 e.Rate=0;e.Shape=Enum.ParticleEmitterShape.Box;e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
 e.LightInfluence=1;e.LockedToPart=false
 for key,value in pairs(props) do e[key]=value end
 e.Parent=part
 return e
end

function V.new(ctx)
 local self=setmetatable({ctx=ctx,fun=ctx.fun,audio=ctx.audio,player=ctx.player or Players.LocalPlayer,state=nil,flash=0,
  nextFlashAt=0,nextBoltAt=0,nextRockAt=0,writeAt=0,labelAt=0,rocks={},rockCount=0,random=Random.new(),muffle=0,inside=nil},V)
 local folder=Instance.new('Folder');folder.Name='Weather';folder.Parent=ctx.parent or workspace
 self.folder=folder
 self:buildSky()
 self:buildParticles()
 self:buildHud()
 local function read()
  local raw=workspace:GetAttribute('MA_Weather')
  local state=nil
  if type(raw)=='string' and raw~='' then
   local ok,decoded=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
   if ok and type(decoded)=='table' and Weather.KINDS[decoded.kind] then state=decoded end
  end
  self.state=state
  if not state then self:clearRocks() end
 end
 read()
 workspace:GetAttributeChangedSignal('MA_Weather'):Connect(read)
 local net=game:GetService('ReplicatedStorage'):FindFirstChild('MiningAway')
 task.spawn(function()
  local function on(name,f)
   local event=net and net:WaitForChild(name,30)
   if event then event.OnClientEvent:Connect(function(...) local ok,err=pcall(f,...) if not ok then warn('[Weather] '..tostring(err)) end end) end
  end
  on('WeatherStrike',function(position,at) self:strike(position,at) end)
  on('WeatherRock',function(rock) self:addRock(rock,true) end)
  on('WeatherRockEnd',function(id,position,kind) self:endRock(id,position,kind) end)
  on('WeatherHit',function(impulse) self:ragdoll(impulse) end)
 end)
 -- The lamp's first setting is now the day cycle.
 self.fun.lightState.cycleRunning=true
 self.fun.followDay()
 RunService.RenderStepped:Connect(function(dt)
  local ok,err=pcall(self.step,self,math.min(dt,.1))
  if not ok and not self.warned then self.warned=true;warn('[Weather] '..tostring(err)) end
 end)
 return self
end

function V:now() return workspace:GetServerTimeNow() end
function V:home()
 local s=self.state
 if s and s.hx then return Vector3.new(s.hx,s.hy or 4,s.hz) end
 local world=workspace:FindFirstChild('MiningAway')
 local h=world and world:GetAttribute('DepotHome')
 return typeof(h)=='Vector3' and h or Vector3.new(0,4,12)
end
function V:root()
 local c=self.player.Character
 return c and c:FindFirstChild('HumanoidRootPart')
end
function V:groundY(position)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={self.folder}
 if self.player.Character then table.insert(skip,self.player.Character) end
 local fx=workspace:FindFirstChild('MiningAwayPresentation');if fx then table.insert(skip,fx) end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(Vector3.new(position.X,position.Y+60,position.Z),Vector3.new(0,-400,0),params)
 return hit and hit.Position.Y or self:home().Y
end

-- The title holds a bright noon (owner, Dec 8: the title is the camera in
-- the sky, "because the skybox is so bright, you can remove the text
-- container"; with the day turning every minute it could be night). While
-- the LocalPlayer's MA_TitleUp is set the day stands at TITLE_CLOCK; after
-- it the clock runs on to the real hour over TITLE_CATCHUP seconds, as you
-- fly in.
V.TITLE_CLOCK=12
V.TITLE_CATCHUP=2.5
function V:titlePhase(phase)
 local held=((V.TITLE_CLOCK-Weather.CLOCK0)/24)%1
 if self.player and self.player:GetAttribute('MA_TitleUp')==true then self.titleHeld=true;self.titleLeft=nil;return held end
 if not self.titleHeld then return phase end
 self.titleLeft=self.titleLeft or os.clock()
 local u=(os.clock()-self.titleLeft)/V.TITLE_CATCHUP
 if u>=1 then self.titleHeld=nil;self.titleLeft=nil;return phase end
 u=u*u*(3-2*u)
 return (held+((phase-held)%1)*u)%1
end
-- The day's light now: the two presets around this phase, blended, or the
-- preset the lamp holds. Also which preset is "current" for the sky.
function V:dayValues(now)
 local fun=self.fun
 local lock=fun.lightState.lock
 if lock then return fun.lightValues(fun.LIGHTS[lock]),fun.LIGHTS[lock].name,lock end
 local start=workspace:GetAttribute('MA_DayStart');local length=workspace:GetAttribute('MA_DayLength')
 local phase=(type(start)=='number' and type(length)=='number') and Weather.phase(now,start,length) or Weather.START_PHASE
 phase=self:titlePhase(phase)
 local a,b,t,clock=Weather.dayAt(phase)
 local va=fun.lightValues(fun.LIGHTS[a],clock)
 local current=t<.5 and a or b
 if t<=0 then return va,fun.LIGHTS[a].name,current,clock end
 return fun.blendLight(va,fun.lightValues(fun.LIGHTS[b],clock),t),fun.LIGHTS[current].name,current,clock
end

function V:overlay(v,look,L)
 local k=math.clamp(lum(v.airColor)/NIGHT_AIR,.22,1)
 v.airColor=v.airColor:Lerp(scale(look.air,k),L)
 v.airDecay=v.airDecay:Lerp(scale(look.decay,k),L)
 -- At night the sky gives the fog no light, so it thins to keep the lamps.
 if look.clear then
  v.density+=(v.density*.6-v.density)*L
 else
  v.density+=(math.max(v.density,look.density*(.6+.4*k))-v.density)*L
  v.offset+=(look.offset-v.offset)*L
 end
 v.tint=v.tint:Lerp(look.grade,L)
 v.bottomTint=v.bottomTint:Lerp(look.bottom,L)
 v.haze+=(look.haze-v.haze)*L
 v.glare+=(look.glare-v.glare)*L
 v.brightness*=1+(look.sun-1)*L
 v.ambient=v.ambient:Lerp(scale(mul(v.ambient,look.tint),look.fill),L)
 v.outdoor=v.outdoor:Lerp(scale(mul(v.outdoor,look.tint),look.fill),L)
 v.exposure+=look.exposure*L
 v.saturation+=look.saturation*L
 v.contrast+=look.contrast*L
 v.sunTint=v.sunTint:Lerp(look.sunTint,L)
 if look.clear then
  local t=os.clock()*.09
  local wash=V.AURORA_COLORS[1]:Lerp(V.AURORA_COLORS[3],.5+.5*math.sin(t))
  local w=L*.22
  v.ambient=v.ambient:Lerp(mul(v.ambient,Color3.new(1,1,1):Lerp(wash,.6)),w)
  v.outdoor=v.outdoor:Lerp(mul(v.outdoor,Color3.new(1,1,1):Lerp(wash,.6)),w)
  v.tint=v.tint:Lerp(Color3.new(1,1,1):Lerp(wash,.3),w)
 end
end

function V:shelter(v,look,k)
 if k<=0 then return end
 -- The shelter's clean air takes its light from the sky like the fronts do,
 -- so at night it stays night (Nov 26: no bright wash inside the dome).
 local day=math.clamp(lum(v.airColor)/NIGHT_AIR,.25,1)
 local cast=look.dome:Lerp(rgb(200,224,255),.5)
 v.density+=(math.min(v.density,.42)-v.density)*k
 v.offset+=(.08-v.offset)*k
 v.haze+=(.75*day-v.haze)*k
 v.airColor=v.airColor:Lerp(scale(rgb(196,214,236),day),k)
 v.airDecay=v.airDecay:Lerp(scale(rgb(120,150,190),day),k)
 v.glare+=(.15*day-v.glare)*k
 v.exposure+=.04*day*k
 v.saturation+=.12*k
 v.contrast+=.04*k
 v.tint=v.tint:Lerp(Color3.new(1,1,1):Lerp(cast,.25),k)
 v.bottomTint=v.bottomTint:Lerp(rgb(30,50,90),k)
 v.ambient=v.ambient:Lerp(scale(mul(v.ambient,cast),1+.06*day),k)
 v.outdoor=v.outdoor:Lerp(scale(mul(v.outdoor,cast),1+.06*day),k)
 v.sunTint=v.sunTint:Lerp(rgb(214,230,255),k)
end
function V:step(dt)
 local now=self:now()
 local s=self.state
 local L=Weather.level(s,now)
 local kind=s and L>0 and s.kind or nil
 local look=kind and V.LOOKS[kind]
 local spec=kind and Weather.KINDS[kind]
 -- Inside the shelter the storm is held off: quieter, clearer, muffled.
 local root=self:root()
 local home=self:home()
 local inside=root~=nil and Weather.inDome(root.Position,home)
 if spec and spec.harm and L>.2 then
  if self.inside~=nil and self.inside~=inside then self:crossDome(inside,root.Position,look) end
  self.inside=inside
 else
  self.inside=nil
 end
 -- Only a front that can knock you over raises the shelter (Nov 26: the
 -- nightly aurora used to light the dome and its bright air every night).
 local wantMuffle=(inside and spec and spec.harm and L>0) and 1 or 0
 self.muffle+=(wantMuffle-self.muffle)*math.clamp(dt*3,0,1)
 local m=self.muffle
 -- Sheet lightning inside an ion front: two quick flickers, thunder later.
 if kind=='ion' and L>.5 and now>=self.nextFlashAt then
  self.nextFlashAt=now+math.random()*7+4
  self.flash=.7+math.random()*.3
  task.delay(.09+math.random()*.06,function() self.flash=math.max(self.flash,.55) end)
  task.delay(1.2+math.random()*2.2,function() if self.audio then self.audio:play('wx_thunder',nil,{level=(.6+.4*L)*(1-.5*self.muffle)}) end end)
 end
 -- Giant bolts walking the horizon (owner, Nov 24: "giant lightning strikes
 -- in the distance ... thunder").
 if kind=='ion' and L>.35 and now>=self.nextBoltAt then
  self.nextBoltAt=now+(2.2+math.random()*3.6)/L
  self:distantBolt(now,L)
 end
 self.flash*=math.exp(-dt*16)
 if os.clock()>=self.writeAt or self.flash>.02 then
  self.writeAt=os.clock()+1/20
  local v,name,current,clock=self:dayValues(now)
  -- Inside the shelter (owner, Nov 24: "it should look different
  -- atmospherically"): the storm's fog is held off at the shell, the air
  -- is cool and clean with the shield's pale cast, a touch brighter.
  local Leff=L*(1-.7*m)
  if look then self:overlay(v,look,Leff);self:shelter(v,look,L*m) end
  if self.flash>.01 then
   local f=self.flash*L
   v.exposure+=.45*f;v.glare+=f;v.outdoor=v.outdoor:Lerp(rgb(200,206,255),.35*f)
  end
  local beat=self.gradeBeat
  if beat and beat.k>.01 then
   v.exposure+=(beat.exposure or 0)*beat.k;v.contrast+=(beat.contrast or 0)*beat.k;v.saturation+=(beat.saturation or 0)*beat.k
  end
  self.fun.writeLight(v)
  self:stepSky(current,kind,L,look,dt,clock)
  if os.clock()>=self.labelAt then
   self.labelAt=os.clock()+.5
   local label,color=self.fun.lightLabel()
   if label=='Day cycle' then label='Day cycle · '..name end
   self.fun.updateSwitches(label,color)
  end
 end
 self:stepAurora(now,kind,L)
 self:stepMotion(now,dt,kind,L,m)
 -- (Owner, Nov 26: "drones should just be grey cubes. nothign more or
 -- less": no searchlights on them; stepSearchlights is kept but unused.)
 self:stepParticles(now,kind,L,look,m)
 self:stepMusic(dt,now,kind,L)
 self:stepLamps(now)
 self:stepNature(now,kind,L)
 self:stepSound(kind,L,m)
 self:stepDome(now,kind,L,look,home)
 self:stepRocks(now,kind,L,home)
 self:stepHud(now,kind,L,look,inside)
end

-- Camera motion. Presentation.cameraOffset multiplies Fun.weatherShake into
-- the game's one camera-shake path (so reduced motion and the fleet camera
-- skip it too). kick(): a short decaying jolt (bolts, strikes).
function V:kick(amount,duration)
 self.kicks=self.kicks or {}
 table.insert(self.kicks,{at=os.clock(),amount=amount,duration=duration})
end
function V:stepMotion(now,dt,kind,L,m)
 local clock=os.clock()
 local spec=kind and V.MOTION[kind]
 local strength=L*(1-.75*m)
 local pitch,yaw,roll=0,0,0
 if self.motionKind~=kind then self.motionKind=kind;self.gustAt=nil;self.shiverAt=nil end
 if spec and strength>0 then
  if spec.rumble then
   pitch+=math.noise(clock*7,.31)*spec.rumble*strength;yaw+=math.noise(.67,clock*6)*spec.rumble*strength
  end
  if spec.gust and L>.6 then
   self.gustAt=self.gustAt or clock+self.random:NextNumber(1,spec.gustEvery[1])
   if clock>=self.gustAt then
    self.gust={at=clock,duration=self.random:NextNumber(1,1.6),amount=spec.gust*self.random:NextNumber(.7,1.15),grade=spec.gustGrade}
    self.gustAt=clock+self.random:NextNumber(spec.gustEvery[1],spec.gustEvery[2])
   end
  end
  if spec.shiver and L>.6 then
   self.shiverAt=self.shiverAt or clock+self.random:NextNumber(2,spec.shiverEvery[1])
   if clock>=self.shiverAt then
    self.shiver={at=clock,duration=.7,amount=spec.shiver,grade=spec.shiverGrade}
    self.shiverAt=clock+self.random:NextNumber(spec.shiverEvery[1],spec.shiverEvery[2])
   end
  end
 end
 local gradeK,grade=0,nil
 local g=self.gust
 if g then
  local t=(clock-g.at)/g.duration
  if t>=1 or not spec then self.gust=nil
  else
   -- A swell and a release, leaning with the wind, a little wobble.
   local env=math.sin(math.pi*t)^2
   local a=g.amount*env*strength
   local camera=workspace.CurrentCamera
   local side=camera and camera.CFrame.RightVector:Dot(self:windDir()) or 1
   roll+=a*side*(.8+.2*math.sin(clock*13));yaw+=a*.5*side;pitch+=a*.3*math.sin(clock*9)
   gradeK=env*strength;grade=g.grade
  end
 end
 local sh=self.shiver
 if sh then
  local t=(clock-sh.at)/sh.duration
  if t>=1 or not spec then self.shiver=nil
  else
   local env=(1-t)^2*math.min(1,t*8)
   local a=sh.amount*env*strength
   pitch+=math.sin(clock*61)*a;yaw+=math.sin(clock*47+.5)*a
   if env*strength>gradeK then gradeK=env*strength;grade=sh.grade end
  end
 end
 local kicks=self.kicks or {}
 for i=#kicks,1,-1 do
  local k=kicks[i]
  local t=(clock-k.at)/k.duration
  if t>=1 then table.remove(kicks,i)
  else
   local a=k.amount*(1-t)^2*(1-.5*m)
   pitch+=math.sin(clock*53)*a;roll+=math.sin(clock*41+.9)*a*.7
  end
 end
 self.gradeBeat=grade and {k=gradeK,exposure=grade.exposure,contrast=grade.contrast,saturation=grade.saturation} or nil
 if gradeK>.01 then self.writeAt=0 end
 self.fun.weatherShake=CFrame.Angles(pitch,yaw,roll)
end

-- Searchlights (owner, Nov 25: "give drones searchlights that turn on in
-- the night in a mini cascade as it gets dark"). Each drone view (the
-- client clones named View_<id> beside this folder) gets a cool spot light
-- and a faint cone. They switch on one after another as the sky darkens
-- (each drone has its own fixed point in the dusk), flicker as they catch,
-- and go out in the same order at dawn. Later the same day: "make sure that
-- the lights the drones project are much softer and wider, and dont just
-- follow the player". So: dim and very wide (a soft pool, no hot spot), and
-- each light is aimed in the world, not by the drone's facing: it sweeps
-- its own slow loop over the ground (a Lissajous path from the drone's id)
-- round a point that trails the drone by seconds, eased, never snapping.
-- sweep: loop radius (studs); rate: loop speed (Hz); trail: how fast the
-- loop's centre catches up with the drone (1/s; held within reach studs);
-- ease: how fast the aim follows the loop (1/s).
V.SEARCH={color=rgb(222,234,255),brightness=.95,range=72,angle=110,cone=22,coneWidth=19,coneAlpha=.07,
 sweep=15,rate=.06,trail=.3,reach=16,ease=1.2}
function V:darkness(now)
 local lock=self.fun.lightState.lock
 if lock then return lock==4 and 1 or 0 end
 local start=workspace:GetAttribute('MA_DayStart');local length=workspace:GetAttribute('MA_DayLength')
 local phase=(type(start)=='number' and type(length)=='number') and Weather.phase(now,start,length) or Weather.START_PHASE
 local a,b,t=Weather.dayAt(phase)
 return (a==4 and 1-t or 0)+(b==4 and t or 0)
end
local function droneHash(name)
 -- A stable number per drone, from its id: its place in the cascade and
 -- the shape and phase of its sweep.
 local h=0
 for i=1,#name do h=(h*31+string.byte(name,i))%100003 end
 return h
end
function V:attachSearchlight(model)
 local pivot=model.PrimaryPart
 if not pivot then return nil end
 local S=V.SEARCH
 -- Aimed every frame in world space (aimSearchlight); straight down to start.
 local from=pivot.Position-Vector3.new(0,pivot.Size.Y*.4,0)
 local a0=Instance.new('Attachment');a0.Name='SearchlightFrom'
 a0.CFrame=pivot.CFrame:ToObjectSpace(CFrame.lookAt(from,from-Vector3.yAxis));a0.Parent=pivot
 local a1=Instance.new('Attachment');a1.Name='SearchlightTo'
 a1.CFrame=a0.CFrame*CFrame.new(0,0,-S.cone);a1.Parent=pivot
 local light=Instance.new('SpotLight');light.Name='Searchlight';light.Face=Enum.NormalId.Front;light.Angle=S.angle
 light.Range=S.range;light.Color=S.color;light.Brightness=0;light.Shadows=false;light.Enabled=false;light.Parent=a0
 local beam=Instance.new('Beam');beam.Name='SearchlightCone';beam.Attachment0=a0;beam.Attachment1=a1
 beam.Width0=1;beam.Width1=S.coneWidth;beam.FaceCamera=true;beam.Segments=1;beam.LightEmission=1;beam.LightInfluence=0
 beam.Color=ColorSequence.new(S.color);beam.Transparency=NumberSequence.new(1);beam.Enabled=false;beam.Parent=a0
 local h=droneHash(model.Name)
 return {model=model,pivot=pivot,a0=a0,a1=a1,light=light,beam=beam,order=(h%997)/997,on=false,k=0,drawn=-1,
  t=0,p1=(h%613)/613*math.pi*2,p2=(h%421)/421*math.pi*2,fx=.75+.5*(h%89)/89,fz=.85+.45*(h%53)/53,turn=(h%2==0) and 1 or -1}
end
function V:switchSearchlight(rec,on)
 rec.on=on;rec.serial=(rec.serial or 0)+1
 local serial=rec.serial
 if on then
  rec.light.Enabled=true;rec.beam.Enabled=true
  -- It catches: a blink, a dip, then full.
  for _,step in ipairs({{0,1},{.06,.15},{.13,.8},{.2,.35},{.32,1}}) do
   task.delay(step[1],function() if rec.serial==serial then rec.k=step[2] end end)
  end
 else
  rec.k=0;rec.anchor=nil;rec.aim=nil
  task.delay(.05,function() if rec.serial==serial then rec.light.Enabled=false;rec.beam.Enabled=false end end)
 end
end
-- The ground under a drone, for its sweep: cast from just over it, past
-- this client's drawn things, the server's hidden drones and characters.
function V:groundUnder(position)
 local params=self.searchParams
 if not params then params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;self.searchParams=params end
 local world=workspace:FindFirstChild('MiningAway')
 local skip={self.folder.Parent or self.folder,world and world:FindFirstChild('Drones') or self.folder}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(skip,p.Character) end end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(position+Vector3.yAxis*2,Vector3.new(0,-240,0),params)
 return hit and hit.Position.Y or nil
end
-- Where this light looks now: its own slow loop over the ground round a
-- point that trails the drone, eased. Reduced motion: half the speed.
function V:aimSearchlight(rec,dt,calm)
 local S=V.SEARCH
 local pivot=rec.pivot
 local from=pivot.Position-Vector3.new(0,pivot.Size.Y*.4,0)
 local below=Vector3.new(from.X,rec.ground or from.Y-20,from.Z)
 local anchor=rec.anchor
 if anchor then
  anchor=anchor:Lerp(below,1-math.exp(-dt*S.trail))
  local off=anchor-below
  if off.Magnitude>S.reach then anchor=below+off.Unit*S.reach end
 else anchor=below end
 rec.anchor=anchor
 rec.t+=dt*math.pi*2*S.rate*(calm and .5 or 1)
 local t,r=rec.t,S.sweep
 local x=r*(.7*math.sin(t*rec.fx+rec.p1)+.3*math.sin(t*2.3*rec.fz+rec.p2))
 local z=r*rec.turn*(.7*math.cos(t*rec.fz*1.13+rec.p1)+.3*math.sin(t*1.9*rec.fx+rec.p2))
 local want=anchor+Vector3.new(x,0,z)
 rec.aim=rec.aim and rec.aim:Lerp(want,1-math.exp(-dt*S.ease)) or want
 -- Always well down at the ground, never out at the horizon.
 local d=rec.aim-from
 local flat=Vector3.new(d.X,0,d.Z)
 d=Vector3.new(d.X,-math.max(-d.Y,flat.Magnitude*.7,2),d.Z).Unit
 rec.a0.WorldCFrame=CFrame.lookAt(from,from+d)
 rec.a1.WorldPosition=from+d*S.cone
end
function V:drawSearchlight(rec,dt,calm)
 if not rec.light.Parent or not rec.pivot.Parent then return end
 local k=rec.k or 0
 if rec.on then self:aimSearchlight(rec,dt,calm) end
 if rec.drawn==k then return end
 rec.drawn=k
 local a=V.SEARCH.coneAlpha*k
 rec.light.Brightness=V.SEARCH.brightness*k
 rec.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1-a),NumberSequenceKeypoint.new(.45,1-.5*a),NumberSequenceKeypoint.new(1,1)})
end
function V:stepSearchlights(now)
 local lights=self.searchlights
 if not lights then lights={};self.searchlights=lights end
 local clock=os.clock()
 local dt=math.clamp(clock-(self.searchClock or clock),0,.1);self.searchClock=clock
 if clock>=(self.searchAt or 0) then
  -- The scan runs at 5 Hz; the catch and the sweep are drawn every frame below.
  self.searchAt=clock+.2
  local dark=self:darkness(now)
  local parent=self.folder.Parent
  local seen={}
  for _,child in ipairs(parent and parent:GetChildren() or {}) do
   if child:IsA('Model') and child.Name:sub(1,5)=='View_' then
    seen[child]=true
    local rec=lights[child]
    if not rec and dark>0 then rec=self:attachSearchlight(child);lights[child]=rec end
    if rec then
     -- The cascade runs over the middle of the dusk blend.
     local at=.12+.7*rec.order
     if not rec.on and dark>=at then self:switchSearchlight(rec,true)
     elseif rec.on and dark<at-.04 then self:switchSearchlight(rec,false) end
     if rec.on and rec.pivot.Parent then rec.ground=self:groundUnder(rec.pivot.Position) end
    end
   end
  end
  for model in pairs(lights) do
   if not seen[model] or not model.Parent then lights[model]=nil end
  end
 end
 local calm=self.player:GetAttribute('ReducedMotion')==true or self.player:GetAttribute('MA_ReducedMotion')==true
 for _,rec in pairs(lights) do self:drawSearchlight(rec,dt,calm) end
end

-- Aurora curtains: tall vertical Beams high over the base, each one soft
-- glow texture stretched over it (tried in Edit, Nov 24: a plain beam is a
-- hard slab and a wrapped smoke texture a row of blobs), bright at the foot
-- and fading up, curved, drifting and breathing. Their colour also washes
-- the ground (ambient and the grade) in slow waves.
V.AURORA_COLORS={rgb(110,255,170),rgb(90,225,255),rgb(170,120,255),rgb(120,255,210),rgb(255,150,210)}
-- Each curtain runs a gradient up its height (owner: "more gradient"): green
-- at the foot, teal, violet, a pale rose at the top.
V.AURORA_RAMPS={
 {rgb(120,255,170),rgb(90,230,230),rgb(150,130,255),rgb(255,160,220)},
 {rgb(90,235,200),rgb(110,200,255),rgb(190,120,255),rgb(255,190,230)},
 {rgb(140,255,150),rgb(80,220,240),rgb(120,140,255),rgb(230,150,255)},
}
function V:buildAurora()
 local home=self:home()
 local group=Instance.new('Folder');group.Name='Aurora';group.Parent=self.folder
 local curtains={}
 for i=1,9 do
  local a=holder('AuroraFoot',group);local b=holder('AuroraTop',group)
  local at0=Instance.new('Attachment');at0.Parent=a
  local at1=Instance.new('Attachment');at1.Parent=b
  local beam=Instance.new('Beam');beam.Attachment0=at0;beam.Attachment1=at1
  local width=220+(i*97)%300
  beam.Width0=width*1.4;beam.Width1=width;beam.Segments=20;beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=4
  beam.Texture='rbxasset://textures/ui/AvatarExperience/glowLight.png';beam.TextureMode=Enum.TextureMode.Stretch
  local ramp=V.AURORA_RAMPS[(i-1)%#V.AURORA_RAMPS+1]
  beam.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,ramp[1]),ColorSequenceKeypoint.new(.3,ramp[2]),ColorSequenceKeypoint.new(.62,ramp[3]),ColorSequenceKeypoint.new(1,ramp[4])})
  beam.Transparency=NumberSequence.new(1)
  beam.Parent=a
  table.insert(curtains,{a=a,b=b,beam=beam,angle=i*.7+.3,radius=320+(i*131)%380,foot=300+(i*53)%80,height=260+(i*71)%160,
   curve=((i%2==0) and 1 or -1)*(60+(i*37)%90),phase=i*1.3})
 end
 self.aurora={group=group,curtains=curtains,home=home}
end
function V:stepAurora(now,kind,L)
 local want=kind=='aurora' and L or 0
 if want<=0 then
  if self.aurora then self.aurora.group:Destroy();self.aurora=nil end
  return
 end
 if not self.aurora then self:buildAurora() end
 local A=self.aurora
 -- Full curtains once night has fallen (from the clock, not the ambient:
 -- the night is lit up enough to play in since Nov 25).
 local alpha=want*(.45+.5*self:darkness(now))
 for _,c in ipairs(A.curtains) do
  local t=now*.02+c.phase
  local ang=c.angle+math.sin(t*.5)*.2
  local foot=A.home+Vector3.new(math.cos(ang)*c.radius,c.foot+math.sin(t)*12,math.sin(ang)*c.radius)
  local lean=Vector3.new(math.cos(ang+1.57),0,math.sin(ang+1.57))*(40*math.sin(t*.8+c.phase))
  c.a.Position=foot;c.b.Position=foot+Vector3.new(0,c.height,0)+lean
  c.beam.CurveSize0=c.curve*(1+.3*math.sin(t*1.1));c.beam.CurveSize1=-c.curve*(1+.3*math.cos(t*.9))
  local breathe=.7+.3*math.sin(t*1.3+c.phase)
  local a=1-alpha*breathe
  c.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.92),NumberSequenceKeypoint.new(.1,a),NumberSequenceKeypoint.new(.35,a+.1*(1-a)),NumberSequenceKeypoint.new(.6,a+.3*(1-a)),NumberSequenceKeypoint.new(.85,a+.65*(1-a)),NumberSequenceKeypoint.new(1,1)})
 end
end
-- The sky: the authored day sky, or one of V.SKIES, plus clouds and rays.
function V:buildSky()
 for _,c in ipairs(Lighting:GetChildren()) do
  if c:IsA('Sky') then self.daySky=c;break end
 end
 if not self.daySky then
  local sky=Instance.new('Sky');sky.Name='WeatherDaySky';sky.StarCount=0;sky.Parent=Lighting;self.daySky=sky
 end
 -- The moon is a dark ringed world, half in shadow (free decal "Ringed
 -- Ilum", 82346446894327; owner, Nov 24: "a ringed realistic planet ...
 -- sells the otherworldy feel"), large in the sky. Client-side only.
 if not V.OWNER_SKY then self.daySky.MoonTextureId=V.MOON;self.daySky.MoonAngularSize=V.MOON_SIZE end
 self.skies={day=self.daySky}
 for name,spec in pairs(V.SKIES) do
  local sky=Instance.new('Sky');sky.Name='Weather_'..name
  sky.SkyboxBk=spec.bk;sky.SkyboxDn=spec.dn;sky.SkyboxFt=spec.ft;sky.SkyboxLf=spec.lf;sky.SkyboxRt=spec.rt;sky.SkyboxUp=spec.up
  sky.StarCount=spec.stars;sky.CelestialBodiesShown=true;sky.SunAngularSize=self.daySky.SunAngularSize;sky.MoonTextureId=V.MOON;sky.MoonAngularSize=V.MOON_SIZE
  self.skies[name]=sky
 end
 self.skyShelf=Instance.new('Folder');self.skyShelf.Name='WeatherSkies';self.skyShelf.Parent=self.folder
 for name,sky in pairs(self.skies) do if name~='day' then sky.Parent=self.skyShelf end end
 self.currentSky='day'
 self.bloom=Lighting:FindFirstChildOfClass('BloomEffect')
 self.rays=Lighting:FindFirstChildOfClass('SunRaysEffect')
 self.rayBase=self.rays and self.rays.Intensity or .04
 local clouds=workspace.Terrain:FindFirstChildOfClass('Clouds')
 if not clouds then clouds=Instance.new('Clouds');clouds.Name='WeatherClouds';clouds.Parent=workspace.Terrain end
 clouds.Enabled=true
 self.clouds=clouds
end
-- Owner, Nov 27: "remove the custom skybox in place of the one i just
-- added". The owner's sky in Lighting is the sky at every hour: no cartoon
-- day sky, no sunset or night skybox swapped in, and its moon is left as
-- authored. (OWNER_SKY=false brings the V.SKIES swaps back.)
V.OWNER_SKY=true
V.DAY_SKY=nil -- the sky shown by day (nil: the authored sky; was 'cartoon')
function V:setSky(name)
 if V.OWNER_SKY then name='day' end
 if name=='day' and V.DAY_SKY and self.skies[V.DAY_SKY] then name=V.DAY_SKY end
 if self.currentSky==name or not self.skies[name] then return end
 local old=self.skies[self.currentSky]
 if old then old.Parent=self.skyShelf end
 self.skies[name].Parent=Lighting
 self.currentSky=name
end
function V:stepSky(current,kind,L,look,dt,clock)
 local want='day'
 if current==4 then want='night' elseif current==2 or current==5 then want='sunset' end
 -- In the cycle the sky follows the sun, not the middle of a blend: the
 -- night sky once the sun is down, the sunset sky around it.
 if type(clock)=='number' then
  want=(clock>=18.1 or clock<5.4) and 'night' or (clock>=16.5 or clock<7.5) and 'sunset' or 'day'
 end
 if kind=='dust' and L>=.5 and current~=4 then want='sunset' end
 self:setSky(want)
 local day=V.DAY_CLOUDS[current] or V.DAY_CLOUDS[1]
 local cover,density,color,rays=day.cover,day.density,day.color,day.rays
 if look then
  cover+=(look.cloud.cover-cover)*L;density+=(look.cloud.density-density)*L;color=color:Lerp(look.cloud.color,L);rays*=1-L
 end
 local c=self.clouds
 local k=math.clamp(dt*1.5,0,1)
 c.Cover+=(cover-c.Cover)*k;c.Density+=(density-c.Density)*k;c.Color=c.Color:Lerp(color,k)
 if self.rays then self.rays.Intensity+=((self.rayBase/.04)*rays-self.rays.Intensity)*k end
 local fx=V.DAY_FX[current] or V.DAY_FX[1]
 local bloom,dof=fx.bloom,fx.dof
 if look then bloom+=((look.bloom or bloom)-bloom)*L;dof+=((look.dof or dof)-dof)*L end
 if self.bloom then self.bloom.Intensity+=(bloom-self.bloom.Intensity)*k end
 local focus=Lighting:FindFirstChild('PlayFocus')
 if focus and focus:IsA('DepthOfFieldEffect') then focus.FarIntensity+=(dof-focus.FarIntensity)*k end
end

-- Particles ride with the player: one holder per layer.
function V:buildParticles()
 local f=self.folder
 local CIRCLE=DOT
 local SMOKE='rbxasset://textures/particles/smoke_main.dds'
 local SPARK='rbxasset://textures/particles/sparkles_main.dds'
 self.wind=holder('WeatherWind',f);self.wind.Size=Vector3.new(130,24,50)
 self.above=holder('WeatherAbove',f);self.above.Size=Vector3.new(120,2,120)
 self.around=holder('WeatherAround',f);self.around.Size=Vector3.new(90,36,90)
 self.ground=holder('WeatherGround',f);self.ground.Size=Vector3.new(100,2,100)
 -- Ashfall fills a tall wide box round you, ground to 40 studs up, so the
 -- whole view is falling softly (not a sheet dropped from one height).
 self.ashfall=holder('WeatherAsh',f);self.ashfall.Size=Vector3.new(240,44,240)
 -- Rain falls from a sheet 40 studs over you, timed to reach the ground.
 self.rainfall=holder('WeatherRain',f);self.rainfall.Size=Vector3.new(120,1,120)
 self.layers={
  -- Rock storm: thin grit streaks along the wind, slow veils of dust.
  -- (Nov 26, with the ashfall rework: "make weather effects fit the game
  -- better": finer, slower grit and fewer, smaller pebbles, so the storm
  -- reads as weather, not an assault.)
  grit=emitter(self.wind,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(44,60),Lifetime=NumberRange.new(1.8,2.8),
   Size=ns({0,.2},{1,.15}),Squash=ns({0,3},{1,3}),Orientation=Enum.ParticleOrientation.VelocityParallel,
   Transparency=ns({0,1},{.12,.55},{.8,.7},{1,1}),Color=ColorSequence.new(rgb(206,170,134),rgb(150,112,82)),SpreadAngle=Vector2.new(4,7),
   Acceleration=Vector3.new(0,-6,0)}),
  veil=emitter(self.wind,{Texture=SMOKE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(38,52),Lifetime=NumberRange.new(2.6,3.6),
   Size=ns({0,16},{1,30}),Transparency=ns({0,1},{.25,.7},{.75,.8},{1,1}),Color=ColorSequence.new(rgb(172,132,98)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-12,12),SpreadAngle=Vector2.new(6,4)}),
  pebble=emitter(self.wind,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(34,46),Lifetime=NumberRange.new(2,2.8),
   Size=ns({0,.22},{1,.18}),Transparency=ns({0,1},{.1,.1},{.9,.2},{1,1}),Color=ColorSequence.new(rgb(84,66,54)),
   Acceleration=Vector3.new(0,-30,0),SpreadAngle=Vector2.new(8,10)}),
  -- Ion front: ionised specks rising slowly, flickering.
  ions=emitter(self.around,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(.6,2.4),Lifetime=NumberRange.new(3,5),
   Size=ns({0,.07},{.5,.1},{1,0}),Transparency=ns({0,1},{.2,.2},{.3,.7},{.45,.15},{.6,.75},{.8,.25},{1,1}),
   Color=ColorSequence.new(rgb(196,214,255),rgb(168,150,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(25,25)}),
  -- Ashfall (owner, Nov 26: "a bigger particle system with smaller
  -- particles that are more transparent, slower, and less windy"): fine
  -- pale flecks all through the air round you, sinking slowly and barely
  -- pushed by the wind (stepParticles), each fading in and out; a few
  -- tiny embers among them.
  ash=emitter(self.ashfall,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(.7,1.5),Lifetime=NumberRange.new(14,20),
   Size=ns({0,.16,.05},{1,.13,.04}),Transparency=ns({0,1},{.15,.42},{.8,.5},{1,1}),Color=ColorSequence.new(rgb(222,216,210),rgb(178,172,168)),
   SpreadAngle=Vector2.new(12,12),Drag=.15}),
  ember=emitter(self.ashfall,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(.5,1.1),Lifetime=NumberRange.new(10,14),
   Size=ns({0,.05},{1,.02}),Transparency=ns({0,1},{.15,.35},{.6,.5},{1,1}),Color=ColorSequence.new(rgb(255,170,110),rgb(255,120,84)),
   LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(12,12)}),
  -- Rain (Dec 9): fine pale streaks, thin and see-through so the field
  -- reads through them, falling fast and leaning a little with the wind
  -- (stepParticles); tiny splashes where they land round your feet.
  rain=emitter(self.rainfall,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(72,82),Lifetime=NumberRange.new(.5,.56),
   Size=ns({0,.17},{1,.16}),Squash=ns({0,-2.4},{1,-2.4}),Orientation=Enum.ParticleOrientation.VelocityParallel, -- (negative: long along the fall)
   Transparency=ns({0,1},{.08,.5},{.85,.55},{1,1}),Color=ColorSequence.new(rgb(218,228,242)),LightInfluence=.85,SpreadAngle=Vector2.new(2,2)}),
  splash=emitter(self.ground,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(2.5,4.5),Lifetime=NumberRange.new(.14,.22),
   Size=ns({0,.07},{1,.16}),Transparency=ns({0,.45},{1,1}),Color=ColorSequence.new(rgb(226,234,246)),LightInfluence=.85,
   Acceleration=Vector3.new(0,-40,0),SpreadAngle=Vector2.new(40,40)}),
  -- Rime haze: ice glinting in the air, mist along the ground.
  glint=emitter(self.around,{Texture=SPARK,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(.3,1.2),Lifetime=NumberRange.new(4,6),
   Size=ns({0,.12},{.5,.2},{1,0}),Transparency=ns({0,1},{.2,.3},{.35,.85},{.5,.2},{.7,.8},{1,1}),Color=ColorSequence.new(rgb(232,244,255)),
   LightEmission=.8,LightInfluence=.2,Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-30,30),SpreadAngle=Vector2.new(40,40)}),
  mist=emitter(self.ground,{Texture=SMOKE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(1,2.5),Lifetime=NumberRange.new(7,10),
   Size=ns({0,12},{1,22}),Transparency=ns({0,1},{.3,.86},{.7,.88},{1,1}),Color=ColorSequence.new(rgb(226,236,248)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-6,6),SpreadAngle=Vector2.new(30,5)}),
 }
 -- Cozy air (owner, Nov 26): under any sky a few soft motes drift by day
 -- and fireflies by night. Every layer here moves with the music (stepMusic).
 self.layers.motes=emitter(self.around,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(.2,.8),Lifetime=NumberRange.new(6,9),
  Size=ns({0,.1},{.5,.16},{1,.08}),Transparency=ns({0,1},{.2,.4},{.8,.45},{1,1}),Color=ColorSequence.new(rgb(255,247,230),rgb(255,236,214)),
  LightEmission=.35,LightInfluence=.6,SpreadAngle=Vector2.new(180,180),Acceleration=Vector3.new(0,.15,0),Drag=.4})
 self.layers.fireflies=emitter(self.around,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(.3,1.2),Lifetime=NumberRange.new(5,8),
  Size=ns({0,.12},{.5,.2},{1,.1}),Transparency=ns({0,1},{.15,.15},{.3,.7},{.45,.1},{.65,.6},{.8,.15},{1,1}),
  Color=ColorSequence.new(rgb(255,232,140),rgb(208,255,150)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(180,180),Drag=.6})
 self.RATES={dust={grit=360,veil=12,pebble=14},ion={ions=70},ash={ash=340,ember=10},rain={rain=850,splash=130},rime={glint=70,mist=6},aurora={glint=12}}
 -- Each layer's own look, so the music can swell it and give it back.
 -- k: how much of the swell a layer takes (the big smoke veils barely).
 local K={motes=1,fireflies=1,glint=.6,ions=.6,ember=.6,ash=.4,grit=.25,pebble=.25,veil=.15,mist=.15,rain=0,splash=0} -- (rain never pulses: owner, "not distracting")
 self.baseLook={}
 for name,e in pairs(self.layers) do self.baseLook[name]={size=e.Size,light=e.LightEmission,k=K[name] or .3} end
end
V.COZY={motes=9,fireflies=7}
local function scaledSequence(sequence,k)
 local points={}
 for i,p in ipairs(sequence.Keypoints) do points[i]=NumberSequenceKeypoint.new(p.Time,p.Value*k,p.Envelope*k) end
 return NumberSequence.new(points)
end
-- Ambient particles that move with the music (owner, Nov 26: "make any
-- ambient enviroment particles noise responsive to the music"). The
-- soundscape measures the song (Soundscape:musicLevel): level rides the
-- loudness, beat jumps on a sharp rise. The cozy motes and fireflies come
-- out a little thicker in louder passages, and every ambient layer swells
-- and brightens on the beat, the weather's own layers more gently.
function V:stepMusic(dt,now,kind,L)
 local level,beat=0,0
 if self.audio and self.audio.musicLevel then level,beat=self.audio:musicLevel(dt) end
 self.musicLevel,self.musicBeat=level,beat
 local dark=self:darkness(now)
 local busy=(kind and kind~='aurora') and L or 0 -- a front takes over the air
 local rates={motes=(1-dark)*V.COZY.motes*(.55+.9*level)*(1-busy),
  fireflies=dark*V.COZY.fireflies*(.6+.8*level)*(1-.6*busy)}
 for name,rate in pairs(rates) do
  local e=self.layers[name]
  if math.abs(e.Rate-rate)>.3 or (rate==0 and e.Rate~=0) then e.Rate=rate end
 end
 if os.clock()<(self.pulseAt or 0) then return end
 self.pulseAt=os.clock()+1/30
 local swell=.22*level+.45*beat
 for name,e in pairs(self.layers) do
  local base=self.baseLook and self.baseLook[name]
  if base and e.Rate>0 then
   local k=1+swell*base.k
   if math.abs((base.applied or 1)-k)>.01 then
    base.applied=k
    e.Size=scaledSequence(base.size,k)
    e.LightEmission=math.min(1,base.light+.5*beat*base.k)
   end
  end
 end
end
-- The base's lamps (any part in the map with the attribute CozyLamp: the
-- bench lamps in Map.CozyBenches and the posts around the hub in
-- Map.CozyLamps) light up warm as the sky darkens and go out at dawn. They
-- come on one by one, not all at once: each has its own small delay from
-- where it stands, so dusk walks around the hub. A cap that holds a light
-- drone (Map.LampDrones, drawn by HelperView stepLamps) is left alone.
function V:stepLamps(now)
 local clock=os.clock()
 if clock<(self.lampAt or 0) then return end
 self.lampAt=clock+.25
 -- (The light drones read how dark it is: HelperView.)
 V.DARK=self:darkness(now)
 if not self.lamps then
  local root=workspace:FindFirstChild('MiningAway')
  local map=root and root:FindFirstChild('Map')
  local lamps={}
  for _,d in ipairs(map and map:GetDescendants() or {}) do
   if d:IsA('BasePart') and d:GetAttribute('CozyLamp') then
    -- A stable 0..1 from the lamp's place (the same on every client).
    local h=(math.floor(d.Position.X*7.31+d.Position.Z*3.17)%97)/96
    table.insert(lamps,{part=d,light=d:FindFirstChildOfClass('PointLight'),color=d.Color,material=d.Material,delay=.16*h})
   end
  end
  if #lamps==0 then self.lampAt=clock+5;return end
  self.lamps=lamps
 end
 local dark=self:darkness(now)
 for _,lamp in ipairs(self.lamps) do
  if lamp.part:GetAttribute('MA_DroneLamp') then
   -- A light drone lives in this cap now (HelperView stepLamps): the cap
   -- stays as it is.
   if not lamp.handed then
    lamp.handed=true;lamp.part.Material=lamp.material;lamp.part.Color=lamp.color
    if lamp.light then lamp.light.Enabled=false end
   end
   continue
  end
  local k=math.clamp((dark-.08-lamp.delay)/.4,0,1)
  local on=k>0
  if lamp.light then lamp.light.Enabled=on;lamp.light.Brightness=1.15*k end
  local material=on and Enum.Material.Neon or lamp.material
  if lamp.part.Material~=material then lamp.part.Material=material end
  lamp.part.Color=lamp.color:Lerp(rgb(255,176,104),.9*k)
 end
end

-- A quiet nature bed under the lofi (cozy polish, Nov 26): soft birds by
-- day, crickets at night, crossfading through dusk and dawn. A front's own
-- wind takes over while it blows (the night aurora keeps the crickets), and
-- sitting on a bench brings it up a touch. It goes through the soundscape,
-- so M mutes it with everything else.
local function ramp(x,a,b) return Weather.smooth((x-a)/(b-a)) end
function V:stepNature(now,kind,L)
 local audio=self.audio
 if not audio or not audio.setLoop then return end
 local camera=workspace.CurrentCamera
 local at=camera and camera.CFrame.Position
 if not at then return end
 local start=workspace:GetAttribute('MA_DayStart');local length=workspace:GetAttribute('MA_DayLength')
 local phase=(type(start)=='number' and type(length)=='number') and Weather.phase(now,start,length) or Weather.START_PHASE
 phase=self:titlePhase(phase)
 local clock=Weather.clockAt(phase)
 local busy=(kind and kind~='aurora') and L or 0
 local boost=self.player and self.player:GetAttribute('MA_OnBench')==true and 1.4 or 1
 local birds=ramp(clock,5.6,7.2)*(1-ramp(clock,16.8,18.4))*(1-busy)
 local crickets=math.max(ramp(clock,17.9,19.4),1-ramp(clock,4.7,6.2))*(1-.85*busy)
 audio:setLoop('natureDay','amb_birds',at,birds*boost)
 audio:setLoop('natureNight','amb_crickets',at,crickets*boost)
end

function V:windDir()
 local wind=self.state and self.state.wind or 0
 return Vector3.new(math.cos(wind),0,math.sin(wind))
end
function V:stepParticles(now,kind,L,look,m)
 local camera=workspace.CurrentCamera
 if not camera then return end
 -- Everything is placed around the player, not the camera: the play camera
 -- sits high overhead, and weather up there is never seen (Play, Nov 24).
 local root=self:root()
 local at=root and root.Position or camera.Focus.Position
 local dir=self:windDir()
 local up=at+Vector3.new(0,8,0)-dir*48
 self.wind.CFrame=CFrame.lookAt(up,up+dir)
 self.above.CFrame=CFrame.new(at+Vector3.new(0,30,0))
 self.ashfall.CFrame=CFrame.new(at+Vector3.new(0,20,0))
 self.rainfall.CFrame=CFrame.new(at+Vector3.new(0,40,0)-dir*3)
 self.around.CFrame=CFrame.new(at+Vector3.new(0,10,0))
 local foot=at.Y-2.5
 self.ground.CFrame=CFrame.lookAt(Vector3.new(at.X,foot,at.Z)-dir*20,Vector3.new(at.X,foot,at.Z)-dir*20+dir)
 self.layers.rain.Acceleration=dir*7;self.layers.ash.Acceleration=dir*.3;self.layers.ember.Acceleration=dir*.25;self.layers.glint.Acceleration=dir*.4
 local rates=kind and self.RATES[kind] or {}
 local WIND={grit=true,veil=true,pebble=true}
 local shelterMist=(self.state and m>0) and 2.5*m or 0
 for name,e in pairs(self.layers) do
  if V.COZY[name] then continue end -- the cozy layers are stepMusic's
  local target=(rates[name] or 0)*L*((WIND[name] or name=='rain' or name=='splash') and (1-m) or (1-.85*m))
  if name=='mist' then target=math.max(target,shelterMist) end
  if math.abs(e.Rate-target)>.5 or (target==0 and e.Rate~=0) then e.Rate=target end
 end
 if kind=='dust' and look then
  local k=math.clamp(lum(Lighting.OutdoorAmbient)/.7,.3,1)
  if math.abs((self.dustTone or -1)-k)>.04 then
   self.dustTone=k
   self.layers.grit.Color=ColorSequence.new(scale(rgb(206,170,134),k),scale(rgb(150,112,82),k))
   self.layers.veil.Color=ColorSequence.new(scale(rgb(172,132,98),k))
  end
 end
end

function V:stepSound(kind,L,m)
 local audio=self.audio
 if not audio then return end
 local camera=workspace.CurrentCamera
 local at=camera and camera.CFrame.Position
 if not at then return end
 local level=1-.65*m
 if kind=='dust' then audio:setLoop('weather','wx_wind',at,L*level,.9+.15*L)
 elseif kind=='ion' then audio:setLoop('weather','wx_ion',at,L*.8*level,.85)
 elseif kind=='rain' then audio:setLoop('weather','wx_rain',at,L*.6*level,1)
 elseif kind=='ash' or kind=='rime' then audio:setLoop('weather','wx_wind',at,L*.35*level,kind=='rime' and 1.1 or .8) end
 -- Inside the dome the bed loses its top end (muffled through the shell).
 local loop=audio.loops and audio.loops.weather
 local sound=loop and loop.sound
 if sound and sound.Parent then
  local eq=sound:FindFirstChild('DomeMuffle')
  if not eq then eq=Instance.new('EqualizerSoundEffect');eq.Name='DomeMuffle';eq.Parent=sound end
  eq.HighGain=-26*m;eq.MidGain=-10*m;eq.LowGain=-2*m
 end
end

-- The shelter dome: a ForceField sphere over the base, seen at a glancing
-- angle, in the front's color, there whenever a front is on.
function V:stepDome(now,kind,L,look,home)
 -- Only for fronts that can knock you over (not the nightly aurora).
 local spec=kind and Weather.KINDS[kind]
 local want=(spec and spec.harm and L) or 0
 if want<=0 then
  if self.dome then self.dome:Destroy();self.dome=nil end
  if self.ring then self.ring:Destroy();self.ring=nil end
  if self.shell then self.shell:Destroy();self.shell=nil;self.edge=nil;self.beams=nil end
  return
 end
 if not self.dome then
  local dome=Instance.new('Part');dome.Name='ShelterDome';dome.Shape=Enum.PartType.Ball;dome.Material=Enum.Material.ForceField
  dome.Anchored=true;dome.CanCollide=false;dome.CanTouch=false;dome.CanQuery=false;dome.CastShadow=false
  dome.Size=Vector3.one*(Weather.SAFE*2);dome.Position=home;dome.Transparency=1;dome.Parent=self.folder
  -- Where the shell meets the ground: a thin lit ring, so the line you
  -- cross is plain from any angle.
  local ring=Instance.new('Model');ring.Name='ShelterRing';ring.Parent=self.folder
  local n=72
  local groundY=self:groundY(home)
  for i=1,n do
   local a=(i-.5)/n*math.pi*2
   local seg=Instance.new('Part');seg.Name='Ring';seg.Material=Enum.Material.Neon;seg.Anchored=true;seg.CanCollide=false;seg.CanTouch=false;seg.CanQuery=false;seg.CastShadow=false
   seg.Size=Vector3.new(2*math.pi*Weather.SAFE/n+.6,.5,.7);seg.Transparency=1
   seg.CFrame=CFrame.new(home.X+math.cos(a)*Weather.SAFE,groundY+.3,home.Z+math.sin(a)*Weather.SAFE)*CFrame.Angles(0,-a,0)
   seg.Parent=ring
  end
  -- (Owner, Nov 25: "dome is basically invisible if you are not looking at
  -- it right": a force field only shows at a glancing angle.) Also, from
  -- outside, a faint tinted shell and a bright outline round its edge; from
  -- both sides, a cage of light arcs: eight meridians over the top and a
  -- ring a third of the way up. Arcs are beams, so they show from inside
  -- too (a ball part is not drawn from within).
  local shell=Instance.new('Part');shell.Name='ShelterShell';shell.Shape=Enum.PartType.Ball;shell.Material=Enum.Material.SmoothPlastic
  shell.Anchored=true;shell.CanCollide=false;shell.CanTouch=false;shell.CanQuery=false;shell.CastShadow=false
  shell.Size=Vector3.one*(Weather.SAFE*2-1);shell.Position=home;shell.Transparency=1;shell.Parent=self.folder
  local edge=Instance.new('Highlight');edge.Name='ShelterEdge';edge.Adornee=shell;edge.FillTransparency=1;edge.OutlineTransparency=1
  edge.DepthMode=Enum.HighlightDepthMode.Occluded;edge.Parent=shell
  local R=Weather.SAFE
  local beams={}
  local function arc(p0,axis0,p1,axis1,c0,c1)
   local a0=Instance.new('Attachment');a0.Parent=shell;a0.WorldPosition=p0;a0.WorldAxis=axis0
   local a1=Instance.new('Attachment');a1.Parent=shell;a1.WorldPosition=p1;a1.WorldAxis=axis1
   local b=Instance.new('Beam');b.Attachment0=a0;b.Attachment1=a1;b.CurveSize0=c0;b.CurveSize1=c1
   b.Width0=1.4;b.Width1=1.4;b.FaceCamera=true;b.LightEmission=1;b.LightInfluence=0;b.Segments=48
   b.Transparency=NumberSequence.new(1);b.Parent=shell
   table.insert(beams,b)
  end
  local base=Vector3.new(home.X,groundY,home.Z)
  -- Meridians: a half circle from one side to the other, as one cubic
  -- (control arms 4/3 r straight up put its top at r).
  for i=0,3 do
   local a=i/4*math.pi
   local d=Vector3.new(math.cos(a),0,math.sin(a))
   arc(base+d*R,Vector3.yAxis,base-d*R,-Vector3.yAxis,R*4/3,R*4/3)
  end
  -- A ring a third of the way up, in four quarter arcs (arms .5523 r).
  local h=R*.34;local rr=math.sqrt(R*R-h*h)
  for i=0,3 do
   local a,b2=i*math.pi/2,(i+1)*math.pi/2
   local p0=base+Vector3.new(math.cos(a)*rr,h,math.sin(a)*rr);local p1=base+Vector3.new(math.cos(b2)*rr,h,math.sin(b2)*rr)
   local t0=Vector3.new(-math.sin(a),0,math.cos(a));local t1=Vector3.new(-math.sin(b2),0,math.cos(b2))
   arc(p0,t0,p1,t1,rr*.5523,rr*.5523)
  end
  self.dome=dome;self.ring=ring;self.shell=shell;self.edge=edge;self.beams=beams
 end
 local color=look and look.dome or rgb(200,220,255)
 self.dome.Color=self.dome.Color:Lerp(color,.1)
 self.dome.Transparency=1-want*.75
 local pulse=.72+.1*math.sin(now*2.2)
 for _,seg in ipairs(self.ring:GetChildren()) do seg.Color=self.dome.Color;seg.Transparency=1-want*pulse*.6 end
 if self.shell then
  self.shell.Color=self.dome.Color;self.shell.Transparency=1-want*.1
  self.edge.OutlineColor=self.dome.Color;self.edge.OutlineTransparency=1-want*.75
  local beamAlpha=NumberSequence.new(1-want*pulse*.55)
  local beamColor=ColorSequence.new(self.dome.Color)
  for _,b in ipairs(self.beams) do b.Transparency=beamAlpha;b.Color=beamColor end
 end
end
-- Crossing the shell: a ripple where you pass, a low pulse, a tint beat.
function V:crossDome(inside,position,look)
 local color=look and look.dome or rgb(200,220,255)
 self:ripple(position,color,1.4)
 if self.audio then self.audio:play('wx_dome_pass',nil,{level=1}) end
 local grade=Instance.new('ColorCorrectionEffect');grade.Name='WeatherDomePulse'
 grade.TintColor=Color3.new(1,1,1):Lerp(color,.35);grade.Brightness=.06;grade.Contrast=.05;grade.Parent=Lighting
 TweenService:Create(grade,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{TintColor=Color3.new(1,1,1),Brightness=0,Contrast=0}):Play()
 Debris:AddItem(grade,.6)
 self.hudFlash={text=inside and 'INSIDE THE SHELTER' or 'OUTSIDE THE SHELTER',at=os.clock()}
end
-- A ripple on the shell at `position` (projected onto it): a flat disc of
-- the shell's own material that swells and fades.
function V:ripple(position,color,size)
 local home=self:home()
 local d=position-home
 if d.Magnitude<1 then return end
 local on=home+d.Unit*Weather.SAFE
 local disc=Instance.new('Part');disc.Name='DomeRipple';disc.Shape=Enum.PartType.Cylinder;disc.Material=Enum.Material.Neon
 disc.Anchored=true;disc.CanCollide=false;disc.CanTouch=false;disc.CanQuery=false;disc.CastShadow=false;disc.Color=color
 disc.Size=Vector3.new(.2,1.5*size,1.5*size);disc.CFrame=CFrame.lookAt(on,home)*CFrame.Angles(0,math.pi/2,0);disc.Transparency=.35;disc.Parent=self.folder
 TweenService:Create(disc,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.2,9*size,9*size),Transparency=1}):Play()
 self.folder:SetAttribute('Ripples',(self.folder:GetAttribute('Ripples') or 0)+1)
 local light=Instance.new('PointLight');light.Range=30*size;light.Brightness=2.5;light.Color=color;light.Shadows=false;light.Parent=disc
 TweenService:Create(light,TweenInfo.new(.5),{Brightness=0}):Play()
 Debris:AddItem(disc,.75)
end

-- Rocks in the wind. Server-thrown rocks (which can hit) arrive by event;
-- this client throws its own harmless ones around the player so the storm
-- is full of them, and from inside the shelter they thud on the shell.
function V:addRock(rock,fromServer)
 if typeof(rock)~='table' or not rock.o or not rock.tEnd then return end
 if self.rockCount>=34 and not fromServer then return end
 local r=rock.r or 2
 local part=Instance.new('Part');part.Name='StormRock';part.Material=Enum.Material.Slate
 part.Color=rgb(96,80,68):Lerp(rgb(140,118,100),self.random:NextNumber())
 part.Size=Vector3.new(r*2*self.random:NextNumber(.75,1.2),r*2*self.random:NextNumber(.6,1),r*2*self.random:NextNumber(.75,1.2))
 part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=true
 part.CFrame=CFrame.new(rock.o);part.Parent=self.folder
 local dust=emitter(part,{Texture='rbxasset://textures/particles/smoke_main.dds',Shape=Enum.ParticleEmitterShape.Sphere,Rate=14,Speed=NumberRange.new(.5,2),
  Lifetime=NumberRange.new(.4,.8),Size=ns({0,r*.35},{1,r*1}),Transparency=ns({0,.82},{1,1}),Color=ColorSequence.new(rgb(96,74,56)),SpreadAngle=Vector2.new(180,180)})
 local axis=Vector3.new(self.random:NextNumber(-1,1),self.random:NextNumber(-1,1),self.random:NextNumber(-1,1))
 if axis.Magnitude<.1 then axis=Vector3.new(1,0,0) end
 local entry={rock=rock,part=part,dust=dust,axis=axis.Unit,rate=self.random:NextNumber(3,9),id=rock.id,server=fromServer}
 table.insert(self.rocks,entry);self.rockCount+=1
 return entry
end
function V:clearRocks()
 for _,e in ipairs(self.rocks) do if e.part then e.part:Destroy() end end
 self.rocks={};self.rockCount=0
end
function V:finishRock(entry,kind,position)
 local part=entry.part
 if not part then return end
 entry.part=nil;self.rockCount=math.max(0,self.rockCount-1)
 local r=entry.rock.r or 2
 if kind=='dome' then
  self:ripple(position,self.dome and self.dome.Color or rgb(200,220,255),.5+r*.4)
  if self.audio then self.audio:play('wx_dome_thud',position,{level=.6+.2*r}) end
  self:chips(position,r)
  part:Destroy()
 elseif kind=='player' then
  if self.audio then self.audio:play('wx_rock_hit',position,{level=1}) end
  self:chips(position,r)
  part:Destroy()
 elseif kind=='ground' then
  if self.audio then self.audio:play('wx_rock_land',position,{level=.5+.25*r}) end
  entry.dust:Emit(math.floor(10+r*6))
  entry.dust.Rate=0
  part.CFrame=CFrame.new(position)*part.CFrame.Rotation
  -- It lies there a moment, then sinks into the storm.
  TweenService:Create(part,TweenInfo.new(1.6,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Transparency=1,Position=position-Vector3.new(0,r,0)}):Play()
  Debris:AddItem(part,1.7)
 else
  part:Destroy()
 end
end
function V:chips(position,r)
 local burst=holder('RockBurst',self.folder);burst.Position=position
 local e=emitter(burst,{Texture=DOT,Shape=Enum.ParticleEmitterShape.Sphere,Speed=NumberRange.new(8,22),
  Lifetime=NumberRange.new(.4,.9),Drag=3,Acceleration=Vector3.new(0,-40,0),Size=ns({0,r*.25},{1,r*.12}),Transparency=ns({0,0},{.8,.2},{1,1}),
  Color=ColorSequence.new(rgb(110,92,78)),SpreadAngle=Vector2.new(180,180)})
 e:Emit(math.floor(8+r*5))
 Debris:AddItem(burst,1.2)
end
function V:endRock(id,position,kind)
 for i,e in ipairs(self.rocks) do
  if e.id==id and e.server then
   table.remove(self.rocks,i)
   self:finishRock(e,kind,position or Weather.rockAt(e.rock,self:now()))
   return
  end
 end
end
function V:stepRocks(now,kind,L,home)
 local root=self:root()
 -- This client's own rocks around the player, outside the shelter.
 if kind=='dust' and L>.3 and root and now>=self.nextRockAt then
  self.nextRockAt=now+.28/L
  local dir=self:windDir();local side=Vector3.new(-dir.Z,0,dir.X)
  local target=root.Position+dir*self.random:NextNumber(-30,90)+side*self.random:NextNumber(-90,90)
  -- From the shelter the show is the rocks on the shell: aim them at it.
  if Weather.inDome(root.Position,home) and self.random:NextNumber()<.6 then
   local out=root.Position-home;out=Vector3.new(out.X,0,out.Z)
   local d=out.Magnitude>1 and out.Unit or -dir
   target=home+d*(Weather.SAFE+self.random:NextNumber(-10,30))+side*self.random:NextNumber(-60,60)
  end
  local groundY=self:groundY(target)
  local rock=Weather.rockThrow(self.random,self.state.wind,Vector3.new(target.X,groundY,target.Z),groundY,home,now,40)
  self:addRock(rock,false)
 end
 for i=#self.rocks,1,-1 do
  local e=self.rocks[i]
  local rock=e.rock
  if not e.part then
   table.remove(self.rocks,i)
  elseif now>=rock.tEnd then
   table.remove(self.rocks,i)
   -- A server rock's player hit arrives by event; otherwise its planned end.
   self:finishRock(e,rock.endKind,rock.endPos or Weather.rockAt(rock,rock.tEnd))
  else
   local pos=Weather.rockAt(rock,now)
   e.part.CFrame=CFrame.new(pos)*CFrame.fromAxisAngle(e.axis,(now-rock.t0)*e.rate)
   if root and not e.whooshed then
    local d=(pos-root.Position).Magnitude
    if d<14 then
     e.whooshed=true
     if self.audio then self.audio:play('wx_rock_fly',pos,{level=1-.6*self.muffle}) end
    end
   end
  end
 end
end

-- Hit by a rock: knocked off your feet. The joints go slack for a moment
-- (ball sockets in place of the animated joints), the body is thrown with
-- the rock, then you get up. Client-side on your own character, which you
-- simulate; the server already applied the damage.
function V:ragdoll(impulse)
 if typeof(impulse)~='Vector3' or self.ragdolling then return end
 local character=self.player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 local root=character and character:FindFirstChild('HumanoidRootPart')
 if not humanoid or not root or humanoid.Health<=0 then return end
 self.ragdolling=true
 self.folder:SetAttribute('Ragdolls',(self.folder:GetAttribute('Ragdolls') or 0)+1)
 local undo={}
 for _,d in ipairs(character:GetDescendants()) do
  if d:IsA('Motor6D') and d.Part0 and d.Part1 and d.Enabled then
   local a0=Instance.new('Attachment');a0.CFrame=d.C0;a0.Parent=d.Part0
   local a1=Instance.new('Attachment');a1.CFrame=d.C1;a1.Parent=d.Part1
   local bs=Instance.new('BallSocketConstraint');bs.Attachment0=a0;bs.Attachment1=a1;bs.LimitsEnabled=true;bs.UpperAngle=40
   bs.TwistLimitsEnabled=true;bs.TwistLowerAngle=-25;bs.TwistUpperAngle=25;bs.Parent=d.Part0
   d.Enabled=false
   table.insert(undo,function() d.Enabled=true;bs:Destroy();a0:Destroy();a1:Destroy() end)
  elseif d:IsA('AnimationConstraint') and d.Attachment0 and d.Attachment1 and d.Enabled then
   local bs=Instance.new('BallSocketConstraint');bs.Attachment0=d.Attachment0;bs.Attachment1=d.Attachment1;bs.LimitsEnabled=true;bs.UpperAngle=40
   bs.TwistLimitsEnabled=true;bs.TwistLowerAngle=-25;bs.TwistUpperAngle=25;bs.Parent=d.Parent
   d.Enabled=false
   table.insert(undo,function() d.Enabled=true;bs:Destroy() end)
  end
 end
 for _,d in ipairs(character:GetChildren()) do
  if d:IsA('BasePart') and d~=root and not d.CanCollide then
   d.CanCollide=true
   table.insert(undo,function() d.CanCollide=false end)
  end
 end
 humanoid:ChangeState(Enum.HumanoidStateType.Physics)
 root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X*.2,0,root.AssemblyLinearVelocity.Z*.2)
 root:ApplyImpulse(impulse*root.AssemblyMass)
 local spin=Vector3.new(self.random:NextNumber(-1,1),self.random:NextNumber(-1,1),self.random:NextNumber(-1,1))*18
 root:ApplyAngularImpulse(spin*root.AssemblyMass)
 if self.audio then self.audio:play('wx_rock_hit',root.Position,{level=1}) end
 local camera=workspace.CurrentCamera
 if camera then
  local fov=camera.FieldOfView
  camera.FieldOfView=fov-6
  TweenService:Create(camera,TweenInfo.new(.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{FieldOfView=fov}):Play()
 end
 task.delay(1.8,function()
  for i=#undo,1,-1 do pcall(undo[i]) end
  pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
  self.ragdolling=false
 end)
end

-- One quiet chip at the top: what front it is, the mark it puts on ore
-- (Workshop.WEATHER_MODS, owner Nov 25: "modifiers from weather") and,
-- while it can hurt you, how long until it does or that you are exposed.
-- A new front is announced once in the middle of the screen: its name, what
-- its ore is worth and, for the dangerous ones, the warning.
-- Flat (owner, Nov 25: "super flat and grid based with barely any text"):
-- a square soot chip in Builder Mono; the announcement is one full-width
-- band with live grain, like the reference's textured bars.
local HUD_DARK=rgb(78,73,72)
local MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local function hudText(parent,name,font,size,color)
 local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.FontFace=font;t.TextSize=size
 t.TextColor3=color or rgb(236,236,240);t.Text='';t.RichText=true;t.AutomaticSize=Enum.AutomaticSize.X
 t.Size=UDim2.fromOffset(0,size+4);t.Parent=parent
 return t
end
local function hudList(parent,horizontal,padding)
 local l=Instance.new('UIListLayout');l.SortOrder=Enum.SortOrder.LayoutOrder;l.Padding=UDim.new(0,padding)
 l.FillDirection=horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
 l.HorizontalAlignment=Enum.HorizontalAlignment.Center;l.VerticalAlignment=Enum.VerticalAlignment.Center;l.Parent=parent
 return l
end
local function hex(c) return string.format('#%02X%02X%02X',math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5)) end
-- The payout mark of a front, if the economy is in this bundle.
local function frontMark(kind)
 local shop=Workshop
 local mod=kind and shop and shop.WEATHER_MODS and shop.WEATHER_MODS[kind]
 if not mod then return nil end
 return mod,Color3.fromRGB(table.unpack(mod.color)),math.floor(mod.cash*100+.5)
end
V.frontMark=frontMark
-- The banner's frame (px) and its shapes. side/row place a shape off the
-- plate's left or right edge, top or bottom (else its middle); a bar grows
-- away from its anchor; delay/out are seconds into the entrance and exit.
local FLAT={bone=rgb(246,244,243),paper=rgb(232,227,226),stone=rgb(208,201,200),taupe=rgb(168,160,159),
 ash=rgb(128,121,119),soot=rgb(78,73,72),coal=rgb(46,43,43)}
local BANNER_W,BANNER_H=640,180
local BANNER_SHAPES={
 {kind='bar',side='left',dx=-10,dy=-16,w=118,h=6,tone='taupe',anchor=Vector2.new(1,.5),delay=.18,out=.1},
 {kind='bar',side='left',dx=-10,dy=10,w=62,h=6,tone='front',anchor=Vector2.new(1,.5),delay=.26,out=.04},
 {kind='bar',side='right',dx=10,dy=-6,w=146,h=6,tone='stone',anchor=Vector2.new(0,.5),delay=.2,out=.08},
 {kind='bar',side='right',dx=10,dy=14,w=46,h=6,tone='soot',anchor=Vector2.new(0,.5),delay=.3,out=0},
 {kind='square',side='right',row='top',dx=14,dy=-12,s=26,tone='front',delay=.14,out=.18},
 {kind='square',side='left',row='bottom',dx=-20,dy=10,s=18,tone='bone',delay=.24,out=.12},
 {kind='square',side='left',row='top',dx=-14,dy=-16,s=12,tone='soot',delay=.34,out=.2},
 {kind='square',side='right',dx=170,dy=4,s=16,tone='front',delay=.4,out=0},
 {kind='square',side='left',dx=-140,dy=-2,s=14,tone='stone',delay=.36,out=.02},
 {kind='square',side='right',row='bottom',dx=46,dy=12,s=10,tone='coal',delay=.46,out=.06},
}
function V:buildHud()
 local gui=Instance.new('ScreenGui');gui.Name='WeatherHUD';gui.ResetOnSpawn=false;gui.DisplayOrder=4
 local frame=Instance.new('Frame');frame.Name='Front';frame.AnchorPoint=Vector2.new(.5,0);frame.Position=UDim2.new(.5,0,0,112) -- under the bag bar (TacticalHUD BagTop)
 frame.AutomaticSize=Enum.AutomaticSize.XY;frame.Size=UDim2.fromOffset(0,0);frame.BackgroundColor3=HUD_DARK;frame.BackgroundTransparency=1;frame.Parent=gui
 local stroke=Instance.new('UIStroke');stroke.Thickness=0;stroke.Transparency=1;stroke.Color=rgb(255,255,255);stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=frame
 local pad=Instance.new('UIPadding');pad.PaddingLeft=UDim.new(0,10);pad.PaddingRight=UDim.new(0,10);pad.PaddingTop=UDim.new(0,6);pad.PaddingBottom=UDim.new(0,6);pad.Parent=frame
 hudList(frame,false,1)
 local row=Instance.new('Frame');row.Name='Row';row.BackgroundTransparency=1;row.AutomaticSize=Enum.AutomaticSize.XY;row.Size=UDim2.fromOffset(0,0);row.LayoutOrder=1;row.Parent=frame
 hudList(row,true,8)
 local glyph=Instance.new('Frame');glyph.Name='Glyph';glyph.Size=UDim2.fromOffset(8,8);glyph.BorderSizePixel=0;glyph.BackgroundColor3=rgb(236,236,240);glyph.LayoutOrder=1;glyph.Parent=row
 local title=hudText(row,'Title',MONO_BOLD,16);title.LayoutOrder=2
 local mark=hudText(row,'Mark',MONO_BOLD,15);mark.LayoutOrder=3;mark.BackgroundTransparency=1;mark.Visible=false
 local markPad=Instance.new('UIPadding');markPad.PaddingLeft=UDim.new(0,6);markPad.PaddingRight=UDim.new(0,6);markPad.Parent=mark
 local note=hudText(frame,'Note',MONO,15);note.LayoutOrder=2
 -- The announcement (owner, Nov 26: "not everything should just be giant
 -- blocks, especially the weather banner, it should be made up of lots of
 -- cool animated shapes. ui should animate in and out with the amazing
 -- curves in the video"). No band across the screen: a bone plate with the
 -- front's name opens from its middle, a soot tab says when, a rule in the
 -- front's colour draws under it and a soot strip carries the offer and the
 -- danger; around it bars draw out from the plate's edges, squares turn in
 -- from 45 degrees and drift, and a small grid of dots cascades in. They all
 -- go back the way they came, faster (stepBanner).
 local banner=Instance.new('Frame');banner.Name='FrontBanner';banner.AnchorPoint=Vector2.new(.5,0);banner.Position=UDim2.new(.5,0,.13,0)
 banner.Size=UDim2.fromOffset(BANNER_W,BANNER_H);banner.BackgroundTransparency=1;banner.Visible=false;banner.Parent=gui
 local function block(name,color,z)
  local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color;f.Size=UDim2.fromOffset(0,0);f.ZIndex=z or 2;f.Parent=banner
  return f
 end
 local plate=block('Plate',FLAT.bone,3);plate.AnchorPoint=Vector2.new(.5,.5);plate.ClipsDescendants=true
 local name=hudText(plate,'FrontName',MONO_BOLD,44,FLAT.coal);name.AutomaticSize=Enum.AutomaticSize.None
 name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.fromScale(.5,.5);name.Size=UDim2.fromOffset(BANNER_W,56);name.ZIndex=4
 local tab=block('Tab',FLAT.soot,3);tab.ClipsDescendants=true
 local kicker=hudText(tab,'Kicker',MONO_BOLD,14,FLAT.bone);kicker.AutomaticSize=Enum.AutomaticSize.None
 kicker.Position=UDim2.fromOffset(10,0);kicker.Size=UDim2.fromOffset(200,24);kicker.TextXAlignment=Enum.TextXAlignment.Left;kicker.ZIndex=4
 local rule=block('Rule',FLAT.bone,3)
 local strip=block('Strip',FLAT.soot,3);strip.ClipsDescendants=true
 local offer=hudText(strip,'Offer',MONO_BOLD,17,FLAT.bone);offer.AutomaticSize=Enum.AutomaticSize.None
 offer.Position=UDim2.fromOffset(12,2);offer.Size=UDim2.fromOffset(420,22);offer.TextXAlignment=Enum.TextXAlignment.Left;offer.ZIndex=4
 local danger=hudText(strip,'Danger',MONO,14,FLAT.stone);danger.AutomaticSize=Enum.AutomaticSize.None
 danger.Position=UDim2.fromOffset(12,24);danger.Size=UDim2.fromOffset(420,20);danger.TextXAlignment=Enum.TextXAlignment.Left;danger.ZIndex=4
 -- The shapes (placed per front in announce).
 local shapes={}
 for i,spec in ipairs(BANNER_SHAPES) do
  local f=block('Shape'..i,FLAT.stone,2);f.AnchorPoint=spec.anchor or Vector2.new(.5,.5)
  shapes[i]={frame=f,spec=spec}
 end
 -- (Owner, Nov 26: gradients everywhere, real mesh gradients.) The plate is
 -- paper, the tab and strip dusk, and the shapes around it carry the aurora
 -- and the ground's rainbow.
 local flat=Shops and Shops.Flat
 if flat then
  plate.ClipsDescendants=true;flat.mesh(plate,'paper',{ZIndex=3})
  flat.mesh(tab,'dusk',{ZIndex=3});flat.mesh(strip,'dusk',{ZIndex=3})
  for i,sh in ipairs(shapes) do sh.frame.ClipsDescendants=true;flat.mesh(sh.frame,i%2==0 and 'ore' or 'aurora',{ZIndex=2}) end
 end
 local dots={}
 for i=1,9 do
  local f=block('Dot'..i,FLAT.bone,2);f.AnchorPoint=Vector2.new(.5,.5)
  dots[i]={frame=f,row=math.floor((i-1)/3),col=(i-1)%3}
 end
 self.hud={gui=gui,frame=frame,stroke=stroke,glyph=glyph,title=title,mark=mark,note=note,
  banner={frame=banner,plate=plate,name=name,tab=tab,kicker=kicker,rule=rule,strip=strip,offer=offer,danger=danger,shapes=shapes,dots=dots}}
 local pg=self.player:FindFirstChildOfClass('PlayerGui') or self.player:WaitForChild('PlayerGui',10)
 if pg then gui.Parent=pg end
end
-- Show the announcement for front `s` (once per front): text, colours and
-- where every shape goes, sized to the name.
function V:announce(s)
 local h=self.hud;local b=h and h.banner
 local spec=s and Weather.KINDS[s.kind]
 if not b or not spec then return end
 local look=V.LOOKS[s.kind]
 local color=look and look.hud or rgb(236,236,240)
 local mod,modColor,percent=frontMark(s.kind)
 b.kicker.Text=spec.when=='night' and 'TONIGHT' or 'WEATHER'
 b.name.Text=spec.name
 b.offer.Text=mod and string.format('Ore <font color="%s">+%d%%</font>',hex(modColor),percent) or ''
 b.danger.Text=spec.harm=='storm' and 'Flying rocks outside the shelter'
  or spec.harm=='strike' and 'Lightning outside the shelter' or ''
 local ts=game:GetService('TextService')
 local function width(text,size,font)
  local ok,v=pcall(function() return ts:GetTextSize(text,size,font,Vector2.new(2000,200)) end)
  return ok and v.X or #text*size*.55
 end
 local W=math.clamp(width(spec.name,44,Enum.Font.BuilderSansBold)+64,200,BANNER_W-200)
 local info=math.max(mod and width((b.offer.Text:gsub('<[^>]->','')),17,Enum.Font.BuilderSansBold) or 0,spec.harm and width(b.danger.Text,14,Enum.Font.BuilderSans) or 0)
 local cx,cy=BANNER_W/2,62
 local left,right,top,bottom=cx-W/2,cx+W/2,cy-30,cy+30
 local L={W=W,cx=cx,cy=cy,left=left,right=right,top=top,bottom=bottom,color=color,
  tab=math.floor(width(b.kicker.Text,14,Enum.Font.BuilderSansBold)+22),
  strip=info>0 and math.floor(info+28) or 0,stripH=(mod and spec.harm) and 46 or 24}
 b.rule.BackgroundColor3=color
 b.offer.Visible=mod~=nil;b.danger.Visible=spec.harm~=nil
 b.danger.Position=UDim2.fromOffset(12,mod and 24 or 2)
 for _,e in ipairs(b.shapes) do
  local p=e.spec
  e.frame.BackgroundColor3=p.tone=='front' and color or FLAT[p.tone]
  e.x=(p.side=='left' and left or p.side=='right' and right or cx)+p.dx
  e.y=(p.row=='top' and top or p.row=='bottom' and bottom or cy)+p.dy
 end
 for _,d in ipairs(b.dots) do
  d.frame.BackgroundColor3=(d.row+d.col)%2==0 and color or FLAT.bone
  d.x=left-112+d.col*11;d.y=top-24+d.row*11
 end
 b.layout=L
 self.banner={at=os.clock(),reduced=self.player:GetAttribute('ReducedMotion')==true}
 if self.audio then
  self.audio:play('upgrade',nil,{level=.9})
  if spec.harm then self.audio:play('wx_arm',nil,{level=.8}) end
 end
end
-- The film's curves: in, a long exponential ease-out; out, an exponential
-- ease-in. k(delay) is 0..1 for a part that starts `delay` s in and leaves
-- `outDelay` s into the exit.
local function expoOut(t) t=math.clamp(t,0,1);return t>=1 and 1 or 1-2^(-10*t) end
local function expoIn(t) t=math.clamp(t,0,1);return t<=0 and 0 or 2^(10*(t-1)) end
local BANNER_LIFE,BANNER_IN,BANNER_OUT=5.6,.7,.45
function V:stepBanner()
 local h=self.hud;local b=h and h.banner;local banner=self.banner
 if not b then return end
 local age=banner and os.clock()-banner.at or math.huge
 b.frame.Visible=age<BANNER_LIFE and b.layout~=nil
 if not b.frame.Visible then return end
 local L=b.layout
 local reduced=banner.reduced
 local exit=BANNER_LIFE-BANNER_OUT-.35
 local function k(delay,outDelay)
  if reduced then return math.clamp(age/.3,0,1)*(1-math.clamp((age-exit)/.4,0,1)) end
  return expoOut((age-delay)/BANNER_IN)*(1-expoIn((age-exit-(outDelay or 0))/BANNER_OUT))
 end
 local idle=reduced and 0 or 1
 -- The plate opens from its middle; the name is revealed with it.
 local kp=k(.08,.3)
 b.plate.Position=UDim2.fromOffset(L.cx,L.cy);b.plate.Size=UDim2.fromOffset(math.floor(L.W*kp+.5),60)
 b.name.TextTransparency=1-math.clamp(kp*1.4-.3,0,1)
 -- The tab extends right from the plate's top-left corner.
 local kt=k(.0,.22)
 b.tab.Position=UDim2.fromOffset(L.left,L.top-28);b.tab.Size=UDim2.fromOffset(math.floor(L.tab*kt+.5),24)
 b.kicker.TextTransparency=1-kt
 -- The rule draws under the plate, then the strip below it.
 local kr=k(.32,.14)
 b.rule.Position=UDim2.fromOffset(L.left,L.bottom+4);b.rule.Size=UDim2.fromOffset(math.floor(L.W*.42*kr+.5),6)
 local ks=L.strip>0 and k(.45,.06) or 0
 b.strip.Visible=L.strip>0
 b.strip.Position=UDim2.fromOffset(L.left,L.bottom+14);b.strip.Size=UDim2.fromOffset(math.floor(L.strip*ks+.5),L.stripH)
 b.offer.TextTransparency=1-ks;b.danger.TextTransparency=1-ks
 -- Bars draw out from the plate's edges; squares turn in from 45 degrees
 -- and then drift and breathe a little while it is up.
 local t=os.clock()
 for i,e in ipairs(b.shapes) do
  local p=e.spec
  local ke=k(p.delay,p.out)
  local f=e.frame
  if p.kind=='bar' then
   f.Position=UDim2.fromOffset(e.x,e.y+math.sin(t*1.3+i)*1.2*idle)
   f.Size=UDim2.fromOffset(math.floor(p.w*ke+.5),p.h)
  else
   local u=math.clamp((age-p.delay)/BANNER_IN,0,1)
   local o=math.clamp((age-exit-p.out)/BANNER_OUT,0,1)
   local spin=45*(1-expoOut(u))-45*expoIn(o)
   f.Rotation=spin+math.sin(t*.9+i*1.7)*5*idle
   f.Position=UDim2.fromOffset(e.x+math.sin(t*.7+i)*2*idle,e.y+math.cos(t*.8+i*1.3)*2*idle)
   local size=math.floor(p.s*ke+.5)
   f.Size=UDim2.fromOffset(size,size)
  end
  f.Visible=ke>.01
 end
 -- The dots cascade in along the diagonal, twinkle, and go back out.
 for _,d in ipairs(b.dots) do
  local step=(d.row+d.col)*.05
  local kd=k(.2+step,step*.6)
  local size=math.floor(6*kd+.5)
  d.frame.Position=UDim2.fromOffset(d.x,d.y);d.frame.Size=UDim2.fromOffset(size,size)
  d.frame.BackgroundTransparency=.15*(.5+.5*math.sin(t*3+d.row*1.1+d.col*.7))*idle
  d.frame.Visible=kd>.01
 end
end
function V:stepHud(now,kind,L,look,inside)
 local h=self.hud
 if not h or not h.gui.Parent then return end
 local s=self.state
 -- Announce a front once it starts, after the title screen is gone.
 if s and s.start~=self.announced and now<s.ending and self.player:GetAttribute('MA_TitleUp')~=true then
  self.announced=s.start
  if now-s.start<Weather.RAMP+60 then self:announce(s) end
 end
 self:stepBanner()
 local alpha=math.clamp(L*1.6,0,1)
 local spec=kind and Weather.KINDS[kind]
 local note=''
 local warn=false
 local safe=false
 if spec and s then
  if spec.harm and now<s.ending then
   local left=math.ceil(s.start+Weather.RAMP-now)
   if left>0 then note=inside and string.format('BUILDING %ds',left) or string.format('HEAD BACK %ds',left)
   elseif not inside then note=spec.harm=='strike' and 'EXPOSED · KEEP MOVING' or 'EXPOSED · HEAD BACK';warn=true
   else note='SHELTERED';safe=true end
  elseif now>=s.ending then note='CLEARING'
  end
 end
 local flash=self.hudFlash
 if flash and os.clock()-flash.at<2.2 then note=flash.text;warn=false;safe=flash.text:sub(1,6)=='INSIDE' end
 local title=spec and string.upper(spec.name) or ''
 if h.title.Text~=title and title~='' then h.title.Text=title end
 local color=look and look.hud or rgb(236,236,240)
 h.title.TextColor3=color;h.glyph.BackgroundColor3=color
 -- The mark: shown while ore takes it (Weather.mark).
 local marking=s and Weather.mark(s,now)
 local mod,modColor,percent=frontMark(marking)
 h.mark.Visible=mod~=nil
 if mod then
  local text=string.format('ORE +%d%%',percent)
  if h.mark.Text~=text then h.mark.Text=text end
  h.mark.TextColor3=modColor:Lerp(rgb(246,244,243),.35);h.mark.BackgroundColor3=rgb(46,43,43)
  h.mark.BackgroundTransparency=1-alpha*.9
 end
 h.note.Text=note;h.note.Visible=note~=''
 h.note.TextColor3=warn and rgb(255,255,255):Lerp(rgb(208,201,200),.5+.5*math.sin(now*5)) or safe and rgb(246,244,243) or rgb(208,201,200)
 h.title.TextTransparency=1-alpha;h.note.TextTransparency=1-alpha;h.mark.TextTransparency=1-alpha
 h.glyph.BackgroundTransparency=1-alpha
 h.frame.Visible=alpha>.01
 h.frame.BackgroundTransparency=1-alpha;h.stroke.Transparency=1
end

-- Lightning. bolt() draws a broken line from `top` to `base` with neon
-- parts; billboardBolt() draws it on one camera-facing board for the far
-- ones (owner: "use billboards for ones that are far away").
function V:bolt(top,base,width,segments,life)
 local white=rgb(232,240,255)
 local points={top}
 local span=(top-base).Magnitude
 for i=1,segments-1 do
  local u=i/segments
  points[#points+1]=top:Lerp(base,u)+Vector3.new((math.random()-.5)*span*.09,0,(math.random()-.5)*span*.09)
 end
 points[#points+1]=base
 for i=1,#points-1 do
  local a,b=points[i],points[i+1]
  local seg=holder('Bolt',self.folder);seg.Material=Enum.Material.Neon;seg.Color=white
  seg.Size=Vector3.new(width,width,(a-b).Magnitude+width);seg.CFrame=CFrame.lookAt((a+b)/2,b);seg.Transparency=0
  TweenService:Create(seg,TweenInfo.new(life,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Transparency=1,Size=Vector3.new(width*.2,width*.2,seg.Size.Z)}):Play()
  Debris:AddItem(seg,life+.05)
 end
end
function V:billboardBolt(top,base,life)
 local height=(top-base).Magnitude
 local width=height*.22
 local part=holder('FarBolt',self.folder);part.Position=(top+base)/2
 local board=Instance.new('BillboardGui');board.Size=UDim2.fromScale(width,height);board.AlwaysOnTop=false;board.LightInfluence=0
 board.MaxDistance=3000;board.Parent=part
 local n=9
 local xs={}
 for i=0,n do xs[i]=.5+((i==0 or i==n) and 0 or (math.random()-.5)*.5) end
 for i=0,n-1 do
  local x0,y0,x1,y1=xs[i],i/n,xs[i+1],(i+1)/n
  local dx,dy=(x1-x0)*width,(y1-y0)*height
  local length=math.sqrt(dx*dx+dy*dy)/height
  local angle=math.deg(math.atan2(dx,dy))
  for pass=1,2 do
   local f=Instance.new('Frame');f.AnchorPoint=Vector2.new(.5,.5);f.BorderSizePixel=0
   f.Position=UDim2.fromScale((x0+x1)/2,(y0+y1)/2);f.Rotation=-angle
   f.BackgroundColor3=pass==1 and rgb(150,180,255) or rgb(240,246,255)
   f.BackgroundTransparency=pass==1 and .55 or 0
   f.Size=UDim2.fromScale(pass==1 and .05 or .018,length+.004)
   f.Parent=board
  end
 end
 task.delay(life*.45,function() board.Enabled=false end)
 task.delay(life*.6,function() board.Enabled=true end)
 Debris:AddItem(part,life)
end
function V:distantBolt(now,L)
 local root=self:root()
 local at=root and root.Position or self:home()
 local angle=math.random()*math.pi*2
 local distance=380+math.random()*600
 local x,z=at.X+math.cos(angle)*distance,at.Z+math.sin(angle)*distance
 local base=Vector3.new(x,self:groundY(Vector3.new(x,at.Y,z)),z)
 local top=base+Vector3.new((math.random()-.5)*80,430,(math.random()-.5)*80)
 local near=1-math.clamp((distance-380)/600,0,1)
 self.folder:SetAttribute('Bolts',(self.folder:GetAttribute('Bolts') or 0)+1)
 if distance>540 then self:billboardBolt(top,base,.32) else self:bolt(top,base,1.6,11,.36) end
 self.flash=math.max(self.flash,.45+.5*near)
 self:kick(.0015+.004*near*near,.5)
 local glow=holder('BoltGlow',self.folder);glow.Position=base+Vector3.new(0,6,0)
 local light=Instance.new('PointLight');light.Range=60;light.Brightness=8;light.Color=rgb(200,214,255);light.Shadows=false;light.Parent=glow
 TweenService:Create(light,TweenInfo.new(.4),{Brightness=0}):Play();Debris:AddItem(glow,.45)
 -- Thunder arrives later the farther it is, louder the nearer.
 task.delay(distance/230,function()
  if not self.audio then return end
  local m=self.muffle
  if near>.45 then self.audio:play('wx_thunder_near',nil,{level=(.5+.5*near)*(1-.55*m)})
  else self.audio:play('wx_thunder',nil,{level=(.5+.5*near)*(1-.55*m)}) end
 end)
end

-- An ion discharge aimed at a player: a mark forms on the ground, then it lands.
function V:strike(position,at)
 if typeof(position)~='Vector3' or type(at)~='number' then return end
 local wait=math.max(0,at-self:now())
 local folder=self.folder
 local pale=rgb(196,220,255)
 local ring=holder('StrikeMark',folder);ring.Shape=Enum.PartType.Cylinder;ring.Material=Enum.Material.Neon;ring.Color=pale
 ring.Size=Vector3.new(.06,Weather.STRIKE.RADIUS*2.6,Weather.STRIKE.RADIUS*2.6);ring.Transparency=.9
 ring.CFrame=CFrame.new(position+Vector3.new(0,.12,0))*CFrame.Angles(0,0,math.pi/2)
 local core=holder('StrikeCore',folder);core.Shape=Enum.PartType.Cylinder;core.Material=Enum.Material.Neon;core.Color=pale
 core.Size=Vector3.new(.07,1.2,1.2);core.Transparency=.5;core.CFrame=ring.CFrame
 local column=holder('StrikeColumn',folder);column.Material=Enum.Material.Neon;column.Color=pale
 column.Size=Vector3.new(.18,120,.18);column.Transparency=1;column.CFrame=CFrame.new(position+Vector3.new(0,60,0))
 local tween=TweenInfo.new(wait,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
 TweenService:Create(ring,tween,{Size=Vector3.new(.06,Weather.STRIKE.RADIUS*2,Weather.STRIKE.RADIUS*2),Transparency=.55}):Play()
 TweenService:Create(core,tween,{Size=Vector3.new(.07,3,3),Transparency=.2}):Play()
 TweenService:Create(column,tween,{Transparency=.72}):Play()
 if self.audio then self.audio:play('wx_arm',position) end
 task.delay(wait,function()
  ring:Destroy();core:Destroy();column:Destroy()
  self:land(position)
 end)
end
function V:land(position)
 local folder=self.folder
 self:bolt(position+Vector3.new(0,180,0),position,.5,7,.4)
 local flash=holder('StrikeFlash',folder);flash.Position=position+Vector3.new(0,3,0)
 local light=Instance.new('PointLight');light.Range=46;light.Brightness=7;light.Color=rgb(190,212,255);light.Shadows=true;light.Parent=flash
 TweenService:Create(light,TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
 local sparks=emitter(flash,{Texture=DOT,Shape=Enum.ParticleEmitterShape.Sphere,
  Speed=NumberRange.new(10,26),Lifetime=NumberRange.new(.3,.7),Drag=5,Acceleration=Vector3.new(0,-40,0),
  Size=ns({0,.12},{1,0}),Color=ColorSequence.new(rgb(232,240,255),rgb(160,180,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(180,180)})
 sparks:Emit(22)
 Debris:AddItem(flash,1.2)
 self.flash=math.max(self.flash,1)
 local root=self:root()
 local d=root and (root.Position-position).Magnitude or 999
 self:kick(.009*math.clamp(1-d/60,0,1)+.002,.45)
 -- A glassy scorch that fades.
 local scorch=holder('StrikeScorch',folder);scorch.Shape=Enum.PartType.Cylinder;scorch.Material=Enum.Material.Glass
 scorch.Color=rgb(42,44,56);scorch.Transparency=.25;scorch.Size=Vector3.new(.05,5.5,5.5)
 scorch.CFrame=CFrame.new(position+Vector3.new(0,.08,0))*CFrame.Angles(0,0,math.pi/2)
 TweenService:Create(scorch,TweenInfo.new(8,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Transparency=1}):Play()
 Debris:AddItem(scorch,8.2)
 if self.audio then self.audio:play('wx_strike',position);self.audio:play('wx_thunder_near',nil,{level=1}) end
end

return V
