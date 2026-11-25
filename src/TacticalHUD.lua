--!strict
-- Compact mineral HUD and contextual fleet commands. Presentation only.
local Players = game:GetService('Players')
local UIS = game:GetService('UserInputService')
local RunService = game:GetService('RunService')
local interfaceKit=nil
local HUD = {}
HUD.__index = HUD
local C = {
 panel=Color3.fromRGB(24,29,49), line=Color3.fromRGB(10,15,31),
 text=Color3.fromRGB(245,245,241), muted=Color3.fromRGB(192,197,199),
 blue=Color3.fromRGB(64,200,236), green=Color3.fromRGB(30,153,95),
 red=Color3.fromRGB(218,56,79), track=Color3.fromRGB(46,30,110),
 money=Color3.fromRGB(113,246,146), gold=Color3.fromRGB(255,219,102), violet=Color3.fromRGB(135,58,211),
 card=Color3.fromRGB(12,15,24), coin=Color3.fromRGB(255,206,74), coinEdge=Color3.fromRGB(170,112,20), caption=Color3.fromRGB(150,158,176),
}
-- One type family across the HUD (Builder Sans), heavier for numbers.
-- One kit with the Gear Shop (ShopView): rounded Fredoka body, chunky numbers.
local FONT=Enum.Font.FredokaOne
local FONT_HEAVY=Enum.Font.LuckiestGuy
local function frame(parent: Instance, name: string, color: Color3): Frame
 local f = Instance.new('Frame')
 f.Name=name; f.BackgroundColor3=color; f.BorderSizePixel=0
 f.ZIndex=parent:IsA('GuiObject') and parent.ZIndex+1 or 2; f.Parent=parent
 local c=Instance.new('UICorner'); c.CornerRadius=UDim.new(0,3); c.Parent=f
 return f
end
local function text(parent: Instance, name: string, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
 local t=Instance.new('TextLabel'); t.Name=name; t.Position=UDim2.fromOffset(x,y); t.Size=UDim2.fromOffset(w,h)
 t.BackgroundTransparency=1; t.TextColor3=color; t.TextSize=size; t.Font=FONT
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
  label.BackgroundColor3=C.panel; label.BackgroundTransparency=.12
  label.TextColor3=C.text; label.Font=Enum.Font.SourceSansBold
  label.TextScaled=false; label.TextSize=14; label.TextWrapped=false; label.TextStrokeTransparency=1
  label.BorderSizePixel=0
  for _,v in label:GetChildren() do if v:IsA('UISizeConstraint') or v:IsA('UITextSizeConstraint') or v:IsA('UIPadding') then v:Destroy() end end
  local round=label:FindFirstChildOfClass('UICorner') or Instance.new('UICorner')
  round.CornerRadius=UDim.new(0,8); round.Parent=label
  local stroke=label:FindFirstChildOfClass('UIStroke') or Instance.new('UIStroke')
  stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; stroke.Color=accent; stroke.Transparency=0; stroke.Thickness=1.5; stroke.Parent=label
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
 Hauling='Hauling to Workshop', Gathering='Vacuum gathering',
}
local function compact(value)
 if value>=1e9 then return string.format('%.1fB',value/1e9) elseif value>=1e6 then return string.format('%.1fM',value/1e6) elseif value>=10000 then return string.format('%.1fk',value/1000) end
 return tostring(math.floor(value))
