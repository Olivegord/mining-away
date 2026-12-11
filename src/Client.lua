-- Presentation and bounded intent only. Gameplay never reads these local viewmodels.
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local Http=game:GetService('HttpService')
local TweenService=game:GetService('TweenService')
WindVortexV1.mount(script)
local player=Players.LocalPlayer
-- The loading and title screen goes up before anything waits (BootScreen).
Interface.Boot.begin()
local world=workspace:WaitForChild('MiningAway')
Interface.Boot.mark('world')
local command=RS:WaitForChild('MiningAway'):WaitForChild('Command')
local localFX=Instance.new('Folder');localFX.Name='MiningAwayPresentation';localFX.Parent=workspace
local soundscape=Soundscape.new(localFX)
Interface.Boot.attachAudio(soundscape)
-- Full-game hit-stop (owner, Nov 22: opening a sealed gem must use a client
-- side full game pause, not only a held rock). For a few frames everything
-- this client draws stops: the world presentation (drones, beams, rocks,
-- pickups), the Dig Cube's effects and loose rubble, every particle, your
-- character (anchored, animations held) and the camera. Then it all resumes
-- with its velocities. Purely local; the server keeps running.
local hitStop=(function()
local hitStop={untilAt=0,active=false}
local function frozen() return hitStop.active end
local function releaseHitStop()
 if not hitStop.active then return end
 hitStop.active=false
 for emitter,scale in pairs(hitStop.emitters) do if emitter.Parent then emitter.TimeScale=scale end end
 for part,v in pairs(hitStop.parts) do
  if part.Parent then part.Anchored=false;part.AssemblyLinearVelocity=v[1];part.AssemblyAngularVelocity=v[2] end
 end
 for track,speed in pairs(hitStop.tracks) do pcall(function() track:AdjustSpeed(speed) end) end
 local camera=workspace.CurrentCamera
 if camera and hitStop.cameraType then camera.CameraType=hitStop.cameraType end
 if camera and hitStop.fov then camera.FieldOfView=hitStop.fov end
 if hitStop.grade then hitStop.grade:Destroy() end
 hitStop.emitters,hitStop.parts,hitStop.tracks,hitStop.cameraType,hitStop.fov,hitStop.grade,hitStop.onFrame,hitStop.shake,hitStop.punch=nil,nil,nil,nil,nil,nil,nil,nil,nil
end
-- A freeze must read as tension, not lag (owner, Nov 22; research in
-- docs/VFX_INSTRUCTIONS.md): the hit itself keeps shaking, big at first and
-- shrinking (opts.onFrame(u), u 0..1 through the freeze), the camera punches
-- in a few degrees and trembles with the same decay, and the world drops a
-- little color and gains contrast in the hit's tint while the hit stays lit.
-- Sound is played by the caller on the first frame. No full-screen flash.
local function freezeGame(duration,opts)
 if hitStop.active then hitStop.untilAt=math.max(hitStop.untilAt,os.clock()+duration);return end
 opts=opts or {}
 hitStop.active=true;hitStop.startAt=os.clock();hitStop.duration=duration;hitStop.untilAt=os.clock()+duration
 hitStop.onFrame=opts.onFrame;hitStop.shake=opts.shake;hitStop.punch=opts.punch
 if opts.tint then
  local grade=Instance.new('ColorCorrectionEffect');grade.Name='HitStopGrade'
  grade.Saturation=-.3;grade.Contrast=.18;grade.Brightness=-.03;grade.TintColor=Color3.new(1,1,1):Lerp(opts.tint,.12)
  grade.Parent=game:GetService('Lighting');hitStop.grade=grade
 end
 hitStop.emitters,hitStop.parts,hitStop.tracks={},{},{}
 -- A short break pause (opts.light) does not scan the whole place (that
 -- would itself hitch), but it still stops the particles of the dig and the
 -- local effects (owner, Nov 23: a pause must freeze everything).
 local scan=opts.light and {workspace:FindFirstChild('DigCubeFX'),localFX} or {workspace}
 for _,root in ipairs(scan) do
  if root then
   for _,v in ipairs(root:GetDescendants()) do
    if v:IsA('ParticleEmitter') then hitStop.emitters[v]=v.TimeScale;v.TimeScale=0 end
   end
  end
 end
 local function hold(part)
  if part:IsA('BasePart') and not part.Anchored and not hitStop.parts[part] then
   hitStop.parts[part]={part.AssemblyLinearVelocity,part.AssemblyAngularVelocity};part.Anchored=true
  end
 end
 local digFX=workspace:FindFirstChild('DigCubeFX')
 for _,folder in ipairs({digFX,localFX}) do
  if folder then for _,v in ipairs(folder:GetDescendants()) do hold(v) end end
 end
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 if root then hold(root) end
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 local animator=humanoid and humanoid:FindFirstChildOfClass('Animator')
 if animator then
  for _,track in ipairs(animator:GetPlayingAnimationTracks()) do hitStop.tracks[track]=track.Speed;track:AdjustSpeed(0) end
 end
 local camera=workspace.CurrentCamera
 if camera then
  hitStop.cameraType=camera.CameraType;hitStop.cameraFrame=camera.CFrame;camera.CameraType=Enum.CameraType.Scriptable
  hitStop.fov=camera.FieldOfView
 end
 if hitStop.onFrame then pcall(hitStop.onFrame,0) end
end
RunService:BindToRenderStep('MiningAwayHitStop',Enum.RenderPriority.First.Value,function()
 if not hitStop.active then return end
 if os.clock()>=hitStop.untilAt then releaseHitStop();return end
 local u=math.clamp((os.clock()-hitStop.startAt)/hitStop.duration,0,1)
 if hitStop.onFrame then pcall(hitStop.onFrame,u) end
 local camera=workspace.CurrentCamera
 if camera and hitStop.cameraFrame then
  local still=CrystalImpactView.reducedMotion()
  local decay=still and 0 or 1-.6*u
  local t=os.clock()*55
  local amp=hitStop.shake or .09
  local shake=CFrame.new(math.noise(t,.3)*amp*decay,math.noise(.7,t)*amp*decay,0)*CFrame.Angles(0,0,math.noise(t,1.9)*amp*.066*decay)
  camera.CFrame=hitStop.cameraFrame*shake
  -- Full strength from the first frame; nothing fades in (owner, Nov 22).
  if hitStop.fov and not still then camera.FieldOfView=hitStop.fov-(hitStop.punch or 5) end
 end
end)
return {frozen=frozen,freeze=freezeGame}
end)()
local presentation=Presentation.new({parent=localFX,audio=soundscape})
Presentation.Fun.colorPop();Presentation.Fun.applyLight(Presentation.Fun.DEFAULT_LIGHT);Presentation.Fun.particles();Presentation.Fun.studs() -- start on Clear day (owner, Nov 26: readable; the old presets stay on the lamp) with studs on every block
-- The day-night cycle and the weather (owner, Nov 24) take the light over
-- from here; the lamp can still hold a preset.
do
 local ok,err=pcall(Presentation.Weather.new,{fun=Presentation.Fun,audio=soundscape,parent=localFX,player=player})
 if not ok then warn('[Weather] '..tostring(err)) end
 -- Cozy (Nov 26): sitting on a base bench locks the camera forward; a lens
 -- flare when you look at the sun.
 ok,err=pcall(Presentation.Bench.new,player,soundscape)
 if not ok then warn('[Bench] '..tostring(err)) end
 ok,err=pcall(Shops.RollerMount.client,player,{groundColor=function(x,z) -- (the Roller you ride, Dec 6; the hover bike is gone)
  local D=DigCubeView.DigCube
  if not D.BIOME_SEEDS or D.neverDug(x,z) or math.abs(x)>D.FIELD.EXTENT or math.abs(z)>D.FIELD.EXTENT then return nil end
  return select(3,D.biomeInfo(x,z))
 end})
 if not ok then warn('[Roller] '..tostring(err)) end
 -- Marble swings and a ball to kick (Dec 8; Shops.Playthings).
 ok,err=pcall(Shops.Playthings.client,player,{parent=localFX})
 pcall(Shops.Playthings.flopper,player,function(reason) command:FireServer('Flop',{why=reason}) end)
 if not ok then warn('[Playthings] '..tostring(err)) end
 -- The sky station (Dec 3): freefall and a parachute; space up top; your pad lights as it lifts you.
 if DigCubeView.DigCube.HUB_GROUND_R<=0 then
  ok,err=pcall(Shops.SkyStation.fall,DigCubeView.DigCube,player,soundscape)
  if not ok then warn('[SkyStation] '..tostring(err)) end
  ok,err=pcall(Shops.SkyStation.space,DigCubeView.DigCube,player,Presentation.Fun)
  if not ok then warn('[SkyStation] '..tostring(err)) end
  ok,err=pcall(Shops.SkyStation.padGlow,world:WaitForChild('Map',10) or world,player,soundscape,{flat=Shops.Flat,shops=Shops})
  if not ok then warn('[SkyStation] '..tostring(err)) end
  -- The lift itself: neon, jitter, motes, the camera's climb (every player's is drawn).
  ok,err=pcall(Shops.SkyStation.liftFx,DigCubeView.DigCube,player,{audio=soundscape,drones=function()
   local list={}
   local folder=world:FindFirstChild('Drones')
   for _,source in ipairs(folder and folder:GetChildren() or {}) do
    if source:GetAttribute('Owner')==player.UserId then
     local view=localFX:FindFirstChild('View_'..tostring(source:GetAttribute('DroneId')))
     if view then table.insert(list,view) end
    end
   end
   -- (your helper drones go up with you too: they are drones)
   local helpers=localFX:FindFirstChild('HelperDrones')
   for _,m in ipairs(helpers and helpers:GetChildren() or {}) do
    if m:IsA('Model') and m:GetAttribute('Owner')==player.UserId then
     local hull=m:FindFirstChild('Hull')
     if hull and hull:IsA('Model') then table.insert(list,hull) end
    end
   end
   return list
  end})
  if not ok then warn('[SkyStation] '..tostring(err)) end
 end
 -- Health is back (Dec 3, later): a bar while you are hurt; you wake on your plot.
 ok,err=pcall(Shops.SkyStation.vitals,player)
 if not ok then warn('[SkyStation] '..tostring(err)) end
 -- Dying (owner, Dec 8): no black; everyone sees the body come apart and fly.
 ok,err=pcall(Shops.SkyStation.deathFx,player,soundscape)
 if not ok then warn('[SkyStation] '..tostring(err)) end
 -- Each printer's hologram of the drone it prints (owner, Dec 4).
 ok,err=pcall(Shops.SkyStation.printerHolos,localFX)
 if not ok then warn('[SkyStation] '..tostring(err)) end
 ok,err=pcall(Presentation.Flare.new,player)
 if not ok then warn('[Flare] '..tostring(err)) end
end
-- The join tutorial's beam arrow and line of text (Server scene.tutorialTick).
do
 local ok,err=pcall(Presentation.Tutorial.new,{player=player,world=world,localFX=localFX,
  send=function(action,payload) command:FireServer(action,payload) end,
  -- (and the shell shop and the bay: its words showed between their cards)
  shopOpen=function() return (ShopView.shop~=nil and ShopView.shop:isOpen()) or (ShopView.areaShop~=nil and ShopView.areaShop:isOpen())
   or (ShopView.stockShop~=nil and ShopView.stockShop:isOpen()) or (ShopView.bay~=nil and ShopView.bay:isOpen()) or (ShopView.lab~=nil and ShopView.lab:isOpen()) or (ShopView.robux~=nil and ShopView.robux:isOpen()) end})
 if not ok then warn('[Tutorial] '..tostring(err)) end
end
-- The order log (Shops.Orders, Presentation.Orders): the Foreman's line and the day's three.
do
 local ok,err=pcall(Presentation.Orders.new,{player=player,send=function(action,payload) command:FireServer(action,payload) end})
 if not ok then warn('[Orders] '..tostring(err)) else ShopView.orders=err end
end
-- Dig role colors and kernels (shared DigCube styles, via the DigCubeView statics).
-- Kept on Presentation.Fun so drone closures never capture another top-level
-- local: the bundle is at Luau's 200-register limit for captured locals.
Presentation.Fun.rolePrimary=DigCubeView.primaryColor;Presentation.Fun.roleStyle=DigCubeView.style
do
 local playFocus=Presentation.Fun.focus()
 RunService.RenderStepped:Connect(function()
  local character=player.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  Presentation.Fun.stepFocus(playFocus,workspace.CurrentCamera,root and root.Position)
 end)
end
-- Ambient field motes stay off: a quiet world lets the breaks pop.
local rockDamage=RockDamage.new()
-- Startup is silent. The established cut and contact cues remain spatial.
soundscape.chargeFromRenderer=true
BeamVFX.onCue=function(kind,position,now)
 if kind=='launch' then presentation:kick(position,.028,now) end
end
-- (A gem's modifiers draw with the geodes' looks: OreModFX, through GemNodeView.)
PickupView.modFX=Presentation.GemNodes.ModFX
local pickupView=PickupView.new(world,localFX,soundscape,CrystalImpactView.reducedMotion)
presentation.work.oreFrame=function(id)
 local ore=id and pickupView.byId[id]
 return ore and ore.dockTarget
end
local impactFreeze=ImpactFreeze.new(player)
local drones,resources,resourceIndex,turrets,connections={},{},{},{},{}
local function requestCrystalHold(kind,record)
 impactFreeze:request(kind,record)
end
local function cameraBeat(kind,position,now,weight)
 if not CrystalImpactView.reducedMotion() then presentation:cameraBeat(kind,position,now,weight) end
end
local roleEffectView=RoleEffectView.new(soundscape,function(from,to,at,duration)
 if not CrystalImpactView.reducedMotion() then presentation:prismPressure(from,to,at,duration) end
end,function(position,strength)
 if not CrystalImpactView.reducedMotion() then
  presentation:crystalKick(position,strength,workspace:GetServerTimeNow(),false,true)
 end
end,function(from,to,level,now)
 if not CrystalImpactView.reducedMotion() then presentation:prismChargePressure(from,to,level,now) end
end,cameraBeat,function(at) return impactFreeze:holdsNomad(at) end)
-- Break combo: owned breaks within 1.6 s of each other stack a counter that
-- makes each following shake and sound a little bigger (no text). Rock breaks use only
-- the original break particles (no confetti layer).
do
local combo={count=0,at=-10}
local function comboBreak(now)
 combo.count=now-combo.at<=1.6 and combo.count+1 or 1;combo.at=now
 if combo.count<2 then return 1 end
 -- No on-screen combo text (owner, Nov 22); the climbing tink and the
 -- growing shake carry the streak.
 soundscape:play('crystal_release_tink',nil,{pitch=1+math.min(combo.count,12)*.06,level=.8})
 return 1+math.min(combo.count-1,10)*.07
end
-- Shared by every rock break (field rocks and the Dig Cube): combo and camera hit.
-- `big` (optional): the caller's own call on whether this is a big hit; by
-- default only a large rock is. The combo grows the shake, never its class,
-- so a streak of small breaks stays a streak of small shakes.
rockDamage.splitBeat=function(position,strength,now,prism,owned,mineral,big)
 local heavy=owned and (if big~=nil then big else strength>=1.6)
 if owned and not prism then strength*=comboBreak(now) end
 if prism then
  presentation:crystalKick(position,strength,now,true)
 else
  cameraBeat(heavy and 'HeavySplit' or 'Split',position,now,math.clamp(strength*.58,.60,1.35)*(owned and 1 or .62))
 end
end
rockDamage.feedback=CrystalImpactView.new(localFX,soundscape,rockDamage.splitBeat,cameraBeat,function(name)
 local folder=command.Parent:FindFirstChild('CrystalFractures')
 return folder and folder:FindFirstChild(name)
end)
end
local previousShake=CFrame.new();local shakeCamera=nil
-- Dev showcases (the effects preview grid, Celestial Rain) are off in the hub; set the
-- MiningAway attribute HubShowcases=true in Edit to bring them back for effect work.
-- The drone effects grid (west of the hub) shows in Studio unless HubShowcases=false.
local hubShowcases=world:GetAttribute('HubShowcases')==true
local celestialRain=hubShowcases and RunService:IsStudio() and CelestialRainPreview.new(world,localFX,player)
local orbitalBurns={};local roleAudio={};local impactCues=setmetatable({},{__mode='k'})
RunService:BindToRenderStep('MiningAwayCameraRestore',Enum.RenderPriority.Camera.Value-1,function()
 if shakeCamera and workspace.CurrentCamera==shakeCamera then shakeCamera.CFrame=shakeCamera.CFrame*previousShake:Inverse() end
 previousShake=CFrame.new();shakeCamera=nil
end)
RunService:BindToRenderStep('MiningAwayCameraFeedback',Enum.RenderPriority.Camera.Value+2,function()
 if hitStop.frozen() then return end
 local camera=workspace.CurrentCamera
 local now=workspace:GetServerTimeNow()
 for source,name in pairs(roleAudio) do
  if not source.Parent or now>(source:GetAttribute('AudioUntil') or 0) then soundscape:stopLoop(source);roleAudio[source]=nil
  else
   local progress=math.clamp((now-(source:GetAttribute('AudioAt') or now))/math.max(.1,(source:GetAttribute('AudioUntil') or now)-(source:GetAttribute('AudioAt') or now)),0,1)
   soundscape:setLoop(source,name,source.Position,.65+.35*progress,.75+.55*progress)
  end
 end
 for source,record in pairs(orbitalBurns) do
  if not source.Parent then soundscape:stopLoop(source);record.connection:Disconnect();orbitalBurns[source]=nil
  else
   local ended=source:GetAttribute('EndedAt')~=nil
   local active=not ended and now-(source:GetAttribute('ContactAt') or 0)<.3
   if active then
    local position=source:GetAttribute('Position')
    soundscape:setLoop(source,'orbital_hum',position,1,1)
    if position and not CrystalImpactView.reducedMotion() and now>=(record.nextKick or 0) then
     record.nextKick=now+.19;presentation:kick(position,.045,now)
    end
   else soundscape:stopLoop(source) end
   local visibility=ended and 'fading' or active and 'active' or 'stale'
   if record.visibility~=visibility then
    record.visibility=visibility
    for _,part in ipairs(record.effects) do
     if part:IsA('BasePart') then part.LocalTransparencyModifier=(ended or active) and 0 or 1
     elseif part:IsA('ParticleEmitter') then part.Enabled=active end
    end
   end
  end
 end
 local previewOffset=camera and celestialRain and celestialRain:step(now,camera)
 if camera and not camera:GetAttribute('FleetCamera') and not CrystalImpactView.reducedMotion() then
  previousShake=presentation:cameraOffset(now)*(previewOffset or CFrame.new());shakeCamera=camera;camera.CFrame=camera.CFrame*previousShake
 end
end)
local function roleImpact(source)
 if not source.Parent then return end
 if source:IsA('BasePart') then
  local at=source:GetAttribute('AudioAt');local now=workspace:GetServerTimeNow()
  local loop=source:GetAttribute('AudioLoop')
  if (loop=='orbital_charge' or loop=='swarm_charge') and AudioFeedback.fresh(at,now,2.6) then roleAudio[source]=loop end
  local cue=source:GetAttribute('AudioCue')
  if cue=='plant' and AudioFeedback.fresh(at,now,.35) then soundscape:play(cue,source.Position) end
 end
 if source:IsA('Folder') and source:GetAttribute('OrbitalBurn') then
  if orbitalBurns[source] then return end
  local record={effects={},nextKick=workspace:GetServerTimeNow()+.19}
  local function track(part)
   if part:IsA('BasePart') or part:IsA('ParticleEmitter') then table.insert(record.effects,part);record.visibility=nil end
  end
  for _,part in ipairs(source:GetDescendants()) do track(part) end
  record.connection=source.DescendantAdded:Connect(track)
  orbitalBurns[source]=record
  local now=workspace:GetServerTimeNow()
  local position=source:GetAttribute('Position')
  if position and AudioFeedback.fresh(source:GetAttribute('StartedAt'),now,.35) then
   soundscape:play('orbital',position)
   if not CrystalImpactView.reducedMotion() then
    presentation:crystalKick(position,1.12,now,false,true)
   end
  end
 end
 if source:IsA('BasePart') and source:GetAttribute('MiningImpact') then
  local now=workspace:GetServerTimeNow();local at=source:GetAttribute('ImpactAt') or 0
  if now>=at and now-at<=.35 and not impactCues[source] then
   impactCues[source]=true
   local impact=source:GetAttribute('MiningImpact')
   if impact=='BreakerContact' then
    presentation:kick(source.Position,.09,now)
    soundscape:play('breaker_contact',source.Position)
   else
    if impact=='Breaker' or impact=='Orbital' then
     cameraBeat('HeavySplit',source.Position,now,1.12)
    else presentation:kick(source.Position,.14,now) end
    soundscape:play(impact=='Orbital' and 'orbital' or impact=='Breaker' and 'breaker_fracture' or 'mining',source.Position)
   end
  end
 end
end
local impactConnection=workspace.DescendantAdded:Connect(function(source)
 -- Cosmetic parts are parented beneath this local container; none carry
 -- authoritative role events. Do not schedule a task for every lens fragment.
 if source:IsDescendantOf(localFX) then return end
 if source:IsA('BasePart') or source:IsA('Folder') then task.defer(roleImpact,source) end
end)
local existingRoleFX=workspace:FindFirstChild('DroneRoleClientEffects')
if existingRoleFX then for _,source in ipairs(existingRoleFX:GetChildren()) do roleImpact(source) end end

local droneIndex={}
pickupView.cargoMount=function(droneId,pickupId)
 local drone=droneIndex[droneId]
 local mount=drone and drone.cargoMount
 if mount and mount.id==pickupId then return mount.frame end
end
local turretIndex={}
local hiddenParts={}
local pendingDroneSources={}
local templateRetryQueued=false
local profile=nil
local logisticsView=nil
local toolView=nil
local U=Interface
local palette=U.palette
local DroneConfig=require(RS:WaitForChild('Shared'):WaitForChild('DroneConfig'))
pickupView.pressMount=function(droneId,slot)
 local drone=droneId and droneIndex[tostring(droneId)]
 local socket=slot and DroneConfig.PressSockets[slot]
 if not drone or not socket then return end
 local seat=drone.view:GetPivot():PointToWorldSpace(socket)
 local port=drone.view:FindFirstChild('PressSocket'..slot)
 local winch=port and port.CFrame:PointToWorldSpace(Vector3.new(-port.Size.X*.5,0,0))
 return seat,winch
