-- Drone antics (owner, Dec 8, choosing from the "funny, not punchline" list:
-- "i like the bump. make it rare though. especially when in contact with
-- other people's drone swarms"; "sneezing idea is great! especially for
-- vacuum drone"; "jumping ideas is great! just trigger it after the player
-- holds jump. so drones dont jump until like after 4 jumps"; "heavy ore sag
-- is also good").
--
-- Client only, drawn on top of each drone's pose (Client renderDrone for
-- the miners, HelperView for the automation drones), every observer on its
-- own clock. Nothing here moves a drone where the server has it.
--  * bump: two drones that touch now and then knock apart with a bonk and
--    wobble back. Rare inside your own crew (BUMP.own); likelier where your
--    swarm brushes another player's (BUMP.other).
--  * sneeze: after a stint of work (the vacuum drone after sucking up a
--    pile, any other drone only now and then after digging) it winds up,
--    ah.. ah.., and sneezes a puff of dust, which throws it back. The
--    vacuum drone sneezes out of its iris, down, and bounces itself up.
--  * hop: hold jump, and from your fourth jump in a row your drones copy
--    each jump, in a ripple out from you.
--  * sag: a drone carrying a whole cell hangs lower and bobs slow and heavy.
-- Reached as Presentation.Nap.Antics (tools/build.py embeds it in DroneNap).
local Players=game:GetService('Players')
local Debris=game:GetService('Debris')
local A={}

-- r: studs between centres that count as touching (a drone is about 2.8
-- across). own/other: the chance a second, while two touch, that they bump.
-- cool: seconds before either bumps again. push: studs/s each is knocked.
A.BUMP={r=3.3,own=.012,other=.12,cool=10,push=8,lift=1.5,spin=5}
-- The spring every knock and sneeze settles back on: stiffness, damping
-- ratio (low, so it wobbles).
A.SPRING={k=36,z=.24,kr=55,zr=.2}
-- chance a stint of work ends in a sneeze, the wait before it starts, the
-- wind-up's length, how hard it throws the drone.
A.SNEEZE={vacuum=.45,other=.035,wait={.5,1.6},wind=1.15,back=7,up=8,tilt=.38}
-- after: the jump (in a row) from which the drones copy you. gap: most
-- seconds between jumps still "in a row". h, time: each hop's height and
-- length. ripple: seconds of delay per stud from you, at most `most`.
A.HOP={after=4,gap=1.35,h=1.8,time=.5,first=.1,ripple=.045,most=.9}
-- drop: studs a full load pulls it down. bob, hz: its slow heavy bob.
A.SAG={drop=.95,k=20,z=.35,bob=.14,hz=.85,tilt=-.07}

local DUST=Color3.fromRGB(222,212,194)
-- The shake-off (owner, Dec 9: "rain is good"; the game's wet weather is
-- its fronts, rain since Dec 9): when rain, a rock storm, ashfall or rime haze clears, each drone
-- that was out in it (past the dome, SAFE) shakes it off like a dog, a
-- little after the sky clears (WAIT, its own moment in it), FOR seconds,
-- throwing off grit in the front's colour.
A.SHAKE={FOR=1.1,WAIT={.4,3.5},HZ=13,ROLL=.5,TWIST=.25,SPRAY={dust=Color3.fromRGB(158,136,112),ash=Color3.fromRGB(96,92,96),rime=Color3.fromRGB(226,238,250),rain=Color3.fromRGB(196,220,246)}}
local weather={kind=nil,ending=nil,home=nil,safe=78,cleared=nil}
local live={} -- rec -> {a=antics, pos, owner, t}
local jumps={} -- userId -> {vy, last, count, hop={at,origin}}

local function rnd(lo,hi) return lo+math.random()*(hi-lo) end
local function sign() return math.random()<.5 and -1 or 1 end
local function play(audio,name,at,opts)
 if audio then pcall(audio.play,audio,name,at,opts) end
end

