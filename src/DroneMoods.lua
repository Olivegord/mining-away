-- Each shell its own body and its own manners (owner, Dec 6: "give more
-- personality to drones ... the other drones should all have unique physics
-- based animations"; "per shell i mean for different drones"; "also get
-- better cuter beeping noises (and different ones for different drones)").
--
-- Client only, embedded in DroneNap (Presentation.Nap.Moods) and drawn for
-- the crew (Client renderDrone, through Nap.pose) and the shelled helpers
-- (HelperView:move). All drawn: a turn, a tilt or a hop on the pose, never
-- where the drone really is.
--
-- Every drone carries a small body of springs (step):
--  * tilt: three angles on a damped spring, pushed by the drone's own
--    acceleration (it swings and overshoots when it starts and stops) and by
--    its tricks. Each shell has its own stiffness and damping: the cradle
--    rocks slow and long, the charger is stiff and buzzes, the puller dangles;
--  * spin: one free axis with drag (yaw for the laser drone, a somersault for
--    the ball), that settles back to facing the right way when it slows;
--  * lift: a hop under gravity that bounces (the ball), or a bungee spring
--    (the puller);
--  * the shard's wobble: a spinning top's tilt, going round as it dies away.
-- Now and then, keeping you company, it does one of its shell's tricks
-- (TRICKS). The big ones only while you stand still, and never two at once
-- in the fleet; the dizzy spin (owner, Dec 4 night, and Dec 6: "make dizzy
-- only when you are idling and not moving, and make sure only one does it at
-- once") only after you have stood still a while, one drone at a time.
-- The ball also rolls as it goes, as far round as it travels.
local Players=game:GetService('Players')
local M={}

------------------------------------------------------------------ voices
-- Each shell its own voice: a pitch range (each drone picks its own spot in
-- it by its id, so it always sounds like itself), a timbre (Soundscape
-- TONES), a bend (every note slides up, a chirp, or down, a droop), and the
-- twin a second voice a fifth over the first.
local LASER={.52,.56,.59,.62,.66,.7,.76,.8} -- the laser drones' old pitches (Nap.VOICES)
M.VOICES={
 Mining={pitches=LASER,tone='soft',bend=.1},
 Bare={pitch={.98,1.14},tone='tiny',bend=.2,glide=.09},
 Vacuum={pitch={.54,.64},tone='bubble',bend=.16},
 Seller={pitch={.6,.7},tone='twang',bend=-.12},
 Charger={pitch={.72,.82},tone='zap',bend=.24,glide=.07},
 Research={pitch={.56,.64},tone='duet',bend=.08,harmony=1.5},
 Cradle={pitch={.46,.54},tone='lull',bend=-.08,glide=.22},
 Visor={pitch={.66,.76},tone='scan',bend=.12},
 Split={pitch={.6,.68},tone='pair',bend=.18},
 Shard={pitch={.82,.94},tone='glass',bend=.1},
}
local function hash(text)
 local h=0
 for i=1,#text do h=(h*31+string.byte(text,i))%1000003 end
 return h
end
M.hash=hash
local voiceCache={}
function M.voice(shell,id)
 local key=shell..'|'..id
 local v=voiceCache[key]
 if v then return v end
 local spec=M.VOICES[shell] or M.VOICES.Mining
 local h=hash(id)
 local pitch
 if spec.pitches then pitch=spec.pitches[h%#spec.pitches+1]
 else pitch=spec.pitch[1]+(h%9)/8*(spec.pitch[2]-spec.pitch[1]) end
 v={pitch=pitch,tone=spec.tone,bend=spec.bend,glide=spec.glide,harmony=spec.harmony}
 voiceCache[key]=v
 return v
end
-- The tricks' little songs ({ratio, seconds in, level, slide}); merged into
-- Nap.SONGS, played through Nap's beep rules.
M.SONGS={
 hop={{1,0,.8,1.4},{1.5,.12,.7,1.25}},                      -- boing!
 boing={{1.5,0,.7,.7},{1,.18,.6,1.35}},                     -- down... and up
 sniff={{1.78,0,.35},{1.78,.18,.35},{2,.36,.4}},            -- sniff sniff sniff
 achoo={{1.5,0,.55,1.2},{1.68,.28,.65,1.25},{2.24,.62,.9,.5}}, -- ah... ah... CHOO
 zap={{2,0,.5,1.3},{2.5,.05,.4,.8},{2,.1,.45,1.4}},          -- bzzt
 clap={{1.5,0,.6,1.3},{2,.36,.75,1}},                        -- up, and clink
 lull={{1,0,.55},{.84,.42,.5},{1,.84,.45},{.75,1.26,.4}},    -- rock-a-bye
 look={{1.26,0,.4,1.1},{1.5,.9,.4,1.1}},                     -- hm? hm?
 flip={{1,0,.7,1.6},{2,.3,.7,.9}},                           -- whee-oop
 twirl={{1.5,0,.45,1.2},{1.78,.08,.45,1.2},{2,.16,.5,1.2},{2.37,.24,.55,1.2}},
 woozy={{1.5,0,.55,.75},{1.26,.24,.5,.75},{1,.5,.45,.7}},   -- ooo-ooh
}
M.FREE={hop=true,boing=true,sniff=true,achoo=true,zap=true,clap=true,lull=true,look=true,flip=true,twirl=true,woozy=true}
M.CHANCE={hop=.8,boing=.8,sniff=.5,achoo=1,zap=.7,clap=.9,lull=.9,look=.45,flip=.85,twirl=.7,woozy=.9}
-- Set by DroneNap: plays a song through its beep rules (odds, quiet gaps).
M.play=function(_audio,_song,_at,_source,_d) end

------------------------------------------------------------------ bodies
-- tilt: k stiffness (1/s^2), z damping ratio, gain (radians per stud/s^2 of
-- acceleration, its swing on starting and stopping), max tilt.
-- axis: the free spin axis; drag on it. lift: 'ball' (gravity g, bounce e)
-- or 'spring' (k, z). gap: seconds between tricks. tricks: {name, weight,
-- big} (big: only while you stand still, one at a time in the fleet).
M.BODIES={
 Mining={k=55,z=.5,gain=.0025,max=.25,axis='y',drag=.6,lift='ball',g=50,e=.4,gap={4,13},
  tricks={{'spin',4},{'dizzy',1,true}}},
 Bare={k=70,z=.35,gain=.004,max=.3,axis='x',drag=1.4,lift='ball',g=55,e=.55,gap={4,10},roll=.8,
  tricks={{'bounce',3,true},{'somersault',2,true},{'wiggle',2}}},
 Vacuum={k=40,z=.3,gain=.005,max=.35,axis='y',drag=1.2,lift='ball',g=50,e=.3,gap={5,13},
  tricks={{'sniff',4},{'achoo',2,true}}},
 Seller={k=14,z=.12,gain=.009,max=.45,axis='y',drag=.9,lift='spring',ky=26,zy=.1,gap={5,13},
  tricks={{'swing',3},{'bungee',2,true}}},
 Charger={k=260,z=.22,gain=.0015,max=.18,axis='y',drag=.8,lift='ball',g=60,e=.35,gap={4,11},
  tricks={{'zap',4},{'jolt',2,true}}},
 Research={k=45,z=.4,gain=.004,max=.3,axis='y',drag=1,lift='ball',g=50,e=.3,gap={5,13},
  tricks={{'nod',3},{'clap',2,true}}},
 Cradle={k=6,z=.08,gain=.006,max=.5,axis='y',drag=1,lift='ball',g=50,e=.3,gap={6,15},
  tricks={{'creak',2},{'rock',3,true}}},
 Visor={k=38,z=.28,gain=.004,max=.35,axis='y',drag=1.2,lift='ball',g=50,e=.3,gap={4,10},
  tricks={{'look',4},{'peek',2}}},
 Split={k=50,z=.35,gain=.004,max=.3,axis='x',drag=1.5,lift='ball',g=55,e=.35,gap={5,13},
  tricks={{'twist',3},{'flip',2,true}}},
 Shard={k=60,z=.3,gain=.003,max=.3,axis='y',drag=.5,lift='ball',g=50,e=.3,gap={5,13},
  tricks={{'twirl',3},{'top',2,true}}},
}
M.BODIES.Plated=M.BODIES.Charger;M.BODIES.Twin=M.BODIES.Research
M.VOICES.Plated=M.VOICES.Charger;M.VOICES.Twin=M.VOICES.Research
-- The dizzy spin (Nap.SPIN as it was): kicks of SPIN.kick rad/s; the wind
-- up to SPIN.top over SPIN.wind seconds, the slow coast down with stars.
M.SPIN={kick={4,10},wind=2.4,top=30,dizzyDrag=.75,clear=1.1,wobble=.2,stars=3}
-- How long you must have stood still: for a big trick, for the dizzy spin.
M.STILL={big=1.2,dizzy=2.5,speed=1.5}
-- The fleet's gap between big tricks.
M.FLEET_GAP=1.2
local CALM={Follow=true,Idle=true,Waiting=true}

------------------------------------------------------------------ you
-- How long each player has stood still (by their walk speed).
local stillSince={}
function M.stillFor(source,now)
 local owner=source and source:GetAttribute('Owner')
 if not owner then return 0 end
 local player=Players:GetPlayerByUserId(owner)
 local root=player and player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 if not root then return 0 end
 local v=root.AssemblyLinearVelocity
 local rec=stillSince[owner]
 if not rec then rec={since=now};stillSince[owner]=rec end
 if Vector3.new(v.X,0,v.Z).Magnitude>M.STILL.speed or math.abs(v.Y)>4 then rec.since=now end
 return now-rec.since
end

------------------------------------------------------------------ the fleet
-- One dizzy drone at a time, and a gap between anyone's big tricks.
local dizzyHolder=nil
local lastBig=-math.huge
local function dizzyFree(m,now)
 if dizzyHolder and dizzyHolder~=m then
  -- (a holder that stopped being drawn lets go)
  if now-(dizzyHolder.at or 0)>1 or not dizzyHolder.dizzy then dizzyHolder=nil end
 end
 return dizzyHolder==nil or dizzyHolder==m
end

------------------------------------------------------------------ stars
local function stars(hull)
 local gui=Instance.new('BillboardGui');gui.Name='DizzyStars';gui.Size=UDim2.fromScale(4.4,1.6);gui.StudsOffsetWorldSpace=Vector3.new(0,2.6,0)
 gui.LightInfluence=0;gui.AlwaysOnTop=false;gui.ResetOnSpawn=false;gui.Adornee=hull
 local list={}
 for i=1,M.SPIN.stars do
  local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.AnchorPoint=Vector2.new(.5,.5);t.Size=UDim2.fromScale(.26,.7)
  t.Font=Enum.Font.BuilderSansExtraBold;t.Text='★';t.TextScaled=true;t.TextColor3=Color3.fromRGB(255,214,84)
  local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(20,22,30);stroke.Thickness=2;stroke.Parent=t
  t.Parent=gui;list[i]=t
 end
 gui.Parent=hull
 return {gui=gui,list=list}
end
local function drawStars(m,hull,now,show)
 local fade=show and 0 or m.starsOff and math.clamp((now-m.starsOff)/.8,0,1) or 1
 if fade<1 and hull then
  if not m.stars or m.stars.gui.Parent~=hull then
   if m.stars then m.stars.gui:Destroy() end
   m.stars=stars(hull)
  end
  local n=#m.stars.list
  for i,t in ipairs(m.stars.list) do
   local a=now*4.2+i/n*math.pi*2
   -- a flat ring seen from the side: across, and nearer / farther by size
   local depth=math.sin(a)
   t.Position=UDim2.fromScale(.5+.36*math.cos(a),.5+.16*depth)
   t.Size=UDim2.fromScale(.26*(1+.22*depth),.7*(1+.22*depth))
   t.ZIndex=depth>0 and 2 or 1
   t.TextTransparency=fade
   local stroke=t:FindFirstChildOfClass('UIStroke');if stroke then stroke.Transparency=fade end
  end
 elseif m.stars then
  m.stars.gui:Destroy();m.stars=nil;m.starsOff=nil
 end
end

------------------------------------------------------------------ tricks
local function rnd(a,b) return a+math.random()*(b-a) end
local function sign() return math.random()<.5 and -1 or 1 end
-- Each trick: start(m,now) sets it going; an optional `run(m,now,dt)`
-- returns true while it still has work to do (a held pose, a sequence).
local TRICKS={}
-- The laser drone: a push round, or winding itself up till it's dizzy.
TRICKS.spin={start=function(m) m.spinV+=sign()*rnd(M.SPIN.kick[1],M.SPIN.kick[2]) end,song=nil}
TRICKS.dizzy={song='chirp',start=function(m,now) m.dir=sign();m.windAt=now;m.v0=math.abs(m.spinV);m.dizzy='wind';dizzyHolder=m end,
 run=function(m,now)
  if m.dizzy=='wind' then
   local u=math.clamp((now-m.windAt)/M.SPIN.wind,0,1)
   m.spinV=m.dir*(m.v0+(M.SPIN.top-m.v0)*u*u)
   if u>=1 then m.dizzy='coast';m.say='woozy' end
   return true
  end
  return m.dizzy=='coast'
 end}
-- The ball: a bounce, a somersault, a wiggle.
TRICKS.bounce={song='hop',start=function(m) m.hop=true;m.vy=rnd(9,12) end}
TRICKS.somersault={song='flip',start=function(m) m.hop=true;m.vy=8;m.spinV+=sign()*m.body.drag*math.pi*2 end}
TRICKS.wiggle={start=function(m) m.w=m.w+Vector3.new(0,0,sign()*6) end}
-- The vacuum: sniffs about, and now and then sneezes itself backwards.
TRICKS.sniff={song='sniff',start=function(m,now) m.seq=now end,
 run=function(m,now)
  local t=now-m.seq;local beat=math.floor(t/.18)
  if beat~=m.beat and beat<4 then m.beat=beat;m.w=m.w+Vector3.new(-3.2,rnd(-.6,.6),0) end
  if t>.8 then m.beat=nil;return false end
  return true
 end}
TRICKS.achoo={song='achoo',start=function(m,now) m.seq=now;m.sneezed=false end,
 run=function(m,now)
  local t=now-m.seq
  if t<.62 then m.target=Vector3.new(.38*math.clamp(t/.55,0,1),0,0);return true end
  if not m.sneezed then
   m.sneezed=true;m.target=Vector3.zero
   m.w=m.w+Vector3.new(-13,0,rnd(-2,2));m.hop=true;m.vy=5
  end
  return t<1.2
 end}
-- The puller: dangles and swings, or drops on its line and boings back.
TRICKS.swing={start=function(m) m.w=m.w+Vector3.new(rnd(-.6,.6),0,sign()*2.2) end}
TRICKS.bungee={song='boing',start=function(m) m.vy=-7.5 end}
-- The charger: a shiver of static, or a shock that throws it up and round.
TRICKS.zap={song='zap',start=function(m,now) m.seq=now end,
 run=function(m,now)
  if now-m.seq>.5 then return false end
  m.w=m.w+Vector3.new(rnd(-2.6,2.6),rnd(-1,1),rnd(-2.6,2.6))
  return true
 end}
TRICKS.jolt={song='zap',start=function(m) m.hop=true;m.vy=10;m.spinV+=sign()*9;m.w=m.w+Vector3.new(rnd(-5,5),0,rnd(-5,5)) end}
-- The twin: a nod, or its top half tossed up to clap back down (HelperView
-- reads m.toss).
TRICKS.nod={start=function(m,now) m.seq=now end,
 run=function(m,now)
  local t=now-m.seq
  if t<.05 or (t>.34 and t<.39) then m.w=m.w+Vector3.new(-1.4,0,0) end
  return t<.5
 end}
TRICKS.clap={song='clap',start=function(m) m.toss=7.5;m.w=m.w+Vector3.new(1.2,0,0) end}
-- The cradle: rocks itself, long and slow; or a little creak forward.
TRICKS.rock={song='lull',start=function(m) m.w=m.w+Vector3.new(0,0,sign()*1.1) end}
TRICKS.creak={start=function(m) m.w=m.w+Vector3.new(.9,0,0) end}
-- The visor: looks about, one way then the other; or peeks down.
TRICKS.look={song='look',start=function(m,now) m.seq=now;m.side=sign() end,
 run=function(m,now)
  local t=now-m.seq
  m.target=t<.9 and Vector3.new(0,.75*m.side,0) or t<1.9 and Vector3.new(0,-.75*m.side,0) or Vector3.zero
  return t<2.4
 end}
TRICKS.peek={start=function(m,now) m.seq=now end,
 run=function(m,now)
  local t=now-m.seq
  m.target=t<1.1 and Vector3.new(-.5,0,0) or Vector3.zero
  return t<1.5
 end}
-- The split: a half twist, or a flip.
TRICKS.twist={song='twirl',start=function(m) m.w=m.w+Vector3.new(0,sign()*9,0) end}
TRICKS.flip={song='flip',start=function(m) m.hop=true;m.vy=9;m.spinV+=sign()*m.body.drag*math.pi*2 end}
-- The shard: a twirl, or a spinning top that wobbles round as it slows.
TRICKS.twirl={song='twirl',start=function(m) m.spinV+=sign()*rnd(8,12) end}
TRICKS.top={song='twirl',start=function(m,now) m.spinV+=sign()*20;m.topAt=now;m.topPhase=0 end}

local function pick(m,still,now)
 local list=m.body.tricks
 local bigOK=still>=M.STILL.big and now-lastBig>=M.FLEET_GAP
 local total=0
 for _,t in ipairs(list) do
  local ok=not t[3] or bigOK
  if t[1]=='dizzy' then ok=ok and still>=M.STILL.dizzy and dizzyFree(m,now) end
  if ok then total+=t[2] end
 end
 if total<=0 then return nil end
 local r=math.random()*total
 for _,t in ipairs(list) do
  local ok=not t[3] or bigOK
  if t[1]=='dizzy' then ok=ok and still>=M.STILL.dizzy and dizzyFree(m,now) end
  if ok then
   r-=t[2]
   if r<=0 then return t end
  end
 end
 return nil
end

------------------------------------------------------------------ the body
local function newMood(shell,now)
 local body=M.BODIES[shell] or M.BODIES.Mining
 return {shell=shell,body=body,at=now,r=Vector3.zero,w=Vector3.zero,target=Vector3.zero,acc=Vector3.zero,
  spinA=0,spinV=0,y=0,vy=0,roll=0,next=now+math.random()*body.gap[2]}
end
local function wrap(a)
 local q=math.pi*2
 return (a+q/2)%q-q/2
end
-- A push from outside (waking up shakes it off: Nap.pose).
function M.shake(d,now)
 local m=d.mood
 if not m then m=newMood(d.moodShell or 'Mining',now);d.mood=m end
 if m.body.axis=='y' then m.spinV+=sign()*M.SPIN.kick[2] else m.w=m.w+Vector3.new(0,0,sign()*7) end
 m.next=now+rnd(m.body.gap[1],m.body.gap[2])
end
-- The drawn pose this frame. calm: keeping you company (tricks may start);
-- steady: at work on a station (no swing from its thrust, tricks stop).
function M.step(d,source,state,pose,now,dt,audio,calm,steady)
 local shell=d.moodShell or 'Mining'
 local m=d.mood
 if not m or m.shell~=shell then
  if m and m.stars then m.stars.gui:Destroy() end
  m=newMood(shell,now);d.mood=m
 end
 local B=m.body
 dt=math.clamp(dt or (now-m.at),0,.1);m.at=now
 if calm==nil then calm=CALM[state]==true end
 local hull=d.view and d.view.PrimaryPart
 -- its acceleration, low-passed, in its own frame
 local vel=d.velocity or Vector3.zero
 local raw=dt>0 and m.lastVel and (vel-m.lastVel)/dt or Vector3.zero
 m.lastVel=vel
 if raw.Magnitude>80 then raw=raw.Unit*80 end
 m.acc=m.acc:Lerp(raw,1-math.exp(-dt*10))
 local thrust=steady and Vector3.zero or pose:VectorToObjectSpace(m.acc)
 -- tricks: start one now and then while calm; at work everything stops
 if not calm then
  m.trick=nil;m.target=Vector3.zero;m.toss=nil
  if m.dizzy=='wind' then m.dizzy=nil end
  m.spinV*=math.exp(-dt*8)
 else
  local still=M.stillFor(source,now)
  -- (you started walking while it wound up: it lets go without the stars)
  if m.dizzy=='wind' and still<.05 then m.dizzy=nil;m.trick=nil end
  if m.trick then
   local T=TRICKS[m.trick]
   if not (T.run and T.run(m,now,dt)) then m.trick=nil;m.target=Vector3.zero end
  elseif now>=m.next then
   m.next=now+rnd(B.gap[1],B.gap[2])
   local t=pick(m,still,now)
   if t then
    local T=TRICKS[t[1]]
    if t[3] then lastBig=now;m.next+=3 end
    T.start(m,now)
    if T.run then m.trick=t[1] end
    if T.song and hull then M.play(audio,T.song,hull.Position,source,d) end
   end
  end
 end
 if m.say and hull then M.play(audio,m.say,hull.Position,source,d) end
 m.say=nil
 -- the dizzy coast: slower drag, the stars, done when nearly still
 if m.dizzy=='coast' and math.abs(m.spinV)<M.SPIN.clear then m.dizzy=nil;m.starsOff=now end
 if not m.dizzy and dizzyHolder==m then dizzyHolder=nil end
 -- integrate, in small steps
 local left=dt
 local k,c=B.k,2*B.z*math.sqrt(B.k)
 local push=Vector3.new(math.clamp(-thrust.Z*B.gain,-B.max,B.max),0,math.clamp(-thrust.X*B.gain,-B.max,B.max))
 while left>1e-4 do
  local h=math.min(left,1/120);left-=h
  local want=m.target+push
  m.w+=((want-m.r)*k-m.w*c)*h
  m.r+=m.w*h
  -- the free axis: drag (the dizzy coast slower), settling back to facing
  -- the right way when it is nearly still
  local drag=m.dizzy=='coast' and M.SPIN.dizzyDrag or m.dizzy=='wind' and 0 or B.drag
  m.spinV*=math.exp(-h*drag)
  m.spinA+=m.spinV*h
  if not m.dizzy and math.abs(m.spinV)<.6 then m.spinA-=wrap(m.spinA)*math.min(1,h*1.6) end
  -- lift
  if m.hop then
   m.vy-=B.g*h;m.y+=m.vy*h
   if m.y<0 then
    m.y=0
    if m.vy<-2.5 then m.vy=-m.vy*B.e else m.vy=0;m.hop=false end
   end
  elseif B.lift=='spring' then
   m.vy+=(-m.y*B.ky-m.vy*2*B.zy*math.sqrt(B.ky))*h;m.y+=m.vy*h
  else
   m.y*=math.exp(-h*10);m.vy=0
  end
 end
 m.r=Vector3.new(math.clamp(m.r.X,-1.2,1.2),math.clamp(m.r.Y,-1.4,1.4),math.clamp(m.r.Z,-1.2,1.2))
 -- the ball rolls as far round as it travels (and settles eye-forward)
 if B.roll then
  local forward=-pose:VectorToObjectSpace(vel).Z
  local flat=Vector3.new(vel.X,0,vel.Z).Magnitude
  if flat>.4 then m.roll-=forward*dt/B.roll
  else m.roll-=wrap(m.roll)*math.min(1,dt*2.5) end
 end
 drawStars(m,hull,now,m.dizzy=='coast')
 -- the pose
 local out=pose
 if m.y~=0 then out=CFrame.new(0,m.y,0)*out end
 out*=CFrame.Angles(m.r.X,m.r.Y,m.r.Z)
 if B.axis=='y' then out*=CFrame.Angles(0,m.spinA,0)
 elseif B.axis=='x' then out*=CFrame.Angles(m.spinA,0,0)
 else out*=CFrame.Angles(0,0,m.spinA) end
 if m.roll~=0 then out*=CFrame.Angles(m.roll,0,0) end
 -- dizzy: it wobbles as it coasts down
 if m.dizzy=='coast' then
  local w=M.SPIN.wobble*math.clamp(math.abs(m.spinV)/10,.35,1)
  out*=CFrame.Angles(w*math.sin(now*5.3),0,w*math.cos(now*4.1))
 end
 -- the shard's spinning top: tilted, the tilt going round, dying away
 if m.topAt then
  local u=(now-m.topAt)/4
  if u>=1 or not calm then m.topAt=nil
  else
   m.topPhase+=dt*(4+6*(1-u))
   local tilt=.32*(1-u)*(1-u)
   out*=CFrame.fromAxisAngle(Vector3.new(math.cos(m.topPhase),0,math.sin(m.topPhase)),tilt)
  end
 end
 return out
end
-- Whatever it was doing, it stops (asleep, gone).
function M.clear(d)
 local m=d.mood
 if not m then return end
 if m.stars then m.stars.gui:Destroy() end
 if dizzyHolder==m then dizzyHolder=nil end
 d.mood=nil
end

return M
