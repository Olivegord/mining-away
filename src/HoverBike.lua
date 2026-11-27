-- The hover bike (owner, Nov 27: "create a hover bike near spawn so that i can get around
-- the map super duper fast" ... "it can just be a flat rock with a square chair").
-- A flat slab of rock with a square seat on it, parked hovering beside spawn. Sit on it:
-- W/S throttle, A/D turn, jump to get off. The server builds it and hands the rider
-- network ownership; the rider's client flies it (like walking, movement is the
-- client's). Left empty it settles where it stopped and drifts back to its pad later.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local H={}
H.HOVER=3.2       -- studs between the ground and the slab's underside
H.TOP_SPEED=140   -- studs/s (walking is 16)
H.ACCEL=70        -- studs/s^2 under throttle
H.BRAKE=140       -- studs/s^2 when reversing against motion
H.DRAG=.9         -- fraction of speed lost per second with no throttle
H.TURN=2.4        -- rad/s at low speed
H.RETURN_AFTER=45 -- seconds empty before it drifts home
local ROCK=Color3.fromRGB(118,116,112)
local SEAT=Color3.fromRGB(78,76,74)

local function part(parent,name,size,color,material)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.Color=color;p.Material=material
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end

local function groundBelow(from,ignore)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=ignore;params.IgnoreWater=false
 local hit=workspace:Raycast(from,Vector3.new(0,-400,0),params)
 return hit and hit.Position.Y
end

-- Server: build the bike beside spawn and manage who flies it.
function H.mount(parent,spawnPosition,facing)
 local old=parent:FindFirstChild('HoverBike');if old then old:Destroy() end
 local model=Instance.new('Model');model.Name='HoverBike';model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local slab=part(model,'Slab',Vector3.new(5,1.1,8),ROCK,Enum.Material.Slate)
 local seat=Instance.new('VehicleSeat');seat.Name='Seat';seat.Size=Vector3.new(2.6,1,2.6);seat.Color=SEAT
 seat.Material=Enum.Material.SmoothPlastic;seat.TopSurface=Enum.SurfaceType.Smooth;seat.BottomSurface=Enum.SurfaceType.Smooth
 seat.MaxSpeed=0;seat.Torque=0;seat.HeadsUpDisplay=false;seat:SetAttribute('HoverBike',true);seat.Parent=model
 local back=part(model,'Back',Vector3.new(2.6,2.6,.5),SEAT,Enum.Material.SmoothPlastic)
 model.PrimaryPart=slab
 -- Pad: beside spawn, 12 studs to the right of where a new player looks.
 local look=Vector3.new(facing.X,0,facing.Z);look=look.Magnitude>.01 and look.Unit or Vector3.new(0,0,-1)
 local right=look:Cross(Vector3.yAxis)
 local spot=spawnPosition+right*12+look*4
 local ground=groundBelow(spot+Vector3.new(0,40,0),{model}) or spawnPosition.Y-.5
 local pad=CFrame.lookAt(Vector3.new(spot.X,ground+H.HOVER+.55,spot.Z),Vector3.new(spot.X,ground+H.HOVER+.55,spot.Z)+look)
 slab.CFrame=pad
 seat.CFrame=pad*CFrame.new(0,1.05,.6)
 back.CFrame=pad*CFrame.new(0,1.85,1.65)
 for _,p in ipairs({seat,back}) do
  local weld=Instance.new('WeldConstraint');weld.Part0=slab;weld.Part1=p;weld.Parent=slab
 end
 for _,p in ipairs({slab,seat,back}) do p.Anchored=true;p.CanTouch=p==seat;p.Massless=p~=slab end
 local at=Instance.new('Attachment');at.Name='Drive';at.Parent=slab
 local push=Instance.new('LinearVelocity');push.Name='Push';push.Attachment0=at
 push.RelativeTo=Enum.ActuatorRelativeTo.World;push.MaxForce=math.huge;push.Enabled=false;push.Parent=slab
 local hold=Instance.new('AlignOrientation');hold.Name='Hold';hold.Mode=Enum.OrientationAlignmentMode.OneAttachment
 hold.Attachment0=at;hold.RigidityEnabled=true;hold.Enabled=false;hold.CFrame=pad.Rotation;hold.Parent=slab
 model:SetAttribute('Pad',pad.Position);model:SetAttribute('PadYaw',math.atan2(-look.X,-look.Z))
 model.Parent=parent
 -- Gentle bob while parked.
 local emptySince=os.clock();local bob=0
 local function park(cf)
  for _,p in ipairs({slab,seat,back}) do p.Anchored=true end
  model:PivotTo(cf)
 end
 local function rest() return model:GetPivot() end
 local resting=rest()
 seat:GetPropertyChangedSignal('Occupant'):Connect(function()
  local humanoid=seat.Occupant
  local player=humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
  if player then
   push.Enabled=true;hold.Enabled=true;push.VectorVelocity=Vector3.zero
   for _,p in ipairs({slab,seat,back}) do p.Anchored=false end
   pcall(function() slab:SetNetworkOwner(player) end)
  else
   push.Enabled=false;hold.Enabled=false
   local cf=slab.CFrame;local yaw=select(2,cf:ToOrientation())
   local ground=groundBelow(cf.Position,{model}) or cf.Position.Y-H.HOVER-.55
   resting=CFrame.new(cf.X,ground+H.HOVER+.55,cf.Z)*CFrame.Angles(0,yaw,0)
   park(resting);emptySince=os.clock()
  end
 end)
 RunService.Heartbeat:Connect(function(dt)
  if not model.Parent or seat.Occupant then return end
  bob+=dt
  if os.clock()-emptySince>H.RETURN_AFTER and (resting.Position-pad.Position).Magnitude>1 then resting=pad end
  local lift=math.sin(bob*1.6)*.18
  local target=resting*CFrame.new(0,lift,0)
  local now=model:GetPivot()
  local k=1-math.exp(-dt*((now.Position-target.Position).Magnitude>8 and .8 or 6))
  park(now:Lerp(target,k))
 end)
 return model
end

-- Client: fly the bike you are sitting on.
function H.drive(player)
 local state={speed=0,yaw=0,bank=0}
 local conn
 local function stop() if conn then conn:Disconnect();conn=nil end end
 local function fly(seat)
  stop()
  local model=seat.Parent;local slab=model and model:FindFirstChild('Slab')
  local push=slab and slab:FindFirstChild('Push');local hold=slab and slab:FindFirstChild('Hold')
  if not (push and hold) then return end
  local look=slab.CFrame.LookVector;state.yaw=math.atan2(-look.X,-look.Z);state.speed=0;state.bank=0
  conn=RunService.Heartbeat:Connect(function(dt)
   if not seat.Parent or not seat.Occupant or seat.Occupant.Parent~=player.Character then stop();return end
   dt=math.min(dt,.1)
   local throttle,steer=seat.ThrottleFloat,seat.SteerFloat
   if throttle>0 then state.speed=math.min(H.TOP_SPEED,state.speed+H.ACCEL*dt)
   elseif throttle<0 then state.speed=math.max(-H.TOP_SPEED*.3,state.speed-(state.speed>0 and H.BRAKE or H.ACCEL)*dt)
   else state.speed*=math.exp(-H.DRAG*dt) end
   local grip=1/(1+math.abs(state.speed)/90) -- turns wider at speed
   state.yaw-=steer*H.TURN*(.45+.55*grip)*dt*(state.speed<0 and -1 or 1)
   state.bank+=((-steer*math.clamp(math.abs(state.speed)/H.TOP_SPEED,0,1)*.35)-state.bank)*math.min(1,dt*6)
   local forward=Vector3.new(-math.sin(state.yaw),0,-math.cos(state.yaw))
   local pos=slab.Position
   local ignore={model,player.Character}
   local ground=groundBelow(pos+Vector3.new(0,6,0)+forward*math.clamp(state.speed*.12,0,10),ignore)
   local want=(ground or pos.Y-H.HOVER-.55)+H.HOVER+.55
   local climb=math.clamp((want-pos.Y)*6,-60,90)
   push.VectorVelocity=forward*state.speed+Vector3.new(0,climb,0)
   hold.CFrame=CFrame.Angles(0,state.yaw,0)*CFrame.Angles(-climb/400,0,state.bank)
  end)
 end
 local function watch(character)
  local humanoid=character:WaitForChild('Humanoid',10)
  if not humanoid or character~=player.Character then return end
  humanoid.Seated:Connect(function(active,seat)
   if active and seat and seat:GetAttribute('HoverBike')==true then fly(seat) else stop() end
  end)
 end
 player.CharacterAdded:Connect(watch)
 if player.Character then task.spawn(watch,player.Character) end
end

return H
