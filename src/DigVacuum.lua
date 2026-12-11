-- The rock vacuum (owner, Nov 23: "lets try the vacuum. make it a cone shaped
-- tool"). Take it out from the dig toolbar (CrewView; 1 / V, gamepad D-pad
-- left) and it runs until you put it away (owner, Nov 24: "no need to hold").
--
-- Reworked (owner, Nov 24: "the vacuum effect itself is very sloppy, and
-- should only look forward, not up and down. it should have a nice looping
-- sound, and not randomly pause. its behavior needs to be reworked quite a
-- bit as it is NOT fun to use currently ... these tools need much more FUN
-- and impact"):
--  * forward only: the tool, its cone and what it catches follow the
--    camera's heading, never its pitch. The catch is a flat fan in front of
--    you (RANGE studs, ANGLE either side) that reaches down into a pit
--    (DROP) and a little up (RISE); the cone is drawn wide and flat, its
--    floor never below your feet.
--  * a cone with a solid rim (now in layers, with swirling specks and
--    clouds: see below)
--  * power: it spins up as it comes out, and a run of pieces drives it
--    harder (DRIVE_RUN pieces to full): it pulls faster, takes more at once,
--    the specks race, the cone brightens, the hum climbs and a whine
--    comes in, and the camera eases in a little
--  * a river of rock, not a queue: every piece in the fan is taken, nearest
--    first, several at once (DigCubeView: vacuumDust, stepPull); each skids
--    along the ground toward you and is flung up into the mouth at the end
--  * it never stalls waiting for the server: a piece goes in when it gets
--    there and its pile keeps being asked for. With a full backpack it takes
--    nothing: the cone turns red, the motor chokes and the counter says FULL
--  * one steady loop (Soundscape vac_loop, "Hair Dryer 1") that survives a
--    hitch, under on / off sounds; the run counter and the gulp (lip bulge,
--    recoil, canister glow, rumble) stay
--  * every player sees everyone's vacuum (the server's Vacuuming attribute)
-- Then (owner, Nov 24: "make sure the cone of the vacuum is a cone, and has
-- layers to it! physics based particles, a swirl, clouds coming in"; "when a
-- gem gets sucked up it hits the front of the vacuum making it more high
-- pitched for a few seconds -- the vacuum also starts shaking a bit -- and
-- then it gets sucked up with some particles, a slight fov pop, and a
-- delicious pop noise"):
--  * the cone is round, in three layers (SHELLS): nested cone shells, each
--    a ring of flat ribbons twisted between rim and mouth and turning at its
--    own speed and way, the outer two with cloud texture flowing in. Its
--    floor fades where it goes into the ground
--  * MOTES: specks that move by forces (pulled to the mouth, harder the
--    closer they get, and swirled round the axis faster near the mouth, with
--    drag) and CLOUDS: soft puffs carried in on the same forces
--  * gems (stepGems): the only way to pick up a dig gem (the server no longer
--    collects them by walking). One at a time, it flies to the mouth and
--    jams on the lip for JAM seconds: the hum shrieks up, the tool shakes,
--    sparkles leak; then it pops in: a burst of its color, a small field of
--    view pop and a suction pop; the server is asked (VacuumGem) then
-- Then (owner, Nov 25: "rework the vacuum. make it way more fun. also make
-- sure it can reach rocks that are a step above or below you. visually, the
-- vacuum is cluttered, and picking up gems is not satisfying"):
--  * gems no longer go through the vacuum: they come in on a rope
--    (GemTether). The hold-aim, jiggle, jam on the lip and pop are gone, and
--    so is the mouth being blocked by a jammed gem
--  * it reaches a whole step up (RISE) and further down (DROP)
--  * the cone is one light layer (was three, 42 ribbons) with no rim, 16
--    specks (was 40) and 3 clouds (was 9); the run counter only shows on a
--    milestone run
--  * it bites at once: quicker spin-up and more power before a run builds
-- Then (owner, Dec 6): the run counter is the streak (DigCube.VAC_*): no
-- other words over the vacuum (FULL is gone: the red cone and the choking
-- motor say it), just "12x" in Builder Sans heavy with an ink outline, from
-- the first piece, and a bar under it that drains over VAC_KEEP and fills
-- again with every piece. Its tier colours it (yellow, red, blue, then white
-- at 200x) and each tier adds square sparks rising off it (TIER_LOOK). When
-- the bar runs out the streak ends (ctx.streakEnd pays the bonus into the
-- bag). Every piece in rings a tink a semitone higher than the last, for
-- LADDER pieces, then starts low again ("the noise should get more and more
-- high pitched for a while and then reset").
-- Client-only drawing; the server decides what is collected.
local Players=game:GetService('Players')
-- DigCube, handed in by DigCubeView (Vac.useDigCube): the bundler inlines
-- the DigCube require where it meets it first, before this module is
-- inlined, so a require here is never resolved (it broke the client).
local DigCube: any=nil
local LADDER=16
-- By tier (0 below the first): colour, sparks a second, their speed and size
-- (pixels), and how much of them burn white-hot.
local TIER_LOOK={
 [0]={color=Color3.fromRGB(240,236,246),rate=0,speed=0,size=0,hot=0},
 -- (Owner, Dec 8: "add more tiers too": seven, DigCube.VAC_TIERS; still
 -- yellow first, then red, blue, and white at the very top.)
 {color=Color3.fromRGB(255,206,46),rate=6,speed=32,size=5,hot=.1},
 {color=Color3.fromRGB(255,140,40),rate=9,speed=38,size=5,hot=.15},
 {color=Color3.fromRGB(255,72,72),rate=13,speed=44,size=6,hot=.2},
 {color=Color3.fromRGB(255,92,196),rate=17,speed=50,size=6,hot=.25},
 {color=Color3.fromRGB(184,110,255),rate=22,speed=58,size=7,hot=.3},
 {color=Color3.fromRGB(70,160,255),rate=30,speed=66,size=7,hot=.4},
 {color=Color3.fromRGB(255,255,255),rate=42,speed=76,size=8,hot=1},
}
local INK=Color3.fromRGB(34,24,44)
local BOARD_W,BOARD_H=170,130 -- the counter's screen frame (pixels): room for sparks over it
local STREAK_BAR_W,STREAK_BAR_H=72,8
local SPARKS=36
local Vac={}
Vac.__index=Vac
Vac.TIER_LOOK=TIER_LOOK
function Vac.useDigCube(d: any) DigCube=d end
Vac.RANGE=18 -- studs (flat) the fan reaches from the mouth
Vac.ANGLE=math.rad(30) -- either side of straight ahead
Vac.DROP=16 -- studs below your feet it still reaches (down into a pit, a step or more)
Vac.RISE=10 -- studs above your feet (a whole step up; was 5, which missed the rubble on it)
Vac.TILT=math.rad(-10) -- the tool and cone point this much down, always
local CONE_ANGLE=math.rad(24) -- the drawn cone's half-angle
local COS=math.cos(Vac.ANGLE)
local NEAR_COS=math.cos(math.min(math.pi*.45,Vac.ANGLE*1.5))
-- Gear (Shops.GEAR): Long Nozzle and Wide Mouth. The server publishes the
-- reach (studs) and the whole cone (degrees) on the player.
local function tune(me: Player?)
 local reach=me and me:GetAttribute('MA_VacReach');local cone=me and me:GetAttribute('MA_VacCone')
 reach=type(reach)=='number' and math.clamp(reach,10,40) or 18
 local half=math.rad(math.clamp(type(cone)=='number' and cone or 60,30,120)*.5)
 if reach==Vac.RANGE and half==Vac.ANGLE then return end
 Vac.RANGE=reach;Vac.ANGLE=half;COS=math.cos(half)
 NEAR_COS=math.cos(math.min(math.pi*.45,half*1.5));CONE_ANGLE=half*.8
end
-- How long a streak holds between pieces: DigCube.VAC_KEEP, and longer with
-- a better vacuum (Shops 'hold', the server's MA_VacHold; owner, Dec 9).
-- There is no streak at all until a vacuum that counts one (Shops 'streak',
-- MA_VacStreak; owner, Dec 10: "streak is something you unlock in a shop
-- later"): the pieces still go in with their tinks, no count, no bonus.
local function streaks(): boolean
 local me=Players.LocalPlayer
 return me~=nil and me:GetAttribute('MA_VacStreak')==true
end
local function keep(): number
 local me=Players.LocalPlayer
 local hold=me and me:GetAttribute('MA_VacHold')
 return DigCube.VAC_KEEP+(type(hold)=='number' and math.clamp(hold,0,3) or 0)
end
local MOUTH=Color3.fromRGB(120,226,214)
local BODY=Color3.fromRGB(58,66,92)
local TRIM=Color3.fromRGB(255,214,120)
local AIR=Color3.fromRGB(214,250,244)
local CHOKE=Color3.fromRGB(255,120,104)
-- The tool along its aim (x): a canister, a neck, then the funnel stepped out
-- in widening rings to a lip. (Roblox has no cone part.)
local FUNNEL={
 {x=-1.15,len=1.0,d=.78,c=BODY,name='Canister'},
 {x=-.5,len=.3,d=.46,c=TRIM,name='Neck'},
 {x=-.22,len=.28,d=.66,c=MOUTH},
 {x=.04,len=.26,d=.94,c=MOUTH},
 {x=.28,len=.24,d=1.24,c=MOUTH},
 {x=.5,len=.22,d=1.56,c=MOUTH},
 {x=.7,len=.18,d=1.9,c=MOUTH},
 {x=.86,len=.12,d=2.1,c=TRIM,name='Lip'},
}
local MOUTH_X=.92
-- Owner, Nov 24 (seen in a recorded Play): from the usual camera behind the
-- player the tool was a small blob on the hip. It is half as big again and
-- held out to the right and forward, so the mouth and what goes into it are
-- in view.
local TOOL=1.5
local TAIL=.55 -- seconds the vacuum spins down after it is put away
local SPIN_UP=.25 -- seconds to working power
local DRIVE_RUN=40 -- pieces in a run to full drive
local RIM=0 -- segments of the rim (none: owner, Nov 25, "cluttered")
-- The cone's layers, outside in: r, its radius (of the full cone); n
-- ribbons; twist, how far the mouth end turns ahead of the rim end; spin,
-- radians a second (and which way); alpha, how see-through; cloud, a cloud
-- texture flowing in, len studs a repeat, speed its flow.
-- (Owner, Nov 25: "visually, the vacuum is cluttered". One light layer.)
local SHELLS={
 {r=1,n=10,twist=.8,spin=.6,alpha=.82,cloud=true,len=9,speed=1.2},
}
local CLOUD_TEX='rbxasset://textures/particles/smoke_main.dds'
local MOTES=12
local CLOUDS=0 -- (owner, Nov 25: "the large particles from the vacuum are very distracting": the 1-3 stud cloud puffs are gone)
local FOV_PULL=2.5 -- degrees the camera eases in at full power
local GRIP=Vector3.new(1.35,-.15,-1.5)

-- Still taking in what is already on its way (on, or spinning down).
function Vac:live(now: number): boolean
 return self.on or now<(self.tail or 0)
end
function Vac.new(ctx: any)
 return setmetatable({ctx=ctx,rigs={},on=false,sent=false,sendAt=0,boost=0,spin=0,drive=0,power=0,chain=0,chainAt=-10,streak=0,streakAt=-10,ladder=0,tinkAt=-10,bulge=0,squash=0,strainV=0,rumbleV=0,startAt=-10,full=false,chokeAt=-10,fovApplied=0},Vac)
end

-- Rumble: a gamepad (or a phone that supports it) gets a short buzz on top
-- of a low purr while the vacuum runs.
function Vac:rumble(amount: number)
 self.rumbleV=math.max(self.rumbleV,amount)
end
function Vac:stepRumble(dt: number)
 local UIS=game:GetService('UserInputService')
 local last=UIS.GetLastInputType and UIS:GetLastInputType()
 local pad=last and last.Name:match('^Gamepad')~=nil
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 self.rumbleV=math.max(0,self.rumbleV-dt*6)
 local level=(pad or touch) and math.min(1,(self.on and .05+.06*self.power or 0)+self.rumbleV+self.strainV*.25) or 0
 if math.abs(level-(self.rumbleSent or 0))<.02 and not (level==0 and (self.rumbleSent or 0)>0) then return end
 self.rumbleSent=level
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,pad and level or 0)
  haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,(touch and not pad) and level or 0)
 end)
end

local function part(parent: Instance,name: string,color: Color3,cylinder: boolean?): BasePart
 local p=Instance.new('Part')
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 if cylinder then p.Shape=Enum.PartType.Cylinder end
 p.Material=Enum.Material.SmoothPlastic;p.Color=color
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end
local function beam(parent: Instance,a0: Attachment,a1: Attachment,width: number,emission: number): Beam
 local b=Instance.new('Beam');b.Attachment0=a0;b.Attachment1=a1;b.FaceCamera=true;b.Segments=1
 b.LightEmission=emission;b.LightInfluence=0;b.Width0=width;b.Width1=width;b.Enabled=false;b.Parent=parent
 return b
end

-- The cone's pieces (its layered shells, a rim round the end of the reach,
-- specks and clouds pulled in), parented under `model`. Your own vacuum
-- has one, and so does every vacuum drone (HelperView, Vac.drawConeAt).
local function newCone(model: Instance): any
 local anchor=part(model,'ConeAnchor',AIR);anchor.Transparency=1;anchor.Size=Vector3.one*.1;anchor.CFrame=CFrame.new()
 local shells={}
 for i,spec in ipairs(SHELLS) do
  local sh={spec=spec,rim={},mouth={},beams={}}
  for k=1,spec.n do
   -- (Attachment0 at the rim, so a cloud texture flows in to the mouth.)
   local a0=Instance.new('Attachment');a0.Name='ShellRim';a0.Parent=anchor
   local a1=Instance.new('Attachment');a1.Name='ShellMouth';a1.Parent=anchor
   local b=Instance.new('Beam');b.Name='Shell'..i;b.Attachment0=a0;b.Attachment1=a1;b.FaceCamera=false;b.Segments=4
   b.LightEmission=.35;b.LightInfluence=0;b.Enabled=false
   if spec.cloud then b.Texture=CLOUD_TEX;b.TextureMode=Enum.TextureMode.Wrap;b.TextureLength=spec.len end
   b.Parent=anchor
   sh.rim[k]=a0;sh.mouth[k]=a1;sh.beams[k]=b
  end
  shells[i]=sh
 end
 local rimAt,rimBeams={},{}
 for n=1,RIM do
  local a=Instance.new('Attachment');a.Name='ConeRim';a.Parent=anchor;rimAt[n]=a
 end
 for n=1,RIM do rimBeams[n]=beam(anchor,rimAt[n],rimAt[n%RIM+1],.13,.6) end
 local motes={}
 for n=1,MOTES do
  local p=part(model,'Mote',AIR);p.Material=Enum.Material.Neon;p.Transparency=1;p.Size=Vector3.new(.08,.08,.3)
  motes[n]={part=p,s=.06+.06*((n*.377)%1)}
 end
 local clouds={}
 for n=1,CLOUDS do
  local carrier=part(model,'Cloud',AIR);carrier.Transparency=1;carrier.Size=Vector3.one*.2
  local e=Instance.new('ParticleEmitter');e.Texture=CLOUD_TEX;e.LockedToPart=true;e.Rate=16;e.Enabled=false
  e.Lifetime=NumberRange.new(.45,.8);e.Speed=NumberRange.new(.3,1.2);e.SpreadAngle=Vector2.new(180,180)
  e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-60,60);e.LightEmission=.25;e.LightInfluence=.4
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,2.2)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.72),NumberSequenceKeypoint.new(1,1)})
  e.Color=ColorSequence.new(AIR);e.Parent=carrier
  clouds[n]={part=carrier,emitter=e}
 end
 return {anchor=anchor,shells=shells,rimAt=rimAt,rimBeams=rimBeams,motes=motes,clouds=clouds}
