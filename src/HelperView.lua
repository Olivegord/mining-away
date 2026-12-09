-- The automation drones, drawn (owner, Nov 26: "overall it should be a fun
-- well oiled machine to watch"). Client only (bundled as
-- Presentation.Helpers); the server's Helpers module decides everything and
-- publishes each drone as a Configuration in ReplicatedStorage.MiningAway.
-- Helpers. Drones are plain grey, each its own shape (owner, Nov 26 later:
-- "eahc drone needs a unique shape. vacuumer should be an upside down
-- pyramid, and the grabber can be a tall skinny rectangle"); what they do is
-- carried by their ropes (Rope, the gem tether's rope):
--  * Vacuumer (vacuum drone, a rounded pyramid since Nov 29): the iris under
--    it opens and sips rubble piles (each piece flies into it, DigCubeView
--    V.HOSES, and the blades gulp a little). With a whole cell it
--    flies up behind you and ties the green rope to your backpack; the cell
--    under it closes into a little slab, slides down the rope and into its
--    drawer in the pack (owner: "use green and red ropes to signify these").
--  * Grabber (seller drone, the puller since Nov 27): flies up behind you, shoots its
--    red rope into your backpack and slowly pulls one cell, a little slab,
--    out of its drawer; fully out it pops open to a full-size cell, is reeled
--    up and swings under the drone all the way to the counter, is lowered in
--    and let go: a pop, a ding and "+$N".
--  * Since Nov 29 every line to a pack is a fishing line (LINE, stepLine):
--    thin, red out or green in, tied to one knot on the pack, glinting now
--    and then and flashing as it ties on or lets go. Nothing is towed and
--    your walk is never slowed (owner: "no more pulling or pushing in with
--    these ropes"); research drones are on one too while they eat.
--  * Charger drone: a cable shot onto a sleeping drone, with pulses of charge
--    running down it until the sleeper wakes, then reeled back in.
--  * Backpack: every player wears one (drawn here). Its back holds the bag's
--    five cells as drawers, bottom up (the HUD's squares, the same BagCells
--    tracker: ctx.cells), lit as they fill; a drawer slides out for a
--    grabber, one slides in from a vacuumer, and the ones above drop into a
--    gap with a jiggle. Its top holds the light drone.
--  * Light drone: part of the backpack (owner, Nov 26: "it comes out leaving
--    a small half circle hole in the top of the backpack when its dark, then
--    flickers on"). By day it sits in its socket on top of the pack; as it
--    gets dark it rises out, leaving the dark hole, flickers on with a beep
--    and follows above and to the side; at day it drops back into the hole.
--    Drawn for every player; it needs nothing from the server.
--  * Lamp drones: every lamp post around the hub holds the same light drone
--    in the same kind of socket (owner, Nov 26), rising and flickering on at
--    dusk one post after another (stepLamps).
local Players=game:GetService('Players')
local Rope=require('./Rope')
local HV={}
HV.__index=HV

local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
local HOSE=Color3.fromRGB(96,98,110)
-- Green brings a cell in, red takes one out.
local GREEN=Color3.fromRGB(118,206,126)
local RED=Color3.fromRGB(228,96,92)
local CABLE=Color3.fromRGB(52,50,58)
local SPARK=Color3.fromRGB(176,236,255)
local WARM=Color3.fromRGB(255,214,158)
-- (Owner, Nov 26: "make all the drones heftier and larger".) Owner, Nov 27
-- ("no longer will they be cubes ... second drone is the puller: triangle
-- panels, but the bottom is a wireframe ... 3rd image is vacuum drone ...
-- just the general shape"):
--  * Grabber (puller): a hipped roof of four triangle panels on a dark band,
--    and under it an upside-down pyramid of bare struts whose point holds
--    the red rope. PULL_W across, PULL_H from roof ridge to strut point.
--  * Vacuumer: a rounded pyramid with black inset sides; its underside is
--    an iris that opens while it sucks (no mini vacuum since Nov 29: "it
--    already has its own fan now").
--  * Research and Charger: the twin (owner, Nov 29: "the twins one replaces
--    the placeholder square drone"), two white bowls floating apart; the
--    research formula sits in the bottom bowl, in the gap.
local PULL_W,PULL_H=2.4,2.8
local TETRA_R,TETRA_H,TETRA_DROP=1.6,2.3,1
local PANEL_GREY=Color3.fromRGB(192,188,182)
local BAND=Color3.fromRGB(118,114,112)
local WINDOW=Color3.fromRGB(62,66,78)
local CUBE=2.1
local PACK=Color3.fromRGB(150,146,142)
local UNLIT=Color3.fromRGB(64,61,64)
local HOLE=Color3.fromRGB(22,20,24)
-- The pack's five drawers (one per cell, bottom up): a little slab each,
-- set into the back of the pack; one comes OUT studs out of it for a grabber.
local DRAWERS=5
local DRAWER=Vector3.new(1.18,.26,.5)
local DRAWER_PITCH=.34
local OUT=.52
local CELL=1.05
-- Server timings (Helpers.XFER / SELL / CHARGE), for the rope flights.
local HOOK,RELEASE,POP,REEL,DROP=.34,.45,.55,.8,.55
local PLUG,UNPLUG=.42,.5
local CELL_HANG=3.2
-- The most a taut rope takes off your walk speed (no longer used: the
-- lines pull nothing since Nov 29).
local HEFT=0
-- The lines to a backpack (owner, Nov 29: "i want them to look sort of like
-- fishing lines. theyre pretty thing and hard to see, but sometimes glint in
-- sections occasionally. when they are being attatched or removed they
-- should flash though. also no more pulling or pushing in with these
-- ropes. they should all look the same and all connect, and either be red
-- or green"): one look for every drone, green for rock going in, red for
-- rock coming out, all tied to one knot on the back of the pack.
-- (Nov 29 later: "the glint should always go in the direction of the rope,
-- be much faster and larger, and come in random intervals to be more real;
-- the fishign line should not be transparent at all. just make it vivid".)
-- Glints run the way the rock goes (in: drone to pack; out: pack to drone),
-- GLINT_TIME seconds end to end, GLINT_SPAN of the line long, at random
-- gaps (mostly short, now and then long: an exponential, mean GLINT_MEAN,
-- never under GLINT_MIN).
-- (Nov 29 later still: "make the in out tubes thicker".)
-- (Owner, Dec 6: "all ropes should glint much more often too, like 5x more
-- often while still being readible": the mean gap 1.5 -> .3 s, never under
-- .1, so one glint has left the line before the next starts down it. And
-- "work on the charger drone. it should use the rope system and give drones
-- yellow ropes": the charger's cable is this same line, in CHARGE yellow.)
local LINE={width=.16,flashWidth=.34,nodes=12,glintMean=.3,glintMin=.1,glintTime=.2,glintSpan=.32,flash=.42,
 IN=Color3.fromRGB(40,240,110),OUT=Color3.fromRGB(255,56,80),CHARGE=Color3.fromRGB(255,214,36)}

local function part(parent: Instance,name: string,size: Vector3,color: Color3,shape: Enum.PartType?): BasePart
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.CastShadow=true
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- A player's backpack: the back of the torso (GemTether handOf).
local function backOf(player: Player?): Vector3?
 local character=player and player.Character
 if not character then return nil end
 local torso=character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso')
 -- (The back face of the worn pack: stepLights.)
 if torso and torso:IsA('BasePart') then return torso.CFrame:PointToWorldSpace(Vector3.new(0,.3,torso.Size.Z*.5+.72)) end
 local root=character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root.Position or nil
end
local function rootOf(player: Player): BasePart?
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end
local function ease(u: number): number u=math.clamp(u,0,1);return u*u*(3-2*u) end
-- A flat triangle a, b, c (in the body's frame) as two thin wedges, each
-- added to `list` with its offset from the body.
local function triangle(model: Instance,list: {any},a: Vector3,b: Vector3,c: Vector3,color: Color3,thick: number)
 local ab,ac,bc=b-a,c-a,c-b
 local abd,acd,bcd=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
 if abd>acd and abd>bcd then c,a=a,c elseif acd>bcd and acd>abd then a,b=b,a end
 ab,ac,bc=b-a,c-a,c-b
 local right=ac:Cross(ab).Unit
 local up=bc:Cross(right).Unit
 local back=bc.Unit
 local height=math.abs(ab:Dot(up))
 local function wedge(size: Vector3,offset: CFrame)
  local w=Instance.new('WedgePart');w.Name='Panel';w.Anchored=true;w.CanCollide=false;w.CanQuery=false;w.CanTouch=false
  w.Size=size;w.Color=color;w.Material=Enum.Material.SmoothPlastic;w.CastShadow=true
  w.TopSurface=Enum.SurfaceType.Smooth;w.BottomSurface=Enum.SurfaceType.Smooth;w.Parent=model
  table.insert(list,{part=w,offset=offset})
 end
 wedge(Vector3.new(thick,height,math.abs(ab:Dot(back))),CFrame.fromMatrix((a+b)/2,right,up,back))
 wedge(Vector3.new(thick,height,math.abs(ac:Dot(back))),CFrame.fromMatrix((a+c)/2,-right,up,-back))
end
-- A round strut from a to b (body frame).
local function strut(model: Instance,list: {any},a: Vector3,b: Vector3,d: number,color: Color3)
 local p=Instance.new('Part');p.Name='Strut';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Shape=Enum.PartType.Cylinder;p.Size=Vector3.new((b-a).Magnitude+d*.6,d,d);p.Color=color
 p.Material=Enum.Material.SmoothPlastic;p.CastShadow=true;p.Parent=model
 table.insert(list,{part=p,offset=CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0)})
end
-- The puller: roof, band and struts round a body at the middle of PULL_H.
local function buildPuller(model: Instance,list: {any})
 local h=PULL_W*.5
 local ridgeY,eaveY,bandY,tipY=PULL_H*.5,.2,-.15,-PULL_H*.5
 local r1,r2=Vector3.new(-.5,ridgeY,0),Vector3.new(.5,ridgeY,0)
 local c={Vector3.new(-h,eaveY,-h),Vector3.new(h,eaveY,-h),Vector3.new(h,eaveY,h),Vector3.new(-h,eaveY,h)}
 triangle(model,list,c[1],c[2],r2,PANEL_GREY,.12);triangle(model,list,c[1],r2,r1,PANEL_GREY,.12)
 triangle(model,list,c[3],c[4],r1,PANEL_GREY,.12);triangle(model,list,c[3],r1,r2,PANEL_GREY,.12)
 triangle(model,list,c[2],c[3],r2,GREY,.12);triangle(model,list,c[4],c[1],r1,GREY,.12)
 local band=Instance.new('Part');band.Name='Band';band.Anchored=true;band.CanCollide=false;band.CanQuery=false;band.CanTouch=false
 band.Size=Vector3.new(PULL_W+.04,eaveY-bandY,PULL_W+.04);band.Color=BAND;band.Material=Enum.Material.SmoothPlastic
 band.TopSurface=Enum.SurfaceType.Smooth;band.BottomSurface=Enum.SurfaceType.Smooth;band.Parent=model
 table.insert(list,{part=band,offset=CFrame.new(0,(eaveY+bandY)/2,0)})
 local w=h-.08
 local q={Vector3.new(-w,bandY,-w),Vector3.new(w,bandY,-w),Vector3.new(w,bandY,w),Vector3.new(-w,bandY,w)}
 local tip=Vector3.new(0,tipY,0)
 for i=1,4 do
  strut(model,list,q[i],q[i%4+1],.16,CABLE)
  strut(model,list,q[i],tip,.16,CABLE)
 end
end
-- The vacuumer: a tetrahedron on its base, base TETRA_DROP under the body.
local function buildTetra(model: Instance,list: {any})
 local y0,top=-TETRA_DROP,Vector3.new(0,TETRA_H-TETRA_DROP,0)
 local c={}
 for i=1,3 do
  local a=(i-1)*math.pi*2/3
  c[i]=Vector3.new(math.cos(a)*TETRA_R,y0,math.sin(a)*TETRA_R)
 end
 triangle(model,list,c[1],c[2],c[3],GREY,.14)
 for i=1,3 do
  local a,b=c[i],c[i%3+1]
  triangle(model,list,a,b,top,GREY,.14)
  -- The window: the side shrunk about its middle, set just proud of it.
  local mid=(a+b+top)/3
  local out=(b-a):Cross(top-a).Unit
  if out:Dot(mid-Vector3.new(0,y0,0))<0 then out=-out end
  local function k(p: Vector3): Vector3 return mid+(p-mid)*.62+out*.09 end
  triangle(model,list,k(a),k(b),k(top),WINDOW,.04)
 end
end

-- The Blender models (owner, Nov 27: "make them the game drones";
-- tools/blender_drone_*.py), loaded by the server into
-- ReplicatedStorage.DroneMeshes (Server.lua). Each Model's pivot is the
-- drone's origin in Blender. MESHES: per shape, the model, its scale, where
-- that origin sits from the drone's body and the body itself (the invisible
-- box round the model, what lands when it naps). Sizes are the models' own
-- (owner, Nov 29: "standardize all the drone sizes ... they should be about
-- the same"). SHAPE: which model each kind wears.
local MESHES={Seller={name='Puller',scale=1,origin=CFrame.new(0,.053,0),box=Vector3.new(3.3,2.82,2.88)},
 Vacuum={name='Vacuum',scale=1,origin=CFrame.new(0,-.45,-.331),box=Vector3.new(3.32,2.75,2.89)},
 Twin={name='Twin',scale=1,origin=CFrame.new(0,.345,0),box=Vector3.new(2.61,3.3,2.61)},
 -- (Owner, Dec 5: "the charger has one of the new ones": Plated, the socketed
 -- polyhedron of the Dec 4 geometric drones; it wore the research twin.)
 Plated={name='Plated',scale=1,origin=CFrame.new(),box=Vector3.new(2.75,2.75,2.75)},
 -- (Dec 6: the stronger shells, Items.SHELL, wear the other four geometric
 -- drones over the job's ropes and effects; a helper's `Shape` names one.)
 Split={name='Split',scale=1,origin=CFrame.new(),box=Vector3.new(2.8,2.8,2.8)},
 Cradle={name='Cradle',scale=1,origin=CFrame.new(),box=Vector3.new(3.75,3.9,2.83)},
 Shard={name='Shard',scale=1,origin=CFrame.new(0,.53,0),box=Vector3.new(2.64,2.73,2.64)},
 Visor={name='Visor',scale=1,origin=CFrame.new(0,-.04,0),box=Vector3.new(2.75,2.31,2.87)}}
local CORE_COLOR={Color3.fromRGB(255,255,255),Color3.fromRGB(255,208,56),Color3.fromRGB(255,86,72)} -- Items.CORES
local SHAPE={Seller='Seller',Vacuum='Vacuum',Research='Twin',Charger='Cradle'} -- (Dec 6: the charger wears the Cradle; Plated is the Roller's)
-- The vacuum's iris (tools/blender_vacuum_tetra.py): N blades, blade i
-- turning OPEN radians about its pivot on a ring of R at Y (each a little
-- higher, DY); its mouth is MOUTH under the model's origin.
local IRIS={n=12,r=.6869,y=-.6327,dy=.00723,open=-1.0472,mouth=-.95}
-- The twin (owner, Nov 29: "the bottom half is the drone itself, while the
-- top is an auxillery part, so when the drone changes directions vertically,
-- the top part should lag a bit"; "twin halves works by holding in the space
-- between the two objects the research item. so if the item is big or small
-- it reacts accordingly"). The bottom half is the body. The top half hangs
-- on a spring (LAG: stiffness, damping ratio, furthest it trails) above it,
-- drifting FLOAT studs at FLOAT_HZ. The item it holds floats in the middle
-- of the gap between the bowls' rims (RIM from the model's origin; the
-- model's origin is ORIGIN above the body's middle); the gap opens from
-- its resting 2*RIM to fit the item and MARGIN.
local TWIN={rim=.34,origin=.345,margin=.16,float=.05,floatHz=.35,lag={w=10,z=.42,max=.9}}
local function meshFolder(): Instance? return game:GetService('ReplicatedStorage'):FindFirstChild('DroneMeshes') end
-- Ready to build: the model is there, or the server is done trying (a
-- failed load keeps the old shape).
local function meshesReady(kind: string,shape: string?): boolean
 local spec=MESHES[shape or SHAPE[kind] or '']
 if not spec then return true end
 local folder=meshFolder()
 return folder~=nil and (folder:FindFirstChild(spec.name)~=nil or folder:FindFirstChild('Done')~=nil)
end
-- Clones the model's parts into `model`, each with its offset from the body
-- in `list` (moved every frame in HV:move). Returns the entries by name, or
-- nil when the model is not there.
local function buildMesh(model: Instance,list: {any},kind: string): {[string]: any}?
 local spec=MESHES[kind]
 local folder=meshFolder()
 local template=spec and folder and folder:FindFirstChild(spec.name)
 if not template or not template:IsA('Model') then return nil end
 local pivot=template:GetPivot()
 local named={}
 for _,src in ipairs(template:GetDescendants()) do
  if src:IsA('BasePart') then
   local p=src:Clone()
   local off=pivot:ToObjectSpace(src.CFrame)
   if spec.scale~=1 then
    p.Size*=spec.scale
    off=CFrame.new(off.Position*spec.scale)*off.Rotation
   end
   p.Parent=model
   local entry={part=p,offset=spec.origin*off,pre=spec.origin,off=off}
   local blade=tonumber(src.Name:match('^Vacuum_Blade(%d+)$'))
   if blade then
    local phi=(blade-1)*math.pi*2/IRIS.n
    entry.pivot=Vector3.new(-IRIS.r*math.cos(phi),IRIS.y+(blade-1)*IRIS.dy,IRIS.r*math.sin(phi))
   end
   -- The twin's two halves (each its own Model in the template) drift
   -- apart and back, the top more than the bottom.
   entry.top=src.Parent.Name=='Twin_Top'
   table.insert(list,entry)
   named[src.Name]=entry
  end
 end
 return named
end

function HV.new(ctx: any)
 local self=setmetatable({ctx=ctx,views={},lights={},beads={},texts={},scanAt=0,me=Players.LocalPlayer},HV)
 local fx=Instance.new('Folder');fx.Name='HelperDrones';fx.Parent=ctx.parent or workspace
 self.fx=fx
 -- The pieces of a pile fly to a vacuum drone's nozzle (DigCubeView).
 if ctx.dig then
  ctx.hoses=ctx.dig.HOSES
  ctx.dig.onHose=function(key,color,at) self:onHose(key,color,at) end
 end
 return self
end
function HV:reduced(): boolean return self.ctx.reduced~=nil and self.ctx.reduced()==true end
function HV:play(name: string,at: Vector3?,opts: any)
 if self.ctx.audio then self.ctx.audio:play(name,at,opts) end
end
function HV:mine(v: any): boolean return self.me~=nil and v.owner==self.me.UserId end

------------------------------------------------------------------ views
function HV:scan()
 local folder=self.ctx.net and self.ctx.net:FindFirstChild('Helpers')
 local seen={}
 if folder then
  for _,conf in ipairs(folder:GetChildren()) do
   if conf:IsA('Configuration') then
    seen[conf]=true
    if not self.views[conf] and meshesReady(conf:GetAttribute('Kind') or 'Vacuum',conf:GetAttribute('Shape')) then self.views[conf]=self:build(conf) end
   end
  end
 end
 for conf,v in pairs(self.views) do
  if not seen[conf] then self:drop(v);self.views[conf]=nil end
 end
end
function HV:build(conf: Configuration): any
 local kind=conf:GetAttribute('Kind') or 'Vacuum'
 local model=Instance.new('Model');model.Name='Helper_'..conf.Name;model:SetAttribute('Owner',conf:GetAttribute('Owner'));model.Parent=self.fx
 -- The drone itself (its body and everything fixed to it) is its own Model,
 -- the `view` a nap drops with physics (DroneNap.pose, as for a mining drone);
 -- its ropes, hook, plug and the cell it carries stay outside it.
 local hull=Instance.new('Model');hull.Name='Hull';hull.Parent=model
 local body,height,size
 -- (A stronger shell's own model, if it has come: else the job's.)
 local variant=conf:GetAttribute('Shape')
 if variant and not (MESHES[variant] and meshFolder() and meshFolder():FindFirstChild(MESHES[variant].name)) then variant=nil end
 local spec=MESHES[variant or SHAPE[kind] or '']
 local folder=meshFolder()
 local modelled=spec~=nil and folder~=nil and folder:FindFirstChild(spec.name)~=nil
 if modelled then
  height,size=spec.box.Y,math.max(spec.box.X,spec.box.Z)
  body=part(hull,'Body',spec.box,GREY);body.Transparency=1;body.CastShadow=false
 elseif kind=='Vacuum' then
  -- A tetrahedron around an unseen core (its base TETRA_DROP below it).
  height,size=TETRA_DROP*2,TETRA_R*2
  body=part(hull,'Body',Vector3.new(size,height,size),GREY);body.Transparency=1;body.CastShadow=false
 elseif kind=='Seller' then
  height,size=PULL_H,PULL_W
  body=part(hull,'Body',Vector3.new(size,height,size),GREY);body.Transparency=1;body.CastShadow=false
 else
  body=part(hull,'Body',Vector3.one*CUBE,GREY)
  height,size=CUBE,CUBE
 end
 hull.PrimaryPart=body
 -- (moodShell: whose body and tricks it has, DroneMoods: the stronger
 -- shell's shape, else its job's.)
 local v={moodShell=variant or kind,conf=conf,kind=kind,key=conf.Name,owner=conf:GetAttribute('Owner'),model=model,view=hull,body=body,size=size,height=height,
  yaw=0,bank=0,pitch=0,lean=Vector3.zero,tug=Vector3.zero,taut=0,serial=conf:GetAttribute('Serial') or 0,sales=conf:GetAttribute('Sales') or 0,state='Follow',tipFree=true}
 if kind=='Vacuum' then
  v.wedges={}
  -- Its mouth is the iris under it; the green rope (only while it feeds
  -- you a cell) comes out of it.
  if variant and buildMesh(hull,v.wedges,variant) then
   v.mouthAt=CFrame.new(0,-v.height*.5-.1,0)
  elseif buildMesh(hull,v.wedges,'Vacuum') then
   v.mouthAt=MESHES.Vacuum.origin*CFrame.new(0,IRIS.mouth,0)
  else
   buildTetra(hull,v.wedges)
   v.mouthAt=CFrame.new(0,-v.height*.5-.1,0)
  end
  v.iris=0
  -- The vacuum's own cone, specks and swirl (DigVacuum), from its iris to
  -- the pile while it sucks, and its hum (owner, Nov 29: "while it should not
  -- have the vacuum part itself, it should still have the actual particle
  -- effects etc of the vacuum").
  local Vac=self.ctx.dig and self.ctx.dig.VACUUM
  v.cone=Vac and Vac.newCone(model) or nil
  v.hum={}
  v.rope=Rope.new(model,{nodes=9,width=.15,color=GREEN,name='Cord',damp=.93})
  v.rope:show(false)
  v.line=self:newLine(model)
  v.cell=part(model,'Cell',Vector3.one*CELL,GREY)
  v.cell.Transparency=1;v.cell.CastShadow=false
  v.statusLift=1.3
  v.free=2.2
 elseif kind=='Seller' then
  v.wedges={}
  local named=buildMesh(hull,v.wedges,variant or 'Seller')
  if variant and named then
   -- (its rope leaves the middle of it)
  elseif named then
   -- The rope goes into the end of the cylinder on its side under the
   -- frame (HV:anchor); the flat rectangle in the frame spins (HV:move).
   v.socket=named.Puller_Socket
   v.spinner=named.Puller_Spinner
   if v.spinner then v.spinner.spin=true end
  else
   buildPuller(hull,v.wedges)
  end
  v.rope=Rope.new(model,{nodes=10,width=.15,color=RED,name='Grapple'})
  v.rope:show(false)
  v.line=self:newLine(model)
  v.tool=part(model,'Hook',Vector3.new(.4,.4,.6),SOOT)
  v.tool.Transparency=1
  v.cell=part(model,'Cell',Vector3.one*CELL,GREY)
  v.cell.Transparency=1;v.cell.CastShadow=false
  v.free=1.3
 elseif kind=='Research' then
  -- The research shell (the item loop, Items): the twin holding its
  -- formula's glass vial between its halves (else the grey cube with the
  -- vial set in its top), which fills with the item's colour as the copy
  -- comes along (HV:stepResearch).
  v.wedges={}
  if variant then buildMesh(hull,v.wedges,variant) else v.twin=modelled and buildMesh(hull,v.wedges,'Twin')~=nil end
  v.vialY=(variant and v.height or CUBE)*.5+.35
  local glass=part(hull,'Vial',Vector3.new(.9,.7,.9),Color3.fromRGB(220,236,232))
  glass.Material=Enum.Material.Glass;glass.Transparency=.55;glass.CastShadow=false
  v.glass=glass
  if not v.twin then table.insert(v.wedges,{part=glass,offset=CFrame.new(0,v.vialY,0)}) end
  v.fill=part(hull,'Formula',Vector3.new(.7,.05,.7),Color3.fromRGB(120,220,90))
  v.fill.Material=Enum.Material.Neon;v.fill.CastShadow=false
  v.drops=conf:GetAttribute('Drops') or 0
  v.line=self:newLine(model)
  -- Its copy's bar over it (HV:stepStudyBar); its status sits above that.
  v.statusLift=2
  v.free=1.6
 elseif kind=='Bare' then
  -- A body with no shell (the drone bay): the small dark core every drone
  -- is under its shell, with a lit slit.
  -- (Owner, Dec 4 night: bought drones "are just balls that follow you".)
  body.Size=Vector3.one*1.6;body.Color=SOOT;v.height,v.size=1.6,1.6
  pcall(function() body.Shape=Enum.PartType.Ball end)
  v.wedges={}
  -- (Dec 6: lit in its core's colour: white, then yellow and red merged.)
  local slit=part(hull,'Slit',Vector3.one*.42,CORE_COLOR[conf:GetAttribute('Core') or 1] or CORE_COLOR[1]);slit.Material=Enum.Material.Neon;slit.CastShadow=false
  pcall(function() slit.Shape=Enum.PartType.Ball end)
  table.insert(v.wedges,{part=slit,offset=CFrame.new(0,.12,-.7)})
  v.free=1.2
 else
  if modelled then v.wedges={};v.twin=buildMesh(hull,v.wedges,SHAPE[kind])~=nil and SHAPE[kind]=='Twin' end
  -- (Dec 6: the cable is the fishing line, yellow, glinting toward the
  -- sleeper and flashing as it plugs in and lets go: HV:stepCharger.)
  v.rope=Rope.new(model,{nodes=LINE.nodes,width=LINE.width,color=LINE.CHARGE,name='Cable',damp=.92,lightInfluence=0,emission=.6})
  v.rope:show(false)
  v.cable={rope=v.rope,glintNext=0,paint={}}
  v.tool=part(model,'Plug',Vector3.new(.5,.5,.5),SOOT)
  v.tool.Transparency=1
  local glow=Instance.new('PointLight');glow.Color=SPARK;glow.Range=7;glow.Brightness=0;glow.Shadows=false;glow.Parent=v.tool
  v.glow=glow
  v.free=1.6
 end
 return v
end
function HV:drop(v: any)
 if v.glider then v.glider.model:Destroy();v.glider=nil end
 if self.ctx.nap and self.ctx.nap.Antics then self.ctx.nap.Antics.clear(v) end
 if v.wreck then v.wreck.model:Destroy();v.wreck=nil end
 if v.rope then v.rope:destroy() end
 if v.line then v.line.rope:destroy() end
 if v.hum and self.ctx.audio and self.ctx.audio.stopLoop then self.ctx.audio:stopLoop(v.hum) end
 local hoses=self.ctx.hoses
 if hoses then hoses[v.key]=nil end
 v.model:Destroy()
end

------------------------------------------------------------------ motion
-- Flown the way a mining drone is drawn (Client: the crew renderer), so
-- every drone has the same weight (owner, Nov 27: "the mining drones have
-- the correct weight and feel. the other drones are far too floaty and never
-- sleep. standardize this."): the server's own flight (Feel.inertialApproach
-- toward its published Goal, Step, Response, Mass and Steer) run here every
-- frame, pulled gently onto where the server has it; it leans a few degrees
-- into sustained thrust and hovers on the miners' slow bob (FunFX.MOTION's
-- Striker) while it keeps you company; asleep, DroneNap drops it.
-- (Nothing is towed on a line since Nov 29.)
local TIED={}
-- A paraglider's colour by the drone's job (SkyStation.paraglider).
local GLIDE_COLOR={Vacuum=Color3.fromRGB(124,214,96),Seller=Color3.fromRGB(255,196,64),Charger=Color3.fromRGB(90,200,255),
 Research=Color3.fromRGB(150,236,120),Bare=Color3.fromRGB(110,215,255)}
local CALM={Follow=true,Back=true,Release=true,Unplug=true,Study=true,Ready=true,Hungry=true}
local STEADY={Suck=true,Hook=true,Pull=true,Feed=true,Plug=true,Charge=true,Drop=true,Drowsy=true,Sleep=true,Wake=true}
local BOB,BOB_HZ=.12,.14
local ROPE_LIMIT=1.3 -- Helpers.XFER.LIMIT: a towed drone hangs at most this many rope lengths off you.
function HV:move(v: any,serverNow: number,dt: number)
 local F,Nap=self.ctx.feel,self.ctx.nap
 local conf=v.conf
 local pos=conf:GetAttribute('Pos')
 if typeof(pos)~='Vector3' then return end
 local vel=conf:GetAttribute('Vel');vel=typeof(vel)=='Vector3' and vel or Vector3.zero
 local at=conf:GetAttribute('At') or serverNow
 local logical=pos+vel*math.clamp(serverNow-at,0,.13)
 local state=conf:GetAttribute('State') or 'Follow'
 if not v.pos or (logical-v.pos).Magnitude>40 then v.pos=logical;v.velocity=vel end
 local previous=v.velocity or Vector3.zero
 local goal=conf:GetAttribute('Goal');goal=typeof(goal)=='Vector3' and goal or logical
 local step=tonumber(conf:GetAttribute('Step')) or .2
 if F then
  local offset=logical-v.pos;local drift=offset.Magnitude
  local reconcile=drift>.32 and offset.Unit*math.min((drift-.32)*2.4,math.max(step,.1)*60*.34) or nil
  local steer=conf:GetAttribute('Steer')
  v.pos,v.velocity=F.inertialApproach(v.pos,goal,previous,step,dt,conf:GetAttribute('Work')==true,reconcile,
   tonumber(conf:GetAttribute('Response')) or 1,tonumber(conf:GetAttribute('Mass')) or 1.4,typeof(steer)=='Vector3' and steer or nil)
 else
  v.pos=logical;v.velocity=vel
 end
 -- Dropping in after you land (Helpers catchUp; the crew's drop, Client):
 -- drawn here from DropAt / DropTo so the fall is smooth, a metal thud and
 -- rock bits where it hits, a quick shimmy, then it flies off.
 local dropAt=tonumber(conf:GetAttribute('DropAt')) or 0
 local DR=self.ctx.drop
 local Sky=self.ctx.sky
 local gliding=dropAt>0 and Sky~=nil and conf:GetAttribute('DropGlide')==true
 if not gliding and v.glider then v.glider.pose=nil end
 if gliding then
  -- On a paraglider (Shops 'glide1'; the crew's glide, Client): in from
  -- high off to one side under its wing, a soft landing and a little hop.
  local G=Sky.GLIDE
  local to=conf:GetAttribute('DropTo')
  if typeof(to)~='Vector3' or to==Vector3.zero then to=logical end
  local seed=tonumber(conf:GetAttribute('DropSeed')) or 0
  local T=serverNow-dropAt
  local spot,u=Sky.glidePath(to,T,seed)
  local ahead=Sky.glidePath(to,T+.12,seed)
  local way=Vector3.new(ahead.X-spot.X,0,ahead.Z-spot.Z)
  if not v.glider or v.glider.dropAt~=dropAt then
   if v.glider then Sky.stowPara(v.glider) end
   v.glider=Sky.paraglider(self.fx,GLIDE_COLOR[v.kind] or GLIDE_COLOR.Bare)
   v.glider.dropAt=dropAt;v.glider.born=os.clock()
  end
  local g=v.glider
  if u<1 then
   local open=math.clamp((os.clock()-g.born)/.35,0,1)
   open=1+2.2*(open-1)^3+1.2*(open-1)^2
   g.pose={way=way.Magnitude>.01 and way.Unit or (g.pose and g.pose.way) or Vector3.zAxis,swing=G.swing*math.sin(T*2.3+seed*7)*(1-.5*math.max(u,0)),open=open}
  else
   if v.dropSeen~=dropAt then
    v.dropSeen=dropAt
    if T<G.time+.6 then
     local foot=to-Vector3.yAxis*1.4
     self:play('flag_settle',foot,{pitch=1.2,level=.9})
     self:play('pack_land',foot,{pitch=1.35,level=.5})
    end
    Sky.stowPara(g)
   end
   g.pose=nil
   spot+=Vector3.yAxis*(.35*math.sin(math.pi*math.clamp((T-G.time)/.3,0,1)))
  end
  v.pos=spot;v.velocity=Vector3.zero
 elseif dropAt>0 and DR then
  local to=conf:GetAttribute('DropTo')
  if typeof(to)~='Vector3' or to==Vector3.zero then to=logical end
  local T=serverNow-dropAt
  local u=math.clamp(T/DR.fall,0,1)
  local spot=to+Vector3.yAxis*(DR.height*(1-u*u))
  if T>=DR.fall and v.dropSeen~=dropAt then
   v.dropSeen=dropAt
   if T<DR.fall+.6 then
    local foot=to-Vector3.yAxis*1.4
    self:play('metal_land',foot,{pitch=.56+math.random()*.12,level=1.6})
    self:play('stone_land',foot,{pitch=.6,level=1.1})
    if self.ctx.rockBits and not self:reduced() then pcall(self.ctx.rockBits,foot) end
   end
  end
  -- (it lies where it hit, then shakes off just before it flies)
  local wake=tonumber(conf:GetAttribute('DropWake')) or 0
  local b=T-((wake>0 and wake-dropAt or DR.fall+1)-.55)
  if b>0 and b<.55 then spot+=Vector3.new(math.sin(b*46),0,math.cos(b*39))*(.3*math.sin(math.pi*b/.55)) end
  -- (lodged in the ground where it hit; it works itself free in the shimmy)
  if T>=DR.fall then spot-=Vector3.yAxis*((DR.lodge or 0)*(1-math.clamp(b/.55,0,1)^2)) end
  v.pos=spot;v.velocity=Vector3.zero
 end
 -- Tied to a backpack, it hangs at the rope's end as the server drags it.
 if TIED[state] and dropAt<=0 then
  local back=backOf(Players:GetPlayerByUserId(v.owner))
  local limit=(tonumber(conf:GetAttribute('RopeLen')) or 7)*ROPE_LIMIT
  local d=back and v.pos-back
  if d and d.Magnitude>limit then
   local out=d.Unit
   v.pos=back+out*limit
   local o=v.velocity:Dot(out)
   if o>0 then v.velocity-=out*o end
  end
 end
 local velocity=v.velocity
 if F then v.yaw=F.approachYaw(v.yaw,F.flightYaw(v.pos,goal,velocity,v.yaw),dt) end
 -- The miners' lean: their thrust, low-passed, small thrust ignored, a few
 -- degrees at most; level while it works on a station or naps.
 local bank,pitch=0,0
 if not STEADY[state] and not self:reduced() then
  local thrust=CFrame.Angles(0,v.yaw,0):VectorToObjectSpace((velocity-previous)/math.max(dt,1/144))
  v.leanThrust=(v.leanThrust or Vector3.zero):Lerp(thrust,1-math.exp(-math.min(dt,.1)*2.5))
  local lx,lz=v.leanThrust.X,v.leanThrust.Z
  lx=math.abs(lx)<6 and 0 or lx-math.sign(lx)*6
  lz=math.abs(lz)<6 and 0 or lz-math.sign(lz)*6
  bank=math.clamp(-lx*.0045,-math.rad(6),math.rad(6))
  pitch=math.clamp(-lz*.0055,-math.rad(5),math.rad(5))
 else v.leanThrust=nil end
 local settle=1-math.exp(-math.min(dt,.1)*3.5)
 v.bank+=(bank-v.bank)*settle;v.pitch+=(pitch-v.pitch)*settle
 -- On a taut rope it pulls with its whole body: leant hard away from you,
 -- heaving in beats, shaking with the strain.
 local t0=os.clock()
 local heave=.5+.14*math.max(0,math.sin(t0*7+#v.key))
 v.lean=v.lean:Lerp(-Vector3.yAxis:Cross(v.tug)*heave,math.min(1,dt*6))
 local strain=CFrame.identity
 if v.tug.Magnitude>.05 and not self:reduced() then
  local k=v.tug.Magnitude*.04
  strain=CFrame.Angles(math.sin(t0*31)*k,0,math.cos(t0*27)*k)
 end
 local hover=CALM[state] and not self:reduced() and math.sin(t0*math.pi*2*BOB_HZ+#v.key*1.7)*BOB or 0
 local cf=CFrame.new(v.pos+Vector3.yAxis*hover)
 if v.lean.Magnitude>1e-3 then cf*=CFrame.fromAxisAngle(v.lean.Unit,v.lean.Magnitude) end
 local pose=cf*strain*CFrame.Angles(0,v.yaw,0)*CFrame.Angles(v.pitch,0,v.bank)
 -- Naps: a sleepy sway, a physics drop and z's asleep, a hop awake; only
 -- the nap's beeps (not every errand's).
 v.held=false
 if Nap then
  Nap.observe(v,conf,Nap.ASLEEP[state] and state or 'Follow',t0,self.ctx.audio)
  if Nap.ASLEEP[state] or v.napView then pose,v.held=Nap.pose(v,conf,state,pose,logical,t0,dt,self.ctx.audio)
  elseif Nap.Moods and not self:reduced() then
   -- Its shell's own body and tricks (DroneMoods): calm while it keeps you
   -- company, steady on a station or a rope.
   pose=Nap.Moods.step(v,conf,state,pose,t0,dt,self.ctx.audio,CALM[state]==true and dropAt<=0 and not TIED[state],STEADY[state]==true)
  end
 end
 if v.held then return end
 -- (In a geode pull, Helpers H:geodeStep: straining on its rope like the crew.)
 local gems=self.ctx.gemNodes and self.ctx.gemNodes()
 if gems then pose=gems:dronePose(conf,pose) end
 -- Antics (owner, Dec 8, DroneAntics): a rare bump with a drone it touches;
 -- the vacuum drone often sneezes after a pile; a hop copying your jump from
 -- your fourth in a row; a whole cell under it pulls it down, heavy.
 local Antics=Nap and Nap.Antics
 if Antics then
  if v.anticWas=='Suck' and state~='Suck' then Antics.workEnded(v,v.kind=='Vacuum' and 'vacuum' or 'cube',t0) end
  v.anticWas=state
  local load=0
  if v.kind=='Seller' and (state=='Reel' or state=='Carry') then load=1
  elseif v.kind=='Vacuum' and (state=='Follow' or state=='Approach' or state=='Hook') then
   local owner=Players:GetPlayerByUserId(v.owner)
   local capacity=owner and tonumber(owner:GetAttribute('BackpackCapacity')) or 0
   if capacity>0 and capacity<1e8 and (conf:GetAttribute('Load') or 0)>=math.ceil(capacity/DRAWERS) then load=1 end
  end
  pose=Antics.pose(v,v.owner,pose,t0,dt,self.ctx.audio,{calm=CALM[state]==true and dropAt<=0 and not TIED[state],load=load,fx=self.fx,reduced=self:reduced()})
 end
 v.body.CFrame=pose
 -- (its paraglider over it, on its lines: the glide above)
 local g=v.glider
 if g and not g.stowed and Sky then
  if g.pose then Sky.posePara(g,CFrame.lookAt(pose.Position,pose.Position+g.pose.way),g.pose.swing,g.pose.open)
  else Sky.stowPara(g) end
 end
 if v.wedges then
  local frame=v.body.CFrame
  -- The puller's rectangle turns steadily, faster while it hauls.
  v.turn=(v.turn or 0)+dt*(2+8*v.taut)
  -- The twin's top half trails the body up and down on its spring; the
  -- vacuum's iris blades turn about their pivots as it opens.
  if v.twin then self:stepTwinTop(v,t0,dt) end
  -- (Each piece it swallows makes the blades gulp shut a little.)
  local iris=IRIS.open*(v.iris or 0)*(1-.18*(v.gulp or 0))
  for _,w in ipairs(v.wedges) do
   if w.spin then w.part.CFrame=frame*w.offset*CFrame.Angles(0,v.turn,0)
   elseif w.top then w.part.CFrame=frame*CFrame.new(0,v.topOff,0)*w.offset
   elseif w.pivot then w.part.CFrame=frame*w.pre*CFrame.new(w.pivot)*CFrame.Angles(0,iris,0)*CFrame.new(-w.pivot)*w.off
   else w.part.CFrame=frame*w.offset end
  end
 end
end
-- A vacuum drone's cone: the player vacuum's (DigVacuum.drawConeAt), from
-- the iris to the pile it sucks, eased in and out (VAC_CONE: the iris's
-- radius, the cone's half-angle, the furthest from the camera it is drawn
-- for someone else's drone), and the vacuum's hum, quieter.
local VAC_CONE={lip=.65,angle=math.rad(18),far=90}
function HV:stepVacuumCone(v: any,state: string,mine: boolean,dt: number)
 local Vac=self.ctx.dig and self.ctx.dig.VACUUM
 if not (v.cone and Vac) then return end
 local at=nil
 if state=='Suck' then
  local pile=v.conf:FindFirstChild('Pile')
  at=pile and pile.Value and pile.Value:IsA('BasePart') and pile.Value.Position or v.conf:GetAttribute('Target')
  if typeof(at)~='Vector3' or (at-v.mouth).Magnitude<1 then at=nil end
 end
 if at then v.coneAt=at end
 v.coneW=(v.coneW or 0)+((at and 1 or 0)-(v.coneW or 0))*math.min(1,dt*(at and 5 or 3))
 local camera=workspace.CurrentCamera
 local near=mine or (camera~=nil and (v.mouth-camera.CFrame.Position).Magnitude<VAC_CONE.far)
 local w=(near and v.coneAt) and v.coneW or 0
 if w<=.01 and not v.coneShown then return end
 local to=(v.coneAt or v.mouth-Vector3.yAxis*4)-v.mouth
 local aim=to.Magnitude>.1 and to.Unit or -Vector3.yAxis
 local power=.45+.55*(v.gulp or 0)
 Vac.drawConeAt(v.cone,v.mouth,aim,os.clock(),self:reduced(),w>.01 and w or 0,power,
  (v.coneAt or v.mouth).Y-1.2,math.max(3,to.Magnitude+1.5),VAC_CONE.lip,VAC_CONE.angle)
 v.coneShown=w>.01
 local audio=self.ctx.audio
 if audio and audio.setLoop then
  if w>.02 then audio:setLoop(v.hum,'vac_loop',v.mouth,w*(mine and .4 or .18),(1.08+.1*power)*(.7+.3*w))
  else audio:stopLoop(v.hum) end
 end
end
-- The twin's top half: where it wants to be (the gap open for what it
-- holds, v.gapOpen, plus its drift) above the body, followed on a spring in
-- the world's up and down, so it lags when the drone rises or drops and
-- settles with a little bob. v.topOff: its height over its resting place.
function HV:stepTwinTop(v: any,t0: number,dt: number)
 local y=v.body.Position.Y
 local want=(v.gapOpen or 0)+(self:reduced() and 0 or math.sin(t0*math.pi*2*TWIN.floatHz+#v.key*2.3)*TWIN.float)
 if not v.topY or self:reduced() then v.topY=y+want;v.topVel=0 end
 -- (Its clap, DroneMoods: the top half tossed up, to fall back onto the bottom.)
 if v.mood and v.mood.toss then v.topVel+=v.mood.toss;v.mood.toss=nil;v.tossed=true end
 local lag=TWIN.lag
 local left=math.min(dt,.1)
 while left>0 do
  local h=math.min(left,1/120);left-=h
  v.topVel+=((y+want-v.topY)*lag.w*lag.w-v.topVel*2*lag.z*lag.w)*h
  v.topY+=v.topVel*h
 end
 -- (Tossed, it may fly well clear before it comes down.)
 local over=v.tossed and 2.2 or lag.max
 if v.tossed and v.topY-y<want+.05 and v.topVel<0 then v.tossed=nil end
 local off=math.clamp(v.topY-y,want-lag.max,want+over)
 if off~=v.topY-y then v.topY=y+off;v.topVel=0 end
 v.topOff=off
end
-- The rope's top: the drone's underside (the puller's strut point, the
-- vacuumer's base).
function HV:anchor(v: any): Vector3
 if v.mouth then return v.mouth end
 if v.socket then
  local p=v.socket.part
  return p.CFrame:PointToWorldSpace(Vector3.new(-p.Size.X*.5,0,0))
 end
 return v.body.CFrame:PointToWorldSpace(Vector3.new(0,-v.height*.5,0))
end
-- A rope tied to a backpack: how taut it is (0 slack .. 1 hauling), and the
-- way it pulls the drone (flat), for the lean and your walk (stepHeft).
-- (Since Nov 29 the lines pull nothing: never taut, no tug, no lean.)
function HV:tension(v: any,_tip: Vector3?)
 v.taut=0;v.tug=v.tug:Lerp(Vector3.zero,.2)
end
-- A drawer of a player's pack (BagCells place k): its frame and outer face.
function HV:drawer(owner: Player?,slot: number): (CFrame?,Vector3?)
 local l=owner and self.lights[owner]
 local cf=l and l.drawerCF and l.drawerCF[math.clamp(slot,1,DRAWERS)]
 if not cf then
  local back=backOf(owner)
  return back and CFrame.new(back) or nil,back
 end
 return cf,cf:PointToWorldSpace(Vector3.new(0,0,DRAWER.Z*.5))
end
function HV:slotOf(_owner: Player?,conf: Configuration): number
 return tonumber(conf:GetAttribute('XferSlot')) or 1
end
-- Rope with its end held at `tip` (or free with the given length), and the
-- tool at its end, turned along it.
function HV:hang(v: any,tip: Vector3?,length: number?,dt: number)
 self:ropeOn(v,true)
 local top=self:anchor(v)
 if not v.ropeReset then v.ropeReset=true;v.rope:reset(top) end
 local end_=v.rope:step(top,tip,length or v.free,dt)
 local dir=v.rope:tipDir()
 local look=math.abs(dir.Y)>.99 and Vector3.new(0,0,-1) or Vector3.yAxis
 local cf=CFrame.lookAt(end_,end_+dir,look)
 if v.tool then v.tool.CFrame=cf end
 return end_
end
-- A rope (and what is on its end) only while it works (owner, Nov 26:
-- "remove those nasty ahh dangly bits ... the ropes should only appear when
-- they are active"). Hidden, it is pulled back to the drone, so it pays out
-- fresh the next time.
function HV:ropeOn(v: any,on: boolean)
 if not v.rope or on==(v.ropeShown==true) then return end
 v.ropeShown=on
 v.rope:show(on)
 if v.tool then v.tool.Transparency=on and 0 or 1 end
 if not on then v.ropeReset=nil end
end

------------------------------------------------------------------ lines
-- The rope flying out to a backpack drawer on a little arc (u 0..1).
local function glintGap(): number
 return LINE.glintMin-math.log(1-math.random()*.999)*LINE.glintMean
end
local function arc(top: Vector3,to: Vector3,u: number): Vector3
 local d=(to-top).Magnitude
 return top:Lerp(to,ease(u))+Vector3.yAxis*math.sin(u*math.pi)*math.min(2.5,d*.2)
end
-- A fishing line (LINE): a thin verlet rope, see-through, that now and then
-- glints along a short stretch, and flashes bright as it ties on and as it
-- lets go.
function HV:newLine(model: Instance): any
 local rope=Rope.new(model,{nodes=LINE.nodes,width=LINE.width,color=LINE.IN,name='Line',damp=.9,lightInfluence=0,emission=.6})
 rope:show(false)
 return {rope=rope,on=false,shown=false,glintNext=os.clock()+glintGap(),paint={}}
end
-- Each frame: the line's direction from the drone's published Line ('In',
-- 'Out' or ''), shot out to the knot on its owner's pack on a little arc,
-- hanging nearly straight while tied, reeled back when it lets go.
function HV:stepLine(v: any,dt: number)
 local L=v.line
 if not L then return end
 local now=os.clock()
 local dir=v.held and '' or (v.conf:GetAttribute('Line') or '')
 local owner=Players:GetPlayerByUserId(v.owner)
 local knot=dir~='' and backOf(owner) or nil
 local on=knot~=nil
 local top=self:anchor(v)
 local mine=self:mine(v)
 if on and (not L.on or L.dir~=dir) then
  L.on=true;L.dir=dir;L.at=now;L.flashAt=nil;L.offAt=nil;L.tied=false
  L.rope:reset(top)
  self:play('flag_swish',top,{level=mine and .3 or .1,pitch=2.1})
 elseif not on and L.on then
  L.on=false;L.offAt=now;L.flashAt=now
  if L.knot then self:play('jav_stick',L.knot,{level=mine and .3 or .1,pitch=2.3}) end
 end
 local tip
 if L.on then
  L.knot=knot
  local u=math.clamp((now-L.at)/HOOK,0,1)
  tip=arc(top,knot,u)
  if u>=1 and not L.tied then
   L.tied=true;L.flashAt=now
   self:play('jav_stick',knot,{level=mine and .45 or .15,pitch=2})
  end
 elseif L.offAt and L.knot and now-L.offAt<RELEASE then
  tip=L.knot:Lerp(top,ease((now-L.offAt)/RELEASE))
 end
 if not tip then
  if L.shown then L.shown=false;L.rope:show(false) end
  return
 end
 if not L.shown then L.shown=true;L.rope:show(true) end
 L.rope:step(top,tip,math.max(.3,(tip-top).Magnitude*1.03),dt)
 -- The look: its colour, a flash (ties on / lets go), now and then a glint
 -- running along a short stretch of it.
 self:paintLine(L,(L.dir=='Out') and LINE.OUT or LINE.IN,L.dir=='Out',now)
end
-- One line's paint for this frame: `color`, its flash (L.flashAt) and its
-- glints, which run from the drone to the far end (`back`: the other way).
function HV:paintLine(L: any,color: Color3,back: boolean,now: number)
 local reduced=self:reduced()
 local flash=L.flashAt and math.clamp(1-(now-L.flashAt)/LINE.flash,0,1) or 0
 if now>=L.glintNext then
  L.glintAt=now;L.glintNext=now+LINE.glintTime+glintGap()
 end
 local g=L.glintAt and (now-L.glintAt)/LINE.glintTime or 2
 local beams=L.rope.beams
 for i,b in ipairs(beams) do
  local u=(i-.5)/#beams
  local glint=0
  if g<1 and not reduced then
   -- (Node 1 is the drone, the last the far end.)
   local head=g*(1+2*LINE.glintSpan)-LINE.glintSpan
   local at=back and 1-head or head
   glint=math.max(0,1-math.abs(u-at)/LINE.glintSpan)
   glint=glint*glint*(3-2*glint)
  end
  local k=math.max(reduced and flash*.5 or flash,glint)
  local key=math.floor(k*20+.5)
  if L.paint[i]~=key or L.paintColor~=color then
   L.paint[i]=key
   b.Transparency=NumberSequence.new(0)
   b.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),k*.8))
   b.LightEmission=.6+.4*k
   local w=LINE.width+(LINE.flashWidth-LINE.width)*math.max(flash,glint*.6)
   b.Width0=w;b.Width1=w
  end
 end
 L.paintColor=color
end

------------------------------------------------------------------ beads
-- A lump running along a rope: t from `from` to `to` (0 the drone, 1 the
-- end) in `time` seconds.
function HV:bead(v: any,color: Color3,from: number,to: number,time: number,size: number?,neon: boolean?,done: (() -> ())?)
 if self:reduced() and not done then return end
 local b=part(self.fx,'Bead',Vector3.one*(size or .42),color,Enum.PartType.Ball)
 b.CastShadow=false
 if neon then b.Material=Enum.Material.Neon end
 table.insert(self.beads,{part=b,v=v,from=from,to=to,at=os.clock(),time=time,done=done})
end
function HV:stepBeads()
 local now=os.clock()
 for i=#self.beads,1,-1 do
  local b=self.beads[i]
  local u=(now-b.at)/b.time
  if u>=1 or not b.v.model.Parent then
   b.part:Destroy();table.remove(self.beads,i)
   if b.done and b.v.model.Parent then b.done() end
  elseif b.fall then
   local head=b.fall.head
   local to=head and head.Parent and head.Position+Vector3.yAxis*.8 or b.fall.from-Vector3.yAxis*3
   b.part.Position=b.fall.from:Lerp(to,u*u)
  else
   local t=b.from+(b.to-b.from)*u
   b.part.Position=b.v.rope:at(t)
  end
 end
end
-- A piece of a pile went in at a vacuum drone's iris: a gulp.
function HV:onHose(key: string,color: Color3,at: Vector3)
 for _,v in pairs(self.views) do
  if v.key==key then
   local now=os.clock()
   if now>=(v.gulpAt or 0) then
    v.gulpAt=now+.09
    local mine=self:mine(v)
    self:play('rubble_in',at,{pitch=1.35+math.random()*.1,level=mine and .45 or .2})
   end
   v.gulp=1
   return
  end
 end
end

------------------------------------------------------------------ kinds
-- The cell's size as it pops open from a drawer slab to a whole cell (k 0..1
-- of the way, with a springy overshoot), or closes back (reversed).
local function popSize(k: number): Vector3
 local s=1-math.exp(-7*k)*math.cos(15*k)
 return DRAWER:Lerp(Vector3.one*CELL,math.max(0,s))
end

function HV:stepVacuum(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local hoses=self.ctx.hoses
 local owner=Players:GetPlayerByUserId(v.owner)
 local mine=self:mine(v)
 v.gulp=math.max(0,(v.gulp or 0)-dt*5)
 -- The iris under it opens while it sucks or its rope is out (eased); the
 -- pieces of a pile fly into it.
 local open=(state=='Suck' or state=='Hook' or state=='Feed' or state=='Release'
  or (v.hoseUntil~=nil and os.clock()<v.hoseUntil)) and 1 or 0
 v.iris+=(open-v.iris)*math.min(1,dt*(open>v.iris and 6 or 4))
 v.mouth=v.body.CFrame*v.mouthAt.Position
 self:stepVacuumCone(v,state,mine,dt)
 local top=self:anchor(v)
 self:stepVacuumBar(v,serverNow,dt)
 -- (Its line to your pack is drawn by HV:stepLine.)
 if state=='Feed' and not v.tied then
  v.tied=true
 elseif state~='Feed' then v.tied=nil end
 self:tension(v,nil)
 if hoses then
  if state=='Suck' then hoses[v.key]={mouth=v.mouth};v.hoseUntil=os.clock()+1.5
  elseif v.hoseUntil and os.clock()<v.hoseUntil then hoses[v.key]={mouth=v.mouth}
  else hoses[v.key]=nil end
 end
 -- The cell it brings: under its mouth while it waits and flies to you,
 -- then it shrinks away down its line into the pack.
 local cell=v.cell
 local capacity=owner and tonumber(owner:GetAttribute('BackpackCapacity')) or 0
 local whole=capacity>0 and capacity<1e8 and (conf:GetAttribute('Load') or 0)>=math.ceil(capacity/DRAWERS)
 local color=conf:GetAttribute('LoadColor') or GREY
 local show=false
 local under=top-Vector3.yAxis*(CELL*.6)
 if state=='Feed' then
  -- Fed down the line: the cell under its mouth shrinks away as it goes.
  local u=self.ctx.cells and self.ctx.cells.progress(conf,serverNow) or math.clamp(phase/3.6,0,1)
  show=u<.98
  cell.Size=Vector3.one*CELL*math.max(.05,1-u)
  cell.CFrame=CFrame.new(under+Vector3.yAxis*CELL*.3*u)*CFrame.Angles(0,v.yaw,0)
 elseif whole and (state=='Follow' or state=='Approach' or state=='Hook') then
  show=true
  cell.Size=Vector3.one*CELL
  cell.CFrame=CFrame.new(under)*CFrame.Angles(0,v.yaw,0)
 end
 cell.Transparency=show and 0 or 1;cell.CastShadow=show
 if show then cell.Color=color end
 if state~=v.lastState then
  if state=='Release' and v.lastState=='Feed' then
   -- In: a click as it lands in the pack.
   local face=backOf(owner)
   self:play('gravel_clink',face or top,{level=mine and .8 or .25,pitch=.95})
   self:play('rubble_in',face or top,{level=mine and .6 or .2,pitch=.8})
  end
  v.lastState=state
 end
end

function HV:stepSeller(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local owner=Players:GetPlayerByUserId(v.owner)
 local mine=self:mine(v)
 local top=self:anchor(v)
 local cell=v.cell
 local hasCell=(conf:GetAttribute('Cell') or 0)>0
 local tied=nil
 if state=='Hook' or state=='Pull' then
  -- Its red line is tied to your pack (HV:stepLine); the cell grows under
  -- it as it comes out.
  self:ropeOn(v,false)
  local knot=backOf(owner)
  if knot then v.lastDrawer=CFrame.new(knot,top);v.lastColor=self:drawerColor(owner,1) end
  local u=state=='Pull' and self.ctx.cells and self.ctx.cells.progress(conf,serverNow) or 0
  if u>0 then
   cell.Transparency=0;cell.CastShadow=false
   cell.Color=v.lastColor or GREY
   cell.Size=Vector3.one*CELL*math.max(.05,u*.7)
   cell.CFrame=CFrame.new(top-Vector3.yAxis*(CELL*.6))*CFrame.Angles(0,v.yaw,0)
  else cell.Transparency=1 end
 elseif state=='Pop' or state=='Reel' or state=='Carry' or state=='Drop' then
  if not v.cellPos then
   -- Fully out of the pack: it pops open to a whole cell on the rope.
   v.cellPos=top-Vector3.yAxis*(CELL*.6);v.cellVel=Vector3.yAxis*2;v.cellRot=CFrame.Angles(0,v.yaw,0)
   v.cellLen=CELL_HANG;v.popAt=os.clock()
   cell.Color=conf:GetAttribute('CellColor') or v.lastColor or GREY
   self:play('gem_pop',v.cellPos,{level=mine and .9 or .3,pitch=1.15})
   if mine then self:play('rubble_in',v.cellPos,{level=.8,pitch=.85}) end
  end
  local want=CELL_HANG
  if state=='Pop' then want=v.cellLen
  elseif state=='Reel' then
   want=CELL_HANG+(v.cellLen-CELL_HANG)*(1-ease(phase/REEL))
  elseif state=='Drop' then
   local station=conf:GetAttribute('Station')
   if typeof(station)=='Vector3' then want=CELL_HANG+math.max(0,(top.Y-station.Y)-CELL_HANG-.8)*ease(phase/DROP) end
  end
  -- The cell is a weight on an elastic rope (the towed gem's rope): it
  -- swings, lags behind on turns and settles under the drone.
  local p,vel=v.cellPos,v.cellVel+Vector3.yAxis*-60*dt
  p+=vel*dt
  local d=p-top
  local m=d.Magnitude
  if m>want and m>1e-3 then
   local out=d/m
   local limit=want*1.35
   if m>limit then p=top+out*limit;m=limit end
   vel-=out*(m-want)*70*dt
   local away=vel:Dot(out)
   if away>0 then vel-=out*away*math.min(1,dt*6) end
  end
  vel*=math.exp(-dt*.8)
  v.cellPos,v.cellVel=p,vel
  local flatV=Vector3.new(vel.X,0,vel.Z)
  if flatV.Magnitude>.3 then v.cellRot=CFrame.fromAxisAngle(Vector3.yAxis:Cross(flatV.Unit),flatV.Magnitude*dt*.35)*v.cellRot end
  local k=math.clamp((os.clock()-(v.popAt or 0))/.5,0,1)
  cell.Size=Vector3.one*CELL*(.7+.3*(1-math.exp(-7*k)*math.cos(15*k)))
  cell.CFrame=CFrame.new(p)*v.cellRot
  cell.Transparency=0;cell.CastShadow=true
  self:hang(v,p+Vector3.yAxis*cell.Size.Y*.5,want,dt)
 elseif state=='Release' and v.lastTip then
  -- Let go (the bag was emptied under it): the line reels in (stepLine).
  self:ropeOn(v,false)
  cell.Transparency=1
 else
  -- Rope away; a cell let go at the counter falls in and pops.
  if v.cellPos and not hasCell then self:letGo(v,serverNow) end
  self:ropeOn(v,false)
  if not v.falling then cell.Transparency=1 end
 end
 self:tension(v,tied)
 if state~='Hook' and state~='Pull' then v.bit=nil end
 if state~='Hook' and state~='Pull' and state~='Release' then v.lastTip=nil end
 if state~='Pop' and state~='Reel' and state~='Carry' and state~='Drop' and not v.falling then v.cellPos=nil end
 self:stepFall(v)
 -- A sale: "+$N" over the counter.
 local sales=conf:GetAttribute('Sales') or 0
 if sales~=v.sales then
  local more=sales>v.sales
  v.sales=sales
  if more then
   local station=conf:GetAttribute('Station')
   local cash=conf:GetAttribute('SaleCash') or 0
   if typeof(station)=='Vector3' then self:saleText(station,cash,mine) end
  end
 end
end
-- The cell drops into the counter: a short fall, shrinking, then a pop.
function HV:letGo(v: any,serverNow: number)
 local station=v.conf:GetAttribute('Station')
 v.falling={from=v.cellPos,to=typeof(station)=='Vector3' and station or v.cellPos-Vector3.yAxis*3,at=os.clock(),rot=v.cellRot}
 v.cellPos=nil
end
function HV:stepFall(v: any)
 local f=v.falling
 if not f then return end
 local u=(os.clock()-f.at)/.3
 if u>=1 then
  v.falling=nil;v.cell.Transparency=1
  self:play('gem_pop',f.to,{level=self:mine(v) and .8 or .3,pitch=1.2})
  return
 end
 v.cell.Transparency=0
 v.cell.Size=Vector3.one*1.05*(1-.75*u*u)
 v.cell.CFrame=CFrame.new(f.from:Lerp(f.to,u*u))*f.rot*CFrame.Angles(u*3,u*2,0)
end
function HV:saleText(at: Vector3,cash: number,mine: boolean)
 self:play('sale_gem',at,{level=mine and .9 or .3,pitch=1.2+math.random()*.1})
 if not mine and (workspace.CurrentCamera.CFrame.Position-at).Magnitude>120 then return end
 local anchor=part(self.fx,'SaleAt',Vector3.one*.2,GREY);anchor.Transparency=1;anchor.Position=at+Vector3.yAxis*2.5
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(120,44);gui.AlwaysOnTop=true;gui.LightInfluence=0
 gui.MaxDistance=180;gui.Adornee=anchor;gui.Parent=anchor
 local chip=Instance.new('Frame');chip.BorderSizePixel=0;chip.AnchorPoint=Vector2.new(.5,.5);chip.Position=UDim2.fromScale(.5,.5)
 chip.Size=UDim2.fromOffset(0,40);chip.BackgroundColor3=Color3.fromRGB(255,206,96);chip.ClipsDescendants=true;chip.Parent=gui
 local mesh=self.ctx.mesh and self.ctx.mesh(chip,'gold')
 local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1);label.ZIndex=5
 label.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold);label.TextSize=22
 label.TextColor3=Color3.fromRGB(78,52,40);label.Text='+$'..tostring(cash);label.Parent=chip
 local width=24+#label.Text*12
 game:GetService('TweenService'):Create(chip,TweenInfo.new(.45,Enum.EasingStyle.Exponential),{Size=UDim2.fromOffset(width,40)}):Play()
 table.insert(self.texts,{anchor=anchor,gui=gui,chip=chip,label=label,mesh=mesh,at=os.clock(),from=anchor.Position})
end
function HV:stepTexts()
 local now=os.clock()
 for i=#self.texts,1,-1 do
  local t=self.texts[i]
  local u=(now-t.at)/1.6
  if u>=1 then t.anchor:Destroy();table.remove(self.texts,i)
  else
   t.anchor.Position=t.from+Vector3.yAxis*(2.2*(1-(1-u)^3))
   local fade=math.clamp((u-.7)/.3,0,1)
   t.chip.BackgroundTransparency=fade;t.label.TextTransparency=fade
   if t.mesh then t.mesh.ImageTransparency=fade end
  end
 end
end

-- A research drone: its vial fills as it studies, glows when done, and as it
-- drops an item a little copy of it falls from under the drone into its
-- owner's hands.
function HV:stepResearch(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local Items=self.ctx.items
 local kind=conf:GetAttribute('Source') or ''
 local item=Items and Items.ITEMS[kind]
 local color=item and Color3.fromRGB(item.color[1],item.color[2],item.color[3]) or GREY
 v.shown=(v.shown or 0)+((conf:GetAttribute('Research') or 0)-(v.shown or 0))*math.min(1,dt*4)
 local level=math.clamp(v.shown,0,1)
 local ready=v.state=='Ready' or v.state=='Drop'
 self:stepStudyBar(v,serverNow,dt,item and color or Color3.fromRGB(120,220,90))
 v.fill.Color=color
 v.fill.Transparency=item and (ready and .1*math.sin(os.clock()*8) or 0) or 1
 if v.twin then
  -- Held between the halves: the gap opens to fit the vial (closed with no
  -- formula in it), and the vial floats in the middle of the gap.
  local size=item and item.vial and Vector3.new(item.vial[1],item.vial[2],item.vial[3]) or Vector3.new(.9,.7,.9)
  v.gapOpen=item and math.max(0,size.Y+TWIN.margin-2*TWIN.rim) or 0
  local middle=v.body.CFrame*CFrame.new(0,TWIN.origin+(v.topOff or 0)*.5,0)
  v.glass.Size=size;v.glass.CFrame=middle
  v.glass.Transparency=item and .55 or 1
  local h=.05+(size.Y-.15)*level
  v.fill.Size=Vector3.new(size.X*.78,h,size.Z*.78)
  v.fill.CFrame=middle*CFrame.new(0,-size.Y*.5+.05+h*.5,0)
 else
  local h=.05+.55*level
  v.fill.Size=Vector3.new(.7,h,.7)
  v.fill.CFrame=v.body.CFrame*CFrame.new(0,v.vialY-.3+h*.5,0)
 end
 local drops=conf:GetAttribute('Drops') or 0
 if drops~=v.drops then
  if drops>v.drops and item then
   -- (The item itself falls to the ground from it: a loose item, ItemView.)
   local from=v.twin and v.glass.Position or v.body.Position-Vector3.yAxis*(v.height*.5+.4)
   self:play('crystal_release_tink',from,{level=self:mine(v) and .6 or .25,pitch=1.3})
  end
  v.drops=drops
 end
end
-- A research drone's thin bar over it (owner, Nov 29 later: it sucks its
-- meal out "EXANDING up a NEW thinner progress bar above that drone. as
-- soon as that bar is materialized, the rope detaches and the bar starts to
-- fill for the formulatng the thing it will give you"): it grows up out of
-- nothing as the meal comes down the line (Take), fills in the item's
-- colour as it studies, glows done (Ready), and shrinks away on the drop.
local STUDY={w=64,h=9}
-- (Nov 29 later still: "make the reseearch drone's ui yellow", and the
-- vacuumer gets the same bar: HV:stepVacuumBar.)
local GOLD=Color3.fromRGB(255,196,40)
function HV:stepStudyBar(v: any,serverNow: number,dt: number,_color: Color3)
 local state=v.state
 local grow
 if state=='Take' then grow=self.ctx.cells and self.ctx.cells.progress(v.conf,serverNow) or 0
 elseif state=='Study' or state=='Ready' then grow=1
 else grow=0 end
 local level=(state=='Study' or state=='Ready') and math.clamp(v.shown or 0,0,1) or 0
 local glow=state=='Ready' and not self:reduced() and (.5+.5*math.sin(os.clock()*8)) or 0
 -- Seconds left (owner, Nov 29: "add timers to the research thing. in
 -- seconds"): of the meal while it takes it, of the copy while it studies.
 local items=self.ctx.items
 local label=nil
 if state=='Take' then
  label=tostring(math.max(0,math.ceil((1-grow)*1.3)))..'s'
 elseif state=='Study' then
  local total=items and items.researchTime and items.researchTime(v.conf:GetAttribute('Source')) or items and items.RESEARCH or 30
  label=tostring(math.max(1,math.ceil((1-(tonumber(v.conf:GetAttribute('Research')) or 0))*total-.05)))..'s'
 elseif state=='Ready' then label='0s' end
 self:drawBar(v,grow,level,GOLD,glow,dt,label)
end
-- A vacuumer's bar: grows in as it starts filling its hopper, fills with
-- the rock it has sipped toward a whole cell, drains as it feeds the cell
-- down its line, and shrinks away empty.
local VAC_GREEN=Color3.fromRGB(64,226,120)
function HV:stepVacuumBar(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local owner=Players:GetPlayerByUserId(v.owner)
 local capacity=owner and tonumber(owner:GetAttribute('BackpackCapacity')) or 0
 local cell=capacity>0 and capacity<1e8 and math.ceil(capacity/DRAWERS) or 0
 local load=tonumber(conf:GetAttribute('Load')) or 0
 local level=cell>0 and math.clamp(load/cell,0,1) or 0
 if v.state=='Feed' then level=1-(self.ctx.cells and self.ctx.cells.progress(conf,serverNow) or 0) end
 local grow=(cell>0 and (load>0 or v.state=='Feed')) and 1 or 0
 v.shownLoad=(v.shownLoad or level)+(level-(v.shownLoad or level))*math.min(1,dt*8)
 self:drawBar(v,grow,v.shownLoad,VAC_GREEN,level>=1 and v.state~='Feed' and not self:reduced() and (.5+.5*math.sin(os.clock()*6)) or 0,dt)
end
function HV:drawBar(v: any,grow: number,level: number,color: Color3,glow: number,dt: number,label: string?)
 local state=v.state
 v.barGrow=(v.barGrow or 0)+(grow-(v.barGrow or 0))*math.min(1,dt*(grow>(v.barGrow or 0) and 14 or 8))
 if v.barGrow<.01 and grow==0 then
  if v.studyBar then v.studyBar.gui.Enabled=false end
  return
 end
 local b=v.studyBar
 if not b then
  local gui=Instance.new('BillboardGui');gui.Name='StudyBar';gui.Size=UDim2.fromOffset(STUDY.w+6,STUDY.h+26)
  gui.LightInfluence=0;gui.MaxDistance=90;gui.Adornee=v.body;gui.Parent=v.model
  local track=Instance.new('Frame');track.Name='Track';track.BorderSizePixel=0;track.BackgroundColor3=Color3.fromRGB(34,24,44)
  track.BackgroundTransparency=.3;track.AnchorPoint=Vector2.new(.5,1);track.Position=UDim2.new(.5,0,1,-3);track.Parent=gui
  local fill=Instance.new('Frame');fill.Name='Fill';fill.BorderSizePixel=0;fill.BackgroundColor3=Color3.new(1,1,1);fill.Size=UDim2.fromScale(0,1);fill.Parent=track
  local g=Instance.new('UIGradient');g.Rotation=90;g.Parent=fill
  -- (Seconds left, over the bar's middle.)
  local timer=Instance.new('TextLabel');timer.Name='Timer';timer.BackgroundTransparency=1;timer.AnchorPoint=Vector2.new(.5,0)
  timer.Position=UDim2.fromScale(.5,0);timer.Size=UDim2.new(1,0,0,18);timer.TextSize=16;timer.TextColor3=Color3.new(1,1,1)
  timer.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold);timer.Text='';timer.Parent=gui
  local ink=Instance.new('UIStroke');ink.Color=Color3.fromRGB(34,24,44);ink.Thickness=2;ink.LineJoinMode=Enum.LineJoinMode.Round;ink.Parent=timer
  b={gui=gui,track=track,fill=fill,gradient=g,timer=timer};v.studyBar=b
 end
 b.gui.Enabled=true
 b.gui.StudsOffsetWorldSpace=Vector3.yAxis*(v.height*.5+1.1)
 -- (It grows up from its foot, then fills.)
 b.track.Size=UDim2.fromOffset(STUDY.w,math.max(1,math.floor(STUDY.h*v.barGrow+.5)))
 b.fill.Size=UDim2.fromScale(math.clamp(level,0,1),1)
 local top=color:Lerp(Color3.new(1,1,1),.45+.4*glow)
 b.gradient.Color=ColorSequence.new(top,color)
 b.timer.Visible=label~=nil and v.barGrow>.6
 if label and b.timer.Text~=label then b.timer.Text=label end
end
function HV:stepCharger(v: any,serverNow: number,dt: number)
 local conf=v.conf
 local state=v.state
 local phase=serverNow-(conf:GetAttribute('PhaseAt') or serverNow)
 local hulls=self.ctx.hulls
 local hull=hulls and hulls[conf:GetAttribute('Sleeper') or '']
 local mine=self:mine(v)
 local top=self:anchor(v)
 local plugAt=hull and hull.Parent and (hull.Position+Vector3.yAxis*1.15) or nil
 if not plugAt then
  local at=conf:GetAttribute('Target')
  if typeof(at)=='Vector3' then plugAt=at+Vector3.yAxis*2.2 end
 end
 v.glow.Brightness=0
 if (state=='Plug' or state=='Charge') and plugAt then
  local u=state=='Plug' and math.clamp(phase/PLUG,0,1) or 1
  local d=(plugAt-top).Magnitude
  local tip=top:Lerp(plugAt,ease(u))+Vector3.yAxis*math.sin(u*math.pi)*math.min(2,d*.25)
  local length=state=='Charge' and d*1.18 or math.max(.5,(tip-top).Magnitude*1.06)
  self:hang(v,tip,length,dt)
  if state=='Charge' then
   if not v.plugged then
    v.plugged=true
    if v.cable then v.cable.flashAt=os.clock() end
    self:play('jav_stick',plugAt,{level=mine and .5 or .2,pitch=1.9})
    if self.ctx.audio and self.ctx.audio.beeps then self.ctx.audio:beeps(top,{{1.5,0},{2,.09}},.66,mine and .6 or .25) end
   end
   -- Charge runs down the cable in pulses, faster as the sleeper fills.
   local charge=conf:GetAttribute('Charge') or 0
   local now=os.clock()
   if now>=(v.pulseAt or 0) then
    v.pulseAt=now+.26-.1*charge
    self:bead(v,LINE.CHARGE,0,1,.28,.3,true)
   end
   v.glow.Brightness=.8+1.2*(.5+.5*math.sin(now*14))
  end
 elseif state=='Unplug' then
  local u=math.clamp(phase/UNPLUG,0,1)
  local from=v.lastPlug or top
  local tip=from:Lerp(top,ease(u))
  self:hang(v,tip,math.max(.3,(tip-top).Magnitude*1.05),dt)
  if v.plugged then
   v.plugged=nil
   if v.cable then v.cable.flashAt=os.clock() end
   self:play('flag_swish',from,{level=mine and .45 or .2,pitch=1.8})
  end
 else
  self:ropeOn(v,false)
  v.plugged=nil
 end
 if plugAt and state~='Unplug' then v.lastPlug=plugAt end
 if v.cable and v.ropeShown then self:paintLine(v.cable,LINE.CHARGE,false,os.clock()) end
end

------------------------------------------------------------------ backpack and light drone
-- Every player's backpack: a grey pack on the back, the bag's five cells as
-- drawers set into its back face, a round socket in its top for the light
-- drone.
function HV:buildPack(player: Player): any
 local folder=Instance.new('Folder');folder.Name='Pack_'..player.UserId;folder.Parent=self.fx
 local pack=part(folder,'Pack',Vector3.new(1.6,1.9,.7),PACK)
 local hole=part(folder,'Socket',Vector3.new(.04,.7,.7),HOLE,Enum.PartType.Cylinder)
 hole.CastShadow=false
 local squares={}
 for i=1,DRAWERS do
  local sq=part(folder,'Drawer',DRAWER,UNLIT)
  sq.CastShadow=false
  squares[i]=sq
 end
 local ball=part(folder,'LightDrone',Vector3.one*.62,GREY,Enum.PartType.Ball)
 ball.CastShadow=false
 local light=Instance.new('PointLight');light.Color=WARM;light.Range=22;light.Brightness=0;light.Shadows=false;light.Parent=ball
 return {folder=folder,pack=pack,hole=hole,squares=squares,ball=ball,light=light,docked=true,
  pos=nil,vel=Vector3.zero,k=0,on=false,seed=player.UserId%97,lit={},drawerCF={},
  cells=self.ctx.cells and self.ctx.cells.new() or nil}
end
-- A player's bag: units and capacity (yours with the pieces the server has
-- not counted yet, as the HUD shows it). Capacity 0: no squares to show.
function HV:bagUnits(player: Player): (number,number)
 local units=tonumber(player:GetAttribute('BackpackUnits')) or 0
 local capacity=tonumber(player:GetAttribute('BackpackCapacity')) or 0
 if capacity<=0 or capacity>=1e8 then return 0,0 end
 if player==self.me then
  local server=tonumber(player:GetAttribute('MA_RubbleUnits')) or 0
  local mine=tonumber(player:GetAttribute('MA_RubbleMine')) or server
  units+=math.max(0,mine-server)
 end
 return math.clamp(units,0,capacity),capacity
end
-- A drawer's lit colour (the HUD's pastel spectrum, bottom to top).
function HV:drawerColor(player: Player?,slot: number): Color3
 local spectrum=self.ctx.spectrum
 return spectrum and spectrum((math.clamp(slot,1,DRAWERS)-1)/(DRAWERS-1)) or WARM
end
function HV:stepLights(now: number,dt: number,serverNow: number)
 local dark=self.ctx.darkness and self.ctx.darkness() or 0
 local camera=workspace.CurrentCamera
 local spectrum=self.ctx.spectrum
 local reduced=self:reduced()
 local seen={}
 for _,player in ipairs(Players:GetPlayers()) do
  local character=player.Character
  local torso=character and (character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso'))
  local root=rootOf(player)
  local far=root and camera and player~=self.me and (root.Position-camera.CFrame.Position).Magnitude>260
  if not (torso and torso:IsA('BasePart') and root) or far then continue end
  seen[player]=true
  local l=self.lights[player]
  if not l then l=self:buildPack(player);self.lights[player]=l end
  -- The pack rides on the back of the torso.
  local depth=torso.Size.Z*.5+.35
  local packCF=torso.CFrame*CFrame.new(0,-.05,depth)
  -- (Hidden with your own character in first person.)
  local hidden=torso.LocalTransparencyModifier>.9
  l.pack.CFrame=packCF
  l.pack.LocalTransparencyModifier=hidden and 1 or 0
  local top=packCF*CFrame.new(0,.95+.01,.02)
  l.hole.CFrame=top*CFrame.Angles(0,0,math.pi/2)
  l.hole.LocalTransparencyModifier=hidden and 1 or 0
  -- The drawers, bottom up (BagCells, as the HUD): whole cells lit, the
  -- one filling lit as far as it is, a coming one a dark gap until it
  -- slides in, a going one sliding out (the grabber's rope is on it); each
  -- on the tracker's springs, so they drop into a gap with a jiggle.
  local units,capacity=self:bagUnits(player)
  local items=nil
  if l.cells then
   local confs={}
   for _,v in pairs(self.views) do if v.owner==player.UserId then table.insert(confs,v.conf) end end
   items=l.cells:step(units,math.max(1,capacity),confs,serverNow,now,dt,reduced)
  end
  for i,sq in ipairs(l.squares) do
   local item=items and items[i] or {kind='empty',fill=0,cell=i}
   local st=l.cells and l.cells.st[i] or {off=0,vel=0,scale=1}
   -- (The HUD's segments, as drawers: one with a line out slides out a
   -- little, one with a line in sits proud and glows green as it fills.)
   local slide=math.abs(st.off)*.18
   local cf=packCF*CFrame.new(0,-.68+(i-1)*DRAWER_PITCH,.35-DRAWER.Z*.5+.07+slide)
   l.drawerCF[i]=cf
   sq.CFrame=cf
   local scale=math.max(.05,st.scale)
   sq.Size=Vector3.new(DRAWER.X*scale,DRAWER.Y*scale,DRAWER.Z)
   local lit=self:drawerColor(player,i)
   local color
   if item.line=='out' then color=lit:Lerp(LINE.OUT,.6)
   elseif item.line=='in' then color=UNLIT:Lerp(LINE.IN,.3+.6*(item.lineP or 0))
   elseif item.kind=='full' then color=lit
   elseif item.kind=='part' then color=UNLIT:Lerp(lit,item.fill*.85)
   else color=UNLIT end
   if item.kind=='full' and not l.lit[i] then l.lit[i]=now elseif item.kind~='full' then l.lit[i]=nil end
   local flash=l.lit[i] and math.clamp(1-(now-l.lit[i])/.35,0,1) or 0
   sq.Color=color:Lerp(Color3.new(1,1,1),flash*.7)
   sq.Material=(item.kind=='full' and dark>.3) and Enum.Material.Neon or Enum.Material.SmoothPlastic
   sq.LocalTransparencyModifier=(hidden or capacity<=0) and 1 or 0
  end
  -- The light drone: in its socket by day; out and lit when it gets dark.
  local socket=top.Position
  local want=l.on and dark>.05 or (not l.on and dark>.12)
  if want~=l.on then
   self:switchLight(l,want,socket,top.UpVector,now)
   if want and player==self.me and self.ctx.audio and self.ctx.audio.beeps then
    self.ctx.audio:beeps(socket,{{1.5,0},{2,.08},{2.5,.16}},.7,.4)
   end
  end
  -- Out: above and to the side, behind your shoulder.
  local goal=root.CFrame:PointToWorldSpace(Vector3.new(2.3,3.3,.7))+Vector3.yAxis*math.sin(now*1.6+l.seed)*.18
  local k,docked=self:flyLight(l,socket,goal,dt,now,reduced)
  if docked and player==self.me then self:play('gravel_clink',socket,{level=.35,pitch=1.6}) end
  self:paintLight(l,k,1.7)
  l.ball.Position=l.pos
  l.ball.LocalTransparencyModifier=(hidden and l.docked) and 1 or 0
 end
 for player,l in pairs(self.lights) do
  if not seen[player] then l.folder:Destroy();self.lights[player]=nil end
 end
end

-- One light drone, wherever it lives (on every backpack, on every lamp post
-- around the hub): the same ball, the same socket, the same dusk. Docked in
-- its socket by day; switched on it leaves the socket, stays dark .3 s,
-- flickers irregularly for .6 s and settles lit, then hangs at its goal on a
-- slow soft spring; switched off it heads home and drops in. Returns the glow
-- (0..1) and true on the frame it docks.
function HV:switchLight(l: any,on: boolean,socket: Vector3,up: Vector3,now: number)
 l.on=on;l.switchAt=now
 if on then l.docked=false;l.pos=socket;l.vel=up*9 end
end
function HV:flyLight(l: any,socket: Vector3,goal: Vector3,dt: number,now: number,reduced: boolean): (number,boolean)
 local docked=false
 if l.docked then
  l.pos=socket;l.vel=Vector3.zero
 else
  local target=l.on and goal or socket
  local w,z=l.on and 3.6 or 6,l.on and .74 or 1
  local acc=(target-l.pos)*w*w-l.vel*2*z*w
  l.vel+=acc*dt;l.pos+=l.vel*dt
  if (target-l.pos).Magnitude>30 then l.pos=target;l.vel=Vector3.zero end
  if not l.on and (socket-l.pos).Magnitude<.18 then l.docked=true;docked=true;l.pos=socket end
 end
 l.k+=((l.on and 1 or 0)-l.k)*math.min(1,dt*(l.on and 2.2 or 3))
 local k=l.k
 if l.on and l.switchAt and now-l.switchAt<.9 and not reduced then
  -- It rises dark, then flickers on: irregular blinks that settle.
  local t=now-l.switchAt
  if t<.3 then k=0
  else
   local blink=math.floor((t-.3)*22)
   k=(blink%3==0 or blink%5==1) and .9 or .08
  end
 end
 return k,docked
end
function HV:paintLight(l: any,k: number,brightness: number)
 if math.abs(k-(l.painted or -1))<.01 then return end
 l.painted=k
 l.ball.Material=k>.05 and Enum.Material.Neon or Enum.Material.SmoothPlastic
 l.ball.Color=GREY:Lerp(WARM,k)
 l.light.Brightness=brightness*k;l.light.Enabled=k>.02
end

-- The lamp posts around the hub hold light drones too (owner, Nov 26: the
-- hub lamps become light-drone balls in sockets that rise and flicker on at
-- dusk, like yours). The balls and sockets are authored in the map
-- (Map.LampDrones, tools/studio_lamp_drones.lua; each Ball has the attribute
-- LampDrone). At dusk each one wakes on its own small delay from where it
-- stands, so dusk walks around the hub, rises out of its post, flickers on
-- and hovers over it; at dawn it drops back in with a click. The cap under it
-- no longer glows itself (WeatherView stepLamps skips a cap marked
-- MA_DroneLamp).
HV.LAMP={HOVER=1.55,BOB=.12,RANGE=20,BRIGHT=1.25,HEAR=60}
function HV:scanLamps(): boolean
 local root=workspace:FindFirstChild('MiningAway')
 local map=root and root:FindFirstChild('Map')
 local folder=map and map:FindFirstChild('LampDrones')
 if not folder then return false end
 local caps={}
 for _,d in ipairs(map:GetDescendants()) do
  if d:IsA('BasePart') and d:GetAttribute('CozyLamp') then table.insert(caps,d) end
 end
 local lamps={}
 for _,ball in ipairs(folder:GetDescendants()) do
  if ball:IsA('BasePart') and ball:GetAttribute('LampDrone')==true then
   local at=ball.Position
   -- The cap it sits in stops glowing on its own (this client only).
   for _,cap in ipairs(caps) do
    local flat=Vector3.new(cap.Position.X-at.X,0,cap.Position.Z-at.Z)
    if flat.Magnitude<.5 and at.Y>cap.Position.Y then cap:SetAttribute('MA_DroneLamp',true) end
   end
   -- The same stable 0..1 from its place as WeatherView's lamps.
   local h=(math.floor(at.X*7.31+at.Z*3.17)%97)/96
   local light=Instance.new('PointLight');light.Name='LampGlow';light.Color=WARM;light.Range=HV.LAMP.RANGE
   light.Brightness=0;light.Shadows=false;light.Enabled=false;light.Parent=ball
   table.insert(lamps,{ball=ball,light=light,socket=at,delay=.16*h,seed=h*6.283,
    pos=at,vel=Vector3.zero,k=0,on=false,docked=true,color=ball.Color,material=ball.Material})
  end
 end
 self.lamps=lamps
 return #lamps>0
end
function HV:stepLamps(now: number,dt: number)
 if not self.lamps then
  if now<(self.lampScanAt or 0) then return end
  self.lampScanAt=now+3
  if not self:scanLamps() then self.lamps=nil;return end
  self.lampQuietAt=now+2 -- (no chorus of beeps on joining at night)
 end
 local dark=self.ctx.darkness and self.ctx.darkness() or 0
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 local reduced=self:reduced()
 local audio=self.ctx.audio
 for _,l in ipairs(self.lamps) do
  if not l.ball.Parent then continue end
  local line=.08+l.delay
  local want=l.on and dark>line-.02 or (not l.on and dark>line+.02)
  local near=eye~=nil and (l.socket-eye).Magnitude<HV.LAMP.HEAR
  if want~=l.on then
   self:switchLight(l,want,l.socket,Vector3.yAxis,now)
   if want and near and now>=(self.lampQuietAt or 0) and audio and audio.beeps then audio:beeps(l.socket,{{1.5,0},{2,.08},{2.5,.16}},.62,.22) end
  end
  if l.docked and not l.on and (l.painted or 0)<=0 then continue end -- asleep
  local goal=l.socket+Vector3.yAxis*(HV.LAMP.HOVER+math.sin(now*1.3+l.seed)*HV.LAMP.BOB)
  local k,docked=self:flyLight(l,l.socket,goal,dt,now,reduced)
  if docked and near then self:play('gravel_clink',l.socket,{level=.22,pitch=1.5}) end
  l.ball.Position=l.pos
  self:paintLight(l,k,HV.LAMP.BRIGHT)
  if l.docked and not l.on and k<.02 then
   -- Home: exactly as authored.
   l.ball.Color=l.color;l.ball.Material=l.material;l.light.Enabled=false;l.painted=0
  end
 end
end

------------------------------------------------------------------ step
function HV:update()
 local now=os.clock()
 local dt=math.clamp(now-(self.at or now),0,1/20);self.at=now
 if now>=self.scanAt then self.scanAt=now+.5;self:scan() end
 local serverNow=workspace:GetServerTimeNow()
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 -- (The packs first: the ropes tie to their drawers.)
 self:stepLights(now,dt,serverNow)
 for _,v in pairs(self.views) do
  if self:stepDead(v,dt) then continue end
  self:move(v,serverNow,dt)
  -- Its rope into a geode its owner pulls (GeodeRope, from GeodeRope/GeodeWait).
  local gems=self.ctx.gemNodes and self.ctx.gemNodes()
  if gems and v.body and not v.held then gems:droneBeam(v.conf,v.body.Position,v.view or v.model) end
  if v.pos and eye and (v.pos-eye).Magnitude>420 then continue end
  v.state=v.conf:GetAttribute('State') or 'Follow'
  if v.held then
   -- Asleep on the ground under physics: nothing of it moves but the cube.
   self:ropeOn(v,false)
   if v.cell and not v.falling then v.cell.Transparency=1 end
   if v.cone and v.coneShown then v.coneAt=nil;v.coneW=0;self:stepVacuumCone(v,'Sleep',false,0) end
   if self.ctx.hoses then self.ctx.hoses[v.key]=nil end
  elseif v.kind=='Vacuum' then self:stepVacuum(v,serverNow,dt)
  elseif v.kind=='Seller' then self:stepSeller(v,serverNow,dt)
  elseif v.kind=='Research' then self:stepResearch(v,serverNow,dt)
  elseif v.kind=='Bare' then
  else self:stepCharger(v,serverNow,dt) end
  self:stepLine(v,dt)
  -- Its status (DroneStatus, as the crew's): low battery, a nap's charge.
  if self.ctx.status and v.pos then
   pcall(self.ctx.status,v,v.conf,v.state,v.kind,true,serverNow,self:reduced(),false)
  end
 end
 self:stepBeads()
 self:stepTexts()
 self:stepLamps(now,dt)
end
-- An automation drone's hull by its key (its printer's hologram, SkyStation.holoSource).
function HV:hullOf(key: string): Instance?
 for _,v in pairs(self.views) do if v.key==key then return v.view end end
 return nil
end
-- Dead with its player (Helpers H:kill; owner, Dec 8: "your dones should
-- also fall to the ground to signify you need to reprint"): the drone is
-- taken out of the world and a dark wreck of it drops from where it was and
-- lies there (SkyStation.wreck) until it is paid for at the kiosk (PrintAt)
-- or alive again; then the wreck lifts off and the drone comes back. True
-- while it is dead (nothing else of it runs).
function HV:stepDead(v: any,dt: number): boolean
 local Sky=self.ctx.sky
 local dead=v.conf:GetAttribute('State')=='Dead'
 local paid=(tonumber(v.conf:GetAttribute('PrintAt')) or 0)>0
 if v.wreck and (not dead or (paid and os.clock()-v.wreck.born>1.5)) then Sky.clearWreck(v.wreck);v.wreck=nil end
 if not dead then
  if v.model.Parent==nil then v.model.Parent=self.fx end
  v.aliveSeen=true
  return false
 end
 if v.model.Parent~=nil then
  if v.aliveSeen and not paid and Sky then v.wreck=Sky.wreck(self.fx,v.view or v.model,false,self.ctx.audio) end
  v.aliveSeen=false
  self:ropeOn(v,false)
  if v.cone and v.coneShown then v.coneAt=nil;v.coneW=0;self:stepVacuumCone(v,'Sleep',false,0) end
  if self.ctx.hoses then self.ctx.hoses[v.key]=nil end
  if v.glider then v.glider.model:Destroy();v.glider=nil end
  v.taut=0 -- (no rope pulls on your walk: HV:stepHeft)
  v.model.Parent=nil
 end
 if v.wreck then Sky.stepWreck(v.wreck,dt) end
 return true
end
-- A taut rope on your backpack slows your walk (owner, Nov 26: "walking
-- around pulls the drones so make sure the drones feel hefty. this can be
-- achieved by slowing wakling speed if the line is taut"). Eased, and taken
-- off and given back as a difference, like the other walk changes.
function HV:stepHeft(dt: number)
 local taut=0
 for _,v in pairs(self.views) do
  if self:mine(v) and v.taut>taut then taut=v.taut end
 end
 self.heft=(self.heft or 0)+(taut-(self.heft or 0))*math.min(1,dt*6)
 local character=self.me and self.me.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if self.heftHumanoid and self.heftHumanoid~=humanoid then self.heftSlow=nil;self.heftHumanoid=nil end
 local want=math.floor(self.heft*HEFT*2+.5)/2
 local have=self.heftSlow or 0
 if humanoid then want=math.min(want,math.max(0,humanoid.WalkSpeed+have-6)) end
 if humanoid and want~=have then
  humanoid.WalkSpeed=humanoid.WalkSpeed-want+have
  self.heftSlow=want>0 and want or nil;self.heftHumanoid=want>0 and humanoid or nil
 end
end

function HV:destroy()
 local humanoid=self.heftHumanoid
 if humanoid and self.heftSlow and humanoid.Parent then humanoid.WalkSpeed+=self.heftSlow end
 for _,v in pairs(self.views) do self:drop(v) end
 self.views={}
 self.fx:Destroy()
end

return HV
