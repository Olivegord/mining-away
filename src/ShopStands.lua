-- Grounded, named counters at the depot. Reuse the captured PackStation shell;
-- never move the original machine or replace field/world assets.
local Stands={}
local storeKiosks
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
-- The new hub kiosks (owner, Nov 27: the hub's old shops are being replaced one by
-- one), modelled in Blender (assets/shops, tools/blender_kiosk.py, tools/blender_sell_kiosk.py)
-- and uploaded as models. The FBX arrives 100x too big and grey, so each is scaled and
-- painted here by its pieces' colour suffix. Each old station part keeps its prompt and
-- attributes but turns invisible and moves to the kiosk counter, and the blocky decor
-- that stood for it (Map.SellStations.<name>) is removed. If a model cannot load, the
-- old station is left as it was.
local KIOSK_SIGN='rbxassetid://79960975963589' -- the 'gold' mesh gradient; swap for any image
local function loadKiosk(name,id,scale,paint)
 local insert=game:GetService('InsertService')
 local ok,asset=pcall(insert.LoadAsset,insert,id)
 local root=ok and asset and asset:FindFirstChildWhichIsA('Model')
 if not root then warn(name..': could not load '..id..': '..tostring(asset));return nil end
 root:ScaleTo(root:GetScale()*.01*scale)
 local kiosk=Instance.new('Model');kiosk.Name=name;kiosk:SetAttribute('SignImage',KIOSK_SIGN)
 local face
 for _,p in ipairs(root:GetDescendants()) do
  if p:IsA('MeshPart') then
   local key=p.Name:match('_(%w+)$')
   p.Anchored=true;p.Material=Enum.Material.SmoothPlastic;p.Color=paint[key] or paint.Black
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
 return kiosk
end
local function groundUnder(station)
 local params=RaycastParams.new();params.FilterDescendantsInstances={station};params.FilterType=Enum.RaycastFilterType.Exclude
 local hit=workspace:Raycast(station.Position,Vector3.new(0,-30,0),params)
 return hit and hit.Position.Y or station.Position.Y-station.Size.Y/2,hit and hit.Instance
end
local function retire(map,station,decorName)
 local decor=map:FindFirstChild('SellStations');decor=decor and decor:FindFirstChild(decorName);if decor then decor:Destroy() end
 local sign=station:FindFirstChild('ShopSign');if sign then sign:Destroy() end
 local lights=map:FindFirstChild('QuarryLights');local glow=lights and lights:FindFirstChild(station.Name..'Glow');if glow then glow:Destroy() end
 station.Transparency=1;station.CanCollide=false;station.CanTouch=false;station.CastShadow=false
end
-- Gear Shop: the yellow kiosk, twice its modelled size (owner: "a lot bigger"), centred
-- on the Vacuum slab facing the hub.
local GEAR_SCALE=2
local function gearKiosk(map,station)
 local kiosk=loadKiosk('GearKiosk',87719447397925,GEAR_SCALE,{Yellow=Color3.fromRGB(226,170,36),Black=Color3.fromRGB(36,36,40),
  Glass=Color3.fromRGB(52,62,70),Inside=Color3.fromRGB(132,116,96),Lemon=Color3.fromRGB(250,214,58),Teal=Color3.fromRGB(54,140,146),SignFace=Color3.fromRGB(246,246,240)})
 if not kiosk then return end
 local frame=station.CFrame*CFrame.Angles(0,math.pi,0)*CFrame.new(5.95,0,3.1)
 local ground=groundUnder(station)
 kiosk:PivotTo(CFrame.new(frame.Position.X,ground,frame.Position.Z)*frame.Rotation)
 kiosk.Parent=map
 retire(map,station,'Vacuum')
 station.CFrame=kiosk:GetPivot()*CFrame.new(-.7*GEAR_SCALE,station.Size.Y/2+.2,-6.9*GEAR_SCALE)
 return kiosk
end
-- The Stock Shop (owner, Nov 29; Shops.STOCK): shells, restocked every ten
-- minutes. It stands on Map.StockShop's StockSlab, first in the hub's shop
-- row (Stands.PLACE), and is a sky-blue drum (Stands.building). Until it is
-- carved (or if it cannot be) the station is a plain blue block.
-- Interaction 'Stock' opens ShopView.stock.
local STOCK_BLUE=Color3.fromRGB(70,160,240)
-- Where a building on `slab` stands and the way it faces: the slab's top
-- middle, its front (local -Z) along the slab's own look. Stands.arrange
-- lays every slab facing the way its building should; a slab with no level
-- look faces the hub's middle, as every slab did before Dec 8.
local function hubFrame(slab)
 local top=slab.Position.Y+slab.Size.Y/2
 local at=Vector3.new(slab.Position.X,top,slab.Position.Z)
 local look=slab.CFrame.LookVector*Vector3.new(1,0,1)
 if look.Magnitude<.5 then return CFrame.lookAt(at,Vector3.new(0,top,0)) end
 return CFrame.lookAt(at,at+look.Unit)
end
-- The hub's courtyard (owner, Dec 8: "work on reorginizng the lobby area. it
-- is very confusing. very very confusing and does not make good use of
-- space"). Until then each building stood alone at r 85, spread round the
-- whole ring between the eight plot gates: small, far from where you
-- arrive, the hub the same whichever way you turned, and the glass middle
-- empty. Now they stand close round the drop hatch in a U, open toward the
-- spawn and where a lift sets you down (SkyStation S.ARRIVE), so one look
-- takes in all of it, left to right in the order you use it:
--   left wing   Sell, the Drone Bay, the Merge Machine (fronts toward +X)
--   back row    Shell, Basic, Advanced, Expert, Master (fronts toward +Z, at you)
--   right wing  the Shield Shop, the Research Station (fronts toward -X)
-- Each group stands on one pale terrace on the glass (Stands.terraces).
-- The gaps are the ways out to the plot gates: the U's back corners to the
-- diagonal gates, between the wings' buildings to the side ones, the open
-- side to the rest. {x, z, face x, face z}: the slab's middle and the way
-- its front faces. The authored slabs keep their names and move here at the
-- start (Stands.arrange); the Shield Shop, the Merge Machine and the
-- Research Station make their own.
Stands.PLACE={
 Sell={-50,22,1,0},Bay={-50,3,1,0},Merge={-50,-15,1,0},
 Stock={-44,-40,0,1},Basic={-22,-40,0,1},Advanced={0,-40,0,1},Expert={22,-40,0,1},Master={44,-40,0,1},
 Areas={50,-10,-1,0},Research={50,16,-1,0},Decor={50,36,-1,0},
}
-- The groups, each on one terrace, and its slabs' footprints {across, deep}.
Stands.ROWS={{'Sell','Bay','Merge'},{'Stock','Basic','Advanced','Expert','Master'},{'Areas','Research','Decor'}}
Stands.SLAB_SIZE={default={14,14},Merge={14,8}}
-- Studs a terrace reaches past its slabs: in front (where you stand at the
-- counters), behind, at the ends; how thick it is (its edge a small step).
Stands.TERRACE={front=4,back=2,side=2,thick=.6}
-- The spawn faces into the courtyard (it faced out, at the old shop pairs).
Stands.SPAWN_LOOK=Vector3.new(0,0,-1)
-- A building's frame in the courtyard, `y` its slab's height.
function Stands.frame(id,y)
 local p=Stands.PLACE[id]
 local at=Vector3.new(p[1],y,p[2])
 return CFrame.lookAt(at,at+Vector3.new(p[3],0,p[4]))
