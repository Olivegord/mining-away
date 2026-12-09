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
-- After the first ride (owner, Dec 6): "player is just winging wildly ...
-- no visible seat. player should be sitting down. i also did not see any of
-- the bumps. also ball should be like 3x size"; "rolling relative to the
-- ground so no sliding effect"; "leave a trail of temporary offset rocks
-- (and the model should also be like 2 studs in the ground so its not like
-- rolling on one tiny tip".
--
-- A body wearing the Roller shell (Items.SHELL.Roller, two cores) gives its
-- owner one: the Plated shell blown up to SIZE, sunk SINK into the ground.
-- Left alone it rolls after you; E beside it (yours only) to ride: W/S
-- throttle, A/D turn, jump to get off.
--   Body  an invisible ball (its middle RADIUS over the ground), driven like
--         the bike was: LinearVelocity along the ground, AlignOrientation
--         upright on its yaw. A bump is a real hop of the whole ball.
--   Spin  the shell, on a Motor6D. Every client rolls it by the ground it
--         covers, about the axis across its real travel, at the radius it
--         stands on: no slide, and turning does not twist it.
--   Seat  an invisible VehicleSeat on a Motor6D from the ball's middle: one
--         rigid assembly (the first build hung it on constraints and the
--         rider swung loose). Every client runs its suspension and its slide
--         round the sphere as a spring and a damped hinge (SPRING, LEAN),
--         driven by the ball's own replicated hops and turns.
-- The rider keeps the sit animation; every client adds the saddle on top
-- (LEGS): thighs a little down and out, and a damped leg hinge the bumps
-- throw up (thighs and knees) that flops back. Behind it each client drops
-- the rocks the shell shoves aside (TRAIL), draws its track, dust and grit,
-- and plays its roll and its thuds (FX, SOUND). Server: R.serve. Client: R.client.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local TweenService=game:GetService('TweenService')
local R={}
R.SIZE=13.5         -- the shell across (studs) (Dec 6: 27, then "should be half size")
R.SINK=2            -- how deep the shell stands in the ground
R.RADIUS=R.SIZE/2-R.SINK -- its middle over the ground: the ball that touches it, and the radius it rolls on
R.TOP_SPEED=40      -- studs/s riding (walking is 16; was 110: "move a lot slower")
R.ACCEL=22
R.BRAKE=50
R.DRAG=.9
R.TURN=1.6          -- rad/s at low speed, wider at speed
R.FOLLOW={NEAR=R.RADIUS+10,SPEED=26,GAIN=2,ACCEL=30,TELEPORT=240,SIDE=R.RADIUS+6}
-- The hub's own Roller (owner, Dec 6: "also spawn it in the hub ... like at
-- the bottom"), parked on the ground under the sky station where the bike
-- was. (Owner, Dec 8: "while the ball can stay in the world, make sure that
-- it is a shell you buy": it is a showpiece now. Nobody rides it; its E
-- says where the shell is sold, ctx.hubAsk.) Moved off its place, AFTER
-- seconds it rolls home (straight back in place if it is farther than
-- FOLLOW.TELEPORT), stopping within NEAR.
R.HUB={AFTER=45,NEAR=3}
-- A bump: the ball rolls over a rock in the ground and jolts (owner, Dec 6:
-- "the jumping is weird. its like actual jumping. instead it should be like
-- hitting rocks. like a little jarring bump, not on a timer, and not
-- animated slowly"; the 7-12 stud hops before were "more upwards force on
-- jumps"). The ground hides rocks: one in a CELL-stud square at CHANCE, at
-- a place and size fixed by the square (every server, every client, the same
-- rocks). Its middle passing within HIT of one kicks the ball HOP studs/s up
-- (by the rock's size and the speed, none below MIN), falling at G: about a
-- stud up, a sixth of a second off the ground.
R.BUMP={MIN=5,CELL=5,CHANCE=.18,HIT=1.6,SIZE={.55,1},HOP={18,25},G=290}
-- (Owner, Dec 8: "the ball you ride should NOT bump the camaera, or have a
-- sound. it should bump the player higher, but the camera is on the ball".
-- The ball no longer hops on a rock, so the camera, which rides over the
-- ball (Eye), stays level, and the bump makes no thud. The rider is thrown
-- instead: every client sees the ball pass a rock (the same rocks
-- everywhere, R.rockIn) and throws the seat up HOP studs/s (by the rock's
-- size and the speed), falling at G, about one and a half to two and a half
-- studs up; it lands into the spring (LAND of its fall speed) and the legs
-- flop (FLOP rad/s on the way up and on landing). PITCH tips the rider back
-- a little per stud/s of the throw.)
-- (Owner, Dec 8: "the jump on riding the ball is janky, it looks bad". The
-- tip followed the throw's speed outright, so it snapped back as the
-- rider left the ball and flat again on landing; now it eases (TIP: a spring,
-- rad/s, damping) toward that, and the ball's climb is smoothed (SMOOTH,
-- per second) before its jolts reach the seat and legs, so the ground's
-- every little step and the network's jitter no longer shake the rider.)
R.RIDE={HOP={17,22},G=95,LAND=.35,FLOP=1.1,PITCH=.012,TIP={W=14,ZETA=.75},SMOOTH=12}
-- The seat: its spring (Hz, damping ratio; KICK: how much of a change in
-- the ball's climb it takes; LOW/HIGH travel) and its hinge round the ball
-- (degrees of slide per degree of the turn's pull, at most MAX; W, ZETA).
R.SPRING={HZ=5,ZETA=.35,KICK=.7,LOW=-.6,HIGH=1.4} -- (2.1 Hz before: a slow sway; a hit is a quick jolt)
R.LEAN={GAIN=.45,MAX=8,W=6,ZETA=.55}
-- Where the rider sits (owner: "it looks like you are standing. the rear of
-- the player should be sitting on the ball (and a little in for good
-- measure)"); then "just raise the player to the top": each client
-- measures how far the rider's hips are over the seat and sets the seat so
-- the bottom of the hips is INSET under the shell's very top (SURFACE of
-- SIZE/2: 1 is the highest point of the scaled shell).
R.SURFACE=1
R.INSET=0
-- Legs (radians; owner: "legs should be straight out, not like a chair";
-- "for the legs on a bump, hips through feet should be a solid stick"), in
-- place of the sit animation's: straight, OUT to each side round the ball
-- and a little FWD, knees always straight. A bump throws them up at the
-- hips: the leg hinge (a damped spring, W, ZETA) is kicked by every jolt of
-- the ball's climb (KICK rad/s per stud/s beyond JOLT a frame), and its
-- swing adds FLOP: each leg, one stiff stick, swings up and out and back.
-- (Then: "make sure the legs are facing forwards": forward and down, a
-- little apart; then "level it a BIT, but not 90": about 63 degrees.)
R.LEGS={OUT=.3,FWD=1.1,FLOP={OUT=.25,FWD=.75},W=16,ZETA=.3,KICK=.3,JOLT=1,MAX=1.5}
-- Rocks shoved aside: every EVERY studs rolled, one each side where the
-- shell meets the ground (its ring there, plus SPREAD), SIZE across, gone
-- after LIFE seconds over FADE; at most CAP on a client.
R.TRAIL={EVERY=1.8,SPREAD={0,2.2},SIZE={.5,1.4},LIFE={4,6},FADE=1.2,CAP=220,BACK=1.2}
-- What it leaves and makes (owner: "make sure it has beams and particles for
-- trails, and has a noise while riding"), on every client: a TRACK pressed
-- in the ground behind it (a Trail between two points where the shell meets
-- the ground, WIDTH of that ring, LIFE seconds) and a thin bright RUT at
-- each edge; DUST rolled up behind and GRIT thrown back (per second at full
-- speed); a HIT, where the ball jolts up off a rock, bursts both, throws a
-- rock out and thuds. The rolling sound (ROLL, looped over REGION) rises
-- in pitch and volume with speed, softer with no one riding.
R.FX={TRACK={WIDTH=.75,LIFE=2.6},RUT={LIFE=1.4},DUST=26,GRIT=40,HIT={DUST=10,GRIT=22,JOLT=8,GAP=.12}}
R.SOUND={ROLL='9125875480',REGION={1,8},VOLUME=.55,EMPTY=.5,PITCH={.62,1},
 THUD={'9118598279','9118598469'},THUD_VOLUME=.7,EARTH='9113806729',EARTH_VOLUME=.3,RANGE=110}
local SHELL=Color3.fromRGB(238,238,236)

local function part(parent,name,size,props)
 local p=Instance.new('Part');p.Name=name;p.Size=size
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Transparency=1
 for k,v in pairs(props or {}) do p[k]=v end
 p.Parent=parent
 return p
end
local function ray(from,ignore,length)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=ignore;params.IgnoreWater=false
 return workspace:Raycast(from,Vector3.new(0,-(length or 400),0),params)
end
local function groundBelow(from,ignore)
 local hit=ray(from,ignore)
 return hit and hit.Position.Y
end
local function ignoreList(model)
 local list={model}
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list,pl.Character) end end
 return list
end
local function parts(model)
 local body=model:FindFirstChild('Body');local seat=model:FindFirstChild('Seat')
 if not (body and seat) then return nil end
 return {model=model,body=body,seat=seat,push=body:FindFirstChild('Push'),hold=body:FindFirstChild('Hold'),
  roll=body:FindFirstChild('Roll'),joint=body:FindFirstChild('SeatJoint'),eye=model:FindFirstChild('Eye')}
end

------------------------------------------------------------------ motion
-- Shared by the server (empty, rolling after you) and the rider's client:
-- `state` {speed, yaw, hopY, hopV, rock (the square of the rock under it)}.
function R.newState(body)
 local look=body.CFrame.LookVector
 return {speed=0,yaw=math.atan2(-look.X,-look.Z),hopY=0,hopV=0}
end
-- The rock hidden in square (cx, cz), if there is one: its point and size.
local function mix(a,b,k)
 local n=bit32.bxor(a*73856093,b*19349663,k*83492791)
 n=bit32.bxor(n,bit32.rshift(n,13));n=(n*1664525+1013904223)%4294967296 -- (exact: under 2^53)
 return bit32.bxor(n,bit32.rshift(n,16))/4294967296
end
function R.rockIn(cx,cz)
 local B=R.BUMP
 if mix(cx,cz,1)>=B.CHANCE then return nil end
 return Vector3.new((cx+mix(cx,cz,2))*B.CELL,0,(cz+mix(cx,cz,3))*B.CELL),B.SIZE[1]+(B.SIZE[2]-B.SIZE[1])*mix(cx,cz,4)
end
-- The rock the ball's middle is over now (its square's key and its size).
local function rockUnder(pos)
 local B=R.BUMP
 local cx,cz=math.floor(pos.X/B.CELL),math.floor(pos.Z/B.CELL)
 for dx=-1,1 do for dz=-1,1 do
  local at,size=R.rockIn(cx+dx,cz+dz)
  if at and (Vector3.new(pos.X,0,pos.Z)-at).Magnitude<B.HIT then return (cx+dx)..','..(cz+dz),size end
 end end
 return nil
end
function R.apply(m,state,dt,rng)
 local forward=Vector3.new(-math.sin(state.yaw),0,-math.cos(state.yaw))
 local pos=m.body.Position
 local ahead=forward*math.clamp(state.speed*.08,-4,8)
 local ground=groundBelow(pos+Vector3.new(0,6,0)+ahead,ignoreList(m.model))
 -- The hop: a little ballistic arc of the whole ball.
 if state.hopY>0 or state.hopV>0 then
  state.hopV-=R.BUMP.G*dt;state.hopY+=state.hopV*dt
  if state.hopY<=0 then state.hopY=0;state.hopV=0 end
 end
 local want=(ground or pos.Y-R.RADIUS)+R.RADIUS+state.hopY
 -- (The hop's own speed goes straight in: a jolt, not eased toward.)
 local climb=math.clamp((want-pos.Y)*14+state.hopV,-120,120)
 m.push.VectorVelocity=forward*state.speed+Vector3.new(0,climb,0)
 m.hold.CFrame=CFrame.Angles(0,state.yaw,0)
 -- (Over a rock the ball no longer jolts: the rider is thrown, R.RIDE, on every client.)
end

------------------------------------------------------------------ server
-- (owner nil: the hub's, anyone's to ride.)
local function build(parent,owner,at,yaw)
 local model=Instance.new('Model');model.Name=owner and 'Roller_'..owner.UserId or 'Roller_Hub'
 model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 if owner then model:SetAttribute('Owner',owner.UserId) end
 local base=CFrame.new(at)*CFrame.Angles(0,yaw,0)
 local body=part(model,'Body',Vector3.one*R.RADIUS*2,{Shape=Enum.PartType.Ball,CanCollide=true,
  CustomPhysicalProperties=PhysicalProperties.new(1,0,0,100,1)})
 body.CFrame=base
 local spin=part(model,'Spin',Vector3.one,{Massless=true})
 spin.CFrame=base
 local roll=Instance.new('Motor6D');roll.Name='Roll';roll.Part0=body;roll.Part1=spin;roll.Parent=body
 -- The seat: invisible, on the shell's top, jointed to the ball's middle
 -- (its Transform is the suspension and the slide, R.client).
 local top=R.SIZE/2*R.SURFACE+.25
 local seat=Instance.new('VehicleSeat');seat.Name='Seat';seat.Size=Vector3.new(2.6,.5,2.6);seat.Transparency=1
 seat.MaxSpeed=0;seat.Torque=0;seat.HeadsUpDisplay=false;seat.CanTouch=false;seat.CanCollide=false;seat.CanQuery=false;seat.Massless=true
 seat:SetAttribute('Roller',true);seat.CFrame=base*CFrame.new(0,top,0);seat.Parent=model
 local joint=Instance.new('Motor6D');joint.Name='SeatJoint';joint.Part0=body;joint.Part1=seat
 joint.C0=CFrame.new();joint.C1=CFrame.new(0,-top,0);joint.Parent=body
 -- What the rider's camera follows: over the ball, hopping with it, not bouncing with the seat.
 local eye=part(model,'Eye',Vector3.one,{Massless=true})
 eye.CFrame=base*CFrame.new(0,top+3,0)
 local weld=Instance.new('WeldConstraint');weld.Part0=body;weld.Part1=eye;weld.Parent=eye
 local drive=Instance.new('Attachment');drive.Name='Drive';drive.Parent=body
 local push=Instance.new('LinearVelocity');push.Name='Push';push.Attachment0=drive
 push.RelativeTo=Enum.ActuatorRelativeTo.World;push.MaxForce=math.huge;push.VectorVelocity=Vector3.zero;push.Parent=body
 local hold=Instance.new('AlignOrientation');hold.Name='Hold';hold.Mode=Enum.OrientationAlignmentMode.OneAttachment
 hold.Attachment0=drive;hold.RigidityEnabled=true;hold.CFrame=base.Rotation;hold.Parent=body
 local prompt=Instance.new('ProximityPrompt');prompt.Name='Ride';prompt.ActionText='Ride';prompt.ObjectText='Roller'
 prompt.HoldDuration=0;prompt.MaxActivationDistance=R.RADIUS+10;prompt.RequiresLineOfSight=false;prompt.Parent=body
 model.PrimaryPart=body
 model.Parent=parent
 local m=parts(model)
 m.owner=owner;m.prompt=prompt
 return m
end

-- The shell: the Plated drone (DroneMeshes, loaded by the server) blown up
-- to SIZE and welded to Spin; a plain white ball until it has loaded.
local function dress(m)
 local spin=m.model:FindFirstChild('Spin')
 local fallback=part(m.model,'Shell',Vector3.one*R.SIZE*.96,{Shape=Enum.PartType.Ball,Transparency=0,Color=SHELL,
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

-- ctx: {parent, park (a ground point: the hub's Roller parks there, and yours
-- waits round it while you are up in the sky), inSky(y)}.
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
  -- (Up in the sky: round the hub's, each in its own place.)
  local angle=(player.UserId%8)/8*2*math.pi
  return ctx.park+Vector3.new(math.cos(angle),0,math.sin(angle))*(R.SIZE+3),0
 end
 local function place(at,model)
  local ground=groundBelow(at+Vector3.new(0,40,0),ignoreList(model)) or at.Y
  return Vector3.new(at.X,ground+R.RADIUS,at.Z)
 end
 -- Riders: `only` (a player); none for the hub's (only false).
 local function ride(m,only)
  pcall(function() m.body:SetNetworkOwner(nil) end)
  m.seat:GetPropertyChangedSignal('Occupant'):Connect(function()
   local humanoid=m.seat.Occupant
   local rider=humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
   if humanoid and (not rider or only==false or (only and rider~=only)) then
    -- (Yours only.)
    local w=m.seat:FindFirstChild('SeatWeld');if w then w:Destroy() end
    humanoid.Sit=false
    return
   end
   m.prompt.Enabled=rider==nil
   pcall(function() m.body:SetNetworkOwner(rider) end)
   if not rider then m.state=R.newState(m.body);m.emptySince=os.clock() end
  end)
  m.prompt.Triggered:Connect(function(who)
   if only==false then if ctx.hubAsk then ctx.hubAsk(who) end;return end
   if (only and who~=only) or m.seat.Occupant then return end
   local humanoid=who.Character and who.Character:FindFirstChildOfClass('Humanoid')
   if humanoid and humanoid.Health>0 and not humanoid.SeatPart then m.seat:Sit(humanoid) end
  end)
 end
 function self.own(player,want)
  local m=self.mounts[player]
  if want and not m then
   local at,yaw=home(player)
   m=build(folder,player,place(at,folder),yaw)
   dress(m)
   m.state=R.newState(m.body)
   self.mounts[player]=m
   ride(m,player)
  elseif not want and m then
   self.mounts[player]=nil
   m.model:Destroy()
  end
 end
 Players.PlayerRemoving:Connect(function(player) self.own(player,false) end)
 -- The hub's: parked at ctx.park, facing the way the bike did (+Z).
 do
  local hub=build(folder,nil,place(ctx.park,folder),math.pi)
  dress(hub)
  hub.state=R.newState(hub.body)
  hub.emptySince=os.clock()
  hub.prompt.ActionText='Roller Shell';hub.prompt.ObjectText='Shell Shop'
  ride(hub,false)
  self.hub=hub
 end
 -- Empty, it rolls after you (on the ground; it waits while you are up in the sky).
 RunService.Heartbeat:Connect(function(dt)
  dt=math.min(dt,.1)
  for player,m in pairs(self.mounts) do
   if m.seat.Occupant or not m.body.Parent then continue end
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
     state.speed=0;state.yaw=yaw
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
  -- Empty a while, the hub's rolls home.
  local hub=self.hub
  if hub and hub.body.Parent and not hub.seat.Occupant then
   local state=hub.state
   local pos=hub.body.Position
   local gap=Vector3.new(ctx.park.X-pos.X,0,ctx.park.Z-pos.Z)
   local d=gap.Magnitude
   local wantSpeed=0
   if os.clock()-(hub.emptySince or 0)>R.HUB.AFTER then
    if d>R.FOLLOW.TELEPORT or pos.Y<workspace.FallenPartsDestroyHeight+50 then
     hub.model:PivotTo(CFrame.new(place(ctx.park,hub.model))*CFrame.Angles(0,math.pi,0))
     state.speed=0;state.yaw=math.pi
    elseif d>R.HUB.NEAR then
     wantSpeed=math.min(R.FOLLOW.SPEED,d*R.FOLLOW.GAIN)
     local wantYaw=math.atan2(-gap.X,-gap.Z)
     local delta=(wantYaw-state.yaw+math.pi)%(2*math.pi)-math.pi
     local step=R.TURN*1.4*dt
     state.yaw+=math.clamp(delta,-step,step)
    end
   end
   local a=R.FOLLOW.ACCEL*dt
   state.speed+=math.clamp(wantSpeed-state.speed,-a*1.5,a)
   R.apply(hub,state,dt,self.rng)
  end
 end)
 return self
end

------------------------------------------------------------------ client
-- A leg joint's rotation `rot` (in its parent part's frame) as its
-- Transform, in place of the animation's. A joint is a Motor6D (its frame
-- C0) or, in current avatar rigs, an AnimationConstraint (its frame
-- Attachment0's): the first build looked for Motor6Ds only and never
-- found these legs, so the sit animation showed through.
local function pose(joint,rot)
 local frame=joint:IsA('Motor6D') and joint.C0.Rotation or (joint.Attachment0 and joint.Attachment0.CFrame.Rotation) or CFrame.identity
 joint.Transform=frame:Inverse()*rot*frame
end
local function legJoints(character)
 local j={}
 local function find(parentName,name)
  local p=character:FindFirstChild(parentName)
  local m=p and p:FindFirstChild(name)
  return m and (m:IsA('Motor6D') or m:IsA('AnimationConstraint')) and m or nil
 end
 j.lh=find('LeftUpperLeg','LeftHip');j.rh=find('RightUpperLeg','RightHip')
 j.lk=find('LeftLowerLeg','LeftKnee');j.rk=find('RightLowerLeg','RightKnee')
 j.la=find('LeftFoot','LeftAnkle');j.ra=find('RightFoot','RightAnkle')
 if not (j.lh and j.rh) then j.lh=find('Torso','Left Hip');j.rh=find('Torso','Right Hip') end
 return (j.lh and j.rh) and j or nil
end
-- A damped spring step toward `target` (x, v, natural rad/s w, ratio z).
local function spring(x,v,target,w,z,dt)
 v+=(w*w*(target-x)-2*z*w*v)*dt
 return x+v*dt,v
end

-- Every client: roll every shell, run every seat's suspension and slide,
-- pose every rider, drop the rocks; the rider's client also drives.
-- opts.groundColor(x, z): the ground's colour there, or nil (the biome
-- ground is drawn in parts a ray passes through; the ray finds the plain
-- baseplate under it, which is green everywhere).
function R.client(player,opts)
 opts=opts or {}
 local function colorAt(at,hit)
  if opts.groundColor then
   local ok,c=pcall(opts.groundColor,at.X,at.Z)
   if ok and typeof(c)=='Color3' then return c end
  end
  return hit and hit.Instance and hit.Instance:IsA('BasePart') and hit.Instance.Color or Color3.fromRGB(120,116,110)
 end
 local views={}
 local rng=Random.new()
 local driving -- {m, state, seat, zoom}
 local folder -- MiningAway.Map.Rollers (R.serve)
 local rocks=Instance.new('Folder');rocks.Name='RollerRocks';rocks.Parent=workspace
 local rockCount=0
 local function stopDriving()
  if driving then
   local camera=workspace.CurrentCamera
   local humanoid=player.Character and player.Character:FindFirstChildOfClass('Humanoid')
   if camera and humanoid and (camera.CameraSubject==driving.m.eye or camera.CameraSubject==driving.seat) then camera.CameraSubject=humanoid end
   if driving.zoom then player.CameraMinZoomDistance=driving.zoom end
  end
  driving=nil
 end
 local function startDriving(seat)
  local model=seat.Parent
  local m=model and model.Parent and model.Parent.Name=='Rollers' and parts(model)
  if not (m and m.push and m.hold) then return end
  driving={m=m,state=R.newState(m.body),seat=seat,zoom=player.CameraMinZoomDistance}
  -- The camera rides over the ball, back far enough to see it.
  player.CameraMinZoomDistance=math.min(R.SIZE*1.6,player.CameraMaxZoomDistance)
  local camera=workspace.CurrentCamera
  if camera and m.eye then camera.CameraSubject=m.eye end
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
  -- (Sitting in a VehicleSeat hands the camera to the seat; keep it over the ball.)
  local camera=workspace.CurrentCamera
  if camera and camera.CameraSubject==seat and driving.m.eye then camera.CameraSubject=driving.m.eye end
  local state=driving.state
  local throttle,steer=seat.ThrottleFloat,seat.SteerFloat
  if throttle>0 then state.speed=math.min(R.TOP_SPEED,state.speed+R.ACCEL*dt)
  elseif throttle<0 then state.speed=math.max(-R.TOP_SPEED*.3,state.speed-(state.speed>0 and R.BRAKE or R.ACCEL)*dt)
  else state.speed*=math.exp(-R.DRAG*dt) end
  local grip=1/(1+math.abs(state.speed)/80)
  state.yaw-=steer*R.TURN*(.45+.55*grip)*dt*(state.speed<0 and -1 or 1)
  R.apply(driving.m,state,dt,rng)
 end)

 -- A rock the shell shoved aside: out of the furrow to its place, then
 -- sunk away.
 local function rock(at,out,ground)
  if rockCount>=R.TRAIL.CAP then return end
  local s=rng:NextNumber(R.TRAIL.SIZE[1],R.TRAIL.SIZE[2])
  local color=colorAt(at,ground)
  local h,sat,val=color:ToHSV()
  local p=Instance.new('Part');p.Name='Rock';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true
  p.Material=Enum.Material.Slate;p.Color=Color3.fromHSV(h,sat*.8,val*rng:NextNumber(.62,.82))
  p.Size=Vector3.new(s,s*rng:NextNumber(.55,.9),s*rng:NextNumber(.7,1.1))
  local turn=CFrame.Angles(rng:NextNumber(0,6.28),rng:NextNumber(0,6.28),rng:NextNumber(0,6.28))
  local final=CFrame.new(at+out*rng:NextNumber(R.TRAIL.SPREAD[1],R.TRAIL.SPREAD[2])+Vector3.new(0,s*.2,0))*turn
  p.CFrame=CFrame.new(at-Vector3.new(0,s*.4,0))*turn
  p.Parent=rocks
  rockCount+=1
  TweenService:Create(p,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=final}):Play()
  task.delay(rng:NextNumber(R.TRAIL.LIFE[1],R.TRAIL.LIFE[2]),function()
   if not p.Parent then return end
   local t=TweenService:Create(p,TweenInfo.new(R.TRAIL.FADE,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
    {CFrame=final-Vector3.new(0,s,0),Size=p.Size*.3})
   t.Completed:Connect(function() p:Destroy();rockCount-=1 end)
   t:Play()
  end)
 end

 -- After the animations, before physics: roll, seat, legs, rocks.
 local ring=math.sqrt(math.max(0,(R.SIZE/2)^2-R.RADIUS^2)) -- where the shell meets the ground, out from its middle
 -- Its trails, dust, grit and sound (R.FX, R.SOUND): on the ball (which
 -- keeps upright on its yaw, so its back is +Z), at the ground.
 local DUST_TEXTURE='rbxasset://textures/particles/smoke_main.dds'
 local GRIT_TEXTURE='rbxasset://textures/ui/VR/circleWhite.png'
 local function soundGroup()
  local scape=game:GetService('SoundService'):FindFirstChild('DroneBlowerSoundscape')
  return scape and scape:FindFirstChild('Actions')
 end
 local function makeFx(body)
  local fx={}
  local floor=-R.RADIUS+.08
  local function at(name,pos,turn)
   local a=Instance.new('Attachment');a.Name='Roller'..name;a.CFrame=CFrame.new(pos)*(turn or CFrame.identity);a.Parent=body
   return a
  end
  local function trail(name,a0,a1,life,tr)
   local t=Instance.new('Trail');t.Name='Roller'..name;t.Attachment0=a0;t.Attachment1=a1
   t.FaceCamera=false;t.Lifetime=life;t.MinLength=.15;t.LightInfluence=1;t.LightEmission=0
   t.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,tr),NumberSequenceKeypoint.new(.7,(1+tr)/2),NumberSequenceKeypoint.new(1,1)})
   t.WidthScale=NumberSequence.new(1);t.Parent=body
   return t
  end
  local half=ring*R.FX.TRACK.WIDTH
  fx.track=trail('Track',at('TrackL',Vector3.new(-half,floor,0)),at('TrackR',Vector3.new(half,floor,0)),R.FX.TRACK.LIFE,.45)
  fx.ruts={}
  for _,side in ipairs({-1,1}) do
   table.insert(fx.ruts,trail('Rut',at('RutLow',Vector3.new(side*ring,floor+.02,0)),at('RutHigh',Vector3.new(side*ring,floor+.3,0)),R.FX.RUT.LIFE,.2))
  end
  -- Dust and grit at each side where the shell meets the ground, thrown back and up.
  fx.dust={};fx.grit={}
  for _,side in ipairs({-1,1}) do
   local a=at('Spray',Vector3.new(side*ring*.85,floor+.3,ring*.35),CFrame.Angles(math.rad(58),0,side*math.rad(-12)))
   local d=Instance.new('ParticleEmitter');d.Name='RollerDust';d.Texture=DUST_TEXTURE;d.Rate=0
   d.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.1),NumberSequenceKeypoint.new(1,3.4)})
   d.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(.6,.72),NumberSequenceKeypoint.new(1,1)})
   d.Lifetime=NumberRange.new(.8,1.5);d.Speed=NumberRange.new(4,9);d.Drag=3;d.Acceleration=Vector3.new(0,1.2,0)
   d.SpreadAngle=Vector2.new(30,30);d.Rotation=NumberRange.new(0,360);d.RotSpeed=NumberRange.new(-40,40);d.LightInfluence=1
   d.Parent=a;table.insert(fx.dust,d)
   local g=Instance.new('ParticleEmitter');g.Name='RollerGrit';g.Texture=GRIT_TEXTURE;g.Rate=0
   g.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,.1)})
   g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.8,0),NumberSequenceKeypoint.new(1,1)})
   g.Lifetime=NumberRange.new(.35,.75);g.Speed=NumberRange.new(9,17);g.Drag=1;g.Acceleration=Vector3.new(0,-60,0)
   g.SpreadAngle=Vector2.new(22,22);g.LightInfluence=1
   g.Parent=a;table.insert(fx.grit,g)
  end
  local roll=Instance.new('Sound');roll.Name='RollerRoll';roll.SoundId='rbxassetid://'..R.SOUND.ROLL
  roll.Looped=true;roll.PlaybackRegionsEnabled=true;roll.LoopRegion=NumberRange.new(R.SOUND.REGION[1],R.SOUND.REGION[2])
  roll.RollOffMinDistance=12;roll.RollOffMaxDistance=R.SOUND.RANGE;roll.Volume=0;roll.SoundGroup=soundGroup()
  roll.Parent=body;roll:Play()
  fx.roll=roll;fx.volume=0
  return fx
 end
 -- Colours from the ground under it.
 local function tint(fx,color)
  local h,sat,val=color:ToHSV()
  fx.track.Color=ColorSequence.new(Color3.fromHSV(h,math.min(1,sat*1.1),val*.55))
  for _,t in ipairs(fx.ruts) do t.Color=ColorSequence.new(Color3.fromHSV(h,sat*.5,math.min(1,val*1.35+.12))) end
  for _,d in ipairs(fx.dust) do d.Color=ColorSequence.new(color:Lerp(Color3.fromRGB(236,226,206),.45)) end
  for _,g in ipairs(fx.grit) do g.Color=ColorSequence.new(Color3.fromHSV(h,sat,val*.6)) end
 end
 local function thud(body,size)
  local group=soundGroup()
  local function one(id,volume,pitch)
   local sd=Instance.new('Sound');sd.Name='RollerThud';sd.SoundId='rbxassetid://'..id;sd.Volume=volume;sd.PlaybackSpeed=pitch
   sd.RollOffMinDistance=10;sd.RollOffMaxDistance=R.SOUND.RANGE;sd.SoundGroup=group;sd.Parent=body;sd:Play()
   game:GetService('Debris'):AddItem(sd,3)
  end
  one(R.SOUND.THUD[rng:NextInteger(1,#R.SOUND.THUD)],R.SOUND.THUD_VOLUME*(.6+.4*size),rng:NextNumber(.78,.95))
  one(R.SOUND.EARTH,R.SOUND.EARTH_VOLUME*size,rng:NextNumber(.7,.85))
 end
 RunService.PreSimulation:Connect(function(dt)
  dt=math.min(dt,.1)
  if not (folder and folder.Parent) then
   local root=workspace:FindFirstChild('MiningAway');local map=root and root:FindFirstChild('Map')
   folder=map and map:FindFirstChild('Rollers')
   if not folder then return end
  end
  for _,model in ipairs(folder:GetChildren()) do
   local m=parts(model)
   if not (m and m.roll and m.joint) then continue end
   local body=m.body
   local v=views[model]
   if not v then
    local look=body.CFrame.LookVector
    v={spin=CFrame.identity,y=0,yv=0,lean=0,leanV=0,flop=0,flopV=0,lastVy=0,vy=0,tip=0,tipV=0,yaw=math.atan2(-look.X,-look.Z),travel=0,hitAt=0,hy=0,hv=0}
    local ok,fx=pcall(makeFx,body)
    if ok then v.fx=fx;tint(fx,Color3.fromRGB(120,116,110)) else warn('[Roller] '..tostring(fx)) end
    views[model]=v
    model.Destroying:Connect(function() views[model]=nil end)
    -- The E to ride is the owner's alone (the hub's has no owner: anyone's).
    local prompt=body:FindFirstChild('Ride')
    local owner=model:GetAttribute('Owner')
    if prompt and owner and owner~=player.UserId then
     prompt.Enabled=false
     prompt:GetPropertyChangedSignal('Enabled'):Connect(function() if prompt.Enabled then prompt.Enabled=false end end)
    end
   end
   local vel=body.AssemblyLinearVelocity
   local flat=Vector3.new(vel.X,0,vel.Z)
   local speed=flat.Magnitude
   -- Roll: about the axis across its real travel, by the ground covered
   -- over the radius it stands on, held in the world (so a turn of the
   -- ball's yaw does not twist the shell).
   if speed>.05 then
    local axis=Vector3.yAxis:Cross(flat/speed)
    v.spin=CFrame.fromAxisAngle(axis,speed*dt/R.RADIUS)*v.spin -- (the top moves along the travel: (up x d) x up = d)
   end
   m.roll.Transform=body.CFrame.Rotation:Inverse()*v.spin
   -- The seat's spring: a change in the ball's climb throws it (it sinks
   -- as the ball leaps, and pops up as it lands).
   local w=2*math.pi*R.SPRING.HZ
   v.vy+=(vel.Y-v.vy)*math.min(1,dt*R.RIDE.SMOOTH)
   local jolt=v.vy-v.lastVy
   v.yv-=jolt*R.SPRING.KICK;v.lastVy=v.vy
   v.y,v.yv=spring(v.y,v.yv,0,w,R.SPRING.ZETA,dt)
   if v.y<R.SPRING.LOW then v.y=R.SPRING.LOW;v.yv=math.max(v.yv,0) elseif v.y>R.SPRING.HIGH then v.y=R.SPRING.HIGH;v.yv=math.min(v.yv,0) end
   -- The hinge round the ball: a turn's pull slides the seat out of it.
   local look=body.CFrame.LookVector
   local yaw=math.atan2(-look.X,-look.Z)
   local rate=((yaw-v.yaw+math.pi)%(2*math.pi)-math.pi)/math.max(dt,1e-3);v.yaw=yaw
   local along=vel:Dot(look)
   local pull=math.deg(math.atan2(along*rate,workspace.Gravity))
   local target=math.rad(math.clamp(pull*R.LEAN.GAIN,-R.LEAN.MAX,R.LEAN.MAX))
   v.lean,v.leanV=spring(v.lean,v.leanV,target,R.LEAN.W,R.LEAN.ZETA,dt)
   -- Sit the rider's hips into the shell: how far the bottom of the hips
   -- is over the seat's middle (the rig and the sit animation decide it).
   local occupant=m.seat.Occupant
   local hips=occupant and occupant.Parent and (occupant.Parent:FindFirstChild('LowerTorso') or occupant.Parent:FindFirstChild('Torso'))
   local sink=0
   if hips and hips:IsA('BasePart') then
    local over=m.seat.CFrame:PointToObjectSpace(hips.Position-hips.CFrame.UpVector*hips.Size.Y*.5).Y
    v.sit=v.sit and v.sit+(over-v.sit)*math.min(1,dt*8) or over
    -- (the seat's middle is .25 over the shell's top: hips bottom to SURFACE-INSET)
    sink=-R.INSET-.25-v.sit
   else v.sit=nil end
   -- The rider's throw (R.RIDE): over a new rock at speed, the seat is
   -- thrown up and falls back into the spring; the ball stays down.
   local key,rockSize=rockUnder(body.Position)
   local thrown=false
   if key and key~=v.rock and speed>R.BUMP.MIN and v.hy<=0 then
    v.hv=rng:NextNumber(R.RIDE.HOP[1],R.RIDE.HOP[2])*(.6+.4*rockSize)*math.clamp(speed/R.TOP_SPEED,.5,1)
    v.hy=1e-3;thrown=true
    v.flopV+=R.RIDE.FLOP*(.5+.5*rockSize)
   end
   v.rock=key
   if v.hy>0 or v.hv>0 then
    v.hv-=R.RIDE.G*dt;v.hy+=v.hv*dt
    if v.hy<=0 then
     -- down into the spring, and the legs flop again
     v.yv+=v.hv*R.RIDE.LAND;v.flopV+=R.RIDE.FLOP*.6*math.clamp(-v.hv/R.RIDE.HOP[2],0,1)
     v.hy=0;v.hv=0
    end
   end
   v.tip,v.tipV=spring(v.tip,v.tipV,-v.hv*R.RIDE.PITCH,R.RIDE.TIP.W,R.RIDE.TIP.ZETA,dt)
   m.joint.Transform=CFrame.Angles(0,0,-v.lean)*CFrame.new(0,v.y+v.hy+sink,0)*CFrame.Angles(v.tip,0,0)
   -- The rider: legs straight out round the ball; every jolt (leaving
   -- the ground, landing) kicks the leg hinge up and it flops back.
   local humanoid=m.seat.Occupant
   local character=humanoid and humanoid.Parent
   if character~=v.character then v.character=character;v.joints=character and legJoints(character) or nil;v.flop=0;v.flopV=0 end
   local L=R.LEGS
   v.flopV+=math.max(0,math.abs(jolt)-L.JOLT)*L.KICK
   v.flop,v.flopV=spring(v.flop,v.flopV,0,L.W,L.ZETA,dt)
   if v.flop>L.MAX then v.flop=L.MAX;v.flopV=math.min(v.flopV,0) elseif v.flop<-.35 then v.flop=-.35;v.flopV=math.max(v.flopV,0) end
   local j=v.joints
   if j and j.lh.Parent then
    local f=v.flop
    local out=L.OUT+f*L.FLOP.OUT
    local fwd=L.FWD+f*L.FLOP.FWD
    pose(j.lh,CFrame.Angles(fwd,0,0)*CFrame.Angles(0,0,-out))
    pose(j.rh,CFrame.Angles(fwd,0,0)*CFrame.Angles(0,0,out))
    for _,joint in ipairs({j.lk,j.rk,j.la,j.ra}) do pose(joint,CFrame.identity) end
   end
   -- Trails, dust, grit and the rolling sound, by speed while it is down;
   -- a jolt up off a rock bursts them and thuds.
   local fx=v.fx
   if fx then
    local down=math.abs(vel.Y)<6
    local k=math.clamp(speed/R.TOP_SPEED,0,1)
    fx.track.Enabled=down and speed>1
    for _,t in ipairs(fx.ruts) do t.Enabled=down and speed>4 end
    for _,d in ipairs(fx.dust) do d.Rate=down and R.FX.DUST*k*.5 or 0 end
    for _,g in ipairs(fx.grit) do g.Rate=down and speed>6 and R.FX.GRIT*k*.5 or 0 end
    local want=down and R.SOUND.VOLUME*k^.7*(m.seat.Occupant and 1 or R.SOUND.EMPTY) or fx.volume*.9
    fx.volume+=(want-fx.volume)*math.min(1,dt*10)
    fx.roll.Volume=fx.volume
    fx.roll.PlaybackSpeed=R.SOUND.PITCH[1]+(R.SOUND.PITCH[2]-R.SOUND.PITCH[1])*k
    -- (The rock that throws the rider bursts dust and grit and throws rocks
    -- out, silently: owner, Dec 8, no sound on the bump. `thud` is kept.)
    if thrown and os.clock()-v.hitAt>R.FX.HIT.GAP then
     v.hitAt=os.clock()
     local size=math.clamp(v.hv/R.RIDE.HOP[2],.3,1)
     for _,d in ipairs(fx.dust) do d:Emit(math.floor(R.FX.HIT.DUST*size)) end
     for _,g in ipairs(fx.grit) do g:Emit(math.floor(R.FX.HIT.GRIT*size)) end
     local hit=ray(body.Position,{model,rocks},R.RADIUS+4)
     if hit and speed>.5 then
      local dir=flat/speed
      local side=dir:Cross(Vector3.yAxis)
      rock(hit.Position+dir*ring*.4+side*ring*.5,side,hit)
      rock(hit.Position+dir*ring*.4-side*ring*.5,-side,hit)
     end
    end
   end
   -- Rocks: where the shell cuts the ground on each side, while it is down.
   if speed>2 then
    v.travel+=speed*dt
    if v.travel>=R.TRAIL.EVERY then
     v.travel=0
     local hit=ray(body.Position,{model,rocks},R.RADIUS+3)
     local color=hit and colorAt(hit.Position,hit)
     if color and fx and color~=v.ground then v.ground=color;tint(fx,color) end
     if hit then
      local dir=flat/speed
      local side=dir:Cross(Vector3.yAxis)
      local back=hit.Position-dir*R.TRAIL.BACK
      rock(back+side*ring,side,hit)
      rock(back-side*ring,-side,hit)
     end
    end
   end
  end
 end)
end

return R
