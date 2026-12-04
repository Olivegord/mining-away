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
  if hr and not p.leaving then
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
   local from=hr.Position
   local to=S.arrival(D,R)
   p.player.Character:PivotTo(to)
   hr.AssemblyLinearVelocity=Vector3.zero
   p.liftHeld=0;p.liftPad=nil;share=0
   p.player:SetAttribute('MA_LiftedAt',workspace:GetServerTimeNow())
   if ctx.onLift then ctx.onLift(p,from,to.Position) end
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
-- transitions to the normal sky one"). Fun.lightState.spaceShare (1 at the
-- deck, 0 by SPACE_LOW) bends the light in Fun.writeLight: the air thickens
-- to a bright haze halfway down and clears again, and in the thick of it
-- the skybox swaps (space, assets/space_sky; the day sky back on the way down).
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
