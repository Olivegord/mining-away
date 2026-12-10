-- Crew ability buttons and their effects.
-- One big round button per drone type. Breaking rocks fills it from the
-- bottom; a full button bounces and sparkles until tapped (Q / F / G, or
-- gamepad X / Y / L1). Every player sees every crew's abilities in the world.
local Crew=require('./CrewAbilities')
local UIS=game:GetService('UserInputService')
local Players=game:GetService('Players')
local View={};View.__index=View
View.Abilities=Crew
local KEYS={{Enum.KeyCode.Q,Enum.KeyCode.ButtonX,'Q'},{Enum.KeyCode.F,Enum.KeyCode.ButtonY,'F'},{Enum.KeyCode.G,Enum.KeyCode.ButtonL1,'G'}}
-- Flat UI (owner, Nov 25: "super flat and grid based ... no stupid prompts or
-- icons for everything"): square soot blocks, Builder Mono, no pictograms.
local INK=Color3.fromRGB(78,73,72)
local BONE=Color3.fromRGB(246,244,243)
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local WHITE=Color3.new(1,1,1)
local SIZE=84

local function corner(parent,radius)
 local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,0);c.Parent=parent;return c
end
local function label(parent,text,size,color)
 local l=Instance.new('TextLabel');l.BackgroundTransparency=1;l.Text=text;l.FontFace=MONO_BOLD
 l.TextColor3=color or BONE;l.TextScaled=true;l.TextStrokeColor3=INK;l.TextStrokeTransparency=1;l.Parent=parent
 local limit=Instance.new('UITextSizeConstraint');limit.MaxTextSize=size;limit.MinTextSize=8;limit.Parent=l
 return l
end
local function pulse(age,duration)
 if age<0 or age>duration then return 0 end
 return math.sin(age/duration*math.pi)*(1-age/duration)
end
local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end

-- True while the character stands on a square mining field.
function View.inField(world,position)
 local map=world and world:FindFirstChild('Map')
 local run=map and map:FindFirstChild('CrystalRun')
 if not run or not position then return false end
 for _,folder in ipairs(run:GetChildren()) do
  local part=folder:FindFirstChild('Field')
  if part and part:IsA('BasePart') and part:GetAttribute('WholeField') then
   local p=part.CFrame:PointToObjectSpace(position)
   if math.abs(p.X)<=part.Size.X*.5+3 and math.abs(p.Z)<=part.Size.Z*.5+3 and p.Y>-3 and p.Y<14 then return true end
  end
 end
 return false
end

-- The dig toolbar (owner, Nov 24: "it should be part of a toolbar system. so
-- you just press the button and its held, no need to hold. the plot selecter
-- is now part of this system too, where it is a sort of object you throw with
-- an arc, and then it places the plot"). Two slots while you are on the dig
-- field. Press one (tap, 1 / 2, V / E, gamepad D-pad left / down) to take that
-- tool out; press it again to put it away. One tool at a time.
--  * VACUUM: out means running (DigVacuum); nothing to hold down
--  * PLOT: the javelin. Hold to draw it back (a dotted arc to a landing
--    ring), let go to throw it along the camera. It sticks in and the plot
--    is stamped round it (server: DigPlot {point}) for the crew to dig out
--    (MA_DigPlot 'x0,z0,x1,z1,serial'; size and ground height in
--    MA_DigPlotSize / MA_DigGround). Owner, Nov 25: "please remove the
--    square that marks the edge of a field, instead just keep the flag, and
--    only remove the flag once the rock under it breaks": no square is drawn
--    (not while aiming, not on the stamp, not after); the javelin's flag is
--    the only mark. See "The javelin" below.
local PLOT_COLOR=Color3.fromRGB(255,226,160)
-- The flag that marks your plot is pure red (owner, Nov 25 later: "the parts
-- that matter are super cool and colorful"); the aiming arc stays pale.
local FLAG_COLOR=Color3.fromRGB(255,0,0)
local VACUUM_COLOR=Color3.fromRGB(120,226,214)
-- Owner, Nov 26: "in the game you will have vacuums and shovels ...
-- shovels should just be another item in the tool bar (no adding extra text
-- to that bar) so when the game starts out you just start digging with the
-- shovel, and your drones then help you". The PLOT slot (the javelin
-- marker) became the SHOVEL: click (tap, R2) to dig the rock in front of
-- you or under the cursor; hold to keep digging. Your first dig plants an
-- unseen flag the crew digs around, and digging outside it moves the flag
-- (server: DigShovel, scene.digSetFlag). With the Javelin Shovel gear, hold
-- instead draws the shovel back to throw it (the old javelin): the crew
-- starts where it lands, and you walk over to pull it out before you can
-- dig again (MA_ShovelOut).
local TOOLS={
 {id='vacuum',name='VACUUM',color=VACUUM_COLOR,keys={Enum.KeyCode.One,Enum.KeyCode.V,Enum.KeyCode.DPadLeft},hint='1'},
 {id='shovel',name='PICKAXE',color=PLOT_COLOR,keys={Enum.KeyCode.Two,Enum.KeyCode.E,Enum.KeyCode.DPadDown},hint='2'},
 -- The item loop (Items; docs/ITEM_LOOP.md): one-use items found in rock.
 -- The slot shows once you have found your first. Take it out (3), click
 -- where it should go (within Items.THROW) and it flies there, sticks and
 -- goes off (server UseItem). Its count is in the corner.
 -- (Owner, Dec 6: "make sure the toolbar does not have specific spots for
 -- each one. its like a minecraft hotbar, except if you are only holding
 -- three things there are only three squares. also add a little gap and
 -- divider line between hotbar cells for permanent things like shovel and
 -- temporary items". The two tools are permanent and always first; an
 -- item has a square only while you hold one, after a GAP with a line in
 -- it, in the order below; its number key is its place on the bar
 -- (NUMBER_KEYS, by self.order), D-pad right takes the first.)
 {id='sticky',name='STICKY',color=Color3.fromRGB(120,220,90),keys={},hint='',item='Sticky'},
 {id='quake',name='QUAKE',color=Color3.fromRGB(255,140,56),keys={},hint='',item='Quake'},
 {id='tesla',name='TESLA',color=Color3.fromRGB(96,220,255),keys={},hint='',item='Tesla'},
 {id='gravity',name='GRAVITY',color=Color3.fromRGB(214,96,255),keys={},hint='',item='Gravity'},
 {id='ramiel',name='RAMIEL',color=Color3.fromRGB(70,140,255),keys={},hint='',item='Ramiel'},
 {id='orbital',name='ORBITAL',color=Color3.fromRGB(255,96,72),keys={},hint='',item='Orbital'},
}
local GAP=22 -- px between the tools and the items, a line down its middle
local NUMBER_KEYS={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six,Enum.KeyCode.Seven,Enum.KeyCode.Eight,Enum.KeyCode.Nine}
local SLOT=80
local TILE_GLASS=.12 -- a toolbar tile's glass (Dec 8, soft)
local TILE_LINE=.78 -- and its hairline's transparency
local THROW_RANGE=46 -- studs (the server allows DigCube.PLOT.throw)
-- (Owner, Dec 3: "it highlights cells far away from you": the reach was 14
-- studs, two cells off. A pickaxe reaches the cell you stand on and the ones
-- next to it.)
local SKY_LINE=200 -- studs: over this you are up at the sky station (DigCube.GROUND+SKY_OVER), under it on the ground
local DIG_REACH=9 -- studs to a clicked rock (the server allows DigCube.SHOVEL.reach)
-- (Owner, Dec 3: "you can just spam": a blow every .34 s that grew with a
-- click-fast combo. Now a slower, heavier blow and no combo: every blow
-- counts the same, DigCube.SHOVEL.)
local SWING=.46 -- seconds a blow takes; it bites BITE in
local QUEUE=.25 -- a click this close to the end of a swing is kept for the next one
-- Rhythm: the server's DigCube.SHOVEL.combo (window, step, max), mirrored.
local COMBO={window=.8,step=0,max=1}
local BITE=SWING*.44 -- (the blade lands at the bottom of the drive: digPhase)
-- Hitstop (owner, Nov 27: "make digging more satisfying"): the swing holds
-- at contact for a beat, longer for the blow that breaks the rock, then
-- plays the rest of the scoop faster, so a scoop still takes SWING and the
-- rhythm (and the server's pace) is unchanged. Rock that holds rings the
-- pick in your hands; the blow that breaks it sinks in.
local HITSTOP={crack=.04,gem=.04,final=.09}
local HOLD_DRAW=.3 -- seconds held before a Javelin Shovel starts to draw back
local PICKUP=6.5 -- studs from the thrown shovel to pull it out
local THROW_MIN=8
local ARC_DOTS=24
local function fxPart(parent,name,color,shape)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color;p.Transparency=1
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
local function flatRing(part,at,diameter)
 part.Size=Vector3.new(.08,diameter,diameter);part.CFrame=CFrame.new(at)*CFrame.Angles(0,0,math.pi/2)
end
local function mix(a,b,t)
 local o={}
 for k,v in pairs(a) do o[k]=v+(b[k]-v)*t end
 return o
end

-- ===== The javelin (the plot marker) =====
-- Owner, Nov 24: "the vacuum and javelin placer need to be a LOT more
-- polished. javelin should actually have an animation wind up etc, some fov
-- work, and a much better arc, arrival and finish ... these tools need much
-- more FUN and impact".
--  * it is a javelin: a steel point, a wooden shaft with a grip wrap, a flag
--    and a glowing cap. It flies point first and sticks in point first (it
--    used to fly top first and flip over as it landed)
--  * your arms throw it (R15: a pose on the shoulders, right elbow and
--    waist; client only, so only you see it). Out, it rests over your right
--    shoulder. Hold to draw it back: you turn side on, the arm goes back,
--    the other arm points at the target. Let go: the arm whips over the top,
--    the body unwinds and follows through; it leaves the hand at the top of
--    the whip (RELEASE_AT)
--  * the camera: drawing back eases the field of view in (CHARGE_FOV) and
--    slides the camera over your right shoulder; the throw kicks it out wide
--    and the hit punches it back in
--  * the arc: the preview and the flight are one path, from the javelin's
--    point to the ground. Longer throws go higher (arcHeight); it leaves
--    fast, hangs a little at the top and dives at the end (hang), spinning
--    on its axis with a flex, and the ring where it will land tightens as
--    it comes down
--  * arrival: a short hit-stop on a strong throw, it drives in and springs
--    back up a touch, the shaft twangs (a fast damped wobble about the
--    point), and dirt, dust, chips, a ring of dust over the ground, a flash
--    and a scar
--  * finish: the plot is stamped round it (server DigPlot): a low thud and
--    the flag shakes out. No square (owner, Nov 25, above). The javelin then
--    stays standing (this supersedes Nov 24's "make it fade after it
--    lands") until the rock under it breaks: it drops with the rock, tips
--    and fades. A new plot or the plot ending pulls it out. If the server
--    refuses the spot it topples over and fades
local STAKE=1.8
local SHAFT=2.4*STAKE -- the foot (the base of the point) to the top
local POINT=.55*STAKE -- the steel point below the foot
local GRIP_AT=.42*SHAFT -- where the hand holds it, from the foot
local BURY=.45*STAKE -- how far the point ends up in the ground
local STEEL=Color3.fromRGB(176,182,196)
local WOOD=Color3.fromRGB(128,96,70)
local WRAP=Color3.fromRGB(70,58,64)
local CHARGE_TIME=1.0
-- (Owner, Nov 25: "plot placing javelin fov jump is hideous": the draw
-- went 12 degrees in, then the throw kicked 7 out while it snapped back, a
-- 19 degree swing in a blink. Now only a small zoom while drawing that
-- drifts back slowly; no kick on the throw, the hit or the reveal.)
local CHARGE_FOV=4 -- degrees in at full draw
local RELEASE_FOV=0 -- degrees out on a full throw
local HIT_FOV=0 -- degrees punched in on the hit
local SHOULDER=Vector3.new(1.8,.55,0) -- camera offset at full draw
local RELEASE_AT=.1 -- seconds into the whip it leaves the hand
local WHIP,FOLLOW,RECOVER=.17,.35,.45
local SETTLE=.45 -- seconds stuck in before the plot is asked for
local REFUSED=3 -- seconds without a plot before it counts as refused
-- Body poses (radians; dy studs). rx raises the right arm forward (pi is
-- straight up, more is back), rz takes it out to the side, ex bends the
-- elbow; lx / lz the left arm; wy turns the body (negative: right shoulder
-- back), wx leans it back; rh / lh swing the right / left leg forward,
-- rk / lk bend the knees (negative); dy drops the body (a crouch).
-- Owner, Nov 24: "make sure the javelin actually has an animation for
-- winding up". Drawing back is now a whole-body wind-up: from the carry
-- (ready) it first loads (coil: a dip, knees bend, the arm starts back, the
-- body starts to turn), then draws right back (drawn: side on, leaning
-- back, back leg behind and bent, front leg out, the other arm pointing),
-- and holds there breathing with tension. The throw whips the arm over the
-- top while the body unwinds forward onto the front leg and the back leg
-- swings through.
local POSES={
 rest={rx=0,rz=0,ex=0,lx=0,lz=0,wy=0,wx=0,rh=0,rk=0,lh=0,lk=0,dy=0},
 ready={rx=2.6,rz=.3,ex=.95,lx=.3,lz=-.12,wy=-.15,wx=0,rh=0,rk=0,lh=0,lk=0,dy=0},
 coil={rx=3.35,rz=.35,ex=.75,lx=.85,lz=-.2,wy=-.5,wx=.06,rh=-.2,rk=-.4,lh=.25,lk=-.35,dy=-.35},
 drawn={rx=4.55,rz=.2,ex=.2,lx=1.5,lz=-.25,wy=-.9,wx=.28,rh=-.45,rk=-.5,lh=.45,lk=-.15,dy=-.25},
 release={rx=1.4,rz=.12,ex=.45,lx=-.45,lz=-.1,wy=.55,wx=-.35,rh=.2,rk=-.25,lh=-.1,lk=-.35,dy=-.3},
 follow={rx=.55,rz=.05,ex=.25,lx=-.25,lz=0,wy=.35,wx=-.2,rh=.45,rk=-.7,lh=-.25,lk=-.2,dy=-.15},
 -- The shovel (owner, Nov 26: "new animation, less janky ... SO much
 -- better"): one whole-body scoop that loops. From the ready carry it
 -- winds up (raised high in both hands, body back, knees loading), drives
 -- the blade down hard (leaning in, dropping into a crouch, front foot
 -- planted), levers back against the rock, then flicks the load up and
 -- over to the left and settles back to ready.
 dig={rx=.8,rz=.05,ex=.5,lx=1,lz=-.05,wy=-.15,wx=-.04,rh=0,rk=-.08,lh=0,lk=-.08,dy=-.05},
 raise={rx=2.35,rz=.2,ex=1.05,lx=2.05,lz=-.1,wy=-.38,wx=.2,rh=-.08,rk=-.25,lh=.18,lk=-.12,dy=.04},
 drive={rx=.28,rz=0,ex=.1,lx=.42,lz=0,wy=.1,wx=-.45,rh=.22,rk=-.5,lh=-.12,lk=-.45,dy=-.5},
 lever={rx=.62,rz=.05,ex=.32,lx=.78,lz=-.05,wy=-.08,wx=.14,rh=.05,rk=-.38,lh=-.06,lk=-.32,dy=-.32},
 toss={rx=1.55,rz=-.15,ex=.72,lx=1.35,lz=.16,wy=.48,wx=.04,rh=0,rk=-.12,lh=.1,lk=-.1,dy=-.06},
}
-- Where a scoop is (0 to 1 through SWING): the pose and the shovel's tilt
-- above level (radians; negative is the blade down). Keyframes with their
-- own eases: a slow wind-up, a drive that accelerates into the rock (the
-- bite, BITE), a short lever, the toss and a settle. It starts and ends on
-- `dig`, so held scoops loop without a seam.
local DIG_KEYS={
 {u=0,pose='dig',tilt=-.55},
 {u=.3,pose='raise',tilt=.12,ease='out'},
 {u=.44,pose='drive',tilt=-1.3,ease='in'},
 -- (Dec 3: it is a pickaxe; the shovel's toss up and over is gone. The
 -- blow lands, the pick comes back out of the rock and settles.)
 {u=.62,pose='lever',tilt=-.72,ease='out'},
 {u=1,pose='dig',tilt=-.55,ease='inout'},
}
local function digPhase(u)
 u=math.clamp(u,0,1)
 for k=2,#DIG_KEYS do
  local b=DIG_KEYS[k]
  if u<=b.u then
   local a=DIG_KEYS[k-1]
   local t=(u-a.u)/(b.u-a.u)
   if b.ease=='in' then t=t*t*t
   elseif b.ease=='inout' then t=t<.5 and 4*t*t*t or 1-(-2*t+2)^3/2
   else t=ease(t) end
   return mix(POSES[a.pose],POSES[b.pose],t),a.tilt+(b.tilt-a.tilt)*t
  end
 end
 return mix(POSES.dig,POSES.dig,0),-.55
end
-- Seconds into a swing as the pose sees it (the hitstop held, then made up).
local function swingTime(sw,clock)
 local t=clock-sw.at
 local h=sw.hold
 if not h or t<=BITE then return t end
 if t<BITE+h then return BITE end
 return BITE+(t-BITE-h)*(SWING-BITE)/(SWING-BITE-h)
end
local COIL=.2 -- of the charge spent loading before it draws back
local function stakePart(parent,class,name,color,material)
 local p=Instance.new(class);p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Color=color;p.Material=material;p.Transparency=1;p.Parent=parent
 return p
end
-- A shovel, built along +Y from its foot (the blade hangs below the foot).
-- The thrown Javelin Shovel flies a flag; the one in your hand does not.
local function stake(parent,trail,bare)
 local s={parts={},clear=1}
 local function add(p,size,off,kind)
  p.Size=size;table.insert(s.parts,{part=p,size=size,off=off,kind=kind,y=off.Y})
  return p
 end
 -- The head: a steel pick across the foot (owner, Nov 26: "pickaxe (no
 -- longer shovel please change it)"), its two arms in the swing's plane
 -- (local Z), curving back toward the hands, each narrowing to a point.
 add(stakePart(parent,'Part','MarkerEye',STEEL,Enum.Material.Metal),Vector3.new(.26,.36,.32)*STAKE,CFrame.new(0,.02*STAKE,0),'point')
 for side=-1,1,2 do
  add(stakePart(parent,'Part','MarkerArm',STEEL,Enum.Material.Metal),Vector3.new(.15,.17,.5)*STAKE,CFrame.new(0,.05*STAKE,side*.38*STAKE)*CFrame.Angles(-side*.16,0,0),'point')
  add(stakePart(parent,'Part','MarkerPoint',STEEL,Enum.Material.Metal),Vector3.new(.09,.1,.34)*STAKE,CFrame.new(0,.15*STAKE,side*.74*STAKE)*CFrame.Angles(-side*.38,0,0),'point')
 end
 -- In hand the handle is a pick's (shorter, held near its end); the thrown
 -- Javelin Pickaxe keeps its long shaft and flag.
 local shaft=bare and SHAFT*.62 or SHAFT
 s.post=add(stakePart(parent,'Part','MarkerPost',WOOD,Enum.Material.Wood),Vector3.new(.16*STAKE,shaft,.16*STAKE),CFrame.new(0,shaft/2,0),'post')
 add(stakePart(parent,'Part','MarkerGrip',WRAP,Enum.Material.Fabric),Vector3.new(.2,.5,.2)*STAKE,CFrame.new(0,GRIP_AT,0),'fixed')
 if not bare then s.flag=add(stakePart(parent,'Part','MarkerFlag',FLAG_COLOR,Enum.Material.Fabric),Vector3.new(.05,.62,.95)*STAKE,CFrame.new(0,SHAFT-.36*STAKE,0),'flag') end
 -- The handle's end: a knob (the thrown one glows at the top).
 s.tip=add(stakePart(parent,'Part','MarkerTip',bare and WRAP or FLAG_COLOR,bare and Enum.Material.Fabric or Enum.Material.Neon),bare and Vector3.new(.22,.16,.22)*STAKE or Vector3.new(.62,.16,.16)*STAKE,CFrame.new(0,shaft,0),'fixed')
 if trail then
  -- A ribbon of light off the cap in flight.
  local a0=Instance.new('Attachment');a0.Position=Vector3.new(.3,0,0);a0.Parent=s.tip
  local a1=Instance.new('Attachment');a1.Position=Vector3.new(-.3,0,0);a1.Parent=s.tip
  local t=Instance.new('Trail');t.Attachment0=a0;t.Attachment1=a1;t.Lifetime=.35;t.LightEmission=.6
  t.Color=ColorSequence.new(Color3.new(1,1,1),PLOT_COLOR);t.FaceCamera=true;t.MinLength=.05
  t.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(1,1)})
  t.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,.1)})
  t.Parent=s.tip;s.trail=t
 end
 return s