end
Vac.newCone=newCone

function Vac:rig(player: Player): any
 local r=self.rigs[player]
 if r then return r end
 if not self.folder then
  local folder=Instance.new('Folder');folder.Name='DigVacuum';folder.Parent=workspace;self.folder=folder
 end
 local model=Instance.new('Model');model.Name='RockVacuum';model.Parent=self.folder
 local parts={}
 for _,s in ipairs(FUNNEL) do
  local p=part(model,s.name or 'Funnel',s.c,true);p.Size=Vector3.new(s.len,s.d,s.d)
  if s.c==MOUTH then p.Material=Enum.Material.Metal end
  table.insert(parts,{part=p,x=s.x,mouth=s.c==MOUTH or s.name=='Lip'})
 end
 -- The hole in the mouth, and a rim light that flares with each gulp.
 local hole=part(model,'Hole',Color3.fromRGB(14,16,24),true);hole.Material=Enum.Material.SmoothPlastic
 local flare=part(model,'Flare',AIR,true);flare.Material=Enum.Material.Neon;flare.Transparency=1
 -- A glowing band on the canister: the color of what went in last.
 local glow=part(model,'Glow',MOUTH,true);glow.Material=Enum.Material.Neon;glow.Size=Vector3.new(.5,.84,.84)
 -- The cone (your own only): its layered shells, a rim round the end of
 -- the reach, specks and clouds pulled in; and the gem's sparkles.
 local cone=player==Players.LocalPlayer and newCone(model) or nil
 r={model=model,parts=parts,hole=hole,flare=flare,glow=glow,cone=cone,glowColor=MOUTH,weight=0,shown=false,hum={},whine={}}
 -- (The streak counter is the vacuum's own, Vac:counter, not this rig's.)
 self.rigs[player]=r
 return r
