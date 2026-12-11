-- The intro (owner, Dec 3: "bee swarm is smart because it introduces
-- complexity ... there is no shell shop at first. you just mine. then you
-- empty backpack -> sell station introduced and highlighted (all other
-- buildings are greyed out) then you sell, and the shell shop becomes
-- colored. then you buy your first shell ... then the equip shop opens").
-- The server owns the step (Server scene.tutorialTick, the LocalPlayer
-- attribute MA_Tutorial; nil when there is no intro or it is done).
--
-- Reworked Dec 10 (owner: "completely rework the intro stuff. i think you
-- should spawn in your pretty bare field with no other ui or anything, and
-- then your drone flys in while being completely highlighted ... it then
-- says like this is your droe. but instead of being like half transparent
-- text in the middle, it should follow the drone, and then you press ok in a
-- prompt etc. then the backpack ui appears and it says like mission; fill
-- the backpack. and THEN it directs you away from your plot into the drop
-- zone. this whole time all buildins have no titles, completely greyed out.
-- you drop sell, return then the shop is highlgihted"; "also rework both the
-- highlighting and the pointer arrow. they look horrible and vibecoded"):
--
--   1 your drone comes down to you on your plot, lit white all over; a card
--     rides under it, "This is your drone", with OK.
--   2 the bag bar drops in (TacticalHUD HUD.INTRO_BAG) and the mission's
--     card hangs under it, "Fill the backpack", with OK.
--   3 the mission stays under the bag bar as a small card with its count;
--     the way leads off your plot to the hatch, then out onto the rock.
--   4 sell  5 buy the Mining Shell  6 put it on at the bay  7 back down.
--
-- What it draws: the two cards (solid, in the shops' confirm look), the way
-- (a row of white dots on the ground that you walk along, and a green pin
-- on the screen over where it ends, which slides to the screen's edge and
-- points when that is out of view), and the hub as far as you have come: a
-- building not open yet is grey with no name and its prompt off; the one
-- you need now has its colours and a thin white outline.
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local GS=game:GetService('GuiService')
local T={}
local Flat=Shops.Flat
T.NEAR=18             -- studs from the target: the way goes, you are there
T.LIFT=.14            -- studs the dots lie over the ground
T.DOTS=12             -- dots drawn ahead of you
T.DOT=2.4             -- studs: a dot's part (its disc is DOT_FACE of that at its fullest)
T.DOT_FACE=.66
T.DOT_PX=48           -- its SurfaceGui's pixels per stud
T.DOT_GAP=3.6         -- studs between dots
T.DOT_FROM=4          -- the first dot, studs ahead of you
T.DOT_END=5           -- the last one, studs short of the target
T.PIN=44              -- px: the pin on the screen
T.PIN_EDGE={x=56,top=150,bottom=110} -- px in from the screen's edges it stays
T.CELLS=2             -- Server scene.TUTORIAL_CELLS (of the bag's five)
T.FILL=T.CELLS/5      -- step 3 ends with the bag this full (Server scene.TUTORIAL_FILL)
-- (Owner, Dec 6: "start text stays there". The mission's own line stays
-- while it is the mission; the line under it, how to do it right now, is
-- said for LINE_HOLD seconds after it changes, then folds away. Reaching
-- the way's end says it again.)
T.LINE_HOLD=7
-- How rock gets into the bag, said on the field while the intro asks you to
-- fill it (the hotbar's keys).
T.DIG_HOW='Break rock, then vacuum it up'
-- (Agent playtest, Dec 9: "This is your drone" was said while the drone was
-- still coming down out of view. Its card waits for the drone to be within
-- DRONE_NEAR studs of you, or DRONE_WAIT seconds at most.)
T.DRONE_WAIT=10
T.DRONE_NEAR=18
T.FIELD_OUT=20        -- studs past the hub ground's edge the field's way leads
-- The way there, when it is on the other level (the station is 700 studs up).
T.TRAVEL={down='Press E on the glass hatch',up='Hold E on the lift pad'}
-- (and while it is still a walk away)
T.TRAVEL_FAR={down='Follow the dots to the hatch',up='Follow the dots to the lift pad'}
-- Match the nearby prompt without asking a phone player for a key.
local function instruction(text)
 if UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse then return text end
 local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
 if text==T.TRAVEL.down then return touch and 'Tap Drop at the hatch' or 'Use the hatch' end
 if text==T.TRAVEL.up then return touch and 'Hold the lift button' or 'Hold the lift prompt' end
 if text==T.STEPS[4].sub then return touch and 'Tap Sell at the station' or 'Use the sell station' end
 return text
end
T.CARD_W=320          -- px: the drone's card
-- A building's floating name (its StoreTitle board) fades out as you come
-- to it, gone within NAME_NEAR studs (flat) and back by NAME_FAR; at its
-- counter the prompt names it. (Release playtest, Dec 9.)
T.NAME_NEAR=14
T.NAME_FAR=22
-- And as the camera comes to it, gone within CAM_NEAR studs of the board
-- and back by CAM_FAR. (Agent playtest, Dec 9.)
T.CAM_NEAR=12
T.CAM_FAR=20
-- `target`: a station's Interaction, 'field' or 'none'; `beat`: the step
-- ends when its card's OK is pressed (Server scene.introBeat).
T.STEPS={
 {text='This is your drone',sub='Give it a shell to start mining',target='none',beat='drone'},
 {text='Fill the backpack',sub='Rock is down on the planet',target='none',beat='mission'},
 {text='Fill the backpack',sub='Rock is down on the planet',target='field'},
 {text='Sell your rock',sub='Press E at the sell station',target='Sell'},
 {text='Buy a Mining Shell',sub='At the Shell Shop',target='Stock'},
 {text='Put the shell on your drone',sub='At the Drone Bay',target='Bay'},
 {text='Go back down',sub='Your drone mines beside you now',target='field'},
}
-- The buildings, by their station's Interaction, and the step that opens
-- each (99: when the intro is done). `kiosk`: its model, greyed with it
-- (`also`: a second one). `store`: a shop your drone cores open
-- (Shops.STORES; owner, Dec 6: "you should not even be able to open the shop
-- if you dont have enough drones"): shut the same way, grey with its prompt
-- off and "NEEDS n CORES" under its name, until your cores reach it; then
-- its colour climbs back.
T.BUILDINGS={
 {interaction='Sell',kiosk='SellKiosk',also='GroundSellKiosk',opens=4},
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
 -- (The Merge Machine: grey through the intro like the rest. Its presses
 -- are switched by the sweep below, not here: `ownPrompts`.)
 {interaction='Merge',kiosk='MergeMachine',opens=99,ownPrompts=true},
}
-- ("completely greyed out": a shut building is one flat grey, GREY_MIX of
-- the way there from its own shade.)
T.GREY=Color3.fromRGB(168,168,172)
T.GREY_MIX=.86
local WHITE=Color3.new(1,1,1)
local PALE=Color3.fromRGB(246,242,236) -- the cards' face (the shops' confirm box)

function T.new(o: any)
 local player=o.player or Players.LocalPlayer
 local world=o.world
 local INK=Flat.INK
 local folder=Instance.new('Folder');folder.Name='TutorialGuide';folder.Parent=o.localFX or workspace

 -- The way's dots: each a clear slab lying on the ground with a green disc
 -- drawn on its top (a SurfaceGui, so it is crisp and the same at every
 -- hour: nothing glows), ink edge. Green is go: the pin's and the prompts'
 -- key's. (First look, Dec 10: white discs were lost on the pale deck.)
 local dots={}
 for i=1,T.DOTS do
  local p=Instance.new('Part');p.Name='Dot';p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Transparency=1;p.Size=Vector3.new(T.DOT,.05,T.DOT);p.CFrame=CFrame.new(0,-500,0);p.Parent=folder
  local sg=Instance.new('SurfaceGui');sg.Face=Enum.NormalId.Top;sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;sg.PixelsPerStud=T.DOT_PX
  sg.LightInfluence=0;sg.ZOffset=1;sg.Enabled=false;sg.Parent=p
  local c=Instance.new('Frame');c.Name='Disc';c.AnchorPoint=Vector2.new(.5,.5);c.Position=UDim2.fromScale(.5,.5);c.Size=UDim2.fromScale(T.DOT_FACE,T.DOT_FACE)
  c.BorderSizePixel=0;c.BackgroundColor3=Flat.VIVID.go;c.Parent=sg
  Instance.new('UICorner',c).CornerRadius=UDim.new(1,0)
  local s=Instance.new('UIStroke');s.Color=INK;s.Thickness=5;s.Parent=c
  dots[i]={part=p,gui=sg,face=c,stroke=s,index=-1,y=0,at=-10}
 end

 local gui=Instance.new('ScreenGui');gui.Name='Tutorial';gui.ResetOnSpawn=false;gui.DisplayOrder=13;gui.IgnoreGuiInset=true
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild('PlayerGui')

 -- The pin: a green disc with a white chevron, over the way's end. In a
 -- CanvasGroup so it fades as one.
 local pin=Instance.new('CanvasGroup');pin.Name='Pin';pin.BackgroundTransparency=1;pin.AnchorPoint=Vector2.new(.5,.5)
 pin.Size=UDim2.fromOffset(T.PIN+12,T.PIN+12);pin.GroupTransparency=1;pin.Visible=false;pin.Parent=gui
 local pinFace=Flat.new('Frame',pin,{Name='Face',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(T.PIN,T.PIN),BackgroundColor3=Flat.VIVID.go})
 Flat.round(pinFace,'pill');Flat.hairline(pinFace,2,INK,.15)
 local pinMark=Flat.new('Frame',pinFace,{Name='Mark',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(T.PIN,T.PIN)})
 for _,side in ipairs({-1,1}) do
  -- (two round-ended bars meeting at the bottom: a V that points down)
  Flat.round(Flat.new('Frame',pinMark,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,side*5.2,.5,2),Size=UDim2.fromOffset(17,5.5),
   Rotation=-side*45,BackgroundColor3=WHITE}),'pill')
 end

 -- A card: a pale rounded block with a hairline, in a CanvasGroup a little
 -- larger than it (its edge is not cut), so it comes and goes as one.
 local function card(name: string,top: number)
  local group=Instance.new('CanvasGroup');group.Name=name;group.BackgroundTransparency=1;group.GroupTransparency=1;group.Visible=false
  group.AnchorPoint=Vector2.new(.5,0);group.Parent=gui
  local face=Flat.new('Frame',group,{Name='Face',Position=UDim2.fromOffset(6,top),Size=UDim2.new(1,-12,1,-top-6),BackgroundColor3=PALE})
  Flat.round(face,20)
  return {group=group,face=face,shown=0,want=false}
 end
 local step: any=nil
 local pressed: {[string]: number}={}
 local beatSentAt=0
 -- OK on a card: its beat goes to the server (and again every second until
 -- the step moves on: a beat that came too soon is not lost).
 local function press(beat: string)
  local info=type(step)=='number' and T.STEPS[step]
  if not info or info.beat~=beat or pressed[beat] then return end
  pressed[beat]=os.clock();beatSentAt=0
  if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(gui) then GS.SelectedObject=nil end
 end
 -- The drone's card: a short leader up to the drone (the prompts' leader),
 -- its name, a line, OK.
 local LEAD=16
 local say=card('Say',LEAD)
 say.group.Size=UDim2.fromOffset(T.CARD_W+12,LEAD+146+6)
 say.scale=Flat.new('UIScale',say.group,{})
 say.lead=Flat.new('Frame',say.group,{Name='Leader',BackgroundColor3=INK,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,5),Size=UDim2.fromOffset(2,LEAD-5)})
 say.foot=Flat.new('Frame',say.group,{Name='Foot',BackgroundColor3=INK,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,0),Size=UDim2.fromOffset(6,6)})
 Flat.round(say.foot,'pill')
 say.title=Flat.text(say.face,'',26,INK,{Name='Title',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,14),Size=UDim2.new(1,0,0,32)})
 say.sub=Flat.text(say.face,'',20,Flat.MUTED,{Name='Sub',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,46),Size=UDim2.new(1,-16,0,26)})
 say.ok=Flat.button(say.face,{text='OK',textSize=22,size=UDim2.fromOffset(T.CARD_W-32,48),mesh='mint',font=Flat.HEAVY,onClick=function() press('drone') end})
 say.ok.root.Name='OK';say.ok.root.Position=UDim2.fromOffset(16,82)
 say.ok.set('OK',nil,Flat.ON_MESH.mint,true)
 -- The mission's card, under the bag bar: a tiny MISSION, the mission, how
 -- to do it right now, and OK while it is being given.
 local mission=card('Mission',6)
 mission.w,mission.h=260,142
 mission.cap=Flat.text(mission.face,'MISSION',Flat.SIZE.tiny,Flat.TAG_INK.gold,{Name='Caption',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,
  Position=UDim2.fromOffset(0,8),Size=UDim2.new(1,0,0,12)})
 mission.title=Flat.text(mission.face,'',24,INK,{Name='Title',FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,20),Size=UDim2.new(1,0,0,30)})
 mission.sub=Flat.text(mission.face,'',20,Flat.MUTED,{Name='Sub',FontFace=Flat.SANS_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,50),Size=UDim2.new(1,0,0,24)})
 mission.ok=Flat.button(mission.face,{text='OK',textSize=22,size=UDim2.fromOffset(200,44),mesh='mint',pattern=false,font=Flat.HEAVY,onClick=function() press('mission') end})
 mission.ok.root.Name='OK';mission.ok.root.AnchorPoint=Vector2.new(.5,0);mission.ok.root.Position=UDim2.new(.5,0,0,84)
 mission.ok.set('OK',nil,Flat.ON_MESH.mint,true)
 mission.face.ClipsDescendants=true
 -- A phone gets two short lines with the OK alongside them. Reserve the
 -- centre for the character even while the instruction is still visible.
 local function missionLayout(short,giving)
  if mission.short==short and mission.giving==giving then return end
  mission.short,mission.giving=short,giving
  mission.cap.Visible=not short
  local aside=short and giving and 84 or 0
  mission.title.Size=UDim2.new(1,-24-aside,0,short and 24 or 30)
  mission.title.Position=UDim2.fromOffset(12,short and 6 or 20)
  mission.sub.Size=UDim2.new(1,-24-aside,0,short and 21 or 24)
  mission.sub.Position=UDim2.fromOffset(12,short and 30 or 50)
  mission.title.Fit.MaxTextSize=short and 20 or 24
  mission.sub.Fit.MaxTextSize=short and 17 or 20
  mission.ok.root.AnchorPoint=short and Vector2.new(1,.5) or Vector2.new(.5,0)
  mission.ok.root.Position=short and UDim2.new(1,-8,.5,0) or UDim2.new(.5,0,0,84)
  mission.ok.root.Size=short and UDim2.fromOffset(76,44) or UDim2.fromOffset(200,44)
  mission.h=short and 58 or giving and 142 or 84
 end
 for _,t in ipairs({mission.title,mission.sub}) do
  t.TextScaled=true
  Flat.new('UITextSizeConstraint',t,{Name='Fit',MinTextSize=13,MaxTextSize=t.TextSize})
 end
 -- (Enter presses the card's OK; a pad's A does through its selection.)
 UIS.InputBegan:Connect(function(input)
  if input.KeyCode~=Enum.KeyCode.Return and input.KeyCode~=Enum.KeyCode.KeypadEnter then return end
  if UIS:GetFocusedTextBox() then return end
  if say.shown>.6 then press('drone') elseif mission.shown>.6 and step==2 then press('mission') end
 end)

 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 -- The ground's height under a point at about your height (your feet's, where
 -- there is none: over the gap between two decks).
 local function groundY(at: Vector3): number
  params.FilterDescendantsInstances={folder,player.Character}
  local hit=workspace:Raycast(at+Vector3.new(0,14,0),Vector3.new(0,-70,0),params)
  return hit and hit.Position.Y or at.Y-3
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
   -- nothing said to walk off it. On it, the way leads just past its edge,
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
 local function model(name: string?): Instance?
  return name and find('kiosk:'..name,function() return world:FindFirstChild(name,true) end) or nil
 end
 local function kioskOf(b): Instance? return model(b.kiosk) end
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
  for _,name in ipairs({b.kiosk or false,b.also or false}) do
   local kiosk=name and model(name)
   if kiosk then for _,d in ipairs(kiosk:GetDescendants()) do if d:IsA('BasePart') and d.Transparency<1 then table.insert(out,d) end end end
  end
  return out,st
 end
 local function grey(c: Color3): Color3
  local l=c.R*.3+c.G*.59+c.B*.11
  return Color3.new(l,l,l):Lerp(T.GREY,T.GREY_MIX)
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
 -- One part grey (its colour kept in IntroColor) or back in its colour.
 local function shade(part: BasePart,on: boolean,baseY: number?)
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
   local delay=math.clamp((part.Position.Y-(baseY or part.Position.Y)+6)*.05,0,.8)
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
 -- (First look, Dec 10: the shut Research Station's green lamp still lit
 -- the grey kiosks round it. A shut thing's lights are off, and its floating
 -- words with them where `words`.)
 local function dim(root: Instance,on: boolean,words: boolean?)
  for _,d in ipairs(root:GetDescendants()) do
   if d:IsA('Light') or (words and d:IsA('BillboardGui')) then
    if on then
     if d.Enabled then d:SetAttribute('IntroOff',true);d.Enabled=false end
    elseif d:GetAttribute('IntroOff') then d:SetAttribute('IntroOff',nil);d.Enabled=true end
   end
  end
 end
 local function setShut(b,on: boolean)
  local parts,st=partsOf(b)
  for _,part in ipairs(parts) do shade(part,on,st and st.Position.Y or nil) end
  for _,name in ipairs({b.kiosk or false,b.also or false}) do
   local kiosk=name and model(name)
   if kiosk then dim(kiosk,on) end
  end
  -- (Dec 6: there are two sell counters, the sky one and the ground one, and
  -- only the first found was shut: every station of this kind, by its prompt.)
  if not b.ownPrompts then
   for _,d in ipairs(promptsOf(b.interaction)) do if d.Parent then d.Enabled=not on end end
  end
  -- (A shop's sign: the cores it needs show only while it is shut.)
  local gate=(b.store or b.lab) and st and st:FindFirstChild('StoreTitle') and st.StoreTitle:FindFirstChild('Gate')
  if gate then gate.Visible=on end
  if b.cores and st and st:FindFirstChild('StoreTitle') and st.StoreTitle:FindFirstChild('Gate') then
   st.StoreTitle.Gate.Text=on and ('NEEDS '..b.cores..' CORES') or 'DRONE CORES'
  end
  -- (A kiosk that loads later is caught by the next sweep.)
  shut[b.interaction]=on and #parts>0 or nil
 end
 -- The building you need now: a thin white outline, and from far off the
 -- faintest white over it, breathing (no gold wash: its colours coming back
 -- among the grey ones are what picks it out).
 local glow=Instance.new('Highlight');glow.Name='IntroOutline';glow.FillColor=WHITE;glow.OutlineColor=WHITE
 glow.FillTransparency=1;glow.DepthMode=Enum.HighlightDepthMode.Occluded;glow.Enabled=false;glow.Parent=folder
 -- Your drone as it comes: white all over, seen through anything.
 local droneLight=Instance.new('Highlight');droneLight.Name='IntroDrone';droneLight.FillColor=WHITE;droneLight.OutlineColor=WHITE
 droneLight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop;droneLight.Enabled=false;droneLight.Parent=folder
 -- The names the intro has opened ('Sell', 'Stock', ...): a board over
 -- anything else is not shown while it runs ("all buildins have no titles").
 local introOn=false
 local named: {[string]: boolean}={}
 local function sweep()
  local now=player:GetAttribute('MA_Tutorial')
  local stepNow=type(now)=='number' and now or nil
  introOn=stepNow~=nil
  for _,b in ipairs(T.BUILDINGS) do
   local closed=stepNow~=nil and stepNow<b.opens
   named[b.interaction]=not closed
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
  -- Your plot's displays (PlotDisplays: the ore shelf, the area table and
  -- their words) are grey and unnamed through the intro, as the hub is: you
  -- start on a bare plot.
  local index=player:GetAttribute('MA_Plot')
  local ring=world and index and find('plotRing',function() return world:FindFirstChild('PlotRing',true) end)
  if ring then
   for _,plot in ipairs(ring:GetChildren()) do
    local shown=plot:GetAttribute('PlotIndex')==index and plot:FindFirstChild('Displays')
    if shown then
     for _,d in ipairs(shown:GetDescendants()) do if d:IsA('BasePart') and d.Transparency<1 then shade(d,introOn,nil) end end
     dim(shown,introOn,true)
    end
   end
  end
  -- The one you need now is outlined (on the ground, the sell station there).
  local info=stepNow and T.STEPS[stepNow]
  local want=info and info.target~='field' and info.target~='none' and info.target
  local adornee=nil
  if want then
   local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
   local dig=DigCubeView and DigCubeView.DigCube
   local down=hr and dig and not dig.inSky(hr.Position.Y)
   for _,b in ipairs(T.BUILDINGS) do
    if b.interaction==want then
     adornee=(down and model(b.also)) or kioskOf(b) or station(want)
    end
   end
  end
  glow.Adornee=adornee;glow.Enabled=adornee~=nil
 end
 player:GetAttributeChangedSignal('MA_Tutorial'):Connect(sweep)
 player:GetAttributeChangedSignal('MA_Drones'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_LabOpen'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_Opened'):Connect(function() pcall(sweep) end)
 player:GetAttributeChangedSignal('MA_Rings'):Connect(function() pcall(sweep) end)
 task.spawn(function() while folder.Parent do pcall(sweep);task.wait(1.5) end end)

 -- Your drone's body (its hull's ball), for the card and the light.
 local droneModel: Model?=nil
 local droneLookAt=0
 local function droneBody(): BasePart?
  local t=os.clock()
  if (not droneModel or not droneModel.Parent) and t-droneLookAt>.3 then
   droneLookAt=t;droneModel=nil
   local helpers=o.localFX and o.localFX:FindFirstChild('HelperDrones')
   if helpers then
    for _,m in ipairs(helpers:GetChildren()) do
     if m:IsA('Model') and m:GetAttribute('Owner')==player.UserId then
      -- (a tester starting over may have helpers out: the bare one first)
      if not droneModel or string.find(m.Name,'Bare',1,true) then droneModel=m end
     end
    end
   end
  end
  local hull=droneModel and droneModel:FindFirstChild('Hull')
  local body=hull and hull:IsA('Model') and hull.PrimaryPart
  return body or nil
 end
 -- The HUD's bag bar, which the mission hangs under.
 -- (Its frame, BagTop, gives the middle; its track, BagBar, the bottom edge.
 -- First look, Dec 10: the track alone is only the bar's empty end, and the
 -- card slid right as the bag filled.)
 local bagTop: GuiObject?=nil
 local bagBar: GuiObject?=nil
 local function bag(): (GuiObject?,GuiObject?)
  if bagTop and bagTop.Parent and bagBar and bagBar.Parent then return bagTop,bagBar end
  local hud=player.PlayerGui:FindFirstChild('MiningAwayHUD')
  local top=hud and hud:FindFirstChild('BagTop',true)
  local bar=top and (top:FindFirstChild('BagBar',true) or top)
  bagTop=top and top:IsA('GuiObject') and top or nil
  bagBar=bar and bar:IsA('GuiObject') and bar or nil
  return bagTop,bagBar
 end
 -- A card's coming and going: it fades, and `rise` px of a drop into place.
 local function showCard(c,dt: number)
  c.shown+=((c.want and 1 or 0)-c.shown)*math.min(1,dt*(c.want and 9 or 14))
  if not c.want and c.shown<.02 then c.shown=0 end
  c.group.Visible=c.shown>0
  c.group.GroupTransparency=1-c.shown
 end

 local clock=0
 local arrived,arrivedAt,droneNear=false,0,false
 local droneGlow=0
 local sayAt: Vector2?=nil
 local stepAt=os.clock()      -- when this step began
 local subAt=os.clock()       -- when the mission's second line last changed (or was said again)
 local spent=false            -- it has been up for its whole hold and folded away
 local there=false            -- at the way's end
 local guide=0                -- the way's dots and pin, 0..1
 local pinAt: Vector2?=nil
 local lastTarget: Vector3?=nil
 RunService.RenderStepped:Connect(function(dt)
  local now=os.clock()
  clock+=dt
  local raw=player:GetAttribute('MA_Tutorial')
  if raw~=step then step=raw;pressed={};stepAt=now;subAt=now;spent=false end
  local info=type(step)=='number' and T.STEPS[step] or nil
  local titleUp=player:GetAttribute('MA_TitleUp')==true
  local cam=workspace.CurrentCamera
  local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
  local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  local shopOpen=(o.shopOpen and o.shopOpen()) and true or false
  local dig=DigCubeView and DigCubeView.DigCube

  -- 1: the title goes, the drone is sent for ('arrive'), and its card waits
  -- for it to reach you.
  if step~=1 then arrived=false;droneNear=false end
  if step==1 and not titleUp and not arrived then
   arrived=true;arrivedAt=now;droneNear=false
   if o.send then o.send('IntroBeat',{beat='arrive'}) end
  end
  local body=(step==1 or droneGlow>.01) and droneBody() or nil
  if step==1 and arrived and not droneNear then
   if (body and hr and (body.Position-hr.Position).Magnitude<T.DRONE_NEAR) or now-arrivedAt>=T.DRONE_WAIT then droneNear=true end
  end
  -- (An OK pressed: its beat, until the server moves the step on.)
  if info and info.beat and pressed[info.beat] and now-beatSentAt>=1 and o.send then
   beatSentAt=now;o.send('IntroBeat',{beat=info.beat})
  end
  -- The drone's light: on as soon as there is a drone, off once you have met.
  local lit=(step==1 and body~=nil and not pressed.drone) and 1 or 0
  droneGlow+=(lit-droneGlow)*math.min(1,dt*(lit>droneGlow and 10 or 2.2))
  if droneGlow>.01 and droneModel and droneModel.Parent then
   droneLight.Adornee=droneModel;droneLight.Enabled=true
   droneLight.FillTransparency=1-droneGlow*(.74+.1*math.sin(clock*3))
   droneLight.OutlineTransparency=1-droneGlow
  elseif droneLight.Enabled then droneLight.Enabled=false;droneLight.Adornee=nil end

  -- The drone's card, under the drone wherever it is on the screen.
  say.want=step==1 and droneNear and not pressed.drone and not titleUp
  if say.want and say.title.Text~=T.STEPS[1].text then say.title.Text=T.STEPS[1].text;say.sub.Text=T.STEPS[1].sub end
  local wasUp=say.shown>0
  showCard(say,dt)
  if say.shown>0 then
   local fit=math.clamp(math.min(vp.X/900,vp.Y/560),.72,1)
   say.scale.Scale=fit*(.92+.08*say.shown)
   local w,h=(T.CARD_W+12)*fit,(LEAD+152)*fit
   local at=Vector2.new(vp.X/2,vp.Y*.56)
   local tied=false
   if body and cam then
    local v=cam:WorldToViewportPoint(body.Position)
    if v.Z>0 and v.X>0 and v.X<vp.X and v.Y>-40 and v.Y<vp.Y then
     local r=body.Size.X*.5*vp.Y/(2*v.Z*math.tan(math.rad(cam.FieldOfView)*.5))
     at=Vector2.new(v.X,v.Y+r+6);tied=true
    end
   end
   local x=math.clamp(at.X,w/2+12,math.max(w/2+12,vp.X-w/2-12))
   local y=math.clamp(at.Y,12,math.max(12,vp.Y-h-12))
   -- (the leader only while the card really hangs from the drone)
   tied=tied and math.abs(x-at.X)<1 and math.abs(y-at.Y)<1
   local goal=Vector2.new(x,y)
   sayAt=(sayAt and wasUp) and sayAt:Lerp(goal,math.min(1,dt*14)) or goal
   say.group.Position=UDim2.fromOffset(sayAt.X,sayAt.Y)
   say.lead.Visible=tied;say.foot.Visible=tied
   if say.want and not wasUp and UIS:GetLastInputType().Name:find('Gamepad') then GS.SelectedObject=say.ok.root end
  else sayAt=nil end

  -- Where the step sends you, and whether the way there changes level.
  local target: Vector3?=nil
  local travel: string?=nil
  if info and hr then
   if info.target=='none' then target=nil
   elseif info.target~='field' then target=stationSpot(info.target)
   -- (out on the field already: no way; it comes back if you walk home)
   elseif player:GetAttribute('MA_Digging')~=true then target=fieldSpot() end
   -- (Playtest, Dec 4: "Sell it" led to a pad and up to the station while the
   -- ground sell station stood beside you. On the ground, selling is there.)
   local groundSell=info.target=='Sell' and dig and not dig.inSky(hr.Position.Y)
    and find('groundSell',function() local g=world:FindFirstChild('GroundSell',true);return g and g:IsA('BasePart') and g or nil end)
   -- (Its back counter, on the field side, when that is nearer. Dec 7.)
   local back=groundSell and find('groundSellBack',function() local g=world:FindFirstChild('GroundSellBack',true);return g and g:IsA('BasePart') and g or nil end)
   if back and (back.Position-hr.Position).Magnitude<(groundSell.Position-hr.Position).Magnitude then groundSell=back end
   if groundSell then target=groundSell.Position
   -- On the ground with the station's stands to reach: the nearest pad up.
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
   -- (only while you are still on the deck: not all the way down the fall)
   elseif target and dig and dig.HUB_GROUND_R<=0 and info.target=='field' and hr.Position.Y>dig.STATION.y-10 then
    travel='down'
   end
  end
  local near=target and hr and Vector3.new(target.X-hr.Position.X,0,target.Z-hr.Position.Z).Magnitude or 0
  -- (Reaching the way's end says the second line again: T.LINE_HOLD.)
  local atEnd=target~=nil and hr~=nil and near<T.NEAR
  if atEnd and not there then subAt=now;spent=false end
  there=atEnd

  -- The mission, under the bag bar.
  -- (Not over an open shop, and not across a sale: SaleView's number.)
  local selling=now<(tonumber(player:GetAttribute('MA_SaleUntil')) or 0)
  local giving=step==2 and not pressed.mission
  mission.want=info~=nil and step>=2 and not titleUp and not shopOpen and not selling and (step>2 or now-stepAt>.5)
  local short=vp.X>vp.Y and vp.Y<Flat.SHORT
  if info and step>=2 then
   local text,subText=info.text,info.sub or ''
   if step==3 then
    -- (Agent playtest, Dec 9: on the field nothing said how rock gets into
    -- the bag, and the count was never seen. The words follow where you are.)
    local units=tonumber(player:GetAttribute('BackpackUnits')) or 0
    local cap=tonumber(player:GetAttribute('BackpackCapacity')) or 0
    local goal=math.max(1,math.ceil(cap*T.FILL))
    -- (Blind playtest, Dec 10: "Fill the backpack 12/40" under a bag bar that
    -- read 12/100. The mission says how far it means.)
    if cap>0 then text=string.format('Collect rock  ·  %d/%d',math.min(units,goal),goal) end
    if travel=='down' then subText=atEnd and T.TRAVEL.down or T.TRAVEL_FAR.down
    elseif player:GetAttribute('MA_Digging')==true then subText=T.DIG_HOW
    elseif hr and dig and not dig.inSky(hr.Position.Y) then subText='Walk out onto the rock' end
   elseif travel then subText=(atEnd and T.TRAVEL or T.TRAVEL_FAR)[travel] end
   subText=instruction(subText)
   if mission.title.Text~=text then mission.title.Text=text end
   if mission.sub.Text~=subText then mission.sub.Text=subText;subAt=now;spent=false end
  end
  -- (Playtest, Dec 6: a line that came during a sale was never read. While
  -- something hides a line it has not finished saying, its time waits.)
  if not mission.want and not spent then subAt=math.max(subAt,now-1) end
  local gone=giving and 0 or math.clamp((now-subAt-T.LINE_HOLD)/.4,0,1)
  if gone>=1 then spent=true end
  showCard(mission,dt)
  if mission.shown>0 then
   mission.sub.TextTransparency=gone
   mission.ok.root.Visible=giving
   missionLayout(short,giving)
   local wantH=short and (36+22*(1-gone)) or giving and 142 or 60+24*(1-gone)
   local width=gui.AbsoluteSize.X>1 and gui.AbsoluteSize.X or vp.X
   local wantW=short and (giving and 352 or gone<1 and 310 or 268) or (giving and 352 or 388)
   local k=math.min(1,dt*12)
   mission.w=math.min(wantW,math.max(1,width-28))
   mission.h+=(wantH-mission.h)*k
   mission.group.Size=UDim2.fromOffset(math.floor(mission.w+12.5),math.floor(mission.h+12.5))
   local top,bar=bag()
   local x,y=width/2,short and 56 or 96
   if top and bar and top.AbsoluteSize.X>0 then
    x=top.AbsolutePosition.X+top.AbsoluteSize.X/2-gui.AbsolutePosition.X
    y=math.max(8,bar.AbsolutePosition.Y+bar.AbsoluteSize.Y-gui.AbsolutePosition.Y+4)
   end
   if width>=mission.w+16 then x=math.clamp(x,mission.w/2+8,width-mission.w/2-8) end
   mission.group.Position=UDim2.fromOffset(math.floor(x+.5),math.floor(y-8*(1-mission.shown)+.5))
   if giving and mission.want and mission.shown<.5 and UIS:GetLastInputType().Name:find('Gamepad') then GS.SelectedObject=mission.ok.root end
  end

  -- The way: dots along the ground from you toward the target, and the pin.
  local leading=target~=nil and hr~=nil and not shopOpen and not titleUp and near>=T.NEAR
  if target then lastTarget=target end
  guide+=((leading and 1 or 0)-guide)*math.min(1,dt*(leading and 6 or 10))
  if not leading and guide<.02 then guide=0 end
  -- (Release playtest, Dec 9: at the counter the camera sat inside the lit
  -- kiosk and its fill washed out the screen. The white is only from afar.)
  if glow.Enabled then
   local breath=.5+.5*math.sin(clock*2.4)
   glow.FillTransparency=1-guide*(.06+.06*breath)
   glow.OutlineTransparency=.05+.3*breath*guide
  end
  local to=lastTarget
  if guide<=0 or not to or not hr or not cam then
   if pin.Visible then pin.Visible=false;pinAt=nil end
   for _,d in ipairs(dots) do if d.gui.Enabled then d.gui.Enabled=false;d.index=-1 end end
   return
  end
  local flat=Vector3.new(hr.Position.X-to.X,0,hr.Position.Z-to.Z)
  local total=flat.Magnitude
  local back=total>.01 and flat.Unit or Vector3.xAxis -- from the target toward you
  -- (The dots stand where they are and you walk along them: counted from
  -- the target, the DOTS nearest ahead of you; a soft swell runs down them
  -- toward the target.)
  local reach=T.DOT_FROM+T.DOTS*T.DOT_GAP
  local first=math.max(0,math.ceil((total-reach-T.DOT_END)/T.DOT_GAP))
  local used={}
  for n=0,T.DOTS-1 do
   local i=first+n
   local d=dots[i%T.DOTS+1]
   local ahead=total-(T.DOT_END+i*T.DOT_GAP) -- studs from you
   if ahead<T.DOT_FROM-1.5 then continue end
   used[d]=true
   local x,z=to.X+back.X*(T.DOT_END+i*T.DOT_GAP),to.Z+back.Z*(T.DOT_END+i*T.DOT_GAP)
   if d.index~=i or now-d.at>.3 then
    d.index=i;d.at=now
    d.y=groundY(Vector3.new(x,hr.Position.Y,z))
   end
   local a=math.min(math.clamp((ahead-T.DOT_FROM+1.5)/3,0,1),math.clamp((reach-ahead)/(3*T.DOT_GAP),0,1))*guide
   local swell=math.max(0,math.sin(clock*3.4-ahead*.3))
   local size=T.DOT_FACE*(.62+.38*swell*swell)
   d.face.Size=UDim2.fromScale(size,size)
   d.face.BackgroundTransparency=1-a;d.stroke.Transparency=1-a*.85
   d.part.CFrame=CFrame.new(x,d.y+T.LIFT,z)
   d.gui.Enabled=a>.02
  end
  for _,d in ipairs(dots) do if not used[d] and d.gui.Enabled then d.gui.Enabled=false;d.index=-1 end end
  -- The pin: over the target while that is in view; else at the screen's
  -- edge that way, its chevron turned to point there.
  local lift=(info and info.target~='field' and not travel) and 10 or 5
  local v=cam:WorldToViewportPoint(to+Vector3.new(0,lift,0))
  local centre=vp/2
  local p=Vector2.new(v.X,v.Y)
  if v.Z<0 then p=centre-(p-centre) end
  -- (not under the mission's card)
  local top=short and 84 or T.PIN_EDGE.top
  if mission.shown>0 then top=math.max(top,mission.group.AbsolutePosition.Y+mission.group.AbsoluteSize.Y-gui.AbsolutePosition.Y+T.PIN*.5+14) end
  -- The ray must start inside its clipping rectangle. On a short phone
  -- the old 150/110 margins could invert it and send the pin backwards.
  local lo=Vector2.new(T.PIN_EDGE.x,math.min(top,centre.Y-8))
  local hi=Vector2.new(vp.X-T.PIN_EDGE.x,math.max(centre.Y+8,vp.Y-(short and 72 or T.PIN_EDGE.bottom)))
  local turn=0
  if v.Z>0 and p.X>=lo.X and p.X<=hi.X and p.Y>=lo.Y and p.Y<=hi.Y then
   p=Vector2.new(p.X,p.Y-math.abs(math.sin(clock*2.6))*7)
  else
   local way=p-centre
   if way.Magnitude<1 then way=Vector2.new(0,1) end
   local sx=way.X>0 and (hi.X-centre.X)/way.X or way.X<0 and (lo.X-centre.X)/way.X or math.huge
   local sy=way.Y>0 and (hi.Y-centre.Y)/way.Y or way.Y<0 and (lo.Y-centre.Y)/way.Y or math.huge
   p=centre+way*math.min(sx,sy)
   turn=math.deg(math.atan2(way.Y,way.X))-90
  end
  pinAt=pinAt and pinAt:Lerp(p,math.min(1,dt*16)) or p
  pin.Position=UDim2.fromOffset(pinAt.X,pinAt.Y)
  pinMark.Rotation=turn
  pin.GroupTransparency=1-guide
  pin.Visible=true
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
    -- (The intro: only a building it has opened wears its name.)
    if introOn and named[at:GetAttribute('Interaction') or ''] ~= true then want=1 end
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
 return {gui=gui,folder=folder}
end

return T