end
-- A frame at `pos` whose UpVector is `up`, turned `roll` about it.
local function upFrame(pos,up,roll)
 local right=up:Cross(Vector3.yAxis)
 right=right.Magnitude>1e-3 and right.Unit or Vector3.xAxis
 local cf=CFrame.fromMatrix(pos,right,up)
 return roll and cf*CFrame.Angles(0,roll,0) or cf
end
-- Pose a javelin: `frame` is its foot, the shaft up its UpVector. `squash`
-- (-1 to 1) makes the shaft short and fat (or long and thin) for a moment;
-- `wave` swings the flag, `flap` scales how far it stands out.
local function poseStake(s,frame,transparency,wave,squash,flap)
 local q=squash or 0
 local long,fat=1-.22*q,1+.45*q
 for _,e in ipairs(s.parts) do
  local off=e.off
  if e.kind~='point' then off=off.Rotation+Vector3.new(off.X,e.y*long,off.Z) end
  local cf=frame*off
  if e.kind=='flag' then
   cf=cf*CFrame.Angles(0,math.sin(wave or 0)*.35,0)*CFrame.new(0,0,.5*STAKE*(flap or 1))
  elseif e.kind=='post' then
   local size=Vector3.new(e.size.X*fat,e.size.Y*long,e.size.Z*fat)
   if e.part.Size~=size then e.part.Size=size end
  end
  e.part.CFrame=cf
 end
 if s.clear~=transparency then
  s.clear=transparency
  for _,e in ipairs(s.parts) do e.part.Transparency=transparency end
 end
end
local function dropStake(s)
 for _,e in ipairs(s.parts) do e.part:Destroy() end
end
-- The R15 joints the throw poses (nil on R6: the javelin still flies, held
-- where the hand would be): a Motor6D or, with Roblox's avatar joint
-- upgrade, an AnimationConstraint. The pose is written to each joint's
-- Transform every physics step (applyTransforms, on PreSimulation, after the
-- Animator), on top of whatever animation is playing, the way animations
-- pose a rig. (Moving an AnimationConstraint's Attachment0 instead turned
-- the waist and legs in Play but not the shoulders.) What the Animator left
-- there is put back when the pose ends.
local function joint(character,partName,jointName)
 local p=character:FindFirstChild(partName)
 local m=p and p:FindFirstChild(jointName)
 if m and (m:IsA('Motor6D') or m:IsA('AnimationConstraint')) then return {inst=m} end
 return nil
end
local JOINTS={'rs','re','ls','waist','rh','rk','lh','lk','root'}
local function throwJoints(character)
 if not character then return nil end
 local rs,waist=joint(character,'RightUpperArm','RightShoulder'),joint(character,'UpperTorso','Waist')
 if not rs or not waist then return nil end
 return {character=character,rs=rs,re=joint(character,'RightLowerArm','RightElbow'),ls=joint(character,'LeftUpperArm','LeftShoulder'),waist=waist,
  rh=joint(character,'RightUpperLeg','RightHip'),rk=joint(character,'RightLowerLeg','RightKnee'),
  lh=joint(character,'LeftUpperLeg','LeftHip'),lk=joint(character,'LeftLowerLeg','LeftKnee'),root=joint(character,'LowerTorso','Root')}
end
function View:applyPose(pose,w)
 local character=self.refs.player.Character
 if self.joints and self.joints.character~=character then self.joints=nil end
 if w<.002 then self:restorePose();return end
 local j=self.joints
 if not j then
  j=throwJoints(character)
  if not j then return end
  self.joints=j
 end
 local function set(k,cf) if j[k] then j[k].want=cf end end
 set('rs',CFrame.Angles(pose.rx*w,0,pose.rz*w))
 set('re',CFrame.Angles(pose.ex*w,0,0))
 set('ls',CFrame.Angles(pose.lx*w,0,pose.lz*w))
 set('waist',CFrame.Angles(pose.wx*w,pose.wy*w,0))
 set('rh',CFrame.Angles(pose.rh*w,0,0))
 set('rk',CFrame.Angles(pose.rk*w,0,0))
 set('lh',CFrame.Angles(pose.lh*w,0,0))
 set('lk',CFrame.Angles(pose.lk*w,0,0))
 set('root',CFrame.new(0,pose.dy*w,0))
end
-- Every physics step: the pose on top of the Animator's Transform. (If the
-- Animator did not write a joint since last step, its last value is reused,
-- so the pose never stacks on itself.)
function View:applyTransforms()
 local j=self.joints
 if not j then return end
 for _,k in ipairs(JOINTS) do
  local e=j[k]
  if e and e.want and e.inst.Parent then
   local cur=e.inst.Transform
   local anim=(e.wrote and cur==e.wrote) and e.anim or cur
   e.anim=anim
   local new=e.want*anim
   e.inst.Transform=new;e.wrote=new
  end
 end
end
function View:restorePose()
 local j=self.joints
 if not j then return end
 for _,k in ipairs(JOINTS) do
  local e=j[k]
  if e and e.wrote and e.inst.Parent and e.inst.Transform==e.wrote then e.inst.Transform=e.anim end
 end
 self.joints=nil
end
-- Holding, drawing back, the whip and follow-through, then back to rest.
function View:stepPose(clock,dt,aiming,power)
 local pose,target
 local a=self.throwAnim
 if a then
  local t=clock-a.at
  if t<WHIP then local u=t/WHIP;pose=mix(a.from,POSES.release,u*u)
  elseif t<WHIP+FOLLOW then pose=mix(POSES.release,POSES.follow,ease((t-WHIP)/FOLLOW))
  elseif t<WHIP+FOLLOW+RECOVER then pose=mix(POSES.follow,POSES.rest,ease((t-WHIP-FOLLOW)/RECOVER))
  else self.throwAnim=nil;pose=POSES.rest end
  target=1
 elseif aiming then
  if not power then
   local sw=self.swing
   pose=digPhase(sw and math.clamp(swingTime(sw,clock)/SWING,0,1) or 1)
  elseif power<COIL then pose=mix(POSES.dig,POSES.coil,ease(power/COIL))
  else
   pose=mix(POSES.coil,POSES.drawn,1-(1-(power-COIL)/(1-COIL))^2)
   -- Held back: breathing with tension, harder at full draw.
   local b=math.sin(clock*7)*(.02+.03*power)
   pose.wx+=b;pose.rx+=b*1.5;pose.dy+=b*.5
  end
  target=1
 else
  -- Put away: the arm comes down the short way (from drawn back, down
  -- behind; not over the top).
  pose=self.lastPose or POSES.rest
  if pose.rx>math.pi then pose=table.clone(pose);pose.rx-=math.pi*2 end
  target=0
 end
 self.poseW=(self.poseW or 0)+(target-(self.poseW or 0))*math.min(1,dt*(target>0 and 14 or 8))
 self.lastPose=pose
 self:applyPose(pose,self.poseW)
end
-- The camera: in and over the shoulder as you draw back, kicked out wide by
-- the throw, punched in by the hit. Both are added on top of whatever else
-- sets them, and given back exactly.
function View:stepCamera(dt,charge)
 local cam=self.cam
 local reduced=self.refs.reduced and self.refs.reduced()
 cam.view+=(charge-cam.view)*math.min(1,dt*(charge>cam.view and 4 or 2))
 cam.kick*=math.exp(-dt*5.5)
 local fov=reduced and 0 or (-CHARGE_FOV*cam.view+cam.kick)
 local camera=workspace.CurrentCamera
 if camera and camera.CameraType~=Enum.CameraType.Scriptable then
  local d=fov-cam.fov
  if math.abs(d)>.01 then camera.FieldOfView=math.clamp(camera.FieldOfView+d,20,110);cam.fov=fov end
 end
 local character=self.refs.player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if cam.humanoid~=humanoid then cam.humanoid=humanoid;cam.offset=Vector3.zero end
 local want=reduced and Vector3.zero or SHOULDER*cam.view
 if humanoid and (want-cam.offset).Magnitude>.005 then
  humanoid.CameraOffset+=want-cam.offset;cam.offset=want
 end
end
function View:restoreCamera()
 local cam=self.cam
 if not cam then return end
 local camera=workspace.CurrentCamera
 if camera and cam.fov~=0 then camera.FieldOfView-=cam.fov end
 if cam.humanoid and cam.humanoid.Parent then cam.humanoid.CameraOffset-=cam.offset end
 cam.fov=0;cam.offset=Vector3.zero;cam.kick=0;cam.view=0
end
-- The pickaxe square's beat bar (MA_PickEvery 'kind|every', MA_PickCount
-- breaks left; 0 just after a release).
function View:stepBeat(s,clock)
 local player=self.refs.player
 local raw=player:GetAttribute('MA_PickEvery')
 local kind,every
 if type(raw)=='string' then
  local k,e=string.match(raw,'^(%a+)|(%d+)$')
  kind,every=k,tonumber(e)
 end
 local b=s.beat
 b.track.Visible=every~=nil and every>0
 if not b.track.Visible then return end
 local left=tonumber(player:GetAttribute('MA_PickCount')) or every
 if left<=0 or left>every then left=every end
 local done=(every-left)/every
 if done<b.shown-.3 then b.shown=done else b.shown+=(done-b.shown)*.3 end
 b.fill.Size=UDim2.fromScale(math.clamp(b.shown,0,1),1)
 local def=Shops and Shops.PICK_BEATS and Shops.PICK_BEATS[kind]
 b.fill.BackgroundColor3=def and Color3.fromRGB(def.color[1],def.color[2],def.color[3]) or Color3.new(1,1,1)
 local fade=1-(s.ks or 1)
 local ready=left==1
 b.fill.BackgroundTransparency=math.max(fade,ready and .3*(.5+.5*math.sin(clock*12)) or 0)
 b.track.BackgroundTransparency=.82+.18*fade
