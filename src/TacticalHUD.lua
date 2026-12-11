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
local V={ink=Color3.fromRGB(30,29,34),cash=Color3.fromRGB(255,204,51),luck=Color3.fromRGB(255,184,40),go=Color3.fromRGB(64,226,120),strain=Color3.fromRGB(255,84,92),
 white=Color3.new(1,1,1)}
local function ink(o: GuiObject, thick: number?)
 local s=o:FindFirstChild('Ink') :: UIStroke?
 if not s then local made=Instance.new('UIStroke');made.Name='Ink';made.Parent=o;s=made end
 local stroke=s :: UIStroke
 -- (Round joins: mitred corners spiked into the next letter and the
 -- heavy words read as one smudge; owner, Nov 29: "some text is unreadible".)
 -- (Soft, Dec 7: thinner and a little see-through, like Flat.outline.)
 stroke.Color=V.ink;stroke.Thickness=math.max(1.25,(thick or 2)*.7);stroke.LineJoinMode=Enum.LineJoinMode.Round;stroke.Transparency=.12
 return stroke
end
-- The ground's pastels, made strong for the bag's cells.
local function strong(c: Color3): Color3
 local h,sat,v=c:ToHSV()
 return Color3.fromHSV(h,math.min(1,sat*1.7+.08),math.min(1,v))
