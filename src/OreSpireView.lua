--!strict
-- Draws the ore spires (OreSpires) on this client: each crystal is the ore's
-- own faceted gem (GemAppearance.make, the gem you dig), many times its size,
-- set into the ground at its lean. Scenery only: the gems never take part in
-- digging, the vacuum or the tether (none of them look here), and the rock
-- under them is never dug (the server's never-dug rects).
--
-- Each crystal has an invisible block inside it that the character bumps
-- into; the camera's occlusion skips invisible parts, so walking behind a
-- spire never snaps the camera in. Built once, a few clusters a frame.
local Spires=require('./OreSpires')
local SV={}
SV.Spires=Spires
SV.COLLIDER=Vector3.new(.78,.86,.78) -- the bump block, as a share of the gem's size
SV.PER_FRAME=3 -- clusters built per frame
SV.WAIT_TEMPLATES=30 -- seconds to wait for the gem meshes before giving up

-- One cluster as a Model. `gems` is GemAppearance; `D` is DigCube.
function SV.build(site: any,D: any,gems: any): Model?
 local model=Instance.new('Model')
 model.Name='OreSpire'..site.name
 model:SetAttribute('Ore',site.name)
 model:SetAttribute('Mineable',false)
 local made=0
 local shape=Spires.SHAPE[math.clamp(site.tier,1,#Spires.SHAPE)]
 for k,c in ipairs(site.crystals) do
  local frame=Spires.frame(site,c,D.GROUND)
  local gem=gems.make(site.name,c.len,frame)
  if gem then
   made+=1
   gem.Name=k==1 and 'SpireCrystal' or 'SpireShard'
   gem.CastShadow=true
   if shape.slim~=1 then gem.Size=Vector3.new(gem.Size.X/shape.slim,gem.Size.Y,gem.Size.Z/shape.slim) end
   if shape.flip then gem.CFrame=frame*CFrame.Angles(math.pi,0,0) end
   gems.update(gem,1) -- refit the inner layers to the new size and turn
   -- Static: the inner layers are anchored where make put them, no welds.
   for _,child in ipairs(gem:GetChildren()) do
    if child:IsA('BasePart') then
     child.Anchored=true
     for _,w in ipairs(child:GetChildren()) do if w:IsA('WeldConstraint') then w:Destroy() end end
    end
   end
   gem.Parent=model
   local block=Instance.new('Part')
   block.Name='SpireCollider'
   block.Anchored=true;block.CanCollide=true;block.CanTouch=false;block.CastShadow=false
   block.Transparency=1;block.Size=gem.Size*SV.COLLIDER;block.CFrame=frame
   block.Parent=model
  end
 end
 if made==0 then model:Destroy();return nil end
 return model
end

-- Builds every spire into workspace.OreSpires (client-local). ctx: dig
-- (DigCube), gems (GemAppearance). Yields; run it in its own thread.
function SV.start(ctx: any): Folder?
 local D,gems=ctx.dig,ctx.gems
 if not D or not gems then return nil end
 local sites=Spires.sites(D)
 if #sites==0 then return nil end
 -- The gem meshes are built once per client (GemAppearance.prepare, over a
 -- few frames, maybe already under way for the dig field): wait for the
 -- last ore's mesh before the first cluster.
 local deadline=os.clock()+SV.WAIT_TEMPLATES
 while true do
  local probe=gems.make(D.ORES[#D.ORES].name,1,CFrame.new(0,-500,0))
  if probe then probe:Destroy();break end
  if os.clock()>deadline then warn('[Spires] gem meshes not ready');break end
  task.wait(.5)
 end
 local old=workspace:FindFirstChild('OreSpires')
 if old then old:Destroy() end
 local folder=Instance.new('Folder')
 folder.Name='OreSpires'
 folder.Parent=workspace
 for i,site in ipairs(sites) do
  local model=SV.build(site,D,gems)
  if model then model.Parent=folder end
  if i%SV.PER_FRAME==0 then task.wait() end
 end
 return folder
end

return SV
