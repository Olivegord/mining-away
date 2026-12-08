-- The pull minigame (owner, Nov 28: "once you start pulling yourself and
-- make the line taut, there should be a ui prompt to pull! this enters the
-- player into a pulling minigame ... the camera animates so that is shows
-- both the player and the rock on the same line ... if you do good on this
-- minigame, your drones slowly join in, shooting their grapple hooks with
-- force ... the player and drones fall back and then as the player stands
-- up the camera animates back to usual").
--
-- Since Nov 28 latest ("make the player "focused" when pulling an ore. make
-- everything else fade to black for a second and then its just the rock and
-- you and the drones. also move the fishing ui up ... rework how teh
-- modifers work. it is far too confusing giving modifers and pausign the
-- game during it"):
--  * Focus (PullFocus, all on screen, instant): the world goes black for a
--    moment, then grey and dark behind, and only you, your drones, the rock
--    and the ropes are drawn in colour on top; the HUD steps aside. The
--    world floods back with the yank.
--  * Everything sits on the rock: the clovers over it, the reel just under
--    it (the PULL prompt too while it is on screen), so your eyes stay there.
--  * Luck clovers, no breaks (owner, Nov 28 latest: "they should be luck
--    clovers instead, not stars"; "there should not be an assumed max ...
--    stars should be centered and come as they come"): each full bar is a
--    clover. One of your drones shoots its grapple in, flashes with the rock,
--    and a clover flies from it into the row over the rock, which stays
--    centred and grows as they come (no empty places); the drone keeps a
--    clover over it and a glowing frame. As many as you have drones, at
--    least one. No pause: the reel goes straight on, a little harder each
--    one. Each clover rolls one modifier on the server (a clean round rolls
--    with luck x2, PERFECT), unseen until it lands.
--  * Doing badly ends it early: full strain and you pull extra hard, slide
--    back a bit, time slows, then a yank (GeodeRope's poses, Nodes.ROPE.YANK)
--    and out it comes with the stars it has.
--  * Since Dec 6 ("you just have an amount of time (not shown) and every tug
--    pulls off random bits"): a pull lasts a time only the server knows
--    (scene.geodePullTime), then out it comes with the clovers it has. Every
--    tug in the green tears random bits of the shell off (op 'tug', Tugs);
--    with every clover in, the bar stays full and you keep tugging.
--  * It flies slowly, cycling sizes, outlines and effects in the air
--    (GeodeLook.lookCycle); it lands, the cycling stops, and one modifier a
--    clover lands on it in turn (Nodes.revealAt): its look on the rock
--    (GeodeLook), its clover taking its colour with its tile under it, its
--    name with its motion graphics (ModMotion) and odds under the rock. Then
--    the final word (clovers, tiles, the ore's name and its odds), and it is
--    the ore.
--
-- The reel is a halo over the rock (owner, Nov 28 latest: "simplify and
-- minimilize the mini game bar to make it more clear (i assuem i am trying
-- to move something into the greenm, it is confusing) ... look less like a
-- carbon copy of fish it"): a half circle of square ticks arching over it,
-- the green ones where the rock gives, wandering as it fights; your clover
-- rides the arc, round while you hold (E, the mouse, a touch, R2) and back
-- when you let go. Keep it in the green and it grows until it is given; out
-- of it the strain grows (the ticks redden, your clover trembles; no meter
-- of its own). Words are built letter by letter in gradient colour (HOLD E,
-- PERFECT).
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
 -- bar filling), gold is luck (stars, PERFECT, LUCKY), red is strain; the
 -- track is the dusk mesh; odds wear their tier.
 local INK=Color3.fromRGB(34,24,44) -- Flat.INK
 local WHITE=Color3.new(1,1,1)
 local PALE=Color3.fromRGB(246,242,255)
 local GO=Color3.fromRGB(64,226,120) -- Flat.VIVID.go
 local GO_DEEP=Color3.fromRGB(20,184,112)
 local MINT=Color3.fromRGB(190,255,214)
 local LUCK=Color3.fromRGB(255,184,40) -- Flat.VIVID.luck
 local STRAIN=Color3.fromRGB(255,84,92) -- Flat.VIVID.strain
 local WARN=Color3.fromRGB(255,170,96)
 local DUSK=Color3.fromRGB(64,52,86) -- Flat.MESH_BASE.dusk
 -- (Owner, Dec 6: "change clovers to stars": a luck star, gold, lit from
 -- the top; the names below still say clover.)
 local LEAF={Color3.fromRGB(255,246,176),Color3.fromRGB(255,184,40),Color3.fromRGB(226,120,18)} -- a luck star, lit from the top
 local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold) -- Flat.HEAVY
 local RAINBOW={Color3.fromRGB(255,92,120),Color3.fromRGB(255,190,64),Color3.fromRGB(250,246,96),Color3.fromRGB(96,236,140),
  Color3.fromRGB(96,170,255),Color3.fromRGB(206,112,255)} -- Flat.RAINBOW, as a loop
 local KEYS={[Enum.KeyCode.E]=true,[Enum.KeyCode.DPadUp]=true,[Enum.KeyCode.ButtonR2]=true}
 local STAR='★' -- a luck star (it takes the ink outline; an emoji does not)
 -- Tuning, in track lengths (the bar is 1 long) and seconds.
 local T={
  -- (Owner, Nov 28 latest: "make the mini game a tiny bit easier": the
  -- green a little wider, the clover a little quicker, the strain slower.)
  ZONE=.33,ZONE_CREW=.025,ZONE_ROUND=.02,ZONE_MIN=.16, -- how much of the dial is green
  PUSH=3.4,FALL=2.7,BOUNCE=.35, -- your needle swings up while you hold, drops back when you do not
  FILL=.72,FILL_CREW=.06,DRAIN=.16, -- the next clover growing (about 1.4 s held in the green for the first)
  STRAIN=.17,STRAIN_ROUND=.09,EASE=.09, -- strain grows while you are out of it, a little faster each clover
  SPRING=14,DAMP=5.2,STEP={.35,1.1},ROUND=.1, -- the green's jerks (the rock fighting), quicker each clover
  PERFECT=.95, -- a round this clean rolls its star's modifier with luck x2
  TICK=.03, -- bar progress per reel click (Fisch's reel clicks)
  STAR_LATE=.8, -- a clover no drone's grapple has brought in by now comes from the rock itself
  RESEND=.5, -- a clover the server has not counted is sent again
  CAMERA_IN=.7,CAMERA_OUT=.9,
  FALL_BACK=2.4,FALL_DOWN=1.1, -- studs the camera falls back and down with you as it flies
  SLOW=.28,FOV_SLOW=11,FOV_KICK=8, -- the line giving: time this slow, the camera pushing in, the yank's kick
  -- Heaves (owner, Nov 28 latest: "this pull only happens when the
  -- indicator is inside the bar of the mini game. so it happens on like a
  -- pulse"): one every PULSE s while your clover is in the green, each
  -- winning DRIFT studs of ground.
  PULSE=.5,DRIFT=.08,
  -- The last pull (owner: "when you finish the last pull time should slow
  -- down to show all the luck icons merging into text that says like 100x
  -- luck then it pulses through the air"): time this slow while the clovers
  -- merge, the text's beats after it lands (s after the merge began).
  MERGE_SLOW=.35,MERGE_IN=.6,BEATS={.62,1.15,1.6},
 }
 local W,H=380,24 -- the bar (px at UIScale 1)
 local SW=68 -- a clover's place in the row (owner: "make the luck things bigger")
 local RW=720 -- the reveal's width
 local function clamp01(u) return math.clamp(u,0,1) end
 -- A heave, t seconds after it began (0..1): hauled back fast, held a beat,
 -- dragged most of the way back by the line (GeodeRope draws the same).
 local function heaveAt(t)
  if t<0 then return 0 end
  if t<.12 then local u=t/.12;return 1-(1-u)*(1-u) end
  if t<.2 then return 1 end
  if t<.5 then local u=(t-.2)/.3;return 1-.65*u*u*(3-2*u) end
  return math.max(0,.35*(1-(t-.5)/.3))
 end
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
  local s=Instance.new('UIStroke');s.Name='Ink';s.Color=INK;s.Thickness=math.max(1.25,(thick or 2)*.7);s.Transparency=.12;s.LineJoinMode=Enum.LineJoinMode.Round;s.Parent=o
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


 ------------------------------------------------------------ clovers
 -- A luck star (since Dec 6, in place of the clover): one big star lit
 -- from the top in its colour with the ink outline. Returns its parts.
 local function cloverOf(parent,size,z)
  local holder=Instance.new('Frame');holder.Name='Star';holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
  holder.Size=UDim2.fromOffset(size,size);holder.ZIndex=z or 6;holder.Parent=parent
  local scale=Instance.new('UIScale');scale.Parent=holder
  local t=Instance.new('TextLabel');t.Name='Leaf';t.BackgroundTransparency=1;t.AnchorPoint=Vector2.new(.5,.5);t.ZIndex=(z or 6)+1
  t.Size=UDim2.fromOffset(size,size);t.Position=UDim2.fromOffset(size*.5,size*.5)
  t.FontFace=HEAVY;t.TextSize=math.floor(size*1.05);t.Text=STAR;t.TextColor3=WHITE;t.Parent=holder
  local st=ink(t,math.max(2,math.floor(size/16)));st.LineJoinMode=Enum.LineJoinMode.Round
  local g=Instance.new('UIGradient');g.Rotation=90;g.Parent=t
  return {holder=holder,scale=scale,leaves={{label=t,grad=g,stroke=st}}}
 end
 -- Its colour: luck green; a modifier's once that clover's roll has landed;
 -- the rainbow for Prismatic.
 local function cloverPaint(c,color,rainbow)
  for _,leaf in ipairs(c.leaves) do
   leaf.grad.Color=rainbow and ColorSequence.new({ColorSequenceKeypoint.new(0,rainbowAt(0)),ColorSequenceKeypoint.new(.5,rainbowAt(.33)),ColorSequenceKeypoint.new(1,rainbowAt(.66))})
    or (color and lit(color,.62,.14) or ColorSequence.new({ColorSequenceKeypoint.new(0,LEAF[1]),ColorSequenceKeypoint.new(.5,LEAF[2]),ColorSequenceKeypoint.new(1,LEAF[3])}))
  end
 end

 ------------------------------------------------------------ the screen
 -- Everything sits on the rock (owner: "move the mini game ui up to and
 -- basically on the rock so they are closer"): `track` follows the rock on
 -- screen; the stars over it, the reel just under it, and once it has landed
 -- the reveal's words under it. The PULL prompt sits under it too while it
 -- is on screen. No panel, no second meter.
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
  prompt.BackgroundTransparency=1;prompt.AnchorPoint=Vector2.new(.5,0);prompt.Position=UDim2.new(.5,0,1,-192);prompt.Size=UDim2.fromOffset(240,72)
  prompt.Visible=false;prompt.Parent=gui
  local key=block(prompt,'Key',GO,0,4,64,64);key.ZIndex=2
  if F then pcall(F.vivid,key,GO,true);if F.depth then F.depth(key,{outline=3}) end end
  local keyScale=Instance.new('UIScale');keyScale.Parent=key
  local keyLetter=word(F,key,'Letter','E',36,WHITE);keyLetter.ZIndex=4
  if F and F.depthText then F.depthText(keyLetter) end
  local pullArt=art(prompt,'Word',58,4)
  prompt.Activated:Connect(function() if self.promptRec then self:gameStart(self.promptRec) end end)
  -- On the rock (moved there every frame; its children placed in y).
  local track=Instance.new('Frame');track.Name='OnRock';track.BackgroundTransparency=1;track.Size=UDim2.fromOffset(0,0);track.Visible=false;track.Parent=gui
  -- The clovers over it: a row that stays centred and grows as they come.
  local stars=Instance.new('Frame');stars.Name='Clovers';stars.BackgroundTransparency=1;stars.AnchorPoint=Vector2.new(.5,1)
  stars.Size=UDim2.fromOffset(0,SW+34);stars.Parent=track
  -- Over each drone that has given one, its clover.
  local marks=Instance.new('Frame');marks.Name='DroneClovers';marks.BackgroundTransparency=1;marks.Size=UDim2.fromScale(1,1);marks.Parent=gui
  -- The reel just under the rock: the old bar's shape (owner, Nov 28 latest:
  -- "get the old ui shape back"), with what made it clear kept ("i assuem i
  -- am trying to move something into the greenm"): the dusk bar with an ink
  -- edge; on it the green, where the rock gives, wandering in jerks as it
  -- fights; your clover sits on the bar and slides right while you hold,
  -- back left when you let go. Keep it in the green and it grows; full, one
  -- of your drones gives it. No line under it, no second meter. One word
  -- under the bar.
  local reel=Instance.new('Frame');reel.Name='Reel';reel.BackgroundTransparency=1;reel.AnchorPoint=Vector2.new(.5,0)
  reel.Size=UDim2.fromOffset(W,H+90);reel.Visible=false;reel.Parent=track
  local bar=Instance.new('Frame');bar.Name='Bar';bar.BackgroundTransparency=1;bar.Size=UDim2.fromOffset(W,H);bar.Position=UDim2.fromOffset(0,18);bar.Parent=reel
  local trackBar=block(bar,'Track',DUSK,0,0,W,H);trackBar.ZIndex=2
  if F then local m=F.mesh(trackBar,'dusk');m.ZIndex=2 end
  local edge=ink(trackBar,3);edge.Name='Edge'
  local zone=block(trackBar,'Green',F and WHITE or GO,0,0,120,H);zone.ZIndex=3
  if F then F.linear(zone,{MINT,GO,GO_DEEP},90) end
  -- Your needle (owner, Dec 6: "the thing you control in the bar should
  -- just be a white bar, not a star"): a plain white bar across the track
  -- with the ink outline, square; it still grows as the next star fills.
  local mark do
   local holder=Instance.new('Frame');holder.Name='Needle';holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
   holder.Size=UDim2.fromOffset(8,H+20);holder.ZIndex=8;holder.Parent=bar
   local scale=Instance.new('UIScale');scale.Parent=holder
   local face=Instance.new('Frame');face.Name='Face';face.BorderSizePixel=0;face.BackgroundColor3=WHITE;face.Size=UDim2.fromScale(1,1);face.ZIndex=9;face.Parent=holder
   ink(face,2)
   mark={holder=holder,scale=scale,face=face}
   holder.Position=UDim2.fromOffset(0,H/2)
  end
  local call=art(track,'Call',44,9)
  -- (HOLD E beside the bar, not on your head under it.)
  local hint=art(reel,'Hint',28,8);hint.frame.Position=UDim2.fromOffset(W+74,18+H/2)
  -- Your luck, as the clovers merge at the end (over the rock).
  local luck=art(track,'Luck',72,9)
  -- The reveal under it once it has landed: the modifier's name as word art
  -- with its motion graphics (ModMotion, a layer behind and one in front), a
  -- small tag over it, its odds under it.
  -- (ModMotion shakes the reveal about its own place: it sits still in a
  -- holder, and the holder follows the rock.)
  local revealAt=Instance.new('Frame');revealAt.Name='RevealAt';revealAt.BackgroundTransparency=1;revealAt.Size=UDim2.fromOffset(0,0);revealAt.Parent=track
  local roll=Instance.new('Frame');roll.Name='Reveal';roll.BackgroundTransparency=1;roll.AnchorPoint=Vector2.new(.5,0)
  roll.Size=UDim2.fromOffset(RW,170);roll.Visible=false;roll.Parent=revealAt
  local back=Instance.new('Frame');back.Name='Behind';back.BackgroundTransparency=1;back.Size=UDim2.fromScale(1,1);back.ZIndex=1;back.Parent=roll
  local tag=art(roll,'Tag',24,6);tag.frame.Position=UDim2.fromOffset(RW/2,14)
  local name=art(roll,'Title',60,6);name.frame.Position=UDim2.fromOffset(RW/2,66)
  local oddsHolder=Instance.new('Frame');oddsHolder.Name='OddsLine';oddsHolder.BackgroundTransparency=1;oddsHolder.AnchorPoint=Vector2.new(.5,.5)
  oddsHolder.Position=UDim2.fromOffset(RW/2,124);oddsHolder.Size=UDim2.fromOffset(RW,42);oddsHolder.ZIndex=6;oddsHolder.Parent=roll
  local odds=word(F,oddsHolder,'Odds','',32,WHITE);odds.ZIndex=6;odds.Visible=false
  local front=Instance.new('Frame');front.Name='InFront';front.BackgroundTransparency=1;front.Size=UDim2.fromScale(1,1);front.ZIndex=9;front.Parent=roll
  -- (Sized to the window: a small one gets a smaller UI.)
  local scale=Instance.new('UIScale');scale.Name='Fit';scale.Parent=gui
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  self.gameGui={gui=gui,prompt=prompt,key=key,keyScale=keyScale,keyLetter=keyLetter,pullArt=pullArt,track=track,stars=stars,marks=marks,reel=reel,revealAt=revealAt,
   call=call,hint=hint,luck=luck,bar=bar,trackBar=trackBar,edge=edge,zone=zone,mark=mark,roll=roll,back=back,
   front=front,tag=tag,name=name,odds=odds,oddsHolder=oddsHolder,scale=scale,arts=arts}
  return self.gameGui
 end

------------------------------------------------------------ clovers
 -- A place in the row for clover k: the row re-centres round it (the others
 -- slide over), and it waits, unseen, for its clover to fly in.
 function GV:gameCloverSlot(g,k)
  local ui=self.gameGui
  g.slots=g.slots or {}
  local slot=Instance.new('Frame');slot.Name='Clover'..k;slot.BackgroundTransparency=1;slot.AnchorPoint=Vector2.new(.5,0)
  slot.Size=UDim2.fromOffset(SW,SW+34);slot.Parent=ui.stars
  local c=cloverOf(slot,SW-6,6)
  c.holder.Position=UDim2.fromOffset(SW/2,SW/2)
  c.scale.Scale=0
  cloverPaint(c)
  g.slots[k]={slot=slot,holder=c.holder,scale=c.scale,clover=c}
  local n=0
  for i in pairs(g.slots) do n=math.max(n,i) end
  for i,sl in pairs(g.slots) do
   local x=math.floor((i-.5)*SW-n*SW/2+.5)
   if i==k then sl.slot.Position=UDim2.fromOffset(x,0)
   else TweenService:Create(sl.slot,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=UDim2.fromOffset(x,0)}):Play() end
  end
  return g.slots[k]
 end
 -- A clover lit in the row: in (or turned to) its colour, with a pop.
 function GV:gameStarPaint(s,color,rainbow)
  cloverPaint(s.clover,color,rainbow)
  s.scale.Scale=1.9
  TweenService:Create(s.scale,TweenInfo.new(.42,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 end
 -- Little squares thrown out of a point on screen (gui space), fading.
 function GV:gameBurst(at,color,n,spread)
  if self:reduced() then return end
  local ui=self.gameGui
  for i=1,n do
   local f=Instance.new('Frame');f.Name='Bit';f.BorderSizePixel=0;f.BackgroundColor3=color;f.AnchorPoint=Vector2.new(.5,.5);f.ZIndex=9
   local s=math.random(6,11);f.Size=UDim2.fromOffset(s,s);f.Position=UDim2.fromOffset(at.X,at.Y);f.Rotation=math.random(0,90);f.Parent=ui.gui
   local a=i/n*math.pi*2+math.random()*.6
   local to=at+Vector2.new(math.cos(a),math.sin(a))*(spread or 46)*(.6+.7*math.random())
   TweenService:Create(f,TweenInfo.new(.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
    {Position=UDim2.fromOffset(to.X,to.Y),Size=UDim2.fromOffset(2,2),BackgroundTransparency=1,Rotation=f.Rotation+160}):Play()
   game:GetService('Debris'):AddItem(f,.55)
  end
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

 -- The HUD steps aside while you are focused (all you see is you, your
 -- drones and the rock) and comes back after. Only screens that were showing
 -- are hidden, and only those still hidden are shown again.
 local KEEP={GeodePull=true,PullFocus=true,TouchGui=true,Freecam=true,BubbleChat=true,Chat=true,PlayerList=true}
 function GV:gameHud(hide)
  local me=Players.LocalPlayer
  local holder=me and me:FindFirstChildOfClass('PlayerGui')
  if hide then
   if self.hudHidden or not holder then return end
   self.hudHidden={}
   for _,gui in ipairs(holder:GetChildren()) do
    if gui:IsA('ScreenGui') and gui.Enabled and not KEEP[gui.Name] then gui.Enabled=false;table.insert(self.hudHidden,gui) end
   end
  else
   for _,gui in ipairs(self.hudHidden or {}) do if gui.Parent and not gui.Enabled then gui.Enabled=true end end
   self.hudHidden=nil
  end
 end

 function GV:gameStart(rec)
  if self.game or not rec or not rec.part.Parent then return end
  local me=Players.LocalPlayer
  self:gameUI();self:gameInput()
  if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='start'}) end
  local clock=os.clock()
  local held=UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  local cam=workspace.CurrentCamera
  self.game={rec=rec,phase='play',round=1,progress=0,strain=0,hand=0,handV=0,spot=.62,spotV=0,aim=.62,retargetAt=0,
   given=0,filled=0,qs={},pending={},flyers={},givers={},marks={},revealed=0,starMax=0,roundIn=0,roundTime=0,startAt=clock,
   holding=held,held=held,shake=0,buzz=0,kickY=0,kickV=0,slow=1,fov0=cam and cam.FieldOfView or 70,kickFov=0}
  if me then me:SetAttribute('MA_Reeling',true) end
  -- The modifiers you had rolled before this pull (a first one shows NEW).
  self.game.seen=me and tonumber(me:GetAttribute('MA_ModsSeen')) or 0
  local ui=self.gameGui
  ui.prompt.Visible=false
  for _,a in ipairs(ui.arts) do a:clear() end
  Motion.clear()
  ui.roll.Visible=false
  for _,c in ipairs(ui.stars:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  for _,c in ipairs(ui.marks:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  ui.stars.Visible=true
  -- Focused: you, your drones and the rock (PullFocus).
  self:focusBegin()
  -- "HOLD E" under the bar until you grip.
  local grip=keyName(true)
  ui.hint:set(grip=='' and 'HOLD' or ('HOLD '..grip),function(i,n) return (grip~='' and i>n-#grip) and GO or PALE end,{wave=3.5,stagger=.04})
  ui.hint:show(clock+.45,'drop')
  ui.markGreen=nil;ui.edge.Color=INK
  -- (The bar comes in with the scene, after the moment of black.)
  ui.track.Visible=true;ui.reel.Visible=false
  self.game.reelAt=clock+.42
  self:gameHud(true)
  if self.ctx.audio then
   self.ctx.audio:play('geode_windup',rec.part.Position,{level=.6,pitch=.9})
   -- (Everything else going dark.)
   self.ctx.audio:play('jav_whoosh',nil,{level=.55,pitch=.45})
  end
 end
 -- One word under the bar at a time, in, then gone.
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
 -- Everything the pull put up comes down: the focus, the slow moment, the
 -- camera, the HUD.
 function GV:gameEnd()
  self:gameRumble(0,0)
  local me=Players.LocalPlayer
  if me then me:SetAttribute('MA_Reeling',nil) end
  local g=self.game
  local cam=workspace.CurrentCamera
  if cam and g then
   if g.cam then cam.CameraType=Enum.CameraType.Custom end
   if g.fov0 then cam.FieldOfView=g.fov0 end
  end
  if g then
   for _,fl in ipairs(g.flyers) do fl.clover.holder:Destroy() end
   local rec=g.rec
   if rec.sparkle then rec.sparkle.TimeScale=1 end
   if rec.dust then rec.dust.TimeScale=1 end
  end
  self.timeScale=1
  self:focusEnd()
  self:gameHud(false)
  self.game=nil
  Motion.clear()
  local ui=self.gameGui
  if ui then
   ui.track.Visible=false;ui.reel.Visible=false;ui.roll.Visible=false
   for _,c in ipairs(ui.marks:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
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

 ------------------------------------------------------------ giving clovers
 -- A drone's grapple bit (GeodeRope:grappleHit): if a clover is waiting, it
 -- is this drone's to give.
 function GV:gameStarHit(rec,droneId)
  local g=self.game
  if not g or g.rec~=rec or #g.pending==0 then return end
  self:gameStarGive(g,table.remove(g.pending,1),droneId)
 end
 -- The clover given: the drone (or the rock, if no drone brought it) and the
 -- rock flash; the drone keeps a clover over it and its glowing frame from
 -- now on; a clover flies from it to its place in the row, which re-centres
 -- round it.
 function GV:gameStarGive(g,p,droneId)
  local clock=os.clock()
  local cam=workspace.CurrentCamera
  local ui=self.gameGui
  local c=droneId and (self.crew[droneId] or self.waiting[droneId])
  local rock=g.rec.frame and g.rec.frame.Position or g.rec.part.Position
  local from=(c and c.from) or rock
  if droneId then
   g.givers[droneId]=true
   self:focusFlash('d'..droneId)
   if not g.marks[droneId] then
    local mark=cloverOf(ui.marks,42,4)
    cloverPaint(mark)
    mark.scale.Scale=.2
    TweenService:Create(mark.scale,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
    g.marks[droneId]=mark
   end
  end
  self:focusFlash('rock')
  self:kick(g.rec,.1,.18)
  if g.rec.sparkle and not self:reduced() then g.rec.sparkle:Emit(14) end
  local sc=ui.scale.Scale
  local v=cam and cam:WorldToScreenPoint(from)
  local a=(v and v.Z>0) and Vector2.new(v.X,v.Y)/sc or (g.anchor or Vector2.new(300,200))
  self:gameCloverSlot(g,p.k)
  local fly=cloverOf(ui.gui,42,10)
  cloverPaint(fly)
  fly.holder.Position=UDim2.fromOffset(a.X,a.Y)
  table.insert(g.flyers,{clover=fly,from=a,at=clock,k=p.k})
  if self.ctx.audio then
   self.ctx.audio:play('flag_swish',nil,{level=.35,pitch=1.7})
   self.ctx.audio:play('crystal_release_tink',from,{level=.5,pitch=1.5})
  end
 end
 -- The row laid out again (after the merge took the clovers to its middle).
 function GV:gameRowLayout(g)
  local n=0
  for i in pairs(g.slots or {}) do n=math.max(n,i) end
  for i,sl in pairs(g.slots or {}) do
   sl.slot.Position=UDim2.fromOffset(math.floor((i-.5)*SW-n*SW/2+.5),0)
   sl.scale.Scale=1;sl.holder.Rotation=0
  end
 end
 -- Your luck from this pull: each clover's (2 for a clean round, else 1 to
 -- 1.5 by how much of it you held in the green: the same luck its modifier
 -- was rolled with on the server), multiplied together.
 function GV:gameLuck(g)
  local total=1
  for k=1,g.given do
   local q=g.qs[k] or 0
   total*=q>=T.PERFECT and 2 or 1+q*.5
  end
  return total
 end
 local function luckText(x)
  if x<10 then return string.format('%.1fx LUCK',x) end
  return string.format('%dx LUCK',math.floor(x+.5))
 end
 -- The last pull (owner: "time should slow down to show all the luck icons
 -- merging into text that says like 100x luck then it pulses through the
 -- air"): the clovers spin in to the middle of the row and shrink into one
 -- point; out of it your luck slams in (gameLuckBeat pulses it out).
 function GV:gameMerge(g,clock)
  local ui=self.gameGui
  local tween=TweenInfo.new(T.MERGE_IN,Enum.EasingStyle.Back,Enum.EasingDirection.In)
  for _,sl in pairs(g.slots or {}) do
   TweenService:Create(sl.slot,tween,{Position=UDim2.fromOffset(0,0)}):Play()
   TweenService:Create(sl.scale,tween,{Scale=.2}):Play()
   TweenService:Create(sl.holder,tween,{Rotation=360}):Play()
  end
  g.luckX=self:gameLuck(g)
  if self.ctx.audio then self.ctx.audio:play('geode_windup',nil,{level=.6,pitch=1.4});self.ctx.audio:play('jav_whoosh',nil,{level=.6,pitch=.7}) end
 end
 -- A beat of your luck: the first time it slams in (the row gone), then it
 -- pulses: a swell, a square ring rushing out across the screen, the grey
 -- world washing green, a thump.
 function GV:gameLuckBeat(g,clock,i)
  local ui=self.gameGui
  local x=g.luckX or 1
  if i==1 then
   ui.stars.Visible=false
   ui.luck:set(luckText(x),x>=16 and LUCK or LEAF[2],{rainbow=x>=16,glint=.9,wave=4,stagger=.04})
   ui.luck:show(clock,'slam')
   local sc=ui.scale.Scale
   local f=ui.luck.frame
   self:gameBurst((f.AbsolutePosition+f.AbsoluteSize*.5)/sc,LEAF[2],14,90)
  end
  pop(ui.luck.frame,i==1 and 1.6 or 1.3,.3)
  -- The ring: a square outline growing from the word past the screen's edge.
  if not self:reduced() then
   local ring=Instance.new('Frame');ring.Name='LuckPulse';ring.BackgroundTransparency=1;ring.AnchorPoint=Vector2.new(.5,.5)
   local sc=ui.scale.Scale
   local f=ui.luck.frame
   local at=(f.AbsolutePosition+f.AbsoluteSize*.5)/sc
   local side=math.max(f.AbsoluteSize.X,f.AbsoluteSize.Y)/sc
   ring.Position=UDim2.fromOffset(at.X,at.Y);ring.Size=UDim2.fromOffset(side,side);ring.Rotation=0;ring.ZIndex=8;ring.Parent=ui.gui
   local stroke=Instance.new('UIStroke');stroke.Color=(g.luckX or 1)>=16 and LUCK or LEAF[2];stroke.Thickness=6;stroke.LineJoinMode=Enum.LineJoinMode.Round;stroke.Parent=ring
   do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(.26,0);c.Parent=ring end
   local grow=TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
   TweenService:Create(ring,grow,{Size=UDim2.fromOffset(side*4.5,side*4.5),Rotation=i%2==0 and 12 or -12}):Play()
   TweenService:Create(stroke,grow,{Transparency=1,Thickness=2}):Play()
   game:GetService('Debris'):AddItem(ring,.75)
  end
  self:focusPulse(i==1 and .6 or .4)
  g.shake=math.max(g.shake or 0,i==1 and .6 or .35);g.buzz=math.max(g.buzz or 0,.6)
  local audio=self.ctx.audio
  if audio then
   if i==1 then audio:play('upgrade',nil,{level=.7,pitch=1.1});audio:play('gem_reveal',nil,{level=.8,pitch=1.2}) end
   audio:play('pack_land',nil,{level=.7,pitch=.9+.1*i})
  end
 end
 -- It reaches its place in the row: it pops in green, little squares fly
 -- off it, a chime climbing with each one.
 function GV:gameStarLand(g,k,at)
  local s=g.slots and g.slots[k]
  if s then self:gameStarPaint(s) end
  g.filled+=1
  self:gameBurst(at,LEAF[2],8,52)
  g.kickV+=120;g.buzz=math.max(g.buzz or 0,.45);g.shake=math.max(g.shake or 0,.25)
  local audio=self.ctx.audio
  if audio then
   audio:play('crystal_release_tink',nil,{level=.8,pitch=1+.09*k})
   audio:play('parcel_latch',nil,{level=.5,pitch=1.3+.05*k})
  end
  -- Every drone has given one: the row shimmers.
  if g.starMax>0 and g.filled>=g.starMax and g.slots then
   for i,slot in pairs(g.slots) do
    task.delay(.07*i,function()
     if slot.holder.Parent then slot.scale.Scale=1.45;TweenService:Create(slot.scale,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play() end
    end)
   end
   if audio then audio:play('upgrade',nil,{level=.6,pitch=1.15}) end
  end
 end
 -- The clovers over your drones, on screen over each one that has given.
 function GV:gameMarks(g,cam,sc)
  for id,mark in pairs(g.marks) do
   local c=self.crew[id] or self.waiting[id]
   local at=c and c.from
   local v=at and cam:WorldToScreenPoint(at+Vector3.yAxis*2.6)
   if v and v.Z>0 then
    mark.holder.Visible=true
    mark.holder.Position=UDim2.fromOffset(math.floor(v.X/sc+.5),math.floor(v.Y/sc+.5))
   else mark.holder.Visible=false end
  end
 end

 ------------------------------------------------------------ the reveal
 -- One modifier lands on the landed rock (its look: GeodeLook, for everyone;
 -- this is your screen): its star takes its colour with its tile under it,
 -- its name comes in under the rock with its motion graphics, a NEW (green)
 -- or LUCKY x2 (gold) tag over it, "1 in N" counting up under it.
 function GV:gameReveal(g,k,bit,oneIn,luck,clock)
  local ui=self.gameGui
  local m=Mods.BY_BIT[bit]
  if not ui or not m then return end
  local audio=self.ctx.audio
  local s=g.slots and g.slots[k]
  if s then
   self:gameStarPaint(s,Mods.color(m),m.fx=='prism')
   local tile=ModFX.tile(s.slot,m,30);tile.AnchorPoint=Vector2.new(.5,0);tile.Position=UDim2.fromOffset(SW/2,SW+2);tile.ZIndex=6
   pop(tile,1.9,.4)
   local sc=ui.scale.Scale
   self:gameBurst((s.holder.AbsolutePosition+s.holder.AbsoluteSize*.5)/sc,Mods.color(m),10,60)
  end
  ui.roll.Visible=true
  ui.name:set(string.upper(m.name),Mods.color(m),{rainbow=m.fx=='prism',glint=m.fx=='flawless' and .7 or 1.4,stagger=m.fx=='heavy' and .045 or .03})
  ui.name:show(clock,Motion.ENTRANCE[m.fx] or 'slam')
  Motion.start(m,ui.roll,ui.name,ui.back,ui.front,clock,self:reduced())
  local new=not bit32.btest(g.seen or 0,bit)
  g.seen=bit32.bor(g.seen or 0,bit)
  local lucky=(luck or 1)>=1.95
  if new or lucky then
   local cut=new and 3 or 0
   local text=(new and 'NEW' or '')..((new and lucky) and '   ' or '')..(lucky and 'LUCKY x2' or '')
   ui.tag:set(text,function(i) return i<=cut and GO or LUCK end,{wave=5,stagger=.03}):show(clock+.12,'drop')
  else ui.tag:hide(clock) end
  ui.odds.Visible=false;ui.odds.TextTransparency=0
  local oddsInk=ui.odds:FindFirstChild('Ink');if oddsInk then oddsInk.Transparency=0 end
  g.count={at=clock+.22,T=math.clamp(.25+.1*math.log10(math.max(1,oneIn)),.25,.6),oneIn=oneIn}
  if audio then
   if new then audio:play('upgrade',nil,{level=.5,pitch=1.2}) end
   audio:play('pack_land',nil,{level=.9,pitch=1.1})
   audio:play('gem_reveal',nil,{level=.6+math.min(.4,oneIn/200),pitch=1.15-math.min(.3,oneIn/400)})
  end
  g.shake=math.max(g.shake or 0,.45);g.buzz=math.max(g.buzz or 0,.5)
  if oneIn>=25 then self:gameWash(Mods.color(m),math.clamp(.12+.07*math.log10(oneIn),.18,.42)) end
 end
 -- The final word (owner: "then the final ui should show the stars and all
 -- the modifiers"): the last modifier lifts away and under the row of stars
 -- (each in its modifier's colour, its tile under it) the ore's name comes
 -- in lit in its colour, its total "1 in N" counting up under it. It holds
 -- a moment after it has become the ore, then the world comes back.
 function GV:gameFinal(g,clock)
  local ui=self.gameGui
  local rec=g.rec
  g.final=clock
  ui.tag:hide(clock)
  Motion.clear()
  ui.roll.Visible=true
  local ore=rec.part.Parent and rec.part:GetAttribute('Ore') or 'Ore'
  -- (The item loop: a geode holds a source, and its name is the final word.)
  local source=rec.part.Parent and rec.part:GetAttribute('SourceName')
  local sourceColor=rec.part.Parent and rec.part:GetAttribute('SourceColor')
  if type(source)=='string' then ore=source end
  ui.name:set(string.upper(ore),typeof(sourceColor)=='Color3' and type(source)=='string' and sourceColor or rec.color or WHITE,{glint=1.1,stagger=.04})
  ui.name:show(clock,'slam')
  local total=rec.part.Parent and tonumber(rec.part:GetAttribute('OreOdds')) or 1
  if type(source)=='string' then total=1 end
  ui.odds.Visible=false;ui.odds.TextTransparency=0
  local oddsInk=ui.odds:FindFirstChild('Ink');if oddsInk then oddsInk.Transparency=0 end
  if total>1 then g.count={at=clock+.3,T=math.clamp(.35+.12*math.log10(total),.35,.8),oneIn=total} end
  -- (The row shimmers once more.)
  for i,slot in pairs(g.slots or {}) do
   task.delay(.05*i,function()
    if slot.holder.Parent then slot.scale.Scale=1.35;TweenService:Create(slot.scale,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play() end
   end)
  end
  local audio=self.ctx.audio
  if audio then audio:play('pack_land',nil,{level=.8,pitch=.9});audio:play('gem_reveal',nil,{level=.8,pitch=1}) end
  g.shake=math.max(g.shake or 0,.5);g.buzz=math.max(g.buzz or 0,.5)
 end
 -- The odds counting up, their colour climbing through the tiers, then a pop.
 function GV:gameCount(g,clock)
  local c=g.count
  if not c or clock<c.at then return end
  local F=self.ctx.flat
  local ui=self.gameGui
  local v=clamp01((clock-c.at)/c.T)
  local shown=v>=1 and c.oneIn or math.max(1,math.floor(1+(c.oneIn-1)*(1-(1-v)^3)+.5))
  if shown~=c.shown then
   c.shown=shown
   ui.odds.Visible=true;ui.odds.Text=Mods.oddsText(shown)
   local color,rainbow=Mods.tierColor(shown)
   if F then if rainbow then F.rainbow(ui.odds) else F.shine(ui.odds,color) end else ui.odds.TextColor3=color end
   if v<1 and self.ctx.audio then self.ctx.audio:play('sale_credit',nil,{level=.45,pitch=1.1+.7*v}) end
  end
  if v>=1 then
   g.count=nil
   pop(ui.oddsHolder,1.6,.4)
   if self.ctx.audio then self.ctx.audio:play('sale_confirm',nil,{level=.6,pitch=1.2}) end
  end
 end

 ------------------------------------------------------------ in focus
 -- What is drawn in focus (PullFocus), asked for every frame: you, the rock
 -- until it flies, and your drones on its rope or waiting to give their
 -- clover (with their glowing frame once they have).
 function GV:gameScene(g,clock)
  local me=Players.LocalPlayer
  if me and me.Character then self:focusShow('me',me.Character) end
  local rec=g.rec
  if rec.model and rec.model.Parent and (rec.part:GetAttribute('FlyAt') or 0)==0 then self:focusShow('rock',rec.model) end
  for id,c in pairs(self.crew) do
   if c.rec==rec and c.view and clock-(c.seen or 0)<.4 then self:focusShow('d'..id,c.view,g.givers[id]==true) end
  end
  for id,w in pairs(self.waiting) do
   if w.rec==rec and w.view and clock-(w.seen or 0)<.4 and not (self.crew[id] and clock-(self.crew[id].seen or 0)<.4) then
    self:focusShow('d'..id,w.view,g.givers[id]==true)
   end
  end
 end

 ------------------------------------------------------------ the camera
 -- Scriptable while you pull: behind you and up, looking down the line to
 -- the geode, so on screen it sits above you. It follows the rock up as it
 -- flies, falls back a little with you, and once it has landed eases round
 -- to frame it (you to one side) for its reveal; then back to where it was.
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
  -- (It became the ore and its part is gone: hold the last frame.)
  if not part.Parent and g.lastCF and not g.out then cam.CFrame=g.lastCF;return false end
  local flyAt=part.Parent and part:GetAttribute('FlyAt') or 0
  local landAt=part.Parent and part:GetAttribute('LandAt') or 0
  local to=part.Parent and part:GetAttribute('FlyTo')
  local flying=flyAt>0 and typeof(to)=='Vector3'
  local drawn=rec.frame and rec.frame.Position or part.Position
  local rock=flying and to or drawn
  local P=root.Position
  local away=flat(P-rock)
  local d=away.Magnitude>1 and away.Unit or -flat(root.CFrame.LookVector).Unit
  local span=math.clamp(away.Magnitude,6,40)
  -- (Low and close enough that you stand just under the reel, the geode
  -- further up the screen beyond you.)
  -- (A little higher and looking further toward the rock than over your
  -- shoulder: the rock sits well up the screen from you, with room for the
  -- bar between, even when you stand close to it.)
  local eye=P+d*(9+span*.2)+Vector3.yAxis*(6.5+span*.14)
  local target=flying and serverNow<landAt and drawn or rock
  local look=P:Lerp(Vector3.new(target.X,math.max(target.Y,P.Y-6),target.Z),flying and .45 or .5)+Vector3.yAxis*.6
  -- As it flies you fall on your behind, and the camera falls back with
  -- you a little, easing up again as you stand.
  if flyAt>0 and not self:reduced() then
   local t=serverNow-flyAt
   local k=t<=0 and 0 or (t<.35 and ease(t/.35) or 1-ease((t-1.05)/.6))
   if k>0 then
    eye+=d*T.FALL_BACK*k-Vector3.yAxis*T.FALL_DOWN*k
    look+=Vector3.yAxis*T.FALL_DOWN*.8*k
   end
  end
  -- Landed: round to frame the rock for its reveal, you to one side.
  if flying and landAt>0 and serverNow>=landAt then
   -- (From your side of it and up, turned about 50 degrees off the line to
   -- you, so you stand small to one side and its words under it are clear
   -- of you; whichever side has a clear view of the rock, chosen once.)
   local w=ease((serverNow-landAt)/1.1)
   local rr=rec.r*(rec.scale or 1)
   local side=Vector3.new(-d.Z,0,d.X)
   local reach=12+rr*2.6
   if not g.revealSide then
    g.revealSide=1
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    local skip={self.folder}
    if me.Character then table.insert(skip,me.Character) end
    local nodes=workspace:FindFirstChild('GemNodes');if nodes then table.insert(skip,nodes) end
    params.FilterDescendantsInstances=skip
    for _,sign in ipairs({1,-1}) do
     local round=(d*.64+side*sign*.77).Unit
     local from=to+Vector3.yAxis*rr*.3
     local hit=workspace:Raycast(from,round*reach+Vector3.yAxis*(4.5+rr),params)
     if not hit then g.revealSide=sign;break end
    end
   end
   local round=(d*.64+side*g.revealSide*.77).Unit
   local eyeR=to+round*reach+Vector3.yAxis*(4.5+rr)
   local lookR=to+Vector3.yAxis*(rr*.2)
   eye=eye:Lerp(eyeR,w);look=look:Lerp(lookR,w)
  end
  local cf=CFrame.lookAt(eye,look)
  -- A kick on every star, the yank and the landing (slowed in the slow moment).
  g.shake=math.max(0,(g.shake or 0)-(clock-(g.shakeClock or clock))*(g.slow or 1));g.shakeClock=clock
  if g.shake>0 and not self:reduced() then
   local t=(self.tclock or clock)*40;local a=g.shake*.6
   cf*=CFrame.Angles(math.noise(t,.3)*a*.05,math.noise(.7,t)*a*.05,math.noise(t,1.9)*a*.03)
  end
  -- The slow moment pushes in; the yank kicks out.
  local fov=g.fov0-T.FOV_SLOW*clamp01((1-(g.slow or 1))/(1-T.SLOW))+(g.kickFov or 0)
  if g.out then
   local home=CFrame.lookAt(P+g.cam.offset,P+g.cam.offset+g.cam.look)
   local u=ease((clock-g.out)/T.CAMERA_OUT)
   cam.CFrame=g.outFrom:Lerp(home,u)
   cam.FieldOfView=g.fov0+(fov-g.fov0)*(1-u)
   return u>=1
  end
  local u=ease((clock-g.cam.at)/T.CAMERA_IN)
  g.camFrame=g.cam.from:Lerp(cf,u)
  cam.CFrame=g.camFrame
  cam.FieldOfView=fov
  g.lastCF=g.camFrame
  return false
 end

 ------------------------------------------------------------ the frame
 -- Where the rock is on screen (gui space): its middle, top and foot, eased.
 function GV:gameTrack(g,ui,cam,dt,sc)
  local rec=g.rec;local part=rec.part
  local flying=(part:GetAttribute('FlyAt') or 0)>0
  local at=(flying or not part.Parent) and (rec.frame and rec.frame.Position or part.Position) or part.Position
  local r=rec.r*(rec.scale or 1)
  local mid=cam:WorldToScreenPoint(at)
  if mid.Z<=0 then return end
  local top=cam:WorldToScreenPoint(at+Vector3.yAxis*(r*Nodes.SHELL.UP*1.08+.3))
  local foot=cam:WorldToScreenPoint(at-Vector3.yAxis*(r*.95))
  local want=Vector3.new(mid.X/sc,top.Y/sc,foot.Y/sc)
  g.anchor3=g.anchor3 and g.anchor3:Lerp(want,math.min(1,dt*14)) or want
  local a=g.anchor3
  g.anchor=Vector2.new(a.X,(a.Y+a.Z)/2)
  local size=ui.gui.AbsoluteSize/sc
  local x=math.clamp(a.X,W/2+16,math.max(W/2+16,size.X-W/2-16))
  ui.track.Position=UDim2.fromOffset(math.floor(x+.5),0)
  ui.stars.Position=UDim2.fromOffset(0,math.floor(math.max(a.Y-4,SW+40)+.5))
  ui.luck.frame.Position=UDim2.fromOffset(0,math.floor(math.max(a.Y-4,SW+40)-34-SW*.5+.5))
  -- (PERFECT just over the clovers, the reward it is about.)
  ui.call.frame.Position=UDim2.fromOffset(0,math.floor(math.max(a.Y-4,SW+40)-SW-60+.5))
  -- The bar: just under the rock (kept on screen).
  ui.reel.Position=UDim2.fromOffset(0,math.floor(math.min(a.Z+4,size.Y-H-120)+.5))
  ui.revealAt.Position=UDim2.fromOffset(0,math.floor(math.min(a.Z+2,size.Y-170)+.5))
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
   if ready and cam then
    local sc=math.clamp(cam.ViewportSize.Y/860,.62,1.1)
    ui.scale.Scale=sc
    -- (Under the rock while it is on screen, so your eyes are already there.)
    local at=rec.frame and rec.frame.Position or part.Position
    local foot,on=cam:WorldToScreenPoint(at-Vector3.yAxis*rec.r*.95)
    local size=ui.gui.AbsoluteSize/sc
    if on and foot.Z>0 then
     ui.prompt.Position=UDim2.fromOffset(math.clamp(foot.X/sc,140,math.max(140,size.X-140)),math.clamp(foot.Y/sc+16,40,math.max(40,size.Y-180)))
    else
     ui.prompt.Position=UDim2.new(.5,0,1,-192)
    end
    -- The key breathes while it waits.
    if not still and clock-(ui.promptAt or clock)>.45 then ui.keyScale.Scale=1+.05*math.sin(clock*6) end
   end
   return
  end
  local ui=self.gameGui
  local sc=cam and math.clamp(cam.ViewportSize.Y/860,.62,1.1) or 1
  ui.scale.Scale=sc
  local rec=g.rec;local part=rec.part
  local audio=self.ctx.audio
  local alive=part.Parent~=nil
  local flyAt=alive and (part:GetAttribute('FlyAt') or 0) or 0
  local landAt=alive and (part:GetAttribute('LandAt') or 0) or 0
  local chargeAt=alive and (part:GetAttribute('ChargeAt') or 0) or 0
  -- The rope went (it snapped, the chunk went) before it flew: just stop.
  if g.phase~='finale' and (not alive or (part:GetAttribute('RopedBy') or 0)==0) and flyAt==0 then
   g.phase='finale';g.finaleAt=clock;g.aborted=true
  end
  -- (The server ended it while you were still at it: a pull left too long.)
  if chargeAt>0 and g.phase~='finale' then g.phase='finale';g.finaleAt=clock;g.fail=part:GetAttribute('Failed')==true end
  -- How many clovers this pull can give (one a drone; never shown: the row
  -- only grows as they come).
  local starMax=alive and (part:GetAttribute('StarMax') or 0) or 0
  if starMax>0 then g.starMax=starMax end
  local counted=alive and (part:GetAttribute('Stars') or 0) or 0
  local crew=0
  for _,c in pairs(self.crew) do if c.rec==rec and c.seen and clock-c.seen<.4 then crew+=1 end end
  if g.reelAt and clock>=g.reelAt and g.phase=='play' then g.reelAt=nil;ui.reel.Visible=true;pop(ui.reel,.4,.4) end
  if g.phase=='play' then
   -- How much of the dial is green (wider with each drone on the rope,
   -- narrower each clover).
   local width=math.max(T.ZONE_MIN,T.ZONE+T.ZONE_CREW*crew-T.ZONE_ROUND*(g.round-1))
   local half=width*.5
   -- (Studio test hooks, LocalPlayer attributes: GeodeAutoPlay = clovers to
   -- play for cleanly before letting go, so a recording runs a whole pull;
   -- GeodeAutoFail = clovers to play for cleanly before playing badly (your
   -- clover kept out of the green), so a recording shows the line giving.)
   local auto=RunService:IsStudio() and tonumber(Players.LocalPlayer:GetAttribute('GeodeAutoPlay'))
   local bad=RunService:IsStudio() and tonumber(Players.LocalPlayer:GetAttribute('GeodeAutoFail'))
   -- (Since Dec 6 a pull ends when its time is up, so auto play keeps
   -- tugging after its clovers.)
   if bad and g.given>=bad then g.holding=g.hand>=g.spot
   elseif auto and g.given>=auto then g.holding=(g.spot-g.hand)-.28*g.handV>0
   elseif auto or bad then g.holding=(g.spot-g.hand)-.28*g.handV>0 and g.given<(auto or bad) end
   -- Your needle: round while you hold, back when you let go (it bounces
   -- off the ends).
   g.handV+=(g.holding and T.PUSH or -T.FALL)*dt
   g.hand+=g.handV*dt
   if g.hand<0 then g.hand=0;g.handV=-g.handV*T.BOUNCE elseif g.hand>1 then g.hand=1;g.handV=-g.handV*T.BOUNCE end
   -- The green: where the rock gives, wandering in jerks as it fights.
   if clock>=g.retargetAt then
    local rnd=Random.new()
    local jerk=rnd:NextNumber()<.22
    g.aim=math.clamp(jerk and (g.spot<.5 and rnd:NextNumber(.65,.95) or rnd:NextNumber(.05,.35)) or g.spot+rnd:NextNumber(-.3,.3),half,1-half)
    g.retargetAt=clock+rnd:NextNumber(T.STEP[1],T.STEP[2])/(1+T.ROUND*(g.round-1))
   end
   local spring=T.SPRING*(1+T.ROUND*(g.round-1))
   g.spotV+=((g.aim-g.spot)*spring-g.spotV*T.DAMP)*dt
   g.spot=math.clamp(g.spot+g.spotV*dt,half,1-half)
   local inZone=math.abs(g.hand-g.spot)<=half
   g.roundTime+=dt
   if inZone then
    g.roundIn+=dt
    g.progress=math.min(1,g.progress+T.FILL*(1+T.FILL_CREW*crew)*dt)
    g.strain=math.max(0,g.strain-T.EASE*dt)
   else
    g.progress=math.max(0,g.progress-T.DRAIN*dt)
    g.strain=math.min(1,g.strain+T.STRAIN*(1+T.STRAIN_ROUND*(g.round-1))*dt)
   end
   -- The bar: the green bright while your clover is in it, a flash as one
   -- is given; the bar's edge reddening and the bar shaking with the
   -- strain. Your clover slides along it, green and growing in the green,
   -- pale out of it, trembling past half strain.
   local flash=math.max(0,1-(clock-(g.flashAt or -10))/.4)
   ui.zone.Size=UDim2.fromOffset(math.floor(width*W+.5),H);ui.zone.Position=UDim2.fromOffset(math.floor((g.spot-half)*W+.5),0)
   ui.zone.BackgroundTransparency=(inZone or flash>0) and 0 or .3
   ui.edge.Color=INK:Lerp(STRAIN,math.clamp((g.strain-.3)*1.2,0,.8))
   local tremble=(not still and g.strain>.5) and (g.strain-.5)*10 or 0
   ui.mark.holder.Position=UDim2.fromOffset(math.floor(g.hand*W+math.noise(clock*30,.5)*tremble+.5),math.floor(H/2+math.noise(.5,clock*31)*tremble*.5+.5))
   -- (It grows while it is in the green; given, it stands full a moment.)
   local k=g.progress
   ui.mark.scale.Scale=math.max(.72+.43*k+(inZone and .05*math.sin(clock*14) or 0),1.3*flash)
   g.slip=still and 0 or math.max(0,g.strain-.35)*7
   if g.held or g.given>0 then ui.hint:hide(clock) end
   -- The reel's sound: a ratchet click for every bit the clover grows,
   -- climbing toward it; a catch as your clover comes back into the green
   -- and a swish as it slips out; the line creaks as the strain bites,
   -- harder each step.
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
   -- The heaves: while your clover is in the green, you and your drones
   -- haul on the line together on a beat (GeodeRope: your pose, your feet,
   -- the drones, the rope pulled straight and shivering), the grey world
   -- washes green a moment (PullFocus), the rock jolts, the line creaks.
   g.inZone=inZone
   if inZone and clock-(g.pulseAt or -10)>=T.PULSE then
    g.pulseAt=clock;g.drift=(g.drift or 0)+T.DRIFT
    self:focusPulse(.22)
    self:kick(rec,.05,.08)
    g.buzz=math.max(g.buzz or 0,.3)
    if audio then audio:play('flag_charge',nil,{level=.3,pitch=1.05+.15*math.random()});audio:play('rock_clack',nil,{level=.2,pitch=.65}) end
    -- (Each tug knocks random bits of the shell off: the server counts it
    -- and every client throws the same bits, GemNodeView tugChip.)
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='tug'}) end
   end
   g.steady=(inZone and g.holding) and .06+.14*g.progress or 0
   -- (Every clover in, the bar stays full and you keep tugging until the
   -- pull's time is up: the server ends it, owner Dec 6.)
   local room=g.given<math.max(1,g.starMax or 1)
   if g.progress>=1 and room then
    -- A star: the server counts it (and rolls its modifier, unseen); one
    -- of your drones brings it in (gameStarHit). No pause: straight on.
    local q=g.roundTime>0 and g.roundIn/g.roundTime or 0
    g.given+=1
    g.qs[g.given]=q
    table.insert(g.pending,{k=g.given,at=clock})
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='star',q=q}) end
    g.sentAt=clock
    if q>=T.PERFECT then
     self:gameCall(clock,'PERFECT',LUCK,{rainbow=true,stagger=.03},.9)
     if audio then audio:play('parcel_latch',nil,{level=.6,pitch=1.5}) end
    end
    g.flashAt=clock
    g.kickV+=160
    g.round+=1;g.progress=0;g.roundIn=0;g.roundTime=0;g.lastProgress=0;g.tickAcc=0;g.wasIn=nil
   elseif g.strain>=1 then
    -- The line gives: it ends early, with the stars it has.
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish',fail=true}) end
    g.phase='finale';g.finaleAt=clock;g.fail=true
   end
  elseif g.phase=='done' then
   -- Every star given: once the server has counted them all, the charge.
   if counted>=g.given or clock-g.doneAt>2 then
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
    g.phase='finale';g.finaleAt=clock
   end
  end
  -- The heave's shape now (GeodeRope reads these): how far into a heave,
  -- the line's shiver, and how much the rock is dragging you (out of the
  -- green). The line is taut while you are in the green.
  do
   local live=g.phase=='play' or g.phase=='done'
   local pt=clock-(g.pulseAt or -10)
   g.heaveE=live and heaveAt(pt) or 0
   g.shiver=live and math.max(0,1-pt/.4) or 0
   g.pullTaut=(g.phase=='play' and g.inZone==true) or g.phase=='done'
   local dragged=(g.phase=='play' and g.inZone==false) and 1 or 0
   g.slackK=(g.slackK or 0)+(dragged-(g.slackK or 0))*math.min(1,dt*5)
  end
  -- A star the server has not counted yet (too soon after the last) is sent again.
  if g.phase~='finale' and g.given>counted and clock-(g.sentAt or 0)>=T.RESEND and self.ctx.net then
   g.sentAt=clock
   self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='star',q=g.qs[counted+1] or 0})
  end
  -- A star no grapple has brought in: from the rock itself (no drone free,
  -- or none close enough).
  for i=#g.pending,1,-1 do
   if clock-g.pending[i].at>=T.STAR_LATE then self:gameStarGive(g,table.remove(g.pending,i),nil) end
  end
  -- Stars on their way to the row.
  for i=#g.flyers,1,-1 do
   local fl=g.flyers[i]
   local u=clamp01((clock-fl.at)/.42)
   local slot=g.slots and g.slots[fl.k]
   local b=slot and (slot.slot.AbsolutePosition+Vector2.new(slot.slot.AbsoluteSize.X*.5,SW*.5*sc))/sc or fl.from
   local mid=(fl.from+b)*.5+Vector2.new(0,-110)
   local e=u*u
   local p=fl.from:Lerp(mid,e):Lerp(mid:Lerp(b,e),e)
   fl.clover.holder.Position=UDim2.fromOffset(math.floor(p.X+.5),math.floor(p.Y+.5));fl.clover.scale.Scale=1+.5*u;fl.clover.holder.Rotation=(1-u)*320
   if u>=1 then fl.clover.holder:Destroy();table.remove(g.flyers,i);self:gameStarLand(g,fl.k,b) end
  end
  -- The end: every clover in, the charge and the yank; the line gave, the
  -- strain, the slide, the slow moment and the yank (GeodeRope poses you;
  -- this is time, sound and the camera).
  local slow=1
  g.deep=0
  if chargeAt>0 and flyAt==0 then
   local hold=part:GetAttribute('ChargeFor') or Nodes.ROPE.CHARGE
   local failed=part:GetAttribute('Failed')==true
   local t=serverNow-chargeAt
   if not failed then
    -- Every clover in: time slows while they merge into your luck, which
    -- then pulses out; back to speed for the yank.
    if t>.1 and t<hold-.45 and part:GetAttribute('Quick')~=true then slow=T.MERGE_SLOW end
    -- (A geode that holds a formula, Quick: no luck merge, just the yank.)
    if t>=.15 and not g.merged and part:GetAttribute('Quick')~=true then g.merged=clock;self:gameMerge(g,clock) end
    if g.merged then
     for i,beat in ipairs(T.BEATS) do
      if not (g.beatsDone or {})[i] and clock-g.merged>=beat then
       g.beatsDone=g.beatsDone or {};g.beatsDone[i]=true
       self:gameLuckBeat(g,clock,i)
      end
     end
    end
   end
   if failed then
    if not g.strained then
     g.strained=true;g.shake=math.max(g.shake or 0,.9);g.buzz=1
     if audio then audio:play('flag_charge',nil,{level=.9,pitch=.6});audio:play('geode_crack',nil,{level=.8,pitch=.55}) end
    end
    if t>.3 and t<hold-.22 then
     slow=T.SLOW;g.deep=.14
     if not g.slowed then
      g.slowed=true
      if audio then audio:play('jav_whoosh',nil,{level=.9,pitch=.4});audio:play('geode_windup',nil,{level=.7,pitch=.5}) end
     end
    end
   end
   if t>=hold-.2 and not g.yanked then
    g.yanked=true;g.shake=math.max(g.shake or 0,1.3);g.kickFov=T.FOV_KICK;g.buzz=1
    -- (The world floods back with the yank; your luck flies off with it.)
    self:focusEnd()
    if self.gameGui then self.gameGui.luck:hide(clock) end
    if audio then audio:play('claw_snap',nil,{level=1,pitch=.75});audio:play('flag_swish',nil,{level=.9,pitch=1.3}) end
   end
  end
  if still then slow=1 end
  g.slow=g.slow+(slow-g.slow)*math.min(1,dt*(slow<1 and 6 or 16))
  self.timeScale=g.slow
  if rec.sparkle then rec.sparkle.TimeScale=g.slow end
  if rec.dust then rec.dust.TimeScale=g.slow end
  g.kickFov=(g.kickFov or 0)*math.exp(-dt*5)
  -- The bar jolts down and springs back (a star, the geode caught again)
  -- and shakes while it slips.
  local step=math.min(dt,1/30)
  g.kickV+=(-g.kickY*420-g.kickV*20)*step;g.kickY+=g.kickV*step
  local slip=g.phase=='play' and (g.slip or 0) or (g.phase=='finale' and g.fail and clock-g.finaleAt<.45 and 9 or 0)
  ui.bar.Position=UDim2.fromOffset(math.floor(math.noise(clock*31,.5)*slip+.5),18+math.floor((still and 0 or g.kickY)+math.noise(.5,clock*29)*slip*.5+.5))
  -- How hard the geode is fighting, for its shake (GemNodeView).
  rec.localTension=(g.phase=='play' or g.phase=='done') and g.progress or (g.phase=='finale' and 1 or .25)
  -- Rumble: the steady hum only while you work the reel; buzzes decay.
  g.buzz=math.max(0,(g.buzz or 0)-dt*2.5)
  self:gameRumble(g.phase=='play' and (g.steady or 0) or 0,g.buzz)
  local up=false
  if g.phase=='finale' then
   rec.localTension=nil
   if ui.reel.Visible and clock-g.finaleAt>(g.fail and .45 or .2) then ui.reel.Visible=false;ui.hint:clear();ui.call:clear() end
   -- In the air the stars step aside for the rock's own show; landed, they
   -- come back over it and its modifiers land one by one.
   local airborne=flyAt>0 and serverNow<landAt
   if airborne and ui.stars.Visible then ui.stars.Visible=false end
   if flyAt>0 and serverNow>=landAt and not ui.stars.Visible then ui.stars.Visible=true;self:gameRowLayout(g);pop(ui.stars,1.4,.4) end
   if flyAt>0 and landAt>0 and serverNow>=landAt then
    local bits=Mods.parse(part:GetAttribute('Mods'))
    local odds=Mods.parse(part:GetAttribute('ModOdds'))
    local lucks=Mods.parse(part:GetAttribute('ModLuck'))
    for k=g.revealed+1,#bits do
     if serverNow<landAt+Nodes.revealAt(k) then break end
     g.revealed=k
     self:gameReveal(g,k,bits[k],odds[k] or 1,lucks[k] or 1,clock)
    end
    -- Every modifier in: the final word.
    -- (A formula geode, Quick: its name is the final word, once it has burst.)
    if not g.final and g.revealed>=#bits and serverNow>=landAt+(#bits>0 and Nodes.revealAt(#bits)+.85 or .3) and part:GetAttribute('Quick')~=true then self:gameFinal(g,clock) end
   end
   self:gameCount(g,clock)
   -- Back to the world a moment after it has become the ore (the final word
   -- held over it), or at once if the pull fell through.
   if not g.swapAt and (not alive or (part:GetAttribute('BrokenAt') or 0)>0) then g.swapAt=clock end
   -- (A formula: its name at once, no flight and no reveal.)
   if not g.final and alive and (part:GetAttribute('BrokenAt') or 0)>0 and type(part:GetAttribute('SourceName'))=='string' then
    ui.stars.Visible=true;self:gameFinal(g,clock)
   end
   up=g.aborted or (g.swapAt and clock-g.swapAt>=1.6) or clock-g.finaleAt>30
  end
  if up and not g.out then
   g.out=clock;g.outFrom=workspace.CurrentCamera.CFrame
   self:focusEnd()
   ui.track.Visible=false;ui.roll.Visible=false
   Motion.clear()
  end
  if flyAt>0 and not g.landShook and serverNow>=(landAt>0 and landAt or 1e18) then g.landShook=true;g.shake=1.4;g.shakeClock=clock;g.buzz=1 end
  if cam and ui.track.Visible then self:gameTrack(g,ui,cam,dt,sc) end
  if self.focus and not self.focus.outAt then self:gameScene(g,clock) end
  -- (The clovers over the drones go with the focus.)
  ui.marks.Visible=self.focus~=nil and not self.focus.outAt
  if cam and ui.marks.Visible then self:gameMarks(g,cam,sc) end
  if self:gameCamera(g,clock,serverNow) then self:gameEnd() end
 end
end
