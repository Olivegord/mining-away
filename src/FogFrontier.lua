--!strict
-- Fog over the ground you have not reached yet (owner, Nov 27: "we want a way
-- to make sure that players dont stumble into areas early or get confused by
-- large structures they cant even mine yet. i think fog is teh best solution,
-- but roblox has no way to do distant fog in select spots. so we have to sort
-- of fake it ... make it so that only up to ruby is shown first for testing").
--
-- Roblox fog (Lighting.Fog*, Atmosphere) is one setting for the whole world,
-- so the fog here is faked on this client with three pieces:
--  1. Curtains. The frontier is where the first biome past SHOWN_ORE starts,
--     traced round the hub (one radius per angle, following the real biome
--     cells and their wobble). Along it stand LAYERS rings of tall flat
--     panels, each a SurfaceGui gradient in the sky's haze colour: thick at
--     the ground, fading to nothing at the top, so from the open ground the
--     far field reads as a bank of mist on the horizon, not a wall. The
--     panels only draw on the side facing the hub: walking back out you see
--     your way home through them.
--  2. A shell round the camera. Past the frontier (walked in anyway) a ring
--     of the same panels follows the camera and thickens with depth: deep in
--     you see only mist.
--  3. Hidden scenery. Landmarks (Map.Landmarks) and ore spires (OreSpires)
--     standing past the frontier are made invisible on this client (parts
--     LocalTransparencyModifier 1; lights, particles, beams and guis off), so
--     no tall structure shows over the mist.
-- Client only; nothing is sent, the server and the dig are unchanged.
-- Fog.setShown(ore) moves the frontier (for unlocking by progress later).
local RunService=game:GetService('RunService')
local Lighting=game:GetService('Lighting')

local Fog={}
Fog.ENABLED=true
-- The last ore whose ground is shown: 1 Amber, 2 Ruby, 3 Quartz, 4 Violet,
-- 5 Diamond (DigCube.BIOMES ore). Plain ground (grass, the hub) is never fogged.
Fog.SHOWN_ORE=2 -- for testing: up to Ruby (Quartz, Violet and Diamond fogged)
Fog.SEGMENTS=96 -- panels per ring
Fog.FINE=4 -- frontier samples per panel (the panel sits at the nearest of them)
Fog.STEP=6 -- studs between samples outward when tracing the frontier
-- off: studs past the frontier; height; bottom: opacity at the ground.
Fog.LAYERS={
 {off=-14,height=140,bottom=.42},
 {off=16,height=200,bottom=.5},
 {off=55,height=260,bottom=.6},
 {off=110,height=330,bottom=.75},
 {off=190,height=420,bottom=.95},
}
Fog.FADE_AT=.4 -- share of the height (from the ground) that stays near full
Fog.SHELL={radius=26,count=14,height=140,start=-10,full=110,most=.94}
Fog.TINT=.25 -- how far the haze colour is lifted toward white
Fog.SCAN=2 -- seconds between scenery checks and colour updates
Fog.PPS=.25 -- SurfaceGui pixels per stud (the gradient is smooth anyway)

type Panel={part:Part,frame:Frame}

local D: any=nil
local root: Folder?=nil
local curtains: {Panel}={}
local shell: {Panel}={}
local frontier: {number}={} -- radius per fine sample
local hidden: {[Instance]:{[Instance]:any}}={}
local scanned: {Instance}={}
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

local function panel(parent: Instance,bottom: number,even: boolean?): Panel
 local p=Instance.new('Part')
 p.Name='Fog';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Transparency=1;p.Size=Vector3.new(1,1,.2)
 local gui=Instance.new('SurfaceGui')
 gui.Face=Enum.NormalId.Front;gui.LightInfluence=0;gui.Brightness=1
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=Fog.PPS
 gui.ClipsDescendants=true;gui.ZOffset=0
 local f=Instance.new('Frame')
 f.Size=UDim2.fromScale(1,1);f.BorderSizePixel=0;f.BackgroundColor3=color;f.BackgroundTransparency=0
 local g=Instance.new('UIGradient')
 g.Rotation=90 -- keypoint 0 at the top
 local mid=bottom+(1-bottom)*.25
 g.Transparency=even and NumberSequence.new({ -- the shell: even, only its top and bottom edges soft
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,bottom),NumberSequenceKeypoint.new(.85,bottom),NumberSequenceKeypoint.new(1,.6),
 }) or NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),
  NumberSequenceKeypoint.new(.3,1-(1-bottom)*.35),
  NumberSequenceKeypoint.new(1-Fog.FADE_AT,mid),
  NumberSequenceKeypoint.new(1,bottom),
 })
 g.Parent=f;f.Parent=gui;gui.Adornee=p;gui.Parent=p
 p.Parent=parent
 return {part=p,frame=f}
end

