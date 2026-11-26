-- Loading and title screen (owner, Nov 25: "get this feeling like a real
-- game, such as loading screen etc"). Bundled as Interface.Boot (the client
-- bundle has no room for another top-level local).
--
-- 1. Loading: a white cover with a faint grid pattern, the wordmark on a
--    white rounded plate, and a pill bar filling as real steps finish
--    (world, assets, character, save, client ready), never a timer.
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
local TweenService=game:GetService('TweenService')

local B={}
-- Roblox, minimal (owner, Nov 25, last: "the design language turned into
-- bauhaus?????? no. this is roblox for kids", "i do like the grid pattern
-- and the whites", "roblox and minimal"). The flat pass's colour blocks,
-- red square and colour band are gone: the cover is white with a faint grid
-- pattern, the wordmark sits on a white rounded plate with a soft shadow,
-- the bar is a blue pill that turns green when ready, and PLAY is a big
-- green button pressed down onto its lip. When the cover lifts, only the
-- plate and PLAY stay over the live world.
local COAL=Color3.fromRGB(46,43,43)
local SOOT=Color3.fromRGB(78,73,72)
local ASH=Color3.fromRGB(128,121,119)
local STONE=Color3.fromRGB(208,201,200)
local PAPER=Color3.fromRGB(232,227,226)
local BONE=Color3.fromRGB(246,244,243)
local WHITE=Color3.new(1,1,1)
local GREEN=Color3.fromRGB(52,199,89)
local GREEN_LIP=Color3.fromRGB(40,155,69)
local BLUE=Color3.fromRGB(41,148,255)
local INK=COAL
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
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
local function block(parent,name,color,props)
 local f=Instance.new('Frame');f.Name=name;f.BackgroundColor3=color;f.BorderSizePixel=0
 for k,v in pairs(props or {}) do f[k]=v end
 f.Parent=parent
 return f
end
local function label(parent,name,font,size,color,props)
 local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.FontFace=font;t.TextSize=size
 t.TextColor3=color;t.Text='';t.TextStrokeTransparency=1;t.BorderSizePixel=0
 for k,v in pairs(props or {}) do t[k]=v end
 t.Parent=parent
 return t
end
local function pad(parent,x)
 local p=Instance.new('UIPadding');p.PaddingLeft=UDim.new(0,x);p.PaddingRight=UDim.new(0,x);p.Parent=parent
end
-- Everything visible under `root`, with the transparency each started at,
-- so a group can fade out together (fade(parts,0..1)).
local function collect(root)
 local parts={}
 local function add(o)
  if o:IsA('ImageLabel') then table.insert(parts,{o,'ImageTransparency',o.ImageTransparency}) end
  if o:IsA('TextLabel') or o:IsA('TextButton') then table.insert(parts,{o,'TextTransparency',o.TextTransparency}) end
  if o:IsA('GuiObject') and o.BackgroundTransparency<1 then table.insert(parts,{o,'BackgroundTransparency',o.BackgroundTransparency}) end
 end
 add(root)
 for _,o in ipairs(root:GetDescendants()) do add(o) end
 return parts
end
local function fade(parts,out)
 for _,p in ipairs(parts) do p[1][p[2]]=p[3]+(1-p[3])*math.clamp(out,0,1) end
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

local function round(o,r)
 local c=Instance.new('UICorner');c.CornerRadius=r=='pill' and UDim.new(.5,0) or UDim.new(0,r or 12);c.Parent=o
 return o
end
local function build(pg)
 local flat=Shops and Shops.Flat
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local cover=block(gui,'Cover',BONE,{Size=UDim2.fromScale(1,1),ZIndex=1})
 local grid=flat and flat.gridPattern and flat.gridPattern(cover,32,PAPER,0,1) or nil
 -- Over the live world on the title: a faint dark veil.
 local vignette=block(gui,'Vignette',INK,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2})

 -- The wordmark on a white rounded plate; the bar and the step under it.
 local brand=block(gui,'Brand',BONE,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),
  Size=UDim2.fromOffset(560,250),ZIndex=5})
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local shade=round(block(brand,'Shadow',COAL,{Position=UDim2.fromOffset(0,8),Size=UDim2.fromOffset(560,168),BackgroundTransparency=.86,ZIndex=5}),24)
 local plate=round(block(brand,'Plate',WHITE,{Size=UDim2.fromOffset(560,168),ZIndex=6}),24)
 local drone=label(plate,'Drone',HEAVY,92,COAL,{Position=UDim2.fromOffset(0,14),Size=UDim2.new(1,0,0,96),Text='DRONE',
  TextXAlignment=Enum.TextXAlignment.Center,ZIndex=7})
 local revolution=label(plate,'Revolution',MONO_BOLD,18,ASH,{Position=UDim2.fromOffset(0,112),Size=UDim2.new(1,0,0,24),Text='R E V O L U T I O N',
  TextXAlignment=Enum.TextXAlignment.Center,ZIndex=7})
 local track=round(block(brand,'Track',STONE,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,198),Size=UDim2.fromOffset(400,14),ZIndex=5}),'pill')
 local fill=round(block(track,'Fill',BLUE,{Size=UDim2.fromScale(0,1),ZIndex=6}),'pill')
 local status=label(brand,'Status',MONO_BOLD,15,ASH,{Position=UDim2.fromOffset(0,220),Size=UDim2.fromOffset(560,22),
  TextXAlignment=Enum.TextXAlignment.Center,ZIndex=5})
 if flat and flat.pop then flat.pop(plate,.55,.85,.05);flat.pop(shade,.55,.85,.05) end

 -- A tip along the bottom: a white pill, a blue Tip tag.
 local tip=round(block(gui,'Tip',WHITE,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-28),Size=UDim2.fromOffset(0,40),
  AutomaticSize=Enum.AutomaticSize.X,ZIndex=5}),'pill')
 local tipPad=Instance.new('UIPadding');tipPad.PaddingLeft=UDim.new(0,5);tipPad.PaddingRight=UDim.new(0,6);tipPad.Parent=tip
 local row=Instance.new('UIListLayout');row.FillDirection=Enum.FillDirection.Horizontal;row.SortOrder=Enum.SortOrder.LayoutOrder
 row.VerticalAlignment=Enum.VerticalAlignment.Center;row.Parent=tip
 local tipTag=round(label(tip,'Tag',HEAVY,15,WHITE,{BackgroundTransparency=0,BackgroundColor3=BLUE,Size=UDim2.fromOffset(52,30),Text='Tip',LayoutOrder=1,ZIndex=6}),'pill')
 local tipText=label(tip,'Line',MONO_BOLD,16,SOOT,{Size=UDim2.fromOffset(0,40),AutomaticSize=Enum.AutomaticSize.X,LayoutOrder=2,ZIndex=6,
  TextTruncate=Enum.TextTruncate.AtEnd})
 pad(tipText,12)
 local tipLimit=Instance.new('UISizeConstraint');tipLimit.MaxSize=Vector2.new(640,40);tipLimit.Parent=tipText

 -- PLAY: a big green button on its darker lip; the key that starts it on a dark pill.
 local lip=round(block(gui,'PlayLip',GREEN_LIP,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.66,6),Size=UDim2.fromOffset(240,64),Visible=false,ZIndex=5}),16)
 local button=Instance.new('TextButton');button.Name='Play';button.AnchorPoint=Vector2.new(.5,.5);button.Position=UDim2.fromScale(.5,.66)
 button.Size=UDim2.fromOffset(240,64);button.BackgroundColor3=GREEN;button.BorderSizePixel=0;button.AutoButtonColor=false;button.Text=''
 button.Visible=false;button.ZIndex=6;button.Parent=gui;round(button,16)
 local playText=label(button,'Label',HEAVY,32,WHITE,{Size=UDim2.fromScale(1,1),Text='Play',ZIndex=8})
 local press=Instance.new('UIScale');press.Parent=button
 local hint=round(label(gui,'Hint',MONO_BOLD,15,WHITE,{BackgroundTransparency=0,BackgroundColor3=COAL,AnchorPoint=Vector2.new(.5,0),
  Position=UDim2.new(.5,0,.66,48),Size=UDim2.fromOffset(0,28),AutomaticSize=Enum.AutomaticSize.X,Visible=false,ZIndex=5}),'pill')
 pad(hint,12)
 gui.Parent=pg
 return {gui=gui,cover=cover,grid=grid,grain=nil,vignette=vignette,splashes={},brand=brand,brandScale=brandScale,
  plate=plate,shade=shade,drone=drone,revolution=revolution,track=track,fill=fill,status=status,
  tip=tipText,tipBar=tip,tipLimit=tipLimit,button=button,playText=playText,playGrain=nil,press=press,hint=hint,lip=lip,
  -- (Collected once the intro motion has settled: see step.)
  brandParts=nil,tipParts=nil}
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
 -- The wordmark is 600 wide: smaller screens scale it down to fit.
 local view=ui.gui.AbsoluteSize
 if view.X<2 and camera then view=camera.ViewportSize end
 local fit=math.clamp(math.min((view.X-32)/600,(view.Y-40)/440),.4,1)
 ui.tipLimit.MaxSize=Vector2.new(math.clamp(view.X-48-view.Y*.32-48,160,640),32)
 if s.phase=='loading' then
  local target=done/#STEPS
  s.shown+=(target-s.shown)*math.min(1,dt*5)+dt*.02
  s.shown=math.min(s.shown,target<1 and target-.01+.06 or 1)
  ui.fill.Size=UDim2.fromScale(math.clamp(s.shown,0,1),1)
  ui.status.Text=pending and STATUS[pending] or 'Ready'
  ui.brandScale.Scale=fit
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
  if ui.grid then
   if lift>=1 then ui.grid.Visible=false
   else for _,l in ipairs(ui.grid:GetChildren()) do if l:IsA('Frame') then l.BackgroundTransparency=lift end end end
  end
  ui.vignette.BackgroundTransparency=1-lift*.3
  -- Loading is done: the bar fills green, then fades with the cover.
  ui.fill.Size=UDim2.fromScale(1,1);ui.fill.BackgroundColor3=GREEN;ui.status.TextTransparency=lift
  ui.track.BackgroundTransparency=lift;ui.fill.BackgroundTransparency=lift
  ui.brand.Position=UDim2.fromScale(.5,.42-.12*lift);ui.brandScale.Scale=fit*(1-.18*lift)
  if s.phase=='title' then
   if player:GetAttribute('MA_SkipTitle')==true then startPlay() end
   local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
   local gamepad=UIS:GetLastInputType().Name:match('^Gamepad')~=nil
   ui.button.Visible=true;ui.hint.Visible=true;ui.lip.Visible=true
   local pop=ease((t-.45)/.5)
   ui.button.BackgroundTransparency=1-pop;ui.playText.TextTransparency=1-pop
   if ui.playGrain then ui.playGrain.ImageTransparency=1-.16*pop end
   ui.lip.BackgroundTransparency=1-pop
   -- Hover lifts the key off its lip; it settles a little with the music.
   local raise=s.hover and 3 or 0
   ui.button.Position=UDim2.new(.5,0,.66,-raise)
   ui.press.Scale=(.9+.1*pop)*(1+.012*math.sin(now*2.4)*pop)
   ui.hint.Position=UDim2.new(.5,0,.66,48);ui.hint.TextTransparency=1-pop;ui.hint.BackgroundTransparency=1-pop
   ui.hint.Text=touch and 'Tap' or gamepad and 'A' or 'Enter'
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
    ui.brand.Position=UDim2.fromScale(.5,.3-.06*out);ui.brandScale.Scale=fit*(.82+.1*out)
    if not ui.brandParts then ui.brandParts=collect(ui.brand);ui.tipParts=collect(ui.tipBar) end
    fade(ui.brandParts,out);fade(ui.tipParts,out)
    ui.button.BackgroundTransparency=out;ui.playText.TextTransparency=out;ui.lip.BackgroundTransparency=1
    if ui.playGrain then ui.playGrain.ImageTransparency=.84+.16*out end
    ui.button.Position=UDim2.new(.5,0,.66,5) -- pressed down onto its lip
    ui.hint.TextTransparency=1;ui.hint.BackgroundTransparency=1
    ui.vignette.BackgroundTransparency=1-.3*(1-k)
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