local function state(rec)
 local a=rec.antics
 if not a then
  a={off=Vector3.zero,vel=Vector3.zero,rot=Vector3.zero,w=Vector3.zero,cool=0,sag=0,sagV=0,jitter=math.random()*.08,phase=math.random()*10}
  rec.antics=a
 end
 return a
end

-- A puff of dust from `at`, blown along `dir`.
local function puff(parent,at,dir)
 local p=Instance.new('Part')
 p.Name='Sneeze';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Transparency=1;p.Size=Vector3.one*.2;p.CFrame=CFrame.lookAt(at,at+dir)
 local e=Instance.new('ParticleEmitter')
 e.Texture='rbxasset://textures/particles/smoke_main.dds';e.Rate=0
 e.EmissionDirection=Enum.NormalId.Front;e.SpreadAngle=Vector2.new(32,32)
 e.Speed=NumberRange.new(6,13);e.Drag=4;e.Lifetime=NumberRange.new(.6,1.1)
 e.Color=ColorSequence.new(DUST);e.LightInfluence=.6
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1.7)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
 e.RotSpeed=NumberRange.new(-90,90);e.Rotation=NumberRange.new(0,360)
 e.Parent=p
 p.Parent=parent or workspace
 e:Emit(16)
 Debris:AddItem(p,1.6)
end

-- Grit thrown off all round (the shake-off).
local function spray(parent,at,color,n)
 local p=Instance.new('Part')
 p.Name='ShakeOff';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Transparency=1;p.Size=Vector3.one*1.6;p.CFrame=CFrame.new(at)
 local e=Instance.new('ParticleEmitter')
 e.Rate=0;e.Shape=Enum.ParticleEmitterShape.Sphere;e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
 e.Speed=NumberRange.new(9,16);e.Drag=2.5;e.Acceleration=Vector3.new(0,-34,0)
 e.Lifetime=NumberRange.new(.45,.8);e.Color=ColorSequence.new(color);e.LightInfluence=.8
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,.08)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.7,.2),NumberSequenceKeypoint.new(1,1)})
 e.Parent=p
 p.Parent=parent or workspace
 e:Emit(n)
 Debris:AddItem(p,1.2)
end

-- Knock two drones apart (both see it; one bonk).
local function bump(a,b,pa,pb,now,audio)
 local away=Vector3.new(pa.X-pb.X,0,pa.Z-pb.Z)
 away=away.Magnitude>.05 and away.Unit or Vector3.new(sign(),0,sign()).Unit
 local B=A.BUMP
 a.vel+=away*B.push+Vector3.yAxis*B.lift*rnd(.5,1)
 b.vel-=away*B.push-Vector3.yAxis*B.lift*rnd(.5,1)
 a.w+=Vector3.new(sign()*B.spin,0,sign()*B.spin)
 b.w+=Vector3.new(sign()*B.spin,0,sign()*B.spin)
 a.cool=now+B.cool;b.cool=now+B.cool
 play(audio,'wood_knock',(pa+pb)/2,{level=.45,pitch=rnd(1.45,1.8)})
end

-- Once a frame (Client): who just jumped, and whether it is their fourth
-- or later in a row. Seen from the root's climb, so it works for every
-- player's character on every client.
function A.watchJumps(now)
 now=os.clock() -- (its own clock: callers pass server time or os.clock)
 for _,player in ipairs(Players:GetPlayers()) do
  local character=player.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  local j=jumps[player.UserId]
  if not j then j={vy=0,last=-math.huge,count=0};jumps[player.UserId]=j end
  if root and not root.Anchored then
   local vy=root.AssemblyLinearVelocity.Y
   if vy>16 and j.vy<=8 and now-j.last>.3 then
    j.count=now-j.last<=A.HOP.gap and j.count+1 or 1
    j.last=now
    if j.count>=A.HOP.after then j.hop={at=now,origin=root.Position} end
   end
   j.vy=vy
  else j.vy=0 end
 end
 for id in pairs(jumps) do
  if not Players:GetPlayerByUserId(id) then jumps[id]=nil end
 end
 -- the weather: when a dusty front ends, its shake-off is due (A.SHAKE)
 local raw=workspace:GetAttribute('MA_Weather')
 if raw~=weather.raw then
  weather.raw=raw
  local ok,w=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
  if ok and type(w)=='table' and A.SHAKE.SPRAY[w.kind] and type(w.ending)=='number' then
   weather.kind=w.kind;weather.ending=w.ending;weather.safe=tonumber(w.safe) or 78
   weather.live=workspace:GetServerTimeNow()<w.ending -- (seen while it blew, not joined after)
   weather.home=Vector3.new(tonumber(w.hx) or 0,tonumber(w.hy) or 0,tonumber(w.hz) or 0)
  end
 end
 if weather.kind and weather.live and workspace:GetServerTimeNow()>=weather.ending and weather.cleared~=weather.ending then
  weather.cleared=weather.ending;weather.clearedKind=weather.kind
 end