end
function HUD.new(refs: any)
 interfaceKit=refs.interface
 local self: any=setmetatable({refs=refs,input=UIS:GetLastInputType(),wallets={},saleCredits={}},HUD)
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
   name.Visible=false
   local coin=frame(row,'Coin',C.coin);coin.Size=UDim2.fromOffset(20,20);coin.Position=UDim2.fromOffset(0,5)
   coin:FindFirstChildOfClass('UICorner').CornerRadius=UDim.new(1,0)
   local edge=Instance.new('UIStroke');edge.Color=C.coinEdge;edge.Thickness=2;edge.Parent=coin
   local mark=text(coin,'Mark',0,0,20,20,14,Color3.fromRGB(120,74,8));mark.Text='$';mark.Font=FONT_HEAVY;mark.TextXAlignment=Enum.TextXAlignment.Center
   value.Position=UDim2.fromOffset(28,0);value.Size=UDim2.fromOffset(110,30);value.TextSize=26;value.Font=FONT_HEAVY
   value.TextXAlignment=Enum.TextXAlignment.Left;value.TextColor3=C.money;value.Text='0'
   value.TextStrokeColor3=Color3.fromRGB(6,20,12);value.TextStrokeTransparency=.75
   local gain=text(row,'Gain',100,0,80,30,15,C.money);gain.TextXAlignment=Enum.TextXAlignment.Right;gain.Font=FONT_HEAVY;gain.TextTransparency=1
   entry.coin=coin;entry.gain=gain;entry.shown=0;entry.gainAmount=0;entry.gainAt=-10
  end
  self.wallets[i]=entry
 end
 -- The pinned next goal (the cheapest gear upgrade not yet maxed) and how
 -- close the wallet is to it.
 self.goal=frame(refs.resources,'NextGoal',C.panel);plain(self.goal);self.goal.Visible=false
 self.goalName=text(self.goal,'Goal',0,0,120,22,15,C.muted)
 self.goalPrice=text(self.goal,'Price',100,0,80,22,15,C.text);self.goalPrice.TextXAlignment=Enum.TextXAlignment.Right
 self.goalTrack=frame(self.goal,'Track',Color3.fromRGB(46,30,110));self.goalTrack.Position=UDim2.fromOffset(0,23);self.goalTrack.Size=UDim2.fromOffset(180,7)
 self.goalFill=frame(self.goalTrack,'Fill',C.gold);self.goalFill.Size=UDim2.fromScale(0,1)
 for _,f in ipairs({self.goalTrack,self.goalFill}) do local c=f:FindFirstChildOfClass('UICorner');if c then c.CornerRadius=UDim.new(1,0) end end
 self.cargo=frame(refs.resources,'CargoCounter',C.panel);plain(self.cargo)
 local name=text(self.cargo,'Caption',0,0,70,20,13,C.caption);name.Text='BACKPACK'
 -- What the bag would sell for now (marks included): the reason to go sell.
 self.worth=text(self.cargo,'Worth',72,0,70,20,14,C.money);self.worth.Font=FONT_HEAVY
 refs.cargoText.Parent=self.cargo;refs.cargoText.TextColor3=C.text;refs.cargoText.TextWrapped=false;refs.cargoText.Font=FONT_HEAVY
 refs.cargoText.TextXAlignment=Enum.TextXAlignment.Right;refs.cargoText.TextTruncate=Enum.TextTruncate.AtEnd
 refs.cargoTrack.Visible=false
 self.cargoSlots={}
 for i=1,10 do
  local slot=frame(self.cargo,'Capacity'..i,C.track)
  slot.ClipsDescendants=true;slot.BackgroundTransparency=.2
  local fill=frame(slot,'Filled',C.blue)
  fill.Size=UDim2.fromScale(0,1)
  self.cargoSlots[i]={track=slot,fill=fill}
 end
 self.sellGuide=text(self.cargo,'SellGuide',22,34,158,22,16,C.gold)
 self.sellArrow=text(self.cargo,'SellDirection',0,34,18,22,18,C.gold)
 self.sellArrow.Text='▲';self.sellArrow.TextXAlignment=Enum.TextXAlignment.Center
 self.battery=frame(refs.resources,'BatteryCounter',C.panel);plain(self.battery);self.battery.Visible=false
 text(self.battery,'Caption',0,0,78,24,13,C.caption).Text='BATTERY'
 self.batteryValue=text(self.battery,'Charge',78,0,82,24,18,C.text);self.batteryValue.TextXAlignment=Enum.TextXAlignment.Right
 self.growth=frame(refs.resources,'PrestigeProgress',C.panel);plain(self.growth)
 text(self.growth,'Caption',0,0,98,20,13,C.caption).Text='NEXT DRONE'
 self.growthValue=text(self.growth,'Progress',98,0,62,20,15,C.text);self.growthValue.TextXAlignment=Enum.TextXAlignment.Right;self.growthValue.Font=FONT_HEAVY
 self.growthTrack=frame(self.growth,'Track',C.track);self.growthTrack.Position=UDim2.fromOffset(0,19);self.growthTrack.BackgroundTransparency=.2
 self.growthFill=frame(self.growthTrack,'Fill',C.gold);self.growthFill.Size=UDim2.fromScale(0,1)
 -- Dig Cube: how deep you are and which ore that layer holds (deeper pays more).
 self.depth=frame(refs.resources,'DigDepth',C.panel);plain(self.depth);self.depth.Visible=false
 text(self.depth,'Caption',0,0,60,24,13,C.caption).Text='DEPTH'
 self.depthValue=text(self.depth,'Layer',60,0,120,24,15,C.text);self.depthValue.TextXAlignment=Enum.TextXAlignment.Right
 self.dock=frame(refs.root,'CommandDock',C.panel);plain(self.dock)
 self.selectorStatus=text(self.dock,'SelectorStatus',0,0,0,0,16,C.muted)
 self.selectorStatus.Visible=false;self.selectorStatus.TextStrokeTransparency=.45
 for _,button in {refs.recall,refs.evade} do
  button.Parent=self.dock;plain(button);button.Active=true;button.TextSize=16;button.Font=FONT
  button.TextXAlignment=Enum.TextXAlignment.Left;button.TextStrokeTransparency=1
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
  if not reachable then return 'Walk off the hub to dig' end
  if input==Enum.UserInputType.Touch then return 'Tap a rock to send your drones' end
  if input.Name:match('^Gamepad') then return 'Aim at a rock [RB]' end
  return 'Click a rock to send your drones'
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
 local base=full and C.gold or ratio>=.8 and Color3.fromRGB(245,180,90) or C.blue
 -- Segment i shows the unit that fills it: plain rock first, marked ore after.
 local colors={}
 for i=1,10 do
  local unit=math.ceil(i/10*capacity);local seen=0;local color=nil
  for _,group in ipairs(self.bagGroups or {}) do
   seen+=group.units
   if unit<=seen then color=group.color;break end
  end
  colors[i]=color or base
 end
 self.bagTarget={ratio=ratio,colors=colors,limitless=limitless,width=width,capacity=capacity,amount=amount}
 self.refs.cargoText.TextColor3=full and C.gold or C.text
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
  self.sellGuide.Text=distance<=18 and 'At the counter' or (full and 'FULL · sell · ' or 'Sell soon · ')..distance..' studs'
  self.sellGuide.TextColor3=full and C.gold or C.muted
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
  self.sellGuide.Position=UDim2.fromOffset(self.sellArrow.Visible and 22 or 0,34)
  self.sellGuide.Size=UDim2.fromOffset(width-(self.sellArrow.Visible and 22 or 0),22)
 end
 return guide and 58 or 36
