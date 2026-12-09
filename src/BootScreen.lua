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
-- Fifth look (owner, Dec 8, of the fourth: "this looks too much like
-- software. also the bacground should not be that. that is unsightly. just
-- make the menu camera in teh sky and show the skybox! that is cheap and
-- pretty. in the bg also have loaded drones flying across in the bg.
-- because the skybox is so bright, you can remove the text container and
-- make everything bigger"). No paper and no card: from the first frame the
-- camera is high in the open sky under the station, looking out and up at
-- the game's day skybox and turning slowly (skyView); a veil in the sky's
-- own blue covers only the moment before the world is there. The game's drones
-- cross it at different depths, some hanging a block of ore (flockStep).
-- The name, the loading line, PLAY and the words are bigger, in ink straight
-- on the sky, in the same left column. WeatherView holds the day at noon
-- while the title is up (V.TITLE_CLOCK), so the sky is bright at any hour,
-- and runs on to the real hour as you fly in.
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
-- One left column on the sky (canvas px), big, nothing behind it.
local X0=152 -- the column's left edge
local COL=760 -- the loading line's width
local BRAND_TOP=296 -- the name's first line
local BRAND_SIZE=176 -- its words
local LEAD=156 -- from the first line to the second
local LINE_Y=BRAND_TOP+LEAD+BRAND_SIZE+64 -- the loader's top (the cube rolls on the line)
local CUBE=44 -- the drone cube rolling along the line
local LINE_H=6 -- the line
local PLAY_Y=BRAND_TOP+LEAD+BRAND_SIZE+64 -- PLAY's top, where the loader was
local PLAY_W,PLAY_H,PLAY_TEXT=400,124,52
local WORDS=30 -- the step, the tip and the key: words you read, so big
local SOFT=.3 -- their ink, a little lighter than the name's
local VEIL=Color3.fromRGB(196,220,240) -- the sky's pale blue, before the sky is in
local DRONE_GREY=Color3.fromRGB(150,152,160) -- the drones are plain grey cubes
local MINT=Color3.fromRGB(110,226,190)
-- The sky camera: at world height `y`, under the station and below
-- SkyStation.SPACE_LOW (so the sky is the game's bright day sky, not the
-- space one), `out` studs from the spawn's middle (the station's rim above
-- and behind it), tilted up `pitch` so the skybox's flat horizon and the
-- fade above it stay under the bottom edge (owner, Dec 8: "tilt camera so
-- you cannot see the skybox bottom fade"; the view is 70° tall, so the
-- bottom edge is 10° up); one turn in `turn` seconds.
local SKY_CAM={y=420,out=180,pitch=math.rad(45),turn=2*math.pi/120,yaw=.6} -- (turn: owner, Dec 8, "make the camera slowly rotate so the skybox moves"; 300 s was too slow to see)
-- The drones crossing it: at most `max` at once (`first` already on their
-- way when the screen opens), a new one every `every` s, `near` to `far`
-- studs off, `speed` studs/s, in `band` of the half-height above or below
-- the middle; a share `cargo` hang an ore block (`ore` studs) on a `drop`
-- stud cable.
local FLOCK={max=3,first=2,every={3,5},near=10,far=26,speed={5,9},band={-.15,.7},cargo=.6,drop=1.9,ore={1.2,1.8}}
local ORE={Color3.fromRGB(226,104,96),Color3.fromRGB(104,168,232),Color3.fromRGB(240,196,88),Color3.fromRGB(132,206,150),
 Color3.fromRGB(184,140,226),Color3.fromRGB(176,170,160)}