end

-- A stint of work just ended: a sneeze, by chance ('vacuum' or anything else).
function A.workEnded(rec,kind,now)
 now=os.clock() -- (its own clock: callers pass server time or os.clock)
 local a=state(rec)
 if a.sneeze then return end
 local S=A.SNEEZE
 if math.random()<(kind=='vacuum' and S.vacuum or S.other) then
  a.sneeze={at=now+rnd(S.wait[1],S.wait[2]),down=kind=='vacuum'}
 end
end

-- The drawn pose with the antics on it.
-- opts: calm (keeping you company: hops and sneezes may run), load (0..1,
-- what it carries), fx (where a sneeze's dust goes), reduced (less motion).
function A.pose(rec,owner,pose,now,dt,audio,opts)
 now=os.clock() -- (its own clock: callers pass server time or os.clock)
 opts=opts or {}
 local a=state(rec)
 dt=math.clamp(dt or 0,0,.1)
 local pos=pose.Position
 if opts.reduced then
  live[rec]=nil
  return pose
 end
 -- bumps: anyone else touching, now and then
 local B=A.BUMP
 for other,o in pairs(live) do
  if now-o.t>.25 then live[other]=nil
  elseif other~=rec and now>=a.cool and now>=o.a.cool then
   local d=o.pos-pos
   if d.Magnitude<B.r then
    -- (each pair is looked at from both sides: half the chance each time)
    local chance=(o.owner==owner and B.own or B.other)*.5*dt
    if math.random()<chance then bump(a,o.a,pos,o.pos,now,audio) end
   end
  end
 end
 live[rec]={a=a,pos=pos,owner=owner,t=now}

 local tilt,lift=0,0
 -- the sneeze: ah.. ah.. (tipping back, two little breaths in), then CHOO
 local s=a.sneeze
 if s then
  local S=A.SNEEZE
  if not opts.calm and now<s.at then s.at=now+.5 end
  local t=now-s.at
  if t>=0 then
   if t<S.wind then
    local u=t/S.wind
    tilt=S.tilt*u*u+math.sin(t*38)*.02*u
    lift=.18*math.max(0,math.sin(math.pi*math.clamp(t/(S.wind*.45),0,1)))+.28*math.max(0,math.sin(math.pi*math.clamp((t-S.wind*.45)/(S.wind*.5),0,1)))
    if not s.ah and t>S.wind*.1 then s.ah=true;play(audio,'vac_tink',pos,{level=.3,pitch=1.3}) end
    if not s.ah2 and t>S.wind*.55 then s.ah2=true;play(audio,'vac_tink',pos,{level=.35,pitch=1.55}) end
   else
    local dir=s.down and -Vector3.yAxis or pose.LookVector
    puff(opts.fx,pos+dir*1.7,dir)
    if s.down then a.vel+=Vector3.yAxis*S.up+Vector3.new(rnd(-1,1),0,rnd(-1,1))
    else a.vel-=Vector3.new(dir.X,0,dir.Z)*S.back;a.vel+=Vector3.yAxis*1.5 end
    a.w+=Vector3.new(-9,0,sign()*2)
    play(audio,'flag_swish',pos,{level=.6,pitch=1.75})
    play(audio,'salt_pour',pos,{level=.3,pitch=1.4})
    a.sneeze=nil
   end
  end
 end
 -- the shake-off after a dusty front (A.SHAKE)
 local roll,twist=0,0
 if weather.cleared and a.shookFor~=weather.cleared then
  a.shookFor=weather.cleared
  local home=weather.home
  if opts.calm and home and Vector3.new(pos.X-home.X,0,pos.Z-home.Z).Magnitude>weather.safe then
   a.shake={at=now+rnd(A.SHAKE.WAIT[1],A.SHAKE.WAIT[2]),color=A.SHAKE.SPRAY[weather.clearedKind] or DUST}
  end
 end
 if a.shake then
  local K=A.SHAKE
  local e=now-a.shake.at
  if e>=K.FOR then a.shake=nil
  elseif e>=0 then
   local env=math.sin(math.pi*e/K.FOR)
   roll=math.sin(e*K.HZ*2*math.pi)*K.ROLL*env
   twist=math.sin(e*K.HZ*2*math.pi+1.2)*K.TWIST*env
   for i,at in ipairs({.25,.5,.75}) do
    if e>=at*K.FOR and not a.shake[i] then
     a.shake[i]=true
     spray(opts.fx,pos,a.shake.color,10)
     if i==1 then play(audio,'gravel_clink',pos,{level=.35,pitch=1.7});play(audio,'flag_swish',pos,{level=.35,pitch=2}) end
    end
   end
  end
 end
 -- the hop: copying its player's jump, from the fourth in a row
 local j=jumps[owner]
 if j and j.hop and j.hop.at~=a.hopSeen then
  a.hopSeen=j.hop.at
  if opts.calm then
   local H=A.HOP
   a.hopAt=j.hop.at+H.first+math.min((pos-j.hop.origin).Magnitude*H.ripple,H.most)+a.jitter
  end
 end
 if a.hopAt then
  local H=A.HOP
  local u=(now-a.hopAt)/H.time
  if u>=1 then
   a.hopAt=nil
   if Players.LocalPlayer and owner==Players.LocalPlayer.UserId then play(audio,'pack_step',pos,{level=.22,pitch=rnd(1.5,1.8)}) end
  elseif u>0 then
   lift+=4*u*(1-u)*H.h
   tilt+=math.sin(2*math.pi*u)*.22
  end
 end
 -- the sag: a whole cell under it pulls it down, and it bobs heavy
 local G=A.SAG
 local want=-(opts.load or 0)*G.drop
 local k,c=G.k,2*G.z*math.sqrt(G.k)
 a.sagV+=((want-a.sag)*k-a.sagV*c)*dt
 a.sag+=a.sagV*dt
 local heavy=math.clamp(-a.sag/G.drop,0,1)
 lift+=a.sag+math.sin(now*math.pi*2*G.hz+a.phase)*G.bob*heavy
 tilt+=G.tilt*heavy
 -- the knock's spring, in small steps
 local P=A.SPRING
 local left=dt
 local cs,cr=2*P.z*math.sqrt(P.k),2*P.zr*math.sqrt(P.kr)
 while left>1e-4 do
  local h=math.min(left,1/120);left-=h
  a.vel+=(-a.off*P.k-a.vel*cs)*h;a.off+=a.vel*h
  a.w+=(-a.rot*P.kr-a.w*cr)*h;a.rot+=a.w*h
 end
 if a.off.Magnitude<1e-3 and a.vel.Magnitude<1e-3 then a.off=Vector3.zero;a.vel=Vector3.zero end
 local out=pose
 local move=a.off+Vector3.yAxis*lift
 if move.Magnitude>1e-4 then out=CFrame.new(move)*out end
 local rx,rz=a.rot.X+tilt,a.rot.Z+roll
 if math.abs(rx)+math.abs(rz)+math.abs(twist)>1e-4 then out*=CFrame.Angles(rx,twist,rz) end
 return out
end

-- Gone (destroyed, dead): out of the bump list.
function A.clear(rec)
 live[rec]=nil
 rec.antics=nil
end

return A