end
local MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
local MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold) -- (Soft, Dec 7: Bold)
-- (The bag's count keeps the old heavy face: owner, Dec 8, "make sure to get
-- the old mining bar back!", the bar as it was before the soft kit.)
local COUNT_FACE=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
-- (Owner, Nov 25 later: "more abstract and overall larger", and "the
-- backpack ui just doesnt fill up": with a 300-unit bag ten squares were 30
-- units each. Twenty now, in two rows, each 5% of the bag.)
-- (Nov 26 later: five, much larger: "there should only be 5 squares".)
local BAG_CELLS=5
-- A whole cell in the bag: one plain colour (owner, Nov 29).
local CELL_PLAIN=Color3.fromRGB(206,200,212)
local WIDTH=248
-- The card is drawn this much larger (owner, Nov 29: "make sure that the
-- backpack ui is larger overall").
local CARD_SCALE=1.25
-- The bag bar at the top middle of the screen: its width (before CARD_SCALE)
-- and how far down it sits.
local BAR_WIDTH=360
local TOP_Y=10
-- (Owner, Nov 30 later: "main ui bar should be higher up".) The HUD sits
-- under Roblox's top strip (CoreUISafeInsets); the bar rises into that
-- strip's empty middle, TOP_Y from the very top of the screen.
local function barY(): number
 return TOP_Y-game:GetService('GuiService'):GetGuiInset().Y
end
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
-- (Owner, Dec 7 later: words on the world sit on small see-through glass
-- tags, dark, no outline: Flat.tag. TI: the dark shades that read on one.)
local TI={ink=Color3.fromRGB(30,29,34),gold=Color3.fromRGB(160,104,0),go=Color3.fromRGB(22,132,66),strain=Color3.fromRGB(196,44,44)}
local function tag(self: any, label: GuiObject, o: any?): any
 local F=self and self.flat
 if F and F.tag then return F.tag(label,o) end
 return nil
end
-- (Soft, Dec 7: rounded; 'pill' or px.)
local function round(o: GuiObject, r: any): UICorner
 local c=o:FindFirstChild('Round') :: UICorner?
 if not c then local made=Instance.new('UICorner');made.Name='Round';made.Parent=o;c=made end
 local corner=c :: UICorner
 corner.CornerRadius=(r==nil or r=='pill') and UDim.new(1,0) or UDim.new(0,r)
 return corner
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
	round(track);round(fill)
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
-- The bag: one bar (owner, Nov 29 later: "so the mega ui bar is currently
-- seperated into chunks like earlier. i mispoke. there should be no
-- dividing lines and no outline! instead each drone takes a chunk out of
-- the bar when it moves it up or down"). Rock fills it left to right. Each
-- line in or out of the pack (Helpers publish Line 'In'|'Out', Chunk: how
-- much rock, and Progress, Rate, ProgAt) lifts a chunk that size out of the
-- bar: a line out takes it from the start and pulls it down, draining as
-- the rock leaves; a line in sits at the front, pulled up, filling white.
-- Additive: two lines, two chunks. Each chunk has its own springs (off:
-- -1 up .. 1 down; scale). The pack's five drawers (HelperView) read the
-- same state through items (five segments).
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
 return setmetatable({st=st,order={},serial=0,items={},chunks={},springs={},last={},ghosts={}},Cells)
end
-- Where a transfer is now: the server's progress carried forward at its rate.
function Cells.progress(conf: Instance,serverNow: number): number
 local p=tonumber(conf:GetAttribute('Progress')) or 0
 local rate=tonumber(conf:GetAttribute('Rate')) or 0
 local at=tonumber(conf:GetAttribute('ProgAt')) or serverNow
 return math.clamp(p+rate*math.clamp(serverNow-at,0,.3),0,1)
end
local function spring(s: any,want: number,dt: number,reduced: boolean?)
 local w,z,ws,zs=15,.42,20,.32
 if reduced then s.off=want;s.vel=0;s.scale=1;s.svel=0;return end
 s.vel+=(-(s.off-want)*w*w-s.vel*2*z*w)*dt;s.off+=s.vel*dt
 s.svel+=(-(s.scale-1)*ws*ws-s.svel*2*zs*ws)*dt;s.scale+=s.svel*dt
 if math.abs(s.off-want)<.002 and math.abs(s.vel)<.01 then s.off=want;s.vel=0 end
end
-- confs: the owner's drone Configurations. Sets self.chunks (each {conf,
-- dir, kind, from, to (units), p, spring}) and returns the five segments
-- as items (kind 'full'|'part'|'empty', fill, cell, line, lineP).
function Cells:step(units: number,capacity: number,confs: {Instance},serverNow: number,now: number,dt: number,reduced: boolean?): {any}
 local N=Cells.N
 local cell=Cells.size(capacity)
 units=math.clamp(units,0,capacity)
 -- The lines, in the order they tied on (a chunk keeps its place).
 local live={}
 for _,conf in ipairs(confs) do
  local dir=conf:GetAttribute('Line') or ''
  if dir=='In' or dir=='Out' then
   live[conf]=dir
   local rec=self.order[conf]
   if not rec or rec.dir~=dir then
    self.serial+=1
    self.order[conf]={dir=dir,at=self.serial}
    -- A chunk lifts out of the bar: a kick.
    self.springs[conf]={off=0,vel=0,scale=1,svel=0} -- (no kick: owner, Nov 30 later, "the bar does not shake")
   end
  end
 end
 for conf,rec in pairs(self.order) do
  if live[conf]~=rec.dir then
   self.order[conf]=nil;self.springs[conf]=nil
   -- Its line ended: the chunk plays out its ending (a ghost). Done when
   -- its transfer says ok, or (research) its progress was all but full.
   local c=self.last[conf]
   if c then
    local result=tostring(conf:GetAttribute('XferResult') or '')
    local ok=result:sub(-3)==':ok' or (c.kind=='Research' and c.p>=.85)
    -- (The bag before this frame: it may change on the same frame the line ends.)
    table.insert(self.ghosts,{conf=conf,dir=c.dir,from=c.from,to=c.to,size=c.to-c.from,at=now,ok=ok,live=self.prevUnits or units})
   end
   self.last[conf]=nil
  end
 end
 local outs,ins={},{}
 for conf,rec in pairs(self.order) do table.insert(rec.dir=='Out' and outs or ins,{conf=conf,at=rec.at}) end
 table.sort(outs,function(a,b) return a.at<b.at end)
 table.sort(ins,function(a,b) return a.at<b.at end)
 local chunks={}
 -- Out: from the start of the rock.
 local at=0
 for _,o in ipairs(outs) do
  local size=math.max(0,tonumber(o.conf:GetAttribute('Chunk')) or cell)
  local to=math.min(units,at+size)
  if to>at then
   table.insert(chunks,{conf=o.conf,dir='out',kind=o.conf:GetAttribute('Kind'),from=at,to=to,p=Cells.progress(o.conf,serverNow),spring=self.springs[o.conf]})
   at=to
  end
 end
 self.taken=at
 -- In: at the front, past the rock.
 local front=units
 for _,o in ipairs(ins) do
  local size=math.max(0,tonumber(o.conf:GetAttribute('Chunk')) or cell)
  local to=math.min(capacity,front+size)
  if to>front then
   table.insert(chunks,{conf=o.conf,dir='in',kind=o.conf:GetAttribute('Kind'),from=front,to=to,p=Cells.progress(o.conf,serverNow),spring=self.springs[o.conf]})
   front=to
  end
 end
 self.front=front
 for _,c in ipairs(chunks) do self.last[c.conf]=c end
 for _,c in ipairs(chunks) do
  if c.spring then spring(c.spring,c.dir=='out' and 1 or -1,dt,reduced) end
 end
 self.chunks=chunks
 self.prevUnits=units
 -- The five segments (for the pack's drawers).
 local level=units/cell
 local items={}
 for k=1,N do
  local fill=math.clamp(level-(k-1),0,1)
  items[k]={kind=fill>=.999 and 'full' or fill>.004 and 'part' or 'empty',fill=fill,cell=k}
  local mid=(k-.5)*cell
  for _,c in ipairs(chunks) do
   if mid>=c.from and mid<c.to or (c.to-c.from<cell and c.from>=(k-1)*cell and c.from<k*cell) then
    items[k].line=c.dir;items[k].lineP=c.p;items[k].lineKind=c.kind;break
   end
  end
 end
 for k=1,N do
  local before=self.items[k] and self.items[k].line
  if items[k].line~=before and not reduced then self.st[k].svel+=items[k].line and 7 or -5 end
  spring(self.st[k],items[k].line=='out' and 1 or items[k].line=='in' and -1 or 0,dt,reduced)
 end
 self.items=items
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
   -- (Owner, Nov 29 later: the card was "unreidible, money is yellow for
   -- some reason". Cash is white like every word on the card; the square
   -- stays only as the unseen target sale credits fly into.)
   value.Position=UDim2.fromOffset(9,0);value.Size=UDim2.fromOffset(WIDTH-9,48);value.TextSize=46;value.FontFace=HEAVY
   value.TextXAlignment=Enum.TextXAlignment.Left;value.TextColor3=V.white;value.Text='0'
   value.TextStrokeTransparency=1;tag(self,value)
   coin.BackgroundTransparency=1
   local gain=text(row,'Gain',WIDTH-100,0,100,52,20,V.go);gain.TextXAlignment=Enum.TextXAlignment.Right;gain.FontFace=HEAVY;gain.TextTransparency=1
   tag(self,gain,{color=TI.go})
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
 -- The bag bar sits on its own at the top middle of the screen (owner,
 -- Nov 30: "make sure the main ui backback bar is on THE TOP of the screen
 -- not the right"); the card keeps cash and the drones.
 self.topBar=Instance.new('Frame');self.topBar.Name='BagTop';self.topBar.AnchorPoint=Vector2.new(.5,0)
 self.topBar.Position=UDim2.new(.5,0,0,barY());self.topBar.Size=UDim2.fromOffset(BAR_WIDTH,74);self.topBar.BackgroundTransparency=1
 self.topBar.Visible=false;self.topBar.Parent=refs.root
 do local s=Instance.new('UIScale');s.Name='CardScale';s.Scale=CARD_SCALE;s.Parent=self.topBar end
 self.cargo=frame(self.topBar,'CargoCounter',C.panel);plain(self.cargo)
 -- (No "Bag" word: owner, Nov 29 later.)
 -- What the bag would sell for now (marks included): the reason to go sell.
 self.worth=text(self.cargo,'Worth',0,0,140,24,20,V.white);self.worth.FontFace=HEAVY;tag(self,self.worth)
 refs.cargoText.Parent=self.cargo;refs.cargoText.TextColor3=C.text;refs.cargoText.TextWrapped=false;refs.cargoText.FontFace=COUNT_FACE
 -- (The old bar's count, Dec 8: white and heavy with a full ink outline,
 -- straight on the bar; no glass tag, no thinned outline.)
 refs.cargoText.TextStrokeTransparency=1
 do local s=ink(refs.cargoText,3);s.Thickness=3;s.Transparency=0 end
 refs.cargoText.TextSize=24
 refs.cargoText.TextXAlignment=Enum.TextXAlignment.Center;refs.cargoText.TextTruncate=Enum.TextTruncate.AtEnd
 refs.cargoTrack.Visible=false
 self.cargoSlots={}
 self.bagCells=Cells.new()
 -- The bag's bar (BagCells): one see-through ink track, no outline, no
 -- lines; the rock in it one gradient fill; each chunk a line is moving
 -- its own block lifted out of the bar (made as lines tie on).
 -- (Dec 7 made both pills with a gap and a tiny marker where the rock met
 -- the track. Owner, Dec 8: "get the old large backback bar back", then
 -- "make sure to get the old mining bar back!": square again, the rock
 -- running straight into the track, as on Dec 6.)
 self.bagTrack=frame(self.cargo,'BagBar',V.ink);self.bagTrack.BackgroundTransparency=.45
 self.bagFill=frame(self.cargo,'Filled',CELL_PLAIN);self.bagFill.ZIndex=self.bagTrack.ZIndex+1
 do
  local shade=Instance.new('UIGradient');shade.Rotation=90
  shade.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(196,190,214));shade.Parent=self.bagFill
 end
 self.bagChunks={}
 -- (The in/out per second line is gone: owner, Nov 29 later.)
 self.sellGuide=text(self.cargo,'SellGuide',22,34,158,22,18,V.luck);self.sellGuide.FontFace=HEAVY;ink(self.sellGuide)
 self.sellArrow=text(self.cargo,'SellDirection',0,34,18,22,18,V.luck);ink(self.sellArrow)
 self.sellArrow.Text='▲';self.sellArrow.TextXAlignment=Enum.TextXAlignment.Center
 self.battery=frame(refs.resources,'BatteryCounter',C.panel);plain(self.battery);self.battery.Visible=false
 do local cap=text(self.battery,'Caption',0,0,90,28,18,V.white);cap.Text='Power';cap.FontFace=HEAVY;tag(self,cap) end
 self.batteryValue=text(self.battery,'Charge',WIDTH-110,0,110,28,18,C.text);self.batteryValue.TextXAlignment=Enum.TextXAlignment.Right;self.batteryValue.FontFace=HEAVY
 tag(self,self.batteryValue)
 -- The Drones list (owner, Nov 29 later: "below the bag, also add a smaller
 -- ui that says drones. that shows each of your drones battery life, how
 -- full theyre storage is. everything that you need to see that may not be
 -- shown. sort it with headings by types of shells"). HUD:updateDrones.
 self.dronePanel=frame(refs.resources,'DronePanel',C.panel);plain(self.dronePanel);self.dronePanel.BackgroundTransparency=1
 self.droneTitle=text(self.dronePanel,'Title',0,0,WIDTH,22,17,TI.ink);self.droneTitle.Text='Drones';self.droneTitle.FontFace=HEAVY
 self.droneHeads={};self.droneRows={}
 do -- The arrow: folds the rows away and brings them back (the title too).
  -- (Owner, Nov 30 later: "the arrow should not be a dropdown, but a move
  -- left or right side panel that moves out and back".) The title and rows
  -- ride on one sheet that slides off the left edge; the arrow stays, a
  -- tab at the edge that brings the sheet back.
  local sheet=frame(self.dronePanel,'Sheet',V.ink);sheet.BackgroundTransparency=1;sheet.Size=UDim2.fromScale(1,1)
  self.droneSheet=sheet;self.droneSlide=0
  -- (Dec 7 later: one see-through glass card behind the whole list, sized
  -- to it, in place of an outline on every word.)
  local glass=frame(sheet,'Glass',Color3.fromRGB(250,249,247));glass.BackgroundTransparency=.42;glass.ZIndex=sheet.ZIndex
  glass.Visible=false;round(glass,7);self.droneGlass=glass
  self.droneTitle.Parent=sheet;self.droneTitle.Size=UDim2.fromOffset(58,22);self.droneTitle.ZIndex=sheet.ZIndex+1
  local arrow=text(self.dronePanel,'Arrow',60,0,20,22,14,V.white);arrow.FontFace=HEAVY;arrow.TextXAlignment=Enum.TextXAlignment.Center
  arrow.ZIndex=sheet.ZIndex+2
  arrow.Text='\u{25C0}'
  tag(self,arrow)
  self.droneToggle=arrow
  local b=Instance.new('TextButton');b.Name='FoldDrones';b.BackgroundTransparency=1;b.BorderSizePixel=0
  b.Position=UDim2.fromOffset(-12,-11);b.Size=UDim2.fromOffset(44,44);b.Text='';b.AutoButtonColor=false;b.ZIndex=arrow.ZIndex+1
  b.Parent=arrow
  b.Activated:Connect(function() self.dronesFolded=not self.dronesFolded end)
 end
 -- The menu (owner, Dec 3: "notice just how much stuff is going on here ...
 -- order should be a square button that is decently large, and when clicked
 -- the bars appear below it. same with tutorial, and settings for music,
 -- same with the drone info tab. they should all be driven by large
 -- buttons ... a grid of buttons, and then the main ui"; then "the buttons
 -- are rather small ... just one" column: large, down the left edge; a
 -- list opens beside the column). Square
 -- buttons under the cash, each a mesh colour with a drawn mark and a word:
 -- ORDERS and DRONES open their list under the row (one at a time), BAY
 -- shows your drones, MUSIC turns it on and off, HELP is the tester's
 -- tutorial. Nothing else of theirs is on the screen until pressed.
 self.dronesFolded=true
 if self.droneToggle then self.droneToggle.Visible=false end
 if self.flat then
  local F=self.flat
  local menu=frame(refs.resources,'Menu',V.ink);menu.BackgroundTransparency=1
  -- (Owner, Dec 3 night: "there should be space beneath (say the drones
  -- button) to show the drones dropout. therfore quests and drone button
  -- should be the bottom most button with space beneath them. you can use
  -- both sides".) Two columns, one at each edge: left BAY then DRONES, its
  -- list dropping under it; right MUSIC, HELP, then ORDERS, its bars
  -- dropping under it. Both lists can be open.
  local menuR=frame(refs.root,'MenuRight',V.ink);menuR.BackgroundTransparency=1
  menuR.AnchorPoint=Vector2.new(1,0);menuR.Position=UDim2.new(1,-16,0,16);menuR.Size=UDim2.fromOffset(WIDTH,72)
  self.menuRScale=F.new('UIScale',menuR,{})
  -- (Owner, Dec 8: "make all ui squares vertical rows, not encrouching in".
  -- The two testers' squares stood in a row leftward of MUSIC, out into the
  -- screen. Every square is in a column at an edge now: the testers' in a
  -- column of their own at the right edge, from the bottom up, clear of the
  -- right column and the orders under it.)
  local menuT=frame(refs.root,'MenuTest',V.ink);menuT.BackgroundTransparency=1
  menuT.AnchorPoint=Vector2.new(1,1);menuT.Position=UDim2.new(1,-16,1,-40);menuT.Size=UDim2.fromOffset(72,152)
  self.menuTScale=F.new('UIScale',menuT,{})
  self.menu=menu;self.menuR=menuR;self.menuT=menuT;self.menuButtons={};self.menuBy={}
  local function add(key: string,word: string,mesh: string,right: boolean,draw: (Frame,Color3)->any)
   local testers=key=='tutorial' or key=='loadout'
   -- A light print of the dark meshes keeps the ink legible through
   -- their entire drift. The mark and the word share a single ink.
   local paper=({dusk=.68,aurora=.56,ember=.32,ore=.16,gold=.1,mint=.12})[mesh]
   local b=F.button(testers and menuT or (right and menuR or menu),{size=UDim2.fromOffset(72,72),mesh=mesh,paper=paper,depth=false,color=F.MESH_BASE[mesh],onClick=function() self:menuPress(key) end})
   b.root.Name=key
   local tone=F.INK
   local art=F.new('Frame',b.root,{Name='Art',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,testers and 22 or 9),Size=UDim2.fromOffset(28,24),ZIndex=b.root.ZIndex+2})
   -- The two tester marks leave a line clear for TEST.
   F.new('UIScale',art,{Scale=testers and 1 or 1.45})
   local e={key=key,button=b,right=right,extra=draw(art,tone)}
   -- (Owner, Dec 7 later: "for the reset buttons, to show heirarchy make it
   -- bold and black".)
   F.text(b.root,word,16,F.INK,{FontFace=F.DISPLAY,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,-6),Size=UDim2.new(1,0,0,18),ZIndex=b.root.ZIndex+2})
   -- (Open: a rule along its foot. Something to collect: a green square.)
   -- (Soft, Dec 7: a short pill under the word while open; a small round dot.)
   e.mark=F.block(b.root,tone,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-2),Size=UDim2.fromOffset(28,3),ZIndex=b.root.ZIndex+3,Visible=false})
   F.round(e.mark,'pill')
   e.dot=F.block(b.root,F.VIVID.go,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-6,0,6),Size=UDim2.fromOffset(12,12),ZIndex=b.root.ZIndex+3,Visible=false})
   F.round(e.dot,'pill');F.hairline(e.dot,1.5,F.SHEET,.1)
   table.insert(self.menuButtons,e);self.menuBy[key]=e
  end
  add('bay','BAY','dusk',false,function(art,tone)
   for i=0,3 do F.round(F.block(art,tone,{Position=UDim2.fromOffset(2+(i%2)*14,(i//2)*13),Size=UDim2.fromOffset(10,10)}),3) end
   return nil
  end)
  -- Decor (owner, Dec 8; Shops.Decor): building on your plot, with what
  -- you bought at the Deco Shop. A potted plant: a pot and three leaves.
  add('decor','DECOR','mint',false,function(art,tone)
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(7,14),Size=UDim2.fromOffset(14,10)}),3)
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(5,12),Size=UDim2.fromOffset(18,3)}),'pill')
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(12,1),Size=UDim2.fromOffset(4,11)}),'pill')
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(4,3),Size=UDim2.fromOffset(9,5),Rotation=30}),'pill')
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(15,3),Size=UDim2.fromOffset(9,5),Rotation=-30}),'pill')
   return nil
  end)
  add('drones','DRONES','aurora',false,function(art,tone)
   local cube=F.block(art,tone,{Position=UDim2.fromOffset(6,10),Size=UDim2.fromOffset(16,13)});F.round(cube,4)
   F.block(cube,Color3.fromRGB(150,240,206),{Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(8,2)})
   F.block(art,tone,{Position=UDim2.fromOffset(13,6),Size=UDim2.fromOffset(2,4)})
   F.block(art,tone,{Position=UDim2.fromOffset(1,4),Size=UDim2.fromOffset(26,2)})
   return nil
  end)
  add('music','MUSIC','mint',true,function(art,tone) return F.soundMark(art,tone) end)
  -- The daily reward (owner, Dec 8: "there should be daily reward as a ui
  -- square"): a gift, its box and lid split by the ribbon, a bow on top.
  -- The client's Presentation.Daily screen; the green dot while today's waits.
  add('daily','DAILY','ore',true,function(art,tone)
   for _,x in ipairs({2,16}) do
    F.round(F.block(art,tone,{Position=UDim2.fromOffset(x+1,12),Size=UDim2.fromOffset(9,12)}),2)
    F.round(F.block(art,tone,{Position=UDim2.fromOffset(x-1,6),Size=UDim2.fromOffset(11,5)}),2)
   end
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(7,0),Size=UDim2.fromOffset(7,5),Rotation=24}),2)
   F.round(F.block(art,tone,{Position=UDim2.fromOffset(14,0),Size=UDim2.fromOffset(7,5),Rotation=-24}),2)
   return nil
  end)
  -- Money for Robux (owner, Dec 9: "a shop ui square where you can buy
  -- money with robux"): a shopping bag, distinct from the orders list.
  add('shop','SHOP','gold',true,function(art,tone)
   local handle=F.new('Frame',art,{Position=UDim2.fromOffset(9,2),Size=UDim2.fromOffset(10,12),BackgroundTransparency=1,ZIndex=art.ZIndex})
   F.round(handle,5);F.hairline(handle,3,tone)
   local bag=F.block(art,tone,{Position=UDim2.fromOffset(3,7),Size=UDim2.fromOffset(22,17)})
   F.round(bag,4)
   for _,x in ipairs({5,15}) do
    F.round(F.block(bag,F.SHEET,{Position=UDim2.fromOffset(x,3),Size=UDim2.fromOffset(2,2)}),'pill')
   end
   return nil
  end)
  -- (Testers only. Playtest, Dec 4: it read HELP and gave none; it starts
  -- and leaves the intro.)
  add('tutorial','INTRO','paper',true,function(art,tone)
   F.text(art,'?',24,tone,{FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center})
   return nil
  end)
  -- (Testers, owner Dec 3: "a test button to get back the default
  -- loadout": out of the intro, every drone flying in its shell.)
  add('loadout','RESET','ember',true,function(art,tone)
   for i=0,2 do F.round(F.block(art,tone,{Position=UDim2.fromOffset(2+i*9,4+(2-i)*5),Size=UDim2.fromOffset(6,16-(2-i)*5)}),'pill') end
   return nil
  end)
  add('orders','ORDERS','paper',true,function(art,tone)
   for i=0,2 do
    local y=i*8+2
    F.round(F.block(art,tone,{Position=UDim2.fromOffset(1,y),Size=UDim2.fromOffset(5,5)}),2)
    F.round(F.block(art,tone,{Position=UDim2.fromOffset(9,y),Size=UDim2.fromOffset(i==2 and 12 or 18,5)}),'pill')
   end
   return nil
  end)
  -- (Blind playtest, Dec 4 late: the tester's FLEET read as "my drones"; one
  -- press ended the intro with no warning. It says RESET, and both testers'
  -- buttons carry the word TEST.)
  for _,k in ipairs({'tutorial','loadout'}) do
   local root=self.menuBy[k].button.root
   F.text(root,'TEST',11,F.MUTED,{FontFace=F.HEAVY,Position=UDim2.fromOffset(0,6),Size=UDim2.fromOffset(72,12),
    TextXAlignment=Enum.TextXAlignment.Center,ZIndex=root.ZIndex+5})
  end
 end
 self.growth=frame(refs.resources,'PrestigeProgress',C.panel);plain(self.growth)
 do local cap=text(self.growth,'Caption',0,0,98,24,18,V.white);cap.Text='Next drone';cap.FontFace=HEAVY;tag(self,cap) end
 self.growthValue=text(self.growth,'Progress',WIDTH-90,0,90,24,18,C.text);self.growthValue.TextXAlignment=Enum.TextXAlignment.Right;self.growthValue.FontFace=HEAVY
 tag(self,self.growthValue)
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
  button.FontFace=HEAVY;button.TextSize=18;button.TextColor3=TI.ink;tag(self,button)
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

-- The squares the ladder after the intro opens, in its order, and the word
-- each reveal shows (Server scene.OPENS).
HUD.LADDER={{'orders','ORDERS'},{'daily','DAILY'},{'decor','DECOR'}}
function HUD:revealBay() self:revealSquare('bay','BAY') end
-- A square arriving (the bay's at the end of the intro, Dec 3; each rung of
-- the ladder after it, Dec 9): it spins in large under a gold ring, its name
-- lit beside it (on the inner side of a right-hand square), then settles;
-- about three seconds.
function HUD:revealSquare(key: string,name: string)
 local e=self.menuBy and self.menuBy[key]
 local F=self.flat
 if not e or not F then self.revealing=nil;return end
 local TweenService=game:GetService('TweenService')
 local root=e.button.root
 local scale=root:FindFirstChild('Reveal') or Instance.new('UIScale')
 scale.Name='Reveal';scale.Scale=0;scale.Parent=root
 root.Rotation=-200
 local ring=Instance.new('UIStroke')
 ring.Name='RevealRing';ring.Color=Color3.fromRGB(255,204,51);ring.Thickness=0
 ring.LineJoinMode=Enum.LineJoinMode.Round;ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;ring.Parent=root
 local right=e.right==true
 local word=F.label(root,name,30,Color3.fromRGB(255,204,51),{Name='RevealWord',AnchorPoint=Vector2.new(right and 1 or 0,.5),Position=UDim2.new(right and 0 or 1,right and -14 or 14,.5,0),
  Size=UDim2.fromOffset(160,40),TextXAlignment=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,TextTransparency=1,ZIndex=root.ZIndex+4})
 F.shine(word,Color3.fromRGB(255,184,40))
 local function go(o,t,props,style,dir)
  local tw=TweenService:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,dir or Enum.EasingDirection.Out),props);tw:Play();return tw
 end
 go(scale,1.1,{Scale=1.5},Enum.EasingStyle.Back)
 go(root,1.1,{Rotation=0},Enum.EasingStyle.Back)
 go(ring,.6,{Thickness=6})
 task.wait(.7)
 go(word,.5,{TextTransparency=0})
 -- Lit: the ring breathes twice while the word reads.
 for _=1,2 do
  go(ring,.35,{Thickness=2});task.wait(.35)
  go(ring,.35,{Thickness=6});task.wait(.35)
 end
 go(scale,.8,{Scale=1},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut)
 go(word,.8,{TextTransparency=1})
 go(ring,.8,{Thickness=0})
 task.wait(.85)
 word:Destroy();ring:Destroy();scale:Destroy();root.Rotation=0
 self.revealing=nil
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
  local prestige=nil -- Prestige is off for now (owner, Dec 1).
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
 local runId=profile and profile.run and profile.run.id
 -- (A new run: the bar and its count start where the bag is, not rolling.)
 if self.bagRun~=runId then self.bagRock=nil;self.bagNum=nil end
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
 -- (No bag worth on the card: owner, Nov 29 later, "remove teh $13".)
 self.worth.Text=''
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
 -- (The count's colour is animate's: grey while it rolls, white once it lands.)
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
 -- (The sell compass is gone: owner, Nov 29 later.)
 local guide=false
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
 return 40 -- the bar, with its count inside it
