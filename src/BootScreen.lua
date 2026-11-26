-- Loading and title screen (owner, Nov 25: "get this feeling like a real
-- game, such as loading screen etc"). Bundled as Interface.Boot (the client
-- bundle has no room for another top-level local).
--
-- 1. Loading: a taupe card with colour blocks at its edges, the wordmark,
--    and the colour band filling as real steps finish (world, assets,
--    character, save, client ready), never a timer.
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
-- Flat (owner, Nov 25 UI overhaul, after the reference cube film): warm
-- taupe under live grain, square blocks. With splashes of pure primary
-- colour (owner, Nov 25 later: "add splashes of color. very bright color.
-- like 255 0 0 kind of red and other primary colors. especially in the
-- loading screen. the whole thesis of the enviroment is its pretty bland,
-- but the parts that matter are super cool and colorful"): blocks of red,
-- yellow and blue reach in from the cover's edges; the wordmark is a bone
-- plate beside a red square; the loading bar under it is the colour band,
-- uncovered red, then yellow, then blue as the real steps finish. When the
-- card lifts, the edge blocks pull back out and over the plain live world
-- only the wordmark, its full band and a red PLAY stay.
local COAL=Color3.fromRGB(46,43,43)
local SOOT=Color3.fromRGB(78,73,72)
local TAUPE=Color3.fromRGB(168,160,159)
local STONE=Color3.fromRGB(208,201,200)
local BONE=Color3.fromRGB(246,244,243)
local RED=Color3.fromRGB(255,0,0)
local YELLOW=Color3.fromRGB(255,214,0)
local BLUE=Color3.fromRGB(0,64,255)
local INK=COAL
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
-- The colour blocks on the cover: where each sits, how it is sized (yy:
-- both sides measured on the screen's height, so squares stay square) and
-- the edge it grows out of and pulls back into.
local SPLASHES={
 {name='Yellow',color=YELLOW,anchor=Vector2.new(0,0),pos=UDim2.fromScale(0,0),size=UDim2.new(.36,0,0,40),axis='x',grain=.2},
 {name='Blue',color=BLUE,anchor=Vector2.new(1,0),pos=UDim2.fromScale(1,0),size=UDim2.fromScale(.3,.3),yy=true,axis='y',grain=.2},
 {name='Soot',color=SOOT,anchor=Vector2.new(1,0),pos=UDim2.new(1,0,.3,8),size=UDim2.new(.3,0,0,16),yy=true,axis='x',grain=.3},
 {name='Red',color=RED,anchor=Vector2.new(0,1),pos=UDim2.fromScale(0,1),size=UDim2.fromScale(.16,.4),yy=true,axis='y',grain=.2},
 {name='Coal',color=COAL,anchor=Vector2.new(1,1),pos=UDim2.fromScale(1,1),size=UDim2.new(.24,0,0,24),axis='x',grain=.25},
}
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

local function build(pg)
 local flat=Shops and Shops.Flat
 local function grain(parent,alpha)
  return flat and select(2,flat.grain(parent,alpha)) or nil
 end
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local cover=block(gui,'Cover',TAUPE,{Size=UDim2.fromScale(1,1),ZIndex=1})
 local coverGrain=grain(cover,.18)
 -- Over the live world on the title: a faint dark veil, so the blocks read
 -- on any sky.
 local vignette=block(gui,'Vignette',INK,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2})
 -- The colour blocks reach in from the edges, one after another.
 local splashes={}
 for i,sp in ipairs(SPLASHES) do
  local f=block(gui,'Splash'..sp.name,sp.color,{AnchorPoint=sp.anchor,Position=sp.pos,Size=sp.size,ZIndex=3,
   SizeConstraint=sp.yy and Enum.SizeConstraint.RelativeYY or Enum.SizeConstraint.RelativeXY})
  grain(f,sp.grain)
  splashes[i]={frame=f,size=sp.size,axis=sp.axis}
  if flat then flat.extend(f,sp.axis,sp.axis=='x' and sp.anchor.X or sp.anchor.Y,.8,.05+.09*(i-1)) end
 end

 -- The wordmark: a red square, a bone plate with DRONE, the band under both.
 local brand=block(gui,'Brand',BONE,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),
  Size=UDim2.fromOffset(600,184),ZIndex=5})
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local mark=block(brand,'Mark',RED,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(60,60),Size=UDim2.fromOffset(120,120),ZIndex=5})
 grain(mark,.18)
 local plate=block(brand,'Plate',BONE,{Position=UDim2.fromOffset(128,0),Size=UDim2.fromOffset(472,120),ZIndex=5,ClipsDescendants=true})
 grain(plate,.05)
 local drone=label(plate,'Drone',HEAVY,92,COAL,{Position=UDim2.fromOffset(22,0),Size=UDim2.new(1,-44,0,92),Text='DRONE',
  TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
 local revolution=label(plate,'Revolution',MONO_BOLD,15,SOOT,{Position=UDim2.fromOffset(26,88),Size=UDim2.new(1,-52,0,20),Text='R E V O L U T I O N',
  TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7})
 -- The loading bar is the band itself: a stone track, the colours uncovered
 -- from the left as the steps finish.
 local track=block(brand,'Track',STONE,{Position=UDim2.fromOffset(0,128),Size=UDim2.fromOffset(600,24),ZIndex=5})
 local fill=block(track,'Fill',STONE,{BackgroundTransparency=1,Size=UDim2.fromScale(0,1),ClipsDescendants=true,ZIndex=6})
 if flat and flat.band then flat.band(fill,.2,{Size=UDim2.fromOffset(600,24),ZIndex=6})
 else block(fill,'Band',YELLOW,{Size=UDim2.fromOffset(600,24),ZIndex=6}) end
 local status=label(brand,'Status',MONO_BOLD,13,COAL,{Position=UDim2.fromOffset(0,160),Size=UDim2.fromOffset(600,20),
  TextXAlignment=Enum.TextXAlignment.Left,ZIndex=5})
 if flat then
  flat.turnIn(mark,.7,.1)
  flat.wipe(plate,TAUPE,.7,.25,'right')
  flat.extend(track,'x',0,.9,.35)
 end

 -- A tip along the bottom: a blue TIP block, the line on bone.
 local tip=block(gui,'Tip',BONE,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-24),Size=UDim2.fromOffset(0,32),
  AutomaticSize=Enum.AutomaticSize.X,ZIndex=5})
 local row=Instance.new('UIListLayout');row.FillDirection=Enum.FillDirection.Horizontal;row.SortOrder=Enum.SortOrder.LayoutOrder;row.Parent=tip
 local tipTag=label(tip,'Tag',MONO_BOLD,13,BONE,{BackgroundTransparency=0,BackgroundColor3=BLUE,Size=UDim2.fromOffset(48,32),Text='TIP',LayoutOrder=1,ZIndex=6})
 local tipText=label(tip,'Line',MONO_BOLD,14,COAL,{Size=UDim2.fromOffset(0,32),AutomaticSize=Enum.AutomaticSize.X,LayoutOrder=2,ZIndex=6,
  TextTruncate=Enum.TextTruncate.AtEnd})
 pad(tipText,14)
 local tipLimit=Instance.new('UISizeConstraint');tipLimit.MaxSize=Vector2.new(640,32);tipLimit.Parent=tipText

 -- PLAY: a red block on a coal lip; the key that starts it on a yellow block.
 local lip=block(gui,'PlayLip',COAL,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.66,6),Size=UDim2.fromOffset(216,56),Visible=false,ZIndex=5})
 local button=Instance.new('TextButton');button.Name='Play';button.AnchorPoint=Vector2.new(.5,.5);button.Position=UDim2.fromScale(.5,.66)
 button.Size=UDim2.fromOffset(216,56);button.BackgroundColor3=RED;button.BorderSizePixel=0;button.AutoButtonColor=false;button.Text=''
 button.Visible=false;button.ZIndex=6;button.Parent=gui
 local playGrain=grain(button,.16)
 local playText=label(button,'Label',HEAVY,26,BONE,{Size=UDim2.fromScale(1,1),Text='PLAY',ZIndex=8})
 local press=Instance.new('UIScale');press.Parent=button
 local hint=label(gui,'Hint',MONO_BOLD,13,COAL,{BackgroundTransparency=0,BackgroundColor3=YELLOW,AnchorPoint=Vector2.new(.5,0),
  Position=UDim2.new(.5,0,.66,40),Size=UDim2.fromOffset(0,24),AutomaticSize=Enum.AutomaticSize.X,Visible=false,ZIndex=5})
 pad(hint,8)
 gui.Parent=pg
 return {gui=gui,cover=cover,grain=coverGrain,vignette=vignette,splashes=splashes,brand=brand,brandScale=brandScale,
  mark=mark,plate=plate,drone=drone,revolution=revolution,track=track,fill=fill,status=status,
  tip=tipText,tipBar=tip,tipLimit=tipLimit,button=button,playText=playText,playGrain=playGrain,press=press,hint=hint,lip=lip,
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
  ui.status.Text=string.upper(pending and STATUS[pending] or 'Ready')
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
  if ui.grain then ui.grain.ImageTransparency=.82+.18*lift end
  ui.vignette.BackgroundTransparency=1-lift*.3
  -- Loading is done: the band shows whole and stays with the wordmark.
  ui.fill.Size=UDim2.fromScale(1,1);ui.status.TextTransparency=lift
  if not s.retracted then
   s.retracted=true
   -- The colour blocks pull back into the edges they came out of; over the
   -- live world only the wordmark and PLAY keep their colour.
   for i,sp in ipairs(ui.splashes) do
    local goal=sp.axis=='x' and UDim2.new(0,0,sp.size.Y.Scale,sp.size.Y.Offset) or UDim2.new(sp.size.X.Scale,sp.size.X.Offset,0,0)
    TweenService:Create(sp.frame,TweenInfo.new(.7,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out,0,false,.05*(i-1)),{Size=goal}):Play()
   end
  end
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
   ui.hint.Position=UDim2.new(.5,0,.66,44);ui.hint.TextTransparency=1-pop;ui.hint.BackgroundTransparency=1-pop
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