end
-- The streak counter over you: the count, its bar, its sparks. A screen
-- GUI placed over your head each frame (owner, Dec 6: "why use a world
-- billboard and not screengui over teh player"; the billboard never
-- showed): always on top, one size on screen. (Owner, Dec 8: "the ui for
-- the combo while sucking goes away when you put away your vacuum": it was
-- built on the tool's model and went with it. Now it is the vacuum's own,
-- made once and drawn every frame (Vac:step) until the streak's bar runs
-- out, tool out or not.)
function Vac:counter(): any
 if self.count and self.count.screen.Parent then return self.count end
 local player=Players.LocalPlayer
 local gui=player and player:FindFirstChildOfClass('PlayerGui')
 if not gui then return nil end
 do
  local screen=Instance.new('ScreenGui');screen.Name='VacuumStreak';screen.ResetOnSpawn=false;screen.IgnoreGuiInset=true
  screen.DisplayOrder=6;screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
  screen.Parent=gui
  local board=Instance.new('Frame');board.Name='VacuumCount';board.BackgroundTransparency=1;board.AnchorPoint=Vector2.new(.5,1)
  board.Size=UDim2.fromOffset(BOARD_W,BOARD_H);board.Visible=false;board.Parent=screen
  local holder=Instance.new('Frame');holder.Name='Count';holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
  holder.Position=UDim2.new(.5,0,1,-34);holder.Size=UDim2.fromOffset(BOARD_W,60);holder.ZIndex=3;holder.Parent=board
  local scale=Instance.new('UIScale');scale.Parent=holder
  local text=Instance.new('TextLabel');text.Name='Streak';text.BackgroundTransparency=1;text.AnchorPoint=Vector2.new(.5,1)
  text.Position=UDim2.new(.5,0,1,-STREAK_BAR_H-6);text.Size=UDim2.fromOffset(BOARD_W,40)
  text.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  text.TextSize=36;text.TextColor3=Color3.new(1,1,1);text.TextStrokeTransparency=1;text.TextTransparency=1;text.Text='';text.ZIndex=4;text.Parent=holder
  local stroke=Instance.new('UIStroke');stroke.Name='Ink';stroke.Color=INK;stroke.Thickness=3;stroke.LineJoinMode=Enum.LineJoinMode.Round;stroke.Parent=text
  -- The bar under it: an ink track, the streak's colour draining from the right.
  local track=Instance.new('Frame');track.Name='Track';track.BorderSizePixel=0;track.BackgroundColor3=INK;track.AnchorPoint=Vector2.new(.5,1)
  track.Position=UDim2.new(.5,0,1,0);track.Size=UDim2.fromOffset(STREAK_BAR_W,STREAK_BAR_H);track.ZIndex=4;track.Parent=holder
  local fill=Instance.new('Frame');fill.Name='Fill';fill.BorderSizePixel=0;fill.Position=UDim2.fromOffset(2,2)
  fill.Size=UDim2.fromOffset(STREAK_BAR_W-4,STREAK_BAR_H-4);fill.ZIndex=5;fill.Parent=track
  local sparks={}
  for k=1,SPARKS do
   local sq=Instance.new('Frame');sq.Name='Spark';sq.BorderSizePixel=0;sq.AnchorPoint=Vector2.new(.5,.5);sq.Visible=false;sq.ZIndex=2;sq.Parent=board
   sparks[k]={f=sq,life=0}
  end
  self.count={screen=screen,board=board,holder=holder,text=text,stroke=stroke,track=track,fill=fill,scale=scale,sparks=sparks,emit=0,shown=0}
 end
 return self.count
