-- The join tutorial (owner, Nov 27: "add a tutorial when you join, with beam
-- arrows. start the player off with ... just a pickaxe and stuff and then once
-- you fill your two cell backpack, you can buy your first drone in the shop,
-- which is super cheap"). The server owns the step (Server scene.tutorialTick,
-- the LocalPlayer attribute MA_Tutorial): 1 dig, 2 fill two bag cells, 3 sell,
-- 4 buy the first Mining Drone; nil when there is no tutorial.
--
-- This draws one line of text in a square Flat block at the top, and a beam
-- arrow on the ground from you to where you need to go: a glowing line with
-- chevrons sliding along it toward the target and a big chevron bobbing over
-- the target. All client-side, built from parts (no texture to upload).
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local T={}
local Flat=Shops.Flat
T.CHEVRONS=7          -- sliding along the line
T.SPACING=7           -- studs between chevrons
T.SPEED=9             -- studs/s they slide
T.NEAR=18             -- studs from the target: the arrow goes, you are there
T.LIFT=1.2            -- studs over the ground
T.COLOR=Color3.fromRGB(255,206,96)
T.CELLS=2             -- Server scene.TUTORIAL_CELLS (of the bag's five)
T.FIELD_OUT=20        -- studs past the hub ground's edge the field arrow points
T.STEPS={
 {text='Walk out to the field and dig',target='field'},
 {text='Vacuum the rock · fill %d of %d cells',target='field'},
 {text='Sell your bag at the Vacuum Shop',target='shop'},
 {text='Buy your first Mining Drone · %s',target='shop'},
}

local function part(parent,size,color)
 local p=Instance.new('Part')
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Material=Enum.Material.Neon;p.Color=color;p.Size=size;p.Parent=parent
 return p
end
-- A flat chevron (two bars meeting at the tip), pointing along its -Z.
local function chevron(parent,scale)
 local m=Instance.new('Model');m.Name='Chevron'
 local a=part(m,Vector3.new(.45*scale,.2*scale,2.2*scale),T.COLOR)
 local b=part(m,Vector3.new(.45*scale,.2*scale,2.2*scale),T.COLOR)
 m.Parent=parent
 return {model=m,a=a,b=b,scale=scale}
end
local function placeChevron(c,cf,alpha)
 local s=c.scale
 c.a.CFrame=cf*CFrame.new(-.62*s,0,.62*s)*CFrame.Angles(0,math.rad(-45),0)
 c.b.CFrame=cf*CFrame.new(.62*s,0,.62*s)*CFrame.Angles(0,math.rad(45),0)
 c.a.Transparency=alpha;c.b.Transparency=alpha
end

function T.new(o: any)
 local player=o.player or Players.LocalPlayer
 local world=o.world
 local folder=Instance.new('Folder');folder.Name='TutorialArrow';folder.Parent=o.localFX or workspace
 -- the line
 local a0=Instance.new('Attachment');local a1=Instance.new('Attachment')
 local anchor=part(folder,Vector3.new(.2,.2,.2),T.COLOR);anchor.Transparency=1;anchor.Name='BeamAnchor'
 a0.Parent=anchor;a1.Parent=anchor
 local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1
 beam.Width0=.5;beam.Width1=.5;beam.FaceCamera=true;beam.LightEmission=1;beam.LightInfluence=0
 beam.Color=ColorSequence.new(T.COLOR)
 beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.12,.45),NumberSequenceKeypoint.new(1,.2)})
 beam.Segments=1;beam.Parent=anchor
 local chevrons={}
 for i=1,T.CHEVRONS do chevrons[i]=chevron(folder,1) end
 local marker=chevron(folder,2.4)

 -- the line of text
 local gui=Instance.new('ScreenGui');gui.Name='Tutorial';gui.ResetOnSpawn=false;gui.DisplayOrder=4
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Enabled=false;gui.Parent=player:WaitForChild('PlayerGui')
 local U=Flat.U
 -- Sized from the text's bounds: an AutomaticSize box with a list layout took
 -- the full-size mesh image as a list item and grew across the whole screen.
 local box=Flat.block(gui,Flat.MESH_BASE.paper,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,U*8),
  Size=UDim2.fromOffset(U*40,U*6)})
 Flat.mesh(box,'paper')
 local badge=Flat.block(box,Flat.MESH_BASE.gold,{Size=UDim2.fromOffset(U*6,U*6),ZIndex=3})
 Flat.mesh(badge,'gold',{ZIndex=3},true)
 local num=Flat.text(badge,'1',22,Flat.ON_MESH.gold,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4})
 local label=Flat.text(box,'',20,Flat.ON_MESH.paper,{FontFace=Flat.SANS_BOLD,
  Size=UDim2.new(1,-U*10,1,0),Position=UDim2.fromOffset(U*8,0),ZIndex=3})
 label:GetPropertyChangedSignal('TextBounds'):Connect(function()
  box.Size=UDim2.fromOffset(U*10+math.ceil(label.TextBounds.X),U*6)
 end)

 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local function ground(at: Vector3): Vector3
  params.FilterDescendantsInstances={folder,player.Character}
  local hit=workspace:Raycast(at+Vector3.new(0,40,0),Vector3.new(0,-120,0),params)
  return hit and hit.Position or at
 end
 local function plotCenter(): Vector3?
  local index=player:GetAttribute('MA_Plot')
  local ring=world and world:FindFirstChild('PlotRing',true)
  if ring and index then
   for _,plot in ipairs(ring:GetChildren()) do
    if plot:GetAttribute('PlotIndex')==index then
     local c=plot:GetAttribute('Center');if typeof(c)=='Vector3' then return c end
    end
   end
  end
  local start=world and world:GetAttribute('StarterLookAt')
  return typeof(start)=='Vector3' and start or nil
 end
 -- The field straight out past your plot (owner, Nov 27: the plots are
 -- never dug, "make it so you have to mine elsewhere"): the hub ground ends
 -- DigCube.HUB_GROUND_R from the origin and the field starts there.
 local function fieldSpot(): Vector3?
  local c=plotCenter()
  if not c then return nil end
  local flat=Vector3.new(c.X,0,c.Z)
  local dir=flat.Magnitude>1 and flat.Unit or Vector3.xAxis
  local dig=DigCubeView and DigCubeView.DigCube
  local r=(dig and dig.HUB_GROUND_R or 184)+T.FIELD_OUT
  return Vector3.new(dir.X*r,c.Y,dir.Z*r)
 end
 local function shopSpot(): Vector3?
  local station=world and world:FindFirstChild('QuartzShop',true)
  return station and station:IsA('BasePart') and station.Position or nil
 end
 local function cells(): number
  local units=tonumber(player:GetAttribute('BackpackUnits')) or 0
  local cap=tonumber(player:GetAttribute('BackpackCapacity')) or 0
  if cap<=0 then return 0 end
  return math.min(T.CELLS,math.floor(units/(cap/5)+1e-6))
 end
 local function setArrow(on: boolean)
  for _,c in ipairs(chevrons) do c.model.Parent=on and folder or nil end
  marker.model.Parent=on and folder or nil
  beam.Enabled=on
 end

 local step=nil
 local clock=0
 local function refresh()
  step=player:GetAttribute('MA_Tutorial')
  local info=type(step)=='number' and T.STEPS[step]
  -- not over the title screen (it showed on top of PLAY)
  -- (info is false, not nil, once the tutorial is done: `info~=nil` kept
  -- the last step's strip on screen for good.)
  gui.Enabled=info and player:GetAttribute('MA_TitleUp')~=true or false
  if not info then setArrow(false);return end
  num.Text=tostring(step)
  if step==2 then label.Text=string.format(info.text,cells(),T.CELLS)
  elseif step==4 then
   local entry=Shops.GEAR_BY_ID and Shops.GEAR_BY_ID.miner
   label.Text=string.format(info.text,entry and Flat.money(Shops.gearPrice(entry,0)) or 'cheap')
  else label.Text=info.text end
 end
 player:GetAttributeChangedSignal('MA_Tutorial'):Connect(refresh)
 player:GetAttributeChangedSignal('BackpackUnits'):Connect(function() if step==2 then refresh() end end)
 player:GetAttributeChangedSignal('MA_TitleUp'):Connect(refresh)
 refresh()

 RunService.RenderStepped:Connect(function(dt)
  local info=type(step)=='number' and T.STEPS[step]
  local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  local target: Vector3?=nil
  if info and hr then
   if info.target=='shop' then target=shopSpot()
   -- (out on the field already: no arrow; it comes back if you walk home)
   elseif player:GetAttribute('MA_Digging')~=true then target=fieldSpot() end
  end
  local shopOpen=o.shopOpen and o.shopOpen()
  local near=target and hr and Vector3.new(target.X-hr.Position.X,0,target.Z-hr.Position.Z).Magnitude or 0
  -- (Not under the title either: the loading screen lifts onto a still world.)
  if not target or not hr or shopOpen or near<T.NEAR or player:GetAttribute('MA_TitleUp')==true then setArrow(false);return end
  setArrow(true)
  clock+=dt
  local from=ground(hr.Position)+Vector3.new(0,T.LIFT,0)
  local to=ground(target)+Vector3.new(0,T.LIFT,0)
  local flat=Vector3.new(to.X-from.X,0,to.Z-from.Z)
  local dir=flat.Unit
  a0.WorldPosition=from+dir*2;a1.WorldPosition=to
  -- chevrons slide toward the target and fade in near you, out at the end
  local span=math.min(flat.Magnitude-4,T.CHEVRONS*T.SPACING)
  for i,c in ipairs(chevrons) do
   local d=((i-1)*T.SPACING+clock*T.SPEED)%(T.CHEVRONS*T.SPACING)
   if d>span then placeChevron(c,CFrame.new(0,-500,0),1);continue end
   local at=from+dir*(3+d)
   local y=ground(at).Y+T.LIFT
   local fade=math.clamp(math.min(d/6,(span-d)/6),0,1)
   placeChevron(c,CFrame.lookAt(Vector3.new(at.X,y,at.Z),Vector3.new(at.X,y,at.Z)+dir),1-fade*.9)
  end
  -- the big one over the target, pointing down, bobbing and turning
  local bob=math.sin(clock*3)*.8
  placeChevron(marker,CFrame.new(to+Vector3.new(0,7+bob,0))*CFrame.Angles(0,clock*1.5,0)*CFrame.Angles(math.rad(-90),0,0),.05)
 end)
 return {refresh=refresh,gui=gui,folder=folder}
end

return T
