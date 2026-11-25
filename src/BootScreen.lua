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
local INK=Color3.fromRGB(8,10,16)
local PAPER=Color3.fromRGB(240,242,247)
local MUTED=Color3.fromRGB(150,158,176)
local ACCENT=Color3.fromRGB(255,98,150) -- the plaza crystal's pink
local STEPS={'world','assets','character','profile','ready'}
local STATUS={world='Finding the hub',assets='Polishing crystals',character='Waking your drones',profile='Reading your save',ready='Charging up'}
local TIPS={
 'Weather fronts mark the ore you gather in them. Marked ore sells for more.',
 'Tow gems home on your tether (E) and drop them at the counter.',
 'A rock storm hurts outside the shelter, but its ore pays the most.',
 'Press M to mute everything.',
 'Deeper rock is worth more.',
 'Your drones dig where you point them. You do the collecting.',
}
-- Screen guis the title hides while it holds the screen.
local HIDE={MiningAwayHUD=true,WeatherHUD=true,TouchGui=true}
local CORE={Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.Health,Enum.CoreGuiType.EmotesMenu}

local state=nil

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function easeInOut(t) t=math.clamp(t,0,1);return t<.5 and 4*t*t*t or 1-(-2*t+2)^3/2 end
local function text(parent,name,font,size,color)
 local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.Font=font;t.TextSize=size
 t.TextColor3=color;t.Text='';t.AnchorPoint=Vector2.new(.5,.5);t.Size=UDim2.fromOffset(600,size+8);t.Parent=parent
 return t
end
local function corner(parent,radius) local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,radius);c.Parent=parent;return c end

