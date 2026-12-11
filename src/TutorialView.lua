-- The intro (owner, Dec 3: "bee swarm is smart because it introduces
-- complexity ... there is no shell shop at first. you just mine. then you
-- empty backpack -> sell station introduced and highlighted (all other
-- buildings are greyed out) then you sell, and the shell shop becomes
-- colored. then you buy your first shell ... then the equip shop opens. then
-- when you mine again, the rocks drop something (the first time they dont)
-- which are items. then the inventory button appears with a long
-- animation"). The server owns the step (Server scene.tutorialTick, the
-- LocalPlayer attribute MA_Tutorial): 1 dig until the bag is 2/5 full, 2 sell,
-- 3 buy the first shell, 4 put it on at the drone bay, 5 dig again; nil when
-- there is no intro or it is done. (Before Dec 3: the Nov 27 join tutorial.)
--
-- This draws one floating line of words at the top (no box), a beam arrow
-- on the ground from you to where you need to go (chevrons sliding along a
-- glowing line, a big one bobbing over the target), and the hub as far as
-- you have come: a building not open yet is grey with its prompt off; the
-- one you need now glows; one that opens fades back into its colours.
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
T.FILL=T.CELLS/5      -- step 1 ends with the bag this full (Server scene.TUTORIAL_FILL)
-- (Owner, Dec 6: "start text stays there". A line is said, not kept: it
-- shows for LINE_HOLD seconds after its words change, then slides up and
-- away. The arrow and the glow stay for as long as the step does.)
T.LINE_HOLD=7
-- (Agent playtest, Dec 9: a line said on the way had always gone by the
-- time you got there: the hatch's "Press E" before you reached the hatch,
-- the pad's "Hold E" before the pad. Reaching the arrow's end says the
-- step's line again, once.)
-- How rock gets into the bag, said on the field while the intro asks you to
-- fill it (the hotbar's keys).
T.DIG_HOW='Pickaxe breaks rock  ·  Vacuum picks it up'
-- (Agent playtest, Dec 9: "This is your drone" ran its five seconds while
-- the drone was still coming down out of view and was gone 1.5 s after it
-- came into sight. The line and its beat wait for the drone to be on
-- screen, or DRONE_WAIT seconds at most.)
T.DRONE_WAIT=10
T.FIELD_OUT=20        -- studs past the hub ground's edge the field arrow points
-- The way there, when it is on the other level (the station is 700 studs up).
T.TRAVEL={down={'Press E on the glass hatch','In the middle of the station'},up={'Hold E at the teleport pad','It lifts you back to the station'}}
-- (Owner, Dec 8: "you simply start out with a drone in the tutorial. so you
-- spawn in, and then your drone flies in from overhead and it says like
-- this is your drone. you can buy it shells. then it directs you to your
-- balance: 0! then it says, to make money, mine and sell rock. go down to
-- the planet to mine rock ... goes back up, buy your first shell. equip
-- here, go back down." Server scene.tutorialTick, scene.introBeat.)
-- `target`: a station's Interaction, 'field', 'balance' (the HUD's money) or
-- 'none'; `beat`: the step ends once it has been on screen BEAT seconds.
T.BEAT=5
-- (Release playtest, Dec 9: "This is your drone" sat on top of the drone as
-- it came down over you. On that step the line rides BESIDE px under the
-- drone itself, kept MARGIN px inside the screen.)
T.BESIDE=48
T.MARGIN=24
-- A building's floating name (its StoreTitle board) fades out as you come
-- to it, gone within NAME_NEAR studs (flat) and back by NAME_FAR; at its
-- counter the prompt names it. (Release playtest, Dec 9: at the Shell
-- Shop's counter its name sat at the top of the screen behind the bag bar,
-- and beside the Drone Bay its name ran into MERGE MACHINE's.)
T.NAME_NEAR=14
T.NAME_FAR=22
-- And as the camera comes to it, gone within CAM_NEAR studs of the board
-- and back by CAM_FAR. (Agent playtest, Dec 9: swinging the camera past
-- the Merge Machine, its 16-stud name filled the screen.)
T.CAM_NEAR=12
T.CAM_FAR=20
T.STEPS={
 {text='This is your drone',sub='You can buy it shells',target='none',beat='drone'},
 {text='Your balance: $0',sub='To make money, mine and sell rock',target='balance',beat='balance'},
 {text='Go down to the planet',sub='Mine rock to fill your bag',target='field'},
 {text='Time to sell',sub='Press E at the sell station',target='Sell'},
 {text='Buy your first shell',sub='A Mining Shell, at the shell shop',target='Stock'},
 -- (Agent playtest, Dec 9: "Equip it here" was said at the shell shop, where
 -- you bought it, with the arrow pointing away to the bay.)
 {text='Equip it at the drone bay',sub='Put the Mining Shell on your drone',target='Bay'},
 {text='Go back down',sub='Your drone mines beside you now',target='field'},
}
-- The buildings, by their station's Interaction, and the step that opens
-- each (99: when the intro is done). `kiosk`: its model, greyed with it.
-- `store`: a shop your drone cores open (Shops.STORES; owner, Dec 6: "you
-- should not even be able to open the shop if you dont have enough
-- drones"): shut the same way, grey with its prompt off and "NEEDS n CORES"
-- under its name, until your cores reach it; then its colour climbs back.
T.BUILDINGS={
 {interaction='Sell',kiosk='SellKiosk',opens=4},
 {interaction='Bay',kiosk='BayKiosk',opens=6},
 {interaction='Stock',kiosk='StockKiosk',opens=5},
 {interaction='StoreBasic',kiosk='BasicKiosk',opens=99},
 {interaction='StoreAdvanced',kiosk='AdvancedKiosk',opens=99,store='Advanced'},
 {interaction='StoreExpert',kiosk='ExpertKiosk',opens=99,store='Expert'},
 {interaction='StoreMaster',kiosk='MasterKiosk',opens=99,store='Master'},
 -- (`cores`: shut until your drone cores could shield the first new ground
 -- (DigCube.RING_DRONES[2]) or you have shielded one; Dec 9, the ladder after
 -- the intro: the Foreman's "Red Ground" sends you here.)
 {interaction='Areas',opens=99,cores=8},
 -- (`lab`: the research station, shut until your first formula: MA_LabOpen,
 -- with FIND A FORMULA under its name; owner, Dec 8.)
 {interaction='Research',kiosk='ResearchKiosk',opens=99,lab=true},
 -- (`ladder`: shut until that rung of the ladder after the intro opens,
 -- MA_Opened, Server scene.OPENS; Dec 9.)
 {interaction='Decor',kiosk='DecorKiosk',opens=99,ladder='decor'},
}
T.GREY=Color3.fromRGB(150,150,154)
T.GLOW=Color3.fromRGB(255,206,96)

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
 -- (Dec 3: words float on the world, no box: Flat.label.) The step's line,
 -- big and lit gold, and under it what to do, smaller.
 -- (A CanvasGroup, so it fades as one: it used to leave by flying up through
 -- the bag bar at the top. Seen in play, Dec 7.)
 local box=Instance.new('CanvasGroup');box.Name='Line';box.BackgroundTransparency=1;box.AnchorPoint=Vector2.new(.5,0)
 box.Position=UDim2.new(.5,0,0,150);box.Size=UDim2.fromOffset(600,76);box.Parent=gui
 local label=Flat.label(box,'',32,Color3.new(1,1,1),{Size=UDim2.new(1,0,0,42)})
 -- (Owner, Dec 7 later: on small see-through glass tags, dark words, no
 -- outline; the step's line keeps its gold in the glass.)
 Flat.tag(label,{tint=T.COLOR})
 local sub=Flat.label(box,'',20,Color3.new(1,1,1),{Size=UDim2.new(1,0,0,26),Position=UDim2.fromOffset(0,50)})
 Flat.tag(sub)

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
  local dig=DigCubeView and DigCubeView.DigCube
  -- The sky station (Dec 3): the field is down through the hole.
  if dig and dig.HUB_GROUND_R<=0 then
   local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
   if hr and dig.inSky(hr.Position.Y) then return Vector3.new(0,dig.STATION.y,0) end
   -- (Playtest, Dec 6: you land on the grey slab, which is never dug, and
   -- nothing said to walk off it. On it, the arrow leads just past its edge,
   -- out the way you face.)
   if hr and dig.neverDug(hr.Position.X,hr.Position.Z) then
    local look=hr.CFrame.LookVector
    local flat=Vector3.new(hr.Position.X,0,hr.Position.Z)
    local dir=flat.Magnitude>8 and flat.Unit or Vector3.new(look.X,0,look.Z)
    dir=dir.Magnitude>1e-3 and dir.Unit or Vector3.xAxis
    local r=dig.LANDING.r+12
    return Vector3.new(dir.X*r,hr.Position.Y,dir.Z*r)
   end
   return nil
  end
  local c=plotCenter()
  if not c then return nil end
  local flat=Vector3.new(c.X,0,c.Z)
  local dir=flat.Magnitude>1 and flat.Unit or Vector3.xAxis
  local r=(dig and dig.HUB_GROUND_R or 204)+T.FIELD_OUT
  return Vector3.new(dir.X*r,c.Y,dir.Z*r)
 end
 -- A station part by its Interaction ('Sell', 'Stock', 'Bay', ...).
 -- (The world is large, the dig field in it: found things are kept, and a
 -- miss is not looked for again for ten seconds.)
 local stations,missed={},{}
 local function find(key: string,look: () -> Instance?): any
  local hit=stations[key]
  if hit and hit.Parent then return hit end
  if not world or (missed[key] and os.clock()-missed[key]<10) then return nil end
  hit=look()
  stations[key]=hit;missed[key]=not hit and os.clock() or nil
  return hit
 end
 local function station(interaction: string): BasePart?
  return find(interaction,function()
   for _,d in ipairs(world:GetDescendants()) do
    if d:IsA('BasePart') and d:GetAttribute('Interaction')==interaction then return d end
   end
   return nil
  end)
 end
 local function kioskOf(b): Instance?
  return b.kiosk and find('kiosk:'..b.kiosk,function() return world:FindFirstChild(b.kiosk,true) end) or nil
 end
 local function stationSpot(interaction: string): Vector3?
  local part=station(interaction)
  return part and part.Position or nil
 end

 -- The hub as far as you have come. Each building's parts (its kiosk model,
 -- and the station itself if it shows) keep their colour in IntroColor; a
 -- shut one is grey and its prompts are off on this screen only (the server
 -- refuses its actions too); one opening fades back into its colours.
 local shut={}
 local function partsOf(b)
  local out={}
  local st=station(b.interaction)
  if st and st.Transparency<1 then table.insert(out,st) end
  local kiosk=kioskOf(b)
  if kiosk then for _,d in ipairs(kiosk:GetDescendants()) do if d:IsA('BasePart') and d.Transparency<1 then table.insert(out,d) end end end
  return out,st
 end
 local function grey(c: Color3): Color3
  local l=c.R*.3+c.G*.59+c.B*.11
  return Color3.new(l,l,l):Lerp(T.GREY,.55)
 end
 -- Every prompt on a station, by its Interaction: one look through the world
 -- for all of them, again at most every ten seconds.
 local promptList,promptsAt={},-100
 local function promptsOf(interaction: string)
  if world and os.clock()-promptsAt>10 then
   promptsAt=os.clock();promptList={}
   for _,d in ipairs(world:GetDescendants()) do
    local key=d:IsA('ProximityPrompt') and d.Parent and (d.Name=='MergePrompt' and 'Merge' or d.Parent:GetAttribute('Interaction'))
    if type(key)=='string' then promptList[key]=promptList[key] or {};table.insert(promptList[key],d) end
   end
  end
  return promptList[interaction] or {}
 end
 local function setShut(b,on: boolean)
  local parts,st=partsOf(b)
  for _,part in ipairs(parts) do
   local keep=part:GetAttribute('IntroColor')
   -- (A carved body, a union, shows its pieces' own colours and ignores
   -- Color: it wears its Color while shut, so it greys too. Seen in a muted
   -- look, Dec 8: the shut Research, Advanced and Expert stayed in colour.)
   local union=part:IsA('UnionOperation')
   if on then
    if typeof(keep)~='Color3' then
     part:SetAttribute('IntroColor',part.Color);keep=part.Color
     if union and not part.UsePartColor then part:SetAttribute('IntroUnion',true);part.UsePartColor=true end
    end
    part.Color=grey(keep)
   elseif typeof(keep)=='Color3' then
    part:SetAttribute('IntroColor',nil)
    -- (Opening: the colour comes back from the bottom up, a little at a time.)
    local delay=math.clamp((part.Position.Y-(st and st.Position.Y or part.Position.Y)+6)*.05,0,.8)
    task.delay(delay,function()
     local tween=game:GetService('TweenService'):Create(part,TweenInfo.new(1.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Color=keep})
     if part:GetAttribute('IntroUnion') then
      tween.Completed:Connect(function()
       if part:GetAttribute('IntroColor')==nil then part:SetAttribute('IntroUnion',nil);part.UsePartColor=false end
      end)
     end
     tween:Play()
    end)
   end
  end
  -- (Dec 6: there are two sell counters, the sky one and the ground one, and
  -- only the first found was shut: every station of this kind, by its prompt.)
  for _,d in ipairs(promptsOf(b.interaction)) do if d.Parent then d.Enabled=not on end end
  -- (A shop's sign: the cores it needs show only while it is shut.)
  local gate=(b.store or b.lab) and st and st:FindFirstChild('StoreTitle') and st.StoreTitle:FindFirstChild('Gate')
  if gate then gate.Visible=on end
  if b.cores and st and st:FindFirstChild('StoreTitle') and st.StoreTitle:FindFirstChild('Gate') then
   st.StoreTitle.Gate.Text=on and ('NEEDS '..b.cores..' CORES') or 'DRONE CORES'
  end
  -- (A kiosk that loads later is caught by the next sweep.)
  shut[b.interaction]=on and #parts>0 or nil
 end
 local highlight=Instance.new('Highlight');highlight.Name='IntroGlow';highlight.FillColor=T.GLOW;highlight.OutlineColor=T.GLOW
 highlight.DepthMode=Enum.HighlightDepthMode.Occluded;highlight.Enabled=false;highlight.Parent=folder
 local function sweep()
  local now=player:GetAttribute('MA_Tutorial')
  local stepNow=type(now)=='number' and now or nil
  for _,b in ipairs(T.BUILDINGS) do
   local closed=stepNow~=nil and stepNow<b.opens
   -- (Cores not published yet: leave a shop as it is.)
   local cores=player:GetAttribute('MA_Drones')
   if b.store and type(cores)=='number' and not Shops.storeOpen(b.store,cores) then closed=true end
   if b.lab and player:GetAttribute('MA_LabOpen')~=true then closed=true end
   if b.cores and type(cores)=='number' and cores<b.cores and (tonumber(player:GetAttribute('MA_Rings')) or 1)<2 then closed=true end
   local opened=player:GetAttribute('MA_Opened')
   if b.ladder and type(opened)=='string' and not string.find(','..opened..',',','..b.ladder..',',1,true) then closed=true end
   if closed then setShut(b,true) elseif shut[b.interaction]~=nil or closed==false then setShut(b,false) end
  end
  -- (Playtest, Dec 6: the Merge Machine's presses took E beside the bay all
  -- through the intro, long before there was a core to merge. Off until it ends;
  -- Dec 9, and until your cores reach Items.MERGE_AT, as the server has it.)
  local cores=player:GetAttribute('MA_Drones')
  local merge=stepNow==nil and (type(cores)~='number' or cores>=Shops.Items.MERGE_AT)
  for _,d in ipairs(promptsOf('Merge')) do
   if d.Parent and d.Enabled~=merge then d.Enabled=merge end
  end
  -- The one you need now glows.
  local info=stepNow and T.STEPS[stepNow]
  local want=info and info.target~='field' and info.target
  local adornee=nil
  if want then
   for _,b in ipairs(T.BUILDINGS) do
    if b.interaction==want then
     adornee=kioskOf(b) or station(want)
    end
   end
  end
  highlight.Adornee=adornee;highlight.Enabled=adornee~=nil
 end
 player:GetAttributeChangedSignal('MA_Tutorial'):Connect(sweep)
 player:GetAttributeChangedSignal('MA_Drones'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_LabOpen'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_Opened'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_Rings'):Connect(function() pcall(sweep) end)
 task.spawn(function() while folder.Parent do pcall(sweep);task.wait(1.5) end end)
 local function setArrow(on: boolean)
  for _,c in ipairs(chevrons) do c.model.Parent=on and folder or nil end
  marker.model.Parent=on and folder or nil
  beam.Enabled=on
 end

 -- Your money (the profile's wallet), for the balance step's words.
 local function balance(): number?
  local raw=player:GetAttribute('MA_Profile')
  if type(raw)~='string' or raw=='' then return nil end
  local ok,p=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
  local w=ok and type(p)=='table' and p.run and p.run.wallet
  return w and tonumber(w.Quartz) or nil
 end
 -- The balance step's pointer: a gold chevron beside the HUD's money,
 -- nudging at it (a screen of its own, over the HUD).
 local pointGui=Instance.new('ScreenGui');pointGui.Name='TutorialPointer';pointGui.ResetOnSpawn=false;pointGui.DisplayOrder=13
 pointGui.Enabled=false;pointGui.Parent=player:WaitForChild('PlayerGui')
 local pointer=Instance.new('Frame');pointer.Name='Pointer';pointer.BackgroundTransparency=1;pointer.AnchorPoint=Vector2.new(0,.5)
 pointer.Size=UDim2.fromOffset(26,32);pointer.Parent=pointGui
 for i,rot in ipairs({-40,40}) do
  local bar=Instance.new('Frame');bar.BorderSizePixel=0;bar.BackgroundColor3=T.COLOR;bar.AnchorPoint=Vector2.new(.5,.5)
  bar.Size=UDim2.fromOffset(22,7);bar.Rotation=rot;bar.Position=UDim2.new(.5,0,.5,(i==1 and -1 or 1)*7);bar.Parent=pointer
  Instance.new('UICorner',bar).CornerRadius=UDim.new(1,0)
 end
 local function moneyLabel(): GuiObject?
  local hud=player.PlayerGui:FindFirstChild('MiningAwayHUD')
  local row=hud and hud:FindFirstChild('Wallet_Money',true)
  local value=row and row:FindFirstChild('Balance')
  return value and value:IsA('TextLabel') and value or nil
 end
 local step=nil
 local clock=0
 -- Where the drone is on screen, on the intro's first step: the line goes
 -- under it (T.BESIDE), so the words never cover what they name.
 local droneModel: Model?=nil
 local droneLookAt=0
 local droneAt: Vector2?=nil
 local function besideDrone(): Vector2?
  local cam=workspace.CurrentCamera
  if not cam then return nil end
  local t=os.clock()
  if (not droneModel or not droneModel.Parent) and t-droneLookAt>.5 then
   droneLookAt=t;droneModel=nil
   local folder=o.localFX and o.localFX:FindFirstChild('HelperDrones')
   if folder then
    for _,m in ipairs(folder:GetChildren()) do
     if m:IsA('Model') and m:GetAttribute('Owner')==player.UserId then droneModel=m;break end
    end
   end
  end
  local hull=droneModel and droneModel:FindFirstChild('Hull')
  local body=hull and hull:IsA('Model') and hull.PrimaryPart
  if not body then droneAt=nil;return nil end
  local at,onScreen=cam:WorldToScreenPoint(body.Position)
  if not onScreen then droneAt=nil;return nil end
  local size=gui.AbsoluteSize
  local half=box.AbsoluteSize.X*.5
  local want=Vector2.new(math.clamp(at.X,half+T.MARGIN,math.max(half+T.MARGIN,size.X-half-T.MARGIN)),
   math.clamp(at.Y+T.BESIDE,T.MARGIN,math.max(T.MARGIN,size.Y-box.AbsoluteSize.Y-T.MARGIN)))
  droneAt=droneAt and droneAt:Lerp(want,.25) or want
  return droneAt
 end
 -- The beats (scene.introBeat): 'arrive' once the title is gone at step 1,
 -- then each beat step's own when it has been up T.BEAT seconds, sent again
 -- now and then until the server moves on.
 local arrived=false
 local beatStep,beatAt,beatSentAt=nil,0,0
 local shownTravel: string?=nil
 local shownStep: any=nil
 local saidAt=os.clock()
 local said=''
 local wasGone=false
 local spent=false -- (the line has been seen for its whole hold and left)
 local droppedStep: any=nil -- (the step whose line last dropped in)
 local arrivedAt,droneSeen=0,false -- (step 1: when the title went, and whether the drone has been in view)
 local refreshedAt=0
 local there=false -- (at the arrow's end: T.LINE_HOLD's note)
 local function refresh()
  step=player:GetAttribute('MA_Tutorial')
  local info=type(step)=='number' and T.STEPS[step]
  -- not over the title screen (it showed on top of PLAY)
  -- (info is false, not nil, once the tutorial is done: `info~=nil` kept
  -- the last step's strip on screen for good.)
  gui.Enabled=info and player:GetAttribute('MA_TitleUp')~=true and not (step==1 and not droneSeen) or false
  if not info then setArrow(false);return end
  if shownTravel then return end
  -- (The words are worked out first and set once: step 2 used to set the
  -- step's own words and then the balance over them on every refresh.)
  local text,subText=info.text,info.sub or ''
  if step==2 then
   -- (the balance as it is: a tester starting the intro over may hold some)
   local money=balance()
   if money then text='Your balance: '..Flat.money(money) end
  end
  if step==3 then
   -- (Agent playtest, Dec 9: "Go down to the planet · Fill your bag to 40 · 0%"
   -- was said while you fell, faded three seconds after you landed and never
   -- came back, and the HUD's own "Dig with the pickaxe" and "Face rock to
   -- vacuum it" stay quiet during the intro: on the field nothing said how
   -- rock gets into the bag, and the count was never seen. The words now
   -- follow where you are, and on the field they carry the count, so each
   -- rock picked up says the line again.)
   local units=tonumber(player:GetAttribute('BackpackUnits')) or 0
   local cap=tonumber(player:GetAttribute('BackpackCapacity')) or 0
   local goal=math.max(1,math.ceil(cap*T.FILL))
   local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
   local dig=DigCubeView and DigCubeView.DigCube
   local up=hr and dig and dig.HUB_GROUND_R<=0 and dig.inSky(hr.Position.Y)
   if cap<=0 then
   elseif player:GetAttribute('MA_Digging')==true then
    text=string.format('Fill your bag  %d/%d',math.min(units,goal),goal);subText=T.DIG_HOW
   elseif not up then
    text='Walk out to the rock';subText=string.format('Follow the arrow  ·  fill your bag to %d',goal)
   else
    subText=string.format('Mine rock to fill your bag to %d',goal)
   end
  end
  if label.Text~=text or sub.Text~=subText then
   label.Text=text;sub.Text=subText
   -- (A new step drops in from a little above.)
   -- (not the drone's step: that line goes where the drone is)
   if step~=1 and step~=droppedStep then
    droppedStep=step
    box.Position=UDim2.new(.5,0,0,132)
    game:GetService('TweenService'):Create(box,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,0,150)}):Play()
   end
  end
 end
 player:GetAttributeChangedSignal('MA_Tutorial'):Connect(refresh)
 player:GetAttributeChangedSignal('MA_Digging'):Connect(function() if step==3 then refresh() end end)
 player:GetAttributeChangedSignal('BackpackUnits'):Connect(function() if step==3 then refresh() end end)
 player:GetAttributeChangedSignal('MA_TitleUp'):Connect(refresh)
 refresh()

 RunService.RenderStepped:Connect(function(dt)
  local info=type(step)=='number' and T.STEPS[step]
  local titleUp=player:GetAttribute('MA_TitleUp')==true
  if step~=1 then arrived=false end
  if step==1 and not titleUp and not arrived then
   arrived=true;arrivedAt=os.clock();droneSeen=false
   if o.send then o.send('IntroBeat',{beat='arrive'}) end
  end
  -- (Step 1 waits for its drone: T.DRONE_WAIT.)
  local beside=step==1 and besideDrone() or nil
  if step==1 and arrived and not droneSeen and (beside or os.clock()-arrivedAt>=T.DRONE_WAIT) then droneSeen=true end
  local waiting=step==1 and not droneSeen
  if info and info.beat and not titleUp and not waiting then
   if beatStep~=step then beatStep=step;beatAt=os.clock() end
   local t=os.clock()
   if t-beatAt>=T.BEAT and t-beatSentAt>=1.5 and o.send then beatSentAt=t;o.send('IntroBeat',{beat=info.beat}) end
  elseif not (info and info.beat) then beatStep=nil end
  -- The balance pointer, beside the money while that step is up.
  local money=info and info.target=='balance' and not titleUp and moneyLabel()
  if money and money.AbsoluteSize.X>0 then
   local hud=money:FindFirstAncestorOfClass('ScreenGui')
   pointGui.IgnoreGuiInset=hud~=nil and hud.IgnoreGuiInset or false
   local x=money.AbsolutePosition.X+math.min(money.TextBounds.X,money.AbsoluteSize.X)+18+math.abs(math.sin(os.clock()*5))*10
   pointer.Position=UDim2.fromOffset(math.floor(x),math.floor(money.AbsolutePosition.Y+money.AbsoluteSize.Y/2))
   pointGui.Enabled=true
  elseif pointGui.Enabled then pointGui.Enabled=false end
  -- (Not over an open shop: its line lay across the Shield Shop's map.)
  -- (Blind playtest, Dec 5: the sale's number, its count and the next step's
  -- line landed on each other. The line waits for the sale: SaleView.)
  local selling=os.clock()<(tonumber(player:GetAttribute('MA_SaleUntil')) or 0)
  local want=(info and player:GetAttribute('MA_TitleUp')~=true and not selling and not waiting and not (o.shopOpen and o.shopOpen())) and true or false
  -- (Step 3's words follow where you are, TutorialView refresh: looked at
  -- again now and then, as landing changes nothing it listens to.)
  if step==3 and not shownTravel and os.clock()-refreshedAt>.25 then refreshedAt=os.clock();refresh() end
  -- (the line's own time: from when its words last changed, counted only while it can be seen)
  if label.Text~=said then said=label.Text;saidAt=os.clock();spent=false end
  -- (Playtest, Dec 6: "Hold E at the teleport pad · Buy your first drone"
  -- came during the sale, had 2 s left when it ended and was never read.
  -- While something hides a line it has not finished saying, its time waits.)
  if not want and not spent then saidAt=math.max(saidAt,os.clock()-1) end
  local gone=math.clamp((os.clock()-saidAt-T.LINE_HOLD)/.45,0,1)
  if gone>=1 then spent=true end
  -- (It rises a little and fades: it never reaches the bars over it.)
  if step~=1 then droneAt=nil end
  if beside then box.Position=UDim2.fromOffset(beside.X,beside.Y-24*gone);box.GroupTransparency=gone;wasGone=gone>0
  elseif gone>0 then box.Position=UDim2.new(.5,0,0,150-24*gone);box.GroupTransparency=gone;wasGone=true
  elseif wasGone or step==1 then wasGone=false;box.Position=UDim2.new(.5,0,0,150);box.GroupTransparency=0 end
  if gone>=1 then want=false end
  if gui.Enabled~=want then gui.Enabled=want end
  local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  local target: Vector3?=nil
  local travel: string?=nil
  if info and hr then
   if info.target=='none' or info.target=='balance' then target=nil
   elseif info.target~='field' then target=stationSpot(info.target)
   -- (out on the field already: no arrow; it comes back if you walk home)
   elseif player:GetAttribute('MA_Digging')~=true then target=fieldSpot() end
   -- On the ground with the station's stands to reach: the nearest pad up.
   local dig=DigCubeView and DigCubeView.DigCube
   -- (Playtest, Dec 4: "Sell it" led to a pad and up to the station while the
   -- ground sell station stood beside you. On the ground, selling is there.)
   local groundSell=info.target=='Sell' and dig and not dig.inSky(hr.Position.Y)
    and find('groundSell',function() local g=world:FindFirstChild('GroundSell',true);return g and g:IsA('BasePart') and g or nil end)
   -- (Its back counter, on the field side, when that is nearer: the arrow
   -- climbed over the roof to the front one. Dec 7.)
   local back=groundSell and find('groundSellBack',function() local g=world:FindFirstChild('GroundSellBack',true);return g and g:IsA('BasePart') and g or nil end)
   if back and (back.Position-hr.Position).Magnitude<(groundSell.Position-hr.Position).Magnitude then groundSell=back end
   if groundSell then target=groundSell.Position
   elseif target and dig and dig.HUB_GROUND_R<=0 and dig.inSky(target.Y) and not dig.inSky(hr.Position.Y) then
    local best,bestD=nil,math.huge
    local owned=tonumber(player:GetAttribute('MA_Pads')) or 0
    for _,e in ipairs(dig.EXTRACT.sites) do
     -- (Dec 8: only a pad that lifts you: the middle one, or a zone's you bought.)
     if not e[3] or e[3]<=owned then
      local d=(Vector3.new(e[1],0,e[2])-Vector3.new(hr.Position.X,0,hr.Position.Z)).Magnitude
      if d<bestD then best,bestD=e,d end
     end
    end
    target=best and Vector3.new(best[1],dig.GROUND,best[2]) or nil
    travel='up'
    -- (standing on it: no arrow, the column lifts you)
   -- (only while you are still on the deck: it stayed up all the way down the fall)
   elseif target and dig and dig.HUB_GROUND_R<=0 and info.target=='field' and hr.Position.Y>dig.STATION.y-10 then
    travel='down'
   end
  end
  -- (Owner, Dec 4 night: "in tutorial there is no prompt to go into
  -- teleporter!": the arrow led to the hole and to the pads, but the words
  -- only named the step. While the way there is down the hole or up a pad,
  -- the big line says so and the step's own words go under it.)
  if travel~=shownTravel or (travel and step~=shownStep) then
   shownTravel=travel;shownStep=step
   if travel and info then
    label.Text=T.TRAVEL[travel][1];sub.Text=T.TRAVEL[travel][2]..'  ·  '..info.text
   else
    label.Text='';refresh()
   end
  end
  local shopOpen=o.shopOpen and o.shopOpen()
  local near=target and hr and Vector3.new(target.X-hr.Position.X,0,target.Z-hr.Position.Z).Magnitude or 0
  -- (Reaching the arrow's end says the line again: T.LINE_HOLD.)
  local atEnd=target~=nil and hr~=nil and near<T.NEAR
  if atEnd and not there then saidAt=os.clock();spent=false end
  there=atEnd
  -- (Not under the title either: the loading screen lifts onto a still world.)
  if not target or not hr or shopOpen or near<T.NEAR or player:GetAttribute('MA_TitleUp')==true then
   -- (Release playtest, Dec 9: at the sell counter the camera sat inside the
   -- glowing kiosk and its gold fill washed out the screen. Once you are
   -- there only its outline stays.)
   highlight.FillTransparency=math.min(1,highlight.FillTransparency+dt*3)
   setArrow(false);return
  end
  setArrow(true)
  clock+=dt
  highlight.FillTransparency=.55+.3*math.sin(clock*3.2)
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
 -- The names that step aside (T.NAME_NEAR): every StoreTitle board on the
 -- map, each label's and outline's own transparency kept to fade from.
 local boards={}
 local function addBoard(d: Instance)
  if d:IsA('BillboardGui') and d.Name=='StoreTitle' and not boards[d] then boards[d]={looks={},fade=0} end
 end
 -- (Read as it starts to fade, while it is all there: a shop's gate line
 -- and the Merge Machine's count are added after the board.)
 local function looksOf(board: Instance): {any}
  local looks={}
  for _,x in ipairs(board:GetDescendants()) do
   if x:IsA('TextLabel') then table.insert(looks,{x,'TextTransparency',x.TextTransparency})
   elseif x:IsA('UIStroke') then table.insert(looks,{x,'Transparency',x.Transparency}) end
  end
  return looks
 end
 task.spawn(function()
  local map=world and (world:FindFirstChild('Map') or world:WaitForChild('Map',30))
  if not map then return end
  map.DescendantAdded:Connect(function(d)
   if d:IsA('BillboardGui') and d.Name=='StoreTitle' then addBoard(d) end
  end)
  for _,d in ipairs(map:GetDescendants()) do addBoard(d) end
 end)
 RunService.RenderStepped:Connect(function(dt)
  local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  local cam=workspace.CurrentCamera
  for board,rec in pairs(boards) do
   if not board.Parent then boards[board]=nil;continue end
   local at=board.Adornee or board.Parent
   local want=0
   if at and at:IsA('BasePart') then
    if hr then
     local d=Vector3.new(at.Position.X-hr.Position.X,0,at.Position.Z-hr.Position.Z).Magnitude
     want=1-math.clamp((d-T.NAME_NEAR)/(T.NAME_FAR-T.NAME_NEAR),0,1)
    end
    if cam then
     local c=(cam.CFrame.Position-(at.Position+board.StudsOffsetWorldSpace)).Magnitude
     want=math.max(want,1-math.clamp((c-T.CAM_NEAR)/(T.CAM_FAR-T.CAM_NEAR),0,1))
    end
   end
   if math.abs(want-rec.fade)>.01 then
    if rec.fade==0 then rec.looks=looksOf(board) end
    rec.fade+=(want-rec.fade)*math.min(1,dt*8)
    if math.abs(want-rec.fade)<.01 then rec.fade=want end
    for _,look in ipairs(rec.looks) do
     local x,key,base=look[1],look[2],look[3]
     if x.Parent then x[key]=base+(1-base)*rec.fade end
    end
   end
  end
 end)
 return {refresh=refresh,gui=gui,folder=folder}
end

return T
