-- The drone bay (owner, Nov 29: "each drone should be in a visual grid in
-- this ui. you can press on a drone for a sidebar with shell and gadget.
-- there is also a scrollable backpack section ... everything is squares sort
-- of like minecraft inventory. you can drag a square from your research
-- thingy inventory into the gadget section"; "use viewport frames to show
-- the actual drones and 3d models of stuff"; "viewport models are VERY
-- laggy. also make sure you can drag off shells").
--
-- Second look (owner, Nov 29 later): "it should be tied to a building in the
-- hub" (the green block, ShopStands.hub, Interaction 'Bay'; walking away
-- closes it); "show only relevant items ... only the items you can drag on
-- ... sorted by shells and research thingys"; "the ui overall is juvenile
-- and ugly. it should be ... more mature, similar to the shop which uses
-- gradients elegantly"; "in viewports, items should have highlights and
-- other effects". So it is the Gear Shop's screen: blurred world, the ore
-- mesh panel, a dusk head with its name, the spectrum band, frosted white
-- cells under grain, small caps names. Nothing bounces, turns over or
-- shakes; things ease (Flat.tween) and nudge.
--   * the grid: a frosted square per drone body you own, its real model
--     (the crew's View_<id>, the helpers' hulls) still, at a three-quarter
--     view. A research drone shows its formula's colour and its copy's bar.
--   * the sidebar (press a drone): the drone big and turning, its name, its
--     SHELL and GADGET slots.
--   * the backpack, two rows: SHELLS on no body and FORMULAS in no drone.
--     (Your Sticky Bombs are not here: they go on no drone.)
-- In every viewport a thing is lit warm from above and wears a rim of its
-- own colour (a second viewport behind it: the same model as a white
-- silhouette, a little larger, tinted). The backpack's things float and
-- now and then glint.
-- Drag anything from a slot to a slot (Items.move, server BayMove): a shell
-- onto a body (a miner's mining shell only onto a miner, the others only
-- onto a helper), a formula onto a research drone's gadget; what was there
-- comes back to the backpack, two drones swap, and onto the backpack takes
-- it off. A tap on a backpack square puts it on the drone in the sidebar; a
-- tap on a filled sidebar slot takes it off.
--
-- Hit tests use the input's own position against AbsolutePosition (the
-- same space); the first build added the top bar inset to it, so every drop
-- landed a bar's height below the pointer and missed the slot.
local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local RS=game:GetService('ReplicatedStorage')
local B={};B.__index=B

local HEAD,PAD,GAP=48,16,8
-- (Owner, Dec 4 night: "rework the shell configure ui. it is bad and wastes
-- space": it was a fixed 960 x 680 sheet whatever you owned, two full-width
-- backpack rows under a grid that was mostly empty. Now the sheet is as tall
-- as your drones need, the squares are smaller, shells and formulas share one
-- band along the foot, and it opens with the thing to do already picked: a
-- bare drone and a shell for it, the button reading PUT ON THIS DRONE.)
local CELL=96 -- a drone's square
local SLOT=64 -- a backpack square
local SIDE=272 -- the sidebar
local CAP=18 -- a small caps line
local RIM=5 -- the rim's reach, px each side
local MAX_PARTS=48
local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
local ORDER={Research=1,Split=1,Vacuum=2,Visor=2,Shard=2,Seller=3,Cradle=3,Charger=4,Bare=5}
local NAMES={Research='RESEARCH',Vacuum='VACUUM',Seller='SELLER',Charger='CHARGER',Mining='MINER',Bare='BARE',
 Cradle='CRADLE',Visor='VISOR',Split='SPLIT',Shard='SHARD'}
local SHELL_ORDER={'Research','Vacuum','Seller','Charger','Cradle','Visor','Split','Shard','Mining'}
-- Cores (Items.CORES; owner, Dec 6): a drone's core is drawn as circles in
-- its colour, as many as it is worth: one white, two yellow, four red.
local ITEMS -- (ctx.items, set in B.new: what fits what)
local function coreDots(level)
 local core=ITEMS and (ITEMS.CORES[level] or ITEMS.CORES[1]) or {worth=1,color={255,255,255}}
 local color=Color3.fromRGB(core.color[1],core.color[2],core.color[3])
 local colors={}
 for i=1,core.worth do colors[i]=color end
 return core.worth,colors,color
end