-- The first gameplay view for a character at `position` facing `lookAt`:
-- high and steep, so the hub and the field sit below it. The same frame as
-- Client's restoreCamera initial view (kept there as it was: the client
-- bundle has no register to spare), so the fly-in lands where play starts.
function B.viewFor(position: Vector3,lookAt: Vector3): CFrame?
 local delta=Vector3.new(lookAt.X-position.X,0,lookAt.Z-position.Z)
 if delta.Magnitude<=1 then return nil end
 local focus=position+Vector3.yAxis*2
 return CFrame.lookAt(focus-delta.Unit*20+Vector3.yAxis*20,focus+delta.Unit*4)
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
 cover.BackgroundColor3=Color3.new(1,1,1);cover.Parent=gui
 local shade=Instance.new('UIGradient');shade.Rotation=90
 shade.Color=ColorSequence.new(Color3.fromRGB(22,26,42),Color3.fromRGB(6,7,12));shade.Parent=cover
 -- Over the live world on the title: dark at the top and bottom edges, clear
 -- in the middle, so the wordmark and PLAY read on any sky.
 local vignette=Instance.new('Frame');vignette.Name='Vignette';vignette.Size=UDim2.fromScale(1,1);vignette.BorderSizePixel=0
 vignette.BackgroundColor3=INK;vignette.BackgroundTransparency=1;vignette.Parent=gui
 local fade=Instance.new('UIGradient');fade.Rotation=90
 fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.45,.5),
  NumberSequenceKeypoint.new(.62,.55),NumberSequenceKeypoint.new(1,.05)});fade.Parent=vignette
 local brand=Instance.new('Frame');brand.Name='Brand';brand.AnchorPoint=Vector2.new(.5,.5);brand.Position=UDim2.fromScale(.5,.42)
 brand.Size=UDim2.fromOffset(600,170);brand.BackgroundTransparency=1;brand.Parent=gui
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local glyph=Instance.new('Frame');glyph.Name='Crystal';glyph.AnchorPoint=Vector2.new(.5,.5);glyph.Position=UDim2.fromOffset(300,14)
 glyph.Size=UDim2.fromOffset(16,16);glyph.Rotation=45;glyph.BackgroundColor3=ACCENT;glyph.BorderSizePixel=0;glyph.Parent=brand
 local ring=Instance.new('Frame');ring.Name='Facet';ring.AnchorPoint=Vector2.new(.5,.5);ring.Position=UDim2.fromOffset(300,14)
 ring.Size=UDim2.fromOffset(28,28);ring.Rotation=45;ring.BackgroundTransparency=1;ring.Parent=brand
 local ringEdge=Instance.new('UIStroke');ringEdge.Color=ACCENT;ringEdge.Thickness=1.5;ringEdge.Transparency=.35;ringEdge.Parent=ring
 local drone=text(brand,'Drone',Enum.Font.Michroma,64,PAPER);drone.Position=UDim2.fromOffset(300,78);drone.Text='DRONE'
 drone.TextStrokeColor3=INK;drone.TextStrokeTransparency=.35
 local revolution=text(brand,'Revolution',Enum.Font.Michroma,20,ACCENT);revolution.Position=UDim2.fromOffset(300,132);revolution.Text='R E V O L U T I O N'
 revolution.TextStrokeColor3=INK;revolution.TextStrokeTransparency=.3
 local loader=Instance.new('Frame');loader.Name='Loader';loader.AnchorPoint=Vector2.new(.5,.5);loader.Position=UDim2.fromScale(.5,.64)
 loader.Size=UDim2.fromOffset(280,40);loader.BackgroundTransparency=1;loader.Parent=gui
 local track=Instance.new('Frame');track.Name='Track';track.Size=UDim2.fromOffset(280,3);track.BorderSizePixel=0
 track.BackgroundColor3=PAPER;track.BackgroundTransparency=.86;track.Parent=loader;corner(track,2)
 local fill=Instance.new('Frame');fill.Name='Fill';fill.Size=UDim2.fromScale(0,1);fill.BorderSizePixel=0;fill.BackgroundColor3=ACCENT;fill.Parent=track;corner(fill,2)
 local status=text(loader,'Status',Enum.Font.BuilderSansMedium,14,MUTED);status.Position=UDim2.fromOffset(140,24)
 local tip=text(gui,'Tip',Enum.Font.BuilderSansMedium,15,MUTED);tip.AnchorPoint=Vector2.new(.5,1);tip.Position=UDim2.new(.5,0,1,-34)
 tip.Size=UDim2.new(1,-48,0,22);tip.TextWrapped=true;tip.RichText=true;tip.TextStrokeColor3=INK;tip.TextStrokeTransparency=.45
 local lip=Instance.new('Frame');lip.Name='PlayLip';lip.AnchorPoint=Vector2.new(.5,.5);lip.Position=UDim2.new(.5,0,.66,6)
 lip.Size=UDim2.fromOffset(220,56);lip.BackgroundColor3=Color3.fromRGB(150,34,82);lip.BorderSizePixel=0;lip.Visible=false;lip.Parent=gui;corner(lip,14)
 local button=Instance.new('TextButton');button.Name='Play';button.AnchorPoint=Vector2.new(.5,.5);button.Position=UDim2.fromScale(.5,.66)
 button.Size=UDim2.fromOffset(220,56);button.BackgroundColor3=ACCENT;button.AutoButtonColor=false;button.Text='PLAY'
 button.Font=Enum.Font.BuilderSansExtraBold;button.TextSize=26;button.TextColor3=INK;button.Visible=false;button.Parent=gui;corner(button,14)
 local buttonEdge=Instance.new('UIStroke');buttonEdge.Color=Color3.fromRGB(255,214,228);buttonEdge.Thickness=2;buttonEdge.Transparency=.4
 buttonEdge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;buttonEdge.Parent=button
 local press=Instance.new('UIScale');press.Parent=button
 local hint=text(gui,'Hint',Enum.Font.BuilderSansMedium,14,PAPER);hint.Position=UDim2.fromScale(.5,.66);hint.Visible=false
 gui.Parent=pg
 return {gui=gui,cover=cover,vignette=vignette,brand=brand,brandScale=brandScale,glyph=glyph,ring=ring,ringEdge=ringEdge,drone=drone,revolution=revolution,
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

local function release()
 local s=state
 if not s or s.phase=='done' then return end
 s.phase='done'
 local player=Players.LocalPlayer
 local camera=workspace.CurrentCamera
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if camera then
  camera.CameraType=Enum.CameraType.Custom
  if humanoid then camera.CameraSubject=humanoid end
  if s.flyTo then camera.CFrame=s.flyTo end
  -- As the initial view does: start zoomed out at the fly-in's distance,
  -- then the player's own zoom takes over.
  local minimum=player.CameraMinZoomDistance
  if minimum<28 then
   player.CameraMinZoomDistance=28
   task.delay(.25,function() if player.CameraMinZoomDistance==28 then player.CameraMinZoomDistance=minimum end end)
  end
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
  ui.vignette.BackgroundTransparency=1-lift*.62
  ui.loader.Visible=t<.5;ui.fill.BackgroundTransparency=lift;ui.track.BackgroundTransparency=.86+.14*lift;ui.status.TextTransparency=lift
  ui.brand.Position=UDim2.fromScale(.5,.42-.12*lift);ui.brandScale.Scale=1-.18*lift
  if s.phase=='title' then
   if player:GetAttribute('MA_SkipTitle')==true then startPlay() end
   local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
   local gamepad=UIS:GetLastInputType().Name:match('^Gamepad')~=nil
   ui.button.Visible=true;ui.hint.Visible=true;ui.lip.Visible=true
   local pop=ease((t-.45)/.5)
   ui.button.BackgroundTransparency=1-pop;ui.button.TextTransparency=1-pop;ui.buttonEdge.Transparency=1-pop*.6
   ui.lip.BackgroundTransparency=1-pop
   -- Hover lifts the key off its lip; it settles a little with the music.
   local lift=s.hover and 3 or 0
   ui.button.Position=UDim2.new(.5,0,.66,-lift)
   ui.press.Scale=(.9+.1*pop)*(1+.012*math.sin(now*2.4)*pop)
   ui.hint.Position=UDim2.new(.5,0,.66,48);ui.hint.TextTransparency=1-pop*.65
   ui.hint.Text=touch and 'Tap to play' or gamepad and 'Press A to play' or 'Click or press Enter'
  end
  -- The camera circles the hub, slowly, high enough to see the field.
  if camera then
   if camera.CameraType~=Enum.CameraType.Scriptable then camera.CameraType=Enum.CameraType.Scriptable end
   local center=orbitCenter(world)
   local angle=(now-(s.orbitStart or now))*(2*math.pi/110)+.6
   local orbit=CFrame.lookAt(center+Vector3.new(math.cos(angle)*78,38,math.sin(angle)*78),center+Vector3.yAxis*4)
   if s.phase=='title' then camera.CFrame=orbit
   else
    -- Fly down behind your character into the first game view.
    local k=easeInOut((now-s.flyAt)/1.35)
    local look=world and world:GetAttribute('StarterLookAt')
    local goal=root and typeof(look)=='Vector3' and B.viewFor(root.Position,look)
     or (root and CFrame.lookAt(root.Position+Vector3.new(0,20,20),root.Position)) or orbit
    s.flyTo=goal
    local from=s.flyFrom or orbit
    camera.CFrame=from:Lerp(goal,k)
    local out=ease((now-s.flyAt)/.6)
    ui.brand.Position=UDim2.fromScale(.5,.3-.06*out);ui.brandScale.Scale=.82+.1*out
    for _,label in ipairs({ui.drone,ui.revolution}) do label.TextTransparency=out;label.TextStrokeTransparency=1 end
    ui.glyph.BackgroundTransparency=out;ui.ringEdge.Transparency=.35+.65*out
    ui.button.BackgroundTransparency=out;ui.button.TextTransparency=out;ui.buttonEdge.Transparency=1;ui.lip.BackgroundTransparency=1
    ui.button.Position=UDim2.new(.5,0,.66,5) -- pressed down onto its lip
    ui.hint.TextTransparency=1;ui.tip.TextTransparency=out
    ui.vignette.BackgroundTransparency=1-.62*(1-k)
    if k>=1 then release();return end
   end
  end
 end
 -- A new tip every few seconds while it is up.
 if now>=(s.tipAt or 0) then
  s.tipAt=now+5.5;s.tip=(s.tip or math.random(#TIPS))%#TIPS+1
  ui.tip.Text='<font color="#FF6296"><b>TIP</b></font>   '..TIPS[s.tip]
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