-- Stand a panel between two ground points, its drawn face toward `toward`.
local function place(pn: Panel,a: Vector3,b: Vector3,height: number,toward: Vector3)
 local mid=(a+b)/2
 local along=b-a
 local len=along.Magnitude+1
 local center=Vector3.new(mid.X,D.GROUND-4+height/2,mid.Z)
 local flat=Vector3.new(toward.X-mid.X,0,toward.Z-mid.Z)
 local side=Vector3.new(along.Z,0,-along.X).Unit
 if side:Dot(flat)<0 then side=-side end
 pn.part.Size=Vector3.new(len,height,.2)
 pn.part.CFrame=CFrame.lookAt(center,center+side) -- Front (the drawn face) toward the hub
end

local function buildCurtains()
 for _,pn in ipairs(curtains) do pn.part:Destroy() end
 curtains={}
 if not root then return end
 local n=Fog.SEGMENTS
 for li,layer in ipairs(Fog.LAYERS) do
  local pts: {Vector3}={}
  for i=0,n-1 do
   -- the nearest frontier over this panel's own stretch, so no locked
   -- ground pokes out in front of it
   local r=math.huge
   for k=-Fog.FINE,Fog.FINE do r=math.min(r,frontier[((i*Fog.FINE+k)%#frontier)+1]) end
   r+=layer.off
   local a=i/n*math.pi*2
   pts[i+1]=Vector3.new(math.cos(a)*r,0,math.sin(a)*r)
  end
  for i=1,n do
   local a,b=pts[i],pts[i%n+1]
   local wob=1+.14*math.noise(i*.37,li*3.1,.5)
   local pn=panel(root :: Folder,layer.bottom)
   place(pn,a,b,layer.height*wob,Vector3.zero)
   table.insert(curtains,pn)
  end
  task.wait()
 end
end

local function buildShell()
 if not root then return end
 local S=Fog.SHELL
 for _=1,S.count do table.insert(shell,panel(root :: Folder,0,true)) end
end

local function placeShell(cam: Vector3,amount: number)
 local S=Fog.SHELL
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
  pn.part.Parent=root
 end
end

-- Scenery past the frontier: invisible here (and back when shown again).
local function hide(m: Instance)
 if hidden[m] then return end
 local saved={}
 for _,d in ipairs(m:GetDescendants()) do
  if d:IsA('BasePart') then saved[d]=d.LocalTransparencyModifier;d.LocalTransparencyModifier=1
  elseif d:IsA('Light') or d:IsA('ParticleEmitter') or d:IsA('Beam') or d:IsA('Trail')
   or d:IsA('SurfaceGui') or d:IsA('BillboardGui') or d:IsA('Decal') then
   if d:IsA('Decal') then saved[d]=d.LocalTransparencyModifier;d.LocalTransparencyModifier=1
   else saved[d]=(d :: any).Enabled;(d :: any).Enabled=false end
  end
 end
 hidden[m]=saved
end
local function unhide(m: Instance)
 local saved=hidden[m]
 if not saved then return end
 for d,v in pairs(saved) do
  if d.Parent then
   if d:IsA('BasePart') or d:IsA('Decal') then (d :: any).LocalTransparencyModifier=v else (d :: any).Enabled=v end
  end
 end
 hidden[m]=nil
end
local function scan()
 for _,folder in ipairs(scanned) do
  if not folder.Parent then continue end
  for _,m in ipairs(folder:GetChildren()) do
   if not m:IsA('Model') then continue end
   -- by the biome it stands in (a landmark or spire sits in its biome's middle)
   local p=m:GetPivot().Position
   if Fog.locked(p.X,p.Z) then hide(m) else unhide(m) end
  end
 end
end

local function step()
 local cam=workspace.CurrentCamera
 if not cam then return end
 local p=cam.CFrame.Position
 local S=Fog.SHELL
 local d=Fog.depth(p.X,p.Z)
 placeShell(p,math.clamp((d-S.start)/(S.full-S.start),0,1)*S.most)
 if os.clock()-last>Fog.SCAN then
  last=os.clock()
  local c=fogColor()
  if c~=color then
   color=c
   for _,pn in ipairs(curtains) do pn.frame.BackgroundColor3=c end
   for _,pn in ipairs(shell) do pn.frame.BackgroundColor3=c end
  end
  scan()
 end
end

-- Show ground up to `ore` (re-traces the frontier and the curtains).
function Fog.setShown(ore: number)
 Fog.SHOWN_ORE=ore
 if not D then return end
 trace()
 buildCurtains()
 last=0
end

-- ctx: dig (DigCube, its biomes already made), map (MiningAway.Map).
-- Yields while building; run it in its own thread.
function Fog.start(ctx: any)
 if not Fog.ENABLED then return end
 D=ctx.dig
 if not D or not D.BIOME_SEEDS then return end
 if root then root:Destroy() end
 local folder=Instance.new('Folder');folder.Name='FogFrontier';folder.Parent=workspace
 root=folder
 color=fogColor()
 trace()
 buildCurtains()
 buildShell()
 scanned={}
 local marks=ctx.map and ctx.map:FindFirstChild('Landmarks')
 if marks then table.insert(scanned,marks) end
 task.spawn(function()
  local spires=workspace:WaitForChild('OreSpires',120)
  if spires then table.insert(scanned,spires) end
 end)
 if conn then conn:Disconnect() end
 conn=RunService.RenderStepped:Connect(step)
end

return Fog