end
-- Every frame: the cash rolls toward its balance, a gain floats beside it,
-- and the bag bar eases to its value (fills as rock arrives, drains on a sale).
function HUD:animate(dt)
 local reduced=Players.LocalPlayer:GetAttribute('ReducedMotion')==true
 local now=os.clock()
 for _,entry in ipairs(self.wallets) do
  if not entry.coin or entry.target==nil then continue end
  local goal=entry.target
  if reduced or math.abs(goal-entry.shown)<.5 then entry.shown=goal
  else entry.shown+=(goal-entry.shown)*math.min(1,dt*9);if math.abs(goal-entry.shown)<.5 then entry.shown=goal end end
  local text=compact(entry.shown>=goal-.5 and goal or math.floor(entry.shown))
  if entry.value.Text~=text then entry.value.Text=text end
  local age=now-entry.gainAt
  entry.gain.TextTransparency=entry.gainAmount>0 and math.clamp((age-1.1)/.5,0,1) or 1
  entry.gain.Position=UDim2.fromOffset(100,reduced and 0 or math.floor(-6*math.clamp(age/1.6,0,1)+.5))
  local pulse=1-math.clamp((now-(entry.pulseAt or -10))/(entry.pulseDuration or .28),0,1)
  entry.coin.Size=UDim2.fromOffset(20+math.floor(4*pulse+.5),20+math.floor(4*pulse+.5))
  entry.coin.Position=UDim2.fromOffset(-math.floor(2*pulse+.5),5-math.floor(2*pulse+.5))
 end
 local t=self.bagTarget
 if not t then return end
 local shownRatio=self.bagShown or t.ratio
 shownRatio+=(t.ratio-shownRatio)*math.min(1,dt*(t.ratio<shownRatio and 9 or 14))
 if math.abs(t.ratio-shownRatio)<.002 or reduced then shownRatio=t.ratio end
 self.bagShown=shownRatio
 local lowFlash=Players.LocalPlayer:GetAttribute('ReducedFlashing')==true
 local glow=not lowFlash and math.clamp(1-(now-(self.bagPickupAt or -10))/.65,0,1) or 0
 local fullPulse=(t.amount>=t.capacity and not lowFlash) and (.5+.5*math.sin(now*6)) or 0
 local segmentWidth=(t.width-3*9)/10
 for i,slot in ipairs(self.cargoSlots) do
  slot.track.Visible=not t.limitless
  slot.track.Position=UDim2.fromOffset((i-1)*(segmentWidth+3),23)
  slot.track.Size=UDim2.fromOffset(segmentWidth,8)
  slot.fill.Size=UDim2.fromScale(math.clamp(shownRatio*10-(i-1),0,1),1)
  local newFill=i>math.floor((self.bagBefore or t.amount)/t.capacity*10)
  slot.fill.BackgroundColor3=t.colors[i]:Lerp(C.text,math.max(newFill and glow*.8 or 0,fullPulse*.25))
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
 local width=180;local rowHeight=24;local moneyHeight=32;local shown=0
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
     entry.gain.Text='+'..compact(entry.gainAmount)
    end
    if not entry.started and p then entry.started=true;entry.shown=balance end
    entry.target=balance
    entry.tile.Size=UDim2.fromOffset(width,moneyHeight);entry.tile.Position=UDim2.fromOffset(0,0);shown+=1
    entry.value.TextColor3=C.money:Lerp(Color3.fromRGB(226,255,232),pulse*.8)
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
 local growthVisible=growth~=nil and type(growth.saleRequired)=='number' and sold==true
 local cargoHeight=self:updateBackpack(p,Players.LocalPlayer,world,now,width,fighting)
 local top=shown>0 and moneyHeight+2 or 0
 local goal=r.nextGoal and r.nextGoal() or nil
 local goalHeight=goal and 36 or 0
 self.goal.Visible=goal~=nil
 if goal then
  local have=wallet.Quartz or 0
  self.goal.Position=UDim2.fromOffset(0,top+1);self.goal.Size=UDim2.fromOffset(width,32)
  local ready=have>=goal.price
  self.goalName.Text=(ready and 'Buy: ' or 'Next: ')..goal.title
  self.goalName.TextColor3=ready and C.gold or C.muted
  self.goalPrice.Text='$'..compact(goal.price)
  self.goalTrack.Size=UDim2.fromOffset(width,7)
  local fraction=math.clamp(have/math.max(1,goal.price),0,1)
  self.goalFill.Size=UDim2.fromScale(fraction,1)
  self.goalFill.BackgroundColor3=ready and C.gold or goal.color
 end
 local afterCargo=top+goalHeight+cargoHeight
 local depthLayer=digging and Players.LocalPlayer:GetAttribute('MA_DigLayer') or nil
 local depthVisible=type(depthLayer)=='number'
 local fixed=afterCargo+((batteryVisible and 1 or 0)+(growthVisible and 1 or 0)+(depthVisible and 1 or 0))*rowHeight
 for i,entry in ipairs(extra) do entry.tile.Position=UDim2.fromOffset(0,fixed+(i-1)*rowHeight) end
 local height=fixed+#extra*rowHeight
 local sideY=8 -- Keep the flat list above the mobile movement controls.
 -- One framed card, clear of Roblox's own buttons, instead of bare text over the world.
 local pad=8
 if not self.cardStyled then
  self.cardStyled=true
  r.resources.BackgroundColor3=C.card;r.resources.BackgroundTransparency=.24;r.resources.BorderSizePixel=0
  local corner=r.resources:FindFirstChildOfClass('UICorner') or Instance.new('UICorner');corner.CornerRadius=UDim.new(0,12);corner.Parent=r.resources
  local padding=Instance.new('UIPadding');padding.PaddingLeft=UDim.new(0,pad+2);padding.PaddingRight=UDim.new(0,pad+2)
  padding.PaddingTop=UDim.new(0,pad*.75);padding.PaddingBottom=UDim.new(0,pad*.5);padding.Parent=r.resources
  local stroke=r.resources:FindFirstChildOfClass('UIStroke')
  if not stroke then stroke=Instance.new('UIStroke');stroke.Parent=r.resources end
  stroke.Enabled=true;stroke.Color=Color3.fromRGB(255,255,255);stroke.Transparency=.9;stroke.Thickness=1;stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  self.selectorStatus.BackgroundColor3=C.card;self.selectorStatus.BackgroundTransparency=.24
  if r.skin then r.skin(r.resources,16,.12);r.skin(self.selectorStatus,12,.12) end
  local statusCorner=Instance.new('UICorner');statusCorner.CornerRadius=UDim.new(0,8);statusCorner.Parent=self.selectorStatus
  local statusPad=Instance.new('UIPadding');statusPad.PaddingLeft=UDim.new(0,8);statusPad.Parent=self.selectorStatus
 end
 r.resources.Position=UDim2.fromOffset(12,sideY);r.resources.Size=UDim2.fromOffset(width+pad*2+4,height+pad*1.25);r.resources.Visible=not hidden
 self.cargo.Position=UDim2.fromOffset(0,top+goalHeight);self.cargo.Size=UDim2.fromOffset(width,cargoHeight)
 self.battery.Visible=batteryVisible
 self.battery.Position=UDim2.fromOffset(0,afterCargo);self.battery.Size=UDim2.fromOffset(width,rowHeight)
 self.growth.Visible=growthVisible
 self.growth.Position=UDim2.fromOffset(0,afterCargo+(batteryVisible and 1 or 0)*rowHeight);self.growth.Size=UDim2.fromOffset(width,rowHeight)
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
  self.growthValue.TextColor3=growth.eligible and C.gold or C.text
  self.growthTrack.Size=UDim2.fromOffset(width,3)
  self.growthFill.Size=UDim2.fromScale(growth.eligible and 1 or fraction,1)
 end
 local charge=math.floor(100*activity.battery/math.max(1,activity.maxBattery)+.5)
 self.batteryValue.Text=activity.charging>0 and activity.charging..' charging' or activity.docking>0 and 'Docking' or charge..'%'
 self.batteryValue.TextColor3=activity.charging>0 and C.green or charge<25 and C.gold or C.text
 r.cargoText.Position=UDim2.fromOffset(110,0);r.cargoText.Size=UDim2.fromOffset(width-110,20);r.cargoText.TextSize=16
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
  guidance='Backpack full! Walk it to SELL.'
 elseif not fighting and type(towValue)=='number' then
  guidance=string.format('Tow your gems to SELL  ·  $%d',towValue)
 elseif not fighting and type(plotDeposit)=='string' and Players.LocalPlayer:GetAttribute('MA_DigPlot')~=nil then
  guidance=plotDeposit..' below! Vacuum rock, tether gems (E).'
 elseif not fighting and status~='Paused' and world:GetAttribute('FieldToolsEnabled')==false then
  guidance=r.packReadyToOpen and r.packReadyToOpen() and HUD.packHoldHint(self.input)
   or (not r.nextGoal and HUD.nextStationHint(p,pinned,pinned and r.depotApproach(pin)) or nil) -- packs are tabled while the Gear Shop runs
  if not guidance and HUD.needsFirstCutHint(p,pinned) then
   -- (Short enough for the row: the old line was cut off after "dig and".)
   -- A plot on a deposit (DigCubeView sets MA_PlotDeposit): say what is under it.
   local deposit=Players.LocalPlayer:GetAttribute('MA_PlotDeposit')
   local plotted=Players.LocalPlayer:GetAttribute('MA_DigPlot')~=nil
   guidance=Players.LocalPlayer:GetAttribute('MA_Digging')==true and (plotted and (type(deposit)=='string' and (deposit..' below! Vacuum rock, tether gems (E).')
    or 'VACUUM the rock into your backpack, then SELL.') or 'Throw PLOT to start a dig.')
    or HUD.firstCutHint(self.input,r.starterReachable(),world:GetAttribute('WholeFields')==true)
  end
 end
 local statusText=guidance or (pinned and type(status)=='string' and selectorText[status]) or nil
 local showRecall=working>0 or delivering>0 or pinned
 local showStatusRow=showRecall or statusText~=nil
 self.dock.Visible=not hidden and (showStatusRow or fighting)
 local touch=self.input==Enum.UserInputType.Touch or UIS.TouchEnabled
 local actions=(showStatusRow and 1 or 0)+(fighting and 1 or 0);local buttonHeight=touch and 44 or 24
 local recallWidth=showRecall and (statusText and 84 or width) or 0
 -- Wide enough for the line it carries (deposit and tow lines run long).
 local dockWidth=statusText and math.min(w-24,math.max(232,#statusText*7.6+24)) or width
 self.dock.Size=UDim2.fromOffset(dockWidth,actions*buttonHeight)
 self.dock.Position=UDim2.fromOffset(12,sideY+height+pad+10)
 r.recall.Visible=showRecall;r.recall.Position=UDim2.fromOffset(0,0);r.recall.Size=UDim2.fromOffset(recallWidth,buttonHeight)
 r.evade.Visible=fighting;r.evade.Position=UDim2.fromOffset(0,showStatusRow and buttonHeight or 0);r.evade.Size=UDim2.fromOffset(width,buttonHeight)
 self.selectorStatus.Visible=statusText~=nil
 self.selectorStatus.Text=statusText or ''
 self.selectorStatus.TextColor3=(guidance or status=='Working' or status=='SharedCut' or status=='BagFull' or status=='Surge' or status=='SurgeReady') and C.gold or C.text
 local statusX=showRecall and recallWidth+4 or 0
 self.selectorStatus.Position=UDim2.fromOffset(statusX,0)
 self.selectorStatus.Size=UDim2.fromOffset(math.max(0,dockWidth-statusX),buttonHeight)
 r.recall.Text=touch and 'Recall' or 'Recall [R]';r.evade.Text=touch and 'Evade' or 'Evade [Q]'
 r.unload.Visible=false;r.test.Visible=false;r.context.Visible=false
 r.enemy.Position=UDim2.fromOffset((w-math.min(280,w-24))/2,8);r.enemy.Size=UDim2.fromOffset(math.min(280,w-24),36)
 local toastWidth=math.min(350,w-24)
 r.toast.Size=UDim2.fromOffset(toastWidth,42);r.toast.Position=UDim2.fromOffset((w-toastWidth)/2,(r.enemy.Visible and 50 or 8))
end

function HUD:destroy()
 self.connection:Disconnect()
 self.animation:Disconnect()
 self.worldLabels:Disconnect()
end
return HUD

