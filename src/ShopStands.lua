-- Grounded, named counters at the depot. Reuse the captured PackStation shell;
-- never move the original machine or replace field/world assets.
local Stands={}
function Stands.position(home,index,groundY)
 local offset=({-16,-20,12,24,36})[index]
 return Vector3.new(home.X+offset,groundY+1.5,home.Z+(index==1 and 32 or 18))
end
local function addSign(station,text,height)
  local existing=station:FindFirstChild('TestLabel')
  if existing then for _,node in ipairs(existing:GetDescendants()) do if node:IsA('TextLabel') then node.Text=text end end;return end
  local sign=station:FindFirstChild('ShopSign')
  if not sign then sign=Instance.new('Part');sign.Name='ShopSign';sign.Parent=station end
  sign.Anchored=true;sign.CanCollide=false;sign.CanTouch=false;sign.CanQuery=false
  sign.Size=Vector3.new(7.5,2,.25);sign.CFrame=CFrame.new(station.Position+Vector3.new(0,station.Size.Y/2+height,0));sign.Material=Enum.Material.Metal;sign.Color=Color3.fromRGB(30,30,60)
  for _,side in ipairs({'Front','Back'}) do
   local face=sign:FindFirstChild(side) or Instance.new('SurfaceGui');face.Name=side;face.Face=Enum.NormalId[side]
   face.CanvasSize=Vector2.new(600,160);face.LightInfluence=0;face.Parent=sign
   local title=face:FindFirstChild('ShopName') or Instance.new('TextLabel');title.Name='ShopName'
   title.Size=UDim2.fromScale(1,1);title.BackgroundTransparency=1;title.TextColor3=station.Color
   title.Font=Enum.Font.SourceSansBold;title.TextSize=54;title.Text=text;title.Parent=face
  end
end
local function quartzWorkshop(stations)
 for key,station in pairs(stations) do
  local stars=key=='Ruby'
  -- Cards are tabled (owner, Nov 25): both hub stands open the Gear Shop, each on its own tab.
  local title=stars and 'Crew Shop' or key=='Quartz' and 'Vacuum Shop' or 'Future field'
  if stars then station:SetAttribute('Interaction','Stars') end
  local prompt=station:FindFirstChildOfClass('ProximityPrompt')
  if prompt then prompt.Enabled=key=='Quartz' or stars;prompt.ActionText='Shop';prompt.ObjectText=title end
  local sign=station:FindFirstChild('ShopSign')
  if sign then for _,node in ipairs(sign:GetDescendants()) do if node:IsA('TextLabel') then node.Text=title=='Future field' and key:upper()..' · LATER' or title:upper() end end end
 end
end
-- The Gear Shop kiosk (owner, Nov 27: the hub's old shops are being replaced one by
-- one). Modelled in Blender (assets/shops/kiosk.blend, tools/blender_kiosk.py) and
-- uploaded as one model; the FBX arrives 100x too big and grey, so it is scaled and
-- painted here by each piece's colour suffix. Twice the modelled size (owner: "a lot
-- bigger"), centred on the Vacuum slab facing the hub. The old placeholder shop goes:
-- the stand part stays the station (its prompt and attributes) but turns invisible and
-- moves to the kiosk counter, and the blocky Vacuum decor (Map.SellStations.Vacuum) is
-- removed. If the model cannot load, the old shop is left as it was.
local KIOSK_ASSET=87719447397925
local KIOSK_SCALE=2
local KIOSK_SIGN='rbxassetid://79960975963589' -- the 'gold' mesh gradient; swap for any image
local KIOSK_PAINT={Yellow=Color3.fromRGB(226,170,36),Black=Color3.fromRGB(36,36,40),Glass=Color3.fromRGB(52,62,70),
 Inside=Color3.fromRGB(132,116,96),Lemon=Color3.fromRGB(250,214,58),Teal=Color3.fromRGB(54,140,146),SignFace=Color3.fromRGB(246,246,240)}
local function gearKiosk(map,station)
 local insert=game:GetService('InsertService')
 local ok,asset=pcall(insert.LoadAsset,insert,KIOSK_ASSET)
 local root=ok and asset and asset:FindFirstChildWhichIsA('Model')
 if not root then warn('Gear kiosk: could not load '..KIOSK_ASSET..': '..tostring(asset));return end
 root:ScaleTo(root:GetScale()*.01*KIOSK_SCALE)
 local kiosk=Instance.new('Model');kiosk.Name='GearKiosk';kiosk:SetAttribute('SignImage',KIOSK_SIGN)
 local face
 for _,p in ipairs(root:GetDescendants()) do
  if p:IsA('MeshPart') then
   local key=p.Name:match('_(%w+)$')
   p.Anchored=true;p.Material=Enum.Material.SmoothPlastic;p.Color=KIOSK_PAINT[key] or KIOSK_PAINT.Yellow
   p.CanTouch=false;p.CastShadow=true
   if key=='Inside' or key=='Glass' or p.Name:match('^Pack') then p.CanCollide=false end
   if p.Name=='SignFace_SignFace' then face=p end
   p.Parent=kiosk
  end
 end
 kiosk.WorldPivot=CFrame.new();asset:Destroy()
 if face then
  for _,side in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
   local gui=Instance.new('SurfaceGui');gui.Name='Sign'..side.Name;gui.Face=side;gui.PixelsPerStud=60;gui.LightInfluence=.4;gui.Parent=face
   local image=Instance.new('ImageLabel');image.Size=UDim2.fromScale(1,1);image.BackgroundTransparency=1;image.Image=KIOSK_SIGN
   image.ScaleType=Enum.ScaleType.Crop;image.Parent=gui
  end
 end
 -- centred on the slab (kiosk and sign), facing the hub; feet on the ground under the old stand
 local frame=station.CFrame*CFrame.Angles(0,math.pi,0)*CFrame.new(5.95,0,3.1)
 local params=RaycastParams.new();params.FilterDescendantsInstances={station};params.FilterType=Enum.RaycastFilterType.Exclude
 local hit=workspace:Raycast(station.Position,Vector3.new(0,-20,0),params)
 local ground=hit and hit.Position.Y or station.Position.Y-station.Size.Y/2
 kiosk:PivotTo(CFrame.new(frame.Position.X,ground,frame.Position.Z)*frame.Rotation)
 kiosk.Parent=map
 -- the old stand becomes an invisible station at the counter
 local sign=station:FindFirstChild('ShopSign');if sign then sign:Destroy() end
 local decor=map:FindFirstChild('SellStations');decor=decor and decor:FindFirstChild('Vacuum');if decor then decor:Destroy() end
 local lights=map:FindFirstChild('QuarryLights');local glow=lights and lights:FindFirstChild(station.Name..'Glow');if glow then glow:Destroy() end
 station.Transparency=1;station.CanCollide=false;station.CanTouch=false;station.CastShadow=false
 station.CFrame=kiosk:GetPivot()*CFrame.new(-.7*KIOSK_SCALE,station.Size.Y/2+.2,-6.9*KIOSK_SCALE)
