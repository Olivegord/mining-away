--!strict
-- Fog over the ground you have not reached yet (owner, Nov 27: "we want a way
-- to make sure that players dont stumble into areas early or get confused by
-- large structures they cant even mine yet. i think fog is teh best solution,
-- but roblox has no way to do distant fog in select spots. so we have to sort
-- of fake it ... make it so that only up to ruby is shown first for testing";
-- then "it should be a LOT more foggy dude, you can still see too much. also
-- large structures should be a little visible, raising intrigue").
--
-- Roblox fog (Lighting.Fog*, Atmosphere) is one setting for the whole world,
-- so the fog here is faked on this client with three pieces:
--  1. Curtains. The frontier is where the first biome past SHOWN_ORE starts,
--     traced round the hub (one radius per angle, following the real biome
--     cells and their wobble). Along it stand rings of tall flat panels, each
--     a SurfaceGui gradient in the sky's haze colour. Together they are solid
--     at the ground and thin with height (PROFILE: the opacity of all the
--     rings together at each height), so the far ground and anything low is
--     gone, while the upper part of a tall landmark shows through as a pale
--     ghost. The panels only draw on the side facing the hub: walking back
--     out you see your way home through them.
--  2. Sheets. Flat mist strips lie over the fogged ground (radial, fading
--     in from the frontier), so looking down from high up or across from
--     close by still shows only mist.
--  3. A shell round the camera. Past the frontier (walked in anyway) a ring
--     of panels follows the camera and thickens with depth.
-- Cost (owner, Nov 27: "fog system is laggy"): every panel is a see-through
-- SurfaceGui, and looking out from the hub each ring is another full-screen
-- layer of transparency to sort and blend. The first build stood eight rings
-- of 64 and ~6 bands of sheets (~900 panels, 8+ layers deep); now two rings
-- (a thin front for the soft edge, a thick back) and two sheet bands (the
-- fade, then one solid strip out to the field's edge): ~260 panels, 2-3 deep.
-- The camera shell only moves when the camera does.
-- Client only; nothing is sent, the server and the dig are unchanged.
-- Fog.setShown(ore) moves the frontier (for unlocking by progress later).
local RunService=game:GetService('RunService')
local Lighting=game:GetService('Lighting')

local Fog={}
Fog.ENABLED=true
-- The last ore whose ground is shown: 1 Amber, 2 Ruby, 3 Quartz, 4 Violet,
-- 5 Diamond (DigCube.BIOMES ore). Plain ground (grass, the hub) is never fogged.
Fog.SHOWN_ORE=2 -- for testing: up to Ruby (Quartz, Violet and Diamond fogged)
Fog.SEGMENTS=64 -- panels per ring
Fog.FINE=5 -- frontier samples per panel (the panel sits at the nearest of them)
Fog.STEP=6 -- studs between samples outward when tracing the frontier
Fog.RINGS={-30,90} -- studs past the frontier
-- each ring's share of the fog: thin in front, thick behind (a soft edge, not a wall)
Fog.WEIGHTS={.4,1}
Fog.HEIGHT=520 -- every curtain panel (with a little wobble)
-- {height above the ground, opacity of all the rings together}: solid low,
-- a ghost of whatever stands taller.
Fog.PROFILE={{0,.9995},{22,.997},{55,.9},{110,.78},{200,.66},{340,.48},{520,0}}
Fog.SHEET={segments=64,lift=1.5,most=1,from=-50,full=70,reach=1500}
Fog.SHELL={radius=26,count=14,height=160,start=-10,full=90,most=.97}
Fog.TINT=.3 -- how far the haze colour is lifted toward white
Fog.RECOLOR=2 -- seconds between colour checks
Fog.PPS=.25 -- SurfaceGui pixels per stud (the gradient is smooth anyway)

type Panel={part:Part,frame:Frame,gradient:UIGradient}

local D: any=nil
local root: Instance?=nil
local panels: {Panel}={} -- curtains and sheets
local shell: {Panel}={}
local frontier: {number}={} -- radius per fine sample
local color=Color3.fromRGB(214,232,242)
local conn: RBXScriptConnection?=nil
local last=0

local function fogColor(): Color3
 local air=Lighting:FindFirstChildOfClass('Atmosphere')
 local c=air and air.Color or Lighting.FogColor
 return c:Lerp(Color3.new(1,1,1),Fog.TINT)
end

-- Is the ground at x,z past what is shown?
function Fog.locked(x: number,z: number): boolean
 if not D or not D.BIOME_SEEDS then return false end
 local s=D.biomeAt(x,z)
 local b=D.BIOMES[s[3]]
 return b~=nil and b.ore~=nil and b.ore>Fog.SHOWN_ORE
end

-- One radius per fine angle: the first locked ground out from the hub (the
-- field's edge when there is none).
local function trace()
 frontier={}
 local n=Fog.SEGMENTS*Fog.FINE
 local H=D.GROUND_HALF
 for i=0,n-1 do
  local a=i/n*math.pi*2
  local c,s=math.cos(a),math.sin(a)
  local edge=H/math.max(math.abs(c),math.abs(s))
  local r=D.HUB_GROUND_R or 0
  local found=edge
  while r<edge do
   if Fog.locked(c*r,s*r) then found=r;break end
   r+=Fog.STEP
  end
  frontier[i+1]=found
  if i%48==47 then task.wait() end
 end
end

-- The frontier radius at angle a (between samples, the nearer of the two).
function Fog.radiusAt(a: number): number
 local n=#frontier
 if n==0 then return math.huge end
 local f=(a%(math.pi*2))/(math.pi*2)*n
 local i=math.floor(f)
 return math.min(frontier[i%n+1],frontier[(i+1)%n+1])
end

-- How far x,z is past the frontier (negative: before it).
function Fog.depth(x: number,z: number): number
 return math.sqrt(x*x+z*z)-Fog.radiusAt(math.atan2(z,x))
end

local function panel(parent: Instance,seq: NumberSequence,rotation: number): Panel
 local p=Instance.new('Part')
 p.Name='Fog';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Transparency=1;p.Size=Vector3.new(1,1,.2)
 local gui=Instance.new('SurfaceGui')
 gui.Face=Enum.NormalId.Front;gui.LightInfluence=0;gui.Brightness=1
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=Fog.PPS
 local f=Instance.new('Frame')
 f.Size=UDim2.fromScale(1,1);f.BorderSizePixel=0;f.BackgroundColor3=color;f.BackgroundTransparency=0
 local g=Instance.new('UIGradient')
 g.Rotation=rotation;g.Transparency=seq
 g.Parent=f;f.Parent=gui;gui.Adornee=p;gui.Parent=p
 p.Parent=parent
 return {part=p,frame=f,gradient=g}
end

-- One ring's transparency at each height, so all the rings together give
-- PROFILE (ring k lets through t^(w_k/sum w) of what the whole should).
-- Keypoint 0 is the panel's top (Rotation 90).
local function curtainSequence(height: number,ring: number): NumberSequence
 local total=0
 for _,w in ipairs(Fog.WEIGHTS) do total+=w end
 local n=total/(Fog.WEIGHTS[ring] or 1)
 local keys={}
 local P=Fog.PROFILE
 for k=#P,1,-1 do
  local h,o=P[k][1],P[k][2]
  local t=math.clamp(1-math.min(h,height)/height,0,1)
  local through=(1-o)^(1/n)
  if #keys==0 or t>keys[#keys].Time+.001 then
   table.insert(keys,NumberSequenceKeypoint.new(#keys==0 and 0 or t,math.clamp(through,0,1)))
  end
 end
 keys[#keys]=NumberSequenceKeypoint.new(1,keys[#keys].Value)
 return NumberSequence.new(keys)
end

local function clearPanels()
 for _,pn in ipairs(panels) do pn.part:Destroy() end
 panels={}
end

local function buildCurtains()
 local n=Fog.SEGMENTS
 for li,off in ipairs(Fog.RINGS) do
  local pts: {Vector3}={}
  for i=0,n-1 do
   -- the nearest frontier over this panel's own stretch, so no fogged
   -- ground pokes out in front of it
   local r=math.huge
   for k=-Fog.FINE,Fog.FINE do r=math.min(r,frontier[((i*Fog.FINE+k)%#frontier)+1]) end
   r=math.max(r+off,(D.HUB_GROUND_R or 0)+20)
   local a=i/n*math.pi*2
   pts[i+1]=Vector3.new(math.cos(a)*r,0,math.sin(a)*r)
  end
  for i=1,n do
   local a,b=pts[i],pts[i%n+1]
   local height=Fog.HEIGHT*(1+.12*math.noise(i*.37,li*3.1,.5))
   local mid=(a+b)/2
   local along=b-a
   local side=Vector3.new(along.Z,0,-along.X).Unit
   if side:Dot(-mid)<0 then side=-side end -- the drawn face toward the hub
   local center=Vector3.new(mid.X,D.GROUND-4+height/2,mid.Z)
   local pn=panel(root :: Instance,curtainSequence(height,li),90)
   pn.part.Size=Vector3.new(along.Magnitude,height,.2)
   pn.part.CFrame=CFrame.lookAt(center,center+side)
   table.insert(panels,pn)
  end
  task.wait()
 end
end

-- Flat mist over the fogged ground, drawn face up: per angle, strips running
-- out from the frontier (the first fades in, the rest solid) to past the
-- field's corners. Each strip is a part looking up whose up vector points
-- away from the hub, so its canvas top is the outer end (Rotation 90:
-- keypoint 0 there). Neighbours are cut wide enough for their outer ends to
-- meet; the overlap toward the hub is where the mist is thinnest or solid.
local function buildSheets()
 local S=Fog.SHEET
 local n=S.segments
 local stepA=math.pi*2/n
 local function alpha(depth: number): number
  return math.clamp((depth-S.from)/(S.full-S.from),0,1)*S.most
 end
 for i=0,n-1 do
  local a=i*stepA
  local u=Vector3.new(math.cos(a),0,math.sin(a))
  local r=math.huge
  for k=-1,1 do r=math.min(r,Fog.radiusAt(a+k*stepA*.5)) end
  local edges={r+S.from,r+S.full,math.max(S.reach,r+S.full+1)}
  for k=1,#edges-1 do
   local ra,rb=edges[k],edges[k+1]
   local seq=NumberSequence.new({NumberSequenceKeypoint.new(0,1-alpha(rb-r)),NumberSequenceKeypoint.new(1,1-alpha(ra-r))})
   local pn=panel(root :: Instance,seq,90)
   local center=u*((ra+rb)/2)+Vector3.new(0,D.GROUND+S.lift,0)
   pn.part.Size=Vector3.new(2*rb*math.tan(stepA/2)+1,rb-ra,.2)
   pn.part.CFrame=CFrame.lookAt(center,center+Vector3.yAxis,u)
   table.insert(panels,pn)
  end
  if i%8==7 then task.wait() end
 end
end

local function buildShell()
 local S=Fog.SHELL
 local seq=NumberSequence.new({ -- even, only the top and bottom edges soft
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,0),NumberSequenceKeypoint.new(.85,0),NumberSequenceKeypoint.new(1,.6),
 })
 for _=1,S.count do
  local pn=panel(root :: Instance,seq,90)
  pn.part.Parent=nil
  table.insert(shell,pn)
 end
end

local shellAt: Vector3?=nil
local shellAmount=-1
local function placeShell(cam: Vector3,amount: number)
 local S=Fog.SHELL
 if amount<=.01 and shellAmount<=.01 then return end
 if shellAt and (cam-shellAt).Magnitude<.25 and math.abs(amount-shellAmount)<.01 then return end
 shellAt=cam;shellAmount=amount
 for i,pn in ipairs(shell) do
  if amount<=.01 then pn.part.Parent=nil;continue end
  local a0,a1=(i-1)/S.count*math.pi*2,i/S.count*math.pi*2
  local a=cam+Vector3.new(math.cos(a0)*S.radius,0,math.sin(a0)*S.radius)
  local b=cam+Vector3.new(math.cos(a1)*S.radius,0,math.sin(a1)*S.radius)
  local mid=(a+b)/2
  local along=b-a
  local side=Vector3.new(along.Z,0,-along.X).Unit
  if side:Dot(cam-mid)<0 then side=-side end
  local center=Vector3.new(mid.X,cam.Y,mid.Z)
  pn.part.Size=Vector3.new(along.Magnitude+1,S.height,.2)
  pn.part.CFrame=CFrame.lookAt(center,center+side)
  pn.frame.BackgroundTransparency=1-amount
  if pn.part.Parent~=root then pn.part.Parent=root end
 end
end

local function step()
 local cam=workspace.CurrentCamera
 if not cam then return end
 local p=cam.CFrame.Position
 local S=Fog.SHELL
 placeShell(p,math.clamp((Fog.depth(p.X,p.Z)-S.start)/(S.full-S.start),0,1)*S.most)
 if os.clock()-last>Fog.RECOLOR then
  last=os.clock()
  local c=fogColor()
  if c~=color then
   color=c
   for _,pn in ipairs(panels) do pn.frame.BackgroundColor3=c end
   for _,pn in ipairs(shell) do pn.frame.BackgroundColor3=c end
  end
 end
end

local function build()
 clearPanels()
 trace()
 buildCurtains()
 buildSheets()
end

-- Show ground up to `ore` (re-traces the frontier and rebuilds).
function Fog.setShown(ore: number)
 Fog.SHOWN_ORE=ore
 if not D or not root then return end
 build()
end

-- ctx: dig (DigCube, its biomes already made); parent (optional, default a
-- FogFrontier folder in workspace); preview (true: build only, no camera
-- shell or per-frame step, for a look in Edit). Yields while building.
function Fog.start(ctx: any)
 if not Fog.ENABLED then return end
 D=ctx.dig
 if not D or not D.BIOME_SEEDS then return end
 if root then (root :: Instance):Destroy() end
 local folder=Instance.new('Folder');folder.Name='FogFrontier';folder.Parent=ctx.parent or workspace
 root=folder
 color=fogColor()
 panels={};shell={}
 build()
 if ctx.preview then return end
 buildShell()
 if conn then conn:Disconnect() end
 conn=RunService.RenderStepped:Connect(step)
end

return Fog