end
-- Every frame: the cash rolls toward its balance, a gain floats beside it,
-- and the bag bar eases to its value (fills as rock arrives, drains on a sale).
-- The film's curves (Flat, owner Nov 25/26: "ui should animate in and out
-- with the amazing curves in the video"): a long exponential ease-out in, a
-- quick exponential ease-in out.
local function expoOut(t) t=math.clamp(t,0,1);return t>=1 and 1 or 1-2^(-10*t) end
local function expoIn(t) t=math.clamp(t,0,1);return t<=0 and 0 or 2^(10*(t-1)) end
-- The bag's motion (owner, Dec 6: "rework the main backpack ui. it is
-- janky, there are weird flashes, linear curves. ugly things. make it much
-- more expressive, playful, and just work"). Everything in it rides a
-- spring (sub-stepped, so a long frame never throws one), nothing flashes
-- white on a pickup, and a chunk keeps one block from its line to its end.
local function springTo(s: any,want: number,dt: number,w: number,z: number)
 local n=math.max(1,math.ceil(dt*240))
 local h=dt/n
 for _=1,n do s.v+=(-(s.x-want)*w*w-s.v*2*z*w)*h;s.x+=s.v*h end
end
local function smooth(u: number): number u=math.clamp(u,0,1);return u*u*(3-2*u) end
-- Ease in with a little wind-up first (it dips the other way, then goes).
local function backIn(u: number): number u=math.clamp(u,0,1);return u*u*(2.7*u-1.7) end
local function comma(n: number): string
 local s=tostring(math.floor(n));local k=0
 repeat s,k=s:gsub('^(-?%d+)(%d%d%d)','%1,%2') until k==0
 return s