end
function Stands.mount(map,home,template)
 local stations={}
 local prestige=map:FindFirstChild('PrestigeStation',true)
 if prestige then
  prestige:SetAttribute('Interaction','Prestige')
  local prompt=prestige:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
  prompt.ActionText='Review prestige';prompt.ObjectText='PRESTIGE'
  prompt.Enabled=true;prompt.HoldDuration=0;prompt.MaxActivationDistance=12
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.RequiresLineOfSight=false;prompt.Parent=prestige
  addSign(prestige,'PRESTIGE',3)
 end
 local printer=map:FindFirstChild('Printer',true)
 if printer then
  printer:SetAttribute('Interaction','Printer')
  local prompt=printer:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
  prompt.ActionText='Manage permanent fleet';prompt.ObjectText='DRONE YARD'
  prompt.Enabled=true;prompt.HoldDuration=0;prompt.MaxActivationDistance=12
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.RequiresLineOfSight=false;prompt.Parent=printer
  addSign(printer,'DRONE YARD',3)
 end
 addSign(template,'PACK COUNTER',3)
 local packPrompt=template:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
 packPrompt.ActionText='Buy pack';packPrompt.ObjectText='Upgrade packs'
 packPrompt.KeyboardKeyCode=Enum.KeyCode.E;packPrompt.GamepadKeyCode=Enum.KeyCode.ButtonX;packPrompt.HoldDuration=0;packPrompt.Enabled=true
 packPrompt.MaxActivationDistance=12;packPrompt.RequiresLineOfSight=false
 packPrompt.Parent=template
 template:SetAttribute('Interaction','Pack')
 local packBillboard=template:FindFirstChildOfClass('BillboardGui')
 if packBillboard then packBillboard:Destroy() end
 if map.Parent and map.Parent:GetAttribute('DronerevolutionMapVersion') then
  for _,key in ipairs(Shops.ORDER) do
   -- Only the Quartz Workshop and the Star Shop are live; the 'later' stands may be archived.
   local station=map:FindFirstChild(key..'Shop')
   if not station then assert(key~='Quartz' and key~='Ruby','Authored map is missing shop '..key);continue end
   station:SetAttribute('Interaction','Shop');station:SetAttribute('ShopKey',key)
   local prompt=station:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
   prompt.ActionText='View upgrades';prompt.ObjectText=key..' shop'
   prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false;prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.HoldDuration=0;prompt.Enabled=true;prompt.Parent=station
   stations[key]=station
  end
  quartzWorkshop(stations)
  if stations.Quartz then task.spawn(gearKiosk,map,stations.Quartz) end
  return stations
 end
 local pad=map:FindFirstChild('HubPad',true)
 local groundY=pad and pad.Position.Y+pad.Size.Y/2 or template.Position.Y-template.Size.Y/2
 for index,key in ipairs(Shops.ORDER) do
  local name=key..'Shop';local station=map:FindFirstChild(name)
  if not station then
   station=template:Clone();station.Name=name
   for _,child in ipairs(station:GetChildren()) do child:Destroy() end
  end
  station.Size=Vector3.new(6,3,4);station.Anchored=true;station.Material=Enum.Material.Metal;station.Reflectance=0
  station.Transparency=0;station.Color=Color3.fromRGB(unpack(Shops.COLORS[key]))
  station:SetAttribute('Interaction','Shop');station:SetAttribute('ShopKey',key);station:SetAttribute('ShopStandVersion',2)
  local position=Stands.position(home,index,groundY)
  station.CFrame=CFrame.new(position);station.Parent=map
  addSign(station,key:upper()..' SHOP',1)
  -- Remove the obsolete face painted onto the low, far-field cube.
  for _,child in ipairs(station:GetChildren()) do if child:IsA('SurfaceGui') then child:Destroy() end end
  local prompt=station:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
  prompt.ActionText='View upgrades';prompt.ObjectText=key..' shop';prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false;prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.HoldDuration=0;prompt.Enabled=true;prompt.Parent=station
  stations[key]=station
 end
 quartzWorkshop(stations)
 return stations
end
return Stands