end
-- A beat's name floats up from where it went off, in its colour, with a
-- heavy thump (Shops.PICK_BEATS).
function View:beatWord(raw)
 local kind,_,x,y,z=string.match(raw,'^(%a+)|(%d+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)$')
 local def=Shops and Shops.PICK_BEATS and Shops.PICK_BEATS[kind]
 local F=Shops and Shops.Flat
 if not def or not F then return end
 local at=Vector3.new(tonumber(x) or 0,tonumber(y) or 0,tonumber(z) or 0)
 local color=Color3.fromRGB(def.color[1],def.color[2],def.color[3])
 local anchor=fxPart(self.plot.folder,'BeatWord',color,Enum.PartType.Ball);anchor.Transparency=1;anchor.Size=Vector3.one*.1;anchor.Position=at+Vector3.yAxis*3
 local bill=Instance.new('BillboardGui');bill.Name='Beat';bill.LightInfluence=0;bill.AlwaysOnTop=true;bill.MaxDistance=200
 bill.Size=UDim2.fromOffset(420,70);bill.Adornee=anchor;bill.Parent=anchor
 local word=F.label(bill,string.upper(def.name),46,color,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1)})
 F.shine(word,color)
 local grow=Instance.new('UIScale');grow.Scale=.4;grow.Parent=bill
 local TS=game:GetService('TweenService')
 TS:Create(grow,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 TS:Create(bill,TweenInfo.new(1.6,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{StudsOffsetWorldSpace=Vector3.yAxis*5}):Play()
 task.delay(1.1,function()
  if not word.Parent then return end
  TS:Create(word,TweenInfo.new(.5),{TextTransparency=1}):Play()
  local ink=word:FindFirstChild('Ink') or word:FindFirstChildOfClass('UIStroke');if ink then TS:Create(ink,TweenInfo.new(.5),{Transparency=1}):Play() end
 end)
 game:GetService('Debris'):AddItem(anchor,1.8)
 local audio=self.refs.audio
 if audio then
  pcall(function() audio:play('rubble_in',at,{level=1.3,pitch=.78});audio:play('gravel_clink',at,{level=.9,pitch=.9}) end)
 end
end
function View:buildTools()
 local refs=self.refs
 local bar=Instance.new('Frame');bar.Name='DigToolbar';bar.BackgroundTransparency=1;bar.Visible=false
 bar.AnchorPoint=Vector2.new(.5,1);bar.Size=UDim2.fromOffset(#TOOLS*(SLOT+4)-4,SLOT+8);bar.Parent=refs.gui
 local fit=Instance.new('UIScale');fit.Name='Fit';fit.Parent=bar
 local slots={}
 for i,tool in ipairs(TOOLS) do
  local holder=Instance.new('Frame');holder.Name='Slot_'..tool.id;holder.BackgroundTransparency=1
  holder.Size=UDim2.fromOffset(SLOT,SLOT);holder.Position=UDim2.fromOffset((i-1)*(SLOT+4),0);holder.Parent=bar
  -- Soft (owner, Dec 8: "make the toolbar ui fit the game"; the Dec 7 kit,
  -- Flat): a softly rounded block of pale glass with a faint hairline, its
  -- word black and bold in the middle, its key tiny and grey in a corner
  -- and a tiny dot of the tool's colour in the other. The tool in hand
  -- fills with its own colour (Flat.vivid: the paper mesh in it) and loses
  -- the line. (Was: dusk mesh squares with a bone band, Nov 26.)
  local F=Shops and Shops.Flat
  local ring=Instance.new('TextButton');ring.Name='Button';ring.Text='';ring.AutoButtonColor=false
  ring.Size=UDim2.fromOffset(SLOT,SLOT);ring.BackgroundColor3=F and F.GLASS or BONE;ring.BackgroundTransparency=TILE_GLASS;ring.BorderSizePixel=0;ring.Parent=holder
  local scale=Instance.new('UIScale');scale.Parent=ring
  local stroke
  if F then
   F.round(ring,F.radiusFor(SLOT,SLOT))
   stroke=F.hairline(ring,F.LINE,F.INK,TILE_LINE)
  else stroke=Instance.new('UIStroke');stroke.Thickness=0;stroke.Transparency=1;stroke.Parent=ring end
  local fill,mesh
  if F then
   fill=Instance.new('Frame');fill.Name='Fill';fill.BorderSizePixel=0;fill.Size=UDim2.fromScale(1,1);fill.BackgroundColor3=tool.color
   fill.ZIndex=ring.ZIndex;fill.Visible=false;fill.Active=false;fill.Parent=ring
   F.fillCorner(fill,ring)
   mesh=F.vivid(fill,tool.color)
  end
  local word=F and F.INK or INK
  local name=label(ring,tool.name:sub(1,1)..tool.name:sub(2):lower(),F and F.SIZE.chip or 17,word);name.Name='Name';name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.fromScale(.5,.54);name.Size=UDim2.fromScale(.84,.28)
  if F then name.FontFace=F.HEAVY end
  local key=label(ring,tool.hint,F and F.SIZE.tiny+2 or 14,F and F.MUTED or Color3.fromRGB(168,160,159));key.Name='Key';key.AnchorPoint=Vector2.new(0,0);key.Position=UDim2.fromOffset(10,8);key.Size=UDim2.fromOffset(14,14)
  local dot=Instance.new('Frame');dot.Name='Dot';dot.BorderSizePixel=0;dot.BackgroundColor3=tool.color;dot.AnchorPoint=Vector2.new(1,0)
  dot.Position=UDim2.new(1,-11,0,11);dot.Size=UDim2.fromOffset(8,8);dot.Parent=ring
  local round=Instance.new('UICorner');round.CornerRadius=UDim.new(1,0);round.Parent=dot
  ring.Activated:Connect(function() self:equip(tool.id) end)
  name.ZIndex=ring.ZIndex+2;key.ZIndex=ring.ZIndex+2;dot.ZIndex=ring.ZIndex+2
  local count
  if tool.item then
   -- How many you hold, in the corner opposite the key, in a deeper shade
   -- of the item's colour (it reads on the glass); no dot.
   dot.Visible=false
   count=label(ring,'0',18,tool.color:Lerp(Color3.new(0,0,0),.35));count.Name='Count';count.AnchorPoint=Vector2.new(1,0)
   count.Position=UDim2.new(1,-9,0,6);count.Size=UDim2.fromOffset(32,20);count.TextXAlignment=Enum.TextXAlignment.Right
   if F then count.FontFace=F.HEAVY end
   count.ZIndex=ring.ZIndex+2
  end
  slots[tool.id]={holder=holder,ring=ring,scale=scale,stroke=stroke,name=name,key=key,tool=tool,fill=fill,mesh=mesh,count=count,dot=dot,
   word=word,onFill=F and F.onColor(tool.color) or INK,countColor=count and count.TextColor3}
  if tool.id=='shovel' then
   -- The pick's beat (Shops.PICK_BEATS; owner, Dec 9): a thin pill along
   -- the foot of the square fills toward the next release in the beat's
   -- colour, and throbs when the next break sets it off. Tiny: decoration.
   local track=Instance.new('Frame');track.Name='Beat';track.BorderSizePixel=0;track.BackgroundColor3=F and F.INK or INK;track.BackgroundTransparency=.82
   track.AnchorPoint=Vector2.new(.5,1);track.Position=UDim2.new(.5,0,1,-8);track.Size=UDim2.new(1,-28,0,5);track.Visible=false;track.ZIndex=ring.ZIndex+2;track.Parent=ring
   do local r=Instance.new('UICorner');r.CornerRadius=UDim.new(1,0);r.Parent=track end
   local beatFill=Instance.new('Frame');beatFill.Name='Fill';beatFill.BorderSizePixel=0;beatFill.Size=UDim2.fromScale(0,1);beatFill.ZIndex=ring.ZIndex+3;beatFill.Parent=track
   do local r=Instance.new('UICorner');r.CornerRadius=UDim.new(1,0);r.Parent=beatFill end
   slots[tool.id].beat={track=track,fill=beatFill,shown=0}
  end
 end
 -- The line between the tools and the items (GAP): a hairline.
 local divider=Instance.new('Frame');divider.Name='Divider';divider.BorderSizePixel=0;divider.BackgroundColor3=Shops and Shops.Flat and Shops.Flat.INK or BONE
 divider.AnchorPoint=Vector2.new(.5,.5);divider.Size=UDim2.fromOffset(2,SLOT-30);divider.Visible=false;divider.Parent=bar
 do local r=Instance.new('UICorner');r.CornerRadius=UDim.new(1,0);r.Parent=divider end
 self.divider=divider
 local folder=Instance.new('Folder');folder.Name='DigPlot';folder.Parent=refs.localFX or workspace
 local dots={}
 for n=1,ARC_DOTS do
  local d=fxPart(folder,'ArcDot',PLOT_COLOR,Enum.PartType.Ball);d.Size=Vector3.one*.3;dots[n]=d
 end
 local landing=fxPart(folder,'ArcLanding',PLOT_COLOR,Enum.PartType.Cylinder)
 local fill=fxPart(folder,'ArcFill',PLOT_COLOR,Enum.PartType.Cylinder)
 self.bar=bar;self.slots=slots
 self.cam={fov=0,kick=0,view=0,offset=Vector3.zero}
 self.plot={folder=folder,dots=dots,landing=landing,fill=fill,
  held=stake(folder,false,true),throws={}}
end
-- Items held of `kind` (Items, the profile's toolbar), and whether you
-- have ever found one (the slot shows from then on).
function View:itemCount(kind)
 local profile=self.refs.profile and self.refs.profile()
 local Items=Shops and Shops.Items
 if not Items or not profile then return 0,false end
 if Items.known then return Items.count(profile,kind),Items.known(profile,kind) end
 return Items.count(profile,kind),type(profile.items)=='table' and ((profile.items.found or 0)>0 or Items.totalSources(profile)>0)
end
-- A thing you picked up flies into its place on the screen (owner, Dec 6:
-- "pickup up a non usable items animates it into the inventory square.
-- duh"). ItemView tells us as it is taken (`at`, where it was in the
-- world): an item flies into its toolbar square, a formula (not usable,
-- it goes to the drone bay) into the BAY button; a square of its colour
-- with the ink outline, on a curve, turning and shrinking, then the place
-- it lands flashes and pops.
function View:catchTarget(kind,source)
 if not source then
  for _,tool in ipairs(TOOLS) do
   local slot=self.slots and self.slots[tool.id]
   if tool.item==kind and slot and slot.holder.Visible and self.bar.Visible then return slot.ring end
  end
  -- (Its square comes a moment later, with the server's count: the bar
  -- until then; View:catch looks again every frame.)
  if self.bar and self.bar.Visible then return self.bar end
 end
 local gui=self.refs.player:FindFirstChildOfClass('PlayerGui')
 if not gui then return nil end
 local cached=self.bayButton
 if cached and cached.Parent and cached:IsDescendantOf(gui) then return cached end
 for _,o in ipairs(gui:GetDescendants()) do
  if o.Name=='bay' and o:IsA('GuiObject') and o.Parent and o.Parent.Name=='Menu' then self.bayButton=o;return o end
 end
 return nil
end
function View:catch(kind,source,at,color)
 local target=self:catchTarget(kind,source)
 local camera=workspace.CurrentCamera
 if not target or not camera or typeof(at)~='Vector3' then return end
 local layer=self.catchLayer
 if not layer or not layer.Parent then
  layer=Instance.new('ScreenGui');layer.Name='CatchFX';layer.IgnoreGuiInset=true;layer.ResetOnSpawn=false;layer.DisplayOrder=40
  layer.Parent=self.refs.player:FindFirstChildOfClass('PlayerGui')
  self.catchLayer=layer
 end
 local screen,onScreen=camera:WorldToViewportPoint(at)
 local from=Vector2.new(screen.X,screen.Y)
 if not onScreen then from=camera.ViewportSize*.5 end
 local GuiService=game:GetService('GuiService')
 local function targetCenter()
  local c=target.AbsolutePosition+target.AbsoluteSize*.5
  local g=target:FindFirstAncestorOfClass('ScreenGui')
  if g and not g.IgnoreGuiInset then c+=GuiService:GetGuiInset() end
  return c
 end
 color=typeof(color)=='Color3' and color or BONE
 local icon=Instance.new('Frame');icon.Name='Caught';icon.BorderSizePixel=0;icon.BackgroundColor3=color
 icon.AnchorPoint=Vector2.new(.5,.5);icon.Size=UDim2.fromOffset(46,46);icon.Position=UDim2.fromOffset(from.X,from.Y);icon.Parent=layer
 local shine=Instance.new('Frame');shine.BorderSizePixel=0;shine.BackgroundColor3=WHITE;shine.BackgroundTransparency=.35
 shine.Position=UDim2.fromOffset(6,6);shine.Size=UDim2.new(1,-12,0,8);shine.Parent=icon
 local stroke=Instance.new('UIStroke');stroke.Thickness=2;stroke.Color=Color3.fromRGB(30,29,34);stroke.LineJoinMode=Enum.LineJoinMode.Round;stroke.Parent=icon
 do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,12);c.Parent=icon;local c2=Instance.new('UICorner');c2.CornerRadius=UDim.new(1,0);c2.Parent=shine end
 local born=os.clock()
 local T=.62
 local lift=-120-math.random()*60
 local spin=(math.random()<.5 and -1 or 1)*(200+math.random()*160)
 local run=game:GetService('RunService')
 local conn
 conn=run.RenderStepped:Connect(function()
  local u=math.clamp((os.clock()-born)/T,0,1)
  target=self:catchTarget(kind,source) or target
  if not icon.Parent or not target.Parent then conn:Disconnect();icon:Destroy();return end
  local to=targetCenter()
  -- Up off the thing first, then a fast curve down into its place.
  local e=u*u*(3-2*u)
  local mid=from:Lerp(to,.35)+Vector2.new(0,lift)
  local p=from:Lerp(mid,e):Lerp(mid:Lerp(to,e),e)
  local grow=u<.15 and 1+1.2*(u/.15) or 2.2-1.6*((u-.15)/.85)
  icon.Position=UDim2.fromOffset(p.X,p.Y)
  icon.Size=UDim2.fromOffset(46*grow*.5,46*grow*.5)
  icon.Rotation=spin*u*(1-u)
  if u>=1 then
   conn:Disconnect();icon:Destroy()
   -- The place it landed flashes white and the sound says it is in.
   local flash=Instance.new('Frame');flash.Name='CatchFlash';flash.BorderSizePixel=0;flash.BackgroundColor3=WHITE
   flash.BackgroundTransparency=.15;flash.Size=UDim2.fromScale(1,1);flash.ZIndex=(target.ZIndex or 1)+6;flash.Parent=target
   local tw=game:GetService('TweenService'):Create(flash,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency=1})
   tw:Play();tw.Completed:Connect(function() flash:Destroy() end)
   self.catchAt=os.clock();self.catchTo=target
   self.refs.audio:play('sale_credit',nil,{level=.5,pitch=source and 1.4 or 1.8})
  end
 end)
end
-- Take a tool out, or put it away (pressing the one in your hand).
function View:equip(id)
 if not self.bar or not self.bar.Visible or self.throwAnim then return end
 if os.clock()<(self.equipAt or -10)+.12 then return end
 local slot=self.slots[id]
 if slot and slot.tool.item and self.tool~=id then
  local n=self:itemCount(slot.tool.item)
  if n<1 then
   -- None left: the block shakes no (its square is going).
   self.denyItemAt=os.clock()
   self.refs.audio:play('click',nil,{level=.5,pitch=.55})
   return
  end
 end
 self.equipAt=os.clock()
 local was=self.tool
 self.tool=(was~=id) and id or nil
 self.charging=nil
 self.refs.audio:play('click',nil,{level=.7,pitch=self.tool and 1.25 or .8})
 if self.tool=='shovel' then self.refs.audio:play('jav_stick',nil,{level=.18,pitch=1.6}) end
end
-- True while the vacuum is out (Client hands this to DigVacuum).
function View:vacuumHeld(): boolean
 return self.tool=='vacuum' and self.bar~=nil and self.bar.Visible
end
-- The javelin throw (owner, Nov 24: "it should be sorta like a javelin. you
-- hold down and the arc gets longer, and when you let go it launches in the
-- direction of the camera"). With it out you strafe (you face where the
-- camera faces); press and hold (mouse, touch, R2) to draw it back: the arc
-- stretches from THROW_MIN to THROW_RANGE over CHARGE_TIME; let go to throw
-- it along the camera.
function View:heading(root)
 local camera=workspace.CurrentCamera
 local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<1e-3 then flat=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
 return flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
end
-- Where a throw at `power` (0 to 1) lands, along the camera's heading.
function View:throwTarget(root,power,ground)
 local flat=self:heading(root)
 local e=1-(1-math.clamp(power,0,1))^2
 local at=root.Position+flat*(THROW_MIN+(THROW_RANGE-THROW_MIN)*e)
 local y=ground
 if workspace.Raycast and RaycastParams then
  -- The ground where it will land (down into a pit, up onto a rim).
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={self.refs.player.Character,self.refs.localFX,self.plot.folder}
  local r=workspace:Raycast(Vector3.new(at.X,root.Position.Y+30,at.Z),Vector3.new(0,-120,0),params)
  if r then y=r.Position.Y end
 end
 return Vector3.new(at.X,y,at.Z)
end
-- The flight path from the javelin's point to `to` (s from 0 to 1): a
-- parabola, higher for longer throws. hang(u) runs along it in time: fast
-- off the hand, slower over the top, fast into the ground.
local function arcHeight(from,to)
 return 3+.24*Vector3.new(to.X-from.X,0,to.Z-from.Z).Magnitude
end
local function arcAt(from,to,s)
 return from:Lerp(to,s)+Vector3.yAxis*arcHeight(from,to)*4*s*(1-s)
end
local HANG=.34
local function hang(u)
 return u+HANG*math.sin(2*math.pi*u)/(2*math.pi)
end
local function flightTime(from,to)
 return .5+.011*Vector3.new(to.X-from.X,0,to.Z-from.Z).Magnitude
end
-- Charge strength now (0 to 1), or nil when not drawing back.
function View:power()
 if not self.charging then return nil end
 return math.clamp((os.clock()-self.charging)/CHARGE_TIME,0,1)
end
-- Whether the Javelin Shovel gear is owned (hold draws a throw).
function View:canThrow()
 local profile=self.refs.profile and self.refs.profile()
 return Shops~=nil and Shops.gearLevel~=nil and profile~=nil and Shops.gearLevel(profile,'javelin')>0
end
-- The thrown shovel is still stuck in the ground somewhere.
function View:shovelOut()
 return typeof(self.refs.player:GetAttribute('MA_ShovelOut'))=='Vector3'
end
-- Mouse / touch / R2 down in the world with the shovel out: a scoop now;
-- held, more scoops (or, with the Javelin Shovel, the throw draws back).
-- `screen` is a touch's screen position. True if used.
function View:press(screen)
 -- (Reeling a geode in, GeodeGame: a click is your grip, not a swing.)
 if Players.LocalPlayer and Players.LocalPlayer:GetAttribute('MA_Reeling')==true then return true end
 local held=self.tool and self.slots[self.tool]
 if held and held.tool.item and self.bar and self.bar.Visible and self.root then
  self:throwItem(held.tool.item,screen and Vector2.new(screen.X,screen.Y) or nil)
  return true
 end
 if self.tool~='shovel' or not self.bar or not self.bar.Visible or not self.root or self.throwAnim then return false end
 self.down=os.clock();self.downScreen=screen and Vector2.new(screen.X,screen.Y) or nil
 if self:shovelOut() then
  self.refs.audio:play('click',nil,{level=.4,pitch=.6})
  return true
 end
 self:swingShovel(self.downScreen)
 return true
end
-- Let go of the mouse / touch / R2: stop digging.
function View:release()
 self.down=nil
 return false
end
-- The Javelin Shovel's throw is on the shovel's own key (2 / E / D-pad
-- down): hold it with the shovel in hand to draw back, let go to throw; a
-- tap still puts the shovel away. (Holding the mouse always digs; owner,
-- Nov 26: digging was "a horrible grating experience" partly because with
-- the gear every scoop needed its own click.)
function View:keyHold(down)
 if down then
  if self.tool=='shovel' and self.bar and self.bar.Visible and self:canThrow() and not self:shovelOut() and not self.throwAnim then
   self.keyDown=os.clock();return true
  end
  return false
 end
 local was=self.keyDown
 if not was then return false end
 self.keyDown=nil
 local power=self:power()
 if power then self.charging=nil;self:throwPlot(power)
 elseif os.clock()-was<HOLD_DRAW then self:equip('shovel') end
 return true
end
-- A world tap / click while the shovel is out belongs to it (Client asks
-- first so it does not also command drones).
function View:click()
 local held=self.tool and self.slots and self.slots[self.tool]
 if held and held.tool.item and self.bar~=nil and self.bar.Visible then return true end
 return (self.tool=='shovel' and self.bar~=nil and self.bar.Visible) or self.throwAnim~=nil or os.clock()<(self.plot and self.plot.firedAt or -10)+.3
end
-- Where a scoop goes: the rock under the cursor (or the touch) when it is
-- within DIG_REACH, else the rock just in front of you.
-- A loose buried gem (workspace.GemNodes, Loose) in pickaxe reach: the one
-- under the aim, else the nearest one in front of you. Its id and a point
-- on it, or nil. Off since the geodes come out on a rope (owner, Nov 27:
-- "hitting it does nothing"): the pickaxe only digs rock (GEM_SWINGS).
local GEM_SWINGS=false
function View:gemTarget(root,ray)
 if not GEM_SWINGS then return nil end
 local folder=workspace:FindFirstChild('GemNodes')
 if not folder then return nil end
 local loose={}
 for _,part in ipairs(folder:GetChildren()) do
  if part:GetAttribute('Loose')==true and (part:GetAttribute('BrokenAt') or 0)==0 then table.insert(loose,part) end
 end
 if #loose==0 then return nil end
 local function inReach(part)
  local d=part.Position-root.Position
  return Vector3.new(d.X,0,d.Z).Magnitude-(part:GetAttribute('Radius') or 2)<=DIG_REACH and math.abs(d.Y)<10
 end
 if ray then
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=loose
  local hit=workspace:Raycast(ray.Origin,ray.Direction*200,params)
  if hit and inReach(hit.Instance) then return hit.Instance:GetAttribute('GemNode'),hit.Position end
 end
 -- With a pointer the click decides: a miss on the gems is a rock blow.
 if ray then return nil end
 -- (No pointer, the gamepad: the nearest in reach, if roughly ahead.)
 local ahead=self:heading(root)
 local best,score=nil,math.huge
 for _,part in ipairs(loose) do
  if inReach(part) then
   local d=part.Position-root.Position
   local flat=Vector3.new(d.X,0,d.Z)
   local facing=flat.Magnitude<.5 and 1 or flat.Unit:Dot(ahead)
   if facing>-.2 and flat.Magnitude<score then best,score=part,flat.Magnitude end
  end
 end
 if best then
  local d=root.Position-best.Position
  local r=best:GetAttribute('Radius') or 2
  return best:GetAttribute('GemNode'),best.Position+Vector3.new(d.X,0,d.Z).Unit*r*.6
 end
 return nil
end
function View:digTarget(root,screen)
 local at,gem,toward,exact=self:digAim(root,screen)
 if gem then return at,gem end
 -- (Owner, Dec 6: "it just chooses seemingly random cells. fix that and
 -- completely fix that". The blow went to the cell ahead of the camera's
 -- look, whatever you pointed at and whichever way you faced, and the line
 -- ahead moved from blow to blow. Now, in order:
 --  1. the cell you point at (cursor or tap), when it is in reach and can
 --     be dug and is not the one you stand on;
 --  2. else the first cell past yours toward where you point (no pointer:
 --     the way your character faces), and the cell you have started on is
 --     kept until it breaks (DigCubeView Field:shovelAhead);
 --  3. the cell under you only when nothing else is left (Dec 4: "so that
 --     you do not fall down").)
 local dig=self.refs.dig and self.refs.dig()
 local face=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
 face=face.Magnitude>1e-3 and face.Unit or self:heading(root)
 if dig and exact and dig.shovelCell and dig.underfoot then
  local ok,point=pcall(function()
   local view,id=dig:shovelCell(at)
   if view and id and not dig:underfoot(root.Position,at) then
    local mid=dig:cellTop(view,id)
    if mid and Vector3.new(mid.X-root.Position.X,0,mid.Z-root.Position.Z).Magnitude<=DIG_REACH then return mid end
    return at
   end
   return nil
  end)
  if ok and point then return point end
 end
 if dig and dig.shovelAhead then
  local ok,point=pcall(function() return dig:shovelAhead(root.Position,toward or face,DIG_REACH) end)
  if ok and point then return point end
 end
 -- What you aimed at cannot be dug (too deep for your dig tool, sealed, a
 -- hole): the nearest rock that can, that way first.
 if dig and dig.shovelCell and dig.shovelNear then
  local ok,point=pcall(function()
   if dig:shovelCell(at) then return at end
   return dig:shovelNear(root.Position,toward or face,DIG_REACH)
  end)
  if ok and point then return point end
 end
 return at
end
function View:digAim(root,screen)
 local camera=workspace.CurrentCamera
 local ray
 if camera then
  if screen then ray=camera:ScreenPointToRay(screen.X,screen.Y)
  elseif UIS.MouseEnabled then local m=UIS:GetMouseLocation();ray=camera:ViewportPointToRay(m.X,m.Y) end
 end
 local gem,at=self:gemTarget(root,ray)
 if gem then return at,gem end
 local world=self.refs.world
 local folder=world and world:FindFirstChild('DigField')
 local toward=nil
 if ray and folder and workspace.Raycast then
  local rocks={}
  for _,holder in ipairs(folder:GetChildren()) do
   local rock=holder:FindFirstChild('Rock')
   if rock then table.insert(rocks,rock) end
  end
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=rocks
  local hit=#rocks>0 and workspace:Raycast(ray.Origin,ray.Direction*300,params)
  if hit then
   local d=hit.Position-root.Position
   local flat=Vector3.new(d.X,0,d.Z)
   -- In reach: exactly there, a little inside the face you clicked.
   if flat.Magnitude<=DIG_REACH and math.abs(d.Y)<12 then return hit.Position-hit.Normal*.35,nil,flat.Magnitude>.5 and flat.Unit or nil,true end
   toward=flat.Magnitude>.5 and flat.Unit or nil
  else
   -- Aimed at the sky: the way the cursor points.
   local f=Vector3.new(ray.Direction.X,0,ray.Direction.Z)
   toward=f.Magnitude>1e-3 and f.Unit or nil
  end
 end
 -- Out of reach: the rock in front of you on the way to where you clicked
 -- (never somewhere else), at the farthest point you can reach.
 if toward then
  for _,dist in ipairs({DIG_REACH*.6,3}) do
   local at=root.Position+toward*dist
   local y=self:rockY(at)
   if y and math.abs(y-root.Position.Y)<12 then return Vector3.new(at.X,y-.35,at.Z),nil,toward end
  end
 end
 local at=root.Position+(toward or self:heading(root))*3
 local y=self:rockY(at) or self.ground or (root.Position.Y-3)
 return Vector3.new(at.X,y-.3,at.Z),nil,toward
end
-- Where a thrown item lands: whatever the cursor (or touch) points at within
-- Items.THROW, else that way at full reach, dropped onto the ground there;
-- with no pointer (gamepad), straight ahead at two thirds of the reach.
function View:itemTarget(root,screen)
 local Items=Shops and Shops.Items
 local range=Items and Items.THROW or 46
 local camera=workspace.CurrentCamera
 local ray
 if camera then
  if screen then ray=camera:ScreenPointToRay(screen.X,screen.Y)
  elseif UIS.MouseEnabled then local m=UIS:GetMouseLocation();ray=camera:ViewportPointToRay(m.X,m.Y) end
 end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={self.refs.player.Character,self.plot and self.plot.folder}
 if self.refs.localFX then table.insert(skip,self.refs.localFX) end
 local drops=workspace:FindFirstChild('ItemDrops');if drops then table.insert(skip,drops) end
 params.FilterDescendantsInstances=skip
 local toward
 if ray then
  local hit=workspace:Raycast(ray.Origin,ray.Direction*400,params)
  if hit then
   local d=hit.Position-root.Position
   if Vector3.new(d.X,0,d.Z).Magnitude<=range and math.abs(d.Y)<36 then return hit.Position+hit.Normal*.3 end
  end
  local f=Vector3.new(ray.Direction.X,0,ray.Direction.Z)
  toward=f.Magnitude>1e-3 and f.Unit or nil
 end
 local at=root.Position+(toward or self:heading(root))*(toward and range-1 or range*.66)
 local r=workspace:Raycast(Vector3.new(at.X,root.Position.Y+30,at.Z),Vector3.new(0,-120,0),params)
 return Vector3.new(at.X,r and r.Position.Y+.3 or root.Position.Y-2.7,at.Z)
end
function View:throwItem(kind,screen)
 local clock=os.clock()
 if clock<(self.itemThrowAt or -10)+.4 then return end
 local n=self:itemCount(kind)
 if n<1 then self.denyItemAt=clock;return end
 self.itemThrowAt=clock
 local to=self:itemTarget(self.root,screen)
 self.refs.command:FireServer('UseItem',{kind=kind,point=to})
 self.refs.audio:play('flag_throw',nil,{level=.45,pitch=1.4})
 -- The last one leaves your hand with the pickaxe back in it.
 if n<=1 then self.tool='shovel';self.equipAt=clock end
end
function View:swingShovel(screen)
 local root=self.root
 local clock=os.clock()
 if not root then return end
 -- A click during a swing is not lost: it is the next swing.
 if clock<(self.swingAt or -10)+SWING*.95 then
  if clock>(self.swingAt or -10)+SWING-QUEUE then self.queued={screen=screen} end
  return
 end
 self.queued=nil
 local point,gem=self:digTarget(root,screen)
 local last=self.swing
 -- Same spot as the last blow (the server keeps that cell's progress).
 local sticky=not gem and last~=nil and not last.gem and (point-last.point).Magnitude<2.5
 -- Rhythm (COMBO, counted the same on the server).
 self.combo=0
 local d=Vector3.new(point.X-root.Position.X,0,point.Z-root.Position.Z)
 self.swing={at=clock,point=point,gem=gem,sticky=sticky,combo=self.combo,heading=d.Magnitude>.5 and d.Unit or self:heading(root)}
 self.swingAt=clock
end
-- The bite: the server breaks the rock there (DigShovel); here, a thunk,
-- a spray of dirt and a small camera beat.
function View:biteShovel(s)
 -- A loose gem: the pickaxe rings on it (its chips, flash and clink come
 -- from Presentation.GemNodes when the server counts the hit).
 if s.gem then
  self.refs.command:FireServer('DigShovel',{point=s.point,gem=s.gem})
  s.hold=HITSTOP.gem;s.holdAt=os.clock()
  return
 end
 local dig=self.refs.dig and self.refs.dig()
 -- The landing plot is never dug (DigCube.neverDug,
 -- Server F.blocked). Blind playtest, Dec 5: a blow there still threw up
 -- meadow rock that the vacuum took and the bag never got. Now it rings
 -- off the stone and says so.
 if dig and dig.solidAt and dig:solidAt(s.point) then
  s.hold=HITSTOP.crack;s.holdAt=os.clock()
  pcall(function() self.refs.audio:play('gravel_clink',s.point,{level=.5,pitch=1.5+math.random()*.1}) end)
  if self.refs.notify and os.clock()-(self.solidToldAt or 0)>6 then
   self.solidToldAt=os.clock()
   self.refs.notify('Solid stone here · dig out on the grass')
  end
  return
 end
 self.refs.command:FireServer('DigShovel',{point=s.point})
 -- How far into this cell after this blow: each bite sounds a little
 -- deeper into the rock and throws a little more dirt. Counted here as the
 -- blow lands (DigCubeView Field:predictShovel, the server's own count), so
 -- the cell cracks, heaves and breaks on the blow itself (owner, Nov 29:
 -- "hand mining is still not satisfying").
 local raw=self.refs.player:GetAttribute('MA_ShovelDig')
 local pr,final,guessed=0,false,false
 if dig and dig.predictShovel then
  -- (The server's own sum: the pickaxe you bought, Shops.PICKS, MA_PickPower.)
  local power=self.refs.player:GetAttribute('MA_PickPower')
  local ok,p,f=pcall(function() return dig:predictShovel(s.point,type(power)=='number' and power>0 and power or 1) end)
  if ok and p then pr,final,guessed=p,f==true,true end
 end
 if not guessed then
  -- (No chunk view here: the server's last word, as before.)
  local need=nil
  if type(raw)=='string' then
   local p,n=string.match(raw,'^[^|]+|%d+|([%d%.]+)|(%d+)$')
   pr=tonumber(p) or 0;need=tonumber(n)
  end
  final=need~=nil and s.sticky==true and raw~=self.lastDigRaw and pr*need+1+COMBO.step*(s.combo or 0)>=need-1e-3
 end
 self.lastDigRaw=raw
 s.final=final;s.hold=final and HITSTOP.final or HITSTOP.crack;s.holdAt=os.clock()
 if dig and dig.shovelBite then
  local root=self.root
  local toward=root and Vector3.new(s.point.X-root.Position.X,0,s.point.Z-root.Position.Z) or nil
  pcall(function() dig:shovelBite(s.point,pr,final,toward) end)
 end
 local audio=self.refs.audio
 local combo=(s.combo or 0)/COMBO.max
 -- Each blow in a run rings a step higher and lands a little heavier.
 audio:play('pick_strike',s.point,{level=.75+.25*pr,pitch=1.08-.16*pr+.1*combo+math.random()*.06})
 audio:play('gravel_clink',s.point,{level=.18+.12*pr+.12*combo,pitch=.9+.25*combo+math.random()*.12})
 -- (Owner, Dec 3: "too much fov and screenshake": no field of view punch
 -- on a blow; the break gives one small camera beat, Field:shovelBite.)
 if self.refs.reduced and self.refs.reduced() then return end
 local puff=fxPart(self.plot.folder,'ShovelDirt',PLOT_COLOR);puff.Size=Vector3.one*.2;puff.CFrame=CFrame.new(s.point+Vector3.yAxis*.4)
 local dirt=Instance.new('ParticleEmitter');dirt.Rate=0;dirt.Speed=NumberRange.new(3,7);dirt.SpreadAngle=Vector2.new(50,50)
 dirt.Lifetime=NumberRange.new(.35,.6);dirt.Acceleration=Vector3.new(0,-50,0);dirt.Drag=2
 dirt.Color=ColorSequence.new(Color3.fromRGB(150,120,92),Color3.fromRGB(110,92,78))
 dirt.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.4),NumberSequenceKeypoint.new(1,0)})
 dirt.EmissionDirection=Enum.NormalId.Top;dirt.Parent=puff
 local dust=Instance.new('ParticleEmitter');dust.Rate=0;dust.Speed=NumberRange.new(1.5,4);dust.SpreadAngle=Vector2.new(70,70)
 dust.Texture='rbxasset://textures/particles/smoke_main.dds';dust.Lifetime=NumberRange.new(.6,1);dust.Drag=3
 dust.Color=ColorSequence.new(Color3.fromRGB(214,200,182));dust.LightInfluence=1
 dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,2.4)})
 dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)})
 dust.EmissionDirection=Enum.NormalId.Top;dust.Parent=puff
 if dirt.Emit then dirt:Emit(math.floor(10+10*pr+8*combo));dust:Emit(math.floor(3+4*pr+3*combo)) end
 game:GetService('Debris'):AddItem(puff,1.6)