------------------------------------------------------------------ 3d
-- A copy of a model's visible parts (the largest MAX_PARTS), anchored, with
-- nothing that moves or glows on its own.
local function copyParts(src)
 local list={}
 for _,p in ipairs(src:IsA('BasePart') and {src} or src:GetDescendants()) do
  if p:IsA('BasePart') and p.Transparency<.98 and p.Size.Magnitude<40 and p.Size.Magnitude>.08 then table.insert(list,p) end
 end
 if #list==0 then return nil end
 table.sort(list,function(a,b) return a.Size.Magnitude>b.Size.Magnitude end)
 local m=Instance.new('Model')
 for i=1,math.min(#list,MAX_PARTS) do
  local ok,c=pcall(function() return list[i]:Clone() end)
  if ok and c then
   for _,ch in ipairs(c:GetChildren()) do
    if not (ch:IsA('SpecialMesh') or ch:IsA('Decal') or ch:IsA('Texture') or ch:IsA('SurfaceAppearance')) then ch:Destroy() end
   end
   c.Anchored=true;c.CanCollide=false;c.CastShadow=false;c.LocalTransparencyModifier=0;c.Parent=m
  end
 end
 return m
end
-- The same shape, all white and lit from within: the rim's source.
local function silhouette(model)
 local m=model:Clone()
 for _,d in ipairs(m:GetDescendants()) do
  if d:IsA('BasePart') then
   d.Color=Color3.new(1,1,1);d.Material=Enum.Material.Neon;d.Transparency=0;d.Reflectance=0
   if d:IsA('MeshPart') then pcall(function() d.TextureID='' end) end
  elseif d:IsA('SpecialMesh') then d.TextureId=''
  elseif d:IsA('Decal') or d:IsA('Texture') or d:IsA('SurfaceAppearance') then d:Destroy() end
 end
 return m
end
local function block(parent,size,color,cf,material,transparency,shape)
 local p=Instance.new('Part');p.Anchored=true;p.CanCollide=false;p.CastShadow=false;p.Size=size;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Transparency=transparency or 0;p.CFrame=cf or CFrame.new()
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
-- The small dark core every drone is under its shell.
-- (Owner, Dec 4 night: a drone with no shell is a ball.)
local function core(level)
 local m=Instance.new('Model')
 local ball=block(m,Vector3.one*1.6,SOOT)
 pcall(function() ball.Shape=Enum.PartType.Ball end)
 -- (Dec 6: its eye is its core's colour: white, then yellow and red merged.)
 local _,_,color=coreDots(level or 1)
 local eye=block(m,Vector3.one*.42,color,CFrame.new(0,.12,-.68),Enum.Material.Neon)
 pcall(function() eye.Shape=Enum.PartType.Ball end)
 return m
end
-- A formula: a glass vial, lit inside in its item's colour, a dark cap.
local function vial(color)
 local m=Instance.new('Model')
 block(m,Vector3.new(1.1,1.6,1.1),Color3.fromRGB(220,236,232),CFrame.new(),Enum.Material.Glass,.55)
 block(m,Vector3.new(.8,1.15,.8),color,CFrame.new(0,-.15,0),Enum.Material.Neon)
 block(m,Vector3.new(.86,.08,.86),color:Lerp(Color3.new(1,1,1),.5),CFrame.new(0,.44,0),Enum.Material.Neon)
 block(m,Vector3.new(1.25,.3,1.25),SOOT,CFrame.new(0,.92,0))
 return m
end
-- A shell on its own: the helpers' modelled ones (DroneMeshes: the research
-- and charger shells wear the twin, HelperView), else the grey cube, marked
-- by what it does.
-- (Owner, Dec 5: "make sure the mining drone has the actual model and the
-- charger has one of the new ones": the Mining Shell is the miner's own
-- model, Laser, not a grey cube; the charger is Plated.)
local SHELL_MODEL={Vacuum='Vacuum',Seller='Puller',Research='Twin',Charger='Plated',Mining='Laser',
 Cradle='Cradle',Visor='Visor',Split='Split',Shard='Shard'}
local function shell(kind)
 if kind=='Drone' then return core() end
 local meshes=RS:FindFirstChild('DroneMeshes')
 local t=meshes and SHELL_MODEL[kind] and meshes:FindFirstChild(SHELL_MODEL[kind])
 local m=t and copyParts(t)
 if m then
  -- The research formula's vial held between the twin's halves, the top
  -- lifted to fit it (as HelperView does, here for a Sticky Formula's).
  if kind=='Research' then
   local vial=Vector3.new(.85,1,.85)
   local open=math.max(0,vial.Y+.16-.68)
   for _,p in ipairs(m:GetChildren()) do
    if p:IsA('BasePart') and p.Name=='Twin_Top_Shell' then p.CFrame+=Vector3.yAxis*open end
   end
   block(m,vial,Color3.fromRGB(220,236,232),t:GetPivot()*CFrame.new(0,open*.5,0),Enum.Material.Glass,.5)
  end
  return m
 end
 m=Instance.new('Model')
 block(m,Vector3.one*2.1,GREY)
 if kind=='Research' then
  block(m,Vector3.new(.9,.7,.9),Color3.fromRGB(220,236,232),CFrame.new(0,1.4,0),Enum.Material.Glass,.5)
 elseif kind=='Charger' then
  block(m,Vector3.new(.5,.5,.5),SOOT,CFrame.new(0,-1.3,0))
 end
 return m
end
-- A view onto one model: a holder frame with the model's ViewportFrame
-- and, behind it, its rim (a larger viewport of the silhouette, tinted).
local function viewport(parent,z,props)
 local holder=Instance.new('Frame');holder.BackgroundTransparency=1;holder.BorderSizePixel=0;holder.Size=UDim2.fromScale(1,1);holder.ZIndex=z
 for k,v in pairs(props or {}) do holder[k]=v end
 local function frame(zz)
  local vp=Instance.new('ViewportFrame');vp.BackgroundTransparency=1;vp.BorderSizePixel=0;vp.ZIndex=zz
  local cam=Instance.new('Camera');cam.FieldOfView=28;cam.Parent=vp;vp.CurrentCamera=cam
  vp.Parent=holder
  return vp,cam
 end
 local rim,rimCam=frame(z)
 rim.Position=UDim2.fromOffset(-RIM,-RIM);rim.Size=UDim2.new(1,RIM*2,1,RIM*2)
 rim.Ambient=Color3.new(1,1,1);rim.LightColor=Color3.new(1,1,1);rim.ImageTransparency=.4;rim.Visible=false
 local vp,cam=frame(z+1)
 vp.Size=UDim2.fromScale(1,1)
 -- Warm key light from above and in front, a cool fill: depth and a highlight.
 vp.Ambient=Color3.fromRGB(150,146,164);vp.LightColor=Color3.fromRGB(255,246,230);vp.LightDirection=Vector3.new(-.5,-1,-.7)
 holder.Parent=parent
 return {holder=holder,vp=vp,cam=cam,rim=rim,rimCam=rimCam,angle=.75,speed=.5}
end
-- The camera stands just far enough off that the thing fills its square at
-- every turn (owner, Dec 3: "shells should be larger in their containers,
-- they should not have like 50% padding"): what it needs up and down (its
-- height seen from above, and its footprint tipped toward you) and across
-- (its footprint's diagonal), against the square's own shape.
local function aim(v,tilt)
 if not v.model then return end
 tilt=tilt or .42
 local e=math.atan(tilt)
 local abs=v.holder.AbsoluteSize
 local aspect=v.aspect or (abs.Y>1 and abs.X/abs.Y) or 1
 local up=v.halfY*math.cos(e)+v.across*math.sin(e)
 local reach=math.max(up,v.across/aspect)/math.tan(math.rad(v.cam.FieldOfView*.5))*1.05+v.across*.2
 local d=reach/math.sqrt(1+tilt*tilt)
 local cf=CFrame.lookAt(v.center+Vector3.new(math.sin(v.angle)*d,d*tilt,math.cos(v.angle)*d),v.center)
 v.cam.CFrame=cf
 -- (The rim's camera sees the same; its frame is larger, so the shape is.)
 v.rimCam.CFrame=cf
end
local function show(v,model)
 if v.model then v.model:Destroy() end
 if v.ghost then v.ghost:Destroy();v.ghost=nil end
 v.model=model
 if not model then v.rim.Visible=false;return end
 model.Parent=v.vp
 local cf,size=model:GetBoundingBox()
 v.center=cf.Position;v.radius=math.max(.6,size.Magnitude*.5)
 -- (Across: a modelled shell is round or near it, so its widest side; a
 -- thing made of plain blocks has corners, so its diagonal.)
 local boxy=model:FindFirstChildWhichIsA('MeshPart',true)==nil
 v.halfY=size.Y*.5
 v.across=math.max(.3,boxy and math.sqrt(size.X*size.X+size.Z*size.Z)*.5 or math.max(size.X,size.Z)*.575)
 v.ghost=silhouette(model);v.ghost.Parent=v.rim
 v.rim.Visible=v.rimOn==true
 aim(v)
end
-- The rim: a colour, or nil for none.
local function rim(v,color,alpha)
 -- (Unchanged: nothing to set; it is called every frame for the grid.)
 if v.rimColor==color and v.rimAlpha==alpha and v.rimOn==(color~=nil) then return end
 v.rimColor,v.rimAlpha=color,alpha
 v.rimOn=color~=nil
 v.rim.Visible=v.rimOn and v.model~=nil
 if color then v.rim.ImageColor3=color;v.rim.ImageTransparency=alpha or .4 end
end
local function turn(v,dt,tilt)
 if not v.model then return end
 v.angle+=dt*v.speed
 aim(v,tilt)
end
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end

------------------------------------------------------------------ build
function B.new(ctx)
 local F=ctx.flat
 ITEMS=ctx.items
 local self={ctx=ctx,F=F,cells={},rows={},open=false}
 setmetatable(self,B)
 local gui=F.new('ScreenGui',ctx.parent,{Name='DroneBay',ResetOnSpawn=false,DisplayOrder=30,Enabled=false,
  ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None})
 self.gui=gui
 local veil=F.new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=F.C.bone,BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=1,Selectable=false})
 -- (Only a press outside the panel closes it.)
 veil.Activated:Connect(function(input)
  local at=input and Vector2.new(input.Position.X,input.Position.Y)
  if at and not self:inside(self.panel,at,8) then self:close() end
 end)
 self.veil=veil
 local panel=F.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=F.C.bone,ZIndex=2,ClipsDescendants=true})
 -- (Owner, Dec 3: "remove that rainbow bg". The panel is dusk: the frosted
 -- squares and what is in them are the light things on it. It is laid out
 -- at one size and scaled down to fit a short screen.)
 F.mesh(panel,'dusk')
 self.panel=panel
 self.scale=F.new('UIScale',panel,{})
 local head=F.block(panel,F.C.soot,{Name='Head',Size=UDim2.new(1,0,0,HEAD),ZIndex=3});F.mesh(head,'dusk');F.depth(head,{pattern='cubes',tone='dark',outline=false})
 self.title=F.text(head,'DRONE BAY',14,F.ON_MESH.dusk,{FontFace=F.MONO_BOLD,Position=UDim2.fromOffset(PAD,0),Size=UDim2.new(.5,-PAD,1,0),ZIndex=4})
 F.depthText(self.title)
 self.count=F.text(head,'',14,F.ON_MESH.dusk,{FontFace=F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Right,TextTransparency=.35,
  Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,-HEAD-PAD,1,0),ZIndex=4})
 -- Your drone cores, beside the title (owner, Dec 3: "in your inventory at
 -- the drones section next to the drones text draw these circles and it goes
 -- Drone cores: 4"): one white circle a drone (Flat.cores), then the count.
 -- Placed in refresh, once the title and the count are known.
 self.cores=F.cores(head,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,PAD,.5,0),Size=UDim2.fromOffset(0,14),ZIndex=4})
 local close=F.button(head,{size=UDim2.fromOffset(HEAD,HEAD),color=F.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);F.cross(close.root,F.C.bone,2)
 -- (Owner, Dec 5: "the shells should be bought in the shell shop . drones
 -- from elsewhere": here. One button in the title bar buys a bare drone, at
 -- its next price; painted in refresh.)
 self.buy=F.button(head,{text='',textSize=13,size=UDim2.fromOffset(176,HEAD),mesh='gold',depth=false,onClick=function() self:buyDrone() end})
 self.buy.root.Name='BuyDrone';self.buy.root.AnchorPoint=Vector2.new(1,0);self.buy.root.Position=UDim2.new(1,-HEAD,0,0)
 -- The merge machine (owner, Dec 6: "you unlock the merge machine after you
 -- get like 4 drones. and it lets you merge drone cores into a different
 -- colored core"). Its button is in the title bar once you have
 -- Items.MERGE_AT cores; it opens a sheet over the drones with one line a
 -- recipe: two drones of one core colour, the core they make, and MERGE.
 self.mergeBtn=F.button(head,{text='MERGE',textSize=13,size=UDim2.fromOffset(96,HEAD),mesh='mint',depth=false,onClick=function() self:toggleMerge() end})
 self.mergeBtn.root.Name='Merge';self.mergeBtn.root.AnchorPoint=Vector2.new(1,0);self.mergeBtn.root.Position=UDim2.new(1,-HEAD-176,0,0);self.mergeBtn.root.Visible=false
 local sheet=F.new('TextButton',panel,{Name='MergeMachine',Text='',AutoButtonColor=false,BackgroundColor3=F.C.soot,ZIndex=20,Visible=false,Selectable=false})
 F.mesh(sheet,'dusk')
 self.mergeSheet=sheet
 local mt=F.text(sheet,'MERGE MACHINE',20,F.ON_MESH.dusk,{FontFace=F.HEAVY,Position=UDim2.fromOffset(PAD*2,PAD),Size=UDim2.new(1,-PAD*4,0,28),ZIndex=22})
 F.depthText(mt)
 F.text(sheet,'Two drones with the same core become one drone with a stronger core. What they wore goes to the backpack.',14,F.ON_MESH.dusk,
  {Position=UDim2.fromOffset(PAD*2,PAD+32),Size=UDim2.new(1,-PAD*4,0,40),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=22})
 self.mergeRows={}
 for level=1,#ITEMS.CORES-1 do
  local y=PAD+84+(level-1)*(64+GAP)
  local line=F.new('Frame',sheet,{Name='Recipe'..level,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,Position=UDim2.fromOffset(PAD*2,y),Size=UDim2.new(1,-PAD*4,0,64),ZIndex=21})
  F.grain(line,.05,21)
  local x=PAD
  local function dots(lv)
   local n,colors=coreDots(lv)
   local c=F.cores(line,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,x,.5,0),Size=UDim2.fromOffset(0,28),ZIndex=22})
   x+=c.set(n,28,nil,nil,colors)
  end
  local function word(text)
   F.text(line,text,24,F.C.soot,{FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(x,0),Size=UDim2.new(0,32,1,0),ZIndex=22})
   x+=32
  end
  dots(level);word('+');dots(level);word('=');dots(level+1)
  local have=F.text(line,'',12,F.C.soot,{FontFace=F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),
   Position=UDim2.new(1,-PAD-128-PAD,0,0),Size=UDim2.new(0,140,1,0),ZIndex=22})
  local go=F.button(line,{text='MERGE',textSize=14,size=UDim2.fromOffset(128,48),mesh='mint',onClick=function() self:merge(level) end})
  go.root.Name='Go';go.root.AnchorPoint=Vector2.new(1,.5);go.root.Position=UDim2.new(1,-GAP,.5,0);go.root.ZIndex=22
  self.mergeRows[level]={line=line,have=have,go=go}
 end
 -- The drones.
 local grid=F.new('ScrollingFrame',panel,{Name='Drones',BackgroundTransparency=1,ZIndex=3,ScrollingDirection=Enum.ScrollingDirection.Y,
  ScrollBarThickness=4,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false,
  VerticalScrollBarInset=Enum.ScrollBarInset.None})
 F.new('UIGridLayout',grid,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(CELL,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',grid,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD),PaddingTop=UDim.new(0,PAD),PaddingBottom=UDim.new(0,PAD)})
 self.grid=grid
 -- The sidebar: a frosted column with the drone big, its name, its slots.
 local side=F.new('Frame',panel,{Name='Side',BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=6,ClipsDescendants=true,Visible=false})
 F.grain(side,.05,6)
 self.side=side
 self.big=viewport(side,8,{Name='Drone'});self.big.speed=.4
 self.sideName=F.text(side,'',16,F.C.soot,{FontFace=F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.new(1,-PAD*2,0,22),ZIndex=8})
 local function slot(name,caption)
  local s=F.new('TextButton',side,{Name=name,Text='',AutoButtonColor=false,BackgroundColor3=F.C.paper,BackgroundTransparency=.1,ZIndex=8,Selectable=false})
  F.grain(s,.06,8)
  -- (Where what you hold can go, the slot turns mint.)
  local glow=F.mesh(s,'mint',{ZIndex=8,ImageTransparency=1})
  s.BackgroundColor3=F.C.paper -- (the mesh tints its parent)
  local v=viewport(s,10,{Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8)})
  local cap=F.text(side,caption,11,F.C.ash,{FontFace=F.MONO_BOLD,Size=UDim2.fromOffset(120,CAP),ZIndex=8})
  F.new('UIScale',s,{})
  return {button=s,glow=glow,view=v,caption=cap}
 end
 self.shellSlot=slot('Shell','SHELL')
 self.gadgetSlot=slot('Gadget','GADGET')
 -- The copy's progress, along the gadget slot's foot.
 self.gadgetBar=F.block(self.gadgetSlot.button,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,0),Size=UDim2.new(0,0,0,4),ZIndex=12})
 self:hookDrag(self.shellSlot.button,function() return self:slotPick('shell') end)
 self:hookDrag(self.gadgetSlot.button,function() return self:slotPick('gadget') end)
 -- What you pressed, in words, and the one thing you can do with it. (Owner,
 -- Dec 3: "it is very confusing because clicking stuff does different
 -- things ... clicking a research thingy should give a description of it.
 -- not just put it in something".) A press on anything only shows it here;
 -- this button, which says what it will do, is what moves it. (Dragging
 -- still moves a thing straight there.)
 self.infoTitle=F.text(side,'',13,F.C.soot,{Name='InfoTitle',FontFace=F.MONO_BOLD,ZIndex=8,TextTruncate=Enum.TextTruncate.AtEnd})
 self.infoText=F.text(side,'',13,F.C.soot,{Name='InfoText',ZIndex=8,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,TextTransparency=.2})
 self.act=F.button(side,{text='',textSize=13,size=UDim2.fromOffset(120,40),mesh='mint',onClick=function() self:doAct() end})
 self.act.root.Name='Act';self.act.root.ZIndex=8
 -- (Opened from the HUD's square you only look.)
 self.lock=F.text(side,'Looking only  ·  change drones at the Drone Bay',12,F.C.ash,{Name='Lock',ZIndex=8,TextXAlignment=Enum.TextXAlignment.Center,TextWrapped=true,Visible=false})
 -- The backpack: a hairline, then a row of shells and a row of formulas.
 local bag=F.new('Frame',panel,{Name='Backpack',BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=3})
 F.block(bag,F.C.bone,{Name='Rule',Size=UDim2.new(1,0,0,1),BackgroundTransparency=.8,ZIndex=3})
 self.bagFrame=bag
 local function row(key,caption)
  local cap=F.text(bag,caption,11,F.ON_MESH.dusk,{FontFace=F.MONO_BOLD,Size=UDim2.new(1,-PAD*2,0,CAP),ZIndex=4})
  local list=F.new('ScrollingFrame',bag,{Name=key,BackgroundTransparency=1,ZIndex=4,ScrollingDirection=Enum.ScrollingDirection.X,
   ScrollBarThickness=3,ScrollBarImageColor3=F.C.ash,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,Selectable=false,
   HorizontalScrollBarInset=Enum.ScrollBarInset.None})
  F.new('UIListLayout',list,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,GAP),SortOrder=Enum.SortOrder.LayoutOrder})
  F.new('UIPadding',list,{PaddingLeft=UDim.new(0,PAD),PaddingRight=UDim.new(0,PAD)})
  local r={key=key,caption=cap,label=caption,list=list,squares={}}
  self.rows[key]=r
  return r
 end
 row('shell','SHELLS')
 row('gadget','FORMULAS')
 -- What you drag, above everything: the thing itself, rimmed in white.
 local held=F.new('Frame',gui,{Name='Held',BackgroundTransparency=1,Size=UDim2.fromOffset(SLOT+16,SLOT+16),AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=40})
 F.new('UIScale',held,{})
 self.held=held;self.heldView=viewport(held,42);self.heldView.speed=1.6
 rim(self.heldView,Color3.new(1,1,1),.2)
 UIS.InputBegan:Connect(function(input)
  if self.open and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then self:close() end
 end)
 UIS.InputChanged:Connect(function(input) self:dragMove(input) end)
 UIS.InputEnded:Connect(function(input) self:dragEnd(input) end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if self.open then self:layout() end end)
 -- On the HUD, by the sound button: a small square with a drone on it (a
 -- grey cube and its green eye). It opens this screen to look at only
 -- (owner, Dec 3: "a little square ui on the screen that opens the
 -- inventory. which DOES NOT let you reconfigure your drones, but lets you
 -- see them").
 -- (Dec 3 later: the HUD's menu row has BAY; this square is not made.)
 if false and ctx.hud then
  local b=F.button(ctx.hud,{size=UDim2.fromOffset(40,40),color=F.C.bone,onClick=function()
   if self.open then self:close() elseif not (ctx.blocked and ctx.blocked()) then self:openBay(nil,true) end
  end})
  b.root.Name='YourDrones';b.root.AnchorPoint=Vector2.new(1,0);b.root.Position=UDim2.new(1,-132,0,16);b.root.Visible=false
  local cube=F.block(b.root,SOOT,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,4),Size=UDim2.fromOffset(18,14),ZIndex=b.root.ZIndex+2})
  F.block(cube,Color3.fromRGB(150,236,200),{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.45),Size=UDim2.fromOffset(10,2)})
  -- (Its rotor: a stem and a bar over it, so it is a drone and not a box.)
  F.block(b.root,SOOT,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,.5,-3),Size=UDim2.fromOffset(2,4),ZIndex=b.root.ZIndex+2})
  F.block(b.root,SOOT,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,.5,-7),Size=UDim2.fromOffset(26,2),ZIndex=b.root.ZIndex+2})
  self.launcher=b.root
 end
 return self