end
local TacticalHUD=require(RS.Shared:WaitForChild('TacticalHUD'))
local colors={Blue=Color3.fromRGB(99,198,246),Red=Color3.fromRGB(243,117,112),Green=Color3.fromRGB(122,219,163),Dart=Color3.fromRGB(87,220,255),Striker=Color3.fromRGB(255,210,86),Medic=Color3.fromRGB(99,255,164),Charger=Color3.fromRGB(255,112,72)}
for name,definition in pairs(DroneConfig.Types) do colors[name]=definition.Color end
local gui=Instance.new('ScreenGui');gui.Name='MiningAwayHUD';gui.ResetOnSpawn=false;gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.DisplayOrder=12;gui.Parent=player:WaitForChild('PlayerGui')
soundscape:bindUI(gui)
U.flat.prompts(player) -- every default prompt drawn flat: a key square and one word
local safeRoot=U.frame(gui,UDim2.fromScale(0,0),UDim2.fromScale(1,1));safeRoot.Name='SafeContent';safeRoot.BackgroundTransparency=1
local historical={ScreenGui=true,IngameGui=true,lowPolyUI=true}
local function isolate(g) if g:IsA('ScreenGui') and historical[g.Name] then g.Enabled=false end end
for _,g in ipairs(gui.Parent:GetChildren()) do isolate(g) end
local function connect(signal,callback) local c=signal:Connect(callback);table.insert(connections,c);return c end
connect(gui.Parent.ChildAdded,isolate)
local function restoreCamera(ch)
 local hum=ch:WaitForChild('Humanoid',10)
 if hum and workspace.CurrentCamera then
  local camera=workspace.CurrentCamera;camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=hum
  local hr=ch:WaitForChild('HumanoidRootPart',10)
  -- Choose the initial view once per character. Normal camera input owns it afterward.
  local frames=0
  RunService:BindToRenderStep('MiningAwayInitialView',Enum.RenderPriority.Camera.Value+2,function()
   frames+=1
   local first=world:GetAttribute('StarterLookAt')
   local spawn=world:GetAttribute('StarterSpawn')
   if player.Character~=ch or not ch.Parent or frames>30 then RunService:UnbindFromRenderStep('MiningAwayInitialView');return end
   if not hr or typeof(first)~='Vector3' then RunService:UnbindFromRenderStep('MiningAwayInitialView');return end
   if typeof(spawn)=='Vector3' and (hr.Position-spawn).Magnitude>24 then return end
   local delta=Vector3.new(first.X-hr.Position.X,0,first.Z-hr.Position.Z)
   if delta.Magnitude>1 then
    -- Start higher and steeper so the fleet and fields sit below the view.
    local focus=hr.Position+Vector3.yAxis*2
    camera.CFrame=CFrame.lookAt(focus-delta.Unit*20+Vector3.yAxis*20,focus+delta.Unit*4)
   end
   -- Begin zoomed out; the player can still scroll in. Clamp once, then release.
   -- Zoom-out is capped at 60 studs (owner, Nov 23: "cap the camera zoom out
   -- in game at a reasonable amount"; Roblox's default is 128).
   player.CameraMaxZoomDistance=60
   local minimum=player.CameraMinZoomDistance;player.CameraMinZoomDistance=28
   task.delay(.25,function() player.CameraMinZoomDistance=minimum end)
   RunService:UnbindFromRenderStep('MiningAwayInitialView')
  end)
 end
end
player.CameraMaxZoomDistance=60 -- (the zoom-out cap, also before any character)
connect(player.CharacterAdded,restoreCamera);if player.Character then task.spawn(restoreCamera,player.Character) end
-- What may push the camera (owner, Dec 4: "fix camera hat issue. i dont like
-- see through ground, but other stuff liek drones should not push the
-- camera"). Roblox's Zoom occlusion pulls the camera in for any solid part
-- its rays can hit. Drones never were (their parts take no ray queries); the
-- kiosks, shop and bay blocks, plot posts and boards, pad posts and the bike
-- were. On this client they leave ray queries too: still solid to walk
-- into, no longer in the camera's way. Rock, the station floor and the
-- landmarks still stop it, and nothing goes see-through.
do
 local map=world:FindFirstChild('Map')
 local function passes(part)
  local name=part.Name
  if part.Parent==map and (name=='StockShop' or name=='DroneBay') then return true end
  local a=part.Parent
  while a and a~=map do
   local n=a.Name
   if n:sub(-5)=='Kiosk' or n=='Rollers' or n=='PlotRing' or n=='LegendaryPreviewStand' then return true end
   -- (Blind playtest, Dec 5: walking back in from the plot decks, the ring's
   -- low outer wall stood between you and the camera, pulled it into first
   -- person and held it there. It is low enough to see over.)
   if n=='OuterWall' then return true end
   if n=='ExtractPads' then return name=='Post' end
   a=a.Parent
  end
  return false
 end
 local function pass(d) if d:IsA('BasePart') and d.CanQuery and d.Parent and passes(d) then d.CanQuery=false end end
 task.spawn(function()
  map=map or world:WaitForChild('Map',60)
  if not map then return end
  for _,d in ipairs(map:GetDescendants()) do pass(d) end
  connect(map.DescendantAdded,function(d) task.defer(pass,d) end)
 end)
 -- When rock does pull the camera in (a pit one cell wide), you fade
 -- before your hat fills the view: clear from 7 studs, gone by 3.5 (Roblox
 -- alone starts at 2). You go see-through, the ground never does.
 local faded=0
 RunService:BindToRenderStep('MiningAwayCloseFade',Enum.RenderPriority.Camera.Value+1,function()
  local character,camera=player.Character,workspace.CurrentCamera
  if not character or not camera then return end
  local t=0
  if camera.CameraType==Enum.CameraType.Custom then
   t=math.clamp((7-(camera.Focus.Position-camera.CFrame.Position).Magnitude)/3.5,0,1)
  end
  if t<=0 and faded<=0 then return end
  faded=t
  for _,item in ipairs(character:GetDescendants()) do
   if item:IsA('BasePart') or item:IsA('Decal') then item.LocalTransparencyModifier=t end
  end
 end)
end
-- The kiosks and the bay no longer push the camera (above), so it can end
-- up behind or inside one (blind playtest, Dec 5: landing beside the ground
-- seller the whole screen was its red inside; at the station's seller half
-- of it). A building standing between you and the camera goes see-through
-- on this client while it does, and comes back after.
do
 local map=world:FindFirstChild('Map')
 local seen={} -- [Instance]={parts,cf,size,t,at}
 local scanAt=0
 local function watch(inst)
  if seen[inst] then return end
  seen[inst]={t=0,at=0}
 end
 local function scan()
  map=map or world:FindFirstChild('Map')
  if not map then return end
  for _,c in ipairs(map:GetChildren()) do
   if (c:IsA('Model') and c.Name:sub(-5)=='Kiosk') or (c:IsA('BasePart') and c.Name=='DroneBay') then watch(c) end
  end
  for inst in pairs(seen) do if not inst.Parent then seen[inst]=nil end end
 end
 local function box(inst,e,clock)
  if e.cf and clock<e.at then return end
  e.at=clock+2
  if inst:IsA('Model') then
   e.cf,e.size=inst:GetBoundingBox()
   e.parts={}
   for _,d in ipairs(inst:GetDescendants()) do if d:IsA('BasePart') or d:IsA('Decal') or d:IsA('Texture') then table.insert(e.parts,d) end end
  else
   e.cf,e.size=inst.CFrame,inst.Size
   e.parts={inst}
  end
 end
 -- Does the segment a..b pass through the box (slab test in its own space)?
 local function crosses(cf,size,a,b)
  local la,lb=cf:PointToObjectSpace(a),cf:PointToObjectSpace(b)
  local d=lb-la
  local t0,t1=0,1
  for _,axis in ipairs({'X','Y','Z'}) do
   local h=size[axis]*.5+.5
   local o,v=la[axis],d[axis]
   if math.abs(v)<1e-6 then
    if o<-h or o>h then return false end
   else
    local n,f=(-h-o)/v,(h-o)/v
    if n>f then n,f=f,n end
    t0=math.max(t0,n);t1=math.min(t1,f)
    if t0>t1 then return false end
   end
  end
  -- (more than a corner of it: standing under its awning does not count)
  return (t1-t0)*d.Magnitude>4
 end
 RunService:BindToRenderStep('MiningAwaySeeThrough',Enum.RenderPriority.Camera.Value+2,function(dt)
  local character,camera=player.Character,workspace.CurrentCamera
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if not root or not camera then return end
  local clock=os.clock()
  if clock>=scanAt then scanAt=clock+1;scan() end
  local eye,at=camera.CFrame.Position,root.Position+Vector3.yAxis*1.5
  for inst,e in pairs(seen) do
   -- (only those near enough to matter)
   local pos=inst:IsA('Model') and inst:GetPivot().Position or inst.Position
   local near=(pos-at).Magnitude<90
   local want=0
   if near then
    box(inst,e,clock)
    if e.cf and crosses(e.cf,e.size,at,eye) then want=.82 end
   end
   if want~=e.t then
    local t=e.t+math.clamp(want-e.t,-dt*5,dt*5)
    e.t=t
    if e.parts then for _,part in ipairs(e.parts) do if part.Parent then part.LocalTransparencyModifier=t end end end
   end
  end
 end)
end
local frame,label,corner=U.frame,U.text,U.corner
local function button(parent,pos,size,text,callback,color)
 local b=U.button(parent,pos,size,text,function() soundscape:play('click');if callback then callback() end end,color)
 b:SetAttribute('EnabledColor',color or palette.mineral);return b
end
local function enableAction(b,enabled) U.setEnabled(b,enabled) end
local openOffer,openPrestige,openFleet,openRunCards,openShop,openStars
local noticeUntil=0
local menuStation=nil
local hud=U.panel(safeRoot,UDim2.fromOffset(16,12),UDim2.fromOffset(290,64));hud.Name='Resources';hud.Active=true
local saveLabel=label(safeRoot,UDim2.new(1,-188,0,12),UDim2.fromOffset(172,22),'',16,palette.muted,true);saveLabel.Name='SaveStatus';saveLabel.Visible=false;saveLabel.TextXAlignment=Enum.TextXAlignment.Right
local cargoText=label(hud,UDim2.fromOffset(50,34),UDim2.new(1,-158,0,18),'0/10',11,palette.muted,true)
local cargoTrack=frame(hud,UDim2.fromOffset(50,53),UDim2.new(1,-164,0,4),palette.paper);corner(cargoTrack,2)
local cargoFill=frame(cargoTrack,UDim2.fromScale(0,0),UDim2.fromScale(0,1),palette.mineral);corner(cargoFill,3)
local toast=U.panel(safeRoot,UDim2.fromOffset(0,170),UDim2.fromOffset(420,50),palette.panel,12);toast.Name='Feedback';toast.ZIndex=80;toast.Visible=false
local notice=label(toast,UDim2.fromOffset(14,6),UDim2.new(1,-28,1,-12),'',13,palette.text,true);notice.TextXAlignment=Enum.TextXAlignment.Center
-- No box behind the words (owner, Nov 28; blind playtest, Dec 4: the toast
-- still sat in one): heavy white words with an ink outline, on the world.
toast.BackgroundTransparency=1
for _,c in ipairs(toast:GetChildren()) do if c~=notice then c:Destroy() end end
notice.FontFace=U.flat.HEAVY;notice.TextSize=20;notice.TextColor3=Color3.new(1,1,1);U.flat.outline(notice,2)
-- (Playtest, Dec 9: the white words ran into the shop names behind them.
-- On a glass tag that hugs them, as words on the world are since Dec 7.)
-- (Its holder centres it and grows with it: the frame's layout pins the
-- holder at 50 px, which had cut a second line.)
notice.TextWrapped=true
U.flat.new('UIListLayout',toast,{HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Top,SortOrder=Enum.SortOrder.LayoutOrder})
U.flat.new('UIPadding',toast,{PaddingTop=UDim.new(0,6)})
toast.AutomaticSize=Enum.AutomaticSize.Y
U.flat.tag(notice)
U.flat.fitTag(notice,380)
-- Grow with the text: a two-line notice lost its second line in the fixed 50 px.
notice:GetPropertyChangedSignal('TextBounds'):Connect(function()
 toast.Size=UDim2.fromOffset(420,math.max(50,math.ceil(notice.TextBounds.Y)+16))
end)
local context=U.panel(safeRoot,UDim2.fromOffset(0,0),UDim2.fromOffset(420,72),palette.panel,14);context.Name='ContextAction';context.Active=true;context.Visible=false
local modal=frame(safeRoot,UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.fromRGB(3,9,18));modal.Name='MenuLayer';modal.BackgroundTransparency=.22;modal.Visible=false;modal.ZIndex=20;modal.Active=true
local fleetView
local function inspectingFleet() return fleetView and fleetView:isOpen() end
local function menusVisible() return modal.Visible or inspectingFleet() or (logisticsView and logisticsView:isOpen()) or (ShopView.shop~=nil and ShopView.shop:isOpen()) or (ShopView.bay~=nil and ShopView.bay:isOpen()) or (ShopView.stockShop~=nil and ShopView.stockShop:isOpen()) or (ShopView.areaShop~=nil and ShopView.areaShop:isOpen()) or (ShopView.daily~=nil and ShopView.daily:isOpen()) or (ShopView.decor~=nil and ShopView.decor:isOpen()) or (ShopView.lab~=nil and ShopView.lab:isOpen()) or (ShopView.robux~=nil and ShopView.robux:isOpen()) end
Shops.Flat.promptsHidden=menusVisible -- (no key squares drawn over an open screen: Flat)
local selectorView=SelectorView.new({world=world,player=player,parent=localFX,command=command,profile=function() return profile end,
 reducedMotion=CrystalImpactView.reducedMotion,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+2 end,
 hidePin=menusVisible,
 hidden=function() return menusVisible() or (logisticsView and logisticsView.selected~=nil) or (toolView and toolView:selected()~=nil) end})
local recall=button(safeRoot,UDim2.fromOffset(0,0),UDim2.fromOffset(118,44),'Recall [R]',function()
 selectorView:cancelPreview()
 if not (logisticsView and logisticsView:recall()) then command:FireServer('Recall') end
end,Color3.fromRGB(66,177,91));recall.Name='Recall'
local sheet=U.panel(modal,UDim2.fromOffset(12,12),UDim2.fromOffset(1010,664),palette.panel,20);sheet.Name='MenuSheet';sheet.ZIndex=21
local sheetScale=Instance.new('UIScale');sheetScale.Parent=sheet
local modalEmblem=U.icon(sheet,'cards',UDim2.fromOffset(20,19),UDim2.fromOffset(54,54),palette.mineral)
local modalTitle=label(sheet,UDim2.fromOffset(90,18),UDim2.new(1,-158,0,39),'Build your next adventure',30,palette.text,true)
local modalSubtitle=label(sheet,UDim2.fromOffset(24,66),UDim2.new(1,-48,0,32),'',12,palette.muted)
local close=button(sheet,UDim2.new(1,-62,0,16),UDim2.fromOffset(44,44),'X',function() modal.Visible=false end,palette.danger);close.Name='CloseMenu';close.TextColor3=palette.white;close:FindFirstChildOfClass('UIGradient').Enabled=true
local body=Instance.new('ScrollingFrame');body.Name='MenuContent';body.Position=UDim2.fromOffset(24,112);body.Size=UDim2.new(1,-48,1,-136);body.BackgroundTransparency=1;body.BorderSizePixel=0;body.ScrollBarThickness=4;body.ScrollBarImageColor3=palette.muted;body.CanvasSize=UDim2.fromScale(0,0);body.AutomaticCanvasSize=Enum.AutomaticSize.Y;body.ZIndex=22;body.Parent=sheet
-- Native touch controls otherwise draw over the physical offer surface.
local previousTouchEnabled=nil
local function syncModalTouch()
 local controls=player.PlayerGui:FindFirstChild('TouchGui');if not controls then return end
 if menusVisible() then if previousTouchEnabled==nil then previousTouchEnabled=controls.Enabled end;controls.Enabled=false
 elseif previousTouchEnabled~=nil then controls.Enabled=previousTouchEnabled;previousTouchEnabled=nil end
end
connect(modal:GetPropertyChangedSignal('Visible'),syncModalTouch)
connect(player.PlayerGui.ChildAdded,function(child) if child.Name=='TouchGui' then syncModalTouch() end end)
local modalMode,modalSize=nil,nil
local actionPending=nil
local offerViews={};local offerIdentity=nil;local offerRenderSize=nil
local offerUI={}
local function clearBody()
 table.clear(offerViews);offerIdentity=nil;offerRenderSize=nil
 for _,x in ipairs(body:GetChildren()) do x:Destroy() end
 body.CanvasPosition=Vector2.zero
end
local function tx() return Http:GenerateGUID(false) end
local function send(action,data)
 if not profile or not profile.run or actionPending or profile.pendingTransaction then return false end
 data=data or {};data.txId=tx();data.runId=profile.run.id
 actionPending={kind=action,at=os.clock(),txId=data.txId,runId=profile.run.id,offerId=profile.run.pendingOffer and profile.run.pendingOffer.id,upgradeId=data.upgradeId,level=data.level,index=data.index}
 if action=='ChooseCard' then offerUI.claim=actionPending end
 command:FireServer(action,data);return true
end
local function comma(n) local s=tostring(math.floor(tonumber(n) or 0));local r=s:reverse():gsub('(%d%d%d)','%1,'):reverse();return (r:gsub('^,','')) end
local function cargoUnits(p)
 local published=tonumber(p.cargoUnits);if published then return math.max(0,published) end
 local n=0;local run=p.run or {}
 local function add(cargo) for _,v in pairs(cargo or {}) do if type(v)=='number' then n=n+v end end end
 add(run.cargo)
 return n
end
local function pending() return profile and profile.run and profile.run.pendingOffer end
local packView=PackView.new({
 player=player,world=world,parent=localFX,audio=soundscape,droneConfig=DroneConfig,
 hidden=menusVisible,busy=function() return not profile or profile.pendingTransaction or player:GetAttribute('MA_InAssault') end,
})
connect(modal:GetPropertyChangedSignal('Visible'),function() packView:setFocus(modal.Visible and modalMode=='offer' and not inspectingFleet()) end)
connect(RunService.RenderStepped,function() packView:update(workspace:GetServerTimeNow()) end)
local function sealedPack()
 local offer=pending()
 return offer and offer.opened==false
end
local function fieldUnlocked(field)
 return profile and type(profile.clearedFields)=='table' and field and profile.clearedFields[field.Name]==true or false
end
local function viewport()
 local size=safeRoot.AbsoluteSize
 if size.X>1 and size.Y>1 then return size end
 local camera=workspace.CurrentCamera;return camera and camera.ViewportSize or Vector2.new(1280,720)
end
local function currentLayout() local v=viewport();return UILayout.calculate(v.X,v.Y,UIS.TouchEnabled and not UIS.KeyboardEnabled) end
local function layoutModal()
 local v=viewport();local l=currentLayout()
 if l.short then l.headerHeight=64;l.bodyHeight=math.max(1,l.panelHeight-l.headerHeight-l.panelPadding) end
 if modalMode=='shop' then
  l.panelWidth=math.min(740,v.X-24);l.panelHeight=math.min(650,v.Y-24);l.panelPadding=16;l.headerHeight=l.short and 64 or 100
  l.bodyWidth=l.panelWidth-32;l.bodyHeight=math.max(1,l.panelHeight-l.headerHeight-16);l.panelX=(v.X-l.panelWidth)/2;l.panelY=(v.Y-l.panelHeight)/2
 end
 if modalMode=='reward' then
  l.panelWidth=math.min(520,l.panelWidth);l.panelHeight=math.min(360,l.panelHeight)
  l.headerHeight=72
  l.bodyWidth=l.panelWidth-2*l.panelPadding;l.bodyHeight=math.max(1,l.panelHeight-l.headerHeight-16)
  l.panelX=(v.X-l.panelWidth)/2;l.panelY=(v.Y-l.panelHeight)/2
 end
 if modalMode=='prestige' then
  l.panelWidth=math.min(l.short and 720 or 520,l.panelWidth);l.panelHeight=math.min(520,l.panelHeight)
  l.headerHeight=l.short and 58 or 64
  l.bodyWidth=math.max(1,l.panelWidth-2*l.panelPadding)
  l.bodyHeight=math.max(1,l.panelHeight-l.headerHeight-l.panelPadding)
  l.panelX=(v.X-l.panelWidth)/2;l.panelY=(v.Y-l.panelHeight)/2
 end
 if modalMode=='offer' then
  l.cardColumns=v.X>=650 and 3 or 1;l.cardGap=l.cardColumns==3 and 10 or 12
  l.panelWidth=math.min(l.cardColumns==3 and 770 or 432,l.panelWidth);l.panelPadding=8;l.bodyWidth=l.panelWidth-16
  l.headerHeight=49;l.offerFooter=10
  l.cardWidth=math.floor((l.bodyWidth-l.cardGap*(l.cardColumns-1))/l.cardColumns)
  l.cardHeight=l.cardColumns==3 and math.clamp(l.panelHeight-l.headerHeight-l.offerFooter-6,212,314) or 234
  l.panelX=(v.X-l.panelWidth)/2
  if l.cardColumns==3 then l.panelHeight=math.min(l.panelHeight,l.headerHeight+l.cardHeight+l.offerFooter+6) end
  l.bodyHeight=math.max(1,l.panelHeight-l.headerHeight-l.offerFooter)
  l.panelY=math.floor((v.Y-l.panelHeight)*.65)
 end
 sheet.Size=UDim2.fromOffset(l.panelWidth,l.panelHeight);sheet.Position=UDim2.fromOffset(l.panelX,l.panelY);modalSize=v
 body.Position=UDim2.fromOffset(l.panelPadding,l.headerHeight);body.Size=UDim2.fromOffset(l.bodyWidth,l.bodyHeight)
 modalTitle.TextSize=l.panelWidth<400 and 23 or 30
 modalTitle.Position=UDim2.fromOffset(l.panelWidth<400 and 74 or 90,16)
 modalTitle.Size=UDim2.new(1,l.panelWidth<400 and -136 or -158,0,43)
 modalEmblem.Size=UDim2.fromOffset(l.panelWidth<400 and 42 or 54,l.panelWidth<400 and 42 or 54)
 modalEmblem.Position=UDim2.fromOffset(18,18)
 modalSubtitle.Position=UDim2.fromOffset(l.panelPadding,l.short and 58 or 66)
 modalSubtitle.Size=UDim2.new(1,-l.panelPadding*2,0,l.short and 29 or 32)
 if l.short then
  modalEmblem.Size=UDim2.fromOffset(38,38);modalEmblem.Position=UDim2.fromOffset(18,10)
  local textX=l.panelWidth<400 and 74 or 90
  modalTitle.Position=UDim2.fromOffset(textX,6);modalTitle.Size=UDim2.new(1,l.panelWidth<400 and -136 or -158,0,32);modalTitle.TextSize=23
  modalSubtitle.Position=UDim2.fromOffset(textX,37);modalSubtitle.Size=UDim2.new(1,-textX-60,0,23)
 end
 return l
end
local menuTween=nil
local normalSubtitle=''
local function menu(mode,title,subtitle,icon)
 local entering=not modal.Visible or modalMode~=mode
 modalMode=mode;sheet:SetAttribute('MenuMode',mode);clearBody();local l=layoutModal();modalTitle.Text=title;modalSubtitle.Text=subtitle;normalSubtitle=subtitle
 local prestige=mode=='prestige'
 if mode~='shop' and not prestige then U.skin(sheet,palette.panel,20);U.skin(close,palette.danger,11) end
 local inOffer=mode=='offer';modal.BackgroundTransparency=inOffer and 1 or .22;sheet.BackgroundTransparency=inOffer and 1 or 0
 local colorful=true
 local texture=sheet:FindFirstChild('StudSurface');if texture then texture.Visible=not inOffer end
 body.ScrollBarThickness=inOffer and 0 or 4
 modalTitle.Visible=not inOffer
 modalSubtitle.Visible=not prestige
 modalSubtitle.TextXAlignment=inOffer and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
 close.BackgroundTransparency=inOffer and 1 or 0
 local closeTexture=close:FindFirstChild('StudSurface');if closeTexture then closeTexture.Visible=not prestige end
 local closeEdge=close:FindFirstChildOfClass('UIStroke');if closeEdge then closeEdge.Enabled=not inOffer end
 close.TextStrokeTransparency=inOffer and .4 or 1
 modalTitle.TextColor3=palette.text;modalTitle.TextStrokeTransparency=1
 modalSubtitle.TextColor3=palette.muted
 sheet.BackgroundColor3=palette.panel
 local rounded=sheet:FindFirstChildOfClass('UICorner');if rounded then rounded.CornerRadius=UDim.new(0,inOffer and 28 or 20) end
 local border=sheet:FindFirstChildOfClass('UIStroke');if border then border.Transparency=inOffer and 1 or 0;border.Color=inOffer and Color3.fromRGB(6,8,17) or palette.ink;border.Thickness=inOffer and 5 or 2 end
 if l.panelWidth<400 then
  local shortTitles={shop='Quartz Workshop',offer='Pick a card',fleet='Your crew',run='Run upgrades',prestige='Grow your fleet'}
  modalTitle.Text=shortTitles[mode] or title;modalTitle.TextSize=mode=='prestige' and 18 or 20
 end
 if modalEmblem then modalEmblem:Destroy() end
 modalEmblem=U.icon(sheet,icon,UDim2.fromOffset(18,l.short and 10 or 18),UDim2.fromOffset(l.short and 38 or l.panelWidth<400 and 42 or 54,l.short and 38 or l.panelWidth<400 and 42 or 54),palette.text)
 local titles={shop='QUARTZ WORKSHOP',offer='PICK A CARD',fleet='YOUR FLEET',run='RUN UPGRADES',prestige='GROW YOUR FLEET'};modalTitle.Text=titles[mode] or title
 modalTitle.FontFace=U.flat.MONO_BOLD;modalTitle.TextColor3=palette.text;modalTitle.TextStrokeTransparency=1;modalSubtitle.TextColor3=palette.muted
 modalEmblem.Visible=not inOffer
 if inOffer then
  modalSubtitle.Position=UDim2.fromOffset(46,1)
  modalSubtitle.Size=UDim2.new(1,-92,0,44);modalSubtitle.TextSize=17
 else modalSubtitle.TextSize=12 end
 if mode=='shop' or mode=='stars' then
  ShopView.decorate(U,sheet,modalTitle,modalSubtitle,close);body.ScrollBarImageColor3=Color3.fromRGB(29,132,211)
  if mode=='stars' then modalTitle.Text='Star upgrades';modalTitle.TextColor3=Color3.fromRGB(139,91,17) end
  if mode=='shop' and l.panelWidth<400 then modalTitle.Text='Workshop' end
 end
 if prestige then
  for _,control in ipairs({sheet,close}) do
   local surface=control:FindFirstChild('StudSurface');if surface then surface.Visible=false end
   local shading=control:FindFirstChildOfClass('UIGradient');if shading then shading.Enabled=false end
  end
  corner(sheet,9);corner(close,5);U.stroke(sheet,palette.line,2)
  modalEmblem.Visible=false
  modalTitle.Text='Prestige';modalTitle.FontFace=U.flat.MONO_BOLD;modalTitle.TextSize=l.short and 25 or 30
  modalTitle.Position=UDim2.fromOffset(l.panelPadding,10);modalTitle.Size=UDim2.new(1,-90,0,36)
  modalTitle.TextStrokeTransparency=1
 elseif mode=='reward' then
  modalEmblem.Visible=false
  modalTitle.FontFace=U.flat.MONO_BOLD;modalTitle.TextSize=25
  modalTitle.Position=UDim2.fromOffset(l.panelPadding,9);modalTitle.Size=UDim2.new(1,-l.panelPadding-56,0,31)
  modalSubtitle.TextSize=16
  modalSubtitle.Position=UDim2.fromOffset(l.panelPadding,42);modalSubtitle.Size=UDim2.new(1,-2*l.panelPadding,0,24)
 end
 modal.Visible=true
 packView:setFocus(inOffer)
 if inOffer then
  if menuTween then menuTween:Cancel() end
  sheetScale.Scale=1
 elseif entering then
  if menuTween then menuTween:Cancel() end
  sheetScale.Scale=.98;menuTween=TweenService:Create(sheetScale,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1});menuTween:Play()
 end
 return l
end
local function availability(action)
 if not profile then return false,'Connecting…' end
 if actionPending or profile.pendingTransaction then return false,'Waiting for confirmation…' end
 if player:GetAttribute('MA_InAssault') then return false,'Recall your fighting drones first' end
 local name,range,where
 if action=='ChooseCard' then name,range,where='PackStation',24,'Pack Counter'
 elseif action=='BuyUpgrade' then name,range,where='QuartzShop',15,'Quartz Workshop'
 elseif action=='BuyStarUpgrade' then name,range,where='RubyShop',12,'Star Shop'
 elseif action=='Prestige' then name,range,where='PrestigeStation',15,'Prestige beacon'
 end
 local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 local station=name and world.Map:FindFirstChild(name,true)
 if station and hr and (hr.Position-station.Position).Magnitude<range then return true,'' end
 return false,'Visit the '..(where or 'depot')
end
local function canAct(action) return availability(action or 'ChooseCard') end
local function number(n)
 if math.abs(n)>=1000 then return comma(n) end
 if math.abs(n-math.floor(n+.5))<.001 then return tostring(math.floor(n+.5)) end
 return string.format('%.3g',n)
end
local function targetText(choice)
 if choice.cardId=='A02' then return 'YOUR COURIERS' end
 if choice.scope=='Individual' then return 'ONE DRONE / '..(choice.targetName or 'Assigned drone') end
 if choice.scope=='Color' then return 'ALL '..string.upper(choice.type or '')..' DRONES' end
 return choice.scope=='Player' and 'YOUR BACKPACK' or 'ENTIRE FLEET'
end
local function progress(parent,y,width,title,detail,fraction,color,dark)
 label(parent,UDim2.fromOffset(0,y),UDim2.fromOffset(width,22),title,17,dark and palette.white or palette.text,true)
 label(parent,UDim2.fromOffset(0,y+27),UDim2.fromOffset(width,27),detail,12,dark and Color3.fromRGB(202,209,231) or palette.muted)
 local track=frame(parent,UDim2.fromOffset(0,y+62),UDim2.fromOffset(width,10),palette.paper);track.ClipsDescendants=true;corner(track,3)
 local fill=frame(track,UDim2.fromScale(0,0),UDim2.fromScale(math.clamp(fraction,0,1),1),color);corner(fill,3)
end
local function refreshFleetInspection()
 if not inspectingFleet() or not profile or fleetView.installed then return end
 local offer=pending()
 local busy=actionPending and actionPending.kind=='ChooseCard' or profile.pendingTransaction
 local available,reason=availability('ChooseCard')
 if fleetView.choice and not offer then available=false;reason='Upgrade installed' end
 local message=fleetView.choice and noticeUntil>os.clock() and notice.Text~='' and notice.Text or nil
 fleetView:refresh(profile,available,reason,busy,message)
end
local function closeFleetInspection(returnToOffer)
 if not inspectingFleet() then return end
 local wasChoice=fleetView.choice~=nil
 fleetView:close();fleetView.installed=nil
 if wasChoice and returnToOffer and pending() and pending().opened~=false then openOffer() end
 syncModalTouch()
end
fleetView=FleetView.new({
 U=U,parent=safeRoot,world=localFX,player=player,button=button,droneConfig=DroneConfig,
 resolve=function(id) return droneIndex[tostring(id)] end,
 onTarget=refreshFleetInspection,
 onBack=function() closeFleetInspection(true) end,
 onAbort=function() closeFleetInspection(false) end,
 onInstall=function(target)
  local offer=pending()
  if not fleetView.choice or not offer or offer.id~=offerUI.selectionId or not canAct() or not offerUI.index then return end
  local choice=offer.choices[offerUI.index]
  local hardware=Workshop.isHardware(choice)
  if hardware and not target then return end
  if send('ChooseCard',{offerId=offer.id,index=offerUI.index,targetDroneId=hardware and target.id or nil}) then
   noticeUntil=0;refreshFleetInspection()
  end
 end,
})
local function updateOfferControls()
 local offer=pending()
 if offer and offer.opened~=false then
  local stars=offer.packTier or 1
  normalSubtitle=(Packs.Tiers[stars] or 'Upgrade')..' pack · Pick one · +'..stars..(stars==1 and ' Star' or ' Stars')
  for _,view in ipairs(offerViews) do enableAction(view.button,not actionPending and not profile.pendingTransaction) end
 end
 refreshFleetInspection()
end
openOffer=function()
 local offer=pending();if not offer or inspectingFleet() then return end
 if offer.opened==false then
  modal.Visible=false;modalMode=nil
  return
 end
 local size=viewport()
 if modal.Visible and modalMode=='offer' and offerIdentity==offer.id and offerRenderSize and (offerRenderSize-size).Magnitude<1 then updateOfferControls();return end
 if offerUI.revealId~=offer.id then
  offerUI.revealId=offer.id;offerUI.revealAt=os.clock()+.23
  offerUI.index=nil;offerUI.selectionId=nil;offerUI.claim=nil;offerUI.completed=nil;noticeUntil=0
 end
 local stars=offer.packTier or 1
 local l=menu('offer','PICK AN UPGRADE',(Packs.Tiers[stars] or 'Upgrade')..' pack · Pick one · +'..stars..(stars==1 and ' Star' or ' Stars'),'cards')
 offerIdentity=offer.id;offerRenderSize=size
 local list=Instance.new('UIListLayout');list.FillDirection=l.cardColumns==3 and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical;list.Padding=UDim.new(0,l.cardGap);list.HorizontalAlignment=Enum.HorizontalAlignment.Center;list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=body
 for index,choice in ipairs(offer.choices) do
  local view=CardView.create(U,body,choice,index,l.cardWidth-4,l.cardHeight,{
   revealStart=offerUI.revealAt,revealSpeed=profile.packSpeed or 1,target=targetText(choice),
   reelParent=modal,portrait=l.cardColumns~=3,
   onTick=function() soundscape:play('pack_step',nil,{pitch=.85+index*.09,level=.66}) end,
   onLand=function(tier) soundscape:play('pack_land',nil,{pitch=.96+tier*.16}) end,
   onChoose=function()
    if not pending() or pending().id~=offer.id or actionPending or profile.pendingTransaction then return end
    local targets=Workshop.targets(profile,choice)
    if choice.scope=='Individual' and not Workshop.isHardware(choice) then
     for _,drone in ipairs(profile.fleet) do if drone.id==choice.targetDroneId then table.insert(targets,drone);break end end
    end
    if fleetView:open(profile,choice,targets) then
     offerUI.index=index;offerUI.selectionId=offer.id
     modal.Visible=false
     syncModalTouch();refreshFleetInspection()
    end
   end,
  })
  offerViews[index]=view
 end
 updateOfferControls()
end
soundscape:attachMuteButton(safeRoot);ShopView.skin(soundscape.muteButton,0,0,true)
do -- Sound on/off as three bars, not an emoji (Flat).
 local b=soundscape.muteButton;b:SetAttribute('Flat',true);b.Text='';b.AutoButtonColor=false
 b.Size=UDim2.fromOffset(40,40);b.Position=UDim2.new(1,-84,0,16)
 local pad=b:FindFirstChildOfClass('UIPadding');if pad then pad:Destroy() end
 local mark=U.flat.soundMark(b,U.flat.C.soot)
 -- Lit while music plays (it starts off; the button turns it on).
 -- (No new local: this script is near Luau's register limit.)
 soundscape.onSoundChanged=function() mark(not soundscape.allMuted and not soundscape.musicMuted) end
 soundscape.onSoundChanged()
 b.Visible=false -- (Dec 3: MUSIC is on the HUD's menu row, TacticalHUD.)
end
local fleetButton=button(safeRoot,UDim2.new(1,-76,0,16),UDim2.fromOffset(64,40),'CREW',function()
 if not profile or menusVisible() then return end
 if fleetView:open(profile) then syncModalTouch();refreshFleetInspection() end
end,palette.paper)
fleetButton.Name='InspectCrew'
fleetButton.Visible=false
-- A word on a flat block (Flat: no robot icon).
ShopView.skin(fleetButton,0,0,true);fleetButton.TextSize=13
openShop=function()
 if not profile or not profile.run.wallet then return end
 local allowed,reason=availability('BuyUpgrade')
 local l=menu('shop','Quartz Workshop',allowed and 'Improve your installed cards' or reason,'crystal')
 ShopView.render(U,body,{profile=profile,width=l.bodyWidth-4,canBuy=allowed,onBuy=function(c,level)
  if canAct('BuyUpgrade') and send('BuyUpgrade',{upgradeId=c.cardId,level=level}) then openShop() end
 end})
end
-- The Gear Shop (ShopView.gear) is its own screen above the HUD; kept on
-- ShopView so it costs no new local (the client bundle is at Luau's limit).
ShopView.shop=ShopView.gear({parent=player:WaitForChild('PlayerGui'),audio=soundscape,
 bay=Presentation.Bay,dig=DigCubeView.DigCube,
 profile=function() return profile end,
 root=function() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end,
 -- The shop's station part (Shops.STORES; the Basic and Advanced ones are the old Quartz and Crew stands).
 station=function(store) for _,d in ipairs(world.Map:GetDescendants()) do if d:IsA('BasePart') and d:GetAttribute('StoreId')==store then return d end end;return nil end,
 drones=function() return player:GetAttribute('MA_Drones') or 0 end,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end,
 onVisibility=function() syncModalTouch() end,
 robux=function(kind,id,round,store) return ShopView.robuxBuy(kind,id,round,store) end,
 send=function(id,level,count)
  if not profile or not profile.run or profile.pendingTransaction then return false end
  command:FireServer('BuyGear',{txId=tx(),runId=profile.run.id,upgradeId=id,level=level,count=count or 1,store=ShopView.shop.store});return true
 end})
-- (Crystal ground's glass sounds: Soundscape asks the field's own DigCube.)
soundscape.glassAt=DigCubeView.DigCube.glassAt
soundscape.groundAt=DigCubeView.DigCube.groundKind
-- The Stock Shop (ShopView.stock, Shops.STOCK): shells, restocked every ten
-- minutes. Also kept on ShopView (no new local).
ShopView.stockShop=ShopView.stock({parent=player:WaitForChild('PlayerGui'),audio=soundscape,
 bay=Presentation.Bay,
 profile=function() return profile end,
 root=function() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end,
 station=function() return world.Map:FindFirstChild('StockStation') end,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end,
 onVisibility=function() syncModalTouch() end,
 robux=function(kind,id,round,store) return ShopView.robuxBuy(kind,id,round,store) end,
 send=function(id,round)
  if not profile or not profile.run or profile.pendingTransaction then return false end
  command:FireServer('BuyStock',{txId=tx(),runId=profile.run.id,shellId=id,round=round});return true
 end})
-- The Shield Shop (ShopView.areas, Shops.unlockArea): drone cores open the
-- ore areas. Kept on ShopView too (no new local).
ShopView.areaShop=ShopView.areas({parent=player:WaitForChild('PlayerGui'),audio=soundscape,
 dig=DigCubeView.DigCube,fx=localFX,
 seed=function() local f=world:FindFirstChild('DigField');return f and f:GetAttribute('WorldSeed') end,
 cores=function() return player:GetAttribute('MA_Drones') or 0 end,
 profile=function() return profile end,
 root=function() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end,
 station=function() return world.Map:FindFirstChild('AreaStation') end,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end,
 onVisibility=function() syncModalTouch() end,
 send=function(ore)
  if not profile or not profile.run or profile.pendingTransaction then return false end
  command:FireServer('UnlockArea',{txId=tx(),runId=profile.run.id,ore=ore});return true
 end})
-- The daily reward (Presentation.Daily, Shops.Daily; owner, Dec 8): the
-- HUD's DAILY square opens it. Kept on ShopView too (no new local).
do
 local ok,err=pcall(Presentation.Daily.new,{parent=player:WaitForChild('PlayerGui'),player=player,audio=soundscape,
  profile=function() return profile end,
  notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end,
  onVisibility=function() syncModalTouch() end,
  send=function()
   if not profile or not profile.run or profile.pendingTransaction then return false end
   command:FireServer('ClaimDaily',{txId=tx(),runId=profile.run.id});return true
  end})
 if not ok then warn('[Daily] '..tostring(err)) else ShopView.daily=err end
end
-- Paying in Robux (Shops.Robux; owner, Dec 9): every shop's gold Robux
-- button sends the same request; the server checks it as a cash buy and puts
-- up Roblox's prompt. Kept on ShopView (no new local).
ShopView.robuxBuy=function(kind,id,round,store)
 if not profile or not profile.run or profile.pendingTransaction then return false end
 command:FireServer('RobuxBuy',{txId=tx(),runId=profile.run.id,kind=kind,id=id,round=round,store=store});return true
end
-- The SHOP square's screen: money for Robux (Presentation.Robux).
do
 local ok,err=pcall(Presentation.Robux.new,{parent=player:WaitForChild('PlayerGui'),player=player,audio=soundscape,
  profile=function() return profile end,
  onVisibility=function() syncModalTouch() end,
  send=function(kind,id) return ShopView.robuxBuy(kind,id) end})
 if not ok then warn('[Robux] '..tostring(err)) else ShopView.robux=err end
end
-- The Deco Shop and building on your plot (Presentation.DecorShop,
-- Shops.Decor; owner, Dec 8). Kept on ShopView too (no new local).
do
 local ok,err=pcall(Presentation.DecorShop.new,{parent=player:WaitForChild('PlayerGui'),player=player,audio=soundscape,
  bay=Presentation.Bay,world=world,
  profile=function() return profile end,
  root=function() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end,
  station=function() return world.Map:FindFirstChild('DecorStation') end,
  notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end,
  onVisibility=function() syncModalTouch() end,
  robux=function(kind,id,round,store) return ShopView.robuxBuy(kind,id,round,store) end,
  buy=function(id,round)
   if not profile or not profile.run or profile.pendingTransaction then return false end
   command:FireServer('BuyDecor',{txId=tx(),runId=profile.run.id,id=id,round=round});return true
  end,
  fire=function(action,payload) command:FireServer(action,payload) end})
 if not ok then warn('[Decor] '..tostring(err)) else ShopView.decor=err end
end
-- The drone bay (Presentation.Bay, DroneBayView): your drones, their shells
-- and gadgets, and the backpack. Kept on ShopView too (no new local).
ShopView.bay=Presentation.Bay.new({parent=player:WaitForChild('PlayerGui'),hud=safeRoot,localFX=localFX,net=command.Parent,
 items=Shops.Items,shops=Shops,dig=DigCubeView.DigCube,flat=Shops.Flat,audio=soundscape,profile=function() return profile end,
 blocked=function() return menusVisible() end,onVisibility=function() syncModalTouch() end,
 send=function(action,payload) command:FireServer(action,payload);return true end,
 buy=function(id)
  if not profile or not profile.run or profile.pendingTransaction then return false end
  command:FireServer('BuyStock',{txId=tx(),runId=profile.run.id,shellId=id,round=Shops.stockRound(workspace:GetServerTimeNow())});return true
 end})
-- The research station's screen (Presentation.Lab, ResearchView; owner, Dec 8).
ShopView.lab=Presentation.Lab.new({parent=player:WaitForChild('PlayerGui'),items=Shops.Items,shops=Shops,flat=Shops.Flat,bay=Presentation.Bay,
 audio=soundscape,profile=function() return profile end,onVisibility=function() syncModalTouch() end,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+3 end,
 send=function(action,payload) command:FireServer(action,payload);return true end})
openStars=function()
 if not profile then return end
 local allowed,reason=availability('BuyStarUpgrade')
 local l=menu('stars','Star Shop',comma(profile.run.stars or 0)..' Stars · Resets on prestige'..(allowed and '' or ' · '..reason),'cards')
 ShopView.renderStars(U,body,{profile=profile,width=l.bodyWidth-4,canBuy=allowed,onBuy=function(id,level)
  if canAct('BuyStarUpgrade') and send('BuyStarUpgrade',{upgradeId=id,level=level}) then openStars() end
 end})
end
local function statTile(parent,x,y,width,title,value,color)
 local tile=frame(parent,UDim2.fromOffset(x,y),UDim2.fromOffset(width,55),palette.panel);tile.BackgroundTransparency=1
 label(tile,UDim2.fromOffset(10,5),UDim2.new(1,-20,0,15),title,14,palette.muted,true)
 label(tile,UDim2.fromOffset(10,24),UDim2.new(1,-20,0,26),value,20,color or palette.text,true)
end
local function tabs(width,mode)
 local a=button(body,UDim2.fromOffset(3,3),UDim2.fromOffset((width-14)/2,44),'Permanent fleet',openFleet,mode=='fleet' and palette.mineral or palette.paper)
 local b=button(body,UDim2.fromOffset((width-14)/2+11,3),UDim2.fromOffset((width-14)/2,44),'This run · '..#profile.run.cards,openRunCards,mode=='run' and palette.accent or palette.paper)
 a.Name='FleetTab';b.Name='RunTab'
end
openFleet=function()
 if not profile then return end
 local crew=profile.activeFleet or profile.fleet
 local l=menu('fleet','Meet your crew',profile.testCrewActive and ('Studio role test · '..#crew..' active drones') or (#profile.fleet..' permanent · '..#crew..' active this run'),'drone');local width=l.bodyWidth-6
 tabs(width,'fleet')
 local rosterY=64
 if player:GetAttribute('MA_TestingEnabled')==true then
  local half=(width-12)/2
  local reroll=button(body,UDim2.fromOffset(3,57),UDim2.fromOffset(half,44),'Random 2–5 [T]',function() command:FireServer('TestLoadout');modal.Visible=false end,palette.paper)
  reroll.Name='RerollTestCrew'
  local roles=button(body,UDim2.fromOffset(half+15,57),UDim2.fromOffset(half,44),profile.testCrewActive and 'Use saved fleet' or 'All drone types',function() command:FireServer(profile.testCrewActive and 'NormalLoadout' or 'RoleLoadout');modal.Visible=false end,palette.mineral);roles.Name='RestoreRoleCrew'
  -- Every dig worker role at once, for the Dig Cube (server: RoleLoadout {dig=true}).
  button(body,UDim2.fromOffset(3,109),UDim2.fromOffset(half,40),'Dig crew',function() command:FireServer('RoleLoadout',{dig=true});modal.Visible=false end,palette.mineral).Name='DigCrewLoadout'
  if player:GetAttribute('MA_DevToolsEnabled')==true then
  local fill=button(body,UDim2.fromOffset(half+15,109),UDim2.fromOffset(half,40),'Fill backpack',function() command:FireServer('DevFillBag');modal.Visible=false end,palette.accent)
  fill.Name='DevFillBag'
  local choices={{'Striker','+ Miner'},{'Courier','+ Courier'},{'Medic','+ Healer'},{'Dart','+ Grower'},{'Charger','+ Smasher'},{'Orbiter','+ Orbital'},{'Ramiel','+ Ramiel'},{'Scrapper','+ Swarm'},{'Nomad','+ Nomad'},
   {'Ballcaster','+ Ballcaster'},{'Needler','+ Needler'},{'Bubbler','+ Bubbler'},{'Halver','+ Halver'},{'Gridcutter','+ Crescent'},{'Singularity','+ Singularity'},{'Starforge','+ Starfall'},{'Frostbite','+ Frostbite'},{'Resonator','+ Stormcaller'},{'Lancer','+ Lancer'}}
  local columns=width>=560 and 4 or 2;local gap=8;local cell=(width-gap*(columns-1))/columns
  for index,choice in ipairs(choices) do
   local b=button(body,UDim2.fromOffset(3+((index-1)%columns)*(cell+gap),157+math.floor((index-1)/columns)*46),UDim2.fromOffset(cell,38),choice[2],function()
    command:FireServer('DevAddDrone',{role=choice[1]});modal.Visible=false
   end,colors[choice[1]] or palette.paper)
   b.Name='DevAdd'..choice[1]
  end
  rosterY=157+math.ceil(#choices/columns)*46+10
  else rosterY=162 end
 end
 local columns=width>=650 and 2 or 1;local gap=14;local rowWidth=(width-gap*(columns-1))/columns
 for index,d in ipairs(crew or {}) do
  local stats=(profile.droneStats and profile.droneStats[d.id]) or d.effective or d.base or {}
  local x=((index-1)%columns)*(rowWidth+gap)+3;local y=rosterY+math.floor((index-1)/columns)*276
  local tint=colors[d.type] or palette.mineral
  local row=U.panel(body,UDim2.fromOffset(x,y),UDim2.fromOffset(rowWidth,258),tint:Lerp(palette.panel,.36),14);row.Name='FleetDrone'..index
  U.icon(row,'drone',UDim2.fromOffset(13,14),UDim2.fromOffset(62,62),tint)
  label(row,UDim2.fromOffset(87,14),UDim2.new(1,-102,0,33),d.name or ('Drone '..index),24,palette.text,true)
  local source=d.id:sub(1,5)=='test:' and 'Test · ' or d.id:sub(1,#profile.run.id)==profile.run.id and 'This run · ' or ''
  local identity=label(row,UDim2.fromOffset(87,50),UDim2.new(1,-102,0,24),source..(d.role or d.type or 'Blue'),16,palette.muted,true)
  local count=0;for _,c in ipairs(profile.run.cards) do if c.scope=='Fleet' or c.scope=='Tradeoff' or (c.scope=='Color' and c.type==d.type) or (c.scope=='Individual' and c.targetDroneId==d.id) then count=count+1 end end
  identity.Text=identity.Text..' · '..tostring(count)..' upgrades'
  local tileWidth=(rowWidth-42)/2
  local role=(profile.droneRoles and profile.droneRoles[d.id]) or d.role or d.type
  if role=='Medic' then
   statTile(row,14,91,tileWidth,'REPAIR',tostring(DroneConfig.Types.Medic.HealAmount)..' health')
   statTile(row,tileWidth+28,91,tileWidth,'INTERVAL',tostring(DroneConfig.Types.Medic.AttackCooldown)..' sec')
  elseif role=='Courier' then
   local crystalRun=world:GetAttribute('FieldToolsEnabled')==false
   statTile(row,14,91,tileWidth,'PARCEL',tostring(crystalRun and Workshop.emptierBatch(profile) or DroneConfig.Courier.BatchUnits)..' cargo')
   statTile(row,tileWidth+28,91,tileWidth,'JOB',crystalRun and 'Collect loose ore' or 'Haul to storage')
  elseif role=='Compactor' then
   statTile(row,14,91,tileWidth,'INPUT','2 matching sizes')
   statTile(row,tileWidth+28,91,tileWidth,'OUTPUT','Next size up')
  elseif role=='Dart' then
   statTile(row,14,91,tileWidth,'JOB','Grow rocks')
   statTile(row,tileWidth+28,91,tileWidth,'COOLDOWN',number(stats.growCooldown or 5)..' sec')
  elseif role=='Charger' then
   statTile(row,14,91,tileWidth,'JOB','Dive + impact')
   statTile(row,tileWidth+28,91,tileWidth,'IMPACT',number((stats.miningDPS or 30)*2.4)..' base')
  elseif role=='Orbiter' then
   statTile(row,14,91,tileWidth,'JOB','Orbital strike')
   statTile(row,tileWidth+28,91,tileWidth,'CYCLE','45s cooldown')
  elseif role=='Scrapper' then
   statTile(row,14,91,tileWidth,'JOB','Launch bots')
   statTile(row,tileWidth+28,91,tileWidth,'SWARM','10 seconds')
  elseif DroneCatalog.Types[role] then
   local entry=DroneCatalog.Types[role]
   statTile(row,14,91,tileWidth,'CYCLE',number(entry.Duration)..' sec')
   statTile(row,tileWidth+28,91,tileWidth,'RECOVERY',number(entry.Yield or 1)..'× ore')
  else
   statTile(row,14,91,tileWidth,'MINING',number(stats.miningDPS or 30)..' /s')
   statTile(row,tileWidth+28,91,tileWidth,'COMBAT',number(stats.combatDPS or 12)..' /s')
  end
  statTile(row,14,153,tileWidth,'MAX HULL',number(stats.maxHealth or 80))
  statTile(row,tileWidth+28,153,tileWidth,'FLIGHT',number((stats.maxStep60 or .35)*60)..' studs/s')
  label(row,UDim2.fromOffset(15,211),UDim2.new(1,-30,0,40),DroneCatalog.Types[role] and DroneCatalog.Types[role].Description or Mining.description(role),16,palette.muted)
 end
 local audioY=rosterY+math.ceil(#crew/columns)*276
 local music=button(body,UDim2.fromOffset(3,audioY),UDim2.fromOffset((width-12)/2,44),soundscape.musicMuted and 'Music: off' or 'Music: on',function() soundscape:toggleMusic();openFleet() end,palette.paper)
 music.Name='ToggleMusic'
 local effects=button(body,UDim2.fromOffset((width-12)/2+15,audioY),UDim2.fromOffset((width-12)/2,44),soundscape.effectsMuted and 'Effects: off' or 'Effects: on',function() soundscape:toggleEffects();openFleet() end,palette.paper)
 effects.Name='ToggleEffects'
end
openRunCards=function()
 if not profile then return end
 local l=menu('run','Your current build','Your upgrades stack together until prestige. Find more in packs or buy another stack.','cards');local width=l.bodyWidth-6
 tabs(width,'run')
 if #profile.run.cards==0 then
  U.icon(body,'cards',UDim2.fromOffset(math.max(0,(width-90)/2),84),UDim2.fromOffset(90,90),palette.mineral)
  local title=label(body,UDim2.fromOffset(6,196),UDim2.fromOffset(width-12,38),'Your first upgrade is waiting',26,palette.text,true);title.TextXAlignment=Enum.TextXAlignment.Center
  local detail=label(body,UDim2.fromOffset(12,247),UDim2.fromOffset(width-24,64),(world:GetAttribute('WholeFields') and 'Mine rocks. A full bag cashes out by itself. Open a pack and pick an upgrade. Find it again or buy another stack to make it stronger.' or 'Mine Quartz and sell it at SELL ORE. Open a pack and pick an upgrade. Find it again or buy another stack to make it stronger.'),14,palette.muted);detail.TextXAlignment=Enum.TextXAlignment.Center
  label(body,UDim2.fromOffset(6,334),UDim2.fromOffset(width-12,30),'Visit the Quartz Workshop',16,palette.muted)
 else
  for index,c in ipairs(profile.run.cards) do
   local y=63+(index-1)*166
   local _,tint=CardView.identity(c)
   local row=U.panel(body,UDim2.fromOffset(3,y),UDim2.fromOffset(width,152),tint:Lerp(palette.panel,.42),12)
   label(row,UDim2.fromOffset(16,10),UDim2.new(1,-32,0,26),c.title or 'Run upgrade',20,palette.text,true)
   label(row,UDim2.fromOffset(16,37),UDim2.new(1,-32,0,55),CardView.summary(c),17,palette.text,true)
   label(row,UDim2.fromOffset(16,94),UDim2.new(1,-32,0,46),CardView.terms(c,targetText(c)),16,palette.muted)
  end
 end
end
openPrestige=function()
 if not profile then return end
 local l=menu('prestige','Prestige','','prestige')
 local pre=profile.prestigePreview or {}
 local width=l.bodyWidth-8
 local required=pre.saleRequired or Workshop.PRESTIGE_BASE
 local earnings=pre.earnings or profile.run.quartzEarnings or 0
 local allowed,blocked=availability('Prestige')
 local paid=pending()
 local can=pre.eligible==true and not paid and allowed
 local choices=pre.droneChoices or {}
 local selected=offerUI.prestigeRun==pre.runId and offerUI.prestigeChoice or nil
 local selectedName,confirm
 local marks={}
 local textService=game:GetService('TextService')
 local function heightFor(text,size,bold,availableWidth)
  local font=bold and Enum.Font.SourceSansBold or Enum.Font.SourceSans
  return math.ceil(textService:GetTextSize(text,size,font,Vector2.new(math.max(1,availableWidth),1000)).Y)+4
 end
 local y=4
 label(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,28),'Quartz sold this run',20,palette.text,true)
 label(body,UDim2.fromOffset(4,y+30),UDim2.fromOffset(width,25),comma(earnings)..' / '..comma(required),18,palette.muted,true)
 local track=frame(body,UDim2.fromOffset(4,y+58),UDim2.fromOffset(width,6),palette.paper)
 frame(track,UDim2.fromOffset(0,0),UDim2.fromScale(math.clamp(earnings/math.max(1,required),0,1),1),palette.mineral)
 y+=76
 if #choices>0 then
  local heading='Choose one permanent drone'
  local headingHeight=math.max(28,heightFor(heading,20,true,width))
  label(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,headingHeight),heading,20,palette.text,true)
  y+=headingHeight+6
  local sideBySide=l.short and width>=608
  local rowWidth=sideBySide and math.floor((width-16)/3) or width
  local artSize=sideBySide and 46 or (width<235 and 46 or 58)
  local textX=sideBySide and 8 or artSize+16
  local textWidth=rowWidth-textX-9
  local nameY=sideBySide and artSize+4 or 5
  local jobY=nameY+22
  local tallest=0
  for i,entry in ipairs(choices) do
   local chosen=entry.kind==selected
   if chosen then selectedName=entry.name end
   local jobHeight=heightFor(entry.job,16,false,textWidth)
   local rowHeight=math.max(artSize+8,jobHeight+jobY+2)
   local x=4+(sideBySide and (i-1)*(rowWidth+8) or 0)
   local pick=button(body,UDim2.fromOffset(x,y),UDim2.fromOffset(rowWidth,rowHeight),'',function()
    if not can or actionPending then return end
    selected=entry.kind;selectedName=entry.name
    offerUI.prestigeRun=pre.runId;offerUI.prestigeChoice=entry.kind
    for kind,edge in pairs(marks) do edge.Enabled=kind==selected end
    confirm.Text='Prestige with '..selectedName;enableAction(confirm,true)
   end,palette.paper)
   U.unskin(pick);corner(pick,4)
   local artPosition=sideBySide and UDim2.new(.5,-artSize/2,0,4) or UDim2.fromOffset(5,math.floor((rowHeight-artSize)/2))
   CardView.dronePortrait(pick,artPosition,UDim2.fromOffset(artSize,artSize),entry.kind,palette.mineral)
   local name=label(pick,UDim2.fromOffset(textX,nameY),UDim2.fromOffset(textWidth,22),entry.name,18,palette.text,true)
   local job=label(pick,UDim2.fromOffset(textX,jobY),UDim2.fromOffset(textWidth,jobHeight),entry.job,16,palette.muted)
   if sideBySide then name.TextXAlignment=Enum.TextXAlignment.Center;job.TextXAlignment=Enum.TextXAlignment.Center end
   local edge=U.stroke(pick,Color3.fromRGB(161,237,185),2)
   edge.Enabled=chosen;marks[entry.kind]=edge
   pick.Name='PrestigeDrone'..i;enableAction(pick,can)
   if not sideBySide then y+=rowHeight+6 end
   tallest=math.max(tallest,rowHeight)
  end
  if sideBySide then
   for _,edge in pairs(marks) do edge.Parent.Size=UDim2.fromOffset(rowWidth,tallest) end
   y+=tallest+6
  end
 end
 local bonusBefore=math.floor((pre.miningBonusBefore or 0)*100)
 local bonusAfter=math.floor((pre.miningBonusAfter or .5)*100)
 local bonus=('+%d%% → +%d%% base mining power'):format(bonusBefore,bonusAfter)
 if #choices==0 then bonus='+1 permanent drone · '..bonus end
 local bonusHeight=math.max(25,heightFor(bonus,17,true,width))
 label(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,bonusHeight),bonus,17,Color3.fromRGB(161,237,185),true)
 y+=bonusHeight+5
 frame(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,1),palette.paper)
 y+=5
 local function terms(name,copy,tint)
  local height=heightFor(copy,16,false,width)
  label(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,height),copy,16,tint).Name=name
  y+=height+4
 end
 terms('PrestigeKeep','Keep all '..tostring(pre.fleetBefore or #profile.fleet)..' permanent drones, their traits, stored tools, transport and cleared plots.',palette.text)
 terms('PrestigeReset','Reset balances, all cargo, cards, Stars, run upgrades, pack prices and sale progress.',palette.muted)
 y+=3
 if #choices==0 then
  local reason=paid and 'Choose your paid pack card first.' or ('Sell '..comma(math.max(0,required-earnings))..' more Quartz.')
  label(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,40),reason,17,palette.text,true)
  return
 end
 local waiting=actionPending and actionPending.kind=='Prestige'
 local reason=waiting and 'Starting new run…' or (not pre.eligible and pre.reason) or (not allowed and blocked or (selectedName and 'Prestige with '..selectedName or 'Select a drone'))
 confirm=button(body,UDim2.fromOffset(4,y),UDim2.fromOffset(width,46),reason,function()
  if selected and can and canAct('Prestige') and send('Prestige',{confirm=true,droneType=selected}) then
   confirm.Text='Starting new run…';enableAction(confirm,false)
  end
 end,palette.mineral)
 U.unskin(confirm);corner(confirm,5);confirm.Name='ConfirmPrestige';enableAction(confirm,can and selected~=nil and not waiting)
end
local function openDroneReward(reward,settled)
 local l=menu('reward','Drone unlocked','+25% base mining power','drone')
 CardView.revealDrone(U,body,l.bodyWidth,reward,soundscape,function()
  offerUI.droneReward=nil;modal.Visible=false;modalMode=nil
 end,settled)
end
local refreshSerial=0
local function refreshModal()
 if not modal.Visible then return end
 local savedScroll=body.CanvasPosition;local mode=modalMode
 refreshSerial=refreshSerial+1;local serial=refreshSerial
 if mode=='offer' then if pending() then openOffer() end
 elseif mode=='shop' then openShop()
 elseif mode=='stars' then openStars()
 elseif mode=='prestige' then openPrestige()
 elseif mode=='reward' then
  if not offerUI.droneReward or (modalSize and (viewport()-modalSize).Magnitude<=1) then return end
  openDroneReward(offerUI.droneReward,true)
 elseif mode=='fleet' then openFleet()
 elseif mode=='run' then openRunCards() end
 task.defer(function()
  RunService.Heartbeat:Wait()
  if serial==refreshSerial and modal.Visible and modalMode==mode and body.Parent then
   body.CanvasPosition=Vector2.new(0,math.min(savedScroll.Y,math.max(0,body.AbsoluteCanvasSize.Y-body.AbsoluteWindowSize.Y)))
  end
 end)
end
do
 local lastOffer=nil
 local resourceAccess=''
 local function menuContentKey(p)
  if not p or not p.run then return '' end
  local run=p.run;local values={tostring(run.id),tostring(run.packIndex or 0),tostring(p.nextPackPrice or 0),tostring(p.capacity or 0),tostring(p.pendingTransaction),#(run.cards or {})}
  if modalMode=='shop' then table.insert(values,cargoUnits(p)) end
  for _,key in ipairs(Shops.ORDER) do table.insert(values,Shops.balance(p,key));table.insert(values,tostring(Shops.unlocked(p,key))) end
  table.insert(values,run.stars or 0)
  for _,entry in ipairs(Workshop.STAR_CATALOG) do table.insert(values,Workshop.starLevel(p,entry.id)) end
  for _,c in ipairs(run.cards) do table.insert(values,tostring(c.cardId)..'='..tostring(c.level or 0)) end
  local pre=p.prestigePreview or {}
  for _,key in ipairs({'earnings','wins','eligible','saleRequired','fleetBefore','fleetAfter'}) do table.insert(values,tostring(pre[key])) end
  for i,value in ipairs(values) do values[i]=tostring(value) end
  return table.concat(values,':')
 end
 local function readProfile()
  local raw=player:GetAttribute('MA_Profile');if type(raw)~='string' then return end
  local ok,p=pcall(function() return Http:JSONDecode(raw) end);if not ok or type(p)~='table' or type(p.run)~='table' then return end
  local oldProfile=profile
  local changedRun=profile and profile.run.id~=p.run.id
  soundscape:observeProfile(oldProfile,p)
  profile=p
  if ShopView.shop then ShopView.shop:update(p) end
  if ShopView.stockShop then ShopView.stockShop:update(p) end
  if ShopView.areaShop then ShopView.areaShop:update(p) end
  if ShopView.daily then ShopView.daily:update(p) end
  if ShopView.robux then ShopView.robux:update(p) end
  if ShopView.decor then ShopView.decor:update(p) end
  if pickupView.sales then pickupView.sales:receiveProfile(p) end
  if changedRun then closeFleetInspection(false) end
  local access={p.run.id}
  for _,key in ipairs(Shops.ORDER) do table.insert(access,tostring(Shops.unlocked(p,key))) end
  local accessKey=table.concat(access,':')
  if accessKey~=resourceAccess then
   resourceAccess=accessKey
   for _,record in pairs(resources) do record.dirty=true end
  end
  if actionPending then
   local offer=p.run.pendingOffer
   if changedRun or (actionPending.kind=='ChooseCard' and (not offer or offer.id~=actionPending.offerId)) or (actionPending.kind=='BuyUpgrade' and ((Workshop.find(p,actionPending.upgradeId) or {}).level or 0)>(actionPending.level or 0)) then actionPending=nil end
   if actionPending and actionPending.kind=='BuyStarUpgrade' and Workshop.starLevel(p,actionPending.upgradeId)>actionPending.level then actionPending=nil end
  end
  if changedRun and modalMode=='prestige' then modal.Visible=false end
  local offer=pending()
  if offer and offer.opened~=false and offer.id~=lastOffer then
   lastOffer=offer.id
   if oldProfile then
    closeFleetInspection(false)
    if logisticsView then logisticsView:close() end
    menuStation=nil;openOffer()
   end
  elseif not offer and modalMode=='offer' then
   if not offerUI.completed then
    local claim=offerUI.claim
    if claim and not changedRun and inspectingFleet() and fleetView.choice and offerUI.selectionId==claim.offerId then
     offerUI.completed=claim.offerId;offerUI.claim=nil
     notice.Text='Upgrade installed';noticeUntil=os.clock()+1.8
     refreshFleetInspection()
     fleetView.installed=true;fleetView.title.Text='Upgrade installed'
     task.delay(.70,function()
      if inspectingFleet() and fleetView.installed and offerUI.completed==claim.offerId then closeFleetInspection(false) end
      if modalMode=='offer' and not pending() then modalMode=nil end
     end)
    else
     closeFleetInspection(false);modal.Visible=false;modalMode=nil
    end
   end
  elseif modalMode=='offer' then -- A paid offer is immutable.
   updateOfferControls()
  elseif modalMode=='fleet' or modalMode=='run' then
   local oldMilestone=oldProfile and oldProfile.prestigePreview or {}
   local milestone=p.prestigePreview or {}
   local milestoneChanged=modalMode=='fleet' and (oldMilestone.earnings~=milestone.earnings or oldMilestone.wins~=milestone.wins or oldMilestone.eligible~=milestone.eligible)
   local oldCrew=oldProfile and (oldProfile.activeFleet or oldProfile.fleet) or {};local crew=p.activeFleet or p.fleet
   local crewChanged=#oldCrew~=#crew or (crew[1] and oldCrew[1] and crew[1].id~=oldCrew[1].id)
   if not oldProfile or changedRun or crewChanged or #oldProfile.fleet~=#p.fleet or #oldProfile.run.cards~=#p.run.cards or milestoneChanged then refreshModal() end
  elseif menuContentKey(oldProfile)~=menuContentKey(p) then refreshModal() end
  if inspectingFleet() and not fleetView.installed then refreshFleetInspection() end
 end
 connect(player:GetAttributeChangedSignal('MA_Profile'),readProfile);readProfile()
end
connect(player:GetAttributeChangedSignal('MA_ShowOffer'),function()
 if pending() and not sealedPack() then menuStation=nil;openOffer() end
end)
connect(player:GetAttributeChangedSignal('MA_DroneReward'),function()
 local ok,reward=pcall(Http.JSONDecode,Http,player:GetAttribute('MA_DroneReward') or '')
 if not ok or type(reward)~='table' or not reward.rewardName then return end
 menuStation=nil
 closeFleetInspection(false)
 if logisticsView then logisticsView:close() end
 offerUI.droneReward=reward
 openDroneReward(reward)
end)
connect(player:GetAttributeChangedSignal('MA_Notice'),function()
 notice.Text=tostring(player:GetAttribute('MA_Notice') or '');noticeUntil=os.clock()+5
 if not actionPending or actionPending.kind~='ChooseCard' then actionPending=nil end
 refreshModal()
end)
connect(player.PlayerGui:GetAttributeChangedSignal('MA_OfferReceipt'),function()
 local claim=offerUI.claim
 local raw=player.PlayerGui:GetAttribute('MA_OfferReceipt')
 if not claim or type(raw)~='string' then return end
 local ok,reply=pcall(Http.JSONDecode,Http,raw)
 if not ok or type(reply)~='table' or reply.txId~=claim.txId or reply.runId~=claim.runId or reply.offerId~=claim.offerId then return end
 if reply.status=='rejected' then
  if actionPending==claim then actionPending=nil end
  offerUI.claim=nil;notice.Text=reply.reason or 'Upgrade could not be installed';noticeUntil=os.clock()+5
  updateOfferControls()
 elseif reply.status=='uncertain' then
  notice.Text='Checking your install…';noticeUntil=os.clock()+5
 end
end)

local abilityView=AbilityView.start({interface=U,parent=safeRoot,command=command,droneConfig=DroneConfig,audio=soundscape,profile=function() return profile end,hidden=menusVisible})
local crystalAudio=require(RS.Shared:WaitForChild('CrystalAudio')).new(localFX,soundscape.crystalGroup)
local function sanitize(model)
 for _,v in ipairs(model:GetDescendants()) do
  if v:IsA('LuaSourceContainer') or v:IsA('BillboardGui') or v:IsA('SurfaceGui') then v:Destroy()
  elseif v:IsA('BasePart') then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false
  elseif v:IsA('Beam') or v:IsA('Trail') or v:IsA('ParticleEmitter') or v:IsA('Light') then v.Enabled=false end
 end
end
local function hidePart(part)
 if not hiddenParts[part] then hiddenParts[part]=true;part.LocalTransparencyModifier=1 end
end
local function hideModel(model)
 for _,v in ipairs(model:GetDescendants()) do if v:IsA('BasePart') then hidePart(v) elseif v:IsA('Beam') then v.Enabled=false end end
end
local function localPart(parent,name,pos)
 local p=Instance.new('Part');p.Name=name;p.Size=Vector3.new(.05,.05,.05);p.Position=pos;p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=parent;return p
end
local function createBeam(view,emitter)
 return presentation:createMiningBeam(view,emitter)
end
local function registerDrone(source)
 if drones[source] then return true end
 if not source:IsA('Model') then return false end
 local id=source:GetAttribute('DroneId');local pos=source:GetAttribute('Position');local kind=source:GetAttribute('Type')
 if not id or typeof(pos)~='Vector3' or not colors[kind] or type(source:GetAttribute('Role'))~='string' then return false end
 pendingDroneSources[source]=true
 -- Render from the complete preserved asset, never a partially streamed gameplay model.
 -- The historical drone is a Part body plus its nested emitter; it has no SpecialMesh.
 local cube=source:GetAttribute('CubeDrone')==true
 local template=cube and source or RS:FindFirstChild('Drone') or workspace:FindFirstChild('Drone')
 local mesh=template and template:FindFirstChild('Mesh')
 local templateEmitter=mesh and mesh:FindFirstChild('Emmiter')
 local originalBeam=mesh and mesh:FindFirstChild('Beam')
 if not cube and (not template or not template:IsA('Model') or not mesh or not mesh:IsA('BasePart')
  or not templateEmitter or not templateEmitter:IsA('BasePart') or not mesh:FindFirstChild('Attachment')
  or not mesh:FindFirstChild('WeldConstraint') or not originalBeam
  or not originalBeam:FindFirstChild('InnerBeam') or not originalBeam:FindFirstChild('OuterBeam')) then
  -- Never make a gameplay drone invisible just because the optional presentation asset is unavailable.
  return false
 end
 if not cube and source:GetAttribute('RamielHullAvailable') and not RS:FindFirstChild('RamielHull') then return false end
 if cube then
  -- A cube's parts can arrive a moment after the model itself. Cloning early
  -- used to adopt the tiny invisible emitter as the hull, leaving the drone
  -- permanently invisible while its beam and battery bar kept working. Wait
  -- for the real hull and emitter; the pending list retries.
  local hull=source:FindFirstChild('Hull');local nozzle=source:FindFirstChild('Emmiter')
  if not (hull and hull:IsA('BasePart') and nozzle and nozzle:IsA('BasePart')) then return false end
  -- The modelled body (ReplicatedStorage.DroneMeshes) comes from the server a
  -- moment after start; wait for it (Presentation.Nap.ready) so no drone is
  -- drawn as the old body first. Its arrival retries the pending list.
  if not Presentation.Nap.ready() then return false end
 end
 local clone=template:Clone();if not clone then return false end;clone.Name='View_'..tostring(id);sanitize(clone)
 if cube then
  local hull=clone:FindFirstChild('Hull')
  if not hull or not hull:IsA('BasePart') then clone:Destroy();return false end
  clone.PrimaryPart=hull;hull.Transparency=0
 end
 clone.PrimaryPart=clone.PrimaryPart or clone:FindFirstChild('Mesh') or clone:FindFirstChildWhichIsA('BasePart',true)
 local role=source:GetAttribute('Role')
 local referenceMiner=role=='Striker'
 -- Ramiel and the two gunners keep their original bodies on the Dig Cube
 -- too (owner, Nov 22: "bring back old effects"): Ramiel's glass rig and
 -- charge flare and the guns' slide and recoil need those parts.
 -- Owner, Nov 26: "drones should just be grey cubes. nothign more or less":
 -- no cube keeps an old body any more (DroneNap.plainCube).
 local oldBody=false
 if not cube or oldBody then
  if not referenceMiner then DroneConfig.decorate(clone,role,nil,true) end
  DroneConfig.fitBody(clone,role)
 end
 pendingDroneSources[source]=nil
 local pivot=clone.PrimaryPart or clone:FindFirstChildWhichIsA('BasePart',true);if not pivot then clone:Destroy();pendingDroneSources[source]=true;return false end
 clone.PrimaryPart=pivot;clone.Parent=localFX
 local emitter=clone:FindFirstChild('Emmiter',true) or clone:FindFirstChild('MiningEmitter',true) or clone:FindFirstChild('Emitter',true)
 if not emitter or not emitter:IsA('BasePart') then clone:Destroy();pendingDroneSources[source]=true;return false end
 for _,part in ipairs(clone:GetDescendants()) do
  if part:IsA('BasePart') then
   part.LocalTransparencyModifier=0
   if role~='Ramiel' then part.Reflectance=0 end
  end
 end
 local typeColor=colors[source:GetAttribute('Role')] or colors[source:GetAttribute('Type')]
 emitter.Color=typeColor or emitter.Color
 local cubeLook=nil
 -- The original 1-stud emitter is enclosed by its 2-stud body; a restrained tint stays visible.
 if not cube and referenceMiner then
  local ink=source:GetAttribute('BeamVariant')=='Inkbeam'
  pivot.Color=ink and Color3.fromRGB(22,23,43) or Color3.fromRGB(75,117,175);pivot.Material=Enum.Material.SmoothPlastic;pivot.MaterialVariant=''
  emitter.Color=Color3.fromRGB(42,53,73);emitter.Material=pivot.Material;emitter.MaterialVariant=''
  local panel=localPart(clone,'MinerTopPanel',pivot.Position)
  panel.Size=Vector3.new(pivot.Size.X*.75,.11,pivot.Size.Z*.58);panel.Transparency=0
  panel.Color=ink and Color3.fromRGB(255,224,66) or Color3.fromRGB(231,239,231);panel.Material=Enum.Material.SmoothPlastic
  if ink then panel:SetAttribute('FlatAccentKeep',true) end
  panel.CFrame=pivot.CFrame*CFrame.new(0,pivot.Size.Y*.5+.045,0)
  local optic=localPart(clone,'MiningOptic',pivot.Position)
  optic.Shape=Enum.PartType.Cylinder;optic.Size=Vector3.new(.20,ink and .98 or .82,ink and .98 or .82)
  optic.Transparency=0;optic.Material=Enum.Material.Metal;optic.Color=emitter.Color
  optic.CFrame=pivot.CFrame*CFrame.new(0,-pivot.Size.Y*.5-.07,0)*CFrame.Angles(0,0,math.pi/2)
 elseif cube and not oldBody then
  -- One plain grey cube (Presentation.Nap); its beam keeps the role's colour.
  cubeLook=Presentation.Nap.plainCube(clone,pivot,emitter,Presentation.Fun.rolePrimary and Presentation.Fun.rolePrimary(source:GetAttribute('Role')) or nil)
 elseif typeColor and not clone:GetAttribute('RoleGeometry') then
  pivot.Color=Color3.fromRGB(111,120,123):Lerp(typeColor,.18)
  -- Keep the authored shell/emitter; small case seams make its type readable in flight.
  local trim=localPart(clone,'LowerChassis',pivot.Position);trim.Size=Vector3.new(pivot.Size.X*1.015,.055,pivot.Size.Z*1.015);trim.Transparency=0;trim.Color=Color3.fromRGB(23,35,46);trim.Material=Enum.Material.Metal;trim.CFrame=pivot.CFrame*CFrame.new(0,-pivot.Size.Y*.35,0)
  for _,side in ipairs({-1,1}) do
   local optic=localPart(clone,'TypeOptic',pivot.Position);optic.Size=Vector3.new(pivot.Size.X*.52,.035,.015);optic.Transparency=0;optic.Color=typeColor;optic.Material=Enum.Material.SmoothPlastic;optic.CFrame=pivot.CFrame*CFrame.new(0,-pivot.Size.Y*.24,side*(pivot.Size.Z*.5+.01))
  end
 end
 -- Flat finish (owner, Nov 25): the UI's warm greys, matte, with one element
 -- in the type's colour. A cube body's glowing core keeps its attack colour.
 -- Before the part snapshots below, so hit flashes and debris use the greys.
 if not cube then DroneConfig.flatFinish(clone,role,not (cubeLook and Presentation.Fun.BODIES[role]) and typeColor or nil) end
 hideModel(source)
 local parts={};for _,p in ipairs(clone:GetDescendants()) do if p:IsA('BasePart') then parts[p]=p.Transparency;p:SetAttribute('Rest',p.Transparency) end end -- (Rest: for its printer's hologram, SkyStation.printerHolos)
 for _,child in ipairs(pivot:GetChildren()) do
  if child:IsA('Decal') and child.Face==Enum.NormalId.Front then child:Destroy() end
 end
 local face=Instance.new('Decal');face.Name='Smile';face.Face=Enum.NormalId.Front
 if not cube and role~='Ramiel' and role~='Nomad' then face.Texture='rbxasset://textures/face.png';face.Parent=pivot else face:Destroy() end
 local d={source=source,view=clone,emitter=emitter,pos=pos,velocity=source:GetAttribute('Velocity') or Vector3.zero,
  flightImpulseAt=source:GetAttribute('FlightImpulseAt') or 0,yaw=source:GetAttribute('Yaw') or 0,life=source:GetAttribute('Life'),parts=parts,lastState=source:GetAttribute('State'),beam=createBeam(clone,emitter)}
 d.cubeLook=cubeLook
 d.shotMuzzle=clone:FindFirstChild('ShotMuzzle',true)
 d.specialMotion=SpecialDroneMotion.new(clone,source:GetAttribute('Role'))
 -- (Every drone, the grey cubes too: owner, Nov 29 "drone uis are coming back".)
 d.updateStatus=SpecialDroneMotion.status.draw
 if role=='Ramiel' then d.ramiel=DroneConfig.ramielRig(clone)
 elseif role=='Nomad' then d.nomadProjectors=clone:FindFirstChild('NomadProjectors') end
 drones[source]=d;droneIndex[tostring(id)]=d
 clone:PivotTo(CFrame.new(pos)*CFrame.Angles(0,d.yaw,0))
 if not cube then TacticalHUD.attachHealth(clone,source,typeColor or colors.Blue) end
 presentation:registerDrone(d,workspace:GetServerTimeNow())
 return true
end
local function registerResource(source)
 if resources[source] or not source:IsA('BasePart') then return end
 local id=source:GetAttribute('ResourceId');if not id then return end
 hidePart(source)
 -- Initialize from a complete current snapshot so a late join cannot replay an old break.
 for _,attribute in ipairs({'HP','MaxHP','SpawnAt','ReadyAt','FullSize','FullPosition','Stage','BreakSerial','Kind'}) do
  if source:GetAttribute(attribute)==nil then return end
 end
 local view=source:Clone();view.Name='View_Resource_'..tostring(id)
 for _,v in ipairs(view:GetDescendants()) do if v:IsA('LuaSourceContainer') or v:IsA('BillboardGui') or v:IsA('Beam') or v:IsA('ParticleEmitter') or v:IsA('Light') then v:Destroy() end end
 view.Anchored=true;view.CanCollide=false;view.CanTouch=false;view.CanQuery=false;view.LocalTransparencyModifier=0
 local stoneColor,stoneGradient
 if (source:GetAttribute('Kind')=='Crystal' or source:GetAttribute('Kind')=='Geode') and (source:GetAttribute('BreakSerial') or 0)==0 then
  stoneColor,stoneGradient=RockFinish.apply(view,source.Color)
  if source:GetAttribute('Kind')=='Geode' then stoneColor=stoneColor:Lerp(source.Color,.09);view.Color=stoneColor end
 end
 view.Parent=localFX;hidePart(source)
 if source:GetAttribute('Kind')=='Junk' then
  for _,decal in ipairs(source:GetChildren()) do if decal:IsA('Decal') then hidePart(decal) end end
 end
 resources[source]={source=source,view=view,id=tostring(id),baseColor=source.Color,cutFeedback=source:GetAttribute('ZoneName') and rockDamage.feedback or nil,dirty=true,lastContactAt=source:GetAttribute('CutContactAt') or 0,lastBreakAt=source:GetAttribute('CrystalBreakAt') or 0,visual=Feel.newStagePresentation(source:GetAttribute('Stage') or 0,(source:GetAttribute('BreakSerial') or 0)>0 or (source:GetAttribute('HP') or 1)<=0,workspace:GetServerTimeNow(),source:GetAttribute('StageCount') or 3)}
 resources[source].stoneColor=stoneColor;resources[source].stoneGradient=stoneGradient
 resourceIndex[tostring(id)]=resources[source]
 rockDamage:register(resources[source])
end
local function registerTurret(source)
 if turrets[source] or not source:IsA('Model') or not (source:GetAttribute('Turret') or source:GetAttribute('TurretId')) then return end
 local t=presentation:registerTurret(source,workspace:GetServerTimeNow())
 if t then turrets[source]=t;turretIndex[tostring(source:GetAttribute('TurretId'))]=source;hideModel(source);TacticalHUD.attachHealth(t.view,source,palette.danger,true) end
end
local observed={}
local function observe(source)
 if not source.Parent then return end
 if source:IsA('Decal') then
  local record=resources[source.Parent]
  if record and record.source:GetAttribute('Kind')=='Junk' then
   if not record.view:FindFirstChild(source.Name) then
    local clone=source:Clone();clone.LocalTransparencyModifier=record.view.Transparency;clone.Parent=record.view
   end
   hidePart(source)
  end
 end
 if source:IsA('BasePart') then
  local ancestor=source.Parent
  while ancestor and ancestor~=world do
   if ancestor:IsA('Model') then
    if ancestor:GetAttribute('DroneId') then if registerDrone(ancestor) then hidePart(source) end end
    if ancestor:GetAttribute('Turret') then registerTurret(ancestor);hidePart(source) end
   end
   ancestor=ancestor.Parent
  end
 end
 if source:IsA('Model') and (source:GetAttribute('DroneId') or source.Parent.Name=='Drones') then
  registerDrone(source)
  if not observed[source] then observed[source]=source.AttributeChanged:Connect(function() registerDrone(source) end) end
 elseif source:IsA('BasePart') and (source:GetAttribute('ResourceId') or source.Parent.Name=='Resources' or source.Parent:GetAttribute('FieldId')) then
  registerResource(source)
  if not observed[source] then observed[source]=source.AttributeChanged:Connect(function()
   local record=resources[source]
   if record then
    record.dirty=true
   else registerResource(source) end
  end) end
 elseif source:IsA('BasePart') and source.Parent:IsA('Model') and drones[source.Parent] then hidePart(source)
 end
 if source:IsA('Model') and (source:GetAttribute('Turret') or source:GetAttribute('TurretId') or source.Parent.Name=='Turrets' or source.Parent:GetAttribute('FieldId')) then
  registerTurret(source)
  if not observed[source] then observed[source]=source.AttributeChanged:Connect(function() registerTurret(source) end) end
 end
end
connect(world.DescendantAdded,function(source) task.defer(observe,source) end)
connect(RS.DescendantAdded,function()
 if next(pendingDroneSources) and not templateRetryQueued then
  templateRetryQueued=true;task.defer(function()
   templateRetryQueued=false
   for source in pairs(pendingDroneSources) do if source.Parent then registerDrone(source) else pendingDroneSources[source]=nil end end
  end)
 end
end)
for _,source in ipairs(world:GetDescendants()) do observe(source) end
local function destroyDrone(d)
 droneIndex[tostring(d.source:GetAttribute('DroneId'))]=nil
 if d.healBeam then d.healBeam:Destroy() end
 BeamVFX.destroy(d.healVFX)
 if d.healMuzzle then d.healMuzzle:Destroy() end
 if d.healTarget then d.healTarget:Destroy() end
 presentation:destroyDrone(d)
 if d.glider then d.glider.model:Destroy();d.glider=nil end
 if d.wreck then d.wreck.model:Destroy();d.wreck=nil end
 if Presentation.Nap.Antics then Presentation.Nap.Antics.clear(d) end
 presentation:destroyMiningBeam(d.beam);d.view:Destroy()
end
connect(world.DescendantRemoving,function(source)
 pendingDroneSources[source]=nil
 if drones[source] then destroyDrone(drones[source]);drones[source]=nil end
 if resources[source] then rockDamage.feedback.openings:remove(resources[source]);rockDamage.feedback:forget(resources[source]);rockDamage:remove(resources[source]);resourceIndex[resources[source].id]=nil;resources[source].view:Destroy();resources[source]=nil end
 if turrets[source] then turretIndex[tostring(source:GetAttribute('TurretId'))]=nil;presentation:destroyTurret(turrets[source]);turrets[source]=nil end
 if observed[source] then observed[source]:Disconnect();observed[source]=nil end
 hiddenParts[source]=nil
end)
local function resourceById(id) return resourceIndex[tostring(id)] end
local function renderResource(r,now)
 local s=r.source;local view=r.view
 if r.dirty then
  r.modifiers=s:GetAttribute('RockModifiers') or 0
  local hp=s:GetAttribute('HP')
  if hp and r.lastHP and hp<r.lastHP then r.lastHitAt=now end
  r.lastHP=hp
 end
 -- Mature, unchanged rocks need no repeated attribute reads, trigonometry or
 -- geometry writes. Spawn growth is animated; mining size changes are snaps.
 if r.settled and not r.dirty then return end
 r.dirty=false
 -- Locked fields remain visible destinations; the server still gates mining.
 local full=s:GetAttribute('FullSize') or s.Size
 if type(full)=='number' then full=Vector3.one*full end
 local final=s:GetAttribute('FullPosition') or s.Position
 local spawnAt=s:GetAttribute('SpawnAt') or now-2
 local readyAt=s:GetAttribute('ReadyAt') or spawnAt+2
 local junk=s:GetAttribute('Kind')=='Junk'
 local reference=s:GetAttribute('ReferenceCrystal')==true
 -- The open Mining Away uses the full-size crystal during its readiness delay.
 local growth=1
 if not junk and not reference and not s:GetAttribute('SealedDrop') then
  growth=Feel.growth(now,spawnAt)
  if readyAt-spawnAt~=2 then local g=math.clamp((now-spawnAt)/math.max(.01,readyAt-spawnAt),0,1);growth=1-(1-g)^2 end
 end
 local stageCount=s:GetAttribute('StageCount') or 3
 local authoritativeStage=math.clamp(s:GetAttribute('Stage') or 0,0,stageCount)
 local health=s:GetAttribute('HP') or 1
 local broken=(s:GetAttribute('BreakSerial') or 0)>0 or health<=0
 if (r.cutFeedback or s:GetAttribute('ClusterBlackAt')) and not r.visual.broken then
  if broken then
   local breakAt=s:GetAttribute('CrystalBreakAt') or s:GetAttribute('CutContactAt') or 0
   if breakAt<=0 and s:GetAttribute('ClusterBlackAt') then r.dirty=true;return end
   if breakAt>now or (s:GetAttribute('CrystalBreakAt') or 0)>0 and (s:GetAttribute('BreakSerial') or 0)==0 then r.dirty=true;return end
  elseif authoritativeStage>r.visual.knownStage and s:GetAttribute('CutIsShot') then
   local contact=s:GetAttribute('CutContactAt') or 0
   if contact>now then r.dirty=true;return end
   if contact~=(r.fractureContact or 0) and now-contact<.21 and not CrystalImpactView.reducedMotion() then
    r.fractureContact=contact;r.fractureUntil=now+.045
   end
   if now<(r.fractureUntil or 0) then r.dirty=true;return end
  end
 end
 local healed=s:GetAttribute('RegrowAt') or 0
 if not broken and healed>0 then
  if authoritativeStage<r.visual.knownStage then
   r.visual=Feel.newStagePresentation(authoritativeStage,false,now,stageCount)
  end
  if healed~=(r.lastHeal or 0) and now-healed<.4 then selectorView:heal(view,now) end
  r.lastHeal=healed
 end
 local event=Feel.updateStagePresentation(r.visual,authoritativeStage,broken,now,stageCount)
 local stage=r.visual.stage
 local period=Feel.stageScale(stage,stageCount)
 local cut=s:GetAttribute('CrystalCut')
 local quarry=s:GetAttribute('QuarryCrystal')
 local cutOffset=cut and s:GetAttribute('CrystalCutOffset') or Vector3.zero
 local seed=s:GetAttribute('StageSeed') or 0
 local ground=s:GetAttribute('GroundY')
 if not r.visual.broken then
  view.Transparency=s:GetAttribute('Kind')=='Geode' and not s:GetAttribute('SealedDrop') and .04 or s.Transparency
  local heat=s:GetAttribute('MeltBand') or 0
  local shape=s:GetAttribute('Kind')=='Geode' and 1 or quarry and Feel.quarryStageShape(stage,stageCount)
   or s:GetAttribute('ZoneName') and Feel.crystalStageShape(stage,stageCount) or period
  local displaySize=full*math.max(.005,growth)*shape*(s:GetAttribute('Kind')=='Geode' and Vector3.one or Feel.rockShape(s:GetAttribute('SliceScale'),heat))
  view.Size=displaySize*(r.damageScale or Vector3.one)
  local start=s:GetAttribute('StartPosition') or Vector3.new(final.X,final.Y-2-full.Y/2,final.Z)
  local pos=start:Lerp(final,growth)
  local frame
  if type(ground)=='number' then frame=Feel.groundedRockFrame(pos,displaySize,ground,stage,seed,s:GetAttribute('CubicRock')==false,reference,s:GetAttribute('SteadyCrystal')==true,s:GetAttribute('VariedRockPose')==true)
  else frame=CFrame.new(pos)*CFrame.Angles(0,seed*.01,0) end
  if junk then
   if now<readyAt then
    frame=JunkField.fallPose(now-spawnAt,frame)
    if now<spawnAt then view.Transparency=1 end
   end
  end
  if s:GetAttribute('Kind')=='Geode' and not s:GetAttribute('SealedDrop') then frame=CFrame.new(pos) end
  local dropAt,lands=s:GetAttribute('DropAt'),s:GetAttribute('DropLandsAt')
  if dropAt and lands and now<lands then
   local t=math.clamp((now-dropAt)/(lands-dropAt),0,1)
   local from=s:GetAttribute('DropFrom') or final
   frame=CFrame.new(from:Lerp(frame.Position,t)+Vector3.yAxis*(32*t*(1-t)))*frame.Rotation*CFrame.Angles(0,t*math.pi*2,t*math.pi*2)
  end
  view.CFrame=frame*CFrame.new(displaySize*((r.damageOffset or Vector3.zero)-cutOffset))
  local maxHealth=s:GetAttribute('MaxHP') or 1
  local color=(r.stoneColor or r.baseColor):Lerp(Color3.fromRGB(237,105,46),heat*.11)
  if junk then
   view.Color=color:Lerp(Color3.new(0,0,0),Feel.junkDarkness(health,maxHealth,stage,stageCount))
  else
   if r.cutFeedback then
    r.cutFeedback:shade(r,color,Feel.crystalDarkness(health,maxHealth),now)
   else
    local darkness=Feel.crystalDarkness(health,maxHealth)
    view.Color=color:Lerp(Color3.new(0,0,0),darkness)
    if r.stoneGradient then RockFinish.setDarkness(r.stoneGradient,darkness) end
   end
  end
 else
  if event=='break' and s:GetAttribute('SealedDrop') then
   r.splitSize=full;r.splitPose=r.restPose
  elseif event=='break' and cut then
   if quarry and r.restSize then
    r.splitSize=r.restSize;r.splitPose=r.restPose
   else
    r.splitSize=full*Feel.crystalStageShape(stageCount,stageCount)*Feel.rockShape(s:GetAttribute('SliceScale'),s:GetAttribute('MeltBand'))
    local rest=Feel.groundedRockFrame(final,r.splitSize,ground or final.Y-full.Y*.5+.06,stage,seed,s:GetAttribute('CubicRock')==false,
     reference,s:GetAttribute('SteadyCrystal')==true,s:GetAttribute('VariedRockPose')==true)
    r.splitPose=CFrame.new(rest.Position)*(r.restPose and r.restPose.Rotation or rest.Rotation)*CFrame.new(-r.splitSize*cutOffset)
   end
  end
  view.Transparency=1
  if r.rockOutline then r.rockOutline.Enabled=false end
 end
 if r.stoneGradient then
  RockFinish.setVisibility(r.stoneGradient,view.Transparency)
 elseif junk then
  for _,decal in ipairs(view:GetChildren()) do
   if decal:IsA('Decal') then decal.LocalTransparencyModifier=view.Transparency end
  end
 end
 if not r.visual.broken then
  r.restPose=view.CFrame;r.restSize=view.Size
 end
 if event=='stage' then
  -- The source plays from Crystal.Primary, not the visible union.
  crystalAudio:playCrack(reference and (final-Vector3.yAxis*Feel.ReferenceCrystalPivot) or view.Position)
 end
 rockDamage:update(r,now)
 r.settled=now>=readyAt
 return event
end
local function resolveRenderedTarget(kind,id,allowBreaking)
 if type(id)~='string' or id=='' then return nil end
 if kind=='resource' then
  local r=resourceById(id)
  if r and r.source.Parent and (allowBreaking or ((r.source:GetAttribute('BreakSerial') or 0)==0 and (r.source:GetAttribute('HP') or 0)>0))
   and r.view.Parent and not r.visual.broken then return r.view,r.source,r end
 elseif kind=='turret' then
  for source,t in pairs(turrets) do
   if source.Parent and source:GetAttribute('TurretId')==id and source:GetAttribute('Dead')~=true and (source:GetAttribute('HP') or 0)>0
    and t.view and t.view.Parent then
    -- spawnEye is the original slightly larger visible eye shell around eye.
    local eye=t.view:FindFirstChild('spawnEye',true) or t.eye
    if eye and eye:IsA('BasePart') and eye.Parent and eye.Transparency<.99 then return eye,source,nil end
   end
  end
 end
 return nil
end
local function renderDrone(d,dt,now)
 local previousPosition=d.pos
 local previousVelocity=d.velocity or Vector3.zero
 local s=d.source;local state=s:GetAttribute('State') or 'Follow'
 -- Dead (owner, Dec 8: "your dones should also fall to the ground to
 -- signify you need to reprint"): a dark wreck of it drops from where it was
 -- (before this frame poses it at its printer) and lies there until it is
 -- paid for at the kiosk, then lifts off (SkyStation.wreck). The drone itself
 -- stays hidden at its printer meanwhile, as before.
 do
  local Sky=Shops.SkyStation
  local dead=state=='Destroyed' or state=='Reprinting' or (s:GetAttribute('HP') or 1)<=0
  if not dead then d.aliveSeen=true;d.wrecked=nil
  elseif d.aliveSeen and not d.wreck then
   d.aliveSeen=false;d.wrecked=true
   d.wreck=Sky.wreck(localFX,d.view,true,soundscape)
  end
  local w=d.wreck
  if w then
   local paid=(s:GetAttribute('ReprintAt') or 0)>0 and os.clock()-w.born>1.5
   if not dead or paid or state=='Reprinting' then Sky.clearWreck(w);d.wreck=nil
   else Sky.stepWreck(w,dt) end
  end
 end
 local role=s:GetAttribute('Role')
 local cube=s:GetAttribute('CubeDrone')==true
 local isRamiel=role=='Ramiel'
 local isNomad=role=='Nomad'
 local heavyFlight=(isRamiel or isNomad) and DroneConfig.Prominent[role]
 local referenceMiner=role=='Striker'
 local logical=s:GetAttribute('Position');local goal=s:GetAttribute('Goal') or logical
 if typeof(logical)~='Vector3' or typeof(goal)~='Vector3' then return end
 d.lastState=state
 local life=s:GetAttribute('Life');local maxStep=s:GetAttribute('MaxStep60') or .35
 local mass=s:GetAttribute('FlightMass')
 local impulseAt=s:GetAttribute('FlightImpulseAt') or 0
 if life~=d.life then
  d.life=life;d.pos=logical;d.velocity=s:GetAttribute('Velocity') or Vector3.zero;d.flightImpulseAt=impulseAt
 end
 local motionPaused=s:GetAttribute('MotionPaused')==true
 local dock=state=='Pickup' and role=='Courier' and s:GetAttribute('CourierDock')
 local docking=typeof(dock)=='Vector3'
 local dockYaw=role=='Courier' and s:GetAttribute('CourierDockYaw')
 local stroke=docking and s:GetAttribute('CourierPickupAt')
 local entryVelocity=docking and s:GetAttribute('CourierEntryVelocity')
 local approachTime=docking and s:GetAttribute('CourierApproachTime')
 local returnTurn=docking and s:GetAttribute('CourierReturnTurn')
 local dockClock=now
 if docking then
  local snapshot=s:GetAttribute('SnapshotAt') or now
  if s:GetAttribute('WorkPaused') then dockClock=snapshot
  elseif stroke and approachTime and returnTurn then
   -- A Pickup snapshot can outlive the arc. Follow its exit tangent while
   -- the Deliver snapshot is in flight, with bounded network extrapolation.
   local exitAt=stroke+approachTime+Workshop.courierReturnDuration(returnTurn)
   dockClock=math.min(now,math.max(exitAt,snapshot+.26))
  end
 end
 local pickupAge=stroke and dockClock-stroke
 if docking and not pickupAge then docking=false end
 d.pickupAge=docking and (pickupAge-(approachTime or Workshop.COURIER_CONTACT)+Workshop.COURIER_CONTACT) or nil
 local owner=(referenceMiner or state=='Follow') and Players:GetPlayerByUserId(s:GetAttribute('Owner') or 0)
 local hr=owner and owner.Character and owner.Character:FindFirstChild('HumanoidRootPart')
 if state=='Follow' and not motionPaused and not mass then
  local slot=s:GetAttribute('FormationSlot');local count=s:GetAttribute('FleetCount')
  if hr and slot and count then
   local phaseStep=(s:GetAttribute('PhaseSeed') or maxStep*200)/200
   local height=isNomad and heavyFlight.altitude or world:GetAttribute('FieldToolsEnabled')==false and Feel.quarryFollowHeight(role,now,phaseStep) or nil
   -- (on a swing you are followed as you were a beat ago, Shops.Playthings.lead)
   goal=Feel.followGoal(Shops.Playthings.lead(owner,hr.Position,slot),slot,count,now,phaseStep,isRamiel,height)
  end
 end
 -- Dropping in after you land (Server scene.crewCatchUp; owner, Dec 3,
 -- later): drawn here from DropAt / DropTo so the fall is smooth: down from
 -- DROP.height in DROP.fall seconds, a metal thud, rock bits and a small
 -- camera beat where it hits, a quick shimmy (brushing off), then it follows.
 local dropAt=s:GetAttribute('DropAt') or 0
 local gliding=dropAt>0 and s:GetAttribute('DropGlide')==true
 if not gliding and d.glider then d.glider.pose=nil end
 if gliding then
  -- On a paraglider (Shops 'glide1', SkyStation.GLIDE): it comes in from
  -- high off to one side, weaving and swinging under its wing, and sets
  -- down soft: a puff, a soft clunk, the wing sagging away, a little hop.
  local Sky=Shops.SkyStation
  local G=Sky.GLIDE
  local to=s:GetAttribute('DropTo')
  if typeof(to)~='Vector3' or to==Vector3.zero then to=logical end
  local seed=s:GetAttribute('DropSeed') or 0
  local T=now-dropAt
  local at,u=Sky.glidePath(to,T,seed)
  local ahead=Sky.glidePath(to,T+.12,seed)
  local way=Vector3.new(ahead.X-at.X,0,ahead.Z-at.Z)
  if not d.glider or d.glider.dropAt~=dropAt then
   if d.glider then Sky.stowPara(d.glider) end
   d.glider=Sky.paraglider(localFX,d.cubeLook and (d.cubeLook.accent or d.cubeLook.color) or Color3.fromRGB(110,215,255))
   d.glider.dropAt=dropAt;d.glider.born=now
  end
  local g=d.glider
  if u<1 then
   local open=math.clamp((now-g.born)/.35,0,1)
   open=1+2.2*(open-1)^3+1.2*(open-1)^2 -- (a little past open, then back: the wing fills)
   local swing=G.swing*math.sin(T*2.3+seed*7)*(1-.5*math.max(u,0))
   g.pose={at=at,way=way.Magnitude>.01 and way.Unit or (g.pose and g.pose.way) or Vector3.zAxis,swing=swing,open=open}
  else
   if d.dropSeen~=dropAt then
    d.dropSeen=dropAt
    if T<G.time+.6 then
     local foot=to-Vector3.yAxis*1.4
     soundscape:play('flag_settle',foot,{pitch=1.15,level=1})
     soundscape:play('pack_land',foot,{pitch=1.3,level=.55})
     if not CrystalImpactView.reducedMotion() then
      pcall(function()
       local dig=pickupView.dig
       local color=dig and DigCubeView.rockColorAt(dig.views,foot-Vector3.yAxis) or Color3.fromRGB(150,140,130)
       DigCubeView.rockBits(foot+Vector3.yAxis*.3,color or Color3.fromRGB(150,140,130),5,.8)
      end)
     end
    end
    Sky.stowPara(g)
   end
   g.pose=nil
   -- (a little hop as it lands)
   local b=math.clamp((T-G.time)/.3,0,1)
   at+=Vector3.yAxis*(.35*math.sin(math.pi*b))
  end
  d.pos=at;d.velocity=Vector3.zero;d.flightImpulseAt=impulseAt
 elseif dropAt>0 then
  local DR=Shops.SkyStation.DROP
  local to=s:GetAttribute('DropTo')
  if typeof(to)~='Vector3' or to==Vector3.zero then to=logical end
  local T=now-dropAt
  local u=math.clamp(T/DR.fall,0,1)
  local at=to+Vector3.yAxis*(DR.height*(1-u*u))
  if T>=DR.fall and d.dropSeen~=dropAt then
   d.dropSeen=dropAt
   if T<DR.fall+.6 then
    local foot=to-Vector3.yAxis*1.4
    -- (Owner, Dec 4: "louder ... more impactful": a low, loud clang and a
    -- heavy stone hit, twice the rock thrown twice as hard, a real camera beat.)
    soundscape:play('metal_land',foot,{pitch=.5+math.random()*.12,level=1.7})
    soundscape:play('stone_land',foot,{pitch=.55,level=1.25})
    soundscape:play('breaker_fracture',foot,{pitch=.7,level=.6})
    if not CrystalImpactView.reducedMotion() then
     pcall(function()
      local dig=pickupView.dig
      local color=dig and DigCubeView.rockColorAt(dig.views,foot-Vector3.yAxis) or Color3.fromRGB(150,140,130)
      DigCubeView.rockBits(foot+Vector3.yAxis*.3,color or Color3.fromRGB(150,140,130),22,1.9)
     end)
     if s:GetAttribute('Owner')==player.UserId then cameraBeat('Hit',foot,now,DR.beat or 2.6) end
    end
   end
  end
  -- (it lies where it hit for its own time, then shakes off just before it flies)
  local wake=s:GetAttribute('DropWake') or 0
  local b=T-((wake>0 and wake-dropAt or DR.fall+1)-.55)
  if b>0 and b<.55 then at+=Vector3.new(math.sin(b*46),0,math.cos(b*39))*(.3*math.sin(math.pi*b/.55)) end
  -- (lodged in the ground where it hit; it works itself free in the shimmy)
  if T>=DR.fall then at-=Vector3.yAxis*((DR.lodge or 0)*(1-math.clamp(b/.55,0,1)^2)) end
  d.pos=at;d.velocity=Vector3.zero;d.flightImpulseAt=impulseAt
 elseif state=='Destroyed' or state=='Reprinting' or state=='Docked' then d.pos=logical;d.velocity=Vector3.zero;d.flightImpulseAt=impulseAt
 elseif docking then
  local swoop=typeof(entryVelocity)=='Vector3' and type(dockYaw)=='number'
  local entryOffset=s:GetAttribute('CourierEntryOffset') or Vector3.zero
  local desired,velocity
  if swoop then desired,velocity=Workshop.courierSwoop(dock,dockYaw,entryOffset,entryVelocity,pickupAge,approachTime,returnTurn)
  else
   local height,_,entryWeight=Workshop.courierStroke(pickupAge)
   desired=dock+Vector3.yAxis*height+entryOffset*entryWeight
  end
  if d.lastDock~=dock then
   d.lastDock=dock
   d.dockCorrection=d.pos-desired
   d.dockCorrectionAt=pickupAge
  end
  local correctionTime=math.clamp((pickupAge-d.dockCorrectionAt)/.16,0,1)
  local blend=correctionTime*correctionTime*(3-2*correctionTime)
  d.pos=desired+d.dockCorrection*(1-blend)
  if velocity then
   d.velocity=velocity-d.dockCorrection*(6*correctionTime*(1-correctionTime)/.16)
  elseif dt>0 then d.velocity=(d.pos-previousPosition)/dt end
 elseif not motionPaused and state=='BreakerWindup' and typeof(s:GetAttribute('BreakerLiftTo'))=='Vector3' then
  -- The heavy lift: the same curve the server runs (Feel.heavyLift).
  local liftFrom=s:GetAttribute('BreakerLiftFrom')
  d.pos,d.velocity=Feel.heavyLift(typeof(liftFrom)=='Vector3' and liftFrom or logical,s:GetAttribute('BreakerLiftTo'),
   now-(s:GetAttribute('BreakerPhaseAt') or now),s:GetAttribute('BreakerLiftFor') or 1)
 elseif not motionPaused and (state=='BreakerDive' or state=='BreakerImpact') then
  -- A powered fall accelerates all the way into the surface. Evaluate the
  -- authoritative stroke directly: destination smoothing here brakes before
  -- contact and puts landing effects ahead of the visible weight.
  local impact=s:GetAttribute('BreakerImpact') or goal
  if state=='BreakerDive' then
   d.pos,d.velocity=Feel.powerDive(s:GetAttribute('BreakerDiveStart') or logical,impact,
    now-(s:GetAttribute('BreakerPhaseAt') or now),s:GetAttribute('BreakerDiveDuration') or .28)
  else
   -- The impact plane is a hard stop, followed by the server-owned weight hold.
   d.pos=impact;d.velocity=Vector3.zero
  end
 elseif not motionPaused then
  local workTravel=state=='ToCharge' or state=='Charging' or state=='Deliver' or state=='BreakerDive' or state=='BreakerRecover' or state=='Recover' or state=='Plant' or state=='GrowApproach' or (s:GetAttribute('TargetId') or '')~=''
  local error=logical-d.pos
  local correction=error.Magnitude>5 and error.Unit*math.min((error.Magnitude-5)*.8,maxStep*60*.25) or Vector3.zero
  if mass then
   local response=s:GetAttribute('FlightResponse') or 1
   if impulseAt>(d.flightImpulseAt or 0) then
    local impulse=s:GetAttribute('FlightImpulse')
    -- A late observer initializes from the already kicked snapshot. Current
    -- observers consume each release once, including during a recovery turn.
    if typeof(impulse)=='Vector3' then
     local age=math.max(0,now-impulseAt)
     if age<.32 then d.velocity+=impulse*math.exp(-age*4) end
     d.flightImpulseAt=impulseAt
    end
   end
   local extrapolation=math.clamp(now-(s:GetAttribute('SnapshotAt') or now),0,.13)
   local offset=logical+(s:GetAttribute('Velocity') or Vector3.zero)*extrapolation-d.pos
   local drift=offset.Magnitude
   local reconcile=drift>.32 and offset.Unit*math.min((drift-.32)*2.4,maxStep*60*.34) or nil
   d.pos,d.velocity=Feel.inertialApproach(d.pos,goal,d.velocity,maxStep,dt,s:GetAttribute('FlightWork')==true,
    reconcile,response,mass,s:GetAttribute('FlightSteering'))
  elseif referenceMiner and world:GetAttribute('FieldToolsEnabled')==false then
   d.pos,d.velocity=Feel.inertialApproach(d.pos,goal,d.velocity,maxStep,math.min(dt,.1),workTravel,correction,1.35)
  elseif referenceMiner then d.pos,d.velocity=Feel.referenceFlight(d.pos,goal,maxStep,math.min(dt,.1),correction)
  else
   local response=state=='Collect' and type(dockYaw)=='number' and Workshop.COURIER_APPROACH_RESPONSE or heavyFlight and heavyFlight.response or nil
   d.pos,d.velocity=Feel.inertialApproach(d.pos,goal,d.velocity,maxStep,math.min(dt,.1),workTravel,correction,response)
  end
 end
 if docking and type(dockYaw)=='number' then
  local heading=typeof(entryVelocity)=='Vector3' and Feel.flightYaw(d.pos,d.pos,d.velocity,dockYaw) or dockYaw
  d.yaw=Feel.approachYaw(d.yaw,heading,dt)
 elseif not motionPaused then
  local targetYaw=not mass and referenceMiner and state=='Follow' and Feel.referenceYaw(previousPosition,goal,maxStep,hr and hr.CFrame.LookVector,d.yaw)
   or Feel.flightYaw(d.pos,goal,d.velocity,d.yaw)
  if state=='Collect' and type(dockYaw)=='number' then targetYaw=dockYaw end
  if state=='Mine' and referenceMiner then targetYaw=d.workingYaw or d.yaw;d.workingYaw=targetYaw
  else d.workingYaw=nil end
  if d.shotMuzzle and not DroneConfig.DownwardGunDepth[role] and (state=='Warmup' or state=='SpecialMine' or state=='Recover') then
   local aim=s:GetAttribute('TargetPosition')
   if isNomad then targetYaw=s:GetAttribute('Yaw') or d.yaw
   elseif typeof(aim)=='Vector3' then targetYaw=Feel.levelYaw(d.pos,aim,d.yaw) end
  end
  local difference=math.atan2(math.sin(targetYaw-d.yaw),math.cos(targetYaw-d.yaw))
  d.yaw=d.yaw+difference*Feel.turnAlpha(math.min(dt,.1)*(heavyFlight and heavyFlight.turn or 1))
 end
 local velocity=dt>0 and (d.pos-previousPosition)/dt or Vector3.zero
 local sideVelocity=CFrame.Angles(0,d.yaw,0):VectorToObjectSpace(velocity).X
 local desiredBank=(isRamiel or referenceMiner or state=='Mine' or state=='SpecialMine' or state=='BreakerDive' or state=='BreakerImpact' or state=='Destroyed' or state=='Reprinting' or motionPaused) and 0 or math.clamp(-sideVelocity*.005,-math.rad(3),math.rad(3))
 local desiredPitch=0
 if mass then
  desiredBank=0
  local precision=(cube and state=='Warmup') or (DroneConfig.DownwardGunDepth[role]~=nil and (state=='Warmup' or state=='SpecialMine')) or state=='Mine' or state=='Charging' or state=='Intake' or state=='Press' or state=='Unload'
   or state=='BreakerDive' or state=='BreakerImpact' or state=='Destroyed' or state=='Reprinting' or state=='Docked' or docking
  if not precision and not heavyFlight and not motionPaused and not CrystalImpactView.reducedMotion() then
   local thrust=CFrame.Angles(0,d.yaw,0):VectorToObjectSpace(((d.velocity or Vector3.zero)-previousVelocity)/math.max(dt,1/144))
   if cube then
    -- Cubes lean gently into sustained thrust. The raw acceleration between
    -- snapshots is noisy (wander, separation, catch-up), and leaning on it
    -- directly made the fleet buck constantly, so it is low-pass filtered,
    -- ignored when small, and capped at a few degrees.
    local blend=1-math.exp(-math.min(dt,.1)*2.5)
    d.leanThrust=(d.leanThrust or Vector3.zero):Lerp(thrust,blend)
    local lx,lz=d.leanThrust.X,d.leanThrust.Z
    lx=math.abs(lx)<6 and 0 or lx-math.sign(lx)*6
    lz=math.abs(lz)<6 and 0 or lz-math.sign(lz)*6
    -- Each type leans its own amount (FunFX.MOTION): the Needler banks
    -- hard, the Gridcutter stays flat as a plate, the Charger barely moves.
    local feel=Presentation.Fun.MOTION[role]
    local k=feel and feel.lean or 1
    desiredBank=math.clamp(-lx*.0045*k,-math.rad(6*k),math.rad(6*k))
    desiredPitch=math.clamp(-lz*.0055*k,-math.rad(5*k),math.rad(5*k))
   else
    desiredBank=math.clamp(-thrust.X*.0032,-math.rad(5),math.rad(5))
    desiredPitch=math.clamp(-thrust.Z*.0042,-math.rad(7),math.rad(7))
   end
  else d.leanThrust=nil end
  d.flightPitch=(d.flightPitch or 0)+(desiredPitch-(d.flightPitch or 0))*(1-math.exp(-math.min(dt,.1)*(cube and 3.5 or 9)))
 end
 if not docking then d.lastDock=nil end
 if docking then desiredBank=0 end
 d.bank=(state=='BreakerImpact' or isNomad and (state=='Warmup' or state=='SpecialMine')) and 0
  or (d.bank or 0)+(desiredBank-(d.bank or 0))*(1-math.exp(-math.min(dt,.1)*(cube and 3.5 or 5)))
 local grounded=docking or role=='Courier' and state=='Collect' or heavyFlight or state=='BreakerWindup' or state=='BreakerDive' or state=='BreakerImpact' or (s:GetAttribute('Role')=='Compactor' and (state=='Intake' or state=='Press'))
 local seed=s:GetAttribute('PhaseSeed') or 0
 local hover=cube and not motionPaused and not CrystalImpactView.reducedMotion() and (state=='Follow' or state=='Return' or state=='Idle' or state=='Travel' or state=='Waiting')
 -- A slow, shallow bob; the faster second wave read as jitter and was removed.
 -- Each type floats its own way (FunFX.MOTION): the Bubbler drifts on
 -- a deep slow bob, the Charger hangs heavy, the Needler hovers twitchy.
 local feel=cube and Presentation.Fun.MOTION[role] or nil
 local drift=hover and (feel and (math.sin(now*math.pi*2*feel.hz+seed)*feel.bob+(feel.jitter and math.noise(now*9,seed)*feel.jitter or 0)) or math.sin(now*(.8+seed%7*.07)+seed)*.12) or state=='Thinking' and not motionPaused and not CrystalImpactView.reducedMotion() and math.sin(now*1.6+(s:GetAttribute('PhaseSeed') or 0))*.08 or (mass or referenceMiner or state=='Destroyed' or state=='Reprinting' or motionPaused or grounded) and 0 or math.sin(now*1.6+(s:GetAttribute('PhaseSeed') or 0))*((state=='Mine' or state=='SpecialMine') and .05 or .10)
 -- The server issues one silent recall cue. A short lift and settling nod
 -- communicate the return before the familiar inertial following takes over.
 -- Reading server time makes every observer see the same hop, and late joins
 -- never replay an old recall.
 local recallAt=s:GetAttribute('RecallAt') or -100
 local recallAge=now-recallAt;local hop,recallPitch=0,0
 if not mass and not heavyFlight and not referenceMiner and not motionPaused and (state=='Follow' or state=='Return') and recallAge>=0 and recallAge<.72 then
  local p=recallAge/.72
  hop=math.sin(math.pi*p)^2*.9
  recallPitch=math.sin(2*math.pi*p)*math.rad(7)
 end
 local prominent=DroneConfig.Prominent[role]
 local lift=0
 if prominent and state~='Destroyed' and state~='Reprinting' then
  local distantRole=isRamiel or role=='Orbiter'
  lift=state=='Thinking' and (d.visualLift or 0) or (distantRole or state=='Follow' or state=='Return' or state=='Idle') and prominent.lift or 0
 end
 d.visualLift=(d.visualLift or lift)+(lift-(d.visualLift or lift))*(1-math.exp(-math.min(dt,.1)*(heavyFlight and 1.8 or 5)))
 local ramielRoll=0
 if d.ramiel and not CrystalImpactView.reducedMotion() then
  ramielRoll=d.ramielIdleTurn or 0
  if d.ramielResting~=false then
   ramielRoll=(ramielRoll+.12*math.min(dt,.10))%(2*math.pi)
   d.ramielIdleTurn=ramielRoll
  end
 end
 local visiblePose=CFrame.new(d.pos+Vector3.new(0,drift+hop+d.visualLift,0))*CFrame.Angles(0,d.yaw,0)
  *CFrame.Angles(recallPitch+(d.flightPitch or 0),0,d.bank)*CFrame.Angles(0,ramielRoll,0)
 -- The breaker hangs at the top of its heavy lift, straining, before the drop.
 if state=='BreakerWindup' and not motionPaused and not CrystalImpactView.reducedMotion() then
  local liftFor=s:GetAttribute('BreakerLiftFor') or 0
  local hang=liftFor>0 and math.clamp(((now-(s:GetAttribute('BreakerPhaseAt') or now))/liftFor-Feel.LIFT_RISE)/(1-Feel.LIFT_RISE),0,1) or 0
  if hang>0 then
   visiblePose=visiblePose*CFrame.new(math.noise(now*31,1.3)*.07*hang,math.noise(now*29,4.1)*.05*hang,math.noise(now*33,7.7)*.07*hang)
    *CFrame.Angles(math.noise(now*23,2.2)*.035*hang,0,math.noise(now*21,5.4)*.035*hang)
  end
 end
 local charge,recovery,aim,untilContact,hold=0,nil,nil,nil,nil
 local ramielLatched=false
 local ramielInRange=d.ramiel and BeamVFX.near(visiblePose.Position,d.ramielNeutral and 165 or 185)
 local showRamiel=d.ramiel and (ramielInRange or not d.ramielNeutral)
 if showRamiel then
  d.ramielNeutral=not ramielInRange
  local shot=ramielInRange and d.shotReceipt
  if shot and shot.Parent and (s:GetAttribute('HP') or 0)>0 then
   local started=shot:GetAttribute('StartedAt') or now
   local paused=shot:GetAttribute('PausedAt') or 0
   local effectNow=paused>0 and math.min(now,paused) or now
   local age=effectNow-started
   local windup=math.max(.01,shot:GetAttribute('Windup') or DroneCatalog.Types.Ramiel.Windup)
   local impact=windup+(shot:GetAttribute('Duration') or .06)
   local contactAt=shot:GetAttribute('ContactAt')
   local fireAge=contactAt and now-contactAt
   hold=shot:GetAttribute('BeamHold') or DroneCatalog.Types.Ramiel.BeamHold
   local closeAt=contactAt and contactAt+hold+DroneConfig.RamielCloseTime
   if age>=0 and (closeAt and now<closeAt or not closeAt and age<impact+.29) then
    aim=shot:GetAttribute('ContactPoint') or shot:GetAttribute('Position')
    charge=math.clamp(age/windup,0,1)
    recovery=fireAge and fireAge>=0 and fireAge or nil
    untilContact=recovery and -recovery or math.max(.034,impact-age)
    local settle=math.clamp((charge-.61)/.18,0,1)
    local steadyPose=CFrame.new(d.pos+Vector3.yAxis*d.visualLift)*CFrame.Angles(0,d.yaw,0)
    steadyPose=visiblePose:Lerp(steadyPose,settle*settle*(3-2*settle))
    if recovery then
     if d.ramielFiringShot~=shot then
      d.ramielFiringShot=shot;d.ramielFiringPose=steadyPose
     end
     visiblePose=d.ramielFiringPose:Lerp(visiblePose,DroneConfig.ramielCloseProgress(recovery-hold))
    else
     visiblePose=steadyPose
    end
   elseif closeAt and now>=closeAt and now-closeAt<.16 and d.ramielFiringShot==shot then
    ramielLatched=true
   end
  end
 end
 -- Naps: sway when drowsy, a physics drop and z's asleep, a hop awake (Presentation.Nap).
 local napHeld=false
 if d.cubeLook and d.cubeLook.plain then
  Presentation.Nap.observe(d,s,state,now,soundscape)
  visiblePose,napHeld=Presentation.Nap.pose(d,s,state,visiblePose,logical,now,dt,soundscape)
 end
 -- A drone on a geode's rope strains while the pull is on and is thrown back a
 -- little when it comes out (Presentation.GemNodes).
 if not napHeld and pickupView and pickupView.gemNodes then visiblePose=pickupView.gemNodes:dronePose(s,visiblePose) end
 -- Dizzy after its owner gets off a swing (Shops.Playthings.dronePose).
 if not napHeld then visiblePose=Shops.Playthings.dronePose(s,d,visiblePose,state,Presentation.Nap,soundscape) end
 -- Antics (owner, Dec 8, Presentation.Nap.Antics): a rare bump with a drone
 -- it touches, a sneeze now and then after digging, a hop copying your jump
 -- from your fourth in a row. (Miners carry no cells: no sag.)
 if not napHeld and Presentation.Nap.Antics then
  local Antics=Presentation.Nap.Antics
  local calmNow=not motionPaused and (state=='Follow' or state=='Return' or state=='Idle' or state=='Waiting' or state=='Travel')
  local working=state=='Mine' or state=='SpecialMine'
  if d.anticWorked and not working and calmNow then Antics.workEnded(d,'cube',now);d.anticWorked=nil end
  if working then d.anticWorked=true end
  visiblePose=Antics.pose(d,s:GetAttribute('Owner'),visiblePose,now,dt,soundscape,{calm=calmNow,fx=localFX,reduced=CrystalImpactView.reducedMotion() or state=='Destroyed' or state=='Reprinting'})
 end
 if not napHeld then
  d.view:PivotTo(visiblePose)
  -- (its paraglider over it, on its lines: the glide above)
  local g=d.glider
  if g and g.pose and not g.stowed then
   Shops.SkyStation.posePara(g,CFrame.lookAt(visiblePose.Position,visiblePose.Position+g.pose.way),g.pose.swing,g.pose.open)
  elseif g and not g.pose and not g.stowed then Shops.SkyStation.stowPara(g) end
  if d.cubeLook then Presentation.Nap.stepBody(d.cubeLook,state,dt) end
 end
 if d.cubeLook then
  Presentation.Fun.stepCube(d.cubeLook,velocity.Magnitude,state=='Mine' or state=='Warmup',state=='Destroyed' or state=='Reprinting' or motionPaused,now)
 end
 if d.specialMotion then
  local target=resourceIndex[tostring(s:GetAttribute('TargetId') or '')]
  SpecialDroneMotion.step(d.specialMotion,s,target and target.source,now,dt,d.shotReceipt)
 end
 if showRamiel then
  local resting=charge<=0 and not recovery
  if not resting or not d.ramielResting then
   local reduced=CrystalImpactView.reducedMotion()
   DroneConfig.poseRamiel(d.ramiel,visiblePose,aim,charge,recovery,0,reduced,hold)
   RoleEffectView.ramielCharge(d.ramiel,charge,untilContact,BeamVFX.reduced() or player:GetAttribute('ReducedFlashing')==true,hold,
    d.shotReceipt~=nil and d.shotReceipt:GetAttribute('Dig')==true)
  end
  if ramielLatched then soundscape:play('ramiel_latch',visiblePose.Position) end
  if resting then d.ramielFiringShot=nil;d.ramielFiringPose=nil end
  d.ramielResting=resting
 end
 if role=='Compactor' then
  local oreClock=now-PickupMotion.DELAY
  local grip=s:GetAttribute('PressGripAt') or 0
  if grip>0 and oreClock>=grip and oreClock-grip<.24 and d.pressGripAt~=grip then
   d.pressGripAt=grip
   soundscape:play('parcel_latch',d.emitter.Position,{pitch=.74,level=.82})
   cameraBeat('CompactorGrip',d.emitter.Position,now)
  end
  local at=s:GetAttribute('PressAt') or 0
  if at>0 and now>=at+Workshop.PRESS_CONTACT and now-at<Workshop.PRESS_CONTACT+.18 and d.pressSoundAt~=at then
   d.pressSoundAt=at;soundscape:play('metal_land',d.emitter.Position,{pitch=.84,level=.68})
   cameraBeat('CompactorPress',d.emitter.Position,now)
   presentation.work:burst(d.emitter.Position-Vector3.yAxis*.48,Vector3.yAxis,Color3.fromRGB(255,198,118),12,now)
  end
  local eject=s:GetAttribute('PressEjectAt') or 0
  if eject>0 and oreClock>=eject and oreClock-eject<.25 and d.pressEjectAt~=eject then
   d.pressEjectAt=eject
   local outlet=s:GetAttribute('PressEjectPosition') or d.emitter.Position
   local direction=s:GetAttribute('PressEjectDirection') or Vector3.yAxis
   soundscape:play('parcel_latch',outlet,{pitch=1.12,level=.8})
   cameraBeat('CompactorEject',outlet,now)
   presentation.work:burst(outlet,(direction+Vector3.yAxis*.65).Unit,Color3.fromRGB(255,228,164),12,now)
  end
 end
 local reprintAt=s:GetAttribute('ReprintAt') or 0
 local alive=state~='Destroyed' and state~='Reprinting' and (s:GetAttribute('HP') or 1)>0
 if d.updateStatus then
  d.updateStatus(d,s,state,role,alive,now,CrystalImpactView.reducedMotion(),player:GetAttribute('ReducedFlashing')==true)
 end
 presentation:syncMiningHardware(d,alive)
 -- (Owner, Dec 4: at the Shield Shop "your drones cna fly in the way": no
 -- drone is drawn while its map holds your camera.)
 local overMap=ShopView.areaShop~=nil and ShopView.areaShop:isOpen()
 for part,original in pairs(d.parts) do
  if state=='Destroyed' or overMap then part.Transparency=1
  elseif state=='Reprinting' then part.Transparency=math.max(original,math.clamp((reprintAt-now)/2,0,1))
  elseif not (d.ramiel and part==d.ramiel.core) then part.Transparency=original end
 end
 presentation:renderDrone(d,dt,now)
 local mining=s:GetAttribute('Mining')==true and s:GetAttribute('WorkPaused')~=true
 local attacking=state=='Attack' and s:GetAttribute('Firing')==true and s:GetAttribute('WorkPaused')~=true
 local active=alive and (mining or attacking)
 local charging=alive and state=='Warmup' and not mining and s:GetAttribute('WorkPaused')~=true and (s:GetAttribute('WarmupStart') or 0)>0
 local beam=d.beam
 local kind=state=='Attack' and 'turret' or 'resource'
 local id=s:GetAttribute(kind=='turret' and 'CombatTargetId' or 'TargetId')
 if active and type(id)=='string' and id~='' then beam.lastKey=id;beam.lastKind=kind
 elseif not active and not charging and state~='SpecialMine' and beam.lastKey then id=beam.lastKey;kind=beam.lastKind end
 local part,source,resource=resolveRenderedTarget(kind,id,active and kind=='resource')
 if resource and (active or alive and state=='SpecialMine' and DroneConfig.DownwardGunDepth[role]
  and not motionPaused and s:GetAttribute('WorkPaused')~=true) then resource.lastBeamAt=now end
 if d.shotMuzzle then
  RoleEffectView.aim(d,alive and not motionPaused and s:GetAttribute('WorkPaused')~=true
   and (state=='Warmup' or state=='SpecialMine') and resource or nil,now)
 end
 local procKind=state=='Attack' and 'turret' or 'resource'
 local procId=s:GetAttribute(procKind=='turret' and 'ChainTargetId' or 'ForkTargetId')
 local procUntil=s:GetAttribute(procKind=='turret' and 'ChainUntil' or 'ForkUntil') or 0
 local extra,extraSource
 if active and now<procUntil then
  local branch
  extra,extraSource,branch=resolveRenderedTarget(procKind,procId)
  if branch then branch.lastBeamAt=now end
 end
 local beamSince=state=='Attack' and (s:GetAttribute('ShotAt') or now) or (s:GetAttribute('BeamSince') or now)
 local specialReleaseAt
 if state=='SpecialMine' and source and source:GetAttribute('EffectDrone')==s:GetAttribute('DroneId') then
  local started=source:GetAttribute('EffectStartedAt')
  if started and started>=now-.16 and started<=now then specialReleaseAt=started end
 end
 local breakAt,breakUntil
 -- A final hit retires the gameplay reservation immediately. Its short saved
 -- contact may finish the local fracture sequence while the drone moves on.
 -- Hold the previous visible contact through the split before showing a new
 -- assignment. A save pause, recall, death or hidden mesh clears the contact.
 local finalAt=s:GetAttribute('MineBreakAt') or 0
 local finalUntil=s:GetAttribute('MineBreakUntil') or 0
 if alive and not motionPaused and s:GetAttribute('WorkPaused')~=true and (s:GetAttribute('MineBreakSerial') or 0)>0
  and now>=finalAt and now<math.min(finalUntil,finalAt+.75) then
  local primaryId=s:GetAttribute('MineBreakPrimaryId')
  local finalPart,finalSource,finalResource=resolveRenderedTarget('resource',primaryId,true)
  if finalPart and (not cube or not active or id==primaryId) then
   part,source,resource=finalPart,finalSource,finalResource;id=primaryId;kind='resource';active=true;charging=false
   procId=s:GetAttribute('MineBreakSecondaryId')
   extra,extraSource=resolveRenderedTarget('resource',procId,true)
   beamSince=s:GetAttribute('MineBreakBeamSince') or now;breakAt=finalAt;breakUntil=finalUntil
  end
 end
 local digBeam=false
 if pickupView and pickupView.dig then
  pickupView.dig:droneBeam(s,d.emitter.Position,now,d.cubeLook and (d.cubeLook.accent or d.cubeLook.color))
  if pickupView.gemNodes then pickupView.gemNodes:droneBeam(s,d.emitter.Position,d.view) end
  -- Digging drones use this same mining beam (charge-up, startup, contact)
  -- aimed at a hidden plate on their cut in the Dig Cube.
  local plate=pickupView.dig:beamTarget(s)
  if plate then
   part,source,resource=plate,nil,nil;kind='resource';id='dig:'..tostring(s:GetAttribute('DigOp'))
   extra,extraSource,procId=nil,nil,nil;breakAt,breakUntil=nil,nil
   -- The server's Mining flag needs a field target; a digging drone cuts
   -- under DigMining instead, so that is what switches its beam on.
   active=alive and s:GetAttribute('DigMining')==true and s:GetAttribute('WorkPaused')~=true
   if active then charging=false end
   digBeam=true
  end
 end
 presentation:queueMiningBeam(beam,{alive=alive,active=active,key=id,life=life,dig=digBeam,
  contact=active,
  isMining=kind=='resource',charging=charging,specialReleaseAt=specialReleaseAt,
  warmupStart=s:GetAttribute('WarmupStart') or 0,warmupDuration=s:GetAttribute('WarmupDuration') or .8,mineralColor=resource and resource.baseColor,
  stoneColor=resource and resource.stoneColor,cubeColor=digBeam and Presentation.Fun.rolePrimary and Presentation.Fun.rolePrimary(s:GetAttribute('Role')) or (d.cubeLook and d.cubeLook.color),
  accentColor=d.cubeLook and d.cubeLook.accent or nil,
  -- Dig roles without a laser (shots, slams, volleys, pulses) get no charge or beam VFX.
  noBeam=pickupView and pickupView.dig and (s:GetAttribute('DigOp') or '')~='' and (Presentation.Fun.roleStyle and Presentation.Fun.roleStyle(s:GetAttribute('Role')).kernel~='beam'
   or not Presentation.Fun.roleStyle and s:GetAttribute('MiningStyle')=='None') or nil,
  cube=cube,style=state=='Attack' and 'Cutter' or s:GetAttribute('MiningStyle'),beamVariant=not cube and s:GetAttribute('BeamVariant') or nil,droneType=s:GetAttribute('Type'),droneRole=s:GetAttribute('Role'),paused=s:GetAttribute('MotionPaused')==true or s:GetAttribute('WorkPaused')==true,
  pulseSerial=s:GetAttribute('MinePulseSerial') or 0,pulseAt=s:GetAttribute('MinePulseAt') or 0,pulseKey=s:GetAttribute('MinePulseTargetId'),
  since=beamSince,breakContactAt=breakAt,breakContactUntil=breakUntil,
  part=part,serverSource=source,resource=resource,secondaryPart=extra,secondarySource=extraSource,
  secondaryKey=procId,secondaryColor=state=='Attack' and Color3.fromRGB(255,179,102) or nil},now)

end
-- Every observer draws repair beams between the current rendered emitters.
-- Surface queries rotate through active healers; stale visibility expires.
local healCursor=0
local function renderHealing(now)
 local candidates={}
 for _,d in pairs(drones) do
  local id=d.source:GetAttribute('HealTargetId');local target=type(id)=='string' and droneIndex[id]
  local active=(d.source:GetAttribute('Healing')==true or d.source:GetAttribute('State')=='RepairCharge') and d.source:GetAttribute('MotionPaused')~=true and d.source:GetAttribute('WorkPaused')~=true
   and (d.source:GetAttribute('HP') or 0)>0 and target and (target.source:GetAttribute('HP') or 0)>0
   and d.emitter.Parent and target.emitter.Parent
  if active then table.insert(candidates,{drone=d,target=target})
  else
   if d.healBeam then d.healBeam.Transparency=1 end
   BeamVFX.destroy(d.healVFX);d.healVFX=nil
  end
 end
 table.sort(candidates,function(a,b) return tostring(a.drone.source:GetAttribute('DroneId'))<tostring(b.drone.source:GetAttribute('DroneId')) end)
 local count=#candidates
 for n=1,math.min(4,count) do
  local item=candidates[(healCursor+n-1)%count+1];local d,target=item.drone,item.target
  local from,to=d.emitter.Position,target.emitter.Position
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  local ignore={localFX,world:FindFirstChild('Drones') or d.source}
  for _,owner in ipairs(Players:GetPlayers()) do if owner.Character then table.insert(ignore,owner.Character) end end
  params.FilterDescendantsInstances=ignore;params.IgnoreWater=true
  d.healVisible=(to-from).Magnitude<=16 and not workspace:Raycast(from,to-from,params)
  d.healCheckedAt=now;d.healCheckedTarget=target
 end
 if count>0 then healCursor=(healCursor+math.min(4,count))%count end
 for _,item in ipairs(candidates) do
  local d,target=item.drone,item.target
  if not d.healBeam then d.healBeam=WorkEffects.newCylinder(d.view,'RepairBeam',Color3.fromRGB(141,209,151)) end
  local visible=d.healVisible==true and d.healCheckedTarget==target and now-(d.healCheckedAt or 0)<.2
  local charging=d.source:GetAttribute('State')=='RepairCharge'
  local q=charging and math.clamp((now-(d.source:GetAttribute('RepairChargeAt') or now))/(d.source:GetAttribute('RepairChargeDuration') or .4),0,1) or 1
  if visible then
   d.healVFX=d.healVFX or BeamVFX.new(d.view,'Repair',Color3.fromRGB(141,209,151))
   if d.healVFX then
    d.healBeam.Transparency=1
    BeamVFX.draw(d.healVFX,d.emitter.Position,target.emitter.Position,now,charging and .18+.25*q or 1,charging and q or nil,nil)
   else WorkEffects.drawCylinder(d.healBeam,d.emitter.Position,target.emitter.Position,charging and .01+.014*q or .052,charging and (.8-.35*q) or .12) end
  else d.healBeam.Transparency=1;BeamVFX.hide(d.healVFX,true) end
 end
end

-- (The old green fabric pack drawn here, renderBackpacks, is gone: it sat
-- over the grey pack with the bag's five drawers (Presentation.Helpers) and
-- hid them. Owner, Nov 26: "make sure that the visual backpack is working.
-- it seems pretty obscured".)

local specialMiningFX=DroneFX.new(world,{resolve=function(source) local record=resources[source];return record and record.view end,
 onImpact=function(source,at,kind,depleted,now)
  local size=source:GetAttribute('FullSize') or source.Size
  if type(size)=='number' then size=Vector3.one*size end
  local p=source.Position
  if now-at<.18 and (source:GetAttribute('EffectPausedAt') or 0)<=0 then
   local point=source:GetAttribute('EffectContactPoint') or p+Vector3.yAxis*size.Y*.34
   RoleVisuals.setTime(at)
   RoleVisuals.SpecialistContact(kind,point,source:GetAttribute('EffectContactNormal') or Vector3.yAxis,depleted,soundscape)
   RoleVisuals.setTime(nil)
  end
  if depleted then
   local ground=source:GetAttribute('GroundY') or p.Y-size.Y*.5
   RoleVisuals.Crater(Vector3.new(p.X,ground,p.Z),math.clamp(math.max(size.X,size.Z)*.7+1.5,3,6),'Specialist',at)
  end
 end,
 focus=function() local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart');return hr and hr.Position end})
local laserShowcase=(hubShowcases or (RunService:IsStudio() and world:GetAttribute('HubShowcases')~=false)) and LaserShowcase.new(world,localFX,DroneConfig)
local chargerView=ChargerView.new(world,localFX,CrystalImpactView.reducedMotion)
RunService:BindToRenderStep('MiningAwayWorldPresentation',Enum.RenderPriority.Camera.Value+1,function(dt)
 if hitStop.frozen() then return end
 local now=workspace:GetServerTimeNow()
 for _,r in pairs(resources) do
  if r.dirty then rockDamage.feedback:requestBreakHold(r,now,requestCrystalHold) end
 end
 impactFreeze:beginFrame(os.clock(),dt,CrystalImpactView.reducedMotion())
 local map=world:FindFirstChild('Map')
 local reserve=map and map:FindFirstChild('LiminalReserve')
 local clouds=reserve and reserve:FindFirstChild('CloudBlocks')
 if clouds then
  -- Authored blocks stay at their centers in Edit. Animate locally from a
  -- shared clock so the scenery needs no replicated transform updates.
  for _,cloud in ipairs(clouds:GetChildren()) do
   local center=cloud:GetAttribute('DriftCenter')
   local drift=cloud:GetAttribute('DriftVector')
   local period=cloud:GetAttribute('DriftPeriod')
   if cloud:IsA('BasePart') and center and drift and period and period>0 then
    local phase=(now%period)/period*(2*math.pi)+(cloud:GetAttribute('DriftPhase') or 0)
    cloud.Position=center+drift*math.sin(phase)
   end
  end
 end
 presentation:beginFrame()
 chargerView:update(dt)
 local lowFlash=player:GetAttribute('ReducedFlashing')==true
 local reducedVeins,stillVeins=BeamVFX.reduced(),CrystalImpactView.reducedMotion()
 for _,r in pairs(resources) do
  RockModifierView.clearSelectionFlash(r)
  if impactFreeze:holds(r) then continue end
  local dirty=r.dirty
  local fracture=renderResource(r,now)
  if dirty or (r.nextContactAt and now>=r.nextContactAt) or r.kick or r.chipTail then
   rockDamage.feedback:react(r,now)
  end
  rockDamage.feedback.openings:update(r,now)
  if r.modifiers~=0 or r.modifierFX then RockModifierView.rock(r,now,lowFlash,fracture) end
  if r.stoneGradient then RockFinish.veins(r,now,reducedVeins,stillVeins) end
 end
 rockDamage.feedback:step(now)
 selectorView:updateHealing(now)
 rockDamage:step(now)
 specialMiningFX:step(now,dt)
 for _,t in pairs(turrets) do
  if fieldUnlocked(t.source.Parent) and (t.source:GetAttribute('HP') or 0)>0 then
   t.view.Parent=nil;t.cue.Transparency=1;t.beam.Enabled=false;t.flare.Enabled=false;t.light.Brightness=0
  else
   if not t.view.Parent then t.view.Parent=localFX end
   presentation:renderTurret(t,dt,now)
  end
 end
 local camera=workspace.CurrentCamera
 local avatar=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 local focus=avatar and avatar.Position+Vector3.yAxis
 local cameraPosition=camera and camera.CFrame.Position
 local reveal=cameraPosition and focus and not inspectingFleet()
 -- Visibility self-check. The owner has seen cubes go invisible now and then
 -- and it could not be reproduced offline. Once a second, any cube that is
 -- hidden, see-through, tiny or far from where the server has it writes one
 -- line to the output saying why, so the cause can be read after a playtest.
 local checkVisibility=now>=(presentation.visibilityCheckAt or 0)
 if checkVisibility then presentation.visibilityCheckAt=now+1 end
 if Presentation.Nap.Antics then Presentation.Nap.Antics.watchJumps(now) end
 for _,d in pairs(drones) do
  renderDrone(d,dt,now)
  -- A drone right at the camera hid the dig (recorded Play, Nov 24: as the
  -- camera came down into a pit a cube filled a third of the screen; owner,
  -- Nov 18: "giant white drones"). Within 16 studs of the camera a drone
  -- goes see-through, the nearer the more (most at 7), and comes back as it
  -- moves off. Parts already hidden stay hidden.
  local nearFade=0
  if cameraPosition then
   local away=(d.pos-cameraPosition).Magnitude
   if away<16 then nearFade=math.floor(math.clamp((16-away)/9,0,1)*.85*20+.5)/20 end
  end
  if nearFade~=(d.nearFade or 0) then
   d.nearFade=nearFade
   for _,item in ipairs(d.view:GetDescendants()) do
    if (item:IsA('BasePart') or item:IsA('Decal')) and item.LocalTransparencyModifier<1 then item.LocalTransparencyModifier=nearFade end
   end
  end
  if checkVisibility and d.cubeLook then
   local body=d.cubeLook.shell or d.view.PrimaryPart
   local state=d.source:GetAttribute('State') or '?'
   local reason
   if not d.view.Parent then reason='render model is not in the scene'
   elseif not body or not body.Parent then reason='render model has no hull'
   elseif state=='Destroyed' or state=='Reprinting' then reason='drone is '..state..' (HP '..tostring(d.source:GetAttribute('HP'))..')'
   else
    local opacity=(1-body.Transparency)*(1-body.LocalTransparencyModifier)
    local server=d.source:GetAttribute('Position')
    if opacity<.35 and (d.nearFade or 0)==0 then reason=string.format('hull opacity %.2f (Transparency %.2f, camera fade %.2f)',opacity,body.Transparency,body.LocalTransparencyModifier)
    elseif body.Size.X<.6 then reason=string.format('hull is only %.2f studs wide',body.Size.X)
    elseif typeof(server)=='Vector3' and (body.Position-server).Magnitude>45 then reason=string.format('drawn %.0f studs from its server position',(body.Position-server).Magnitude)
    elseif body.Position.Y<-50 or body.Position.Magnitude>5000 then reason='drawn far outside the map'
    end
   end
   if reason and now-(d.visibilityNotedAt or -100)>=8 then
    d.visibilityNotedAt=now
    warn(string.format('[DroneVisibility] drone %s in state %s: %s',tostring(d.source:GetAttribute('DroneId')),state,reason))
   end
  end
  local rig=d.ramiel
  for part in pairs(d.parts) do
   -- Cubes now fly over the avatar's head all the time; a full fade made them
   -- look invisible. They only thin slightly when they cross the view line.
   -- Ramiel: the closed hull and its animated slices are never both drawn
   -- (owner, Nov 22: the whole pyramid stayed visible over the slab animation).
   if part.Parent then
    if rig and (part==rig.closed and rig.closedShown==false or rig.sliceSet[part] and rig.closedShown~=false) then part.LocalTransparencyModifier=1
    else part.LocalTransparencyModifier=reveal
     and Feel.cameraObstruction(cameraPosition,focus,part.Position,math.min(3,part.Size.Magnitude*.5))*(d.cubeLook and .4 or 1) or 0 end
   end
  end
 end
 pickupView:update(dt,now)
 roleEffectView:step(now,droneIndex,resourceIndex)
 renderHealing(now)
 presentation:flushMiningBeams()
 rockDamage.feedback:applyTints(now)
 do
  local click,flash=selectorView:flashState()
  local draft,width,strength=selectorView:previewState()
  RockModifierView.attackOutlines(resources,cameraPosition,now,lowFlash or stillVeins,
   click or draft,click and flash or strength,not click and width or nil,(player:GetAttribute('MA_SelectorFocus') or ''):match('^[^:]+:(.+)$'),selectorView.hoverId)
 end
 presentation:update(dt,now)
 if laserShowcase then laserShowcase:step(now,dt) end
 if logisticsView then logisticsView:step(now,dt) end
 if toolView then toolView:step(dt,now) end
end)

local evade=button(safeRoot,UDim2.new(1,-136,1,-108),UDim2.fromOffset(118,38),'Evade  [Q]',function() command:FireServer('Evade') end,palette.accent);evade.Visible=false
local testLoadout=button(safeRoot,UDim2.new(1,-252,0,80),UDim2.fromOffset(236,44),'Random loadout · 2–5 [T]',function() if world:FindFirstChild('DigField') then command:FireServer('RoleLoadout',{dig=true}) else command:FireServer('TestLoadout') end end,Color3.fromRGB(139,83,224))
testLoadout.Name='RandomLoadoutTester';testLoadout.Visible=false
-- Testing only, under it: start the join tutorial over, or leave it with
-- every drone back (Server scene.tutorialToggle; owner, Nov 27: "disable the
-- tutorial ... add ui button to enter tutorial to test"). Kept on pickupView
-- (the client script is at Luau's 200-local limit).
pickupView.tutorialTest=button(safeRoot,UDim2.new(1,-252,0,132),UDim2.fromOffset(236,44),'Tutorial',function() command:FireServer('Tutorial') end,Color3.fromRGB(139,83,224))
pickupView.tutorialTest.Name='TutorialTester';pickupView.tutorialTest.Visible=false
local function cargoAction()
 command:FireServer('Sell')
end
local unload=button(safeRoot,UDim2.fromOffset(0,0),UDim2.fromOffset(116,40),'Sell [U]',cargoAction,palette.paper)
unload.Name='ReturnCargo';unload.Visible=false
local enemyHUD=U.panel(safeRoot,UDim2.fromOffset(0,0),UDim2.fromOffset(300,58),palette.panel,12);enemyHUD.Name='SentryHealth';enemyHUD.Visible=false
local enemyTitle=label(enemyHUD,UDim2.fromOffset(12,0),UDim2.new(1,-24,1,0),'PYRAMID SENTRY',12,palette.white,true)
local enemyHealth=frame(enemyHUD,UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.fromRGB(53,55,57));enemyHealth.Name='HealthTrack';enemyHealth.ClipsDescendants=true;enemyHealth.BackgroundTransparency=1;corner(enemyHealth,3)
local enemyFill=frame(enemyHealth,UDim2.fromScale(0,0),UDim2.fromScale(1,1),palette.danger);enemyFill.Name='Fill';corner(enemyFill,3);U.gradient(enemyFill)
enemyTitle.ZIndex=enemyFill.ZIndex+2
local tacticalHUD=TacticalHUD.new({interface=U,root=safeRoot,gui=gui,modal=modal,recall=recall,unload=unload,test=testLoadout,evade=evade,resources=hud,context=context,enemy=enemyHUD,toast=toast,
 resourceOrder=Workshop.RESOURCE_ORDER,resourceNames=Workshop.RESOURCE_NAMES,resourceColors=Workshop.RESOURCE_COLORS,
 cargoText=cargoText,cargoTrack=cargoTrack,profile=function() return profile end,hidden=menusVisible,skin=ShopView.skin,
 -- The bag's sale value and its units grouped by weather mark (plain first).
 bagLoad=Workshop.bagLoad,
 -- The pinned next goal: the cheapest gear you do not have maxed.
 nextGoal=function()
  if not profile then return nil end
  local best,bestPrice
  for _,e in ipairs(Shops.GEAR) do
   local level=Shops.gearLevel(profile,e.id)
   local st=Shops.gearShown(e,profile) and Shops.storeOf(e)
   if st and Shops.storeOpen(st.id,player:GetAttribute('MA_Drones') or 0) and level<Shops.gearMax(e,st.id) and not (e.once and e.give<=Shops.current(profile,e)) then local price=Shops.gearPrice(e,level);if not bestPrice or price<bestPrice then best,bestPrice=e,price end end
  end
  return best and {title=best.title,price=bestPrice,color=Color3.fromRGB(table.unpack(best.color))} or nil
 end,
 packReadyToOpen=function() return packView.openReady end,
 starterReachable=function() return selectorView:canReachStarterPlot() end,
 depotApproach=function(pin)
  local character=player.Character
  local hr=character and character:FindFirstChild('HumanoidRootPart')
  local counter=world:GetAttribute('PackCounterPosition')
  return hr and counter and Mining.onDepotApproach(hr.Position,pin,counter,
   world:GetAttribute('DepotFloorFrame'),world:GetAttribute('DepotFloorSize'))
 end})
-- The HUD's menu row (TacticalHUD menu; owner, Dec 3): what its buttons do.
tacticalHUD.orders=ShopView.orders
tacticalHUD.menuCalls={music=function() soundscape:pressSoundButton() end,
 musicOn=function() return not soundscape.allMuted and not soundscape.musicMuted end,
 bay=function() if not menusVisible() then ShopView.bay:openBay(nil,true) end end,
 daily=function() if ShopView.daily and not menusVisible() then ShopView.daily:open() end end,
 shop=function() if ShopView.robux and not menusVisible() then ShopView.robux:open() end end,
 shopOn=function() for _,t in ipairs(Shops.Robux.TIERS) do if t.product>0 then return true end end;return false end,
 decor=function() if ShopView.decor and (ShopView.decor.building or not menusVisible()) then ShopView.decor:toggleBuilding() end end,
 decorOn=function() return ShopView.decor~=nil and ShopView.decor.building==true end,
 dailyReady=function() return ShopView.daily~=nil and ShopView.daily.ready() end,
 tutorial=function() command:FireServer('Tutorial') end,
 loadout=function() command:FireServer('DefaultLoadout') end,
 tester=function() return player:GetAttribute('MA_TestingEnabled')==true end}
pickupView.sales=SaleView.new({hud=tacticalHUD,player=player,world=world,parent=localFX,gui=safeRoot,
 audio=soundscape,presentation=presentation,reducedMotion=CrystalImpactView.reducedMotion,hidden=menusVisible,
 onCommitted=function(receipt) soundscape:observeSale(receipt) end})
connect(RS.MiningAway:WaitForChild('Sale').OnClientEvent,function(receipt)
 pickupView.sales:receive(receipt)
end)
if profile then pickupView.sales:receiveProfile(profile) end
pickupView.crew=CrewView.new({gui=safeRoot,player=player,world=world,localFX=localFX,command=command,audio=soundscape,
 presentation=presentation,reduced=CrystalImpactView.reducedMotion,hidden=menusVisible,profile=function() return profile end,freeze=hitStop.freeze,
 dig=function() return pickupView.dig end,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+2.5 end})
pickupView.dig=DigCubeView.new({world=world,player=player,command=command,audio=soundscape,crack=crystalAudio,presentation=presentation,freeze=hitStop.freeze,withRole=Presentation.Fun.withRole,styleParticle=Presentation.Fun.styleParticle,lightSwitch=Presentation.Fun.lightSwitch,pitShade=Presentation.Fun.setPitShade,
 beat=cameraBeat,splitBeat=rockDamage.splitBeat,reduced=CrystalImpactView.reducedMotion,impact=rockDamage.feedback,effects=RoleVisuals,gems=RockFinish.Gems,
 vacuum=function() return pickupView.crew:vacuumHeld() end,
 pickups=pickupView,
 bagFull=function() local p=profile;local capacity=p and (p.capacity or 10) or 1e9;return capacity<1e8 and cargoUnits(p)>=capacity end,
 fractures=function(name) local folder=command.Parent:FindFirstChild('CrystalFractures');return folder and folder:FindFirstChild(name) end})
-- (Handed over as data: a closure that captures DigCubeView pushes the
-- client script past Luau's 200-local limit.)
pickupView.digModule=DigCubeView
-- Retired rock stays drawn here until its replacement has streamed in, so
-- no hole to the sky opens at a first dig (Presentation.RockGhost).
do local okGhost,whyGhost=pcall(Presentation.RockGhost.start);if not okGhost then warn('[RockGhost] '..tostring(whyGhost)) end end
-- Buried gems (Presentation.GemNodes): the crystal on each server gem, its
-- cracks and glow by stage, its break and drone beams onto it.
-- Since Nov 27 they are geodes you rope and pull out (net: the rope's
-- commands; mesh: the chip's gradient; flat: the vivid words and tiles of
-- the pull and the ore's label, Nov 28).
pickupView.gemNodes=Presentation.GemNodes.new({gems=RockFinish.Gems,dig=DigCubeView.DigCube,audio=soundscape,freeze=hitStop.freeze,beat=cameraBeat,
 effects=RoleVisuals,reduced=CrystalImpactView.reducedMotion,primary=DigCubeView.primaryColor,parent=localFX,net=command,mesh=Shops.Flat.mesh,flat=Shops.Flat,shops=Shops,
 formula=Presentation.Items.formula,formulaFloat=Presentation.Items.FLOAT})
-- Artifacts (Presentation.Artifacts): the collectible pillars buried in the
-- rock, risen and hovering once dug out, flying to whoever takes one.
task.spawn(function()
 local ok,err=pcall(Presentation.Artifacts.start,{parent=localFX,audio=soundscape,reduced=CrystalImpactView.reducedMotion})
 if not ok then warn('[Artifacts] '..tostring(err)) end
end)
-- Meteors (Presentation.Meteors, MeteorView; Shops.Meteors): the glint, the
-- fall, the impact, the meteorite, the meteor rock, a Comet's or Nebula's
-- hanging chunks (handed to the dig field's piles, pickupView.dig) and the
-- marker beam (Shops.SkyStation's pad star in the meteor's colour).
task.spawn(function()
 local ok,err=pcall(Presentation.Meteors.new,{parent=localFX,player=player,meteors=Shops.Meteors,shops=Shops,flat=Shops.Flat,dig=DigCubeView.DigCube,
  field=pickupView.dig,audio=soundscape,beat=cameraBeat,reduced=CrystalImpactView.reducedMotion,sky=Shops.SkyStation})
 if not ok then warn('[Meteors] '..tostring(err)) end
end)
-- The ore spires: a cluster of giant ore crystals in every ore biome
-- (Presentation.Spires; scenery, the rock under them is never dug).
task.spawn(function()
 -- (The spires stand in this server's biomes: made from its WorldSeed first.)
 local field=world:WaitForChild('DigField',60)
 while field and type(field:GetAttribute('WorldSeed'))~='number' do task.wait(.2) end
 if field then
  pickupView.digModule.DigCube.useBiomes(field:GetAttribute('WorldSeed'))
  -- The biome ground comes off a rendered chunk here, in one frame, once its
  -- rock has arrived (owner, Nov 28: glitches at every first dig).
  task.spawn(function()
   local okGround,whyGround=pcall(Presentation.RockGhost.ground,{dig=pickupView.digModule.DigCube,field=field})
   if not okGround then warn('[RockGhost.ground] '..tostring(whyGround)) end
  end)
  -- Little bits on each biome (grass tufts, boulders, chips, slivers).
  local fine,why=pcall(Presentation.Decor.start,{dig=pickupView.digModule.DigCube,seed=field:GetAttribute('WorldSeed')})
  if not fine then warn('[Decor] '..tostring(why)) end
  -- Forcefield walls on the borders of locked ground, only near you
  -- (Presentation.Border; the server drains health past them).
  -- Each player's own rings (owner, Dec 1: drone count opens them; MA_Rings).
  local borderDig=pickupView.digModule.DigCube
  local rings=player:GetAttribute('MA_Rings')
  if type(rings)=='number' then borderDig.UNLOCKED_ORE=rings end
  local okBorder,whyBorder=pcall(Presentation.Border.start,{dig=borderDig})
  if not okBorder then warn('[Border] '..tostring(whyBorder)) end
  player:GetAttributeChangedSignal('MA_Rings'):Connect(function()
   local open=player:GetAttribute('MA_Rings')
   if type(open)~='number' or open==borderDig.UNLOCKED_ORE then return end
   borderDig.UNLOCKED_ORE=open
   local fine,why=pcall(Presentation.Border.start,{dig=borderDig}) -- (if the biomes were not made yet at the first try)
   if not fine then warn('[Border] '..tostring(why)) end
   fine,why=pcall(Presentation.Border.refresh)
   if not fine then warn('[Border] '..tostring(why)) end
  end)
 end
 -- The rock folk: one floating rock in each zone that gives quests
 -- (Presentation.Rocks, Shops.RockFolk), placed clear of the spires from
 -- the same lists the server uses (not waiting for the spires' meshes).
 if field then
  task.spawn(function()
   local dig=pickupView.digModule.DigCube
   local fine,why=pcall(Presentation.Rocks.start,{dig=dig,spires=Presentation.Spires.Spires.sites(dig),player=player,parent=localFX,audio=soundscape,
    send=function(action,payload) command:FireServer(action,payload) end})
   if not fine then warn('[RockFolk] '..tostring(why)) end
  end)
 end
 local ok,err=pcall(Presentation.Spires.start,{dig=pickupView.digModule.DigCube,gems=RockFinish.Gems})
 if not ok then warn('[Spires] '..tostring(err)) end
end)
RunService:BindToRenderStep('MiningAwaySelling',Enum.RenderPriority.Camera.Value+3,function()
 if hitStop.frozen() then return end
 pickupView.sales:update();pickupView.crew:update();pickupView.dig:update();pickupView.gemNodes:update()
 -- The automation drones and every player's light drone (Presentation.Helpers).
 local helpers=pickupView.helpers
 if helpers==nil then
  local ok,made=pcall(Presentation.Helpers.new,{net=command.Parent,parent=localFX,audio=soundscape,reduced=CrystalImpactView.reducedMotion,
   drop=Shops.SkyStation.DROP,sky=Shops.SkyStation,rockBits=function(foot)
    local dig=pickupView.dig
    local color=dig and DigCubeView.rockColorAt(dig.views,foot-Vector3.yAxis) or Color3.fromRGB(150,140,130)
    DigCubeView.rockBits(foot+Vector3.yAxis*.3,color or Color3.fromRGB(150,140,130),22,1.9)
   end,
   darkness=function() return Presentation.Weather.DARK or 0 end,hulls=Presentation.Nap.HULLS,feel=Feel,nap=Presentation.Nap,dig=pickupView.digModule,mesh=Shops.Flat.mesh,spectrum=Shops.Flat.spectrum,cells=TacticalHUD.BagCells,items=Shops.Items,status=SpecialDroneMotion.status.draw,gemNodes=function() return pickupView.gemNodes end})
  if not ok then warn('[Helpers] '..tostring(made)) end
  helpers=ok and made or false;pickupView.helpers=helpers
  if helpers then Shops.SkyStation.holoSource=function(id) return helpers:hullOf(id) end end
 end
 if helpers then
  -- (nor a helper drone, while the Shield Shop's map holds your camera)
  local away=ShopView.areaShop~=nil and ShopView.areaShop:isOpen()
  if helpers.fx and (helpers.fx.Parent==nil)~=away then helpers.fx.Parent=(not away) and localFX or nil end
  local ok,err=pcall(helpers.update,helpers)
  if not ok and not helpers.warned then helpers.warned=true;warn('[Helpers] '..tostring(err)) end
 end
 do local ok,err=pcall(ShopView.bay.update,ShopView.bay);if not ok and not ShopView.bay.warned then ShopView.bay.warned=true;warn('[Bay] '..tostring(err)) end end
 if ShopView.lab then local ok,err=pcall(ShopView.lab.update,ShopView.lab);if not ok and not ShopView.lab.warned then ShopView.lab.warned=true;warn('[Research] '..tostring(err)) end end
 -- The item loop's loose items and thrown bombs (Presentation.Items, ItemView).
 local items=pickupView.items
 if items==nil then
  local ok,made=pcall(Presentation.Items.new,{parent=localFX,audio=soundscape,items=Shops.Items,droneConfig=DroneConfig,reduced=CrystalImpactView.reducedMotion,
   -- (Yours, taken: it flies into its toolbar square or the BAY button, CrewView catch.)
   taken=function(kind,source,at,color) if pickupView.crew and pickupView.crew.catch then pickupView.crew:catch(kind,source,at,color) end end})
  if not ok then warn('[Items] '..tostring(made)) end
  items=ok and made or false;pickupView.items=items
 end
 if items then
  local ok,err=pcall(items.update,items)
  if not ok and not items.warned then items.warned=true;warn('[Items] '..tostring(err)) end
 end
end)
logisticsView=LogisticsView.start({interface=U,parent=safeRoot,world=world,localFX=localFX,command=command,dock=tacticalHUD.dock,context=context,
 profile=function() return profile end,hidden=function() return modal.Visible or inspectingFleet() end,
 blocks=function(point) return tacticalHUD:blocksPoint(point-game:GetService('GuiService'):GetGuiInset()) end,
 onOpen=function() modal.Visible=false end,onVisibility=syncModalTouch,
 openFleet=openFleet,openCards=openRunCards,
 notify=function(message) notice.Text=message;noticeUntil=os.clock()+5 end})
if world:GetAttribute('FieldToolsEnabled')==true then
 toolView=ToolView.new({interface=U,parent=safeRoot,world=world,localFX=localFX,command=command,
  audio=soundscape,presentation=presentation,hidden=menusVisible,
  blocks=function(point) return tacticalHUD:blocksPoint(point-game:GetService('GuiService'):GetGuiInset()) or (toolView and toolView:blocks(point-game:GetService('GuiService'):GetGuiInset())) end,
  onSelect=function() logisticsView.selected=nil end})
end
local function ownerRoot() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end
local function stationAction(station)
 local kind=station:GetAttribute('Interaction')
 if type(kind)=='string' and kind:sub(1,5)=='Store' then
  return function() ShopView.shop:open(kind:sub(6)) end
 elseif kind=='Bay' then return function() ShopView.bay:openBay(station) end
 elseif kind=='Research' then return function() ShopView.lab:openLab(station) end
 elseif kind=='Stock' then return function() ShopView.stockShop:open() end
 elseif kind=='Decor' then return function() if ShopView.decor then ShopView.decor:open() end end
 elseif kind=='Areas' then return function() ShopView.areaShop:open() end
 elseif kind=='Printer' then return function() logisticsView:toggle() end,'Drone yard','Manage your permanent fleet and transport','Browse'
 elseif kind=='Prestige' then return openPrestige,'Prestige','Keep your drones · gain permanent mining power','Review'
 elseif kind=='Sell' then
  return cargoAction,'Sell ore','Sell your backpack','Sell'
 end
 return nil
end
local lastStationUse=0
local function performStation(station)
 local action=stationAction(station)
 local hr=ownerRoot();local prompt=station:FindFirstChildOfClass('ProximityPrompt')
 if not hr or not prompt or not prompt.Enabled or (hr.Position-station.Position).Magnitude>prompt.MaxActivationDistance+1 then return end
 if menusVisible() then return end
 if action and os.clock()-lastStationUse>.25 then lastStationUse=os.clock();menuStation=station;action() end
end
connect(game:GetService('ProximityPromptService').PromptTriggered,function(prompt,who)
 if (not who or who==player) and prompt.Parent and prompt.Parent:IsA('BasePart') then performStation(prompt.Parent) end
end)
local function requestField(id)
 if menusVisible() then return end
 if logisticsView and logisticsView:dispatchField(id) then return end
 local fields=world:FindFirstChild('Fields')
 if fields then for _,field in ipairs(fields:GetChildren()) do
  if (field:GetAttribute('FieldId') or field:GetAttribute('Tier'))==id then
   command:FireServer('Patch',id)
   return
  end
 end end
end
local commandView=CommandView.new({parent=localFX,resources=resourceIndex,drones=drones,command=command,
 profile=function() return profile end,hidden=function() return menusVisible() or logisticsView.selected~=nil or (toolView and toolView:selected()~=nil) end,
 touchPoint=function()
  local touch=selectorView.touch
  return touch and touch.active and touch.input.Position or nil
 end,
 blocks=function(point) return tacticalHUD:blocksPoint(point-game:GetService('GuiService'):GetGuiInset()) end})
connect(RunService.RenderStepped,function(dt) if not hitStop.frozen() then commandView:update(dt,workspace:GetServerTimeNow()) end end)
connect(gui.Parent:GetAttributeChangedSignal('MA_CommandState'),function()
 local ok,state=pcall(Http.JSONDecode,Http,gui.Parent:GetAttribute('MA_CommandState') or '')
 if not ok or type(state)~='table' then return end
 if selectorView:reply(state) and state.status~='rejected' then return end
 commandView:reply(state)
 soundscape:play(state.status=='rejected' and 'denied' or 'command')
 if state.status=='rejected' then notice.Text=state.reason or '';noticeUntil=os.clock()+2.2 end
end)
local function assignField(target)
 if menusVisible() then return end
 local node=target
 while node and node~=workspace do
  local resourceId=node:GetAttribute('ResourceId')
  if type(resourceId)=='string' and resourceId~='' then
   if node.Parent and node.Parent.Parent and node.Parent.Parent.Name=='CrystalRun' then return end
   local fieldId=node:GetAttribute('FieldId')
   if type(fieldId)=='number' and logisticsView and logisticsView.selected then requestField(fieldId);return end
   commandView:request(resourceId)
   return
  end
  local owner=node:GetAttribute('Owner')
  if owner==player.UserId and node:GetAttribute('DroneId') then return end
  local field=node:GetAttribute('FieldId') or node:GetAttribute('Patch') or node:GetAttribute('Tier')
  if node:GetAttribute('CrystalZone') or (node.Parent and node.Parent.Name=='CrystalRun') then return end
  if type(field)=='number' then requestField(field);return end
  node=node.Parent
 end
end
local mouse=player:GetMouse()
;(function()
 local prompts={}
 local service=game:GetService('ProximityPromptService')
 connect(service.PromptShown,function(prompt) prompts[prompt]=true end)
 connect(service.PromptHidden,function(prompt) prompts[prompt]=nil end)
 local function available()
  if menusVisible() or not profile or UIS:GetFocusedTextBox() or (toolView and toolView:selected()~=nil)
   or (logisticsView and logisticsView.selected~=nil) then return end
  for prompt in pairs(prompts) do
   if prompt.Enabled and prompt:IsDescendantOf(workspace) and prompt.KeyboardKeyCode==Enum.KeyCode.E then return end
  end
  if selectorView.draft then
   if not selectorView.pending then return 'Confirm plot' end
  end
 end
 pickupView.pickupFocus=function()
  return available()=='Pick up' and selectorView.pickupId or nil
 end
 local interaction,lastActionAt
 local function showAction(action)
  local target,point,height,existing
  if action=='Confirm plot' and selectorView.draft then
   point=selectorView.draft.point
  elseif action=='Open geode' and selectorView.ready then
   local r=selectorView.ready
   target=r.shellModel or r.view;point=r.view.Position;height=r.view.Size.Y
  elseif action=='Pick up' then
   local r=pickupView.byId[selectorView.pickupId]
   if r then target=r.view;point=r.view.Position;height=r.view.Size.Y;existing=true end
  end
  local input=UIS:GetLastInputType()
  local key=input==Enum.UserInputType.Touch and 'Tap' or input.Name:match('^Gamepad') and 'X' or 'E'
  interaction:show(action,target,point,height,key,existing)
 end
 selectorView.performFieldAction=function()
  local action=available()
  if not action then return false end
  if lastActionAt and os.clock()-lastActionAt<.3 then return true end
  showAction(action);interaction:select();lastActionAt=os.clock()
  if action=='Confirm plot' then return selectorView:confirm() end
  if action=='Open geode' then
   command:FireServer('OpenResource',{resourceId=selectorView.ready.id,runId=profile.run.id});return true
  end
  if action=='Pick up' then
   command:FireServer('PickupOre',selectorView.pickupId);return true
  end
  return false
 end
 interaction=SelectorView.Interaction.new(gui,localFX,selectorView.performFieldAction)
 rockDamage.feedback.openings.dronePositions=function(owner)
  local list={}
  for _,d in pairs(drones) do
   if d.pos and d.source and d.source:GetAttribute('Owner')==owner then list[#list+1]=d.pos end
  end
  return list
 end
 -- Sealed geodes: no prompt. Hovering outlines the geode; clicks and taps crack it.
 local function pointerPoint()
  local camera=workspace.CurrentCamera;if not camera then return nil end
  local input=UIS:GetLastInputType()
  if input==Enum.UserInputType.Touch or input.Name:match('^Gamepad') then return camera.ViewportSize*.5 end
  return UIS:GetMouseLocation()-game:GetService('GuiService'):GetGuiInset()
 end
 selectorView.crackGeode=function(point)
  if menusVisible() or not profile or not profile.run then return false end
  local r=selectorView:geodeAt(resources,point or pointerPoint())
  if not r then return false end
  command:FireServer('OpenResource',{resourceId=r.id,runId=profile.run.id})
  local openings=rockDamage.feedback and rockDamage.feedback.openings
  if openings and openings.tap then openings:tap(r,workspace:GetServerTimeNow()) end
  return true
 end
 connect(RunService.RenderStepped,function()
  local action=available();showAction(action)
  if not action then
   local hovered=not menusVisible() and profile and selectorView:geodeAt(resources,pointerPoint())
   interaction:hover(hovered and (hovered.shellModel or hovered.view) or nil)
  end
 end)

end)()
connect(RunService.RenderStepped,function(dt)
 local input=UIS:GetLastInputType()
 local camera=workspace.CurrentCamera
 local ray
 if camera and input.Name:match('^Gamepad') then
  ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
 elseif camera and input~=Enum.UserInputType.Touch and not tacticalHUD:blocksPoint(UIS:GetMouseLocation()) then
  ray=mouse.UnitRay
 end
 selectorView:step(dt,ray)
end)
connect(UIS.TouchTapInWorld,function(position,processed)
 if processed or menusVisible() or tacticalHUD:blocksPoint(position) then return end
 if toolView and toolView:click(position) then return end
 local camera=workspace.CurrentCamera;if not camera then return end
 if pickupView.crew and pickupView.crew:click() then return end
 if selectorView.crackGeode and selectorView.crackGeode(Vector2.new(position.X,position.Y)) then return end
 local ray=camera:ScreenPointToRay(position.X,position.Y)
 if selectorView:aimPreview(ray) then return end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={localFX,player.Character}
 local hit=workspace:Raycast(ray.Origin,ray.Direction*500,params)
 if hit then assignField(hit.Instance) end
end)
connect(UIS.InputBegan,function(input,processed)
 if inspectingFleet() then
  local key=input.KeyCode
  if key==Enum.KeyCode.Escape or key==Enum.KeyCode.ButtonB then closeFleetInspection(true)
  elseif key==Enum.KeyCode.Left then fleetView:cycle(-1)
  elseif key==Enum.KeyCode.Right then fleetView:cycle(1) end
  return
 end
 if toolView and toolView:input(input,processed) then return end
 if input.KeyCode==Enum.KeyCode.Escape and logisticsView:isOpen() then logisticsView:close();return end
 if input.KeyCode==Enum.KeyCode.Escape and modal.Visible then modal.Visible=false;return end
 if input.KeyCode==Enum.KeyCode.Escape and selectorView:cancelPreview() then return end
 if processed or UIS:GetFocusedTextBox() then return end
 if input.UserInputType==Enum.UserInputType.Touch then
  if pickupView.crew and pickupView.crew:press(input.Position) then return end
  if selectorView.touch then selectorView.touch.active=false
  elseif not menusVisible() then selectorView.touch={input=input,start=input.Position,active=true} end
  return
 end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then
  local point=UIS:GetMouseLocation()
  if not tacticalHUD:blocksPoint(point-game:GetService('GuiService'):GetGuiInset()) then
   -- The dig toolbar's shovel in hand: click to dig; with the Javelin Shovel, hold to draw it back, let go to throw (CrewView).
   if pickupView.crew and pickupView.crew:press() then return end
   if selectorView.crackGeode and selectorView.crackGeode(point-game:GetService('GuiService'):GetGuiInset()) then return end
   if selectorView:aimPreview(mouse.UnitRay) then return end
   commandView:beginDrag();assignField(mouse.Target)
  end
  return
 end
 local key=input.KeyCode
 if menusVisible() and not modal.Visible then return end
 -- (E tethers a gem while its prompt shows: GemTether, MA_TetherReady; it
 -- ropes and pulls a geode while its chip shows: GemNodeView, MA_RopeReady.)
 if key==Enum.KeyCode.E and (player:GetAttribute('MA_TetherReady')==true or player:GetAttribute('MA_RopeReady')==true) then return end
 if (key==Enum.KeyCode.E or key==Enum.KeyCode.ButtonX) and selectorView.performFieldAction() then return end
 if (key==Enum.KeyCode.E or key==Enum.KeyCode.ButtonR1) and selectorView.crackGeode and selectorView.crackGeode() then return end
 if key==Enum.KeyCode.Escape and modal.Visible then modal.Visible=false
 -- (Not F: F is a crew ability key in CrewView, and a stray F cleared orders.)
 elseif not modal.Visible and (key==Enum.KeyCode.R or key==Enum.KeyCode.ButtonB) then
  local cancelled=selectorView:cancelPreview()
  if (not cancelled or key~=Enum.KeyCode.ButtonB) and not logisticsView:recall() then command:FireServer('Recall') end
 elseif not modal.Visible and key==Enum.KeyCode.U then cargoAction()
 -- (Dec 6 playthrough: L said "Fill storage before launching" by a sell
 -- counter, C cycled carriers and Q fired an Evade that does nothing: the
 -- orbital launch and the turrets are gone, so are their keys.)
 elseif not modal.Visible and (key==Enum.KeyCode.T or key==Enum.KeyCode.ButtonY) and player:GetAttribute('MA_TestingEnabled')==true then
  -- In the Dig Cube, T gives a small random dig crew (and names it).
  if world:FindFirstChild('DigField') then command:FireServer('RoleLoadout',{dig=true}) else command:FireServer('TestLoadout') end
 elseif key==Enum.KeyCode.ButtonR1 and not menusVisible() then
  local camera=workspace.CurrentCamera
  if camera then local ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2);if selectorView:aimPreview(ray) then return end;local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={localFX,player.Character};local hit=workspace:Raycast(ray.Origin,ray.Direction*500,params);if hit then assignField(hit.Instance) end end
 elseif not modal.Visible then
  -- Number keys belong to the custom tool hotbar. Field commands use rocks.
 end
end)
connect(UIS.InputChanged,function(input)
 local touch=selectorView.touch
 if touch and touch.input==input and (input.Position-touch.start).Magnitude>14 then touch.active=false end
end)
connect(UIS.InputEnded,function(input)
 if selectorView.touch and selectorView.touch.input==input then selectorView.touch=nil end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then commandView:endDrag() end
 if (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) and pickupView.crew then pickupView.crew:release() end
end)
selectorView.hudClock=0
selectorView.availabilitySignature=''
connect(RunService.Heartbeat,function(dt)
 selectorView.hudClock+=dt;if selectorView.hudClock<.2 then return end;selectorView.hudClock=0
 local view=viewport();local l=currentLayout();local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 -- (Dec 1, HUD pass: the old CREW screen sat on top of the sound button,
 -- its arrows did not cycle and it is off the flat style; the Drone Bay and
 -- the card's drone list cover it. Hidden, not removed.)
 fleetButton.Visible=false
 if ShopView.bay.launcher then ShopView.bay.launcher.Visible=profile~=nil and not menusVisible() end
 fleetButton.Position=UDim2.new(1,-76,0,view.X<680 and 64 or 16)
 if inspectingFleet() and not fleetView.installed then refreshFleetInspection() end
 if packView.counter and profile then
  local offer=pending()
  packView.counter.ActionText=offer and (offer.opened==false and 'Find your crate' or 'Choose card') or 'Buy pack'
  packView.counter.ObjectText=offer and 'Pack Counter' or (comma(profile.nextPackPrice or 20)..' Quartz')
 end
 if menuStation then
  local hr=ownerRoot();local prompt=menuStation:FindFirstChildOfClass('ProximityPrompt')
  if not menuStation.Parent or not hr or not prompt or (hr.Position-menuStation.Position).Magnitude>prompt.MaxActivationDistance+3 then
   if modalMode~='offer' then modal.Visible=false end
   logisticsView:close();menuStation=nil
  end
 end
 recall.Position=UDim2.fromOffset(l.recallX,l.recallY);evade.Position=UDim2.fromOffset(l.evadeX,l.evadeY)
 recall.Size=UDim2.fromOffset(l.recallWidth,44);evade.Size=recall.Size
 recall.Text=touch and 'Recall' or 'Recall [R]';recall.Visible=not menusVisible()
 local testWidth=math.min(236,view.X-86)
 testLoadout.Size=UDim2.fromOffset(testWidth,44);testLoadout.Position=UDim2.fromOffset(view.X-testWidth-(view.X<680 and 80 or 16),(view.X<680 or l.short) and 72 or 80)
 testLoadout.Text=world:FindFirstChild('DigField') and (touch and 'Random dig crew' or 'Random dig crew [T]') or (touch and 'Random loadout · 2–5' or 'Random loadout · 2–5 [T]')
 testLoadout.Visible=player:GetAttribute('MA_TestingEnabled')==true and not menusVisible()
 pickupView.tutorialTest.Size=UDim2.fromOffset(112,28);pickupView.tutorialTest.Position=testLoadout.Position+UDim2.fromOffset(testLoadout.Size.X.Offset-112,52);pickupView.tutorialTest.TextSize=13
 pickupView.tutorialTest.Text=player:GetAttribute('MA_TutorialTest')==true and 'Leave tutorial' or 'Tutorial'
 pickupView.tutorialTest.Visible=false -- (Dec 3: HELP on the HUD's menu row.)
 if modal.Visible and (not modalSize or (modalSize-view).Magnitude>1) then refreshModal() end
 if modal.Visible and (modalMode=='offer' or modalMode=='prestige' or modalMode=='shop' or modalMode=='stars') then
  local action=modalMode=='offer' and 'ChooseCard' or modalMode=='shop' and 'BuyUpgrade' or modalMode=='stars' and 'BuyStarUpgrade' or 'Prestige'
  local allowed,reason=availability(action);local signature=modalMode..':'..tostring(allowed)..':'..reason
  if signature~=selectorView.availabilitySignature then selectorView.availabilitySignature=signature;if modalMode=='offer' then updateOfferControls() else refreshModal() end end
 end
 if actionPending and os.clock()-actionPending.at>10 and not (profile and profile.pendingTransaction) then
  if actionPending==offerUI.claim then offerUI.claim=nil end
  actionPending=nil;notice.Text='Still waiting for confirmation. You can retry.';noticeUntil=os.clock()+5;refreshModal()
 end
 if os.clock()>noticeUntil then notice.Text='' end
 local status=tostring(player:GetAttribute('MA_SaveStatus') or 'Loading'):lower()
 if status:find('preview') then saveLabel.Text=l.hudWidth<310 and 'UNSAVED PREVIEW' or 'PREVIEW · NOT SAVED'
 elseif status:find('loading') then saveLabel.Text='CONNECTING'
 elseif status:find('unavailable') then saveLabel.Text='PROFILE UNAVAILABLE'
 elseif status:find('saved') then saveLabel.Text='CREDITS · AUTOSAVED'
 else saveLabel.Text='SAVE PAUSED' end
 saveLabel.TextSize=12;saveLabel.Position=UDim2.new(1,-180,1,-24);saveLabel.Size=UDim2.fromOffset(168,20);saveLabel.TextXAlignment=Enum.TextXAlignment.Right
 saveLabel.Visible=not menusVisible() and (status:find('preview')~=nil or not status:find('saved'))
 saveLabel.TextColor3=status:find('preview') and Color3.fromRGB(255,211,96) or palette.muted
 if profile and profile.run then
  local amount=cargoUnits(profile);local capacity=profile.capacity or 10
  -- While a plot is dug the bag has no limit (one payout when it is done): show the haul alone.
  -- (Once the HUD has the count in its bar it alone writes it, rolling it
  -- frame by frame; written here too it flickered between two values.)
  if cargoText.Parent and cargoText.Parent.Name=='Resources' then cargoText.Text=capacity>=1e8 and comma(amount) or string.format('%s/%s',comma(amount),comma(capacity)) end
  cargoFill.Size=UDim2.fromScale(math.clamp(amount/math.max(1,capacity),0,1),1)
  cargoFill.BackgroundColor3=amount>=capacity and palette.accent or palette.mineral

 end
 local ownActive=false;local reprints={};local now=workspace:GetServerTimeNow()
 for source in pairs(drones) do
  if source:GetAttribute('Owner')==player.UserId then
   local state=source:GetAttribute('State');if state=='Attack' then ownActive=true end
   local at=source:GetAttribute('ReprintAt') or 0
   if at>now then table.insert(reprints,string.format('%s reprinting: %ds',source:GetAttribute('DroneName') or source:GetAttribute('Name') or 'Drone',math.ceil(at-now))) end
  end
 end
 evade.Visible=ownActive and not menusVisible();evade.Text=touch and 'Evade shot' or 'Evade [Q]'
 soundscape:setContext(ownActive,menusVisible())
 soundscape:observeMining(world,ownerRoot(),drones,resourceIndex,player.UserId,now)
 hud.Visible=not menusVisible() and not (l.short and ownActive)
 if not ownActive and (l.mobile or touch) and not l.actionAtTop then recall.Position=UDim2.fromOffset((view.X-l.recallWidth)/2,l.recallY) end
 if #reprints>0 and os.clock()>noticeUntil then notice.Text=#reprints>2 and tostring(#reprints)..' drones reprinting' or table.concat(reprints,' · ') end -- (reprints cost money since Dec 3: not "for free")
 local hr=ownerRoot();local nearestEnemy,dist=nil,65
 if hr then for turret in pairs(turrets) do if turret.Parent then
  local hp=turret:GetAttribute('HP') or 0;local rootPart=turret.PrimaryPart or turret:FindFirstChildWhichIsA('BasePart',true)
  local n=rootPart and (rootPart.Position-hr.Position).Magnitude or math.huge
  if not fieldUnlocked(turret.Parent) and hp>0 and n<dist then nearestEnemy=turret;dist=n end
 end end end
 enemyHUD.Visible=nearestEnemy~=nil and ownActive and not menusVisible()
 local enemyWidth=math.min(300,view.X-24)
 enemyHUD.Size=UDim2.fromOffset(enemyWidth,58)
 enemyHUD.Position=(l.short or view.X<680) and UDim2.fromOffset(l.hudX,l.short and l.hudY or l.objectiveY) or UDim2.fromOffset(view.X-enemyWidth-16,12)
 if nearestEnemy then
  local hp=nearestEnemy:GetAttribute('HP') or 0;local maxHP=nearestEnemy:GetAttribute('MaxHP') or 1
  local charging=nearestEnemy:GetAttribute('Telegraph')
  enemyFill.Size=UDim2.fromScale(math.clamp(hp/math.max(1,maxHP),0,1),1)
  enemyTitle.Text=charging and (touch and 'CHARGING · EVADE NOW' or 'CHARGING · EVADE [Q]') or string.format('PYRAMID SENTRY  %d / %d',math.ceil(hp),maxHP)
  enemyTitle.TextColor3=charging and Color3.fromRGB(255,195,195) or palette.white
 end
 local toastWidth=math.min(420,view.X-24)
 if l.short then toastWidth=l.hudWidth end
 toast.Size=UDim2.fromOffset(toastWidth,50)
 -- (Blind playtest, Dec 10: through the intro the mission card hangs where
 -- the notice is said, and "Too deep for now" was said behind it. The
 -- notice drops under the card while there is one.)
 local introStep=player:GetAttribute('MA_Tutorial')
 local underMission=(type(introStep)=='number' and introStep>=2) and 92 or 0
 toast.Position=UDim2.fromOffset((view.X-toastWidth)/2,(view.X>=1100 and 12 or (l.objectiveY+(enemyHUD.Visible and 66 or 0)))+underMission)
 toast.Visible=notice.Text~='' and not menusVisible() and not (l.short and ownActive)
 if l.short then toast.Position=UDim2.fromOffset(l.hudX,l.hudY);if toast.Visible then hud.Visible=false end end
 if modal.Visible and notice.Text~='' and noticeUntil>os.clock() then
  modalSubtitle.Text=notice.Text;modalSubtitle.TextColor3=(modalMode=='offer' or modalMode=='pack') and palette.white or palette.text
 else modalSubtitle.Text=normalSubtitle;modalSubtitle.TextColor3=(modalMode=='offer' or modalMode=='pack') and Color3.fromRGB(202,209,231) or palette.muted end
 tacticalHUD:update(view,world,ownActive)
 unload.Text=touch and 'Sell ore' or 'Sell ore [U]'
 logisticsView:update(view,ownActive)
end)
connect(workspace:GetPropertyChangedSignal('CurrentCamera'),refreshModal)
connect(gui.Destroying,function()
 local controls=player.PlayerGui:FindFirstChild('TouchGui');if controls and previousTouchEnabled~=nil then controls.Enabled=previousTouchEnabled end
 fleetView:destroy();packView:destroy();commandView:destroy();selectorView:destroy();pickupView:destroy();rockDamage:destroy();roleEffectView:destroy();impactConnection:Disconnect()
 specialMiningFX:destroy();if laserShowcase then laserShowcase:destroy() end;logisticsView:destroy();chargerView:destroy()
 RunService:UnbindFromRenderStep('MiningAwayWorldPresentation')
 RunService:UnbindFromRenderStep('MiningAwaySelling')
 if celestialRain then celestialRain:destroy() end
 rockDamage.feedback:destroy()
 for _,record in pairs(orbitalBurns) do record.connection:Disconnect() end
 orbitalBurns={}
 for source in pairs(roleAudio) do soundscape:stopLoop(source) end;roleAudio={}
 RunService:UnbindFromRenderStep('MiningAwayInitialView');RunService:UnbindFromRenderStep('MiningAwayCameraRestore');RunService:UnbindFromRenderStep('MiningAwayCameraFeedback')
 if shakeCamera and workspace.CurrentCamera==shakeCamera then shakeCamera.CFrame=shakeCamera.CFrame*previousShake:Inverse() end
 abilityView.destroy()
 if toolView then toolView:destroy() end
 tacticalHUD:destroy()
 crystalAudio:destroy()
 soundscape:destroy()
 presentation:destroy()
 for _,c in ipairs(connections) do c:Disconnect() end
 for _,c in pairs(observed) do c:Disconnect() end
 for part in pairs(hiddenParts) do if part.Parent then part.LocalTransparencyModifier=0 end end
 localFX:Destroy()
end)
