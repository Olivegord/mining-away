-- Client-only color and particle accents for the cube fleet and the square
-- fields. Purely cosmetic: no remotes, damage, rewards or timing. Bundled
-- inside Presentation (exposed as Presentation.Fun) to avoid another
-- top-level local in the client controller.
local Fun={}
local SQUARE='rbxasset://textures/particles/SquareParticle.png'
local SPARKLE='rbxasset://textures/particles/sparkles_main.dds'
local WHITE=Color3.new(1,1,1)
local rgb=Color3.fromRGB
-- Bright, friendly hues that stay distinct from each other and from stone.
Fun.Palette={
 rgb(255,92,120), -- coral
 rgb(66,196,255), -- sky
 rgb(132,226,74), -- lime
 rgb(255,196,44), -- sunflower
 rgb(190,104,255),-- grape
 rgb(255,138,54), -- tangerine
 rgb(40,222,190), -- teal
 rgb(255,120,214),-- bubblegum
}
-- Each square field gets one vivid signature color (CrystalZone order).
Fun.ZoneColors={rgb(255,170,40),rgb(255,72,96),rgb(80,190,255),rgb(176,102,255),rgb(255,150,232)}
local MINERAL={Amber=1,RunRuby=2,Ruby=2,RunQuartz=3,Quartz=3,RunCobalt=3,RunViolet=4,Violet=4,Diamond=5,RunEmerald=5}
function Fun.mineralColor(name)
 local zone=MINERAL[name or '']
 return zone and Fun.ZoneColors[zone] or nil
end
local function reduced()
 local ok,value=pcall(function() return game:GetService('GuiService').ReducedMotionEnabled end)
 return ok and value==true
end
Fun.reduced=reduced
local function hash(text)
 local h=0
 for i=1,#text do h=(h*31+string.byte(text,i))%2147483647 end
 return h
end
function Fun.colorFor(id)
 local n=tonumber(id)
 local index=(n and math.floor(n) or hash(tostring(id)))%#Fun.Palette+1
 return Fun.Palette[index]
