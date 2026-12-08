-- Plot displays (owner, Dec 3: "in plots there should be like displays that
-- show you which rocks and areas and stuff you have"). Things on your plot,
-- not a screen: anyone walking up the path to your gate sees them.
--
-- Just inside the plot's inner edge, facing the gate:
--  * the ore shelf (left): five pedestals, Amber to Diamond. An ore you have
--    dug stands there as a crystal in its colour, as big as the biggest one
--    you have found; one you have not is a dull grey lump.
--  * the collection board (behind the shelf): the twelve ore modifiers in
--    the top row and the six items below, each lit in its colour once you
--    have had it (a gold corner: you hold its formula); dark until then.
--  * the area table (right): the field from above, hub, green belt and the
--    four ore sides with Diamond on a corner, each in its ore's colour once
--    your drones have opened it, dark stone while it is shut.
--  * the kindness jar (beside the table): one glowing pebble for every
--    napping drone of someone else's you have tucked in.
--
-- Server only (bundled as Config.PlotDisplays). PD.show(plot,state) builds
-- or rebuilds the plot's Displays model when the state changes; PD.clear
-- takes it away (an open plot shows nothing).
local PD={}

PD.STONE=Color3.fromRGB(206,198,190)   -- pale warm stone: plinths and the board
PD.DARK=Color3.fromRGB(150,144,142)    -- what you have not found yet: a duller stone, an empty slot (a navy grey read as heavy black blocks)
PD.INK=Color3.fromRGB(24,22,30)        -- the words' outline
PD.GOLD=Color3.fromRGB(255,196,56)
PD.INSET=9                              -- studs in from the plot's inner edge
PD.SIDE=21                              -- studs off the plot's centre line
PD.HALF=40                              -- half a plot (Map.PlotRing PlotSize 80)
PD.MAX_PEBBLES=48

local FONT=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)