local CABLE=Color3.fromRGB(40,40,46)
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
 local gui=Instance.new('ScreenGui');gui.Name='MiningAwayBoot';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=60;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 -- The sky's own pale blue over everything for the first moment, until the
 -- station's sky is in; then only the sky (step).
 local veil=Instance.new('Frame');veil.Name='Veil';veil.Size=UDim2.fromScale(1,1);veil.BorderSizePixel=0
 veil.BackgroundColor3=VEIL;veil.Parent=gui
 local canvas=Instance.new('Frame');canvas.Name='Canvas';canvas.AnchorPoint=Vector2.new(.5,.5);canvas.Position=UDim2.fromScale(.5,.5)
 canvas.Size=UDim2.fromOffset(W,H);canvas.BackgroundTransparency=1;canvas.ZIndex=2;canvas.Parent=gui
 local fit=Instance.new('UIScale');fit.Parent=canvas
 -- The name: two big lines of ink on the sky. No outline, no box.
 local brand=Instance.new('Frame');brand.Name='Brand';brand.Position=UDim2.fromOffset(X0,BRAND_TOP)
 brand.Size=UDim2.fromOffset(COL+120,LEAD+BRAND_SIZE);brand.BackgroundTransparency=1;brand.ZIndex=4;brand.Parent=canvas
 local brandScale=Instance.new('UIScale');brandScale.Parent=brand
 local brandParts={}
 for i,word in ipairs({'Drone','Revolution'}) do
  local t=text(brand,word,HEAVY,BRAND_SIZE,ink,{Text=word,Position=UDim2.fromOffset(0,(i-1)*LEAD),Size=UDim2.fromOffset(COL+120,BRAND_SIZE),
   TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
  table.insert(brandParts,t)
 end
 -- The loader: a line that fills with ink as the steps finish, a grey
 -- drone cube rolling along it, and the step in words under it.
 local loader=Instance.new('Frame');loader.Name='Loader';loader.Position=UDim2.fromOffset(X0,LINE_Y)
 loader.Size=UDim2.fromOffset(COL,120);loader.BackgroundTransparency=1;loader.ZIndex=3;loader.Parent=canvas
 local loading={}
 local function pill(o) local c=Instance.new('UICorner');c.Name='Round';c.CornerRadius=UDim.new(1,0);c.Parent=o end
 local track=Instance.new('Frame');track.Name='Track';track.Position=UDim2.fromOffset(0,CUBE+8);track.Size=UDim2.fromOffset(COL,LINE_H)
 track.BackgroundColor3=ink;track.BackgroundTransparency=.8;track.BorderSizePixel=0;track.ZIndex=3;track.Parent=loader
 pill(track);REST[track]=.8
 local fill=Instance.new('Frame');fill.Name='Fill';fill.Size=UDim2.fromOffset(0,LINE_H);fill.BackgroundColor3=ink;fill.BorderSizePixel=0
 fill.ZIndex=4;fill.Parent=track
 pill(fill)
 local cube=Instance.new('Frame');cube.Name='Drone';cube.AnchorPoint=Vector2.new(.5,.5);cube.Size=UDim2.fromOffset(CUBE,CUBE)
 cube.BackgroundColor3=DRONE_GREY;cube.BorderSizePixel=0;cube.ZIndex=5;cube.Parent=loader
 do local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,10);c.Parent=cube end
 local light=Instance.new('Frame');light.Name='Light';light.AnchorPoint=Vector2.new(.5,.5);light.Position=UDim2.fromScale(.7,.32)
 light.Size=UDim2.fromOffset(10,10);light.BackgroundColor3=MINT;light.BorderSizePixel=0;light.ZIndex=6;light.Parent=cube
 pill(light)
 local status=text(loader,'Status',BOLD,WORDS,ink,{Position=UDim2.fromOffset(0,CUBE+8+LINE_H+18),Size=UDim2.fromOffset(COL,40),TextXAlignment=Enum.TextXAlignment.Left})
 REST[status]=SOFT
 for _,o in ipairs({track,fill,cube,light,status}) do table.insert(loading,o) end
 local tipHold=Instance.new('Frame');tipHold.Name='Tip';tipHold.AnchorPoint=Vector2.new(0,1);tipHold.Position=UDim2.fromOffset(X0,H-72)
 tipHold.Size=UDim2.fromOffset(1200,72);tipHold.BackgroundTransparency=1;tipHold.ZIndex=2;tipHold.Parent=canvas
 local tip=text(tipHold,'Words',BOLD,WORDS,ink,{Size=UDim2.fromOffset(1200,72),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Bottom})
 REST[tip]=SOFT
 table.insert(loading,tip)
 -- PLAY (title only): the kit's main button, big, and the key beside it.
 -- A CanvasGroup with nothing behind it, so PLAY's whole stack fades as one.
 local menu=Instance.new('CanvasGroup');menu.Name='Menu';menu.Position=UDim2.fromOffset(X0,PLAY_Y-8)
 menu.Size=UDim2.fromOffset(COL,PLAY_H+16);menu.BackgroundTransparency=1;menu.GroupTransparency=1
 menu.ZIndex=2;menu.Visible=false;menu.Parent=canvas
 local menuScale=Instance.new('UIScale');menuScale.Parent=menu
 local button,playLabel
 local playAt=UDim2.fromOffset(0,8)
 if flat then
  local b=flat.button(menu,{text='Play',size=UDim2.fromOffset(PLAY_W,PLAY_H),pos=playAt,mesh='mint',textColor=flat.ON_MESH.mint,textSize=PLAY_TEXT,font=HEAVY,radius='pill'})
  button=b.root;playLabel=b.label
 else
  button=Instance.new('TextButton');button.Size=UDim2.fromOffset(PLAY_W,PLAY_H);button.Position=playAt;button.BackgroundColor3=MINT
  button.AutoButtonColor=false;button.Text='';button.Parent=menu
  playLabel=text(button,'Word',HEAVY,PLAY_TEXT,INK,{Text='Play'})
 end
 button.Name='Play'
 local press=Instance.new('UIScale');press.Parent=button
 local hint=text(menu,'Hint',BOLD,WORDS,ink,{Position=UDim2.fromOffset(PLAY_W+36,8),Size=UDim2.fromOffset(COL-PLAY_W-36,PLAY_H),
  TextXAlignment=Enum.TextXAlignment.Left,TextTransparency=SOFT})
 gui.Parent=pg
 return {gui=gui,veil=veil,coverParts={},dots={},fit=fit,brand=brand,brandScale=brandScale,brandParts=brandParts,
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

-- The title's camera (owner, Dec 8: "just make the menu camera in the sky
-- and show the skybox! that is cheap and pretty"). High in the open sky
-- under the station, looking out and up so only the sky shows, turning
-- slowly round (SKY_CAM).
local function skyView(world,now,s)
 local spawn=world and world:GetAttribute('StarterSpawn')
 local center=typeof(spawn)=='Vector3' and Vector3.new(spawn.X,0,spawn.Z) or Vector3.zero
 local yaw=(now-s.at)*SKY_CAM.turn+SKY_CAM.yaw
 local d=Vector3.new(math.cos(yaw),0,math.sin(yaw))
 local at=center+d*SKY_CAM.out+Vector3.yAxis*SKY_CAM.y
 return CFrame.lookAt(at,at+d*math.cos(SKY_CAM.pitch)+Vector3.yAxis*math.sin(SKY_CAM.pitch))
end

-- Drones crossing the sky behind the words (owner, Dec 8: "in the bg also
-- have loaded drones flying across in the bg"): the game's own drone
-- (ReplicatedStorage.DroneMeshes.Laser, the body every drone wears; grey
-- cubes if that model failed to load), some hanging a block of ore on a
-- cable, at different depths and both ways. Local parts under the camera,
-- gone with the screen.
local function still(o)
 for _,x in ipairs(o:GetDescendants()) do
  if x:IsA('LuaSourceContainer') then x:Destroy()
  elseif x:IsA('BasePart') then x.Anchored=true;x.CanCollide=false;x.CanQuery=false;x.CanTouch=false;x.CastShadow=false end
 end
 if o:IsA('BasePart') then o.Anchored=true;o.CanCollide=false;o.CanQuery=false;o.CanTouch=false;o.CastShadow=false end
end
local function droneTemplate()
 local folder=game:GetService('ReplicatedStorage'):FindFirstChild('DroneMeshes')
 local laser=folder and folder:FindFirstChild('Laser')
 if laser and laser:IsA('Model') then return laser end
 if folder and folder:FindFirstChild('Done') then return false end
 return nil
end
local function launch(f,camera,now,warm)
 local template=droneTemplate()
 if template==nil then return end
 local rng=f.rng
 local model
 if template then model=template:Clone()
 else
  model=Instance.new('Model')
  local p=Instance.new('Part');p.Size=Vector3.one*3.4;p.Color=Color3.fromRGB(139,139,139);p.Material=Enum.Material.SmoothPlastic;p.Parent=model
  model.PrimaryPart=p
 end
 still(model)
 model:PivotTo(CFrame.new())
 local box,size=model:GetBoundingBox()
 local below=-(box.Position.Y-size.Y/2) -- the pivot to the drone's underside
 model.Parent=f.folder
 local cargo=nil
 if rng:NextNumber()<FLOCK.cargo then
  local k=FLOCK.ore[1]+(FLOCK.ore[2]-FLOCK.ore[1])*rng:NextNumber()
  local ore=Instance.new('Part');ore.Name='Ore';ore.Size=Vector3.one*k;ore.Color=ORE[rng:NextInteger(1,#ORE)];ore.Material=Enum.Material.SmoothPlastic
  local cable=Instance.new('Part');cable.Name='Cable';cable.Size=Vector3.new(.14,FLOCK.drop,.14);cable.Color=CABLE;cable.Material=Enum.Material.SmoothPlastic
  for _,p in ipairs({ore,cable}) do p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;still(p);p.Parent=f.folder end
  cargo={ore=ore,cable=cable,k=k,spin=rng:NextNumber()*math.pi}
 end
 -- Across the view at a depth, at a height in it, left to right or back.
 -- In the camera's frame (a, b and dir), so they always cross the view:
 -- the camera circles the station 9 studs/s, and drones this near were
 -- left behind in a second when they flew in the world's.
 local view=camera.ViewportSize
 local z=FLOCK.near+(FLOCK.far-FLOCK.near)*rng:NextNumber()^.8
 local tanV=math.tan(math.rad(camera.FieldOfView)/2)
 local half=z*tanV*(view.Y>0 and view.X/view.Y or 16/9)+12
 local y=z*tanV*(FLOCK.band[1]+(FLOCK.band[2]-FLOCK.band[1])*rng:NextNumber())
 local side=rng:NextNumber()<.5 and -1 or 1
 local a,b=Vector3.new(-half*side,y,-z),Vector3.new(half*side,y,-z)
 local speed=FLOCK.speed[1]+(FLOCK.speed[2]-FLOCK.speed[1])*rng:NextNumber()
 local dur=(b-a).Magnitude/speed
 table.insert(f.list,{model=model,cargo=cargo,below=below,a=a,b=b,dir=(b-a).Unit,dur=dur,
  t0=warm and now-dur*(.3+.3*rng:NextNumber()) or now,ph=rng:NextNumber()*6.28})
end
local function flockGone(r)
 r.model:Destroy()
 if r.cargo then r.cargo.ore:Destroy();r.cargo.cable:Destroy() end
end
-- (Owner, Dec 8: "the drones from the intro should go away when you play":
-- once PLAY is pressed, `leave`, no more come and those up race off the
-- way they were going, out of view in half a second, then are cleared.)
local function flockStep(s,camera,now,dt,leave)
 local f=s.flock
 if leave and not f then return end
 if not f then
  local folder=Instance.new('Folder');folder.Name='BootDrones';folder.Parent=camera
  f={folder=folder,list={},rng=Random.new(),nextAt=0};s.flock=f
 end
 if not leave and not f.warm and droneTemplate()~=nil then
  f.warm=true
  for _=1,FLOCK.first do launch(f,camera,now,true) end
 end
 if not leave and f.warm and now>=f.nextAt and #f.list<FLOCK.max then
  f.nextAt=now+FLOCK.every[1]+(FLOCK.every[2]-FLOCK.every[1])*f.rng:NextNumber()
  launch(f,camera,now,false)
 end
 for i=#f.list,1,-1 do
  local r=f.list[i]
  if leave then r.t0-=dt*24 end -- (25 times their pace: gone in half a second)
  local u=(now-r.t0)/r.dur
  if u>=1 then flockGone(r);table.remove(f.list,i)
  else
   local cam=camera.CFrame
   local pos=cam*r.a:Lerp(r.b,u)+Vector3.yAxis*math.sin(now*1.7+r.ph)*.4
   local dir=cam:VectorToWorldSpace(r.dir)
   r.model:PivotTo(CFrame.lookAt(pos,pos+dir)*CFrame.Angles(-.08,0,math.sin(now*1.3+r.ph)*.06))
   local c=r.cargo
   if c then
    -- The block swings on its cable, trailing a little behind.
    local swing=CFrame.fromAxisAngle(dir:Cross(Vector3.yAxis),math.sin(now*2.2+r.ph)*.14-.1)
    local hang=CFrame.new(pos-Vector3.yAxis*r.below)*swing
    c.cable.CFrame=hang*CFrame.new(0,-FLOCK.drop/2,0)
    c.ore.CFrame=hang*CFrame.new(0,-FLOCK.drop-c.k/2,0)*CFrame.Angles(0,c.spin,0)
   end
  end
 end
 if leave and #f.list==0 then f.folder:Destroy();s.flock=nil end
end
local function flockClear(s)
 local f=s and s.flock
 if not f then return end
 for _,r in ipairs(f.list) do flockGone(r) end
 f.folder:Destroy()
 s.flock=nil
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
 flockClear(s)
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
  ui.fill.Size=UDim2.fromOffset(math.floor(COL*s.shown+.5),LINE_H)
  -- The drone cube rolls along the line to where it has filled: a quarter
  -- turn for every side it rolls over, its middle riding up on a corner.
  local x=math.clamp(COL*s.shown,CUBE*.5,COL-CUBE*.5)
  local turn=(x-CUBE*.5)/CUBE*90
  local a=math.rad(turn%90)
  ui.cube.Position=UDim2.fromOffset(x,CUBE+8-CUBE*.5*(math.cos(a)+math.sin(a)))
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
 -- In the sky from the first frame; the veil goes once the world is there
 -- to place the camera by (or after a few seconds whatever happens).
 if s.phase=='loading' and camera then
  if camera.CameraType~=Enum.CameraType.Scriptable then camera.CameraType=Enum.CameraType.Scriptable end
  camera.CFrame=skyView(world,now,s)
 end
 if not s.skyAt and (world or age>8) then s.skyAt=now end
 ui.veil.BackgroundTransparency=s.skyAt and ease((now-s.skyAt)/.6) or 0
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
   ui.menu.Position=UDim2.fromOffset(X0,PLAY_Y-8+math.floor(14*(1-pop)+.5))
   -- Pointed at, PLAY lifts a little.
   ui.button.Position=UDim2.fromOffset(0,8-(s.hover and 3 or 0))
   ui.press.Scale=.96+.04*pop
   ui.hint.Text=touch and 'Tap to play' or gamepad and 'Press A' or 'Press Enter'
  end
  -- The camera circles the hub, slowly, high enough to see the field.
  if camera then
   if not s.landAt and camera.CameraType~=Enum.CameraType.Scriptable then camera.CameraType=Enum.CameraType.Scriptable end
   local orbit=skyView(world,now,s)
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
 if camera then flockStep(s,camera,now,dt,s.phase~='title' and s.phase~='loading') end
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