end
-- How much higher a building's name floats than the others'. (Until Dec 8
-- the second of each pair floated 3.5 higher, so two names never met at one
-- height. In the courtyard the shop row's stand 22 apart at one height; in
-- the left wing you look along the row, so DRONE BAY floats over MERGE
-- MACHINE's (seen in a muted look, Dec 8: the two names ran into one).)
Stands.LIFT={Bay=4.5}
function Stands.lift(id) return Stands.LIFT[id] or 0 end
local SLAB_OF={Sell='SellSlab',Basic='VacuumSlab',Advanced='CrewSlab',Expert='PackSlab',Master='PrestigeSlab',Bay='PrinterSlab',Stock='StockSlab'}
local STAND_OF={SellSlab='SellSmelter',VacuumSlab='QuartzWorkshop',CrewSlab='StarShop',PackSlab='PackCounter',PrestigeSlab='PrestigePortal',PrinterSlab='DronePrinter'}
local PART_OF={VacuumSlab='QuartzShop',CrewSlab='RubyShop'}
-- Moves a part or model by `delta` (a world transform).
local function carry(thing,delta)
 if thing:IsA('Model') then thing:PivotTo(delta*thing:GetPivot())
 elseif thing:IsA('BasePart') then thing.CFrame=delta*thing.CFrame end
end
-- One pale terrace under each group (Stands.ROWS), so a row reads as one row
-- and its buildings stand on a floor, not on loose tiles over the glass. Its
-- top is the slabs' top (`y`); the slabs go unseen over it (Stands.underTerrace).
function Stands.terraces(map,y,color,material)
 local old=map:FindFirstChild('HubTerraces');if old then old:Destroy() end
 local folder=Instance.new('Folder');folder.Name='HubTerraces'
 local T=Stands.TERRACE
 for i,row in ipairs(Stands.ROWS) do
  local first=Stands.PLACE[row[1]]
  local face=Vector3.new(first[3],0,first[4]).Unit
  local across=Vector3.new(-face.Z,0,face.X) -- the slabs' RightVector
  local a0,a1,f0,f1=math.huge,-math.huge,math.huge,-math.huge
  for _,id in ipairs(row) do
   local p=Stands.PLACE[id];local s=Stands.SLAB_SIZE[id] or Stands.SLAB_SIZE.default
   local c=Vector3.new(p[1],0,p[2])
   local a,f=c:Dot(across),c:Dot(face)
   a0=math.min(a0,a-s[1]/2);a1=math.max(a1,a+s[1]/2)
   f0=math.min(f0,f-s[2]/2);f1=math.max(f1,f+s[2]/2)
  end
  a0-=T.side;a1+=T.side;f0-=T.back;f1+=T.front
  local mid=across*(a0+a1)/2+face*(f0+f1)/2
  local at=Vector3.new(mid.X,y-T.thick/2,mid.Z)
  local part=Instance.new('Part');part.Name='Terrace'..i;part.Anchored=true;part.CanTouch=false;part.CastShadow=false
  part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
  part.Material=material;part.Color=color
  part.Size=Vector3.new(a1-a0,T.thick,f1-f0)
  part.CFrame=CFrame.lookAt(at,at+face)
  part.Parent=folder
 end
 folder.Parent=map
 return folder
end
-- A slab over a terrace goes unseen (its top is the terrace's: two faces at
-- one height would flicker).
function Stands.underTerrace(map,slab)
 if map:FindFirstChild('HubTerraces') then slab.Transparency=1 end
end
function Stands.arrange(map)
 if map:GetAttribute('HubArranged') then return end
 local models=map:FindFirstChild('StationModels')
 local like
 for id,name in pairs(SLAB_OF) do
  local slab=map:FindFirstChild(name,true)
  if slab and slab:IsA('BasePart') and Stands.PLACE[id] then
   like=like or slab
   local to=Stands.frame(id,slab.Position.Y)
   local delta=to*slab.CFrame:Inverse()
   slab.CFrame=to
   -- (What stood on it goes with it: its old hand-built stand and the
   -- station part it had; the server's quiet anchors stay where they are.)
   local stand=models and STAND_OF[name] and models:FindFirstChild(STAND_OF[name])
   if stand then carry(stand,delta) end
   local station=PART_OF[name] and map:FindFirstChild(PART_OF[name])
   if station and station:IsA('BasePart') then carry(station,delta) end
   -- (The sell counter is the workspace's Converter, not the map's;
   -- Stands.sellKiosk sets it at the counter once the building stands.)
   if name=='SellSlab' then
    local converter=workspace:FindFirstChild('Converter')
    if converter and converter:IsA('BasePart') then carry(converter,delta) end
   end
  end
 end
 if like then
  local ok,err=pcall(Stands.terraces,map,like.Position.Y+like.Size.Y/2,like.Color,like.Material)
  if ok then
   for _,name in pairs(SLAB_OF) do
    local slab=map:FindFirstChild(name,true)
    if slab and slab:IsA('BasePart') then Stands.underTerrace(map,slab) end
   end
  else warn('[Hub] terraces: '..tostring(err)) end
 end
 -- (Only the station's spawn, the one by the hatch.)
 local spawn=workspace:FindFirstChildWhichIsA('SpawnLocation',true)
 if spawn and Vector2.new(spawn.Position.X,spawn.Position.Z).Magnitude<60 then
  local p=spawn.Position
  spawn.CFrame=CFrame.lookAt(p,p+Stands.SPAWN_LOOK)
 end
 map:SetAttribute('HubArranged',true)
end
-- A building's name over it, as the tier shops wear theirs (blind playtest,
-- Dec 5: the shell shop and the drone bay were the two the intro sends you
-- to and the only two with no name on them; the bay was a bare block).
local function nameBoard(part,text,up,color)
 local old=part:FindFirstChild('StoreTitle');if old then old:Destroy() end
 local board=Instance.new('BillboardGui')
 board.Name='StoreTitle';board.Size=UDim2.fromScale(16,2.6);board.StudsOffsetWorldSpace=Vector3.new(0,up,0)
 board.AlwaysOnTop=false;board.LightInfluence=0;board.MaxDistance=160;board.ResetOnSpawn=false
 local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1)
 t.Text=text;t.TextScaled=true;t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
 t.TextColor3=color;t.TextStrokeTransparency=1;t.Parent=board
 local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(26,24,30);stroke.Thickness=3;stroke.Parent=t
 board.Parent=part
 return board
end
function Stands.stockStation(map)
 local slab=map:FindFirstChild('StockSlab',true)
 local a=math.rad(67.5)
 local frame=slab and hubFrame(slab) or CFrame.lookAt(Vector3.new(math.cos(a)*40,4,math.sin(a)*40),Vector3.new(0,4,0))
 -- (Map.StockShop is the authored Folder holding StockSlab, so the station
 -- is its own part, StockStation: reusing anything named StockShop took the
 -- Folder, and setting Anchored on it stopped the server's start.)
 local found=map:FindFirstChild('StockStation')
 local station=(found and found:IsA('BasePart')) and found or Instance.new('Part')
 station.Name='StockStation';station.Anchored=true;station.CanCollide=true;station.CanTouch=false;station.CastShadow=true
 station.Material=Enum.Material.SmoothPlastic;station.Color=STOCK_BLUE;station.Size=Vector3.new(6,3,4)
 station.TopSurface=Enum.SurfaceType.Smooth;station.BottomSurface=Enum.SurfaceType.Smooth
 station.CFrame=frame*CFrame.new(0,1.5,0)
 station:SetAttribute('Interaction','Stock')
 local prompt=station:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
 prompt.ActionText='Shop';prompt.ObjectText='Shell Shop';prompt.HoldDuration=0;prompt.MaxActivationDistance=12
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.RequiresLineOfSight=false;prompt.Enabled=true
 prompt.Parent=station
 nameBoard(station,'SHELL SHOP',13+Stands.lift('Stock'),STOCK_BLUE:Lerp(Color3.new(1,1,1),.15))
 station.Parent=map
 return station
end
-- The Shield Shop (owner, Dec 3; Shops.unlockArea): where drone cores
-- extend your shield over the next ore area. It is a war table (owner:
-- "how about like a war table thing where it is a hologram"), since made
-- of the map alone (below), in the courtyard's right wing (Stands.PLACE),
-- on a slab like the others (made here; the authored map has none for it).
-- Each client floats its own small
-- copy of the ground over it (ShopView.areas: what is locked differs by
-- player). Over the table hangs a drone core, a white sphere outlined in
-- black as the cores are drawn everywhere, lighting it. Interaction
-- 'Areas' opens ShopView.areas. The station part's attributes say where
-- the hologram goes (HoloY: its top over the part's middle; HoloDepth:
-- how far down it runs; HoloSize: studs across).
local CORE_INK=Color3.fromRGB(24,22,28)
Stands.AREA_TABLE={height=3.2,map=10}
function Stands.areaStation(map)
 local T=Stands.AREA_TABLE
 local slab=map:FindFirstChild('AreaSlab',true)
 if not slab then
  local like=map:FindFirstChild('StockSlab',true)
  slab=Instance.new('Part');slab.Name='AreaSlab';slab.Anchored=true;slab.CanTouch=false
  slab.TopSurface=Enum.SurfaceType.Smooth;slab.BottomSurface=Enum.SurfaceType.Smooth
  slab.Size=like and like.Size or Vector3.new(14,.1,14)
  slab.Color=like and like.Color or Color3.fromRGB(222,213,194);slab.Material=like and like.Material or Enum.Material.SmoothPlastic
  local y=like and like.Position.Y or 4.1
  slab.CFrame=Stands.frame('Areas',y)
  slab.Parent=map
  Stands.underTerrace(map,slab)
 end
 local top=slab.Position.Y+slab.Size.Y/2
 local at=Vector3.new(slab.Position.X,top+T.height/2,slab.Position.Z)
 for _,name in ipairs({'AreaKiosk','AreaCore','AreaTableTop','AreaTableRim'}) do local old=map:FindFirstChild(name);if old then old:Destroy() end end
 local found=map:FindFirstChild('AreaStation')
 if found then found:Destroy() end
 -- (Owner, Dec 3, later: "in the hologram remove the war table, and just
 -- have it be the pieces extending all the way down". There is no table:
 -- the map's cells stand on the slab as columns, each client's own. The
 -- station is the unseen block they fill, square to the world as the map
 -- is, so you walk round it and not through it.)
 local station=Instance.new('Part');station.Name='AreaStation';station.Anchored=true;station.CanTouch=false;station.CastShadow=false
 station.Transparency=1;station.CanCollide=true;station.Size=Vector3.new(T.map,T.height,T.map);station.CFrame=CFrame.new(at)
 station:SetAttribute('Interaction','Areas')
 station:SetAttribute('HoloY',T.height/2);station:SetAttribute('HoloDepth',T.height);station:SetAttribute('HoloSize',T.map)
 local prompt=Instance.new('ProximityPrompt')
 prompt.ActionText='Open';prompt.ObjectText='Shield Shop';prompt.HoldDuration=0;prompt.MaxActivationDistance=15
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.RequiresLineOfSight=false;prompt.Enabled=true
 prompt.Parent=station
 -- Its name floats over it, as the shops' do, and what it takes.
 local board=Instance.new('BillboardGui')
 -- (It hangs from the core over the table, below. Playtest, Dec 9: 4 studs
 -- over it, at the table it sat at the top of the screen behind the bag
 -- bar, its DRONE CORES across the MASTER SHOP name beyond; at 8 it is out
 -- of that view and still reads over its core from across the courtyard.)
 board.Name='StoreTitle';board.Size=UDim2.fromScale(16,4);board.StudsOffsetWorldSpace=Vector3.new(0,8,0)
 board.AlwaysOnTop=false;board.LightInfluence=0;board.MaxDistance=160;board.ResetOnSpawn=false
 local function line(text,y,h,name)
  local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.Position=UDim2.fromScale(0,y);t.Size=UDim2.fromScale(1,h)
  t.Text=text;t.TextScaled=true;t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  t.TextColor3=Color3.new(1,1,1);t.TextStrokeTransparency=1;t.Parent=board
  local stroke=Instance.new('UIStroke');stroke.Color=CORE_INK;stroke.Thickness=3;stroke.Parent=t
 end
 -- (Gate: each client writes NEEDS n CORES in it while its player's cores
 -- are short of the first ground, TutorialView; Dec 9.)
 line('SHIELD SHOP',0,.64,'Name');line('DRONE CORES',.66,.34,'Gate')
 station.Parent=map
 -- The core over the table (a Highlight draws its black outline).
 local core=Instance.new('Part');core.Name='AreaCore';core.Shape=Enum.PartType.Ball;core.Anchored=true
 core.CanCollide=false;core.CanTouch=false;core.CanQuery=false;core.CastShadow=false
 core.Material=Enum.Material.SmoothPlastic;core.Color=Color3.new(1,1,1);core.Size=Vector3.new(2.6,2.6,2.6)
 core.CFrame=CFrame.new(at.X,top+T.height+14,at.Z) -- (over the shop's camera, so it never hides the map)
 local outline=Instance.new('Highlight');outline.FillTransparency=1;outline.OutlineColor=CORE_INK;outline.OutlineTransparency=0
 outline.DepthMode=Enum.HighlightDepthMode.Occluded;outline.Parent=core
 local light=Instance.new('PointLight');light.Color=Color3.fromRGB(190,220,255);light.Brightness=1.2;light.Range=30;light.Shadows=false;light.Parent=core
 -- (The name hangs from the core: the table is a cylinder lying on its
 -- side, and an offset from it came out sideways.)
 board.Adornee=core;board.Parent=core
 core.Parent=map
 return station
end
-- The Merge Machine (owner, Dec 6: "you unlock the merge machine after you
-- get like 4 drones. and it lets you merge drone cores into a different
-- colored core"; then, of a MERGE sheet in the drone bay: "merge machine
-- should not be a panel. it is a machine dude"). It stands beside the
-- Drone Bay at the back of the courtyard's left wing (Stands.PLACE; its
-- name floats lower than the bay's, so the two never meet), on a slab like
-- the others, made here. One press a recipe,
-- side by side on a dark base: two cores of the colour that goes in sit in
-- the press's top, a dark stack rises between them and the core that comes
-- out floats over it, all drawn as the cores are everywhere (balls outlined
-- in black). You merge by holding the press's own prompt (Server
-- scene.mergeAt); nothing opens. The cores sink in and the new one swells
-- (Stands.mergePulse). The returned station is the unseen block round it;
-- its `presses[level]` are the parts that carry the prompts.
function Stands.mergeStation(map,cores,mergeAt)
 for _,name in ipairs({'MergeMachine','MergeSlab'}) do local old=map:FindFirstChild(name);if old then old:Destroy() end end
 local like=map:FindFirstChild('StockSlab',true)
 local slab=Instance.new('Part');slab.Name='MergeSlab';slab.Anchored=true;slab.CanTouch=false
 slab.TopSurface=Enum.SurfaceType.Smooth;slab.BottomSurface=Enum.SurfaceType.Smooth
 local size=Stands.SLAB_SIZE.Merge
 slab.Size=Vector3.new(size[1],like and like.Size.Y or .1,size[2])
 slab.Color=like and like.Color or Color3.fromRGB(222,213,194);slab.Material=like and like.Material or Enum.Material.SmoothPlastic
 local y=like and like.Position.Y or 4.1
 local frame=Stands.frame('Merge',y)
 slab.CFrame=frame;slab.Parent=map
 Stands.underTerrace(map,slab)
 local top=slab.Size.Y/2
 local model=Instance.new('Model');model.Name='MergeMachine'
 local INK=Color3.fromRGB(38,40,48)
 local WHITE=Color3.fromRGB(236,238,240)
 local function part(name,size,at,color,shape)
  local q=Instance.new('Part');q.Name=name;q.Anchored=true;q.CanTouch=false;q.CanQuery=false;q.CastShadow=true
  q.TopSurface=Enum.SurfaceType.Smooth;q.BottomSurface=Enum.SurfaceType.Smooth
  q.Material=Enum.Material.SmoothPlastic;q.Color=color;q.Size=size
  if shape then q.Shape=shape end
  q.CFrame=frame*at;q.Parent=model
  return q
 end
 local station=part('MergeStation',Vector3.new(12,6,4.6),CFrame.new(0,top+3,0),WHITE)
 station.Transparency=1;station.CastShadow=false;station.CanCollide=false
 part('Base',Vector3.new(12,.8,4.6),CFrame.new(0,top+.4,0),INK)
 -- The cores, in one Model under one Highlight (their black outline).
 local balls=Instance.new('Model');balls.Name='Cores';balls.Parent=model
 local outline=Instance.new('Highlight');outline.FillTransparency=1;outline.OutlineColor=CORE_INK;outline.OutlineTransparency=0
 outline.DepthMode=Enum.HighlightDepthMode.Occluded;outline.Parent=balls
 local function ball(name,size,at,color)
  local q=part(name,Vector3.one*size,at,color,Enum.PartType.Ball)
  q.CanCollide=false;q.CastShadow=false;q.Parent=balls
  return q
 end
 local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
 local presses={}
 for level=1,#cores-1 do
  local x=(level-(#cores)/2)*6.2
  local from,to=cores[level],cores[level+1]
  local press=part('Press'..level,Vector3.new(4.4,2.6,3.6),CFrame.new(x,top+.8+1.3,0),WHITE)
  part('Tray'..level,Vector3.new(3.8,.2,3),CFrame.new(x,top+.8+2.7,0),INK)
  local stack=part('Stack'..level,Vector3.new(1.8,1,1),CFrame.new(x,top+.8+3.7,0)*CFrame.Angles(0,0,math.pi/2),INK,Enum.PartType.Cylinder)
  stack.Size=Vector3.new(1.8,1,1)
  local ins={ball('In'..level..'a',1.3,CFrame.new(x-1.25,top+.8+3.3,0),rgb(from.color)),ball('In'..level..'b',1.3,CFrame.new(x+1.25,top+.8+3.3,0),rgb(from.color))}
  local out=ball('Out'..level,1.9,CFrame.new(x,top+.8+5.9,0),rgb(to.color))
  local light=Instance.new('PointLight');light.Color=rgb(to.color);light.Brightness=.8;light.Range=10;light.Shadows=false;light.Parent=out
  local prompt=Instance.new('ProximityPrompt')
  prompt.Name='MergePrompt';prompt.ObjectText='Merge Machine';prompt.ActionText='Merge 2 '..string.lower(from.name)..' cores'
  prompt.HoldDuration=.6;prompt.MaxActivationDistance=9;prompt.RequiresLineOfSight=false
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.Enabled=true
  -- (Toward the deck's middle, where you stand.)
  prompt.UIOffset=Vector2.new(0,0);prompt.Parent=press
  press:SetAttribute('MergeLevel',level)
  presses[level]={part=press,prompt=prompt,ins=ins,out=out,rest={ins[1].CFrame,ins[2].CFrame},outSize=out.Size}
 end
 -- Its name floats over it, as the shops' do, and what opens it.
 local board=Instance.new('BillboardGui')
 board.Name='StoreTitle';board.Size=UDim2.fromScale(16,4);board.StudsOffsetWorldSpace=Vector3.new(0,7.6+Stands.lift('Merge'),0)
 board.AlwaysOnTop=false;board.LightInfluence=0;board.MaxDistance=160;board.ResetOnSpawn=false
 local function line(text,at,h)
  local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Position=UDim2.fromScale(0,at);t.Size=UDim2.fromScale(1,h)
  t.Text=text;t.TextScaled=true;t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  t.TextColor3=Color3.new(1,1,1);t.TextStrokeTransparency=1;t.Parent=board
  local stroke=Instance.new('UIStroke');stroke.Color=CORE_INK;stroke.Thickness=3;stroke.Parent=t
 end
 line('MERGE MACHINE',0,.64);line(mergeAt..' DRONE CORES',.66,.34)
 board.Adornee=station;board.Parent=station
 model.PrimaryPart=station
 model.Parent=map
 Stands.mergePresses=presses
 return station,presses
end
-- A merge at press `level`: its two cores sink into the tray and come back,
-- and the core over it swells.
function Stands.mergePulse(level)
 local press=Stands.mergePresses and Stands.mergePresses[level]
 if not press or press.busy then return end
 press.busy=true
 local TS=game:GetService('TweenService')
 local down=TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
 for i,b in ipairs(press.ins) do
  TS:Create(b,down,{CFrame=press.rest[i]*CFrame.new(0,-1.1,0)+(press.out.Position-b.Position)*Vector3.new(.55,0,.55),Size=Vector3.one*.5}):Play()
 end
 task.delay(.3,function()
  if not press.out.Parent then return end
  press.out.Size=press.outSize*1.7
  TS:Create(press.out,TweenInfo.new(.7,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=press.outSize}):Play()
  task.wait(.6)
  for i,b in ipairs(press.ins) do
   if b.Parent then b.CFrame=press.rest[i]*CFrame.new(0,-1.1,0);TS:Create(b,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{CFrame=press.rest[i],Size=Vector3.one*1.3}):Play() end
  end
  task.wait(.5)
  press.busy=false
 end)
end
-- The shops (Shops.STORES; owner, Dec 3: "basic shop, advanced shop etc
-- ... you can reuse and recolor the shop models"). Bee Swarm's shops are
-- one building in different colours (docs/research/beeswarm/shop_media).
-- Each shop stands on its slab of the station's ring in its colour, its name
-- over it; since Dec 6 each has a building of its own (Stands.building below). Interaction 'Store<id>' opens
-- ShopView.gear on that shop's shelf.
Stands.STORE_SLABS={Basic='VacuumSlab',Advanced='CrewSlab',Expert='PackSlab',Master='PrestigeSlab'}
Stands.STORE_DECOR={Basic='Vacuum',Advanced='Crew'}
Stands.STORE_STANDS={Basic='QuartzWorkshop',Advanced='StarShop',Expert='PackCounter',Master='PrestigePortal'}
function Stands.storeStation(map,st,existing)
 local slab=map:FindFirstChild(Stands.STORE_SLABS[st.id],true)
 if not (slab or existing) then return nil end
 local station=existing or map:FindFirstChild('Store'..st.id) or Instance.new('Part')
 if not existing then
  station.Name='Store'..st.id;station.Size=Vector3.new(6,3,4)
  station.CFrame=hubFrame(slab)*CFrame.new(0,1.5,0)
  station.Parent=map
 end
 station.Anchored=true;station.CanCollide=true;station.CanTouch=false;station.CastShadow=true;station.Transparency=0
 station.Material=Enum.Material.SmoothPlastic;station.Color=Color3.fromRGB(table.unpack(st.color))
 station:SetAttribute('Interaction','Store'..st.id);station:SetAttribute('StoreId',st.id);station:SetAttribute('ShopKey',nil)
 for _,c in ipairs(station:GetChildren()) do if c.Name=='ShopSign' or c:IsA('SurfaceGui') then c:Destroy() end end
 local prompt=station:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
 prompt.ActionText='Shop';prompt.ObjectText=st.title
 prompt.HoldDuration=0;prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.Enabled=true;prompt.Parent=station
 -- Its name floats over the kiosk (no box: Builder Sans heavy, ink outline,
 -- in its colour; Master's in gold), and under it the drones it needs.
 local board=station:FindFirstChild('StoreTitle') or Instance.new('BillboardGui')
 board.Name='StoreTitle';board.Size=UDim2.fromScale(16,4);board.StudsOffsetWorldSpace=Vector3.new(0,13+Stands.lift(st.id),0)
 board.AlwaysOnTop=false;board.LightInfluence=0;board.MaxDistance=160;board.ResetOnSpawn=false;board.Parent=station
 for _,c in ipairs(board:GetChildren()) do c:Destroy() end
 local ink=Color3.fromRGB(26,24,30)
 local color=st.id=='Master' and Color3.fromRGB(255,206,84) or Color3.fromRGB(table.unpack(st.color)):Lerp(Color3.new(1,1,1),.15)
 local function line(text,y,h,c,name)
  local t=Instance.new('TextLabel');t.Name=name or 'Name';t.BackgroundTransparency=1;t.Position=UDim2.fromScale(0,y);t.Size=UDim2.fromScale(1,h)
  t.Text=text;t.TextScaled=true;t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  t.TextColor3=c;t.TextStrokeTransparency=1;t.Parent=board
  local stroke=Instance.new('UIStroke');stroke.Color=ink;stroke.Thickness=3;stroke.Parent=t
 end
 line(string.upper(st.title),0,.64,color)
 -- (Shown by each client only while its player's cores are short: TutorialView.)
 if st.drones>0 then line('NEEDS '..st.drones..' CORES',.66,.34,Color3.new(1,1,1),'Gate') end
 return station
end
-- The shop buildings (owner, Dec 6: "give them all custom modeled ones based on
-- primitives. USE UNIONS AND NEGATES to get unique hollowed out shapes ... the
-- first can just be a rectangle ... keep them simple"). Each shop is one solid
-- carved hollow with negates (GeometryService), in its own colour, the cut faces
-- a paler tint of it so the hollow reads; an ink roof or foot and a pale counter
-- are plain parts. Local space: the footprint's centre on the slab, -Z toward
-- the hub, about 12-13 studs across so it sits inside the 14-stud slab.
--   Basic     a box, hollow, a wide window over its counter
--   Advanced  a vault: a cylinder on its side, the lower part cut off, the front an open arch
--   Expert    an inverted pyramid: a box with four wedges cut off so it narrows to its foot, a bowl out of the top
--   Master    a geode: a hollow ball, its front sliced off, gold inside, on a drum
--   Stock     the Shell Shop, a drum: an upright cylinder, hollow, a slot round the front, under a disc roof
local Geometry=game:GetService('GeometryService')
local BUILD_INK=Color3.fromRGB(30,28,34)
local BLOCK,CYL,BALL=Enum.PartType.Block,Enum.PartType.Cylinder,Enum.PartType.Ball
local UPRIGHT=CFrame.Angles(0,0,math.pi/2) -- a cylinder's axis is X: this stands it up
local function lit(c,k) return c:Lerp(Color3.new(1,1,1),k) end
local function piece(shape,size,cf,color)
 local p=Instance.new('Part');p.Shape=shape;p.Size=size;p.CFrame=cf;p.Color=color
 p.Anchored=true;p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 return p
end
local function wedge(size,cf,color)
 local w=Instance.new('WedgePart');w.Size=size;w.CFrame=cf;w.Color=color;w.Anchored=true;w.Material=Enum.Material.SmoothPlastic
 return w
end
local CARVE={CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition,RenderFidelity=Enum.RenderFidelity.Precise,SplitApart=false}
-- The solids unioned, then the negates taken out of them.
local function carve(name,solids,negates)
 local base=solids[1]
 if #solids>1 then base=Geometry:UnionAsync(base,table.move(solids,2,#solids,1,{}),CARVE)[1] end
 local out=#negates>0 and Geometry:SubtractAsync(base,negates,CARVE)[1] or base
 out.Name=name;out.UsePartColor=false;out.Anchored=true;out.CastShadow=true;out.CanTouch=false
 for _,p in ipairs(solids) do if p~=out then p:Destroy() end end
 for _,p in ipairs(negates) do p:Destroy() end
 return out
end
-- The four wedges that turn a box (t across, h tall, from y0) into an upside-down
-- frustum, f across at its foot: each takes the triangle between a side's top
-- edge and the foot's edge.
local function frustumCuts(h,t,f,y0,color)
 local cuts,run={},(t-f)/2
 for i=0,3 do
  cuts[#cuts+1]=wedge(Vector3.new(t+2,h,run),CFrame.Angles(0,i*math.pi/2,0)*CFrame.new(0,y0+h/2,-(f/2+run/2))*CFrame.Angles(0,math.pi,0),color)
 end
 return cuts
end
local BUILDINGS={}
BUILDINGS.Basic=function(body)
 local inside=lit(body,.55)
 return {
  carve('Shell',{piece(BLOCK,Vector3.new(12,9,10),CFrame.new(0,4.5,0),body)},{
   piece(BLOCK,Vector3.new(10.8,7.8,8.8),CFrame.new(0,4.5,0),inside),
   piece(BLOCK,Vector3.new(9,4.2,3),CFrame.new(0,5.4,-4.6),inside),
  }),
  piece(BLOCK,Vector3.new(13,.8,11.4),CFrame.new(0,9.4,-.4),BUILD_INK),
  piece(BLOCK,Vector3.new(9.8,.5,2.2),CFrame.new(0,3.3,-4.6),lit(body,.8)),
 }
end
BUILDINGS.Advanced=function(body)
 local inside=lit(body,.55)
 local along=CFrame.Angles(0,math.pi/2,0) -- the cylinder's axis along Z
 return {
  carve('Shell',{piece(CYL,Vector3.new(10,13,13),CFrame.new(0,1.5,0)*along,body)},{
   piece(CYL,Vector3.new(10.4,11.4,11.4),CFrame.new(0,1.5,-1)*along,inside),
   piece(BLOCK,Vector3.new(16,8,14),CFrame.new(0,-4,0),inside),
  }),
  piece(BLOCK,Vector3.new(10,.5,2),CFrame.new(0,3.3,-4.2),lit(body,.8)),
  piece(BLOCK,Vector3.new(9.6,3,1.6),CFrame.new(0,1.5,-4.2),body:Lerp(Color3.new(),.25)),
 }
end
BUILDINGS.Expert=function(body)
 local inside=lit(body,.5)
 local H,top,foot=9,13,4
 local negates=frustumCuts(H,top,foot,0,body)
 negates[#negates+1]=carve('Bowl',{piece(BLOCK,Vector3.new(top-1.4,H,top-1.4),CFrame.new(0,1.6+H/2,0),inside)},frustumCuts(H,top-1.4,foot-1.4,1.6,inside))
 negates[#negates+1]=piece(BLOCK,Vector3.new(6,3.4,6),CFrame.new(0,5.6,-5),inside)
 return {
  carve('Shell',{piece(BLOCK,Vector3.new(top,H,top),CFrame.new(0,H/2,0),body)},negates),
  piece(BLOCK,Vector3.new(foot+1.2,.6,foot+1.2),CFrame.new(0,.3,0),BUILD_INK),
 }
end
BUILDINGS.Master=function(body)
 local gold=Color3.fromRGB(255,206,84)
 return {
  carve('Shell',{piece(BALL,Vector3.new(12,12,12),CFrame.new(0,7,0),body)},{
   piece(BALL,Vector3.new(10.6,10.6,10.6),CFrame.new(0,7,0),gold),
   piece(BLOCK,Vector3.new(14,14,6),CFrame.new(0,7,-6.6),gold),
  }),
  piece(CYL,Vector3.new(1.4,7,7),CFrame.new(0,.7,0)*UPRIGHT,BUILD_INK),
  piece(CYL,Vector3.new(.5,8.4,8.4),CFrame.new(0,4.6,-.4)*UPRIGHT,lit(gold,.3)),
 }
end
BUILDINGS.Stock=function(body)
 local inside=lit(body,.55)
 return {
  carve('Shell',{piece(CYL,Vector3.new(9,12,12),CFrame.new(0,4.5,0)*UPRIGHT,body)},{
   piece(CYL,Vector3.new(8,10.8,10.8),CFrame.new(0,4.5,0)*UPRIGHT,inside),
   piece(BLOCK,Vector3.new(9.5,4.4,8),CFrame.new(0,5.4,-5),inside),
  }),
  piece(CYL,Vector3.new(.8,14,14),CFrame.new(0,9.4,0)*UPRIGHT,BUILD_INK),
  piece(CYL,Vector3.new(.5,10.4,10.4),CFrame.new(0,3.3,0)*UPRIGHT,lit(body,.8)),
 }
end
-- (Blind playtest, Dec 10: the intro's dots lead to the Drone Bay's door,
-- and walking on took you inside the hangar: the camera was squeezed into
-- it, the screen was its pale inside wall and the E prompt was gone. An
-- unseen wall across the door; the camera and clicks pass it.)
local function doorStop(size,cf)
 local p=piece(BLOCK,size,cf,BUILD_INK)
 p.Name='DoorStop';p.Transparency=1;p.CastShadow=false;p.CanTouch=false;p.CanQuery=false
 return p
end
-- The Drone Bay (Dec 7: it was "a green block for now"): a hangar, a box
-- hollow with a door to the floor at its front, and a landing pad on its
-- roof, an ink disc ringed pale, for the drones it fits.
BUILDINGS.Bay=function(body)
 local inside=lit(body,.55)
 return {
  carve('Shell',{piece(BLOCK,Vector3.new(13,8,10),CFrame.new(0,4,0),body)},{
   piece(BLOCK,Vector3.new(11.8,6.8,8.8),CFrame.new(0,4,0),inside),
   piece(BLOCK,Vector3.new(9,6.2,3),CFrame.new(0,3.1,-4.6),inside),
  }),
  piece(CYL,Vector3.new(.6,9,9),CFrame.new(0,8.3,0)*UPRIGHT,BUILD_INK),
  piece(CYL,Vector3.new(.62,6.6,6.6),CFrame.new(0,8.3,0)*UPRIGHT,lit(body,.8)),
  piece(CYL,Vector3.new(.64,5.2,5.2),CFrame.new(0,8.3,0)*UPRIGHT,BUILD_INK),
  doorStop(Vector3.new(9,6.2,.6),CFrame.new(0,3.1,-4.7)),
 }
end
-- The Research Station (owner, Dec 8: "make sure this research stand has a
-- large vial over it"): a low lab, a box hollow with a wide window over its
-- counter, and standing on its roof in a dark collar the vial, taller than
-- the lab: a glass tube six studs across, two thirds full of lit research
-- green with a few bubbles held in it, a dark cap, three dark struts from
-- the collar up its sides. It is seen from across the deck and stands for
-- what the station does. Nothing on it moves (one shared world).
local VIAL_GLASS=Color3.fromRGB(214,240,232)
BUILDINGS.Research=function(body)
 local inside=lit(body,.55)
 local liquid=lit(body,.12)
 local parts={
  carve('Shell',{piece(BLOCK,Vector3.new(12.5,7,10),CFrame.new(0,3.5,0),body)},{
   piece(BLOCK,Vector3.new(11.3,5.8,8.8),CFrame.new(0,3.5,0),inside),
   piece(BLOCK,Vector3.new(9.5,3.6,3),CFrame.new(0,4.3,-4.6),inside),
  }),
  piece(BLOCK,Vector3.new(13.4,.7,11),CFrame.new(0,7.3,-.2),BUILD_INK),
  piece(BLOCK,Vector3.new(10.2,.5,2.2),CFrame.new(0,2.5,-4.6),lit(body,.8)),
  -- The collar the vial stands in.
  piece(CYL,Vector3.new(1.6,8.4,8.4),CFrame.new(0,8.4,.4)*UPRIGHT,BUILD_INK),
  piece(CYL,Vector3.new(.3,7.4,7.4),CFrame.new(0,9.3,.4)*UPRIGHT,lit(body,.5)),
 }
 local base,tall=9.2,13
 local glass=piece(CYL,Vector3.new(tall,6,6),CFrame.new(0,base+tall/2,.4)*UPRIGHT,VIAL_GLASS)
 glass.Name='VialGlass';glass.Material=Enum.Material.Glass;glass.Transparency=.55;glass.CastShadow=false
 table.insert(parts,glass)
 local fill=tall*.68
 local juice=piece(CYL,Vector3.new(fill,5.2,5.2),CFrame.new(0,base+.2+fill/2,.4)*UPRIGHT,liquid)
 -- (Solid: Roblox draws no see-through part behind Glass, so at .08 the
 -- liquid vanished inside the vial; seen in a muted look, Dec 8.)
 juice.Name='VialLiquid';juice.Material=Enum.Material.Neon;juice.Transparency=0;juice.CastShadow=false
 table.insert(parts,juice)
 local light=Instance.new('PointLight');light.Color=body;light.Brightness=1.4;light.Range=26;light.Shadows=false;light.Parent=juice
 -- The meniscus, a paler disc on the top of the liquid, and a few bubbles.
 local top=piece(CYL,Vector3.new(.12,5.3,5.3),CFrame.new(0,base+.2+fill,.4)*UPRIGHT,lit(body,.55))
 top.Material=Enum.Material.Neon;top.CastShadow=false;table.insert(parts,top)
 for i,b in ipairs({{-1.3,3.2,-1.1,.9},{1.1,5.6,.6,.7},{-.4,7.4,1.4,.55},{1.5,1.8,-.8,.6},{.2,4.4,-1.9,.45}}) do
  local bubble=piece(BALL,Vector3.one*b[4],CFrame.new(b[1],base+b[2],.4+b[3]),lit(body,.7))
  bubble.Name='Bubble'..i;bubble.Material=Enum.Material.Neon;bubble.CastShadow=false
  table.insert(parts,bubble)
 end
 -- The cap: a dark band and a stopper.
 table.insert(parts,piece(CYL,Vector3.new(1.2,6.7,6.7),CFrame.new(0,base+tall+.4,.4)*UPRIGHT,BUILD_INK))
 table.insert(parts,piece(CYL,Vector3.new(1.1,3.2,3.2),CFrame.new(0,base+tall+1.5,.4)*UPRIGHT,lit(body,.35)))
 -- Three struts from the collar up the glass.
 for k=0,2 do
  local a=k*math.pi*2/3+math.pi/2
  local x,z=math.cos(a)*3.35,math.sin(a)*3.35+.4
  table.insert(parts,piece(BLOCK,Vector3.new(.45,tall-1,.45),CFrame.new(x,base+(tall-1)/2,z),BUILD_INK))
 end
 for _,q in ipairs(parts) do q.CanCollide=q.Name=='Shell' or q.Name=='Part';q.CanQuery=q.CanCollide end
 -- (Where its name hangs: over the stopper, square to the building.)
 local anchor=piece(BLOCK,Vector3.one*.2,CFrame.new(0,base+tall+2,.4),body)
 anchor.Name='VialTop';anchor.Transparency=1;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CastShadow=false
 table.insert(parts,anchor)
 return parts
end
-- The sell station (owner, Dec 8: "model a new sell station in the simple
-- style"; it was the red Blender kiosk): a coin box. A red box, hollow, a
-- wide counter window at its front, and in a slot in its roof a big gold
-- coin standing on edge, face to the hub, half sunk in, a pale ring on each
-- face: you put rock in, money comes out, and it reads from across the
-- field. Gold is cash (Flat.VIVID). On the ground it has a second window
-- and counter at its back, the field side (`both`), where the back counter
-- stands (Stands.groundSell).
BUILDINGS.Sell=function(body,both)
 local inside=lit(body,.55)
 local gold=Color3.fromRGB(255,198,60)
 local along=CFrame.Angles(0,math.pi/2,0) -- a cylinder's axis along Z: its face to the hub
 local negates={
  piece(BLOCK,Vector3.new(10.8,6.8,8.8),CFrame.new(0,4,0),inside),
  piece(BLOCK,Vector3.new(9,3.6,3),CFrame.new(0,4.6,-4.6),inside),
  piece(BLOCK,Vector3.new(8,2,1.6),CFrame.new(0,7.6,0),inside),
 }
 if both then negates[#negates+1]=piece(BLOCK,Vector3.new(9,3.6,3),CFrame.new(0,4.6,4.6),inside) end
 local parts={
  carve('Shell',{piece(BLOCK,Vector3.new(12,8,10),CFrame.new(0,4,0),body)},negates),
  piece(BLOCK,Vector3.new(13,.6,11),CFrame.new(0,.3,0),BUILD_INK),
  piece(BLOCK,Vector3.new(9.8,.5,2.2),CFrame.new(0,3,-4.6),lit(body,.8)),
  piece(CYL,Vector3.new(1,7.4,7.4),CFrame.new(0,10.1,0)*along,gold),
  piece(CYL,Vector3.new(1.08,5.2,5.2),CFrame.new(0,10.1,0)*along,lit(gold,.45)),
  piece(CYL,Vector3.new(1.16,3.6,3.6),CFrame.new(0,10.1,0)*along,gold),
 }
 if both then parts[#parts+1]=piece(BLOCK,Vector3.new(9.8,.5,2.2),CFrame.new(0,3,4.6),lit(body,.8)) end
 for _,p in ipairs(parts) do if p:IsA('BasePart') and p.Name~='Shell' then p.CanTouch=false end end
 return parts
end
-- The Deco Shop (owner, Dec 8: "add a rotating deco shop like grow a
-- garden"): a pink greenhouse, a box hollow with a wide window over its
-- counter, a glass gable roof, flower boxes under the window, and growing up
-- through the roof a blossom tree whose canopy stands twice the house's
-- height: what it sells, seen from across the deck.
BUILDINGS.Decor=function(body)
 local inside=lit(body,.55)
 local bark=Color3.fromRGB(124,88,62)
 local glass=Color3.fromRGB(214,240,232)
 local parts={
  carve('Shell',{piece(BLOCK,Vector3.new(13,7,10),CFrame.new(0,3.5,0),body)},{
   piece(BLOCK,Vector3.new(11.8,5.8,8.8),CFrame.new(0,3.5,0),inside),
   piece(BLOCK,Vector3.new(10,3.6,3),CFrame.new(0,4.3,-4.6),inside),
  }),
  piece(BLOCK,Vector3.new(13.8,.6,10.8),CFrame.new(0,7.3,0),BUILD_INK),
  piece(BLOCK,Vector3.new(10.6,.5,2.2),CFrame.new(0,2.5,-4.6),lit(body,.8)),
 }
 -- The glass roof: two slopes meeting on a dark ridge along the front.
 for _,s in ipairs({-1,1}) do
  local w=wedge(Vector3.new(13.4,4,5.2),CFrame.new(0,9.6,s*2.6)*CFrame.Angles(0,s<0 and 0 or math.pi,0),glass)
  w.Material=Enum.Material.Glass;w.Transparency=.45;w.CastShadow=false
  table.insert(parts,w)
 end
 table.insert(parts,piece(BLOCK,Vector3.new(13.8,.5,.5),CFrame.new(0,11.7,0),BUILD_INK))
 for _,x in ipairs({-6.6,0,6.6}) do
  table.insert(parts,wedge(Vector3.new(.4,4,5.2),CFrame.new(x,9.6,-2.6),BUILD_INK))
  table.insert(parts,wedge(Vector3.new(.4,4,5.2),CFrame.new(x,9.6,2.6)*CFrame.Angles(0,math.pi,0),BUILD_INK))
 end
 -- The tree, through the roof behind the ridge.
 table.insert(parts,piece(CYL,Vector3.new(14,2.2,2.2),CFrame.new(1.5,12,2)*UPRIGHT,bark))
 table.insert(parts,piece(CYL,Vector3.new(6,1.3,1.3),CFrame.new(-1,17,2.6)*CFrame.Angles(0,0,math.rad(-38))*UPRIGHT,bark))
 table.insert(parts,piece(CYL,Vector3.new(6,1.3,1.3),CFrame.new(4.2,17.4,1.6)*CFrame.Angles(0,0,math.rad(34))*UPRIGHT,bark))
 local pinks={Color3.fromRGB(255,186,210),Color3.fromRGB(250,160,192),Color3.fromRGB(255,210,226),Color3.fromRGB(240,140,180)}
 for i,b in ipairs({{1.5,22,2,11},{-3.8,20,2.6,8},{6.6,20.4,1.4,8},{-.6,24.6,3.4,7},{3.6,24,.4,7},{1.2,19,-1.4,7}}) do
  local ball=piece(BALL,Vector3.one*b[4],CFrame.new(b[1],b[2],b[3]),pinks[i%#pinks+1])
  ball.CastShadow=false
  table.insert(parts,ball)
 end
 -- Flower boxes under the window, each side of the counter.
 local flowers={Color3.fromRGB(255,246,240),Color3.fromRGB(255,214,90),Color3.fromRGB(190,150,255),Color3.fromRGB(255,150,190)}
 for _,x in ipairs({-4.4,4.4}) do
  table.insert(parts,piece(BLOCK,Vector3.new(3.6,1.4,1.6),CFrame.new(x,1.2,-5.8),bark))
  table.insert(parts,piece(BLOCK,Vector3.new(3.4,.8,1.4),CFrame.new(x,2.1,-5.8),Color3.fromRGB(76,164,94)))
  for k=0,2 do table.insert(parts,piece(BALL,Vector3.one*.9,CFrame.new(x-1.1+k*1.1,2.7,-5.8),flowers[(k+(x>0 and 2 or 0))%#flowers+1])) end
 end
 -- (Where its name hangs: over the canopy.)
 local top=piece(BLOCK,Vector3.one*.2,CFrame.new(1.5,29,2),body)
 top.Name='CanopyTop';top.Transparency=1;top.CastShadow=false
 table.insert(parts,top)
 for _,q in ipairs(parts) do
  if q:IsA('BasePart') then q.CanTouch=false;q.CanCollide=q.Name=='Shell';q.CanQuery=q.CanCollide end
 end
 return parts
end
Stands.BUILDINGS=BUILDINGS
-- Puts carved `parts` (made in local space) at `frame` as the model `name`,
-- replacing one of that name.
local function setUp(map,name,parts,frame)
 local old=map:FindFirstChild(name);if old then old:Destroy() end
 local model=Instance.new('Model');model.Name=name
 for _,p in ipairs(parts) do p.CFrame=frame*p.CFrame;p.Parent=model end
 model.WorldPivot=frame
 model.Parent=map
 return model
end
-- Builds shop `id`'s building on `slab`, facing the hub; nil if the carving fails.
function Stands.building(map,id,slab,color)
 local ok,parts=pcall(BUILDINGS[id],color)
 if not ok then warn('[Shops] '..id..' building: '..tostring(parts));return nil end
 return setUp(map,id..'Kiosk',parts,hubFrame(slab))
end
-- The Research Station (Items.lab; ResearchView): on its own slab, made here,
-- nearest the way in on the courtyard's right wing (Stands.PLACE), its vial
-- a landmark over the whole hub. Interaction 'Research' opens ResearchView. It
-- opens with your first formula: until then each client greys it and turns
-- its prompt off (TutorialView, MA_LabOpen) with FIND A FORMULA under its name.
Stands.RESEARCH_GREEN=Color3.fromRGB(96,200,120)
function Stands.researchStation(map)
 for _,name in ipairs({'ResearchSlab','ResearchStation','ResearchKiosk'}) do local old=map:FindFirstChild(name);if old then old:Destroy() end end
 local like=map:FindFirstChild('StockSlab',true)
 local slab=Instance.new('Part');slab.Name='ResearchSlab';slab.Anchored=true;slab.CanTouch=false
 slab.TopSurface=Enum.SurfaceType.Smooth;slab.BottomSurface=Enum.SurfaceType.Smooth
 slab.Size=like and like.Size or Vector3.new(14,.14,14)
 slab.Color=like and like.Color or Color3.fromRGB(222,213,194);slab.Material=like and like.Material or Enum.Material.SmoothPlastic
 local y=like and like.Position.Y or 4.1
 slab.CFrame=Stands.frame('Research',y)
 slab.Parent=map
 Stands.underTerrace(map,slab)
 local station=Instance.new('Part');station.Name='ResearchStation';station.Anchored=true;station.CanCollide=true;station.CanTouch=false
 station.Material=Enum.Material.SmoothPlastic;station.Color=Stands.RESEARCH_GREEN;station.Size=Vector3.new(6,3,4)
 station.TopSurface=Enum.SurfaceType.Smooth;station.BottomSurface=Enum.SurfaceType.Smooth
 station.CFrame=hubFrame(slab)*CFrame.new(0,1.5,0)
 station:SetAttribute('Interaction','Research')
 local prompt=Instance.new('ProximityPrompt')
 prompt.ActionText='Open';prompt.ObjectText='Research Station';prompt.HoldDuration=0;prompt.MaxActivationDistance=13
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.RequiresLineOfSight=false;prompt.Enabled=true
 prompt.Parent=station
 -- Its name over the vial's cap, and what opens it (shown while it is shut).
 local board=Instance.new('BillboardGui')
 board.Name='StoreTitle';board.Size=UDim2.fromScale(16,4);board.StudsOffsetWorldSpace=Vector3.new(0,25.5,0)
 board.AlwaysOnTop=false;board.LightInfluence=0;board.MaxDistance=180;board.ResetOnSpawn=false
 local ink=Color3.fromRGB(26,24,30)
 local function line(text,at,h,color,name)
  local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.Position=UDim2.fromScale(0,at);t.Size=UDim2.fromScale(1,h)
  t.Text=text;t.TextScaled=true;t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
  t.TextColor3=color;t.TextStrokeTransparency=1;t.Parent=board
  local stroke=Instance.new('UIStroke');stroke.Color=ink;stroke.Thickness=3;stroke.Parent=t
 end
 line('RESEARCH',0,.64,Stands.RESEARCH_GREEN:Lerp(Color3.new(1,1,1),.2),'Name')
 line('FIND A FORMULA',.66,.34,Color3.new(1,1,1),'Gate')
 board.Parent=station
 station.Parent=map
 task.spawn(function()
  local building=Stands.building(map,'Research',slab,Stands.RESEARCH_GREEN)
  if building and station.Parent then
   station.Transparency=1;station.CanCollide=false;station.CastShadow=false
   station.CFrame=building:GetPivot()*CFrame.new(0,station.Size.Y/2,-5)
   -- (The board hangs over the vial's stopper; it stays the station's child.)
   local cap=building:FindFirstChild('VialTop')
   if cap then board.Adornee=cap;board.StudsOffsetWorldSpace=Vector3.new(0,3.2,0) end
  end
 end)
 return station
end
-- The station part (its prompt and attributes) turns invisible and stands at
-- the building's front, at the counter.
local function atCounter(station,building)
 station.Transparency=1;station.CanCollide=false;station.CastShadow=false
 station.CFrame=building:GetPivot()*CFrame.new(0,station.Size.Y/2,-5)
end
-- The Deco Shop (Shops.Decor, DecorView): on its own slab, made here, in
-- the courtyard's right wing past the Research Station (Stands.PLACE).
-- Interaction 'Decor' opens its shelf, which rolls again every five minutes.
Stands.DECOR_PINK=Color3.fromRGB(246,140,178)
function Stands.decorStation(map)
 for _,name in ipairs({'DecorSlab','DecorStation','DecorKiosk'}) do local old=map:FindFirstChild(name);if old then old:Destroy() end end
 local like=map:FindFirstChild('StockSlab',true)
 local slab=Instance.new('Part');slab.Name='DecorSlab';slab.Anchored=true;slab.CanTouch=false
 slab.TopSurface=Enum.SurfaceType.Smooth;slab.BottomSurface=Enum.SurfaceType.Smooth
 slab.Size=like and like.Size or Vector3.new(14,.14,14)
 slab.Color=like and like.Color or Color3.fromRGB(222,213,194);slab.Material=like and like.Material or Enum.Material.SmoothPlastic
 local y=like and like.Position.Y or 4.1
 slab.CFrame=Stands.frame('Decor',y)
 slab.Parent=map
 Stands.underTerrace(map,slab)
 local station=Instance.new('Part');station.Name='DecorStation';station.Anchored=true;station.CanCollide=true;station.CanTouch=false
 station.Material=Enum.Material.SmoothPlastic;station.Color=Stands.DECOR_PINK;station.Size=Vector3.new(6,3,4)
 station.TopSurface=Enum.SurfaceType.Smooth;station.BottomSurface=Enum.SurfaceType.Smooth
 station.CFrame=hubFrame(slab)*CFrame.new(0,1.5,0)
 station:SetAttribute('Interaction','Decor')
 local prompt=Instance.new('ProximityPrompt')
 prompt.ActionText='Open';prompt.ObjectText='Deco Shop';prompt.HoldDuration=0;prompt.MaxActivationDistance=13
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.RequiresLineOfSight=false;prompt.Enabled=true
 prompt.Parent=station
 local board=nameBoard(station,'DECO SHOP',12+Stands.lift('Decor'),Stands.DECOR_PINK:Lerp(Color3.new(1,1,1),.25))
 station.Parent=map
 task.spawn(function()
  local building=Stands.building(map,'Decor',slab,Stands.DECOR_PINK)
  if building and station.Parent then
   atCounter(station,building)
   local canopy=building:FindFirstChild('CanopyTop')
   if canopy then board.Adornee=canopy;board.StudsOffsetWorldSpace=Vector3.new(0,1.5+Stands.lift('Decor'),0) end
  end
 end)
 return station
end
storeKiosks=function(map,stations)
 for _,st in ipairs(Shops.STORES) do
  local station=stations[st.id]
  local slab=map:FindFirstChild(Stands.STORE_SLABS[st.id],true)
  if not (station and slab) then continue end
  local building=Stands.building(map,st.id,slab,Color3.fromRGB(table.unpack(st.color)))
  if not building then continue end
  local decor=Stands.STORE_DECOR[st.id]
  if decor then retire(map,station,decor) end
  -- The hand-built stand on the same slab (tools/studio_station_models.lua,
  -- Map.StationModels) goes in play (owner, Dec 6: "hide old stands"); the
  -- authored map keeps it.
  local models=map:FindFirstChild('StationModels')
  local stand=models and models:FindFirstChild(Stands.STORE_STANDS[st.id])
  if stand then stand:Destroy() end
  atCounter(station,building)
 end
 local slab=map:FindFirstChild('StockSlab',true)
 local building=slab and stations.Stock and Stands.building(map,'Stock',slab,STOCK_BLUE)
 if building then atCounter(stations.Stock,building) end
end
-- Sell station: the coin box (BUILDINGS.Sell; it was the red two-module
-- Blender kiosk of Nov 27), centred on the Sell slab facing the hub; the
-- Converter (the sell station part) stands at its counter. The smelter
-- built on the same slab in Edit (tools/studio_station_models.lua,
-- Map.StationModels.SellSmelter) goes in play, as the shops' stands do.
local SELL_RED=Color3.fromRGB(214,48,40)
local SELL_FRONT=5 -- the counter's distance in front of the middle
function Stands.sellKiosk(map,converter)
 local ok,parts=pcall(BUILDINGS.Sell,SELL_RED,false)
 if not ok then warn('[Sell] building: '..tostring(parts));return end
 local models=map:FindFirstChild('StationModels')
 local smelter=models and models:FindFirstChild('SellSmelter')
 if smelter then smelter:Destroy() end
 local slab=map:FindFirstChild('SellSlab',true)
 if not (slab and slab:IsA('BasePart')) then local _,hit=groundUnder(converter);slab=hit and hit.Name:match('Slab$') and hit or nil end
 local frame
 if slab then frame=hubFrame(slab)
 else frame=CFrame.new(converter.Position.X,(groundUnder(converter)),converter.Position.Z)*converter.CFrame.Rotation end
 local kiosk=setUp(map,'SellKiosk',parts,frame)
 retire(map,converter,'Sell')
 converter.CFrame=kiosk:GetPivot()*CFrame.new(0,converter.Size.Y/2,-SELL_FRONT)
 -- (Playtest, Dec 6: the sky counter's authored prompt still said "Sell
 -- cargo"; the ground one says "Sell ore". One sell, one name.)
 for _,d in ipairs(converter:GetDescendants()) do
  if d:IsA('ProximityPrompt') then d.ActionText='Sell ore';d.ObjectText='SELL' end
 end
end
-- The ground sell station (owner, Dec 4: "add a sell station at the very middle of
-- the map where selling drones will go"): the coin box again, on the ground
-- beside the middle pad, its counter toward the pad and a second at its back.
-- The counter part it returns is there at once (the server's sell point: you,
-- towed gems and the selling drones); it is a plain red block with a sign
-- until the box is carved, or if it cannot be.
function Stands.groundSell(map,at,toward)
 local counter=Instance.new('Part');counter.Name='GroundSell';counter.Anchored=true;counter.CanTouch=false
 counter.Material=Enum.Material.SmoothPlastic;counter.Color=Color3.fromRGB(214,48,40);counter.Size=Vector3.new(8,4,5)
 counter.TopSurface=Enum.SurfaceType.Smooth;counter.BottomSurface=Enum.SurfaceType.Smooth
 local frame=CFrame.lookAt(at,Vector3.new(toward.X,at.Y,toward.Z))
 counter.CFrame=frame*CFrame.new(0,counter.Size.Y/2,0)
 addSign(counter,'SELL',2.4)
 -- (Owner, Dec 5: "selling should be pressing a button".)
 counter:SetAttribute('Interaction','Sell')
 -- (11, not 14: the middle teleport pad's hold prompt is a few studs away.)
 local prompt=Instance.new('ProximityPrompt');prompt.ActionText='Sell ore';prompt.ObjectText='SELL';prompt.MaxActivationDistance=11;prompt.RequiresLineOfSight=false;prompt.Parent=counter
 counter.Parent=map
 task.spawn(function()
  local ok,parts=pcall(BUILDINGS.Sell,SELL_RED,true)
  if not ok then warn('[GroundSell] building: '..tostring(parts));return end
  if not counter.Parent then for _,p in ipairs(parts) do p:Destroy() end;return end
  local kiosk=setUp(map,'GroundSellKiosk',parts,frame)
  retire(map,counter,'GroundSell')
  counter.CFrame=kiosk:GetPivot()*CFrame.new(0,counter.Size.Y/2,-SELL_FRONT)
  -- A second counter on its back, the field side: walking in from the field
  -- you met a wall, too far from the front counter's prompt (seen in play,
  -- Dec 7), and the intro arrow climbed over the roof to it. The server sells
  -- at either (scene.groundSellBack); TutorialView points at the nearer.
  local back=counter:Clone();back.Name='GroundSellBack'
  for _,c in ipairs(back:GetChildren()) do if not c:IsA('ProximityPrompt') then c:Destroy() end end
  back.CFrame=frame*CFrame.Angles(0,math.pi,0)*CFrame.new(0,counter.Size.Y/2,-SELL_FRONT)
  back.Parent=map
 end)
 return counter
end
-- The hub, pared down (owner, Nov 29: "remove all other buildings so there
-- should only be shop, seller, and this one along with testing stuff but no
-- more pack seller or prestige reviewer, or orbital launch stuff"): the Pack
-- Counter, the Prestige station and the Drone Yard go quiet and invisible
-- (their parts stay as the server's anchor points: deliveries, reprints),
-- and the Drone Yard's slab holds the drone bay: a green block for now,
-- opening DroneBayView (Interaction 'Bay').
local BAY_GREEN=Color3.fromRGB(64,190,110)
local function quiet(map,station,decorName)
 if not station then return end
 for _,c in ipairs(station:GetChildren()) do
  if c:IsA('ProximityPrompt') then c.Enabled=false;c:Destroy()
  elseif c:IsA('BillboardGui') or c:IsA('SurfaceGui') or c.Name=='ShopSign' or c.Name=='TestLabel' then c:Destroy() end
 end
 station:SetAttribute('Interaction',nil)
 retire(map,station,decorName or '')
 -- (Its glow is lit after the stands are mounted.)
 task.delay(1,function()
  local lights=map:FindFirstChild('QuarryLights');local glow=lights and lights:FindFirstChild(station.Name..'Glow');if glow then glow:Destroy() end
 end)
end
local function bayBlock(map,printer)
 local slab=map:FindFirstChild('PrinterSlab',true)
 local centre=slab and slab.Position or printer and printer.Position
 if not centre then return nil end
 local ground=slab and slab.Position.Y+slab.Size.Y/2 or centre.Y-1.5
 local bay=map:FindFirstChild('DroneBay') or Instance.new('Part')
 bay.Name='DroneBay';bay.Anchored=true;bay.CanCollide=true;bay.CanTouch=false;bay.CastShadow=true
 bay.Material=Enum.Material.SmoothPlastic;bay.Color=BAY_GREEN;bay.Size=Vector3.new(12,9,8)
 bay.TopSurface=Enum.SurfaceType.Smooth;bay.BottomSurface=Enum.SurfaceType.Smooth
 -- Long side toward the courtyard.
 bay.CFrame=slab and hubFrame(slab)*CFrame.new(0,bay.Size.Y/2,0)
  or CFrame.lookAt(Vector3.new(centre.X,ground+bay.Size.Y/2,centre.Z),Vector3.new(0,ground+bay.Size.Y/2,0))
 bay:SetAttribute('Interaction','Bay')
 local prompt=bay:FindFirstChildOfClass('ProximityPrompt') or Instance.new('ProximityPrompt')
 prompt.ActionText='Open';prompt.ObjectText='Drone Bay';prompt.HoldDuration=0;prompt.MaxActivationDistance=14
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.RequiresLineOfSight=false;prompt.Enabled=true
 prompt.Parent=bay
 nameBoard(bay,'DRONE BAY',bay.Size.Y/2+3+Stands.lift('Bay'),BAY_GREEN:Lerp(Color3.new(1,1,1),.15))
 bay.Parent=map
 -- Its building (BUILDINGS.Bay); the block turns invisible at its door. If
 -- the carving fails the block stays, as before.
 local building=slab and Stands.building(map,'Bay',slab,BAY_GREEN)
 if building then atCounter(bay,building) end
 return bay
end
Stands.BAY_GREEN=BAY_GREEN
function Stands.hub(map,template)
 local printer=map:FindFirstChild('Printer',true)
 quiet(map,template,'Pack')
 quiet(map,map:FindFirstChild('PrestigeStation',true))
 quiet(map,printer)
 return bayBlock(map,printer)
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
  local ok,err=pcall(Stands.arrange,map)
  if not ok then warn('[Hub] arrange: '..tostring(err)) end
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
  stations.Stock=Stands.stockStation(map)
  do local ok,made=pcall(Stands.areaStation,map);if ok then stations.Areas=made else warn('[Shield Shop] '..tostring(made)) end end
  -- The four shops (Shops.STORES): the Quartz stand is the Basic Shop and
  -- the Crew stand the Advanced Shop (both keep their parts: the Quartz
  -- one is also a sell point); Expert and Master get new parts on the two
  -- empty slabs. Each gets its own carved building (Stands.building).
  for _,st in ipairs(Shops.STORES) do
   local station=Stands.storeStation(map,st,st.id=='Basic' and stations.Quartz or st.id=='Advanced' and stations.Ruby or nil)
   if station then stations[st.id]=station end
  end
  if stations.Basic then task.spawn(function()
   storeKiosks(map,stations)
  end) end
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
