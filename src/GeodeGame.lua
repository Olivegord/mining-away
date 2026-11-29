-- The pull minigame (owner, Nov 28: "once you start pulling yourself and
-- make the line taut, there should be a ui prompt to pull! this enters the
-- player into a pulling minigame ... (look at roblox charts games, i think
-- fish it ui might be a good one to take) once the player enters the pulling
-- minigame the camera animates so that is shows both the player and the
-- rock on the same line (so on screen space the rock is above the player) if
-- you do good on this minigame, your drones slowly join in, shooting their
-- grapple hooks with force ... the three pauses are also when the modifiers
-- are applied ... a clipped carasol that spins super fast with motion blur
-- and lands on a modifer pretty quickly (so lots of drag on that) this needs
-- ticking sound effects and also a land sound effect ... text beneath it
-- that says the odds ... not three times but depends on your performance
-- in the mini game ... each consectutive break this ui effect lasts a little
-- longer ... the player and drones fall back and then as the player stands
-- up the camera animates back to usual").
--
-- The pull is the chart fishing games' reel (Fisch, Fish It): the geode
-- jerks along a bar and you keep it in your grip zone, which rises while
-- you hold (E, the mouse, a touch, R2) and sinks when you let go. Keep the
-- geode in the zone and the break fills; let it slip and it drains and the
-- strain grows. A full break rolls a modifier (a clean round rolls with
-- luck x2); full strain, or the last break, ends the pull. The longer you
-- hold it in the zone the more drones join, each widening the zone.
--
-- Its look (owner, Nov 28 later: "TOO much is going on" ... "colorful
-- gradient text and better text animations. it is the sum of the parts";
-- then "nah i liked the old pulling method. but just keep the ui simpler.
-- this is a good change"; docs/LUCK_UI_RESEARCH.md): one dusk bar, your
-- green grip zone on it and the geode as a white needle; the break as a
-- thin green line under it; strain shows on the needle and the bar (warm,
-- then red, trembling and shaking), with no meter of its own. One word over
-- the bar at a time, built letter by letter in gradient colour (HOLD E,
-- + DRONE, PERFECT). A break rolls on Sol's RNG's roll: the names run
-- through a clipped window, drag to a stop, the landed one comes in letter
-- by letter with its own motion graphics (ModMotion: Titan stomps, Charged
-- crackles, Frosted freezes ...), its odds counting up through the rarity
-- colours under it; the geode itself changes with it (GeodeLook).
--
-- Part of GemNodeView (GeodeGame(GV, Nodes, Mods, ModFX) adds the methods).
return function(GV,Nodes,Mods,ModFX)
 local Players=game:GetService('Players')
 local UIS=game:GetService('UserInputService')
 local RunService=game:GetService('RunService')
 local TweenService=game:GetService('TweenService')
 local TextService=game:GetService('TextService')
 local Motion=require('./ModMotion')(Mods)
 -- The colours, one meaning each (Flat.VIVID): green is go (your grip, the
 -- break), gold is luck (PERFECT, LUCKY), red is strain, sky a drone
 -- joining; the track is the dusk mesh; odds wear their tier.
 local INK=Color3.fromRGB(34,24,44) -- Flat.INK
 local WHITE=Color3.new(1,1,1)
 local PALE=Color3.fromRGB(246,242,255)
 local GO=Color3.fromRGB(64,226,120) -- Flat.VIVID.go
 local GO_DEEP=Color3.fromRGB(20,184,112)
 local MINT=Color3.fromRGB(190,255,214)
 local LUCK=Color3.fromRGB(255,184,40) -- Flat.VIVID.luck
 local STRAIN=Color3.fromRGB(255,84,92) -- Flat.VIVID.strain
 local WARN=Color3.fromRGB(255,170,96)
 local SKY=Color3.fromRGB(76,182,255) -- Flat.VIVID.sky
 local DUSK=Color3.fromRGB(64,52,86) -- Flat.MESH_BASE.dusk
 local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold) -- Flat.HEAVY
 local RAINBOW={Color3.fromRGB(255,92,120),Color3.fromRGB(255,190,64),Color3.fromRGB(250,246,96),Color3.fromRGB(96,236,140),
  Color3.fromRGB(96,170,255),Color3.fromRGB(206,112,255)} -- Flat.RAINBOW, as a loop
 local KEYS={[Enum.KeyCode.E]=true,[Enum.KeyCode.DPadUp]=true,[Enum.KeyCode.ButtonR2]=true}
 -- Tuning, in track lengths (the bar is 1 long) and seconds.
 local T={
  ZONE=.3,ZONE_CREW=.025,ZONE_ROUND=.025,ZONE_MIN=.15, -- the grip zone's width
  PUSH=3.4,FALL=2.7,BOUNCE=.35, -- it rises while you hold, sinks when you do not
  FILL=.4,FILL_CREW=.1,DRAIN=.16, -- the break
  STRAIN=.22,STRAIN_ROUND=.1,EASE=.07, -- strain grows while it slips
  SPRING=14,DAMP=5.2,STEP={.35,1.1},ROUND=.13, -- the geode's jerks
  JOIN={1.2,3,5,7.5,10,13,16,20}, -- seconds held in the zone before each drone joins
  PERFECT=.95, -- a round this clean rolls with luck x2
  TICK=.03, -- break progress per reel click (Fisch's reel clicks)
  RESEND=.35,WAIT=4, -- a break the server was not ready for is sent again
  CAMERA_IN=.7,CAMERA_OUT=.75,
  FALL_BACK=2.4,FALL_DOWN=1.1, -- studs the camera falls back and down with you as it flies
 }
 local W,H=520,28 -- the bar (px at UIScale 1)
 local RW,STEP=720,84 -- the roll's width and line height
 local function clamp01(u) return math.clamp(u,0,1) end
 local function ease(u) u=clamp01(u);return u*u*(3-2*u) end
 local function backOut(u,s)
  u=clamp01(u);s=s or 1.70158
  local v=u-1
  return 1+(s+1)*v^3+s*v^2
 end
 local function bounceOut(u)
  u=clamp01(u)
  if u<1/2.75 then return 7.5625*u*u
  elseif u<2/2.75 then u-=1.5/2.75;return 7.5625*u*u+.75
  elseif u<2.5/2.75 then u-=2.25/2.75;return 7.5625*u*u+.9375 end
  u-=2.625/2.75;return 7.5625*u*u+.984375
 end
 local function rainbowAt(t)
  t=t%1
  local n=#RAINBOW;local f=t*n;local i=math.floor(f)
  return RAINBOW[i%n+1]:Lerp(RAINBOW[(i+1)%n+1],f-i)
 end
 local function flat(v) return Vector3.new(v.X,0,v.Z) end
 local function block(parent,name,color,x,y,w,h)
  local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
  f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h);f.Parent=parent
  return f
 end
 local function ink(o,thick)
  local s=Instance.new('UIStroke');s.Name='Ink';s.Color=INK;s.Thickness=thick or 2;s.LineJoinMode=Enum.LineJoinMode.Miter;s.Parent=o
  return s
 end
 -- A floating word: heavy, outlined in ink, no box (Flat.label).
 local function word(F,parent,name,str,size,color)
  local t
  if F then t=F.label(parent,str,size,color)
  else
   t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1);t.FontFace=HEAVY;t.TextSize=size
   t.TextColor3=color or WHITE;t.Text=str;t.Parent=parent;ink(t,math.max(2,math.floor(size/11+.5)))
  end
  t.Name=name
  return t
 end
 -- Something pops in: it lands from a little bigger.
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

 ------------------------------------------------------------ word art
 -- A word built a letter at a time, so each letter moves on its own (the
 -- chart games' big words drop, slam, wave and glint letter by letter).
 -- Every letter is lit from the top: white into its own colour (a word can
 -- give each letter a colour, or run a rainbow that flows along it), with
 -- the ink outline. Entrances: 'slam' (in big and tilted, a squash),
 -- 'drop' (falls in and bounces), 'blow' (in from the left), 'rise';
 -- idles: wave, shake, a glint.
 local widths={}
 local function measure(text,size)
  local key=size..'|'..text
  local w=widths[key]
  if not w then
   local ok,v=pcall(function() return TextService:GetTextSize(text,size,Enum.Font.BuilderSansExtraBold,Vector2.new(4000,1000)).X end)
   w=ok and v or #text*size*.6
   widths[key]=w
  end
  return w
 end
 local function lit(c,top,mid)
  return ColorSequence.new({ColorSequenceKeypoint.new(0,c:Lerp(WHITE,top)),ColorSequenceKeypoint.new(.5,c:Lerp(WHITE,mid)),ColorSequenceKeypoint.new(1,c)})
 end
 local Art={};Art.__index=Art
 local function newArt(parent,name,size,z)
  local f=Instance.new('Frame');f.Name=name;f.BackgroundTransparency=1;f.AnchorPoint=Vector2.new(.5,.5);f.ZIndex=z or 6
  f.Size=UDim2.fromOffset(0,math.floor(size*1.3));f.Visible=false;f.Parent=parent
  return setmetatable({frame=f,size=size,z=z or 6,letters={},n=0,opts={}},Art)
 end
 -- `color`: one Color3, or function(i, n) -> Color3 per letter.
 -- opts: rainbow, wave (speed), shake, glint (seconds between), stagger.
 function Art:set(text,color,opts)
  self.text=text;self.opts=opts or {};self.rainbow=self.opts.rainbow==true
  local size=self.size;local h=math.floor(size*1.3)
  local n=#text;self.n=n
  local pad=math.floor(size*.3)
  self.frame.Size=UDim2.fromOffset(math.ceil(measure(text,size))+pad*2,h)
  local prev=0
  for i=1,n do
   local L=self.letters[i]
   if not L then
    local holder=Instance.new('Frame');holder.Name='Letter';holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5);holder.ZIndex=self.z
    local scale=Instance.new('UIScale');scale.Parent=holder
    local t=Instance.new('TextLabel');t.Name='Glyph';t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1);t.FontFace=HEAVY;t.TextColor3=WHITE
    t.TextXAlignment=Enum.TextXAlignment.Center;t.TextYAlignment=Enum.TextYAlignment.Center;t.ZIndex=self.z;t.Parent=holder
    local stroke=ink(t)
    local grad=Instance.new('UIGradient');grad.Name='Shine';grad.Rotation=90;grad.Parent=t
    holder.Parent=self.frame
    L={holder=holder,scale=scale,label=t,ink=stroke,grad=grad}
    self.letters[i]=L
   end
   -- (Measured against a guard glyph, so a trailing space keeps its width.)
   local upto=i==n and measure(text,size) or measure(text:sub(1,i)..'|',size)-measure('|',size)
   local w=math.max(2,upto-prev)
   L.x=pad+prev+w*.5;prev=upto
   L.holder.Size=UDim2.fromOffset(math.ceil(w)+2,h);L.holder.Position=UDim2.fromOffset(L.x,h*.5);L.holder.Visible=true
   L.label.Text=text:sub(i,i);L.label.TextSize=size;L.ink.Thickness=math.max(2,math.floor(size/11+.5));L.ink.Color=INK
   L.color=type(color)=='function' and color(i,n) or color or WHITE
   L.seed=math.random()
  end
  for i=n+1,#self.letters do self.letters[i].holder.Visible=false end
  self.glinting=false
  self:paint(nil,0)
  return self
 end
 function Art:paint(glint,flow)
  local n=math.max(1,self.n)
  for i=1,self.n do
   local L=self.letters[i]
   local c=self.rainbow and rainbowAt((i-.5)/n*.85+(flow or 0)) or L.color
   local w=glint and math.max(0,1-math.abs(glint-i)/1.8) or 0
   L.grad.Color=lit(c,.62+.38*w,.14+.62*w)
  end
 end
 function Art:show(clock,style,life)
  self.frame.Visible=true;self.at=clock;self.style=style or 'slam';self.exitAt=life and clock+life or nil
  self:step(clock)
  return self
 end
 function Art:hide(clock)
  if self.frame.Visible and (not self.exitAt or self.exitAt>clock) then self.exitAt=clock end
 end
 function Art:clear() self.frame.Visible=false;self.exitAt=nil end
 -- Where a glint is along the letters (nil between glints).
 function Art:glintAt(clock)
  local every=self.opts.glint
  local t=clock-self.at-.3
  if not every or t<0 then return nil end
  local pos=(t%every)*(self.n+4)/.45-2
  if pos>self.n+2 then return nil end
  return pos
 end
 function Art:step(clock,still)
  if not self.frame.Visible then return end
  local o=self.opts;local n=self.n;local size=self.size;local h=math.floor(size*1.3)
  local stagger=o.stagger or .032
  for i=1,n do
   local L=self.letters[i]
   local a=clock-self.at-(i-1)*stagger
   local x,y,s,rot,tr=0,0,1,0,0
   if a<0 then tr=1
   elseif self.style=='slam' then
    -- In from big and tilted, a hard landing, a squash.
    local u=clamp01(a/.26)
    s=1+1.25*(1-u)^2-.14*math.sin(clamp01((a-.2)/.22)*math.pi)
    rot=(L.seed-.5)*36*(1-u)^2
    tr=1-clamp01(a/.05)
   elseif self.style=='drop' then
    -- Falls in from above and bounces.
    y=-(1-bounceOut(a/.42))*size*.85
    tr=1-clamp01(a/.08)
   elseif self.style=='blow' then
    -- Blown in from the left, tumbling, and settling.
    local u=backOut(a/.38,1.4)
    x=-(1-u)*size*3;rot=-(1-u)*40
    tr=1-clamp01(a/.1)
   else
    -- 'rise': up from under, past and back.
    y=(1-backOut(a/.3,2.2))*size*.5
    tr=1-clamp01(a/.1)
   end
   if o.wave and a>0 then y+=math.sin(clock*o.wave-i*.7)*size*.07 end
   if o.shake then
    local k=math.max(0,1-(clock-self.at)/.5)
    y+=math.noise(clock*40,i*.37)*size*.2*k;rot+=math.noise(i*.37,clock*37)*16*k
   end
   if self.exitAt and clock>=self.exitAt then
    -- Out: each letter lifts away and fades.
    local u=clamp01((clock-self.exitAt-(i-1)*stagger*.5)/.3)
    y-=u*u*size*.9;tr=math.max(tr,u);s*=1+.2*u
   end
   if still then x=0;y=0;rot=0;s=1 end
   L.holder.Position=UDim2.fromOffset(L.x+x,h*.5+y);L.scale.Scale=s;L.label.Rotation=rot
   L.label.TextTransparency=tr;L.ink.Transparency=tr
  end
  if self.exitAt and clock>self.exitAt+.3+n*stagger*.5 then self.frame.Visible=false;self.exitAt=nil;return end
  -- A rainbow flows along the word; a glint runs across it now and then.
  if self.rainbow then
   self:paint(self:glintAt(clock),clock*.35)
  elseif o.glint then
   local at=self:glintAt(clock)
   if at then self:paint(at);self.glinting=true elseif self.glinting then self:paint(nil);self.glinting=false end
  end
 end


 ------------------------------------------------------------ the screen
 -- The PULL prompt, the reel, the roll. Nothing else: no panel, no second
 -- meter. Over the bar one word at a time; under it the break line and the
 -- modifiers this pull has rolled.
 function GV:gameUI()
  if self.gameGui then return self.gameGui end
  local me=Players.LocalPlayer
  local F=self.ctx.flat
  local gui=Instance.new('ScreenGui');gui.Name='GeodePull';gui.ResetOnSpawn=false;gui.DisplayOrder=20;gui.IgnoreGuiInset=false
  gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
  local arts={}
  local function art(parent,name,size,z) local a=newArt(parent,name,size,z);table.insert(arts,a);return a end
  -- PULL: a green key, and the word dropping in letter by letter, waving.
  local prompt=Instance.new('TextButton');prompt.Name='PullPrompt';prompt.AutoButtonColor=false;prompt.Text='';prompt.BorderSizePixel=0
  prompt.BackgroundTransparency=1;prompt.AnchorPoint=Vector2.new(.5,1);prompt.Position=UDim2.new(.5,0,1,-120);prompt.Size=UDim2.fromOffset(240,72)
  prompt.Visible=false;prompt.Parent=gui
  local key=block(prompt,'Key',GO,0,4,64,64);key.ZIndex=2
  if F then pcall(F.vivid,key,GO,true) end
  local keyScale=Instance.new('UIScale');keyScale.Parent=key
  local keyLetter=word(F,key,'Letter','E',36,WHITE);keyLetter.ZIndex=4
  local pullArt=art(prompt,'Word',58,4)
  prompt.Activated:Connect(function() if self.promptRec then self:gameStart(self.promptRec) end end)
  -- The reel: the word line, the bar, the break line, the rolled tiles.
  local reel=Instance.new('Frame');reel.Name='Reel';reel.BackgroundTransparency=1;reel.AnchorPoint=Vector2.new(.5,1)
  reel.Position=UDim2.new(.5,0,1,-56);reel.Size=UDim2.fromOffset(W,160);reel.Visible=false;reel.Parent=gui
  local call=art(reel,'Call',52,8);call.frame.Position=UDim2.fromOffset(W/2,30)
  local hint=art(reel,'Hint',28,8);hint.frame.Position=UDim2.fromOffset(W/2,38)
  -- The bar: the dusk mesh, ink edged; your green grip zone on it; the
  -- geode a white needle standing out over and under it.
  local bar=Instance.new('Frame');bar.Name='Bar';bar.BackgroundTransparency=1;bar.Position=UDim2.fromOffset(0,72);bar.Size=UDim2.fromOffset(W,H)
  bar.Parent=reel
  local track=block(bar,'Track',DUSK,0,0,W,H);track.ZIndex=2
  if F then local m=F.mesh(track,'dusk');m.ZIndex=2 end
  local edge=ink(track,3);edge.Name='Edge'
  local zone=block(track,'Zone',F and WHITE or GO,0,0,150,H);zone.ZIndex=3
  if F then F.linear(zone,{MINT,GO,GO_DEEP},90) end
  local flash=block(track,'Flash',WHITE,0,0,W,H);flash.BackgroundTransparency=1;flash.ZIndex=7
  local needle=block(bar,'Needle',WHITE,0,0,6,H+18);needle.AnchorPoint=Vector2.new(.5,.5);needle.Position=UDim2.fromOffset(W/2,H/2);needle.ZIndex=8
  ink(needle,2)
  -- The break: a thin green line filling under the bar.
  local line=block(reel,'Break',INK,0,72+H+10,W,6);line.BackgroundTransparency=.55
  local fill=block(line,'Fill',F and WHITE or GO,0,0,0,6);fill.ZIndex=2
  if F then F.linear(fill,{MINT,GO}) end
  local mods=Instance.new('Frame');mods.Name='Mods';mods.BackgroundTransparency=1;mods.Position=UDim2.fromOffset(0,72+H+26);mods.Size=UDim2.new(1,0,0,28)
  mods.Parent=reel
  local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.HorizontalAlignment=Enum.HorizontalAlignment.Center
  list.VerticalAlignment=Enum.VerticalAlignment.Center;list.Padding=UDim.new(0,6);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=mods
  -- The roll (Sol's RNG): the names run up through a window whose top and
  -- bottom fade (no frame), a smear behind each while it is fast; landed,
  -- the name comes in as word art with its modifier's motion graphics
  -- (ModMotion, on a layer behind it and one in front), a small tag over
  -- it, the odds under it.
  local roll=Instance.new('Frame');roll.Name='Roll';roll.BackgroundTransparency=1;roll.AnchorPoint=Vector2.new(.5,0)
  roll.Position=UDim2.new(.5,0,.1,0);roll.Size=UDim2.fromOffset(RW,170);roll.Visible=false;roll.Parent=gui
  local back=Instance.new('Frame');back.Name='Behind';back.BackgroundTransparency=1;back.Size=UDim2.fromScale(1,1);back.ZIndex=1;back.Parent=roll
  local window=Instance.new('CanvasGroup');window.Name='Window';window.BackgroundTransparency=1;window.BorderSizePixel=0
  window.Position=UDim2.fromOffset(0,-5);window.Size=UDim2.fromOffset(RW,150);window.ZIndex=2;window.Parent=roll
  local fade=Instance.new('UIGradient');fade.Rotation=90
  fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.32,0),NumberSequenceKeypoint.new(.68,0),NumberSequenceKeypoint.new(1,1)})
  fade.Parent=window
  local slots={}
  for j=1,5 do
   local holder=Instance.new('Frame');holder.Name='Line';holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
   holder.Size=UDim2.fromOffset(RW,STEP);holder.ZIndex=3;holder.Parent=window
   local ghost=word(F,holder,'Trail','',52,WHITE);ghost.ZIndex=3
   local label=word(F,holder,'Name','',52,WHITE);label.ZIndex=4
   slots[j]={holder=holder,label=label,ghost=ghost,idx=nil}
  end
  local tag=art(roll,'Tag',26,6);tag.frame.Position=UDim2.fromOffset(RW/2,8)
  local name=art(roll,'Title',66,6);name.frame.Position=UDim2.fromOffset(RW/2,70)
  local oddsHolder=Instance.new('Frame');oddsHolder.Name='OddsLine';oddsHolder.BackgroundTransparency=1;oddsHolder.AnchorPoint=Vector2.new(.5,.5)
  oddsHolder.Position=UDim2.fromOffset(RW/2,138);oddsHolder.Size=UDim2.fromOffset(RW,46);oddsHolder.ZIndex=6;oddsHolder.Parent=roll
  local odds=word(F,oddsHolder,'Odds','',38,WHITE);odds.ZIndex=6;odds.Visible=false
  local front=Instance.new('Frame');front.Name='InFront';front.BackgroundTransparency=1;front.Size=UDim2.fromScale(1,1);front.ZIndex=9;front.Parent=roll
  -- (Sized to the window: a small one gets a smaller UI.)
  local scale=Instance.new('UIScale');scale.Name='Fit';scale.Parent=gui
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  self.gameGui={gui=gui,prompt=prompt,key=key,keyScale=keyScale,keyLetter=keyLetter,pullArt=pullArt,reel=reel,call=call,hint=hint,bar=bar,
   track=track,edge=edge,zone=zone,flash=flash,needle=needle,line=line,fill=fill,mods=mods,roll=roll,back=back,front=front,window=window,
   slots=slots,tag=tag,name=name,odds=odds,oddsHolder=oddsHolder,scale=scale,arts=arts}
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
  local clock=os.clock()
  local held=UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  self.game={rec=rec,phase='play',round=1,progress=0,strain=0,zone=.35,zoneV=0,marker=.5,markerV=0,target=.5,retargetAt=0,
   joinTime=0,crewSent=0,roundIn=0,roundTime=0,breaksSeen=rec.part:GetAttribute('Stage') or 0,startAt=clock,holding=held,held=held,
   shake=0,buzz=0,kickY=0,kickV=0}
  if me then me:SetAttribute('MA_Reeling',true) end
  -- The modifiers you had rolled before this pull (a first one lands NEW).
  self.game.seen=me and tonumber(me:GetAttribute('MA_ModsSeen')) or 0
  local ui=self.gameGui
  ui.prompt.Visible=false
  for _,c in ipairs(ui.mods:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  for _,a in ipairs(ui.arts) do a:clear() end
  Motion.clear()
  ui.roll.Visible=false;ui.rollHideAt=nil
  -- "HOLD E" over the bar until you grip.
  local grip=keyName(true)
  ui.hint:set(grip=='' and 'HOLD' or ('HOLD '..grip),function(i,n) return (grip~='' and i>n-#grip) and GO or PALE end,{wave=3.5,stagger=.04})
  ui.hint:show(clock+.15,'drop')
  ui.needle.BackgroundColor3=WHITE;ui.edge.Color=INK
  ui.fill.Size=UDim2.fromOffset(0,6)
  ui.bar.Position=UDim2.fromOffset(0,72)
  ui.reel.Visible=true;ui.reel.Position=UDim2.new(.5,0,1,-12)
  TweenService:Create(ui.reel,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,1,-56)}):Play()
  if self.ctx.audio then self.ctx.audio:play('geode_windup',rec.part.Position,{level=.6,pitch=.9}) end
 end
 -- One word over the bar at a time, in, then gone.
 function GV:gameCall(clock,text,color,opts,life)
  local ui=self.gameGui
  ui.hint:hide(clock)
  ui.call:set(text,color,opts):show(clock,'slam',life)
 end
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
  Motion.clear()
  local ui=self.gameGui
  if ui then
   ui.reel.Visible=false;ui.roll.Visible=false;ui.rollHideAt=nil
   for _,a in ipairs(ui.arts) do a:clear() end
  end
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

 -- The roll for break `k`: every modifier's name runs up through the
 -- window, fast with a trail, dragging to a stop on `bit`; a tick as each
 -- name passes the middle. It lands: the name slams in letter by letter, lit
 -- in its colour (a rainbow for Prismatic) with a glint running over it; a
 -- NEW / LUCKY x2 tag drops in over it; under it "1 in N" counts up, its
 -- colour climbing through the rarity tiers, and pops.
 function GV:gameSpin(k,bit,oneIn,luck)
  local ui=self.gameGui
  local g=self.game
  local m=Mods.BY_BIT[bit]
  if not ui or not g or not m then return end
  local n=#Mods.LIST
  local target=(3+k)*n+(m.index-1)
  g.spin={at=os.clock(),T=Mods.spinTime(k),D=target*STEP,bit=bit,oneIn=oneIn,luck=luck,k=k,target=target}
  for _,slot in ipairs(ui.slots) do slot.idx=nil end
  ui.window.Visible=true
  ui.name:clear();ui.tag:clear();ui.odds.Visible=false;ui.rollHideAt=nil
  ui.roll.Visible=true;ui.roll.Position=UDim2.new(.5,0,.1,-24)
  TweenService:Create(ui.roll,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,.1,0)}):Play()
 end
 function GV:gameSpinStep(clock)
  local ui=self.gameGui;local g=self.game;local s=g and g.spin
  if not s then return true end
  local F=self.ctx.flat
  local audio=self.ctx.audio
  local u=clamp01((clock-s.at)/s.T)
  local x=s.D*(1-(1-u)^4)
  local speed=s.D*4*(1-u)^3/s.T -- pixels a second
  local n=#Mods.LIST
  local m=Mods.BY_BIT[s.bit]
  if not s.landed then
   local centre=math.floor(x/STEP+.5)
   local blur=clamp01(speed/2600)
   for j,slot in ipairs(ui.slots) do
    local idx=centre+j-3
    if slot.idx~=idx then
     slot.idx=idx
     local mod=Mods.LIST[idx%n+1]
     local title=string.upper(mod.name)
     slot.label.Text=title;slot.ghost.Text=title
     if F then
      if mod.fx=='prism' then F.rainbow(slot.label);F.rainbow(slot.ghost)
      else F.shine(slot.label,Mods.color(mod));F.shine(slot.ghost,Mods.color(mod)) end
     else slot.label.TextColor3=Mods.color(mod);slot.ghost.TextColor3=Mods.color(mod) end
    end
    slot.holder.Position=UDim2.fromOffset(RW/2,math.floor(75+idx*STEP-x+.5))
    -- Motion blur: the name fainter and a faint smear of it just behind,
    -- the faster it runs.
    slot.label.TextTransparency=blur*.45
    local trail=slot.ghost
    trail.Position=UDim2.fromOffset(0,math.floor(math.min(16,speed*.006)+.5))
    trail.TextTransparency=1-.28*blur
    local inkA=slot.label:FindFirstChild('Ink');if inkA then inkA.Transparency=blur*.45 end
    local inkB=trail:FindFirstChild('Ink');if inkB then inkB.Transparency=1 end
   end
   if centre~=s.last then
    s.last=centre
    if audio then audio:play('click',nil,{level=.55+.4*(1-u),pitch=1.15+.5*(1-u)}) end
   end
  end
  if u>=1 and not s.landed then
   s.landed=true;s.landAt=clock
   ui.window.Visible=false
   ui.name:set(string.upper(m.name),Mods.color(m),{rainbow=m.fx=='prism',glint=m.fx=='flawless' and .7 or 1.4,stagger=m.fx=='heavy' and .045 or .03})
   ui.name:show(clock,Motion.ENTRANCE[m.fx] or 'slam')
   -- Its own motion graphics (ModMotion).
   Motion.start(m,ui.roll,ui.name,ui.back,ui.front,clock,self:reduced())
   -- The tag: NEW (green) the first time you ever roll it (Fish It marks a
   -- first catch NEW), LUCKY x2 (gold) for a round with no slip.
   local new=not bit32.btest(g.seen or 0,s.bit)
   g.seen=bit32.bor(g.seen or 0,s.bit)
   local lucky=(s.luck or 1)>=1.95
   if new or lucky then
    local cut=new and 3 or 0
    local text=(new and 'NEW' or '')..((new and lucky) and '   ' or '')..(lucky and 'LUCKY x2' or '')
    ui.tag:set(text,function(i) return i<=cut and GO or LUCK end,{wave=5,stagger=.03}):show(clock+.12,'drop')
   end
   -- The odds count up once the name is in.
   s.countAt=clock+.22;s.countT=math.clamp(.3+.12*math.log10(math.max(1,s.oneIn)),.3,.75);s.shown=nil
   ui.odds.TextTransparency=0
   local oddsInk=ui.odds:FindFirstChild('Ink');if oddsInk then oddsInk.Transparency=0 end
   if audio then
    if new then audio:play('upgrade',nil,{level=.5,pitch=1.2}) end
    audio:play('pack_land',nil,{level=.9,pitch=1.1})
    audio:play('gem_reveal',nil,{level=.6+math.min(.4,s.oneIn/200),pitch=1.15-math.min(.3,s.oneIn/400)})
   end
   g.shake=math.max(g.shake or 0,.45);g.buzz=math.max(g.buzz or 0,.5)
   -- Rare and up washes the screen in its colour.
   if s.oneIn>=25 then self:gameWash(Mods.color(m),math.clamp(.12+.07*math.log10(s.oneIn),.18,.42)) end
  end
  if s.landed and clock>=s.countAt and not s.counted then
   local v=clamp01((clock-s.countAt)/s.countT)
   local shown=v>=1 and s.oneIn or math.max(1,math.floor(1+(s.oneIn-1)*(1-(1-v)^3)+.5))
   if shown~=s.shown then
    s.shown=shown
    ui.odds.Visible=true;ui.odds.Text=Mods.oddsText(shown)
    local c,rainbow=Mods.tierColor(shown)
    if F then if rainbow then F.rainbow(ui.odds) else F.shine(ui.odds,c) end else ui.odds.TextColor3=c end
    if v<1 and audio then audio:play('sale_credit',nil,{level=.5,pitch=1.1+.7*v}) end
   end
   if v>=1 then
    s.counted=true
    pop(ui.oddsHolder,1.7,.4)
    if audio then audio:play('sale_confirm',nil,{level=.7,pitch=1.2}) end
   end
  end
  if clock-s.at>=s.T+Mods.HOLD then
   -- Out: the name lifts away and its tile joins the row under the bar.
   ui.name:hide(clock);ui.tag:hide(clock)
   local out=TweenInfo.new(.25)
   TweenService:Create(ui.odds,out,{TextTransparency=1}):Play()
   local oddsInk=ui.odds:FindFirstChild('Ink');if oddsInk then TweenService:Create(oddsInk,out,{Transparency=1}):Play() end
   local tile=ModFX.tile(ui.mods,m,28);tile.LayoutOrder=s.k
   pop(tile,1.9,.4)
   if audio then audio:play('parcel_latch',nil,{level=.45,pitch=1.25}) end
   ui.rollHideAt=clock+.6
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
  -- (Low and close enough that you stand just above the bar, the geode
  -- further up the screen beyond you.)
  local eye=P+d*(8+span*.18)+Vector3.yAxis*(4.5+span*.1)
  local look=P:Lerp(Vector3.new(rock.X,math.max(rock.Y,P.Y-6),rock.Z),.3)+Vector3.yAxis*1.2
  -- As it flies you fall on your behind, and the camera falls back with
  -- you a little (owner, Nov 28: "the falling down animation should also
  -- ahve the camera fall back a tiny bit"), easing up again as you stand.
  if flyAt>0 and not self:reduced() then
   local t=serverNow-flyAt
   local k=t<=0 and 0 or (t<.35 and ease(t/.35) or 1-ease((t-1.05)/.6))
   if k>0 then
    eye+=d*T.FALL_BACK*k-Vector3.yAxis*T.FALL_DOWN*k
    look+=Vector3.yAxis*T.FALL_DOWN*.8*k
   end
  end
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
  local still=self:reduced()
  if self.gameGui then
   for _,a in ipairs(self.gameGui.arts) do a:step(clock,still) end
   Motion.step(clock,dt)
  end
  local cam=workspace.CurrentCamera
  if not g then
   local rec=mine and mine.rec
   local part=rec and rec.part
   local ready=part~=nil and part:GetAttribute('Taut')==true and (part:GetAttribute('FlyAt') or 0)==0 and part:GetAttribute('Game')~=true
   self.promptRec=ready and rec or nil
   if not ready and not self.gameGui then return end
   local ui=self:gameUI()
   if ui.prompt.Visible~=ready then
    ui.prompt.Visible=ready
    if ready then
     -- The key springs up; PULL drops in letter by letter, then waves.
     ui.keyLetter.Text=keyName(false);ui.promptAt=clock
     ui.pullArt:set('PULL',GO,{wave=4,stagger=.05,glint=2.2})
     local w=ui.pullArt.frame.Size.X.Offset
     ui.pullArt.frame.Position=UDim2.fromOffset(60+w/2,36);ui.prompt.Size=UDim2.fromOffset(60+w,72)
     ui.pullArt:show(clock,'drop')
     ui.keyScale.Scale=.3
     TweenService:Create(ui.keyScale,TweenInfo.new(.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
     if self.ctx.audio then self.ctx.audio:play('parcel_latch',nil,{level=.5,pitch=1.2}) end
    else
     ui.pullArt:clear()
    end
   end
   if ready then
    if cam then ui.scale.Scale=math.clamp(cam.ViewportSize.Y/860,.62,1.1) end
    -- The key breathes while it waits.
    if not still and clock-(ui.promptAt or clock)>.45 then ui.keyScale.Scale=1+.05*math.sin(clock*6) end
   end
   return
  end
  local ui=self.gameGui
  if cam then ui.scale.Scale=math.clamp(cam.ViewportSize.Y/860,.62,1.1) end
  local rec=g.rec;local part=rec.part
  local audio=self.ctx.audio
  -- The rope went (it snapped, the chunk went) before it flew: just stop.
  local flyAt=part.Parent and (part:GetAttribute('FlyAt') or 0) or 0
  if g.phase~='finale' and (not part.Parent or (part:GetAttribute('RopedBy') or 0)==0) and flyAt==0 then
   g.phase='finale';g.finaleAt=clock;g.aborted=true
  end
  -- A new break from the server: roll for its modifier.
  local stage=part.Parent and (part:GetAttribute('Stage') or 0) or 0
  if stage>g.breaksSeen then
   g.breaksSeen=stage
   local bits=Mods.parse(part:GetAttribute('Mods'));local odds=Mods.parse(part:GetAttribute('ModOdds'))
   g.shake=1.1;g.shakeClock=clock;g.buzz=1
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
    self:gameCall(clock,'+ DRONE',SKY,{stagger=.03},.75)
    g.kickV+=90
    if audio then audio:play('parcel_latch',nil,{level=.55,pitch=1.4}) end
   end
   -- The bar: your zone bright while the geode is in it, faint when it is
   -- out; the needle warms and reddens with the strain, trembling past
   -- half, and the bar shakes and its edge reddens.
   ui.zone.Size=UDim2.fromOffset(math.floor(width*W+.5),H);ui.zone.Position=UDim2.fromOffset(math.floor(g.zone*W+.5),0)
   ui.zone.BackgroundTransparency=inZone and 0 or .5
   local tremble=(not still and g.strain>.5) and math.noise(clock*30,.5)*(g.strain-.5)*8 or 0
   ui.needle.Position=UDim2.fromOffset(math.floor(g.marker*W+tremble+.5),H/2)
   ui.needle.BackgroundColor3=g.strain<.5 and WHITE:Lerp(WARN,g.strain*2) or WARN:Lerp(STRAIN,(g.strain-.5)*2)
   ui.fill.Size=UDim2.fromOffset(math.floor(g.progress*W+.5),6)
   ui.edge.Color=INK:Lerp(STRAIN,math.clamp((g.strain-.3)*1.2,0,.8))
   g.slip=still and 0 or math.max(0,g.strain-.35)*7
   if g.held or g.round>1 then ui.hint:hide(clock) end
   -- The reel's sound (Fisch reels click as the catch comes in): a ratchet
   -- click for every bit of real progress, climbing toward the break (so a
   -- crew on the rope clicks faster); a catch as the geode comes back into
   -- your grip and a swish as it slips out; the line creaks as the strain
   -- bites, harder each step.
   if audio then
    if inZone then
     g.tickAcc=(g.tickAcc or 0)+math.max(0,g.progress-(g.lastProgress or g.progress))
     if g.tickAcc>=T.TICK then g.tickAcc=0;audio:play('click',nil,{level=.3+.3*g.progress,pitch=.85+.75*g.progress}) end
    end
    if g.wasIn~=nil and g.wasIn~=inZone then
     if inZone then audio:play('claw_snap',nil,{level=.3,pitch=1.3});g.kickV+=40 else audio:play('flag_swish',nil,{level=.55,pitch=.7}) end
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
    -- A break: the server rolls (sent again until it is ready for it).
    g.q=g.roundTime>0 and g.roundIn/g.roundTime or 0
    if g.q>=T.PERFECT then
     self:gameCall(clock,'PERFECT',LUCK,{rainbow=true,stagger=.03},.9)
     if audio then audio:play('parcel_latch',nil,{level=.6,pitch=1.5}) end
    end
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='break',q=g.q}) end
    g.phase='wait';g.waitAt=clock;g.sentAt=clock
    ui.flash.BackgroundTransparency=.05
    TweenService:Create(ui.flash,TweenInfo.new(.45),{BackgroundTransparency=1}):Play()
    g.kickV+=160
   elseif g.strain>=1 then
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
    g.phase='finale';g.finaleAt=clock
   end
  elseif g.phase=='wait' then
   if clock-g.waitAt>=T.WAIT then
    -- (The server never took it: back to the reel, nearly full.)
    g.phase='play';g.progress=.85
   elseif clock-g.sentAt>=T.RESEND then
    g.sentAt=clock
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='break',q=g.q}) end
   end
  elseif g.phase=='pause' then
   if self:gameSpinStep(clock) then
    if g.breaksSeen>=Mods.MAX_BREAKS then
     if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
     g.phase='finale';g.finaleAt=clock
    else
     g.phase='play';g.round+=1;g.progress=0;g.roundIn=0;g.roundTime=0;g.lastProgress=0;g.tickAcc=0;g.wasIn=nil
     ui.fill.Size=UDim2.fromOffset(0,6)
    end
   end
  end
  -- The bar jolts down and springs back (a break, a drone joining, the
  -- geode caught again) and shakes while it slips.
  local step=math.min(dt,1/30)
  g.kickV+=(-g.kickY*420-g.kickV*20)*step;g.kickY+=g.kickV*step
  local slip=g.phase=='play' and (g.slip or 0) or 0
  ui.bar.Position=UDim2.fromOffset(math.floor(math.noise(clock*31,.5)*slip+.5),72+math.floor((still and 0 or g.kickY)+math.noise(.5,clock*29)*slip*.5+.5))
  -- How hard the geode is fighting, for its shake (GemNodeView).
  rec.localTension=g.phase=='play' and g.progress or (g.phase=='finale' and 1 or .25)
  if ui.rollHideAt and clock>=ui.rollHideAt and not g.spin then ui.roll.Visible=false;ui.rollHideAt=nil end
  -- Rumble: the steady hum only while you work the reel; buzzes decay.
  g.buzz=math.max(0,(g.buzz or 0)-dt*2.5)
  self:gameRumble(g.phase=='play' and (g.steady or 0) or 0,g.buzz)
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
