-- Drones with personality, by being simpler (owner, Nov 26: "drones should
-- just be grey cubes. nothign more or less. bring back the battery system
-- and when they are low they float down to somewhere clear of mining, then
-- drop, and after settling with physics, little "z"s float out from the
-- drone for some time. also give them like cute little beeping sounds. make
-- sure this arent random, and play when they are assigned, going to sleep,
-- etc.").
--
-- Client only (bundled as Presentation.Nap). The server owns the nap (State
-- Drowsy -> Sleep -> Wake, see scene.napStep); this draws it:
--  * plainCube: every drone is one matte grey cube, nothing on it.
--  * pose: Drowsy sways and droops; on Sleep the local cube is let go and
--    falls and tumbles with real physics until it settles, then z's float
--    up out of it; on Wake it hops back up, upright, and flies off.
--  * observe: fixed beep melodies per drone (each drone has its own voice)
--    when it goes to work, heads off for a nap, falls asleep and wakes.
local TweenService=game:GetService('TweenService')
local Nap={}

-- A warm grey: the sky's cool fill tints a neutral grey blue.
Nap.GREY=Color3.fromRGB(174,170,165)
-- (Owner, Nov 26: "make all the drones heftier and larger".)
Nap.SIZE=2.8
-- Asleep it drops like a weight (owner: "their bodies should have a LOT of
-- weight when they hit the ground"): dense and dead (no bounce), pulled
-- down HEAVY times harder than gravity, thrown down at DROP studs/s.
Nap.HEAVY=1.6
Nap.DROP=18
-- Each drone's own pitch, picked by its id: the same drone always sounds the same.
Nap.VOICES={.62,.7,.56,.76,.66,.52,.8,.59}
-- {pitch ratio, seconds after the first note, level}
Nap.SONGS={
 work={{1,0},{1.335,.1}},                      -- bee-boo: off to work
 done={{1.335,0},{1,.12,.8}},                  -- boo-bee: back to you
 drowsy={{1,0},{.89,.24,.9},{.75,.52,.75}},    -- yawning down
 sleep={{.75,0,.7},{.56,.38,.55}},             -- settled: soft and low
 wake={{.75,0},{1,.09},{1.26,.18},{1.5,.27}},  -- up and at it
}
Nap.ASLEEP={Drowsy=true,Sleep=true,Wake=true}
local RESTING={Follow=true,Return=true,Idle=true,Waiting=true,Drowsy=true,Sleep=true,Wake=true,
 Destroyed=true,Reprinting=true,Docked=true}

local function hash(text)
 local h=0
 for i=1,#text do h=(h*31+string.byte(text,i))%1000003 end
 return h
end
function Nap.voice(source)
 local id=tostring(source:GetAttribute('DroneId') or '')
 return Nap.VOICES[hash(id)%#Nap.VOICES+1]
end

-- The drone body: the hull itself, one grey cube. Returns the record the
-- client keeps as d.cubeLook (beams still use the role's colour).
function Nap.plainCube(view,hull,emitter,primary)
 for _,x in ipairs(view:GetDescendants()) do
  if x:IsA('Decal') or x:IsA('Texture') or x:IsA('SurfaceAppearance') or x:IsA('Light') then x:Destroy() end
 end
 hull.Size=Vector3.one*Nap.SIZE;hull.Shape=Enum.PartType.Block
 hull.Color=Nap.GREY;hull.Material=Enum.Material.SmoothPlastic;hull.MaterialVariant=''
 hull.Reflectance=0;hull.Transparency=0;hull.CastShadow=true
 if emitter and emitter~=hull then
  emitter.CFrame=hull.CFrame*CFrame.new(0,-Nap.SIZE*.5,0);emitter.Transparency=1;emitter.CastShadow=false
 end
 local color=primary or Nap.GREY
 return {color=color,body=hull,primary=color,accent=color,anim={},light={Brightness=0},u=Nap.SIZE,part=0,plain=true}
end

local function play(audio,song,position,voice)
 if audio and audio.beeps then audio:beeps(position,Nap.SONGS[song],voice) end
end

-- Beeps on the moments that matter, never at random.
function Nap.observe(d,source,state,now,audio)
 local previous=d.napSeen
 if previous==state then return end
 d.napSeen=state
 if previous==nil then d.napRestSince=RESTING[state] and now or nil;return end
 local hull=d.view.PrimaryPart;if not hull then return end
 local voice=Nap.voice(source)
 if state=='Drowsy' then play(audio,'drowsy',hull.Position,voice)
 elseif state=='Wake' then play(audio,'wake',hull.Position,voice)
 elseif RESTING[previous] and not RESTING[state] then
  -- Off to work after a real rest (not every rock it picks).
  if not Nap.ASLEEP[previous] and now-(d.napRestSince or 0)>1.5 then play(audio,'work',hull.Position,voice) end
  d.napWorkSince=now;d.napRestSince=nil
 elseif not RESTING[previous] and RESTING[state] then
  if state=='Follow' and now-(d.napWorkSince or now)>4 then play(audio,'done',hull.Position,voice) end
  d.napRestSince=now
 end
end

-- Let the cube go: every part welded to the hull, the hull free to fall.
local function release(d,hull)
 local welds={}
 for _,part in ipairs(d.view:GetDescendants()) do
  if part:IsA('BasePart') and part~=hull then
   local weld=Instance.new('WeldConstraint');weld.Part0=hull;weld.Part1=part;weld.Parent=hull
   part.Anchored=false;part.Massless=true;part.CanCollide=false
   table.insert(welds,weld)
  end
 end
 hull.CanCollide=true;hull.CanTouch=false;hull.Anchored=false
 hull.CustomPhysicalProperties=PhysicalProperties.new(9,.9,0,1,100)
 -- Extra weight: a steady push down on top of gravity.
 local a=Instance.new('Attachment');a.Name='NapWeight';a.Parent=hull
 local force=Instance.new('VectorForce');force.Name='NapWeight';force.Attachment0=a
 force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true
 force.Force=Vector3.new(0,-hull.AssemblyMass*workspace.Gravity*Nap.HEAVY,0);force.Parent=hull
 table.insert(welds,a);table.insert(welds,force)
 return welds
end
-- It lands: a deep thud, a puff of dust thrown out low along the ground and
-- a ring of it spreading, all bigger the harder it came down.
local function thud(hull,speed,audio)
 local k=math.clamp(speed/30,.4,1.3)
 local at=hull.Position-Vector3.yAxis*Nap.SIZE*.5
 if audio and audio.play then
  audio:play('stone_land',at,{level=1.1+.5*k,pitch=.5+.05*k})
  audio:play('gravel_step',at,{level=.9+.4*k,pitch=.55})
  audio:play('gravel_clink',at,{level=.5*k,pitch=.6})
 end
 local folder=(hull.Parent and hull.Parent.Parent) or workspace
 for i=1,10 do
  local a=i/10*math.pi*2+math.random()*.4
  local out=Vector3.new(math.cos(a),0,math.sin(a))
  local p=Instance.new('Part');p.Name='NapDust';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=Color3.fromRGB(196,186,172)
  p.Size=Vector3.one*(.35+math.random()*.35)*k;p.CFrame=CFrame.new(at+out*Nap.SIZE*.45+Vector3.yAxis*.2)
  p.Transparency=.15;p.Parent=folder
  TweenService:Create(p,TweenInfo.new(.55+math.random()*.25,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
   {CFrame=CFrame.new(at+out*(Nap.SIZE*.6+3.2*k)+Vector3.yAxis*(.5+math.random()*.8*k))*CFrame.Angles(math.random()*3,math.random()*3,0),
    Size=Vector3.one*.08,Transparency=1}):Play()
  task.delay(1,function() p:Destroy() end)
 end
 local ring=Instance.new('Part');ring.Name='NapRing';ring.Shape=Enum.PartType.Cylinder;ring.Anchored=true;ring.CanCollide=false
 ring.CanQuery=false;ring.CanTouch=false;ring.CastShadow=false;ring.Color=Color3.fromRGB(214,204,190);ring.Transparency=.35
 ring.Size=Vector3.new(.06,Nap.SIZE,Nap.SIZE);ring.CFrame=CFrame.new(at+Vector3.yAxis*.05)*CFrame.Angles(0,0,math.pi/2);ring.Parent=folder
 TweenService:Create(ring,TweenInfo.new(.5,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
  {Size=Vector3.new(.06,Nap.SIZE+7*k,Nap.SIZE+7*k),Transparency=1}):Play()
 task.delay(.6,function() ring:Destroy() end)
end
local function pin(d,nap)
 local hull=d.view.PrimaryPart
 if hull then hull.Anchored=true;hull.CanCollide=false end
 for _,weld in ipairs(nap.welds or {}) do weld:Destroy() end
 nap.welds=nil
 for _,part in ipairs(d.view:GetDescendants()) do if part:IsA('BasePart') then part.Anchored=true end end
end
local function clearZ(nap)
 for _,z in ipairs(nap.z or {}) do z:Destroy() end
 nap.z={}
end

-- One "z": a small letter that drifts up out of the cube, sways, grows and fades.
local function puff(nap,hull,index)
 local big=index%3==0
 local gui=Instance.new('BillboardGui');gui.Name='NapZ';gui.Adornee=hull;gui.LightInfluence=0
 gui.Size=UDim2.fromScale(1.7,1.7);gui.StudsOffsetWorldSpace=Vector3.new(0,Nap.SIZE*.6,0)
 gui.MaxDistance=140;gui.ResetOnSpawn=false
 local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
 label.Text=big and 'Z' or 'z';label.TextScaled=true;label.TextColor3=Color3.fromRGB(250,248,244)
 label.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
 label.TextStrokeColor3=Color3.fromRGB(58,56,62);label.TextStrokeTransparency=.1;label.TextTransparency=1;label.Parent=gui
 gui.Parent=hull
 table.insert(nap.z,gui)
 local side=(index%2==0) and 1 or -1
 local rise=TweenInfo.new(2.6,Enum.EasingStyle.Sine,Enum.EasingDirection.Out)
 TweenService:Create(gui,rise,{StudsOffsetWorldSpace=Vector3.new(side*1.1,Nap.SIZE*.6+4.4,side*.4),
  Size=UDim2.fromScale(big and 3.2 or 2.5,big and 3.2 or 2.5)}):Play()
 TweenService:Create(label,TweenInfo.new(.45,Enum.EasingStyle.Quad),{TextTransparency=0}):Play()
 task.delay(1.7,function()
  if label.Parent then
   TweenService:Create(label,TweenInfo.new(.9,Enum.EasingStyle.Quad),{TextTransparency=1,TextStrokeTransparency=1}):Play()
  end
 end)
 task.delay(2.7,function()
  local i=table.find(nap.z,gui);if i then table.remove(nap.z,i) end
  gui:Destroy()
 end)
end

-- The drawn pose for a drone this frame. Returns pose, held: held means the
-- cube is under physics (or resting where physics left it) and must not be
-- moved by the renderer.
-- Each drone's drawn cube by its id, for the Charger drone's cable (HelperView).
Nap.HULLS=setmetatable({},{__mode='v'})
function Nap.pose(d,source,state,visiblePose,logical,now,dt,audio)
 local hull=d.view.PrimaryPart
 if not hull then return visiblePose,false end
 local id=source:GetAttribute('DroneId')
 if id then Nap.HULLS[tostring(id)]=hull end
 local nap=d.napView
 if state=='Sleep' then
  if not nap or nap.waking then
   if nap then clearZ(nap) end
   nap={at=now,phase='fall',z={},count=0,still=0}
   d.napView=nap
   -- Drop from wherever it is drawn, with its own deterministic tumble.
   d.view:PivotTo(visiblePose)
   nap.welds=release(d,hull)
   local h=hash(tostring(source:GetAttribute('DroneId') or ''))
   local spin=Vector3.new((h%7-3)*.7,(h%5-2)*.5,(h%3-1)*1.1+.6)*.45
   local carry=(d.velocity or Vector3.zero)*.2
   hull.AssemblyLinearVelocity=Vector3.new(carry.X,-Nap.DROP,carry.Z)
   hull.AssemblyAngularVelocity=spin
  end
  if nap.phase=='fall' then
   -- The first hard stop is the landing.
   local vy=hull.AssemblyLinearVelocity.Y
   if not nap.landed and (nap.vy or 0)<-8 and vy>(nap.vy or 0)*.35 then
    nap.landed=true
    thud(hull,-(nap.vy or 0),audio)
   end
   nap.vy=vy
   local calm=hull.AssemblyLinearVelocity.Magnitude<.5 and hull.AssemblyAngularVelocity.Magnitude<.6
   nap.still=calm and nap.still+dt or 0
   local lost=hull.Position.Y<logical.Y-25
   if nap.still>.45 or now-nap.at>6 or lost then
    if lost then hull.AssemblyLinearVelocity=Vector3.zero;d.view:PivotTo(CFrame.new(logical)) end
    pin(d,nap)
    nap.phase='asleep';nap.nextZ=now+.7
    play(audio,'sleep',hull.Position,Nap.voice(source))
   end
  elseif now>=nap.nextZ then
   nap.count+=1;nap.nextZ=now+1.25
   puff(nap,hull,nap.count)
  end
  d.pos=hull.Position;d.velocity=Vector3.zero
  return hull.CFrame,true
 end
 if state=='Wake' then
  if not nap then
   nap={z={},waking=true};d.napView=nap
  end
  if not nap.wakeAt then
   pin(d,nap);clearZ(nap)
   nap.waking=true;nap.wakeAt=now;nap.from=hull.CFrame
  end
  -- A little hop: up, a wiggle, upright again, back to where it flies.
  local t=math.clamp((now-nap.wakeAt)/1.1,0,1)
  local e=t*t*(3-2*t)
  local upright=CFrame.new(logical+Vector3.yAxis*(1.8*math.sin(t*math.pi)+1.2*e))*CFrame.Angles(0,d.yaw or 0,0)
  local wiggle=CFrame.Angles(0,0,math.sin(t*math.pi*4)*.18*(1-t))
  local pose=nap.from:Lerp(upright,e)*wiggle
  d.pos=pose.Position;d.velocity=Vector3.zero
  return pose,false
 end
 if nap then
  -- Back to normal flight from exactly where it is drawn.
  pin(d,nap);clearZ(nap);d.napView=nil
  d.pos=hull.Position;d.velocity=Vector3.zero
  return CFrame.new(hull.Position)*CFrame.Angles(0,d.yaw or 0,0),false
 end
 if state=='Drowsy' then
  -- Sleepy: a slow sway and a droop as it drifts down.
  return visiblePose*CFrame.Angles(math.sin(now*1.6)*.1,0,math.sin(now*1.15)*.17),false
 end
 return visiblePose,false
end

return Nap