end
function B:inside(o,point,slack)
 local p,s=o.AbsolutePosition,o.AbsoluteSize
 local k=slack or 0
 return o.Visible and point.X>=p.X-k and point.X<=p.X+s.X+k and point.Y>=p.Y-k and point.Y<=p.Y+s.Y+k
end
function B:play(name,opts) if self.ctx.audio then self.ctx.audio:play(name,nil,opts) end end
-- A small ease up and back: a thing landing.
function B:pop(o,k)
 local s=o:FindFirstChildOfClass('UIScale') or self.F.new('UIScale',o,{})
 s.Scale=k or 1.06;self.F.tween(s,.4,{Scale=1})
end
-- No: a short sideways nudge.
function B:nudge(o)
 if o:GetAttribute('Nudging') then return end
 o:SetAttribute('Nudging',true)
 local base=o.Position
 for i,dx in ipairs({-5,4,-2,0}) do
  task.delay(.035*i,function()
   if o.Parent then o.Position=base+UDim2.fromOffset(dx,0) end
   if dx==0 then o:SetAttribute('Nudging',nil) end
  end)
 end
end
function B:refuse(o) if o then self:nudge(o) end;self:play('geode_reject',{level=.25}) end

------------------------------------------------------------------ data
function B:gear(p)
 local Shops=self.ctx.shops
 return self.ctx.items.gearShells(function(id) return Shops.gearLevel(p,id) end,p.introNoFree)
