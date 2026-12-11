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

local HEAD,PAD,GAP=48,16,12
-- (Fourth look, Dec 6: one sheet scaled to fit, like the shops. Fifth, the
-- same day: the sheet is as wide as the screen, the card against its right
-- edge and everything else one grid on the left.)
local SHEET_W,SHEET_H=1000,660
local MIN_W,MAX_W=1000,1480
local BAR_H,CORES_X=64,280 -- the title bar, and where your cores start on it
local TABS_Y,TABS_H=BAR_H+12,48
local GRID_Y=TABS_Y+TABS_H+12
local SIDE_Y=BAR_H+12
local SIDE=360
local STAGE_H,ACT_H=236,64
local CELL=104 -- a square in the grid: a drone, a shell, a formula
local CELL_R=18 -- (Soft, Dec 7) its corner
local BAR_IN=14 -- a cell's foot bar stays this far in from its sides
local SLOT=84
local DIV_H=28 -- a section's divider: its name and a line
local RIM=5 -- the rim's reach, px each side
local MAX_PARTS=48
local GREY=Color3.fromRGB(174,170,165)
local SOOT=Color3.fromRGB(70,66,66)
-- (Owner, Dec 4: shop words are near-black, no outline, larger.)
local INK=Color3.fromRGB(24,22,30)
local SOFT=Color3.fromRGB(96,90,104)
local PALE=Color3.fromRGB(246,242,236)
local function words(F,parent,text,size,props)
 local t=F.text(parent,text,size,INK,props);t.FontFace=props and props.FontFace or F.HEAVY
 return t
end
local ORDER={Research=1,Split=1,Vacuum=2,Visor=2,Shard=2,Seller=3,Cradle=3,Charger=4,Roller=4,Bare=5}
local NAMES={Research='RESEARCH',Vacuum='VACUUM',Seller='SELLER',Charger='CHARGER',Mining='MINING',Bare='BARE', -- (Dec 6: MINER here, Mining Shell in the shop: one name)
 Cradle='CRADLE',Visor='VISOR',Split='SPLIT',Shard='SHARD',Roller='ROLLER'}
