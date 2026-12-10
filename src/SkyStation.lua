-- The sky station's way down and back up (owner, Dec 3: "the hub will now be
-- a spacestation in the upper atmosphere ... the middle is a hollow hole
-- where you drop down and land. you can then get extracted back up").
-- The station itself is authored (Map.SkyStation; the hub pad, the plot ring
-- and the stands lifted DigCube.STATION.y). This module is the two trips:
--  * down: press the prompt on the glass hatch in the middle (S.mountHatch) and fall: freefall, then a parachute you
--    steer (S.fall below).
--  * up: extraction pads on the ground (DigCube.EXTRACT, owner's pick). Hold
--    a pad's prompt for `hold` seconds; its light column brightens, then you are set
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
-- (Dec 3, third pass: "you should not have to stand and wait for it to light
-- up ... the camera should go up as you teleport up, not after": stepping on
-- the pad is the lift. `glow` is the half second your parts catch in; the
-- camera leaves at `cam` and climbs for `rise`, so it is already moving when
-- you go.)
-- (Seventh pass: "make the whole animation overall longer and have the
-- screen shake as it goes upwards and make the camera animation shorter in
-- terms of distance travelled ... after it switches to the top. there
-- should be no player, and then the player appears like a second after":
-- n 150 -> 40, a longer build and climb, and you land `appear` seconds after
-- the camera's jump.)
-- (Eighth pass: "camera is off sync -- it rises before the player launches
-- ... instead of being a tilt, the camera should literally just move up ...
-- only one camera shake": cam = glow, so the camera leaves on the launch
-- itself; it only moves straight up, no tilt; one shake, at the launch.)
-- (Owner, Dec 8: "after you are done charging up, the player begins to
-- float upwards and also spin on random axes slowly gain speed. as they
-- float up at a constant rate and spin faster, random body parts do the
-- glow animation and teleport up. at the top can be the same". `glow` is
-- now the float, 1.1 -> 2.8: S.FLOAT.)
S.LIFT={glow=2.8,cam=2.8,rise=3.4,n=40,appear=1}
-- The float before you go (S.liftFx): you rise `rise` studs a second (up to
-- speed over `ease`), tumbling about two random axes at `spin0` radians a
-- second, winding up to `spin1` by the end. From `first` seconds your parts
-- catch one at a time in a random order; each glows for about `catch`
-- seconds, then zips up the column on its own, each with a note a little
-- higher than the last (`pitch0` to `pitch1`).
S.FLOP={shoulder=1.1,hip=.8,neck=.45,waist=.35,elbow=.6,knee=.6,wrist=.4,ankle=.3}
S.FLOAT={rise=3.2,ease=.35,spin0=.5,spin1=13,first=.4,catch=.55,pitch0=.9,pitch1=2.1}
S.DRAIN=2 -- let go of the key and the charge ring drains this many times faster than it filled (S.padGlow)
-- (Owner, Dec 6: "make the teleporters use a prompt you hold for, and not
-- standing which is stupid". A pad is a hold prompt now (S.mount, S.step).
-- Gone with standing: the grace after a drop, the stand-still rule and the
-- intro's dead pads, which only guarded against lifts nobody asked for.)
-- The charge ring (S.padGlow): SEGS lit blocks round the pad's rim, filling
-- as you hold its prompt; each one that lights ticks a little higher.
S.CHARGE={segs=20,inset=1.1,width=.7,tickEvery=2}
-- The crew's drop after you land (Server scene.crewCatchUp, Client): from
-- `height` over its spot, `fall` seconds down, `rest` on the ground.
-- (Owner, Dec 4: "when you drop down your drones should land with louder noise,
-- further apart, faster, more impactful, larger radius, and more spaced out
-- timing, and also wait a random amount before waking up": from higher and in
-- less time; spots `near` to `far` studs round you and at least `apart` from
-- each other; `gap` seconds between one landing and the next; each lies where
-- it hit for its own time within `rest` before it shakes off and flies.)
-- (Owner, Dec 4 night: "drones that drop should have more screenshake and
-- also get lodged in the ground": `beat` weighs the camera beat of your own
-- crew's landings (2.6 before); each lies `lodge` studs sunk into the ground
-- where it hit and works itself free in the shimmy before it flies.)
S.DROP={height=120,fall=.3,near=9,far=30,apart=8,first=.35,gap={.25,.75},rest={.7,2.9},lodge=1.3,beat=5.5}
-- Paragliders (owner, Dec 8: "there should be an upgrade that is
-- paragliders for drones. self explanatory but still pretty funny"; the
-- Basic Shop's Paragliders, Shops 'glide1'). With them your crew does not
-- slam down after you land (S.DROP): each drone comes in on a little
-- paraglider of its own, from high up off to one side, weaving and swinging
-- under its wing, flares, sets down soft and flies on almost at once. A
-- glide takes `time` seconds from `height` studs over its spot and `out`
-- studs off it, weaving `weave` studs side to side; the wing swings `swing`
-- radians under it; the drone rests `rest` seconds; the wing is `span` across.
S.GLIDE={time=3.4,height=58,out=30,weave=8,swing=.3,rest=.35,span=5.6}
-- Where a gliding drone is `t` seconds into its glide down to `to` (`seed`
-- picks the side it comes from), and how far along it is (u, 1 = down).
-- Before its turn (t < 0) it is still coming in, farther up the same line.
function S.glidePath(to,t,seed)
 local G=S.GLIDE
 local u=math.clamp(t/G.time,-1.2,1)
 local a=(seed or 0)*2.39996
 local dir=Vector3.new(math.cos(a),0,math.sin(a))
 local side=Vector3.new(-dir.Z,0,dir.X)
 local k=1-u
 return to+Vector3.yAxis*(G.height*k^1.35)+dir*(G.out*k^1.15)+side*(G.weave*math.sin(u*math.pi*1.6)*k),u
end
-- How long a drop takes to reach the ground (a glide or the plain fall).
function S.dropFall(q) return q and q.glide and S.GLIDE.time or S.DROP.fall end
-- One landing of a batch (batch: a table kept per player): x, z, when it starts
-- to fall, how long it lies there.
function S.dropPlan(batch,pos,now)
 local DR=S.DROP
 if not batch.at or now-batch.at>8 then batch.spots={};batch.next=now+DR.first end
 batch.at=now
 local x,z
 for try=1,14 do
  local a=math.random()*math.pi*2
  local r=DR.near+math.sqrt(math.random())*(DR.far-DR.near)
  x,z=pos.X+math.cos(a)*r,pos.Z+math.sin(a)*r
  local clear=true
  for _,s in ipairs(batch.spots) do
   if (s.X-x)^2+(s.Y-z)^2<DR.apart*DR.apart then clear=false;break end
  end
  if clear then break end
 end
 table.insert(batch.spots,Vector2.new(x,z))
 local at=math.max(batch.next,now+.2)
 batch.next=at+DR.gap[1]+math.random()*(DR.gap[2]-DR.gap[1])
 return x,z,at,DR.rest[1]+math.random()*(DR.rest[2]-DR.rest[1])
end
local MINT=Color3.fromRGB(120,232,164) -- go (Flat.VIVID green)
local PAD=Color3.fromRGB(150,152,156)

local function part(parent,name,size,cf,color,material)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end

-- A star ray's transparency: `t` at the centre, gone by the tip.
function S.padRayFade(t)
 return NumberSequence.new({NumberSequenceKeypoint.new(0,t),NumberSequenceKeypoint.new(.35,t+(1-t)*.55),NumberSequenceKeypoint.new(1,1)})
end
-- The star over a pad: its centre `y` over the pad, tips `up` and `side`
-- studs out, each ray `width` at the centre.
-- (Sixth pass, owner: "should be a LOT more subtle ... make them look
-- better": a third the size, hair-thin rays that fade out along their length
-- (`ray`: how clear at the centre), a small soft core, a thinner beam.
-- Looked up: a diffraction spike's length follows how bright the light
-- arrives, so the same lamp nearer shows longer spikes: `near` is the size
-- gain at 150 studs over the size at 600 and beyond.)
-- (Owner, Dec 4: "the teleport pads glowing ball is not where the lens
-- flare is coming from": the star's centre was 11 over the pad's middle
-- mark and the ball 5 over the pad. `y` is now the ball's own height over
-- that mark, and S.padGlow keeps the star's centre and its soft core on
-- the ball as it bobs.)
S.PAD_STAR={y=4.4,up=8,side=5,width=.7,ray=.3,core=3.2,near=1.45}
-- A pad beam's transparency along its length: clear at its foot, in over
-- the first twentieth, thinning out to nothing at the station.
-- The middle pad and the ones you open later (S.mount; owner, Dec 4).
S.PAD_MAIN={star=1.7,lamp=2.8,post=5,wide=1.8,out=3.4,range=44,bright=6,halo=12,beam=2.2}
S.PAD_LATER={star=.7,lamp=1.3,post=2.4,wide=1,out=2,range=18,bright=3,halo=5,beam=.7}
function S.padBeamFade(t)
 return NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.05,t),NumberSequenceKeypoint.new(.6,t+(1-t)*.35),NumberSequenceKeypoint.new(1,1)})
end
-- Server: build the pads (a grey disc with a small lamp in it, and a beam
-- with a flare at its foot that you see from far off and from the deck).
-- Map.ExtractPads.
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
  -- (Owner, Dec 4: "differentiate the main teleport pad where you drop down. it
  -- should look more prominent": the middle pad stands on a wide dark base with a
  -- lit mint ring round the disc, its post is taller, its ball, light, star and
  -- beam larger. The pads you open later are the small ones: a lower ball, a
  -- smaller star, a thinner beam.)
  local main=i==1
  local K=main and S.PAD_MAIN or S.PAD_LATER
  m:SetAttribute('Main',main);m:SetAttribute('Star',K.star);m:SetAttribute('Lamp',K.lamp);m:SetAttribute('Hold',E.hold or 0)
  -- (Dec 8: a zone's pad, bought at the shops in zone order. `Ore` is the
  -- zone (DigCube.ORES); S.padGlow darkens it for whoever has not bought it.)
  if site[3] then m:SetAttribute('Ore',site[3]);m:SetAttribute('Zone',D.ORES[site[3]] and D.ORES[site[3]].name or '') end
  local disc=part(m,'Disc',Vector3.new(.44,E.r*2,E.r*2),CFrame.new(x,top+.2,z)*CFrame.Angles(0,0,math.pi/2),PAD)
  disc.Shape=Enum.PartType.Cylinder;disc.CanCollide=true
  -- (Owner, Dec 6: "make the teleporters use a prompt you hold for, and not
  -- standing which is stupid": a hold prompt on the pad. S.step lifts whoever
  -- finished the hold; S.padGlow fills the ring while you hold.)
  local prompt=Instance.new('ProximityPrompt');prompt.Name='LiftPad';prompt.ActionText='Hold to go up';prompt.ObjectText='Teleporter'
  -- (Playtest, Dec 6: from E.r+4 the middle pad's prompt reached the ground
  -- sell counter's and E went to whichever you faced. On the disc, or just off it.)
  prompt.HoldDuration=math.max(.2,E.hold or 1.5);prompt.MaxActivationDistance=E.r+1.5;prompt.RequiresLineOfSight=false
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.Parent=disc
  prompt.Triggered:Connect(function(player) S.asked[player]=i end)
  if main then
   local base=part(m,'Base',Vector3.new(.2,(E.r+5)*2,(E.r+5)*2),CFrame.new(x,top+.1,z)*CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(58,62,70))
   base.Shape=Enum.PartType.Cylinder;base.CanCollide=true
   local ring=part(m,'Ring',Vector3.new(.3,(E.r+1.4)*2,(E.r+1.4)*2),CFrame.new(x,top+.15,z)*CFrame.Angles(0,0,math.pi/2),MINT,Enum.Material.Neon)
   ring.Shape=Enum.PartType.Cylinder;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false;ring.CastShadow=false
  end
  -- (Dec 3, third pass: "those cylinders should not even be a thing. instead
  -- there should be beams with the pointy lens flare at the bottom. and when
  -- you get closer, those fade, revealing the pad (no cylinder around it)
  -- and also a tiny circular light that is the source of the beam": the
  -- mint ring and the wide column are gone. S.padGlow fades Glow, Core and
  -- Flare by how far your camera is.)
  -- (Seventh pass: "make sure that the glowing sphere i described is present
  -- to justify the light source": a ball of light sitting in the middle of
  -- the pad, there at every distance. It swells while you stand on the pad:
  -- S.padGlow, MA_Lift.)
  -- (Eighth pass: "make the ball ... to the side floating above a little
  -- rectangle post and ACTUALLY emitting light": a short post at the pad's
  -- edge, the ball floating over it (it bobs: S.padGlow), a strong light,
  -- and a soft halo sprite so it glows where lights are not drawn. The star
  -- and beam stand over the ball: it is their source.)
  local out=Vector3.new(x,0,z)
  out=out.Magnitude>1 and out.Unit or Vector3.xAxis
  local px,pz=x+out.X*(E.r+K.out),z+out.Z*(E.r+K.out)
  local PH=K.post
  local post=part(m,'Post',Vector3.new(K.wide,PH,K.wide),CFrame.new(px,top+PH/2,pz),Color3.fromRGB(92,96,104))
  post.CanCollide=true
  local cap=part(m,'PostCap',Vector3.new(K.wide+.3,.25,K.wide+.3),CFrame.new(px,top+PH+.12,pz),MINT,Enum.Material.Neon)
  cap.CanCollide=false;cap.CanQuery=false;cap.CanTouch=false;cap.CastShadow=false
  local lamp=part(m,'Lamp',Vector3.one*K.lamp,CFrame.new(px,top+PH+1.2+K.lamp*.5,pz),Color3.fromRGB(214,255,232),Enum.Material.Neon)
  lamp.Shape=Enum.PartType.Ball;lamp.CanCollide=false;lamp.CanQuery=false;lamp.CanTouch=false;lamp.CastShadow=false
  lamp:SetAttribute('Rest',lamp.Position)
  local glow=Instance.new('PointLight');glow.Color=MINT;glow.Range=K.range;glow.Brightness=K.bright;glow.Shadows=false;glow.Parent=lamp
  local halo=Instance.new('BillboardGui');halo.Name='Halo';halo.Size=UDim2.fromScale(K.halo,K.halo);halo.LightInfluence=0;halo.ResetOnSpawn=false
  local soft=Instance.new('ImageLabel');soft.BackgroundTransparency=1;soft.Size=UDim2.fromScale(1,1)
  soft.Image='rbxasset://textures/ui/AvatarExperience/glowLight.png';soft.ImageColor3=MINT;soft.ImageTransparency=.45;soft.Parent=halo
  halo.Parent=lamp
  local h=D.STATION.y-top-8
  local base=part(m,'BeamBase',Vector3.new(.2,.2,.2),CFrame.new(px,top+.6,pz),MINT)
  base.Transparency=1;base.CanCollide=false;base.CanQuery=false;base.CanTouch=false;base.CastShadow=false
  -- (Dec 3, fourth pass: "there should be the star (the laser drilling
  -- star not that one) and it should be ABOVE the ground not in it ... the
  -- beam should be much thinner and start above the star with a fade in.
  -- more like other games": the drilling beams' four-point star image
  -- (Presentation MINING_STAR) floats STAR_Y over the pad; a thin beam fades
  -- in from above it.)
  -- (13 studs across was a dot from 200 studs and a .5 beam did not show.)
  -- (Fifth pass: "do a custom star with triangular beams instead. and make
  -- sure the stars are level. also make them twinkle in the distance ... a
  -- distant horizon flicker -- subtle": the star is four camera-facing
  -- Beams, each a triangle from the centre to a tip (wide at the centre,
  -- nothing at the tip). S.padGlow keeps the side tips along your camera's
  -- right, so it is always level and never edge on, and gives it its
  -- twinkle.)
  local STAR_Y,UP,SIDE=S.PAD_STAR.y,S.PAD_STAR.up,S.PAD_STAR.side
  local a0=Instance.new('Attachment');a0.Name='Foot';a0.Position=Vector3.new(0,STAR_Y+UP+2,0);a0.Parent=base
  local a1=Instance.new('Attachment');a1.Name='Head';a1.Position=Vector3.new(0,h,0);a1.Parent=base
  for _,b in ipairs({{'Glow',1.3,MINT,.88},{'Core',.4,Color3.fromRGB(226,255,238),.3}}) do
   local beam=Instance.new('Beam');beam.Name=b[1];beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.Segments=20 -- (one segment only reads the ends, both clear: no beam)
   beam.Width0=b[2]*K.beam;beam.Width1=b[2]*.5*K.beam;beam.Color=ColorSequence.new(b[3]);beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=2
   beam:SetAttribute('Base',b[4])
   beam.Transparency=S.padBeamFade(b[4])
   beam.Parent=base
  end
  local centre=Instance.new('Attachment');centre.Name='StarCentre';centre.Position=Vector3.new(0,STAR_Y,0);centre.Parent=base
  local bb=Instance.new('BillboardGui');bb.Name='Core';bb.Size=UDim2.fromScale(S.PAD_STAR.core*K.star,S.PAD_STAR.core*K.star);bb.StudsOffsetWorldSpace=Vector3.new(0,STAR_Y,0)
  bb.LightInfluence=0;bb.ResetOnSpawn=false
  local dot=Instance.new('ImageLabel');dot.Name='Fade';dot.BackgroundTransparency=1;dot.Size=UDim2.fromScale(1,1)
  dot.Image='rbxasset://textures/ui/AvatarExperience/glowLight.png';dot.ImageColor3=Color3.fromRGB(232,255,242);dot.ImageTransparency=.35;dot.Parent=bb
  bb.Parent=base
  for i,off in ipairs({Vector3.new(0,UP,0),Vector3.new(0,-UP,0),Vector3.new(SIDE,0,0),Vector3.new(-SIDE,0,0)}) do
   local tip=Instance.new('Attachment');tip.Name='StarTip'..i;tip.Position=centre.Position+off;tip.Parent=base
   local ray=Instance.new('Beam');ray.Name='Star'..i;ray.Attachment0=centre;ray.Attachment1=tip;ray.FaceCamera=true;ray.Segments=8
   ray.Width0=S.PAD_STAR.width*K.star;ray.Width1=0;ray.Color=ColorSequence.new(Color3.fromRGB(232,255,242));ray.LightEmission=1;ray.LightInfluence=0;ray.Brightness=1.6
   ray.Transparency=S.padRayFade(S.PAD_STAR.ray);ray:SetAttribute('Star',i)
   ray.Parent=base
  end
  m.PrimaryPart=disc
  m.Parent=folder
 end
 folder.Parent=map
 S.mountHatch(D,map)
 return folder
end

-- The way down (owner, Dec 6: "the hole should be smaller and plugged with a
-- glass cylinder. you press a prompt to drop and then you fall through"; Dec
-- 8: "make the whole you drop through, the inner area also glass"). The old
-- hole (D.STATION.hole) is closed by one glass disc, out to the lip's lit
-- edge, the same glass as the floor round it (MainRing.GlassFloor, one part
-- since tools/studio_station_glass.lua): one part, so no seams to shimmer
-- (it was a dark floor in twenty pieces, a glass plug and a lit rim a hair
-- under its top). Since Dec 8 ("make the floor drop ring smaller. the
-- circle is too big") the hole is r 8, not 21 (D.STATION.hole; the lip, its
-- lit edge and the collar under it shrank with it, tools/
-- studio_station_hole.lua). The press prompt sits on it and reaches `reach`
-- past the hole, so you can press it from the lip. Pressing it opens the
-- glass for you alone (S.fall: a step in to `step` inside the edge, your own
-- copy hidden and not colliding for `open` seconds) and the disc falls away
-- under you (S.HATCH_FALL) and you fall after it. Map.DropHatch.
S.HATCH={reach=4,step=2,thick=1,edge=.4,open=2.5}
-- The hatch falls (owner, Dec 8: "animate it disspearing when you drop. just
-- have it fall down, thats funny"): your own copy of the disc drops out from
-- under you, faster than you fall (`accel`, studs/s^2; freefall is 300), so
-- you watch it go; it tips over and tumbles end over end (`spin`, rad/s once
-- it is going; `tip` s to get there) and drifts a little to one side
-- (`drift`, studs/s), gone into the white after `life` s. A low glass clunk
-- as it lets go, a whoosh as it goes.
S.HATCH_FALL={accel=430,spin=11,tip=.35,drift=6,life=2}
S.HATCH_GLASS={color=Color3.fromRGB(196,222,242),transparency=.5,reflectance=.08}
function S.mountHatch(D,map)
 local old=map:FindFirstChild('DropHatch')
 if old then old:Destroy() end
 local H,G=S.HATCH,S.HATCH_GLASS
 local m=Instance.new('Model');m.Name='DropHatch'
 local y=D.STATION.y-.05 -- the glass floor's top
 local across=(D.STATION.hole+H.edge)*2
 local glass=part(m,'Glass',Vector3.new(H.thick,across,across),CFrame.new(0,y-H.thick/2,0)*CFrame.Angles(0,0,math.pi/2),G.color,Enum.Material.Glass)
 glass.Shape=Enum.PartType.Cylinder;glass.Transparency=G.transparency;glass.Reflectance=G.reflectance
 glass.CanCollide=true;glass.CastShadow=false;glass:SetAttribute('NoStuds',true)
 local prompt=Instance.new('ProximityPrompt');prompt.Name='DropHatch';prompt.ActionText='Drop';prompt.ObjectText='Hatch'
 prompt.HoldDuration=0;prompt.MaxActivationDistance=D.STATION.hole+H.reach;prompt.RequiresLineOfSight=false
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.Parent=glass
 m.PrimaryPart=glass
 m.Parent=map
 return m
end

-- Where a lift sets you down: on the glass by the hole, facing in. (Until
-- Dec 8 anywhere round the hole, facing out. Since the hub became a
-- courtyard round the hatch, open toward the spawn (ShopStands Stands.PLACE),
-- you land on that open side, by the spawn, facing the shop row, so every
-- arrival shows the whole hub the same way.) `angle`: the open side's
-- middle (degrees from +X toward +Z); `spread` either way of it; `look`:
-- the point you face (the shop row's middle).
S.ARRIVE={angle=90,spread=35,look=Vector3.new(0,0,-40)}
function S.arrival(D,R)
 local A=S.ARRIVE
 local u=R and R:NextNumber(-1,1) or math.random()*2-1
 local a=math.rad(A.angle+A.spread*u)
 local r=D.STATION.arrive
 local at=Vector3.new(math.cos(a)*r,D.STATION.y+3,math.sin(a)*r)
 return CFrame.lookAt(at,Vector3.new(A.look.X,at.Y,A.look.Z))
end

-- Server, every zone tick: lift each player who finished a pad's hold
-- prompt (S.asked, set by the prompt made in S.mount). ctx.root(p) is the
-- character root, ctx.onLift(p, from, to).
-- (Before Dec 6 a pad charged while you stood still on it, with a grace
-- after a drop and none during the intro's first steps: all of that guarded
-- against lifts nobody asked for. A held key is asked for.)
local R=Random.new()
S.asked=setmetatable({},{__mode='k'}) -- [Player] = pad index
function S.step(D,ctx,players,dt)
 local E=D.EXTRACT
 for _,p in pairs(players) do
  local want=S.asked[p.player]
  if want then
   S.asked[p.player]=nil
   local hr=ctx.root(p)
   local site=E.sites[want]
   local near=false
   if hr and site and not p.leaving and not p.lifting then
    local pos=hr.Position
    local dx,dz=pos.X-site[1],pos.Z-site[2]
    local reach=E.r+10
    near=math.abs(pos.Y-D.GROUND)<12 and dx*dx+dz*dz<reach*reach
    -- (Dec 8: a zone's pad lifts only whoever bought its teleporter.)
    if near and site[3] and ctx.padOpen and not ctx.padOpen(p,site[3]) then near=false end
   end
   if near and hr then
    -- Held where you stand through the glow (S.liftFx draws it for everyone),
    -- then set down on the deck; let go once the camera has arrived.
    local from=hr.Position
    local to=S.arrival(D,R)
    local ch=p.player.Character
    local L=S.LIFT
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
    task.delay(L.cam+L.rise*.5+L.appear+1.6,function()
     p.lifting=nil
     if hr.Parent then hr.Anchored=false;hr.AssemblyLinearVelocity=Vector3.zero end
    end)
   end
  end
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
-- The drop starts in white (owner, Dec 6: "just make it fade to white for a
-- while as it loads teh ground, and then you fall down"; later "the player
-- should not slow down nor should it fade out instantly, give it some
-- time"). From the press on the hatch the screen goes white over `fadeIn`
-- while you fall at full speed; it stays while the ground streams in and the
-- dig field builds round where you will land (at least `hold` seconds, never
-- more than `max` from the press) and the sky becomes the day sky; then it
-- clears slowly over `fadeOut`.
S.WHITE={fadeIn=.8,hold=.5,max=2.2,fadeOut=1.3}
-- The camera's weight in the fall (owner, Dec 4 later: "when falling the
-- camera should lag behind a bit, and when the parachute is deployed the
-- camera slows much less than the player so the player gets closer to the
-- camera"). The camera has a fall speed of its own that only follows yours
-- at `follow` (1/s; `chuteFollow` once the canopy is open). The gap between
-- the two speeds, times `gain`, moves it along its view line: back behind
-- you as you speed up, in toward you when the canopy stops you and it keeps
-- coming; `spring` eases it back. `lag`: the farthest back it drifts,
-- studs; `near`: the share of its distance it may close in.
-- (Dec 4 night, "the camera thing is BAD. it gets too close to the player
-- too soon": the first numbers closed the whole gap in a tenth of a second.
-- `chuteGain` is small now, so it drifts in over a second or more, never past
-- `near` (.62 -> .38), and eases back out slowly under the canopy.)
S.CAM={follow=3.2,chuteFollow=.6,gain=.3,chuteGain=.028,spring=1.3,chuteSpring=.45,lag=22,near=.38}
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

-- Client: a drone's paraglider (S.GLIDE). A small arch of seven panels, in
-- the drone's colour and white, a lit leading edge, three pairs of lines
-- down to the drone's top. Anchored and posed every frame (S.posePara);
-- S.stowPara folds it away. Made for a crew drone (Client) and an
-- automation drone (HelperView) alike.
function S.paraglider(parent,color)
 local G=S.GLIDE
 local m=Instance.new('Model');m.Name='Paraglider'
 local function block(name,size,c,material)
  local b=Instance.new('Part');b.Name=name;b.Size=size;b.Color=c;b.Material=material or Enum.Material.SmoothPlastic
  b.Anchored=true;b.CanCollide=false;b.CanQuery=false;b.CanTouch=false;b.CastShadow=false
  b.TopSurface=Enum.SurfaceType.Smooth;b.BottomSurface=Enum.SurfaceType.Smooth;b:SetAttribute('NoStuds',true)
  b.Parent=m
  return b
 end
 local N=7
 local R=G.span*.62
 local w=G.span/N*1.1
 local panels={}
 for i=1,N do
  local k=i-(N+1)/2
  local a=math.rad(k*15)
  local p=block('Wing',Vector3.new(w,.14,1.8),i%2==0 and Color3.fromRGB(246,246,250) or color)
  local edge=block('Edge',Vector3.new(w,.18,.18),color:Lerp(Color3.new(1,1,1),.55),Enum.Material.Neon)
  panels[i]={part=p,edge=edge,at=Vector3.new(math.sin(a)*R,math.cos(a)*R-R,0),turn=CFrame.Angles(0,0,-a)}
 end
 local harness=block('Harness',Vector3.new(.2,.2,.2),color);harness.Transparency=1
 local hip=Instance.new('Attachment');hip.Parent=harness
 for _,i in ipairs({1,4,7}) do
  for _,z in ipairs({-.7,.7}) do
   local a=Instance.new('Attachment');a.Position=Vector3.new(0,-.07,z);a.Parent=panels[i].part
   local beam=Instance.new('Beam');beam.Attachment0=a;beam.Attachment1=hip;beam.Width0=.05;beam.Width1=.05
   beam.Color=ColorSequence.new(Color3.fromRGB(236,238,244));beam.FaceCamera=true;beam.Segments=1;beam.Parent=m
  end
 end
 m.Parent=parent
 return {model=m,panels=panels,harness=harness}
end
-- base: the drone's middle, facing the way it glides. The wing rides on its
-- lines over the drone, swung `swing` radians about the line of travel and
-- nosed down a little; `open` (0 to 1) spreads it from a bunched heap.
function S.posePara(rec,base,swing,open)
 if not rec or not rec.model.Parent then return end
 local spread=math.max(open,.08)
 local wing=base*CFrame.Angles(0,0,swing)*CFrame.new(0,2.6+1.4*open,0)*CFrame.Angles(math.rad(-9),0,0)
 for _,pn in ipairs(rec.panels) do
  local cf=wing*CFrame.new(pn.at*spread)*pn.turn
  pn.part.CFrame=cf;pn.edge.CFrame=cf*CFrame.new(0,0,-.9)
 end
 rec.harness.CFrame=base*CFrame.new(0,.75,0)
end
-- Down: the wing sags over the drone and fades, then it is gone.
function S.stowPara(rec)
 if not rec or rec.stowed then return end
 rec.stowed=true
 local Tw=game:GetService('TweenService')
 for _,pn in ipairs(rec.panels) do
  for _,b in ipairs({pn.part,pn.edge}) do
   if b.Parent then
    Tw:Create(b,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=b.CFrame*CFrame.new(0,-2.2,.6)*CFrame.Angles(math.rad(50),0,0),Transparency=1}):Play()
   end
  end
 end
 for _,x in ipairs(rec.model:GetDescendants()) do if x:IsA('Beam') then x.Enabled=false end end
 game:GetService('Debris'):AddItem(rec.model,.6)
end

function S.fall(D,player,audio)
 local camera=workspace.CurrentCamera
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local state='none'
 local baseFov=70
 local fov={x=0,v=0} -- degrees over base, and its speed (the spring after deploy)
 local spring=false
 local shake=0
 local chute,weld,hip=nil,nil,nil
 local steer=Vector3.zero
 local white={at=nil,out=nil,ready=false}
 local whiteGui=Instance.new('ScreenGui');whiteGui.Name='DropWhite';whiteGui.IgnoreGuiInset=true;whiteGui.ResetOnSpawn=false
 whiteGui.DisplayOrder=50;whiteGui.Enabled=false
 local whiteFrame=Instance.new('Frame');whiteFrame.Size=UDim2.fromScale(1,1);whiteFrame.BorderSizePixel=0
 whiteFrame.BackgroundColor3=Color3.new(1,1,1);whiteFrame.BackgroundTransparency=1;whiteFrame.Active=false;whiteFrame.Parent=whiteGui
 whiteGui.Parent=player:WaitForChild('PlayerGui')
 local function startWhite(pos)
  white.at=os.clock();white.out=nil;white.ready=false
  local mark=white.at
  local under=Vector3.new(pos.X,D.GROUND,pos.Z)
  task.spawn(function()
   pcall(function() player:RequestStreamAroundAsync(under,3) end)
   if white.at==mark then white.ready=true end
  end)
 end
 -- The hatch (S.mountHatch): your press opens the glass for you alone, and
 -- the disc falls away under you (S.HATCH_FALL): a copy of it tumbling down,
 -- the real one hidden until it shuts, then fading back in.
 local function cue(name,o) if audio then pcall(function() audio:play(name,nil,o) end) end end
 local function dropHatch(glass)
  local F=S.HATCH_FALL
  local copy=glass:Clone()
  copy:ClearAllChildren() -- (no prompt on the falling one)
  copy.Anchored=true;copy.CanCollide=false;copy.CanQuery=false;copy.CanTouch=false
  copy.Parent=camera
  glass.LocalTransparencyModifier=1
  local start=glass.CFrame
  local a=math.random()*math.pi*2
  local axis=Vector3.new(math.cos(a),0,math.sin(a)) -- it tips over this line
  local drift=Vector3.new(-axis.Z,0,axis.X)*F.drift
  local t0=os.clock()
  local conn
  conn=RunService.RenderStepped:Connect(function()
   local t=os.clock()-t0
   if t>F.life or not copy.Parent then conn:Disconnect();copy:Destroy();return end
   -- (the turn starts slow, one edge dropping first, then spins up to `spin`)
   local turn=F.spin*t*t/(t+F.tip)
   copy.CFrame=CFrame.new(start.Position+drift*t-Vector3.new(0,.5*F.accel*t*t,0))*CFrame.fromAxisAngle(axis,turn)*start.Rotation
  end)
  cue('glass_crack',{level=.55,pitch=.55})
  task.delay(.12,function() cue('jav_whoosh',{level=.5,pitch=.7}) end)
 end
 game:GetService('ProximityPromptService').PromptTriggered:Connect(function(prompt,who)
  if prompt.Name~='DropHatch' or who~=player then return end
  local glass=prompt.Parent
  local ch=player.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
  if not (glass and glass:IsA('BasePart') and hr) then return end
  -- (standing on its edge or the lip: a step in, so the floor round it does not catch you)
  local flat=Vector3.new(hr.Position.X-glass.Position.X,0,hr.Position.Z-glass.Position.Z)
  local inside=D.STATION.hole-S.HATCH.step
  if flat.Magnitude>inside then hr.CFrame+=flat.Unit*(inside-flat.Magnitude) end
  glass.CanCollide=false;prompt.Enabled=false
  dropHatch(glass)
  task.delay(S.HATCH.open,function()
   glass.CanCollide=true;prompt.Enabled=true
   local t0=os.clock()
   while os.clock()-t0<.4 and glass.Parent do
    glass.LocalTransparencyModifier=1-(os.clock()-t0)/.4
    RunService.Heartbeat:Wait()
   end
   glass.LocalTransparencyModifier=0
  end)
  if not white.at then startWhite(hr.Position) end
 end)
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
  if state~='none' then stow();spring=true;S.dropped=nil end
  state='none'
 end
 player.CharacterAdded:Connect(function() if chute then chute:Destroy() end;chute,weld,hip=nil,nil,nil;state='none';fov.x,fov.v,spring=0,0,false;camera.FieldOfView=baseFov;white.at=nil;S.dropped=nil end)
 local lag={off=0,v=nil} -- studs back along the view line, and the camera's own fall speed
 RunService:BindToRenderStep('SkyChuteShake',Enum.RenderPriority.Camera.Value+1,function(dt)
  dt=math.min(dt,.1)
  -- the camera's weight in the fall (S.CAM)
  local ch=player.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
  local C=S.CAM
  if hr then
   local vy=hr.AssemblyLinearVelocity.Y
   if state=='none' then lag.v=vy
   else
    lag.v=lag.v or vy
    local open=state=='chute'
    lag.v+=(vy-lag.v)*math.min(1,dt*(open and C.chuteFollow or C.follow))
    lag.off-=(vy-lag.v)*dt*(open and C.chuteGain or C.gain) -- you fall faster than the camera: it is left behind (+)
   end
   lag.off-=lag.off*math.min(1,dt*(state=='chute' and C.chuteSpring or C.spring))
  else lag.off,lag.v=0,nil end
  if math.abs(lag.off)>.02 and camera.CameraType==Enum.CameraType.Custom then
   local focus=camera.Focus.Position
   local back=camera.CFrame.Position-focus
   local dist=back.Magnitude
   if dist>1 then
    lag.off=math.clamp(lag.off,-dist*C.near,C.lag)
    camera.CFrame=CFrame.new(back.Unit*lag.off)*camera.CFrame
   end
  end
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
  -- the drop's white (S.WHITE)
  local W=S.WHITE
  local wa=0
  if white.at then
   local e=os.clock()-white.at
   local pending=player:GetAttribute('MA_GroundPending')
   local built=type(pending)~='number' or pending<=0
   if not white.out and ((e>=W.fadeIn+W.hold and white.ready and built) or e>W.max) then white.out=os.clock() end
   if white.out then
    wa=1-math.clamp((os.clock()-white.out)/W.fadeOut,0,1)
    if wa<=0 then white.at=nil;white.out=nil end
   else wa=math.clamp(e/W.fadeIn,0,1) end
   if wa>=1 then S.dropped=true end
  end
  whiteFrame.BackgroundTransparency=1-wa*wa*(3-2*wa)
  if whiteGui.Enabled~=(wa>0) then whiteGui.Enabled=wa>0 end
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
    if not white.at then startWhite(pos) end -- (off the deck's edge: no hatch press)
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
-- (Owner, Dec 6: "there are still sharp enviromental effect transitions
-- when falling. NO NO NO"; of a first try, a haze and a veil through the
-- middle of the fall: "remove the fog thing. just make it fade to white for
-- a while as it loads teh ground, and then you fall down etc". The drop
-- starts in white (S.fall, S.WHITE): the sky changes under it, S.dropped.)
S.SPACE_HIGH=640
S.SPACE_LOW=300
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
 local wroteAlt=0
 -- (Put back, Dec 6: f996044 took this out with the veil while the frame
 -- below still called it, so every frame threw and the space sky never came.)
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
  -- (the camera's height over the ground: Fun.writeLight thickens the air with it)
  local alt=math.max(0,y-D.GROUND)
  fun.lightState.altitude=alt
  -- (a held light preset is not rewritten every frame: write it as you rise or fall)
  if math.abs(alt-wroteAlt)>2 and fun.lightState.last and fun.writeLight then wroteAlt=alt;pcall(fun.writeLight,fun.lightState.last) end
  -- (under the drop's white the day sky is already in: S.dropped)
  swap(t>.5 and not S.dropped)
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
-- (Eighth pass, "much better colors": the raw primaries are gone. One family
-- of light pastel neons, mint first: the colour a part settles on.)
local NEON={Color3.fromRGB(110,255,190),Color3.fromRGB(255,130,215),Color3.fromRGB(180,140,255),
 Color3.fromRGB(110,215,255),Color3.fromRGB(255,240,150)}
local function hash(a,b) local v=math.sin(a*12.9898+b*78.233)*43758.5453;return v-math.floor(v) end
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
  -- (owner: "on the second half, make sure the beam still comes up, not
  -- down": it arrives from below, through the deck)
  p.Size=long;p.CFrame=CFrame.new(at-Vector3.yAxis*70);p.Transparency=.2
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
-- A little pop where one part leaves in the float: a white ball that swells
-- into the part's colour and is gone.
local function pip(at,color)
 local b=glowPart('LiftPip',WHITE,Enum.PartType.Ball)
 b.Size=Vector3.one*.6;b.CFrame=CFrame.new(at);b.Transparency=0
 Tween:Create(b,TweenInfo.new(.22,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.one*3.2,Transparency=1,Color=color}):Play()
 b.Parent=workspace;Debris:AddItem(b,.26)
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
-- Motes off the whole body in the five colours (owner: "partciles that
-- appear from all your parts and move upwards with super a lot velocity but
-- lots of drag. then some other particles just go much further up"): a fast
-- burst that the air stops, and thin ones that keep climbing. `down` turns
-- them to rain in at the landing.
local function motes(at,down)
 local host=glowPart('LiftMotes',WHITE);host.Transparency=1;host.Size=Vector3.new(3,5,3);host.CFrame=CFrame.new(at)
 local made={}
 for _,color in ipairs(NEON) do
  local a=Instance.new('ParticleEmitter');a.Rate=0;a.Enabled=false;a.Speed=NumberRange.new(90,170);a.Drag=6;a.Lifetime=NumberRange.new(.45,.9)
  a.EmissionDirection=down and Enum.NormalId.Bottom or Enum.NormalId.Top;a.SpreadAngle=Vector2.new(16,16)
  a.LightEmission=1;a.LightInfluence=0;a.Color=ColorSequence.new(WHITE,color)
  a.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,0)});a.Parent=host
  local b=Instance.new('ParticleEmitter');b.Rate=0;b.Enabled=false;b.Speed=NumberRange.new(70,130);b.Drag=.25;b.Lifetime=NumberRange.new(1,1.7)
  b.EmissionDirection=Enum.NormalId.Top;b.SpreadAngle=Vector2.new(5,5);b.Squash=NumberSequence.new(2.5)
  b.LightEmission=1;b.LightInfluence=0;b.Color=ColorSequence.new(color)
  b.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,0)});b.Parent=host
  table.insert(made,{a,b})
 end
 host.Parent=workspace;Debris:AddItem(host,2.2)
 task.defer(function()
  for _,m in ipairs(made) do
   if m[1].Parent then m[1]:Emit(down and 10 or 20) end
   if m[2].Parent and not down then m[2]:Emit(6) end
  end
 end)
end
local function quartInOut(u)
 u=math.clamp(u,0,1)
 return u<.5 and 8*u^4 or 1-(-2*u+2)^4/2
end
local function smooth(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
function S.liftFx(D,localPlayer,opts)
 opts=opts or {}
 local L=S.LIFT
 local ZIP=.12      -- seconds the zip takes to run up your body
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
  if clock()>L.cam+L.rise*.5+L.appear then return end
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
   elseif x:IsA('Motor6D') then table.insert(joints,{joint=x,c0=x.C0,part=x.Part1,root=x.Part0==hr})
   -- (Owner, Dec 8: "teleport player spin animatin does not work". Current
   -- avatar rigs join their parts with AnimationConstraints, not Motor6Ds,
   -- so no joint was found and the float never lifted or turned you; as
   -- RollerMount's legs. Its frame on the parent side is Attachment0's.)
   elseif x:IsA('AnimationConstraint') and x.Attachment0 and x.Attachment1 then
    table.insert(joints,{joint=x,att=x.Attachment0,c0=x.Attachment0.CFrame,part=x.Attachment1.Parent,root=x.Attachment0.Parent==hr})
   end
  end
  -- A ragdoll float now and then (owner, Dec 9: "add ragdoll in random
  -- scenarios like the teleporter up animation"): about one lift in three,
  -- chosen from the lift's own server time so every client agrees, your
  -- limbs go limp and flail as you tumble, more as you spin faster
  -- (S.FLOP: radians each joint swings, by its name).
  local flop=math.floor(t0*100)%3==0
  if flop then
   for _,j in ipairs(joints) do
    local name=(j.joint.Name or ''):lower()
    for key,amp in pairs(S.FLOP) do if name:find(key) then j.flop=amp;j.fseed=math.random()*50;break end end
   end
  end
  local function flopAt(j,t)
   local k=math.clamp(t/L.glow,0,1)
   local a=j.flop*(.35+.65*k)
   local r=3+5*k
   return CFrame.Angles(math.noise(t*r,j.fseed)*a*2,math.noise(j.fseed,t*r)*a,math.noise(t*r,j.fseed+9)*a*2)
  end
  -- A joint's frame on its parent's side (C0, or Attachment0's CFrame).
  local function setJoint(j,cf)
   if not j.joint.Parent then return end
   if j.att then if j.att.Parent then j.att.CFrame=cf end else j.joint.C0=cf end
  end
  local byPart={}
  for _,e in ipairs(parts) do
   -- (rank: the landing's order, feet first; the float takes them at random)
   e.rank=math.clamp((e.y-low)/math.max(high-low,.1)+(math.random()-.5)*.25,0,1)
   byPart[e.part]=e
  end
  -- The float (S.FLOAT): a shuffled turn for each part. It catches at
  -- catchAt, glows, and zips up on its own at goAt; the last one goes as the
  -- float ends (L.glow).
  local F=S.FLOAT
  do
   local order=table.clone(parts)
   for i=#order,2,-1 do local j=math.random(i);order[i],order[j]=order[j],order[i] end
   local n=#order
   local span=math.max(.1,L.glow-F.first-F.catch-.05)
   for i,e in ipairs(order) do
    local u=n>1 and (i-1)/(n-1) or 1
    e.order=u
    e.catchAt=F.first+span*u+(math.random()-.5)*span/math.max(n,1)*.6
    e.goAt=math.min(L.glow-.02,e.catchAt+F.catch*(.8+.4*math.random()))
    if i==n then e.goAt=L.glow-.02 end
   end
  end
  -- How high you float and how far you have turned, t seconds in.
  local axisA=Random.new():NextUnitVector()
  local axisB=Random.new():NextUnitVector()
  local function floatAt(t)
   t=math.clamp(t,0,L.glow)
   local h=t<F.ease and F.rise*t*t/(2*F.ease) or F.rise*(t-F.ease/2)
   local T=L.glow
   local turn=F.spin0*t+(F.spin1-F.spin0)*t^3/(3*T*T)
   return h,CFrame.fromAxisAngle(axisA,turn)*CFrame.fromAxisAngle(axisB,turn*.55)
  end
  local hum=ch:FindFirstChildOfClass('Humanoid')
  local camOffset=hum and hum.CameraOffset or Vector3.zero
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
   -- a glitch, not a strobe: the colour holds for a few frames, then jumps
   -- to another of the five; as it builds (k) more and more of the jumps
   -- land on mint, with a rare white frame
   local step=math.floor((t+e.seed)*(9+7*k))
   local r=hash(step,e.seed)
   if r>.95 then return WHITE end
   if hash(step+31,e.seed)<k*.85 then return NEON[1] end
   return NEON[math.floor(r/.95*#NEON)%#NEON+1]
  end
  -- `lift` (the float) raises and turns the whole body on its root joint,
  -- about the middle of you; the root part stays on the pad.
  local function shake(t,amount,lift)
   for _,j in ipairs(joints) do
    if j.joint.Parent then
     local e=byPart[j.part]
     local a=amount*(e and e.live or 0)
     local base=(j.root and lift) and lift*j.c0 or j.c0
     if flop and j.flop and lift then base=base*flopAt(j,t) end
     -- parts snap sideways and hold there a moment (most frames still)
     local step=math.floor(t*16)
     local seed=e and e.seed or 0
     if a<=0 or hash(step,seed+3)<.45 then setJoint(j,base)
     else setJoint(j,base*CFrame.new((hash(step,seed+5)-.5)*a*2.2,(hash(step,seed+7)-.5)*a*.3,(hash(step,seed+9)-.5)*a*2.2)) end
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
  local camDone=false
  local phase='charge'
  local zipped,landed=false,false
  local conn
  local function done()
   if conn then conn:Disconnect();conn=nil end
   for _,j in ipairs(joints) do setJoint(j,j.c0) end
   for _,e in ipairs(parts) do unpaint(e);hide(e,false) end
   faces(true)
   for _,d in ipairs(drones) do for _,e in ipairs(d.parts) do unpaint(e) end end
   column:Destroy()
   if mine then
    if hum and hum.Parent then hum.CameraOffset=camOffset end
    if camType and camera then camera.CameraType=camType;camType=nil end
    if camera then camera.FieldOfView=baseFov end
    if gui then gui.BackgroundTransparency=1 end
   end
  end
  -- (Your own lift is heard in your head: the camera leaves the pad.)
  local function heard(at) if mine then return nil end;return at end
  cue('flag_charge',heard(groundAt),{level=1.4,pitch=1.5})
  cue('wx_dome_zap',heard(groundAt),{level=.8,pitch=.7})
  conn=RunService.RenderStepped:Connect(function(dt)
   if not ch.Parent or not hr.Parent then done();return end
   camera=workspace.CurrentCamera
   local t=clock()
   local arriveAt=L.cam+L.rise*.5+L.appear
   if phase=='charge' then
    -- The float (S.FLOAT): up at a steady rate, tumbling faster and faster;
    -- one part at a time glows and zips up the column on its own.
    local u=math.clamp(t/L.glow,0,1)
    setColumn(groundAt,.15+1.2*u*u,.6-.5*u)
    local h,turn=floatAt(t)
    local lift=CFrame.new(0,h,0)*turn
    if mine and hum and not camFrom then hum.CameraOffset=camOffset+Vector3.yAxis*h end
    local shift=groundAt-hr.Position
    if shift.Magnitude<20 then shift=Vector3.zero end
    local function zip(e)
     e.gone=true;e.live=0
     if e.part.Parent then
      local at=e.part.Position+shift
      streak(at,e.part.Size,e.neon,false);pip(at,e.neon)
      cue('vac_tink',heard(at),{level=.9,pitch=F.pitch0+(F.pitch1-F.pitch0)*(e.order or 1)})
     end
     hide(e,true)
     for _,dc in ipairs(decals) do if dc.decal.Parent==e.part then dc.decal.Transparency=1 end end
    end
    for _,e in ipairs(parts) do
     if not e.gone then
      if t>=e.goAt then zip(e)
      elseif t>=e.catchAt then
       local k=math.clamp((t-e.catchAt)/math.max(e.goAt-e.catchAt,.05),0,1)
       e.live=.3+.7*k
       paint(e,flicker(e,t,k))
      end
     end
    end
    for _,dr in ipairs(drones) do
     if t>=.2+dr.rank*L.glow*.6 then
      local c=math.sin((t+dr.rank*9)*(10+22*u))>.86 and WHITE or dr.neon
      for _,e in ipairs(dr.parts) do paint(e,c) end
     end
     local at=dr.model.Parent and dr.model:GetPivot().Position
     if at and (at-groundAt).Magnitude<120 then dr.at=at end
    end
    shake(t,.12+.22*u,lift)
    if t>=L.glow and not zipped then
     -- the last of you is gone: the flash where you hung, the column snaps shut
     zipped=true
     for _,e in ipairs(parts) do if not e.gone then zip(e) end end
     faces(false)
     for _,j in ipairs(joints) do setJoint(j,j.c0) end
     local top=groundAt+Vector3.yAxis*h
     for _,dr in ipairs(drones) do
      if dr.at then streak(dr.at,Vector3.new(2.8,2.8,2.8),dr.neon,false) end
      for _,e in ipairs(dr.parts) do unpaint(e) end
     end
     bang(top,floorY,NEON[1])
     Tween:Create(column,TweenInfo.new(.3,Enum.EasingStyle.Quart,Enum.EasingDirection.In),{Size=Vector3.new(500,.05,.05),Transparency=1}):Play()
     motes(top,false)
     cue('wx_dome_thud',heard(top),{level=1.3,pitch=1.15})
     cue('jav_whoosh',heard(top),{level=1.8,pitch=.6})
     cue('metal_land',heard(top),{level=1.2,pitch=1.6})
     if mine then camShake=.09 end
     phase='gone'
    end
   elseif phase=='gone' then
    if t>=arriveAt-.25 and not landed then
     -- the column stands up where you will land
     local at=hr.Position
     floorY=at.Y-3
     local u=math.clamp((t-(arriveAt-.25))/.25,0,1)
     setColumn(at,1.6*u,.9-.8*u)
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
     motes(at-Vector3.yAxis*2,false)
     cue('wx_dome_thud',heard(at),{level=1.1,pitch=.85})
     cue('metal_land',heard(at),{level=1.3,pitch=1.1})
     cue('jav_whoosh',heard(at),{level=1,pitch=1.3})
     Tween:Create(column,TweenInfo.new(.35,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.new(500,.05,.05),Transparency=1}):Play()
     for _,dr in ipairs(drones) do
      if dr.model.Parent then streak(dr.model:GetPivot().Position,Vector3.new(2.8,2.8,2.8),dr.neon,true) end
      dr.landAt=t
     end
    elseif not landed then setColumn(at,1.6,.1) end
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
   -- the camera: it leaves with you (L.cam, before your last part has
   -- gone), tips up the beam, climbs (quartic in and out) and at the half
   -- jumps under the station behind a white frame; it shakes at the zip, at
   -- the landing, and a little with its own speed
   if mine and camera and not camFrom and not camDone and t>=L.cam then
    camFrom=camera.CFrame;camType=camera.CameraType;camera.CameraType=Enum.CameraType.Scriptable
    -- (the float raised the camera with you; it climbs on from there)
    if hum and hum.Parent then hum.CameraOffset=camOffset end
   end
   if camFrom and camera then
    local to=pl:GetAttribute('MA_LiftTo')
    local delta=typeof(to)=='Vector3' and (to-groundAt) or Vector3.zero
    local u=math.clamp((t-L.cam)/L.rise,0,1)
    local e=quartInOut(u)
    local pos
    if u<.5 then pos=camFrom.Position+Vector3.yAxis*(L.n*2*e)
    else
     pos=camFrom.Position+delta-Vector3.yAxis*(L.n*(2-2*e))
    end
    local speed=math.sin(math.pi*u)^2
    local flash=math.clamp(math.abs(u-.5)/.09,0,1)^2
    -- (a white blink on the zip itself)
    local blink=math.clamp(math.abs(t-L.glow)/.09,0,1)
    if u>=1 then
     camera.CameraType=camType or Enum.CameraType.Custom;camType=nil;camFrom=nil;camDone=true
     camera.FieldOfView=baseFov;white().BackgroundTransparency=1
    else
     camShake*=math.exp(-dt*5)
     -- (it rattles all the way up, hardest at full speed; calm once under the station)
     local k=camShake<.002 and 0 or camShake
     camera.CFrame=CFrame.new(pos+Vector3.new((math.random()-.5),(math.random()-.5),(math.random()-.5))*k*14)
      *camFrom.Rotation*CFrame.Angles((math.random()-.5)*k,(math.random()-.5)*k,(math.random()-.5)*k*.6)
     camera.FieldOfView=baseFov+40*speed
     white().BackgroundTransparency=math.min(flash,.35+.65*blink)
    end
   end
   if phase=='end' and not camFrom then done() end
   if t>L.cam+L.rise+L.appear+3 then done() end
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
-- healthbar for taking damage. when you die you wake up on your plot").
-- The bar is Roblox's own (owner, Dec 4: "dont use that weird fake
-- healthbar, use the real ting"): the square bar drawn here is gone and
-- the CoreGui health bar is left on. (Dying no longer fades to black,
-- owner Dec 8: you come apart, S.deathFx, and wake on your plot.)
function S.vitals(player)
 local function core()
  -- (not while the title screen holds the screen: it hides the core guis and puts them back)
  if player:GetAttribute('MA_TitleUp')==true then return end
  pcall(function() game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Health,true) end)
 end
 local function bind(ch)
  local hum=ch:WaitForChild('Humanoid',10)
  if not hum then return end
  core()
 end
 if player.Character then task.spawn(bind,player.Character) end
 player.CharacterAdded:Connect(bind)
 player:GetAttributeChangedSignal('MA_TitleUp'):Connect(core)
 core()
end

-- A physical bit flung about the world (the launched body, a wrecked drone):
-- it flies under gravity, turning, and is stopped by whatever it meets that
-- collides (a ray along its step): it bounces off hard hits, slides a little
-- and comes to rest. b.cf, b.vel, b.axis/b.rate (its turn), b.half (how far
-- its middle stays off a surface). Returns the hit's speed when it struck
-- something this step (for a clunk), else nil.
local function flight(b,dt,gravity,bounce,params)
 if b.still then return nil end
 b.vel-=Vector3.yAxis*gravity*dt
 local from=b.cf.Position
 local step=b.vel*dt
 local reach=step.Magnitude+b.half
 local hit=reach>1e-4 and workspace:Raycast(from,step.Unit*reach,params) or nil
 local turn=CFrame.fromAxisAngle(b.axis,b.rate*dt)
 if hit then
  local n=hit.Normal
  local into=-b.vel:Dot(n)
  local at=hit.Position+n*b.half
  if into>10 and (b.hits or 0)<3 then
   b.hits=(b.hits or 0)+1
   b.vel=(b.vel+n*into*(1+bounce))*.7
   b.rate*=.55
   b.cf=CFrame.new(at)*b.cf.Rotation
   return into
  end
  -- (slow enough: it lies where it is)
  b.still=true;b.vel=Vector3.zero
  b.cf=CFrame.new(at)*b.cf.Rotation
  return into>3 and into or nil
 end
 b.cf=CFrame.new(from+step)*turn*b.cf.Rotation
 return nil
end
local function bitParams(skip)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.RespectCanCollide=true
 local list=table.clone(skip)
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list,pl.Character) end end
 params.FilterDescendantsInstances=list
 return params
end
local KEEP={SpecialMesh=true,FileMesh=true,BlockMesh=true,CylinderMesh=true,Decal=true,Texture=true,SurfaceAppearance=true}
-- A copy of one part with only its looks (no joints, scripts or effects).
local function bare(x)
 local c=x:Clone()
 for _,k in ipairs(c:GetChildren()) do if not KEEP[k.ClassName] then k:Destroy() end end
 c.Anchored=true;c.CanCollide=false;c.CanQuery=false;c.CanTouch=false;c.Massless=true
 return c
end

-- Client: dying (owner, Dec 8: "when you die it should not fade to black.
-- isntead hte body parts should sort of be launced"). Seen by everyone: when
-- a player dies (the server's MA_DiedAt, Server scene.playerDied) their body
-- comes apart with a pop and a puff of smoke, and every part of it (limbs,
-- head, hat, the pickaxe in hand) is flung out and up, tumbling, bounces and
-- clatters about and lies where it lands until they wake on their plot, then
-- fades. The copies stand in a model with a Humanoid and the clothes, so a
-- shirt stays on its arm. Your own camera follows your head.
-- LAUNCH: up and out (studs a second, ranges), turn (radians a second),
-- gravity, how much of a hit's speed comes back, the fade at the end.
S.LAUNCH={up={30,50},out={9,22},spin={5,14},gravity=105,bounce=.4,fade=.6,life=9}
function S.deathFx(localPlayer,audio)
 local function cue(name,at,o) if audio then pcall(function() audio:play(name,at,o) end) end end
 local CLOTHES={Shirt=true,Pants=true,ShirtGraphic=true,BodyColors=true}
 local function launch(pl)
  local ch=pl.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart')
  if not (ch and hr) or ch:GetAttribute('MA_Launched') then return end
  ch:SetAttribute('MA_Launched',true)
  local LA=S.LAUNCH
  local center=hr.Position
  local model=Instance.new('Model');model.Name='Launched_'..pl.Name
  local hum=Instance.new('Humanoid');hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
  hum.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff;hum.BreakJointsOnDeath=false;hum.RequiresNeck=false
  hum.Parent=model
  local bits,head={},nil
  for _,x in ipairs(ch:GetDescendants()) do
   if x:IsA('BasePart') and x~=hr and x.Transparency<.95 then
    local c=bare(x);c.Parent=model
    local out=Vector3.new(x.Position.X-center.X,0,x.Position.Z-center.Z)
    if out.Magnitude<.3 then local a=math.random()*math.pi*2;out=Vector3.new(math.cos(a),0,math.sin(a)) end
    local R=Random.new()
    local b={part=c,cf=x.CFrame,
     vel=out.Unit*R:NextNumber(LA.out[1],LA.out[2])+Vector3.yAxis*R:NextNumber(LA.up[1],LA.up[2])+(x.Position.Y-center.Y)*Vector3.yAxis*3,
     axis=R:NextUnitVector(),rate=R:NextNumber(LA.spin[1],LA.spin[2]),half=math.max(.25,math.min(x.Size.X,x.Size.Y,x.Size.Z)*.5)}
    table.insert(bits,b)
    if x.Name=='Head' then head=c end
    x.Transparency=1
   elseif x:IsA('Decal') then x.Transparency=1
   elseif CLOTHES[x.ClassName] and x.Parent==ch then x:Clone().Parent=model end
  end
  model.Parent=workspace
  -- the pop: a puff of smoke, a crack and a whoosh
  local host=Instance.new('Part');host.Anchored=true;host.CanCollide=false;host.CanQuery=false;host.CanTouch=false
  host.Transparency=1;host.Size=Vector3.new(2,3,2);host.CFrame=CFrame.new(center);host.Parent=workspace
  local puff=Instance.new('ParticleEmitter');puff.Texture='rbxasset://textures/particles/smoke_main.dds';puff.Rate=0
  puff.Color=ColorSequence.new(Color3.fromRGB(246,244,240));puff.LightInfluence=.4
  puff.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,2),NumberSequenceKeypoint.new(1,5.5)})
  puff.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(1,1)})
  puff.Speed=NumberRange.new(7,16);puff.Drag=5;puff.Lifetime=NumberRange.new(.5,.9);puff.SpreadAngle=Vector2.new(180,180)
  puff.RotSpeed=NumberRange.new(-90,90);puff.Parent=host
  task.defer(function() if puff.Parent then puff:Emit(16) end end)
  Debris:AddItem(host,1.2)
  local mine=pl==localPlayer
  local heard=not mine and center or nil
  cue('breaker_fracture',heard,{level=1,pitch=1.35})
  cue('jav_whoosh',heard,{level=1.1,pitch=1.15})
  -- (your camera goes with your head)
  if mine and head then local cam=workspace.CurrentCamera;if cam then cam.CameraSubject=head end end
  local params=bitParams({model})
  local born=os.clock()
  local clatter=0
  local conn
  local function gone()
   if conn then conn:Disconnect();conn=nil end
   local cam=workspace.CurrentCamera
   if mine and cam and head and cam.CameraSubject==head then
    local new=pl.Character and pl.Character:FindFirstChildOfClass('Humanoid')
    if new then cam.CameraSubject=new end
   end
   for _,b in ipairs(bits) do
    if b.part.Parent then Tween:Create(b.part,TweenInfo.new(LA.fade),{Transparency=1}):Play() end
   end
   for _,x in ipairs(model:GetDescendants()) do
    if x:IsA('Decal') then Tween:Create(x,TweenInfo.new(LA.fade),{Transparency=1}):Play() end
   end
   Debris:AddItem(model,LA.fade+.1)
  end
  conn=RunService.RenderStepped:Connect(function(dt)
   dt=math.min(dt,1/20)
   -- (until they wake: their new body, or this one gone)
   if pl.Character~=ch or not ch.Parent or os.clock()-born>LA.life then gone();return end
   clatter=math.max(0,clatter-dt)
   for _,b in ipairs(bits) do
    local hit=flight(b,dt,LA.gravity,LA.bounce,params)
    if hit and hit>12 and clatter<=0 then
     clatter=.07
     cue('scrap_tap',b.cf.Position,{level=math.clamp(hit/40,.25,.8),pitch=.9+math.random()*.6})
    end
    if b.part.Parent then b.part.CFrame=b.cf end
   end
  end)
 end
 local function watch(pl)
  pl:GetAttributeChangedSignal('MA_DiedAt'):Connect(function()
   local ok,err=pcall(launch,pl)
   if not ok then warn('[SkyStation] launch '..tostring(err)) end
  end)
 end
 for _,pl in ipairs(Players:GetPlayers()) do watch(pl) end
 Players.PlayerAdded:Connect(watch)
end

-- Client: a drone's wreck (owner, Dec 8: "your dones should also fall to
-- the ground to signify you need to reprint"). When a drone dies with you, a
-- dark copy of it as it was drawn (lights out) drops out of the air where it
-- was, tumbling; it hits the ground with a clunk, bounces, lies there crooked
-- with a puff of smoke, and stays until it is paid for at your printer
-- kiosk (S.clearWreck: lifted off in a mint flash; it prints on its printer).
-- view: the drone's drawn model; byRest: only the parts its renderer marked
-- as its body (Client's `Rest`), else whatever shows now.
-- WRECK: gravity, a small hop as its power cuts (pop) and drift (side), its
-- turn, how much of a hit comes back, how dark it goes.
S.WRECK={gravity=110,pop=7,side=4,spin={3,7},bounce=.3,dark=.45}
function S.wreck(parent,view,byRest,audio)
 local W=S.WRECK
 if not view then return nil end
 local pivot=view:GetPivot()
 local model=Instance.new('Model');model.Name='DroneWreck'
 local parts={}
 local SOOT=Color3.fromRGB(46,44,52)
 for _,x in ipairs(view:GetDescendants()) do
  if x:IsA('BasePart') then
   local rest=x:GetAttribute('Rest')
   local solid
   if byRest then solid=type(rest)=='number' and rest<.9 else solid=x.Transparency<.9 and x.LocalTransparencyModifier<.9 end
   if solid then
    local c=bare(x)
    if byRest then c.Transparency=rest end
    -- (its lights go out)
    if c.Material==Enum.Material.Neon then c.Material=Enum.Material.SmoothPlastic;c.Color=c.Color:Lerp(SOOT,.7)
    else c.Color=c.Color:Lerp(SOOT,W.dark) end
    c.CastShadow=true
    c.Parent=model
    table.insert(parts,{part=c,rel=pivot:ToObjectSpace(x.CFrame)})
   end
  end
 end
 if #parts==0 then model:Destroy();return nil end
 model.Parent=parent
 local size=model:GetExtentsSize()
 local R=Random.new()
 local a=R:NextNumber(0,math.pi*2)
 local rec={model=model,parts=parts,audio=audio,
  b={cf=pivot,vel=Vector3.new(math.cos(a)*W.side,W.pop,math.sin(a)*W.side),axis=R:NextUnitVector(),rate=R:NextNumber(W.spin[1],W.spin[2]),
   half=math.max(.4,math.min(size.X,size.Y,size.Z)*.45)},
  params=bitParams({parent}),born=os.clock()}
 if audio then pcall(function() audio:play('laser_stop',pivot.Position,{level=.7,pitch=.6}) end) end
 return rec
end
function S.stepWreck(rec,dt)
 if not rec or rec.cleared or not rec.model.Parent then return end
 local b=rec.b
 dt=math.min(dt,1/20)
 if not b.still then
  local hit=flight(b,dt,S.WRECK.gravity,S.WRECK.bounce,rec.params)
  if hit and rec.audio then
   local first=not rec.landed
   rec.landed=true
   pcall(function() rec.audio:play(first and 'metal_land' or 'scrap_tap',b.cf.Position,{level=first and 1.1 or .6,pitch=first and .75+math.random()*.2 or 1.1}) end)
  end
  if b.still then
   -- lying crooked on the ground, a last puff of smoke
   local yaw=math.atan2(-b.cf.LookVector.X,-b.cf.LookVector.Z)
   rec.settleFrom=b.cf.Rotation
   rec.settleTo=CFrame.Angles(0,yaw,0)*CFrame.Angles(math.rad(math.random(-28,28)),0,math.rad(math.random(14,30)*(math.random()<.5 and -1 or 1)))
   rec.settleAt=os.clock()
   local host=Instance.new('Part');host.Anchored=true;host.CanCollide=false;host.CanQuery=false;host.CanTouch=false
   host.Transparency=1;host.Size=Vector3.one;host.CFrame=CFrame.new(b.cf.Position);host.Parent=rec.model
   local smoke=Instance.new('ParticleEmitter');smoke.Texture='rbxasset://textures/particles/smoke_main.dds';smoke.Rate=0
   smoke.Color=ColorSequence.new(Color3.fromRGB(120,116,124));smoke.LightInfluence=.6
   smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,3)})
   smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,1)})
   smoke.Speed=NumberRange.new(2,5);smoke.Drag=2;smoke.Lifetime=NumberRange.new(.9,1.6);smoke.SpreadAngle=Vector2.new(30,30)
   smoke.Acceleration=Vector3.new(0,3,0);smoke.Parent=host
   task.defer(function() if smoke.Parent then smoke:Emit(6) end end)
  end
 end
 if rec.settleAt then
  local u=math.clamp((os.clock()-rec.settleAt)/.25,0,1)
  u=u*u*(3-2*u)
  b.cf=CFrame.new(b.cf.Position)*rec.settleFrom:Lerp(rec.settleTo,u)
  if u>=1 then rec.settleAt=nil end
 end
 for _,p in ipairs(rec.parts) do if p.part.Parent then p.part.CFrame=b.cf*p.rel end end
end
-- Paid for (or alive again): lifted off in a mint flash and gone.
function S.clearWreck(rec)
 if not rec or rec.cleared then return end
 rec.cleared=true
 if not rec.model.Parent then return end
 local at=rec.b.cf.Position
 for _,p in ipairs(rec.parts) do
  if p.part.Parent then
   p.part.Material=Enum.Material.Neon;p.part.Color=NEON[1]
   Tween:Create(p.part,TweenInfo.new(.4,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=p.part.CFrame+Vector3.yAxis*3,Transparency=1}):Play()
  end
 end
 pip(at,NEON[1])
 Debris:AddItem(rec.model,.45)
end

-- Client: each printer's hologram (owner, Dec 4: "each printer should show
-- a hologram of the drone it will reprint"). The server tags a printer's
-- head MA_PrinterHead with its DroneId (Server scene.printersStep); here a
-- copy of that drone as this client draws it (`fx`'s View_<id>) floats over
-- the plate: one see-through light blue, no larger than SIZE, turning
-- slowly. It is made again when the drone's drawn body changes and goes
-- with its printer. Only printers within FAR of your camera turn.
function S.printerHolos(fx)
 local CS=game:GetService('CollectionService')
 local TINT=Color3.fromRGB(128,226,255)
 local SIZE,FAR=3.6,260
 local folder=Instance.new('Folder');folder.Name='PrinterHolograms';folder.Parent=fx
 local shown={}
 local function make(view)
  local ok,copy=pcall(function() return view:Clone() end)
  if not ok or not copy or not copy:IsA('Model') then return nil end
  copy.Name='Hologram'
  local seen=0
  for _,x in ipairs(copy:GetDescendants()) do
   if x:IsA('BasePart') then
    local rest=x:GetAttribute('Rest')
    -- (only what the drone's body was made of: Client marks those `Rest`; a beam or a tool added later is left out.
    -- An automation drone's hull has no marks: what shows is its body.)
    local solid=type(rest)=='number' and rest<.9 or rest==nil and view.Name=='Hull' and x.Transparency<.9
    x.Anchored=true;x.CanCollide=false;x.CanQuery=false;x.CanTouch=false;x.CastShadow=false
    if solid then
     seen+=1
     x.Material=Enum.Material.Neon;x.Color=TINT;x.Transparency=.6
     if x:IsA('MeshPart') then pcall(function() x.TextureID='' end) end
    else
     x.Transparency=1
    end
   elseif x:IsA('SpecialMesh') then
    x.TextureId=''
   elseif not (x:IsA('Model') or x:IsA('Folder') or x:IsA('DataModelMesh')) then
    x:Destroy()
   end
  end
  if seen==0 then copy:Destroy();return nil end
  local size=copy:GetExtentsSize()
  local widest=math.max(size.X,size.Y,size.Z)
  if widest>SIZE then pcall(function() copy:ScaleTo(SIZE/widest) end) end
  copy.Parent=folder
  return copy
 end
 local scanAt=0
 RunService.RenderStepped:Connect(function()
  local now=os.clock()
  if now>=scanAt then
   scanAt=now+.5
   local live={}
   for _,head in ipairs(CS:GetTagged('MA_PrinterHead')) do
    if head:IsDescendantOf(workspace) then
     live[head]=true
     local id=tostring(head:GetAttribute('DroneId'))
     -- (an automation drone's printer: its hull, from HelperView, S.holoSource)
     local view=fx:FindFirstChild('View_'..id) or (S.holoSource and S.holoSource(id))
     local rec=shown[head]
     if rec and rec.view~=view then rec.model:Destroy();shown[head]=nil;rec=nil end
     if not rec and view then
      local model=make(view)
      if model then shown[head]={model=model,view=view,turn=math.random()*6.28} end
     end
    end
   end
   for head,rec in pairs(shown) do
    if not live[head] then rec.model:Destroy();shown[head]=nil end
   end
  end
  local camera=workspace.CurrentCamera
  if not camera then return end
  local eye=camera.CFrame.Position
  for head,rec in pairs(shown) do
   local at=head.Position-Vector3.yAxis*(head:GetAttribute('Hover') or 3.3)
   if (at-eye).Magnitude<FAR then
    rec.model:PivotTo(CFrame.new(at+Vector3.yAxis*(.12*math.sin(now*1.4+rec.turn)))*CFrame.Angles(0,now*.6+rec.turn,0))
    rec.at=nil
   elseif rec.at~=at then
    -- (Far off it still stands over its printer, only still. A copy starts
    -- where its drone was: left there, the far ones hung as four glowing
    -- drones wherever your drones had been, owner Dec 6.)
    rec.model:PivotTo(CFrame.new(at)*CFrame.Angles(0,rec.turn,0))
    rec.at=at
   end
  end
 end)
end

-- Client: each pad's beam and star by how far your camera is: whole from
-- FAR studs out (and from the station), gone inside NEAR, where the pad and
-- its small lamp are what you see. Every frame the star's side tips are set
-- along the camera's right (level, face on), and it twinkles: a slow, small
-- wander in brightness and size, each pad on its own, like a light on the
-- horizon through air (smooth noise, never a blink).
-- The charge (owner, Dec 4 later: "rework the charging for teleporting"):
-- before, the only sign was the ball swelling in tenths as the server
-- counted. Now your own client runs the charge as you stand on a pad (the
-- server still decides the lift, on the same clock): a ring of blocks round
-- the pad's rim lights one after another, each with a tick a little higher,
-- the ball swelling with it; step off and it drains back faster than it
-- filled, as on the server (S.DRAIN).
local function chargeRing(folder,disc)
 local C=S.CHARGE
 local r=disc.Size.Y*.5-C.inset
 local len=2*math.pi*r/C.segs*.72
 local top=disc.Position.Y+disc.Size.X*.5+.04
 local segs={}
 for i=1,C.segs do
  local a=-math.pi/2+(i-.5)/C.segs*math.pi*2
  local p=glowPart('PadCharge',MINT)
  p.Size=Vector3.new(len,.08,C.width);p.Transparency=1
  p.CFrame=CFrame.new(disc.Position.X+math.cos(a)*r,top,disc.Position.Z+math.sin(a)*r)*CFrame.Angles(0,-a+math.pi/2,0)
  p.Parent=folder
  segs[i]=p
 end
 return segs
end
-- A zone's pad you have not bought (Dec 8; its model's `Ore` over your
-- MA_Pads): dark. No beam, no star, no ball, no light, its prompt off, and
-- a lock over the post where the ball was (owner, Dec 8: "for the
-- teleporter just show a locked sign, and not light on. nothing that says
-- that": no words, no name, no shop). The lock is drawn in the soft kit's
-- ink on a small glass tag (Flat.TAG_GLASS): a round shackle over a body
-- with a keyhole. Bought, the ball comes back and swells once as it lights.
S.PAD_SHUT={lit=Color3.fromRGB(214,255,232),cap=Color3.fromRGB(92,96,104),sign=140,
 ink=Color3.fromRGB(30,29,34),glass=Color3.fromRGB(250,249,247),alpha=.42}
local function padSign(m)
 local post=m:FindFirstChild('Post')
 if not post then return nil end
 local L=S.PAD_SHUT
 local bb=Instance.new('BillboardGui');bb.Name='ShutSign';bb.Size=UDim2.fromOffset(46,54)
 bb.StudsOffsetWorldSpace=Vector3.new(0,post.Size.Y*.5+1.2+(m:GetAttribute('Lamp') or 1.7)*.5,0)
 bb.LightInfluence=0;bb.MaxDistance=L.sign;bb.ResetOnSpawn=false;bb.Adornee=post
 local function frame(parent,name,size,pos,color,alpha,radius,z)
  local f=Instance.new('Frame');f.Name=name;f.Size=size;f.Position=pos;f.AnchorPoint=Vector2.new(.5,0)
  f.BackgroundColor3=color or L.ink;f.BackgroundTransparency=alpha or 0;f.BorderSizePixel=0;f.ZIndex=z or 1
  if radius then local c=Instance.new('UICorner');c.CornerRadius=radius;c.Parent=f end
  f.Parent=parent
  return f
 end
 local tag=frame(bb,'Glass',UDim2.fromScale(1,1),UDim2.fromScale(.5,0),L.glass,L.alpha,UDim.new(0,7),1)
 local shackle=frame(tag,'Shackle',UDim2.fromOffset(18,22),UDim2.fromOffset(23,6),L.ink,1,UDim.new(.5,0),2)
 local stroke=Instance.new('UIStroke');stroke.Color=L.ink;stroke.Thickness=4;stroke.LineJoinMode=Enum.LineJoinMode.Round;stroke.Parent=shackle
 local body=frame(tag,'Body',UDim2.fromOffset(28,21),UDim2.fromOffset(23,24),L.ink,0,UDim.new(0,5),3)
 frame(body,'Hole',UDim2.fromOffset(6,6),UDim2.fromOffset(14,5),L.glass,0,UDim.new(.5,0),4)
 frame(body,'Slot',UDim2.fromOffset(3,7),UDim2.fromOffset(14,9),L.glass,0,UDim.new(0,1),4)
 bb.Parent=post
 return bb
end
function S.padGlow(map,player,audio,opts)
 opts=opts or {}
 local NEAR,FAR=60,150
 local P=S.PAD_STAR
 local shown={}
 local charge={}
 local fill={} -- per pad: your own charge, 0..1
 local rings={}
 local lit={}
 local shutWas={}
 local holding,hooked={},setmetatable({},{__mode='k'})
 local ringFolder=Instance.new('Folder');ringFolder.Name='PadChargeRings';ringFolder.Parent=workspace
 RunService.RenderStepped:Connect(function(dt)
  local pads=map:FindFirstChild('ExtractPads')
  local camera=workspace.CurrentCamera
  if not pads or not camera then return end
  local ch=player.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart')
  local lifting=player:GetAttribute('MA_LiftFx')
  lifting=type(lifting)=='number' and workspace:GetServerTimeNow()-lifting<S.LIFT.glow+.2
  local right=camera.CFrame.RightVector
  local now=os.clock()
  local owned=tonumber(player:GetAttribute('MA_Pads')) or 0
  for n,m in ipairs(pads:GetChildren()) do
   local base=m:FindFirstChild('BeamBase')
   if base then
    local d=(camera.CFrame.Position-base.Position).Magnitude
    local k=math.clamp((d-NEAR)/(FAR-NEAR),0,1)
    k=k*k*(3-2*k)
    -- (Dec 8: shut until you buy its zone's teleporter.)
    local ore=m:GetAttribute('Ore')
    local shut=type(ore)=='number' and ore>owned
    if shut then k=0 end
    if shutWas[m]~=shut then
     local lampPart=m:FindFirstChild('Lamp')
     if lampPart then
      -- (shut: the ball is gone; the lock stands where it was)
      lampPart.LocalTransparencyModifier=shut and 1 or 0
      lampPart.Color=S.PAD_SHUT.lit;lampPart.Material=Enum.Material.Neon
      local light=lampPart:FindFirstChildOfClass('PointLight');if light then light.Enabled=not shut end
      local halo=lampPart:FindFirstChild('Halo');if halo then halo.Enabled=not shut end
     end
     local cap=m:FindFirstChild('PostCap');if cap then cap.Color=shut and S.PAD_SHUT.cap or MINT;cap.Material=shut and Enum.Material.SmoothPlastic or Enum.Material.Neon end
     local disc=m:FindFirstChild('Disc')
     local prompt=disc and disc:FindFirstChild('LiftPad')
     if prompt then prompt.Enabled=not shut end
     local sign=m:FindFirstChild('ShutSign',true)
     if shut and not sign then pcall(padSign,m)
     elseif sign then sign.Enabled=shut end
     -- (just bought: the ball swells once as it lights)
     if shutWas[m]==true and not shut then charge[m]=1 end
     shutWas[m]=shut
     shown[m]=-1
    end
    local changed=math.abs((shown[m] or -1)-k)>.01
    if changed then shown[m]=k end
    -- two slow waves that never line up, more of it the farther you are
    local far=math.clamp((d-FAR)/500,0,1)
    local w=math.noise(now*.9,n*7.3)+.5*math.noise(now*2.3,n*3.1+9)
    -- (a LOT more subtle: a few percent, slow)
    local dim=(.02+.05*far)*math.clamp(.5+w,0,1)
    local size=(1+(.01+.015*far)*w)*(1+(P.near-1)*math.clamp((600-d)/450,0,1))*(m:GetAttribute('Star') or 1)
    -- the ball swells and brightens while you stand on its pad
    local lamp=m:FindFirstChild('Lamp')
    -- your own charge on this pad
    local disc=m:FindFirstChild('Disc')
    if disc then
     -- (Dec 6: the charge is your hold on the pad's prompt, not standing.)
     local prompt=disc:FindFirstChild('LiftPad')
     if prompt and not hooked[prompt] then
      hooked[prompt]=true
      prompt.PromptButtonHoldBegan:Connect(function() holding[m]=true end)
      prompt.PromptButtonHoldEnded:Connect(function() holding[m]=nil end)
      prompt.PromptHidden:Connect(function() holding[m]=nil end)
      -- (the hold ends as it triggers: keep the ring full until the lift's glow takes over)
      prompt.Triggered:Connect(function() fill[m]=1;holding[m]=true;task.delay(.8,function() holding[m]=nil end) end)
     end
     local on=holding[m]==true
     local hold=math.max(.1,prompt and prompt.HoldDuration or m:GetAttribute('Hold') or 1.5)
     local f=fill[m] or 0
     if lifting and f>0 then f=1
     elseif on then f=math.min(1,f+dt/hold)
     else f=math.max(0,f-dt*S.DRAIN/hold) end
     fill[m]=f
     local segs=rings[m]
     if f>0 and not segs then segs=chargeRing(ringFolder,disc);rings[m]=segs end
     if segs then
      local N=#segs
      local n=math.floor(f*N+1e-6)
      local was=lit[m] or 0
      if n>was and audio and on then
       for i=was+1,n do
        if i%S.CHARGE.tickEvery==0 or i==N then
         pcall(function() audio:play('crystal_release_tink',nil,{level=.5,pitch=.8+1.1*i/N}) end)
        end
       end
       if n==N then pcall(function() audio:play('wx_dome_zap',nil,{level=.5,pitch=1.4}) end) end
      end
      lit[m]=n
      for i,p in ipairs(segs) do
       -- lit ones glow; the next one in breathes in as it fills
       local k=math.clamp(f*N-(i-1),0,1)
       local full=n>=N and (.5+.5*math.sin(now*30))*.4 or 0
       p.Transparency=k>0 and (1-k*.95)+full or (f>0 and .85 or 1)
       p.Color=k>=1 and MINT:Lerp(WHITE,full) or MINT
      end
      if f<=0 then for _,p in ipairs(segs) do p:Destroy() end;rings[m]=nil;lit[m]=0 end
     end
    end
    if lamp then
     local want=fill[m] or 0
     local have=charge[m] or 0
     if want~=have or have>0 then
      have+=(want-have)*math.min(1,dt*6)
      if math.abs(want-have)<.005 then have=want end
      charge[m]=have
      local pulse=1+.08*have*math.sin(now*(8+14*have))
      local L=m:GetAttribute('Lamp') or 1.7;local big=L/1.7
      lamp.Size=Vector3.one*L*(1+1.1*have)*pulse
      local light=lamp:FindFirstChildOfClass('PointLight')
      if light then light.Brightness=(4+6*have)*math.max(.75,big);light.Range=(26+16*have)*big end
      local halo=lamp:FindFirstChild('Halo')
      if halo then halo.Size=UDim2.fromScale((7+7*have)*big,(7+7*have)*big) end
     end
     -- it floats: a slow bob over its post
     local rest=lamp:GetAttribute('Rest')
     if typeof(rest)=='Vector3' and d<400 then lamp.Position=rest+Vector3.yAxis*(.28*math.sin(now*1.6+n)) end
    end
    local centre=base:FindFirstChild('StarCentre')
    -- the star and its soft core come from the ball itself
    if lamp and centre then
     centre.WorldPosition=lamp.Position
     local core=base:FindFirstChildOfClass('BillboardGui')
     if core then core.StudsOffsetWorldSpace=lamp.Position-base.Position end
    end
    for _,x in ipairs(base:GetChildren()) do
     if x:IsA('Beam') then
      local star=x:GetAttribute('Star')
      if star then
       x.Enabled=k>.01
       if k>.01 and centre then
        local tip=x.Attachment1
        if tip then
         local off=star==1 and Vector3.yAxis*P.up or star==2 and -Vector3.yAxis*math.min(P.up,4/size) or star==3 and right*P.side or -right*P.side
         tip.WorldPosition=centre.WorldPosition+off*size
        end
        x.Transparency=S.padRayFade(1-(1-P.ray)*(1-dim)*k)
       end
      elseif changed then
       local t=1-(1-(x:GetAttribute('Base') or .5))*k
       x.Enabled=k>.01
       x.Transparency=S.padBeamFade(t)
      end
     elseif x:IsA('BillboardGui') and changed then
      x.Enabled=k>.01
      local dot=x:FindFirstChild('Fade')
      if dot then dot.ImageTransparency=1-.65*k end
     end
    end
   end
  end
 end)
end

return S