end

local function torsoRoot(player: Player): BasePart?
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end

-- The catch: a flat fan in front of the mouth (owner, Nov 24: "only look
-- forward, not up and down"; earlier "it sometimes sucks from the side and
-- back"). Measured flat from a point just behind the mouth: within RANGE,
-- within ANGLE of the heading, in front of the mouth, and from DROP below
-- your feet to RISE above them.
function Vac:fan(position: Vector3,range: number,cos: number): number?
 if not self.mouth or not self.flat or not self.feet then return nil end
 local apex=self.mouth-self.flat*1.6
 local d=Vector3.new(position.X-apex.X,0,position.Z-apex.Z)
 local m=d.Magnitude
 if m>range+1.6 or m<1e-3 then return nil end
 local dy=position.Y-self.feet
 if dy< -Vac.DROP or dy>Vac.RISE then return nil end
 local along=d:Dot(self.flat)
 if along<1 then return nil end
 local c=along/m
 if c<cos then return nil end
 return m
end
function Vac:inCone(position: Vector3): boolean
 if not self.on then return false end
 return self:fan(position,Vac.RANGE,COS)~=nil
end
-- How close a position is to being caught (0 to 1): inside a wider, longer
-- fan around the real one. Pieces there quiver toward the mouth.
function Vac:near(position: Vector3): number
 if not self.on or self.full then return 0 end
 local m=self:fan(position,Vac.RANGE+6,NEAR_COS)
 if not m then return 0 end
 local apex=self.mouth-self.flat*1.6
 local d=Vector3.new(position.X-apex.X,0,position.Z-apex.Z)
 local c=d:Dot(self.flat)/math.max(1e-3,m)
 return math.clamp((c-NEAR_COS)/(1-NEAR_COS),0,1)*(1-m/(Vac.RANGE+8))^.5*(.5+.5*self.power)
end
-- Seconds between pieces it takes, and how many may be on their way at
-- once: faster and more as it works up to full power.
-- (Owner, Nov 25 later: "make sure that the vacuum sucks at its old
-- capacity, and the backpack just starts with like 300 space": back to the
-- old pull, with a bag ten times the size instead of a suction rate.)
function Vac:grabGap(): number
 return .055-.037*self.power
end
function Vac:flyMax(): number
 return math.floor(8+22*self.power)
end
-- With a full backpack it takes nothing: there was something to take, so
-- the motor chokes (DigCubeView calls this).
function Vac:choke(now: number)
 if now-self.chokeAt>1.4 then
  self.chokeAt=now
  if self.ctx.audio then self.ctx.audio:play('vac_off',self.mouth,{level=.35,pitch=1.25}) end
  self:rumble(.3)
 end
end

-- A big piece jammed in the mouth: the tool strains and shakes (and the
-- hum dips) until it goes in.
function Vac:strain()
 self.strainV=1
end
-- A piece went in: the lip bulges, the canister squashes, the tool kicks,
-- the hum lifts, the canister takes the rock's color and the run counts up
-- (and drives the vacuum harder).
function Vac:gulp(color: Color3?,big: boolean?)
 local now=os.clock()
 -- The streak (DigCube.VAC_*): one more, its bar full again.
 if now-self.streakAt>keep() then self.streak=0;self.ladder=0 end
 local before=DigCube.vacTier(self.streak)
 if streaks() then self.streak+=1 end
 self.streakAt=now
 local tierUp=DigCube.vacTier(self.streak)>before
 self.boost=math.min(1,self.boost+(big and .45 or .18))
 self.bulge=math.max(self.bulge,big and 1.5 or .8)
 self.squash=big and 1 or math.max(self.squash,.5)
 self.strainV=0
 if now-self.chainAt>1.1 then self.chain=0 end
 self.chain+=1;self.chainAt=now
 self:rumble(big and .5 or .16)
 local r=self.rigs[Players.LocalPlayer]
 local audio=self.ctx.audio
 if big and audio and self.mouth then
  audio:play('stone_land',self.mouth,{level=.7,pitch=.95+math.random()*.1})
  if self.ctx.beat then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.35) end
 end
 if r then
  r.kick=math.max(r.kick or 0,big and 1.6 or .7);r.twist=(math.random()<.5 and -1 or 1)*(big and 1 or .4)
  if color then r.glowColor=color;r.glowAt=now end
  local c=self:counter()
  if c then c.punch=math.max(c.punch or 0,big and 1.4 or 1) end
 end
 -- The climbing tink: a semitone up a piece, LADDER of them, then low again.
 if audio and self.mouth and now-self.tinkAt>=.06 then
  self.tinkAt=now
  local step=self.ladder%LADDER;self.ladder+=1
  audio:play('vac_tink',self.mouth,{level=.5+.35*step/LADDER,pitch=2^(step/12)})
 end
 -- A new tier: a deep knock, and the counter jumps in its new colour.
 if tierUp then
  if self.count then self.count.punch=2.2;self.count.flash=now end
  if audio and self.mouth then audio:play('rubble_in',self.mouth,{level=1.4,pitch=.72});audio:play('gravel_clink',self.mouth,{level=1,pitch=.85}) end
  if self.ctx.beat and self.mouth then self.ctx.beat('Pop',self.mouth,workspace:GetServerTimeNow(),.6) end
  self:rumble(.7)
 end
