-- Loading and title screen (owner, Nov 25: "get this feeling like a real
-- game, such as loading screen etc"). Bundled as Interface.Boot (the client
-- bundle has no room for another top-level local).
--
-- 1. Loading: a dark card with the wordmark and a bar that follows real
--    steps (world, assets, character, save, client ready), never a timer.
-- 2. Title: the card lifts off the live world, the camera slowly circles the
--    hub, PLAY waits (click, tap, Enter, Space or gamepad A).
-- 3. Play: the camera flies down behind your character into the normal
--    game view, the HUD comes back and the controls are handed over.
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
-- Flat (owner, Nov 25 UI overhaul, after the reference cube film): warm
-- taupe under live grain, Builder Mono, square blocks.
local INK=Color3.fromRGB(46,43,43)
local PAPER=Color3.fromRGB(246,244,243)
local MUTED=Color3.fromRGB(232,227,226)
local ACCENT=Color3.fromRGB(246,244,243)
local MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local STEPS={'world','assets','character','profile','ready'}
local STATUS={world='Finding the hub',assets='Polishing crystals',character='Waking your drones',profile='Reading your save',ready='Charging up'}
local TIPS={
 'Weather fronts mark the ore you gather in them. Marked ore sells for more.',
 'Tow gems home on your tether (E) and drop them at the counter.',
 'A rock storm can knock you over outside the shelter, but its ore pays the most.',
 'Press M to mute everything.',
 'Deeper rock is worth more.',
 'Your drones dig where you point them. You do the collecting.',
 'Drones nap when their battery runs out, then wake and get back to work.',
 'Sit on a bench at dusk and watch the lamps come on.',
 'The ground is a map: dig the red for Ruby, the blue for Quartz. Deeper colour is tougher rock and pays more.',
 'The green rope brings a cell of rock into your pack; the red one pulls one out to sell. Walk away from a grabber to yank it faster.',
}
-- Screen guis the title hides while it holds the screen.
local HIDE={MiningAwayHUD=true,WeatherHUD=true,TouchGui=true}
local CORE={Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.Health,Enum.CoreGuiType.EmotesMenu}

local state=nil

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function easeInOut(t) t=math.clamp(t,0,1);return t<.5 and 4*t*t*t or 1-(-2*t+2)^3/2 end
local function text(parent,name,font,size,color)
 local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.FontFace=(font==Enum.Font.Michroma or font==Enum.Font.BuilderSansExtraBold) and MONO_BOLD or MONO;t.TextSize=size
 t.TextColor3=color;t.Text='';t.AnchorPoint=Vector2.new(.5,.5);t.Size=UDim2.fromOffset(600,size+8);t.Parent=parent
 return t