end
-- Let go: the whip starts; the javelin leaves the hand RELEASE_AT later
-- (stepHeld), for where you were aiming when you let go.
function View:throwPlot(power)
 local plot=self.plot
 local root=self.root
 if not plot or not root or self.tool~='shovel' or self.throwAnim then return end
 local ground=self.ground or (root.Position.Y-3)
 self.throwAnim={at=os.clock(),from=self.lastPose or POSES.drawn,power=power,to=self:throwTarget(root,power,ground),heading=self:heading(root)}
 plot.firedAt=os.clock()
 self.cam.kick+=RELEASE_FOV*(.35+.65*power)
 self.refs.audio:play('jav_whoosh',root.Position,{level=.6+.4*power,pitch=1.12-.2*power})
 self.refs.audio:play('flag_throw',root.Position,{level=.45+.25*power,pitch=1.1-.15*power})
end
-- Owner, Nov 24: "make it slow the movement speed when holding items". A
-- tool in hand takes TOOL_SLOW studs/s off your walk speed while it is out
-- (more while you draw the javelin back), added on top of whatever else
-- changes the speed and given back exactly.
local TOOL_SLOW={vacuum=6,shovel=0}
local DRAW_SLOW=5
function View:stepToolSlow()
 local character=self.refs.player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if self.slowHumanoid and self.slowHumanoid~=humanoid then self.slow=nil;self.slowHumanoid=nil end
 local want=self.tool and TOOL_SLOW[self.tool] or 0
 local power=self:power()
 if power then want+=math.floor(DRAW_SLOW*power*2+.5)/2 end
 local have=self.slow or 0
 if humanoid and want~=have then
  humanoid.WalkSpeed=math.max(0,humanoid.WalkSpeed-want+have)
  self.slow=want>0 and want or nil;self.slowHumanoid=want>0 and humanoid or nil
 end