end
function B:fleetSet(p)
 local out={}
 for _,e in ipairs(p.fleet or {}) do if type(e)=='table' and e.id then out[e.id]=true end end
 return out
end
-- Your drones: the helper bodies (research shells first), then the crew's
-- miners. ref: what the server calls it ('B<i>' or 'C<id>').
function B:drones(p)
 local Items=self.ctx.items
 local me=Players.LocalPlayer
 local out={}
 local bodies=Items.bodies(p,self:gear(p))
 local folder=self.ctx.net and self.ctx.net:FindFirstChild('Helpers')
 local confs={}
 if folder and me then
  for _,conf in ipairs(folder:GetChildren()) do
   if conf:GetAttribute('Owner')==me.UserId then confs[conf:GetAttribute('Index') or 0]=conf end
  end
 end
 for i,body in ipairs(bodies) do
  local kind=body.shell or 'Bare'
  local conf=confs[i]
  local level=Items.coreLevel(body)
  table.insert(out,{key='B'..i..':'..kind..':'..level,ref='B'..i,helper=true,index=i,kind=kind,shell=body.shell,gadget=body.gadget,core=level,linked=body.crew~=nil,
   research=Items.job(body.shell)=='Research',conf=conf and (conf:GetAttribute('Shell') or conf:GetAttribute('Kind'))==kind and conf or nil,order=(ORDER[kind] or 6)*100+i})
 end
 local bare=type(p.items)=='table' and type(p.items.bare)=='table' and p.items.bare or {}
 -- (Dec 3, the intro: a new start's starter miners come one Mining Shell at
 -- a time; the ones not bought yet are not in the bay.)
 local starters=tonumber(p.starterDrones) or 0
 local bought=p.newStart and self.ctx.shops.gearLevel(p,'miner') or math.huge
 for i,e in ipairs(p.fleet or {}) do
  if type(e)=='table' and e.id and (i>starters or i<=bought) then
   -- (A parked miner is the ball it left, a body above: Items.move.)
   if bare[e.id]~=true then
    table.insert(out,{key='C'..e.id,ref='C'..e.id,crew=true,id=e.id,kind='Mining',shell='Mining',core=1,order=1000+i})
   end
  end
 end
 table.sort(out,function(a,b) return a.order<b.order end)
 return out
end
function B:droneModel(d)
 local fx=self.ctx.localFX
 local src
 if fx and d.shell then
  if d.crew then src=fx:FindFirstChild('View_'..tostring(d.id))
  elseif d.conf then
   local f=fx:FindFirstChild('HelperDrones')
   local m=f and f:FindFirstChild('Helper_'..d.conf.Name)
   src=m and (m:FindFirstChild('Hull') or m)
  end
 end
 local model=src and copyParts(src)
 if model then return model end
 if not d.shell then return core(d.core) end
 return shell(d.shell)
end
function B:thingColor(t)
 local Items=self.ctx.items
 if t.what=='shell' then
  local s=Items.SHELLS and Items.SHELLS[t.kind]
  return s and rgb(s.color) or GREY
 end
 local item=Items.ITEMS[t.kind]
 return item and rgb(item.color) or GREY
end
function B:thingModel(t)
 if t.what=='shell' then return shell(t.kind) end
 return vial(self:thingColor(t))
end
local function droneName(d)
 return (NAMES[d.kind] or string.upper(tostring(d.kind)))
end

------------------------------------------------------------------ cells
function B:cell(d,i)
 local F=self.F
 local c=self.cells[d.key]
 if not c then
  local b=F.new('TextButton',self.grid,{Name=d.key,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,ZIndex=4,Selectable=false})
  F.grain(b,.05,4)
  local v=viewport(b,5,{Position=UDim2.fromOffset(6,4),Size=UDim2.new(1,-12,1,-26)})
  local name=F.text(b,droneName(d),11,F.C.soot,{FontFace=F.MONO_BOLD,Position=UDim2.new(0,10,1,-22),Size=UDim2.new(1,-20,0,16),ZIndex=7,
   TextTruncate=Enum.TextTruncate.AtEnd})
  -- The one in the sidebar: a soot rule along the foot.
  local mark=F.block(b,F.C.soot,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,3),ZIndex=8,Visible=false})
  -- A research drone's gadget: a square of its formula's colour (outlined
  -- when empty) and the copy's bar.
  local badge=F.block(b,Color3.new(1,1,1),{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,10),Size=UDim2.fromOffset(10,10),ZIndex=7,Visible=false})
  local badgeLine=F.new('UIStroke',badge,{Color=F.C.ash,Thickness=1,LineJoinMode=Enum.LineJoinMode.Miter})
  local bar=F.block(b,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(0,0,0,3),ZIndex=9,Visible=false})
  local scale=F.new('UIScale',b,{})
  -- Its core, top left (shown once the merge machine is open).
  local dots=F.cores(b,{Position=UDim2.fromOffset(8,6),Size=UDim2.fromOffset(0,12),ZIndex=7})
  local n,colors=coreDots(d.core or 1)
  dots.set(n,10,nil,nil,colors);dots.root.Visible=false
  c={d=d,button=b,view=v,name=name,mark=mark,badge=badge,badgeLine=badgeLine,bar=bar,scale=scale,dots=dots}
  self:hookDrag(b,function() return self:cellPick(c) end)
  self.cells[d.key]=c
  show(v,self:droneModel(d))
  -- (They fade up one after another as the bay opens.)
  b.BackgroundTransparency=1;name.TextTransparency=1
  task.delay(.025*i,function()
   if b.Parent then F.tween(b,.4,{BackgroundTransparency=.3});F.tween(name,.4,{TextTransparency=0}) end
  end)
 end
 c.d=d
 c.name.Text=droneName(d)
 c.button.LayoutOrder=i
 return c
end
function B:selectedCell()
 for _,c in pairs(self.cells) do if c.d.ref==self.selected then return c end end
 return nil
end
function B:select(ref)
 self.info=nil
 if self.selected==ref and self.side.Visible then self:refresh();return end
 self.selected=ref
 self:play('click',{level=.5,pitch=1.15})
 self.shownBig=nil
 self:refresh()
 self:layout()
end

------------------------------------------------------------------ drag
-- Squares you can press (a tap) or pick up (a drag). pick() returns
-- {tap=fn, drag={what, kind, from}} (either may be nil).
function B:hookDrag(button,pick)
 button.InputBegan:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  if self.press then return end
  local what=pick()
  if not what then return end
  self.press={input=input,start=self:pointer(input),what=what,button=button,at=os.clock()}
 end)
end
-- Where the input is, in the space AbsolutePosition uses.
function B:pointer(input)
 return Vector2.new(input.Position.X,input.Position.Y)
end
function B:scrolling(on)
 self.grid.ScrollingEnabled=on
 for _,r in pairs(self.rows) do r.list.ScrollingEnabled=on end
