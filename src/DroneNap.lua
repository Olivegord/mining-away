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
--    when it goes to work, starts and stops digging, heads off for a nap,
--    falls asleep, murmurs asleep and wakes; each only by chance (CHANCE).
local TweenService=game:GetService('TweenService')
local Nap={}

-- A warm grey: the sky's cool fill tints a neutral grey blue.
Nap.GREY=Color3.fromRGB(174,170,165)
-- (Owner, Nov 26: "make all the drones heftier and larger".)
Nap.SIZE=2.8
-- Asleep it drops like a weight (owner: "their bodies should have a LOT of
-- weight when they hit the ground"): dense and dead (no bounce), pulled
-- down HEAVY times harder than gravity, thrown down at DROP studs/s.
-- (Owner, Dec 3, later: "make that fall for charging LESS heavy" and give
-- it the metallic thud: half again of gravity was 1.6 times, thrown down at 18.)
Nap.HEAVY=.5
Nap.DROP=8
-- Each drone's own pitch, picked by its id: the same drone always sounds the same.
Nap.VOICES={.62,.7,.56,.76,.66,.52,.8,.59}
-- {pitch ratio, seconds after the first note, level}
Nap.SONGS={
 work={{1,0},{1.335,.1}},                      -- bee-boo: off to work
 done={{1.335,0},{1,.12,.8}},                  -- boo-bee: back to you
 drowsy={{1,0},{.89,.24,.9},{.75,.52,.75}},    -- yawning down
 sleep={{.75,0,.7},{.56,.38,.55}},             -- settled: soft and low
 wake={{.75,0},{1,.09},{1.26,.18},{1.5,.27}},  -- up and at it
 dig={{1.26,0,.8},{1.5,.07,.85}},              -- bip-bip: beam on
 dug={{1.5,0,.75},{1.12,.09,.6}},              -- bip-boo: beam off
 snore={{.56,0,.4},{.5,.3,.3}},                -- a murmur in its sleep
 chirp={{1.5,0,.7},{2,.05,.8},{1.78,.11,.6},{2.24,.16,.75}}, -- a happy trill
 shake={{1.26,0,.45},{1.5,.07,.5},{1.26,.14,.45},{1.5,.21,.4}}, -- brrrt, shaking off the nap
}
-- Beeps are a chance, not a rule (owner, Nov 29: "have it only have a chance
-- of happening so its not just constant beeps"): each moment has its odds,
-- the song itself never changes. The rare, big moments are likelier than the
-- busy ones a drone does every few seconds.
Nap.CHANCE={work=.35,done=.35,drowsy=.6,sleep=.7,wake=.6,dig=.18,dug=.14,snore=.06,chirp=1,shake=.8}
-- One drone stays quiet for a while after it beeps, and the whole fleet
-- never beeps on top of itself.
Nap.QUIET={drone=5,fleet=.45}
-- (A chirp or a shake is already a rare little act: the drone's own gap
-- doesn't hold it back, so a shake right after the wake-up beep still sounds.)
Nap.FREE={chirp=true,shake=true}
local lastAny=-math.huge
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

-- The laser drone (owner, Nov 27: "drone models! no longer will they be
-- cubes! first image is laser drone. while traveling it is folded up and
-- then it opens with 4 panels and lasers ... dont include the little
-- details, just the general shape"): a thick grey saucer with a dark recess,
-- a ring glowing in the drone's beam colour round a low dome, a dark core
-- underneath and four leg panels hinged under the rim. Flying, the panels
-- fold in under it into a cone; mining, they swing out and down like legs
-- (stepBody) and the beam comes from the core between them.
-- The hull is the invisible box round all of it (it is what lands and
-- tumbles when the drone naps); `shell` is the drawn part checks look at.
Nap.BODY=Vector3.new(3.3,1.8,3.3)
local SOOT=Color3.fromRGB(70,66,66)
local PANEL=Color3.fromRGB(204,200,194)
local DOME=Color3.fromRGB(196,192,186)
local DISC=CFrame.Angles(0,0,math.pi/2)
-- Leg panels: hinge height and radius, length, width; folded and open angles
-- (radians out from straight down; negative tucks the tip in under the core).
local LEG={y=-.22,r=1.05,len=1.25,w=.95,thick=.16,folded=-.8,open=.36}
-- (Rope: holding a geode's rope, Server scene.geodeDrone; the legs brace.)
Nap.WORKING={Mine=true,Warmup=true,SpecialMine=true,Attack=true,Charging=true,Press=true,Intake=true,Rope=true}
local function piece(view,name,size,color,shape,material)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Massless=true;p.Size=size;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.CastShadow=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end
 p.Parent=view
 return p
end
local function legFrame(a,angle)
 return CFrame.new(math.cos(a)*LEG.r,LEG.y,math.sin(a)*LEG.r)*CFrame.Angles(0,-a,0)
  *CFrame.Angles(0,0,angle)*CFrame.new(0,-LEG.len*.5,0)
end

-- The Blender model (owner, Nov 27: "make them the game drones";
-- tools/drone_laser.py): a white round disc with a black well and a white
-- cap, and under it a cone of four flat white panels flush in a black core.
-- The server loads it into ReplicatedStorage.DroneMeshes.Laser (Server.lua);
-- its pivot is the model's origin, the centre of the disc's underside. The
-- same motion as in Blender: the core drops LIFT on its neck first, then
-- each panel swings SWING outward about its top edge (radius HINGE), which
-- also slides OUT. ORIGIN puts the model's middle at the hull's.
-- (At its standardised size, .995 of the modelled one.)
local MESH={lift=.279,hinge=1.363,out=.03,swing=.885,origin=CFrame.new(0,.03,0),body=Vector3.new(3.32,1.38,3.32)}
local function meshFolder() return game:GetService('ReplicatedStorage'):FindFirstChild('DroneMeshes') end
-- True once the laser model is there, or the server has finished trying (a
-- failed load keeps the old body); the client waits for this before drawing.
function Nap.ready()
 local folder=meshFolder()
 return folder~=nil and (folder:FindFirstChild('Laser')~=nil or folder:FindFirstChild('Done')~=nil)
end
local function ease01(u) return u<=0 and 0 or u>=1 and u or u*u*(3-2*u) end
local function meshBody(view,hull,emitter,color)
 local folder=meshFolder()
 local template=folder and folder:FindFirstChild('Laser')
 if not template or not template:IsA('Model') then return nil end
 hull.Size=MESH.body
 local pivot=template:GetPivot()
 local base=hull.CFrame*MESH.origin
 local legs,core,shell={},{},nil
 for _,src in ipairs(template:GetChildren()) do
  if src:IsA('BasePart') then
   local p=src:Clone();p.Parent=view
   local off=pivot:ToObjectSpace(src.CFrame)
   p.CFrame=base*off
   if src.Name:match('^Laser_Leg') then
    local flat=Vector3.new(off.Position.X,0,off.Position.Z)
    table.insert(legs,{part=p,off=off,u=flat.Magnitude>1e-3 and flat.Unit or Vector3.xAxis})
   elseif src.Name=='Laser_Core' or src.Name=='Laser_Ribs' then
    table.insert(core,{part=p,off=off})
   elseif src.Name=='Laser_Body' then
    shell=p
   end
  end
 end
 if emitter and emitter~=hull then
  emitter.CFrame=base*CFrame.new(0,-.82,0);emitter.Transparency=1;emitter.CastShadow=false
 end
 return {color=color,body=hull,shell=shell or hull,primary=color,accent=color,anim={},light={Brightness=0},u=Nap.SIZE,part=0,plain=true,
  legs=legs,core=core,mesh=true,open=0,openVel=0}
end

-- The drone body. Returns the record the client keeps as d.cubeLook (beams
-- still use the role's colour).
function Nap.plainCube(view,hull,emitter,primary)
 for _,x in ipairs(view:GetDescendants()) do
  if x:IsA('Decal') or x:IsA('Texture') or x:IsA('SurfaceAppearance') or x:IsA('Light') then x:Destroy() end
 end
 local color=primary or Nap.GREY
 hull.Size=Nap.BODY;hull.Shape=Enum.PartType.Block
 hull.Color=Nap.GREY;hull.Material=Enum.Material.SmoothPlastic;hull.MaterialVariant=''
 hull.Reflectance=0;hull.Transparency=1;hull.CastShadow=false
 local modelled=meshBody(view,hull,emitter,color)
 if modelled then return modelled end
 local at=hull.CFrame
 local function disc(name,d,h,y,c,material)
  local p=piece(view,name,Vector3.new(h,d,d),c,Enum.PartType.Cylinder,material)
  p.CFrame=at*CFrame.new(0,y,0)*DISC
  return p
 end
 disc('Rim',3.3,.6,.25,Nap.GREY)
 disc('RimUnder',2.8,.24,-.12,Nap.GREY)
 disc('Recess',2.7,.06,.57,SOOT)
 local glow=disc('Glow',2.25,.07,.59,color,Enum.Material.Neon);glow.CastShadow=false
 disc('Lid',1.95,.09,.6,SOOT)
 local dome=piece(view,'Dome',Vector3.one*1.5,DOME,Enum.PartType.Ball)
 dome.CFrame=at*CFrame.new(0,.36,0)
 disc('Core',1.5,.7,-.55,SOOT)
 local legs={}
 for i=1,4 do
  local a=(i-.5)*math.pi/2
  local leg=piece(view,'Leg',Vector3.new(LEG.thick,LEG.len,LEG.w),PANEL)
  leg.CFrame=at*legFrame(a,LEG.folded)
  table.insert(legs,{part=leg,a=a})
 end
 if emitter and emitter~=hull then
  emitter.CFrame=at*CFrame.new(0,-.95,0);emitter.Transparency=1;emitter.CastShadow=false
 end
 return {color=color,body=hull,shell=dome,primary=color,accent=color,anim={},light={Brightness=0},u=Nap.SIZE,part=0,plain=true,
  legs=legs,open=0,openVel=0}
end
-- Every frame the drone is drawn by the renderer (not while it lies under
-- physics asleep): the legs spring toward open while it works, folded while
-- it flies, with a little clunk of overshoot either way.
function Nap.stepBody(look,state,dt)
 if not look or not look.legs then return end
 local want=Nap.WORKING[state] and 1 or 0
 local w,z=13,.5
 look.openVel+=((want-look.open)*w*w-look.openVel*2*z*w)*math.min(dt,1/30)
 look.open+=look.openVel*math.min(dt,1/30)
 if look.mesh then
  -- The core drops first, the panels follow (the overshoot past 1 is kept:
  -- a little clunk as they lock open).
  local kc,kp=math.min(1,ease01(look.open/.6)),ease01((look.open-.3)/.7)
  local base=look.body.CFrame*MESH.origin
  local drop=CFrame.new(0,-MESH.lift*kc,0)
  for _,c in ipairs(look.core) do c.part.CFrame=base*drop*c.off end
  for _,leg in ipairs(look.legs) do
   local h0=leg.u*MESH.hinge
   local h=leg.u*(MESH.hinge+MESH.out*kp)-Vector3.yAxis*MESH.lift*kc
   leg.part.CFrame=base*CFrame.new(h)*CFrame.fromAxisAngle(leg.u:Cross(Vector3.yAxis),MESH.swing*kp)*CFrame.new(-h0)*leg.off
  end
  return
 end
 local angle=LEG.folded+(LEG.open-LEG.folded)*look.open
 local at=look.body.CFrame
 for _,leg in ipairs(look.legs) do leg.part.CFrame=at*legFrame(leg.a,angle) end
end

local function play(audio,song,position,voice,d)
 if not (audio and audio.beeps) then return end
 if math.random()>(Nap.CHANCE[song] or 1) then return end
 -- (Callers pass different clocks; the fleet's gap keeps its own.)
 local clock=os.clock()
 if clock-lastAny<Nap.QUIET.fleet then return end
 if d and not Nap.FREE[song] and clock-(d.napBeepAt or -math.huge)<Nap.QUIET.drone then return end
 lastAny=clock
 if d then d.napBeepAt=clock end
 audio:beeps(position,Nap.SONGS[song],voice)
end

-- Beeps on the moments that matter (each with its own odds, see CHANCE).
local DIGGING={Mine=true,SpecialMine=true,Warmup=true}
function Nap.observe(d,source,state,now,audio)
 local previous=d.napSeen
 if previous==state then return end
 d.napSeen=state
 if previous==nil then d.napRestSince=RESTING[state] and now or nil;return end
 local hull=d.view.PrimaryPart;if not hull then return end
 local voice=Nap.voice(source)
 local at=hull.Position
 if state=='Drowsy' then play(audio,'drowsy',at,voice,d)
 elseif state=='Wake' then
  -- Tucked in by someone passing by (Server scene.tuckIn): a happy trill.
  local tucked=source:GetAttribute('TuckedAt')
  play(audio,type(tucked)=='number' and workspace:GetServerTimeNow()-tucked<3 and 'chirp' or 'wake',at,voice,d)
 elseif RESTING[previous] and not RESTING[state] then
  -- Off to work after a real rest (not every rock it picks).
  if not Nap.ASLEEP[previous] and now-(d.napRestSince or 0)>1.5 then play(audio,'work',at,voice,d) end
  d.napWorkSince=now;d.napRestSince=nil
 elseif not RESTING[previous] and RESTING[state] then
  if state=='Follow' and now-(d.napWorkSince or now)>4 then play(audio,'done',at,voice,d) end
  d.napRestSince=now
 elseif DIGGING[state] and not DIGGING[previous] then play(audio,'dig',at,voice,d)
 elseif DIGGING[previous] and not DIGGING[state] then play(audio,'dug',at,voice,d)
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
 local at=hull.Position-Vector3.yAxis*hull.Size.Y*.5
 if audio and audio.play then
  audio:play('metal_land',at,{level=.7+.3*k,pitch=.8+.06*k})
  audio:play('stone_land',at,{level=.5+.3*k,pitch=.6+.05*k})
  audio:play('gravel_step',at,{level=.6+.3*k,pitch=.55})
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

-- Personality (owner, Nov 29: "just give them more personality! ... they
-- should behave like weird cute abstract animals"). It was a hop, two hops,
-- a chirp with a bounce, a head tilt and a twirl, each a fixed curve.
-- Owner, Dec 4 night: "for drone idles remove the weird jarring animations.
-- give them more ones where they just spin. for this spinning use velocity
-- so that they spin and continue spinning for a while. make it sort of
-- random with a chance to get one when an idle drone starts spinning faster
-- and faster and then it stops and slowly stops with stars over its head to
-- signify its dizzy".
-- Now every drone has a spin speed of its own that only drag takes away:
--  * now and then, idle with you, it gets a push (SPIN.kick rad/s, either
--    way) and turns on and on, slowing over a few seconds;
--  * sometimes (SPIN.dizzy) it winds itself up instead: faster and faster
--    for SPIN.wind seconds up to SPIN.top, then lets go and coasts down
--    slowly, wobbling, with stars circling over it until it is nearly still.
-- Waking from a nap it gives itself one push (it was a dog's shake).
-- All drawn only: a turn on the pose, never where the drone really is.
Nap.SPIN={gap={4,13},kick={4,10},drag=.6,dizzy=.2,wind=2.4,top=30,dizzyDrag=.75,clear=1.1,wobble=.2,stars=3}
local CALM={Follow=true,Idle=true,Waiting=true}
local function nextGap() return Nap.SPIN.gap[1]+math.random()*(Nap.SPIN.gap[2]-Nap.SPIN.gap[1]) end
-- Stars circling over a dizzy drone's head (a BillboardGui on its hull).
local function stars(hull)
 local gui=Instance.new('BillboardGui');gui.Name='DizzyStars';gui.Size=UDim2.fromScale(4.4,1.6);gui.StudsOffsetWorldSpace=Vector3.new(0,2.6,0)
 gui.LightInfluence=0;gui.AlwaysOnTop=false;gui.ResetOnSpawn=false;gui.Adornee=hull
 local list={}
 for i=1,Nap.SPIN.stars do
  local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.AnchorPoint=Vector2.new(.5,.5);t.Size=UDim2.fromScale(.26,.7)
  t.Font=Enum.Font.BuilderSansExtraBold;t.Text='★';t.TextScaled=true;t.TextColor3=Color3.fromRGB(255,214,84)
  local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(20,22,30);stroke.Thickness=2;stroke.Parent=t
  t.Parent=gui;list[i]=t
 end
 gui.Parent=hull
 return {gui=gui,list=list}
end
local function quirk(d,source,state,pose,now,audio)
 local S=Nap.SPIN
 local sp=d.spin
 if not sp then sp={a=0,v=0,at=now};d.spin=sp end
 local dt=math.clamp(now-sp.at,0,.1);sp.at=now
 local hull=d.view and d.view.PrimaryPart
 local working=Nap.WORKING[state]
 if working then
  -- at work it squares up fast and stops
  sp.mode=nil;sp.v*=math.exp(-dt*8)
 elseif sp.mode=='wind' then
  -- faster and faster
  local u=math.clamp((now-sp.windAt)/S.wind,0,1)
  sp.v=sp.dir*(sp.v0+(S.top-sp.v0)*u*u)
  if u>=1 then sp.mode='dizzy' end
 else
  sp.v*=math.exp(-dt*(sp.mode=='dizzy' and S.dizzyDrag or S.drag))
  if sp.mode=='dizzy' and math.abs(sp.v)<S.clear then sp.mode=nil;sp.fadeAt=now end
  if not sp.mode and CALM[state] then
   sp.next=sp.next or now+math.random()*S.gap[2]
   if now>=sp.next then
    sp.next=now+nextGap()
    sp.dir=math.random()<.5 and -1 or 1
    if math.random()<S.dizzy then
     sp.mode='wind';sp.windAt=now;sp.v0=math.abs(sp.v);sp.next=now+S.wind+nextGap()+6
     if hull then play(audio,'chirp',hull.Position,Nap.voice(source),d) end
    else
     sp.v+=sp.dir*(S.kick[1]+math.random()*(S.kick[2]-S.kick[1]))
    end
   end
  end
 end
 sp.a+=sp.v*dt
 -- nearly still: it turns the rest of the way back to where it faces
 if not sp.mode and math.abs(sp.v)<.6 then
  local q=math.pi*2
  local off=(sp.a+q/2)%q-q/2
  sp.a-=off*math.min(1,dt*1.6)
 end
 -- the stars: on while it is dizzy, fading out after
 local dizzy=sp.mode=='dizzy'
 local fade=dizzy and 0 or sp.fadeAt and math.clamp((now-sp.fadeAt)/.8,0,1) or 1
 if fade<1 and hull and not working then
  if not sp.stars or sp.stars.gui.Parent~=hull then
   if sp.stars then sp.stars.gui:Destroy() end
   sp.stars=stars(hull)
  end
  local n=#sp.stars.list
  for i,t in ipairs(sp.stars.list) do
   local a=now*4.2+i/n*math.pi*2
   -- a flat ring seen from the side: across, and nearer / farther by size
   local depth=math.sin(a)
   t.Position=UDim2.fromScale(.5+.36*math.cos(a),.5+.16*depth)
   t.Size=UDim2.fromScale(.26*(1+.22*depth),.7*(1+.22*depth))
   t.ZIndex=depth>0 and 2 or 1
   t.TextTransparency=fade
   local stroke=t:FindFirstChildOfClass('UIStroke');if stroke then stroke.Transparency=fade end
  end
 elseif sp.stars then
  sp.stars.gui:Destroy();sp.stars=nil;sp.fadeAt=nil
 end
 if math.abs(sp.v)<.01 and math.abs((sp.a+math.pi)%(math.pi*2)-math.pi)<.002 and not dizzy then return pose end
 -- dizzy: it wobbles as it coasts down
 local w=dizzy and S.wobble*math.clamp(math.abs(sp.v)/10,.35,1) or 0
 return pose*CFrame.Angles(w*math.sin(now*5.3),sp.a,w*math.cos(now*4.1))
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
   if not nap.landed and (nap.vy or 0)<-5 and vy>(nap.vy or 0)*.35 then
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
    play(audio,'sleep',hull.Position,Nap.voice(source),d)
   end
  elseif now>=nap.nextZ then
   nap.count+=1;nap.nextZ=now+1.25
   -- (No z's: asleep it only shows its battery filling, DroneStatus;
   -- owner, Nov 29: "they dont have a unique icon".)
   play(audio,'snore',hull.Position,Nap.voice(source),d)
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
  -- Shake off the nap, most of the time.
  -- (a push to shake off the nap, most of the time: it spins it off)
  if nap.waking and math.random()<.75 then
   local sp=d.spin or {a=0,v=0,at=now};d.spin=sp
   sp.v+=(math.random()<.5 and -1 or 1)*Nap.SPIN.kick[2];sp.next=now+nextGap()
   play(audio,'shake',hull.Position,Nap.voice(source),d)
  end
  return CFrame.new(hull.Position)*CFrame.Angles(0,d.yaw or 0,0),false
 end
 if state=='Drowsy' then
  -- Sleepy: a slow sway and a droop as it drifts down.
  return visiblePose*CFrame.Angles(math.sin(now*1.6)*.1,0,math.sin(now*1.15)*.17),false
 end
 return quirk(d,source,state,visiblePose,now,audio),false
end

return Nap