end
local function bare(parent,name,size,color,material,class)
 local p=Instance.new(class or 'Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.CastShadow=false;p.Size=size;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.Parent=parent
 return p
end
local function attach(part,body,offset)
 -- Model:PivotTo moves every part of the render clone rigidly, so accents
 -- stay anchored at a fixed offset from the hull.
 part.CFrame=body.CFrame*offset
end
-- Paint a drone's local render clone. Returns a small record for stepCube.
Fun.CUBE_VIEW_SCALE=.56
local function muted(c,k)
 local l=c.R*.3+c.G*.59+c.B*.11
 return c:Lerp(Color3.new(l,l,l),k or .45)
end
-- Fun.rolePrimary(role) -> Color3 and Fun.roleStyle(role) -> DigCube style are
-- installed by the client controller from the DigCubeView statics (nil until then).
-- Owner, Nov 22: "all drones ... look the exact same, they just have
-- different skins". Every type now has its own body: its own shape, size,
-- proportions and moving parts (Fun.BODIES), in its own color, and every
-- drone of one type looks exactly the same. The Striker stays the classic
-- cube. One small glowing part per body (its eye, lens or core) is where
-- its attack comes from; nothing else on a drone glows or sheds particles.
Fun.ROLE_SECONDARY={
 Striker=rgb(255,236,200),Charger=rgb(255,214,90),Ballcaster=rgb(255,120,214),Needler=rgb(255,238,176),
 Bubbler=rgb(200,240,255),Halver=rgb(232,236,255),Gridcutter=rgb(255,226,214),Singularity=rgb(255,96,206),
 Starforge=rgb(206,224,255),Frostbite=rgb(244,252,255),Resonator=rgb(232,200,255),Ramiel=rgb(255,176,186),
 Nomad=rgb(255,112,64),Lancer=rgb(255,70,86),
}
local NEUTRAL=rgb(150,160,172)
function Fun.accentFor(primary,role)
 return Fun.ROLE_SECONDARY[role or ''] or (primary and primary:Lerp(WHITE,.45)) or NEUTRAL
end
-- How much bigger or smaller a type's body is than the standard one.
Fun.ROLE_SCALE={Charger=1.3,Needler=.8,Singularity=1.08,Ramiel=1.05,Lancer=.95,Ballcaster=1,Gridcutter=1.05,Bubbler=1.1,Nomad=1.1}
-- Where the attack leaves the body (the beam's origin), in body sizes below its middle.
Fun.ROLE_BELLY={Striker=.55,Charger=.55,Ballcaster=.62,Needler=.3,Bubbler=.68,Halver=.5,Gridcutter=.5,Singularity=.5,
 Starforge=.62,Frostbite=.48,Resonator=.78,Ramiel=.72,Nomad=.95,Lancer=1.15}
-- How each type floats while it follows you: bob height (studs) and speed
-- (Hz), how far it leans into turns, and a small hover jitter. Read by the
-- client's drone renderer.
Fun.MOTION={
 Striker={bob=.12,hz=.14},Charger={bob=.05,hz=.08,lean=.6},Ballcaster={bob=.16,hz=.12},Needler={bob=.05,hz=.45,lean=1.6,jitter=.035},
 Bubbler={bob=.38,hz=.09,lean=.4},Halver={bob=.1,hz=.15},Gridcutter={bob=.02,hz=.1,lean=0},Singularity={bob=.18,hz=.07,lean=.5},
 Starforge={bob=.14,hz=.16},Frostbite={bob=.1,hz=.12},Resonator={bob=.08,hz=.2,jitter=.02},Ramiel={bob=.22,hz=.06,lean=0},
 Nomad={bob=.06,hz=.1,lean=1.2},Lancer={bob=.08,hz=.16,lean=1.1},
}
local DARK=rgb(32,34,44)
local NEON=Enum.Material.Neon
local METAL=Enum.Material.Metal
local GLASS=Enum.Material.Glass
-- One part of a body, fixed to the hull at `offset` (studs, hull space).
local function piece(view,body,name,shape,size,offset,color,material,transparency)
 local class=shape=='Wedge' and 'WedgePart' or nil
 local p=bare(view,name,size,color,material,class)
 if shape=='Ball' or shape=='Cylinder' then p.Shape=Enum.PartType[shape] end
 p.Transparency=transparency or 0
 -- Solid bodies cast a shadow on the rock, so you can tell where they hover.
 p.CastShadow=material~=NEON and (transparency or 0)<.5
 attach(p,body,offset)
 return p
end
local UP=CFrame.Angles(0,0,math.pi/2) -- a cylinder standing up (its axis is X)
local ALONG=CFrame.Angles(0,math.pi/2,0) -- a cylinder lying along Z
local BODIES={}
-- Striker, the classic miner: the cube, a white lid, a dark visor and a lens underneath.
BODIES.Striker=function(v,b,u,col,acc,core,anim)
 b.Transparency=0
 piece(v,b,'TypeLid','Block',Vector3.new(u*.88,u*.08,u*.88),CFrame.new(0,u*.5+.035,0),col:Lerp(WHITE,.6))
 piece(v,b,'TypeVisor','Block',Vector3.new(u*.8,u*.2,u*.06),CFrame.new(0,u*.12,-u*.51),DARK)
 piece(v,b,'TypeLens','Cylinder',Vector3.new(u*.1,u*.52,u*.52),CFrame.new(0,-u*.52,0)*UP,core,NEON)
end
-- Charger, the heavy: a wide anvil over a dark hammer block with a glowing face, and two horns.
BODIES.Charger=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeAnvil','Block',Vector3.new(u*1.5,u*.5,u*1.05),CFrame.new(0,u*.18,0),col)
 piece(v,b,'TypeAnvilTop','Block',Vector3.new(u*1.36,u*.07,u*.92),CFrame.new(0,u*.46,0),col:Lerp(WHITE,.4))
 piece(v,b,'TypeHammer','Block',Vector3.new(u*.8,u*.42,u*.8),CFrame.new(0,-u*.27,0),DARK:Lerp(col,.3),METAL)
 piece(v,b,'TypeFace','Block',Vector3.new(u*.84,u*.06,u*.84),CFrame.new(0,-u*.5,0),core,NEON)
 for side=-1,1,2 do piece(v,b,'TypeHorn','Wedge',Vector3.new(u*.16,u*.44,u*.4),CFrame.new(side*u*.6,u*.64,-u*.28),acc) end
end
-- Ballcaster: a sphere in a dark belt, its charged orb glowing underneath.
BODIES.Ballcaster=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeSphere','Ball',Vector3.one*u*1.08,CFrame.new(),col)
 piece(v,b,'TypeBelt','Cylinder',Vector3.new(u*.16,u*1.18,u*1.18),UP,DARK)
 piece(v,b,'TypeOrb','Ball',Vector3.one*u*.42,CFrame.new(0,-u*.44,0),core,NEON)
end
-- Needler: a slim dart with a steel nose and three tail fins.
BODIES.Needler=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeShaft','Cylinder',Vector3.new(u*1.5,u*.34,u*.34),ALONG,col)
 piece(v,b,'TypeNose','Block',Vector3.one*u*.26,CFrame.new(0,0,-u*.78)*CFrame.Angles(math.pi/4,0,math.pi/4),acc:Lerp(WHITE,.3),METAL)
 for k=0,2 do
  piece(v,b,'TypeFin','Wedge',Vector3.new(u*.05,u*.34,u*.34),CFrame.new(0,0,u*.6)*CFrame.Angles(0,0,k*math.pi*2/3)*CFrame.new(0,u*.25,0),acc)
 end
 piece(v,b,'TypeTip','Ball',Vector3.one*u*.16,CFrame.new(0,-u*.22,-u*.2),core,NEON)
end
-- Bubbler: a glass bubble with a solid core bobbing inside it.
BODIES.Bubbler=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeBubble','Ball',Vector3.one*u*1.25,CFrame.new(),acc,GLASS,.55)
 local inner=piece(v,b,'TypeCore','Ball',Vector3.one*u*.5,CFrame.new(),col)
 table.insert(anim,{part=inner,base=CFrame.new(),mode='bob',amp=u*.12,hz=.35})
 piece(v,b,'TypeGlint','Ball',Vector3.one*u*.14,CFrame.new(u*.3,u*.34,-u*.3),WHITE,NEON,.25)
 piece(v,b,'TypeDrip','Ball',Vector3.one*u*.2,CFrame.new(0,-u*.6,0),core,NEON)
end
-- Halver: two halves either side of a glowing seam, a blade on each; the
-- halves part while it cuts.
BODIES.Halver=function(v,b,u,col,acc,core,anim)
 for side=-1,1,2 do
  local at=CFrame.new(side*u*.29,0,0)
  table.insert(anim,{part=piece(v,b,'TypeHalf','Block',Vector3.new(u*.46,u*.95,u*.95),at,col),base=at,mode='part',side=side,amp=u*.16})
  local blade=CFrame.new(side*u*.55,-u*.15,0)
  table.insert(anim,{part=piece(v,b,'TypeBlade','Wedge',Vector3.new(u*.06,u*.5,u*.7),blade,acc:Lerp(WHITE,.4),METAL),base=blade,mode='part',side=side,amp=u*.16})
 end
 piece(v,b,'TypeSeam','Block',Vector3.new(u*.06,u*.9,u*.9),CFrame.new(),core,NEON)
end
-- Gridcutter: a flat square plate with a raised lattice, four prongs and a glowing grid underneath.
BODIES.Gridcutter=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypePlate','Block',Vector3.new(u*1.5,u*.22,u*1.5),CFrame.new(0,u*.05,0),col)
 for k=-1,1 do
  piece(v,b,'TypeLatticeX','Block',Vector3.new(u*1.5,u*.1,u*.08),CFrame.new(0,u*.2,k*u*.5),acc)
  piece(v,b,'TypeLatticeZ','Block',Vector3.new(u*.08,u*.1,u*1.5),CFrame.new(k*u*.5,u*.2,0),acc)
 end
 for x=-1,1,2 do for z=-1,1,2 do piece(v,b,'TypeProng','Block',Vector3.new(u*.12,u*.45,u*.12),CFrame.new(x*u*.62,-u*.25,z*u*.62),DARK) end end
 piece(v,b,'TypeGrid','Block',Vector3.new(u*1.1,u*.04,u*1.1),CFrame.new(0,-u*.08,0),core,NEON)
end
-- Singularity: a dark orb inside a tilted glowing ring that turns.
BODIES.Singularity=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeVoid','Ball',Vector3.one*u*.9,CFrame.new(),rgb(26,18,38))
 local tilt=CFrame.Angles(.38,0,.12)
 for k=1,12 do
  local at=CFrame.Angles(0,k/12*math.pi*2,0)*CFrame.new(0,0,-u*.86)
  table.insert(anim,{part=piece(v,b,'TypeRing','Block',Vector3.new(u*.42,u*.07,u*.12),tilt*at,core,NEON),base=at,tilt=tilt,mode='spin',hz=.22})
 end
end
-- Starforge: a spiky star of three crossed blocks, slowly turning, a hot core underneath.
BODIES.Starforge=function(v,b,u,col,acc,core,anim)
 for _,turn in ipairs({CFrame.new(),CFrame.Angles(math.pi/4,0,0),CFrame.Angles(0,0,math.pi/4)}) do
  table.insert(anim,{part=piece(v,b,'TypeStar','Block',Vector3.one*u*.8,turn,col),base=turn,mode='spin',hz=.12})
 end
 piece(v,b,'TypeEmber','Ball',Vector3.one*u*.3,CFrame.new(0,-u*.58,0),core,NEON)
end
-- Frostbite: a cluster of ice crystals on a frosted base.
BODIES.Frostbite=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeFrost','Block',Vector3.new(u*.72,u*.24,u*.72),CFrame.new(0,-u*.3,0),col:Lerp(WHITE,.35),Enum.Material.Ice)
 for _,c in ipairs({{0,0,0,1.25},{.3,.32,-.12,.95},{-.3,-.26,.18,.85},{.04,.2,.36,.7}}) do
  local len=c[4]
  piece(v,b,'TypeCrystal','Block',Vector3.new(u*.26,u*len,u*.26),CFrame.new(c[1]*u,u*(len*.5-.3),0)*CFrame.Angles(c[2],0,c[3])*CFrame.Angles(0,math.pi/4,0),
   rgb(206,236,255),Enum.Material.Ice,.12)
 end
 piece(v,b,'TypeShine','Ball',Vector3.one*u*.2,CFrame.new(0,-u*.46,0),core,NEON)
end
-- Resonator: a tuning fork; its prongs hum while it works.
BODIES.Resonator=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeYoke','Block',Vector3.new(u*.95,u*.26,u*.36),CFrame.new(0,-u*.2,0),col)
 piece(v,b,'TypeStem','Cylinder',Vector3.new(u*.5,u*.18,u*.18),CFrame.new(0,-u*.52,0)*UP,DARK,METAL)
 for side=-1,1,2 do
  local at=CFrame.new(side*u*.36,u*.32,0)
  table.insert(anim,{part=piece(v,b,'TypeFork','Block',Vector3.new(u*.2,u*.85,u*.32),at,col:Lerp(WHITE,.2),METAL),base=at,mode='hum',side=side,amp=u*.035})
  local tip=CFrame.new(side*u*.36,u*.82,0)
  table.insert(anim,{part=piece(v,b,'TypeForkTip','Ball',Vector3.one*u*.24,tip,core,NEON),base=tip,mode='hum',side=side,amp=u*.05})
 end
end
-- Ramiel: a glass octahedron standing on a point, turning slowly, a red core inside.
BODIES.Ramiel=function(v,b,u,col,acc,core,anim)
 local turn=CFrame.Angles(math.rad(45),0,math.rad(35.26))
 table.insert(anim,{part=piece(v,b,'TypeDiamond','Block',Vector3.one*u*.92,turn,rgb(126,186,255),GLASS,.25),base=turn,mode='spin',hz=.08})
 piece(v,b,'TypeHeart','Ball',Vector3.one*u*.36,CFrame.new(),core,NEON)
end
-- Nomad: a rocket, nose down, fins and a glowing engine on top.
BODIES.Nomad=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeFuselage','Cylinder',Vector3.new(u*1.2,u*.52,u*.52),UP,col)
 piece(v,b,'TypeNose','Ball',Vector3.one*u*.52,CFrame.new(0,-u*.6,0),acc)
 piece(v,b,'TypeStripe','Cylinder',Vector3.new(u*.12,u*.56,u*.56),CFrame.new(0,u*.22,0)*UP,WHITE)
 for k=0,3 do
  local yaw=k*math.pi/2
  piece(v,b,'TypeRocketFin','Wedge',Vector3.new(u*.06,u*.46,u*.36),CFrame.Angles(0,yaw,0)*CFrame.new(0,u*.48,u*.38),acc)
 end
 piece(v,b,'TypeEngine','Cylinder',Vector3.new(u*.08,u*.36,u*.36),CFrame.new(0,u*.64,0)*UP,core,NEON)
end
-- Lancer: a lance standing point-down, a guard disc and three fins.
BODIES.Lancer=function(v,b,u,col,acc,core,anim)
 piece(v,b,'TypeShaft','Cylinder',Vector3.new(u*1.7,u*.26,u*.26),CFrame.new(0,-u*.1,0)*UP,col,METAL)
 piece(v,b,'TypeGuard','Cylinder',Vector3.new(u*.1,u*.85,u*.85),CFrame.new(0,u*.35,0)*UP,acc)
 for k=0,2 do
  piece(v,b,'TypeVane','Wedge',Vector3.new(u*.05,u*.36,u*.3),CFrame.Angles(0,k*math.pi*2/3,0)*CFrame.new(0,u*.6,u*.18),col:Lerp(WHITE,.3))
 end
 piece(v,b,'TypePoint','Block',Vector3.one*u*.24,CFrame.new(0,-u*.98,0)*CFrame.Angles(math.pi/4,0,math.pi/4),core,NEON)
end
Fun.BODIES=BODIES
Fun.LOOKS=BODIES
-- The body color: the type's attack color, a little muted, so the body
-- reads as that type from across the pit while its glowing part, beam and
-- effects stay brighter. A few types have their own (dark Singularity,
-- icy Frostbite, cream Lancer).
-- The Striker keeps the original Mining Away miner's blue body under its
-- original warm beam; the Nomad is a white rocket with orange fins.
local BODY_COLOR={Striker=rgb(70,118,186),Singularity=rgb(52,36,70),Frostbite=rgb(196,226,246),Lancer=rgb(238,228,204),Halver=rgb(78,90,200),Nomad=rgb(232,234,240)}
-- primary (optional) is the role's attack color; role (optional) its name.
-- Without a role every drone is the same neutral cube.
function Fun.paintCube(view,body,id,primary,role)
 local accent=Fun.accentFor(primary,role)
 local color=primary or NEUTRAL
 primary=primary or color
 -- Render smaller than the 3.4-stud gameplay hull so the fleet frames the
 -- action instead of covering it.
 body.Size=body.Size*Fun.CUBE_VIEW_SCALE*(Fun.ROLE_SCALE[role or ''] or 1)
 local u=body.Size.X
 local emitter=view:FindFirstChild('Emmiter')
 if emitter and emitter:IsA('BasePart') then emitter.CFrame=body.CFrame*CFrame.new(0,-u*(Fun.ROLE_BELLY[role or ''] or .5),0) end
 local bodyColor=BODY_COLOR[role or ''] or muted(color,.2)
 body.Color=bodyColor;body.Material=Enum.Material.SmoothPlastic;body.Reflectance=0;body.CastShadow=true
 local anim={}
 local build=BODIES[role or '']
 if build then
  -- The hull stays as the pivot; the type's own body replaces the cube.
  body.Transparency=1;body.CastShadow=false
  pcall(build,view,body,u,bodyColor,accent,primary:Lerp(WHITE,.2),anim)
 else
  local lid=bare(view,'FunCap',Vector3.new(u*.86,.08,u*.86),bodyColor:Lerp(WHITE,.45))
  attach(lid,body,CFrame.new(0,u*.5+.035,0))
 end
 -- A small light where the attack leaves the body, on only while it works.
 local anchor=emitter and emitter:IsA('BasePart') and emitter or body
 local light=Instance.new('PointLight');light.Name='FunLight';light.Color=primary;light.Range=7;light.Brightness=0
 light.Shadows=false;light.Parent=anchor
 return {color=color,body=body,primary=primary,accent=accent,role=role,light=light,anim=anim,u=u,part=0}
end
-- Called every render frame for a drone, after its model is posed. speed in studs/s.
function Fun.stepCube(record,speed,working,hidden,now)
 if not record then return end
 record.light.Brightness=(working and not hidden) and .45 or 0
 local anim=record.anim
 if not anim or #anim==0 or hidden then return end
 local calm=reduced()
 local body=record.body
 local dt=math.clamp(now-(record.at or now),0,.1);record.at=now
 -- Halves part while working and close again after (eased).
 record.part+=((working and 1 or 0)-record.part)*(1-math.exp(-dt*6))
 local frame=body.CFrame
 for _,a in ipairs(anim) do
  local m=a.mode
  local cf=a.base
  if m=='spin' then
   local turn=CFrame.Angles(0,(calm and 0 or now*math.pi*2*(a.hz or .1)*(working and 2.5 or 1))%(math.pi*2),0)
   cf=(a.tilt or CFrame.new())*turn*a.base
  elseif m=='bob' then
   cf=CFrame.new(0,calm and 0 or math.sin(now*math.pi*2*(a.hz or .3))*a.amp,0)*a.base
  elseif m=='part' then
   cf=CFrame.new(a.side*a.amp*record.part,0,0)*a.base
  elseif m=='hum' and working and not calm then
   cf=CFrame.new(a.side*a.amp*math.sin(now*math.pi*2*24),0,0)*a.base
  end
  a.part.CFrame=frame*cf
 end
end
-- A short, bright confetti pop. The anchor removes itself afterward.
local active=0
function Fun.confetti(parent,point,color,strength)
 if reduced() or active>=10 then return end
 local camera=workspace.CurrentCamera
 if camera and (camera.CFrame.Position-point).Magnitude>140 then return end
 strength=math.clamp(strength or 1,.5,3)
 active+=1
 local anchor=bare(parent,'FunConfetti',Vector3.one*.1,WHITE);anchor.Transparency=1;anchor.Position=point
 local light=color:Lerp(WHITE,.55)
 local bits=Instance.new('ParticleEmitter');bits.Texture=SQUARE;bits.Rate=0
 bits.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,light),ColorSequenceKeypoint.new(.5,color),ColorSequenceKeypoint.new(1,color)})
 bits.LightEmission=.35;bits.LightInfluence=.4
 bits.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.38),NumberSequenceKeypoint.new(.8,.3),NumberSequenceKeypoint.new(1,0)})
 bits.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.75,0),NumberSequenceKeypoint.new(1,1)})
 bits.Lifetime=NumberRange.new(.7,1.25);bits.Speed=NumberRange.new(12,22);bits.SpreadAngle=Vector2.new(55,55)
 bits.EmissionDirection=Enum.NormalId.Top;bits.Acceleration=Vector3.new(0,-38,0);bits.Drag=1.6
 bits.Rotation=NumberRange.new(0,360);bits.RotSpeed=NumberRange.new(-420,420);bits.Parent=anchor
 local twinkle=Instance.new('ParticleEmitter');twinkle.Texture=SPARKLE;twinkle.Rate=0
 twinkle.Color=ColorSequence.new(WHITE,light);twinkle.LightEmission=1;twinkle.LightInfluence=0
 twinkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.9),NumberSequenceKeypoint.new(1,0)})
 twinkle.Transparency=NumberSequence.new(0,1);twinkle.Lifetime=NumberRange.new(.35,.6)
 twinkle.Speed=NumberRange.new(5,11);twinkle.SpreadAngle=Vector2.new(180,180);twinkle.Drag=4;twinkle.Parent=anchor
 local flash=Instance.new('PointLight');flash.Color=color;flash.Range=9;flash.Brightness=1.2;flash.Shadows=false;flash.Parent=anchor
 bits:Emit(math.floor(14+8*strength))
 twinkle:Emit(math.floor(6+3*strength))
 task.spawn(function()
  for i=1,8 do task.wait(.03);flash.Brightness=1.2*(1-i/8) end
  flash.Enabled=false
  task.wait(1.4)
  anchor:Destroy();active-=1
 end)
