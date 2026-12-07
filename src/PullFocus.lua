-- The pull's focus (owner, Nov 28 latest: "make the player "focused" when
-- pulling an ore. make everything else fade to black for a second and then
-- its just the rock and you and the drones ... everything else is like super
-- greyed out and darkened and really in the bg"; then, of the first try,
-- which relit the world: "the focus mode is terrible and looks laggy and is
-- not instant. find a better solution (could be completely client side) that
-- looks much better and still focuses completely").
--
-- All on screen; the lighting is never touched (this place lights on a voxel
-- grid, so relighting was slow and lights that moved never showed):
--  * the world goes grey at once (a ColorCorrection on the camera,
--    saturation -1) and a dark veil covers it: black for a moment, then
--    settling so the world just shows behind, grey and dark;
--  * over the veil a full-screen ViewportFrame, seen through the same camera,
--    draws copies of you, your drones and the rock, every frame exactly
--    where the real ones are (copied after the camera has moved), and the
--    ropes as glowing lines. They are the only things in colour, in front
--    and whole (the rock even inside its pit), from the first frame.
--  * a drone that has given its clover keeps a green outline round its own
--    mesh (owner: "make the drone outline an ACTUAL MESH OUTLINE with a
--    highlight"). Roblox's Highlight does not draw inside a ViewportFrame,
--    so it is made the way a highlight's outline is: a second ViewportFrame
--    behind draws each outlined copy again, every part grown by a few pixels'
--    worth (the same number of pixels at any distance) in flat colour; the
--    copy in front covers all but the rim. As a clover is given the drone's
--    rim and the rock's flash gold and thicker.
-- It ends with the yank: the veil lifts and the world floods back as the rock
-- flies. Part of GemNodeView (PullFocus(GV) adds the methods; GeodeGame
-- drives it).
return function(GV)
 local Players=game:GetService('Players')
 local RunService=game:GetService('RunService')
 local TweenService=game:GetService('TweenService')
 local DARK=Color3.fromRGB(10,9,18)
 local WHITE=Color3.new(1,1,1)
 local LEAF=Color3.fromRGB(214,146,18) -- a drone that has given its star, luck gold (deep: flat colour draws light in a ViewportFrame; was clover green until Dec 6)
 local GOLD=Color3.fromRGB(255,206,72) -- the flash as a clover is given
 local RIM=3 -- the outline, in pixels
 local ROPE_YOU=Color3.fromRGB(255,228,168)
 local ROPE_CREW=Color3.fromRGB(150,255,190)
 local HOOK=Color3.fromRGB(70,66,64)
 local VEIL=.22 -- the veil's transparency once settled: the world just shows, grey and dark
 local T={BLACK=.1,HOLD=.42,IN=.22,SETTLE=1,OUT=.32}
 local NAME='PullFocus'
 -- What a copy does not need (it is only drawn, never run or simulated).
 local function unwanted(d)
  return d:IsA('LuaSourceContainer') or d:IsA('Sound') or d:IsA('ParticleEmitter') or d:IsA('Beam') or d:IsA('Trail')
   or d:IsA('Light') or d:IsA('Highlight') or d:IsA('BillboardGui') or d:IsA('SurfaceGui') or d:IsA('JointInstance')
   or d:IsA('WeldConstraint') or d:IsA('Constraint') or d:IsA('AnimationConstraint') or d:IsA('ProximityPrompt')
   or d:IsA('ClickDetector') or d:IsA('Animator') or d:IsA('Fire') or d:IsA('Smoke') or d:IsA('Sparkles') or d:IsA('ForceField')
 end
 local function clamp01(u) return math.clamp(u,0,1) end
 local function ease(u) u=clamp01(u);return u*u*(3-2*u) end

 function GV:focusBegin()
  self:focusDestroy()
  local me=Players.LocalPlayer
  local gui=Instance.new('ScreenGui');gui.Name=NAME;gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=19
  pcall(function() gui.ScreenInsets=Enum.ScreenInsets.None end)
  local dark=Instance.new('Frame');dark.Name='Veil';dark.BorderSizePixel=0;dark.BackgroundColor3=DARK;dark.BackgroundTransparency=1
  dark.Size=UDim2.fromScale(1,1);dark.Parent=gui
  dark.ZIndex=1
  -- (Behind the copies: their outlines.)
  local back=Instance.new('ViewportFrame');back.Name='Outlines';back.BackgroundTransparency=1;back.Size=UDim2.fromScale(1,1);back.ImageTransparency=1
  back.Ambient=Color3.new(1,1,1);back.LightColor=Color3.new(0,0,0);back.ZIndex=2;back.Parent=gui
  local backCam=Instance.new('Camera');backCam.Name='OutlineCamera';backCam.Parent=back;back.CurrentCamera=backCam
  local backWorld=Instance.new('WorldModel');backWorld.Parent=back
  local vpf=Instance.new('ViewportFrame');vpf.Name='InFocus';vpf.BackgroundTransparency=1;vpf.Size=UDim2.fromScale(1,1);vpf.ImageTransparency=1
  vpf.Ambient=Color3.fromRGB(150,150,166);vpf.LightColor=Color3.fromRGB(255,246,232);vpf.ZIndex=3;vpf.Parent=gui
  local cam=Instance.new('Camera');cam.Name='FocusCamera';cam.Parent=vpf;vpf.CurrentCamera=cam
  local world=Instance.new('WorldModel');world.Parent=vpf
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  local F={gui=gui,dark=dark,vpf=vpf,cam=cam,world=world,back=back,backCam=backCam,backWorld=backWorld,at=os.clock(),mirrors={},ropes={}}
  self.focus=F
  RunService:BindToRenderStep(NAME,Enum.RenderPriority.Last.Value,function() self:focusStep() end)
  return F
 end
 -- The world comes back (the yank, or the pull fell through).
 function GV:focusEnd()
  local F=self.focus
  if F and not F.outAt then F.outAt=os.clock() end
 end
 function GV:focusDestroy()
  local F=self.focus
  if not F then return end
  self.focus=nil
  pcall(function() RunService:UnbindFromRenderStep(NAME) end)
  F.gui:Destroy()
  local grade=F.grade
  if grade and grade.Parent then grade:Destroy() end
 end

 -- A copy of `model` drawn in focus under `key` (you 'me', the rock 'rock',
 -- a drone 'd'..id); `glow` gives it the green outline. Kept while it is
 -- asked for (seen) each frame; a different model under the key replaces it.
 function GV:focusShow(key,model,glow)
  local F=self.focus
  if not F or F.outAt or not model or not model.Parent then return end
  local m=F.mirrors[key]
  if m and m.model~=model then self:focusDrop(key);m=nil end
  if not m then
   local parts={}
   local list=model:GetDescendants()
   for _,d in ipairs(list) do if d:IsA('BasePart') then table.insert(parts,d);d:SetAttribute('FocusIx',#parts) end end
   local was=model.Archivable
   model.Archivable=true
   local ok,copy=pcall(function() return model:Clone() end)
   model.Archivable=was
   for _,p in ipairs(parts) do p:SetAttribute('FocusIx',nil) end
   if not ok or not copy then return end
   local map={}
   for _,d in ipairs(copy:GetDescendants()) do
    if d:IsA('BasePart') then
     local ix=d:GetAttribute('FocusIx')
     d:SetAttribute('FocusIx',nil)
     d.Anchored=true;d.CanCollide=false;d.CanQuery=false;d.CanTouch=false;d.CastShadow=false
     if ix and parts[ix] then table.insert(map,{src=parts[ix],dst=d}) end
    end
   end
   for _,d in ipairs(copy:GetDescendants()) do if d.Parent and unwanted(d) then d:Destroy() end end
   local humanoid=copy:FindFirstChildOfClass('Humanoid')
   if humanoid then humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff end
   copy.Parent=F.world
   m={model=model,copy=copy,map=map,parts={},frames={},flashAt=-10}
   F.mirrors[key]=m
  end
  m.seen=os.clock();m.glow=glow
 end
 function GV:focusDrop(key)
  local F=self.focus
  local m=F and F.mirrors[key]
  if not m then return end
  m.copy:Destroy()
  if m.shell then m.shell.model:Destroy() end
  F.mirrors[key]=nil
 end
 -- A heave (owner, Nov 28 latest: "if you are inside there is a slight
 -- subtle screen flash of green (flash the bcakground grey effect)"): the
 -- grey world and its veil wash green for a moment, `k` how strongly.
 function GV:focusPulse(k)
  local F=self.focus
  if F and not F.outAt then F.pulseAt=os.clock();F.pulseK=k or .5 end
 end
 -- A flash over a copy (a clover given: the drone and the rock).
 function GV:focusFlash(key)
  local F=self.focus
  local m=F and F.mirrors[key]
  if m then m.flashAt=os.clock() end
 end

 -- The outline copy of a mirror, in the back view: the copy again, every
 -- part flat (no textures or surfaces), grown each frame.
 local function shellOf(F,m)
  local list={}
  for _,e in ipairs(m.map) do table.insert(list,e.dst);e.dst:SetAttribute('FocusIx',#list) end
  local ok,copy=pcall(function() return m.copy:Clone() end)
  for _,d in ipairs(list) do d:SetAttribute('FocusIx',nil) end
  if not ok or not copy then return nil end
  local parts={}
  for _,d in ipairs(copy:GetDescendants()) do
   if d:IsA('BasePart') then
    local ix=d:GetAttribute('FocusIx')
    d:SetAttribute('FocusIx',nil)
    d.Material=Enum.Material.Neon;d.Reflectance=0
    if d:IsA('MeshPart') then pcall(function() d.TextureID='' end) end
    if ix and m.map[ix] then parts[ix]=d else d.Transparency=1 end
   elseif d:IsA('SurfaceAppearance') or d:IsA('Decal') or d:IsA('Clothing') or d:IsA('ShirtGraphic') then d:Destroy() end
  end
  copy.Parent=F.backWorld
  return {model=copy,parts=parts,list={},frames={}}
 end
 -- One frame of a mirror's outline: shown while it glows (a drone that has
 -- given) or flashes (a clover given), its rim RIM pixels wide wherever it is.
 function GV:focusOutline(F,m,clock,camera)
  local flash=math.max(0,1-(clock-m.flashAt)/.5)
  local on=m.glow and 1 or 0
  if on<=0 and flash<=0 then
   if m.shell and not m.shell.hidden then
    m.shell.hidden=true
    for _,d in pairs(m.shell.parts) do d.Transparency=1 end
   end
   return
  end
  if not m.shell then m.shell=shellOf(F,m);if not m.shell then return end end
  local S=m.shell
  S.hidden=false
  -- (Pixels to studs at its distance: the rim stays the same on screen.)
  local ok,pivot=pcall(function() return m.model:GetPivot().Position end)
  local dist=ok and (pivot-camera.CFrame.Position).Magnitude or 15
  local perPixel=2*dist*math.tan(math.rad(camera.FieldOfView)*.5)/math.max(1,camera.ViewportSize.Y)
  local grow=perPixel*(RIM+3*flash)*2
  local color=(m.glow and LEAF or GOLD):Lerp(m.glow and GOLD or Color3.new(1,1,1),flash)
  table.clear(S.list);table.clear(S.frames)
  for ix,d in pairs(S.parts) do
   local e=m.map[ix]
   local s=e.src
   -- (Only the solid body: invisible boxes and glowing effect parts, a
   -- drone's flames and the like, get no rim.)
   if s.Parent and s:IsDescendantOf(m.model) and s.Transparency<.05 and s.Material~=Enum.Material.Neon and s.Material~=Enum.Material.ForceField then
    table.insert(S.list,d);table.insert(S.frames,s.CFrame)
    d.Size=s.Size+Vector3.one*grow
    if d.Color~=color then d.Color=color end
    if d.Transparency~=0 then d.Transparency=0 end
   elseif d.Transparency~=1 then d.Transparency=1 end
  end
  if #S.list>0 then F.backWorld:BulkMoveTo(S.list,S.frames,Enum.BulkMoveMode.FireCFrameChanged) end
 end

 -- The ropes in focus: each verlet rope as glowing square segments (yours
 -- warm, the drones' green and straight: taut and straining), and its hook.
 function GV:focusRopes(F,clock)
  local live={}
  for key,rp in pairs(self.ropes or {}) do
   if not rp.released and rp.rope and rp.rec==(self.game and self.game.rec) then
    live[key]=true
    local pool=F.ropes[key]
    if not pool then pool={segs={}};F.ropes[key]=pool end
    local rope=rp.rope
    local crew=string.sub(key,1,1)=='d'
    local color=crew and ROPE_CREW or ROPE_YOU
    local w=(crew and .13 or .17)
    local n=rope.n
    for i=1,n-1 do
     local a,b=rope.nodes[i],rope.nodes[i+1]
     local seg=pool.segs[i]
     if not seg then
      seg=Instance.new('Part');seg.Name='FocusRope';seg.Anchored=true;seg.CanCollide=false;seg.CanQuery=false;seg.CastShadow=false
      seg.Material=Enum.Material.Neon;seg.Parent=F.world
      pool.segs[i]=seg
     end
     local len=(b-a).Magnitude
     if len>.01 then
      seg.Size=Vector3.new(w,w,len+w*.6);seg.CFrame=CFrame.lookAt((a+b)*.5,b);seg.Color=color;seg.Transparency=0
     else seg.Transparency=1 end
    end
    for i=n,#pool.segs do pool.segs[i].Transparency=1 end
    if rp.hook then
     if not pool.hook then
      local h=Instance.new('Part');h.Name='FocusHook';h.Anchored=true;h.CanCollide=false;h.CanQuery=false;h.CastShadow=false
      h.Material=Enum.Material.Metal;h.Color=HOOK;h.Parent=F.world
      pool.hook=h
     end
     pool.hook.Size=rp.hook.Size;pool.hook.CFrame=rp.hook.CFrame;pool.hook.Transparency=rp.hook.Transparency
    end
   end
  end
  for key,pool in pairs(F.ropes) do
   if not live[key] then
    for _,s in ipairs(pool.segs) do s:Destroy() end
    if pool.hook then pool.hook:Destroy() end
    F.ropes[key]=nil
   end
  end
 end

 -- Every frame, after the camera (bound at RenderPriority.Last).
 function GV:focusStep()
  local F=self.focus
  if not F then return end
  local clock=os.clock()
  local camera=workspace.CurrentCamera
  if not camera then return end
  -- The veil and the grade.
  local t=clock-F.at
  local veil,image,grey
  if F.outAt then
   local u=ease((clock-F.outAt)/T.OUT)
   veil=VEIL+(1-VEIL)*u;image=u;grey=1-u
   if u>=1 then self:focusDestroy();return end
  else
   if t<T.BLACK then veil=1-t/T.BLACK
   elseif t<T.HOLD then veil=0
   elseif t<T.SETTLE then veil=VEIL*ease((t-T.HOLD)/(T.SETTLE-T.HOLD))
   else veil=VEIL end
   image=t<T.HOLD and 1 or 1-ease((t-T.HOLD)/T.IN)
   grey=clamp01(t/T.BLACK)
  end
  local wash=(F.pulseK or 0)*math.max(0,1-(clock-(F.pulseAt or -10))/.32)
  F.dark.BackgroundTransparency=veil
  F.dark.BackgroundColor3=DARK:Lerp(Color3.fromRGB(16,70,38),math.min(1,wash))
  F.vpf.ImageTransparency=image;F.back.ImageTransparency=image
  local grade=F.grade
  if not grade or grade.Parent~=camera then
   if grade then grade:Destroy() end
   grade=Instance.new('ColorCorrectionEffect');grade.Name='PullFocusGrade';grade.Parent=camera
   F.grade=grade
  end
  grade.Saturation=-grey;grade.Brightness=-.06*grey+.05*wash;grade.Contrast=-.12*grey
  grade.TintColor=WHITE:Lerp(Color3.fromRGB(176,255,196),math.min(1,wash*.7))
  -- The same view as the world's camera.
  F.cam.CFrame=camera.CFrame;F.cam.FieldOfView=camera.FieldOfView
  F.backCam.CFrame=camera.CFrame;F.backCam.FieldOfView=camera.FieldOfView
  F.vpf.LightDirection=(camera.CFrame.LookVector*.5+camera.CFrame.RightVector*-.35+Vector3.new(0,-1,0)).Unit
  -- The copies follow the real ones (gone ones dropped).
  for key,m in pairs(F.mirrors) do
   if clock-(m.seen or 0)>.4 or not m.model.Parent then self:focusDrop(key)
   else
    local parts,frames=m.parts,m.frames
    table.clear(parts);table.clear(frames)
    local flash=math.max(0,1-(clock-m.flashAt)/.45)
    for _,e in ipairs(m.map) do
     local s,d=e.src,e.dst
     if s.Parent and s:IsDescendantOf(m.model) then
      table.insert(parts,d);table.insert(frames,s.CFrame)
      if d.Size~=s.Size then d.Size=s.Size end
      local want=s.Transparency
      if d.Transparency~=want then d.Transparency=want end
      local color=flash>0 and s.Color:Lerp(Color3.fromRGB(255,244,200),flash*.35) or s.Color
      if d.Color~=color then d.Color=color end
     elseif d.Transparency~=1 then d.Transparency=1 end
    end
    if #parts>0 then F.world:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
    self:focusOutline(F,m,clock,camera)
   end
  end
  self:focusRopes(F,clock)
 end
end
