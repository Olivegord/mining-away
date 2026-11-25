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
local function ns(...) local t={} for i,v in ipairs({...}) do t[i]=NumberSequenceKeypoint.new(v[1],v[2]) end return NumberSequence.new(t) end

-- Each front at full strength, laid over the day's light. air/decay are
-- daylight colors, darkened with the sky at night. Owner: "harder to see",
-- then "i like the haze, but make sure there is a radius where you can
-- still see": density stays thick, offset (where the fog starts toward the
-- camera) is kept down so the ground around you stays clear.
V.LOOKS={
 -- A rust wall of grit right up to the camera: the base is a shape, the
 -- far side of the dig is gone, everything goes copper.
 dust={air=rgb(214,140,84),decay=rgb(110,62,34),density=.92,offset=.22,haze=6,glare=0,sun=.74,fill=.92,tint=rgb(255,196,140),bottom=rgb(90,40,10),
  exposure=.1,saturation=-.3,contrast=.14,sunTint=rgb(255,180,120),grade=rgb(255,206,160),hud=rgb(236,190,146),dome=rgb(255,196,140),
  cloud={cover=.8,density=.7,color=rgb(110,74,50)},bloom=.55,dof=.45},
 -- A charged violet murk, lightning walking the horizon: cold, drained,
 -- the ground washed steel-blue.
 ion={air=rgb(150,140,210),decay=rgb(60,50,110),density=.84,offset=.36,haze=4,glare=0,sun=.74,fill=.9,tint=rgb(196,200,255),bottom=rgb(20,16,70),
  exposure=.06,saturation=-.5,contrast=.16,sunTint=rgb(176,186,255),grade=rgb(196,204,255),hud=rgb(180,194,255),dome=rgb(170,196,255),
  cloud={cover=.84,density=.72,color=rgb(54,52,88)},bloom=1.1,dof=.3},
 -- Warm grey fallout drifting down, the world gone to monochrome.
 ash={air=rgb(178,166,156),decay=rgb(90,82,76),density=.5,offset=.3,haze=2.2,glare=0,sun=.74,fill=.92,tint=rgb(240,232,226),bottom=rgb(50,46,44),
  exposure=-.04,saturation=-.6,contrast=.06,sunTint=rgb(240,214,190),grade=rgb(236,226,216),hud=rgb(216,206,198),dome=rgb(236,222,210),
  cloud={cover=.82,density=.7,color=rgb(92,86,82)},bloom=.5,dof=.35},
 -- A cold white-out with ice glinting in it and mist on the ground.
 rime={air=rgb(214,228,244),decay=rgb(130,160,200),density=.58,offset=.34,haze=3,glare=.1,sun=.9,fill=1,tint=rgb(220,232,255),bottom=rgb(60,90,130),
  exposure=.06,saturation=-.4,contrast=.02,sunTint=rgb(214,230,255),grade=rgb(214,232,255),hud=rgb(204,228,255),dome=rgb(200,232,255),
  cloud={cover=.85,density=.7,color=rgb(214,224,238)},bloom=.75,dof=.4},
 -- Aurora: no haze at all; the air clearer than the day's, cold and clean,
 -- curtains in the sky and their colour washing slowly over the ground.
 aurora={air=rgb(190,230,230),decay=rgb(110,160,190),density=0,offset=0,haze=0,glare=0,sun=1,fill=1.05,tint=rgb(232,255,246),bottom=rgb(20,60,70),
  exposure=.04,saturation=.1,contrast=.04,sunTint=rgb(214,255,236),grade=rgb(228,252,244),hud=rgb(170,255,214),dome=rgb(150,255,210),
  cloud={cover=.08,density=.3,color=rgb(220,240,236)},clear=true,bloom=1.3,dof=.12},
}
local NIGHT_AIR=.8 -- the day sky's air brightness; darker skies darken the front
-- Skyboxes (free Creator Store skies, read in Edit on Nov 24 and deleted
-- again): "Sunset Dawn Skybox" (dearjournal), "Dark Night Sky" (Witkf1914)
-- The day keeps the authored sky. The fog takes its brightness from the
-- sky, so a dark storm skybox turned the fronts black (Play, Nov 24): the
-- rock storm runs under the warm sunset sky and colours the air itself.
V.SKIES={
 sunset={bk='rbxassetid://323494035',dn='rbxassetid://323494368',ft='rbxassetid://323494130',lf='rbxassetid://323494252',rt='rbxassetid://323494067',up='rbxassetid://323493360',stars=1200},
 night={bk='rbxassetid://116758234',dn='rbxassetid://116758314',ft='rbxassetid://116758367',lf='rbxassetid://116758446',rt='rbxassetid://116758478',up='rbxassetid://116758496',stars=3000},
}
-- The clear sky's clouds and sun rays by preset (FunFX.LIGHTS index).
V.MOON='rbxassetid://94591734930413' -- the image behind decal 82346446894327 (a Sky needs the image, not the decal)
V.MOON_SIZE=28
-- Bloom and far depth of field by preset (owner: "some dof, bloom in some
-- situations"): a little glow at dawn and dusk, more at night.
V.DAY_FX={[1]={bloom=.4,dof=.06},[2]={bloom=.7,dof=.1},[3]={bloom=.35,dof=.06},[4]={bloom=.9,dof=.08},[5]={bloom=.65,dof=.1}}
V.DAY_CLOUDS={
 [1]={cover=.34,density=.5,color=rgb(255,255,255),rays=.05},
 [2]={cover=.42,density=.55,color=rgb(255,214,180),rays=.16},
 [3]={cover=.22,density=.45,color=rgb(250,250,255),rays=.07},
 [4]={cover=.26,density=.5,color=rgb(112,122,160),rays=0},
 [5]={cover=.4,density=.55,color=rgb(255,224,214),rays=.13},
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

-- The day's light now: the two presets around this phase, blended, or the
-- preset the lamp holds. Also which preset is "current" for the sky.
function V:dayValues(now)
 local fun=self.fun
 local lock=fun.lightState.lock
 if lock then return fun.lightValues(fun.LIGHTS[lock]),fun.LIGHTS[lock].name,lock end
 local start=workspace:GetAttribute('MA_DayStart');local length=workspace:GetAttribute('MA_DayLength')
 local phase=(type(start)=='number' and type(length)=='number') and Weather.phase(now,start,length) or Weather.START_PHASE
 local a,b,t,clock=Weather.dayAt(phase)
 local va=fun.lightValues(fun.LIGHTS[a],clock)
 local current=t<.5 and a or b
 if t<=0 then return va,fun.LIGHTS[a].name,current end
 return fun.blendLight(va,fun.lightValues(fun.LIGHTS[b],clock),t),fun.LIGHTS[current].name,current
end

function V:overlay(v,look,L)
 local k=math.clamp(lum(v.airColor)/NIGHT_AIR,.22,1)
 v.airColor=v.airColor:Lerp(scale(look.air,k),L)
 v.airDecay=v.airDecay:Lerp(scale(look.decay,k),L)
 -- At night the sky gives the fog no light, so it thins to keep the lamps.
 if look.clear then
  v.density+=(v.density*.6-v.density)*L
 else
  v.density+=(math.max(v.density,look.density*(.5+.5*k))-v.density)*L
  v.offset+=(math.max(v.offset,look.offset*(.45+.55*k))-v.offset)*L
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
 local cast=look.dome:Lerp(rgb(200,224,255),.5)
 v.density+=(math.min(v.density,.42)-v.density)*k
 v.offset+=(.08-v.offset)*k
 v.haze+=(1.2-v.haze)*k
 v.airColor=v.airColor:Lerp(rgb(196,214,236),k)
 v.airDecay=v.airDecay:Lerp(rgb(120,150,190),k)
 v.glare+=(.25-v.glare)*k
 v.exposure+=.12*k
 v.saturation+=.12*k
 v.contrast+=.04*k
 v.tint=v.tint:Lerp(Color3.new(1,1,1):Lerp(cast,.45),k)
 v.bottomTint=v.bottomTint:Lerp(rgb(30,50,90),k)
 v.ambient=v.ambient:Lerp(scale(mul(v.ambient,cast),1.18),k)
 v.outdoor=v.outdoor:Lerp(scale(mul(v.outdoor,cast),1.18),k)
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
 local wantMuffle=(inside and spec and L>0) and 1 or 0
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
  local v,name,current=self:dayValues(now)
  -- Inside the shelter (owner, Nov 24: "it should look different
  -- atmospherically"): the storm's fog is held off at the shell, the air
  -- is cool and clean with the shield's pale cast, a touch brighter.
  local Leff=L*(1-.7*m)
  if look then self:overlay(v,look,Leff);self:shelter(v,look,L*m) end
  if self.flash>.01 then
   local f=self.flash*L
   v.exposure+=.45*f;v.glare+=f;v.outdoor=v.outdoor:Lerp(rgb(200,206,255),.35*f)
  end
  self.fun.writeLight(v)
  self:stepSky(current,kind,L,look,dt)
  if os.clock()>=self.labelAt then
   self.labelAt=os.clock()+.5
   local label,color=self.fun.lightLabel()
   if label=='Day cycle' then label='Day cycle · '..name end
   self.fun.updateSwitches(label,color)
  end
 end
 self:stepAurora(now,kind,L)
 self:stepParticles(now,kind,L,look,m)
 self:stepSound(kind,L,m)
 self:stepDome(now,kind,L,look,home)
 self:stepRocks(now,kind,L,home)
 self:stepHud(now,kind,L,look,inside)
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
 -- Stronger the darker the sky: a pale wash by day, full curtains at night.
 local dark=1-math.clamp(lum(Lighting.OutdoorAmbient)/.6,0,1)
 local alpha=want*(.45+.5*dark)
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
 self.daySky.MoonTextureId=V.MOON;self.daySky.MoonAngularSize=V.MOON_SIZE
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
function V:setSky(name)
 if self.currentSky==name or not self.skies[name] then return end
 local old=self.skies[self.currentSky]
 if old then old.Parent=self.skyShelf end
 self.skies[name].Parent=Lighting
 self.currentSky=name
end
function V:stepSky(current,kind,L,look,dt)
 local want='day'
 if current==4 then want='night' elseif current==2 or current==5 then want='sunset' end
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
 local CIRCLE='rbxasset://textures/ui/VR/circleWhite.png'
 local SMOKE='rbxasset://textures/particles/smoke_main.dds'
 local SPARK='rbxasset://textures/particles/sparkles_main.dds'
 self.wind=holder('WeatherWind',f);self.wind.Size=Vector3.new(130,24,50)
 self.above=holder('WeatherAbove',f);self.above.Size=Vector3.new(120,2,120)
 self.around=holder('WeatherAround',f);self.around.Size=Vector3.new(90,36,90)
 self.ground=holder('WeatherGround',f);self.ground.Size=Vector3.new(100,2,100)
 self.layers={
  -- Rock storm: thin grit streaks along the wind, slow veils of dust.
  grit=emitter(self.wind,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(70,96),Lifetime=NumberRange.new(1.2,1.9),
   Size=ns({0,.3},{1,.22}),Squash=ns({0,3},{1,3}),Orientation=Enum.ParticleOrientation.VelocityParallel,
   Transparency=ns({0,1},{.12,.45},{.8,.6},{1,1}),Color=ColorSequence.new(rgb(206,170,134),rgb(150,112,82)),SpreadAngle=Vector2.new(4,7),
   Acceleration=Vector3.new(0,-6,0)}),
  veil=emitter(self.wind,{Texture=SMOKE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(38,52),Lifetime=NumberRange.new(2.6,3.6),
   Size=ns({0,16},{1,30}),Transparency=ns({0,1},{.25,.7},{.75,.8},{1,1}),Color=ColorSequence.new(rgb(172,132,98)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-12,12),SpreadAngle=Vector2.new(6,4)}),
  pebble=emitter(self.wind,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(48,64),Lifetime=NumberRange.new(1.4,2),
   Size=ns({0,.32},{1,.26}),Transparency=ns({0,1},{.1,.1},{.9,.2},{1,1}),Color=ColorSequence.new(rgb(84,66,54)),
   Acceleration=Vector3.new(0,-30,0),SpreadAngle=Vector2.new(8,10)}),
  -- Ion front: ionised specks rising slowly, flickering.
  ions=emitter(self.around,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(.6,2.4),Lifetime=NumberRange.new(3,5),
   Size=ns({0,.07},{.5,.1},{1,0}),Transparency=ns({0,1},{.2,.2},{.3,.7},{.45,.15},{.6,.75},{.8,.25},{1,1}),
   Color=ColorSequence.new(rgb(196,214,255),rgb(168,150,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(25,25)}),
  -- Ashfall: flakes drifting down, a few embers.
  ash=emitter(self.above,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(2.5,4.5),Lifetime=NumberRange.new(8,11),
   Size=ns({0,.3},{1,.22}),Transparency=ns({0,1},{.1,.15},{.85,.25},{1,1}),Color=ColorSequence.new(rgb(206,200,194),rgb(120,114,110)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-60,60),SpreadAngle=Vector2.new(20,20)}),
  ember=emitter(self.above,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(2,3.5),Lifetime=NumberRange.new(7,10),
   Size=ns({0,.09},{1,.03}),Transparency=ns({0,1},{.1,.2},{.6,.4},{1,1}),Color=ColorSequence.new(rgb(255,150,84),rgb(255,96,60)),
   LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(20,20)}),
  -- Rime haze: ice glinting in the air, mist along the ground.
  glint=emitter(self.around,{Texture=SPARK,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(.3,1.2),Lifetime=NumberRange.new(4,6),
   Size=ns({0,.12},{.5,.2},{1,0}),Transparency=ns({0,1},{.2,.3},{.35,.85},{.5,.2},{.7,.8},{1,1}),Color=ColorSequence.new(rgb(232,244,255)),
   LightEmission=.8,LightInfluence=.2,Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-30,30),SpreadAngle=Vector2.new(40,40)}),
  mist=emitter(self.ground,{Texture=SMOKE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(1,2.5),Lifetime=NumberRange.new(7,10),
   Size=ns({0,12},{1,22}),Transparency=ns({0,1},{.3,.86},{.7,.88},{1,1}),Color=ColorSequence.new(rgb(226,236,248)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-6,6),SpreadAngle=Vector2.new(30,5)}),
 }
 self.RATES={dust={grit=480,veil=12,pebble=22},ion={ions=70},ash={ash=180,ember=8},rime={glint=70,mist=6},aurora={glint=12}}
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
 self.around.CFrame=CFrame.new(at+Vector3.new(0,10,0))
 local foot=at.Y-2.5
 self.ground.CFrame=CFrame.lookAt(Vector3.new(at.X,foot,at.Z)-dir*20,Vector3.new(at.X,foot,at.Z)-dir*20+dir)
 self.layers.ash.Acceleration=dir*1.2;self.layers.glint.Acceleration=dir*.4
 local rates=kind and self.RATES[kind] or {}
 local WIND={grit=true,veil=true,pebble=true}
 local shelterMist=(self.state and m>0) and 2.5*m or 0
 for name,e in pairs(self.layers) do
  local target=(rates[name] or 0)*L*(WIND[name] and (1-m) or (1-.85*m))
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
 local want=(kind and L) or 0
 if want<=0 then
  if self.dome then self.dome:Destroy();self.dome=nil end
  if self.ring then self.ring:Destroy();self.ring=nil end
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
  self.dome=dome;self.ring=ring
 end
 local color=look and look.dome or rgb(200,220,255)
 self.dome.Color=self.dome.Color:Lerp(color,.1)
 self.dome.Transparency=1-want*.75
 local pulse=.72+.1*math.sin(now*2.2)
 for _,seg in ipairs(self.ring:GetChildren()) do seg.Color=self.dome.Color;seg.Transparency=1-want*pulse*.6 end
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
 local e=emitter(burst,{Texture='rbxasset://textures/ui/VR/circleWhite.png',Shape=Enum.ParticleEmitterShape.Sphere,Speed=NumberRange.new(8,22),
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

-- One quiet line at the top: what front it is, and while it can hurt you,
-- how long until it does or that you are exposed.
function V:buildHud()
 local gui=Instance.new('ScreenGui');gui.Name='WeatherHUD';gui.ResetOnSpawn=false;gui.DisplayOrder=4
 local frame=Instance.new('Frame');frame.Name='Front';frame.AnchorPoint=Vector2.new(.5,0);frame.Position=UDim2.new(.5,0,0,10)
 frame.Size=UDim2.fromOffset(240,40);frame.BackgroundColor3=rgb(14,16,24);frame.BackgroundTransparency=1;frame.Parent=gui
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,8);corner.Parent=frame
 local stroke=Instance.new('UIStroke');stroke.Thickness=1;stroke.Transparency=1;stroke.Color=rgb(255,255,255);stroke.Parent=frame
 local function text(name,y,size,font)
  local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.Size=UDim2.new(1,-16,0,size+4);t.Position=UDim2.fromOffset(8,y)
  t.Font=font;t.TextSize=size;t.TextColor3=rgb(236,236,240);t.TextTransparency=1;t.Text='';t.Parent=frame
  return t
 end
 self.hud={gui=gui,frame=frame,stroke=stroke,title=text('Title',4,14,Enum.Font.GothamMedium),note=text('Note',21,12,Enum.Font.Gotham)}
 local pg=self.player:FindFirstChildOfClass('PlayerGui') or self.player:WaitForChild('PlayerGui',10)
 if pg then gui.Parent=pg end
end
function V:stepHud(now,kind,L,look,inside)
 local h=self.hud
 if not h or not h.gui.Parent then return end
 local s=self.state
 local alpha=math.clamp(L*1.6,0,1)
 local spec=kind and Weather.KINDS[kind]
 local note=''
 local warn=false
 local safe=false
 if spec and s then
  if spec.harm and now<s.ending then
   local left=math.ceil(s.start+Weather.RAMP-now)
   if left>0 then note=inside and string.format('Building · %ds',left) or string.format('Head back to base · %ds',left)
   elseif not inside then note=spec.harm=='strike' and 'Exposed · keep moving or head back' or 'Exposed · head back to base';warn=true
   else note='Inside the shelter';safe=true end
  elseif now>=s.ending then note='Clearing'
  end
 end
 local flash=self.hudFlash
 if flash and os.clock()-flash.at<2.2 then note=flash.text;warn=false;safe=flash.text:sub(1,6)=='INSIDE' end
 local title=spec and string.upper(spec.name) or ''
 if h.title.Text~=title and title~='' then h.title.Text=title end
 h.note.Text=note
 local color=look and look.hud or rgb(236,236,240)
 h.title.TextColor3=color
 h.note.TextColor3=warn and rgb(255,150,128):Lerp(rgb(255,206,190),.5+.5*math.sin(now*5)) or safe and rgb(170,236,200) or rgb(214,216,224)
 h.frame.Size=UDim2.fromOffset(240,note~='' and 40 or 24)
 h.title.TextTransparency=1-alpha;h.note.TextTransparency=1-alpha
 h.frame.BackgroundTransparency=1-alpha*.55;h.stroke.Transparency=1-alpha*.12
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
 local sparks=emitter(flash,{Texture='rbxasset://textures/ui/VR/circleWhite.png',Shape=Enum.ParticleEmitterShape.Sphere,
  Speed=NumberRange.new(10,26),Lifetime=NumberRange.new(.3,.7),Drag=5,Acceleration=Vector3.new(0,-40,0),
  Size=ns({0,.12},{1,0}),Color=ColorSequence.new(rgb(232,240,255),rgb(160,180,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(180,180)})
 sparks:Emit(22)
 Debris:AddItem(flash,1.2)
 self.flash=math.max(self.flash,1)
 -- A glassy scorch that fades.
 local scorch=holder('StrikeScorch',folder);scorch.Shape=Enum.PartType.Cylinder;scorch.Material=Enum.Material.Glass
 scorch.Color=rgb(42,44,56);scorch.Transparency=.25;scorch.Size=Vector3.new(.05,5.5,5.5)
 scorch.CFrame=CFrame.new(position+Vector3.new(0,.08,0))*CFrame.Angles(0,0,math.pi/2)
 TweenService:Create(scorch,TweenInfo.new(8,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Transparency=1}):Play()
 Debris:AddItem(scorch,8.2)
 if self.audio then self.audio:play('wx_strike',position);self.audio:play('wx_thunder_near',nil,{level=1}) end
end

return V