end
-- Particles (owner, Nov 22): every round particle is one plain, crisp
-- circle; the engine's default sparkle and the soft glow/flare blobs are
-- swapped for it as they appear. And every drone type has its own particle
-- look (shape, spin, stretch), applied to the particles its effects make.
Fun.CIRCLE='rbxasset://textures/ui/VR/circleWhite.png'
Fun.SQUARE=SQUARE
Fun.STAR='rbxassetid://77624818077620'
Fun.ROUND={['']=true,[SPARKLE]=true,['rbxasset://textures/sparkle.png']=true,['rbxasset://textures/glow.png']=true,
 ['rbxasset://textures/particles/flare_main.dds']=true,['rbxasset://textures/ui/AvatarExperience/glowLight.png']=true}
-- shape: circle | square (tumbling) | diamond (a square turned 45 degrees,
-- still) | bar (a short slab along its flight) | needle (a long thin one) |
-- star. spin in degrees/s; squash stretches along the flight.
-- Owner, Nov 22: "not unique in size, texture, everything ... too fast and
-- linear. when in doubt, either make them floaty and lingery, or have lots
-- of drag and initial speed". Each type: a shape, a size, and one of two
-- motions:
--  float: slow, long-lived, drifting (rise > 0 floats up, < 0 settles down)
--  burst: a hard initial speed killed by heavy drag, then a linger
Fun.ROLE_PARTICLE={
 Striker={shape='circle',scale=1,motion='burst',drag=7},
 Charger={shape='square',spin=260,scale=1.7,motion='burst',drag=9,kick=1.8,gravity=-10},
 Ballcaster={shape='diamond',scale=1.3,motion='float',rise=1.2},
 Needler={shape='needle',squash=2.6,scale=.55,motion='burst',drag=10,kick=2.2},
 Bubbler={shape='circle',grow=true,scale=1.9,motion='float',rise=2.4},
 Halver={shape='bar',squash=1.4,scale=1.1,motion='burst',drag=6,kick=1.4},
 Gridcutter={shape='star',spin=60,scale=.7,motion='float',rise=1},
 Singularity={shape='diamond',spin=320,scale=.9,motion='float',rise=-.4},
 Starforge={shape='star',spin=120,scale=1.25,motion='float',rise=2},
 Frostbite={shape='diamond',squash=1.2,scale=.75,motion='float',rise=-1.2},
 Resonator={shape='needle',squash=2,scale=.8,motion='burst',drag=7,kick=1.6},
 Ramiel={shape='diamond',spin=90,scale=1.6,motion='float',rise=.3},
 Nomad={shape='square',spin=420,scale=1.4,motion='burst',drag=8,kick=2},
 Lancer={shape='needle',squash=3.4,scale=1,motion='burst',drag=7,kick=1.6},
}
-- Every particle varies more (owner, Nov 22: "add lots more randomness to
-- particles"): a wider size envelope, longer and shorter lives, faster and
-- slower ones, any starting angle and a spin either way. Once per emitter.
local function scaled(seq,k,spread)
 local ok,keys=pcall(function() return seq.Keypoints end)
 if not ok or type(keys)~='table' then return nil end
 local out={}
 for _,kp in ipairs(keys) do
  local v=kp.Value*k
  table.insert(out,NumberSequenceKeypoint.new(kp.Time,v,math.max(kp.Envelope*k,v*spread)))
 end
 return NumberSequence.new(out)
end
local function widen(range,lo,hi)
 local ok,r=pcall(function() return NumberRange.new(range.Min*lo,range.Max*hi) end)
 return ok and r or nil
end
function Fun.randomize(emitter)
 if emitter:GetAttribute('Randomized') then return end
 emitter:SetAttribute('Randomized',true)
 pcall(function()
  local size=scaled(emitter.Size,1,.45)
  if size then emitter.Size=size end
  emitter.Lifetime=widen(emitter.Lifetime,.7,1.6) or emitter.Lifetime
  -- Slower, never faster, and nothing flies on in a straight line: a fast
  -- particle gets drag so it bursts out, stops and lingers.
  emitter.Speed=widen(emitter.Speed,.5,1) or emitter.Speed
  if emitter.Speed.Max>10 and emitter.Drag<4 then emitter.Drag=4 end
  local spread=emitter.SpreadAngle
  emitter.SpreadAngle=Vector2.new(math.min(180,spread.X+18),math.min(180,spread.Y+18))
  if emitter.Orientation~=Enum.ParticleOrientation.VelocityParallel then
   emitter.Rotation=NumberRange.new(0,360)
   local spin=math.max(math.abs(emitter.RotSpeed.Min),math.abs(emitter.RotSpeed.Max),40)
   emitter.RotSpeed=NumberRange.new(-spin*1.4,spin*1.4)
  end
 end)
end
-- How much bigger a drone type's own particles are than the effect's base.
-- Owner, Nov 22 (latest): effects should show things, not be overused; at
-- 2.4x the break particles became big blobs that covered the dig.
Fun.ROLE_PARTICLE_SCALE=1.45
function Fun.styleParticle(emitter,role)
 local look=Fun.ROLE_PARTICLE[role or '']
 if not look or not emitter:IsA('ParticleEmitter') then return end
 emitter:SetAttribute('RoleParticle',role)
 -- Much larger than the base effect (owner: "make the unique particles
 -- much larger"), with a wide size spread so no two read the same.
 local size=scaled(emitter.Size,Fun.ROLE_PARTICLE_SCALE*(look.scale or 1),.5)
 if size then emitter.Size=size end
 local shape=look.shape
 emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.None
 if shape=='circle' then
  emitter.Texture=Fun.CIRCLE
  if look.grow then
   local ok,s=pcall(function() return emitter.Size.Keypoints[1].Value end);s=ok and s or .5
   emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,s*.4),NumberSequenceKeypoint.new(.7,s*1.2),NumberSequenceKeypoint.new(1,0)})
  elseif look.pulse then
   local ok,s=pcall(function() return emitter.Size.Keypoints[1].Value end);s=ok and s or .5
   emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,s),NumberSequenceKeypoint.new(.25,s*.45),NumberSequenceKeypoint.new(.5,s),NumberSequenceKeypoint.new(.75,s*.45),NumberSequenceKeypoint.new(1,0)})
  end
 elseif shape=='star' then
  emitter.Texture=Fun.STAR
  emitter.Rotation=NumberRange.new(0,360);emitter.RotSpeed=NumberRange.new(-(look.spin or 0),look.spin or 0)
 else
  emitter.Texture=Fun.SQUARE
  if shape=='diamond' then
   emitter.Rotation=NumberRange.new(45,45)
   emitter.RotSpeed=NumberRange.new(-(look.spin or 0),look.spin or 0)
  elseif shape=='square' then
   emitter.Rotation=NumberRange.new(0,(look.spin or 0)>0 and 360 or 0)
   emitter.RotSpeed=NumberRange.new(-(look.spin or 0),look.spin or 0)
  else -- bar, needle: slabs pointing where they fly
   emitter.Rotation=NumberRange.new(0,0);emitter.RotSpeed=NumberRange.new(0,0)
   emitter.Orientation=Enum.ParticleOrientation.VelocityParallel
  end
 end
 if look.squash then emitter.Squash=NumberSequence.new(-look.squash) end
 pcall(function()
  local speed,life=emitter.Speed,emitter.Lifetime
  if look.motion=='float' then
   emitter.Speed=NumberRange.new(speed.Min*.2,math.max(1.5,speed.Max*.35))
   emitter.Drag=1.4
   emitter.Lifetime=NumberRange.new(math.max(.9,life.Min*2),math.max(2.2,life.Max*2.6))
   emitter.Acceleration=Vector3.new(0,look.rise or 0,0)
  else
   local k=look.kick or 1.3
   emitter.Speed=NumberRange.new(math.max(8,speed.Max*k*.6),math.max(14,speed.Max*k*1.1))
   emitter.Drag=look.drag or 6
   emitter.Lifetime=NumberRange.new(math.max(.5,life.Min*1.4),math.max(1.1,life.Max*2))
   emitter.Acceleration=Vector3.new(0,look.gravity or -3,0)
  end
 end)
