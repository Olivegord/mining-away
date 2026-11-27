-- Draws the artifacts (Artifacts) on this client. The server owns each one
-- as an invisible anchored block in workspace.Artifacts; here the artifact
-- is built round it:
--
--  * The core: a 12-sided white pillar. Each face shows its own 85 px window
--    of one painted strip (tools/draw_artifact_core.py, CORE), so the
--    labyrinth runs on round the pillar without a seam. The strip is drawn
--    unlit and a little over-bright, so the core glows; a Neon cylinder just
--    inside it gives the ends their white light.
--  * The shell: dark charcoal blocks in six rows round the core, each a
--    curved run of one to three steps, some reaching into the next row (the
--    L and T pieces), every one solid stone with an engraved line inset
--    along its edges. Made from the artifact's Seed, so no two are the same.
--  * God rays: the core's light shines out through the gaps in the shell
--    as soft pale shafts (crossed Beams, bright at the core, fading out). Owner, Nov 27: the pale wedges in the picture are light from
--    the glowing middle, not see-through stones.
--
-- Buried it sits still in the rock (the core's light faintly through any
-- gap you have dug). Freed (Free/FreeAt/From) it rises out of the pit over
-- Artifacts.SETTLE, then hovers, turning, its shell breathing out and in.
-- Taken (TakenBy/TakenAt) it flies to whoever took it and is gone.
local Artifacts=require('./Artifacts')
local V={};V.__index=V
V.Artifacts=Artifacts
V.CORE='rbxassetid://94433306686814' -- assets/artifact/ids.json
V.STRIP=Vector2.new(1020,800) -- the painted strip
V.FACES=12
V.ROWS=6
V.STEPS=12 -- shell blocks round a row
V.DARK=Color3.fromRGB(22,22,25) -- reads as black (owner, Nov 27)
V.RAY=Color3.fromRGB(226,226,255)
V.RAY_CHANCE=.6 -- share of shell gaps a shaft of light comes out of
V.LINE=Color3.fromRGB(54,54,58) -- a neutral carved line, a step lighter than the stone, never blue
V.GLOW=Color3.fromRGB(206,206,255)
V.FAR=320 -- studs: farther ones are not animated

local Players=game:GetService('Players')
local RunService=game:GetService('RunService')

local function block(parent,name,size,color,material)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Size=size;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p:SetAttribute('NoStuds',true)
 p.Parent=parent
 return p
end

-- The engraved line on a shell block's outer face: along its top and bottom
-- and, where its run starts or ends, down that side.
local function engrave(part,left,right)
 local gui=Instance.new('SurfaceGui');gui.Name='Engraving';gui.Face=Enum.NormalId.Front
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=60;gui.LightInfluence=1
 gui.MaxDistance=160;gui.Parent=part
 local inset,thick=8,2
 local function line(pos,size)
  local f=Instance.new('Frame');f.BorderSizePixel=0;f.BackgroundColor3=V.LINE;f.Position=pos;f.Size=size;f.Parent=gui
 end
 line(UDim2.new(0,left and inset or 0,0,inset),UDim2.new(1,-(left and inset or 0)-(right and inset or 0),0,thick))
 line(UDim2.new(0,left and inset or 0,1,-inset-thick),UDim2.new(1,-(left and inset or 0)-(right and inset or 0),0,thick))
 if left then line(UDim2.new(0,inset,0,inset),UDim2.new(0,thick,1,-2*inset)) end
 if right then line(UDim2.new(1,-inset-thick,0,inset),UDim2.new(0,thick,1,-2*inset)) end
end