end

-- Aim: the camera's heading only (never its pitch), tipped down by TILT.
local function headingFrom(root: BasePart): Vector3
 local camera=workspace.CurrentCamera
 local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<.05 then flat=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
 return flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
end
local function tilted(flat: Vector3): Vector3
 return (flat*math.cos(Vac.TILT)+Vector3.yAxis*math.sin(Vac.TILT)).Unit
end

-- The camera eases in a little as it pulls hard. Added on top of whatever
-- else sets the field of view, and given back exactly.
function Vac:stepFov(want: number)
 local camera=workspace.CurrentCamera
 if not camera or camera.CameraType==Enum.CameraType.Scriptable then return end
 local d=want-self.fovApplied
 if math.abs(d)<.01 then return end
 camera.FieldOfView=math.clamp(camera.FieldOfView+d,20,110)
 self.fovApplied=want
end

function Vac:step(now: number)
 local dt=math.clamp(now-(self.stepAt or now),0,.1);self.stepAt=now
 local me=Players.LocalPlayer
 tune(me)
 local root=me and torsoRoot(me)
 local held=self.ctx.vacuum~=nil and self.ctx.vacuum()==true and root~=nil
 local humanoid=root and root.Parent and root.Parent:FindFirstChildOfClass('Humanoid')
 if held and not self.on then
  self.on=true;self.spin=0;self.startAt=os.clock()
  if self.ctx.audio then self.ctx.audio:play('vac_on',nil,{level=.5}) end
  self:rumble(.35)
 elseif not held and self.on then
  -- Owner, Nov 24: "make the vacuum sound fade out when you switch tools".
  -- It spins down over TAIL: the hum fades and drops in pitch with the
  -- tool, and pieces already flying in still go in.
  self.on=false;self.strainV=0;self.tail=os.clock()+TAIL
  if self.ctx.audio then self.ctx.audio:play('vac_off',nil,{level=.45}) end
 end
 self.full=self.on and self.ctx.bagFull~=nil and self.ctx.bagFull()==true
 -- Face the heading while it runs (and give turning back when it stops).
 if self.on and root then
  self.flat=headingFrom(root)
  self.aim=tilted(self.flat)
  self.feet=root.Position.Y-(humanoid and humanoid.HipHeight+root.Size.Y*.5 or 3)
  if humanoid and humanoid.AutoRotate then humanoid.AutoRotate=false;self.turned=humanoid end
  root.CFrame=CFrame.lookAt(root.Position,root.Position+self.flat)
 elseif self.turned then
  if self.turned.Parent then self.turned.AutoRotate=true end
  self.turned=nil
 end
 -- Everyone sees it (throttled; the last state is always sent).
 if self.sent~=self.on and now>=self.sendAt and self.ctx.command then
  self.sent=self.on;self.sendAt=now+.15
  pcall(function() self.ctx.command:FireServer('Vacuum',{on=self.on}) end)
 end
 -- Power: spin-up, then a run of pieces drives it harder. A full backpack
 -- holds it at a choked idle.
 if self.on then self.spin=math.min(1,self.spin+dt/SPIN_UP) else self.spin=math.max(0,self.spin-dt/TAIL) end
 if os.clock()-self.chainAt>1.1 then self.chain=0 end
 -- The streak's bar has run out: it ends, and pays its bonus (ctx.streakEnd).
 if self.streak>0 and os.clock()-self.streakAt>keep() then
  local n=self.streak
  self.streak=0;self.ladder=0;self.endedAt=os.clock()
  if self.ctx.streakEnd then task.spawn(self.ctx.streakEnd,n) end
 end
 local wantDrive=self.on and not self.full and math.min(1,self.chain/DRIVE_RUN) or 0
 self.drive+=(wantDrive-self.drive)*math.min(1,dt*(wantDrive>self.drive and 3 or 1.2))
 local s=1-(1-self.spin)^2
 self.power=s*(self.full and .3 or .7+.3*self.drive)
 self.boost=math.max(0,self.boost-dt*2.2)
 self.bulge=math.max(0,self.bulge-dt*7)
 self.squash=math.max(0,self.squash-dt*6)
 self.strainV=math.max(0,self.strainV-dt*2.5)
 self:stepRumble(dt)
 local reduced=self.ctx.reduced~=nil and self.ctx.reduced()==true
 self:stepFov(reduced and 0 or ((self.on and not self.full) and -FOV_PULL*self.power*(.4+.6*self.drive) or 0))
 local camera=workspace.CurrentCamera
 for _,player in ipairs(Players:GetPlayers()) do
  local proot=torsoRoot(player)
  local local_=player==me
  local active=proot~=nil and (local_ and self.on or (not local_ and player:GetAttribute('Vacuuming')==true))
  local near=proot~=nil and (not camera or (camera.CFrame.Position-proot.Position).Magnitude<120)
  local r=self.rigs[player]
  if (active and near) or r then
   r=r or self:rig(player)
   if active and near then r.weight=math.min(1,r.weight+dt/.1) else r.weight=math.max(0,r.weight-dt/(local_ and TAIL or .2)) end
   if r.weight<=0 and not active then
    r.model:Destroy();self.rigs[player]=nil
    if self.ctx.audio then self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
    continue
   end
   local flat=local_ and self.flat or nil
   if not flat and proot then
    local f=proot.CFrame.LookVector
    flat=Vector3.new(f.X,0,f.Z)
    flat=flat.Magnitude>.05 and flat.Unit or Vector3.zAxis
   end
   if not proot or not flat then continue end
   self:draw(r,player,proot,flat,now,reduced,local_)
  end
 end
 -- The streak counter: drawn while a streak runs or fades, the tool out or not.
 local c=self.count
 if self.streak>0 or (c and (c.shown>0 or c.live==true)) then
  c=self:counter()
  local mroot=me and torsoRoot(me)
  if c and mroot then self:drawCount(c,true,1,now,reduced,mroot) elseif c then c.board.Visible=false end
 end
 for player,r in pairs(self.rigs) do
  if not player.Parent then
   r.model:Destroy();self.rigs[player]=nil
   if self.ctx.audio then self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
  end
 end