end
-- Particles made inside fn take the role's look (effects build their
-- emitters synchronously; DescendantAdded below sees them as they appear).
function Fun.withRole(role,fn,...)
 local was=Fun.activeRole
 Fun.activeRole=role
 -- (xpcall keeps where inside fn it failed in the error it passes on.)
 local result=table.pack(xpcall(fn,function(err) return debug.traceback(tostring(err),2) end,...))
 Fun.activeRole=was
 if not result[1] then error(result[2],0) end
 return table.unpack(result,2,result.n)
end
local function normalize(emitter)
 if Fun.activeRole and not emitter:GetAttribute('RoleParticle') then
  pcall(Fun.styleParticle,emitter,Fun.activeRole)
 elseif Fun.ROUND[emitter.Texture] then
  emitter.Texture=Fun.CIRCLE;emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.None
 end
 Fun.randomize(emitter)
end
function Fun.particles()
 if Fun.particlesOn then return end
 Fun.particlesOn=true
 local function watch(item)
  if item:IsA('ParticleEmitter') then
   normalize(item)
   item:GetPropertyChangedSignal('Texture'):Connect(function()
    if Fun.ROUND[item.Texture] and not item:GetAttribute('RoleParticle') then item.Texture=Fun.CIRCLE end
   end)
  end
 end
 for _,item in ipairs(workspace:GetDescendants()) do watch(item) end
 workspace.DescendantAdded:Connect(watch)
