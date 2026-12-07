-- The Roller (owner, Dec 6), in place of the hover bike: "use the current
-- charger shell and make it a 2 core one. this will replace the hoverboard.
-- this drone will be a very large drone that rolls on the ground and the
-- player sits on top"; "while rolling the player sits on top and the whole
-- thing bumps occasionally and randomly. when this bump happens, the player
-- goes up a little bit, sort of like riding a horse. when sitting the legs
-- should be animated a little down and outwards, like a saddle, and when
-- this bump happens ... the legs go up extra on the joints. make it physics
-- based with a hinge"; "because it is a sphere, you can rotate the seat of
-- the player a bit when turning to show real life forces".
--
-- A body wearing the Roller shell (Items.SHELL.Roller, two cores) gives its
-- owner one: the Plated shell blown up to SIZE, rolling. Left alone it
-- rolls after you; E beside it (yours only) to ride: W/S throttle, A/D
-- turn, jump to get off. Built from physics:
--   Body    an invisible ball, driven like the bike was: LinearVelocity
--           along the ground, AlignOrientation holding it upright on its yaw.
--   Spin    the shell, on a Motor6D every client turns by the distance
--           rolled (Motor6D.Transform: local, so each client rolls it).
--   Arm     on a HingeConstraint at the ball's middle along its forward
--           axis: the seat slides round the sphere, out of a turn (LEAN).
--   Saddle  the VehicleSeat, on a PrismaticConstraint up the Arm with a
--           SpringConstraint under it, tuned to who sits on it (RIDE): a
--           bump (BUMP) kicks it up and it bounces back, like a trot.
-- Every client poses every rider's legs over the sit animation (LEGS): down
-- and out round the saddle, each leg a damped hinge driven by the saddle's
-- travel on its spring, so a bump throws the thighs and knees up and they
-- flop back. Server: R.serve, R.own. Client: R.client.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local R={}
R.SIZE=9            -- the shell across (studs); a character is about 5 tall
R.RADIUS=4.2        -- the ball that touches the ground (the shell's corners dip a little past it)
R.TOP_SPEED=110     -- studs/s riding (walking is 16; the bike was 140)
R.ACCEL=55
R.BRAKE=120
R.DRAG=.9
R.TURN=2.2          -- rad/s at low speed, wider at speed
R.FOLLOW={NEAR=13,SPEED=46,GAIN=2.4,ACCEL=60,TELEPORT=220,SIDE=8}
R.LEAN={GAIN=1.1,MAX=26,SPEED=2.6,SMOOTH=5} -- degrees of slide round the ball per degree of the turn's pull; rad/s
R.RIDE={HZ=2.1,ZETA=.28,LOW=-.3,HIGH=2.6,LIFT=.3} -- the saddle's spring; LIFT: seat bottom over the ball
R.BUMP={MIN=10,GAP={.7,2.4},KICK={7,11},HOP={9,15},HOP_DECAY=10}
-- Legs (radians): REST down and out round the saddle; FLOP how much a bump
-- adds (per unit of the leg hinge's swing); the hinge itself (W, ZETA).
R.LEGS={PITCH=.38,SPREAD=.42,KNEE=.55,FLOP={PITCH=.62,SPREAD=.2,KNEE=.95},W=15,ZETA=.26,
 TRAVEL=.95,VEL=.11,MAX=1.6,HANG=.7,SWAY=.05}
local SEAT=Color3.fromRGB(78,76,74)
local SHELL=Color3.fromRGB(238,238,236)

local function part(parent,name,size,props)
 local p=Instance.new('Part');p.Name=name;p.Size=size
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Transparency=1
 for k,v in pairs(props or {}) do p[k]=v end
 p.Parent=parent
 return p
end
local function attach(parent,name,cf)
 local a=Instance.new('Attachment');a.Name=name;a.CFrame=cf;a.Parent=parent
 return a
end
-- An attachment at `pos` whose primary axis (X) points along `axis`.
local function axisAt(parent,name,pos,axis,second)
 return attach(parent,name,CFrame.fromMatrix(pos,axis,second))
end
local function groundBelow(from,ignore)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=ignore;params.IgnoreWater=false
 local hit=workspace:Raycast(from,Vector3.new(0,-400,0),params)
 return hit and hit.Position.Y
end
local function ignoreList(model)
 local list={model}
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list,pl.Character) end end
 return list
end
local function parts(model)
 local body=model:FindFirstChild('Body');local saddle=model:FindFirstChild('Saddle');local arm=model:FindFirstChild('Arm')
 if not (body and saddle and arm) then return nil end
 return {model=model,body=body,saddle=saddle,arm=arm,push=body:FindFirstChild('Push'),hold=body:FindFirstChild('Hold'),
  lean=body:FindFirstChild('Lean'),ride=arm:FindFirstChild('Ride'),spring=arm:FindFirstChild('Bounce'),
  roll=body:FindFirstChild('Roll'),spin=model:FindFirstChild('Spin')}
end

------------------------------------------------------------------ motion
-- Shared by the server (empty, rolling after you) and the rider's client:
-- `state` {speed, yaw, hop, turn, lastYaw, bumpIn}. Sets the drive, the
-- seat's lean and, now and then, a bump.
function R.newState(body)
 local look=body.CFrame.LookVector
 local yaw=math.atan2(-look.X,-look.Z)
 return {speed=0,yaw=yaw,lastYaw=yaw,hop=0,turn=0,bumpIn=R.BUMP.GAP[1]}
end
function R.bump(m,state,rng)
 rng=rng or Random.new()
 state.hop=rng:NextNumber(R.BUMP.HOP[1],R.BUMP.HOP[2])
 local saddle=m.saddle
 saddle:ApplyImpulse(Vector3.yAxis*saddle.AssemblyMass*rng:NextNumber(R.BUMP.KICK[1],R.BUMP.KICK[2]))
end
function R.apply(m,state,dt,rng)
 local forward=Vector3.new(-math.sin(state.yaw),0,-math.cos(state.yaw))
 local pos=m.body.Position
 local ahead=forward*math.clamp(state.speed*.08,-4,8)
 local ground=groundBelow(pos+Vector3.new(0,6,0)+ahead,ignoreList(m.model))
 local want=(ground or pos.Y-R.RADIUS)+R.RADIUS
 local climb=math.clamp((want-pos.Y)*8,-90,90)
 state.hop*=math.exp(-R.BUMP.HOP_DECAY*dt)
 m.push.VectorVelocity=forward*state.speed+Vector3.new(0,climb+state.hop,0)
 m.hold.CFrame=CFrame.Angles(0,state.yaw,0)
 -- The turn's pull: speed x yaw rate, as an angle against gravity. Turning
 -- left (yaw rising) throws you right: a positive hinge angle.
 local rate=(state.yaw-state.lastYaw)/math.max(dt,1e-3);state.lastYaw=state.yaw
 state.turn+=(rate-state.turn)*math.min(1,dt*R.LEAN.SMOOTH)
 local pull=math.deg(math.atan2(state.speed*state.turn,workspace.Gravity))
 m.lean.TargetAngle=math.clamp(pull*R.LEAN.GAIN,-R.LEAN.MAX,R.LEAN.MAX)
 if math.abs(state.speed)>R.BUMP.MIN then
  state.bumpIn-=dt*(.45+math.abs(state.speed)/R.TOP_SPEED)
  if state.bumpIn<=0 then
   rng=rng or Random.new()
   R.bump(m,state,rng);state.bumpIn=rng:NextNumber(R.BUMP.GAP[1],R.BUMP.GAP[2])
  end
 end
end

------------------------------------------------------------------ server
-- The saddle's spring for whoever (if anyone) sits on it: a trot at
-- RIDE.HZ, resting where it was built.
local function tune(m)
 local mass=m.saddle.AssemblyMass
 local w=2*math.pi*R.RIDE.HZ
 local k=mass*w*w
 m.spring.Stiffness=k
 m.spring.Damping=2*R.RIDE.ZETA*math.sqrt(k*mass)
 m.spring.FreeLength=m.restLength+mass*workspace.Gravity/k
end

local function build(parent,owner,at,yaw)
 local model=Instance.new('Model');model.Name='Roller_'..owner.UserId
 model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 model:SetAttribute('Owner',owner.UserId)
 local base=CFrame.new(at)*CFrame.Angles(0,yaw,0)
 local body=part(model,'Body',Vector3.one*R.RADIUS*2,{Shape=Enum.PartType.Ball,CanCollide=true,
  CustomPhysicalProperties=PhysicalProperties.new(1,0,0,100,1)})
 body.CFrame=base
 local spin=part(model,'Spin',Vector3.one,{Massless=true})
 spin.CFrame=base
 local roll=Instance.new('Motor6D');roll.Name='Roll';roll.Part0=body;roll.Part1=spin;roll.Parent=body
 local arm=part(model,'Arm',Vector3.one)
 arm.CFrame=base
 local rest=R.RADIUS+R.RIDE.LIFT+.25
 local saddle=Instance.new('VehicleSeat');saddle.Name='Saddle';saddle.Size=Vector3.new(2.6,.5,2.6);saddle.Color=SEAT
 saddle.Material=Enum.Material.SmoothPlastic;saddle.TopSurface=Enum.SurfaceType.Smooth;saddle.BottomSurface=Enum.SurfaceType.Smooth
 saddle.MaxSpeed=0;saddle.Torque=0;saddle.HeadsUpDisplay=false;saddle.CanTouch=false;saddle.CanQuery=false
 saddle:SetAttribute('Roller',true);saddle.CFrame=base*CFrame.new(0,rest,0);saddle.Parent=model
 -- A low front and back to the saddle.
 for _,z in ipairs({-1.1,1.1}) do
  local lip=part(model,'Lip',Vector3.new(2.6,.45,.4),{Transparency=0,Color=SEAT,Material=Enum.Material.SmoothPlastic,Massless=true})
  lip.CFrame=saddle.CFrame*CFrame.new(0,.45,z)
  local weld=Instance.new('WeldConstraint');weld.Part0=saddle;weld.Part1=lip;weld.Parent=lip
 end
 -- Drive (as the bike's).
 local drive=attach(body,'Drive',CFrame.new())
 local push=Instance.new('LinearVelocity');push.Name='Push';push.Attachment0=drive
 push.RelativeTo=Enum.ActuatorRelativeTo.World;push.MaxForce=math.huge;push.VectorVelocity=Vector3.zero;push.Parent=body
 local hold=Instance.new('AlignOrientation');hold.Name='Hold';hold.Mode=Enum.OrientationAlignmentMode.OneAttachment
 hold.Attachment0=drive;hold.RigidityEnabled=true;hold.CFrame=base.Rotation;hold.Parent=body
 -- The hinge round the ball's middle, along its forward axis.
 local fwd=Vector3.new(0,0,-1)
 local hinge=Instance.new('HingeConstraint');hinge.Name='Lean'
 hinge.Attachment0=axisAt(body,'LeanA',Vector3.zero,fwd,Vector3.yAxis);hinge.Attachment1=axisAt(arm,'LeanB',Vector3.zero,fwd,Vector3.yAxis)
 hinge.ActuatorType=Enum.ActuatorType.Servo;hinge.ServoMaxTorque=math.huge;hinge.AngularSpeed=R.LEAN.SPEED
 hinge.LimitsEnabled=true;hinge.LowerAngle=-R.LEAN.MAX-4;hinge.UpperAngle=R.LEAN.MAX+4;hinge.TargetAngle=0;hinge.Parent=body
 -- The saddle's travel up the arm, and the spring under it.
 local ride=Instance.new('PrismaticConstraint');ride.Name='Ride'
 ride.Attachment0=axisAt(arm,'RideA',Vector3.new(0,rest,0),Vector3.yAxis,Vector3.zAxis)
 ride.Attachment1=axisAt(saddle,'RideB',Vector3.zero,Vector3.yAxis,Vector3.zAxis)
 ride.LimitsEnabled=true;ride.LowerLimit=R.RIDE.LOW;ride.UpperLimit=R.RIDE.HIGH;ride.Restitution=.15;ride.Parent=arm
 local spring=Instance.new('SpringConstraint');spring.Name='Bounce'
 spring.Attachment0=attach(arm,'SpringA',CFrame.new(0,-2,0));spring.Attachment1=attach(saddle,'SpringB',CFrame.new())
 spring.Visible=false;spring.LimitsEnabled=false;spring.Parent=arm
 for _,pair in ipairs({{body,saddle},{body,arm}}) do
  local n=Instance.new('NoCollisionConstraint');n.Part0=pair[1];n.Part1=pair[2];n.Parent=body
 end
 local prompt=Instance.new('ProximityPrompt');prompt.Name='Ride';prompt.ActionText='Ride';prompt.ObjectText='Roller'
 prompt.HoldDuration=0;prompt.MaxActivationDistance=R.RADIUS+9;prompt.RequiresLineOfSight=false;prompt.Parent=body
 model.PrimaryPart=body
 model.Parent=parent
 local m=parts(model)
 m.restLength=rest+2;m.owner=owner;m.prompt=prompt
 tune(m)
 return m
end

-- The shell: the Plated drone (DroneMeshes, loaded by the server) blown up
-- to SIZE and welded to Spin; a plain white ball until it has loaded.
local function dress(m)
 local spin=m.spin
 local fallback=part(m.model,'Shell',Vector3.one*R.SIZE*.94,{Shape=Enum.PartType.Ball,Transparency=0,Color=SHELL,
  Material=Enum.Material.SmoothPlastic,Massless=true,CastShadow=true})
 fallback.CFrame=spin.CFrame
 local weld=Instance.new('WeldConstraint');weld.Part0=spin;weld.Part1=fallback;weld.Parent=fallback
 task.spawn(function()
  local rs=game:GetService('ReplicatedStorage')
  local meshes=rs:WaitForChild('DroneMeshes',60)
  local t=meshes and meshes:WaitForChild('Plated',60)
  if not (t and m.model.Parent) then return end
  local copy=t:Clone()
  local box=copy:GetExtentsSize()
  copy:ScaleTo(copy:GetScale()*R.SIZE/math.max(box.X,box.Y,box.Z))
  copy:PivotTo(spin.CFrame)
  for _,p in ipairs(copy:GetDescendants()) do
   if p:IsA('BasePart') then
    p.Anchored=false;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true
    local w=Instance.new('WeldConstraint');w.Part0=spin;w.Part1=p;w.Parent=p
   end
  end
  copy.Name='Shell';copy.Parent=m.model
  fallback:Destroy()
 end)
end

local function setOwner(m,player)
 for _,p in ipairs({m.body,m.arm,m.saddle}) do pcall(function() p:SetNetworkOwner(player) end) end
end

-- ctx: {parent, park (a ground point to wait at), inSky(y)}.
function R.serve(ctx)
 local self={ctx=ctx,mounts={},rng=Random.new()}
 local folder=ctx.parent:FindFirstChild('Rollers') or Instance.new('Folder')
 folder.Name='Rollers';folder.Parent=ctx.parent
 self.folder=folder
 local function home(player)
  local character=player.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if root and not (ctx.inSky and ctx.inSky(root.Position.Y)) then
   local look=root.CFrame.LookVector
   local side=Vector3.new(look.X,0,look.Z);side=side.Magnitude>.01 and side.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
   return root.Position+side*R.FOLLOW.SIDE,math.atan2(-look.X,-look.Z)
  end
  return ctx.park,0
 end
 local function place(at,model)
  local ground=groundBelow(at+Vector3.new(0,30,0),ignoreList(model)) or at.Y
  return Vector3.new(at.X,ground+R.RADIUS,at.Z)
 end
 function self.own(player,want)
  local m=self.mounts[player]
  if want and not m then
   local at,yaw=home(player)
   m=build(folder,player,place(at,folder),yaw)
   dress(m)
   m.state=R.newState(m.body)
   self.mounts[player]=m
   setOwner(m,nil)
   m.saddle:GetPropertyChangedSignal('Occupant'):Connect(function()
    local humanoid=m.saddle.Occupant
    local rider=humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
    for _,n in ipairs(m.riderNoCollide or {}) do n:Destroy() end
    m.riderNoCollide=nil
    if humanoid and rider~=player then
     -- (Yours only.)
     local weld=m.saddle:FindFirstChild('SeatWeld');if weld then weld:Destroy() end
     humanoid.Sit=false
     return
    end
    if rider then
     m.prompt.Enabled=false
     -- The legs hang round the ball: no knocking into it.
     m.riderNoCollide={}
     for _,p in ipairs(humanoid.Parent:GetDescendants()) do
      if p:IsA('BasePart') then
       local n=Instance.new('NoCollisionConstraint');n.Part0=m.body;n.Part1=p;n.Parent=m.body
       table.insert(m.riderNoCollide,n)
      end
     end
     setOwner(m,rider)
     task.delay(.15,function() if m.saddle.Occupant==humanoid then tune(m) end end)
    else
     m.prompt.Enabled=true
     setOwner(m,nil)
     m.state=R.newState(m.body)
     m.lean.TargetAngle=0
     task.delay(.15,function() if not m.saddle.Occupant then tune(m) end end)
    end
   end)
   m.prompt.Triggered:Connect(function(who)
    if who~=player or m.saddle.Occupant then return end
    local humanoid=who.Character and who.Character:FindFirstChildOfClass('Humanoid')
    if humanoid and humanoid.Health>0 and not humanoid.SeatPart then m.saddle:Sit(humanoid) end
   end)
  elseif not want and m then
   self.mounts[player]=nil
   m.model:Destroy()
  end
 end
 Players.PlayerRemoving:Connect(function(player) self.own(player,false) end)
 -- Empty, it rolls after you (on the ground; it waits while you are up in the sky).
 RunService.Heartbeat:Connect(function(dt)
  dt=math.min(dt,.1)
  for player,m in pairs(self.mounts) do
   if m.saddle.Occupant or not m.body.Parent then continue end
   local state=m.state
   local character=player.Character
   local root=character and character:FindFirstChild('HumanoidRootPart')
   local wantSpeed=0
   local pos=m.body.Position
   if root and not (ctx.inSky and ctx.inSky(root.Position.Y)) then
    local gap=Vector3.new(root.Position.X-pos.X,0,root.Position.Z-pos.Z)
    local d=gap.Magnitude
    if d>R.FOLLOW.TELEPORT or pos.Y<workspace.FallenPartsDestroyHeight+50 then
     local at,yaw=home(player)
     m.model:PivotTo(CFrame.new(place(at,m.model))*CFrame.Angles(0,yaw,0))
     state.speed=0;state.yaw=yaw;state.lastYaw=yaw
    elseif d>R.FOLLOW.NEAR then
     wantSpeed=math.min(R.FOLLOW.SPEED,(d-R.FOLLOW.NEAR)*R.FOLLOW.GAIN)
     local wantYaw=math.atan2(-gap.X,-gap.Z)
     local delta=(wantYaw-state.yaw+math.pi)%(2*math.pi)-math.pi
     local step=R.TURN*1.4*dt
     state.yaw+=math.clamp(delta,-step,step)
    end
   end
   local a=R.FOLLOW.ACCEL*dt
   state.speed+=math.clamp(wantSpeed-state.speed,-a*1.5,a)
   R.apply(m,state,dt,self.rng)
  end
 end)
 return self
end

------------------------------------------------------------------ client
local function sitting(m)
 local humanoid=m.saddle.Occupant
 return humanoid and humanoid.Parent
end
-- A leg joint's rotation `rot` (in its Part0's frame) as its Transform.
local function pose(motor,rot)
 local c0=motor.C0.Rotation
 motor.Transform=c0:Inverse()*rot*c0
end
local function legJoints(character)
 local j={}
 local function find(parentName,name)
  local p=character:FindFirstChild(parentName)
  local m=p and p:FindFirstChild(name)
  return m and m:IsA('Motor6D') and m or nil
 end
 j.lh=find('LeftUpperLeg','LeftHip');j.rh=find('RightUpperLeg','RightHip')
 j.lk=find('LeftLowerLeg','LeftKnee');j.rk=find('RightLowerLeg','RightKnee')
 if not (j.lh and j.rh) then
  -- R6
  j.lh=find('Torso','Left Hip');j.rh=find('Torso','Right Hip');j.r6=true
 end
 return (j.lh and j.rh) and j or nil
end

-- Every client: roll every shell and pose every rider; the rider's client
-- also drives.
function R.client(player)
 local views={} -- model -> {angle, x, xv, lastExt, joints, character}
 local rng=Random.new()
 local driving -- {m, state, seat}
 local folder -- MiningAway.Map.Rollers (R.serve)
 local function findModel(seat) return seat and seat.Parent and seat.Parent.Parent and seat.Parent.Parent.Name=='Rollers' and seat.Parent or nil end
 local function stopDriving()
  if driving then
   local camera=workspace.CurrentCamera
   local humanoid=player.Character and player.Character:FindFirstChildOfClass('Humanoid')
   if camera and humanoid and camera.CameraSubject==driving.m.body then camera.CameraSubject=humanoid end
  end
  driving=nil
 end
 local function startDriving(seat)
  local model=findModel(seat)
  local m=model and parts(model)
  if not (m and m.push and m.hold and m.lean) then return end
  driving={m=m,state=R.newState(m.body),seat=seat}
  -- The camera rides the ball, not the bouncing saddle.
  local camera=workspace.CurrentCamera
  if camera then camera.CameraSubject=m.body end
 end
 local function watch(character)
  local humanoid=character:WaitForChild('Humanoid',10)
  if not humanoid or character~=player.Character then return end
  humanoid.Seated:Connect(function(active,seat)
   if active and seat and seat:GetAttribute('Roller')==true then startDriving(seat) else stopDriving() end
  end)
 end
 player.CharacterAdded:Connect(watch)
 if player.Character then task.spawn(watch,player.Character) end

 RunService.Heartbeat:Connect(function(dt)
  if not driving then return end
  local seat=driving.seat
  if not seat.Parent or not seat.Occupant or seat.Occupant.Parent~=player.Character then stopDriving();return end
  dt=math.min(dt,.1)
  -- (Sitting in a VehicleSeat hands the camera to the seat; keep it on the ball.)
  local camera=workspace.CurrentCamera
  if camera and camera.CameraSubject==seat then camera.CameraSubject=driving.m.body end
  local state=driving.state
  local throttle,steer=seat.ThrottleFloat,seat.SteerFloat
  if throttle>0 then state.speed=math.min(R.TOP_SPEED,state.speed+R.ACCEL*dt)
  elseif throttle<0 then state.speed=math.max(-R.TOP_SPEED*.3,state.speed-(state.speed>0 and R.BRAKE or R.ACCEL)*dt)
  else state.speed*=math.exp(-R.DRAG*dt) end
  local grip=1/(1+math.abs(state.speed)/80)
  state.yaw-=steer*R.TURN*(.45+.55*grip)*dt*(state.speed<0 and -1 or 1)
  R.apply(driving.m,state,dt,rng)
 end)

 -- After the animations, before physics: the roll and the legs.
 RunService.PreSimulation:Connect(function(dt)
  dt=math.min(dt,.1)
  if not (folder and folder.Parent) then
   local root=workspace:FindFirstChild('MiningAway');local map=root and root:FindFirstChild('Map')
   folder=map and map:FindFirstChild('Rollers')
   if not folder then return end
  end
  for _,model in ipairs(folder:GetChildren()) do
   local m=parts(model)
   if not (m and m.roll) then continue end
   local v=views[model]
   if not v then
    v={angle=0,x=0,xv=0,lastExt=0}
    views[model]=v
    model.Destroying:Connect(function() views[model]=nil end)
    -- The E to ride is the owner's alone.
    local prompt=m.body:FindFirstChild('Ride')
    if prompt and model:GetAttribute('Owner')~=player.UserId then
     prompt.Enabled=false
     prompt:GetPropertyChangedSignal('Enabled'):Connect(function() if prompt.Enabled then prompt.Enabled=false end end)
    end
   end
   -- Roll by the ground covered along its forward axis.
   local vel=m.body.AssemblyLinearVelocity
   local along=vel:Dot(m.body.CFrame.LookVector)
   v.angle=(v.angle-along*dt/R.RADIUS)%(2*math.pi)
   m.roll.Transform=CFrame.Angles(v.angle,0,0)
   -- The rider's legs.
   local character=sitting(m)
   if character~=v.character then v.character=character;v.joints=character and legJoints(character) or nil;v.x=0;v.xv=0 end
   local j=v.joints
   if j and j.lh.Parent and m.ride then
    local L=R.LEGS
    local ext=m.ride.CurrentPosition
    local extVel=(ext-v.lastExt)/math.max(dt,1e-3);v.lastExt=ext
    -- The leg hinge: a damped spring chasing the saddle's travel and speed.
    local target=math.clamp(ext*L.TRAVEL+extVel*L.VEL,-.3,L.MAX)
    v.xv+=(L.W*L.W*(target-v.x)-2*L.ZETA*L.W*v.xv)*dt
    v.x+=v.xv*dt
    local x=math.clamp(v.x,-.4,L.MAX)
    -- Legs keep hanging down as the seat slides round the ball.
    local hang=math.rad(m.lean and m.lean.CurrentAngle or 0)*L.HANG
    local sway=math.sin(v.angle*2)*L.SWAY*math.clamp(math.abs(along)/40,0,1)
    local pitch=L.PITCH+x*L.FLOP.PITCH
    local spread=L.SPREAD+x*L.FLOP.SPREAD
    local knee=L.KNEE+x*L.FLOP.KNEE
    local side=CFrame.Angles(0,0,hang)
    pose(j.lh,side*CFrame.Angles(pitch+sway,0,0)*CFrame.Angles(0,0,-spread))
    pose(j.rh,side*CFrame.Angles(pitch-sway,0,0)*CFrame.Angles(0,0,spread))
    if j.lk then pose(j.lk,CFrame.Angles(-knee,0,0)) end
    if j.rk then pose(j.rk,CFrame.Angles(-knee,0,0)) end
   end
  end
 end)
end

return R