end
-- The javelin in your hand: point forward along the throw, tipped up more as
-- you draw back, trembling at full draw; flat and forward through the whip.
-- Returns where its point is.
function View:stepHeld(root,now,clock,power)
 local plot=self.plot
 local a=self.throwAnim
 local fwd=a and a.heading or self:heading(root)
 local e=1-(1-(power or 0))^2
 local whip=a and math.clamp((clock-a.at)/WHIP,0,1) or 0
 local tilt=math.rad(18+16*e)
 if a then tilt=math.rad(18+16*(1-(1-a.power)^2))*(1-whip)+math.rad(4)*whip
 elseif not power then
  -- Digging: the blade down in front of you, through the scoop.
  local sw=self.swing
  local u=sw and swingTime(sw,clock)/SWING or 1
  if sw and u<1 then fwd=sw.heading end
  local _,t=digPhase(math.clamp(u,0,1))
  -- Held at contact: a tremble while rock holds; the breaking blow sinks in.
  if sw and sw.holdAt then
   local k=(clock-sw.holdAt)/sw.hold
   if k>=0 and k<1 then t+=sw.final and -.22*math.sin(k*math.pi) or .06*math.sin(clock*90)*(1-k) end
  end
  tilt=t+(u>=1 and .03*math.sin(now*2) or 0)
 end
 local along=(fwd*math.cos(tilt)+Vector3.yAxis*math.sin(tilt)).Unit
 local hand
 local character=root.Parent
 local rh=self.joints and character and character:FindFirstChild('RightHand')
 if rh and rh:IsA('BasePart') then
  local grip=rh:FindFirstChild('RightGripAttachment')
  hand=grip and grip:IsA('Attachment') and grip.WorldPosition or rh.Position
 else
  -- (No arm pose on this rig: held over the shoulder, drawn back by hand.)
  hand=root.CFrame:PointToWorldSpace(Vector3.new(1.1,1.5,-.2))-fwd*(1.5*e)+Vector3.yAxis*(.3*e)
  if a then hand+=fwd*(2.4*whip*whip) end
 end
 if power and power>=1 and not a then hand+=Vector3.new(math.sin(now*47),math.sin(now*53),math.sin(now*41))*.025 end
 local foot=hand+along*GRIP_AT
 poseStake(plot.held,upFrame(foot,-along,0),0,now*5,0,1)
 return foot+along*POINT
end
function View:hideHeld()
 poseStake(self.plot.held,CFrame.new(0,-500,0),1)
