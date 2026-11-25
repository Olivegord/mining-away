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
  local title=stars and 'Crew Gear' or key=='Quartz' and 'Vacuum Gear' or 'Future field'
  if stars then station:SetAttribute('Interaction','Stars') end
  local prompt=station:FindFirstChildOfClass('ProximityPrompt')
  if prompt then prompt.Enabled=key=='Quartz' or stars;prompt.ActionText='Shop';prompt.ObjectText=title end
  local sign=station:FindFirstChild('ShopSign')
  if sign then for _,node in ipairs(sign:GetDescendants()) do if node:IsA('TextLabel') then node.Text=title=='Future field' and key:upper()..' · LATER' or title:upper() end end end
 end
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
