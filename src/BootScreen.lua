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
local SKY=Color3.fromRGB(76,182,255)
local GO=Color3.fromRGB(64,226,120)
local GOLD=Color3.fromRGB(255,204,51)
local STEPS={'world','assets','character','profile','ground','ready'}
local STATUS={world='Finding the hub',assets='Polishing crystals',character='Waking your drones',profile='Reading your save',ground='Laying the ground',ready='Charging up'}
-- The column everything lines up in, and the bar in it.
local X0,COL=392,1136
local BAR_Y,BAR_H,EDGE=60,72,6 -- the bar under the status words; its ink edge
local LOADER_Y,PLAY_Y=640,672
local BRAND_Y=396 -- the name's middle while loading; it rises on the title
local QUIET=40 -- new parts in half a second that still count as a quiet world
local MAX_WAIT=25 -- seconds: lift anyway, whatever is still missing
local TIPS={
 'Weather fronts mark the ore you gather in them. Marked ore sells for more.',
 'Tow gems home on your tether (E) and drop them at the counter.',
 'A rock storm can knock you over outside the shelter, but its ore pays the most.',
 'Press M to mute everything.',
 'Deeper rock is worth more.',
 'Your drones dig where you point them. You do the collecting.',
 'Drones nap when their battery runs out, then wake and get back to work.',
 'The ground is a map: dig the red for Ruby, the blue for Quartz. Deeper colour is tougher rock and pays more.',
 'The green rope brings a cell of rock into your pack; the red one pulls one out to sell. Walk away from a grabber to yank it faster.',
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
local function onMesh(flat,mesh,fallback) return flat and flat.ON_MESH[mesh] or fallback end
-- Words with an ink outline and a drop under them, drawn as ink copies of
-- the word round it and below it. (A UIStroke is in screen pixels, so it
-- would not scale with this canvas, and it does not fade with its text:
-- the Dec 6 PLAY that stood there in outline.) ink, drop: canvas px.
-- Returns every label, the face last; `say` sets them all.
local function inked(parent,name,font,size,color,props,ink,drop)
 -- (Soft, Dec 7: a thinner edge and no drop under the words.)
 ink=math.max(1.5,ink*.6);drop=0
 local labels={}
 local z=(parent:IsA('GuiObject') and parent.ZIndex or 1)+2
 local function copy(n,c,dx,dy,zi)
  local t=text(parent,n,font,size,c,props)
  t.Position=t.Position+UDim2.fromOffset(dx,dy);t.ZIndex=zi
  table.insert(labels,t)
 end
 local around=size>=60 and 16 or 8
 for i=1,around do
  local a=(i-1)/around*math.pi*2
  local dx,dy=math.cos(a)*ink,math.sin(a)*ink
  copy(name..'Ink',INK,dx,dy,z)
  if (drop or 0)>0 and dy>-ink*.5 then copy(name..'Drop',INK,dx,dy+drop,z) end
 end
 copy(name,color,0,0,z+1)
 return labels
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

-- PLAY's depth stack and its words' drops, on or off together.
local function depthShown(ui,on)
 if ui.depth then ui.depth.Visible=on end
 for _,d in ipairs(ui.drops or {}) do d.Visible=on end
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
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 -- One sky blue over everything while loading, nothing moving: the paper
 -- mesh in that colour, the halftone dots in from both edges, and a shade
 -- toward its foot. (The dots are sized to the screen in `step`.)
 local cover=Instance.new('Frame');cover.Name='Cover';cover.Size=UDim2.fromScale(1,1);cover.BorderSizePixel=0
 cover.BackgroundColor3=SKY;cover.ClipsDescendants=true;cover.Parent=gui
 local coverParts={cover}
 local dots={}
 if flat then
  table.insert(coverParts,flat.vivid(cover,SKY,true))
  for k,side in ipairs({0,1}) do
   local d=Instance.new('ImageLabel');d.Name='Halftone';d.BackgroundTransparency=1;d.Image=flat.PATTERN.halftone;d.ScaleType=Enum.ScaleType.Tile
   d.AnchorPoint=Vector2.new(side,0);d.Position=UDim2.fromScale(side,0);d.Size=UDim2.new(.24,0,1,0);d.TileSize=UDim2.fromOffset(360,360)
   d.Rotation=k==2 and 180 or 0;d.ImageColor3=SKY:Lerp(WHITE,.6);d.ImageTransparency=.4;d.Active=false;d.Parent=cover
   REST[d]=.4;table.insert(dots,d);table.insert(coverParts,d)
  end
 end
 do
  local shade=Instance.new('Frame');shade.Name='Shade';shade.Size=UDim2.fromScale(1,1);shade.BorderSizePixel=0;shade.BackgroundColor3=Color3.new(0,0,0)
  shade.Active=false;shade.Parent=cover
  local g=Instance.new('UIGradient');g.Rotation=90;g.Transparency=NumberSequence.new(1,.72);g.Parent=shade
  table.insert(coverParts,shade)
 end
 local canvas=Instance.new('Frame');canvas.Name='Canvas';canvas.AnchorPoint=Vector2.new(.5,.5);canvas.Position=UDim2.fromScale(.5,.5)
 canvas.Size=UDim2.fromOffset(W,H);canvas.BackgroundTransparency=1;canvas.ZIndex=2;canvas.Parent=gui
 local fit=Instance.new('UIScale');fit.Parent=canvas
 -- The name, large, as words: DRONE white and REVOLUTION gold under it,
 -- each with its ink outline and a drop. No box behind them.
 local brand=Instance.new('Frame');brand.Name='Brand';brand.AnchorPoint=Vector2.new(.5,.5);brand.Position=UDim2.fromOffset(W/2,BRAND_Y)
 brand.Size=UDim2.fromOffset(COL,380);brand.BackgroundTransparency=1;brand.ZIndex=2;brand.Parent=canvas
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local brandParts={}
 for _,t in ipairs(inked(brand,'Drone',HEAVY,248,WHITE,{Text='DRONE',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(COL/2,136),Size=UDim2.fromOffset(COL,264)},12,16)) do
  table.insert(brandParts,t)
 end
 for _,t in ipairs(inked(brand,'Revolution',HEAVY,100,GOLD,{Text='REVOLUTION',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(COL/2,312),Size=UDim2.fromOffset(COL,112)},7,9)) do
  table.insert(brandParts,t)
 end
 -- The loader: the step's words and a percent over one chunky bar. The bar
 -- is an ink edge round a dark bed, and a green fill that grows across it
 -- under the depth stack (its dots show at the ends as it gets there). A
 -- CanvasGroup, so the whole bar fades as one.
 local loader=Instance.new('Frame');loader.Name='Loader';loader.Position=UDim2.fromOffset(X0,LOADER_Y);loader.Size=UDim2.fromOffset(COL,BAR_Y+BAR_H)
 loader.BackgroundTransparency=1;loader.ZIndex=2;loader.Parent=canvas
 local loading={}
 local status=inked(loader,'Status',HEAVY,40,WHITE,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(COL-200,48),TextXAlignment=Enum.TextXAlignment.Left},4,5)
 local percent=inked(loader,'Percent',HEAVY,40,WHITE,{Position=UDim2.fromOffset(COL-200,0),Size=UDim2.fromOffset(200,48),TextXAlignment=Enum.TextXAlignment.Right},4,5)
 local bar=Instance.new('CanvasGroup');bar.Name='Bar';bar.Position=UDim2.fromOffset(0,BAR_Y);bar.Size=UDim2.fromOffset(COL,BAR_H)
 bar.BackgroundColor3=INK;bar.BorderSizePixel=0;bar.ZIndex=3;bar.Parent=loader
 -- (Soft, Dec 7: a pill, its bed a pill, and the fill a pill whose end is
 -- round too: a CanvasGroup clips to its own corner.)
 local function pill(o) local c=Instance.new('UICorner');c.Name='Round';c.CornerRadius=UDim.new(1,0);c.Parent=o end
 pill(bar)
 local bed=Instance.new('Frame');bed.Name='Bed';bed.Position=UDim2.fromOffset(EDGE,EDGE);bed.Size=UDim2.fromOffset(COL-EDGE*2,BAR_H-EDGE*2)
 bed.BackgroundColor3=SKY:Lerp(INK,.72);bed.BorderSizePixel=0;bed.ZIndex=3;bed.Parent=bar
 pill(bed)
 local fill=Instance.new('CanvasGroup');fill.Name='Fill';fill.Size=UDim2.fromOffset(0,BAR_H-EDGE*2);fill.BackgroundTransparency=1;fill.BorderSizePixel=0
 fill.ZIndex=4;fill.Parent=bed
 pill(fill)
 do
  local face=Instance.new('Frame');face.Name='Face';face.Size=UDim2.fromOffset(COL-EDGE*2,BAR_H-EDGE*2);face.BackgroundColor3=GO;face.BorderSizePixel=0
  face.ZIndex=4;face.Parent=fill
  if flat then flat.vivid(face,GO,true);flat.depth(face,{color=GO,tile=150,dots=.4}) end
 end
 table.insert(loading,bar)
 for _,t in ipairs(status) do table.insert(loading,t) end
 for _,t in ipairs(percent) do table.insert(loading,t) end
 local tipHold=Instance.new('Frame');tipHold.Name='Tip';tipHold.AnchorPoint=Vector2.new(.5,1);tipHold.Position=UDim2.fromOffset(W/2,H-64)
 tipHold.Size=UDim2.fromOffset(COL,88);tipHold.BackgroundTransparency=1;tipHold.ZIndex=2;tipHold.Parent=canvas
 local tip=inked(tipHold,'Words',BOLD,30,WHITE,{Size=UDim2.fromOffset(COL,88),TextWrapped=true,RichText=true,TextYAlignment=Enum.TextYAlignment.Bottom},3,0)
 for _,t in ipairs(tip) do table.insert(loading,t) end
 -- PLAY: a mint mesh rectangle, the key to press under the word.
 local button=Instance.new('TextButton');button.Name='Play';button.AnchorPoint=Vector2.new(.5,.5);button.Position=UDim2.fromOffset(W/2,PLAY_Y)
 button.Size=UDim2.fromOffset(352,128);button.BackgroundColor3=flat and flat.MESH_BASE.mint or BONE;button.BorderSizePixel=0
 button.AutoButtonColor=false;button.Text='';button.Visible=false;button.ZIndex=4;button.Parent=canvas
 local press=Instance.new('UIScale');press.Parent=button
 local buttonMesh=flat and flat.mesh(button,'mint',{ZIndex=button.ZIndex}) or nil
 local playLabel=text(button,'Word',HEAVY,72,onMesh(flat,'mint',SOOT),{Text='PLAY',Position=UDim2.fromOffset(0,12),Size=UDim2.new(1,0,0,80)})
 local hint=text(button,'Hint',BOLD,24,onMesh(flat,'mint',SOOT),{Position=UDim2.new(0,0,1,-44),Size=UDim2.new(1,0,0,32)})
 -- (Dec 4: PLAY is the main thing, so it wears the depth stack and 3D words.
 -- They cannot fade with the rest, so they show once PLAY has come in and go
 -- as it leaves: `depthShown`.)
 local depth,drops=nil,{}
 if flat and flat.depth then
  depth=flat.depth(button,{color=flat.MESH_BASE.mint})
  for _,l in ipairs({playLabel,hint}) do local d=flat.depthText(l);if d then table.insert(drops,d) end end
 end
 gui.Parent=pg
 return {gui=gui,cover=cover,coverParts=coverParts,dots=dots,fit=fit,brand=brand,brandScale=brandScale,brandParts=brandParts,
  loader=loader,fill=fill,loading=loading,status=status,percent=percent,tip=tip,tipHold=tipHold,button=button,press=press,hint=hint,
  play=list(button,buttonMesh,playLabel,hint),depth=depth,drops=drops}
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
  ui.fill.Size=UDim2.fromOffset(math.floor((COL-EDGE*2)*s.shown+.5),BAR_H-EDGE*2)
  say(ui.status,pending and STATUS[pending] or 'Ready')
  say(ui.percent,math.floor(s.shown*100+.5)..'%')
  -- (The name settles in over the first half second.)
  if age<.6 then ui.brandScale.Scale=.94+.06*ease(age/.5) end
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
  -- The name rises and settles a little smaller over the live world.
  ui.brand.Position=UDim2.fromOffset(W/2,BRAND_Y-80*lift);ui.brandScale.Scale=1-.16*lift
  if s.phase=='title' then
   if player:GetAttribute('MA_SkipTitle')==true then startPlay() end
   local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
   local gamepad=UIS:GetLastInputType().Name:match('^Gamepad')~=nil
   ui.button.Visible=true
   local pop=ease((t-.45)/.5)
   fade(ui.play,1-pop)
   depthShown(ui,pop>.98)
   ui.hint.TextTransparency=1-pop*.7
   -- Hover lifts it a little; it breathes with the music.
   ui.button.Position=UDim2.fromOffset(W/2,PLAY_Y-(s.hover and 4 or 0))
   ui.press.Scale=(.9+.1*pop)*(1+.012*math.sin(now*2.4)*pop)
   ui.hint.Text=touch and 'TAP' or gamepad and 'PRESS A' or 'ENTER'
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
    -- The name and PLAY go as the camera leaves; PLAY stays pressed down.
    local out=ease((now-s.flyAt)/.6)
    ui.brand.Position=UDim2.fromOffset(W/2,BRAND_Y-80-48*out);ui.brandScale.Scale=.84+.08*out
    fade(ui.brandParts,out);fade(ui.play,out)
    depthShown(ui,false)
    ui.button.Position=UDim2.fromOffset(W/2,PLAY_Y+6)
    -- (Owner, Dec 6: "the drone revolution start button stays there; it
    -- should go away after you click". The words' ink outlines (UIStroke)
    -- do not fade with their text, so PLAY and the key stood there in
    -- outline through the whole fly-in. The button is pressed for a beat
    -- and gone; the name is gone with its fade.)
    if now-s.flyAt>.12 then ui.button.Visible=false end
    if out>=1 then ui.brand.Visible=false end
    -- (and whatever the camera does, the screen never outstays the flight)
    if now-s.flyAt>3 and not s.landAt then release();return end
   end
  end
 end
 -- A new tip every few seconds while it is up.
 if now>=(s.tipAt or 0) then
  s.tipAt=now+5.5;s.tip=(s.tip or math.random(#TIPS))%#TIPS+1
  say(ui.tip,'<b>TIP</b>   '..TIPS[s.tip])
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