end
function View:stepPlot(now,root)
 local plot=self.plot
 if not plot then return end
 local player=self.refs.player
 local clock=os.clock()
 local dt=math.clamp(clock-(self.plotStep or clock),0,.1);self.plotStep=clock
 local digging=player:GetAttribute('MA_Digging')==true
 local size=tonumber(player:GetAttribute('MA_DigPlotSize'))
 local ground=tonumber(player:GetAttribute('MA_DigGround'))
 local raw=player:GetAttribute('MA_DigPlot')
 local x0,z0,x1,z1,serial
 if type(raw)=='string' then
  local a,b,c,d,e=string.match(raw,'^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%d+)$')
  x0,z0,x1,z1,serial=tonumber(a),tonumber(b),tonumber(c),tonumber(d),tonumber(e)
 end
 -- (Owner, Dec 4 later: "when you hit the ground your toolbar should appear.
 -- not when you walk off the pad".) The bar comes up the moment you touch
 -- down anywhere on the ground, the landing plot too, and stays while you are
 -- down there; it goes when you are lifted back up to the station (over
 -- SKY_LINE). Digging still needs open rock (the server's MA_Digging).
 if root then
  if root.Position.Y>SKY_LINE then self.grounded=false
  elseif not self.grounded then
   local hum=root.Parent and root.Parent:FindFirstChildOfClass('Humanoid')
   if hum and hum.FloorMaterial~=Enum.Material.Air then self.grounded=true end
  end
 end
 local show=root~=nil and ((digging and size~=nil) or self.grounded==true) and not self.refs.hidden()
 self.root=root;self.ground=ground
 -- In and out on the film's curves (owner, Nov 26: "ui should animate in
 -- and out"): the bar rises from below, its slots turning in from 30
 -- degrees one after another; it drops away faster.
 if show~=self.barWant then self.barWant=show;self.barAt=clock end
 local reducedUI=self.refs.reduced and self.refs.reduced()
 local since=clock-(self.barAt or -10)
 local function expoOut(t) t=math.clamp(t,0,1);return t>=1 and 1 or 1-2^(-10*t) end
 local function expoIn(t) t=math.clamp(t,0,1);return t<=0 and 0 or 2^(10*(t-1)) end
 local barK=show and expoOut(since/.55) or 1-expoIn(since/.3)
 if reducedUI then barK=show and 1 or 0 end
 self.bar.Visible=barK>.001
 do
  local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
  self.bar.Position=UDim2.new(.5,0,1,(touch and -20 or -14)+math.floor(90*(1-barK)+.5))
 end
 -- An item's square is on the bar only while you hold one (Dec 6, the
 -- hotbar); it turns in each time it comes, after the gap and its line.
 local placed=0
 local x=0
 local order={}
 local tools,items=0,0
 for _,tool in ipairs(TOOLS) do
  local slot=self.slots[tool.id]
  local shown=true
  if tool.item then shown=self:itemCount(tool.item)>0 end
  if shown and not slot.shownAt then slot.shownAt=clock end
  if not shown then slot.shownAt=nil;slot.xs=nil end
  slot.holder.Visible=shown
  if shown then
   if tool.item and items==0 then
    items=1
    if tools>0 then
     self.divider.Position=UDim2.fromOffset(x-2+GAP*.5,SLOT*.5)
     x+=GAP
    end
   elseif tool.item then items+=1
   else tools+=1 end
   placed+=1
   slot.x=x
   x+=SLOT+4
   table.insert(order,tool.id)
   slot.place=#order
   slot.key.Text=#order<=#NUMBER_KEYS and tostring(#order) or ''
  end
 end
 self.order=order
 self.divider.Visible=tools>0 and items>0
 self.divider.BackgroundTransparency=.7+.3*(1-barK)
 local full=math.max(SLOT,x-4)
 self.bar.Size=UDim2.fromOffset(full,SLOT+8)
 do
  -- (Owner, Dec 1: "make hud readible ESPECIALLY on mobile".) The full bar
  -- ran under the thumbstick and the jump button on a phone. On a touch
  -- screen it fits between them (about 170 px kept each side), and on any
  -- screen it never runs off the edges.
  local camera=workspace.CurrentCamera
  local vw=camera and camera.ViewportSize.X or 1200
  local k=math.clamp((vw-(UIS.TouchEnabled and 340 or 40))/full,.55,1)
  local fit=self.bar:FindFirstChild('Fit')
  if fit and fit.Scale~=k then fit.Scale=k end
 end
 local n=0
 for i,tool in ipairs(TOOLS) do
  local slot=self.slots[tool.id]
  if slot.holder.Visible then n+=1 end
  local ks=show and expoOut((since-.07*(i-1))/.5) or 1-expoIn((since-.04*(#TOOLS-i))/.26)
  if tool.item and slot.shownAt then ks=math.min(ks,show and expoOut((clock-slot.shownAt)/.5) or ks) end
  if reducedUI then ks=show and 1 or 0 end
  -- (Soft, Dec 8: they rise in and fade, no turn.)
  slot.ring.Rotation=0
  -- (Squares slide to their new places as items come and go.)
  local gx=slot.x or math.max(0,n-1)*(SLOT+4)
  slot.xs=(slot.holder.Visible and slot.xs) and slot.xs+(gx-slot.xs)*math.min(1,dt*14) or gx
  slot.holder.Position=UDim2.fromOffset(math.floor(slot.xs+.5),math.floor(26*(1-ks)+.5))
  slot.ring.BackgroundTransparency=TILE_GLASS+(1-TILE_GLASS)*(1-ks)
  if slot.fill then slot.fill.BackgroundTransparency=1-ks end
  if slot.mesh then slot.mesh.ImageTransparency=1-ks end
  if slot.dot then slot.dot.BackgroundTransparency=1-ks end
  slot.ks=ks
  slot.name.TextTransparency=1-ks
  slot.key.TextTransparency=1-ks
  if slot.count then slot.count.TextTransparency=1-ks end
 end
 -- An item came in (picked up, or dropped to you by a research drone).
 local got=player:GetAttribute('MA_ItemGot')
 if got~=self.itemGot then
  if self.itemGot~=nil and type(got)=='string' then
   self.itemGotAt=clock
   self.refs.audio:play('sale_credit',nil,{level=.55,pitch=1.7})
  end
  self.itemGot=got
 end
 -- A pick's beat went off (server MA_PickBeat 'kind|serial|x|y|z'): its name
 -- floats up from the blow.
 local beatRaw=player:GetAttribute('MA_PickBeat')
 if beatRaw~=self.pickBeat then
  if self.pickBeat~=nil and type(beatRaw)=='string' then pcall(function() self:beatWord(beatRaw) end) end
  self.pickBeat=beatRaw or false
 end
 -- The item in hand: a ring where it would land. None left: back to the pickaxe.
 local heldSlot=self.tool and self.slots[self.tool]
 if heldSlot and heldSlot.tool.item and self:itemCount(heldSlot.tool.item)<1 and clock>(self.itemThrowAt or -10)+.6 then self.tool=nil end
 if heldSlot and heldSlot.tool.item and show and root and self.tool==heldSlot.tool.id then
  local mark=self.itemMark
  if not mark then
   mark=fxPart(self.plot.folder,'ItemAim',heldSlot.tool.color,Enum.PartType.Cylinder);self.itemMark=mark
  end
  local Items=Shops and Shops.Items
  local item=Items and Items.ITEMS[heldSlot.tool.item]
  local to=self:itemTarget(root,nil)
  if item and item.use=='aim' then
   -- Ramiel: a thin strip on the ground where its trench will run.
   local dir=Vector3.new(to.X-root.Position.X,0,to.Z-root.Position.Z)
   dir=dir.Magnitude>.5 and dir.Unit or self:heading(root)
   local len=item.length or 40
   local mid=Vector3.new(root.Position.X,to.Y,root.Position.Z)+dir*(3+len*.5)
   mark.Shape=Enum.PartType.Block
   mark.Size=Vector3.new(2*(item.width or 2)*(1+.05*math.sin(now*8)),.06,len)
   mark.CFrame=CFrame.lookAt(mid+Vector3.yAxis*.12,mid+Vector3.yAxis*.12+dir)
  else
   if mark.Shape~=Enum.PartType.Cylinder then mark.Shape=Enum.PartType.Cylinder end
   flatRing(mark,to+Vector3.yAxis*.12,2*(item and item.radius or 6)*(1+.04*math.sin(now*8)))
  end
  mark.Color=heldSlot.tool.color
  mark.Transparency=.72
 elseif self.itemMark then self.itemMark.Transparency=1 end
 -- A tool stays in hand through a short hide (a menu, a step off the field
 -- edge): it pauses and picks up again (owner, Nov 24: the vacuum should
 -- "not randomly pause"). Away longer than 2.5 s, it is put away.
 if show then self.hideAt=nil
 elseif self.tool then
  self.hideAt=self.hideAt or clock
  if clock-self.hideAt>2.5 then self.tool=nil end
 end
 self:stepToolSlow()
 if show then
  local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled

  for id,s in pairs(self.slots) do
   local out=self.tool==id
   if s.count then
    local n=self:itemCount(s.tool.item)
    s.count.Text='\u{00D7}'..tostring(n) -- (a count, not another key number)
    s.name.TextTransparency=math.max(n<1 and .55 or 0,s.name.TextTransparency)
    s.count.TextTransparency=s.name.TextTransparency
   end
   s.key.Visible=not touch
   -- In hand: the tile fills with the tool's colour, its words in
   -- whatever reads on it, no line, no dot.
   if s.fill then s.fill.Visible=out end
   s.name.TextColor3=out and s.onFill or s.word
   if s.count then s.count.TextColor3=out and s.onFill or s.countColor end
   if s.dot and not s.tool.item then s.dot.Visible=not out end
   if s.beat then self:stepBeat(s,clock) end
   if s.stroke then s.stroke.Transparency=out and 1 or TILE_LINE+(1-TILE_LINE)*(1-(s.ks or 1)) end
   local pop=pulse(clock-(self.equipAt or -10),.22)
   s.scale.Scale=1+(out and .05*pop or 0)
   if s.tool.item then
    -- A new one in it: the block jumps; none left: it shakes no.
    s.scale.Scale+=.16*pulse(clock-(self.itemGotAt or -10),.32)
    s.ring.Rotation+=6*math.sin((clock-(self.denyItemAt or -10))*40)*(1-math.clamp((clock-(self.denyItemAt or -10))/.3,0,1))
   end
  end
  if self.tool=='vacuum' then self.slots.vacuum.scale.Scale=1+.01*math.sin(now*30) end
 end
 -- The thrown shovel: away from when it leaves the hand until you pull it
 -- out (the server says MA_ShovelOut). Its slot dims meanwhile.
 local out=player:GetAttribute('MA_ShovelOut')
 local away=typeof(out)=='Vector3'
 for _,t in ipairs(plot.throws) do if t.state=='fly' or t.state=='stuck' or t.state=='wait' then away=true end end
 if self.throwAnim and self.throwAnim.fired then away=true end
 do local n=self.slots.shovel.name;n.TextTransparency=math.max(away and .6 or 0,n.TextTransparency) end
 if typeof(out)=='Vector3' and root then
  -- Walk over to it to pull it out.
  local d=out-root.Position
  if Vector3.new(d.X,0,d.Z).Magnitude<=PICKUP and math.abs(d.Y)<30 and clock>=(self.pickAskAt or 0) then
   self.pickAskAt=clock+.5
   self.refs.command:FireServer('ShovelPickup')
  end
 end
 if self.wasOut and typeof(out)~='Vector3' then
  self.refs.audio:play('jav_stick',root and root.Position or nil,{level=.45,pitch=1.2})
  self.refs.audio:play('click',nil,{level=.6,pitch=1.3})
 end
 self.wasOut=typeof(out)=='Vector3'
 local y=(ground or (root and root.Position.Y-3) or 0)+.14
 -- A thrown shovel's plot: once it has settled the server stamps it (a
 -- thud, revealPlot) and it shakes its flag out and stays until pulled out.
 -- (The flag a dig plants is never shown, owner, Nov 26: "imaginary".)
 if x0 and serial then
  if serial~=plot.serial then
   local mine
   for i=#plot.throws,1,-1 do
    local t=plot.throws[i]
    if t.state=='wait' and not mine then mine=t;t.state='planted';t.serial=serial;t.revealAt=clock end
   end
   if mine then self:revealPlot(x0,z0,x1,z1,y) end
   plot.serial=serial;plot.stampedAt=clock
  end
 else plot.serial=nil end
 for _,t in ipairs(plot.throws) do
  if t.state=='planted' or t.state=='drop' then
   if typeof(out)=='Vector3' then t.sawOut=true
   elseif t.state=='planted' and (t.sawOut or clock-(t.revealAt or clock)>3) then t.state='pull';t.pullAt=clock end
  end
 end
 -- The shovel in hand: the arm poses it; a click scoops (stepped here);
 -- with the Javelin Shovel, holding draws it back and stretches a dotted
 -- arc to a landing ring.
 local holding=show and self.tool=='shovel' and root~=nil and not self.throwAnim and not away
 if not holding then self.charging=nil;self.down=nil end
 if not holding then self.keyDown=nil end
 if holding and self.keyDown and not self.charging and clock-self.keyDown>=HOLD_DRAW then
  self.charging=clock;self.fullAt=nil
  self.refs.audio:play('flag_charge',nil,{level=.8})
 end
 if holding and not self.charging and clock>=(self.swingAt or -10)+SWING then
  if self.down then self:swingShovel(self.downScreen)
  elseif self.queued then self:swingShovel(self.queued.screen) end
 end
 if not holding then self.queued=nil end
 -- The cell the next blow lands on, outlined (DigCubeView Field:aimShovel;
 -- owner, Nov 29: "it is also unclear WHAT you are hitting"): under the
 -- cursor (or ahead, on a gamepad); through a swing, the one it is hitting.
 do
  local dig=self.refs.dig and self.refs.dig()
  if dig and dig.aimShovel then
   local at=nil
   if holding and not self.charging and root then
    local cur=self.swing
    if cur and not cur.gem and clock-cur.at<SWING+.08 then at=cur.point
    elseif UIS.MouseEnabled or UIS.GamepadEnabled then at=self:digTarget(root,nil) end
   end
   pcall(function() dig:aimShovel(at) end)
  end
 end
 local sw=self.swing
 if sw and not sw.bit and clock-sw.at>=BITE then
  sw.bit=true
  if holding and not self.charging then self:biteShovel(sw) end
 end
 local swinging=holding and sw~=nil and clock-sw.at<SWING and not self.charging
 local power=holding and self:power() or nil
 if power and power>=1 and not self.fullAt then
  -- Fully drawn: a soft cloth snap.
  self.fullAt=clock
  self.refs.audio:play('flag_charge',nil,{level=.6,pitch=.78})
 end
 self:stepPose(clock,dt,holding,power)
 self:stepCamera(dt,power and (1-(1-power)^2) or 0)
 local a=self.throwAnim
 local character=root and root.Parent
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 -- You face the camera's way while drawing back, and the rock while you dig.
 local facing=(power~=nil or swinging or (a and clock-a.at<WHIP+.2)) and root~=nil
 if facing and humanoid then
  local flat=a and a.heading or (power==nil and sw and sw.heading) or self:heading(root)
  if humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
  -- Turn toward it quickly but not in one frame (a snap each scoop jarred).
  local look=root.CFrame.LookVector;look=Vector3.new(look.X,0,look.Z)
  if look.Magnitude>1e-3 and not a then flat=look.Unit:Lerp(flat,math.min(1,dt*18));if flat.Magnitude>1e-3 then flat=flat.Unit end end
  root.CFrame=CFrame.lookAt(root.Position,root.Position+flat)
 elseif self.turned then
  if self.turned.Parent and self.tool~='vacuum' then self.turned.AutoRotate=true end
  self.turned=nil
 end
 local point
 if root and (holding or (a and not a.fired)) then point=self:stepHeld(root,now,clock,power) else self:hideHeld() end
 -- It leaves the hand at the top of the whip.
 if a and not a.fired and clock-a.at>=RELEASE_AT and point then
  a.fired=true
  self:launch(point,a.to,a.power)
  self:hideHeld()
 end
 if power and size and point then
  local p=power
  local to=self:throwTarget(root,p,ground or root.Position.Y-3)
  for n,d in ipairs(plot.dots) do
   local u=((n-1)+(now*2.6)%1)/ARC_DOTS
   local s=hang(u)
   d.CFrame=CFrame.new(arcAt(point,to,s))
   d.Size=Vector3.one*(.18+.18*u)
   d.Transparency=.08+.55*u*u
  end
  local beat=1+.1*math.sin(now*10)
  flatRing(plot.landing,to+Vector3.yAxis*.12,(2.8-.6*p)*beat)
  plot.landing.Transparency=.25
  -- The ring fills as the throw is drawn back, and flashes at full.
  local full=power>=1
  flatRing(plot.fill,to+Vector3.yAxis*.1,math.max(.05,(2.8-.6*p)*p*.92))
  plot.fill.Transparency=full and .35+.2*math.sin(now*14) or .62
 else
  for _,d in ipairs(plot.dots) do d.Transparency=1 end
  plot.landing.Transparency=1;plot.fill.Transparency=1
 end
 self:stepThrows(now,clock,dt)
end
-- Off it goes: from the javelin's point along the arc to `to`.
function View:launch(from,to,power)
 local plot=self.plot
 local T=flightTime(from,to)
 local t={state='fly',from=from,to=to,at=os.clock(),T=T,power=power,stake=stake(plot.folder,true),spin=(math.random()<.5 and -1 or 1)*(7+5*power)}
 -- The ring where it will come down, tightening as it falls.
 t.ring=fxPart(plot.folder,'ThrowRing',PLOT_COLOR,Enum.PartType.Cylinder)
 table.insert(plot.throws,t)
 if (to-from).Magnitude>14 then self.refs.audio:play('jav_fly',from:Lerp(to,.3),{level=.5+.5*power,pitch=1.05-.1*power}) end
end
-- The hit: dirt, dust, chips, a ring of dust over the ground, a flash and a
-- scar; a short hit-stop on a strong throw, the camera punched in.
local CHIP_COLOR=Color3.fromRGB(128,112,98)
function View:landJavelin(t,clock)
 t.state='stuck';t.landAt=clock
 -- The rock it went into, to see when that breaks (stepThrows).
 t.rockY=self:rockY(t.to)
 local power=t.power or 0
 local audio=self.refs.audio
 audio:play('jav_stick',t.to,{level=.7+.3*power,pitch=1.05-.12*power})
 audio:play('flag_land',t.to,{level=.6+.3*power})
 if self.refs.presentation then self.refs.presentation:cameraBeat(power>.6 and 'Split' or 'Pop',t.to,workspace:GetServerTimeNow(),.45+.6*power) end
 self.cam.kick-=HIT_FOV*(.45+.55*power)
 local reduced=self.refs.reduced and self.refs.reduced()
 if self.refs.freeze and power>.35 and not reduced then
  self.refs.freeze(.04+.05*power,{light=true,punch=1.5+2*power,shake=.04+.04*power,tint=PLOT_COLOR})
 end
 -- Stuck in at the angle it came in (about half of it, so it reads upright).
 local inDir=t.dir or Vector3.new(0,-1,0)
 t.lean=((-inDir):Lerp(Vector3.yAxis,.5)).Unit
 local side=Vector3.yAxis:Cross(t.lean)
 t.wobAxis=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
 if t.ring then t.ring:Destroy();t.ring=nil end
 if t.stake.trail then t.stake.trail.Enabled=false end
 t.chips={}
 if reduced then return end
 local folder=self.plot.folder
 local puff=fxPart(folder,'MarkerPuff',PLOT_COLOR);puff.Size=Vector3.one*.2;puff.CFrame=CFrame.new(t.to)
 local dirt=Instance.new('ParticleEmitter');dirt.Rate=0;dirt.Speed=NumberRange.new(9,18+8*power);dirt.SpreadAngle=Vector2.new(50,50)
 dirt.Lifetime=NumberRange.new(.35,.7);dirt.Acceleration=Vector3.new(0,-50,0);dirt.Drag=2
 dirt.Color=ColorSequence.new(Color3.fromRGB(150,120,92),Color3.fromRGB(110,92,78))
 dirt.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)})
 dirt.EmissionDirection=Enum.NormalId.Top;dirt.Parent=puff
 local dust=Instance.new('ParticleEmitter');dust.Rate=0;dust.Speed=NumberRange.new(2,5);dust.SpreadAngle=Vector2.new(80,80)
 dust.Texture='rbxasset://textures/particles/smoke_main.dds';dust.Lifetime=NumberRange.new(.8,1.3);dust.Drag=3
 dust.Color=ColorSequence.new(Color3.fromRGB(214,200,182));dust.LightInfluence=1
 dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.2),NumberSequenceKeypoint.new(1,3.6)})
 dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,1)})
 dust.EmissionDirection=Enum.NormalId.Top;dust.Parent=puff
 -- A ring of dust running out over the ground.
 local skirt=Instance.new('ParticleEmitter');skirt.Rate=0;skirt.Speed=NumberRange.new(10,16);skirt.SpreadAngle=Vector2.new(4,180)
 skirt.Texture='rbxasset://textures/particles/smoke_main.dds';skirt.Lifetime=NumberRange.new(.45,.7);skirt.Drag=6
 skirt.Color=ColorSequence.new(Color3.fromRGB(206,190,170));skirt.LightInfluence=1
 skirt.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,2.2)})
 skirt.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)})
 skirt.EmissionDirection=Enum.NormalId.Right;skirt.Parent=puff
 local light=Instance.new('PointLight');light.Color=PLOT_COLOR;light.Range=10+6*power;light.Brightness=0;light.Shadows=false;light.Parent=puff
 if dirt.Emit then dirt:Emit(math.floor(22+14*power));dust:Emit(10);skirt:Emit(math.floor(18+14*power)) end
 t.puff=puff;t.light=light
 -- A shock ring on the ground and a dark scar where it went in.
 t.shock=fxPart(folder,'MarkerShock',Color3.new(1,1,1):Lerp(PLOT_COLOR,.4),Enum.PartType.Cylinder)
 t.scar=fxPart(folder,'MarkerScar',Color3.fromRGB(70,56,46),Enum.PartType.Cylinder);t.scar.Material=Enum.Material.SmoothPlastic
 flatRing(t.scar,t.to+Vector3.yAxis*.05,1.6+1.2*power)
 -- Rock chips: little wedges flung out, tumbling, falling back.
 for n=1,9 do
  local chip=Instance.new('WedgePart');chip.Name='MarkerChip';chip.Anchored=true;chip.CanCollide=false;chip.CanQuery=false;chip.CanTouch=false
  chip.CastShadow=false;chip.Material=Enum.Material.Slate;chip.Color=CHIP_COLOR:Lerp(Color3.new(1,1,1),math.random()*.25)
  chip.Size=Vector3.new(.25+math.random()*.35,.2+math.random()*.3,.25+math.random()*.35);chip.Parent=folder
  local a=n/9*math.pi*2+math.random()*.5
  local push=1+.5*power
  table.insert(t.chips,{part=chip,pos=t.to+Vector3.yAxis*.3,vel=Vector3.new(math.cos(a)*(5+math.random()*6)*push,(9+math.random()*8)*push,math.sin(a)*(5+math.random()*6)*push),
   rot=CFrame.Angles(math.random()*6,math.random()*6,math.random()*6),spin=Vector3.new(math.random()-.5,math.random()-.5,math.random()-.5)*16})
 end