end

-- The streak counter (your own vacuum): "12x" in its tier's colour, the
-- bar under it draining to the end of the streak, and square sparks rising
-- off it, more and faster each tier. It shows from the first piece and
-- fades as the streak ends.
function Vac:drawCount(c: any,mine: boolean,w: number,now: number,reduced: boolean,root: BasePart)
 local dt=math.clamp(now-(c.at or now),0,.1);c.at=now
 local run=mine and self.streak or 0
 local left=run>0 and math.clamp(1-(now-self.streakAt)/keep(),0,1) or 0
 local want=(run>0 and w>.3) and 1 or 0
 c.shown+=(want-c.shown)*math.min(1,dt*(want>c.shown and 14 or 7))
 if c.shown<.01 then c.shown=0 end
 if run>0 then c.run=run end
 local tier=DigCube.vacTier(c.run or 0)
 local look=TIER_LOOK[tier]
 c.punch=math.max(0,(c.punch or 0)-dt*7)
 local flash=math.clamp(1-(now-(c.flash or -10))/.35,0,1)
 local alpha=1-c.shown
 -- Over your head, on screen (its foot a little above it).
 local camera=workspace.CurrentCamera
 local spot,onScreen=Vector3.zero,false
 if camera then
  local v,on=camera:WorldToViewportPoint(root.Position+Vector3.yAxis*3.4)
  spot,onScreen=v,on and v.Z>0
 end
 c.board.Position=UDim2.fromOffset(math.floor(spot.X+.5),math.floor(spot.Y+.5))
 c.board.Visible=onScreen and (c.shown>0 or c.live==true)
 if c.shown>0 then
  local label=tostring(c.run or 0)..'x'
  if c.text.Text~=label then c.text.Text=label end
  c.text.TextTransparency=alpha;c.stroke.Transparency=alpha
  c.text.TextColor3=look.color:Lerp(Color3.new(1,1,1),flash*.7)
  c.text.TextSize=math.floor(30+2*tier)
  c.scale.Scale=(reduced and 1 or (.7+.3*c.shown))*(1+.22*c.punch)
  c.track.BackgroundTransparency=.25+.75*alpha
  c.fill.BackgroundTransparency=alpha
  c.fill.BackgroundColor3=look.color
  c.fill.Size=UDim2.fromOffset(math.floor((STREAK_BAR_W-4)*left+.5),STREAK_BAR_H-4)
 end
 -- Sparks: squares rising off the count, spinning, shrinking as they go.
 c.live=false
 local rate=(not reduced and run>0 and c.shown>.5) and look.rate or 0
 c.emit+=rate*dt
 for _,sp in ipairs(c.sparks) do
  if sp.life<=0 and c.emit>=1 then
   c.emit-=1
   local hot=math.random()<look.hot
   sp.life=.5+math.random()*.5;sp.age=0
   sp.x=BOARD_W*.5+(math.random()-.5)*70;sp.y=BOARD_H-40+(math.random()-.5)*14
   sp.vx=(math.random()-.5)*24;sp.vy=-look.speed*(.6+.8*math.random())
   sp.size=look.size*(.6+.8*math.random());sp.rot=math.random()*90;sp.spin=(math.random()-.5)*360
   sp.color=hot and Color3.new(1,1,1) or look.color:Lerp(Color3.new(1,1,1),math.random()*.3)
   sp.f.BackgroundColor3=sp.color
  end
  if sp.life>0 then
   sp.age+=dt
   if sp.age>=sp.life then sp.life=0;sp.f.Visible=false
   else
    c.live=true
    local u=sp.age/sp.life
    sp.x+=sp.vx*dt;sp.y+=sp.vy*dt;sp.vy*=1-dt*.8;sp.rot+=sp.spin*dt
    local size=math.max(1,math.floor(sp.size*(1-u*u)+.5))
    sp.f.Visible=true
    sp.f.Position=UDim2.fromOffset(math.floor(sp.x+.5),math.floor(sp.y+.5))
    sp.f.Size=UDim2.fromOffset(size,size);sp.f.Rotation=sp.rot
    sp.f.BackgroundTransparency=u*u
   end
  end
 end
 c.emit=math.min(c.emit,3)
end