end
local function corner(parent,_radius) local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,0);c.Parent=parent;return c end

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
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local cover=Instance.new('Frame');cover.Name='Cover';cover.Size=UDim2.fromScale(1,1);cover.BorderSizePixel=0
 cover.BackgroundColor3=Color3.fromRGB(168,160,159);cover.Parent=gui
 local flat=Shops and Shops.Flat
 -- (Owner, Nov 26: gradients everywhere, real mesh gradients.) The loading
 -- cover is the aurora mesh gradient, drifting, under the faint grain.
 local coverMesh=flat and flat.mesh(cover,'aurora') or nil
 local grain=flat and select(2,flat.grain(cover,.12)) or nil
 -- Over the live world on the title: dark at the top and bottom edges, clear
 -- in the middle, so the wordmark and PLAY read on any sky.
 local vignette=Instance.new('Frame');vignette.Name='Vignette';vignette.Size=UDim2.fromScale(1,1);vignette.BorderSizePixel=0
 vignette.BackgroundColor3=INK;vignette.BackgroundTransparency=1;vignette.Parent=gui

 local brand=Instance.new('Frame');brand.Name='Brand';brand.AnchorPoint=Vector2.new(.5,.5);brand.Position=UDim2.fromScale(.5,.42)
 brand.Size=UDim2.fromOffset(600,170);brand.BackgroundTransparency=1;brand.Parent=gui
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local glyph=Instance.new('Frame');glyph.Name='Crystal';glyph.AnchorPoint=Vector2.new(.5,.5);glyph.Position=UDim2.fromOffset(300,14)
 glyph.Size=UDim2.fromOffset(16,16);glyph.Rotation=45;glyph.BackgroundColor3=ACCENT;glyph.BorderSizePixel=0;glyph.Parent=brand
 local ring=Instance.new('Frame');ring.Name='Facet';ring.AnchorPoint=Vector2.new(.5,.5);ring.Position=UDim2.fromOffset(300,14)
 ring.Size=UDim2.fromOffset(28,28);ring.Rotation=45;ring.BackgroundTransparency=1;ring.Parent=brand
 local ringEdge=Instance.new('UIStroke');ringEdge.Color=ACCENT;ringEdge.Thickness=1.5;ringEdge.Transparency=.35;ringEdge.Parent=ring
 local drone=text(brand,'Drone',Enum.Font.Michroma,64,PAPER);drone.Position=UDim2.fromOffset(300,78);drone.Text='DRONE'
 drone.TextStrokeTransparency=1
 local revolution=text(brand,'Revolution',Enum.Font.BuilderSansMedium,16,MUTED);revolution.Position=UDim2.fromOffset(300,128);revolution.Text='R E V O L U T I O N'
 revolution.TextStrokeTransparency=1
 local loader=Instance.new('Frame');loader.Name='Loader';loader.AnchorPoint=Vector2.new(.5,.5);loader.Position=UDim2.fromScale(.5,.64)
 loader.Size=UDim2.fromOffset(280,40);loader.BackgroundTransparency=1;loader.Parent=gui
 local track=Instance.new('Frame');track.Name='Track';track.Size=UDim2.fromOffset(280,4);track.BorderSizePixel=0
 track.BackgroundColor3=PAPER;track.BackgroundTransparency=.86;track.Parent=loader;corner(track,2)
 local fill=Instance.new('Frame');fill.Name='Fill';fill.Size=UDim2.fromScale(0,1);fill.BorderSizePixel=0;fill.BackgroundColor3=ACCENT;fill.Parent=track;corner(fill,2)
 -- The bar fills along the ground's spectrum (a linear gradient: it changes).
 if flat then fill.BackgroundColor3=Color3.new(1,1,1);flat.linear(fill,flat.SPECTRUM) end
 local status=text(loader,'Status',Enum.Font.BuilderSansMedium,12,MUTED);status.Position=UDim2.fromOffset(140,24)
 local tip=text(gui,'Tip',Enum.Font.BuilderSansMedium,13,MUTED);tip.AnchorPoint=Vector2.new(.5,1);tip.Position=UDim2.new(.5,0,1,-34)
 tip.Size=UDim2.new(1,-48,0,22);tip.TextWrapped=true;tip.RichText=true;tip.TextStrokeTransparency=1
 local lip=Instance.new('Frame');lip.Name='PlayLip';lip.AnchorPoint=Vector2.new(.5,.5);lip.Position=UDim2.new(.5,0,.66,6)
 lip.Size=UDim2.fromOffset(200,48);lip.BackgroundColor3=INK;lip.BorderSizePixel=0;lip.Visible=false;lip.Parent=gui;corner(lip,14)
 local button=Instance.new('TextButton');button.Name='Play';button.AnchorPoint=Vector2.new(.5,.5);button.Position=UDim2.fromScale(.5,.66)
 button.Size=UDim2.fromOffset(200,48);button.BackgroundColor3=ACCENT;button.AutoButtonColor=false;button.Text='PLAY'
 button.FontFace=MONO_BOLD;button.TextSize=18;button.TextColor3=INK;button.Visible=false;button.Parent=gui;corner(button,14)
 local buttonEdge=Instance.new('UIStroke');buttonEdge.Color=PAPER;buttonEdge.Thickness=0;buttonEdge.Transparency=1
 buttonEdge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;buttonEdge.Parent=button
 local press=Instance.new('UIScale');press.Parent=button
 -- (A child draws over the button's own text, so the word is its own label above the mesh.)
 local buttonMesh=flat and flat.mesh(button,'mint',{ZIndex=button.ZIndex}) or nil
 local playLabel=nil
 if buttonMesh then
  button.TextTransparency=1
  playLabel=Instance.new('TextLabel');playLabel.Name='Word';playLabel.BackgroundTransparency=1;playLabel.Size=UDim2.fromScale(1,1)
  playLabel.FontFace=MONO_BOLD;playLabel.TextSize=18;playLabel.TextColor3=INK;playLabel.Text='PLAY';playLabel.ZIndex=button.ZIndex+2;playLabel.Parent=button
 end
 local hint=text(gui,'Hint',Enum.Font.BuilderSansMedium,12,MUTED);hint.Position=UDim2.fromScale(.5,.66);hint.Visible=false
 gui.Parent=pg
 return {gui=gui,cover=cover,coverMesh=coverMesh,buttonMesh=buttonMesh,playLabel=playLabel,grain=grain,vignette=vignette,brand=brand,brandScale=brandScale,glyph=glyph,ring=ring,ringEdge=ringEdge,drone=drone,revolution=revolution,
  loader=loader,fill=fill,track=track,status=status,tip=tip,button=button,buttonEdge=buttonEdge,press=press,hint=hint,lip=lip}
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
 local done,pending=0,nil
 for _,name in ipairs(STEPS) do if s.done[name] then done+=1 elseif not pending then pending=name end end
 local camera=workspace.CurrentCamera
 if s.phase=='loading' then
  local target=done/#STEPS
  s.shown+=(target-s.shown)*math.min(1,dt*5)+dt*.02
  s.shown=math.min(s.shown,target<1 and target-.01+.06 or 1)
  ui.fill.Size=UDim2.fromScale(math.clamp(s.shown,0,1),1)
  ui.status.Text=pending and STATUS[pending] or 'Ready'
  -- Every step done (or 18 s, whatever is still missing) and at least a
  -- beat on screen: lift the card.
  if (done==#STEPS and age>1.1 and s.shown>.97) or age>18 then
   s.phase='title';s.titleAt=now
   local skip=player:GetAttribute('MA_SkipTitle')==true or (world and world:GetAttribute('SkipTitle')==true)
   s.orbitStart=now
   if skip then s.phase='title';startPlay() end
  end
 end
 if s.phase=='title' or s.phase=='flying' then
  local t=now-(s.titleAt or now)
  local lift=ease(t/.9)
  ui.cover.BackgroundTransparency=lift
  if ui.coverMesh then ui.coverMesh.ImageTransparency=lift end
  if ui.grain then ui.grain.ImageTransparency=.88+.12*lift end
  ui.vignette.BackgroundTransparency=1-lift*.3
  ui.loader.Visible=t<.5;ui.fill.BackgroundTransparency=lift;ui.track.BackgroundTransparency=.86+.14*lift;ui.status.TextTransparency=lift
  ui.brand.Position=UDim2.fromScale(.5,.42-.12*lift);ui.brandScale.Scale=1-.18*lift
  if s.phase=='title' then
   if player:GetAttribute('MA_SkipTitle')==true then startPlay() end
   local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
   local gamepad=UIS:GetLastInputType().Name:match('^Gamepad')~=nil
   ui.button.Visible=true;ui.hint.Visible=true;ui.lip.Visible=true
   local pop=ease((t-.45)/.5)
   ui.button.BackgroundTransparency=1-pop;ui.button.TextTransparency=1-pop;ui.buttonEdge.Transparency=1-pop*.6
   if ui.buttonMesh then ui.buttonMesh.ImageTransparency=1-pop;ui.button.TextTransparency=1;ui.playLabel.TextTransparency=1-pop end
   ui.lip.BackgroundTransparency=1-pop
   -- Hover lifts the key off its lip; it settles a little with the music.
   local lift=s.hover and 3 or 0
   ui.button.Position=UDim2.new(.5,0,.66,-lift)
   ui.press.Scale=(.9+.1*pop)*(1+.012*math.sin(now*2.4)*pop)
   ui.hint.Position=UDim2.new(.5,0,.66,48);ui.hint.TextTransparency=1-pop*.65
   ui.hint.Text=touch and 'TAP' or gamepad and 'A' or 'ENTER'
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
    local out=ease((now-s.flyAt)/.6)
    ui.brand.Position=UDim2.fromScale(.5,.3-.06*out);ui.brandScale.Scale=.82+.1*out
    for _,label in ipairs({ui.drone,ui.revolution}) do label.TextTransparency=out;label.TextStrokeTransparency=1 end
    ui.glyph.BackgroundTransparency=out;ui.ringEdge.Transparency=.35+.65*out
    ui.button.BackgroundTransparency=out;ui.button.TextTransparency=out;ui.buttonEdge.Transparency=1;ui.lip.BackgroundTransparency=1
    if ui.buttonMesh then ui.buttonMesh.ImageTransparency=out;ui.button.TextTransparency=1;ui.playLabel.TextTransparency=out end
    ui.button.Position=UDim2.new(.5,0,.66,5) -- pressed down onto its lip
    ui.hint.TextTransparency=1;ui.tip.TextTransparency=out
    ui.vignette.BackgroundTransparency=1-.3*(1-k)
   end
  end
 end
 -- A new tip every few seconds while it is up.
 if now>=(s.tipAt or 0) then
  s.tipAt=now+5.5;s.tip=(s.tip or math.random(#TIPS))%#TIPS+1
  ui.tip.Text='<b>TIP</b>   '..TIPS[s.tip]
 end
 local glow=.5+.5*math.sin(now*1.7)
 if s.phase~='flying' then ui.ringEdge.Transparency=.2+.35*glow;ui.ring.Rotation=45+math.sin(now*.6)*6 end
end

-- Start the boot screen now (before anything else on the client).
function B.begin()
 if state then return end
 local player=Players.LocalPlayer
 local pg=player:WaitForChild('PlayerGui')
 state={phase='loading',at=os.clock(),done={},shown=0}
 state.ui=build(pg)
 player:SetAttribute('MA_TitleUp',true)
 holdGuis(pg,true)
 controls(false)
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
 -- A small set the first minute leans on: the wordmark's fonts, the crystal
 -- and the sounds of selling.
 task.spawn(function()
  local list={ui.gui}
  local crystal=workspace:FindFirstChild('Crystal');if crystal then table.insert(list,crystal) end
  for _,id in ipairs({'9126066421','91735091370012','9125869138','9125869495'}) do
   local sound=Instance.new('Sound');sound.SoundId='rbxassetid://'..id;table.insert(list,sound)
  end
  local finished=false
  task.delay(5,function() if not finished then B.mark('assets') end end)
  pcall(ContentProvider.PreloadAsync,ContentProvider,list)
  finished=true;B.mark('assets')
 end)
end

return B
