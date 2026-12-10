-- Playthings (owner, Dec 8): "add some fun stuff throughout the map to reward
-- exploring! you can add small swing sets made of marble, or a soccer ball
-- that can be kicked for fun. these should fit the styel of the white broken
-- things. moreover, they should be fun. kickign the sockerball should have a
-- windup, a pause, and then screenshake, particles, etc. the swing set should
-- have a fun animated like qunitic in out curve that is super slow".
--
-- "The white broken things" are the Dec 6 landmarks (the pillars, lancets,
-- the broken arch): one paper-white colour, SmoothPlastic, chunky, a little
-- tilted, chipped and broken, every foot running on under the ground
-- (DigCube.LANDMARK_ROOT) so digging round them never shows a flat base.
-- The playthings are small ruins in that stone:
--   SwingSet  two drum posts (the upper drum knocked a little askew) under a
--             lintel snapped short at one end, its broken piece lying in the
--             grass; two stone seats on dark chains. Empty, the seats sway a
--             few degrees; sit on one (E) and it swings up to MAX over RAMP
--             seconds. Every swing is a quintic in-and-out from one side to
--             the other, HALF seconds each way: it hangs at the top, falls
--             through the bottom, hangs again. Jump to let go: you are flung
--             the way it was going, farther the higher it was going forward.
--   KickBall  a marble ball with dark patches, in front of a broken goal
--             (two posts, half a crossbar, its other half on the ground, a
--             low back wall). E beside it kicks: you turn to it and draw your
--             leg back (WIND), hold at the top (HOLD), strike (STRIKE), a
--             two-frame stop at contact (STOP), then the ball goes, with a
--             shake, a FOV punch, stone chips, a dust ring and a thump. Into
--             the goal: chips and a chime, and the ball comes home.
-- Placed from the world seed (P.sites) out in the biomes, clear of the pads,
-- landmarks, ore spires and the landing; the same spots every visit to a
-- server. Server: P.serve (builds them, seats riders, checks kicks, goals,
-- strays). Client: P.client (every swing's motion, the kick, the effects).
-- Swings move on every client from the server's clock and two attributes,
-- so they agree everywhere with nothing streamed each frame.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local P={}
P.PAPER=Color3.fromRGB(232,227,226) -- the landmarks' one colour (tools/studio_span.lua C.paper)
P.CHIP=Color3.fromRGB(222,216,214)  -- a broken face, a hair darker
P.ASH=Color3.fromRGB(128,121,119)   -- the ball's patches, the chains
P.ROOT=24                           -- studs every foot runs on under the ground (DigCube.LANDMARK_ROOT)
P.COUNT={swing=6,ball=6}
P.APART=170                         -- studs between any two
P.CLEAR=40                          -- studs clear of a pad, a landmark, an ore spire
P.RING={190,1030}                   -- studs from the middle
P.SALT=8122026
-- The swing: HALF seconds a side; MAX with a rider, reached over RAMP seconds
-- (eased out); IDLE when empty, settled to over DECAY seconds; LEN from the
-- lintel to the seat. Letting go (LAUNCH): TANGENT times the seat's own
-- speed, plus FWD and UP_TOP studs/s by how far forward it was (0..1 of
-- MAX), plus UP.
P.SWING={HALF=4.4,MAX=math.rad(58),IDLE=math.rad(4),RAMP=9,DECAY=10,LEN=11.8,POST=13.6,SPAN=15.2,SEAT=3.3,NEAR=320}
P.LAUNCH={TANGENT=1.2,FWD=46,UP=34,UP_TOP=34}
-- The ball: D across; home within HOME studs or it is put back (also after
-- IDLE seconds unkicked more than DRIFT from home); PROMPT the E reach.
-- GRAVITY: it falls this many times as hard as anything else (owner, Dec 8:
-- "the soccer ball should arc upwards with exxegeratted gravity"; a
-- VectorForce on it, so whoever simulates it pulls it down the same).
P.BALL={D=3.2,DENSITY=.32,FRICTION=.45,ELASTIC=.5,HOME=320,IDLE=75,DRIFT=60,PROMPT=8,REACH=26,GRAVITY=2.5}
-- The kick, seconds: WIND (leg back, eased out), HOLD (the pause at the
-- top), STRIKE (eased in), STOP (the stop at contact), FOLLOW (through and
-- back). SPEED (along the ground) and LIFT (up) the ball's flight, studs/s:
-- steep, so with GRAVITY it goes up about 13 studs and comes down hard
-- about 27 on, just short of the goal (DIST 30), and bounces on. SPIN its roll. SHAKE the
-- camera shake (studs, decaying over SHAKE_FOR), FOV_IN the draw in and
-- FOV_OUT the punch (degrees). MAX is the most the server takes.
P.KICK={WIND=.38,HOLD=.14,STRIKE=.07,STOP=.06,FOLLOW=.36,SPEED=58,LIFT=115,SPIN=1,SHAKE=.5,SHAKE_FOR=.5,FOV_IN=-5,FOV_OUT=9,MAX=160,COOLDOWN=.5}
-- The goal: DIST studs from the ball's home, W wide, H high; RESET seconds
-- after a goal the ball is home again.
P.GOAL={DIST=30,W=12,H=6.5,POST=1.3,RESET=3}
-- Drones play with a ball left alone (owner, Dec 9: "the drones kicking the
-- socer ball if you leave it alone is a great idea"). When nobody has kicked
-- it for QUIET seconds and it lies still near home (HOME studs), a drone
-- following its player within REACH of it now and then (every EVERY
-- seconds, at random) darts in and bonks it: DART seconds to reach it, then
-- SPEED along the ground and LIFT up, toward the goal GOAL of the time.
-- It chases it a little (CHASE seconds, at most CHASE_R studs off its own
-- spot) and gives up. Server picks and pushes; every client draws the dart
-- (P.dronePose) from the ball's NudgeAt, NudgeDrone, NudgeFrom, NudgeDir.
P.NUDGE={QUIET=6,HOME=45,REACH=30,EVERY={4,9},DART=.55,SPEED={14,26},LIFT={12,26},GOAL=.55,CHASE=1.1,CHASE_R=9,BACK=.9}
P.SOUND={THUMP='9118598279',EARTH='9113806729',WHOOSH='12222200',CHIME='9125869138'}
local DUST='rbxasset://textures/particles/smoke_main.dds'
-- Your drones on a swing (owner, Dec 8: "your drones should swing with you
-- but delayed, so they like try to catch up, and when you get off, they all
-- get dizzy"). Drawn on every client, for every rider's drones.
-- FOLLOW: while you ride, each drone following you steers for where you
-- were FIRST + STEP x (its formation slot - 1) seconds ago (at most MAX), so
-- they string out along your arc a beat behind and chase you (their own
-- inertia, Feel.inertialApproach, does the overshoot). Client.lua asks
-- P.lead for that point.
-- DIZZY: when you get off, each drone of yours that is following you circles
-- a little (CIRCLE studs, RATE rad/s), tilts (TILT rad), droops (DROOP
-- studs) and spins round, slowing from SPIN rad/s to a stop on a whole turn,
-- for FOR seconds, and gives a wobbly beep (DroneNap SONGS.dizzy). Less of it
-- all if you were hardly swinging (at least LEAST). Client.lua asks
-- P.dronePose.
P.FOLLOW={FIRST=.35,STEP=.22,MAX=1.4,KEEP=2.5}
P.DIZZY={FOR=4,LEAST=.45,CIRCLE=1.1,RATE=5.5,TILT=.5,DROOP=.7,SPIN=9,SING=.9}
-- A passenger (owner, Dec 9: "swing passenger is good if you stay for a
-- while"): ride AFTER seconds with the other seat of your set empty and your
-- first drone flies over (FLY seconds) and sits on it, and that swing works
-- itself up to HIGH of the most a swing goes (RATE: how quickly, both ways),
-- LAG seconds out of time with yours. Drawn on every client from the
-- swing's Rider and Since; the seat's own motion is drawn here.
P.PASSENGER={AFTER=8,FLY=1.3,HIGH=.8,RATE=.3,LAG=.55,OFF=.8,SIT=1.65}
P.passenger={} -- [userId] = {cf (the empty seat now), since (server time it began)}
P.nudges={}    -- [drone id] = {at (server time of the bonk), from, dir, ball}
P.riding={} -- [userId] = the swing they are on (client, kept by P.client)
P.trail={}  -- [userId] = where they have been while riding: {t, p}
P.dizzy={}  -- [userId] = {at, len, k}: they just got off

------------------------------------------------------------------ the curve
-- Quintic in and out, 0..1.
function P.quintic(f)
 if f<.5 then return 16*f^5 end
 return 1-(-2*f+2)^5/2
end
-- One side to the other and back: -1..1, HALF seconds a side.
function P.wave(t,half)
 local u=t/(half or P.SWING.HALF)
 local k=math.floor(u)
 local e=P.quintic(u-k)
 if k%2==0 then return -1+2*e end
 return 1-2*e
end
-- How far a swing goes now: rider (0: none), since (server time it changed),
-- from (how far it went then).
function P.amp(rider,since,from,t)
 local S=P.SWING
 local dt=math.max(0,t-(since or 0))
 from=from or S.IDLE
 if rider and rider~=0 then
  local k=math.clamp(dt/S.RAMP,0,1)
  k=1-(1-k)^3
  return from+(S.MAX-from)*k
 end
 local k=math.clamp(dt/S.DECAY,0,1)
 k=.5-.5*math.cos(k*math.pi)
 return from+(S.IDLE-from)*k
end
-- A swing's angle (radians, + forward) from its attributes at time t.
function P.angle(swing,t)
 local a=P.amp(swing:GetAttribute('Rider'),swing:GetAttribute('Since'),swing:GetAttribute('From'),t)
 return a*P.wave(t+(swing:GetAttribute('Phase') or 0))
end

------------------------------------------------------------------ drones
-- Where a drone following `owner` should steer from: you as you were a beat
-- ago while you ride a swing (later for a later slot), else `pos` (P.FOLLOW).
function P.lead(owner,pos,slot)
 local id=owner and owner.UserId
 if not id or not P.riding[id] then return pos end
 local F=P.FOLLOW
 local now=os.clock()
 local list=P.trail[id]
 if not list then list={};P.trail[id]=list end
 local last=list[#list]
 if not last or now-last.t>=1/60 then table.insert(list,{t=now,p=pos}) end
 while #list>2 and now-list[2].t>F.KEEP do table.remove(list,1) end
 local want=now-math.min(F.MAX,F.FIRST+F.STEP*math.max(0,(tonumber(slot) or 1)-1))
 if list[1].t>=want then return list[1].p end
 for i=#list,2,-1 do
  local a,b=list[i-1],list[i]
  if a.t<=want then return a.p:Lerp(b.p,b.t>a.t and math.clamp((want-a.t)/(b.t-a.t),0,1) or 1) end
 end
 return pos
end
-- A drone's drawn pose, dizzy if its owner just got off a swing (P.DIZZY).
-- d: the client's drone record (kept: its phase, whether it has beeped);
-- nap: DroneNap (its Moods.play sings the dizzy beep).
local DIZZY_STATES={Follow=true,Idle=true,Return=true}
local function smooth(x) x=math.clamp(x,0,1);return x*x*(3-2*x) end
-- A drone's dart at a ball it bonks (P.NUDGE): a little draw back, in, the
-- bonk, a short chase after it, and back to where it should be.
local function nudgePose(source,d,pose)
 local id=tostring(source:GetAttribute('DroneId') or '')
 local n=P.nudges[id]
 if not n then return pose end
 local N=P.NUDGE
 local e=workspace:GetServerTimeNow()-(n.at-N.DART)
 if e<0 then return pose end
 if e>N.DART+N.CHASE+N.BACK then P.nudges[id]=nil;return pose end
 local base=pose.Position
 if (base-n.from).Magnitude>40 then return pose end
 local function clampNear(x)
  local off=x-base
  if off.Magnitude>N.CHASE_R then off=off.Unit*N.CHASE_R end
  return base+off
 end
 local at
 if e<N.DART then
  local u=e/N.DART
  local contact=n.from-n.dir*(P.BALL.D/2+1.3)+Vector3.yAxis*.3
  if u<.3 then at=base-n.dir*.9*math.sin(math.pi*u/.3*.5)
  else local k=(u-.3)/.7;at=(base-n.dir*.9):Lerp(contact,k*k*k) end
 elseif e<N.DART+N.CHASE then
  local ball=n.ball
  local target=ball and ball.Parent and ball.Position-n.dir*2.6+Vector3.yAxis*1.2 or n.from
  at=clampNear(target)
  n.last=at
 else
  at=(n.last or base):Lerp(base,smooth((e-N.DART-N.CHASE)/N.BACK))
 end
 -- nose down into the dart, wobbling after the bonk
 local lean=e<N.DART and -.35*smooth(e/N.DART) or math.sin((e-N.DART)*14)*.25*math.max(0,1-(e-N.DART)/1.2)
 local axis=Vector3.yAxis:Cross(n.dir)
 local rot=axis.Magnitude>.01 and CFrame.fromAxisAngle(axis.Unit,-lean) or CFrame.identity
 return CFrame.new(at)*rot*pose.Rotation
end
-- Your first drone on the empty seat beside you (P.PASSENGER).
local function passengerPose(source,d,pose,state)
 local Q=P.PASSENGER
 local p=state=='Follow' and source:GetAttribute('FormationSlot')==1 and P.passenger[source:GetAttribute('Owner') or 0]
 if p then
  local sit=p.cf*CFrame.new(0,Q.SIT,0)
  local w=smooth((workspace:GetServerTimeNow()-p.since)/Q.FLY)
  d.passLast=sit;d.passOff=nil
  -- (a hop in the air on the way over)
  local hop=Vector3.yAxis*math.sin(math.pi*w)*2.5
  return pose:Lerp(sit,w)+hop
 end
 if d.passLast then
  d.passOff=d.passOff or os.clock()
  local w=1-smooth((os.clock()-d.passOff)/Q.OFF)
  if w<=0 then d.passLast=nil;d.passOff=nil;return pose end
  return pose:Lerp(d.passLast,w)
 end
 return pose
end
function P.dronePose(source,d,pose,state,nap,audio)
 if d then pose=passengerPose(source,d,pose,state) end
 if next(P.nudges) then pose=nudgePose(source,d,pose) end
 local z=P.dizzy[source:GetAttribute('Owner') or 0]
 if not z or not DIZZY_STATES[state] then return pose end
 local e=os.clock()-z.at
 if e<0 or e>=z.len then return pose end
 local D=P.DIZZY
 if d and not d.dizzyPh then
  local key=tostring(source:GetAttribute('DroneId') or source.Name)
  local h=0;for i=1,#key do h=(h*31+string.byte(key,i))%1000003 end
  d.dizzyPh=(h%997)/997
 end
 local ph=(d and d.dizzyPh or .5)
 local u=e/z.len
 local k=z.k*(1-u*u)*math.min(1,e/.2)
 local a=ph*6.283+D.RATE*e
 local off=Vector3.new(math.cos(a)*D.CIRCLE,.35*math.sin(2*a)-D.DROOP,math.sin(a)*D.CIRCLE)*k
 -- (a whole number of turns, so it stops facing the way it was)
 local turns=math.max(1,math.floor(D.SPIN*z.k*z.len/2/6.283+.5))
 local spin=turns*6.283*(1-(1-u)^2)*(ph<.5 and 1 or -1)
 local tilt=CFrame.Angles(math.sin(3.1*e+ph*9)*D.TILT*k,0,math.cos(2.6*e+ph*5)*D.TILT*k)
 if nap and nap.Moods and nap.Moods.play and d and d.dizzySung~=z.at and e>=ph*D.SING then
  d.dizzySung=z.at
  pcall(nap.Moods.play,audio,'dizzy',pose.Position,source,d)
 end
 return (pose+off)*CFrame.Angles(0,spin,0)*tilt
end

------------------------------------------------------------------ places
-- Where they stand this server: {kind, x, z, yaw} (a ball's goal is DIST on
-- along its yaw). avoid(x, z): anything else to keep off (the ore spires).
function P.sites(D,avoid)
 local out={}
 if not D.BIOME_SEEDS then return out end
 local R=D.rng(math.floor(math.abs(D.biomeSeed or 1))%2147000*19+P.SALT)
 local kinds={}
 for _=1,P.COUNT.swing do table.insert(kinds,'swing') end
 for _=1,P.COUNT.ball do table.insert(kinds,'ball') end
 for i=#kinds,2,-1 do local j=math.floor(R(1,i+.999));kinds[i],kinds[j]=kinds[j],kinds[i] end
 local function clear(x,z)
  if x*x+z*z>(D.MAP_R-80)^2 then return false end
  if D.farAt(x,z) or D.inLandmark(x,z,P.CLEAR) or D.inExtract(x,z,P.CLEAR) then return false end
  if D.SELL and (x-D.SELL.x)^2+(z-D.SELL.z)^2<60^2 then return false end
  if avoid and avoid(x,z) then return false end
  return true
 end
 for _,kind in ipairs(kinds) do
  for _=1,120 do
   local a=R(0,math.pi*2)
   local r=math.sqrt(R(P.RING[1]^2,P.RING[2]^2))
   local x,z=math.cos(a)*r,math.sin(a)*r
   local yaw=R(0,math.pi*2)
   local ok=clear(x,z)
   if ok and kind=='ball' then
    ok=clear(x+math.cos(yaw)*P.GOAL.DIST,z+math.sin(yaw)*P.GOAL.DIST)
   end
   if ok then for _,s in ipairs(out) do if (s.x-x)^2+(s.z-z)^2<P.APART^2 then ok=false;break end end end
   if ok then table.insert(out,{kind=kind,x=x,z=z,yaw=yaw});break end
  end
 end
 return out
end

------------------------------------------------------------------ building
local function block(parent,name,size,cf,color,class)
 local p=Instance.new(class or 'Part');p.Name=name;p.Size=size;p.CFrame=cf
 p.Color=color or P.PAPER;p.Material=Enum.Material.SmoothPlastic;p.Anchored=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CanTouch=false
 p.Parent=parent
 return p
end
local function quiet(p) p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;return p end
-- A post standing from under the ground (ROOT) to `h` over it at local
-- (x, z) of `cf`, `w` across, in two drums: the upper one knocked a little
-- askew (turned `twist`, off by `off`) at `joint` up.
local function post(m,name,cf,x,z,w,h,joint,twist,off)
 local low=-P.ROOT
 block(m,name..'Low',Vector3.new(w,joint-low,w),cf*CFrame.new(x,(low+joint)/2,z))
 block(m,name..'High',Vector3.new(w,h-joint,w),cf*CFrame.new(x+off,(joint+h)/2,z)*CFrame.Angles(0,twist,0))
end
-- Small broken bits half in the ground round a point.
local function rubble(m,cf,R,n,spread)
 for i=1,n do
  local s=R:NextNumber(.6,1.5)
  local a=R:NextNumber(0,math.pi*2)
  local d=R:NextNumber(spread*.4,spread)
  local p=block(m,'Chip'..i,Vector3.new(s,s*R:NextNumber(.5,.9),s*R:NextNumber(.7,1.2)),
   cf*CFrame.new(math.cos(a)*d,s*.12,math.sin(a)*d)*CFrame.Angles(R:NextNumber(-.5,.5),R:NextNumber(0,6.28),R:NextNumber(-.5,.5)),
   i%2==0 and P.CHIP or P.PAPER)
  p.CanCollide=false
 end
end

-- A swing set at ground point `at`, turned `yaw`. Its lintel runs along its
-- local X; the seats face its local -Z (forward).
function P.buildSwing(parent,at,yaw,R,name)
 local S=P.SWING
 local m=Instance.new('Model');m.Name=name or 'SwingSet'
 m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local lean=R:NextNumber(-.035,.035)
 local cf=CFrame.new(at)*CFrame.Angles(0,yaw,0)*CFrame.Angles(0,0,lean)
 local half=S.SPAN/2
 post(m,'PostL',cf,-half,0,2.2,S.POST,6.4,R:NextNumber(-.08,.08),R:NextNumber(-.15,.15))
 post(m,'PostR',cf,half,0,2.2,S.POST,7.1,R:NextNumber(-.08,.08),R:NextNumber(-.15,.15))
 for _,x in ipairs({-half,half}) do block(m,'Cap',Vector3.new(2.9,.5,2.9),cf*CFrame.new(x,S.POST+.25,0)) end
 -- The lintel, overhanging on the left, snapped short on the right: a
 -- stepped end (the lower half reaching a little further), its broken piece
 -- lying in the grass under it.
 local top=S.POST+.5
 block(m,'Lintel',Vector3.new(S.SPAN+2.6,2.2,2.5),cf*CFrame.new(-.4,top+1.1,0))
 block(m,'LintelStep',Vector3.new(1.4,1.1,2.5),cf*CFrame.new(half+1.6,top+.55,0),P.CHIP)
 local piece=block(m,'Broken',Vector3.new(2.6,2,2.4),cf*CFrame.new(half+4.4,.55,2.2)*CFrame.Angles(.2,.6,-.35))
 piece.CanCollide=true
 rubble(m,cf*CFrame.new(-half,0,0),R,3,3.2)
 rubble(m,cf*CFrame.new(half,0,0),R,3,3.2)
 -- The two swings: a stone seat on two dark chains, each its own model
 -- (Swing1, Swing2) carrying where it hangs from (Pivot, Axis) and its
 -- state (Rider, Since, From, Phase).
 local pivotY=top
 local flat=Vector3.new(cf.RightVector.X,0,cf.RightVector.Z).Unit
 local fwd=Vector3.yAxis:Cross(flat) -- (-Z of the set, level)
 for i,x in ipairs({-S.SEAT,S.SEAT}) do
  local sm=Instance.new('Model');sm.Name='Swing'..i
  local pivot=cf:PointToWorldSpace(Vector3.new(x,pivotY,0))
  local hang=CFrame.fromMatrix(pivot,flat,Vector3.yAxis,-fwd)
  local seatAt=hang*CFrame.new(0,-S.LEN,0)
  local seat=block(sm,'Seat',Vector3.new(3.4,.5,1.6),seatAt,P.PAPER,'Seat')
  seat.CanCollide=false;seat.CanTouch=false;seat.CanQuery=true
  for side,dx in ipairs({-1.45,1.45}) do
   local chain=block(sm,side==1 and 'ChainL' or 'ChainR',Vector3.new(.2,S.LEN-.2,.2),hang*CFrame.new(dx,-(S.LEN-.2)/2,0),P.ASH)
   quiet(chain)
  end
  local prompt=Instance.new('ProximityPrompt');prompt.Name='Swing';prompt.ActionText='Swing';prompt.ObjectText=''
  prompt.HoldDuration=0;prompt.MaxActivationDistance=8;prompt.RequiresLineOfSight=false;prompt.KeyboardKeyCode=Enum.KeyCode.E
  prompt.Parent=seat
  sm:SetAttribute('Pivot',pivot);sm:SetAttribute('Axis',flat)
  sm:SetAttribute('Rider',0);sm:SetAttribute('Since',0);sm:SetAttribute('From',S.IDLE)
  sm:SetAttribute('Phase',R:NextNumber(0,S.HALF*2))
  sm.Parent=m
 end
 m:SetAttribute('Plaything','Swing')
 m.Parent=parent
 return m
end

-- The ball's patches: twelve dark discs where an icosahedron's corners are.
local PHI=(1+math.sqrt(5))/2
local CORNERS={}
for _,v in ipairs({{0,1,PHI},{0,-1,PHI},{0,1,-PHI},{0,-1,-PHI},{1,PHI,0},{-1,PHI,0},{1,-PHI,0},{-1,-PHI,0},{PHI,0,1},{-PHI,0,1},{PHI,0,-1},{-PHI,0,-1}}) do
 table.insert(CORNERS,Vector3.new(v[1],v[2],v[3]).Unit)
end
function P.buildBall(parent,at,yaw,R,name)
 local B,G=P.BALL,P.GOAL
 local m=Instance.new('Model');m.Name=name or 'KickBall'
 m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local home=at+Vector3.new(0,B.D/2+.05,0)
 local ball=block(m,'Ball',Vector3.one*B.D,CFrame.new(home),P.PAPER)
 ball.Shape=Enum.PartType.Ball;ball.Anchored=false;ball.CanCollide=true;ball.CanTouch=false;ball.CanQuery=true
 ball.CustomPhysicalProperties=PhysicalProperties.new(B.DENSITY,B.FRICTION,B.ELASTIC,1,1)
 for i,n in ipairs(CORNERS) do
  local c=ball.Position+n*(B.D/2-.05)
  local patch=block(m,'Patch'..i,Vector3.new(.14,1.05,1.05),CFrame.lookAt(c,c+n)*CFrame.Angles(0,math.pi/2,0),P.ASH)
  patch.Shape=Enum.PartType.Cylinder;patch.Anchored=false;patch.Massless=true;quiet(patch)
  local w=Instance.new('WeldConstraint');w.Part0=ball;w.Part1=patch;w.Parent=patch
 end
 -- (the extra pull down: P.BALL.GRAVITY)
 local weight=Instance.new('Attachment');weight.Name='Weight';weight.Parent=ball
 local pull=Instance.new('VectorForce');pull.Name='Heavy';pull.Attachment0=weight;pull.RelativeTo=Enum.ActuatorRelativeTo.World
 pull.ApplyAtCenterOfMass=true
 pull.Force=Vector3.new(0,-ball:GetMass()*workspace.Gravity*(B.GRAVITY-1),0);pull.Parent=ball
 local prompt=Instance.new('ProximityPrompt');prompt.Name='Kick';prompt.ActionText='Kick';prompt.ObjectText=''
 prompt.HoldDuration=0;prompt.MaxActivationDistance=B.PROMPT;prompt.RequiresLineOfSight=false;prompt.KeyboardKeyCode=Enum.KeyCode.E
 prompt.Parent=ball
 m.PrimaryPart=ball
 m:SetAttribute('Home',home)
 -- The goal, DIST on, facing the ball: two posts, half a crossbar snapped
 -- off (the other half lying in front), a low broken wall behind.
 local dir=Vector3.new(math.cos(yaw),0,math.sin(yaw))
 local gp=at+dir*G.DIST
 local gcf=CFrame.lookAt(gp,gp-dir) -- -Z (its look) out of the mouth, toward the ball
 local goal=Instance.new('Model');goal.Name='Goal'
 local hw=G.W/2
 post(goal,'PostL',gcf,-hw,0,G.POST,G.H,2.8,R:NextNumber(-.06,.06),R:NextNumber(-.08,.08))
 post(goal,'PostR',gcf,hw,0,G.POST,G.H,3.6,R:NextNumber(-.06,.06),R:NextNumber(-.08,.08))
 local barLen=G.W*.62
 block(goal,'Crossbar',Vector3.new(barLen,G.POST,G.POST),gcf*CFrame.new(-hw-G.POST/2+barLen/2,G.H+G.POST/2,0))
 block(goal,'CrossbarStep',Vector3.new(1,G.POST*.55,G.POST),gcf*CFrame.new(-hw-G.POST/2+barLen+.5,G.H+G.POST*.28,0),P.CHIP)
 local fallen=block(goal,'Fallen',Vector3.new(G.W*.36,G.POST,G.POST),gcf*CFrame.new(hw+2.8,.35,-.6)*CFrame.Angles(.15,1.2,.12))
 fallen.CanCollide=true
 block(goal,'BackWall',Vector3.new(G.W+1,2.2+P.ROOT,1.2),gcf*CFrame.new(0,(2.2-P.ROOT)/2,4.6))
 block(goal,'BackWallTop',Vector3.new(G.W*.5,.9,1.2),gcf*CFrame.new(-hw*.4,2.65,4.6)*CFrame.Angles(0,0,.04),P.CHIP)
 rubble(goal,gcf*CFrame.new(hw,0,1),R,2,2.6)
 goal:SetAttribute('Mouth',gcf)
 goal.Parent=m
 m:SetAttribute('Plaything','Ball')
 m.Parent=parent
 return m
end

------------------------------------------------------------------ server
-- ctx: {parent (the map), D (DigCube), avoid(x, z)}.
function P.serve(ctx)
 local D=ctx.D
 local folder=ctx.parent:FindFirstChild('Playthings')
 if folder then folder:Destroy() end
 folder=Instance.new('Folder');folder.Name='Playthings'
 local remote=Instance.new('RemoteEvent');remote.Name='Kick';remote.Parent=folder
 local R=Random.new(math.floor(math.abs(D.biomeSeed or 1))%2147000+P.SALT)
 local swings,balls,homes={},{},{}
 for i,s in ipairs(P.sites(D,ctx.avoid)) do
  local at=Vector3.new(s.x,D.GROUND,s.z)
  if s.kind=='swing' then table.insert(swings,P.buildSwing(folder,at,s.yaw,R,'SwingSet'..i))
  else table.insert(balls,P.buildBall(folder,at,s.yaw,R,'KickBall'..i));table.insert(homes,{s.x,s.z}) end
 end
 folder.Parent=ctx.parent
 local function now() return workspace:GetServerTimeNow() end
 local function root(player)
  local ch=player.Character
  return ch and ch:FindFirstChild('HumanoidRootPart')
 end
 -- Swings: E sits you; the swing's state changes as riders come and go.
 for _,set in ipairs(swings) do
  for _,sm in ipairs(set:GetChildren()) do
   local seat=sm:IsA('Model') and sm:FindFirstChild('Seat')
   if seat then
    local prompt=seat:FindFirstChild('Swing')
    prompt.Triggered:Connect(function(player)
     if seat.Occupant then return end
     local humanoid=player.Character and player.Character:FindFirstChildOfClass('Humanoid')
     if humanoid and humanoid.Health>0 and not humanoid.SeatPart then seat:Sit(humanoid) end
    end)
    seat:GetPropertyChangedSignal('Occupant'):Connect(function()
     local humanoid=seat.Occupant
     local rider=humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
     local t=now()
     local from=P.amp(sm:GetAttribute('Rider'),sm:GetAttribute('Since'),sm:GetAttribute('From'),t)
     sm:SetAttribute('From',from);sm:SetAttribute('Since',t);sm:SetAttribute('Rider',rider and rider.UserId or 0)
     prompt.Enabled=humanoid==nil
    end)
   end
  end
 end
 -- Balls: E (the prompt) hands you the ball's physics for the windup; the
 -- kick itself comes from your client (remote) and is checked here.
 local kicks={} -- [ball] = {by, at (windup), last (kick)}
 local function homeOf(m) local h=m:GetAttribute('Home');return typeof(h)=='Vector3' and h or nil end
 local function sendHome(m,ball)
  local h=homeOf(m);if not h then return end
  ball.AssemblyLinearVelocity=Vector3.zero;ball.AssemblyAngularVelocity=Vector3.zero
  ball.CFrame=CFrame.new(h) -- (the ball and its patches; the goal stays)
  pcall(function() ball:SetNetworkOwnershipAuto() end)
  m:SetAttribute('HomeAt',now())
 end
 for _,m in ipairs(balls) do
  local ball=m:FindFirstChild('Ball')
  local prompt=ball and ball:FindFirstChild('Kick')
  if prompt then
   kicks[ball]={at=-1e9,last=-1e9,model=m}
   prompt.Triggered:Connect(function(player)
    local hr=root(player)
    if not hr or (hr.Position-ball.Position).Magnitude>P.BALL.REACH then return end
    local k=kicks[ball]
    k.by=player;k.at=now()
    pcall(function() ball:SetNetworkOwner(player) end)
   end)
  end
 end
 remote.OnServerEvent:Connect(function(player,ball,vel)
  local k=typeof(ball)=='Instance' and kicks[ball]
  if not k or typeof(vel)~='Vector3' or vel~=vel or vel.Magnitude>P.KICK.MAX then return end
  local t=now()
  if k.by~=player or t-k.at>3 or t-k.last<P.KICK.COOLDOWN then return end
  local hr=root(player)
  if not hr or (hr.Position-ball.Position).Magnitude>P.BALL.REACH then return end
  k.last=t;k.by=nil;k.lastKick=t;k.who=player.UserId
  -- (Set here too: if the ball had not yet become theirs, this is the kick;
  -- if it had, their own copy already flies the same way.)
  ball.AssemblyLinearVelocity=vel
  k.model:SetAttribute('KickBy',player.UserId);k.model:SetAttribute('KickAt',t)
  task.delay(4,function() if kicks[ball] and t==kicks[ball].last and ball.Parent then pcall(function() ball:SetNetworkOwnershipAuto() end) end end)
 end)
 -- Goals, strays, falls.
 local acc=0
 RunService.Heartbeat:Connect(function(dt)
  acc+=dt
  if acc<.1 then return end
  acc=0
  local t=now()
  for ball,k in pairs(kicks) do
   local m=k.model
   if not ball.Parent then continue end
   local home=homeOf(m)
   local pos=ball.Position
   if home and (pos.Y<D.GROUND-40 or (pos-home).Magnitude>P.BALL.HOME
    or (t-k.last>P.BALL.IDLE and (pos-home).Magnitude>P.BALL.DRIFT)) and not k.going then
    sendHome(m,ball);k.last=t
   end
   local goal=m:FindFirstChild('Goal')
   local mouth=goal and goal:GetAttribute('Mouth')
   -- left alone: a drone close by now and then bonks it (P.NUDGE)
   local N=P.NUDGE
   if ctx.drones and home and not k.going and not (k.by and t-k.at<3) and t>=(k.nextNudge or 0) then
    k.nextNudge=t+N.EVERY[1]+math.random()*(N.EVERY[2]-N.EVERY[1])
    if t-(k.lastKick or -1e9)>N.QUIET and (pos-home).Magnitude<N.HOME and ball.AssemblyLinearVelocity.Magnitude<2 then
     local near={}
     local ok,list=pcall(ctx.drones)
     for _,d in pairs(ok and list or {}) do
      if d.hp and d.hp>0 and d.state=='Follow' and d.pos and Vector3.new(d.pos.X-pos.X,0,d.pos.Z-pos.Z).Magnitude<N.REACH then table.insert(near,d) end
     end
     if #near>0 then
      local d=near[math.random(#near)]
      local away=Vector3.new(pos.X-d.pos.X,0,pos.Z-d.pos.Z)
      away=away.Magnitude>.1 and away.Unit or Vector3.xAxis
      if typeof(mouth)=='CFrame' and math.random()<N.GOAL then
       local to=Vector3.new(mouth.Position.X-pos.X,0,mouth.Position.Z-pos.Z)
       if to.Magnitude>.1 then away=(to.Unit*.8+away*.2).Unit end
      end
      local a=(math.random()-.5)*.6
      local dir=Vector3.new(away.X*math.cos(a)-away.Z*math.sin(a),0,away.X*math.sin(a)+away.Z*math.cos(a))
      local hitAt=t+N.DART
      m:SetAttribute('NudgeDrone',tostring(d.id));m:SetAttribute('NudgeFrom',pos);m:SetAttribute('NudgeDir',dir);m:SetAttribute('NudgeAt',hitAt)
      task.delay(N.DART,function()
       if not ball.Parent or (k.by and now()-k.at<3) then return end
       pcall(function() ball:SetNetworkOwner(nil) end)
       ball.AssemblyLinearVelocity=dir*(N.SPEED[1]+math.random()*(N.SPEED[2]-N.SPEED[1]))+Vector3.yAxis*(N.LIFT[1]+math.random()*(N.LIFT[2]-N.LIFT[1]))
       ball.AssemblyAngularVelocity=Vector3.yAxis:Cross(dir)*8
       k.last=now();k.who=d.owner
       task.delay(3,function() if ball.Parent and not (k.by and now()-k.at<3) then pcall(function() ball:SetNetworkOwnershipAuto() end) end end)
      end)
     end
    end
   end
   if typeof(mouth)=='CFrame' then
    local l=mouth:PointToObjectSpace(pos)
    local inside=l.Z>.8 and math.abs(l.X)<P.GOAL.W/2-.4 and l.Y<P.GOAL.H and l.Y>-2
    if inside and not k.inside and not k.going and t-k.last<12 then
     k.going=true
     goal:SetAttribute('GoalAt',t);goal:SetAttribute('GoalBy',k.who or m:GetAttribute('KickBy') or 0)
     task.delay(P.GOAL.RESET,function()
      k.going=nil
      if ball.Parent then sendHome(m,ball);k.last=now() end
     end)
    end
    k.inside=inside
   end
  end
 end)
 -- homes: where each ball rests ({x, z}); the server keeps the ground
 -- under them undug, so a ball sent home never drops into a pit.
 return {folder=folder,swings=swings,balls=balls,homes=homes}
end

------------------------------------------------------------------ ragdoll
-- (Owner, Dec 9: "add ragdoll in random scenarios".) Now and then a landing
-- throws you into a real ragdoll for a moment: you go limp, tumble and
-- flop, then get up. Your own client asks (P.flopper: a hard landing by
-- chance, or most landings after a swing flings you); the server swaps the
-- body's joints for loose ball joints (P.ragdoll) so everyone sees the
-- limbs flop; your client, which moves your body, lets it fall.
-- FOR seconds limp. CHANCE by reason. FALL: how fast (studs/s down) a
-- landing must be to count as hard. GAP: seconds before it can happen again.
P.FLOP={FOR=1.7,FALL=78,GAP=6,CHANCE={swing=.6,fall=.35},CONE=70,TWIST=40,SPIN=9}
-- Server: limp for `len` seconds. Marks the character's FlopUntil (server time).
function P.ragdoll(character,len)
 if not character or character:GetAttribute('FlopUntil') then return false end
 local root=character:FindFirstChild('HumanoidRootPart')
 local hum=character:FindFirstChildOfClass('Humanoid')
 if not root or not hum or hum.Health<=0 then return false end
 local made,off={},{}
 local function joint(a0,a1)
  local b=Instance.new('BallSocketConstraint');b.Name='Flop';b.Attachment0=a0;b.Attachment1=a1
  b.LimitsEnabled=true;b.UpperAngle=P.FLOP.CONE;b.TwistLimitsEnabled=true
  b.TwistLowerAngle=-P.FLOP.TWIST;b.TwistUpperAngle=P.FLOP.TWIST;b.Parent=a1.Parent
  table.insert(made,b)
 end
 for _,x in ipairs(character:GetDescendants()) do
  if x:IsA('Motor6D') and x.Enabled and x.Part0 and x.Part1 and x.Part0~=root and x.Part1~=root then
   local a0=Instance.new('Attachment');a0.Name='FlopA';a0.CFrame=x.C0;a0.Parent=x.Part0
   local a1=Instance.new('Attachment');a1.Name='FlopB';a1.CFrame=x.C1;a1.Parent=x.Part1
   table.insert(made,a0);table.insert(made,a1)
   joint(a0,a1);x.Enabled=false;table.insert(off,x)
  elseif x:IsA('AnimationConstraint') and x.Enabled and x.Attachment0 and x.Attachment1
   and x.Attachment0.Parent~=root and x.Attachment1.Parent~=root then
   joint(x.Attachment0,x.Attachment1);x.Enabled=false;table.insert(off,x)
  end
 end
 character:SetAttribute('FlopUntil',workspace:GetServerTimeNow()+len)
 task.delay(len,function()
  for _,x in ipairs(off) do if x.Parent then x.Enabled=true end end
  for _,x in ipairs(made) do x:Destroy() end
  if character.Parent then character:SetAttribute('FlopUntil',nil) end
 end)
 return true
end
-- Client: watch your own landings and ask for a flop (send(reason)); go
-- limp while the server has you ragdolled. P.flungAt: when a swing last
-- flung you (P.client's letGo).
P.flungAt=-math.huge
function P.flopper(player,send)
 local function watch(character)
  local hum=character:WaitForChild('Humanoid',10)
  local root=character:WaitForChild('HumanoidRootPart',10)
  if not (hum and root) or character~=player.Character then return end
  local lastAt=-math.huge
  local fallV=0
  hum.StateChanged:Connect(function(_,new)
   if new==Enum.HumanoidStateType.Landed then
    local now=os.clock()
    if now-lastAt<P.FLOP.GAP or character:GetAttribute('FlopUntil') then return end
    local reason=(now-P.flungAt<5 and 'swing') or (fallV<-P.FLOP.FALL and 'fall') or nil
    if reason and math.random()<P.FLOP.CHANCE[reason] then
     lastAt=now;P.flungAt=-math.huge
     send(reason)
    end
   end
  end)
  local beat
  beat=RunService.Heartbeat:Connect(function()
   if not character.Parent then beat:Disconnect();return end
   if root.Parent and hum:GetState()==Enum.HumanoidStateType.Freefall then fallV=root.AssemblyLinearVelocity.Y
   elseif hum:GetState()~=Enum.HumanoidStateType.Landed then fallV=0 end
  end)
  -- limp while FlopUntil is set: physics, every part solid so it lands on
  -- the ground, a tumble to start; then up again
  local cans={}
  character:GetAttributeChangedSignal('FlopUntil'):Connect(function()
   if not character.Parent or hum.Health<=0 then return end
   if character:GetAttribute('FlopUntil') then
    for _,x in ipairs(character:GetDescendants()) do
     if x:IsA('BasePart') and x~=root then cans[x]=x.CanCollide;x.CanCollide=true end
    end
    hum:ChangeState(Enum.HumanoidStateType.Physics)
    local sp=P.FLOP.SPIN
    root.AssemblyAngularVelocity+=Vector3.new((math.random()-.5)*sp,(math.random()-.5)*sp*.5,(math.random()-.5)*sp)
   else
    for x,c in pairs(cans) do if x.Parent then x.CanCollide=c end end
    table.clear(cans)
    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
   end
  end)
 end
 player.CharacterAdded:Connect(watch)
 if player.Character then task.spawn(watch,player.Character) end
end

------------------------------------------------------------------ client
-- A joint's rotation `rot` (in its parent part's frame) as its Transform,
-- over the animation's (Motor6D or AnimationConstraint; RollerMount.pose).
local function pose(joint,rot)
 local frame=joint:IsA('Motor6D') and joint.C0.Rotation or (joint.Attachment0 and joint.Attachment0.CFrame.Rotation) or CFrame.identity
 joint.Transform=frame:Inverse()*rot*frame
end
local function joints(character)
 local function find(parentName,name)
  local p=character:FindFirstChild(parentName)
  local j=p and p:FindFirstChild(name)
  return j and (j:IsA('Motor6D') or j:IsA('AnimationConstraint')) and j or nil
 end
 local j={hip=find('RightUpperLeg','RightHip'),knee=find('RightLowerLeg','RightKnee'),plant=find('LeftUpperLeg','LeftHip'),
  waist=find('UpperTorso','Waist'),armL=find('LeftUpperArm','LeftShoulder'),armR=find('RightUpperArm','RightShoulder')}
 if not j.hip then
  j.hip=find('Torso','Right Hip');j.plant=find('Torso','Left Hip')
  j.armL=find('Torso','Left Shoulder');j.armR=find('Torso','Right Shoulder')
 end
 return j.hip and j or nil
end
local function easeOut(x) return 1-(1-x)^3 end
local function easeIn(x) return x*x*x end

function P.client(player,opts)
 opts=opts or {}
 local function soundGroup()
  local scape=game:GetService('SoundService'):FindFirstChild('DroneBlowerSoundscape')
  return scape and scape:FindFirstChild('Actions')
 end
 local fx=Instance.new('Folder');fx.Name='PlaythingFX';fx.Parent=opts.parent or workspace
 local function sound(id,at,volume,pitch)
  local holder=Instance.new('Attachment');holder.WorldPosition=at;holder.Parent=workspace.Terrain
  local sd=Instance.new('Sound');sd.SoundId='rbxassetid://'..id;sd.Volume=volume;sd.PlaybackSpeed=pitch
  sd.RollOffMinDistance=10;sd.RollOffMaxDistance=140;sd.SoundGroup=soundGroup();sd.Parent=holder;sd:Play()
  game:GetService('Debris'):AddItem(holder,3)
 end
 -- Stone chips thrown from a point (stepped here, no physics).
 local chips={}
 local function throwChips(at,n,speed,up,dir)
  for _=1,n do
   local s=math.random()*.35+.18
   local p=Instance.new('Part');p.Name='Chip';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
   p.Material=Enum.Material.SmoothPlastic;p.Color=math.random()<.5 and P.PAPER or P.CHIP;p.Size=Vector3.new(s,s*.7,s*.9)
   p.CFrame=CFrame.new(at)*CFrame.Angles(math.random()*6.28,math.random()*6.28,math.random()*6.28);p.Parent=fx
   local a=math.random()*math.pi*2
   local out=Vector3.new(math.cos(a),0,math.sin(a))
   if dir then out=(out*.55+dir*.8).Unit end
   table.insert(chips,{p=p,v=out*speed*(.5+math.random()*.7)+Vector3.yAxis*up*(.6+math.random()*.7),
    w=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*14,life=.7+math.random()*.5,age=0,size=p.Size})
  end
 end
 local function dustRing(at,n,speed)
  local a=Instance.new('Attachment');a.WorldPosition=at;a.Parent=workspace.Terrain
  local e=Instance.new('ParticleEmitter');e.Texture=DUST;e.Rate=0
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,3.6)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(.6,.75),NumberSequenceKeypoint.new(1,1)})
  e.Lifetime=NumberRange.new(.6,1.1);e.Speed=NumberRange.new(speed*.6,speed);e.Drag=4;e.Acceleration=Vector3.new(0,1.5,0)
  e.SpreadAngle=Vector2.new(88,88);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-60,60)
  e.Color=ColorSequence.new(Color3.fromRGB(236,230,222));e.LightInfluence=1;e.Parent=a
  e:Emit(n)
  game:GetService('Debris'):AddItem(a,2)
 end
 -- The punch of light at contact: a stone-white ball that swells and goes.
 local pops={}
 local function pop(at,size)
  local p=Instance.new('Part');p.Shape=Enum.PartType.Ball;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Material=Enum.Material.Neon;p.Color=P.PAPER;p.Size=Vector3.one*size*.4;p.Position=at;p.Transparency=.3;p.Parent=fx
  table.insert(pops,{p=p,age=0,size=size})
 end
 -- The camera: a shake that decays, a held frame (the stop), a FOV target.
 local shake={amp=0,at=0,dur=1}
 local applied=nil
 local held=nil
 local fov={base=nil,want=0,now=0}
 RunService:BindToRenderStep('PlaythingsCameraUndo',Enum.RenderPriority.Camera.Value-1,function()
  local camera=workspace.CurrentCamera
  if applied and camera then camera.CFrame=camera.CFrame*applied:Inverse() end
  applied=nil
 end)
 RunService:BindToRenderStep('PlaythingsCamera',Enum.RenderPriority.Camera.Value+1,function(dt)
  local camera=workspace.CurrentCamera
  if not camera then return end
  if held then camera.CFrame=held end
  local t=os.clock()-shake.at
  if shake.amp>0 and t<shake.dur then
   local k=(1-t/shake.dur)^2*shake.amp
   local n=os.clock()*38
   local off=CFrame.new(math.noise(n,.3)*k,math.noise(.7,n)*k,0)*CFrame.Angles(0,0,math.noise(n,2.1)*k*.03)
   camera.CFrame=camera.CFrame*off
   applied=off
  end
  if fov.base then
   fov.now+=(fov.want-fov.now)*math.min(1,dt*(fov.want~=0 and 18 or 7))
   camera.FieldOfView=fov.base+fov.now
   if fov.want==0 and math.abs(fov.now)<.05 then camera.FieldOfView=fov.base;fov.base=nil;fov.now=0 end
  end
 end)
 local function shakeNow(amp,dur) shake.amp=amp;shake.at=os.clock();shake.dur=dur end
 local function fovTo(d)
  local camera=workspace.CurrentCamera
  if not camera then return end
  if not fov.base then fov.base=camera.FieldOfView;fov.now=0 end
  fov.want=d
 end

 local folder
 local function getFolder()
  if folder and folder.Parent then return folder end
  local root=workspace:FindFirstChild('MiningAway');local map=root and root:FindFirstChild('Map')
  folder=map and map:FindFirstChild('Playthings')
  return folder
 end

 ------------------------------------------------ swings
 local swingViews=setmetatable({},{__mode='k'})
 local lastRider=setmetatable({},{__mode='k'})
 local passState={} -- [swing] = {amp, phase}: drawn with a drone on it
 local lastClock=nil
 local function viewOf(sm)
  local v=swingViews[sm]
  if v then return v end
  local pivot,axis=sm:GetAttribute('Pivot'),sm:GetAttribute('Axis')
  if typeof(pivot)~='Vector3' or typeof(axis)~='Vector3' then return nil end
  local hang=CFrame.fromMatrix(pivot,axis.Unit,Vector3.yAxis)
  v={hang=hang,parts={}}
  for _,p in ipairs(sm:GetChildren()) do
   if p:IsA('BasePart') then table.insert(v.parts,{p=p,rest=hang:ToObjectSpace(p.CFrame)}) end
  end
  swingViews[sm]=v
  return v
 end
 RunService:BindToRenderStep('PlaythingsSwing',Enum.RenderPriority.Camera.Value-2,function()
  local f=getFolder()
  local camera=workspace.CurrentCamera
  if not (f and camera) then return end
  local t=workspace:GetServerTimeNow()
  local eye=camera.CFrame.Position
  local clock=os.clock()
  local dt=math.clamp(clock-(lastClock or clock),0,.1);lastClock=clock
  table.clear(P.riding)
  table.clear(P.passenger)
  for id,z in pairs(P.dizzy) do if clock-z.at>z.len then P.dizzy[id]=nil end end
  local Q=P.PASSENGER
  for _,set in ipairs(f:GetChildren()) do
   if set:GetAttribute('Plaything')~='Swing' then continue end
   -- whose drone sits on which empty seat (P.PASSENGER)
   local pass={}
   local list={}
   for _,sm in ipairs(set:GetChildren()) do if sm:IsA('Model') then table.insert(list,sm) end end
   if #list==2 then
    for i=1,2 do
     local a,b=list[i],list[3-i]
     local rider=a:GetAttribute('Rider') or 0
     local since=(a:GetAttribute('Since') or 0)+Q.AFTER
     if rider~=0 and (b:GetAttribute('Rider') or 0)==0 and t>=since then pass[b]={rider=rider,since=since,partner=a} end
    end
   end
   for _,sm in ipairs(list) do
    -- who is on it; whoever just got off is dizzy (their drones are)
    local rider=sm:GetAttribute('Rider') or 0
    if rider~=0 then P.riding[rider]=sm end
    local was=lastRider[sm]
    if was and was~=0 and was~=rider then
     local S=P.SWING
     local high=math.clamp(((sm:GetAttribute('From') or S.IDLE)-S.IDLE)/(S.MAX-S.IDLE),0,1)
     local k=P.DIZZY.LEAST+(1-P.DIZZY.LEAST)*high
     P.dizzy[was]={at=clock,len=P.DIZZY.FOR*k,k=k}
     P.trail[was]=nil
    end
    lastRider[sm]=rider
    local v=viewOf(sm)
    -- (an empty seat with a drone on it swings up, out of time with yours)
    local angle
    local ps=pass[sm]
    local st=passState[sm]
    if ps or st then
     if not st then st={amp=P.amp(0,sm:GetAttribute('Since'),sm:GetAttribute('From'),t),phase=sm:GetAttribute('Phase') or 0};passState[sm]=st end
     if ps then st.phase=(ps.partner:GetAttribute('Phase') or 0)-Q.LAG end
     local want=ps and P.SWING.MAX*Q.HIGH or P.SWING.IDLE
     st.amp+=(want-st.amp)*(1-math.exp(-dt*Q.RATE))
     angle=st.amp*P.wave(t+st.phase)
     if not ps and math.abs(st.amp-P.SWING.IDLE)<.004 then passState[sm]=nil end
    else angle=P.angle(sm,t) end
    if v and ps then
     for _,x in ipairs(v.parts) do
      if x.p.Name=='Seat' then P.passenger[ps.rider]={cf=v.hang*CFrame.Angles(angle,0,0)*x.rest,since=ps.since} end
     end
    end
    if not v or (v.hang.Position-eye).Magnitude>P.SWING.NEAR then continue end
    local turn=v.hang*CFrame.Angles(angle,0,0)
    for _,x in ipairs(v.parts) do if x.p.Parent then x.p.CFrame=turn*x.rest end end
   end
  end
 end)
 -- Letting go: flung the way the seat was going.
 local function letGo(sm,humanoid)
  local v=viewOf(sm)
  local character=humanoid.Parent
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if not (v and root) then return end
  local t=workspace:GetServerTimeNow()
  local th=P.angle(sm,t)
  local rate=(P.angle(sm,t+.01)-P.angle(sm,t-.01))/.02
  local L=P.LAUNCH
  local tangent=v.hang:VectorToWorldSpace(Vector3.new(0,math.sin(th),-math.cos(th)))*rate*P.SWING.LEN
  local forward=v.hang:VectorToWorldSpace(Vector3.new(0,0,-1))
  local ahead=math.max(0,th/P.SWING.MAX)
  local vel=tangent*L.TANGENT+forward*L.FWD*ahead+Vector3.yAxis*(L.UP+L.UP_TOP*ahead)
  -- (Once the seat has let go of you: a few frames at most.)
  local tries=0
  local conn
  conn=RunService.Heartbeat:Connect(function()
   tries+=1
   if not root.Parent or tries>20 then conn:Disconnect();return end
   if humanoid.SeatPart then return end
   conn:Disconnect()
   root.AssemblyLinearVelocity=vel
   P.flungAt=os.clock() -- (a landing now may flop: P.flopper)
   -- a puff where you land
   task.spawn(function()
    local t0=os.clock()
    task.wait(.2)
    while os.clock()-t0<3 and root.Parent do
     if humanoid.FloorMaterial~=Enum.Material.Air then
      if os.clock()-t0>.35 then dustRing(root.Position-Vector3.new(0,2.6,0),10,12) end
      break
     end
     task.wait()
    end
   end)
  end)
 end
 local function watch(character)
  local humanoid=character:WaitForChild('Humanoid',10)
  if not humanoid or character~=player.Character then return end
  local on=nil
  humanoid.Seated:Connect(function(active,seat)
   local sm=seat and seat.Parent
   if active and sm and sm.Parent and sm.Parent:GetAttribute('Plaything')=='Swing' then on=sm
   elseif not active and on then
    local was=on;on=nil
    letGo(was,humanoid)
   end
  end)
 end
 player.CharacterAdded:Connect(watch)
 if player.Character then task.spawn(watch,player.Character) end

 ------------------------------------------------ the kick
 local kicking=false
 local posing=nil -- {joints, values}
 RunService.PreSimulation:Connect(function()
  if not posing then return end
  local j,a=posing.j,posing.a
  if j.hip and j.hip.Parent then pose(j.hip,CFrame.Angles(a.hip,0,0)) end
  if j.knee and j.knee.Parent then pose(j.knee,CFrame.Angles(a.knee,0,0)) end
  if j.plant and j.plant.Parent then pose(j.plant,CFrame.Angles(a.plant,0,0)) end
  if j.waist and j.waist.Parent then pose(j.waist,CFrame.Angles(a.waist,0,0)) end
  if j.armL and j.armL.Parent then pose(j.armL,CFrame.Angles(a.armL,0,0)*CFrame.Angles(0,0,-.35*math.abs(a.armL))) end
  if j.armR and j.armR.Parent then pose(j.armR,CFrame.Angles(a.armR,0,0)*CFrame.Angles(0,0,.35*math.abs(a.armR))) end
 end)
 -- The pose: 0 standing, `back` the top of the windup, `through` the strike.
 local BACK={hip=-1.05,knee=-1.1,plant=.12,waist=.22,armL=.8,armR=-.6}
 local THROUGH={hip=1.25,knee=-.1,plant=-.1,waist=-.18,armL=-.5,armR=.7}
 local function mix(a,b,k)
  local o={}
  for key,x in pairs(a) do o[key]=x+(b[key]-x)*k end
  return o
 end
 local ZERO={hip=0,knee=0,plant=0,waist=0,armL=0,armR=0}
 local function impact(ball,dir,mine)
  local at=ball.Position-dir*(P.BALL.D*.45)
  throwChips(at,mine and 14 or 9,26,22,dir)
  dustRing(at-Vector3.new(0,P.BALL.D*.4,0),mine and 16 or 10,15)
  pop(at,mine and 3.4 or 2.6)
  sound(P.SOUND.THUMP,at,mine and .85 or .6,1.25)
  sound(P.SOUND.EARTH,at,mine and .45 or .3,.9)
 end
 local function kick(ball)
  if kicking then return end
  local character=player.Character
  local humanoid=character and character:FindFirstChildOfClass('Humanoid')
  local root=character and character:FindFirstChild('HumanoidRootPart')
  local camera=workspace.CurrentCamera
  if not (humanoid and root and camera) or humanoid.SeatPart or humanoid.Health<=0 then return end
  kicking=true
  local K=P.KICK
  -- Which way: where you look, if that is roughly at the ball; else at it.
  local toBall=Vector3.new(ball.Position.X-root.Position.X,0,ball.Position.Z-root.Position.Z)
  if toBall.Magnitude<.1 then toBall=root.CFrame.LookVector*Vector3.new(1,0,1) end
  toBall=toBall.Unit
  local look=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
  local dir=(look.Magnitude>.1 and look.Unit:Dot(toBall)>math.cos(math.rad(70))) and look.Unit or toBall
  local walk=humanoid.WalkSpeed
  humanoid.WalkSpeed-=walk
  humanoid.AutoRotate=false
  local face=CFrame.lookAt(root.Position,root.Position+dir)
  local j=joints(character)
  posing=j and {j=j,a=ZERO} or nil
  local whooshed=false
  task.spawn(function()
   local function run(len,step)
    local s=os.clock()
    while true do
     local k=math.clamp((os.clock()-s)/len,0,1)
     step(k)
     if k>=1 then break end
     RunService.Heartbeat:Wait()
    end
   end
   -- Wind up: turn to it, leg back, lean back, the view draws in.
   local from=root.CFrame
   run(K.WIND,function(k)
    local e=easeOut(k)
    if root.Parent then root.CFrame=from:Lerp(face,math.min(1,k*2.5))-from.Position+root.Position end
    if posing then posing.a=mix(ZERO,BACK,e) end
    fovTo(K.FOV_IN*e)
    if not whooshed and k>.3 then whooshed=true;sound(P.SOUND.WHOOSH,root.Position,.22,.62) end
   end)
   -- The pause at the top.
   run(K.HOLD,function(k)
    if posing then posing.a=mix(BACK,mix(BACK,ZERO,.06),k) end
   end)
   -- Strike.
   run(K.STRIKE,function(k)
    if posing then posing.a=mix(BACK,THROUGH,easeIn(k)) end
   end)
   -- Contact: the stop, then away.
   held=camera.CFrame
   local wait=os.clock()
   while os.clock()-wait<K.STOP do RunService.Heartbeat:Wait() end
   held=nil
   if ball.Parent then
    local vel=dir*K.SPEED+Vector3.yAxis*K.LIFT
    ball.AssemblyLinearVelocity=vel
    ball.AssemblyAngularVelocity=dir:Cross(Vector3.yAxis)*(-K.SPEED/(P.BALL.D/2))*K.SPIN
    local remote=getFolder() and getFolder():FindFirstChild('Kick')
    if remote then remote:FireServer(ball,vel) end
    impact(ball,dir,true)
   end
   shakeNow(K.SHAKE,K.SHAKE_FOR)
   fovTo(K.FOV_OUT)
   task.delay(.09,function() fovTo(0) end)
   -- Follow through and back to standing.
   run(K.FOLLOW,function(k)
    if posing then posing.a=mix(THROUGH,ZERO,easeOut(k)) end
   end)
   posing=nil
   if humanoid.Parent then humanoid.WalkSpeed+=walk;humanoid.AutoRotate=true end
   kicking=false
  end)
 end
 game:GetService('ProximityPromptService').PromptTriggered:Connect(function(prompt,who)
  if who~=player or prompt.Name~='Kick' then return end
  local ball=prompt.Parent
  local m=ball and ball.Parent
  if m and m:GetAttribute('Plaything')=='Ball' then kick(ball) end
 end)

 ------------------------------------------------ what others see; goals
 local seen=setmetatable({},{__mode='k'})
 local acc=0
 RunService.Heartbeat:Connect(function(dt)
  -- chips and pops
  for i=#chips,1,-1 do
   local c=chips[i]
   c.age+=dt
   if c.age>=c.life or not c.p.Parent then c.p:Destroy();table.remove(chips,i)
   else
    c.v-=Vector3.yAxis*110*dt
    local k=math.clamp((c.life-c.age)/.25,0,1)
    c.p.Size=c.size*math.max(.05,k)
    c.p.CFrame=(c.p.CFrame+c.v*dt)*CFrame.Angles(c.w.X*dt,c.w.Y*dt,c.w.Z*dt)
   end
  end
  for i=#pops,1,-1 do
   local o=pops[i]
   o.age+=dt
   local k=o.age/.16
   if k>=1 then o.p:Destroy();table.remove(pops,i)
   else o.p.Size=Vector3.one*o.size*(.4+.6*easeOut(k));o.p.Transparency=.3+.7*k end
  end
  acc+=dt
  if acc<.05 then return end
  acc=0
  local f=getFolder()
  if not f then return end
  for _,m in ipairs(f:GetChildren()) do
   if m:GetAttribute('Plaything')~='Ball' then continue end
   local ball=m:FindFirstChild('Ball')
   if not ball then continue end
   local s=seen[m]
   if not s then
    s={kick=m:GetAttribute('KickAt'),home=m:GetAttribute('HomeAt')}
    local goal=m:FindFirstChild('Goal');s.goal=goal and goal:GetAttribute('GoalAt')
    -- its trail
    local a0=Instance.new('Attachment');a0.Position=Vector3.new(0,.6,0);a0.Parent=ball
    local a1=Instance.new('Attachment');a1.Position=Vector3.new(0,-.6,0);a1.Parent=ball
    local tr=Instance.new('Trail');tr.Attachment0=a0;tr.Attachment1=a1;tr.Lifetime=.28;tr.MinLength=.1
    tr.Color=ColorSequence.new(P.PAPER);tr.LightInfluence=1;tr.FaceCamera=true
    tr.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,1)})
    tr.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,.2)});tr.Enabled=false;tr.Parent=ball
    s.trail=tr
    seen[m]=s
   end
   s.trail.Enabled=ball.AssemblyLinearVelocity.Magnitude>22
   -- a drone's bonk (P.NUDGE): its dart is drawn by P.dronePose; here the
   -- tap and a little dust as it lands
   local nudgeAt=m:GetAttribute('NudgeAt')
   if nudgeAt~=s.nudge then
    s.nudge=nudgeAt
    local from,dir=m:GetAttribute('NudgeFrom'),m:GetAttribute('NudgeDir')
    if type(nudgeAt)=='number' and typeof(from)=='Vector3' and typeof(dir)=='Vector3' and workspace:GetServerTimeNow()<nudgeAt+.5 then
     P.nudges[tostring(m:GetAttribute('NudgeDrone') or '')]={at=nudgeAt,from=from,dir=dir,ball=ball}
     s.tap=nudgeAt
    end
   end
   if s.tap and workspace:GetServerTimeNow()>=s.tap then
    s.tap=nil
    local at=ball.Position
    dustRing(at-Vector3.new(0,P.BALL.D*.45,0),6,7)
    sound(P.SOUND.THUMP,at,.22,1.7)
   end
   -- a hard landing (it falls heavy, P.BALL.GRAVITY): a puff and a soft thump
   local vy=ball.AssemblyLinearVelocity.Y
   if (s.vy or 0)<-45 and vy>-8 and os.clock()-(s.landed or 0)>.2 then
    s.landed=os.clock()
    local k=math.clamp(-(s.vy or 0)/140,.3,1)
    dustRing(ball.Position-Vector3.new(0,P.BALL.D*.45,0),math.floor(6+8*k),8+8*k)
    sound(P.SOUND.EARTH,ball.Position,.25+.3*k,1.3)
   end
   s.vy=vy
   local kickAt=m:GetAttribute('KickAt')
   if kickAt~=s.kick then
    s.kick=kickAt
    if m:GetAttribute('KickBy')~=player.UserId and type(kickAt)=='number' and workspace:GetServerTimeNow()-kickAt<1 then
     local v=ball.AssemblyLinearVelocity
     local d=Vector3.new(v.X,0,v.Z)
     impact(ball,d.Magnitude>1 and d.Unit or Vector3.zAxis,false)
    end
   end
   local homeAt=m:GetAttribute('HomeAt')
   if homeAt~=s.home then
    s.home=homeAt
    if type(homeAt)=='number' and workspace:GetServerTimeNow()-homeAt<1 then dustRing(ball.Position-Vector3.new(0,1.2,0),10,9) end
   end
   local goal=m:FindFirstChild('Goal')
   local goalAt=goal and goal:GetAttribute('GoalAt')
   if goalAt~=s.goal then
    s.goal=goalAt
    local mouth=goal and goal:GetAttribute('Mouth')
    if type(goalAt)=='number' and typeof(mouth)=='CFrame' and workspace:GetServerTimeNow()-goalAt<1 then
     local mid=mouth*CFrame.new(0,P.GOAL.H*.5,1)
     throwChips(mid.Position,22,20,34,nil)
     dustRing(mouth.Position+Vector3.new(0,.4,0),18,16)
     for i,pitch in ipairs({1.2,1.5,1.8}) do
      task.delay((i-1)*.09,function() sound(P.SOUND.CHIME,mid.Position,.5,pitch) end)
     end
     if goal:GetAttribute('GoalBy')==player.UserId then shakeNow(.25,.35) end
    end
   end
  end
 end)
end

return P