function Vac:draw(r: any,player: Player,root: BasePart,flat: Vector3,now: number,reduced: boolean,mine: boolean)
 local aim=tilted(flat)
 -- Held at the right hip, pointing along the aim; pops to size as it comes
 -- out. Each gulp recoils it back and twists it; a jammed piece shakes it;
 -- a full backpack makes it judder.
 local grip=root.CFrame:PointToWorldSpace(GRIP)
 local kick=(r.kick or 0);r.kick=math.max(0,kick-.16)
 local twist=(r.twist or 0);r.twist=twist*.8
 local strain=mine and self.strainV or 0
 local power=mine and self.power or .6
 local choke=mine and self.full
 local shake=Vector3.zero
 if strain>0 then shake=Vector3.new(0,math.sin(now*90)*.06,math.cos(now*77)*.06)*strain end
 if choke then shake+=Vector3.new(0,math.sin(now*23)*.03,0)*(math.sin(now*5)>.3 and 1 or 0) end
 local axis=CFrame.lookAt(grip,grip+aim)*CFrame.Angles(0,math.pi/2,0)*CFrame.new(Vector3.new(-.16*kick,0,0)+shake)*CFrame.Angles(twist*.12*kick,0,.08*kick)
 local w=r.weight
 local pop=(w<1 and (1-(1-w)^3)*(1+.15*math.sin(w*math.pi)) or 1)*TOOL
 -- A fine buzz that rises with power.
 local wobble=math.sin(now*(40+30*power))*(.012+.02*power)*w
 local turn=now*(4+10*power)
 for _,q in ipairs(r.parts) do
  q.part.CFrame=axis*CFrame.new(q.x*pop,wobble,0)*CFrame.Angles(q.part.Name=='Canister' and 0 or turn,0,0)
  q.part.Transparency=w>.02 and 0 or 1
 end
 -- The lip bulges with each gulp and settles back.
 local bulge=mine and self.bulge or 0
 local squash=mine and self.squash or 0
 local size=pop*1000+math.floor(bulge*40)+math.floor(squash*20)*.001
 if size~=r.size then
  r.size=size
  for n,q in ipairs(r.parts) do
   local s=FUNNEL[n]
   local b=q.mouth and 1+.22*bulge*(q.x+.3) or 1
   -- The canister squashes short and fat as a piece lands in it.
   local long,fat=1,1
   if q.part.Name=='Canister' then long,fat=1-.22*squash,1+.2*squash end
   q.part.Size=Vector3.new(s.len*long*TOOL,s.d*pop*b*fat,s.d*pop*b*fat)
  end
 end
 -- The canister band glows in the color of the last rock in, then cools.
 local age=os.clock()-(r.glowAt or -10)
 local heat=math.clamp(1-age/1.2,0,1)
 r.glow.CFrame=axis*CFrame.new(-1.15*pop,wobble,0)
 r.glow.Size=Vector3.new(.5*TOOL,(.84+.08*heat)*pop,(.84+.08*heat)*pop)
 r.glow.Color=(choke and CHOKE or MOUTH):Lerp(r.glowColor or MOUTH,choke and 0 or .35+.65*heat)
 r.glow.Transparency=w>.02 and .55-.5*math.max(heat,choke and .5 or 0) or 1
 local mouth=axis:PointToWorldSpace(Vector3.new(MOUTH_X*pop,0,0))
 if mine then self.mouth=mouth end
 -- The mouth: a dark hole, and a rim that flares as a piece goes in.
 local lip=FUNNEL[#FUNNEL].d*pop
 r.hole.Size=Vector3.new(.04,lip*.82,lip*.82)
 r.hole.CFrame=axis*CFrame.new((MOUTH_X-.03)*pop,wobble,0)
 r.hole.Transparency=w>.02 and 0 or 1
 local flash=reduced and 0 or math.min(1,bulge)
 r.flare.Size=Vector3.new(.05,lip*(1.02+.25*flash),lip*(1.02+.25*flash))
 r.flare.CFrame=axis*CFrame.new((MOUTH_X+.02)*pop,wobble,0)
 r.flare.Transparency=(w>.02 and flash>.02) and 1-.8*flash or 1
 self:drawCone(r,mouth,flat,aim,now,reduced,w,power,choke)
 -- The hum: one steady loop that spins up with the tool, climbs with power
 -- and with each gulp, chokes with a full backpack, and fades and drops in
 -- pitch as it spins down. The whine comes in with the drive.
 local audio=self.ctx.audio
 if audio then
  if w>.02 then
   local level=w*(mine and 1 or .55)*(.8+.25*self.boost*(mine and 1 or 0))
   local pitch=(.82+.26*power+.05*(mine and self.boost or 0)-.08*strain)*(.7+.3*w)
   if choke then pitch*=.92+.06*math.sin(now*9) end
   audio:setLoop(r.hum,'vac_loop',mouth,level,pitch)
   local drive=mine and self.drive or 0
   if drive>.05 and w>.5 then audio:setLoop(r.whine,'vac_turbo',mouth,w*drive,.9+.3*drive) else audio:stopLoop(r.whine) end
  else
   audio:stopLoop(r.hum);audio:stopLoop(r.whine)
  end
 end
end

-- A point somewhere in the far part of the cone (where specks and clouds
-- start), not under the ground.
local function conePoint(mouth: Vector3,aim: Vector3,side: Vector3,upv: Vector3,len: number,radius: number,floor: number,near: number): Vector3
 local along=len*(near+(1-near)*math.random())
 local a=math.random()*math.pi*2
 local rr=radius*(along/len)*math.sqrt(math.random())
 local p=mouth+aim*along+(side*math.cos(a)+upv*math.sin(a))*rr
 if p.Y<floor+.3 then p=Vector3.new(p.X,floor+.3+math.random()*1.5,p.Z) end
 return p
end
-- Moves a speck or cloud one step: pulled to the mouth (harder the closer
-- it is) and swirled round the cone's axis (faster near the mouth), with
-- drag. False once it has gone in.
local function pull(m: any,mouth: Vector3,aim: Vector3,dt: number,suck: number,swirl: number,drag: number,range: number): boolean
 local to=mouth-m.pos
 local d=to.Magnitude
 if d<.6 then return false end
 local rel=m.pos-mouth
 local along=rel:Dot(aim)
 local radial=rel-aim*along
 local tangent=aim:Cross(radial)
 tangent=tangent.Magnitude>1e-3 and tangent.Unit or Vector3.zero
 local close=1/(.25+math.max(0,along)/range)
 local acc=(to/d)*suck*close+tangent*swirl*math.min(3,close)
 m.vel=m.vel*math.exp(-dt*drag)+acc*dt
 m.pos+=m.vel*dt
 return true
end
-- The cone, in layers: three nested shells of twisted ribbons turning
-- different ways (the outer two with clouds flowing in), the rim, specks
-- and clouds pulled in on a swirl. Brighter and faster with power; red and
-- stuttering with a full backpack. Its floor fades where it goes into the
-- ground.
-- (For any cone: `floor` is the ground under it, `range` its reach, `lip`
-- the mouth's radius, `angle` its half-angle.)
Vac.PULSE={every=3,time=1.7,shell=2.4,lift=.5,rim=2.2,swell=2}
local function drawCone(cone: any,mouth: Vector3,aim: Vector3,now: number,reduced: boolean,w: number,power: number,choke: boolean?,
 floor: number,range: number,lip: number,angle: number)
 local dt=math.clamp(now-(cone.t or now),0,.05);cone.t=now
 local show=not reduced and w>.02
 for _,sh in ipairs(cone.shells) do for _,b in ipairs(sh.beams) do b.Enabled=show end end
 for _,b in ipairs(cone.rimBeams) do b.Enabled=show end
 if not show then
  for _,m in ipairs(cone.motes) do m.part.Transparency=1;m.pos=nil end
  for _,c in ipairs(cone.clouds) do if c.emitter.Enabled then c.emitter.Enabled=false;c.emitter:Clear() end;c.pos=nil end
  return
 end
 local side=aim:Cross(Vector3.yAxis)
 side=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
 local upv=side:Cross(aim).Unit
 local grow=1-(1-math.min(1,w))^3
 local len=range*grow
 local radius=len*math.tan(angle)
 local color=choke and CHOKE or AIR
 local inner=choke and CHOKE or MOUTH:Lerp(AIR,.4)
 local bright=(.7+.6*power)*w*(choke and (.6+.4*math.sin(now*12)) or 1)
 local flow=choke and .3 or (.6+1.6*power)
 -- (Owner, Dec 6: "make the vacuum cone pulse periodically to show its
 -- shape. same for vacuum drone": every PULSE.every seconds the whole cone
 -- lights for a moment, shells and rim, and fades back; the rim swells with
 -- it. Each cone keeps its own beat.)
 cone.beat=cone.beat or math.random()*Vac.PULSE.every
 local pz=0
 if not choke then
  local u=((now+cone.beat)%Vac.PULSE.every)/Vac.PULSE.time
  -- (Same day: "light up more more and also have a slower sin wave fade in
  -- and out for this extra visible state": one slow sine swell, in and out.)
  if u<1 then pz=math.sin(math.pi*u)^2 end
 end
 local function frame(pos: Vector3,y: Vector3,along: Vector3): CFrame
  local x=along-y*along:Dot(y)
  x=x.Magnitude>1e-3 and x.Unit or aim
  return CFrame.fromMatrix(pos,x,y)
 end
 for _,sh in ipairs(cone.shells) do
  local spec=sh.spec
  local R=radius*spec.r
  local r0=lip*(.35+.55*spec.r)
  local turn=(sh.turn or 0)+dt*spec.spin*(.5+.9*power)*(choke and .3 or 1);sh.turn=turn
  local step=math.pi*2/spec.n
  local twist=spec.twist*(.7+.5*power)
  local seen=math.min(.96,(1-spec.alpha)*bright*(1+Vac.PULSE.shell*pz)+Vac.PULSE.lift*pz*w)
  for k=1,spec.n do
   local th=turn+k*step
   local tm=th+twist
   local out=side*math.cos(th)+upv*math.sin(th)
   local tan=-side*math.sin(th)+upv*math.cos(th)
   local outM=side*math.cos(tm)+upv*math.sin(tm)
   local tanM=-side*math.sin(tm)+upv*math.cos(tm)
   local P=mouth+aim*len+out*R
   local M=mouth+aim*.3+outM*r0
   local dir=M-P
   sh.rim[k].WorldCFrame=frame(P,tan,dir)
   sh.mouth[k].WorldCFrame=frame(M,tanM,dir)
   local b=sh.beams[k]
   b.Width0=R*step*1.15;b.Width1=r0*step*1.5+.04
   -- Into the ground: that ribbon fades.
   local under=math.clamp((floor-P.Y+.5)/3,0,1)
   local v=seen*(1-under)
   b.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1-v*.35),NumberSequenceKeypoint.new(.3,1-v),NumberSequenceKeypoint.new(.8,1-v*.75),NumberSequenceKeypoint.new(1,1)})
   b.Color=ColorSequence.new(color,inner)
   if spec.cloud then b.TextureSpeed=spec.speed*flow end
  end
 end
 -- The rim at the end of the reach (hidden where it is in the ground).
 for n,a in ipairs(cone.rimAt) do
  local ang=(n-1)/RIM*math.pi*2
  a.WorldPosition=mouth+aim*len+(side*math.cos(ang)+upv*math.sin(ang))*radius
 end
 for n,b in ipairs(cone.rimBeams) do
  local y=math.min(cone.rimAt[n].WorldPosition.Y,cone.rimAt[n%RIM+1].WorldPosition.Y)
  local under=math.clamp((floor-y+.3)/1.5,0,1)
  b.Transparency=NumberSequence.new(1-math.min(1,.55*bright*(1+Vac.PULSE.rim*pz)+.3*pz*w)*(1-under))
  b.Color=ColorSequence.new(color)
  local rw=.13*(1+Vac.PULSE.swell*pz)
  b.Width0=rw;b.Width1=rw
 end
 -- Specks, by forces: pulled in and swirled; stretched along their speed.
 local suck=choke and 4 or (18+40*power)
 local swirl=(choke and 2 or (5+12*power))
 for _,m in ipairs(cone.motes) do
  if not m.pos or not pull(m,mouth,aim,dt,suck,swirl,2.4,range) or (m.pos-mouth).Magnitude>range+6 then
   m.pos=conePoint(mouth,aim,side,upv,len,radius,floor,.35)
   m.vel=(mouth-m.pos).Unit*(2+3*power)
   m.born=now
  end
  local v=m.vel
  local speed=v.Magnitude
  local age=math.clamp((now-(m.born or now))/.25,0,1)
  if speed<.05 or (choke and math.sin(now*12+m.s*90)<0) then m.part.Transparency=1
  else
   local l=math.clamp(speed*.03,.12,.7)
   m.part.Size=Vector3.new(m.s,m.s,l)
   m.part.CFrame=CFrame.lookAt(m.pos,m.pos+v)
   m.part.Color=color
   m.part.Transparency=1-(.3+.45*power)*w*age
  end
 end
 -- Clouds: soft puffs carried in on the same forces, slower and wider.
 for _,c in ipairs(cone.clouds) do
  if not c.pos or not pull(c,mouth,aim,dt,suck*.45,swirl*1.3,1.6,range) or (c.pos-mouth).Magnitude<1.6 then
   c.emitter:Clear()
   c.pos=conePoint(mouth,aim,side,upv,len,radius,floor,.6)
   c.vel=Vector3.zero
  end
  c.part.CFrame=CFrame.new(c.pos)
  c.emitter.Color=ColorSequence.new(color)
  local near=math.clamp((c.pos-mouth).Magnitude/len,0,1)
  c.emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5+1.1*near),NumberSequenceKeypoint.new(1,1+1.8*near)})
  c.emitter.Rate=choke and 4 or (10+14*power)
  if not c.emitter.Enabled then c.emitter.Enabled=true end
 end