end
function B:dragMove(input)
 local pr=self.press
 if not pr then return end
 if input.UserInputType~=Enum.UserInputType.MouseMovement and input~=pr.input then return end
 local at=self:pointer(input)
 if not pr.dragging and pr.what.drag and (at-pr.start).Magnitude>6 then
  pr.dragging=true
  self:scrolling(false)
  self.held.Visible=true
  show(self.heldView,self:thingModel(pr.what.drag))
  rim(self.heldView,self:thingColor(pr.what.drag):Lerp(Color3.new(1,1,1),.4),.15)
  local s=self.held:FindFirstChildOfClass('UIScale');s.Scale=.8;self.F.tween(s,.25,{Scale=1})
  self:play('click',{level=.4,pitch=1.4})
 end
 if pr.dragging then
  local origin=self.gui.AbsolutePosition
  self.held.Position=UDim2.fromOffset(at.X-origin.X,at.Y-origin.Y)
  self.hover=self:dropTarget(at,pr.what.drag)
 end
end
function B:dragEnd(input)
 local pr=self.press
 if not pr then return end
 if input~=pr.input and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 self.press=nil
 if pr.dragging then
  self.held.Visible=false
  self:scrolling(true)
  local target=self:dropTarget(self:pointer(input),pr.what.drag)
  self.hover=nil
  if not self:drop(pr.what.drag,target) then self:refuse(pr.button) end
  self:paintInfo()
 elseif pr.what.tap and os.clock()-pr.at<.6 then
  pr.what.tap()
 end
end
-- Whether a thing could go on drone d.
local function fits(t,d)
 if t.what=='gadget' then return d.research==true end
 if t.what=='shell' then
  -- (any body: a Mining Shell makes it a miner)
  -- (Dec 6: whose core is worth the cores the shell needs; a miner is a
  -- white core.)
  if d.helper~=true then return false end
  if t.kind=='Mining' and (d.core or 1)>1 then return false end
  return ITEMS.shellFits(t.kind,{core=d.core})
 end
 return false
end
-- What lies under the pointer: {ref, button} for a drone (or its sidebar
-- slot), {bag=true} for the backpack, or nil.
function B:dropTarget(at,t)
 if not t then return nil end
 local sel=self:selectedCell()
 if self.side.Visible and sel then
  local slot=t.what=='shell' and self.shellSlot or t.what=='gadget' and self.gadgetSlot or nil
  -- (A little slack round the slot: a near miss still lands.)
  if slot and slot.button.Visible and self:inside(slot.button,at,10) then return fits(t,sel.d) and {ref=sel.d.ref,button=slot.button} or nil end
  if self:inside(self.side,at) then return nil end
 end
 if self:inside(self.bagFrame,at) then return {bag=true,button=self.rows[t.what] and self.rows[t.what].list or self.bagFrame} end
 if self:inside(self.grid,at) then
  for _,c in pairs(self.cells) do
   if self:inside(c.button,at) then return fits(t,c.d) and {ref=c.d.ref,button=c.button} or nil end
  end
 end
 return nil
end
-- Carry it out: on the profile copy at once, then to the server.
function B:drop(t,target)
 if not t or not target then return false end
 local p=self.ctx.profile()
 if not p then return false end
 local to=target.ref
 if target.bag then if t.from==nil then return true end;to=nil end
 if t.from~=nil and t.from==to then return true end
 local Items=self.ctx.items
 if not Items.move(p,t.what,t.from,to,t.kind,self:gear(p),self:fleetSet(p)) then return false end
 self.ctx.send('BayMove',{what=t.what,from=t.from,to=to,kind=t.kind})
 if not target.bag and target.button then self:pop(target.button,1.05) end
 self:play('parcel_latch',{level=.5,pitch=1.15})
 self:play('crystal_release_tink',{level=.35,pitch=t.what=='shell' and 1 or 1.4})
 self.shownBig=nil;self.info=nil
 self:refresh()
 return true
end
function B:cellPick(c)
 local d=c.d
 local what={tap=function() self:select(d.ref) end}
 if d.shell and not self.viewOnly then what.drag={what='shell',kind=d.shell,from=d.ref} end
 return what
end
-- Show a thing in the sidebar's words. t: {what, kind, from} (from: the
-- drone it is on, nil in the backpack).
function B:inspect(t)
 local same=self.info and self.info.what==t.what and self.info.kind==t.kind and self.info.from==t.from
 self.info=not same and t or nil
 self:play('click',{level=.45,pitch=1.3})
 self:refresh()
end
function B:isInfo(what,kind,from)
 local t=self.info
 return t~=nil and t.what==what and t.kind==kind and t.from==from
end
-- The button: take the shown thing off its drone, or put it on this one.
function B:doAct()
 local t=self.info
 local c=self:selectedCell()
 if not t or not c or self.viewOnly then return end
 local ok
 if t.from then ok=self:drop(t,{bag=true,button=self.bagFrame})
 elseif fits(t,c.d) then
  local slot=t.what=='shell' and self.shellSlot or self.gadgetSlot
  ok=self:drop(t,{ref=c.d.ref,button=slot.button})
 end
 if not ok then self:refuse(self.act.root) end
 self:paintInfo()
end
local SHAPE={crater='sticks, then blows a bowl',ring='thumps, then a wave lifts the top layer off',chain='lightning hops from rock to rock',
 well='pulls the rubble in and eats a deep bowl',line='cuts a long straight trench where you aim',column='a beam from the sky drills to the bottom'}
local MINING='Mines rock with its laser. Fits any drone.'
function B:shellWords(kind)
 if kind=='Mining' then return self:canMerge() and 'Mines rock with its laser. Fits a white core.' or MINING end
 local line=self.ctx.shops.STOCK_BY_ID and self.ctx.shops.STOCK_BY_ID[kind]
 local need=ITEMS.SHELL[kind] and ITEMS.SHELL[kind].cores or 1
 if line and need>1 then
  local core=ITEMS.CORES[ITEMS.shellCore(kind)]
  return line.blurb..'. Needs '..need..' cores: a '..string.lower(core.name)..' core, made at MERGE.'
 end
 return line and (line.blurb..'. Fits any drone.') or ''
end
-- The merge machine.
function B:canMerge()
 local p=self.ctx.profile()
 return p~=nil and self.ctx.shops.mergeOpen(p)
end
function B:toggleMerge()
 self.merging=not self.merging
 self:play('click',{level=.5,pitch=self.merging and 1.2 or 1})
 self:refresh()
end
function B:merge(level)
 local p=self.ctx.profile()
 local row=self.mergeRows[level]
 if not p or self.viewOnly or not self:canMerge() then if row then self:refuse(row.go.root) end;return end
 if not ITEMS.merge(p,level,self:gear(p)) then self:refuse(row.go.root);return end
 self.ctx.send('BayMerge',{level=level})
 self:pop(row.line,1.03)
 self:play('parcel_latch',{level=.55,pitch=.9})
 self:play('sale_gem',{level=.5,pitch=1+level*.12})
 self.selected=nil;self.shownBig=nil;self.info=nil
 self:refresh()
end
function B:paintMerge(p)
 local open=self:canMerge() and not self.viewOnly
 self.mergeBtn.root.Visible=open
 if not open then self.merging=false end
 self.mergeSheet.Visible=self.merging==true
 local words=self.merging and 'DRONES' or 'MERGE'
 if self.mergeShown~=words then self.mergeShown=words;self.mergeBtn.set(words,self.F.C.soot,self.F.ON_MESH.mint,true) end
 if not self.merging then return end
 for level,row in ipairs(self.mergeRows) do
  local n=#ITEMS.mergeable(p,level,self:gear(p))
  local can=n>=2
  local name=string.upper(ITEMS.CORES[level].name)
  local mark=name..n..tostring(can)
  if row.mark~=mark then
   row.mark=mark
   row.have.Text='YOU HAVE '..n..' '..name
   row.go.set(can and 'MERGE' or 'NEED 2',can and self.F.C.soot or self.F.C.stone,can and self.F.ON_MESH.mint or self.F.C.ash,can)
  end
 end
end
-- (Something that has since moved is no longer shown.)
function B:checkInfo()
 local t=self.info
 if not t then return end
 local c=self:selectedCell()
 if t.from then
  local on=c and (t.what=='shell' and c.d.shell or (c.d.research and c.d.gadget))
  if not c or t.from~=c.d.ref or on~=t.kind then t=nil end
 else
  local p=self.ctx.profile()
  local found=false
  for _,e in ipairs(p and self:bagEntries(p)[t.what] or {}) do if e.kind==t.kind then found=true end end
  if not found then t=nil end
 end
 self.info=t
end
function B:thingTitle(t)
 if t.what=='shell' then return (t.kind=='Mining' and 'MINING' or NAMES[t.kind] or string.upper(t.kind))..' SHELL' end
 local item=self.ctx.items.ITEMS[t.kind]
 return string.upper(item and item.source or t.kind)