local function part(parent,name,size,cf,color,material,shape)
 local p=Instance.new('Part')
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic
 if shape then p.Shape=shape end
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end
local function rgb(t) return Color3.fromRGB(t[1],t[2],t[3]) end
-- A word floating over a thing: Builder Sans heavy with an ink outline, no
-- box (Flat.label's look, made on the server).
local function word(anchor,text,color,size,lift)
 local gui=Instance.new('BillboardGui')
 gui.Name='Word';gui.Size=UDim2.fromOffset(220,size+8);gui.StudsOffsetWorldSpace=Vector3.new(0,lift,0)
 gui.MaxDistance=70;gui.LightInfluence=0;gui.Adornee=anchor;gui.Parent=anchor
 local t=Instance.new('TextLabel')
 t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.Text=text;t.TextColor3=color
 t.FontFace=FONT;t.TextSize=size;t.Parent=gui
 local s=Instance.new('UIStroke');s.Color=PD.INK;s.Thickness=1.5;s.Transparency=.12;s.LineJoinMode=Enum.LineJoinMode.Round;s.Parent=t
 return gui
end

-- Where the displays stand: the plot's centre and the way out from the hub.
function PD.frame(plot)
 local c=plot:GetAttribute('Center')
 local deg=plot:GetAttribute('AngleDegrees')
 if typeof(c)~='Vector3' or type(deg)~='number' then return nil end
 local a=math.rad(deg)
 local out=Vector3.new(math.cos(a),0,math.sin(a))
 local right=Vector3.new(-out.Z,0,out.X)
 return c,out,right
end

local function ground(at,groundY)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
 local map=workspace:FindFirstChild('MiningAway')
 if not map then return groundY end
 params.FilterDescendantsInstances={map};params.RespectCanCollide=true
 -- (From just above the ground, so a roof or a sign overhead is not it.)
 local hit=workspace:Raycast(Vector3.new(at.X,groundY+6,at.Z),Vector3.new(0,-24,0),params)
 return hit and hit.Position.Y or groundY
end

-- The ore shelf and, behind it, the collection board.
local function shelf(model,cf,state,ores,mods,items)
 part(model,'Plinth',Vector3.new(21,1.6,5),cf*CFrame.new(0,.8,0),PD.STONE)
 for i,ore in ipairs(ores) do
  -- (Local +X is on the visitor's left: they face the shelf from -Z.)
  local x=(3-i)*4
  local top=cf*CFrame.new(x,1.6,0)
  part(model,'Pedestal',Vector3.new(2.6,1.2,2.6),top*CFrame.new(0,.6,0),PD.STONE)
  local on=top*CFrame.new(0,1.2,0)
  local kg=state.ores[i] or 0
  if kg>0 then
   -- Its crystal, as big as your biggest (capped, so Diamond fits the shelf).
   local h=2+math.min(kg,12)*.18
   local color=rgb(ore.color)
   local main=part(model,'Crystal',Vector3.new(1.2,h,1.2),on*CFrame.new(0,h/2,0)*CFrame.Angles(0,math.rad(45),math.rad(7)),color,Enum.Material.Glass)
   main.Transparency=.12
   part(model,'Crystal',Vector3.new(.7,h*.55,.7),on*CFrame.new(.7,h*.27,.3)*CFrame.Angles(0,math.rad(20),math.rad(-24)),color,Enum.Material.Glass).Transparency=.12
   part(model,'Crystal',Vector3.new(.6,h*.42,.6),on*CFrame.new(-.6,h*.2,-.4)*CFrame.Angles(math.rad(18),math.rad(60),math.rad(20)),color,Enum.Material.Glass).Transparency=.12
   word(main,string.upper(ore.name)..'  '..string.format('%.1f',kg)..' kg',color,18,h/2+1.4)
  else
   part(model,'Lump',Vector3.new(1.1,.8,1.1),on*CFrame.new(0,.5,0)*CFrame.Angles(math.rad(12),math.rad(30+i*17),math.rad(-9)),PD.DARK,Enum.Material.Slate)
  end
 end
 -- The board: modifiers in the top row, items below; both above the
 -- crystals (at 6.6 the item row hid behind them).
 local board=cf*CFrame.new(0,0,2.9)
 part(model,'Board',Vector3.new(21,9.6,.8),board*CFrame.new(0,4.8,0),PD.STONE)
 local face=board*CFrame.new(0,0,-.5)
 for i,m in ipairs(mods) do
  local x=(6.5-i)*1.62
  local seen=bit32.btest(state.mods,m.bit)
  local tile=part(model,'Mod',Vector3.new(1.3,1.3,.2),face*CFrame.new(x,8.5,0),seen and rgb(m.color) or PD.DARK,seen and Enum.Material.SmoothPlastic or Enum.Material.Slate)
  tile:SetAttribute('Modifier',m.name);tile:SetAttribute('Seen',seen)
 end
 for i,it in ipairs(items) do
  local x=(3.5-i)*3.2
  local tile=part(model,'Item',Vector3.new(2.4,2.4,.2),face*CFrame.new(x,6.4,0),it.known and rgb(it.color) or PD.DARK,it.known and Enum.Material.SmoothPlastic or Enum.Material.Slate)
  tile:SetAttribute('Item',it.kind);tile:SetAttribute('Known',it.known)
  if it.formula then
   part(model,'Formula',Vector3.new(.7,.7,.12),face*CFrame.new(x-.85,7.25,-.16),PD.GOLD,Enum.Material.Neon)
  end
 end
end

-- The area table: the field from above, as the map is laid out since Dec 3
-- (DigCube.useBiomes): the stone hub, the green belt round it, then Amber,
-- Ruby, Quartz and Violet each on its own side, and Diamond out on the
-- corner between Quartz and Violet. A side is in its ore's colour once your
-- drones have opened it (MA_Rings), plain dark stone while it is shut.
local function pinwheel(model,top,inner,w,h,side,color,mat)
 local len=(inner+w)*2
 return part(model,'Area',Vector3.new(len-w,h,w),top*CFrame.Angles(0,side*math.pi/2,0)*CFrame.new(w/2,h/2,inner+w/2),color,mat)
end
local function rings(model,cf,state,ores)
 part(model,'Table',Vector3.new(11,3,11),cf*CFrame.new(0,1.5,0),PD.STONE)
 local top=cf*CFrame.new(0,3,0)
 part(model,'Hub',Vector3.new(2,.3,2),top*CFrame.new(0,.15,0),Color3.fromRGB(150,146,140))
 for side=0,3 do pinwheel(model,top,1,1.2,.35,side,Color3.fromRGB(126,198,114)) end
 for i=1,4 do
  local ore=ores[i];local open=i<=state.rings
  local piece=pinwheel(model,top,2.2,3.3,open and .6 or .25,i-1,open and rgb(ore.color) or PD.DARK,open and Enum.Material.SmoothPlastic or Enum.Material.Slate)
  piece:SetAttribute('Ore',ore.name);piece:SetAttribute('Open',open)
 end
 local diamond=ores[5]
 if diamond then
  local open=state.rings>=5
  local corner=top*CFrame.Angles(0,2.5*math.pi/2,0)*CFrame.new(0,0,6.2)
  local gem=part(model,'Diamond',open and Vector3.new(1.3,2.4,1.3) or Vector3.new(1.2,.9,1.2),corner*CFrame.new(0,open and 1.8 or 1,0)*CFrame.Angles(0,math.rad(45),0),
   open and rgb(diamond.color) or PD.DARK,open and Enum.Material.Glass or Enum.Material.Slate)
  gem:SetAttribute('Ore',diamond.name);gem:SetAttribute('Open',open)
  if open then gem.Transparency=.1 end
 end
 local anchor=part(model,'Anchor',Vector3.new(.2,.2,.2),top*CFrame.new(0,.2,0),PD.STONE)
 anchor.Transparency=1
 word(anchor,'AREAS  '..math.min(state.rings,#ores)..'/'..#ores,Color3.fromRGB(96,232,110),20,3.4)
end

-- The kindness jar: glass, a lid, a pebble for every drone you tucked in.
local function jar(model,cf,state)
 local base=cf*CFrame.new(0,0,0)
 part(model,'JarBase',Vector3.new(3,1,3),base*CFrame.new(0,.5,0),PD.STONE)
 local up=CFrame.Angles(0,0,math.pi/2)
 local glass=part(model,'Jar',Vector3.new(3.4,2.4,2.4),base*CFrame.new(0,2.7,0)*up,Color3.fromRGB(220,236,244),Enum.Material.Glass,Enum.PartType.Cylinder)
 glass.Transparency=.62;glass.CastShadow=false
 part(model,'Lid',Vector3.new(.5,2.6,2.6),base*CFrame.new(0,4.6,0)*up,Color3.fromRGB(176,124,86),Enum.Material.Wood,Enum.PartType.Cylinder)
 local n=math.min(state.kindness,PD.MAX_PEBBLES)
 local tints={PD.GOLD,Color3.fromRGB(255,170,200),Color3.fromRGB(150,220,255),Color3.fromRGB(170,236,140)}
 for k=1,n do
  local layer=math.floor((k-1)/8)
  local a=(k-1)%8/8*math.pi*2+layer*.4
  local r=(k%2==0) and .55 or .25
  part(model,'Pebble',Vector3.new(.42,.42,.42),base*CFrame.new(math.cos(a)*r,1.75+layer*.42,math.sin(a)*r),tints[k%#tints+1],Enum.Material.Neon,Enum.PartType.Ball).CastShadow=false
 end
 if state.kindness>0 then word(glass,state.kindness..' TUCKED IN',PD.GOLD,18,2.6) end
end

-- A short string that changes when anything shown changes.
function PD.signature(state)
 local t={state.rings,state.mods,state.kindness}
 for i=1,5 do table.insert(t,state.ores[i] or 0) end
 for _,it in ipairs(state.items) do table.insert(t,(it.known and 1 or 0)+(it.formula and 2 or 0)) end
 return table.concat(t,',')
end

function PD.clear(plot)
 local old=plot and plot:FindFirstChild('Displays')
 if old then old:Destroy() end
end

-- state: {ores={[tier]=best kg}, rings=open rings, mods=OreMods bit mask,
-- items={{kind,color,known,formula}...}, kindness=count}; ores = DigCube.ORES,
-- mods = OreMods.LIST. groundY: the hub ground's top, if the ray finds nothing.
function PD.show(plot,state,ores,mods,groundY)
 local c,out,right=PD.frame(plot)
 if not c then return false end
 PD.clear(plot)
 local model=Instance.new('Model');model.Name='Displays'
 local inward=-out
 local base=c+inward*(PD.HALF-PD.INSET)
 local function at(offset)
  local p=base+right*offset
  local y=ground(p,groundY)
  -- Facing the gate (toward the hub): their fronts are local -Z.
  return CFrame.lookAt(Vector3.new(p.X,y,p.Z),Vector3.new(p.X,y,p.Z)+inward)
 end
 shelf(model,at(-PD.SIDE),state,ores,mods,state.items)
 rings(model,at(PD.SIDE-2),state,ores)
 jar(model,at(PD.SIDE+6),state)
 model.Parent=plot
 return true
end

return PD