end
-- The rock fill's gradient foot (the fill is its colour, shaded to this).
local ROCK_FOOT=Color3.fromRGB(196,190,214)
-- The count while it rolls (greyed out), before it lands white.
local COUNT_GREY=Color3.fromRGB(150,146,162)
-- The square over a drone moving rock in or out of the bag (owner, Dec 6:
-- "for the uis above the drones for the backpack, make sure there is no bg,
-- no rectangles that just pop in, and give it a fixed size above"): drawn
-- at MARK pixels and scaled to MARK_STUDS in the world, so it is one size
-- on every drone, near or far, MARK_GAP studs over the top of its model.
-- No track behind it, no pop, swell or white flash: a mask opens over it
-- from the left as the line ties on and closes back as it ends (REVEAL).
local MARK=44
local MARK_STUDS=2.2
local MARK_GAP=.6
-- (Owner, Dec 6 later: "the bars still teleport. try to use masks to clip
-- bars because they appear suddenly instead of coming from the side".)
-- Every chunk is its own mask: its CanvasGroup clips the lines and the
-- fill, which are painted at the chunk's full width, and the mask opens
-- from the left over REVEAL (in the bar and over the drone), so the bars
-- slide in from the side under it instead of appearing. Over the drone it
-- closes back to the left as the line ends. A chunk whose place jumps (one
-- before it ended) glides there (GLIDE per second) instead of teleporting.
local REVEAL=.3
local GLIDE=16
-- The vacuum streak's bonus (owner, Dec 6: "you get a bonus in your bar";
-- Dec 8: "make the bonus thingy from vacuuming much less and animate
-- better"). The fire is gone: a lit, flickering, outlined block that 260
-- square flames a second filled. DigCubeView's streakBonus names it on this
-- client (MA_VacBonus serial|units|tier) and adds its units to the bag's
-- count; here the rock is held short of them while "+N", in the streak's
-- colour, pops up where the counter was over you (BONUS_RISE), sweeps up on
-- a curve into the bar, shrinking, with a few squares trailing (BONUS_FLY),
-- and lands at the rock's front edge: a small puff of squares, a chime
-- (streakBonus), and its place pours in from the left in the streak's
-- colour behind a white front (BONUS_FILL), then cools to the rock as the
-- rock takes it (BONUS_COOL). Tier colours match DigVacuum TIER_LOOK.
local BONUS_RISE,BONUS_FLY,BONUS_FILL,BONUS_COOL=.3,.5,.3,.5
local BONUS_ARRIVE=BONUS_RISE+BONUS_FLY -- (DigCubeView V.BONUS_ARRIVE: the same)
local BONUS_TIER={[0]=Color3.fromRGB(240,236,246),Color3.fromRGB(255,206,46),Color3.fromRGB(255,140,40),Color3.fromRGB(255,72,72),
 Color3.fromRGB(255,92,196),Color3.fromRGB(184,110,255),Color3.fromRGB(70,160,255),Color3.fromRGB(255,255,255)} -- (seven tiers since Dec 8)
local FIRE_SPARKS=40
local function easeOut(u: number): number u=math.clamp(u,0,1);return 1-(1-u)^3 end
-- A chunk of the bag on the move: crawling diagonal lines over its rock,
-- which fills it top down (in) or drains it (out). The same block draws
-- in the bar and, square, over the drone doing it (BagMark).
-- `clip`: a plain Frame that clips (over a drone, in a BillboardGui, where
-- the CanvasGroup's clip did not hold and the lines ran past the square,
-- popping in and out where they were culled: owner, Dec 6, "the uis above
-- the drones have the teleporting"); else a CanvasGroup (in the bar).
local function makeChunk(parent: Instance,z: number,clip: boolean?): any
 local g=Instance.new(clip and 'Frame' or 'CanvasGroup');g.Name='Chunk';g.BackgroundTransparency=1;g.BorderSizePixel=0
 g.ClipsDescendants=true
 -- (Square, as the old bar's: Dec 8.)
 g.ZIndex=z;g.Parent=parent
 local fill=frame(g,'Rock',V.white);fill.ZIndex=z+1
 local grad=Instance.new('UIGradient');grad.Rotation=90;grad.Parent=fill
 local lines={}
 for j=1,40 do
  local line=frame(g,'Line',V.white);line.AnchorPoint=Vector2.new(.5,.5);line.Rotation=45
  line.Size=UDim2.fromOffset(4,90);line.BackgroundTransparency=.3;line.ZIndex=z+3
  lines[j]=line
 end
 local scale=Instance.new('UIScale');scale.Parent=g
 return {block=g,fill=fill,gradient=grad,lines=lines,scale=scale}
end
-- share: how much rock is in it (0..1). white: its ending (lines gone, all
-- white). rockK: an in-chunk landing turns into the bar's rock colour, so
-- the hand-over to the fill is seamless.
local function paintChunk(b: any,w: number,h: number,dir: string,share: number,white: number,crawl: number,rock: Color3?,rockK: number?)
 local out=dir=='out'
 local tint=(out and V.strain or V.go):Lerp(V.white,white)
 for j,line in ipairs(b.lines) do
  local x=(j-1)*11-h+(out and crawl or -crawl)
  local show=x<w+h and white<.999
  line.Visible=show
  if show then
   line.Position=UDim2.fromOffset(math.floor(x+.5),math.floor(h/2))
   line.BackgroundColor3=tint;line.BackgroundTransparency=.3+.7*white
  end
 end
 share=share+(1-share)*white
 local top,low
 if out then
  b.fill.AnchorPoint=Vector2.new(0,1);b.fill.Position=UDim2.fromScale(0,1)
  top,low=Color3.fromRGB(255,176,176):Lerp(V.white,white),V.strain:Lerp(V.white,white)
 else
  b.fill.AnchorPoint=Vector2.new(0,0);b.fill.Position=UDim2.fromScale(0,0)
  top,low=V.white,Color3.fromRGB(150,250,186):Lerp(V.white,white)
 end
 if rock and rockK and rockK>0 then
  top=top:Lerp(rock,rockK)
  low=low:Lerp(Color3.new(rock.R*ROCK_FOOT.R,rock.G*ROCK_FOOT.G,rock.B*ROCK_FOOT.B),rockK)
 end
 b.gradient.Color=ColorSequence.new(top,low)
 b.fill.Size=UDim2.fromScale(1,math.clamp(share,0,1))
end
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
-- The intro's steps (Server scene.tutorialTick, MA_Tutorial) that bring the
-- HUD in: the bag bar with the mission, MUSIC once it is taken, the cash
-- when there is rock to sell.
HUD.INTRO_BAG=2
HUD.INTRO_MUSIC=3
HUD.INTRO_CASH=4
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
   local g=Instance.new('CanvasGroup');g.Name='BiomeTitle';g.AnchorPoint=Vector2.new(.5,0);g.Position=UDim2.new(.5,0,0,0)
   g.Size=UDim2.fromOffset(200,48);g.BackgroundTransparency=1;g.GroupTransparency=1;g.Parent=self.refs.root
   local gs=Instance.new('UIScale');gs.Name='Fit';gs.Parent=g;title.scale=gs
   local swatch=frame(g,'Swatch',C.bone);swatch.Size=UDim2.fromOffset(48,48);round(swatch,14)
   if self.flat then self.flat.grain(swatch,.1) end
   -- (Nov 28, vivid: no plate; the words float beside the swatch, outlined.)
   local plate=frame(g,'Plate',C.paper);plate.Position=UDim2.fromOffset(48,0);plate.Size=UDim2.fromOffset(152,48);plate.BackgroundTransparency=1
   -- The words sit on a row of their own (the mesh image must not join the list).
   local row=frame(plate,'Row',C.paper);row.BackgroundTransparency=1;row.Position=UDim2.fromOffset(16,0)
   row.AutomaticSize=Enum.AutomaticSize.X;row.Size=UDim2.fromOffset(0,48);row.ZIndex=plate.ZIndex+2
   local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.VerticalAlignment=Enum.VerticalAlignment.Center
   list.SortOrder=Enum.SortOrder.LayoutOrder;list.Padding=UDim.new(0,10);list.Parent=row
   local name=text(row,'Name',0,0,0,48,26,V.white);name.FontFace=HEAVY;name.AutomaticSize=Enum.AutomaticSize.X;name.TextTruncate=Enum.TextTruncate.None;name.LayoutOrder=1
   tag(self,name)
   local tier=text(row,'Tier',0,0,0,48,18,V.white);tier.FontFace=HEAVY;tier.AutomaticSize=Enum.AutomaticSize.X;tier.TextTruncate=Enum.TextTruncate.None;tier.LayoutOrder=2
   tag(self,tier)
   title.gui=g;title.swatch=swatch;title.plate=plate;title.row=row;title.name=name;title.tier=tier
   self.biomeTitle=title
  end
  title.name.Text=tostring(lp:GetAttribute('MA_Biome') or '')..' ground'
  title.tier.Text=tostring(lp:GetAttribute('MA_BiomeTier') or '')
  local color=lp:GetAttribute('MA_BiomeColor')
  title.swatch.BackgroundColor3=typeof(color)=='Color3' and strong(color) or C.bone
  title.tier.TextColor3=typeof(color)=='Color3' and strong(color):Lerp(TI.ink,.4) or TI.ink
 end
 if not title then return end
 local age=now-(self.biomeAt or -100)
 local alpha=age<BIOME_IN and age/BIOME_IN or age<BIOME_IN+BIOME_HOLD and 1 or math.max(0,1-(age-BIOME_IN-BIOME_HOLD)/BIOME_OUT)
 title.gui.Visible=alpha>0
 -- (AbsoluteSize is drawn through the Fit scale; the plate is sized before it.)
 local w=math.ceil(title.row.AbsoluteSize.X/math.max(.1,title.scale.Scale))+32
 if w>32 and w~=title.width then
  title.width=w;title.plate.Size=UDim2.fromOffset(w,48);title.gui.Size=UDim2.fromOffset(48+w,48)
 end
 title.gui.GroupTransparency=1-alpha
 -- (It sat mid-screen over the drone list on a phone.) Just under the bag bar.
 local bs=self.barScale or CARD_SCALE
 title.scale.Scale=math.clamp(bs/CARD_SCALE,.8,1)
 title.gui.Position=UDim2.new(.5,0,0,math.floor(barY()+(self.barHeight or 60)*bs+10-8*(1-alpha)+.5))
end
-- A menu button. ORDERS and DRONES open their list (and close the other);
-- the rest call what the client gave (self.menuCalls).
function HUD:menuPress(key: string)
 if key=='orders' then
  self.ordersOpen=not self.ordersOpen
  if self.orders then self.orders.root.Visible=self.ordersOpen end
  self.menuBy.orders.mark.Visible=self.ordersOpen
 elseif key=='drones' then
  self.dronesFolded=not self.dronesFolded
  self.menuBy.drones.mark.Visible=not self.dronesFolded
 else
  local call=self.menuCalls and self.menuCalls[key]
  if call then call() end
 end
end
function HUD:animate(dt)
 -- The Drones sheet slides off the left edge and back (the arrow).
 if self.droneSheet then
  local want=self.dronesFolded and 1 or 0
  local k=Players.LocalPlayer:GetAttribute('ReducedMotion')==true and 1 or math.min(1,dt*10)
  self.droneSlide+=(want-self.droneSlide)*k
  if math.abs(want-self.droneSlide)<.002 then self.droneSlide=want end
  local s=self.droneSlide
  local away=WIDTH+40 -- past the screen's left edge from inside the card
  self.droneSheet.Position=UDim2.fromOffset(-math.floor(away*s+.5),0)
  self.droneSheet.Visible=s<.999
  -- The arrow rides from beside the title to a tab at the left edge.
  self.droneToggle.Position=UDim2.fromOffset(math.floor(60-(60+8)*s+.5),0)
 end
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
   -- The bag bar drops in from the top edge on the same curve, on its own
   -- time (self.bar: the intro brings it in with the mission).
   local b=self.bar or c
   local ub=now-b.at
   local bagShown=b.want and (reduced and 1 or expoOut(ub/CARD_IN)) or (reduced and 0 or 1-expoIn(ub/CARD_OUT))
   self.topBar.Visible=bagShown>.001
   self.topBar.Position=UDim2.new(.5,self.topBarShift or 0,0,math.floor(barY()-(barY()+100*(self.barScale or CARD_SCALE))*(1-bagShown)+.5))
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
  -- Just after the number (TextBounds is on screen, so drawn CARD_SCALE
  -- larger), and its outline fades with it (it stayed as a dark smudge).
  entry.gain.Position=UDim2.fromOffset(math.floor(entry.value.TextBounds.X/(self.uiScale or CARD_SCALE)+30),reduced and 4 or math.floor(4-6*math.clamp(age/1.6,0,1)+.5))
  entry.gain.TextXAlignment=Enum.TextXAlignment.Left
  local gainInk=entry.gain:FindFirstChild('Ink')
  if gainInk and gainInk:IsA('UIStroke') then gainInk.Transparency=entry.gain.TextTransparency end
  local pulse=1-math.clamp((now-(entry.pulseAt or -10))/(entry.pulseDuration or .28),0,1)
  local k=math.floor(4*pulse+.5)
  -- The square sits on the middle of the digits (it read as a stray mark
  -- in the card's top corner), and swells a little when cash lands.
  entry.coin.Size=UDim2.fromOffset(10+k,10+k)
  entry.coin.Position=UDim2.fromOffset(math.floor(entry.value.TextBounds.X*.5),20)
 end
 local t=self.bagTarget
 if not t then return end
 -- Client driven (DigCubeView Field:stepShares): the bag's units, plus the
 -- pieces the vacuum has taken (one unit each) that the server has not
 -- counted yet (MA_RubbleMine - MA_RubbleUnits, both whole). It only climbs
 -- while you vacuum and lands exactly on the server's count.
 local me=Players.LocalPlayer
 local units=tonumber(me:GetAttribute('BackpackUnits')) or t.amount
 local server=tonumber(me:GetAttribute('MA_RubbleUnits')) or 0
 local mine=tonumber(me:GetAttribute('MA_RubbleMine')) or server
 local live=math.clamp(units+math.max(0,mine-server),0,t.capacity)
 -- A streak's bonus (BONUS_*): held off the rock until its fire has filled
 -- its place, then handed to the rock at once (the flames already stand
 -- there, so it does not grow into it a second time).
 self.bonuses=self.bonuses or {}
 do
  local raw=me:GetAttribute('MA_VacBonus')
  if type(raw)=='string' and raw~=self.bonusRaw then
   self.bonusRaw=raw
   local _,n,tier=string.match(raw,'^(%d+)|(%d+)|(%d+)$')
   if n and tonumber(n)>0 then
    -- Where the counter stood: over your head on screen (DigVacuum's
    -- drawCount places it 3.4 studs over your root, its count a little
    -- above that), in viewport pixels.
    local from=nil
    local camera=workspace.CurrentCamera
    local char=me.Character
    local root=char and char:FindFirstChild('HumanoidRootPart')
    if camera and root and root:IsA('BasePart') then
     local v,on=camera:WorldToViewportPoint(root.Position+Vector3.yAxis*3.4)
     if on and v.Z>0 then from=Vector2.new(v.X,v.Y-46) end
    end
    table.insert(self.bonuses,{units=tonumber(n),tier=math.clamp(tonumber(tier) or 0,0,#BONUS_TIER),at=now,from=from})
   end
  end
  for _,b in ipairs(self.bonuses) do
   if now-b.at<BONUS_ARRIVE+BONUS_FILL then live=math.max(0,live-b.units)
   elseif not b.released then
    b.released=true
    if self.bagRock and not reduced then self.bagRock.x+=b.units end
   end
  end
 end
 -- The bag's units and the server's rubble count replicate as two
 -- attributes; held for a moment, a frame between them never reads as the
 -- bag dropping. A sale (the bag's own units falling) shows at once.
 if self.bagLive and live<self.bagLive and units>=(self.bagUnits or units) then
  self.bagDipAt=self.bagDipAt or now
  if now-self.bagDipAt<1 then live=self.bagLive end
 else self.bagDipAt=nil end
 self.bagUnits=units
 self.bagLive=live
 -- The bar (BagCells): the rock as one fill, the chunks on the move
 -- lifted out of it (up: coming in at the front; down: going out from the
 -- start), each on its own spring.
 -- (Owner, Nov 29: "the bar is thicker". Nov 30: the bar heads the card,
 -- and "the bar does not shake": it holds still, and the rock is always
 -- drawn its exact width once it has come to rest.)
 local Y,barH,lift=0,40,11
 local barW=t.width
 local cap=math.max(1,t.capacity)
 local per=barW/cap -- pixels a unit
 local function R(x: number): number return math.floor(math.clamp(x,0,barW)+.5) end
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
 local cells=self.bagCells
 cells:step(t.limitless and 0 or live,t.capacity,confs,workspace:GetServerTimeNow(),now,dt,reduced)
 self.bagMarks=self.bagMarks or {}
 -- A line that just ended hands its own block (and its square over the
 -- drone) to its ending: never a new block for a frame (that blinked).
 for _,g in ipairs(cells.ghosts) do
  if g.block==nil then
   local again=cells.order[g.conf]~=nil
   g.block=not again and self.bagChunks[g.conf] or false
   g.mark=not again and self.bagMarks[g.conf] or false
   if not again then self.bagChunks[g.conf]=nil;self.bagMarks[g.conf]=nil end
  end
 end
 -- Endings (owner, Nov 30: "after the respective rectangle is filled un
 -- fllied, it should turn white and either leave or enter vertically. for
 -- entering, there is no animation for the rest of the stuff. for leaving,
 -- it leaves fully, then everything slides left"):
 --  * in: the full chunk turns white (WHITEN), then drops into its place in
 --    the bar and settles with a little give (DROP_IN), turning the rock's
 --    colour as it lands; the rock is held short of it until then.
 --  * out: the emptied chunk turns white, winds up and sinks away (LEAVE);
 --    the rock waits where it was until it has gone, then slides left.
 --  * a line that failed floats off and fades from wherever it was (FAIL).
 local WHITEN,DROP_IN,LEAVE,FAIL=.18,.6,.45,.45
 local BEHIND_FADE=.3 -- the track fading in behind a whitened chunk going out
 local holdOut,pendingOut,hideIn,snap=0,0,0,0
 for i=#cells.ghosts,1,-1 do
  local g=cells.ghosts[i]
  local age=now-g.at
  if g.ok and not g.landed then
   -- Landed: the bag's count has taken it (the rock's length jumps by it,
   -- unsprung: the chunk is already standing in that place).
   if g.dir=='out' and live<=g.live-g.size*.5 then g.landed=true;snap-=g.size
   elseif g.dir=='in' and live>=g.live+g.size*.5 then g.landed=true;snap+=g.size end
  end
  if g.ok and not g.landed and age>1.5 then g.ok=false end
  if not g.ok and not g.failAt then g.failAt=now end
  local over=g.dir=='out' and age>=WHITEN+LEAVE or g.dir=='in' and age>=WHITEN+DROP_IN
  if g.ok then
   if g.dir=='out' then
    if not over then holdOut+=g.size end
    if not g.landed then pendingOut+=g.size end
   elseif g.landed and not over then hideIn+=g.size end
  end
  if (g.ok and over and g.landed) or (not g.ok and now-g.failAt>=FAIL) or age>4 then
   if g.block then g.block.block:Destroy() end
   if g.mark then g.mark.gui:Destroy() end
   table.remove(cells.ghosts,i)
  end
 end
 -- The rock's length rides a spring toward the bag's count: a pickup
 -- swells it, a sale pours it out, both easing in and out (it used to
 -- jump a unit at a time and flash white on every one).
 local rock=self.bagRock
 if not rock or reduced or t.limitless then rock={x=live,v=0};self.bagRock=rock
 else
  rock.x+=snap
  springTo(rock,live,dt,17,.8)
  if math.abs(rock.x-live)<.01 and math.abs(rock.v)<.05 then rock.x=live;rock.v=0 end
 end
 -- The rock's place: after the chunks going out, held while one leaves,
 -- then sliding left on a spring (never jumping right).
 local taken=cells.taken or 0
 local sh=self.bagShiftS
 if not sh or reduced or holdOut>=sh.x then sh={x=holdOut,v=0};self.bagShiftS=sh
 else
  springTo(sh,holdOut,dt,15,.9)
  if sh.x<holdOut+.01 then sh.x=holdOut;sh.v=0 end
 end
 local shift=sh.x
 local rockW=math.max(0,rock.x-taken-pendingOut-hideIn)
 local x0=(taken+shift)*per
 local x1=x0+rockW*per
 local e0,e1=R(x0),R(x1)
 local full=live>=t.capacity-1e-6 and not t.limitless
 self.bagFullK=(self.bagFullK or 0)+((full and 1 or 0)-(self.bagFullK or 0))*math.min(1,dt*6)
 local rockColor=CELL_PLAIN:Lerp(Color3.fromRGB(255,244,214),smooth(self.bagFullK))
 self.bagFill.Visible=not t.limitless and e1>e0
 self.bagFill.Position=UDim2.fromOffset(e0,Y);self.bagFill.Size=UDim2.fromOffset(math.max(0,e1-e0),barH)
 self.bagFill.BackgroundColor3=rockColor
 -- The rock's front edge catches the light while it moves (by its speed:
 -- a soft lip that comes and goes with the motion, never a flash).
 do
  local lip=self.bagLip
  if not lip then lip=frame(self.cargo,'Lip',V.white);lip.ZIndex=self.bagFill.ZIndex+1;self.bagLip=lip end
  local glow=reduced and 0 or math.clamp((math.abs(rock.v)*per-10)/110,0,1)
  lip.Visible=not t.limitless and glow>.01 and e1-e0>=6
  lip.Position=UDim2.fromOffset(e1-3,Y);lip.Size=UDim2.fromOffset(3,barH);lip.BackgroundTransparency=1-.6*glow
 end
 self:stepBonus(now,dt,x1,per,barW,barH,Y,rockColor,reduced,t.limitless)
 -- (Owner, Nov 30 later: "when a segment is leaving keep the outline of
 -- the bar behind it" and "make the bg only appear AFTER it turns white,
 -- with a bit of fade".) Where a chunk has gone out, the see-through track
 -- fades in once it is white, and stays while the rock slides left over it.
 do
  local k=0
  for _,g in ipairs(cells.ghosts) do
   if g.dir=='out' and g.ok then k=math.max(k,smooth((now-g.at)/BEHIND_FADE)) end
  end
  if k==0 and shift>.01 then k=1 end
  if reduced and k>0 then k=1 end
  local behind=self.bagBehind
  if not behind then
   behind=frame(self.cargo,'BagBehind',V.ink);behind.ZIndex=self.bagTrack.ZIndex;self.bagBehind=behind
  end
  local bx=R(taken*per)
  behind.Visible=not t.limitless and k>0 and e0>bx
  behind.Position=UDim2.fromOffset(bx,Y);behind.Size=UDim2.fromOffset(math.max(0,e0-bx),barH)
  behind.BackgroundTransparency=1-.55*k
 end
 local leaving=#cells.ghosts>0
 for _,c in ipairs(cells.chunks) do if c.dir=='out' then leaving=true;break end end
 self:stepSparkles(full and not reduced and not leaving,e0,Y,math.max(0,e1-e0),barH,now,dt)
 -- The chunks, in the bar: going out where they lift from the start of the
 -- rock; coming in one after another from the rock's front edge (so they
 -- ride it as it grows), endings first.
 local crawl=reduced and 0 or (now*16)%11
 local z=self.cargo.ZIndex+3
 local cursor=x1
 local function place(b: any,xa: number,xb: number,off: number,fade: number,scale: number): number
  -- A jump glides (a chunk before it ended); a small step is followed exactly.
  local wa,ww=xa,math.max(3,xb-xa)
  if b.gx==nil or reduced then b.gx,b.gw=wa,ww end
  local k=math.min(1,dt*GLIDE)
  if math.abs(wa-b.gx)>4 then b.gx+=(wa-b.gx)*k else b.gx=wa end
  if math.abs(ww-b.gw)>4 then b.gw+=(ww-b.gw)*k else b.gw=ww end
  local a=R(b.gx);local w=math.max(3,R(b.gx+b.gw)-a)
  -- The mask opens from the left; what is under it is drawn at full width.
  local open=(b.born and not reduced) and easeOut((now-b.born)/REVEAL) or 1
  b.block.Visible=not t.limitless and open>0
  b.block.AnchorPoint=Vector2.new(0,.5)
  b.block.Position=UDim2.fromOffset(a,math.floor(Y+barH/2+off+.5))
  b.block.Size=UDim2.fromOffset(math.floor(w*open+.5),barH)
  b.block.GroupTransparency=fade
  b.scale.Scale=math.max(0,scale)
  return w
 end
 -- The drone a line belongs to: its body, where its square rides.
 local function body(conf: Instance): BasePart?
  local fx=self.helperFx
  if not fx or not fx.Parent then
   local p=workspace:FindFirstChild('MiningAwayPresentation');fx=p and p:FindFirstChild('HelperDrones');self.helperFx=fx
  end
  local m=fx and fx:FindFirstChild('Helper_'..conf.Name)
  local hull=m and m:FindFirstChild('Hull')
  local part=hull and hull:IsA('Model') and (hull :: any).PrimaryPart
  return part or nil
 end
 -- (Owner, Dec 6: "when anything is happenign ot the bar it should be shown
 -- above teh respective drone. so the rectnagle should appear (always a
 -- square) with same red or green styling and diagonal bars and should
 -- animate with the EXACT same progress".) The same chunk, square, over
 -- the drone: the same progress, painted the same way, frame for frame.
 local function mark(m: any,conf: Instance): any
  local part=body(conf)
  if not part then if m then m.gui.Enabled=false end;return m end
  if not m then
   -- (Sized in studs: the world's size, not the screen's.)
   local gui=Instance.new('BillboardGui');gui.Name='BagMark';gui.Size=UDim2.fromScale(MARK_STUDS,MARK_STUDS)
   gui.AlwaysOnTop=true;gui.LightInfluence=0;gui.MaxDistance=160;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
   gui.ClipsDescendants=false
   local b=makeChunk(gui,2,true)
   b.block.AnchorPoint=Vector2.new(0,.5);b.block.Position=UDim2.fromScale(.5,.5);b.block.Size=UDim2.fromOffset(0,MARK)
   m={gui=gui,b=b,pop={x=0,v=0},k=0}
  end
  if m.gui.Adornee~=part then
   m.gui.Adornee=part;m.gui.Parent=part
   -- Over the top of its whole model, the same gap on every shell.
   local model=part.Parent
   local top=part.Size.Y*.5
   if model and model:IsA('Model') then
    local ok,cf,size=pcall(function() return (model :: Model):GetBoundingBox() end)
    if ok then top=cf.Position.Y+size.Y*.5-part.Position.Y end
   end
   m.gui.StudsOffsetWorldSpace=Vector3.new(0,top+MARK_GAP+MARK_STUDS*.5,0)
  end
  m.gui.Enabled=true
  -- The MARK-pixel square scaled to fill the billboard.
  local px=m.gui.AbsoluteSize.X
  m.k=px>0 and px/MARK or 0
  -- (Its left edge stays put as the mask opens and closes: UIScale scales
  -- from the anchor, so the left edge is placed by the scaled size.)
  m.b.block.Position=UDim2.new(.5,-math.floor(MARK*m.k*.5+.5),.5,0)
  return m
 end
 for _,g in ipairs(cells.ghosts) do
  local age=now-g.at
  if not g.block then g.block=makeChunk(self.cargo,z) end
  local off,fade,rockK=0,0,0
  local xa,xb
  if g.dir=='in' then
   xa=cursor;xb=cursor+g.size*per
   if g.ok then
    cursor=xb
    -- White and held, then down into place with a damped settle.
    local s=math.max(0,age-WHITEN)
    off=age<WHITEN and -lift or -lift*math.exp(-7*s)*math.cos(10*s)
    rockK=smooth(s/(DROP_IN*.8))
   else
    g.failOff=g.failOff or g.lastOff or -lift
    local u=(now-g.failAt)/FAIL
    off=g.failOff-lift*smooth(u);fade=smooth(u)
   end
  else
   xa,xb=g.from*per,g.to*per
   if g.ok then
    local u=math.max(0,age-WHITEN)/LEAVE
    off=lift+(barH+lift)*backIn(u);fade=smooth((u-.25)/.75)
   else
    g.failOff=g.failOff or g.lastOff or lift
    local u=(now-g.failAt)/FAIL
    off=g.failOff+lift*smooth(u);fade=smooth(u)
   end
  end
  g.lastOff=off
  local w=place(g.block,xa,xb,off,fade,1)
  paintChunk(g.block,w,barH,g.dir,1,1,crawl,rockColor,rockK)
  -- Its square over the drone closes back to the left under its mask, in
  -- its own colours (in: full; out: emptied), at its size: no swell, no
  -- white, no fade.
  local m=g.mark
  if m then
   mark(m,g.conf)
   local open=math.clamp(m.pop.x,0,1)
   local closing=g.ok and age/REVEAL or (now-(g.failAt or now))/FAIL
   open=math.min(open,1-smooth(closing))
   m.b.scale.Scale=m.k
   m.b.block.Size=UDim2.fromOffset(math.floor(MARK*(reduced and 0 or easeOut(open))+.5),MARK)
   paintChunk(m.b,MARK,MARK,g.dir,g.dir=='in' and 1 or 0,0,crawl)
  end
 end
 local seen,seenMark={},{}
 for _,c in ipairs(cells.chunks) do
  local b=self.bagChunks[c.conf]
  if not b then b=makeChunk(self.cargo,z);b.born=now;self.bagChunks[c.conf]=b end
  seen[c.conf]=true
  local sp=c.spring or {off=c.dir=='out' and 1 or -1,scale=1}
  local xa,xb
  if c.dir=='out' then xa,xb=c.from*per,c.to*per
  else xa=cursor;xb=cursor+(c.to-c.from)*per;cursor=xb end
  local share=c.dir=='out' and 1-c.p or c.p
  local w=place(b,xa,xb,sp.off*lift,0,sp.scale)
  paintChunk(b,w,barH,c.dir,share,0,crawl)
  local m=mark(self.bagMarks[c.conf],c.conf);self.bagMarks[c.conf]=m
  if m then
   seenMark[c.conf]=true
   -- The mask opens from the left over the drone as the line ties on.
   if reduced then m.pop.x=1;m.pop.v=0 else m.pop.x=math.min(1,m.pop.x+dt/REVEAL);m.pop.v=0 end
   m.b.scale.Scale=m.k
   m.b.block.Size=UDim2.fromOffset(math.floor(MARK*easeOut(m.pop.x)+.5),MARK)
   paintChunk(m.b,MARK,MARK,c.dir,share,0,crawl)
  end
 end
 for key,b in pairs(self.bagChunks) do
  if not seen[key] then b.block:Destroy();self.bagChunks[key]=nil end
 end
 for key,m in pairs(self.bagMarks) do
  if not seenMark[key] then m.gui:Destroy();self.bagMarks[key]=nil end
 end
 -- The empty track, after everything in the bar.
 local frontX=R(math.max(cursor,x1))
 self.bagTrack.Visible=not t.limitless and frontX<barW
 self.bagTrack.Position=UDim2.fromOffset(frontX,Y);self.bagTrack.Size=UDim2.fromOffset(math.max(0,barW-frontX),barH)
 -- The count (owner, Dec 6: "the number above the bar for how full it is
 -- should animate up or down (greyed out) and then when it is done the
 -- number bounces and turns white to signify the change state"). It rolls
 -- toward what the bag holds plus what is on its way in, less what is on
 -- its way out (each line's chunk by its progress), grey while anything
 -- moves; once all is still it lands: a bounce, and white (gold if full).
 local label=self.refs.cargoText
 local numTarget=live
 for _,c in ipairs(cells.chunks) do numTarget+=(c.dir=='in' and 1 or -1)*(c.to-c.from)*c.p end
 local pending=false
 for _,g in ipairs(cells.ghosts) do
  if g.ok and not g.landed then pending=true;numTarget+=(g.dir=='in' and 1 or -1)*g.size end
 end
 numTarget=math.max(0,t.limitless and numTarget or math.min(numTarget,t.capacity))
 local num=self.bagNum
 if not num then num={x=numTarget,v=0,busyAt=-10,busy=false,pop={x=1,v=0},grey=0};self.bagNum=num end
 if reduced then num.x=numTarget;num.v=0 else springTo(num,numTarget,dt,13,1) end
 if math.abs(num.x-numTarget)<.05 and math.abs(num.v)<.5 then num.x=numTarget;num.v=0 end
 if num.x~=numTarget or #cells.chunks>0 or pending then num.busyAt=now end
 local busy=now-num.busyAt<.18
 if num.busy and not busy and not reduced then num.pop.v+=9 end
 num.busy=busy
 if reduced then num.pop.x=1;num.pop.v=0 else springTo(num.pop,1,dt,24,.3) end
 -- (Greys softly as it starts; whitens at once as it lands, with the bounce.)
 num.grey=busy and num.grey+(1-num.grey)*math.min(1,dt*16) or 0
 local shown=math.floor((busy and num.x or live)+.5)
 local text=t.limitless and comma(shown) or string.format('%d/%d',shown,t.capacity)
 if label.Text~=text then label.Text=text end
 label.TextColor3=(full and V.luck or V.white):Lerp(COUNT_GREY,num.grey)
 local pop=label:FindFirstChild('Pop') :: UIScale?
 if not pop then local made=Instance.new('UIScale');made.Name='Pop';made.Parent=label;pop=made end
 ;(pop :: UIScale).Scale=math.max(.5,num.pop.x)
end
-- The streak bonuses (BONUS_*): `front` is the rock's front edge in
-- pixels (held short of every bonus not yet the rock's).
local function backOut(u: number): number
 u=math.clamp(u,0,1);local k=1.9
 return 1+(k+1)*(u-1)^3+k*(u-1)^2
end
function HUD:stepBonus(now: number,dt: number,front: number,per: number,barW: number,barH: number,Y: number,rock: Color3,reduced: boolean,limitless: boolean?)
 local list=self.bonuses
 if not list then return end
 local z=self.cargo.ZIndex+8
 local sparks=self.fireSparks
 if not sparks then
  sparks={}
  for k=1,FIRE_SPARKS do
   local f=frame(self.cargo,'Flame',V.white);f.AnchorPoint=Vector2.new(.5,.5);f.Visible=false;f.ZIndex=z+2
   sparks[k]={f=f,life=0}
  end
  self.fireSparks=sparks
 end
 local function spark(x: number,y: number,color: Color3,vx: number,vy: number,size: number,life: number)
  for _,sp in ipairs(sparks) do
   if sp.life<=0 then
    sp.life=life;sp.age=0;sp.x=x;sp.y=y;sp.vx=vx;sp.vy=vy
    sp.size=size;sp.rot=math.random()*90;sp.spin=(math.random()-.5)*300
    sp.color=color;sp.f.BackgroundColor3=color
    return
   end
  end
 end
 -- Screen (viewport) pixels to the bar's own: the HUD sits under the top
 -- bar's inset, and the bar is drawn at its UIScale.
 local scaleObj=self.topBar:FindFirstChild('CardScale')
 local sc=(scaleObj and scaleObj:IsA('UIScale') and scaleObj.Scale>0) and scaleObj.Scale or 1
 local inset=game:GetService('GuiService'):GetGuiInset()
 local origin=self.cargo.AbsolutePosition+inset
 -- Later bonuses stand after earlier ones still coming in.
 local cursor=front
 local done={}
 for i,b in ipairs(list) do
  local age=now-b.at
  local w=b.units*per
  -- Before it is the rock's, it stands after the rock; then over its end.
  local x0
  if b.released then x0=b.x0 or (front-w) else x0=cursor;cursor+=w end
  b.x0=x0
  local color=BONUS_TIER[b.tier] or BONUS_TIER[1]
  local a=math.floor(math.clamp(x0,0,barW)+.5)
  local full=math.max(0,math.floor(math.clamp(x0+w,0,barW)+.5)-a)
  if not b.box then
   local box=frame(self.cargo,'Bonus',color);box.ZIndex=z;box.ClipsDescendants=true;box.Visible=false
   local front_=frame(box,'Front',V.white);front_.ZIndex=z+1;front_.AnchorPoint=Vector2.new(1,0)
   local chip=text(self.cargo,'BonusGain',0,0,140,40,30,color)
   chip.FontFace=COUNT_FACE;chip.TextXAlignment=Enum.TextXAlignment.Center;chip.AnchorPoint=Vector2.new(.5,.5)
   chip.Text='+'..tostring(b.units);chip.ZIndex=z+4;chip.TextStrokeTransparency=1
   local stroke=ink(chip,3);stroke.Thickness=3;stroke.Transparency=0
   local pop=Instance.new('UIScale');pop.Scale=0;pop.Parent=chip
   b.box,b.front,b.chip,b.chipStroke,b.chipScale=box,front_,chip,stroke,pop
   -- The chip's path in the bar's pixels: from over your head (or, with no
   -- view of you, from under the bar) to the middle of the place it fills.
   local tx,ty=a+full*.5,Y+barH*.5
   local fx,fy
   if b.from and not reduced then fx,fy=(b.from.X-origin.X)/sc,(b.from.Y-origin.Y)/sc
   else fx,fy=tx,Y+barH+70 end
   b.p0=Vector2.new(fx,fy);b.p2=Vector2.new(tx,ty)
  end
  -- The chip: pops up and rises a little, then sweeps up on a curve (up
  -- first, then over) into its place, shrinking and fading as it lands.
  local chipOn=age<BONUS_ARRIVE+.05 and not limitless
  b.chip.Visible=chipOn
  if chipOn then
   local p0,p2=b.p0,b.p2
   p2=Vector2.new(a+full*.5,Y+barH*.5) -- (its place may slide while it flies)
   local risen=p0-Vector2.new(0,28)
   local pos,scale,fade
   if age<BONUS_RISE then
    local u=age/BONUS_RISE
    pos=p0:Lerp(risen,easeOut(u));scale=reduced and 1 or backOut(u);fade=0
   else
    local u=math.clamp((age-BONUS_RISE)/BONUS_FLY,0,1)
    local e=u<.5 and 4*u^3 or 1-(-2*u+2)^3/2
    local ctrl=Vector2.new(risen.X,p2.Y+(risen.Y-p2.Y)*.12)
    pos=risen:Lerp(ctrl,e):Lerp(ctrl:Lerp(p2,e),e)
    scale=1-.45*e;fade=math.clamp((u-.8)/.2,0,1)
    -- A few squares trailing it.
    if not reduced and math.random()<dt*36 then
     spark(pos.X+(math.random()-.5)*14,pos.Y+(math.random()-.5)*10,math.random()<.3 and V.white or color,
      (math.random()-.5)*30,(math.random()-.5)*30,3+math.random()*3,.3+math.random()*.2)
    end
   end
   b.chip.Position=UDim2.fromOffset(math.floor(pos.X+.5),math.floor(pos.Y+.5))
   b.chipScale.Scale=math.max(0,scale)
   b.chip.TextTransparency=fade;b.chipStroke.Transparency=fade
  end
  -- Landed: a small puff of squares off its place.
  if age>=BONUS_ARRIVE and not b.landed then
   b.landed=true
   if not reduced and not limitless then
    for k=1,10 do
     spark(a+math.random()*math.max(4,full),Y+barH*(.3+.4*math.random()),k%3==0 and V.white or color,
      (math.random()-.5)*90,-(50+math.random()*90),4+math.random()*5,.35+math.random()*.3)
    end
   end
  end
  -- Its place pours in from the left behind a white front, then cools.
  local fill=math.clamp((age-BONUS_ARRIVE)/BONUS_FILL,0,1)
  local cool=math.clamp((age-BONUS_ARRIVE-BONUS_FILL)/BONUS_COOL,0,1)
  local fw=math.floor(full*(reduced and (fill>0 and 1 or 0) or easeOut(fill))+.5)
  b.box.Visible=not limitless and fw>0
  b.box.Position=UDim2.fromOffset(a,Y);b.box.Size=UDim2.fromOffset(math.max(1,fw),barH)
  b.box.BackgroundColor3=color:Lerp(rock,smooth(cool))
  b.box.BackgroundTransparency=smooth(math.clamp((cool-.6)/.4,0,1))
  b.front.Visible=fill<1 and fw>0
  b.front.Position=UDim2.new(1,0,0,0);b.front.Size=UDim2.fromOffset(math.min(4,fw),barH)
  if age>=BONUS_ARRIVE+BONUS_FILL+BONUS_COOL then table.insert(done,i) end
 end
 for k=#done,1,-1 do
  local b=list[done[k]]
  if b.box then b.box:Destroy() end
  if b.chip then b.chip:Destroy() end
  table.remove(list,done[k])
 end
 for _,sp in ipairs(sparks) do
  if sp.life>0 then
   sp.age+=dt
   if sp.age>=sp.life then sp.life=0;sp.f.Visible=false
   else
    local u=sp.age/sp.life
    sp.x+=sp.vx*dt;sp.y+=sp.vy*dt;sp.vx*=1-dt*3;sp.vy*=1-dt*2;sp.rot+=sp.spin*dt
    local size=math.max(1,math.floor(sp.size*(1-u)+.5))
    sp.f.Visible=true
    sp.f.Position=UDim2.fromOffset(math.floor(sp.x+.5),math.floor(sp.y+.5))
    sp.f.Size=UDim2.fromOffset(size,size);sp.f.Rotation=sp.rot
    sp.f.BackgroundTransparency=u*u
   end
  end
 end
end
-- The full bag's sparkles: a few small four-point stars (two thin crossed
-- bars) that pop up at random places on the rock, twinkle and fade.
function HUD:stepSparkles(on: boolean,x: number,y: number,w: number,h: number,now: number,dt: number)
 local list=self.sparkles
 if not list then
  list={}
  for i=1,7 do
   local holder=frame(self.cargo,'Sparkle',V.white);holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
   holder.Size=UDim2.fromOffset(14,14);holder.ZIndex=self.cargo.ZIndex+5
   -- Angular (owner, Nov 29 later: "the glints should be angular"): a
   -- diamond with a smaller bright diamond in it.
   local a=frame(holder,'A',V.white);a.AnchorPoint=Vector2.new(.5,.5);a.Position=UDim2.fromScale(.5,.5);a.Size=UDim2.fromScale(.72,.72);a.Rotation=45
   local b=frame(holder,'B',V.white);b.AnchorPoint=Vector2.new(.5,.5);b.Position=UDim2.fromScale(.5,.5);b.Size=UDim2.fromScale(.34,.34);b.Rotation=45;b.ZIndex=a.ZIndex+1
   local scale=Instance.new('UIScale');scale.Scale=0;scale.Parent=holder
   list[i]={holder=holder,parts={a,b},scale=scale,at=-10,len=.6}
  end
  self.sparkles=list
 end
 -- (Owner, Nov 29 later: "glints shoudl never abruplty start or stop,
 -- they should just fade either way". The whole twinkle fades in and out
 -- over about half a second: fewer, smaller, fainter glints as it goes.)
 self.sparkleK=(self.sparkleK or 0)+((on and 1 or 0)-(self.sparkleK or 0))*math.min(1,dt*2.2)
 local k=self.sparkleK
 for i,sp in ipairs(list) do
  local age=now-sp.at
  if age>=sp.len then
   if k>.02 and w>8 and math.random()<dt*2.2*k then
    sp.at=now;sp.len=.45+math.random()*.4;age=0
    sp.holder.Position=UDim2.fromOffset(x+4+math.random()*(w-8),y+4+math.random()*(h-8))
    sp.holder.Rotation=0
    local gold=math.random()<.45
    sp.parts[1].BackgroundColor3=gold and Color3.fromRGB(255,206,90) or Color3.fromRGB(255,236,190)
    sp.parts[2].BackgroundColor3=V.white
   end
  end
  local u=math.clamp(age/sp.len,0,1)
  local live=age<sp.len
  sp.holder.Visible=live
  if live then
   sp.scale.Scale=math.sin(u*math.pi)*(.7+.5*((i%3)/2))*(.4+.6*k)
   for _,part in ipairs(sp.parts) do part.BackgroundTransparency=1-k end
  end
 end
end
-- The Drones list: a heading per shell (Mining for the crew), then a row
-- per drone: its battery (a small bar, red when low, pulsing green while it
-- naps and charges), what it holds (a vacuumer's rock toward a cell, a
-- seller's cell, a research drone's meal and copy, a charger's sleeper) and
-- a word for what it is doing. Rebuilt at the layout's 5 Hz.
local DRONE_GROUPS={{key='Mining',name='Mining'},{key='Vacuum',name='Vacuum'},{key='Seller',name='Seller'},
 {key='Research',name='Research'},{key='Charger',name='Charger'},{key='Bare',name='No shell'}}
-- (Owner, Nov 29 later: "WAY too much info. there should be no text per
-- drone. also if a drone has two bars they should be stacked. also green
-- red is reserved for battery, use other colors for other bars"; "make the
-- text outlines on the drone panel thing less jarring".) Each drone is a
-- small tile: its battery bar (green, red when low), and under it, if it
-- holds something, a bar in its shell's own colour. Tiles sit in rows under
-- their shell's heading; no words per drone.
local TITLE_H=22
-- (Owner, Nov 30: "give the drone info bar numbers next to relevant bars
-- (no outline and small) make sure if there are multiuple drones than the
-- drone bars are vertically stacked".) One drone under another; each bar
-- with a small plain number after it.
-- A shell's row: its name (and count) on the left, its bars after.
local ROW_NAME_W,ROW_H,ROW_GAP=84,20,6
-- Room between a shell's name and its bars.
local NAME_GAP=10
local nameWidths={}
local function nameWidth(s: string,size: number?): number
 local key=s..'|'..tostring(size or 13)
 local w=nameWidths[key]
 if not w then
  w=math.ceil(game:GetService('TextService'):GetTextSize(s,size or 13,Enum.Font.BuilderSansBold,Vector2.new(1000,100)).X)
  nameWidths[key]=w
 end
 return w
end
local NUM_FONT=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
local GO_TOP,GO_BOTTOM=Color3.fromRGB(150,255,170),Color3.fromRGB(40,200,104)
local LOW_TOP,LOW_BOTTOM=Color3.fromRGB(255,150,140),Color3.fromRGB(232,46,70)
HUD.STORE_WORD={Vacuum='rock held ',Seller='selling ',Research='next item ',Charger='charge to give '}
local STORE={Vacuum=Color3.fromRGB(76,182,255),Seller=Color3.fromRGB(178,124,255),Research=Color3.fromRGB(255,196,40),Charger=Color3.fromRGB(110,232,232)}
-- (Owner, Nov 30 later: "rework the drone diagonistics thing. its really
-- ugly".) A shell's battery is five small squares, lit green from the left
-- (red when low, breathing while one naps), like a phone's bars; what the
-- shell holds is one thin line in its colour under them. One line of small
-- plain numbers after the squares: the charge, then the hold in its colour.
local PIPS,PIP,PIP_GAP,LINE_GAP,LINE_H=5,10,2,3,3
local PIPS_W=PIPS*PIP+(PIPS-1)*PIP_GAP
local DRONE_NAME=17
local function pipRow(parent: Instance): {any}
 local pips={}
 for k=1,PIPS do
  local t=frame(parent,'Pip',V.ink);t.BackgroundTransparency=.55
  t.Size=UDim2.fromOffset(PIP,PIP);t.Position=UDim2.fromOffset((k-1)*(PIP+PIP_GAP),0);round(t,3)
  local f=frame(t,'Fill',V.white);f.Size=UDim2.fromScale(0,1)
  local g=Instance.new('UIGradient');g.Rotation=90;g.Parent=f
  pips[k]={track=t,fill=f,gradient=g}
 end
 return pips
end
local function smallNumber(parent: Instance,name: string): TextLabel
 local n=Instance.new('TextLabel');n.Name=name;n.BackgroundTransparency=1
 n.Size=UDim2.fromOffset(44,PIP);n.TextSize=15;n.FontFace=NUM_FONT;n.TextColor3=TI.ink
 -- (Owner, Dec 1: "make hud readible". Since Dec 7 later they are dark on
 -- the list's glass card, no edge.)
 n.TextXAlignment=Enum.TextXAlignment.Left;n.TextYAlignment=Enum.TextYAlignment.Center;n.Text=''
 n.ZIndex=(parent:IsA('GuiObject') and parent.ZIndex or 1)+1;n.Parent=parent
 return n
end
function HUD:updateDrones(world: Instance,width: number): number
 local me=Players.LocalPlayer
 local groups={}
 for _,g in ipairs(DRONE_GROUPS) do groups[g.key]={} end
 local crew=world:FindFirstChild('Drones')
 if crew then
  for _,d in crew:GetChildren() do
   if d:GetAttribute('Owner')==me.UserId then
    local cap=tonumber(d:GetAttribute('MaxBattery')) or 0
    table.insert(groups.Mining,{id=tostring(d:GetAttribute('DroneId') or d.Name),state=d:GetAttribute('State') or 'Follow',
     battery=cap>0 and math.clamp((tonumber(d:GetAttribute('Battery')) or 0)/cap,0,1) or nil})
   end
  end
 end
 local helpers=self.helperFolder
 if not helpers or not helpers.Parent then
  local net=game:GetService('ReplicatedStorage'):FindFirstChild('MiningAway')
  helpers=net and net:FindFirstChild('Helpers');self.helperFolder=helpers
 end
 local capacity=tonumber(me:GetAttribute('BackpackCapacity')) or 0
 local cell=capacity>0 and capacity<1e8 and math.ceil(capacity/5) or 0
 if helpers then
  for _,conf in ipairs(helpers:GetChildren()) do
   if conf:GetAttribute('Owner')==me.UserId then
    local kind=conf:GetAttribute('Kind') or 'Bare'
    local list=groups[kind] or groups.Bare
    local state=conf:GetAttribute('State') or 'Follow'
    local store,num=nil,nil
    if kind=='Vacuum' then
     local load=tonumber(conf:GetAttribute('Load')) or 0
     store=cell>0 and math.clamp(load/cell,0,1) or 0
     num=string.format('%d/%d',math.floor(load),cell)
    elseif kind=='Seller' then
     local held=tonumber(conf:GetAttribute('Cell')) or 0
     store=held>0 and 1 or (state=='Pull' and (tonumber(conf:GetAttribute('Progress')) or 0)) or 0
     num=held>0 and tostring(math.floor(held)) or state=='Pull' and string.format('%d%%',math.floor(store*100)) or '0'
    elseif kind=='Research' then
     local items=Shops and Shops.Items
     local total=items and items.researchTime and items.researchTime(conf:GetAttribute('Source')) or items and items.RESEARCH or 30
     local research=tonumber(conf:GetAttribute('Research')) or 0
     store=state=='Take' and (tonumber(conf:GetAttribute('Progress')) or 0) or research
     num=state=='Take' and string.format('%ds',math.ceil((1-store)*1.3)) or state=='Study' and string.format('%ds',math.max(1,math.ceil((1-research)*total-.05)))
      or state=='Ready' and '0s' or nil
    elseif kind=='Charger' then
     store=tonumber(conf:GetAttribute('Charge')) or 0
     num=string.format('%d%%',math.floor(store*100))
    end
    table.insert(list,{id=conf.Name,state=state,battery=math.clamp(tonumber(conf:GetAttribute('Battery')) or 1,0,1),store=store,storeColor=STORE[kind],num=num})
   end
  end
 end
 -- (Owner, Nov 30: "make the drone summary screen much less complicated
 -- and take up less the screen. ad an arrow to dismiss or bring it out".)
 -- One row per shell: its name and count, one battery bar (the group's
 -- average; red if any of them is low, pulsing while one naps) and, for a
 -- shell that holds something, one thin bar in its colour under it. The
 -- arrow by the title folds the rows away and brings them back.
 local y=TITLE_H
 local rows,total,nameW=0,0,0
 local clock=os.clock()
 local open=not self.dronesFolded
 for _,g in ipairs(DRONE_GROUPS) do
  local list=groups[g.key]
  total+=#list
  if #list>0 then
   rows+=1
   local row=self.droneRows[rows]
   if not row then
    local f=frame(self.droneSheet,'Shell',V.ink);f.BackgroundTransparency=1
    local name=text(f,'Name',0,0,ROW_NAME_W,ROW_H,DRONE_NAME,TI.ink);name.FontFace=HEAVY;name.TextTruncate=Enum.TextTruncate.None
    local count=text(f,'Count',0,0,30,ROW_H,14,TI.ink);count.FontFace=NUM_FONT
    local bar=frame(f,'Bars',V.ink);bar.BackgroundTransparency=1
    local pips=pipRow(bar)
    local line=frame(bar,'Hold',V.ink);line.BackgroundTransparency=.55
    line.Position=UDim2.fromOffset(0,PIP+LINE_GAP);line.Size=UDim2.fromOffset(PIPS_W,LINE_H);round(line)
    local lineFill=frame(line,'Fill',V.white);lineFill.Size=UDim2.fromScale(0,1);round(lineFill)
    local lineG=Instance.new('UIGradient');lineG.Parent=lineFill
    local battN=smallNumber(bar,'Charge');battN.Position=UDim2.fromOffset(PIPS_W+6,0)
    local storeN=smallNumber(bar,'HoldNumber')
    row={frame=f,name=name,count=count,bars=bar,pips=pips,line=line,lineFill=lineFill,lineG=lineG,battN=battN,storeN=storeN}
    -- A press says what the two numbers are, in place, for a few seconds
    -- (blind playtest, Dec 4: the percentage and the thin bar were never
    -- named; a press describes, nothing is added to the resting list).
    local hit=Instance.new('TextButton');hit.Name='Describe';hit.BackgroundTransparency=1;hit.Text='';hit.AutoButtonColor=false
    hit.Size=UDim2.fromScale(1,1);hit.ZIndex=f.ZIndex+3;hit.Parent=f
    hit.Activated:Connect(function() row.describeUntil=os.clock()+4 end)
    self.droneRows[rows]=row
   end
   local battery,low,charging,store,stored,num=0,false,false,0,0,nil
   for _,d in ipairs(list) do
    local level=d.battery or 0
    battery+=level
    local napping=d.state=='Sleep' or d.state=='Charging'
    charging=charging or napping
    low=low or (level<=.25 and not napping)
    if d.store then store+=math.clamp(d.store,0,1);stored+=1 end
    if #list==1 then num=d.num end
   end
   battery/=#list
   local hasStore=stored>0
   local h=hasStore and PIP+LINE_GAP+LINE_H or PIP
   local rowH=ROW_H
   row.frame.Visible=true;row.frame.Position=UDim2.fromOffset(0,y);row.frame.Size=UDim2.fromOffset(WIDTH,rowH)
   row.name.Text=g.name
   local nw=nameWidth(g.name,DRONE_NAME)
   row.name.Size=UDim2.fromOffset(nw+4,rowH)
   row.count.Visible=#list>1;row.count.Text='\u{00D7}'..#list
   row.count.Position=UDim2.fromOffset(nw+4,1)
   nameW=math.max(nameW,nw+(#list>1 and 4+nameWidth(row.count.Text,14) or 0))
   row.barY=math.floor((rowH-h)/2+.5)
   row.bars.Size=UDim2.fromOffset(PIPS_W+100,h)
   local pulse=charging and (.5+.5*math.sin(clock*4)) or 0
   local top,bottom=GO_TOP:Lerp(V.white,pulse*.5),GO_BOTTOM
   if low then top,bottom=LOW_TOP,LOW_BOTTOM end
   local seq=ColorSequence.new(top,bottom)
   for k,pip in ipairs(row.pips) do
    local fill=math.clamp(battery*PIPS-(k-1),0,1)
    pip.fill.Size=UDim2.fromScale(fill,1)
    pip.gradient.Color=seq
   end
   local says=clock<(row.describeUntil or 0)
   row.battN.Text=(says and 'battery ' or '')..string.format('%d%%',math.floor(battery*100+.5))
   row.battN.TextColor3=low and TI.strain or TI.ink
   row.line.Visible=hasStore
   row.storeN.Visible=hasStore and num~=nil
   row.storeN.Text=(says and num and HUD.STORE_WORD[g.key] or '')..(num or '')
   if hasStore then
    local c=STORE[g.key] or V.white
    row.lineFill.Size=UDim2.fromScale(math.clamp(store/stored,0,1),1)
    row.lineG.Color=ColorSequence.new(c:Lerp(V.white,.35),c)
    row.storeN.TextColor3=c:Lerp(TI.ink,.45)
    row.storeN.Position=UDim2.fromOffset(PIPS_W+6+nameWidth(row.battN.Text,15)+8,0)
   end
   row.numW=PIPS_W+6+nameWidth(row.battN.Text,15)+(row.storeN.Visible and 8+nameWidth(row.storeN.Text,15) or 0)
   y+=rowH+ROW_GAP
  end
 end
 for i=rows+1,#self.droneRows do self.droneRows[i].frame.Visible=false end
 if self.droneToggle then
  local t=open and '\u{25C0}' or '\u{25B6}'
  if self.droneToggle.Text~=t then self.droneToggle.Text=t end
 end
 -- (Owner, Nov 30 later: "remove the space between the text and the
 -- bars".) The bars start just after the longest name, in one column.
 local barsW=0
 for i=1,rows do
  local row=self.droneRows[i]
  row.bars.Position=UDim2.fromOffset(nameW+NAME_GAP,row.barY or 0)
  barsW=math.max(barsW,row.numW or PIPS_W)
 end
 -- The glass card: just round the title and the rows, a little padding.
 if self.droneGlass then
  local glass=self.droneGlass
  glass.Visible=rows>0
  glass.Position=UDim2.fromOffset(-8,-4)
  glass.Size=UDim2.fromOffset(math.max(nameWidth('Drones',17)+4,nameW+NAME_GAP+barsW)+16,y-ROW_GAP+8)
 end
 -- Folded away (the sheet all the way off): only the arrow's line is kept.
 if total>0 and not open and (self.droneSlide or 0)>.98 then return 0 end
 return total>0 and y or 0
end
function HUD:update(view: Vector2, world: Instance, fighting: boolean)
 local r=self.refs;local w=view.X
 -- (Owner, Dec 1: "make hud readible ESPECIALLY on mobile"; "the backpack
 -- ui thing should be centered and smaller on phone".) The card and the bag
 -- bar fit the screen: full size on a monitor, the card down to 1x and the
 -- bar smaller still on a phone, so both clear the touch controls.
 local fit=math.min(w/1100,view.Y/640)
 self.uiScale=CARD_SCALE*math.clamp(fit,.8,1)
 -- (Owner, Dec 10: "optimize all ui for phone". On a phone the two columns
 -- of squares ran down onto the thumbstick and the jump button, and the
 -- lists under them opened off the screen. Each column is fitted to the
 -- room above the touch controls (leftFit, rightFit, found below when the
 -- squares are counted; a square is never under 44 px), and where there is
 -- no room under a column its list opens beside it.)
 self.baseScale=self.uiScale
 -- (Owner, Dec 10, of the first phone pictures: "why is it all unaligned,
 -- tiny, ugly, just randomly placed". The left squares were 47 px and the
 -- right 72; the cash tag stood 9 px left of the squares under it; the bar
 -- ran under the right column or shrank to .62; the hint line stood beside
 -- the column at no place in particular. Now both columns are ONE size
 -- (colFit: the tighter column decides), the cash starts on the squares'
 -- edge, both columns stand 20 px in from their edges, the bar is 44% of a
 -- short screen's width, and the hint line is at the foot, centred.)
 if self.colFit then self.uiScale=math.min(self.uiScale,self.colFit) end
 -- (Owner, Dec 8: "get the old large backback bar back". The fit shrank the
 -- bar on any window under 1100 x 640, as small as .62, and a Studio play
 -- window with its panels open always is one. Now the bar is full size on
 -- every screen with a keyboard and only a touch screen, a phone, fits it.)
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 self.barScale=view.Y<440 and math.clamp(.44*w/BAR_WIDTH,.75,CARD_SCALE) or CARD_SCALE*(touch and math.clamp(fit,.62,1) or 1)
 -- On a short screen (a phone on its side) the drone list starts folded to
 -- its arrow, so the card stays above the thumbstick; the arrow opens it.
 -- (Owner, Dec 3: the side lists are "too obsstructive and TOO much": it
 -- starts folded on every screen; the HUD's drone square shows them all.)
 if self.dronesFolded==nil then self.dronesFolded=true end
 for _,o in {self.topBar,r.resources} do
  local sc=o:FindFirstChild('CardScale')
  if sc then local want=o==self.topBar and self.barScale or self.uiScale;if sc.Scale~=want then sc.Scale=want end end
 end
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
 local width=WIDTH;local rowHeight=32;local moneyHeight=48;local shown=0
 local now=os.clock();local resources=p and p.run and p.run.resources or {}
 local saleOffset,saleVisible=self:pendingSaleBalances(p,now)
 local mouse=UIS:GetMouseLocation()-game:GetService('GuiService'):GetGuiInset()
 local at=r.resources.AbsolutePosition;local hover=mouse.X>=at.X and mouse.X<=at.X+width*self.uiScale and mouse.Y>=at.Y and mouse.Y<=at.Y+180*self.uiScale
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
    entry.value.TextColor3=TI.ink:Lerp(TI.go,pulse*.8)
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
 -- (The Power row gave way to the Drones list, which shows each battery.)
 local batteryVisible=false and activity.maxBattery>0 and not Players.LocalPlayer:GetAttribute('MA_InSquareField')
  and not Players.LocalPlayer:GetAttribute('MA_Digging')
  and (activity.battery<activity.maxBattery*.995 or activity.charging>0 or activity.docking>0)
 local growth=p and p.prestigePreview
 -- Barebones to start (owner, Nov 25): the drone goal shows once you have
 -- sold something; before that the card is only cash and the backpack.
 local sold=p and p.run and ((p.run.quartzEarnings or 0)>0 or (growth and (growth.earnings or 0)>0))
 -- (Not during the join tutorial: its "Next drone" is prestige progress, and
 -- beside "Buy your first Mining Drone · $10" it read as the same drone.)
 -- (The money-to-next-drone row is gone: owner, Nov 29 later.)
 local growthVisible=false and growth~=nil and sold==true
 local cargoHeight=self:updateBackpack(p,Players.LocalPlayer,world,now,BAR_WIDTH,fighting)
 -- (Owner, Nov 30: the bar heads the card; the count, then cash, under it.)
 local top=0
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
 local cashY=0
 for _,entry in ipairs(self.wallets) do if entry.key=='Money' then entry.tile.Position=UDim2.fromOffset(0,cashY) end end
 local afterCargo=cashY+(shown>0 and moneyHeight+4 or 0)
 -- (No Depth row either, owner Nov 26.)
 local depthLayer=nil
 local depthVisible=false
 local fixed=afterCargo+((batteryVisible and 1 or 0)+(growthVisible and 1 or 0)+(depthVisible and 1 or 0))*rowHeight
 if self.menu then
  local calls=self.menuCalls
  local tester=calls~=nil and calls.tester~=nil and calls.tester()==true
  local n,nR,nT=0,0,0
  -- (Owner, Dec 3: the intro opens the game one piece at a time; "then the
  -- inventory button appears with a long animation".) While MA_Tutorial is
  -- a step, BAY, DRONES and ORDERS are not there; when it ends, BAY comes in
  -- (HUD:revealBay) and the other two follow once it has landed.
  local step=Players.LocalPlayer:GetAttribute('MA_Tutorial')
  local intro=type(step)=='number'
  if intro then self.introSeen=true
  elseif self.introSeen then self.introSeen=nil;self.revealing='bay';task.spawn(function() self:revealSquare('bay','BAY') end) end
  -- (Owner, Dec 9: "make the game unlock complexity like beeswarm. dont just
  -- make it throw you 5 systems at once".) After the intro ORDERS, DAILY and
  -- DECOR each wait for their rung of the ladder (MA_Opened, Server
  -- scene.OPENS) and come in one at a time with the same reveal as the bay.
  local opened=Players.LocalPlayer:GetAttribute('MA_Opened')
  self.ladderSeen=self.ladderSeen or {}
  for _,k in ipairs(HUD.LADDER) do
   local shut=intro or (type(opened)=='string' and not string.find(','..opened..',',','..k[1]..',',1,true))
   if shut then self.ladderSeen[k[1]]=false
   elseif self.ladderSeen[k[1]]==false and not self.revealing and self.menuBy[k[1]] then
    self.ladderSeen[k[1]]=true;self.revealing=k[1]
    task.spawn(function() self:revealSquare(k[1],k[2]) end)
   end
  end
  for _,e in ipairs(self.menuButtons) do
   local gated=e.key=='bay' or e.key=='drones' or e.key=='orders' or e.key=='daily' or e.key=='decor' or e.key=='shop'
   local waiting=self.ladderSeen[e.key]==false
   local on=((e.key~='tutorial' and e.key~='loadout') or tester) and not (gated and intro) and not waiting and not (self.revealing=='bay' and gated and e.key~='bay')
   -- (SHOP: only once a Robux product is made, Shops.Robux.TIERS.)
   if e.key=='shop' and not (calls and calls.shopOn and calls.shopOn()) then on=false end
   -- (MUSIC waits for the intro's mission to be taken: HUD.INTRO_MUSIC.)
   if e.key=='music' and type(step)=='number' and step<HUD.INTRO_MUSIC then on=false end
   e.button.root.Visible=on
   -- (Playtest, Dec 4: the two testers' buttons pushed ORDERS and its list
   -- down onto the toolbar and off the screen. They stand in a column of
   -- their own, left of the two every player has.)
   local testers=e.key=='tutorial' or e.key=='loadout'
   -- (Blind playtest, Dec 5: the second one, a row down, sat under the
   -- orders' bars. Dec 8: in their own column, menuT, from the bottom up.)
   if on and testers then e.button.root.Position=UDim2.fromOffset(0,nT*80);nT+=1
   elseif on and e.right then e.button.root.Position=UDim2.fromOffset(WIDTH-72,nR*80);nR+=1
   elseif on then e.button.root.Position=UDim2.fromOffset(0,n*80);n+=1 end
  end
  self.menuBy.orders.mark.Visible=self.ordersOpen==true
  self.menuBy.drones.mark.Visible=not self.dronesFolded
  self.menuBy.daily.dot.Visible=calls~=nil and calls.dailyReady~=nil and calls.dailyReady()==true
  self.menuBy.decor.mark.Visible=calls~=nil and calls.decorOn~=nil and calls.decorOn()==true
  -- The testers' column: at the right edge, from the bottom up (above the
  -- jump button on a touch screen).
  self.menuT.Visible=nT>0 and not hidden and Players.LocalPlayer:GetAttribute('MA_TitleUp')~=true
  self.menuT.Size=UDim2.fromOffset(72,math.max(0,nT*80-8))
  local mh=n*80-8
  -- The room each column has: down to the thumbstick or the jump button on
  -- a touch screen, to the screen's foot otherwise. On a short screen the
  -- right column starts up in Roblox's top strip (its right end is empty).
  local foot=touch and 112 or 12
  local inset=game:GetService('GuiService'):GetGuiInset().Y
  local rightY=view.Y<440 and 8-inset or 16
  local base=self.baseScale or self.uiScale or 1
  -- (The left has no drawn control: the thumbstick appears where you
  -- touch. 72 px of room for the thumb, not the jump button's 112; at 112
  -- the squares were 47 px on an iPhone.)
  local footL=touch and 72 or 12
  local fitL=n>0 and (view.Y-8-footL)/(fixed+8+mh+16) or math.huge
  local fitR=nR>0 and (view.Y-rightY-foot)/(nR*80-8) or math.huge
  self.colFit=math.max(44/72,math.min(fitL,fitR))
  local rightScale=math.min(base,self.colFit)
  self.listBesideL=view.Y-8-(fixed+8+mh+16)*self.uiScale<footL+150
  self.listBesideR=view.Y-rightY-(nR*80)*rightScale<foot+150
  self.menuR.Position=UDim2.new(1,-20,0,rightY)
  self.menuTScale.Scale=rightScale
  -- (On a short screen the testers' column, from the bottom up, stood on
  -- the right column: there it stands beside it, from the top down.)
  if view.Y<440 then
   self.menuT.AnchorPoint=Vector2.new(1,0);self.menuT.Position=UDim2.new(1,-20-math.floor(80*rightScale+.5),0,rightY)
  else
   self.menuT.AnchorPoint=Vector2.new(1,1);self.menuT.Position=UDim2.new(1,-16,1,UIS.TouchEnabled and -200 or -40)
  end
  self.testersBeside=view.Y<440 and nT>0
  self.menu.Visible=not hidden
  self.menu.Position=UDim2.fromOffset(0,fixed+8);self.menu.Size=UDim2.fromOffset(width,mh)
  fixed+=mh+10
  if calls and calls.musicOn and self.menuBy.music.extra then self.menuBy.music.extra(calls.musicOn()) end
  -- The right column, and the orders' bars under its last button.
  self.menuR.Visible=not hidden and Players.LocalPlayer:GetAttribute('MA_TitleUp')~=true
  self.menuRScale.Scale=rightScale
  local o=self.orders
  if o then
   if o.root.Parent~=self.menuR then o.host(self.menuR) end
   self.menuBy.orders.dot.Visible=o.ready()>0
   -- (and only while its square is there: the ladder can shut it, Dec 9)
   o.root.Visible=self.ordersOpen==true and self.menuBy.orders.button.root.Visible
   -- (Under the column; beside it, to its left, where there is no room.)
   o.root.Position=self.listBesideR and UDim2.fromOffset(self.testersBeside and -160 or -80,0) or UDim2.fromOffset(0,nR*80)
  end
 end
 do
  local list=self:updateDrones(world,width)
  self.dronePanel.Visible=list>0 and not hidden
  -- (Under the column; beside it, to its right, where there is no room.)
  if self.listBesideL then
   self.dronePanel.Position=UDim2.fromOffset(92,afterCargo+4);self.dronePanel.Size=UDim2.fromOffset(width,list)
   self.listBeside=list>0 and list+10 or 0
  else
   self.dronePanel.Position=UDim2.fromOffset(0,fixed+6);self.dronePanel.Size=UDim2.fromOffset(width,list)
   if list>0 then fixed+=list+6 end
   self.listBeside=nil
  end
 end
 for i,entry in ipairs(extra) do entry.tile.Position=UDim2.fromOffset(0,fixed+(i-1)*rowHeight) end
 local height=fixed+#extra*rowHeight
 local sideY=8 -- Keep the flat list above the mobile movement controls.
 -- One flat soot block on the grid, cash on a bone strip across its top.
 local pad=8
 if not self.cardStyled then
  self.cardStyled=true
  -- (Owner, Nov 29: "make sure that the backpack ui is larger overall".)
  local grow=Instance.new('UIScale');grow.Name='CardScale';grow.Scale=self.uiScale;grow.Parent=r.resources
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
  local statusPad=Instance.new('UIPadding');statusPad.PaddingLeft=UDim.new(0,10);statusPad.Parent=self.selectorStatus
  tag(self,self.selectorStatus)
 end
 self.moneyStrip.Visible=shown>0
 self.moneyStrip.Size=UDim2.fromOffset(width+pad*2,moneyHeight+pad+2)
 -- The card's size and whether it is up are eased every frame (animate).
 -- (Owner, Nov 26: "MOST UI DOEES NOT ANIMATE IN AT SPAWN": the card's
 -- entrance played behind the title screen. It waits for the title now.)
 local up=hidden or Players.LocalPlayer:GetAttribute('MA_TitleUp')==true
 local card=self.card or {want=false,at=os.clock()-1}
 self.card=card
 -- (Owner, Dec 10: the intro starts with "no other ui or anything ... then
 -- the backpack ui appears and it says like mission; fill the backpack".
 -- The bag bar comes with the mission, HUD.INTRO_BAG, and the cash when
 -- there is something to sell, HUD.INTRO_CASH: each on its own time.)
 local introStep=Players.LocalPlayer:GetAttribute('MA_Tutorial')
 introStep=type(introStep)=='number' and introStep or nil
 local cashUp=not up and not (introStep~=nil and introStep<HUD.INTRO_CASH)
 if card.want~=cashUp then card.want=cashUp;card.at=os.clock() end
 local bar=self.bar or {want=false,at=os.clock()-1}
 self.bar=bar
 local barUp=not up and not (introStep~=nil and introStep<HUD.INTRO_BAG)
 if bar.want~=barUp then bar.want=barUp;bar.at=os.clock() end
 card.x=12;card.y=sideY;card.w=width+pad*2;card.h=height+pad*2
 -- The bar stays centred. Only if it would reach down onto the card (a
 -- narrow window that is not short) does it move right just enough to clear it.
 self.barHeight=cargoHeight
 local inset=game:GetService('GuiService'):GetGuiInset().Y
 local barBottom=TOP_Y+cargoHeight*self.barScale
 self.topBarShift=barBottom<=inset+card.y and 0 or math.max(0,math.ceil(card.x+card.w*self.uiScale+8-(w/2-BAR_WIDTH*self.barScale/2)))
 self.cargo.Position=UDim2.fromOffset(0,0);self.cargo.Size=UDim2.fromOffset(BAR_WIDTH,cargoHeight)
 self.topBar.Size=UDim2.fromOffset(BAR_WIDTH,cargoHeight)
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
  self.growthValue.TextColor3=growth.eligible and TI.gold or TI.ink
  self.growthTrack.Size=UDim2.fromOffset(width,4)
  self.growthFill.Size=UDim2.fromScale(growth.eligible and 1 or fraction,1)
  if self.flat and not self.growthLinear then
   self.growthLinear=true;self.growthFill.BackgroundColor3=Color3.new(1,1,1)
   self.flat.linear(self.growthFill,{Color3.fromRGB(176,170,244),Color3.fromRGB(240,160,210)})
  end
 end
 local charge=math.floor(100*activity.battery/math.max(1,activity.maxBattery)+.5)
 self.batteryValue.Text=activity.charging>0 and activity.charging..' charging' or activity.docking>0 and 'Docking' or charge..'%'
 self.batteryValue.TextColor3=activity.charging>0 and TI.go or charge<25 and TI.gold or TI.ink
 -- (Owner, Nov 30 later: "make the 6/300 text sit inside the bar".)
 -- (Anchored at its middle: the count's bounce swells from the centre.)
 r.cargoText.AnchorPoint=Vector2.new(.5,.5);r.cargoText.Position=UDim2.fromOffset(BAR_WIDTH/2,20);r.cargoText.Size=UDim2.fromOffset(BAR_WIDTH,40);r.cargoText.TextSize=24
 r.cargoText.ZIndex=self.cargo.ZIndex+8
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
    or 'Face rock to vacuum it') or 'Dig with the pickaxe')
    -- Off the field with a cell or more in the bag: sell it (it said "Walk
    -- out to dig" while the tutorial said to sell).
    -- (No "Sell at the shop" line: owner, Nov 29 later.)
    or HUD.firstCutHint(self.input,r.starterReachable(),world:GetAttribute('WholeFields')==true)
  end
  -- (Blind playtest, Dec 5: on the station this said "Walk out to dig" while
  -- the intro, in the middle of the screen, said "Jump down the hole". The
  -- intro has the word while it runs.)
  -- (Dec 4 late: so with "Dig with the pickaxe" and "Face rock to vacuum it",
  -- which stayed up under the cash while the intro asked for something else.)
  if (guidance=='Walk out to dig' or guidance=='Dig with the pickaxe' or guidance=='Face rock to vacuum it') and type(Players.LocalPlayer:GetAttribute('MA_Tutorial'))=='number' then guidance=nil end
 end
 -- (And the full bag: the intro's own line says it, with where to go.)
 if guidance=='Bag full  ·  sell' and Players.LocalPlayer:GetAttribute('MA_Tutorial')==4 then guidance=nil end
 -- Prestige ready and nothing else to say, off the field: say so (blind
 -- playtest: the bar read "Next drone · Ready" with no word of where to go;
 -- the hint above only runs in the old crystal run).
 if not guidance and not fighting and growthVisible and growth.eligible and Players.LocalPlayer:GetAttribute('MA_Digging')~=true then
  guidance=nil -- (the Prestige stand left the hub, Nov 29)
 end
 local statusText=guidance or (pinned and type(status)=='string' and selectorText[status]) or nil
 local showRecall=working>0 or delivering>0 or pinned
 local showStatusRow=showRecall or statusText~=nil
 -- (Not while the BAY square makes its entrance: its word landed on the hint.)
 self.dock.Visible=not hidden and (showStatusRow or fighting) and self.revealing~='bay'
 local touch=self.input==Enum.UserInputType.Touch or UIS.TouchEnabled
 local actions=(showStatusRow and 1 or 0)+(fighting and 1 or 0);local buttonHeight=touch and 48 or 44
 local recallWidth=showRecall and (statusText and 84 or width) or 0
 -- Wide enough for the line it carries (deposit and tow lines run long).
 local dockWidth=statusText and math.min(w-24,math.max(width+16,#statusText*9+36)) or width+16
 self.dock.Size=UDim2.fromOffset(dockWidth,actions*buttonHeight)
 -- (Under the card; on a short screen at the foot, centred, between the
 -- thumb and the jump button.)
 if self.listBesideL then
  -- (Centred on what it shows: the button and the words, not the box.)
  local shownW=statusText and ((showRecall and recallWidth+4 or 0)+self.selectorStatus.TextBounds.X+20) or (showRecall and recallWidth or width)
  self.dock.Position=UDim2.fromOffset(math.floor((w-shownW)/2+.5),math.floor(view.Y-actions*buttonHeight-10+.5))
 else
  self.dock.Position=UDim2.fromOffset(12,sideY+math.floor((height+pad*2)*self.uiScale+.5)+2)
 end
 r.recall.Visible=showRecall;r.recall.Position=UDim2.fromOffset(0,0);r.recall.Size=UDim2.fromOffset(recallWidth,buttonHeight)
 r.evade.Visible=fighting;r.evade.Position=UDim2.fromOffset(0,showStatusRow and buttonHeight or 0);r.evade.Size=UDim2.fromOffset(width,buttonHeight)
 self.selectorStatus.Visible=statusText~=nil
 self.selectorStatus.Text=statusText or ''
 -- (Owner, Nov 29: "too many things are highlighted". Gold is for cash and
 -- for the one thing to do now: a full bag. Every other line is white.)
 self.selectorStatus.TextColor3=(guidance=='Bag full  ·  sell' or status=='BagFull') and TI.gold or TI.ink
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