end
-- The right panel is the description of one thing (owner, Dec 4: "the right
-- panel is just the description panel. so if you click an item that item
-- description fills the entire thing. not just the bottom"). A thing you
-- pressed (a shell, a formula) takes the whole panel: it turning large, its
-- name, its words in full, and the one button. Otherwise it describes the
-- drone you picked, with what it wears.
function B:paintInfo()
 if not self.infoTitle then return end
 local F=self.F
 local Items=self.ctx.items
 self:checkInfo()
 local c=self:selectedCell()
 local t=self.info
 local words,label,can='',nil,false
 if t then
  if t.what=='shell' then
   words=self:shellWords(t.kind)
   if t.from then label,can='TAKE OFF',true
   elseif not c then label='PICK A DRONE'
   elseif fits(t,c.d) then label,can='PUT ON '..droneName(c.d)..' DRONE',true -- (Dec 4 late: "this drone" did not say which)
   elseif c.d.helper and t.kind=='Mining' then label='FITS A WHITE CORE'
   elseif c.d.helper then label='NEEDS A '..string.upper(ITEMS.CORES[ITEMS.shellCore(t.kind)].name)..' CORE'
   else label='TAKE ITS SHELL OFF FIRST' end
  else
   local item=Items.ITEMS[t.kind]
   words=item and string.format('A research drone copies it into a %s every %ds: %s.',item.name,math.floor(item.research),SHAPE[item.shape] or 'breaks ground') or ''
   if t.from then label,can='TAKE OUT',true
   elseif not c then label='PICK A RESEARCH DRONE'
   elseif fits(t,c.d) then label,can='PUT IN '..droneName(c.d)..' DRONE',true
   else label='PICK A RESEARCH DRONE' end
  end
 elseif c then
  local d=c.d
  if not d.shell then
   words='No shell: it only follows you. Give it a shell from the row below.'
   if (d.core or 1)>1 then
    local core=ITEMS.CORES[d.core]
    words=core.name..' core, worth '..core.worth..': it fits shells that need up to '..core.worth..' cores. Give it a shell from the row below.'
   end
  elseif d.research then
   local item=d.gadget and Items.ITEMS[d.gadget]
   words=item and string.format('Copying its %s into a %s every %ds.',item.source,item.name,math.floor(item.research)) or 'Copies a formula into items. It has no formula yet.'
  else words=self:shellWords(d.shell):gsub(' Fits any drone%.','') end
 end
 local full=t~=nil
 self.infoTitle.Visible=false
 self.infoText.Text=words
 self.infoText.TextSize=full and 17 or 14
 self.infoText.TextTransparency=0
 for _,s in ipairs({self.shellSlot,self.gadgetSlot}) do s.button.Visible=not full;s.caption.Visible=not full end
 local shown=label~=nil and not self.viewOnly
 self.act.root.Visible=shown
 if shown then self.act.set(label,can and F.C.soot or F.C.stone,can and F.ON_MESH.mint or F.C.ash,can) end
 self.lock.Visible=self.viewOnly==true
 if self.sideInfoY then
  local y=full and self.sideWordsY or self.sideInfoY
  local foot=(shown or self.viewOnly) and self.sideActY-8 or self.sideActY+40
  self.infoText.Position=UDim2.fromOffset(PAD,y)
  self.infoText.Size=UDim2.new(1,-PAD*2,0,math.max(16,foot-y))
 end
end
-- (Put back, Dec 4: slotPick, bagSquare, bagPick and bagEntries were deleted
-- by mistake in 0645245 while the screen still called them, so opening the
-- bay threw "missing method 'bagEntries'" and the panel showed stale words.)
function B:slotPick(which)
 local c=self:selectedCell()
 if not c then return nil end
 local d=c.d
 local kind=which=='shell' and d.shell or (d.research and d.gadget)
 if not kind then return nil end
 local t={what=which,kind=kind,from=d.ref}
 return {drag=not self.viewOnly and t or nil,tap=function() self:inspect(t) end}
end

------------------------------------------------------------------ backpack
function B:bagSquare(r,i)
 local F=self.F
 local s=r.squares[i]
 if not s then
  local b=F.new('TextButton',r.list,{Name='Slot'..i,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.3,
   Size=UDim2.fromOffset(SLOT,SLOT),LayoutOrder=i,ZIndex=5,Selectable=false})
  F.grain(b,.05,5)
  local v=viewport(b,6,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12)})
  local count=F.text(b,'',13,F.C.soot,{FontFace=F.MONO_BOLD,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-6,1,-3),Size=UDim2.fromOffset(40,16),
   TextXAlignment=Enum.TextXAlignment.Right,ZIndex=9})
  F.new('UIScale',b,{})
  s={button=b,view=v,count=count,row=r,seed=i*1.7+(r.key=='gadget' and .9 or 0)}
  self:hookDrag(b,function() return self:bagPick(s) end)
  r.squares[i]=s
 end
 return s
