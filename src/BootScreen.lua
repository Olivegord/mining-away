-- Loading and title screen (owner, Nov 25: "get this feeling like a real
-- game, such as loading screen etc"). Bundled as Interface.Boot (the client
-- bundle has no room for another top-level local).
--
-- Reworked (owner, Nov 27: "rework the loading screen. after it is done, i
-- still see stuff going on in the bg??? also remove the tv static loader.
-- instead the text should be bigger and have mesh gradient elements in
-- rectangles"):
-- 1. Loading: one flat cover, nothing moving behind it. The name is set
--    large; under it the loader fills as the six real steps (world, assets,
--    character, save, ground, client ready) finish, never a timer. (Nov 27
--    it was bone with mesh rectangles; Dec 6 see "Third look" below.) The ground step waits until the world has stopped building: the
--    area round you and the hub streamed in, the dig field's chunks round
--    you built (DigCubeView sets MA_GroundPending) and no burst of new parts
--    for a second. Only then does the screen lift.
-- 2. Title: the screen lifts off the live world, the camera slowly circles
--    the hub, the name rises, PLAY waits (click, tap, Enter, Space or A).
-- 3. Play: the camera flies down behind your character into the normal
--    game view, the HUD comes back and the controls are handed over.
--
-- Third look (owner, Dec 6: "rework the loading screen to fit thenew ui";
-- the same day, "overall MOST main ui in the game needs to have the
-- patterned dot effect"). The new UI is one strong colour, the halftone
-- dots in from the sides, heavy white words with an ink outline and a drop,
-- and few boxes. So: the cover is one sky blue (Flat.vivid) with the dots
-- in from both edges and a shade toward its foot; the name is words, not
-- rectangles (DRONE white, REVOLUTION gold, both inked with a drop); the
-- six step rectangles are one chunky bar (ink edge, a green fill under the
-- depth stack) with the step's words and a percent over it; the tip is
-- white inked words at the foot. The steps, the wait for a quiet world,
-- the title and the fly-in are as they were.
--
-- Fourth look (owner, Dec 8: "fix the loading screen and make it look
-- better. the main menu is horrible and looks ai generated"). What read as
-- generated: a saturated full-screen colour, a giant outlined title dead in
-- the middle, joke status lines and a percent, a 3D button floating alone.
-- Now it is the game's own soft kit and its cozy identity, laid out in one
-- left column like a printed page:
-- 1. Loading: a warm paper cover (the paper mesh, still), the name in two
--    calm lines of ink, a thin line under it that fills as the real steps
--    finish, and one of your grey drone cubes (with its little mint light)
--    rolling along it to the end. Plain words for the step, a tip at the
--    foot, faint dots at the right edge. Nothing else moves.
-- 2. Title: the paper lifts off the live world (the camera circling the
--    hub as before); the name stays where it was, and a soft glass card
--    comes up behind it with PLAY (the mint main button of the shops and
--    the bay) and the key to press. It reads at any hour of the day.
-- 3. Play: the card and the name fade as the camera flies in, as before.
--
-- While it holds the screen it sets the LocalPlayer attribute MA_TitleUp
-- (WeatherView waits with its announcement). MA_SkipTitle on the
-- LocalPlayer, or SkipTitle on the MiningAway folder, starts play as soon as
-- loading is done (agent tests set the first: tools/studio_play.py).
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local ContentProvider=game:GetService('ContentProvider')
local StarterGui=game:GetService('StarterGui')

local B={}
-- Drawn on a 1920x1080 canvas on the 8 px grid, scaled to fit the screen.
local W,H=1920,1080
local BONE=Color3.fromRGB(246,244,243)
local SOOT=Color3.fromRGB(78,73,72)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold) -- (Soft, Dec 7)
local BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local INK=Color3.fromRGB(24,22,30)
local WHITE=Color3.new(1,1,1)
local STEPS={'world','assets','character','profile','ground','ready'}
-- (Plain words, Dec 8: what it is doing, not a joke.)
local STATUS={world='Joining the server',assets='Loading the art',character='Loading your character',profile='Loading your save',ground='Building the ground',ready='Starting up'}
-- One left column (canvas px): the name, the line under it, the card round
-- both on the title.
local X0=176 -- the column's left edge
local COL=680 -- its width: the name and the loading line
local CARD_COL=470 -- the card's inside: the name ("Revolution" is ~450 wide) and PLAY with its key, no empty room (Dec 8 look)
local BRAND_TOP=356 -- the name's first line
local BRAND_SIZE=112 -- its words
local LEAD=100 -- from the first line to the second
local LINE_Y=BRAND_TOP+LEAD+BRAND_SIZE+64 -- the loading line
local CUBE=30 -- the drone cube rolling along it
local PAD=56 -- the card round the column
local PLAY_Y=BRAND_TOP+LEAD+BRAND_SIZE+56 -- PLAY's top
local PLAY_W,PLAY_H=272,84
local PAPER=Color3.fromRGB(244,241,236)
local DRONE_GREY=Color3.fromRGB(150,152,160) -- the drones are plain grey cubes
local MINT=Color3.fromRGB(110,226,190)
local QUIET=40 -- new parts in half a second that still count as a quiet world
local MAX_WAIT=25 -- seconds: lift anyway, whatever is still missing
-- (Dec 8: only what is true in the game now; the weather is calm.)
local TIPS={
 'Press M to mute everything.',
 'Deeper rock is worth more. More Power in the shops digs another layer.',
 'Your drones break the rock. Your vacuum collects it.',
 'Rubble stays where it falls until you vacuum it up.',
 'Drones nap when their battery runs out, then wake and get back to work.',
 'Deeper colour in the ground is tougher rock, and it pays more.',
 'Rope a geode and pull it out for a formula and a burst of dust.',
 'A full bag sells at the counter.',
}
-- Screen guis the title hides while it holds the screen.
local HIDE={MiningAwayHUD=true,WeatherHUD=true,TouchGui=true}
local CORE={Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.Health,Enum.CoreGuiType.EmotesMenu}

local state=nil

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function easeInOut(t) t=math.clamp(t,0,1);return t<.5 and 4*t*t*t or 1-(-2*t+2)^3/2 end
-- A label over its parent's mesh. Roblox draws text at most 100 px, so a
-- bigger word is drawn at 100 and scaled up (UIScale) about its middle.
local function text(parent,name,font,size,color,props)
 local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.FontFace=font;t.TextColor3=color;t.Text=''
 t.Size=UDim2.fromScale(1,1);t.ZIndex=(parent:IsA('GuiObject') and parent.ZIndex or 1)+2
 for k,v in pairs(props or {}) do t[k]=v end
 if size>100 then
  local k=size/100
  t.TextSize=100;t.Size=UDim2.fromOffset(t.Size.X.Offset/k,t.Size.Y.Offset/k)
  local up=Instance.new('UIScale');up.Scale=k;up.Parent=t
 else t.TextSize=size end
 t.Parent=parent
 return t
end
local function say(labels,words)
 if labels.said==words then return end
 labels.said=words
 for _,t in ipairs(labels) do t.Text=words end
end
local function list(...)
 local out={}
 for i=1,select('#',...) do local o=select(i,...);if o then table.insert(out,o) end end
 return out
end
-- 0 shown, 1 gone: each object's own transparency, from where it rests
-- (REST: the dots and the shade are part see-through when shown).
local REST=setmetatable({},{__mode='k'})
local function fade(objects,a)
 for _,o in ipairs(objects) do
  local v=1-(1-(REST[o] or 0))*(1-a)
  if o:IsA('CanvasGroup') then o.GroupTransparency=v
  elseif o:IsA('ImageLabel') then o.ImageTransparency=v
  elseif o:IsA('TextLabel') then o.TextTransparency=v
  else o.BackgroundTransparency=v end
 end
end


-- The first gameplay view for a character at `position` facing `lookAt`:
-- high and steep, so the hub and the field sit below it. Built the way
-- Roblox's Classic camera draws (the subject 1.5 up the root, 28 studs back
-- along the look), so the fly-in lands on the frame play starts from; the
-- hand-off then eases onto whatever the camera module actually draws.
function B.viewFor(position: Vector3,lookAt: Vector3): CFrame?
 local delta=Vector3.new(lookAt.X-position.X,0,lookAt.Z-position.Z)
 if delta.Magnitude<=1 then return nil end
 local dir=(delta.Unit*24-Vector3.yAxis*20).Unit
 return CFrame.lookAlong(position+Vector3.yAxis*1.5-dir*28,dir)
end

function B.holding(): boolean
 return state~=nil and state.phase~='done'
end

function B.mark(step: string)
 if state and not state.done[step] then state.done[step]=os.clock() end
end

function B.attachAudio(audio)
 if state then state.audio=audio end
end

local function play(name,level)
 if state and state.audio then pcall(function() state.audio:play(name,nil,{level=level or 1}) end) end
end

local function build(pg)
 local flat=Shops and Shops.Flat
 local ink=flat and flat.INK or INK
 local muted=flat and flat.MUTED or Color3.fromRGB(140,136,131)
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 -- The paper over everything while loading, still: the paper mesh in a
 -- warm off-white, faint halftone dots in from the right edge.
 local cover=Instance.new('Frame');cover.Name='Cover';cover.Size=UDim2.fromScale(1,1);cover.BorderSizePixel=0
 cover.BackgroundColor3=PAPER;cover.ClipsDescendants=true;cover.Parent=gui
 local coverParts={cover}
 local dots={}
 if flat then
  table.insert(coverParts,flat.vivid(cover,PAPER,true))
  local d=Instance.new('ImageLabel');d.Name='Halftone';d.BackgroundTransparency=1;d.Image=flat.PATTERN.halftone;d.ScaleType=Enum.ScaleType.Tile
  d.AnchorPoint=Vector2.new(1,0);d.Position=UDim2.fromScale(1,0);d.Size=UDim2.new(.24,0,1,0);d.TileSize=UDim2.fromOffset(360,360)
  d.Rotation=180;d.ImageColor3=PAPER:Lerp(ink,.18);d.ImageTransparency=.82;d.Active=false;d.Parent=cover
  REST[d]=.82;table.insert(dots,d);table.insert(coverParts,d)
 end
 local canvas=Instance.new('Frame');canvas.Name='Canvas';canvas.AnchorPoint=Vector2.new(.5,.5);canvas.Position=UDim2.fromScale(.5,.5)
 canvas.Size=UDim2.fromOffset(W,H);canvas.BackgroundTransparency=1;canvas.ZIndex=2;canvas.Parent=gui
 local fit=Instance.new('UIScale');fit.Parent=canvas
 -- The card (title only): soft glass with a hairline round the name and
 -- PLAY, so both read over the world at noon or midnight. A CanvasGroup:
 -- it, its line and PLAY's whole stack fade as one.
 local menu=Instance.new('CanvasGroup');menu.Name='Menu';menu.Position=UDim2.fromOffset(X0-PAD,BRAND_TOP-PAD)
 menu.Size=UDim2.fromOffset(CARD_COL+PAD*2,PLAY_Y+PLAY_H+PAD-(BRAND_TOP-PAD));menu.BackgroundTransparency=1;menu.GroupTransparency=1
 menu.ZIndex=2;menu.Visible=false;menu.Parent=canvas
 local menuScale=Instance.new('UIScale');menuScale.Parent=menu
 local card=Instance.new('Frame');card.Name='Card';card.Size=UDim2.fromScale(1,1);card.BorderSizePixel=0
 card.BackgroundColor3=flat and flat.GLASS or BONE;card.BackgroundTransparency=.14;card.ZIndex=2;card.Parent=menu
 if flat then flat.round(card,32);flat.hairline(card,flat.LINE,ink,.8) end
 -- The name: two calm lines of ink, left in the column. No outline, no box.
 local brand=Instance.new('Frame');brand.Name='Brand';brand.Position=UDim2.fromOffset(X0,BRAND_TOP)
 brand.Size=UDim2.fromOffset(COL,LEAD+BRAND_SIZE);brand.BackgroundTransparency=1;brand.ZIndex=4;brand.Parent=canvas
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local brandParts={}
 for i,word in ipairs({'Drone','Revolution'}) do
  local t=text(brand,word,HEAVY,BRAND_SIZE,ink,{Text=word,Position=UDim2.fromOffset(0,(i-1)*LEAD),Size=UDim2.fromOffset(COL,BRAND_SIZE),
   TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
  table.insert(brandParts,t)
 end
 -- The loader: a thin line that fills with ink as the steps finish, a grey
 -- drone cube rolling along it, and the step in plain grey words under it.
 local loader=Instance.new('Frame');loader.Name='Loader';loader.Position=UDim2.fromOffset(X0,LINE_Y)
 loader.Size=UDim2.fromOffset(COL,80);loader.BackgroundTransparency=1;loader.ZIndex=3;loader.Parent=canvas
 local loading={}
 local function pill(o) local c=Instance.new('UICorner');c.Name='Round';c.CornerRadius=UDim.new(1,0);c.Parent=o end
 local track=Instance.new('Frame');track.Name='Track';track.Position=UDim2.fromOffset(0,CUBE+6);track.Size=UDim2.fromOffset(COL,4)
 track.BackgroundColor3=ink;track.BackgroundTransparency=.86;track.BorderSizePixel=0;track.ZIndex=3;track.Parent=loader
 pill(track);REST[track]=.86
 local fill=Instance.new('Frame');fill.Name='Fill';fill.Size=UDim2.fromOffset(0,4);fill.BackgroundColor3=ink;fill.BorderSizePixel=0
 fill.ZIndex=4;fill.Parent=track
 pill(fill)
 local cube=Instance.new('Frame');cube.Name='Drone';cube.AnchorPoint=Vector2.new(.5,.5);cube.Size=UDim2.fromOffset(CUBE,CUBE)
 cube.BackgroundColor3=DRONE_GREY;cube.BorderSizePixel=0;cube.ZIndex=5;cube.Parent=loader
 do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,7);c.Parent=cube end
 local light=Instance.new('Frame');light.Name='Light';light.AnchorPoint=Vector2.new(.5,.5);light.Position=UDim2.fromScale(.7,.32)
 light.Size=UDim2.fromOffset(7,7);light.BackgroundColor3=MINT;light.BorderSizePixel=0;light.ZIndex=6;light.Parent=cube
 pill(light)
 local status=text(loader,'Status',BOLD,22,muted,{Position=UDim2.fromOffset(0,CUBE+24),Size=UDim2.fromOffset(COL,30),TextXAlignment=Enum.TextXAlignment.Left})
 for _,o in ipairs({track,fill,cube,light,status}) do table.insert(loading,o) end
 local tipHold=Instance.new('Frame');tipHold.Name='Tip';tipHold.AnchorPoint=Vector2.new(0,1);tipHold.Position=UDim2.fromOffset(X0,H-88)
 tipHold.Size=UDim2.fromOffset(900,64);tipHold.BackgroundTransparency=1;tipHold.ZIndex=2;tipHold.Parent=canvas
 local tip=text(tipHold,'Words',BOLD,22,muted,{Size=UDim2.fromOffset(900,64),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Bottom})
 table.insert(loading,tip)
 -- PLAY: the kit's main button (Flat.button: a mint mesh pill wearing the
 -- soft depth stack), and the key to press beside it in grey.
 local button,playLabel
 local playAt=UDim2.fromOffset(PAD,PLAY_Y-(BRAND_TOP-PAD))
 if flat then
  local b=flat.button(menu,{text='Play',size=UDim2.fromOffset(PLAY_W,PLAY_H),pos=playAt,mesh='mint',textColor=flat.ON_MESH.mint,textSize=34,font=HEAVY,radius='pill'})
  button=b.root;playLabel=b.label
 else
  button=Instance.new('TextButton');button.Size=UDim2.fromOffset(PLAY_W,PLAY_H);button.Position=playAt;button.BackgroundColor3=MINT
  button.AutoButtonColor=false;button.Text='';button.Parent=menu
  playLabel=text(button,'Word',HEAVY,34,INK,{Text='Play'})
 end
 button.Name='Play'
 local press=Instance.new('UIScale');press.Parent=button
 local hint=text(menu,'Hint',BOLD,22,muted,{Position=UDim2.fromOffset(PAD+PLAY_W+28,PLAY_Y-(BRAND_TOP-PAD)),Size=UDim2.fromOffset(CARD_COL-PLAY_W-28,PLAY_H),
  TextXAlignment=Enum.TextXAlignment.Left})
 gui.Parent=pg
 return {gui=gui,cover=cover,coverParts=coverParts,dots=dots,fit=fit,brand=brand,brandScale=brandScale,brandParts=brandParts,
  loader=loader,fill=fill,cube=cube,loading=loading,status=status,tip=tip,tipHold=tipHold,menu=menu,menuScale=menuScale,
  button=button,press=press,hint=hint,playLabel=playLabel}
end

-- Hide (true) or restore (false) the game's own screens while the title is up.
local function holdGuis(pg,hold)
 if hold then
  state.hidden={}
  local function check(g)
   if g:IsA('ScreenGui') and HIDE[g.Name] and g.Enabled and state and state.phase~='done' then g.Enabled=false;state.hidden[g]=true end
  end
  for _,g in ipairs(pg:GetChildren()) do check(g) end
  state.guiWatch=pg.ChildAdded:Connect(function(g) task.defer(check,g) end)
  state.core={}
  for _,kind in ipairs(CORE) do
   local ok,on=pcall(StarterGui.GetCoreGuiEnabled,StarterGui,kind)
   if ok and on then state.core[kind]=true;pcall(StarterGui.SetCoreGuiEnabled,StarterGui,kind,false) end
  end
 else
  if state.guiWatch then state.guiWatch:Disconnect();state.guiWatch=nil end
  for g in pairs(state.hidden or {}) do if g.Parent then g.Enabled=true end end
  for kind in pairs(state.core or {}) do pcall(StarterGui.SetCoreGuiEnabled,StarterGui,kind,true) end
 end
end

local function controls(enabled)
 task.spawn(function()
  local player=Players.LocalPlayer
  local scripts=player:WaitForChild('PlayerScripts',5)
  local module=scripts and scripts:WaitForChild('PlayerModule',5)
  if not module then return end
  local ok,list=pcall(function() return require(module):GetControls() end)
  if ok and list then pcall(function() if enabled then list:Enable() else list:Disable() end end) end
 end)
end

local function orbitCenter(world)
 local spawn=world and world:GetAttribute('StarterSpawn')
 local look=world and world:GetAttribute('StarterLookAt')
 if typeof(spawn)=='Vector3' and typeof(look)=='Vector3' then return spawn:Lerp(look,.5) end
 if typeof(spawn)=='Vector3' then return spawn end
 return Vector3.zero
end

-- The ground step (owner, Nov 27: "after it is done, i still see stuff going
-- on in the bg"): the world round you and round the hub the title circles
-- has streamed in, the dig field has built its chunks round you, and no
-- burst of new parts has come in for a second. Ten seconds after the
-- stream request it counts as done anyway (a busy server never goes quiet).
local function ground(s,now,player,world,root)
 if root and not s.streamAsked then
  s.streamAsked=true
  local at,center=root.Position,orbitCenter(world)
  task.spawn(function()
   pcall(player.RequestStreamAroundAsync,player,at,10)
   pcall(player.RequestStreamAroundAsync,player,center,10)
   if state==s then s.streamed=os.clock();s.quiet=0 end
  end)
 end
 if now>=(s.windowAt or 0) then
  s.windowAt=now+.5
  s.quiet=s.added<=QUIET and s.quiet+.5 or 0
  s.added=0
 end
 local pending=player:GetAttribute('MA_GroundPending')
 local field=(type(pending)=='number' and pending<=0) or (s.done.ready~=nil and now-s.done.ready>4)
 if s.streamed and ((s.quiet>=1 and field) or now-s.streamed>10) then
  B.mark('ground')
  if s.addedWatch then s.addedWatch:Disconnect();s.addedWatch=nil end
 end
end

local function startPlay()
 if not state or state.phase~='title' then return end
 state.phase='flying';state.flyAt=os.clock()
 state.flyFrom=workspace.CurrentCamera and workspace.CurrentCamera.CFrame
 play('click',1.2);play('upgrade',.7)
end

-- The camera goes back to Roblox's Custom camera, zoomed out at the
-- fly-in's distance; the player's own zoom takes over after.
local function handOff(camera,player,humanoid)
 camera.CameraType=Enum.CameraType.Custom
 if humanoid then camera.CameraSubject=humanoid end
 local minimum=player.CameraMinZoomDistance
 if minimum<28 then
  player.CameraMinZoomDistance=28
  task.delay(.25,function() if player.CameraMinZoomDistance==28 then player.CameraMinZoomDistance=minimum end end)
 end
end
local function release()
 local s=state
 if not s or s.phase=='done' then return end
 s.phase='done'
 local player=Players.LocalPlayer
 local camera=workspace.CurrentCamera
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 -- (After a normal landing the camera module already has it; this is for
 -- an early release.)
 if camera and not s.landAt then
  handOff(camera,player,humanoid)
  if s.flyTo then camera.CFrame=s.flyTo end
 end
 RunService:UnbindFromRenderStep('MiningAwayBoot')
 if s.input then s.input:Disconnect() end
 if s.addedWatch then s.addedWatch:Disconnect();s.addedWatch=nil end
 holdGuis(nil,false)
 controls(true)
 player:SetAttribute('MA_TitleUp',false)
 s.ui.gui:Destroy()
end

local function step(dt)
 local s=state
 if not s or s.phase=='done' then return end
 local ui=s.ui
 local now=os.clock()
 local age=now-s.at
 local player=Players.LocalPlayer
 local world=workspace:FindFirstChild('MiningAway')
 -- Steps the boot can see for itself.
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 if root then B.mark('character') end
 local raw=player:GetAttribute('MA_Profile')
 if type(raw)=='string' and raw~='' then B.mark('profile') end
 if world then B.mark('world') end
 if not s.done.ground then ground(s,now,player,world,root) end
 local size=ui.gui.AbsoluteSize
 if size.X>0 and size.Y>0 then
  ui.fit.Scale=math.min(size.X/W,size.Y/H)
  -- (The cover's dots: square tiles a quarter of the screen wide.)
  if ui.dotsFor~=size.X then
   ui.dotsFor=size.X
   local w=math.max(120,math.floor(size.X*.24))
   for _,d in ipairs(ui.dots) do d.Size=UDim2.new(0,w,1,0);d.TileSize=UDim2.fromOffset(w,w) end
  end
 end
 local done,pending=0,nil
 for _,name in ipairs(STEPS) do if s.done[name] then done+=1 elseif not pending then pending=name end end
 local camera=workspace.CurrentCamera
 if s.phase=='loading' then
  -- The shown fill eases toward the steps done and creeps a little into the
  -- next step, so the bar is always visibly moving.
  local target=done/#STEPS
  s.shown+=(target-s.shown)*math.min(1,dt*5)+dt*.02
  s.shown=math.min(s.shown,target<1 and target+.05 or 1)
  ui.fill.Size=UDim2.fromOffset(math.floor(COL*s.shown+.5),4)
  -- The drone cube rolls along the line to where it has filled: a quarter
  -- turn for every side it rolls over, its middle riding up on a corner.
  local x=math.clamp(COL*s.shown,CUBE*.5,COL-CUBE*.5)
  local turn=(x-CUBE*.5)/CUBE*90
  local a=math.rad(turn%90)
  ui.cube.Position=UDim2.fromOffset(x,CUBE+6-CUBE*.5*(math.cos(a)+math.sin(a)))
  ui.cube.Rotation=turn
  ui.status.Text=pending and STATUS[pending] or 'Ready'
  -- (The name settles in over the first half second.)
  if age<.6 then ui.brandScale.Scale=.97+.03*ease(age/.5) end
  -- Every step done (or MAX_WAIT, whatever is still missing) and at least
  -- a beat on screen: lift the screen.
  if (done==#STEPS and age>1.1 and s.shown>.97) or age>MAX_WAIT then
   s.phase='title';s.titleAt=now
   local skip=player:GetAttribute('MA_SkipTitle')==true or (world and world:GetAttribute('SkipTitle')==true)
   s.orbitStart=now
   if skip then startPlay() end
  end
 end
 if s.phase=='title' or s.phase=='flying' then
  local t=now-(s.titleAt or now)
  local lift=ease(t/.9)
  fade(ui.coverParts,lift)
  fade(ui.loading,lift)
  ui.loader.Visible=lift<1;ui.tipHold.Visible=lift<1
  -- (The name stays where it was: the card comes up round it.)
  if s.phase=='title' then
   if player:GetAttribute('MA_SkipTitle')==true then startPlay() end
   local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
   local gamepad=UIS:GetLastInputType().Name:match('^Gamepad')~=nil
   ui.menu.Visible=true
   local pop=ease((t-.3)/.6)
   ui.menu.GroupTransparency=1-pop
   ui.menu.Position=UDim2.fromOffset(X0-PAD,BRAND_TOP-PAD+math.floor(14*(1-pop)+.5))
   -- Pointed at, PLAY lifts a little.
   ui.button.Position=UDim2.fromOffset(PAD,PLAY_Y-(BRAND_TOP-PAD)-(s.hover and 3 or 0))
   ui.press.Scale=.96+.04*pop
   ui.hint.Text=touch and 'Tap to play' or gamepad and 'Press A' or 'Press Enter'
  end
  -- The camera circles the hub, slowly, high enough to see the field.
  if camera then
   if not s.landAt and camera.CameraType~=Enum.CameraType.Scriptable then camera.CameraType=Enum.CameraType.Scriptable end
   local center=orbitCenter(world)
   local angle=(now-(s.orbitStart or now))*(2*math.pi/110)+.6
   local orbit=CFrame.lookAt(center+Vector3.new(math.cos(angle)*78,38,math.sin(angle)*78),center+Vector3.yAxis*4)
   if s.phase=='title' then camera.CFrame=orbit
   else
    -- Fly down behind your character into the first game view.
    local k=easeInOut((now-s.flyAt)/1.35)
    if s.landAt then
     -- (Owner, Nov 25: "the intro camera cframe has a huge jump at the
     -- end": the flight ended on a frame the Custom camera never draws; it
     -- keeps only the look and puts the camera back by its own zoom, a few
     -- studs off, the next frame.) Landed: the camera module has drawn this
     -- frame from our look (it runs before this step); ease from the
     -- flight's last frame onto exactly what it drew, then let go.
     local u=easeInOut((now-s.landAt)/.35)
     camera.CFrame=s.flyTo:Lerp(camera.CFrame,u)
     if u>=1 then release();return end
    else
     local look=world and world:GetAttribute('StarterLookAt')
     local goal=root and typeof(look)=='Vector3' and B.viewFor(root.Position,look)
      or (root and CFrame.lookAt(root.Position+Vector3.new(0,20,20),root.Position)) or orbit
     s.flyTo=goal
     local from=s.flyFrom or orbit
     camera.CFrame=from:Lerp(goal,k)
     if k>=1 then s.landAt=now;handOff(camera,player,character and character:FindFirstChildOfClass('Humanoid')) end
    end
    -- The name and the card go as the camera leaves; PLAY stays pressed.
    -- (Owner, Dec 6: "the drone revolution start button stays there; it
    -- should go away after you click": the card is a CanvasGroup, so PLAY,
    -- its stack and the line round the card fade out together.)
    local out=ease((now-s.flyAt)/.6)
    fade(ui.brandParts,out)
    ui.menu.GroupTransparency=math.max(ui.menu.GroupTransparency,out)
    ui.press.Scale=.95
    if out>=1 then ui.brand.Visible=false;ui.menu.Visible=false end
    -- (and whatever the camera does, the screen never outstays the flight)
    if now-s.flyAt>3 and not s.landAt then release();return end
   end
  end
 end
 -- A new tip every few seconds while it is up.
 if now>=(s.tipAt or 0) then
  s.tipAt=now+5.5;s.tip=(s.tip or math.random(#TIPS))%#TIPS+1
  ui.tip.Text=TIPS[s.tip]
 end
end

-- Start the boot screen now (before anything else on the client).
function B.begin()
 if state then return end
 local player=Players.LocalPlayer
 local pg=player:WaitForChild('PlayerGui')
 state={phase='loading',at=os.clock(),done={},shown=0,added=0,quiet=0}
 state.ui=build(pg)
 player:SetAttribute('MA_TitleUp',true)
 holdGuis(pg,true)
 controls(false)
 -- New parts arriving (streaming, chunks building): the ground step waits
 -- for a quiet second.
 state.addedWatch=workspace.DescendantAdded:Connect(function(o)
  local s=state
  if s and o:IsA('BasePart') then s.added+=1 end
 end)
 local ui=state.ui
 ui.button.Activated:Connect(startPlay)
 ui.button.MouseButton1Down:Connect(function() if state then state.hover=false end end)
 ui.button.MouseEnter:Connect(function() if state then state.hover=true end end)
 ui.button.MouseLeave:Connect(function() if state then state.hover=false end end)
 state.input=UIS.InputBegan:Connect(function(input)
  if not state or state.phase~='title' then return end
  local key=input.KeyCode
  if key==Enum.KeyCode.Return or key==Enum.KeyCode.KeypadEnter or key==Enum.KeyCode.Space
   or key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.ButtonStart then startPlay() end
 end)
 -- After the camera module and Client's initial view, so the title's
 -- camera is the one drawn.
 local last=os.clock()
 RunService:BindToRenderStep('MiningAwayBoot',Enum.RenderPriority.Camera.Value+10,function()
  local t=os.clock();local dt=t-last;last=t
  local ok,err=pcall(step,math.min(dt,.1))
  if not ok then warn('[Boot] '..tostring(err));release() end
 end)
 -- A small set the first minute leans on: this screen's fonts and mesh
 -- images, the crystal and the sounds of selling.
 task.spawn(function()
  local preload={ui.gui}
  local crystal=workspace:FindFirstChild('Crystal');if crystal then table.insert(preload,crystal) end
  for _,id in ipairs({'9126066421','91735091370012','9125869138','9125869495'}) do
   local sound=Instance.new('Sound');sound.SoundId='rbxassetid://'..id;table.insert(preload,sound)
  end
  local finished=false
  task.delay(5,function() if not finished then B.mark('assets') end end)
  pcall(ContentProvider.PreloadAsync,ContentProvider,preload)
  finished=true;B.mark('assets')
 end)
end

return B