end
-- The top of the dig rock under a point: the server's Rock in each
-- DigField chunk (what DigCubeView's surfaceY reads, without the rubble).
-- Also whether any rock is loaded here at all. The server cuts a piece's
-- hole a moment before it breaks, under its drawn piece; see rockHeld.
function View:rockY(at)
 local world=self.refs.world
 local folder=world and world:FindFirstChild('DigField')
 if not folder or not workspace.Raycast then return nil,false end
 local rocks={}
 for _,holder in ipairs(folder:GetChildren()) do
  local rock=holder:FindFirstChild('Rock')
  if rock then table.insert(rocks,rock) end
 end
 if #rocks==0 then return nil,false end
 local params=self.rockParams
 if not params then params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;self.rockParams=params end
 params.FilterDescendantsInstances=rocks
 local hit=workspace:Raycast(at+Vector3.yAxis*3,Vector3.new(0,-40,0),params)
 return hit and hit.Position.Y or nil,true
end
-- Whether a piece still being cut is drawn over a point: DigCubeView holds
-- the cut-ahead hole shut (a DigCrackHold folder in its DigCubeFX) until
-- the piece visibly breaks. (Box test on its wedges: generous by a little.)
function View:rockHeld(at)
 for _,fx in ipairs(workspace:GetChildren()) do
  if fx.Name=='DigCubeFX' then
   for _,hold in ipairs(fx:GetChildren()) do
    if hold.Name=='DigCrackHold' then
     for _,p in ipairs(hold:GetChildren()) do
      if p:IsA('BasePart') then
       local l=p.CFrame:PointToObjectSpace(at);local h=p.Size*.5+Vector3.one*.25
       if math.abs(l.X)<=h.X and math.abs(l.Y)<=h.Y and math.abs(l.Z)<=h.Z then return true end
      end
     end
    end
   end
  end
 end
 return false
end
local function clearThrow(t)
 dropStake(t.stake)
 for _,c in ipairs(t.chips or {}) do c.part:Destroy() end
 for _,k in ipairs({'puff','ring','shock','scar'}) do if t[k] then t[k]:Destroy();t[k]=nil end end
end
function View:stepThrows(now,clock,dt)
 local plot=self.plot
 for i=#plot.throws,1,-1 do
  local t=plot.throws[i]
  if t.state=='fly' then
   local u=math.clamp((clock-t.at)/t.T,0,1)
   local s=hang(u)
   local pos=arcAt(t.from,t.to,s)
   local ahead=arcAt(t.from,t.to,math.min(1,s+.015))
   local dir=ahead-pos
   if dir.Magnitude>1e-3 then t.dir=dir.Unit end
   local dirv=t.dir or Vector3.new(0,-1,0)
   -- Point first: the foot trails the point by POINT; it spins on its
   -- axis and flexes a little.
   local flex=math.sin((clock-t.at)*38)*.05*(1-u)
   local frame=upFrame(pos-dirv*POINT,-dirv,t.spin*(clock-t.at))*CFrame.Angles(flex,0,0)
   poseStake(t.stake,frame,0,now*18,-.12,1.15)
   if t.ring then
    flatRing(t.ring,t.to+Vector3.yAxis*.12,3.6-2.2*u*u)
    t.ring.Transparency=.6-.4*u
   end
   if u>=1 then self:landJavelin(t,clock) end
  else
   local after=clock-(t.landAt or clock)
   if t.state=='stuck' and after>=SETTLE then
    t.state='wait';t.askedAt=clock
    self.refs.audio:play('flag_settle',t.to,{level=.8})
    self.refs.command:FireServer('DigPlot',{point=t.to})
   elseif t.state=='wait' and clock-t.askedAt>REFUSED then
    t.state='fall';t.fallAt=clock
    self.refs.audio:play('stone_land',t.to,{level=.5,pitch=.8})
   end
   -- Driven in, then a touch back up; the shaft twangs about the point.
   local power=t.power or 0
   local drive=math.min(1,after/.035)
   local bury=BURY*drive*(1+.3*math.exp(-after*10)*math.cos(after*30))
   local twang=(.32+.22*power)*math.exp(-after*5.5)*math.sin(after*32)
   local squash=math.clamp(math.exp(-after*10)*math.cos(after*34)*.8,-.6,1)
   local tilt,sink,clear,fall=0,0,0,0
   local flap=1
   -- Owner, Nov 25: "only remove the flag once the rock under it breaks".
   -- A few times a second: has the rock top under its foot dropped (or
   -- gone), with no piece still drawn there? Two readings in a row (a block
   -- the server re-cuts can miss a ray for a moment), so it goes just after
   -- the break. (Nothing loaded there, or far off where the rock may not be
   -- streamed in: it waits. Planted off the rock: it stays for the plot.)
   if t.state=='planted' and clock>=(t.rockAt or 0) then
    t.rockAt=clock+.2
    local y,known=self:rockY(t.to)
    if not t.rockY then t.rockY=y
    else
     local broke=known and ((y and y<t.rockY-.6) or (not y and self.root~=nil and (self.root.Position-t.to).Magnitude<150))
      and not self:rockHeld(t.to-Vector3.yAxis*.4)
     t.broke=broke and (t.broke or 0)+1 or 0
     if t.broke>=2 then
      t.state='drop';t.dropAt=clock;t.dropBy=math.clamp(y and t.rockY-y or 5,.6,8)
      if t.scar then t.scar:Destroy();t.scar=nil end
      self.refs.audio:play('flag_land',t.to,{level=.35,pitch=.8})
     end
    end
   end
   if t.state=='planted' and not t.revealAt then t.revealAt=clock end
   if t.state=='planted' then
    -- The plot is stamped: the flag shakes out.
    flap=1+.35*pulse(clock-(t.revealAt or -10),.5)
   elseif t.state=='drop' then
    -- The rock under it broke: it drops with the rock and stays stuck in
    -- where it lands (it is your shovel: you still have to fetch it).
    local v=clock-t.dropAt
    fall=math.min(t.dropBy,32*v*v)
    if fall>=t.dropBy then
     t.to-=Vector3.yAxis*t.dropBy;fall=0
     t.state='planted';t.rockY=nil;t.broke=0;t.rockAt=clock+.3
     self.refs.audio:play('jav_stick',t.to,{level=.35,pitch=1.2})
    end
   elseif t.state=='pull' then
    -- The plot is done: it pulls out and fades.
    local v=clock-t.pullAt
    if v<.02 and t.puff and t.puff.Parent then
     local dust=t.puff:FindFirstChildWhichIsA('ParticleEmitter')
     if dust and dust.Emit then dust:Emit(8) end
    end
    sink=-1.1*ease(v/.4);clear=math.clamp((v-.15)/.35,0,1)
    if v>=.55 then clearThrow(t);table.remove(plot.throws,i);continue end
   elseif t.state=='fall' then
    -- Refused: it topples over, bounces once and fades.
    local v=clock-t.fallAt
    local f=math.clamp(v/.42,0,1)
    tilt=math.rad(78)*(f*f)+math.rad(8)*math.sin(math.clamp((v-.42)/.25,0,1)*math.pi)*(1-math.clamp((v-.42)/.25,0,1))
    clear=math.clamp((v-.7)/.4,0,1)
    if v>=1.1 then clearThrow(t);table.remove(plot.throws,i);continue end
   end
   local rot=CFrame.fromAxisAngle(t.wobAxis,twang+tilt)
   local base=upFrame(Vector3.zero,t.lean)
   local foot=t.to+rot:VectorToWorldSpace(t.lean*(POINT-bury+sink))-Vector3.yAxis*fall
   local planted=t.state=='planted'
   poseStake(t.stake,CFrame.new(foot)*rot*base.Rotation,clear,now*(planted and 3 or 6)*(planted and 1 or math.exp(-after)),squash,flap)
   -- Rock chips fly and fall, then fade.
   for _,c in ipairs(t.chips or {}) do
    if c.part.Parent then
     c.vel+=Vector3.new(0,-55,0)*dt
     c.pos+=c.vel*dt
     if c.pos.Y<t.to.Y and c.vel.Y<0 then c.pos=Vector3.new(c.pos.X,t.to.Y,c.pos.Z);c.vel=Vector3.new(c.vel.X*.4,-c.vel.Y*.25,c.vel.Z*.4) end
     c.rot=c.rot*CFrame.Angles(c.spin.X*dt,c.spin.Y*dt,c.spin.Z*dt)
     c.part.CFrame=CFrame.new(c.pos)*c.rot
     c.part.Transparency=math.clamp((after-.9)/.4,0,1)
     if after>1.4 then c.part:Destroy() end
    end
   end
   if t.light then t.light.Brightness=4*(.5+.5*power)*math.exp(-after*12) end
   if t.shock then
    local u=math.clamp(after/.38,0,1)
    flatRing(t.shock,t.to+Vector3.yAxis*.1,1+(7+5*power)*(1-(1-u)^3))
    t.shock.Transparency=.25+.75*u
    if u>=1 then t.shock:Destroy();t.shock=nil end
   end
   if t.scar then t.scar.Transparency=math.max(clear,.45+.4*math.clamp((after-6)/3,0,1)) end
  end
 end
end
-- The plot is stamped: a low thud and a small camera beat. (Its square
-- used to snap out with corner posts and rising walls, then stay drawn as
-- an outline; owner, Nov 25: "please remove the square that marks the edge
-- of a field, instead just keep the flag".)
function View:revealPlot(x0,z0,x1,z1,y)
 local cx,cz=(x0+x1)*.5,(z0+z1)*.5
 self.refs.audio:play('plot_reveal',Vector3.new(cx,y,cz),{level=1})
 if self.refs.presentation then self.refs.presentation:cameraBeat('Split',Vector3.new(cx,y,cz),workspace:GetServerTimeNow(),.6) end
end

function View.new(refs)
 local self=setmetatable({refs=refs,buttons={},list={},effects={},shocks={},banners={},beams={}},View)
 local dock=Instance.new('Frame');dock.Name='CrewAbilities';dock.BackgroundTransparency=1
 dock.AnchorPoint=Vector2.new(1,1);dock.Size=UDim2.fromOffset(3*(SIZE+12),SIZE+30)
 dock.Parent=refs.gui
 local row=Instance.new('UIListLayout');row.FillDirection=Enum.FillDirection.Horizontal
 row.HorizontalAlignment=Enum.HorizontalAlignment.Right;row.VerticalAlignment=Enum.VerticalAlignment.Bottom
 row.Padding=UDim.new(0,12);row.SortOrder=Enum.SortOrder.LayoutOrder;row.Parent=dock
 self.dock=dock
 self:buildTools()
 local run=game:GetService('RunService')
 if run.PreSimulation then self.poseStep=run.PreSimulation:Connect(function() self:applyTransforms() end) end
 self.input=UIS.InputBegan:Connect(function(input,processed)
  if processed then return end
  for i,keys in ipairs(KEYS) do
   if input.KeyCode==keys[1] or input.KeyCode==keys[2] then self:fire(i) end
  end
  -- (E tethers a gem while its prompt shows: GemTether, MA_TetherReady; it
  -- ropes and pulls a geode while its chip shows: GemNodeView, MA_RopeReady.)
  local me=Players.LocalPlayer
  local tether=input.KeyCode==Enum.KeyCode.E and me~=nil and (me:GetAttribute('MA_TetherReady')==true or me:GetAttribute('MA_RopeReady')==true)
  local used=false
  for _,tool in ipairs(TOOLS) do
   for _,key in ipairs(tool.keys) do
    if input.KeyCode==key and not tether and not used then
     used=true
     if not (tool.id=='shovel' and self:keyHold(true)) then self:equip(tool.id) end
    end
   end
  end
  -- (The hotbar: a number is the square in that place; D-pad right the first item.)
  if not used and not tether and self.order then
   local id
   for i,key in ipairs(NUMBER_KEYS) do if input.KeyCode==key then id=self.order[i] end end
   if input.KeyCode==Enum.KeyCode.DPadRight then
    for _,o in ipairs(self.order) do if self.slots[o] and self.slots[o].tool.item then id=o;break end end
   end
   if id then
    if not (id=='shovel' and self:keyHold(true)) then self:equip(id) end
   end
  end
  -- Gamepad: hold R2 to dig (D-pad down held draws a Javelin Shovel throw).
  if input.KeyCode==Enum.KeyCode.ButtonR2 then self:press() end
 end)
 if UIS.InputEnded then
  self.inputUp=UIS.InputEnded:Connect(function(input)
   if input.KeyCode==Enum.KeyCode.ButtonR2 then self:release() end
   for _,key in ipairs(TOOLS[2].keys) do if input.KeyCode==key then self:keyHold(false) end end
  end)
 end
 local net=game:GetService('ReplicatedStorage'):WaitForChild('MiningAway')
 local event=net:WaitForChild('CrewFX',10)
 if event then self.fxConnection=event.OnClientEvent:Connect(function(record) self:onFX(record) end) end
 return self
end

function View:button(i)
 local b=self.buttons[i]
 if b then return b end
 local holder=Instance.new('Frame');holder.Name='Ability'..i;holder.BackgroundTransparency=1
 holder.Size=UDim2.fromOffset(SIZE,SIZE+26);holder.LayoutOrder=i;holder.Parent=self.dock
 local ring=Instance.new('TextButton');ring.Name='Button';ring.Text='';ring.AutoButtonColor=false
 ring.Size=UDim2.fromOffset(SIZE,SIZE);ring.BackgroundColor3=INK;ring.BackgroundTransparency=0;ring.BorderSizePixel=0
 ring.ClipsDescendants=false;ring.Parent=holder;corner(ring)
 local scale=Instance.new('UIScale');scale.Parent=ring
 local stroke=Instance.new('UIStroke');stroke.Thickness=0;stroke.Transparency=1;stroke.Parent=ring
 -- The fill is a full circle; a gradient hides everything above the level,
 -- so it stays round (Roblox does not clip children to rounded corners).
 local fill=Instance.new('Frame');fill.Name='Fill';fill.BorderSizePixel=0;fill.Size=UDim2.fromScale(1,1)
 fill.BackgroundTransparency=0;fill.Parent=ring;corner(fill)
 local wave=Instance.new('UIGradient');wave.Rotation=-90;wave.Parent=fill
 local name=label(ring,'',17);name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.fromScale(.5,.5);name.Size=UDim2.fromScale(.86,.4)
 name.TextWrapped=true;name.ZIndex=3
 local key=label(holder,'',15,Color3.fromRGB(230,232,255));key.Size=UDim2.new(1,0,0,20);key.Position=UDim2.new(0,0,1,-20)
 ring.Activated:Connect(function() self:fire(i) end)
 b={holder=holder,ring=ring,scale=scale,stroke=stroke,fill=fill,wave=wave,name=name,key=key,readyAt=nil,shown=0}
 self.buttons[i]=b
 return b
end

function View:fire(i)
 local entry=self.list[i]
 local profile=self.refs.profile()
 if not entry or not profile or not self.visible then return end
 local b=self.buttons[i]
 if entry.charge<entry.need then
  if b then b.denyAt=os.clock() end
  self.refs.audio:play('click',nil,{level=.5,pitch=.7})
  return
 end
 if b then b.firedAt=os.clock() end
 self.refs.command:FireServer('CrewAbility',{role=entry.role,runId=profile.run.id})
end

-- Big centered payoff word for the player who fired it.
function View:banner(text,color)
 local card=label(self.refs.gui,text,72,color);card.AnchorPoint=Vector2.new(.5,.5)
 card.Position=UDim2.fromScale(.5,.24);card.Size=UDim2.new(.8,0,0,84);card.TextStrokeTransparency=.05
 local scale=Instance.new('UIScale');scale.Parent=card
 table.insert(self.banners,{gui=card,scale=scale,start=os.clock()})
end

function View:onFX(record)
 if type(record)~='table' then return end
 local mine=record.owner==self.refs.player.UserId
 local color=typeof(record.color)=='Color3' and record.color or WHITE
 if mine then self:banner(string.upper(tostring(record.name or 'Ability'))..'!',color) end
 if record.kind=='Barrage' and type(record.shots)=='table' then
  if mine then self.refs.audio:play('charge',nil,{level=.8,pitch=1.4}) end
  for _,shot in ipairs(record.shots) do
   if type(shot)=='table' and typeof(shot.position)=='Vector3' and type(shot.at)=='number' then
    table.insert(self.beams,{drone=tostring(shot.drone),position=shot.position,at=shot.at,color=color,mine=mine,start=workspace:GetServerTimeNow()})
   end
  end
 elseif record.kind=='Shockwave' and typeof(record.position)=='Vector3' then
  self:shockwave(record.position,color,tonumber(record.radius) or 12,tonumber(record.impact) or .42,mine)
 end
end

local function beamPart(folder,name,color)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color;p.Shape=Enum.PartType.Cylinder;p.Parent=folder
 return p
end
local function stretch(part,from,to,width)
 local d=(to-from).Magnitude
 part.Size=Vector3.new(math.max(.05,d),width,width)
 part.CFrame=CFrame.lookAt((from+to)/2,to)*CFrame.Angles(0,math.pi/2,0)
end
-- Barrage: each drone glows while it charges, then fires one thick beam.
function View:stepBeams(serverNow)
 for i=#self.beams,1,-1 do
  local b=self.beams[i]
  local view=self.refs.localFX:FindFirstChild('View_'..b.drone)
  local hull=view and (view.PrimaryPart or view:FindFirstChildWhichIsA('BasePart',true))
  local from=hull and hull.Position or b.position+Vector3.new(0,18,0)
  local left=b.at-serverNow
  if left>0 then
   -- Charging: a bright orb grows under the drone and a thin aim line appears.
   b.orb=b.orb or beamPart(self.refs.localFX,'CrewCharge',WHITE:Lerp(b.color,.4))
   b.orb.Shape=Enum.PartType.Ball
   local t=1-math.clamp(left/.7,0,1)
   local d=.4+t*1.6
   b.orb.Size=Vector3.new(d,d,d);b.orb.CFrame=CFrame.new(from-Vector3.yAxis*1.4);b.orb.Transparency=.3-.25*t
   b.aim=b.aim or beamPart(self.refs.localFX,'CrewAim',b.color)
   stretch(b.aim,from,b.position,.08+t*.12);b.aim.Transparency=.7-.4*t
  else
   if not b.fired then
    b.fired=true
    if b.orb then b.orb:Destroy();b.orb=nil end
    if b.aim then b.aim:Destroy();b.aim=nil end
    b.beam=beamPart(self.refs.localFX,'CrewBeam',WHITE:Lerp(b.color,.25))
    b.glow=beamPart(self.refs.localFX,'CrewBeamGlow',b.color);b.glow.Transparency=.55
    RoleVisuals.ImpactParticles(b.position+Vector3.yAxis*1.2,b.color,1.6,'CrystalBreak')
    self.refs.audio:play('prism_fire',b.position,{level=b.mine and .9 or .5})
    if self.refs.presentation then self.refs.presentation:cameraBeat('Split',b.position,os.clock(),b.mine and 1 or .4) end
   end
   local age=-left
   local t=math.clamp(age/.32,0,1)
   stretch(b.beam,from,b.position,1.1*(1-t)+.05)
   stretch(b.glow,from,b.position,2.6*(1-t)+.1)
   b.beam.Transparency=t;b.glow.Transparency=.55+.45*t
   if t>=1 then b.beam:Destroy();b.glow:Destroy();table.remove(self.beams,i) end
  end
 end
end

-- A glowing ring sweeps in, then everything inside it bursts.
function View:shockwave(position,color,radius,impact,mine)
 local folder=self.refs.localFX
 local ring=Instance.new('Part');ring.Name='CrewShockwave';ring.Anchored=true;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false
 ring.Shape=Enum.PartType.Cylinder;ring.Material=Enum.Material.Neon;ring.Color=color;ring.CastShadow=false
 ring.Size=Vector3.new(.25,radius*2,radius*2);ring.CFrame=CFrame.new(position+Vector3.yAxis*.4)*CFrame.Angles(0,0,math.pi/2)
 ring.Transparency=.55;ring.Parent=folder
 local core=ring:Clone();core.Name='CrewShockCore';core.Size=Vector3.new(.3,1,1);core.Transparency=.1;core.Color=WHITE:Lerp(color,.4);core.Parent=folder
 local attachment=Instance.new('Attachment');attachment.Parent=core
 local sparks=Instance.new('ParticleEmitter');sparks.Name='Gather';sparks.Color=ColorSequence.new(WHITE,color)
 sparks.LightEmission=.8;sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)})
 sparks.Lifetime=NumberRange.new(.3,.45);sparks.Speed=NumberRange.new(-radius*2.2,-radius*1.6);sparks.SpreadAngle=Vector2.new(180,10)
 sparks.Rate=0;sparks.Shape=Enum.ParticleEmitterShape.Sphere;sparks.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
 sparks.Parent=attachment
 if not self.refs.reduced() then sparks:Emit(mine and 36 or 18) end
 table.insert(self.shocks,{ring=ring,core=core,position=position,color=color,radius=radius,impact=impact,start=os.clock(),mine=mine})
 self.refs.audio:play('geode_windup',position,{level=mine and .9 or .5,pitch=1.25})
