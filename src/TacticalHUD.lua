--!strict
-- Compact mineral HUD and contextual fleet commands. Presentation only.
local Players = game:GetService('Players')
local UIS = game:GetService('UserInputService')
local RunService = game:GetService('RunService')
local interfaceKit=nil
local HUD = {}
HUD.__index = HUD
-- The Flat language (owner, Nov 25: "UI OVERHAUL ... super flat and grid
-- based with barely any text"; the client's Shops.Flat, reached here as
-- refs.interface.flat): warm greys, square blocks on an 8 px grid, Builder
-- Mono, grain on the blocks that matter.
local C = {
 panel=Color3.fromRGB(78,73,72), line=Color3.fromRGB(46,43,43),
 text=Color3.fromRGB(246,244,243), muted=Color3.fromRGB(196,189,188),
 blue=Color3.fromRGB(232,227,226), green=Color3.fromRGB(232,227,226),
 red=Color3.fromRGB(168,160,159), track=Color3.fromRGB(102,96,95),
 money=Color3.fromRGB(78,73,72), gold=Color3.fromRGB(255,255,255), violet=Color3.fromRGB(208,201,200),
 card=Color3.fromRGB(78,73,72), coin=Color3.fromRGB(78,73,72), coinEdge=Color3.fromRGB(78,73,72), caption=Color3.fromRGB(168,160,159),
 bone=Color3.fromRGB(246,244,243), paper=Color3.fromRGB(232,227,226), stone=Color3.fromRGB(208,201,200), ash=Color3.fromRGB(128,121,119),
}
-- Vivid (owner, Nov 28: "too many redundant colors and containers. it needs
-- to be more vibrant, and less slop"; docs/LUCK_UI_RESEARCH.md): the card's
-- dusk block and gold strip are gone. Its words float on the world outlined
-- in ink, cash a big gold number, guidance gold, and the bag's five cells
-- are the only blocks (see-through ink slots filling in strong colour).
local V={ink=Color3.fromRGB(34,24,44),cash=Color3.fromRGB(255,204,51),luck=Color3.fromRGB(255,184,40),go=Color3.fromRGB(64,226,120),
 white=Color3.new(1,1,1)}
local function ink(o: GuiObject, thick: number?)
 local s=o:FindFirstChild('Ink') :: UIStroke?
 if not s then local made=Instance.new('UIStroke');made.Name='Ink';made.Parent=o;s=made end
 local stroke=s :: UIStroke
 -- (Round joins: mitred corners spiked into the next letter and the
 -- heavy words read as one smudge; owner, Nov 29: "some text is unreadible".)
 stroke.Color=V.ink;stroke.Thickness=thick or 2;stroke.LineJoinMode=Enum.LineJoinMode.Round
 return stroke
end
-- The ground's pastels, made strong for the bag's cells.
local function strong(c: Color3): Color3
 local h,sat,v=c:ToHSV()
 return Color3.fromHSV(h,math.min(1,sat*1.7+.08),math.min(1,v))
end
local MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
-- (Owner, Nov 25 later: "more abstract and overall larger", and "the
-- backpack ui just doesnt fill up": with a 300-unit bag ten squares were 30
-- units each. Twenty now, in two rows, each 5% of the bag.)
-- (Nov 26 later: five, much larger: "there should only be 5 squares".)
local BAG_CELLS=5
local LINES,LINE_GAP=12,9
-- A whole cell in the bag: one plain colour (owner, Nov 29).
local CELL_PLAIN=Color3.fromRGB(206,200,212)
local WIDTH=248
local function frame(parent: Instance, name: string, color: Color3): Frame
 local f = Instance.new('Frame')
 f.Name=name; f.BackgroundColor3=color; f.BorderSizePixel=0
 f.ZIndex=parent:IsA('GuiObject') and parent.ZIndex+1 or 2; f.Parent=parent
 return f
end
local function text(parent: Instance, name: string, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
 local t=Instance.new('TextLabel'); t.Name=name; t.Position=UDim2.fromOffset(x,y); t.Size=UDim2.fromOffset(w,h)
 t.BackgroundTransparency=1; t.TextColor3=color; t.TextSize=size; t.FontFace=MONO
 t.TextXAlignment=Enum.TextXAlignment.Left; t.TextTruncate=Enum.TextTruncate.AtEnd; t.Text=''
 t.ZIndex=parent:IsA('GuiObject') and parent.ZIndex+1 or 2; t.Parent=parent
 return t
end
local function plain(f: GuiObject)
 if interfaceKit then interfaceKit.unskin(f) end
 f.BackgroundTransparency=1; f.Active=false
 for _,child in f:GetChildren() do if child:IsA('UIStroke') or child:IsA('UIGradient') then child:Destroy() end end
end
-- Fixed screen size, lifted clear of the plot and crystals.
function HUD.styleWorldLabel(gui: BillboardGui)
 if gui.Name~='TestLabel' then return end
 local anchor=gui.Parent
 if not anchor or not anchor:IsA('BasePart') then return end
 local field=anchor:GetAttribute('FieldId')
 local accent=field and anchor.Color or C.gold
 gui.Size=UDim2.fromOffset(field and 154 or 142,36)
 gui.Enabled=false
 gui.MaxDistance=38
 gui.AlwaysOnTop=false; gui.LightInfluence=0; gui.Adornee=anchor; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 gui.StudsOffset=Vector3.zero; gui.ExtentsOffset=Vector3.zero
 gui.StudsOffsetWorldSpace=Vector3.new(0,anchor.Size.Y*.5+3,0)
 local names={PackStation='WORKSHOP',PrestigeStation='PRESTIGE',Printer='DRONE PRINTER',Converter='SELL ORE'}
 for _,label in gui:GetChildren() do
  if not label:IsA('TextLabel') then continue end
  if field then label.Text=tostring(field)..'  '..string.upper(anchor.Parent.Name)
  elseif names[anchor.Name] then label.Text=names[anchor.Name] end
  label.AnchorPoint=Vector2.new(.5,.5); label.Position=UDim2.fromScale(.5,.5); label.Size=UDim2.fromScale(1,1)
  label.BackgroundColor3=C.panel; label.BackgroundTransparency=0
  label.TextColor3=C.text; label.FontFace=MONO_BOLD
  label.TextScaled=false; label.TextSize=14; label.TextWrapped=false; label.TextStrokeTransparency=1
  label.BorderSizePixel=0
  for _,v in label:GetChildren() do if v:IsA('UISizeConstraint') or v:IsA('UITextSizeConstraint') or v:IsA('UIPadding') then v:Destroy() end end
  for _,v in label:GetChildren() do if v:IsA('UICorner') or v:IsA('UIStroke') then v:Destroy() end end
 end
end

function HUD.attachHealth(view: Model, source: Instance, color: Color3, turret: boolean?)
	local anchor = view.PrimaryPart or view:FindFirstChildWhichIsA('BasePart', true)
	if not anchor then return end
	if anchor:FindFirstChild('TacticalHealth') then return end
	local gui = Instance.new('BillboardGui')
	gui.Name = 'TacticalHealth'; gui.Adornee = anchor; gui.AlwaysOnTop = false; gui.LightInfluence=0
	gui.Size = UDim2.fromScale(turret and 5.5 or 2.6, .3); gui.MaxDistance = turret and 120 or 75
	gui.StudsOffsetWorldSpace = Vector3.new(0, turret and 6 or 2, 0); gui.Parent = anchor
	local track = frame(gui, 'Track', C.panel); track.Size = UDim2.fromScale(1, 1); track.ClipsDescendants = true
	track.AnchorPoint=Vector2.new(.5,.5); track.Position=UDim2.fromScale(.5,.5)
	local cap=Instance.new('UISizeConstraint'); cap.MaxSize=Vector2.new(turret and 84 or 44,6); cap.Parent=track
	local fill = frame(track, 'Fill', color);fill.Position=UDim2.fromScale(0,0)
	local function update()
		local health = source:GetAttribute('HP') or 0
		local maximum = source:GetAttribute('MaxHP') or 1
		fill.Size = UDim2.fromScale(math.clamp(health / math.max(1, maximum), 0, 1), 1)
		gui.Enabled = health > 0 and (turret==true or health<maximum)
	end
	update()
	local hp = source:GetAttributeChangedSignal('HP'):Connect(update)
	local maxHP = source:GetAttributeChangedSignal('MaxHP'):Connect(update)
	gui.Destroying:Connect(function() hp:Disconnect(); maxHP:Disconnect() end)
end

-- Flat side readouts appear as their mineral areas are unlocked.
local minerals={'Quartz','Ruby','Cobalt','Violet','Emerald'}
local mineralColors={Color3.fromRGB(180,225,213),Color3.fromRGB(246,112,143),Color3.fromRGB(114,177,255),Color3.fromRGB(198,154,255),Color3.fromRGB(100,229,165)}
local selectorText={
 Working='Mining at pin', FinishingCut='Finishing prior cut', Moving='Miners on the way',
 SharedCut='Crew working together',
 Recharging='Miners recharging', Waiting='Waiting at pin', NoMiners='Waiting for miners', Paused='Mining paused',
 BagFull='Backpack full', LooseOre='Move closer to ore', Pressing='Compactor pressing', Surge='Crew surge · +50%', SurgeReady='Surge ready',
 Refilling='Plot refilling', Growing='Crystals growing', Claimed='Other crew mining', NoCrystals='Move pin to crystals',
 Hauling='Hauling to workshop', Gathering='Vacuum gathering',
}
local function compact(value)
 if value>=1e9 then return string.format('%.1fB',value/1e9) elseif value>=1e6 then return string.format('%.1fM',value/1e6) elseif value>=10000 then return string.format('%.1fk',value/1000) end
 return tostring(math.floor(value))
end
-- The bag's five cells, as a row on the HUD and as drawers on the pack on
-- your back (owner, Nov 26 later: "there should only be 5 squares. keep the
-- same total backpack storage so the squares, or cells are much larger").
-- One tracker per bag turns the bag's units and the transfers of its owner's
-- automation drones (Helpers: Xfer, XferKind, XferSlot, Progress, Rate,
-- ProgAt, XferResult on each drone's Configuration) into what each of the
-- five places shows, and keeps a spring per place so cells slide and jiggle:
--  * coming (a vacuumer feeding a cell in): the place after the whole cells
--    is reserved (the cells after it slide over), shows diagonal lines and
--    fills with white from the bottom as the cell goes down the rope; in, it
--    is a whole cell and springs (owner: "when done, the cell has a nice
--    spring animation signicying the square is filled").
--  * going (a grabber pulling one out): the server's random whole cell shows
--    the lines and drains; out, it is gone and the cells after it slide down
--    into the gap with a jiggle (owner: "the other cells slide down with a
--    nice jiggle physicsy animation as they fill the gap").
-- items[k]: kind 'empty' | 'full' | 'part' | 'in' | 'out', fill (0..1),
-- cell (which of the bag's cells, for its colour). st[k]: off (places away
-- from home, springing to 0), vel, scale (springing to 1), svel.
local Cells={}
Cells.__index=Cells
Cells.N=5
Cells.MAX=100000 -- (Helpers.SELL.MAX_CELL)
function Cells.size(capacity: number): number
 return math.clamp(math.ceil(capacity/Cells.N),1,Cells.MAX)
end
function Cells.new()
 local st={}
 for k=1,Cells.N do st[k]={off=0,vel=0,scale=1,svel=0} end
 return setmetatable({st=st,last={},active={},items={},part=0},Cells)
end
-- Where a transfer is now: the server's progress carried forward at its rate.
function Cells.progress(conf: Instance,serverNow: number): number
 local p=tonumber(conf:GetAttribute('Progress')) or 0
 local rate=tonumber(conf:GetAttribute('Rate')) or 0
 local at=tonumber(conf:GetAttribute('ProgAt')) or serverNow
 return math.clamp(p+rate*math.clamp(serverNow-at,0,.3),0,1)
end
function Cells:shift(from: number,dir: number)
 local st,N=self.st,Cells.N
 if dir<0 then
  -- Everything after `from` moves one place down (into the gap).
  for k=from,N-1 do local s=st[k+1];st[k]={off=s.off+1,vel=s.vel,scale=s.scale,svel=s.svel} end
  st[N]={off=0,vel=0,scale=1,svel=0}
 else
  -- Everything from `from` moves one place up; `from` opens from nothing.
  for k=N,from+1,-1 do local s=st[k-1];st[k]={off=s.off-1,vel=s.vel,scale=s.scale,svel=s.svel} end
  st[from]={off=0,vel=0,scale=.2,svel=0}
 end
 -- (A shove for the jiggle.)
 for k=from,N do st[k].vel+=dir*-1.5 end
end
-- confs: the owner's drone Configurations. Returns items.
function Cells:step(units: number,capacity: number,confs: {Instance},serverNow: number,now: number,dt: number,reduced: boolean?): {any}
 local N=Cells.N
 local cell=Cells.size(capacity)
 local whole=math.floor(units/cell+1e-6)
 local lastWhole=self.whole or whole
 local xin,xout=nil,nil
 for _,conf in ipairs(confs) do
  local id=conf:GetAttribute('Xfer') or ''
  local prev=self.last[conf]
  if prev and prev.id~=id then
   -- A transfer ended: in or out (the bag's units may land a moment later).
   local ok=conf:GetAttribute('XferResult')==prev.id..':ok'
   if prev.kind=='In' then
    if ok then
     if whole<=lastWhole then self.pendIn={whole=whole,at=now} end
     self.st[math.clamp(prev.slot,1,N)].svel+=reduced and 0 or 11
    else self:shift(prev.slot,-1) end
   elseif prev.kind=='Out' and ok then
    if whole>=lastWhole then self.pendOut={whole=whole,at=now} end
    if not reduced then self:shift(prev.slot,-1) end
   end
   self.last[conf]=nil;prev=nil
  end
  if id~='' then
   local kind=conf:GetAttribute('XferKind')
   if not prev then
    prev={id=id,kind=kind,slot=0}
    if kind=='In' then
     prev.slot=math.min(N,whole+1)
     if not reduced then self:shift(prev.slot,1) end
    else prev.slot=math.clamp(tonumber(conf:GetAttribute('XferSlot')) or 1,1,N) end
    self.last[conf]=prev
   end
   if kind=='In' then xin={slot=prev.slot,p=Cells.progress(conf,serverNow)}
   else xout={slot=prev.slot,p=Cells.progress(conf,serverNow)} end
  end
 end
 for conf in pairs(self.last) do if not conf.Parent then self.last[conf]=nil end end
 -- A whole cell from your own rock (not a drone's): a small spring too.
 if whole>lastWhole and not self.pendIn and whole<=N and not reduced then self.st[whole].svel+=6 end
 self.whole=whole
 -- The server's result can beat the bag's units here by a moment.
 local shown=whole
 if self.pendOut then
  if whole<self.pendOut.whole or now-self.pendOut.at>2 then self.pendOut=nil else shown-=1 end
 end
 if self.pendIn then
  if whole>self.pendIn.whole or now-self.pendIn.at>2 then self.pendIn=nil else shown+=1 end
 end
 shown=math.clamp(shown,0,N)
 local part=math.clamp(units/cell-whole,0,1)
 if self.pendOut or self.pendIn then part=self.part end
 self.part+=(part-self.part)*math.min(1,dt*14)
 if math.abs(part-self.part)<.003 then self.part=part end
 local items={}
 for i=1,shown do items[i]={kind='full',fill=1,cell=i} end
 if xout and xout.slot<=shown then items[xout.slot]={kind='out',fill=1-xout.p,cell=xout.slot} end
 if xin then table.insert(items,math.min(#items+1,xin.slot),{kind='in',fill=xin.p,cell=0}) end
 if self.part>.004 and #items<N then table.insert(items,{kind='part',fill=self.part,cell=shown+1}) end
 for k=#items+1,N do items[k]={kind='empty',fill=0,cell=0} end
 for k=N+1,#items do items[k]=nil end
 self.items=items
 -- Springs: soft enough to overshoot (the jiggle), quick to settle.
 local w,z,ws,zs=17,.38,20,.32
 for k=1,N do
  local s=self.st[k]
  if reduced then s.off=0;s.vel=0;s.scale=1;s.svel=0
  else
   s.vel+=(-s.off*w*w-s.vel*2*z*w)*dt;s.off+=s.vel*dt
   s.svel+=(-(s.scale-1)*ws*ws-s.svel*2*zs*ws)*dt;s.scale+=s.svel*dt
   if math.abs(s.off)<.002 and math.abs(s.vel)<.01 then s.off=0;s.vel=0 end
  end
 end
 return items
end
HUD.BagCells=Cells

function HUD.new(refs: any)
 interfaceKit=refs.interface
 local self: any=setmetatable({refs=refs,input=UIS:GetLastInputType(),wallets={},saleCredits={},flat=refs.interface and refs.interface.flat},HUD)
 plain(refs.resources)
 local keys={'Money'};for _,key in ipairs(refs.resourceOrder or {}) do table.insert(keys,key) end
 for i,key in ipairs(keys) do
  local row=frame(refs.resources,'Wallet_'..key,C.panel);plain(row)
  local money=key=='Money'
  local color=money and C.money or Color3.fromRGB(table.unpack(refs.resourceColors[key]))
  local name=text(row,'MineralName',0,0,116,24,15,color);name.Text=money and '' or refs.resourceNames[key]
  local value=text(row,'Balance',116,0,64,24,18,C.text);value.TextXAlignment=Enum.TextXAlignment.Right
  local entry={key=key,tile=row,name=name,value=value,color=color,untilAt=0,last=0}
  if money then
   -- Cash leads the card: a coin and a large number that rolls to its value,
   -- with what just came in floating beside it.
   -- No coin: a small square marks cash (sale credits fly into it) and the
   -- number sits beside it on the card's bone strip.
   name.Visible=false
   local coin=frame(row,'Coin',C.coin);coin.Size=UDim2.fromOffset(10,10);coin.Position=UDim2.fromOffset(0,22)
   local mark=text(coin,'Mark',0,0,8,8,1,C.coin);mark.Text='';mark.Visible=false
   value.Position=UDim2.fromOffset(22,0);value.Size=UDim2.fromOffset(170,52);value.TextSize=42;value.FontFace=HEAVY
   value.TextXAlignment=Enum.TextXAlignment.Left;value.TextColor3=V.cash;value.Text='0'
   value.TextStrokeTransparency=1;ink(value,3)
   coin.BackgroundColor3=V.cash;ink(coin,2)
   local gain=text(row,'Gain',WIDTH-100,0,100,52,20,V.go);gain.TextXAlignment=Enum.TextXAlignment.Right;gain.FontFace=HEAVY;gain.TextTransparency=1
   ink(gain,2)
   entry.coin=coin;entry.gain=gain;entry.shown=0;entry.gainAmount=0;entry.gainAt=-10
  end
  self.wallets[i]=entry
 end
 -- The pinned next goal (the cheapest gear upgrade not yet maxed) and how
 -- close the wallet is to it.
 self.goal=frame(refs.resources,'NextGoal',C.panel);plain(self.goal);self.goal.Visible=false
 self.goalName=text(self.goal,'Goal',0,0,170,24,16,C.muted)
 self.goalPrice=text(self.goal,'Price',WIDTH-90,0,90,24,16,C.text);self.goalPrice.TextXAlignment=Enum.TextXAlignment.Right;self.goalPrice.FontFace=MONO_BOLD
 self.goalTrack=frame(self.goal,'Track',C.track);self.goalTrack.Position=UDim2.fromOffset(0,28);self.goalTrack.Size=UDim2.fromOffset(WIDTH,6)
 self.goalFill=frame(self.goalTrack,'Fill',C.stone);self.goalFill.Size=UDim2.fromScale(0,1)
 self.goalGrain=self.flat and select(2,self.flat.grain(self.goalFill,.5)) or nil
 self.cargo=frame(refs.resources,'CargoCounter',C.panel);plain(self.cargo)
 local name=text(self.cargo,'Caption',0,0,40,24,18,V.white);name.Text='Bag';name.FontFace=HEAVY;ink(name)
 -- What the bag would sell for now (marks included): the reason to go sell.
 self.worth=text(self.cargo,'Worth',46,0,90,24,18,V.white);self.worth.FontFace=HEAVY;ink(self.worth)
 refs.cargoText.Parent=self.cargo;refs.cargoText.TextColor3=C.text;refs.cargoText.TextWrapped=false;refs.cargoText.FontFace=HEAVY
 refs.cargoText.TextStrokeTransparency=1;ink(refs.cargoText)
 refs.cargoText.TextXAlignment=Enum.TextXAlignment.Right;refs.cargoText.TextTruncate=Enum.TextTruncate.AtEnd
 refs.cargoTrack.Visible=false
 self.cargoSlots={}
 self.bagCells=Cells.new()
 -- The bag's five squares (BagCells). Each is a canvas so it can jiggle
 -- (turn and squash) and still clip what is in it: the rock in it, the
 -- diagonal lines of a cell on its way, the white of a cell coming in,
 -- and live grain when the bag is full.
 for i=1,BAG_CELLS do
  -- (Owner, Nov 29: "each cell that moves in the animation is this white
  -- cell. the bg does not move with it". The ink square stays in its place;
  -- only what is in it slides, jiggles and squashes.)
  local back=frame(self.cargo,'Slot'..i,V.ink);back.BackgroundTransparency=.45;back.AnchorPoint=Vector2.new(.5,.5)
  local slot=Instance.new('CanvasGroup');slot.Name='Capacity'..i;slot.BackgroundColor3=V.ink;slot.BackgroundTransparency=1;slot.BorderSizePixel=0
  slot.AnchorPoint=Vector2.new(.5,.5);slot.ZIndex=self.cargo.ZIndex+2;slot.Parent=self.cargo
  local fill=frame(slot,'Filled',C.blue)
  fill.Size=UDim2.fromScale(0,1)
  local lines=frame(slot,'Lines',V.ink);lines.BackgroundTransparency=1;lines.Size=UDim2.fromScale(1,1);lines.Visible=false
  for j=1,LINES do
   local line=frame(lines,'Line',C.ash);line.AnchorPoint=Vector2.new(.5,.5);line.Rotation=45
   line.Size=UDim2.new(0,3,1.6,0)
  end
  local white=frame(slot,'Coming',C.text);white.AnchorPoint=Vector2.new(0,1);white.Position=UDim2.fromScale(0,1);white.Size=UDim2.fromScale(1,0)
  -- (Lines under what is in the square: they show where it is empty.)
  lines.ZIndex=slot.ZIndex+1;fill.ZIndex=slot.ZIndex+2;white.ZIndex=slot.ZIndex+3
  for _,line in ipairs(lines:GetChildren()) do if line:IsA('GuiObject') then line.ZIndex=slot.ZIndex+1 end end
  local grain=self.flat and select(2,self.flat.grain(slot,0,slot.ZIndex+4)) or nil
  local scale=Instance.new('UIScale');scale.Parent=slot
  self.cargoSlots[i]={track=slot,back=back,fill=fill,lines=lines,white=white,grain=grain,scale=scale}
 end
 self.sellGuide=text(self.cargo,'SellGuide',22,34,158,22,18,V.luck);self.sellGuide.FontFace=HEAVY;ink(self.sellGuide)
 self.sellArrow=text(self.cargo,'SellDirection',0,34,18,22,18,V.luck);ink(self.sellArrow)
 self.sellArrow.Text='▲';self.sellArrow.TextXAlignment=Enum.TextXAlignment.Center
 self.battery=frame(refs.resources,'BatteryCounter',C.panel);plain(self.battery);self.battery.Visible=false
 do local cap=text(self.battery,'Caption',0,0,90,28,18,V.white);cap.Text='Power';cap.FontFace=HEAVY;ink(cap) end
 self.batteryValue=text(self.battery,'Charge',WIDTH-110,0,110,28,18,C.text);self.batteryValue.TextXAlignment=Enum.TextXAlignment.Right;self.batteryValue.FontFace=HEAVY
 ink(self.batteryValue)
 self.growth=frame(refs.resources,'PrestigeProgress',C.panel);plain(self.growth)
 do local cap=text(self.growth,'Caption',0,0,98,24,18,V.white);cap.Text='Next drone';cap.FontFace=HEAVY;ink(cap) end
 self.growthValue=text(self.growth,'Progress',WIDTH-90,0,90,24,18,C.text);self.growthValue.TextXAlignment=Enum.TextXAlignment.Right;self.growthValue.FontFace=HEAVY
 ink(self.growthValue)
 self.growthTrack=frame(self.growth,'Track',V.ink);self.growthTrack.BackgroundTransparency=.45;self.growthTrack.Position=UDim2.fromOffset(0,26)
 self.growthFill=frame(self.growthTrack,'Fill',C.stone);self.growthFill.Size=UDim2.fromScale(0,1)
 -- Dig Cube: how deep you are and which ore that layer holds (deeper pays more).
 self.depth=frame(refs.resources,'DigDepth',C.panel);plain(self.depth);self.depth.Visible=false
 text(self.depth,'Caption',0,0,70,28,16,C.caption).Text='Depth'
 self.depthValue=text(self.depth,'Layer',WIDTH-150,0,150,28,16,C.text);self.depthValue.TextXAlignment=Enum.TextXAlignment.Right;self.depthValue.FontFace=MONO_BOLD
 self.dock=frame(refs.root,'CommandDock',C.panel);plain(self.dock)
 self.selectorStatus=text(self.dock,'SelectorStatus',0,0,0,0,17,C.muted)
 self.selectorStatus.Visible=false;self.selectorStatus.TextStrokeTransparency=1;self.selectorStatus.FontFace=HEAVY;self.selectorStatus.TextSize=19
 for _,button in {refs.recall,refs.evade} do
  button.Parent=self.dock;plain(button);button.Active=true;button.TextSize=16;button.FontFace=MONO_BOLD
  button.TextXAlignment=Enum.TextXAlignment.Left;button.TextStrokeTransparency=1
  button.FontFace=HEAVY;button.TextSize=18;button.TextColor3=V.white;ink(button)
 end
 refs.unload.Visible=false;refs.test.Visible=false;refs.context.Visible=false
 self.connection=UIS.LastInputTypeChanged:Connect(function(input) self.input=input end)
 -- Numbers and the bag bar move every frame; the layout is set at 5 Hz (update).
 self.animation=RunService.RenderStepped:Connect(function(dt) self:animate(math.min(dt,.1)) end)
 for _,v in workspace:GetDescendants() do if v:IsA('BillboardGui') and v.Name=='TestLabel' then HUD.styleWorldLabel(v) end end
 self.worldLabels=workspace.DescendantAdded:Connect(function(v)
  if v:IsA('BillboardGui') and v.Name=='TestLabel' then task.defer(function() if v.Parent then HUD.styleWorldLabel(v) end end) end
 end)
 return self
end

function HUD:blocksPoint(position: Vector2): boolean
 for _,item in Players.LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(position.X,position.Y) do
  if item:IsDescendantOf(self.refs.gui) and item~=self.refs.root and (item.Active or item:IsA('GuiButton')) then return true end
 end
 return false
end

-- Count authoritative capabilities and orders, not cosmetic beam state. Special
-- jobs and breaker windup keep their assignment; support never inflates miners.
function HUD.activity(folder,ownerId)
 local a={total=0,living=0,miners=0,support=0,assigned=0,delivering=0,hp=0,maximum=0,battery=0,maxBattery=0,charging=0,docking=0}
 if folder then for _,drone in folder:GetChildren() do
  if drone:GetAttribute('Owner')==ownerId then
   a.total+=1
   local health=drone:GetAttribute('HP') or 0
   a.hp+=math.max(0,health);a.maximum+=drone:GetAttribute('MaxHP') or 0
   if health>0 then
    a.living+=1
    if drone:GetAttribute('CanMine')==true then
     a.miners+=1
     local target=drone:GetAttribute('TargetId')
     if (type(target)=='string' and target~='') or (drone:GetAttribute('AutoFieldId') or 0)>0 then a.assigned+=1 end
    else a.support+=1 end
    local state=drone:GetAttribute('State')
    a.battery+=drone:GetAttribute('Battery') or 0;a.maxBattery+=drone:GetAttribute('MaxBattery') or 0
    if state=='Charging' then a.charging+=1 elseif state=='ToCharge' then a.docking+=1 end
    if state=='Collect' or state=='Deliver' or state=='Pickup' or state=='Launch' or state=='Unload' then a.delivering+=1 end
   end
  end
 end end
 return a
end

function HUD.nextStationHint(profile: any, pinned: boolean?, depotApproach: boolean?): string?
 local run=profile and profile.run
 if not run then return nil end
 local showDepot=not pinned or depotApproach==true
 local offer=run.pendingOffer
 if offer then
  if showDepot or run.packIndex==1 then return offer.opened==false and 'Open pack at counter' or 'Pick a card at counter' end
  return nil
 end
 local balance=run.wallet.Quartz or 0
 local incoming=profile.deliveryQuartz or 0
 local price=profile.nextPackPrice
 local packReady=price and balance>=price
 local packIncoming=price and balance+incoming>=price
 if run.packIndex==0 or showDepot then
  local prestige=showDepot and profile.prestigePreview
  if prestige and prestige.eligible and (run.packIndex>0 or not packReady) then return 'Prestige ready' end
  if packReady then return 'Pack Counter ready' end
  if prestige and prestige.saleRequired and incoming>0 and prestige.earnings<prestige.saleRequired
   and prestige.earnings+incoming>=prestige.saleRequired then return 'Prestige after sale' end
  if packIncoming then return 'Pack Counter next' end
 end
 return nil
end
function HUD.firstCutHint(input: Enum.UserInputType, reachable: boolean, wholeFields: boolean?): string
 if wholeFields then
  if not reachable then return 'Walk out to dig' end
  if input==Enum.UserInputType.Touch then return 'Tap a rock' end
  if input.Name:match('^Gamepad') then return 'RB  Aim at a rock' end
  return 'Click a rock'
 end
 if not reachable then return 'Follow the Crystal Run signs' end
 if input==Enum.UserInputType.Touch then return 'Tap to preview' end
 if input.Name:match('^Gamepad') then return 'Preview field [RB]' end
 return 'Click to preview'
end
function HUD.packHoldHint(input: Enum.UserInputType): string
 if input==Enum.UserInputType.Touch then return 'Hold to open pack' end
 if input.Name:match('^Gamepad') then return 'Hold X to open pack' end
 return 'Hold E to open pack'
end
function HUD.needsFirstCutHint(profile: any, pinned: boolean): boolean
 local run=profile and profile.run
 if not run then return false end
 return not pinned and run.index==1 and run.packIndex==0 and run.quartzEarnings==0
end
function HUD:beginSale(receipt,amounts)
 if self.saleCredits[receipt.id] then return end
 self.saleCredits[receipt.id]={runId=receipt.runId,revision=receipt.revision,
  remaining=table.clone(amounts),arrived={},untilAt=os.clock()+15}
end
function HUD:currencyTarget(key)
 for _,entry in ipairs(self.wallets) do
  if entry.key==key and entry.tile.Visible and self.refs.resources.Visible then
   local size=entry.value.AbsoluteSize
   local width=math.clamp(entry.value.TextBounds.X,0,size.X)
   if entry.coin then return entry.coin.AbsolutePosition+entry.coin.AbsoluteSize*.5 end
   return entry.value.AbsolutePosition+Vector2.new(size.X-math.max(4,width*.5),size.Y*.5)
  end
 end
end
function HUD:currencyHit(id,key,amount,reduced,final)
 local sale=self.saleCredits[id]
 if sale then
  local credit=math.min(amount,sale.remaining[key] or 0)
  if credit>0 then
   local left=sale.remaining[key]-credit
   sale.remaining[key]=left>0 and left or nil
   sale.arrived[key]=(sale.arrived[key] or 0)+credit
  end
 end
 local now=os.clock()
 for _,entry in ipairs(self.wallets) do
  if entry.key==key then
   entry.pulseAt=now;entry.pulseDuration=final and .48 or .28;entry.pulseSize=final and 6 or 3
   entry.steadyPulse=reduced;entry.untilAt=math.max(entry.untilAt,now+3)
  end
 end
end
function HUD:pendingSaleBalances(profile,now)
 local offset,visible={},{}
 if not profile then return offset,visible end
 for id,sale in pairs(self.saleCredits) do
  local replicated=(profile.revision or 0)>=sale.revision
  if sale.runId~=profile.run.id or now>=sale.untilAt or (replicated and next(sale.remaining)==nil) then
   self.saleCredits[id]=nil
  else
   -- A receipt can arrive on either side of profile replication. Carry the
   -- landed amount until its real balance is visible, then withhold the rest.
   local changes=replicated and sale.remaining or sale.arrived
   for key,value in pairs(changes) do offset[key]=(offset[key] or 0)+(replicated and -value or value) end
   for key in pairs(sale.remaining) do visible[key]=true end
  end
 end
 return offset,visible
end

-- Use the same profile snapshot as the numerical counter; separate replicated
-- attributes can arrive on the other side of a pickup or sale.
function HUD.backpackState(profile)
 if not profile or not profile.run then return 0,10 end
 local amount=tonumber(profile.cargoUnits)
 if not amount then
  amount=0
  for _,count in pairs(profile.run.cargo or {}) do
   if type(count)=='number' then amount+=math.max(0,count) end
  end
 end
 return math.max(0,amount),math.max(1,tonumber(profile.capacity) or 10)
end

function HUD:updateBackpack(profile,player,world,now,width,fighting)
 local amount,capacity=HUD.backpackState(profile)
 local ratio=math.clamp(amount/capacity,0,1)
 local full=amount>=capacity
 local runId=profile and profile.run and profile.run.id
 if self.bagRun==runId and self.bagAmount and amount>self.bagAmount then
  self.bagPickupAt=os.clock();self.bagBefore=self.bagAmount
 elseif self.bagRun~=runId or (self.bagAmount and amount<self.bagAmount) then
  self.bagPickupAt=nil
 end
 self.bagRun=runId;self.bagAmount=amount
 -- What is in the bag: its sale value and, unit by unit, the colour of the
 -- weather mark it carries (refs.bagLoad, from the shared sale rules).
 local revision=profile and (tostring(profile.revision)..':'..tostring(runId)..':'..amount) or ''
 if revision~=self.bagRevision then
  self.bagRevision=revision
  local worth,groups=0,{}
  if self.refs.bagLoad and profile then worth,groups=self.refs.bagLoad(profile) end
  self.bagWorth=worth;self.bagGroups=groups
 end
 local limitless=capacity>=1e8
 self.worth.Text=(self.bagWorth or 0)>0 and ('$'..compact(self.bagWorth)) or ''
 local base=C.paper
 -- Cell i shows the rock in its middle: plain rock first, marked ore after.
 local colors={}
 local cellUnits=Cells.size(capacity)
 for i=1,BAG_CELLS do
  local unit=math.ceil((i-.5)*cellUnits);local seen=0;local color=nil
  for _,group in ipairs(self.bagGroups or {}) do
   seen+=group.units
   if unit<=seen then color=group.color;break end
  end
  colors[i]=color or base
 end
 self.bagTarget={ratio=ratio,colors=colors,limitless=limitless,width=width,capacity=capacity,amount=amount}
 self.refs.cargoText.TextColor3=full and V.luck or V.white
 local target=world:GetAttribute('PackCounterPosition')
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local converter=workspace:FindFirstChild('Converter')
 if root and converter and converter:IsA('BasePart')
  and (typeof(target)~='Vector3' or (converter.Position-root.Position).Magnitude<(target-root.Position).Magnitude) then
  target=converter.Position
 end
 -- (Square fields used to cash a full bag out on the spot. Owner, Nov 25:
 -- fill it and walk it to the counter, so the guide shows everywhere.)
 Players.LocalPlayer:SetAttribute('MA_BagWorth',math.floor(self.bagWorth or 0))
 local guide=ratio>=.8 and not fighting and root~=nil and typeof(target)=='Vector3'
 self.sellGuide.Visible=guide;self.sellArrow.Visible=false
 if guide then
  local delta=target-root.Position
  local distance=math.floor(delta.Magnitude+.5)
  self.sellGuide.Text=distance<=18 and 'Sell here' or (full and 'Full · sell ' or 'Sell ')..distance..'m'
  self.sellGuide.TextColor3=V.white
  local camera=workspace.CurrentCamera
  if camera and distance>18 then
   local forward=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
   if forward.Magnitude>.01 then
    forward=forward.Unit
    local right=Vector3.new(-forward.Z,0,forward.X)
    self.sellArrow.Rotation=math.deg(math.atan2(delta:Dot(right),delta:Dot(forward)))
    self.sellArrow.Visible=true
   end
  end
  self.sellGuide.Position=UDim2.fromOffset(self.sellArrow.Visible and 22 or 0,84)
  self.sellGuide.Size=UDim2.fromOffset(width-(self.sellArrow.Visible and 22 or 0),22)
  self.sellArrow.Position=UDim2.fromOffset(0,84)
 end
 return guide and 110 or 84
end
-- Every frame: the cash rolls toward its balance, a gain floats beside it,
-- and the bag bar eases to its value (fills as rock arrives, drains on a sale).
-- The film's curves (Flat, owner Nov 25/26: "ui should animate in and out
-- with the amazing curves in the video"): a long exponential ease-out in, a
-- quick exponential ease-in out.
local function expoOut(t) t=math.clamp(t,0,1);return t>=1 and 1 or 1-2^(-10*t) end
local function expoIn(t) t=math.clamp(t,0,1);return t<=0 and 0 or 2^(10*(t-1)) end
local ROW_IN,ROW_OUT,CARD_IN,CARD_OUT=.5,.28,.6,.3
-- A row on the card: it draws in from the left like a bar and pulls back
-- out the same way; its place in the stack glides (animate).
function HUD:present(row,want,position,size)
 self.rows=self.rows or {}
 local a=self.rows[row]
 if not a then
  a={want=false,at=-10,y=position.Y.Offset};self.rows[row]=a;row.ClipsDescendants=true
 end
 if want~=a.want then a.want=want;a.at=os.clock();if want and not row.Visible then a.y=position.Y.Offset end end
 a.x=position.X.Offset;a.ty=position.Y.Offset;a.w=size.X.Offset;a.h=size.Y.Offset
end
-- The rest of the HUD at spawn (the title screen switches every HUD screen
-- back on in one frame): once the title is gone the command row, the
-- sound button, CREW and the save note grow in from their anchors and turn
-- in from a small angle, one after another, on the film's curve.
local INTRO={'CommandDock','InspectCrew','MuteAllSounds','SaveStatus'}
function HUD:stepIntro(now,reduced)
 local root=self.refs.root
 if not root then return end
 if Players.LocalPlayer:GetAttribute('MA_TitleUp')==true then self.introAt=nil;self.introDone=nil end
 if self.introDone then return end
 local up=Players.LocalPlayer:GetAttribute('MA_TitleUp')==true
 if not up and not self.introAt then self.introAt=now+.15 end
 local all=true
 for i,name in ipairs(INTRO) do
  local o=root:FindFirstChild(name)
  if o and o:IsA('GuiObject') then
   local scale=o:FindFirstChildOfClass('UIScale')
   if not scale then scale=Instance.new('UIScale');scale.Name='IntroScale';scale.Parent=o end
   local k=0
   if self.introAt then k=reduced and 1 or expoOut((now-self.introAt-.09*(i-1))/.6) end
   if k<1 then all=false end
   scale.Scale=k
   o.Rotation=(name=='CommandDock' and 0 or 18)*(1-k)
  end
 end
 if all and self.introAt then self.introDone=true end
end
-- The biome you walk into (owner, Nov 26: "there should be BIOMES so you
-- know what you are mining"): a square of its colour and its name, under
-- the weather chip for three seconds, then gone. DigCubeView sets the
-- MA_Biome* attributes from DigCube.biomeAt where you stand.
local BIOME_IN,BIOME_HOLD,BIOME_OUT=.25,2.8,.5
function HUD:stepBiome(now: number)
 local lp=Players.LocalPlayer
 local id=lp:GetAttribute('MA_BiomeId')
 local title=self.biomeTitle
 if id~=nil and id~=self.biomeShown and not self.refs.hidden() and lp:GetAttribute('MA_TitleUp')~=true then
  self.biomeShown=id;self.biomeAt=now
  if not title then
   title={}
   local g=Instance.new('CanvasGroup');g.Name='BiomeTitle';g.AnchorPoint=Vector2.new(.5,0);g.Position=UDim2.new(.5,0,0,64)
   g.Size=UDim2.fromOffset(200,48);g.BackgroundTransparency=1;g.GroupTransparency=1;g.Parent=self.refs.root
   local swatch=frame(g,'Swatch',C.bone);swatch.Size=UDim2.fromOffset(48,48)
   if self.flat then self.flat.grain(swatch,.1) end
   -- (Nov 28, vivid: no plate; the words float beside the swatch, outlined.)
   local plate=frame(g,'Plate',C.paper);plate.Position=UDim2.fromOffset(48,0);plate.Size=UDim2.fromOffset(152,48);plate.BackgroundTransparency=1
   -- The words sit on a row of their own (the mesh image must not join the list).
   local row=frame(plate,'Row',C.paper);row.BackgroundTransparency=1;row.Position=UDim2.fromOffset(16,0)
   row.AutomaticSize=Enum.AutomaticSize.X;row.Size=UDim2.fromOffset(0,48);row.ZIndex=plate.ZIndex+2
   local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.VerticalAlignment=Enum.VerticalAlignment.Center
   list.SortOrder=Enum.SortOrder.LayoutOrder;list.Padding=UDim.new(0,10);list.Parent=row
   local name=text(row,'Name',0,0,0,48,26,V.white);name.FontFace=HEAVY;name.AutomaticSize=Enum.AutomaticSize.X;name.TextTruncate=Enum.TextTruncate.None;name.LayoutOrder=1
   ink(name,3)
   local tier=text(row,'Tier',0,0,0,48,18,V.white);tier.FontFace=HEAVY;tier.AutomaticSize=Enum.AutomaticSize.X;tier.TextTruncate=Enum.TextTruncate.None;tier.LayoutOrder=2
   ink(tier,2)
   title.gui=g;title.swatch=swatch;title.plate=plate;title.row=row;title.name=name;title.tier=tier
   self.biomeTitle=title
  end
  title.name.Text=tostring(lp:GetAttribute('MA_Biome') or '')..' ground'
  title.tier.Text=tostring(lp:GetAttribute('MA_BiomeTier') or '')
  local color=lp:GetAttribute('MA_BiomeColor')
  title.swatch.BackgroundColor3=typeof(color)=='Color3' and strong(color) or C.bone
  title.tier.TextColor3=typeof(color)=='Color3' and strong(color):Lerp(V.white,.15) or V.white
 end
 if not title then return end
 local age=now-(self.biomeAt or -100)
 local alpha=age<BIOME_IN and age/BIOME_IN or age<BIOME_IN+BIOME_HOLD and 1 or math.max(0,1-(age-BIOME_IN-BIOME_HOLD)/BIOME_OUT)
 title.gui.Visible=alpha>0
 local w=title.row.AbsoluteSize.X+32
 if w>32 and w~=title.width then
  title.width=w;title.plate.Size=UDim2.fromOffset(w,48);title.gui.Size=UDim2.fromOffset(48+w,48)
 end
 title.gui.GroupTransparency=1-alpha
 title.gui.Position=UDim2.new(.5,0,0,64-8*(1-alpha))
end
function HUD:animate(dt)
 local reduced=Players.LocalPlayer:GetAttribute('ReducedMotion')==true
 local now=os.clock()
 self:stepIntro(now,reduced)
 self:stepBiome(now)
 do
  local r=self.refs;local c=self.card
  if c then
   -- The card slides in from the left edge on the film's curve, and its
   -- height follows its rows.
   c.sw=c.sw or c.w;c.sh=c.sh or c.h
   local k=reduced and 1 or math.min(1,dt*12)
   c.sw+=(c.w-c.sw)*k;c.sh+=(c.h-c.sh)*k
   local u=now-c.at
   local shown=c.want and (reduced and 1 or expoOut(u/CARD_IN)) or (reduced and 0 or 1-expoIn(u/CARD_OUT))
   r.resources.Visible=shown>.001
   r.resources.Position=UDim2.fromOffset(math.floor(c.x-(c.sw+c.x)*(1-shown)+.5),c.y)
   r.resources.Size=UDim2.fromOffset(math.floor(c.sw+.5),math.floor(c.sh+.5))
  end
  for row,a in pairs(self.rows or {}) do
   local u=now-a.at
   local k=a.want and (reduced and 1 or expoOut(u/ROW_IN)) or (reduced and 0 or 1-expoIn(u/ROW_OUT))
   row.Visible=k>.001
   a.y+=((a.ty or a.y)-a.y)*(reduced and 1 or math.min(1,dt*14))
   row.Position=UDim2.fromOffset(a.x or 0,math.floor(a.y+.5))
   row.Size=UDim2.fromOffset(math.floor((a.w or 0)*k+.5),a.h or 0)
  end
 end
 for _,entry in ipairs(self.wallets) do
  if not entry.coin or entry.target==nil then continue end
  local goal=entry.target
  if reduced or math.abs(goal-entry.shown)<.5 then entry.shown=goal
  else entry.shown+=(goal-entry.shown)*math.min(1,dt*9);if math.abs(goal-entry.shown)<.5 then entry.shown=goal end end
  local text='$'..compact(entry.shown>=goal-.5 and goal or math.floor(entry.shown))
  if entry.value.Text~=text then entry.value.Text=text end
  local age=now-entry.gainAt
  entry.gain.TextTransparency=entry.gainAmount>0 and math.clamp((age-1.1)/.5,0,1) or 1
  entry.gain.Position=UDim2.fromOffset(100,reduced and 0 or math.floor(-6*math.clamp(age/1.6,0,1)+.5))
  local pulse=1-math.clamp((now-(entry.pulseAt or -10))/(entry.pulseDuration or .28),0,1)
  local k=math.floor(4*pulse+.5)
  -- The square sits on the middle of the digits (it read as a stray mark
  -- in the card's top corner), and swells a little when cash lands.
  entry.coin.Size=UDim2.fromOffset(10+k,10+k)
  entry.coin.Position=UDim2.fromOffset(-math.floor(k/2),22-math.floor(k/2))
 end
 local t=self.bagTarget
 if not t then return end
 -- Each piece in jolts the bag a little; a unit in lights the newest square
 -- and jolts it more.
 -- Client driven (DigCubeView Field:stepShares): the bag's units, plus the
 -- pieces the vacuum has taken (one unit each) that the server has not
 -- counted yet (MA_RubbleMine - MA_RubbleUnits, both whole). It only climbs
 -- while you vacuum and lands exactly on the server's count.
 local me=Players.LocalPlayer
 local units=tonumber(me:GetAttribute('BackpackUnits')) or t.amount
 local server=tonumber(me:GetAttribute('MA_RubbleUnits')) or 0
 local mine=tonumber(me:GetAttribute('MA_RubbleMine')) or server
 local live=math.clamp(units+math.max(0,mine-server),0,t.capacity)
 -- The bag's units and the server's rubble count replicate as two
 -- attributes; held for a moment, a frame between them never reads as the
 -- bag dropping. A sale (the bag's own units falling) shows at once.
 if self.bagLive and live<self.bagLive and units>=(self.bagUnits or units) then
  self.bagDipAt=self.bagDipAt or now
  if now-self.bagDipAt<1 then live=self.bagLive end
 else self.bagDipAt=nil end
 self.bagUnits=units
 if self.bagLive and live>self.bagLive then
  self.bagPickupAt=now;self.bagBefore=self.bagLive;self.bagJolt=now;self.bagJoltSize=.045
 end
 local pieces=tonumber(me:GetAttribute('MA_BagPieces')) or 0
 if self.bagPieces and pieces>self.bagPieces and self.bagJolt~=now and (now-(self.bagJolt or -10))>.06 then
  self.bagJolt=now;self.bagJoltSize=.02
 end
 self.bagPieces=pieces
 -- A vacuumer's cell goes into the bag: one whole square at once, so a
 -- bigger jolt.
 local cubes=tonumber(me:GetAttribute('MA_CellIn')) or 0
 if self.bagCubes and cubes>self.bagCubes then self.bagJolt=now;self.bagJoltSize=.09 end
 self.bagCubes=cubes
 self.bagLive=live
 if not t.limitless then
  local text=string.format('%d/%d',math.floor(live+1e-6),t.capacity)
  if self.refs.cargoText.Text~=text then self.refs.cargoText.Text=text end
 end
 local liveRatio=t.limitless and t.ratio or math.clamp(live/t.capacity,0,1)
 local shownRatio=self.bagShown or liveRatio
 shownRatio+=(liveRatio-shownRatio)*math.min(1,dt*(liveRatio<shownRatio and 9 or 18))
 if math.abs(liveRatio-shownRatio)<.002 or reduced then shownRatio=liveRatio end
 do
  local jolt=reduced and 0 or math.clamp(1-(now-(self.bagJolt or -10))/.18,0,1)
  local scale=self.cargo:FindFirstChild('BagJolt')
  if not scale then scale=Instance.new('UIScale');scale.Name='BagJolt';scale.Parent=self.cargo end
  scale.Scale=1+(self.bagJoltSize or .035)*jolt*jolt
 end
 self.bagShown=shownRatio
 local lowFlash=Players.LocalPlayer:GetAttribute('ReducedFlashing')==true
 -- The five squares in a row (BagCells): whole cells, the one filling,
 -- a cell coming in (lines, then white from the bottom) or going out
 -- (lines as it drains), each on its spring.
 local gap=7
 local cell=math.floor((t.width-gap*(BAG_CELLS-1))/BAG_CELLS)
 local helpers=self.helperFolder
 if not helpers or not helpers.Parent then
  local net=game:GetService('ReplicatedStorage'):FindFirstChild('MiningAway')
  helpers=net and net:FindFirstChild('Helpers');self.helperFolder=helpers
 end
 local confs={}
 if helpers then
  for _,conf in ipairs(helpers:GetChildren()) do
   if conf:GetAttribute('Owner')==me.UserId then table.insert(confs,conf) end
  end
 end
 local items=self.bagCells:step(t.limitless and 0 or live,t.capacity,confs,workspace:GetServerTimeNow(),now,dt,reduced)
 local phase=(now*14)%LINE_GAP
 -- (Owner, Nov 29: "each cell in the backpack ui should not have its own
 -- color unless it is being filled up. when it is filled, the cell should
 -- flash white, which should fade over 2 seconds"; "each cell that moves in
 -- the animation is this white cell".) A whole cell is one plain colour;
 -- only the cell filling wears the colour of the rock going in; a cell that
 -- has just filled flashes white and fades to plain over two seconds; and a
 -- cell on the move (sliding, coming in, going out) is white.
 self.cellFlash=self.cellFlash or {}
 local whole={}
 for _,item in ipairs(items) do if item.kind=='full' and item.cell>0 then whole[item.cell]=true end end
 local wasWhole=self.cellWhole or whole
 for k=1,BAG_CELLS do
  if whole[k] and not wasWhole[k] then self.cellFlash[k]=now end
  if not whole[k] then self.cellFlash[k]=nil end
 end
 self.cellWhole=whole
 for i,slot in ipairs(self.cargoSlots) do
  local item=items[i]
  local st=self.bagCells.st[i]
  local track=slot.track
  track.Visible=not t.limitless
  slot.back.Visible=not t.limitless
  local home=UDim2.fromOffset(math.floor((i-1)*(cell+gap)+cell/2+.5),28+cell/2)
  slot.back.Position=home;slot.back.Size=UDim2.fromOffset(cell,cell)
  -- Its place (sliding), a squash along the way it moves and a little turn.
  local speed=math.clamp(st.vel,-6,6)
  local squash=math.clamp(math.abs(speed)*.05,0,.22)
  track.Position=UDim2.fromOffset(math.floor((i-1+st.off)*(cell+gap)+cell/2+.5),28+cell/2)
  track.Size=UDim2.fromOffset(math.floor(cell*(1+squash)+.5),math.floor(cell*(1-squash*.7)+.5))
  track.Rotation=math.clamp(speed*2.2,-9,9)
  slot.scale.Scale=math.max(0,st.scale)
  local kind=item.kind
  local moving=kind=='in' or kind=='out' or math.abs(st.off)>.03 or math.abs(st.scale-1)>.06
  slot.fill.Visible=kind=='full' or kind=='part' or kind=='out'
  slot.fill.AnchorPoint=Vector2.new(0,1);slot.fill.Position=UDim2.fromScale(0,1)
  slot.fill.Size=UDim2.fromScale(1,kind=='empty' and 0 or kind=='in' and 0 or math.clamp(item.fill,0,1))
  local color
  if moving then color=V.white
  elseif kind=='part' then
   -- The rock going in: plain rock along the ground's pastel spectrum,
   -- marked ore in its own colour.
   local index=math.clamp(item.cell>0 and item.cell or i,1,BAG_CELLS)
   local base=t.colors[index]
   if base==C.blue and self.flat then base=self.flat.spectrum((index-1)/(BAG_CELLS-1)) end
   color=strong(base)
  else
   local at=item.cell>0 and self.cellFlash[item.cell]
   local k=(at and not lowFlash) and math.clamp((now-at)/2,0,1) or 1
   -- (Eased: bright for a beat, then a long fade.)
   color=V.white:Lerp(CELL_PLAIN,1-(1-k)^2)
  end
  slot.fill.BackgroundColor3=color
  -- The lines crawl: up while a cell comes in, down while one goes.
  slot.lines.Visible=kind=='in' or kind=='out'
  if slot.lines.Visible then
   local dir=kind=='in' and -1 or 1
   local k=0
   for _,line in ipairs(slot.lines:GetChildren()) do
    if line:IsA('Frame') then
     k+=1
     line.Position=UDim2.fromOffset(math.floor(-cell*.5+(k-1)*LINE_GAP+dir*phase+.5),math.floor(cell/2))
    end
   end
  end
  slot.white.Visible=kind=='in'
  if kind=='in' then slot.white.Size=UDim2.fromScale(1,math.clamp(item.fill,0,1)) end
  if slot.grain then slot.grain.ImageTransparency=1 end
 end
end
function HUD:update(view: Vector2, world: Instance, fighting: boolean)
 local r=self.refs;local w=view.X
 -- The first layout pass runs once the client is fully built: the boot
 -- screen may lift (Interface.Boot; marked here, the client script itself
 -- has no local register to spare).
 if not self.bootReady then
  self.bootReady=true
  local boot=r.interface and r.interface.Boot
  if boot then boot.mark('ready') end
 end
 local hidden=r.hidden()
 local p=r.profile();local wallet=p and p.run and p.run.wallet or {}
 local width=WIDTH;local rowHeight=32;local moneyHeight=52;local shown=0
 local now=os.clock();local resources=p and p.run and p.run.resources or {}
 local saleOffset,saleVisible=self:pendingSaleBalances(p,now)
 local mouse=UIS:GetMouseLocation()-game:GetService('GuiService'):GetGuiInset()
 local at=r.resources.AbsolutePosition;local hover=mouse.X>=at.X and mouse.X<=at.X+width and mouse.Y>=at.Y and mouse.Y<=at.Y+180
 -- Money stays on top; mineral rows that show for a moment after a sale go
 -- under everything else, so the backpack and progress rows never jump.
 local extra={}
 -- In the Dig Cube the material rows (fractional chips, never spent) only
 -- cluttered the card after every sale; the Depth row says what matters.
 local digging=Players.LocalPlayer:GetAttribute('MA_Digging')==true
 for _,entry in ipairs(self.wallets) do
  local money=entry.key=='Money'
  local authoritative=money and (wallet.Quartz or 0) or (resources[entry.key] or 0)
  local balance=math.max(0,authoritative+(saleOffset[entry.key] or 0))
  if balance~=entry.last then entry.last=balance;entry.untilAt=math.max(entry.untilAt,now+4) end
  -- Mineral dust rows are never spent anywhere: only cash shows.
  local opacity=money and 1 or 0
  entry.tile.Visible=opacity>0
  if opacity>0 then
   local pulse=1-math.clamp((now-(entry.pulseAt or -10))/(entry.pulseDuration or .28),0,1)
   if money then
    -- (animate rolls the number; a rise shows as "+$N" beside it.)
    if entry.target and balance>entry.target and entry.started then
     entry.gainAmount=(now-entry.gainAt<1.4 and entry.gainAmount or 0)+(balance-entry.target);entry.gainAt=now
     entry.gain.Text='+$'..compact(entry.gainAmount)
    end
    if not entry.started and p then entry.started=true;entry.shown=balance end
    entry.target=balance
    entry.tile.Size=UDim2.fromOffset(width,moneyHeight);entry.tile.Position=UDim2.fromOffset(0,0);shown+=1
    entry.value.TextColor3=V.cash:Lerp(V.white,pulse*.7)
   else
    entry.tile.Size=UDim2.fromOffset(width,rowHeight);table.insert(extra,entry)
    local value=balance/100
    entry.value.Text=value<10000 and string.format('%.2f',value):gsub('0+$',''):gsub('%.$','') or compact(value)
    entry.name.TextTransparency=1-opacity;entry.value.TextTransparency=1-opacity
    entry.value.TextColor3=C.text:Lerp(entry.color,pulse)
    entry.value.TextSize=18+(entry.steadyPulse and 0 or math.floor((entry.pulseSize or 3)*pulse+.5))
   end
  end
 end
 local activity=HUD.activity(world:FindFirstChild('Drones'),Players.LocalPlayer.UserId)
 -- Battery only when it matters: not full, or drones charging or docking.
 local batteryVisible=activity.maxBattery>0 and not Players.LocalPlayer:GetAttribute('MA_InSquareField')
  and not Players.LocalPlayer:GetAttribute('MA_Digging')
  and (activity.battery<activity.maxBattery*.995 or activity.charging>0 or activity.docking>0)
 local growth=p and p.prestigePreview
 -- Barebones to start (owner, Nov 25): the drone goal shows once you have
 -- sold something; before that the card is only cash and the backpack.
 local sold=p and p.run and ((p.run.quartzEarnings or 0)>0 or (growth and (growth.earnings or 0)>0))
 -- (Not during the join tutorial: its "Next drone" is prestige progress, and
 -- beside "Buy your first Mining Drone · $10" it read as the same drone.)
 local growthVisible=growth~=nil and type(growth.saleRequired)=='number' and sold==true and Players.LocalPlayer:GetAttribute('MA_Tutorial')==nil
 local cargoHeight=self:updateBackpack(p,Players.LocalPlayer,world,now,width,fighting)
 local top=shown>0 and moneyHeight+8 or 0
 -- (Owner, Nov 26: "the main UI ... should not include depth, or the next
 -- upgrade? thats useless". The next-upgrade row is gone; the shop says it.)
 local goal=nil
 local goalHeight=goal and 46 or 0
 self.goal.Visible=goal~=nil
 if goal then
  local have=wallet.Quartz or 0
  self.goal.Position=UDim2.fromOffset(0,top+4);self.goal.Size=UDim2.fromOffset(width,34)
  local ready=have>=goal.price
  self.goalName.Text=string.upper(goal.title)
  self.goalName.TextColor3=ready and C.gold or C.muted
  self.goalPrice.Text='$'..compact(goal.price)
  self.goalTrack.Size=UDim2.fromOffset(width,6)
  local fraction=math.clamp(have/math.max(1,goal.price),0,1)
  self.goalFill.Size=UDim2.fromScale(fraction,1)
  self.goalFill.BackgroundColor3=Color3.new(1,1,1)
  if self.flat and self.goalReady~=ready then
   self.goalReady=ready
   self.flat.linear(self.goalFill,ready and {Color3.fromRGB(255,214,104),Color3.fromRGB(255,160,120)} or {Color3.fromRGB(150,226,190),Color3.fromRGB(140,200,240)})
  end
  -- Ready: the bar turns to live grain.
  if self.goalGrain then self.goalGrain.ImageTransparency=ready and .45 or 1 end
 end
 local afterCargo=top+goalHeight+cargoHeight
 -- (No Depth row either, owner Nov 26.)
 local depthLayer=nil
 local depthVisible=false
 local fixed=afterCargo+((batteryVisible and 1 or 0)+(growthVisible and 1 or 0)+(depthVisible and 1 or 0))*rowHeight
 for i,entry in ipairs(extra) do entry.tile.Position=UDim2.fromOffset(0,fixed+(i-1)*rowHeight) end
 local height=fixed+#extra*rowHeight
 local sideY=8 -- Keep the flat list above the mobile movement controls.
 -- One flat soot block on the grid, cash on a bone strip across its top.
 local pad=8
 if not self.cardStyled then
  self.cardStyled=true
  -- (Nov 28, vivid: no card. The words float, the cells are the blocks.)
  r.resources.BackgroundTransparency=1;r.resources.BorderSizePixel=0
  for _,v in r.resources:GetChildren() do if v:IsA('UICorner') or v:IsA('UIStroke') or v:IsA('UIGradient') then v:Destroy() end end
  local padding=Instance.new('UIPadding');padding.PaddingLeft=UDim.new(0,pad);padding.PaddingRight=UDim.new(0,pad)
  padding.PaddingTop=UDim.new(0,pad);padding.PaddingBottom=UDim.new(0,pad);padding.Parent=r.resources
  -- (The dusk card and the gold strip under the cash are gone, Nov 28.)
  self.moneyStrip=frame(r.resources,'CashStrip',C.bone);self.moneyStrip.ZIndex=r.resources.ZIndex
  self.moneyStrip.Position=UDim2.fromOffset(-pad,-pad);self.moneyStrip.BackgroundTransparency=1
  -- The guidance line floats in gold, outlined.
  for _,v in self.selectorStatus:GetChildren() do if v:IsA('UIGradient') or v:IsA('UICorner') then v:Destroy() end end
  self.selectorStatus.BackgroundTransparency=1
  ink(self.selectorStatus,2)
  local statusPad=Instance.new('UIPadding');statusPad.PaddingLeft=UDim.new(0,10);statusPad.Parent=self.selectorStatus
 end
 self.moneyStrip.Visible=shown>0
 self.moneyStrip.Size=UDim2.fromOffset(width+pad*2,moneyHeight+pad+2)
 -- The card's size and whether it is up are eased every frame (animate).
 -- (Owner, Nov 26: "MOST UI DOEES NOT ANIMATE IN AT SPAWN": the card's
 -- entrance played behind the title screen. It waits for the title now.)
 local up=hidden or Players.LocalPlayer:GetAttribute('MA_TitleUp')==true
 local card=self.card or {want=false,at=os.clock()-1}
 self.card=card
 if card.want~=(not up) then card.want=not up;card.at=os.clock() end
 card.x=12;card.y=sideY;card.w=width+pad*2;card.h=height+pad*2
 self.cargo.Position=UDim2.fromOffset(0,top+goalHeight);self.cargo.Size=UDim2.fromOffset(width,cargoHeight)
 self:present(self.battery,batteryVisible,UDim2.fromOffset(0,afterCargo),UDim2.fromOffset(width,rowHeight))
 self:present(self.growth,growthVisible,UDim2.fromOffset(0,afterCargo+(batteryVisible and 1 or 0)*rowHeight),UDim2.fromOffset(width,rowHeight))
 self.depth.Visible=depthVisible
 if depthVisible then
  self.depth.Position=UDim2.fromOffset(0,afterCargo+((batteryVisible and 1 or 0)+(growthVisible and 1 or 0))*rowHeight);self.depth.Size=UDim2.fromOffset(width,rowHeight)
  local ore=Players.LocalPlayer:GetAttribute('MA_DigOre') or ''
  self.depthValue.Text=string.format('%d/%d  %s',depthLayer,Players.LocalPlayer:GetAttribute('MA_DigLayers') or 10,ore)
  local oreColor=Players.LocalPlayer:GetAttribute('MA_DigOreColor')
  self.depthValue.TextColor3=typeof(oreColor)=='Color3' and oreColor:Lerp(Color3.new(1,1,1),.25) or C.text
 end
 if growthVisible then
  local fraction=math.clamp((growth.earnings or 0)/math.max(1,growth.saleRequired),0,1)
  self.growthValue.Text=growth.eligible and 'Ready' or tostring(math.floor(fraction*100))..'%'
  self.growthValue.TextColor3=growth.eligible and V.luck or V.white
  self.growthTrack.Size=UDim2.fromOffset(width,4)
  self.growthFill.Size=UDim2.fromScale(growth.eligible and 1 or fraction,1)
  if self.flat and not self.growthLinear then
   self.growthLinear=true;self.growthFill.BackgroundColor3=Color3.new(1,1,1)
   self.flat.linear(self.growthFill,{Color3.fromRGB(176,170,244),Color3.fromRGB(240,160,210)})
  end
 end
 local charge=math.floor(100*activity.battery/math.max(1,activity.maxBattery)+.5)
 self.batteryValue.Text=activity.charging>0 and activity.charging..' charging' or activity.docking>0 and 'Docking' or charge..'%'
 self.batteryValue.TextColor3=activity.charging>0 and V.go or charge<25 and V.luck or V.white
 r.cargoText.Position=UDim2.fromOffset(130,0);r.cargoText.Size=UDim2.fromOffset(width-130,24);r.cargoText.TextSize=16
 local working=activity.assigned;local delivering=activity.delivering
 local pin=Players.LocalPlayer:GetAttribute('MA_Selector')
 local pinned=pin~=nil
 local status=Players.LocalPlayer:GetAttribute('MA_SelectorStatus')
 local guidance
 -- In the dig, always: gems in tow, or what lies under your plot (GemTether
 -- sets MA_TowValue, DigCubeView MA_PlotDeposit).
 local towValue=Players.LocalPlayer:GetAttribute('MA_TowValue')
 local plotDeposit=Players.LocalPlayer:GetAttribute('MA_PlotDeposit')
 local bagUnits,bagCap=HUD.backpackState(p)
 if not fighting and p and bagCap<1e8 and bagUnits>=bagCap then
  guidance='Bag full  ·  sell'
 elseif not fighting and type(towValue)=='number' then
  guidance=string.format('Tow to sell  ·  $%d',towValue)
 elseif not fighting and type(plotDeposit)=='string' and Players.LocalPlayer:GetAttribute('MA_DigPlot')~=nil then
  guidance=plotDeposit..' below'
 elseif not fighting and status~='Paused' and world:GetAttribute('FieldToolsEnabled')==false then
  guidance=r.packReadyToOpen and r.packReadyToOpen() and HUD.packHoldHint(self.input)
   or (not r.nextGoal and HUD.nextStationHint(p,pinned,pinned and r.depotApproach(pin)) or nil) -- packs are tabled while the Gear Shop runs
  if not guidance and HUD.needsFirstCutHint(p,pinned) then
   -- (Short enough for the row: the old line was cut off after "dig and".)
   -- A plot on a deposit (DigCubeView sets MA_PlotDeposit): say what is under it.
   local deposit=Players.LocalPlayer:GetAttribute('MA_PlotDeposit')
   local plotted=Players.LocalPlayer:GetAttribute('MA_DigPlot')~=nil
   guidance=Players.LocalPlayer:GetAttribute('MA_Digging')==true and (plotted and (type(deposit)=='string' and (deposit..' below')
    or 'Vacuum rock, then sell') or 'Dig with the pickaxe')
    -- Off the field with a cell or more in the bag: sell it (it said "Walk
    -- out to dig" while the tutorial said to sell).
    or ((tonumber(Players.LocalPlayer:GetAttribute('BackpackUnits')) or 0)*5>=math.max(1,tonumber(Players.LocalPlayer:GetAttribute('BackpackCapacity')) or 0)
     and 'Sell at the shop')
    or HUD.firstCutHint(self.input,r.starterReachable(),world:GetAttribute('WholeFields')==true)
  end
 end
 -- Prestige ready and nothing else to say, off the field: say so (blind
 -- playtest: the bar read "Next drone · Ready" with no word of where to go;
 -- the hint above only runs in the old crystal run).
 if not guidance and not fighting and growthVisible and growth.eligible and Players.LocalPlayer:GetAttribute('MA_Digging')~=true then
  guidance=nil -- (the Prestige stand left the hub, Nov 29)
 end
 local statusText=guidance or (pinned and type(status)=='string' and selectorText[status]) or nil
 local showRecall=working>0 or delivering>0 or pinned
 local showStatusRow=showRecall or statusText~=nil
 self.dock.Visible=not hidden and (showStatusRow or fighting)
 local touch=self.input==Enum.UserInputType.Touch or UIS.TouchEnabled
 local actions=(showStatusRow and 1 or 0)+(fighting and 1 or 0);local buttonHeight=touch and 48 or 44
 local recallWidth=showRecall and (statusText and 84 or width) or 0
 -- Wide enough for the line it carries (deposit and tow lines run long).
 local dockWidth=statusText and math.min(w-24,math.max(width+16,#statusText*9+36)) or width+16
 self.dock.Size=UDim2.fromOffset(dockWidth,actions*buttonHeight)
 self.dock.Position=UDim2.fromOffset(12,sideY+height+pad*2+2)
 r.recall.Visible=showRecall;r.recall.Position=UDim2.fromOffset(0,0);r.recall.Size=UDim2.fromOffset(recallWidth,buttonHeight)
 r.evade.Visible=fighting;r.evade.Position=UDim2.fromOffset(0,showStatusRow and buttonHeight or 0);r.evade.Size=UDim2.fromOffset(width,buttonHeight)
 self.selectorStatus.Visible=statusText~=nil
 self.selectorStatus.Text=statusText or ''
 -- (Owner, Nov 29: "too many things are highlighted". Gold is for cash and
 -- for the one thing to do now: a full bag. Every other line is white.)
 self.selectorStatus.TextColor3=(guidance=='Bag full  ·  sell' or status=='BagFull') and V.luck or V.white
 local statusX=showRecall and recallWidth+4 or 0
 self.selectorStatus.Position=UDim2.fromOffset(statusX,0)
 self.selectorStatus.Size=UDim2.fromOffset(math.max(0,dockWidth-statusX),buttonHeight)
 r.recall.Text=touch and 'Recall' or 'R  Recall';r.evade.Text=touch and 'Evade' or 'Q  Evade'
 r.unload.Visible=false;r.test.Visible=false;r.context.Visible=false
 r.enemy.Position=UDim2.fromOffset((w-math.min(280,w-24))/2,8);r.enemy.Size=UDim2.fromOffset(math.min(280,w-24),36)
 local toastWidth=math.min(320,w-24)
 r.toast.Size=UDim2.fromOffset(toastWidth,44);r.toast.Position=UDim2.fromOffset((w-toastWidth)/2,(r.enemy.Visible and 50 or 12))
end

function HUD:destroy()
 self.connection:Disconnect()
 self.animation:Disconnect()
 self.worldLabels:Disconnect()
end
return HUD

