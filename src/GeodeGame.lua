-- The pull minigame (owner, Nov 28: "once you start pulling yourself and
-- make the line taut, there should be a ui prompt to pull! this enters the
-- player into a pulling minigame ... (look at roblox charts games, i think
-- fish it ui might be a good one to take) once the player enters the pulling
-- minigame the camera animates so that is shows both the player and the
-- rock on the same line (so on screen space the rock is above the player) if
-- you do good on this minigame, your drones slowly join in, shooting their
-- grapple hooks with force. this mini game continues for the three breaks
-- then it releases ... the three pauses are also when the modifiers are
-- applied ... a clipped carasol that spins super fast with motion blur and
-- lands on a modifer pretty quickly (so lots of drag on that) this needs
-- ticking sound effects and also a land sound effect ... text beneath it
-- that says the odds ... not three times but depends on your performance
-- in the mini game ... each consectutive break this ui effect lasts a little
-- longer ... the player and drones fall back and then as the player stands
-- up the camera animates back to usual").
--
-- Part of GemNodeView (GeodeGame(GV, Nodes, Mods, ModFX) adds the methods).
-- The reel is the chart fishing games' (Fisch, Fish It): a bar with the
-- geode jerking along it and your grip zone, which rises while you hold (E,
-- the mouse, a touch, R2) and sinks when you let go. Keep the geode in the
-- zone and the break bar fills; let it slip and the bar drains and the strain
-- grows. A full bar is a break (the server rolls a modifier; a clean round
-- rolls with luck x2); full strain, or the last break, ends the pull. The
-- longer you hold it in the zone the more drones join, each one widening
-- the zone and filling the bar faster.
return function(GV,Nodes,Mods,ModFX)
 local Players=game:GetService('Players')
 local UIS=game:GetService('UserInputService')
 local RunService=game:GetService('RunService')
 local TweenService=game:GetService('TweenService')
 local R=Nodes.ROPE
 -- The look (owner, Nov 28: "the pulling ui is really bad. it looks bland,
 -- ugly, and uses most space on containers ... research fisch, fish it, steal
 -- an egg, throw food for animals ... notice how colorful everything is";
 -- docs/LUCK_UI_RESEARCH.md). No panel: the bar is the game (Fish It's one
 -- green bar), the words float outlined in ink, each its own colour: green
 -- is go and progress, gold is luck, red is strain, the odds are their tier.
 local INK=Color3.fromRGB(34,24,44) -- Flat.INK
 local WHITE=Color3.new(1,1,1)
 local GO=Color3.fromRGB(64,226,120) -- Flat.VIVID.go
 local GO_DEEP=Color3.fromRGB(20,184,112)
 local LUCK=Color3.fromRGB(255,184,40) -- Flat.VIVID.luck
 local STRAIN=Color3.fromRGB(255,84,92) -- Flat.VIVID.strain
 local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
 local KEYS={[Enum.KeyCode.E]=true,[Enum.KeyCode.DPadUp]=true,[Enum.KeyCode.ButtonR2]=true,[Enum.KeyCode.Space]=false}
 -- Tuning, in track lengths (the bar is 1 long) and seconds.
 local T={
  ZONE=.3,ZONE_CREW=.025,ZONE_ROUND=.025,ZONE_MIN=.15, -- the grip zone's width
  PUSH=3.4,FALL=2.7,BOUNCE=.35, -- it rises while you hold, sinks when you do not
  FILL=.4,FILL_CREW=.1,DRAIN=.16, -- the break bar
  STRAIN=.22,STRAIN_ROUND=.1,EASE=.07, -- strain grows while it slips
  SPRING=14,DAMP=5.2,STEP={.35,1.1},ROUND=.13, -- the geode's jerks
  JOIN={1.2,3,5,7.5,10,13,16,20}, -- seconds held in the zone before each drone joins
  PERFECT=.95, -- a round this clean rolls with luck x2
  CAMERA_IN=.7,CAMERA_OUT=.75,
  TYPE=.03, -- seconds a letter of the landed name takes to type in
  TICK=.03, -- break progress per reel click (Fisch's reel clicks: ~13 a second held clean, faster with drones)
 }
 local W,H=600,44 -- the bar (px at UIScale 1)
 local CARD,TILE=100,88 -- the carousel's step and tile
 local function ease(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
 local function flat(v) return Vector3.new(v.X,0,v.Z) end
 local function block(parent,name,color,x,y,w,h)
  local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
  f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h);f.Parent=parent
  return f
 end
 -- A floating word: heavy, outlined in ink, no box (Flat.label).
 local function word(F,parent,name,str,size,color)
  local t
  if F then t=F.label(parent,str,size,color)
  else
   t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1);t.FontFace=HEAVY;t.TextSize=size
   t.TextColor3=color or WHITE;t.Text=str;t.TextStrokeTransparency=0;t.TextStrokeColor3=INK;t.Parent=parent
  end
  t.Name=name
  return t
 end
 -- A word pops in: it lands from a little bigger.
 local function pop(o,from,t)
  local s=o:FindFirstChild('Pop')
  if not s then s=Instance.new('UIScale');s.Name='Pop';s.Parent=o end
  s.Scale=from or 1.5
  TweenService:Create(s,TweenInfo.new(t or .35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 end
 -- The key on screen for the input you are using.
 local function keyName(grip)
  local last=UIS:GetLastInputType()
  if last==Enum.UserInputType.Touch then return grip and '' or 'TAP' end
  if string.find(last.Name,'Gamepad') then return grip and 'R2' or '▲' end
  return 'E'
 end

 -- The screen: the PULL prompt, the bar, the carousel.
 function GV:gameUI()
  if self.gameGui then return self.gameGui end
  local me=Players.LocalPlayer
  local F=self.ctx.flat
  local gui=Instance.new('ScreenGui');gui.Name='GeodePull';gui.ResetOnSpawn=false;gui.DisplayOrder=20;gui.IgnoreGuiInset=false
  gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
  local function vivid(frame,color) if F then pcall(F.vivid,frame,color,true) end end
  -- PULL: a green key and the word beside it, outlined; it breathes.
  local prompt=Instance.new('TextButton');prompt.Name='PullPrompt';prompt.AutoButtonColor=false;prompt.Text='';prompt.BorderSizePixel=0
  prompt.BackgroundTransparency=1;prompt.AnchorPoint=Vector2.new(.5,1);prompt.Position=UDim2.new(.5,0,1,-176);prompt.Size=UDim2.fromOffset(236,72)
  prompt.Visible=false;prompt.Parent=gui
  local promptScale=Instance.new('UIScale');promptScale.Name='Breathe';promptScale.Parent=prompt
  local key=block(prompt,'Key',GO,0,0,72,72);key.ZIndex=2
  vivid(key,GO)
  local keyLetter=word(F,key,'Letter','E',32,WHITE);keyLetter.ZIndex=4
  local pull=word(F,prompt,'Word','PULL',52,WHITE);pull.Position=UDim2.fromOffset(86,0);pull.Size=UDim2.new(1,-86,1,0)
  pull.TextXAlignment=Enum.TextXAlignment.Left;pull.ZIndex=4
  prompt.Activated:Connect(function() if self.promptRec then self:gameStart(self.promptRec) end end)
  -- The reel: no panel. Above the bar "HOLD E" until you grip, then the
  -- ore's rolled tiles; the bar; under it the strain, only while it slips.
  local reel=Instance.new('Frame');reel.Name='Reel';reel.BackgroundTransparency=1;reel.AnchorPoint=Vector2.new(.5,1)
  reel.Position=UDim2.new(.5,0,1,-96);reel.Size=UDim2.fromOffset(W,112);reel.Visible=false;reel.Parent=gui
  local hint=word(F,reel,'Hint','HOLD  E',28,WHITE);hint.Size=UDim2.new(1,0,0,40)
  local mods=Instance.new('Frame');mods.Name='Mods';mods.BackgroundTransparency=1;mods.Size=UDim2.new(1,0,0,40);mods.Parent=reel
  local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.HorizontalAlignment=Enum.HorizontalAlignment.Center
  list.VerticalAlignment=Enum.VerticalAlignment.Center;list.Padding=UDim.new(0,6);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=mods
  -- The bar: a see-through track, green filling it as the break comes,
  -- your white grip zone, and the geode riding it as an ink diamond with
  -- its ore's colour in the middle.
  local track=block(reel,'Track',INK,0,52,W,H);track.BackgroundTransparency=.42;track.ZIndex=2
  local fill=block(track,'Fill',WHITE,0,0,0,H);fill.ZIndex=3
  if F then F.linear(fill,{GO_DEEP,GO}) else fill.BackgroundColor3=GO end
  for i=1,9 do local tick=block(track,'Tick',WHITE,i*W/10-1,10,2,H-20);tick.BackgroundTransparency=.75;tick.ZIndex=4 end
  local zone=block(track,'Zone',WHITE,0,0,150,H);zone.BackgroundTransparency=.06;zone.ZIndex=5
  local marker=block(track,'Geode',INK,0,7,30,30);marker.Rotation=45;marker.ZIndex=6
  local core=block(marker,'Core',WHITE,7,7,16,16);core.ZIndex=7
  local flash=block(track,'Flash',WHITE,0,0,W,H);flash.BackgroundTransparency=1;flash.ZIndex=8
  local strain=block(reel,'Strain',STRAIN,0,102,0,8);strain.AnchorPoint=Vector2.new(.5,0);strain.Position=UDim2.new(.5,0,0,102)
  strain.ZIndex=2;strain.Visible=false
  -- "+ DRONE" over the bar's end as one joins.
  local crewPop=word(F,reel,'CrewPop','+ DRONE',26,GO);crewPop.AnchorPoint=Vector2.new(1,1);crewPop.Position=UDim2.new(1,0,0,48)
  crewPop.Size=UDim2.fromOffset(180,30);crewPop.TextXAlignment=Enum.TextXAlignment.Right;crewPop.Visible=false
  -- "PERFECT" over the bar when a round was clean (it rolls with luck x2):
  -- the skill is rewarded the moment it happens, not only on the carousel.
  local perfect=word(F,reel,'Perfect','PERFECT',34,LUCK);perfect.AnchorPoint=Vector2.new(.5,1);perfect.Position=UDim2.new(.5,0,0,-2)
  perfect.Size=UDim2.fromOffset(260,40);perfect.Visible=false
  -- The carousel: tiles running through a window with no frame (its edges
  -- fade), a white pointer above and below the middle; under it, once it
  -- lands, a gold LUCKY tag, the name huge and lit in its colour (typing
  -- in), and "1 in N" in its tier's colour.
  local CW=640
  local carousel=Instance.new('Frame');carousel.Name='Carousel';carousel.BackgroundTransparency=1;carousel.AnchorPoint=Vector2.new(.5,0)
  carousel.Position=UDim2.new(.5,0,.1,0);carousel.Size=UDim2.fromOffset(CW,300);carousel.Visible=false;carousel.Parent=gui
  local window=Instance.new('CanvasGroup');window.Name='Window';window.BackgroundTransparency=1;window.BorderSizePixel=0
  window.Position=UDim2.fromOffset(0,18);window.Size=UDim2.fromOffset(CW,112);window.ZIndex=2;window.Parent=carousel
  local fade=Instance.new('UIGradient')
  fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.22,0),NumberSequenceKeypoint.new(.78,0),NumberSequenceKeypoint.new(1,1)})
  fade.Parent=window
  -- (Nine tiles are enough: they are re-dealt as they run past.)
  local slots={}
  for j=1,9 do
   local card=Instance.new('Frame');card.Name='Card';card.BackgroundTransparency=1;card.AnchorPoint=Vector2.new(.5,.5);card.Size=UDim2.fromOffset(TILE,TILE)
   card.ZIndex=3;card.Parent=window
   local smear=block(card,'Smear',WHITE,0,0,TILE,math.floor(TILE*.66));smear.AnchorPoint=Vector2.new(.5,.5);smear.Position=UDim2.fromScale(.5,.5)
   smear.BackgroundTransparency=1;smear.ZIndex=3
   local tile=block(card,'Tile',WHITE,0,0,TILE,TILE);tile.AnchorPoint=Vector2.new(.5,.5);tile.Position=UDim2.fromScale(.5,.5);tile.ZIndex=4
   local face=F and select(2,pcall(F.vivid,tile,WHITE,true)) or nil
   if typeof(face)~='Instance' then face=nil end
   if face then face.ZIndex=4 end
   local letters=word(F,tile,'Short','',40,WHITE);letters.ZIndex=6
   slots[j]={card=card,smear=smear,tile=tile,face=face,letters=letters,idx=nil}
  end
  local top=block(carousel,'PointerTop',WHITE,CW/2-4,0,8,22);top.ZIndex=6
  local bottom=block(carousel,'PointerBottom',WHITE,CW/2-4,126,8,22);bottom.ZIndex=6
  if F then F.outline(top,2);F.outline(bottom,2) end
  local tag=word(F,carousel,'Tag','LUCKY  x2',26,LUCK);tag.AnchorPoint=Vector2.new(.5,.5);tag.Position=UDim2.new(.5,0,0,168)
  tag.Size=UDim2.new(1,0,0,30);tag.Visible=false
  local name=word(F,carousel,'Title','',60,WHITE);name.AnchorPoint=Vector2.new(.5,.5);name.Position=UDim2.new(.5,0,0,214)
  name.Size=UDim2.new(1,0,0,64);name.Visible=false
  local odds=word(F,carousel,'Odds','',36,WHITE);odds.AnchorPoint=Vector2.new(.5,.5);odds.Position=UDim2.new(.5,0,0,268)
  odds.Size=UDim2.new(1,0,0,42);odds.Visible=false
  -- (Sized to the window: a small one gets a smaller UI.)
  local scale=Instance.new('UIScale');scale.Name='Fit';scale.Parent=gui
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  self.gameGui={gui=gui,prompt=prompt,promptScale=promptScale,keyLetter=keyLetter,reel=reel,hint=hint,mods=mods,track=track,fill=fill,
   zone=zone,marker=marker,core=core,flash=flash,strain=strain,crewPop=crewPop,perfect=perfect,carousel=carousel,window=window,slots=slots,
   tag=tag,name=name,odds=odds,CW=CW,scale=scale}
  return self.gameGui
 end

 -- Input: holding raises the grip zone (only while a pull is on).
 function GV:gameInput()
  if self.gameInputs then return end
  local function pointer(input)
   return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
  end
  self.gameInputs={
   UIS.InputBegan:Connect(function(input)
    local g=self.game
    if not g or UIS:GetFocusedTextBox() then return end
    if KEYS[input.KeyCode] or pointer(input) then g.holding=true;g.held=true end
   end),
   UIS.InputEnded:Connect(function(input)
    local g=self.game
    if g and (KEYS[input.KeyCode] or pointer(input)) then g.holding=false end
   end),
   UIS.WindowFocusReleased:Connect(function() if self.game then self.game.holding=false end end),
  }
 end

 function GV:gameStart(rec)
  if self.game or not rec or not rec.part.Parent then return end
  local me=Players.LocalPlayer
  self:gameUI();self:gameInput()
  if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='start'}) end
  local held=UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  self.game={rec=rec,phase='play',round=1,progress=0,strain=0,zone=.35,zoneV=0,marker=.5,markerV=0,target=.5,retargetAt=0,
   joinTime=0,crewSent=0,roundIn=0,roundTime=0,breaksSeen=rec.part:GetAttribute('Stage') or 0,startAt=os.clock(),holding=held,held=held,shake=0}
  if me then me:SetAttribute('MA_Reeling',true) end
  -- The modifiers you had rolled before this pull (a first one lands NEW).
  self.game.seen=me and tonumber(me:GetAttribute('MA_ModsSeen')) or 0
  local ui=self.gameGui
  ui.prompt.Visible=false
  for _,c in ipairs(ui.mods:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  local grip=keyName(true)
  ui.hint.Text=grip=='' and 'HOLD' or ('HOLD  '..grip)
  ui.fill.Size=UDim2.fromOffset(0,H);ui.strain.Visible=false;ui.crewPop.Visible=false;ui.popAt=nil;ui.perfect.Visible=false;ui.perfectAt=nil
  ui.reel.Visible=true;ui.reel.Position=UDim2.new(.5,0,1,-40)
  TweenService:Create(ui.reel,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,1,-96)}):Play()
  if self.ctx.audio then self.ctx.audio:play('geode_windup',rec.part.Position,{level=.6,pitch=.9}) end
 end
 -- Rumble (gamepad; a phone's own motor on touch): a steady hum while the
 -- geode is in your grip, climbing with the break, and a buzz that decays
 -- (a break, the strain biting, the landing). Off when the pull ends.
 function GV:gameRumble(steady,buzz)
  local last=UIS:GetLastInputType()
  local pad=last~=nil and string.find(last.Name,'Gamepad')~=nil
  local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
  local small=(pad or touch) and math.clamp(steady+buzz*.5,0,1) or 0
  local large=pad and math.clamp(buzz*.8,0,1) or 0
  local sent=self.rumbleSent or {0,0}
  if math.abs(small-sent[1])<.02 and math.abs(large-sent[2])<.02 and not ((small==0 and sent[1]>0) or (large==0 and sent[2]>0)) then return end
  self.rumbleSent={small,large}
  pcall(function()
   local haptics=game:GetService('HapticService')
   haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Small,pad and small or 0)
   haptics:SetMotor(Enum.UserInputType.Gamepad1,Enum.VibrationMotor.Large,large)
   haptics:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Small,(touch and not pad) and small or 0)
  end)
 end
 function GV:gameEnd()
  self:gameRumble(0,0)
  local me=Players.LocalPlayer
  if me then me:SetAttribute('MA_Reeling',nil) end
  local cam=workspace.CurrentCamera
  if cam and self.game and self.game.cam then cam.CameraType=Enum.CameraType.Custom end
  self.game=nil
  local ui=self.gameGui
  if ui then ui.reel.Visible=false;ui.carousel.Visible=false end
 end

 -- A rare roll tints the whole screen in its colour for a moment (Throw Food
 -- For Animals washes the screen; Fish It lights the sky).
 function GV:gameWash(color,strength)
  local cam=workspace.CurrentCamera
  local me=Players.LocalPlayer
  if not cam or self:reduced() or (me and me:GetAttribute('ReducedFlashing')==true) then return end
  local cc=cam:FindFirstChild('PullWash')
  if not cc then cc=Instance.new('ColorCorrectionEffect');cc.Name='PullWash';cc.Parent=cam end
  cc.Enabled=true;cc.TintColor=WHITE:Lerp(color,strength);cc.Saturation=.3*strength;cc.Brightness=.06*strength
  TweenService:Create(cc,TweenInfo.new(1.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{TintColor=WHITE,Saturation=0,Brightness=0}):Play()
 end

 -- The carousel for break `k`: every modifier, round and round, a fast
 -- spin that drags to a stop on `bit`; ticks as tiles pass the pointer, a
 -- thump when it lands, the tile pops, the name types in and "1 in N".
 function GV:gameSpin(k,bit,oneIn,luck)
  local ui=self.gameGui
  local g=self.game
  local m=Mods.BY_BIT[bit]
  if not ui or not g or not m then return end
  local n=#Mods.LIST
  local cycles=3+k
  local target=cycles*n+(m.index-1)
  g.spin={at=os.clock(),T=Mods.spinTime(k),D=target*CARD,last=0,lastTick=0,bit=bit,oneIn=oneIn,luck=luck,k=k,target=target}
  for _,slot in ipairs(ui.slots) do
   slot.idx=nil;slot.tile.Size=UDim2.fromOffset(TILE,TILE);slot.tile.BackgroundTransparency=0
   slot.letters.TextTransparency=0;if slot.face then slot.face.ImageTransparency=0 end
  end
  ui.tag.Visible=false;ui.name.Visible=false;ui.odds.Visible=false
  ui.carousel.Visible=true;ui.carousel.Position=UDim2.new(.5,0,.1,-24)
  TweenService:Create(ui.carousel,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,.1,0)}):Play()
 end
 function GV:gameSpinStep(clock)
  local ui=self.gameGui;local g=self.game;local s=g and g.spin
  if not s then return true end
  local F=self.ctx.flat
  local u=math.clamp((clock-s.at)/s.T,0,1)
  local x=s.D*(1-(1-u)^4)
  local speed=s.D*4*(1-u)^3/s.T -- pixels a second
  -- Motion blur: a smear of each tile's colour, wider and the tile fainter
  -- the faster it runs.
  local smear=math.min(260,speed*.022)
  local fade=math.clamp(speed/9000,0,.7)
  local centre=math.floor(x/CARD+.5)
  local n=#Mods.LIST
  for j,slot in ipairs(ui.slots) do
   local idx=centre+j-5
   if slot.idx~=idx then
    slot.idx=idx
    local mod=Mods.LIST[idx%n+1]
    local color=Mods.color(mod)
    slot.tile.BackgroundColor3=color;slot.smear.BackgroundColor3=color
    if slot.face then slot.face.ImageColor3=color end
    slot.letters.Text=mod.short
   end
   slot.card.Position=UDim2.fromOffset(math.floor(ui.CW/2+idx*CARD-x+.5),56)
   if not s.landed then
    slot.smear.Size=UDim2.fromOffset(TILE+smear,math.floor(TILE*.66));slot.smear.BackgroundTransparency=smear>4 and .5+.3*fade or 1
    slot.tile.BackgroundTransparency=fade;slot.letters.TextTransparency=math.clamp(fade*1.3,0,1)
    if slot.face then slot.face.ImageTransparency=fade end
   end
  end
  -- Ticks as each tile passes the pointer (the cue has its own cooldown).
  if centre~=s.last then
   s.last=centre
   if self.ctx.audio and clock-s.lastTick>.03 then s.lastTick=clock;self.ctx.audio:play('click',nil,{level=.55+.4*(1-u),pitch=1.15+.5*(1-u)}) end
  end
  local m=Mods.BY_BIT[s.bit]
  if u>=1 and not s.landed then
   s.landed=true;s.landAt=clock
   -- The tile it landed on pops; the rest dim.
   for _,slot in ipairs(ui.slots) do
    slot.smear.BackgroundTransparency=1
    local on=slot.idx==s.target
    slot.tile.BackgroundTransparency=on and 0 or .7;slot.letters.TextTransparency=on and 0 or .7
    if slot.face then slot.face.ImageTransparency=on and 0 or .7 end
    local ink=slot.letters:FindFirstChild('Ink');if ink then ink.Transparency=on and 0 or .7 end
    if on then
     slot.tile.Size=UDim2.fromOffset(TILE+20,TILE+20)
     TweenService:Create(slot.tile,TweenInfo.new(.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(TILE,TILE)}):Play()
    end
   end
   -- The name types in, huge, lit from the top in its colour.
   local title=string.upper(m.name)
   ui.name.Text=title;ui.name.MaxVisibleGraphemes=0;ui.name.Visible=true
   if F then
    if m.fx=='prism' then F.rainbow(ui.name) else F.shine(ui.name,Mods.color(m)) end
   end
   pop(ui.name,1.25,.3)
   s.typed=0
   -- The odds wait for the name; a lucky roll's tag shows at once.
   local tierColor,rainbow=Mods.tierColor(s.oneIn)
   ui.odds.Text=Mods.oddsText(s.oneIn);ui.odds.TextColor3=tierColor;ui.odds.Visible=false
   if F then
    if rainbow then F.rainbow(ui.odds)
    elseif ui.odds:FindFirstChild('Shine') then F.rainbow(ui.odds,false).Enabled=false end
   end
   -- The tag: NEW (green) the first time you ever roll it (Fish It marks a
   -- first catch NEW), LUCKY x2 (gold) for a clean round's roll.
   local new=not bit32.btest(g.seen or 0,s.bit)
   g.seen=bit32.bor(g.seen or 0,s.bit)
   local lucky=(s.luck or 1)>=1.95
   ui.tag.RichText=true
   ui.tag.Text=(new and '<font color="#40E278">NEW</font>' or '')..((new and lucky) and '   ' or '')..(lucky and 'LUCKY  x2' or '')
   ui.tag.Visible=new or lucky
   if ui.tag.Visible then pop(ui.tag,1.6,.35) end
   if new and self.ctx.audio then self.ctx.audio:play('upgrade',nil,{level=.5,pitch=1.2}) end
   if self.ctx.audio then
    self.ctx.audio:play('pack_land',nil,{level=.9,pitch=1.1})
    self.ctx.audio:play('gem_reveal',nil,{level=.6+math.min(.4,s.oneIn/200),pitch=1.15-math.min(.3,s.oneIn/400)})
   end
   -- Rare and up washes the screen in its colour.
   if s.oneIn>=25 then self:gameWash(Mods.color(m),math.clamp(.12+.07*math.log10(s.oneIn),.18,.42)) end
   -- The tile joins the row over the bar.
   local tile=ModFX.tile(ui.mods,m,36);tile.LayoutOrder=s.k
   pop(tile,1.8,.4)
  end
  if s.landed then
   -- Typing: a letter every T.TYPE, a soft tick each; then the odds pop.
   local typed=math.min(#ui.name.Text,math.floor((clock-s.landAt)/T.TYPE)+1)
   if typed~=s.typed then
    s.typed=typed
    ui.name.MaxVisibleGraphemes=typed>=#ui.name.Text and -1 or typed
    if self.ctx.audio and typed<#ui.name.Text then self.ctx.audio:play('click',nil,{level=.35,pitch=1.6}) end
    if typed>=#ui.name.Text and not ui.odds.Visible then
     ui.odds.Visible=true;pop(ui.odds,1.7,.4)
     if self.ctx.audio then self.ctx.audio:play('parcel_latch',nil,{level=.55,pitch=1.3}) end
    end
   end
  end
  if clock-s.at>=s.T+Mods.HOLD then
   ui.carousel.Visible=false
   g.spin=nil
   return true
  end
  return false
 end

 -- The camera (Scriptable while you pull): behind you and up, looking down
 -- the line to the geode, so on screen it sits above you. It eases in, and
 -- out again to where it was once you are back on your feet.
 function GV:gameCamera(g,clock,serverNow)
  local cam=workspace.CurrentCamera
  local me=Players.LocalPlayer
  local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
  if not cam or not root then return true end
  if not g.cam then
   g.cam={from=cam.CFrame,at=clock,offset=cam.CFrame.Position-root.Position,look=cam.CFrame.LookVector}
  end
  if cam.CameraType~=Enum.CameraType.Scriptable then cam.CameraType=Enum.CameraType.Scriptable end
  local rec=g.rec;local part=rec.part
  local flyAt=part.Parent and part:GetAttribute('FlyAt') or 0
  local to=part.Parent and part:GetAttribute('FlyTo')
  local rock=(flyAt>0 and typeof(to)=='Vector3') and to or (rec.frame and rec.frame.Position or part.Position)
  local P=root.Position
  local away=flat(P-rock)
  local d=away.Magnitude>1 and away.Unit or -flat(root.CFrame.LookVector).Unit
  local span=math.clamp(away.Magnitude,6,40)
  -- (Low and close enough that you stand just above the reel panel, the
  -- geode further up the screen beyond you.)
  local eye=P+d*(8+span*.18)+Vector3.yAxis*(4.5+span*.1)
  local look=P:Lerp(Vector3.new(rock.X,math.max(rock.Y,P.Y-6),rock.Z),.3)+Vector3.yAxis*1.2
  local cf=CFrame.lookAt(eye,look)
  -- A kick on every break and the landing.
  g.shake=math.max(0,(g.shake or 0)-clock+(g.shakeClock or clock));g.shakeClock=clock
  if g.shake>0 and not self:reduced() then
   local t=clock*40;local a=g.shake*.6
   cf*=CFrame.Angles(math.noise(t,.3)*a*.05,math.noise(.7,t)*a*.05,math.noise(t,1.9)*a*.03)
  end
  if g.out then
   local home=CFrame.lookAt(P+g.cam.offset,P+g.cam.offset+g.cam.look)
   local u=ease((clock-g.out)/T.CAMERA_OUT)
   cam.CFrame=g.outFrom:Lerp(home,u)
   return u>=1
  end
  local u=ease((clock-g.cam.at)/T.CAMERA_IN)
  g.camFrame=g.cam.from:Lerp(cf,u)
  cam.CFrame=g.camFrame
  return false
 end

 -- One frame (from GV:stepRope): the prompt when your line is taut, else
 -- the pull itself.
 function GV:gameStep(mine,clock,dt,serverNow)
  local g=self.game
  if not g then
   local rec=mine and mine.rec
   local part=rec and rec.part
   local ready=part~=nil and part:GetAttribute('Taut')==true and (part:GetAttribute('FlyAt') or 0)==0 and part:GetAttribute('Game')~=true
   self.promptRec=ready and rec or nil
   if ready or self.gameGui then
    local ui=self:gameUI()
    if ui.prompt.Visible~=ready then
     ui.prompt.Visible=ready
     if ready then
      ui.keyLetter.Text=keyName(false);ui.promptAt=clock
      if self.ctx.audio then self.ctx.audio:play('parcel_latch',nil,{level=.5,pitch=1.2}) end
     end
    end
    -- It springs up (an ease-out-back from 60%), then breathes while it waits.
    if ready then
     local cam=workspace.CurrentCamera
     if cam then ui.scale.Scale=math.clamp(cam.ViewportSize.Y/860,.62,1.1) end
     local a=math.clamp((clock-(ui.promptAt or clock))/.35,0,1)-1
     local spring=.6+.4*(1+2.70158*a^3+1.70158*a^2)
     ui.promptScale.Scale=self:reduced() and 1 or spring*(1+.045*math.sin(clock*6))
    end
   end
   return
  end
  local ui=self.gameGui
  local cam=workspace.CurrentCamera
  if cam then ui.scale.Scale=math.clamp(cam.ViewportSize.Y/860,.62,1.1) end
  local rec=g.rec;local part=rec.part
  -- The rope went (it snapped, the chunk went) before it flew: just stop.
  local flyAt=part.Parent and (part:GetAttribute('FlyAt') or 0) or 0
  if g.phase~='finale' and (not part.Parent or (part:GetAttribute('RopedBy') or 0)==0) and flyAt==0 then
   g.phase='finale';g.finaleAt=clock;g.aborted=true
  end
  -- A new break from the server: spin for its modifier.
  local stage=part.Parent and (part:GetAttribute('Stage') or 0) or 0
  if stage>g.breaksSeen then
   g.breaksSeen=stage
   local bits=Mods.parse(part:GetAttribute('Mods'));local odds=Mods.parse(part:GetAttribute('ModOdds'))
   g.shake=1.1;g.shakeClock=clock;g.buzz=1
   -- The full bar flashes white and settles back.
   ui.fill.Size=UDim2.fromOffset(W,H)
   ui.flash.BackgroundTransparency=.1
   TweenService:Create(ui.flash,TweenInfo.new(.45),{BackgroundTransparency=1}):Play()
   if bits[stage] then self:gameSpin(stage,bits[stage],odds[stage] or 1,part:GetAttribute('Luck') or 1) end
   if g.phase=='wait' or g.phase=='play' then g.phase='pause' end
  end
  local crew=0
  for _,c in pairs(self.crew) do if c.rec==rec and c.seen and clock-c.seen<.4 then crew+=1 end end
  g.crewOn=crew
  if g.phase=='play' then
   -- The grip zone and the geode on the bar.
   local width=math.max(T.ZONE_MIN,T.ZONE+T.ZONE_CREW*crew-T.ZONE_ROUND*(g.round-1))
   -- (Studio test hook: the LocalPlayer attribute GeodeAutoPlay = breaks to play cleanly
   -- before letting go, so a recording runs the whole pull.)
   local auto=RunService:IsStudio() and tonumber(Players.LocalPlayer:GetAttribute('GeodeAutoPlay'))
   if auto then g.holding=g.breaksSeen<auto and g.marker>g.zone+width*.5 end
   g.zoneV+=(g.holding and T.PUSH or -T.FALL)*dt
   g.zone+=g.zoneV*dt
   if g.zone<0 then g.zone=0;g.zoneV=-g.zoneV*T.BOUNCE elseif g.zone>1-width then g.zone=1-width;g.zoneV=-g.zoneV*T.BOUNCE end
   if clock>=g.retargetAt then
    local r=Random.new()
    local jerk=r:NextNumber()<.22
    g.target=math.clamp(jerk and (g.marker<.5 and r:NextNumber(.65,.95) or r:NextNumber(.05,.35)) or g.marker+r:NextNumber(-.3,.3),.04,.96)
    g.retargetAt=clock+r:NextNumber(T.STEP[1],T.STEP[2])/(1+T.ROUND*(g.round-1))
   end
   local spring=T.SPRING*(1+T.ROUND*(g.round-1))
   g.markerV+=((g.target-g.marker)*spring-g.markerV*T.DAMP)*dt
   g.marker=math.clamp(g.marker+g.markerV*dt,0,1)
   local inZone=g.marker>=g.zone and g.marker<=g.zone+width
   g.roundTime+=dt
   if inZone then
    g.roundIn+=dt;g.joinTime+=dt
    g.progress=math.min(1,g.progress+T.FILL*(1+T.FILL_CREW*crew)*dt)
    g.strain=math.max(0,g.strain-T.EASE*dt)
   else
    g.progress=math.max(0,g.progress-T.DRAIN*dt)
    g.strain=math.min(1,g.strain+T.STRAIN*(1+T.STRAIN_ROUND*(g.round-1))*dt)
   end
   -- Drones join the longer you keep it in the zone.
   local want=0
   for _,t in ipairs(T.JOIN) do if g.joinTime>=t then want+=1 end end
   if want>g.crewSent and self.ctx.net then
    g.crewSent=want;self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='crew',n=want})
    -- "+ DRONE" rises off the bar's end.
    ui.popAt=clock;ui.crewPop.Visible=true;pop(ui.crewPop,1.6,.3)
   end
   -- The bar: green fills the track as the break comes; your zone is white
   -- (fainter while the geode is out of it); slipping reddens the track and
   -- shakes it, and the red line under it grows from the middle.
   ui.zone.Size=UDim2.fromOffset(math.floor(width*W+.5),H);ui.zone.Position=UDim2.fromOffset(math.floor(g.zone*W+.5),0)
   ui.zone.BackgroundTransparency=inZone and .06 or .45
   ui.marker.Position=UDim2.fromOffset(math.floor(g.marker*W-15+.5),7)
   ui.core.BackgroundColor3=inZone and rec.light or rec.color
   ui.fill.Size=UDim2.fromOffset(math.floor(g.progress*W+.5),H)
   ui.strain.Visible=g.strain>.01
   ui.strain.Size=UDim2.fromOffset(math.floor(g.strain*W+.5),8)
   local slip=self:reduced() and 0 or math.max(0,g.strain-.35)*7
   ui.track.Position=UDim2.fromOffset(math.floor(math.noise(clock*31,.5)*slip+.5),52+math.floor(math.noise(.5,clock*29)*slip*.5+.5))
   ui.track.BackgroundColor3=INK:Lerp(STRAIN,math.clamp((g.strain-.3)*.9,0,.55))
   ui.hint.Visible=not g.held and g.round==1
   ui.mods.Visible=not ui.hint.Visible
   -- The reel's sound (Fisch reels click as the catch comes in): a ratchet
   -- click for every bit of real progress, climbing toward the break (so a
   -- crew on the rope clicks faster); a catch as the geode comes back into
   -- your grip and a swish as it slips out; the line creaks as the strain
   -- bites, harder each step.
   local audio=self.ctx.audio
   if audio then
    if inZone then
     g.tickAcc=(g.tickAcc or 0)+math.max(0,g.progress-(g.lastProgress or g.progress))
     if g.tickAcc>=T.TICK then g.tickAcc=0;audio:play('click',nil,{level=.3+.3*g.progress,pitch=.85+.75*g.progress}) end
    end
    if g.wasIn~=nil and g.wasIn~=inZone then
     if inZone then audio:play('claw_snap',nil,{level=.3,pitch=1.3}) else audio:play('flag_swish',nil,{level=.55,pitch=.7}) end
    end
    local band=math.floor(g.strain*4+1e-6)
    if band>(g.strainBand or 0) and band>=2 then
     audio:play('geode_crack',nil,{level=.2+.12*band,pitch=.5+.05*band});g.buzz=math.max(g.buzz or 0,.25*band)
    end
    g.strainBand=band
   end
   g.wasIn=inZone;g.lastProgress=g.progress
   g.steady=(inZone and g.holding) and .06+.14*g.progress or 0
   if g.progress>=1 then
    -- A break: the server rolls; wait for it (or carry on if it says no).
    local q=g.roundTime>0 and g.roundIn/g.roundTime or 0
    if q>=T.PERFECT then
     ui.perfect.Visible=true;ui.perfectAt=clock;pop(ui.perfect,1.8,.35)
     if self.ctx.audio then self.ctx.audio:play('parcel_latch',nil,{level=.6,pitch=1.5}) end
    end
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='break',q=q}) end
    g.phase='wait';g.waitAt=clock
   elseif g.strain>=1 then
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
    g.phase='finale';g.finaleAt=clock
   end
  elseif g.phase=='wait' then
   if clock-g.waitAt>1.5 then g.phase='play';g.progress=.85 end
  elseif g.phase=='pause' then
   if self:gameSpinStep(clock) then
    if g.breaksSeen>=Mods.MAX_BREAKS then
     if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
     g.phase='finale';g.finaleAt=clock
    else
     g.phase='play';g.round+=1;g.progress=0;g.roundIn=0;g.roundTime=0;g.lastProgress=0;g.tickAcc=0;g.wasIn=nil
    end
   end
  end
  -- "PERFECT" holds a moment, then rises and fades.
  if ui.perfectAt then
   local age=clock-ui.perfectAt
   local fade=math.clamp((age-.9)/.4,0,1)
   ui.perfect.Position=UDim2.new(.5,0,0,-2-math.floor(16*ease(age/1.3)+.5))
   ui.perfect.TextTransparency=fade
   local ink=ui.perfect:FindFirstChild('Ink');if ink then ink.Transparency=fade end
   if age>1.3 then ui.perfectAt=nil;ui.perfect.Visible=false end
  end
  -- Rumble: the steady hum only while you work the reel; buzzes decay.
  g.buzz=math.max(0,(g.buzz or 0)-dt*2.5)
  self:gameRumble(g.phase=='play' and (g.steady or 0) or 0,g.buzz)
  -- "+ DRONE" rises and fades.
  if ui.popAt then
   local age=clock-ui.popAt
   local fade=math.clamp((age-.6)/.4,0,1)
   ui.crewPop.Position=UDim2.new(1,0,0,48-math.floor(22*ease(age/.9)+.5))
   ui.crewPop.TextTransparency=fade
   local ink=ui.crewPop:FindFirstChild('Ink');if ink then ink.Transparency=fade end
   if age>1 then ui.popAt=nil;ui.crewPop.Visible=false end
  end
  -- How hard the geode is fighting, for its shake (GemNodeView).
  rec.localTension=g.phase=='play' and g.progress or (g.phase=='finale' and 1 or .25)
  if g.phase=='finale' then
   rec.localTension=nil
   if ui.reel.Visible and clock-g.finaleAt>.25 then ui.reel.Visible=false end
   if g.spin then self:gameSpinStep(clock) end
   -- Back to the usual camera once you are back on your feet.
   flyAt=part.Parent and (part:GetAttribute('FlyAt') or 0) or 0
   local up=g.aborted or (flyAt>0 and serverNow>flyAt+1.55) or clock-g.finaleAt>12
   if up and not g.out then g.out=clock;g.outFrom=workspace.CurrentCamera.CFrame end
   if flyAt>0 and not g.landShook and serverNow>=(part:GetAttribute('LandAt') or 1e18) then g.landShook=true;g.shake=1.4;g.shakeClock=clock;g.buzz=1 end
  end
  if self:gameCamera(g,clock,serverNow) then self:gameEnd() end
 end
end