end

function Vac:drawCone(r: any,mouth: Vector3,flat: Vector3,aim: Vector3,now: number,reduced: boolean,w: number,power: number,choke: boolean?)
 if not r.cone then return end
 drawCone(r.cone,mouth,aim,now,reduced,w,power,choke,self.feet or mouth.Y-2.6,Vac.RANGE,FUNNEL[#FUNNEL].d*TOOL*.5,CONE_ANGLE)
end
-- A vacuum drone's cone (HelperView): the same layers, specks and swirl as
-- yours, from its mouth along `aim`, `range` studs long; w 0 hides it.
function Vac.drawConeAt(cone: any,mouth: Vector3,aim: Vector3,now: number,reduced: boolean,w: number,power: number,floor: number,range: number,lip: number,angle: number)
 drawCone(cone,mouth,aim,now,reduced,w,power,nil,floor,range,lip,angle)
end

function Vac:destroy()
 if self.turned and self.turned.Parent then self.turned.AutoRotate=true end
 self:stepFov(0)
 pcall(function()
  local haptics=game:GetService('HapticService')
  haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,0)
  haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,0)
 end)
 if self.ctx.audio then
  for _,r in pairs(self.rigs) do self.ctx.audio:stopLoop(r.hum);self.ctx.audio:stopLoop(r.whine) end
 end
 if self.folder then self.folder:Destroy() end
 self.rigs={}
end

return Vac