end

function View:stepShocks(now)
 for i=#self.shocks,1,-1 do
  local s=self.shocks[i]
  local age=now-s.start
  if age<s.impact then
   local t=ease(age/s.impact)
   local d=s.radius*2*(1-t*.92)
   s.ring.Size=Vector3.new(.25,d,d);s.ring.Transparency=.55-.35*t
   local c=1+t*2.2;s.core.Size=Vector3.new(.3,c,c)
  elseif not s.burst then
   s.burst=true
   s.ring.Size=Vector3.new(.25,1,1)
   local scale=1.4+s.radius*.09
   RoleVisuals.ImpactParticles(s.position+Vector3.yAxis*.8,s.color,scale,'CrystalBreak')
   self.refs.audio:play('geode_break',s.position,{level=s.mine and 1 or .55})
   self.refs.audio:play('prism_blast',s.position,{level=s.mine and .55 or .3})
   if self.refs.presentation then self.refs.presentation:cameraBeat('HeavySplit',s.position,os.clock(),s.mine and 1 or .5) end
  else
   local t=math.clamp((age-s.impact)/.55,0,1)
   local d=2+s.radius*2.6*ease(t)
   s.ring.Size=Vector3.new(.2,d,d);s.ring.Transparency=.25+.75*t
   s.core.Transparency=.1+.9*math.clamp(t*2,0,1)
   if t>=1 then s.ring:Destroy();s.core:Destroy();table.remove(self.shocks,i) end
  end
 end
end

function View:update(now)
 now=now or os.clock()
 local serverNow=workspace:GetServerTimeNow()
 local player=self.refs.player
 local raw=player:GetAttribute('MA_Crew')
 if raw~=self.raw then
  self.raw=raw
  local ok,decoded=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
  self.list=ok and type(decoded)=='table' and decoded or {}
 end
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 -- Not in the dig field (owner, Nov 23: "FAR too cluttered"): one button there, MARK PLOT.
 self.visible=#self.list>0 and root~=nil and View.inField(self.refs.world,root.Position) and not self.refs.hidden()
 self.dock.Visible=self.visible
 -- Leave room for the touch jump button on phones.
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 self.dock.Position=touch and UDim2.new(1,-150,1,-18) or UDim2.new(1,-20,1,-20)
 for i=1,math.max(#self.list,#self.buttons) do
  local entry=self.list[i]
  local b=entry and self:button(i) or self.buttons[i]
  if b then
   b.holder.Visible=entry~=nil
   if entry then
    local color=Color3.fromRGB(table.unpack(entry.color or {255,255,255}))
    local ratio=math.clamp((entry.charge or 0)/math.max(1,entry.need or 1),0,1)
    local active=false
    b.shown+=(ratio-b.shown)*.2
    b.fill.BackgroundColor3=color
    -- Rotation -90 runs bottom (0) to top (1): opaque up to the level.
    local level=math.clamp(b.shown,0,1)
    if level<=.001 then b.wave.Transparency=NumberSequence.new(1)
    elseif level>=.999 then b.wave.Transparency=NumberSequence.new(.05)
    else b.wave.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(level,.05),
     NumberSequenceKeypoint.new(math.min(.999,level+.001),1),NumberSequenceKeypoint.new(1,1)}) end
    b.name.Text=entry.name or ''
    local ready=ratio>=1 and not active
    if ready and not b.readyAt then b.readyAt=now;self.refs.audio:play('sale_credit',nil,{level=.7,pitch=1.5}) end
    if not ready then b.readyAt=nil end
    local bounce=ready and (.06*math.sin((now-b.readyAt)*7)+.12*pulse(now-b.readyAt,.35)) or 0
    local deny=b.denyAt and -.08*pulse(now-b.denyAt,.25) or 0
    local fired=b.firedAt and .25*pulse(now-b.firedAt,.3) or 0
    b.scale.Scale=1+bounce+deny+fired
    b.stroke.Color=BONE;b.stroke.Thickness=ready and 2 or 0
    b.stroke.Transparency=ready and 0 or 1
    b.ring.BackgroundColor3=INK:Lerp(color,ready and .25 or .05)
    local keys=KEYS[i]
    b.key.Text=touch and '' or (ready and ('Press '..keys[3]) or keys[3])
    b.key.TextColor3=ready and WHITE or Color3.fromRGB(170,175,205)
   end
  end
 end
 for i=#self.banners,1,-1 do
  local banner=self.banners[i]
  local age=now-banner.start
  banner.scale.Scale=.6+.5*ease(age/.18)-.1*ease((age-.18)/.3)
  local fade=math.clamp((age-1.1)/.35,0,1)
  banner.gui.TextTransparency=fade;banner.gui.TextStrokeTransparency=.05+.95*fade
  banner.gui.Visible=not self.refs.hidden()
  if age>1.5 then banner.gui:Destroy();table.remove(self.banners,i) end
 end
 self:stepShocks(now)
 self:stepBeams(serverNow)
 self:stepPlot(now,root)
end

function View:blocks(point)
 local bar=self.bar
 if bar and bar.Visible then
  local p,s=bar.AbsolutePosition,bar.AbsoluteSize
  if point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y then return true end
 end
 if not self.dock.Visible then return false end
 local p,s=self.dock.AbsolutePosition,self.dock.AbsoluteSize
 return point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y
end

function View:destroy()
 if self.input then self.input:Disconnect() end

 if self.fxConnection then self.fxConnection:Disconnect() end
 self.tool=nil;self.charging=nil;self:stepToolSlow()
 self:restorePose();self:restoreCamera()
 if self.turned and self.turned.Parent then self.turned.AutoRotate=true end
 if self.inputUp then self.inputUp:Disconnect() end
 if self.poseStep then self.poseStep:Disconnect() end
 if self.bar then self.bar:Destroy() end
 if self.plot then self.plot.folder:Destroy() end
 self.dock:Destroy()
end
return View