end
function B:bagPick(s)
 local e=s.entry
 if not e then return nil end
 local t={what=e.what,kind=e.kind}
 -- (A press shows what it is; the sidebar's button puts it on.)
 return {drag=not self.viewOnly and t or nil,tap=function() self:inspect(t) end}
end
-- Only what goes on a drone, in two rows: shells on no body, formulas in
-- no drone.
function B:bagEntries(p)
 local Items=self.ctx.items
 local gear=self:gear(p)
 local shells,gadgets={},{}
 local loose=Items.looseShells(p,gear,self:fleetSet(p))
 for _,k in ipairs(SHELL_ORDER) do
  if (loose[k] or 0)>0 then table.insert(shells,{what='shell',kind=k,count=loose[k]}) end
 end
 for _,kind in ipairs(Items.ORDER) do
  local n=Items.free(p,kind,gear)
  if n>0 then table.insert(gadgets,{what='gadget',kind=kind,count=n}) end
 end
 return {shell=shells,gadget=gadgets}
end

function B:layout()
 local v=self.gui.AbsoluteSize
 local cam=workspace.CurrentCamera
 if v.X<2 then v=cam and cam.ViewportSize or Vector2.new(1280,720) end
 -- The backpack: one band (a caption over a row of squares), shells on its
 -- left half and formulas on its right.
 local rowH=CAP+4+SLOT+8
 local BH=PAD+rowH
 local top=HEAD+4
 -- As tall as the drones need: their rows, no less than the sidebar's words
 -- and button take, no more than five rows (the grid scrolls past that).
 local n=0
 for _ in pairs(self.cells) do n+=1 end
 local W0=math.min(900,v.X-32)
 local gridW=W0<640 and W0 or W0-SIDE
 local cols=math.max(1,math.floor((gridW-PAD*2+GAP)/(CELL+GAP)))
 local rows=math.ceil(math.max(1,n)/cols)
 local TH=math.clamp(PAD*2+rows*CELL+(rows-1)*GAP,400,PAD*2+5*CELL+4*GAP)
 local H=top+TH+BH
 local k=math.min(1,(v.Y-48)/H)
 self.scale.Scale=k
 local W=math.floor(math.min(900,(v.X-32)/k))
 self.panel.Size=UDim2.fromOffset(W,H)
 local hasSide=self:selectedCell()~=nil or self.info~=nil
 -- Narrow: the sidebar lies over the grid instead of beside it.
 local over=W<640
 local sw=over and W or SIDE
 self.grid.Position=UDim2.fromOffset(0,top)
 -- (Wide, the grid keeps the sidebar's room even with nothing picked, so
 -- the drones do not jump from seven across to five when you press one.)
 self.grid.Size=UDim2.fromOffset(over and W or W-sw,TH)
 local wasShown=self.side.Visible
 self.side.Visible=hasSide
 self.side.Size=UDim2.fromOffset(sw-PAD,TH-PAD*2)
 local sx,sy=W-sw,top+PAD
 if hasSide and not wasShown then
  self.side.Position=UDim2.fromOffset(sx+24,sy);self.F.tween(self.side,.35,{Position=UDim2.fromOffset(sx,sy)})
 else self.side.Position=UDim2.fromOffset(sx,sy) end
 -- In the sidebar: the drone as big as fits over its name and two slots.
 -- its words and, along the foot, the button.
 local inner=sw-PAD
 local sideH=TH-PAD*2
 local slot=math.floor(math.min(80,(inner-PAD*3)/2))
 local INFO=22+40+8+40
 local big=math.max(64,math.min(inner-PAD*2,sideH-PAD*2-4-22-12-CAP-slot-12-INFO))
 self.big.holder.Size=UDim2.fromOffset(big,big)
 self.big.holder.Position=UDim2.fromOffset(math.floor((inner-big)/2),PAD)
 local y=PAD+big+4
 self.sideName.Position=UDim2.fromOffset(PAD,y)
 y+=22+12
 self.sideWordsY=y
 self.sideInfoY=y+CAP+slot+12;self.sideActY=sideH-PAD-40
 self.infoTitle.Position=UDim2.fromOffset(PAD,self.sideInfoY);self.infoTitle.Size=UDim2.new(1,-PAD*2,0,18)
 self.act.root.Position=UDim2.fromOffset(PAD,self.sideActY);self.act.root.Size=UDim2.new(1,-PAD*2,0,40)
 self.lock.Position=UDim2.fromOffset(PAD,self.sideActY);self.lock.Size=UDim2.new(1,-PAD*2,0,40)
 local x0=math.floor((inner-(slot*2+PAD))/2)
 for k,s in ipairs({self.shellSlot,self.gadgetSlot}) do
  local x=x0+(k-1)*(slot+PAD)
  s.caption.Position=UDim2.fromOffset(x,y)
  s.button.Size=UDim2.fromOffset(slot,slot);s.button.Position=UDim2.fromOffset(x,y+CAP)
 end
 self:paintInfo()
 self.bagFrame.Position=UDim2.fromOffset(0,H-BH)
 self.bagFrame.Size=UDim2.fromOffset(W,BH)
 -- (The merge machine's sheet lies over the drones and the sidebar.)
 self.mergeSheet.Position=UDim2.fromOffset(0,top-4);self.mergeSheet.Size=UDim2.fromOffset(W,TH+4)
 local half=math.floor(W/2)
 for i,key in ipairs({'shell','gadget'}) do
  local r=self.rows[key]
  local x=(i-1)*half
  r.caption.Position=UDim2.fromOffset(x+PAD,PAD)
  r.caption.Size=UDim2.fromOffset(half-PAD*2,CAP)
  r.list.Position=UDim2.fromOffset(x,PAD+CAP+4)
  r.list.Size=UDim2.fromOffset(half,SLOT+8)
 end
end

------------------------------------------------------------------ refresh
function B:refresh()
 local p=self.ctx.profile()
 if not p or not self.open then return end
 local F=self.F
 local Items=self.ctx.items
 local list=self:drones(p)
 local seen={}
 for i,d in ipairs(list) do seen[d.key]=true;self:cell(d,i) end
 for key,c in pairs(self.cells) do
  if not seen[key] then c.button:Destroy();self.cells[key]=nil end
 end
 -- (The server's count, MA_Drones: what the Shield Shop goes by.)
 local cores=game:GetService('Players').LocalPlayer:GetAttribute('MA_Drones')
 if type(cores)~='number' then cores=#list end
 self:paintMerge(p)
 local label='Drone cores: '..cores
 local coresKey=label..self.title.Text..self.panel.Size.X.Offset..tostring(self.mergeBtn.root.Visible)
 if self.coresShown~=coresKey then
  self.coresShown=coresKey
  local TextService=game:GetService('TextService')
  local far=Vector2.new(2000,HEAD)
  local titleW=TextService:GetTextSize(self.title.Text,14,Enum.Font.BuilderSansBold,far).X
  local labelW=TextService:GetTextSize(label,14,Enum.Font.BuilderSansBold,far).X+6
  local x=PAD+titleW+16
  local room=self.panel.Size.X.Offset-HEAD-PAD-x-10-labelW-(self.viewOnly and 0 or 176)-(self.mergeBtn.root.Visible and 96 or 0)
  local w=self.cores.set(cores,14,math.max(14,room))
  self.cores.root.Position=UDim2.new(0,x,.5,0)
  self.count.Text=label
  self.count.TextXAlignment=Enum.TextXAlignment.Left
  self.count.Position=UDim2.fromOffset(x+w+10,0);self.count.Size=UDim2.new(0,labelW,1,0)
 end
 -- (A drone that came back with a new shell: its copy once it has a body.)
 for _,c in pairs(self.cells) do
  if c.d.helper and c.d.conf and not c.live then
   local fx=self.ctx.localFX;local f=fx and fx:FindFirstChild('HelperDrones')
   if f and f:FindFirstChild('Helper_'..c.d.conf.Name) then c.live=true;show(c.view,self:droneModel(c.d)) end
  end
 end
 do
  local Shops=self.ctx.shops
  local line=Shops.STOCK_BY_ID and Shops.STOCK_BY_ID.Drone
  self.buy.root.Visible=line~=nil and not self.viewOnly
  if line and not self.viewOnly then
   local left=Shops.stockLeft(p,Shops.stockRound(workspace:GetServerTimeNow()),'Drone')
   local price=Shops.stockPrice(p,line)
   local can=left>=1 and Shops.balance(p,'Quartz')>=price
   local words=left<1 and 'NO ROOM' or ('BUY DRONE  '..F.money(price))
   if self.buyShown~=words..tostring(can) then
    self.buyShown=words..tostring(can)
    self.buy.set(words,can and F.C.soot or F.C.stone,can and F.ON_MESH.gold or F.C.ash,can)
   end
  end
 end
 self:checkInfo()
 local hasSide=self:selectedCell()~=nil or self.info~=nil
 if hasSide~=self.side.Visible or self.laidOut~=#list then self.laidOut=#list;self:layout() end
 for _,c in pairs(self.cells) do
  local d=c.d
  c.badge.Visible=d.research==true
  local item=d.gadget and Items.ITEMS[d.gadget]
  if d.research then
   c.badge.BackgroundColor3=item and rgb(item.color) or Color3.new(1,1,1)
   c.badge.BackgroundTransparency=item and 0 or 1
   c.badgeLine.Enabled=item==nil
  end
  -- (A bare body is fainter.)
  c.view.vp.ImageTransparency=d.shell and 0 or .35
  c.name.TextColor3=d.shell and F.C.soot or F.C.ash
  c.mark.Visible=d.ref==self.selected
  c.dots.root.Visible=self.mergeBtn.root.Visible or (d.core or 1)>1
 end
 -- The sidebar.
 local c=self:selectedCell()
 local t=self.info
 if t then
  local key='info:'..t.what..':'..tostring(t.kind)
  if self.shownBig~=key then
   self.shownBig=key
   show(self.big,self:thingModel(t))
   rim(self.big,self:thingColor(t),.45)
   self.sideName.Text=self:thingTitle(t)
  end
 end
 if c then
  local d=c.d
  local key=d.key..':'..tostring(c.live)
  if not t and self.shownBig~=key then
   self.shownBig=key
   show(self.big,self:droneModel(d))
   rim(self.big,d.shell and self:thingColor({what='shell',kind=d.shell}) or nil,.55)
   show(self.shellSlot.view,d.shell and shell(d.shell) or nil)
   rim(self.shellSlot.view,d.shell and self:thingColor({what='shell',kind=d.shell}) or nil,.35)
   self.sideName.Text=droneName(d)..' DRONE'
   self.shownGadget=nil
  end
  local g=d.research and d.gadget or nil
  if self.shownGadget~=tostring(g)..d.key then
   self.shownGadget=tostring(g)..d.key
   show(self.gadgetSlot.view,g and self:thingModel({what='gadget',kind=g}) or nil)
   rim(self.gadgetSlot.view,g and self:thingColor({what='gadget',kind=g}) or nil,.3)
  end
  -- (A drone with no gadget slot: the slot is faint.)
  self.gadgetSlot.button.BackgroundTransparency=d.research and .1 or .7
  self.gadgetSlot.caption.TextTransparency=d.research and 0 or .6
  self.shellSlot.button.BackgroundTransparency=d.shell and .1 or .35
  -- (The one in words: a soot edge.)
  for which,s in pairs({shell=self.shellSlot,gadget=self.gadgetSlot}) do
   local edge=s.button:FindFirstChild('Shown') or F.new('UIStroke',s.button,{Name='Shown',Color=F.C.soot,Thickness=2,LineJoinMode=Enum.LineJoinMode.Miter,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
   edge.Enabled=self.info~=nil and self.info.what==which and self.info.from==d.ref
  end
 end
 -- The backpack's two rows: their stacks, else one faint square.
 local entries=self:bagEntries(p)
 for key,r in pairs(self.rows) do
  local rowList=entries[key]
  local total=0
  for _,e in ipairs(rowList) do total+=e.count end
  r.caption.Text=total>0 and (r.label..'  '..total) or r.label
  for i=1,math.max(1,#rowList,#r.squares) do
   local s=self:bagSquare(r,i)
   local e=rowList[i]
   s.button.Visible=i<=math.max(1,#rowList)
   local k=e and (e.what..':'..e.kind) or ''
   if s.key~=k then
    s.key=k
    show(s.view,e and self:thingModel(e) or nil)
    rim(s.view,e and self:thingColor(e) or nil,.35)
    if e and s.entry~=nil then self:pop(s.button) end
   elseif e and s.entry and s.entry.count~=e.count then self:pop(s.button,1.04) end
   s.entry=e
   s.count.Text=(e and e.count>1) and ('×'..e.count) or ''
   local shown=e~=nil and self:isInfo(e.what,e.kind,nil)
   s.button.BackgroundTransparency=shown and 0 or (e and .3 or .75)
   local edge=s.button:FindFirstChild('Shown') or F.new('UIStroke',s.button,{Name='Shown',Color=Color3.new(1,1,1),Thickness=2,LineJoinMode=Enum.LineJoinMode.Miter,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
   edge.Enabled=shown
  end
 end
 self:paintInfo()
end

------------------------------------------------------------------ effects
-- A glint: a small white square, turned to a diamond, that swells and
-- fades on a corner of a backpack thing.
function B:glint(s)
 local F=self.F
 local g=F.block(s.button,Color3.new(1,1,1),{AnchorPoint=Vector2.new(.5,.5),Rotation=45,Size=UDim2.fromOffset(2,2),ZIndex=10,
  Position=UDim2.new(.5,math.random(-18,18),.5,math.random(-20,8))})
 F.tween(g,.35,{Size=UDim2.fromOffset(7,7)})
 task.delay(.3,function()
  if g.Parent then F.tween(g,.5,{Size=UDim2.fromOffset(1,1),BackgroundTransparency=1}) end
  task.delay(.55,function() g:Destroy() end)
 end)
end

------------------------------------------------------------------ frame
function B:near()
 local station=self.station
 local ch=Players.LocalPlayer.Character
 local hr=ch and ch:FindFirstChild('HumanoidRootPart')
 -- (Opened from the HUD there is no station: it closes a few steps from
 -- where you opened it. Blind playtest, Dec 4: you walked on with the screen
 -- over the game.)
 if self.viewOnly then
  if hr and not self.lookAt then self.lookAt=hr.Position end
  return not hr or not self.lookAt or (hr.Position-self.lookAt).Magnitude<10
 end
 if not station or not station.Parent then return true end
 return not hr or (hr.Position-station.Position).Magnitude<24
end
function B:update()
 if not self.open then return end
 local now=os.clock()
 local dt=math.clamp(now-(self.clock or now),0,.1);self.clock=now
 if now>=(self.refreshAt or 0) then
  self.refreshAt=now+.3;self:refresh()
  -- Walking away closes it.
  if not self.closing and not self:near() then self:close();return end
 end
 local F=self.F
 for _,c in pairs(self.cells) do
  local conf=c.d.conf
  if c.d.research and conf then
   local r=c.d.gadget and (conf:GetAttribute('Research') or 0) or 0
   c.bar.Visible=c.d.gadget~=nil
   c.bar.Size=UDim2.new(r,0,0,3)
   c.bar.BackgroundColor3=conf:GetAttribute('State')=='Ready' and F.VIVID.cash or F.VIVID.go
  else c.bar.Visible=false end
 end
 -- Only these turn (a turning ViewportFrame redraws every frame).
 turn(self.big,dt,.3)
 if self.held.Visible then turn(self.heldView,dt) end
 local c=self:selectedCell()
 local conf=c and c.d.conf
 local r=(c and c.d.research and c.d.gadget and conf) and (conf:GetAttribute('Research') or 0) or 0
 self.gadgetBar.Size=UDim2.new(r,0,0,4)
 -- While you hold something, where it can go turns mint and the drones it
 -- fits wear a green rim.
 local pr=self.press
 local t=pr and pr.dragging and pr.what.drag or nil
 local glow=t and .5+.5*math.sin(now*6) or 0
 for _,s in ipairs({self.shellSlot,self.gadgetSlot}) do
  local can=t~=nil and c~=nil and t.what==(s==self.shellSlot and 'shell' or 'gadget') and fits(t,c.d)
  local over=can and self.hover~=nil and self.hover.button==s.button
  s.glow.ImageTransparency=can and (over and 0 or .55-glow*.25) or 1
 end
 for _,cell in pairs(self.cells) do
  local can=t~=nil and fits(t,cell.d) and cell.d.ref~=t.from
  local over=can and self.hover~=nil and self.hover.button==cell.button
  if can then rim(cell.view,F.VIVID.go,over and .05 or .5-glow*.2)
  elseif cell.d.ref==self.selected and cell.d.shell then rim(cell.view,Color3.new(1,1,1),.25)
  else rim(cell.view,nil) end
  cell.button.BackgroundTransparency=over and .05 or (cell.d.ref==self.selected and .12 or .3)
 end
 -- The backpack's things float a little, each on its own beat, and now and
 -- then one glints. (Moving the frame does not redraw the viewport.)
 local all={}
 for _,row in pairs(self.rows) do
  for _,s in ipairs(row.squares) do
   if s.entry and s.button.Visible then
    table.insert(all,s)
    s.view.holder.Position=UDim2.fromOffset(6,6+math.floor(math.sin(now*1.6+s.seed)*2+.5))
   end
  end
 end
 if #all>0 and now>=(self.glintAt or 0) then
  self.glintAt=now+1.2+math.random()*1.6
  self:glint(all[math.random(1,#all)])
 end
 local overBag=self.hover~=nil and self.hover.bag==true
 for _,row in pairs(self.rows) do
  row.caption.TextColor3=(overBag and t and t.what==row.key) and Color3.new(1,1,1) or F.ON_MESH.dusk
 end
end

------------------------------------------------------------------ open / close
-- Buy a bare drone (Shops.STOCK 'Drone'; the server prices and checks it).
function B:buyDrone()
 local p=self.ctx.profile()
 local Shops=self.ctx.shops
 if not p or self.viewOnly or not self.ctx.buy then return end
 local left=Shops.stockLeft(p,Shops.stockRound(workspace:GetServerTimeNow()),'Drone')
 local price=Shops.stockPrice(p,Shops.STOCK_BY_ID.Drone)
 if left<1 or Shops.balance(p,'Quartz')<price or os.clock()<(self.buyAt or 0) then self:refuse(self.buy.root);return end
 self.buyAt=os.clock()+.6
 if self.ctx.buy('Drone') then self:pop(self.buy.root,1.04);self:play('click',{level=.6,pitch=1.3}) else self:refuse(self.buy.root) end
end
function B:isOpen() return self.open end
function B:toggle(station) if self.open then self:close() else self:openBay(station) end end
-- look: opened from the HUD's square, anywhere, to see and not to change.
function B:openBay(station,look)
 local p=self.ctx.profile()
 if not p or self.open then return end
 local F=self.F
 self.viewOnly=look==true;self.lookAt=nil
 if look then self.station=nil else self.station=station or self.station end
 self.title.Text=look and 'YOUR DRONES' or 'DRONE BAY'
 self.info=nil
 self.open=true;self.gui.Enabled=true
 -- (Fresh copies of the drones as they are now.)
 for _,c in pairs(self.cells) do c.button:Destroy() end
 table.clear(self.cells)
 self.shownBig=nil;self.shownGadget=nil
 local was=self.selected
 self.selected=nil
 self.side.Visible=false
 self:layout()
 self.veil.BackgroundTransparency=1;F.tween(self.veil,.35,{BackgroundTransparency=.7});F.blur(true,.35)
 self.panel.Position=UDim2.new(.5,0,.5,18);F.tween(self.panel,.28,{Position=UDim2.fromScale(.5,.5)})
 self:refresh()
 -- (The drone you had open, else the first.)
 local list=self:drones(p)
 local pick=list[1] and list[1].ref
 for _,d in ipairs(list) do if d.ref==was then pick=was end end
 -- (Something to do: a drone with no shell and a shell in the backpack. It
 -- opens on that drone with the shell shown, so the one button puts it on.
 -- A Mining Shell first.)
 local todo=nil
 if not look then
  local bareRef=nil
  for _,d in ipairs(list) do if d.helper and not d.shell then bareRef=d.ref;break end end
  local shells=bareRef and self:bagEntries(p).shell or {}
  local first=nil
  for _,e in ipairs(shells) do if e.kind=='Mining' then first=e end end
  first=first or shells[1]
  if first then pick=bareRef;todo={what='shell',kind=first.kind} end
 end
 if pick then self:select(pick) end
 if todo then self.info=todo;self.shownBig=nil;self:refresh();self:layout() end
 self:play('click',{level=.6,pitch=1})
 if self.ctx.onVisibility then self.ctx.onVisibility() end
end
function B:close()
 if not self.open or self.closing then return end
 local F=self.F
 self.closing=true
 self.press=nil;self.held.Visible=false;self.hover=nil;self:scrolling(true)
 self.merging=false
 F.tween(self.veil,.14,{BackgroundTransparency=1});F.blur(false,.2)
 F.tween(self.panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
  self.gui.Enabled=false;self.open=false;self.closing=false;self.panel.Position=UDim2.fromScale(.5,.5)
  if self.ctx.onVisibility then self.ctx.onVisibility() end
 end)
 self:play('click',{level=.45,pitch=.8})
end
-- (The Stock Shop shows the same shells: ShopView.stock.)
B.shellModel=shell;B.viewport=viewport;B.show=show;B.turn=turn;B.rim=rim
return B