end
-- Slow colored motes floating above each square field. Created once.
function Fun.fieldMotes(parent,world)
 if Fun.motesReady then return end
 local map=world and world:FindFirstChild('Map')
 local run=map and map:FindFirstChild('CrystalRun')
 if not run or run:GetAttribute('WholeFields')~=true then return end
 Fun.motesReady=true
 for _,model in ipairs(run:GetChildren()) do
  local field=model:FindFirstChild('Field')
  local zone=field and field:IsA('BasePart') and field:GetAttribute('CrystalZone')
  local color=zone and Fun.ZoneColors[zone]
  if color then
   local size=field.Size
   local area=bare(parent,'FunFieldMotes',Vector3.new(size.X*.9,.2,size.Z*.9),WHITE);area.Transparency=1
   area.CFrame=field.CFrame*CFrame.new(0,size.Y*.5+.6,0)
   local motes=Instance.new('ParticleEmitter');motes.Texture=SPARKLE;motes.Shape=Enum.ParticleEmitterShape.Box
   motes.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward;motes.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
   motes.EmissionDirection=Enum.NormalId.Top;motes.Color=ColorSequence.new(color:Lerp(WHITE,.4),color)
   motes.LightEmission=.9;motes.LightInfluence=0;motes.Rate=reduced() and 0 or 5
   motes.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.3,.45),NumberSequenceKeypoint.new(1,0)})
   motes.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.2),NumberSequenceKeypoint.new(1,1)})
   motes.Lifetime=NumberRange.new(3,5);motes.Speed=NumberRange.new(.6,1.6);motes.SpreadAngle=Vector2.new(25,25)
   motes.Acceleration=Vector3.new(0,.4,0);motes.Rotation=NumberRange.new(0,360);motes.RotSpeed=NumberRange.new(-40,40)
   motes.Parent=area
  end
 end