local SHELL_ORDER={'Research','Vacuum','Seller','Charger','Cradle','Visor','Split','Shard','Roller','Mining'}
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
local SHELL_MODEL={Vacuum='Vacuum',Seller='Puller',Research='Twin',Charger='Cradle',Mining='Laser',
 Cradle='Cradle',Visor='Visor',Split='Split',Shard='Shard',Roller='Plated'} -- (Dec 6: the charger wears the Cradle, the Roller the Plated)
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
 -- (Only a press outside the sheet closes it.)
 veil.Activated:Connect(function(input)
  local at=input and Vector2.new(input.Position.X,input.Position.Y)
  if at and not self:inside(self.panel,at,8) then self:close() end
 end)
 self.veil=veil
 -- (Fourth look, owner, Dec 6: "rework the drone inventory equp stand.
 -- actually make that ui and not location bsed and rework that UI completely
 -- to be better and not suck"; "take inspiratin from bee swarm simulator".
 -- No panel: over the pale, blurred world, like the shops. Bee Swarm's hive:
 -- your drones as squares of their colour, the one you pick as a big card
 -- beside them, what you carry along the foot with its count. Words are
 -- black and large, nothing under 16 px.)
 local panel=F.new('Frame',gui,{Name='Panel',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(SHEET_W,SHEET_H),
  BackgroundTransparency=1,ZIndex=2})
 self.panel=panel
 self.scale=F.new('UIScale',panel,{})
 -- (Owner, Dec 6, later: "the main thing needs a bar"; "MOST main ui in the
 -- game needs to have the patterned dot effect": the name rides a bar in
 -- the bay's green, F.bar, dots at its ends, and your drone cores sit on it
 -- beside the name: circles, then "7 drone cores · 5 opens ...".)
 local bar=F.bar(panel,Color3.fromRGB(64,190,110),{Name='Bar',Size=UDim2.new(1,-72,0,BAR_H),ZIndex=3})
 self.title=F.barText(bar.root,'YOUR DRONES',34,{Name='Title',Position=UDim2.fromOffset(20,0),Size=UDim2.new(0,250,1,-10)})
 self.cores=F.cores(bar.root,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,CORES_X,.5,-5),Size=UDim2.fromOffset(0,20),ZIndex=6})
 self.count=F.barText(bar.root,'',20,{Name='CoreCount',Position=UDim2.fromOffset(CORES_X,0),Size=UDim2.new(1,-CORES_X-16,1,-10)})
 local close=F.button(panel,{size=UDim2.fromOffset(BAR_H,BAR_H),color=F.C.soot,mesh='ember',onClick=function() self:close() end})
 close.root.Name='Close';close.root.AnchorPoint=Vector2.new(1,0);close.root.Position=UDim2.new(1,0,0,0);close.root.ZIndex=3
 do local x=F.cross(close.root,F.C.bone,3);x.Position=UDim2.new(.5,0,.5,-5);x.ZIndex=close.root.ZIndex+3
  for _,c in ipairs(x:GetChildren()) do c.ZIndex=x.ZIndex end end
 -- (Owner, Dec 6: "remove that buy drone thing? thatas just the shop".)
 -- Everything you have, one grid down the left (owner, Dec 6: "making
 -- EVERYTHING fit on the left side, and just have a divider box that says
 -- shells or formulas and then it keeps going in that grid. there are tabs
 -- at the top to quick scroll too"): your drones, then SHELLS, then
 -- FORMULAS, each under a divider, all the same squares.
 local grid=F.new('ScrollingFrame',panel,{Name='Grid',BackgroundTransparency=1,ZIndex=3,ScrollingDirection=Enum.ScrollingDirection.Y,
  Position=UDim2.fromOffset(0,GRID_Y),Size=UDim2.fromOffset(600,SHEET_H-GRID_Y),
  ScrollBarThickness=6,ScrollBarImageColor3=SOFT,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false,
  VerticalScrollBarInset=Enum.ScrollBarInset.Always})
 F.new('UIListLayout',grid,{Padding=UDim.new(0,14),SortOrder=Enum.SortOrder.LayoutOrder})
 F.new('UIPadding',grid,{PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,10),PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,16)})
 self.grid=grid
 self.sections={}
 self.tabs={}
 -- A section: its divider (a box with its name and count) and its squares.
 local function section(key,caption,order)
  local sec=F.new('Frame',grid,{Name=key,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order,ZIndex=3})
  F.new('UIListLayout',sec,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
  -- (Owner, Dec 6: "those dividers are TOO big and imposing. just lines":
  -- its name in ink, then a thin ink line to the edge.)
  local div=F.new('Frame',sec,{Name='Divider',Size=UDim2.new(1,0,0,DIV_H),BackgroundTransparency=1,LayoutOrder=1,ZIndex=4})
  local cap=words(F,div,caption,20,{Name='Caption',AutomaticSize=Enum.AutomaticSize.X,Position=UDim2.fromOffset(4,0),Size=UDim2.new(0,0,1,0),ZIndex=5})
  local line=F.new('Frame',div,{Name='Line',BackgroundColor3=INK,BackgroundTransparency=.55,BorderSizePixel=0,AnchorPoint=Vector2.new(0,.5),
   Position=UDim2.new(0,4,.5,0),Size=UDim2.new(1,-8,0,2),ZIndex=4})
  local function fit() local x=cap.AbsoluteSize.X/math.max(.05,self.scale.Scale);line.Position=UDim2.new(0,x+16,.5,0);line.Size=UDim2.new(1,-(x+20),0,2) end
  cap:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit);fit()
  local cells=F.new('Frame',sec,{Name='Squares',BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=2,ZIndex=3})
  F.new('UIGridLayout',cells,{CellPadding=UDim2.fromOffset(GAP,GAP),CellSize=UDim2.fromOffset(CELL,CELL),SortOrder=Enum.SortOrder.LayoutOrder})
  F.new('UIPadding',cells,{PaddingLeft=UDim.new(0,4),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4)})
  -- (Nothing to show: say so, and where they come from.)
  local empty=words(F,sec,'',20,{Name='Empty',FontFace=F.SANS_BOLD,TextColor3=SOFT,Size=UDim2.new(1,-16,0,28),LayoutOrder=3,
   TextWrapped=true,Visible=false,ZIndex=4})
  local r={key=key,section=sec,divider=div,caption=cap,label=caption,grid=cells,squares={},empty=empty}
  self.sections[key]=r
  return r
 end
 self.droneSection=section('drone','DRONES',1)
 self.droneGrid=self.droneSection.grid
 self.rows.shell=section('shell','SHELLS',2)
 self.rows.gadget=section('gadget','FORMULAS',3)
 -- The tabs: a press scrolls the grid to its section; the one you are in is lit.
 local tabBar=F.new('Frame',panel,{Name='Tabs',BackgroundTransparency=1,Position=UDim2.fromOffset(0,TABS_Y),Size=UDim2.fromOffset(600,TABS_H),ZIndex=3})
 F.new('UIListLayout',tabBar,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,GAP),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,key in ipairs({'drone','shell','gadget'}) do
  local tab=F.button(tabBar,{text=self.sections[key].label,textSize=22,size=UDim2.fromOffset(180,TABS_H),mesh='dusk',font=F.HEAVY,
   onClick=function() self:jump(key) end})
  tab.root.Name='Tab_'..key;tab.root.LayoutOrder=i;tab.root.ZIndex=4
  self.tabs[key]=tab
 end
 self.tabBar=tabBar
 -- The card: the picked drone (or thing) big on a block of its colour, its
 -- name, what it does, its two slots, and the one button.
 local side=F.new('Frame',panel,{Name='Side',BackgroundTransparency=1,Position=UDim2.fromOffset(SHEET_W-SIDE,SIDE_Y),Size=UDim2.fromOffset(SIDE,SHEET_H-SIDE_Y),ZIndex=4,Visible=false})
 self.side=side
 local stage=F.new('Frame',side,{Name='Stage',Size=UDim2.fromOffset(SIDE,STAGE_H),BackgroundColor3=GREY,ZIndex=5,ClipsDescendants=true})
 F.round(stage,24) -- (Soft, Dec 7: a rounded card.)
 local face=F.mesh(stage,'paper',{ZIndex=5},true)
 self.stageFall=F.new('UIGradient',face,{Rotation=90})
 self.stage=stage
 self.big=viewport(stage,7,{Name='Drone',Position=UDim2.fromOffset(24,12),Size=UDim2.fromOffset(SIDE-48,STAGE_H-24)});self.big.speed=.4
 self.big.aspect=(SIDE-48)/(STAGE_H-24)
 self.sideName=words(F,side,'',34,{Name='SideName',Position=UDim2.fromOffset(0,STAGE_H+8),Size=UDim2.fromOffset(SIDE,40),TextScaled=true,ZIndex=5})
 F.new('UITextSizeConstraint',self.sideName,{MaxTextSize=34,MinTextSize=20})
 local function slot(name,caption)
  local s=F.new('TextButton',side,{Name=name,Text='',AutoButtonColor=false,BackgroundColor3=F.C.paper,ZIndex=6,Selectable=false,Size=UDim2.fromOffset(104,104)})
  s.BackgroundColor3=Color3.fromRGB(232,228,222)
  F.round(s,CELL_R)
  F.vivid(s,s.BackgroundColor3,true)
  F.depth(s,{pattern=false,color=s.BackgroundColor3,line=1.5})
  -- (Where what you hold can go, the slot turns mint.)
  local glow=F.mesh(s,'mint',{ZIndex=7,ImageTransparency=1})
  local v=viewport(s,8,{Position=UDim2.fromOffset(8,24),Size=UDim2.new(1,-16,1,-36)})
  local cap=words(F,s,caption,16,{Name='Caption',Position=UDim2.fromOffset(10,4),Size=UDim2.new(1,-20,0,20),TextColor3=SOFT,ZIndex=10})
  local edge=F.new('UIStroke',s,{Name='Edge',Color=F.INK,Thickness=3,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Transparency=1})
  F.new('UIScale',s,{})
  return {button=s,glow=glow,view=v,caption=cap,edge=edge}
 end
 self.shellSlot=slot('Shell','SHELL')
 self.gadgetSlot=slot('Gadget','FORMULA')
 -- The copy's progress, along the gadget slot's foot.
 self.gadgetBar=F.block(self.gadgetSlot.button,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,0),Size=UDim2.new(0,0,0,6),ZIndex=12})
 self:hookDrag(self.shellSlot.button,function() return self:slotPick('shell') end)
 self:hookDrag(self.gadgetSlot.button,function() return self:slotPick('gadget') end)
 -- What you pressed, in words, and the one thing you can do with it. (Owner,
 -- Dec 3: "clicking a research thingy should give a description of it".)
 self.infoTitle=words(F,side,'',16,{Name='InfoTitle',Visible=false,ZIndex=5})
 self.infoText=words(F,side,'',20,{Name='InfoText',FontFace=F.SANS_BOLD,TextColor3=SOFT,ZIndex=5,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 self.act=F.button(side,{text='',textSize=24,size=UDim2.fromOffset(SIDE,ACT_H),mesh='mint',font=F.HEAVY,onClick=function() self:doAct() end})
 self.act.root.Name='Act';self.act.root.ZIndex=6
 F.new('UIScale',self.act.root,{})
 self.lock=words(F,side,'',16,{Name='Lock',Visible=false,ZIndex=5}) -- (kept: nothing is look-only now)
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
 if model then return model,true end -- (true: a copy of the one in the world)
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
-- A square's face (owner, Dec 6: "make the bg color just a gradient. so
-- most cells are grey, but the bottom 3rd is the color"): the grey paper
-- mesh, its colour rising softly from the foot ("make teh gradient
-- smoother"; then "make it on the edges too ... still vertical gradient
-- too over the entire thing. so no gradient at top. but do add edges": grey
-- at the top, the colour building down the whole height, and a band of it
-- round the edges), then the depth stack, whose side
-- band takes the colour too. Again on the same square: only recoloured.
local CELL_GREY=Color3.fromRGB(214,210,206)
local function cellFace(F,b,color)
 local f=b:FindFirstChild('Foot')
 if not f then
  -- (Soft, Dec 7: rounded; every layer takes the corner.)
  F.round(b,CELL_R)
  F.vivid(b,CELL_GREY,true)
  f=F.new('Frame',b,{Name='Foot',BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=b.ZIndex,Active=false})
  F.fillCorner(f,b)
  F.new('UIGradient',f,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.96),
   NumberSequenceKeypoint.new(.4,.84),NumberSequenceKeypoint.new(.6,.62),NumberSequenceKeypoint.new(.8,.32),NumberSequenceKeypoint.new(1,.05)})})
  -- Its colour along the edges too, just inside the ink outline.
  local edge=F.new('Frame',b,{Name='ColorEdge',BackgroundTransparency=1,Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),ZIndex=b.ZIndex+1,Active=false})
  F.round(edge,CELL_R-6)
  F.new('UIStroke',edge,{Name='Line',Thickness=3,Transparency=0,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  F.depth(b,{pattern=false,color=CELL_GREY,line=1.5})
 end
 f.BackgroundColor3=color
 local edge=b:FindFirstChild('ColorEdge');if edge then edge.Line.Color=color end
 local d=b:FindFirstChild('Depth')
 local side=d and d:FindFirstChild('Side');if side then side.BackgroundColor3=color:Lerp(Color3.new(0,0,0),.35) end
 local step=d and d:FindFirstChild('Step');if step then step.BackgroundColor3=color:Lerp(Color3.new(0,0,0),.6) end
end
function B:cell(d,i)
 local F=self.F
 local c=self.cells[d.key]
 if not c then
  -- A square of its shell's colour (a bare drone is pale), the drone in it,
  -- its job in black along the foot.
  local color=d.shell and self:thingColor({what='shell',kind=d.shell}) or Color3.fromRGB(226,222,216)
  local b=F.new('TextButton',self.droneGrid,{Name=d.key,Text='',AutoButtonColor=false,BackgroundColor3=color,ZIndex=4,Selectable=false,Size=UDim2.fromOffset(CELL,CELL)})
  -- (Owner, Dec 6: "these squares look bare ... preferably the 3d
  -- treatment": lit face, side band, ink outline; white words.)
  cellFace(F,b,color)
  local v=viewport(b,5,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,1,-36)})
  local name=F.text(b,droneName(d),16,Color3.new(1,1,1),{Name='Name',TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,4,1,-30),Size=UDim2.new(1,-8,0,20),ZIndex=7,
   TextTruncate=Enum.TextTruncate.AtEnd})
  name.FontFace=F.HEAVY;F.depthText(name,true)
  -- The picked one: an ink ring. Where what you hold fits: a green one.
  -- (Inside the square, so the scroll's edge never cuts it.)
  local mark=F.new('Frame',b,{Name='Ring',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=10,Visible=false})
  local ring=F.new('UIStroke',mark,{Thickness=4,Color=Color3.new(1,1,1),LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  mark.Size=UDim2.new(1,-8,1,-8);mark.Position=UDim2.fromOffset(4,4);F.round(mark,CELL_R-4)
  -- A research drone's formula: a square of its colour (outlined when empty).
  local badge=F.block(b,Color3.new(1,1,1),{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,8),Size=UDim2.fromOffset(16,16),ZIndex=7,Visible=false})
  F.round(badge,5)
  local badgeLine=F.new('UIStroke',badge,{Color=F.INK,Thickness=1.5,LineJoinMode=Enum.LineJoinMode.Round})
  -- (A thin pill along the foot, inside the rounded corners.)
  local bar=F.block(b,F.VIVID.go,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,BAR_IN,1,-5),Size=UDim2.new(0,0,0,3),ZIndex=9,Visible=false})
  F.round(bar,'pill')
  local scale=F.new('UIScale',b,{})
  -- Its core, top left (shown once the merge machine is open).
  local dots=F.cores(b,{Position=UDim2.fromOffset(8,14),Size=UDim2.fromOffset(0,14),ZIndex=7})
  local n,colors=coreDots(d.core or 1)
  dots.set(n,14,nil,nil,colors);dots.root.Visible=false
  local dim=F.new('Frame',b,{Name='Dim',Size=UDim2.fromScale(1,1),BackgroundColor3=PALE,BackgroundTransparency=1,ZIndex=9,Active=false})
  F.round(dim,CELL_R)
  c={d=d,button=b,view=v,name=name,mark=mark,ring=ring,badge=badge,badgeLine=badgeLine,bar=bar,scale=scale,dots=dots,dim=dim,color=color}
  self:hookDrag(b,function() return self:cellPick(c) end)
  self.cells[d.key]=c
  local model,live=self:droneModel(d)
  show(v,model);c.live=live
  rim(v,F.INK,0)
  -- (They come up one after another as the bay opens.)
  scale.Scale=.85
  task.delay(.025*i,function() if b.Parent then F.tween(scale,.35,{Scale=1},Enum.EasingStyle.Back) end end)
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
 -- (Only what the grid shows: a square scrolled out of sight is not there.)
 if not self:inside(self.grid,at) then return nil end
 for _,c in pairs(self.cells) do
  if self:inside(c.button,at) then return fits(t,c.d) and {ref=c.d.ref,button=c.button} or nil end
 end
 -- Anywhere on the SHELLS or FORMULAS section takes it off.
 for _,r in pairs(self.rows) do
  if self:inside(r.section,at) then return {bag=true,button=(self.rows[t.what] or r).divider} end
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
 if t.what=='shell' and t.kind=='Mining' and to~=nil then self.awaitMiner=os.clock() end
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
 local what={tap=function()
  -- (Bee Swarm: pick a thing, then tap the drone to give it to.)
  local t=self.info
  if t and not t.from and fits(t,d) then
   self.selected=d.ref
   if self:drop(t,{ref=d.ref,button=c.button}) then self.shownBig=nil;self:refresh();self:layout() end
   return
  end
  self:select(d.ref)
 end}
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
-- Which drone the button puts backpack thing t on: the picked one if it
-- fits, else the first that has none yet (a bare body for a shell, an empty
-- research drone for a formula). (Playtest, Dec 9: after one fit the pick
-- moves to the new miner, so picking the shell again said "TAKE ITS SHELL
-- OFF FIRST" with bare drones still waiting.)
function B:fitTarget(t)
 local c=self:selectedCell()
 if not t or t.from then return c end
 if c and fits(t,c.d) then return c end
 local best
 for _,o in pairs(self.cells) do
  local empty=t.what=='shell' and not o.d.shell or t.what=='gadget' and not o.d.gadget
  if empty and fits(t,o.d) and (not best or o.button.LayoutOrder<best.button.LayoutOrder) then best=o end
 end
 return best or c
end
-- The button: take the shown thing off its drone, or put it on this one.
function B:doAct()
 local t=self.info
 local c=self:fitTarget(t)
 if not t or not c or self.viewOnly then return end
 local ok
 if t.from then ok=self:drop(t,{bag=true,button=self.rows[t.what].divider})
 elseif fits(t,c.d) then
  -- (The square it lands on pops; the side slots are hidden while a
  -- backpack thing fills the panel.)
  self.selected=c.d.ref
  ok=self:drop(t,{ref=c.d.ref,button=c.button})
 end
 if not ok then self:refuse(self.act.root) end
 self:paintInfo()
end
local SHAPE={crater='sticks, then blows a bowl',ring='thumps, then a wave lifts the top layer off',chain='lightning hops from rock to rock',
 well='pulls the rubble in and eats a deep bowl',line='cuts a long straight trench where you aim',column='a beam from the sky drills to the bottom'}
local MINING='Digs the rock beside you with its laser. Fits any drone.' -- (the shell shop's words)
function B:shellWords(kind)
 if kind=='Mining' then return self:canMerge() and 'Digs the rock beside you with its laser. Fits a white core.' or MINING end
 local line=self.ctx.shops.STOCK_BY_ID and self.ctx.shops.STOCK_BY_ID[kind]
 local need=ITEMS.SHELL[kind] and ITEMS.SHELL[kind].cores or 1
 if line and need>1 then
  local core=ITEMS.CORES[ITEMS.shellCore(kind)]
  return line.blurb..'. Needs '..need..' cores: a '..string.lower(core.name)..' core, made at the Merge Machine.'
 end
 return line and (line.blurb..'. Fits any drone.') or ''
end
-- Whether the Merge Machine (on the deck by the bay: ShopStands.mergeStation) is open to you.
function B:canMerge()
 local p=self.ctx.profile()
 return p~=nil and self.ctx.shops.mergeOpen(p)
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
 local t=self.info
 local c=self:fitTarget(t)
 local words,label,can='',nil,false
 if t then
  if t.what=='shell' then
   words=self:shellWords(t.kind)
   if t.from then label,can='TAKE OFF',true
   elseif not c then label='PICK A DRONE'
   elseif fits(t,c.d) then label,can='PUT ON '..droneName(c.d)..' DRONE',true -- (Dec 4 late: "this drone" did not say which)
   elseif c.d.helper and t.kind=='Mining' then label='FITS A WHITE CORE'
   elseif c.d.helper then label='NEEDS A '..string.upper(ITEMS.CORES[ITEMS.shellCore(t.kind)].name)..' CORE'
   else label='NO BARE DRONE' end -- (fitTarget found none without a shell)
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
 if t and not t.from and label then words=words..'\n\nOr tap a drone with a green ring.' end
 self.infoTitle.Visible=false
 self.infoText.Text=words
 self.infoText.TextSize=full and 22 or 20
 -- (Blind playtest, Dec 10: the FORMULA slot stood beside the first shell
 -- before a formula had been heard of. Not through the intro.)
 local intro=type(Players.LocalPlayer:GetAttribute('MA_Tutorial'))=='number'
 self.shellSlot.button.Visible=not full
 self.gadgetSlot.button.Visible=not full and not intro
 local shown=label~=nil
 self.act.root.Visible=shown
 if shown then self.act.set(label,can and F.C.soot or F.C.stone,can and F.ON_MESH.mint or F.C.ash,can) end
 self.lock.Visible=false
 if self.sideWordsY then
  local foot=full and (shown and self.sideActY-12 or self.sideActY+ACT_H) or self.slotY-8
  self.infoText.Position=UDim2.fromOffset(0,self.sideWordsY)
  self.infoText.Size=UDim2.fromOffset(SIDE,math.max(20,foot-self.sideWordsY))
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
  -- (The same square as a drone's: its colour, lit, its name in white.)
  local pale=Color3.fromRGB(232,228,222)
  local b=F.new('TextButton',r.grid,{Name='Slot'..i,Text='',AutoButtonColor=false,BackgroundColor3=pale,
   Size=UDim2.fromOffset(CELL,CELL),LayoutOrder=i,ZIndex=5,Selectable=false})
  cellFace(F,b,pale)
  local v=viewport(b,6,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,1,-36)})
  local name=F.text(b,'',16,Color3.new(1,1,1),{Name='Name',TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,4,1,-30),Size=UDim2.new(1,-8,0,20),ZIndex=9,
   TextTruncate=Enum.TextTruncate.AtEnd})
  name.FontFace=F.HEAVY;F.depthText(name,true)
  local count=F.text(b,'',20,Color3.new(1,1,1),{Name='Count',AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,6),Size=UDim2.fromOffset(60,22),
   TextXAlignment=Enum.TextXAlignment.Right,ZIndex=9})
  count.FontFace=F.HEAVY;F.depthText(count,true)
  local mark=F.new('Frame',b,{Name='Ring',Size=UDim2.new(1,-8,1,-8),Position=UDim2.fromOffset(4,4),BackgroundTransparency=1,ZIndex=10})
  F.round(mark,CELL_R-4)
  local edge=F.new('UIStroke',mark,{Name='Shown',Color=Color3.new(1,1,1),Thickness=4,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Enabled=false})
  F.new('UIScale',b,{})
  s={button=b,view=v,name=name,count=count,edge=edge,row=r,seed=i*1.7+(r.key=='gadget' and .9 or 0)}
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
 local v,short=self.F.view(self.gui)
 -- One sheet, scaled to fit (never above 1), clear of the top bar, and as
 -- wide as the screen lets it be (owner, Dec 6: "extend that grid left, and
 -- also right by pushing the detail tab to the edge").
 -- (Owner, Dec 10: "optimize all ui for phone". The 660 sheet was drawn at
 -- .48 on a phone on its side. There the sheet is 470 high, the card's
 -- stage and slots lower to fit it, and everything is drawn at about .68.)
 local SHEET_H=short and 470 or SHEET_H
 local STAGE_H=short and 104 or STAGE_H
 local k=math.min(1,(v.X-24)/MIN_W,(v.Y-(short and 66 or 72))/SHEET_H)
 self.scale.Scale=k
 local W=math.floor(math.clamp((v.X-40)/k,MIN_W,MAX_W))
 self.sheetW=W
 self.panel.Size=UDim2.fromOffset(W,SHEET_H)
 self.side.Size=UDim2.fromOffset(SIDE,SHEET_H-SIDE_Y)
 self.stage.Size=UDim2.fromOffset(SIDE,STAGE_H)
 self.big.holder.Size=UDim2.fromOffset(SIDE-48,STAGE_H-24);self.big.aspect=(SIDE-48)/(STAGE_H-24)
 self.sideName.Position=UDim2.fromOffset(0,STAGE_H+8)
 local hasSide=self:selectedCell()~=nil or self.info~=nil
 local wasShown=self.side.Visible
 self.side.Visible=hasSide
 local sideX=W-SIDE
 if hasSide and not wasShown then
  self.side.Position=UDim2.fromOffset(sideX+24,SIDE_Y);self.F.tween(self.side,.35,{Position=UDim2.fromOffset(sideX,SIDE_Y)})
 elseif hasSide then self.side.Position=UDim2.fromOffset(sideX,SIDE_Y) end
 -- The grid: everything left of the card.
 local gridW=sideX-20
 self.grid.Size=UDim2.fromOffset(gridW,SHEET_H-GRID_Y)
 self.tabBar.Size=UDim2.fromOffset(gridW,TABS_H)
 -- In the card: the stage, the name, the words, the two slots, the button.
 local sideH=SHEET_H-SIDE_Y
 local slot=short and 88 or 104
 self.sideActY=sideH-ACT_H
 self.sideWordsY=STAGE_H+52
 self.sideInfoY=self.sideWordsY
 self.slotY=self.sideActY-12-slot
 self.act.root.Position=UDim2.fromOffset(0,self.sideActY);self.act.root.Size=UDim2.fromOffset(SIDE,ACT_H)
 for i,s in ipairs({self.shellSlot,self.gadgetSlot}) do
  s.button.Size=UDim2.fromOffset(slot,slot);s.button.Position=UDim2.fromOffset((i-1)*(slot+GAP),self.slotY)
 end
 self:paintInfo()
end
-- Where a section starts, in the grid's canvas.
function B:sectionTop(key)
 -- (CanvasPosition is in screen pixels, like AbsolutePosition: the UIScale
 -- is already in both.)
 local r=self.sections[key]
 return r.section.AbsolutePosition.Y-self.grid.AbsolutePosition.Y+self.grid.CanvasPosition.Y-6*self.scale.Scale
end
-- A tab: scroll to its section.
function B:jump(key)
 local most=math.max(0,self.grid.AbsoluteCanvasSize.Y-self.grid.AbsoluteWindowSize.Y)
 local y=math.clamp(self:sectionTop(key),0,most)
 self.F.tween(self.grid,.35,{CanvasPosition=Vector2.new(0,y)})
 self.tabAt=key;self.tabHold=os.clock()+.45;self.jumped={key=key,y=y}
 self:paintTabs()
 self:play('click',{level=.5,pitch=1.2})
end
-- The lit tab: the section at the top of the grid.
function B:paintTabs()
 local F=self.F
 -- (A pressed tab stays lit until you scroll: a short grid cannot always
 -- bring its section to the top.)
 local j=self.jumped
 if j and os.clock()>=(self.tabHold or 0) and math.abs(self.grid.CanvasPosition.Y-j.y)>3 then self.jumped=nil;j=nil end
 if not j and os.clock()>=(self.tabHold or 0) then
  local at='drone'
  local y=self.grid.CanvasPosition.Y+40*self.scale.Scale
  for _,key in ipairs({'shell','gadget'}) do if self:sectionTop(key)<=y then at=key end end
  local most=math.max(0,self.grid.AbsoluteCanvasSize.Y-self.grid.AbsoluteWindowSize.Y)
  -- (At the very bottom, the last one, even if it is short.)
  if most>8 and self.grid.CanvasPosition.Y>=most-2 then at='gadget' end
  self.tabAt=at
 end
 if self.tabShown==self.tabAt then return end
 self.tabShown=self.tabAt
 for key,tab in pairs(self.tabs) do
  local on=key==self.tabAt
  tab.set(self.sections[key].label,on and F.C.soot or Color3.new(1,1,1),on and F.ON_MESH.mint or Color3.new(1,1,1),true,on and 'mint' or 'dusk')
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
 -- (A Mining Shell put on turns the body into a miner, a square of its own
 -- that comes with the server's word: the card followed the body that left
 -- and stood empty. Seen in play, Dec 7. It goes to the new miner, and
 -- until then to the first drone.)
 local crew={}
 for _,d in ipairs(list) do if d.crew then crew[d.ref]=true end end
 if self.crewSeen and self.awaitMiner and os.clock()-self.awaitMiner<8 then
  for _,d in ipairs(list) do
   if d.crew and not self.crewSeen[d.ref] then self.selected=d.ref;self.awaitMiner=nil;self.shownBig=nil;break end
  end
 end
 self.crewSeen=crew
 if self.selected and not self.info and not self:selectedCell() and list[1] then self.selected=list[1].ref;self.shownBig=nil end
 -- (The server's count, MA_Drones: what the Shield Shop goes by.)
 local cores=game:GetService('Players').LocalPlayer:GetAttribute('MA_Drones')
 if type(cores)~='number' then cores=#list end
 local label=cores..(cores==1 and ' drone core' or ' drone cores')
 -- (And what the next ones open: owner, Dec 6, "rework the whole
 -- progression thing"; Shops.nextGate: the merge machine, a shop, ground.)
 do
  local S,D=self.ctx.shops,self.ctx.dig
  local need,what=nil,nil
  if S and S.nextGate then need,what=S.nextGate(cores,D and D.RING_DRONES,D and D.ORES,S.areas(p)) end
  -- (Not during the intro: a new player has one drone and is learning to
  -- equip a shell; "4 opens the Merge Machine" comes after. Playtest, Dec 9.)
  local intro=type(Players.LocalPlayer:GetAttribute('MA_Tutorial'))=='number'
  if need and not intro then label=label..' · '..need..' opens '..what end
 end
 if self.coresShown~=label then
  self.coresShown=label
  local w=self.cores.set(cores,20,220)
  self.count.Text=label
  self.count.Position=UDim2.fromOffset(CORES_X+w+12,0)
  self.count.Size=UDim2.new(1,-(CORES_X+w+28),1,-10)
 end
 -- (A drone that came back with a new shell: its copy once it has a body.
 -- A new miner too, once its view is in the world: playtest, Dec 9, the
 -- newest miner's square stood empty.)
 for _,c in pairs(self.cells) do
  if not c.live then
   local fx=self.ctx.localFX
   local src
   if c.d.helper and c.d.conf then
    local f=fx and fx:FindFirstChild('HelperDrones');src=f and f:FindFirstChild('Helper_'..c.d.conf.Name)
   elseif c.d.crew then src=fx and fx:FindFirstChild('View_'..tostring(c.d.id)) end
   if src then c.live=true;show(c.view,self:droneModel(c.d)) end
  end
 end
 self:checkInfo()
 local hasSide=self:selectedCell()~=nil or self.info~=nil
 if hasSide~=self.side.Visible or self.laidOut~=#list then self.laidOut=#list;self:layout() end
 local merging=self:canMerge()
 for _,c in pairs(self.cells) do
  local d=c.d
  c.badge.Visible=d.research==true
  local item=d.gadget and Items.ITEMS[d.gadget]
  if d.research then
   c.badge.BackgroundColor3=item and rgb(item.color) or Color3.new(1,1,1)
   c.badge.BackgroundTransparency=item and 0 or 1
   c.badgeLine.Enabled=item==nil
  end
  c.mark.Visible=d.ref==self.selected
  c.dots.root.Visible=merging or (d.core or 1)>1
 end
 -- The sidebar.
 local c=self:selectedCell()
 local t=self.info
 if t then
  local key='info:'..t.what..':'..tostring(t.kind)
  if self.shownBig~=key then
   self.shownBig=key
   show(self.big,self:thingModel(t))
   rim(self.big,F.INK,0);self:stageColor(self:thingColor(t))
   self.sideName.Text=self:thingTitle(t)
  end
 end
 if c then
  local d=c.d
  local key=d.key..':'..tostring(c.live)
  if not t and self.shownBig~=key then
   self.shownBig=key
   show(self.big,self:droneModel(d))
   rim(self.big,F.INK,0);self:stageColor(d.shell and self:thingColor({what='shell',kind=d.shell}) or Color3.fromRGB(226,222,216))
   show(self.shellSlot.view,d.shell and shell(d.shell) or nil)
   rim(self.shellSlot.view,d.shell and F.INK or nil,0)
   self.sideName.Text=droneName(d)..' DRONE'
   self.shownGadget=nil
  end
  local g=d.research and d.gadget or nil
  if self.shownGadget~=tostring(g)..d.key then
   self.shownGadget=tostring(g)..d.key
   show(self.gadgetSlot.view,g and self:thingModel({what='gadget',kind=g}) or nil)
   rim(self.gadgetSlot.view,g and F.INK or nil,0)
  end
  -- (A drone with no formula slot: the slot is faint.)
  self.gadgetSlot.button.BackgroundTransparency=d.research and 0 or .6
  self.gadgetSlot.caption.TextTransparency=d.research and 0 or .6
  -- (The one in words: a full ink edge.)
  for which,s in pairs({shell=self.shellSlot,gadget=self.gadgetSlot}) do
   s.edge.Transparency=(self.info~=nil and self.info.what==which and self.info.from==d.ref) and 0 or .75
  end
 end
 -- The SHELLS and FORMULAS sections: their stacks, in the same grid.
 local entries=self:bagEntries(p)
 self.droneSection.caption.Text='DRONES  '..#list
 for key,r in pairs(self.rows) do
  local rowList=entries[key]
  local total=0
  for _,e in ipairs(rowList) do total+=e.count end
  r.caption.Text=total>0 and (r.label..'  '..total) or r.label
  r.empty.Text=#rowList>0 and '' or (key=='shell' and 'None spare. Buy shells at the Shell Shop.' or 'None yet.')
  r.empty.Visible=#rowList==0
  -- (FORMULAS stays out of the intro while there are none: one new thing
  -- at a time. Playtest, Dec 9.)
  if key=='gadget' then
   local hide=#rowList==0 and type(Players.LocalPlayer:GetAttribute('MA_Tutorial'))=='number'
   r.section.Visible=not hide
   if self.tabs.gadget then self.tabs.gadget.root.Visible=not hide end
  end
  for i=1,math.max(#rowList,#r.squares) do
   local s=self:bagSquare(r,i)
   local e=rowList[i]
   s.button.Visible=e~=nil
   local k=e and (e.what..':'..e.kind) or ''
   if s.key~=k then
    s.key=k
    show(s.view,e and self:thingModel(e) or nil)
    rim(s.view,e and F.INK or nil,0)
    if e and s.entry~=nil then self:pop(s.button) end
    local item=e and e.what=='gadget' and Items.ITEMS[e.kind]
    s.name.Text=not e and '' or e.what=='shell' and (e.kind=='Mining' and 'MINING' or NAMES[e.kind] or string.upper(e.kind)) or string.upper(item and item.short or e.kind)
   elseif e and s.entry and s.entry.count~=e.count then self:pop(s.button,1.04) end
   s.entry=e
   s.count.Text=(e and e.count>1) and ('×'..e.count) or ''
   local col=e and self:thingColor(e) or Color3.fromRGB(232,228,222)
   if s.color~=col then
    s.color=col;cellFace(F,s.button,col)
   end
   s.edge.Enabled=e~=nil and self:isInfo(e.what,e.kind,nil)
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
-- (Owner, Dec 6: "make that ui and not location bsed": it opens anywhere,
-- from the HUD's BAY or the bay itself, and stays until you close it.)
function B:near() return true end
function B:update()
 if not self.open then return end
 local now=os.clock()
 local dt=math.clamp(now-(self.clock or now),0,.1);self.clock=now
 if now>=(self.refreshAt or 0) then
  self.refreshAt=now+.3;self:refresh()
  -- Walking away closes it.
  if not self.closing and not self:near() then self:close();return end
  -- (Blind playtest, Dec 10: in the intro the shell went on and the next
  -- mission, "Go back down", was said under the open bay. Like the Shell
  -- Shop after its buy, it closes once the fit has shown.)
  local step=Players.LocalPlayer:GetAttribute('MA_Tutorial')
  if self.introStep==6 and step~=6 and not self.introClosing then
   self.introClosing=true
   task.delay(1.1,function() self.introClosing=nil;if self.open and not self.closing then self:close() end end)
  end
  self.introStep=step
 end
 local F=self.F
 for _,c in pairs(self.cells) do
  local conf=c.d.conf
  if c.d.research and conf then
   local r=c.d.gadget and (conf:GetAttribute('Research') or 0) or 0
   c.bar.Visible=c.d.gadget~=nil
   c.bar.Size=UDim2.new(0,math.floor((CELL-BAR_IN*2)*math.clamp(r,0,1)+.5),0,3)
   c.bar.BackgroundColor3=conf:GetAttribute('State')=='Ready' and F.VIVID.cash or F.VIVID.go
  else c.bar.Visible=false end
 end
 -- Nothing turns (owner, Dec 6: "dont animate the viewports, it looks
 -- laggy"; a turning ViewportFrame redraws every frame). The drone on the
 -- stage is tilted once, when it is shown.
 if self.big.aimed~=self.big.model then self.big.aimed=self.big.model;turn(self.big,0,.3) end
 self:paintTabs()
 local c=self:selectedCell()
 local conf=c and c.d.conf
 local r=(c and c.d.research and c.d.gadget and conf) and (conf:GetAttribute('Research') or 0) or 0
 self.gadgetBar.Size=UDim2.new(r,0,0,4)
 -- While you hold something, where it can go turns mint and the drones it
 -- fits wear a green rim.
 local pr=self.press
 local t=pr and pr.dragging and pr.what.drag or nil
 -- (A thing picked from the backpack is held too: tap a green drone.)
 local holding=t or (self.info and not self.info.from and self.info) or nil
 local glow=holding and .5+.5*math.sin(now*6) or 0
 for _,s in ipairs({self.shellSlot,self.gadgetSlot}) do
  local can=holding~=nil and c~=nil and holding.what==(s==self.shellSlot and 'shell' or 'gadget') and fits(holding,c.d)
  local over=can and self.hover~=nil and self.hover.button==s.button
  s.glow.ImageTransparency=can and (over and 0 or .55-glow*.25) or 1
 end
 for _,cell in pairs(self.cells) do
  local can=holding~=nil and fits(holding,cell.d) and cell.d.ref~=holding.from
  local over=can and self.hover~=nil and self.hover.button==cell.button
  cell.mark.Visible=can or cell.d.ref==self.selected
  cell.ring.Color=can and F.VIVID.go or Color3.new(1,1,1)
  cell.ring.Thickness=can and (over and 7 or 4+math.floor(glow*2+.5)) or 4
  cell.dim.BackgroundTransparency=(holding and not can) and .45 or 1
 end
 -- The backpack's things float a little, each on its own beat, and now and
 -- then one glints. (Moving the frame does not redraw the viewport.)
 local all={}
 for _,row in pairs(self.rows) do
  for _,s in ipairs(row.squares) do
   if s.entry and s.button.Visible then
    table.insert(all,s)
    s.view.holder.Position=UDim2.fromOffset(8,8+math.floor(math.sin(now*1.6+s.seed)*2+.5))
   end
  end
 end
 if #all>0 and now>=(self.glintAt or 0) then
  self.glintAt=now+1.2+math.random()*1.6
  self:glint(all[math.random(1,#all)])
 end
 local overBag=self.hover~=nil and self.hover.bag==true
 for _,row in pairs(self.rows) do
  row.caption.TextColor3=(overBag and t and t.what==row.key) and F.VIVID.go:Lerp(INK,.3) or INK
 end
end

------------------------------------------------------------------ open / close
function B:isOpen() return self.open end
function B:toggle(station) if self.open then self:close() else self:openBay(station) end end
-- look: opened from the HUD's square, anywhere, to see and not to change.
function B:openBay(station,look)
 local p=self.ctx.profile()
 if not p or self.open then return end
 local F=self.F
 self.viewOnly=false;self.lookAt=nil
 self.station=station
 self.info=nil
 self.open=true;self.gui.Enabled=true
 -- (Fresh copies of the drones as they are now.)
 for _,c in pairs(self.cells) do c.button:Destroy() end
 table.clear(self.cells)
 self.shownBig=nil;self.shownGadget=nil
 local was=self.selected
 self.selected=nil
 self.side.Visible=false
 self.grid.CanvasPosition=Vector2.zero
 self:layout()
 self.veil.BackgroundTransparency=1;F.tween(self.veil,.35,{BackgroundTransparency=.35});F.blur(true,.35)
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
 do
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
 F.tween(self.veil,.14,{BackgroundTransparency=1});F.blur(false,.2)
 F.tween(self.panel,.14,{Position=UDim2.new(.5,0,.5,12)},Enum.EasingStyle.Quad,Enum.EasingDirection.In).Completed:Connect(function()
  self.gui.Enabled=false;self.open=false;self.closing=false;self.panel.Position=UDim2.fromScale(.5,.5)
  if self.ctx.onVisibility then self.ctx.onVisibility() end
 end)
 self:play('click',{level=.45,pitch=.8})
end
function B:stageColor(color)
 self.stage.BackgroundColor3=color
 if self.stageDepth~=color then self.stageDepth=color;self.F.depth(self.stage,{color=color,tile=170,dots=.5,line=2}) end
 self.stageFall.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,color:Lerp(Color3.new(1,1,1),.35)),ColorSequenceKeypoint.new(.6,color),
  ColorSequenceKeypoint.new(1,color:Lerp(INK,.25))})
end
-- (The Stock Shop shows the same shells: ShopView.stock.)
B.shellModel=shell;B.viewport=viewport;B.show=show;B.turn=turn;B.rim=rim;B.vial=vial
return B
