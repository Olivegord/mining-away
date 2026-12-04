-- The sky station's way down and back up (owner, Dec 3: "the hub will now be
-- a spacestation in the upper atmosphere ... the middle is a hollow hole
-- where you drop down and land. you can then get extracted back up").
-- The station itself is authored (Map.SkyStation; the hub pad, the plot ring
-- and the stands lifted DigCube.STATION.y). This module is the two trips:
--  * down: walk into the hole and fall: freefall, then a parachute you
--    steer (S.fall below).
--  * up: extraction pads on the ground (DigCube.EXTRACT, owner's pick). Stand
--    on one for `hold` seconds; its light column brightens, then you are set
--    down on the deck by the hole. Your crew catches up with you either way.
-- Server: S.mount (the pads), S.step (the lift), S.catchUp (the crew).
-- Client: S.fall (freefall and the parachute), S.space (the sky), S.padGlow.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local S={}
S.CATCH_UP=260    -- a following drone farther than this from its player jumps to them
-- The lift (owner, Dec 3, later): glow seconds of neon and jitter on the pad,
-- then you are gone; the camera waits, rises for `rise` seconds (quartic in
-- and out) and at the half jumps from n studs over where it was on the
-- ground to n studs under where it will be on the station (n was 60: too
-- short a climb to read as going anywhere).
S.LIFT={glow=1.3,wait=1,rise=3,n=150}
-- The crew's drop after you land (Server scene.crewCatchUp, Client): from
-- `height` over its spot, `fall` seconds down, `rest` on the ground.
S.DROP={height=70,fall=.42,rest=1}
local MINT=Color3.fromRGB(120,232,164) -- go (Flat.VIVID green)
local PAD=Color3.fromRGB(150,152,156)

local function part(parent,name,size,cf,color,material)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end

-- Server: build the pads (a grey disc, a mint ring, a faint light column up
-- to the station so you can see them from the deck). Map.ExtractPads.
function S.mount(D,map)
 local folder=map:FindFirstChild('ExtractPads')
 if folder then folder:Destroy() end
 folder=Instance.new('Folder');folder.Name='ExtractPads'
 local E=D.EXTRACT
 local top=D.GROUND
 for i,site in ipairs(E.sites) do
  local x,z=site[1],site[2]
  local m=Instance.new('Model');m.Name='Pad'..i
  m:SetAttribute('PadIndex',i)
  local disc=part(m,'Disc',Vector3.new(.44,E.r*2,E.r*2),CFrame.new(x,top+.2,z)*CFrame.Angles(0,0,math.pi/2),PAD)
  disc.Shape=Enum.PartType.Cylinder;disc.CanCollide=true
  local ring=part(m,'Ring',Vector3.new(.08,E.r*2+1.6,E.r*2+1.6),CFrame.new(x,top+.36,z)*CFrame.Angles(0,0,math.pi/2),MINT,Enum.Material.Neon)
  ring.Shape=Enum.PartType.Cylinder;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false
  -- (the disc covers the ring's middle: only a mint edge shows)
  local h=D.STATION.y-top-8
  local beam=part(m,'Column',Vector3.new(h,E.r*1.2,E.r*1.2),CFrame.new(x,top+h/2,z)*CFrame.Angles(0,0,math.pi/2),MINT,Enum.Material.Neon)
  beam.Shape=Enum.PartType.Cylinder;beam.Transparency=.93;beam.CanCollide=false;beam.CanQuery=false;beam.CanTouch=false;beam.CastShadow=false
  m.PrimaryPart=disc
  m.Parent=folder
 end
 folder.Parent=map
 return folder
end

-- Where a lift sets you down: on the deck by the hole, facing out.
function S.arrival(D,R)
 local a=R and R:NextNumber(0,math.pi*2) or math.random()*math.pi*2
 local r=D.STATION.arrive
 local at=Vector3.new(math.cos(a)*r,D.STATION.y+3,math.sin(a)*r)
 return CFrame.lookAt(at,at+Vector3.new(math.cos(a),0,math.sin(a)))
end

-- Server, every zone tick: count each player's time on a pad; at `hold`,
-- lift them. ctx.root(p) is the character root, ctx.onLift(p, from, to).
-- Published: MA_Lift (0..1, rounded), MA_LiftPad (the pad index).
local R=Random.new()
function S.step(D,ctx,players,dt)
 local E=D.EXTRACT
 for _,p in pairs(players) do
  local hr=ctx.root(p)
  local on=nil
  if hr and not p.leaving and not p.lifting then
   local pos=hr.Position
   if math.abs(pos.Y-D.GROUND)<9 then
    for i,s in ipairs(E.sites) do
     local dx,dz=pos.X-s[1],pos.Z-s[2]
     if dx*dx+dz*dz<E.r*E.r then on=i;break end
    end
   end
  end
  if on and on==p.liftPad then p.liftHeld=(p.liftHeld or 0)+dt else p.liftHeld=0 end
  p.liftPad=on
  local share=on and math.clamp(p.liftHeld/E.hold,0,1) or 0
  if share>=1 and hr then
   -- Held where you stand through the glow (S.liftFx draws it for everyone),
   -- then set down on the deck; let go once the camera has arrived.
   local from=hr.Position
   local to=S.arrival(D,R)
   local ch=p.player.Character
   local L=S.LIFT
   p.liftHeld=0;p.liftPad=nil;share=0
   p.lifting=true
   hr.AssemblyLinearVelocity=Vector3.zero;hr.Anchored=true
   p.player:SetAttribute('MA_LiftTo',to.Position)
   p.player:SetAttribute('MA_LiftFx',workspace:GetServerTimeNow())
   task.delay(L.glow,function()
    if p.leaving or not ch.Parent or not hr.Parent then return end
    ch:PivotTo(to)
    p.player:SetAttribute('MA_LiftedAt',workspace:GetServerTimeNow())
    if ctx.onLift then ctx.onLift(p,from,to.Position) end
   end)
   task.delay(L.glow+L.wait+L.rise+.2,function()
    p.lifting=nil
    if hr.Parent then hr.Anchored=false;hr.AssemblyLinearVelocity=Vector3.zero end
   end)
  end
  local shown=math.floor(share*10+.5)/10
  if p.player:GetAttribute('MA_Lift')~=shown then p.player:SetAttribute('MA_Lift',shown) end
  if p.player:GetAttribute('MA_LiftPad')~=p.liftPad then p.player:SetAttribute('MA_LiftPad',p.liftPad) end
 end
end

-- Server: following drones a long way from their player (after a lift or a
-- drop, 700 studs up or down) jump to them instead of crawling the gap.
-- warp(d, pos) moves a drone (the caller resets its motion).
function S.catchUp(p,hr,warp)
 for _,d in ipairs(p.drones or {}) do
  if d.state=='Follow' and d.pos and (d.pos-hr.Position).Magnitude>S.CATCH_UP then
   local a=(d.slot or d.id or 0)*2.39996
   warp(d,hr.Position+Vector3.new(math.cos(a)*6,6,math.sin(a)*6))
  end
 end
end

-- Client: the fall (owner, Dec 3: "the player has a parachute that deploys
-- as you get close (so you fall incredibly fast for a while faster then just
-- regular falling, then a parachute deploys with some screenshake and smooth
-- fov bounce back, then you control descent)"; it replaced the capped glide).
--  freefall: out of the station, more than DEPLOY_AT over whatever is below,
--    you speed up past normal gravity to FREEFALL, the view widening with it.
--  deploy: DEPLOY_AT over the ground the canopy snaps open over you, a jolt
--    of shake, the speed yanked down, the view springing back past normal.
--  chute: a slow fall you steer with the move keys; on landing it folds away.
-- The canopy is your own client's (others see you fall, not the chute).
S.FREEFALL=260        -- studs/s top speed in freefall (Roblox gravity alone reaches ~200 over 700 studs)
S.FREEFALL_ACCEL=300  -- studs/s^2 (Workspace gravity is 196)
S.DEPLOY_AT=110       -- studs over the ground below
S.CHUTE_FALL=16       -- studs/s under the canopy
S.CHUTE_STEER=30      -- studs/s across under the canopy
S.CHUTE_RESPONSE=2.2
S.YANK=7              -- how fast the canopy kills the freefall speed (1/s)
S.FOV_WIDE=20         -- degrees added at full freefall speed
S.SHAKE=.035          -- radians, the jolt at deploy
local CANOPY={Color3.fromRGB(120,232,164),Color3.fromRGB(244,246,250)} -- mint and white panels

local function canopyModel(hr)
 local m=Instance.new('Model');m.Name='SkyChute'
 local function block(name,size,cf,color)
  local b=Instance.new('Part');b.Name=name;b.Size=size;b.CFrame=cf;b.Color=color
  b.Material=Enum.Material.SmoothPlastic;b.CanCollide=false;b.CanQuery=false;b.CanTouch=false;b.Massless=true;b.CastShadow=false
  b.TopSurface=Enum.SurfaceType.Smooth;b.BottomSurface=Enum.SurfaceType.Smooth;b:SetAttribute('NoStuds',true)
  b.Parent=m
  return b
 end
 -- seven flat panels in an arch, each tipped down a little more than the last
 local base=hr.CFrame
 local root=block('Crown',Vector3.new(3,.35,6),base,CANOPY[1])
 local panels={}
 for i=-3,3 do
  local a=math.rad(i*16)
  local off=CFrame.new(math.sin(a)*8.5,math.cos(a)*8.5-8.5,0)*CFrame.Angles(0,0,-a)
  local b=i==0 and root or block('Panel',Vector3.new(3,.35,6),base*off,CANOPY[(i%2)+1])
  if b~=root then local w=Instance.new('WeldConstraint');w.Part0=root;w.Part1=b;w.Parent=b end
  panels[i]=b
 end
 -- lines from the outer panels' ends down to you
 local hip=Instance.new('Attachment');hip.Name='ChuteHip';hip.Position=Vector3.new(0,.6,0);hip.Parent=hr
 for _,i in ipairs({-3,3}) do
  for _,z in ipairs({-2.6,2.6}) do
   local a=Instance.new('Attachment');a.Position=Vector3.new(0,-.2,z);a.Parent=panels[i]
   local beam=Instance.new('Beam');beam.Attachment0=a;beam.Attachment1=hip;beam.Width0=.06;beam.Width1=.06
   beam.Color=ColorSequence.new(Color3.fromRGB(236,238,244));beam.FaceCamera=true;beam.Segments=1;beam.Parent=m
  end
 end
 m.PrimaryPart=root
 local weld=Instance.new('Weld');weld.Name='ChuteWeld';weld.Part0=hr;weld.Part1=root
 weld.C0=CFrame.new(0,2.5,0);weld.Parent=root
 return m,weld,hip
end

function S.fall(D,player)
 local camera=workspace.CurrentCamera
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local state='none'
 local baseFov=70
 local fov={x=0,v=0} -- degrees over base, and its speed (the spring after deploy)
 local spring=false
 local shake=0
 local chute,weld,hip=nil,nil,nil
 local steer=Vector3.zero
 local function stow()
  local m,h=chute,hip
  chute,weld,hip=nil,nil,nil
  if m then
   for _,b in ipairs(m:GetDescendants()) do
    if b:IsA('BasePart') then game:GetService('TweenService'):Create(b,TweenInfo.new(.35),{Transparency=1}):Play() end
   end
   task.delay(.4,function() m:Destroy();if h then h:Destroy() end end)
  end
 end
 local function finish()
  if state~='none' then stow();spring=true end
  state='none'
 end
 player.CharacterAdded:Connect(function() if chute then chute:Destroy() end;chute,weld,hip=nil,nil,nil;state='none';fov.x,fov.v,spring=0,0,false;camera.FieldOfView=baseFov end)
 RunService:BindToRenderStep('SkyChuteShake',Enum.RenderPriority.Camera.Value+1,function()
  if shake>.0005 then
   local t=os.clock()*55
   camera.CFrame*=CFrame.Angles(math.noise(t,1)*shake,math.noise(t,2)*shake,math.noise(t,3)*shake*.5)
  end
 end)
 RunService.RenderStepped:Connect(function(dt)
  dt=math.min(dt,.1)
  camera=workspace.CurrentCamera
  shake*=math.exp(-dt*7)
  -- the view: wide with speed in freefall, a spring back after the canopy
  if spring then
   local k,c=140,9
   fov.v+=(-k*fov.x-c*fov.v)*dt;fov.x+=fov.v*dt
   camera.FieldOfView=baseFov+fov.x
   if math.abs(fov.x)<.05 and math.abs(fov.v)<.05 then spring=false;fov.x,fov.v=0,0;camera.FieldOfView=baseFov end
  end
  local ch=player.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
  local hum=ch and ch:FindFirstChildOfClass('Humanoid')
  if not (hr and hum) then return end
  local pos=hr.Position
  local v=hr.AssemblyLinearVelocity
  local airborne=hum.FloorMaterial==Enum.Material.Air and not hum.SeatPart
  if not airborne then finish();return end
  params.FilterDescendantsInstances={ch,camera}
  local hit=workspace:Raycast(pos,Vector3.new(0,-1200,0),params)
  local above=hit and pos.Y-hit.Position.Y or pos.Y-D.GROUND
  if state=='none' then
   if pos.Y<D.STATION.y-6 and D.inSky(pos.Y) and v.Y<-1 and above>S.DEPLOY_AT+30 then
    state='freefall';baseFov=camera.FieldOfView;spring=false;fov.x,fov.v=0,0
   else return end
  end
  if state=='freefall' then
   local vy=math.max(v.Y-(S.FREEFALL_ACCEL-workspace.Gravity)*dt,-S.FREEFALL)
   hr.AssemblyLinearVelocity=Vector3.new(v.X*(1-math.min(1,dt*.8)),vy,v.Z*(1-math.min(1,dt*.8)))
   fov.x=S.FOV_WIDE*math.clamp(-vy/S.FREEFALL,0,1)
   camera.FieldOfView=baseFov+fov.x
   shake=math.max(shake,.004*math.clamp(-vy/S.FREEFALL,0,1)) -- the wind's buffet
   if above<=S.DEPLOY_AT then
    state='chute'
    chute,weld,hip=canopyModel(hr)
    chute.Parent=ch
    local tween=game:GetService('TweenService')
    tween:Create(weld,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{C0=CFrame.new(0,9.5,0)}):Play()
    shake=S.SHAKE
    -- the view springs back past normal and settles
    fov.v=-60;spring=true
    steer=Vector3.new(v.X,0,v.Z)
   end
   return
  end
  -- state=='chute'
  local want=hum.MoveDirection*S.CHUTE_STEER
  steer=steer:Lerp(Vector3.new(want.X,0,want.Z),math.clamp(dt*S.CHUTE_RESPONSE,0,1))
  local vy=v.Y+(-S.CHUTE_FALL-v.Y)*math.clamp(dt*S.YANK,0,1)
  hr.AssemblyLinearVelocity=Vector3.new(steer.X,vy,steer.Z)
  -- the canopy leans into the turn
  if weld then
   local lean=Vector3.new(steer.X,0,steer.Z)/S.CHUTE_STEER
   local local_=hr.CFrame:VectorToObjectSpace(lean)
   weld.C1=CFrame.Angles(math.rad(-12*local_.Z),0,math.rad(12*local_.X)):Inverse()
  end
 end)
end

-- Client: space up at the station, the normal sky on the ground (owner,
-- Dec 3: "when up there the skybox should be space, and when you fall it
-- transitions to the normal sky one"). The skybox swaps halfway down
-- (space, assets/space_sky; the day sky back below). Then "test having the
-- hub having the exact same lighting and effects as the ground so the ONLY
-- change is the skybox": the light bend in Fun.writeLight on
-- lightState.spaceShare is off (Fun.SPACE_LIGHT).
S.SPACE_HIGH=640
S.SPACE_LOW=380
S.SKY={up='rbxassetid://121399825219903',dn='rbxassetid://136826995409860',ft='rbxassetid://81415758691603',
 bk='rbxassetid://106375752760426',lf='rbxassetid://129481931241320',rt='rbxassetid://77782236609723'}
function S.space(D,player,fun)
 local Lighting=game:GetService('Lighting')
 local sky=Instance.new('Sky');sky.Name='SpaceSky'
 sky.SkyboxUp,sky.SkyboxDn,sky.SkyboxFt,sky.SkyboxBk,sky.SkyboxLf,sky.SkyboxRt=S.SKY.up,S.SKY.dn,S.SKY.ft,S.SKY.bk,S.SKY.lf,S.SKY.rt
 sky.StarCount=0;sky.CelestialBodiesShown=true;sky.SunAngularSize=14;sky.MoonAngularSize=0
 local shelf=Instance.new('Folder');shelf.Name='SkyShelf';shelf.Parent=game:GetService('ReplicatedStorage')
 sky.Parent=shelf
 local shelved={}
 local up=false
 local function swap(want)
  if want==up then return end
  up=want
  if want then
   for _,c in ipairs(Lighting:GetChildren()) do if c:IsA('Sky') then c.Parent=shelf;table.insert(shelved,c) end end
   sky.Parent=Lighting
  else
   sky.Parent=shelf
   for _,c in ipairs(shelved) do if c.Parent==shelf then c.Parent=Lighting end end
   table.clear(shelved)
  end
 end
 RunService.RenderStepped:Connect(function()
  local cam=workspace.CurrentCamera
  local y=cam and cam.CFrame.Position.Y or 0
  local t=math.clamp((y-S.SPACE_LOW)/(S.SPACE_HIGH-S.SPACE_LOW),0,1)
  t=t*t*(3-2*t)
  fun.lightState.spaceShare=t
  swap(t>.5)
 end)
end

-- Client: the lift, drawn for every player (owner, Dec 3: "your entire
-- player characters parts start to glow random neon colors ... switches
-- between different neon pastel colors before settling on mostly green. as
-- this happens each invidivudal part starts to jitter ... then it teleports
-- up ... particles that appear from all your parts and move upwards with
-- super a lot velocity but lots of drag. then some other particles just go
-- much further up ... this happnes to drones too. then the camera waits a
-- second, starts to animte up with 3 second quartic in out ... at the
-- halfway point, the camera jumps ... as the reverse of the animation on
-- the player and drones happnes").
-- opts.drones() lists your drones' drawn models; opts.audio plays a cue.
-- (Owner, Dec 3, second pass: "it looks HORRIBLY sloppy and childish and is
-- unclear what is happening ... differentiate the coloring of the parts so
-- some are neon green, neon pink, neon purple, neon blue, and neon yellow.
-- also some parts start ealrier then others ... much more impactful and fun
-- ... make it read like a teleport". The random pastel flicker and the
-- loose motes are gone. Now it is a beam-up:
--  * charge: a column of light stands up from the pad and a ring closes in
--    on you. Your parts catch one after another from the feet up, each in
--    its own neon colour, flashing white faster and shaking harder.
--  * the zip: from the feet up each part is pulled into a thin streak of
--    its colour that shoots up the column; a white flash, a ring thrown
--    out along the ground, the column snaps shut.
--  * the camera looks up after you, then climbs the column: the view
--    widens with speed, whites out at the top of its speed, and comes down
--    out of the white under the station, slowing into the normal view.
--  * arrival is the same thing backwards: the column, streaks down into
--    each part from the feet up, a flash and a ring, the colours draining
--    off part by part.)
local NEON={Color3.fromRGB(30,255,70),Color3.fromRGB(255,30,170),Color3.fromRGB(150,50,255),
 Color3.fromRGB(30,110,255),Color3.fromRGB(255,225,20)}
local WHITE=Color3.new(1,1,1)
local Tween=game:GetService('TweenService')
local Debris=game:GetService('Debris')
local function glowPart(name,color,shape)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color
 if shape then p.Shape=shape end
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 return p
end
-- A hoop of light flat on the ground, made of straight segments (a flat
-- cylinder is a solid disc, seen in Play: it hid the pad): from radius r0 to
-- r1 over `life` seconds, turning, fading out over the last part if `fade`.
local function hoop(at,r0,r1,life,color,thick,fade,style)
 local N=18
 local segs={}
 for i=1,N do
  local p=glowPart('LiftHoop',color);p.Parent=workspace
  segs[i]=p
 end
 local born=os.clock()
 local conn
 conn=RunService.RenderStepped:Connect(function()
  local u=(os.clock()-born)/life
  if u>=1 then
   conn:Disconnect()
   for _,p in ipairs(segs) do p:Destroy() end
   return
  end
  local e=style=='out' and 1-(1-u)^4 or u*u*(3-2*u)
  local r=r0+(r1-r0)*e
  local len=2*math.pi*r/N*1.04
  local turn=u*1.6
  for i,p in ipairs(segs) do
   local a=i/N*math.pi*2+turn
   local c=Vector3.new(at.X+math.cos(a)*r,at.Y,at.Z+math.sin(a)*r)
   p.Size=Vector3.new(len,thick,thick)
   p.CFrame=CFrame.new(c)*CFrame.Angles(0,-a+math.pi/2,0)
   p.Transparency=fade and math.clamp((u-.35)/.65,0,1) or .05
  end
 end)
end
-- A part pulled into a streak that leaves upward (or one that comes down
-- and lands where the part will be).
local function streak(at,size,color,down)
 local w=math.clamp(math.min(size.X,size.Z),.5,2.2)
 local p=glowPart('LiftStreak',color)
 local long=Vector3.new(.14,34,.14)
 if down then
  p.Size=long;p.CFrame=CFrame.new(at+Vector3.yAxis*70);p.Transparency=.2
  Tween:Create(p,TweenInfo.new(.26,Enum.EasingStyle.Quint,Enum.EasingDirection.In),{CFrame=CFrame.new(at),Size=Vector3.new(w,math.max(size.Y,1),w),Transparency=0}):Play()
  Debris:AddItem(p,.28)
 else
  p.Size=Vector3.new(w,math.max(size.Y,1),w);p.CFrame=CFrame.new(at)
  Tween:Create(p,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Size=long}):Play()
  Tween:Create(p,TweenInfo.new(.55,Enum.EasingStyle.Quint,Enum.EasingDirection.In),{CFrame=CFrame.new(at+Vector3.yAxis*190)}):Play()
  Tween:Create(p,TweenInfo.new(.2,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,.35),{Transparency=1}):Play()
  Debris:AddItem(p,.6)
 end
 p.Parent=workspace
end
-- The bang at either end: a white ball of light, and a ring along the ground.
local function bang(at,floorY,color)
 local ball=glowPart('LiftFlash',WHITE,Enum.PartType.Ball)
 ball.Size=Vector3.one*3;ball.CFrame=CFrame.new(at);ball.Transparency=.1
 local light=Instance.new('PointLight');light.Color=color;light.Range=46;light.Brightness=9;light.Shadows=false;light.Parent=ball
 Tween:Create(ball,TweenInfo.new(.28,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.one*15,Transparency=1}):Play()
 Tween:Create(light,TweenInfo.new(.4),{Brightness=0}):Play()
 ball.Parent=workspace;Debris:AddItem(ball,.5)
 local floor=Vector3.new(at.X,floorY+.35,at.Z)
 hoop(floor,2,20,.45,WHITE,.5,true,'out')
 hoop(floor,1.5,30,.7,color,.35,true,'out')
 -- sparks thrown out low
 local host=glowPart('LiftSparks',WHITE);host.Transparency=1;host.Size=Vector3.new(2,.2,2);host.CFrame=CFrame.new(at.X,floorY+.4,at.Z)
 local e=Instance.new('ParticleEmitter');e.Rate=0;e.Enabled=false;e.Speed=NumberRange.new(30,60);e.Drag=5;e.Lifetime=NumberRange.new(.3,.6)
 e.SpreadAngle=Vector2.new(84,84);e.LightEmission=1;e.LightInfluence=0;e.Color=ColorSequence.new(WHITE,color)
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,0)});e.Parent=host
 host.Parent=workspace;Debris:AddItem(host,1)
 task.defer(function() if e.Parent then e:Emit(26) end end)
end
local function quartInOut(u)
 u=math.clamp(u,0,1)
 return u<.5 and 8*u^4 or 1-(-2*u+2)^4/2
end
local function smooth(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
function S.liftFx(D,localPlayer,opts)
 opts=opts or {}
 local L=S.LIFT
 local ZIP=.2       -- seconds the zip takes to run up your body
 local CATCH=.75    -- seconds over which your parts catch, feet first
 local SETTLE=.9    -- seconds the colours take to drain off after you land
 local function cue(name,at,o) if opts.audio then pcall(function() opts.audio:play(name,at,o) end) end end
 local gui=nil
 local function white()
  if gui then return gui end
  local sg=Instance.new('ScreenGui');sg.Name='LiftWhite';sg.IgnoreGuiInset=true;sg.ResetOnSpawn=false;sg.DisplayOrder=60
  local f=Instance.new('Frame');f.Size=UDim2.fromScale(1,1);f.BackgroundColor3=WHITE;f.BackgroundTransparency=1;f.BorderSizePixel=0;f.Parent=sg
  sg.Parent=localPlayer:WaitForChild('PlayerGui')
  gui=f
  return f
 end
 local function run(pl,t0)
  local ch=pl.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart')
  if not (ch and hr) then return end
  local mine=pl==localPlayer
  local function clock() return workspace:GetServerTimeNow()-t0 end
  if clock()>L.glow+L.wait+L.rise then return end
  local groundAt=hr.Position
  local floorY=groundAt.Y-3
  -- every part: its own colour, and its turn (feet first, a little ragged)
  local parts,decals,joints={},{},{}
  local low,high=math.huge,-math.huge
  for _,x in ipairs(ch:GetDescendants()) do
   if x:IsA('BasePart') and x~=hr and x.Transparency<1 then
    local e={part=x,color=x.Color,material=x.Material,transparency=x.Transparency,neon=NEON[#parts%#NEON+1],y=x.Position.Y,seed=math.random()*10}
    if x:IsA('MeshPart') then e.texture=x.TextureID end
    low=math.min(low,e.y);high=math.max(high,e.y)
    table.insert(parts,e)
   elseif x:IsA('Decal') then table.insert(decals,{decal=x,transparency=x.Transparency})
   elseif x:IsA('Motor6D') then table.insert(joints,{joint=x,c0=x.C0,part=x.Part1}) end
  end
  local byPart={}
  for _,e in ipairs(parts) do
   e.rank=math.clamp((e.y-low)/math.max(high-low,.1)+(math.random()-.5)*.25,0,1)
   byPart[e.part]=e
  end
  -- your drones close by go with you, each one colour, after you
  local drones={}
  if mine and opts.drones then
   local ok,list=pcall(opts.drones)
   for _,m in ipairs(ok and list or {}) do
    if m:IsA('Model') and (m:GetPivot().Position-hr.Position).Magnitude<90 then
     local d={model=m,parts={},neon=NEON[math.random(#NEON)],rank=math.random(),at=m:GetPivot().Position}
     for _,x in ipairs(m:GetDescendants()) do
      if x:IsA('BasePart') and x.Transparency<1 then table.insert(d.parts,{part=x,color=x.Color,material=x.Material}) end
     end
     table.insert(drones,d)
    end
   end
  end
  local function paint(e,color)
   if not e.part.Parent then return end
   e.part.Material=Enum.Material.Neon;e.part.Color=color
   if e.texture and e.texture~='' and not e.bare then e.bare=true;pcall(function() e.part.TextureID='' end) end
  end
  local function unpaint(e)
   if not e.part.Parent then return end
   e.part.Color=e.color;e.part.Material=e.material
   if e.bare then e.bare=nil;pcall(function() e.part.TextureID=e.texture end) end
  end
  local function hide(e,hidden)
   if e.part.Parent then e.part.Transparency=hidden and 1 or e.transparency end
  end
  local function faces(visible)
   for _,e in ipairs(decals) do if e.decal.Parent then e.decal.Transparency=visible and e.transparency or 1 end end
  end
  -- a caught part flashes white against its colour, faster as it builds
  local function flicker(e,t,k)
   local rate=10+30*k
   return math.sin((t+e.seed)*rate)>.86 and WHITE or e.neon
  end
  local function shake(t,amount)
   for _,j in ipairs(joints) do
    if j.joint.Parent then
     local e=byPart[j.part]
     local a=amount*(e and e.live or 0)
     if a<=0 then j.joint.C0=j.c0
     else j.joint.C0=j.c0*CFrame.new((math.random()-.5)*a,(math.random()-.5)*a,(math.random()-.5)*a) end
    end
   end
  end
  -- the column and the ring that closes in
  local column=glowPart('LiftColumn',NEON[1],Enum.PartType.Cylinder)
  -- three hoops close in on you, one after another, in three of the colours
  for i=1,3 do
   task.delay((i-1)*L.glow*.28,function()
    if ch.Parent then hoop(Vector3.new(groundAt.X,floorY+.35,groundAt.Z),13,2.2,L.glow*.44,NEON[({1,2,4})[i]],.3,false,'in') end
   end)
  end
  local function setColumn(at,width,alpha)
   column.Size=Vector3.new(500,width,width);column.CFrame=CFrame.new(at.X,floorY+250,at.Z)*CFrame.Angles(0,0,math.pi/2);column.Transparency=alpha
  end
  setColumn(groundAt,.1,1);column.Parent=workspace
  local camera=workspace.CurrentCamera
  local camFrom,camType,baseFov=nil,nil,camera and camera.FieldOfView or 70
  local camShake=0
  local phase='charge'
  local zipped,landed=false,false
  local conn
  local function done()
   if conn then conn:Disconnect();conn=nil end
   for _,j in ipairs(joints) do if j.joint.Parent then j.joint.C0=j.c0 end end
   for _,e in ipairs(parts) do unpaint(e);hide(e,false) end
   faces(true)
   for _,d in ipairs(drones) do for _,e in ipairs(d.parts) do unpaint(e) end end
   column:Destroy()
   if mine then
    if camType and camera then camera.CameraType=camType;camType=nil end
    if camera then camera.FieldOfView=baseFov end
    if gui then gui.BackgroundTransparency=1 end
   end
  end
  cue('flag_charge',groundAt,{level=.8,pitch=.9})
  conn=RunService.RenderStepped:Connect(function(dt)
   if not ch.Parent or not hr.Parent then done();return end
   camera=workspace.CurrentCamera
   local t=clock()
   local arriveAt=L.glow+L.wait+L.rise*.5
   if phase=='charge' then
    local u=math.clamp(t/L.glow,0,1)
    setColumn(groundAt,.3+2.6*u*u,.75-.45*u)
    for _,e in ipairs(parts) do
     local k=math.clamp((t-e.rank*CATCH)/(L.glow-CATCH),0,1)
     e.live=t>=e.rank*CATCH and .25+.75*k or 0
     if e.live>0 then paint(e,flicker(e,t,k)) end
    end
    for _,dr in ipairs(drones) do
     if t>=.2+dr.rank*CATCH then
      local c=math.sin((t+dr.rank*9)*(10+22*u))>.86 and WHITE or dr.neon
      for _,e in ipairs(dr.parts) do paint(e,c) end
     end
     local at=dr.model.Parent and dr.model:GetPivot().Position
     if at and (at-groundAt).Magnitude<120 then dr.at=at end
    end
    shake(t,.1+.34*u*u)
    if mine and camera then camera.FieldOfView=baseFov-7*u*u end
    if t>=L.glow-ZIP then phase='zip' end
   end
   if phase=='zip' then
    -- from the feet up, each part becomes its streak
    local z=math.clamp((t-(L.glow-ZIP))/ZIP,0,1)
    local shift=groundAt-hr.Position
    if shift.Magnitude<20 then shift=Vector3.zero end
    for _,e in ipairs(parts) do
     if not e.gone and z>=e.rank then
      e.gone=true;e.live=0
      if e.part.Parent then streak(e.part.Position+shift,e.part.Size,e.neon,false) end
      hide(e,true)
     end
    end
    shake(t,.4)
    setColumn(groundAt,3+3*z,.25)
    if z>=1 and not zipped then
     zipped=true
     faces(false)
     for _,dr in ipairs(drones) do
      if dr.at then streak(dr.at,Vector3.new(2.8,2.8,2.8),dr.neon,false) end
      for _,e in ipairs(dr.parts) do unpaint(e) end
     end
     bang(groundAt,floorY,NEON[1])
     Tween:Create(column,TweenInfo.new(.3,Enum.EasingStyle.Quart,Enum.EasingDirection.In),{Size=Vector3.new(500,.05,.05),Transparency=1}):Play()
     cue('jav_whoosh',groundAt,{level=1,pitch=.7})
     cue('metal_land',groundAt,{level=.6,pitch=1.6})
     if mine and camera then
      camFrom=camera.CFrame;camType=camera.CameraType;camera.CameraType=Enum.CameraType.Scriptable
      camShake=.03
     end
     phase='gone'
    end
   elseif phase=='gone' then
    if t>=arriveAt-.25 and not landed then
     -- the column stands up where you will land
     local at=hr.Position
     floorY=at.Y-3
     local u=math.clamp((t-(arriveAt-.25))/.25,0,1)
     setColumn(at,6*u,.9-.6*u)
    end
    if t>=arriveAt then
     phase='land'
     for _,e in ipairs(parts) do e.gone=true;e.landAt=nil end
    end
   elseif phase=='land' then
    -- streaks down into each part, feet first; it stands there in its
    -- colour, then the colours drain off one part at a time
    local at=hr.Position
    local z=math.clamp((t-arriveAt)/ZIP,0,1)
    local all=true
    for _,e in ipairs(parts) do
     if e.gone and not e.landAt and z>=e.rank then
      e.landAt=t+.26
      if e.part.Parent then streak(e.part.Position,e.part.Size,e.neon,true) end
     end
     if e.landAt and e.gone and t>=e.landAt then
      e.gone=false;hide(e,false);e.live=1
     end
     if not e.gone then
      local k=math.clamp((t-e.landAt-.15-e.rank*.35)/(SETTLE-.5),0,1)
      e.live=1-k
      if k>=1 then unpaint(e) else paint(e,flicker(e,t,1-k)) end
      if k<1 then all=false end
     else all=false end
    end
    if not landed and t>=arriveAt+ZIP+.26 then
     landed=true
     faces(true)
     bang(at,floorY,NEON[1])
     cue('metal_land',at,{level=.8,pitch=1.2})
     cue('jav_whoosh',at,{level=.6,pitch=1.3})
     Tween:Create(column,TweenInfo.new(.35,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.new(500,.05,.05),Transparency=1}):Play()
     for _,dr in ipairs(drones) do
      if dr.model.Parent then streak(dr.model:GetPivot().Position,Vector3.new(2.8,2.8,2.8),dr.neon,true) end
      dr.landAt=t
     end
     if mine then camShake=math.max(camShake,.02) end
    elseif not landed then setColumn(at,6,.3) end
    for _,dr in ipairs(drones) do
     if dr.landAt then
      local k=math.clamp((t-dr.landAt)/SETTLE,0,1)
      local c=math.sin((t+dr.rank*9)*(30-22*k))>.86 and WHITE or dr.neon
      for _,e in ipairs(dr.parts) do if k>=1 then unpaint(e) else paint(e,c) end end
     end
    end
    shake(t,.3)
    if all and landed and t>=arriveAt+ZIP+.26+SETTLE then phase='end' end
   end
   -- the camera
   if camFrom and camera then
    local T=t-L.glow
    local to=pl:GetAttribute('MA_LiftTo')
    local delta=typeof(to)=='Vector3' and (to-groundAt) or Vector3.zero
    local pos,pitch,fov,flash=camFrom.Position,0,baseFov-7,1
    local LOOK=math.rad(58)
    if T<L.wait then
     -- it looks up after you
     local u=smooth(T/L.wait)
     pitch=LOOK*u;fov=baseFov-7+7*u
    else
     local u=math.clamp((T-L.wait)/L.rise,0,1)
     local e=quartInOut(u)
     if u<.5 then pos=camFrom.Position+Vector3.yAxis*(L.n*2*e);pitch=LOOK
     else
      pos=camFrom.Position+delta-Vector3.yAxis*(L.n*(2-2*e))
      pitch=LOOK*(1-smooth((u-.5)/.5))
     end
     local speed=math.sin(math.pi*u)^2
     fov=baseFov+34*speed
     flash=math.clamp(math.abs(u-.5)/.09,0,1)^2
     if u>=1 then
      camera.CameraType=camType or Enum.CameraType.Custom;camType=nil;camFrom=nil
      camera.FieldOfView=baseFov;white().BackgroundTransparency=1
     end
    end
    if camFrom then
     camShake*=math.exp(-dt*6)
     local s=camShake
     camera.CFrame=CFrame.new(pos)*camFrom.Rotation*CFrame.Angles(pitch+(math.random()-.5)*s,(math.random()-.5)*s,0)
     camera.FieldOfView=fov
     white().BackgroundTransparency=flash
    end
   end
   if phase=='end' and not camFrom then done() end
   if t>L.glow+L.wait+L.rise+3 then done() end
  end)
 end
 local function watch(pl)
  pl:GetAttributeChangedSignal('MA_LiftFx'):Connect(function()
   local t0=pl:GetAttribute('MA_LiftFx')
   if type(t0)=='number' then
    local ok,err=pcall(run,pl,t0)
    if not ok then warn('[SkyStation] lift '..tostring(err)) end
   end
  end)
 end
 for _,pl in ipairs(Players:GetPlayers()) do watch(pl) end
 Players.PlayerAdded:Connect(watch)
end

-- Client: health and waking up (owner, Dec 3, later: "bring back the
-- healthbar for taking damage. when you die you wake up on your plot"). A
-- square bar over the toolbar, there only while you are hurt: green, red
-- when low. Dying fades to black; you open your eyes on your plot.
function S.vitals(player)
 local gui=Instance.new('ScreenGui');gui.Name='Vitals';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=40
 gui.Parent=player:WaitForChild('PlayerGui')
 local INK=Color3.fromRGB(24,22,30)
 local back=Instance.new('Frame');back.Name='Health';back.AnchorPoint=Vector2.new(.5,1);back.Position=UDim2.new(.5,0,1,-112)
 back.Size=UDim2.fromOffset(240,16);back.BackgroundColor3=INK;back.BorderSizePixel=0;back.Visible=false;back.Parent=gui
 local fill=Instance.new('Frame');fill.Name='Fill';fill.Position=UDim2.fromOffset(2,2);fill.Size=UDim2.new(1,-4,1,-4)
 fill.BackgroundColor3=MINT;fill.BorderSizePixel=0;fill.Parent=back
 local flash=Instance.new('Frame');flash.Name='Hit';flash.Size=UDim2.fromScale(1,1);flash.BackgroundColor3=Color3.new(1,1,1)
 flash.BackgroundTransparency=1;flash.BorderSizePixel=0;flash.ZIndex=2;flash.Parent=back
 local dark=Instance.new('Frame');dark.Name='Sleep';dark.Size=UDim2.fromScale(1,1);dark.BackgroundColor3=Color3.new(0,0,0)
 dark.BackgroundTransparency=1;dark.BorderSizePixel=0;dark.ZIndex=10;dark.Parent=gui
 local Tween=game:GetService('TweenService')
 local RED=Color3.fromRGB(255,84,92)
 local shown,last=1,1
 local hurtAt=-10
 pcall(function() game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
 local function bind(ch)
  local hum=ch:WaitForChild('Humanoid',10)
  if not hum then return end
  last=1
  if dark.BackgroundTransparency<1 then
   -- waking up
   Tween:Create(dark,TweenInfo.new(1.4,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{BackgroundTransparency=1}):Play()
  end
  hum.Died:Connect(function()
   Tween:Create(dark,TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency=0}):Play()
  end)
 end
 if player.Character then task.spawn(bind,player.Character) end
 player.CharacterAdded:Connect(bind)
 local coreAt=0
 RunService.RenderStepped:Connect(function(dt)
  -- (the title screen turns Roblox's own health bar back on when it leaves)
  if os.clock()>coreAt then
   coreAt=os.clock()+2
   pcall(function() game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
  end
  local ch=player.Character
  local hum=ch and ch:FindFirstChildOfClass('Humanoid')
  local max=hum and hum.MaxHealth or 100
  local share=(hum and max>0 and max<math.huge) and math.clamp(hum.Health/max,0,1) or 1
  if share<last-.001 then hurtAt=os.clock() end
  last=share
  shown+=(share-shown)*math.min(1,dt*12)
  fill.Size=UDim2.new(shown,-4,1,-4)
  fill.BackgroundColor3=share<.35 and RED or MINT
  flash.BackgroundTransparency=math.clamp(.35+(os.clock()-hurtAt)/.18,.35,1)
  back.Visible=share<.999 or os.clock()-hurtAt<1.5
 end)
end

-- Client: your pad's column brightens as you are lifted (MA_Lift).
function S.padGlow(map,player)
 local function update()
  local pads=map:FindFirstChild('ExtractPads')
  if not pads then return end
  local on=player:GetAttribute('MA_LiftPad')
  local share=player:GetAttribute('MA_Lift') or 0
  for _,m in ipairs(pads:GetChildren()) do
   local col=m:FindFirstChild('Column')
   local mine=m:GetAttribute('PadIndex')==on
   -- (a local change: only you see your column light up)
   if col and col:IsA('BasePart') then col.Transparency=mine and .93-.6*share or .93 end
  end
 end
 player:GetAttributeChangedSignal('MA_Lift'):Connect(update)
 player:GetAttributeChangedSignal('MA_LiftPad'):Connect(update)
end

return S