end
-- The play grade (client-local, on top of the authored washed daylight):
-- the world and the drones sit a step below the authored saturation so the
-- glowing things (beams, gems, the drones' bellies) are the most colorful on
-- screen. Those are Neon or light-emitting, so they also carry the bloom.
-- Owner, Nov 22 (late): "revert the FIRST instance of the pastel look. with
-- the blue sky, bright sun, washed colors". That is the authored washed
-- daylight (6ff08f1: 13:30 sun, pale blue haze) with only this light grade
-- (53ebe40), as it was 11:52-19:27 before any client darkening. The later
-- darkening (Fun.DARKEN: dimmer sun/ambient/haze, clock 14.2, exposure -.12)
-- is removed; do not bring it back without a request.
function Fun.colorPop()
 local lighting=game:GetService('Lighting')
 if lighting:FindFirstChild('FunColorPop') then return end
 local grade=Instance.new('ColorCorrectionEffect');grade.Name='FunColorPop'
 grade.Saturation=-.16;grade.Contrast=.03;grade.Brightness=0;grade.Parent=lighting
end
-- Owner, Nov 22: "keep the current lighting saved. make a button right next
-- to the field to cycle through different lighting settings. have there
-- also be the old darker sunset lighting, and a more realistic shadow based
-- darker day one". Client-local presets, each relative to the authored
-- Lighting (snapshotted once). 1 is the current first-pastel look above,
-- unchanged, and the default again (Nov 23 night). 2 is the sunset (default on Nov 23, brightened from
-- ff69838's clock 17.7, sun x.78 over ambient x.36). 3 is a darker realistic
-- day: a mid-afternoon sun at full strength over low fill light, crisp
-- shadows, less haze, a near-neutral grade.
Fun.LIGHTS={
 -- Cozy (Nov 26): the same pastel day, a touch warmer and less drained.
 -- Owner, Nov 26: "lighting and atmosphere ... rather horrible. find
 -- references online of beautiful times of day". Each daytime preset is now
 -- built on the photographer's warm-key / cool-fill split (golden hour,
 -- blue hour; Ghibli's colour-by-time-of-day): the sun carries the warm
 -- colour, the sky's fill carries the cool one, so shadows read blue and
 -- lit faces warm instead of everything one flat grey wash.
 -- Pastel day: a clear summer late morning. Bright warm-white sun, sky-blue
 -- shadows a little deeper than the authored wash, pale blue far haze.
 {name='Pastel day',lamp=rgb(150,205,255),sun=1.02,ambient=.85,outdoor=.9,ambientTint=rgb(214,226,255),outdoorTint=rgb(214,226,255),
  shadow=.32,sunTint=rgb(255,240,214),saturation=-.02,contrast=.1,tint=rgb(255,251,244),bottomTint=rgb(24,34,52),
  haze=.9,airColor=rgb(206,228,250),airDecay=rgb(112,164,228)},
 -- Owner, Nov 23: "i like the dark lighting the most, but it is too dark.
 -- keep it dim and moody with emphasis on lights, but not that dark".
 -- Brighter than ff69838 (sun x.78 -> x.92, ambient x.36 -> x.52, a
 -- slightly higher sun) but the fill stays well under the pastel day, so
 -- beams, gems and lamps still carry the scene. (Default until Nov 23 night.)
 -- Owner, Nov 23 (night): "make the world overall a little darker, sunset
 -- skybox". A little darker (sun x.92 -> x.8, ambient x.52 -> x.44,
 -- outdoor x.5 -> x.42, diffuse x.68 -> x.6). The sunset sky is made with
 -- the atmosphere, not a skybox image (the place has none and no asset id
 -- was given): a warm orange horizon (airColor) fading to dusk violet away
 -- from the sun (airDecay), a glare around the low sun, warm sunlight
 -- (sunTint), and a slightly lower sun (17.35 -> 17.6). The other presets
 -- put the authored atmosphere back.
 -- Nov 26 rework: golden hour. A deep amber sun low over a peach horizon,
 -- lavender fill in the shadows, a magenta bounce under things, and the
 -- colour up rather than drained (the old -.1 saturation went muddy).
 -- Checked in Edit: thin air let the sunset skybox's teal lower band show
 -- as a hard stripe at the horizon; denser, lower peach air covers it.
 {name='Sunset',lamp=rgb(255,150,90),sun=.85,ambient=.6,outdoor=.6,ambientTint=rgb(232,196,230),outdoorTint=rgb(236,192,232),haze=.9,density=1.25,diffuse=.6,clock=17.6,shadow=.2,
  exposure=.05,saturation=.08,contrast=.1,airColor=rgb(255,170,124),airDecay=rgb(122,88,168),glare=.4,minHaze=2.2,sunTint=rgb(255,176,112),tint=rgb(255,228,208),bottomTint=rgb(96,40,96),offset=.18},
 -- Nov 26 rework: warm afternoon. The sun turned amber and lower, long
 -- crisp shadows filled with clear blue (it was a cold, dim, grey day),
 -- a honey haze toward the sun and cooler blue away from it.
 {name='Shadow day',lamp=rgb(255,210,150),sun=1.06,ambient=.62,outdoor=.64,ambientTint=rgb(192,206,255),outdoorTint=rgb(188,206,255),haze=1.2,density=.9,diffuse=.6,specular=1.4,clock=15.9,shadow=.16,
  exposure=-.03,saturation=.06,contrast=.12,sunTint=rgb(255,216,164),tint=rgb(255,244,228),bottomTint=rgb(30,40,70),
  airColor=rgb(240,218,192),airDecay=rgb(120,156,214),glare=.3},
}
-- Owner, Nov 24: "use the current lighting presets as part of a new day
-- night cycle". Two presets join the three above so the day can turn: a
-- moonlit Night (cool, dim fill, the lamps and beams carry it) and a Dawn
-- (a pale rose low sun). WeatherView blends them through the day.
-- Night is moonlit, not black (seen in Play: the first try was too dark to
-- read the ground): strong cool fill and a lifted exposure. Owner, Nov 25:
-- "too hard to see default night time ... i want the darkest night to ever
-- get to be the sunset preset ... turn up the ambient". Compared in Edit
-- against Sunset with the night skybox: the heavy blue grade tint
-- (182,198,255) was most of the darkness. The tint is now light, the fill
-- above the day's and the exposure higher, so the ground reads about as
-- well as at sunset while the sky, the moon and the cool cast still say
-- night. The drones' searchlights (WeatherView) carry the rest.
-- (Owner, Nov 25 later: dusk went darkest, then night "suddenly becomes
-- bright". Night keeps this fill; the fix is in the timing: Sunset hands
-- over to Night across the sunset itself (Weather.DAY_ORDER), so the fill
-- comes up as the sun goes down, and Dawn starts at Night's fill.)
-- Owner, Nov 26 (cozy): "really dial lighting in. no more crazy wash at
-- night, or any ugly lighting". The washed night was a near-day fill pushed
-- +0.56 EV with the colour drained: flat blue-grey. Night is now a deep,
-- readable blue at about the sunset's brightness: two-thirds fill in a cool
-- tint, a small lift, more contrast and colour, thinner darker air. The
-- base's lamps (CozyLamp) and the moon carry it. Dawn starts there and warms
-- into the day without the old over-exposed haze.
table.insert(Fun.LIGHTS,{name='Night',lamp=rgb(150,170,255),sun=.72,ambient=.62,outdoor=.66,haze=.6,density=.7,diffuse=.45,clock=.5,shadow=.32,exposure=.2,saturation=-.02,contrast=.12,
 airColor=rgb(64,78,124),airDecay=rgb(24,30,64),glare=0,sunTint=rgb(176,194,255),ambientTint=rgb(196,210,255),outdoorTint=rgb(178,198,255),tint=rgb(214,224,255),bottomTint=rgb(18,26,62),offset=.4})
-- Nov 26 rework: pastel dawn. A rose-gold sun in soft morning mist, a
-- peach horizon fading to lavender, lilac shadows, no over-exposed haze.
table.insert(Fun.LIGHTS,{name='Dawn',lamp=rgb(255,186,176),sun=.78,ambient=.76,outdoor=.78,ambientTint=rgb(230,210,248),outdoorTint=rgb(226,212,252),exposure=.1,haze=1,density=1.4,diffuse=.6,clock=6.4,shadow=.26,
 saturation=.03,contrast=.06,airColor=rgb(255,206,196),airDecay=rgb(170,150,214),glare=.35,minHaze=1.8,sunTint=rgb(255,204,184),tint=rgb(255,238,234),bottomTint=rgb(62,46,92),offset=.2})
-- Owner, Nov 26 (seventeenth follow-up): "keep the current lighting as
-- presets and make everything more readable. i currently feel like getting
-- flashbanged when i play". Seen in Play: the pastel day ran the sun at 2.65
-- over a pale haze with glare, so the cream ground burned out to white and
-- went past the mining bloom's threshold (1.3, meant for glowing things
-- only), and the whole screen haloed. The five presets above stay exactly
-- as they were on the lamp. Clear day is the new default: about two-thirds
-- of the sun, a neutral (not yellow) key so pale ground stays a colour, a
-- slightly lower fill so faces and pits have form, crisper shadows, thin
-- clear air without glare, and the authored +.18 saturation pulled back.
-- Owner, later the same night: "get a cartoon simple sky, and just tune the
-- lighting, perhaps more atmosphere ... more saturated". Under the cartoon
-- sky (WeatherView.V.DAY_SKY) the colour comes up well past neutral, the
-- fill goes cooler and the sun a little warmer so lit and shaded sides
-- differ in hue, and the air is thicker and coloured: a clear sky-blue
-- that gathers with distance and gives the field depth, still without
-- glare and still well under the old sun, so nothing burns out.
table.insert(Fun.LIGHTS,{name='Clear day',lamp=rgb(120,196,255),sun=.68,ambient=.8,outdoor=.74,ambientTint=rgb(204,220,255),outdoorTint=rgb(198,216,255),
 diffuse=.75,specular=.6,shadow=.22,exposure=-.1,sunTint=rgb(255,242,222),saturation=.14,contrast=.1,tint=rgb(255,253,248),bottomTint=rgb(26,40,72),
 haze=.85,density=1.25,offset=.12,glare=0,airColor=rgb(150,200,250),airDecay=rgb(86,146,226)})
Fun.CLEAR_DAY=#Fun.LIGHTS
-- Owner, Nov 23 (night): "keep the current lighting as a preset, but bring
-- back the pastel lighting for the default". Since Nov 26 (above) the
-- default is Clear day; Pastel day is still on the lamp. Since Nov 24 the
-- lamp's first setting is the day cycle, then each preset held fixed.
Fun.DEFAULT_LIGHT=Fun.CLEAR_DAY
local lightState={index=Fun.DEFAULT_LIGHT,lock=Fun.DEFAULT_LIGHT,pitFill=1,pitExposure=0}
Fun.lightState=lightState
-- The authored Lighting, snapshotted once; every preset is relative to it.
function Fun.snapshotLight()
 local lighting=game:GetService('Lighting')
 local s=lightState
 if s.base then return s.base end
 local b={brightness=lighting.Brightness,ambient=lighting.Ambient,outdoor=lighting.OutdoorAmbient,diffuse=lighting.EnvironmentDiffuseScale,
  specular=lighting.EnvironmentSpecularScale,shadow=lighting.ShadowSoftness,exposure=lighting.ExposureCompensation,clock=lighting.ClockTime,
  sunTint=lighting.ColorShift_Top,air={}}
 for _,air in ipairs(lighting:GetChildren()) do
  if air:IsA('Atmosphere') then
   b.air[air]={haze=air.Haze,density=air.Density,color=air.Color,decay=air.Decay,glare=air.Glare,offset=air.Offset}
   b.mainAir=b.mainAir or b.air[air]
  end
 end
 s.base=b
 -- Something resetting the sun or the clock (a replicated change) becomes
 -- the new base and the chosen look is laid over it again.
 local function watch(property,key)
  lighting:GetPropertyChangedSignal(property):Connect(function()
   if s.writing or not s.written then return end
   local value=lighting[property]
   if math.abs(value-s.written[key])>1e-3 then
    b[key]=value
    if s.last then Fun.writeLight(s.last) end
   end
  end)
 end
 watch('Brightness','brightness');watch('ClockTime','clock')
 return b
end
local function tinted(c,k,t)
 c=Color3.new(c.R*k,c.G*k,c.B*k)
 if t then c=Color3.new(c.R*t.R,c.G*t.G,c.B*t.B) end
 return c
end
-- A preset's values (everything Fun.writeLight sets). clock overrides the
-- preset's own time of day.
function Fun.lightValues(p,clock)
 local b=Fun.snapshotLight()
 local air=b.mainAir or {haze=0,density=.3,color=Color3.new(1,1,1),decay=Color3.new(1,1,1),glare=0,offset=.25}
 return {
  brightness=b.brightness*(p.sun or 1),clock=clock or p.clock or b.clock,
  ambient=tinted(b.ambient,p.ambient or 1,p.ambientTint),outdoor=tinted(b.outdoor,p.outdoor or 1,p.outdoorTint),
  diffuse=b.diffuse*(p.diffuse or 1),specular=math.min(1,b.specular*(p.specular or 1)),shadow=p.shadow or b.shadow,
  exposure=b.exposure+(p.exposure or 0),sunTint=p.sunTint or b.sunTint,
  -- A sunset needs enough haze for the horizon colour and glare to show.
  haze=math.max(air.haze*(p.haze or 1),p.minHaze or 0),density=air.density*(p.density or 1),
  airColor=p.airColor or air.color,airDecay=p.airDecay or air.decay,glare=p.glare or air.glare,
  saturation=p.saturation or 0,contrast=p.contrast or 0,lamp=p.lamp,
  offset=p.offset or air.offset,tint=p.tint or Color3.new(1,1,1),bottomTint=p.bottomTint or Color3.new(0,0,0),
 }
end
-- Blend two value tables (numbers and colors); t=0 is all a.
function Fun.blendLight(a,b,t)
 if t<=0 then return table.clone(a) end
 if t>=1 then return table.clone(b) end
 local out={}
 for key,x in pairs(a) do
  local y=b[key]
  if type(x)=='number' and type(y)=='number' then out[key]=x+(y-x)*t
  elseif typeof(x)=='Color3' and typeof(y)=='Color3' then out[key]=x:Lerp(y,t)
  else out[key]=x end
 end
 return out
end
-- The pit's shade (DigCubeView): fill multiplies ambient light, exposure
-- is added, on top of whatever the day and weather set.
function Fun.setPitShade(fill,exposure)
 lightState.pitFill=fill or 1;lightState.pitExposure=exposure or 0
 if lightState.last then Fun.writeLight(lightState.last) end
end
function Fun.writeLight(v)
 local lighting=game:GetService('Lighting')
 local s=lightState
 local b=Fun.snapshotLight()
 s.last=v
 -- The sky station (SkyStation.space): up at the deck the air is thin and
 -- clear and the shade cooler; halfway down a bright haze (where the skybox
 -- swaps); on the ground the day as it was.
 -- Owner, Dec 3: "test having the hub having the exact same lighting and
 -- effects as the ground so the ONLY change is the skybox": off (SPACE_LIGHT).
 local sp=Fun.SPACE_LIGHT and s.spaceShare or 0
 if sp>.001 then
  local w={}
  for k,x in pairs(v) do w[k]=x end
  local mid=4*sp*(1-sp)
  w.density=sp<.5 and v.density+(.62-v.density)*sp*2 or .62+(.02-.62)*(sp-.5)*2
  w.haze=v.haze+(2.2-v.haze)*mid
  w.haze=w.haze*(1-math.max(0,sp-.5)*2)
  w.airColor=v.airColor:Lerp(Color3.fromRGB(206,220,246),mid)
  w.glare=v.glare*(1-sp)
  w.outdoor=v.outdoor:Lerp(Color3.fromRGB(96,106,140),.35*sp)
  w.exposure=v.exposure+.08*sp
  v=w
 end
 -- The same air up at the station (owner, Dec 4 later: "make sure the
 -- environmental effects in space are the same as on the ground. ei fog. you
 -- can see too much from the space station"). Roblox's Atmosphere thins with
 -- the camera's height, so from the deck the whole map lay clear. With the
 -- camera HIGH_AIR.at studs over the ground the density is raised to
 -- HIGH_AIR.density (and the haze by HIGH_AIR.haze), so the ground fades out
 -- about as near as it does when you stand on it. lightState.altitude: the
 -- camera's height over the ground (SkyStation.space).
 -- The skybox swap's cover (SkyStation.space, Dec 6): through the middle of
 -- the fall the sky hazes over, so the space sky and the day sky are nearly
 -- one colour where they change places. Nothing at the deck or the ground.
 local band=4*(s.spaceShare or 0)*(1-(s.spaceShare or 0))
 if band>.001 and not (sp>.001) then
  local w={}
  for key,x in pairs(v) do w[key]=x end
  w.haze=v.haze+(math.max(v.haze,Fun.SWAP_HAZE)-v.haze)*band
  v=w
 end
 local alt=math.clamp((s.altitude or 0)/Fun.HIGH_AIR.at,0,1)
 if alt>.001 then
  local k=alt*alt*(3-2*alt)
  local w={}
  for key,x in pairs(v) do w[key]=x end
  w.density=v.density+(math.max(v.density,Fun.HIGH_AIR.density)-v.density)*k
  w.haze=v.haze+Fun.HIGH_AIR.haze*k
  w.offset=v.offset+(math.max(v.offset,Fun.HIGH_AIR.offset)-v.offset)*k
  v=w
 end
 local fill=s.pitFill or 1
 local written={brightness=v.brightness,clock=v.clock%24}
 s.writing=true
 pcall(function()
  lighting.Brightness=written.brightness
  lighting.ClockTime=written.clock
  lighting.Ambient=v.ambient:Lerp(Color3.new(0,0,0),1-fill)
  lighting.OutdoorAmbient=v.outdoor:Lerp(Color3.new(0,0,0),1-fill)
  lighting.EnvironmentDiffuseScale=v.diffuse
  lighting.EnvironmentSpecularScale=v.specular
  lighting.ShadowSoftness=v.shadow
  lighting.ExposureCompensation=v.exposure+(s.pitExposure or 0)
  lighting.ColorShift_Top=v.sunTint
  lighting.ColorShift_Bottom=v.bottomTint
 end)
 for air in pairs(b.air) do
  if air.Parent then
   pcall(function()
    air.Haze=v.haze;air.Density=v.density;air.Color=v.airColor;air.Decay=v.airDecay;air.Glare=v.glare;air.Offset=v.offset
   end)
  end
 end
 s.written=written;s.writing=false
 local grade=lighting:FindFirstChild('FunColorPop')
 if grade then grade.Saturation=v.saturation;grade.Contrast=v.contrast;grade.TintColor=v.tint end
end
-- The lamp's label and color.
function Fun.updateSwitches(label,color)
 local s=lightState
 for i=#(s.switches or {}),1,-1 do
  local switch=s.switches[i]
  if switch.lamp.Parent then
   if switch.lamp.Color~=color then switch.lamp.Color=color;switch.glow.Color=color end
   local text='Lighting: '..label
   if switch.prompt.ObjectText~=text then switch.prompt.ObjectText=text end
  else
   table.remove(s.switches,i)
  end
 end
end
function Fun.lightLabel()
 local s=lightState
 if s.lock then return Fun.LIGHTS[s.lock].name,Fun.LIGHTS[s.lock].lamp end
 return 'Day cycle',(s.last and s.last.lamp) or Fun.LIGHTS[1].lamp
end
-- Hold one preset (nil: follow the day cycle, drawn by WeatherView).
function Fun.applyLight(index)
 local s=lightState
 index=((index-1)%#Fun.LIGHTS)+1
 s.index=index;s.lock=index
 local p=Fun.LIGHTS[index]
 Fun.writeLight(Fun.lightValues(p))
 Fun.updateSwitches(Fun.lightLabel())
 return p
end
function Fun.followDay()
 lightState.lock=nil
 Fun.updateSwitches(Fun.lightLabel())
end
-- The lamp: day cycle -> each preset held -> back to the day cycle. Without
-- a day cycle running it only steps through the presets.
function Fun.cycleLight()
 local s=lightState
 if s.lock==nil then return Fun.applyLight(1) end
 if s.lock>=#Fun.LIGHTS and s.cycleRunning then Fun.followDay();return nil end
 return Fun.applyLight(s.lock+1)
end
-- The lighting switch beside the dig field: a short post with a glowing
-- lamp in the current preset's color. Hold-free prompt (L) or a click cycles.
-- beforeCycle lets the pit light hand the ambient back first.
function Fun.lightSwitch(parent,at,beforeCycle)
 local model=Instance.new('Model');model.Name='LightingSwitch'
 local function make(name,shape,size,cframe,color,material)
  local part=Instance.new('Part');part.Name=name;part.Shape=shape;part.Size=size;part.CFrame=cframe
  part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CastShadow=false
  part.Material=material;part.Color=color;part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
  part.Parent=model
  return part
 end
 local post=make('Post',Enum.PartType.Cylinder,Vector3.new(3.4,.35,.35),CFrame.new(at+Vector3.new(0,1.7,0))*UP,rgb(70,74,86),METAL)
 make('Base',Enum.PartType.Cylinder,Vector3.new(.3,1.6,1.6),CFrame.new(at+Vector3.new(0,.15,0))*UP,rgb(70,74,86),METAL)
 local label,color=Fun.lightLabel()
 local lamp=make('Lamp',Enum.PartType.Ball,Vector3.new(1.1,1.1,1.1),CFrame.new(at+Vector3.new(0,3.8,0)),color,NEON)
 local glow=Instance.new('PointLight');glow.Range=8;glow.Brightness=.8;glow.Color=color;glow.Shadows=false;glow.Parent=lamp
 local prompt=Instance.new('ProximityPrompt');prompt.Name='CycleLighting'
 prompt.ActionText='Change lighting';prompt.ObjectText='Lighting: '..label
 prompt.KeyboardKeyCode=Enum.KeyCode.L;prompt.GamepadKeyCode=Enum.KeyCode.ButtonY
 prompt.MaxActivationDistance=10;prompt.RequiresLineOfSight=false;prompt.HoldDuration=0
 prompt.Parent=post
 local function cycle()
  if beforeCycle then pcall(beforeCycle) end
  Fun.cycleLight()
 end
 prompt.Triggered:Connect(cycle)
 local click=Instance.new('ClickDetector');click.MaxActivationDistance=40;click.Parent=lamp
 click.MouseClick:Connect(cycle)
 model.Parent=parent
 lightState.switches=lightState.switches or {}
 for i=#lightState.switches,1,-1 do
  if not lightState.switches[i].lamp.Parent then table.remove(lightState.switches,i) end
 end
 table.insert(lightState.switches,{lamp=lamp,glow=glow,prompt=prompt})
 return model
end
-- The stud texture on everything (owner, Nov 26: "also give everything the
-- stud texture"). Roblox's own Studs surface on every face of every block
-- and wedge in the world, the authored map and anything made later (rock,
-- ground, drones, props), set on this client only: no instance per face,
-- nothing replicated, and surfaces no longer join parts at run time. Balls,
-- cylinders, meshes and unions have no surfaces and keep their look.
local STUDS=Enum.SurfaceType.Studs
local FACES={'TopSurface','BottomSurface','FrontSurface','BackSurface','LeftSurface','RightSurface'}
local function stud(part)
 if not (part:IsA('Part') or part:IsA('WedgePart') or part:IsA('CornerWedgePart')) then return end
 if part:IsA('Part') and part.Shape~=Enum.PartType.Block then return end
 if part:GetAttribute('NoStuds') then return end
 -- (or anything under a folder or model marked NoStuds: the sky station)
 local up=part.Parent
 while up and up~=workspace do
  if up:GetAttribute('NoStuds') then return end
  up=up.Parent
 end
 for _,face in ipairs(FACES) do
  if part[face]~=STUDS then part[face]=STUDS end
 end
end
Fun.HIGH_AIR={at=696,density=.5,haze=.6,offset=.4} -- writeLight: the air thickened for a camera up at the station
Fun.SWAP_HAZE=7 -- writeLight: the haze at the middle of the fall, over the skybox swap
Fun.SPACE_LIGHT=false -- the light bend up at the sky station (writeLight); off: only the skybox changes
function Fun.studs(root)
 root=root or workspace
 if lightState.studsOn then return end
 lightState.studsOn=true
 root.DescendantAdded:Connect(function(child)
  if child:IsA('BasePart') then pcall(stud,child) end
 end)
 task.spawn(function()
  for i,child in ipairs(root:GetDescendants()) do
   if child:IsA('BasePart') then pcall(stud,child) end
   if i%4000==0 then task.wait() end
  end
 end)
end
-- Depth of field for play: sharp from the camera out well past the player,
-- so the whole dig and the crew stay crisp, with only the far walls and
-- skyline softly blurred. Steps aside while a menu blurs the world itself.
function Fun.focus()
 local lighting=game:GetService('Lighting')
 local dof=lighting:FindFirstChild('PlayFocus') or Instance.new('DepthOfFieldEffect')
 -- Owner, Nov 22: "dof is too much". Only a faint blur on the far skyline.
 dof.Name='PlayFocus';dof.NearIntensity=0;dof.FarIntensity=.06;dof.FocusDistance=30;dof.InFocusRadius=110
 dof.Parent=lighting
 return dof
end
function Fun.stepFocus(dof,camera,subject)
 if not dof or not dof.Parent or not camera then return end
 local lighting=dof.Parent
 local pack=lighting:FindFirstChild('PackWorldBlur')
 local menu=lighting:FindFirstChild('FleetDepthOfField')~=nil or (pack and pack:IsA('DepthOfFieldEffect') and pack.FarIntensity>0)
 if dof.Enabled==(menu==true) then dof.Enabled=not menu end
 local distance=subject and (camera.CFrame.Position-subject).Magnitude or 30
 dof.FocusDistance=math.clamp(distance,8,120)
 dof.InFocusRadius=math.max(110,distance*3)
end
return Fun
