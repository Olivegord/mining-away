-- The day-night cycle and the weather, drawn on this client from the
-- server's clock and fronts (Weather.lua). Owner, Nov 24: sci-fi extreme
-- conditions, "cool and understated and not cartoony", built on the
-- existing lighting presets, working by day and by night.
--
-- Every frame the day's two presets are blended (FunFX.lightValues), the
-- front's look is laid over them by its strength, and FunFX.writeLight
-- writes the result (the pit's shade goes on top there). The lamp by the dig
-- field can hold one preset; the weather still shows over it.
local Weather=require('./Weather')
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local TweenService=game:GetService('TweenService')
local Debris=game:GetService('Debris')
local V={};V.__index=V

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local function mul(a,b) return Color3.new(a.R*b.R,a.G*b.G,a.B*b.B) end
local function scale(c,k) return Color3.new(math.min(1,c.R*k),math.min(1,c.G*k),math.min(1,c.B*k)) end
local function lum(c) return .3*c.R+.59*c.G+.11*c.B end

-- Each front at full strength, laid over the day's light. air/decay are
-- daylight colors, darkened with the sky at night.
V.LOOKS={
 -- A rust-ochre wall of grit: the horizon goes, the sun is a smudge.
 dust={air=rgb(178,136,102),decay=rgb(118,84,60),density=.54,haze=2.6,glare=0,sun=.55,fill=.84,tint=rgb(255,226,198),
  exposure=-.08,saturation=-.18,contrast=.06,sunTint=rgb(255,212,170),hud=rgb(236,190,146)},
 -- A charged steel-violet overcast with sheet lightning in it.
 ion={air=rgb(122,122,158),decay=rgb(60,60,98),density=.4,haze=1.9,glare=0,sun=.6,fill=.8,tint=rgb(212,214,255),
  exposure=-.06,saturation=-.24,contrast=.08,sunTint=rgb(198,206,255),hud=rgb(180,194,255)},
 -- Warm grey fallout drifting down, a few embers in it.
 ash={air=rgb(150,142,136),decay=rgb(90,84,82),density=.4,haze=1.8,glare=0,sun=.72,fill=.9,tint=rgb(240,232,226),
  exposure=-.04,saturation=-.22,contrast=.02,sunTint=rgb(240,214,190),hud=rgb(216,206,198)},
 -- A cold white haze with ice glinting in it and mist on the ground.
 rime={air=rgb(202,218,236),decay=rgb(118,146,182),density=.44,haze=2.1,glare=.1,sun=.86,fill=.95,tint=rgb(220,232,255),
  exposure=0,saturation=-.16,contrast=.04,sunTint=rgb(214,230,255),hud=rgb(204,228,255)},
}
local NIGHT_AIR=.8 -- the day sky's air brightness; darker skies darken the front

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
local function ns(...) local t={} for i,v in ipairs({...}) do t[i]=NumberSequenceKeypoint.new(v[1],v[2]) end return NumberSequence.new(t) end

function V.new(ctx)
 local self=setmetatable({ctx=ctx,fun=ctx.fun,audio=ctx.audio,player=ctx.player or Players.LocalPlayer,state=nil,flash=0,
  nextFlashAt=0,writeAt=0,labelAt=0,lastKind=nil},V)
 local folder=Instance.new('Folder');folder.Name='Weather';folder.Parent=ctx.parent or workspace
 self.folder=folder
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
 end
 read()
 workspace:GetAttributeChangedSignal('MA_Weather'):Connect(read)
 local net=game:GetService('ReplicatedStorage'):FindFirstChild('MiningAway')
 task.spawn(function()
  local event=net and net:WaitForChild('WeatherStrike',30)
  if event then event.OnClientEvent:Connect(function(position,at) self:strike(position,at) end) end
 end)
 -- The lamp's first setting is now the day cycle.
 self.fun.lightState.cycleRunning=true
 self.fun.followDay()
 RunService.RenderStepped:Connect(function(dt) self:step(math.min(dt,.1)) end)
 return self
end

function V:now() return workspace:GetServerTimeNow() end
function V:home()
 local s=self.state
 if s and s.hx then return Vector3.new(s.hx,0,s.hz) end
 local world=workspace:FindFirstChild('MiningAway')
 local h=world and world:GetAttribute('DepotHome')
 return typeof(h)=='Vector3' and h or Vector3.zero
end
function V:root()
 local c=self.player.Character
 return c and c:FindFirstChild('HumanoidRootPart')
end

-- The day's light now: the two presets around this phase, blended, or the
-- preset the lamp holds.
function V:dayValues(now)
 local fun=self.fun
 local lock=fun.lightState.lock
 if lock then return fun.lightValues(fun.LIGHTS[lock]),fun.LIGHTS[lock].name end
 local start=workspace:GetAttribute('MA_DayStart');local length=workspace:GetAttribute('MA_DayLength')
 local phase=(type(start)=='number' and type(length)=='number') and Weather.phase(now,start,length) or Weather.START_PHASE
 local a,b,t,clock=Weather.dayAt(phase)
 local va=fun.lightValues(fun.LIGHTS[a],clock)
 if t<=0 then return va,fun.LIGHTS[a].name end
 return fun.blendLight(va,fun.lightValues(fun.LIGHTS[b],clock),t),fun.LIGHTS[t<.5 and a or b].name
end

function V:overlay(v,look,L)
 local k=math.clamp(lum(v.airColor)/NIGHT_AIR,.22,1)
 v.airColor=v.airColor:Lerp(scale(look.air,k),L)
 v.airDecay=v.airDecay:Lerp(scale(look.decay,k),L)
 v.density+=(math.max(v.density,look.density)-v.density)*L
 v.haze+=(look.haze-v.haze)*L
 v.glare+=(look.glare-v.glare)*L
 v.brightness*=1+(look.sun-1)*L
 v.ambient=v.ambient:Lerp(scale(mul(v.ambient,look.tint),look.fill),L)
 v.outdoor=v.outdoor:Lerp(scale(mul(v.outdoor,look.tint),look.fill),L)
 v.exposure+=look.exposure*L
 v.saturation+=look.saturation*L
 v.contrast+=look.contrast*L
 v.sunTint=v.sunTint:Lerp(look.sunTint,L)
end

function V:step(dt)
 local now=self:now()
 local s=self.state
 local L=Weather.level(s,now)
 local kind=s and L>0 and s.kind or nil
 local look=kind and V.LOOKS[kind]
 -- Sheet lightning inside an ion front: two quick flickers, thunder later.
 if kind=='ion' and L>.5 and now>=self.nextFlashAt then
  self.nextFlashAt=now+math.random()*7+4
  self.flash=.7+math.random()*.3
  task.delay(.09+math.random()*.06,function() self.flash=math.max(self.flash,.55) end)
  task.delay(1.2+math.random()*2.2,function() if self.audio then self.audio:play('wx_thunder',nil,{level=.6+.4*L}) end end)
 end
 self.flash*=math.exp(-dt*16)
 if os.clock()>=self.writeAt or self.flash>.02 then
  self.writeAt=os.clock()+1/20
  local v,name=self:dayValues(now)
  if look then self:overlay(v,look,L) end
  if self.flash>.01 then
   local f=self.flash*L
   v.exposure+=.45*f;v.glare+=f;v.outdoor=v.outdoor:Lerp(rgb(200,206,255),.35*f)
  end
  self.fun.writeLight(v)
  if os.clock()>=self.labelAt then
   self.labelAt=os.clock()+.5
   local label,color=self.fun.lightLabel()
   if label=='Day cycle' then label='Day cycle · '..name end
   self.fun.updateSwitches(label,color)
  end
 end
 self:stepParticles(now,kind,L,look)
 self:stepSound(kind,L)
 self:stepBeacon(now,kind,L)
 self:stepHud(now,kind,L,look)
end

-- Particles ride with the camera: one holder per layer.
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
   Size=ns({0,.09},{1,.07}),Squash=ns({0,2.6},{1,2.6}),Orientation=Enum.ParticleOrientation.VelocityParallel,
   Transparency=ns({0,1},{.12,.35},{.8,.5},{1,1}),Color=ColorSequence.new(rgb(206,170,134),rgb(150,112,82)),SpreadAngle=Vector2.new(4,7),
   Acceleration=Vector3.new(0,-6,0)}),
  veil=emitter(self.wind,{Texture=SMOKE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(38,52),Lifetime=NumberRange.new(2.6,3.6),
   Size=ns({0,16},{1,30}),Transparency=ns({0,1},{.25,.8},{.75,.86},{1,1}),Color=ColorSequence.new(rgb(172,132,98)),
   Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-12,12),SpreadAngle=Vector2.new(6,4)}),
  pebble=emitter(self.wind,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Front,Speed=NumberRange.new(48,64),Lifetime=NumberRange.new(1.4,2),
   Size=ns({0,.16},{1,.12}),Transparency=ns({0,1},{.1,.1},{.9,.2},{1,1}),Color=ColorSequence.new(rgb(84,66,54)),
   Acceleration=Vector3.new(0,-30,0),SpreadAngle=Vector2.new(8,10)}),
  -- Ion front: ionised specks rising slowly, flickering.
  ions=emitter(self.around,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Top,Speed=NumberRange.new(.6,2.4),Lifetime=NumberRange.new(3,5),
   Size=ns({0,.07},{.5,.1},{1,0}),Transparency=ns({0,1},{.2,.2},{.3,.7},{.45,.15},{.6,.75},{.8,.25},{1,1}),
   Color=ColorSequence.new(rgb(196,214,255),rgb(168,150,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(25,25)}),
  -- Ashfall: flakes drifting down, a few embers.
  ash=emitter(self.above,{Texture=CIRCLE,EmissionDirection=Enum.NormalId.Bottom,Speed=NumberRange.new(2.5,4.5),Lifetime=NumberRange.new(8,11),
   Size=ns({0,.22},{1,.16}),Transparency=ns({0,1},{.1,.15},{.85,.25},{1,1}),Color=ColorSequence.new(rgb(206,200,194),rgb(120,114,110)),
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
 self.RATES={dust={grit=420,veil=10,pebble=18},ion={ions=70},ash={ash=140,ember=8},rime={glint=70,mist=6}}
end

function V:stepParticles(now,kind,L,look)
 local camera=workspace.CurrentCamera
 if not camera then return end
 -- Everything is placed around the player, not the camera: the play camera
 -- sits high overhead, and weather up there is never seen (Play, Nov 24).
 local root=self:root()
 local at=root and root.Position or camera.Focus.Position
 local wind=self.state and self.state.wind or 0
 local dir=Vector3.new(math.cos(wind),0,math.sin(wind))
 -- The wind layer sits upwind and blows across the player.
 local up=at+Vector3.new(0,8,0)-dir*48
 self.wind.CFrame=CFrame.lookAt(up,up+dir)
 self.above.CFrame=CFrame.new(at+Vector3.new(0,30,0))
 self.around.CFrame=CFrame.new(at+Vector3.new(0,10,0))
 local foot=at.Y-2.5
 self.ground.CFrame=CFrame.lookAt(Vector3.new(at.X,foot,at.Z)-dir*20,Vector3.new(at.X,foot,at.Z)-dir*20+dir)
 -- Ash and glints drift with the wind; the night tints the dust darker.
 self.layers.ash.Acceleration=dir*1.2;self.layers.glint.Acceleration=dir*.4
 local rates=kind and self.RATES[kind] or {}
 for name,e in pairs(self.layers) do
  local target=(rates[name] or 0)*L
  if math.abs(e.Rate-target)>.5 or (target==0 and e.Rate~=0) then e.Rate=target end
 end
 if kind=='dust' and look then
  local k=math.clamp(lum(game:GetService('Lighting').OutdoorAmbient)/.7,.3,1)
  if math.abs((self.dustTone or -1)-k)>.04 then
   self.dustTone=k
   self.layers.grit.Color=ColorSequence.new(scale(rgb(206,170,134),k),scale(rgb(150,112,82),k))
   self.layers.veil.Color=ColorSequence.new(scale(rgb(172,132,98),k))
  end
 end
end

function V:stepSound(kind,L)
 local audio=self.audio
 if not audio then return end
 local camera=workspace.CurrentCamera
 local at=camera and camera.CFrame.Position
 if not at then return end
 if kind=='dust' then audio:setLoop('weather','wx_wind',at,L,.9+.15*L)
 elseif kind=='ion' then audio:setLoop('weather','wx_ion',at,L*.8,.85)
 elseif kind=='ash' or kind=='rime' then audio:setLoop('weather','wx_wind',at,L*.35,kind=='rime' and 1.1 or .8) end
end

-- During a harmful front the base sends up a faint pale column, so home can
-- be found when the horizon is gone.
function V:stepBeacon(now,kind,L)
 local spec=kind and Weather.KINDS[kind]
 local want=spec and spec.harm and L or 0
 if want<=0 and not self.beacon then return end
 if not self.beacon then
  local home=self:home()
  local part=holder('WeatherBeacon',self.folder)
  part.Shape=Enum.PartType.Cylinder;part.Material=Enum.Material.Neon;part.Color=rgb(196,222,255)
  part.Size=Vector3.new(320,1.4,1.4);part.CFrame=CFrame.new(home+Vector3.new(0,160,0))*CFrame.Angles(0,0,math.pi/2)
  local light=Instance.new('PointLight');light.Range=40;light.Brightness=0;light.Color=part.Color;light.Shadows=false;light.Parent=part
  self.beacon={part=part,light=light}
 end
 local b=self.beacon
 local pulse=.5+.5*math.sin(now*1.6)
 b.part.Transparency=1-want*(.22+.08*pulse)
 b.light.Brightness=want*1.2
 if want<=0 then b.part:Destroy();self.beacon=nil end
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
function V:stepHud(now,kind,L,look)
 local h=self.hud
 if not h or not h.gui.Parent then return end
 local s=self.state
 local alpha=math.clamp(L*1.6,0,1)
 local spec=kind and Weather.KINDS[kind]
 local note=''
 local warn=false
 if spec and s then
  if spec.harm and now<s.ending then
   local root=self:root()
   local exposed=root and Weather.exposure(Weather.flatDistance(root.Position,self:home()))>0
   local left=math.ceil(s.start+Weather.RAMP-now)
   if left>0 then note=exposed and string.format('Head back to base · %ds',left) or string.format('Building · %ds',left)
   elseif exposed then note=spec.harm=='strike' and 'Exposed · keep moving or head back' or 'Exposed · head back to base';warn=true
   else note='Sheltered by the base' end
  elseif now>=s.ending then note='Clearing'
  end
 end
 local title=spec and string.upper(spec.name) or ''
 if h.title.Text~=title and title~='' then h.title.Text=title end
 h.note.Text=note
 local color=look and look.hud or rgb(236,236,240)
 h.title.TextColor3=color
 h.note.TextColor3=warn and rgb(255,150,128):Lerp(rgb(255,206,190),.5+.5*math.sin(now*5)) or rgb(214,216,224)
 h.frame.Size=UDim2.fromOffset(240,note~='' and 40 or 24)
 h.title.TextTransparency=1-alpha;h.note.TextTransparency=1-alpha
 h.frame.BackgroundTransparency=1-alpha*.55;h.stroke.Transparency=1-alpha*.12
end

-- An ion discharge: a mark forms on the ground, then it lands.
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
 local white=rgb(232,240,255)
 -- A slightly broken line from the cloud base down.
 local top=position+Vector3.new(0,180,0)
 local points={top}
 for i=1,6 do
  local u=i/7
  points[#points+1]=top:Lerp(position,u)+Vector3.new((math.random()-.5)*6,0,(math.random()-.5)*6)
 end
 points[#points+1]=position
 for i=1,#points-1 do
  local a,b=points[i],points[i+1]
  local seg=holder('Bolt',folder);seg.Material=Enum.Material.Neon;seg.Color=white
  seg.Size=Vector3.new(.45,.45,(a-b).Magnitude+.3);seg.CFrame=CFrame.lookAt((a+b)/2,b);seg.Transparency=0
  TweenService:Create(seg,TweenInfo.new(.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Transparency=1,Size=Vector3.new(.08,.08,seg.Size.Z)}):Play()
  Debris:AddItem(seg,.45)
 end
 local flash=holder('StrikeFlash',folder);flash.Position=position+Vector3.new(0,3,0)
 local light=Instance.new('PointLight');light.Range=46;light.Brightness=7;light.Color=rgb(190,212,255);light.Shadows=true;light.Parent=flash
 TweenService:Create(light,TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
 local sparks=emitter(flash,{Texture='rbxasset://textures/ui/VR/circleWhite.png',Shape=Enum.ParticleEmitterShape.Sphere,
  Speed=NumberRange.new(10,26),Lifetime=NumberRange.new(.3,.7),Drag=5,Acceleration=Vector3.new(0,-40,0),
  Size=ns({0,.12},{1,0}),Color=ColorSequence.new(white,rgb(160,180,255)),LightEmission=1,LightInfluence=0,SpreadAngle=Vector2.new(180,180)})
 sparks:Emit(22)
 Debris:AddItem(flash,1.2)
 -- A glassy scorch that fades.
 local scorch=holder('StrikeScorch',folder);scorch.Shape=Enum.PartType.Cylinder;scorch.Material=Enum.Material.Glass
 scorch.Color=rgb(42,44,56);scorch.Transparency=.25;scorch.Size=Vector3.new(.05,5.5,5.5)
 scorch.CFrame=CFrame.new(position+Vector3.new(0,.08,0))*CFrame.Angles(0,0,math.pi/2)
 TweenService:Create(scorch,TweenInfo.new(8,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Transparency=1}):Play()
 Debris:AddItem(scorch,8.2)
 if self.audio then self.audio:play('wx_strike',position);self.audio:play('wx_thunder',nil,{level=.9}) end
end

return V