-- Build one artifact (a Model) from its seed at `cf` (the core's centre,
-- upright). Returns the model and its moving parts: {part, offset (from the
-- pivot), out (unit, the radial way it breathes), phase}.
function V.build(seed,cf,parent)
 local A=Artifacts
 local rng=Random.new(seed)
 local model=Instance.new('Model');model.Name='Artifact'
 local H,R=A.HEIGHT,A.RADIUS
 local apothem=R*math.cos(math.pi/V.FACES)
 local faceW=2*R*math.sin(math.pi/V.FACES)
 local glow=block(model,'Glow',Vector3.new(H*.995,apothem*2*.97,apothem*2*.97),Color3.fromRGB(244,243,255))
 glow.Shape=Enum.PartType.Cylinder
 glow.CFrame=cf*CFrame.Angles(0,0,math.pi/2)
 glow.PivotOffset=CFrame.Angles(0,0,-math.pi/2) -- the model's pivot is `cf`, upright
 model.PrimaryPart=glow
 local light=Instance.new('PointLight');light.Name='Light';light.Color=V.GLOW;light.Range=11;light.Brightness=.35;light.Shadows=true;light.Parent=glow
 local slice=V.STRIP.X/V.FACES
 for i=0,V.FACES-1 do
  -- Face i+1 sits to the viewer's right of face i (Front is -Z, its gui
  -- runs toward -X), so the strip's windows go left to right round it.
  local face=block(model,'CoreFace',Vector3.new(faceW*1.03,H,.04),Color3.new(1,1,1))
  face.Transparency=1
  face.CFrame=cf*CFrame.Angles(0,i*2*math.pi/V.FACES,0)*CFrame.new(0,0,-apothem)
  local gui=Instance.new('SurfaceGui');gui.Name='Core';gui.Face=Enum.NormalId.Front;gui.LightInfluence=.3;gui.Brightness=1.25
  gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;gui.CanvasSize=Vector2.new(slice,V.STRIP.Y);gui.MaxDistance=400;gui.Parent=face
  local image=Instance.new('ImageLabel');image.Name='Maze';image.BackgroundTransparency=1;image.BorderSizePixel=0
  image.Size=UDim2.fromScale(1,1);image.Image=V.CORE;image.ImageRectOffset=Vector2.new(i*slice,0);image.ImageRectSize=Vector2.new(slice,V.STRIP.Y)
  image.Parent=gui
 end
 -- The shell: rows of runs round the core. `taken[row][step]` marks a
 -- place already filled (by a run or a piece reaching from the next row).
 local moving={}
 -- Barrel profile (owner, Nov 27: "biggest and furthest in the middle of
 -- the cylinder, and smaller and closer on the edges"): each row's bulge
 -- (0 at the ends .. 1 in the middle) sets how far out it sits, how deep
 -- and how tall its blocks are.
 local S=A.SHELL
 local span=H*1.04
 local gap=.14
 local stepA=2*math.pi/V.STEPS
 local rows={}
 local total=0
 for row=1,V.ROWS do
  local bulge=math.sin(math.pi*(row-.5)/V.ROWS)
  local r={bulge=bulge,weight=.55+.75*bulge}
  r.inner=S.inner-.1+.62*bulge -- the ends hug the core, the middle stands off
  r.depth=.28+.42*bulge
  r.outer=r.inner+r.depth
  r.width=2*r.outer*math.tan(stepA/2)+.01
  rows[row]=r;total+=r.weight
 end
 local y=-span/2
 for _,r in ipairs(rows) do
  local h=(span-gap*(V.ROWS-1))*r.weight/total
  r.y0=y;r.y1=y+h;r.h=h;r.mid=y+h/2
  y+=h+gap
 end
 local taken={}
 for row=1,V.ROWS do taken[row]={} end
 for row=1,V.ROWS do
  local stagger=(row%2)*.5
  local step=rng:NextInteger(0,V.STEPS-1)
  local walked=0
  while walked<V.STEPS do
   local len=math.min(rng:NextInteger(1,3),V.STEPS-walked)
   -- About two runs in five are left open so the core shows through.
   if rng:NextNumber()<.62 then
    local color=V.DARK:Lerp(Color3.fromRGB(36,36,40),rng:NextNumber())
    local push=rng:NextNumber()*.14 -- loose: each run sits a little out
    local lift=(rng:NextNumber()*2-1)*.05
    local phase=rng:NextNumber()*math.pi*2
    -- One block of some runs reaches up or down into the next row.
    local reach=len>=1 and rng:NextNumber()<.38 and rng:NextInteger(1,len) or nil
    local dir=rng:NextNumber()<.5 and -1 or 1
    for k=1,len do
     local s=(step+k-1)%V.STEPS
     if not taken[row][s] then
      taken[row][s]=true
      local R=rows[row]
      local y0,y1=R.y0,R.y1
      local other=row+dir
      local tall=k==reach and other>=1 and other<=V.ROWS and not taken[other][s]
      if tall then
       taken[other][s]=true
       y0=math.min(y0,rows[other].y0);y1=math.max(y1,rows[other].y1)
      end
      local a=(s+stagger)*stepA
      local mid=R.inner+R.depth/2+push
      local offset=CFrame.new(0,(y0+y1)/2+lift,0)*CFrame.Angles(0,a,0)*CFrame.new(0,0,-mid)
      local part=block(model,'Shell',Vector3.new(R.width,y1-y0,R.depth),color)
      part.CFrame=cf*offset
      engrave(part,k==1 or tall,k==len or tall)
      table.insert(moving,{part=part,offset=offset,out=Vector3.new(-math.sin(a),0,-math.cos(a)),phase=phase})
     end
    end
   end
   step=(step+len)%V.STEPS
   walked+=len
   -- A one-step gap after most runs.
   if rng:NextNumber()<.7 and walked<V.STEPS then step=(step+1)%V.STEPS;walked+=1 end
  end
 end
 -- God rays out of the gaps: one shaft for each open place (a share of
 -- them), from the core's face out past the shell, widening and fading.
 local fade=NumberSequence.new({NumberSequenceKeypoint.new(0,.62),NumberSequenceKeypoint.new(.4,.82),NumberSequenceKeypoint.new(1,1)})
 for row=1,V.ROWS do
  local stagger=(row%2)*.5
  for s=0,V.STEPS-1 do
   if not taken[row][s] and rng:NextNumber()<V.RAY_CHANCE then
    local a=(s+stagger)*stepA
    local R=rows[row]
    local y=R.mid
    local inner=R.inner
    local length=R.outer+.5+rng:NextNumber()*1.1
    -- Two crossed shafts fixed in the world (one flat, one upright), not
    -- facing the camera: a camera-facing ribbon pointed at you smears over
    -- the stones beside its gap, these stay inside it from every side.
    local base=cf*CFrame.Angles(0,a,0) -- -Z is out of the gap
    local width=math.min(R.h,R.width)
    for k=0,1 do
     local turn=CFrame.Angles(0,0,k*math.pi/2)
     local a0=Instance.new('Attachment');a0.Name='RayFrom';a0.Parent=glow
     a0.WorldCFrame=base*CFrame.new(0,y,-inner)*turn
     local a1=Instance.new('Attachment');a1.Name='RayTo';a1.Parent=glow
     a1.WorldCFrame=base*CFrame.new(0,y,-length)*turn
     local ray=Instance.new('Beam');ray.Name='GodRay';ray.Attachment0=a0;ray.Attachment1=a1
     ray.FaceCamera=false;ray.Segments=1;ray.LightEmission=1;ray.LightInfluence=0;ray.Brightness=1.1
     ray.Color=ColorSequence.new(V.RAY);ray.Transparency=fade
     ray.Width0=width*.55;ray.Width1=width*(.8+rng:NextNumber()*.3)
     ray.Parent=glow
    end
   end
  end
 end
 model.Parent=parent
 return model,moving
end

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end

-- ctx: parent (folder for the models), audio (Soundscape, optional),
-- reduced (fn: reduced motion, optional).
function V.start(ctx)
 local self=setmetatable({ctx=ctx,records={}},V)
 local folder=workspace:WaitForChild('Artifacts',120)
 if not folder then return self end
 local holder=Instance.new('Folder');holder.Name='ArtifactFX';holder.Parent=ctx.parent or workspace
 local function add(part)
  if not part:IsA('BasePart') or self.records[part] then return end
  local seed=part:GetAttribute('Seed') or 1
  local model,moving=V.build(seed,part.CFrame,holder)
  self.records[part]={part=part,model=model,moving=moving,seed=seed}
 end
 local function remove(part)
  local r=self.records[part]
  if r then r.model:Destroy();self.records[part]=nil end
 end
 for _,c in ipairs(folder:GetChildren()) do add(c) end
 folder.ChildAdded:Connect(add)
 folder.ChildRemoved:Connect(remove)
 local bulkParts,bulkFrames={},{}
 RunService.RenderStepped:Connect(function()
  local t=workspace:GetServerTimeNow()
  local cam=workspace.CurrentCamera
  local eye=cam and cam.CFrame.Position or Vector3.zero
  local still=ctx.reduced and ctx.reduced()
  table.clear(bulkParts);table.clear(bulkFrames)
  for part,r in pairs(self.records) do
   if not part.Parent then continue end
   local free=part:GetAttribute('Free')
   local takenAt=part:GetAttribute('TakenAt') or 0
   local home=part.CFrame
   -- Buried it never moves: placed once. Free and far away, it waits.
   if not free then
    if not r.placed then r.placed=true;r.model:PivotTo(home) end
    continue
   end
   if (home.Position-eye).Magnitude>V.FAR and takenAt==0 then continue end
   local pivot=home
   local breathe=0
   if free then
    local freeAt=part:GetAttribute('FreeAt') or t
    local from=part:GetAttribute('From') or home.Position
    if not r.wasFree then
     r.wasFree=true
     r.model.Glow.Light.Brightness=1.6
     if ctx.audio then pcall(function() ctx.audio:play('gem_reveal',from,{level=.7,pitch=.82}) end) end
    end
    local rise=ease((t-freeAt)/Artifacts.SETTLE)
    local turn=still and 0 or (t-freeAt)*.45
    local bob=still and 0 or math.sin((t-freeAt)*1.6)*.22*rise
    local at=from:Lerp(home.Position,rise)+Vector3.new(0,bob,0)
    pivot=CFrame.new(at)*home.Rotation*CFrame.Angles(0,turn,0)
    breathe=still and 0 or rise
    if takenAt>0 then
     if not r.wasTaken then
      r.wasTaken=true
      if ctx.audio then pcall(function() ctx.audio:play('gem_reveal',at,{level=.9,pitch=1.25}) end) end
     end
     local who=Players:GetPlayerByUserId(part:GetAttribute('TakenBy') or 0)
     local root=who and who.Character and who.Character:FindFirstChild('HumanoidRootPart')
     local k=ease((t-takenAt)/.55)
     if root then pivot=CFrame.new(at:Lerp(root.Position,k))*pivot.Rotation*CFrame.Angles(0,k*6,0) end
     local scale=math.max(.05,1-k*.95)
     if r.scale~=scale then r.scale=scale;r.model:ScaleTo(scale) end
     -- (ScaleTo moves the parts itself; draw this frame as scaled.)
     r.model:PivotTo(pivot)
     continue
    end
   end
   r.model:PivotTo(pivot)
   if breathe>0 then
    for _,m in ipairs(r.moving) do
     local out=.07+.07*math.sin(t*1.3+m.phase)
     table.insert(bulkParts,m.part)
     table.insert(bulkFrames,pivot*m.offset+pivot:VectorToWorldSpace(m.out)*out*breathe)
    end
   end
  end
  if #bulkParts>0 then workspace:BulkMoveTo(bulkParts,bulkFrames,Enum.BulkMoveMode.FireCFrameChanged) end
 end)
 return self
end

return V
