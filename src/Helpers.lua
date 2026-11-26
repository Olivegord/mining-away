-- Automation drones (owner, Nov 26: "work on automation drones! add a vacuum
-- drone that does exactly that, albeit slower and less than the player, and
-- add to starting stuff. add seller drones that go take out the "cells" from
-- your backpack and fly off and sell it. ... add a recharger drone that
-- charges sleeping drones. most of these drones should use the amazing rope
-- system in place for dragging ores. so the charger should shoot out a cable
-- to attach. the seller should use like a grappling hook to grab your cells.
-- overall it should be a fun well oiled machine to watch").
--
-- Server only (bundled as Config.Helpers). The server owns every unit and
-- every dollar; clients draw the drones, their hoses, hooks and cables from
-- what is published here (HelperView).
--
-- The machine:
--  * Vacuum drones (everyone starts with one; the Crew shop sells more) look
--    for your rubble piles nobody is vacuuming, hover over one, drop a hose
--    and sip it one unit at a time (SIP seconds a unit, a hopper of HOPPER
--    units: slower and smaller than your own vacuum). Full, or with nothing
--    left near you, they fly to your back, plug the hose into your backpack
--    and empty the hopper into it a unit at a time.
--  * Seller drones (Crew shop) wait until your bag holds a full cell (one
--    square of the HUD's 20) and fly in behind you, fire a grappling hook
--    into your backpack, yank the cell out and reel it up, carry it swinging
--    under them to the nearest sell counter and drop it in: the cell is sold
--    there (your Appraiser bonus included), then they fly back.
--  * Charger drones (Crew shop) look for a crew drone napping on an empty
--    battery, hover over it, shoot a cable onto it and charge it BOOST times
--    as fast as a nap alone, then reel the cable back in.
-- A cell on its way is kept in the profile as a delivery (Profile
-- deliveries, under the seller's emptier id), so leaving mid-flight never
-- loses it: the next join puts it back in the bag.
local H={}
H.__index=H

H.VAC={HOPPER=8,SIP=1.15,RANGE=46,NEAR_YOU=10,HOVER=5.4,SPEED=20,DEPOSIT=.17,PLUG=.45,IDLE=2.5,WAIT=1.5,FOLLOW={-3.6,4.4,3.4},STEP=2.4}
H.SELL={HOVER=7.5,BACK=4.5,SPEED=30,HOOK=.34,REEL=.6,DROP=.55,CELLS=20,MAX_CELL=200,FOLLOW={3.8,6.2,3.6},STEP=2.4,ABOVE=8}
H.CHARGE={HOVER=5,SIDE=2.6,SPEED=22,PLUG=.42,UNPLUG=.5,BOOST=4,FOLLOW={0,7.6,5.4},STEP=2.6}
H.PUBLISH=.1
H.COUNT_EVERY=1

function H.new(ctx: any)
 local self=setmetatable({ctx=ctx,players={},publishAt=0,countAt=0},H)
 local folder=Instance.new('Folder');folder.Name='Helpers';folder.Parent=ctx.net
 self.folder=folder
 return self
end

-- How many of each this player has: a free vacuum drone for everyone, the
-- rest from the Crew shop (Shops.GEAR vacbot, seller, charger).
function H:counts(p: any): {[string]:number}
 local gear=self.ctx.gearLevel
 return {Vacuum=1+gear(p,'vacbot'),Seller=gear(p,'seller'),Charger=gear(p,'charger')}
end

local ORDER={'Vacuum','Seller','Charger'}
function H:sync(p: any)
 local rec=self.players[p]
 if not rec then rec={p=p,list={}};self.players[p]=rec end
 local want=self:counts(p)
 local have={Vacuum=0,Seller=0,Charger=0}
 for i=#rec.list,1,-1 do
  local h=rec.list[i]
  have[h.kind]+=1
  if have[h.kind]>want[h.kind] then self:retire(h);table.remove(rec.list,i) end
 end
 for _,kind in ipairs(ORDER) do
  for index=have[kind]+1,want[kind] do table.insert(rec.list,self:spawn(p,kind,index)) end
 end
end

function H:spawn(p: any,kind: string,index: number): any
 local root=self.ctx.root(p)
 local at=root and root.Position+Vector3.new(0,6,0) or self.ctx.home()+Vector3.new(0,8,0)
 local key=tostring(p.player.UserId)..':'..kind..':'..index
 local conf=Instance.new('Configuration');conf.Name=key
 conf:SetAttribute('Owner',p.player.UserId);conf:SetAttribute('Kind',kind);conf:SetAttribute('Index',index)
 local pile=Instance.new('ObjectValue');pile.Name='Pile';pile.Parent=conf
 conf.Parent=self.folder
 return {p=p,kind=kind,index=index,key=key,conf=conf,pile=pile,pos=at,vel=Vector3.zero,state='Follow',phaseAt=0,
  hopper={},load=0,published={},target=nil,lookAt=0,idleSince=nil,serial=0,sales=0}
end

function H:retire(h: any)
 self:releasePile(h)
 if h.sleeper then h.sleeper.napBoost=nil;h.sleeper.chargerKey=nil;h.sleeper=nil end
 -- Units still in a vacuum drone's hopper go into the bag if they fit.
 if h.kind=='Vacuum' and h.load>0 and self.ctx.healthy(h.p) then
  for _,slot in ipairs(h.hopper) do self.ctx.addCargo(h.p,slot.key,slot.units) end
 end
 h.hopper={};h.load=0
 h.conf:Destroy()
end

function H:remove(p: any)
 local rec=self.players[p]
 if not rec then return end
 for _,h in ipairs(rec.list) do self:retire(h) end
 self.players[p]=nil
end

------------------------------------------------------------------ motion
-- A follow point beside its owner: offset in the character's yaw frame,
-- spread by index, with a slow bob of its own.
function H:followPoint(h: any,root: BasePart,spec: any,now: number): Vector3
 local look=root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 flat=flat.Magnitude>.01 and flat.Unit or Vector3.new(0,0,-1)
 local right=flat:Cross(Vector3.yAxis)
 local o=spec.FOLLOW
 local side=o[1]+(o[1]>=0 and 1 or -1)*(h.index-1)*spec.STEP
 local bob=math.sin(now*1.3+h.index*1.9+#h.kind)*.35
 return root.Position+right*side+Vector3.yAxis*(o[2]+bob)-flat*(o[3]+(h.index-1)*.8)
end
-- Its owner's backpack (the back of the torso), the same spot the gem rope
-- leaves from (GemTether handOf).
function H:backOf(p: any): Vector3?
 local character=p.player.Character
 local torso=character and (character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso'))
 if torso and torso:IsA('BasePart') then return torso.CFrame:PointToWorldSpace(Vector3.new(0,.3,.75)) end
 local root=self.ctx.root(p)
 return root and root.Position+Vector3.yAxis*.8 or nil
end
-- Eases toward goal: a soft start and a soft landing, never faster than speed.
function H:fly(h: any,goal: Vector3,speed: number,dt: number)
 local to=goal-h.pos
 local want=to*3.2
 if want.Magnitude>speed then want=want.Unit*speed end
 h.vel=h.vel:Lerp(want,1-math.exp(-dt*5.5))
 h.pos+=h.vel*dt
 h.goal=goal
end

------------------------------------------------------------------ vacuum
function H:releasePile(h: any)
 local dust=h.dust
 if dust then
  if dust.helper==h.key then dust.helper=nil end
  if dust.part.Parent and dust.part:GetAttribute('HelperVac')==h.key then dust.part:SetAttribute('HelperVac',nil) end
 end
 h.dust=nil;h.pile.Value=nil
end
-- Is this pile one the drone may take: yours, settled, not yours to
-- vacuum right now, nobody else's drone on it, and near you.
function H:pileOk(h: any,dust: any,root: BasePart?,now: number): boolean
 local p=h.p
 if dust.p~=p or not dust.part.Parent or (dust.units or 0)<=0 or now<(dust.readyAt or 0) or now>=(dust.expires or math.huge) then return false end
 if dust.helper and dust.helper~=h.key then return false end
 -- (Untouched by your own vacuum: its pieces are yours to take, and the
 -- bag counts them on the client.)
 if (dust.frac or 0)>0 and dust.helper~=h.key then return false end
 if dust.playerTouched then return false end
 if root then
  local flat=Vector3.new(dust.position.X-root.Position.X,0,dust.position.Z-root.Position.Z).Magnitude
  if flat>H.VAC.RANGE then return false end
  if p.vacuuming and flat<H.VAC.NEAR_YOU then return false end
 end
 return true
end
function H:pickPile(h: any,root: BasePart?,now: number): any
 local best,bestD=nil,math.huge
 for _,dust in ipairs(self.ctx.dust()) do
  if self:pileOk(h,dust,root,now) and not dust.helper then
   local d=(dust.position-h.pos).Magnitude
   if d<bestD then best,bestD=dust,d end
  end
 end
 return best
end
function H:stepVacuum(h: any,root: BasePart?,now: number,dt: number)
 local V=H.VAC
 local p=h.p
 local state=h.state
 if state=='Follow' or state=='Fly' or state=='Suck' then
  if h.dust and not self:pileOk(h,h.dust,root,now) then self:releasePile(h);state='Follow' end
  if (state=='Fly' or state=='Suck') and not h.dust then state='Follow' end
 end
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,V,now),V.SPEED,dt) end
  local full=h.load>=V.HOPPER
  if not full and now>=h.lookAt then
   h.lookAt=now+.4
   local dust=self:pickPile(h,root,now)
   if dust then h.dust=dust;h.pile.Value=dust.part;state='Fly';h.idleSince=nil end
  end
  if state=='Follow' then
   if h.load>0 then h.idleSince=h.idleSince or now else h.idleSince=nil end
   if full or (h.idleSince and now-h.idleSince>V.IDLE) then state='Return';h.idleSince=nil end
  end
 elseif state=='Fly' then
  local goal=h.dust.position+Vector3.yAxis*V.HOVER
  self:fly(h,goal,V.SPEED,dt)
  if (goal-h.pos).Magnitude<1.6 then
   h.dust.helper=h.key;h.dust.part:SetAttribute('HelperVac',h.key)
   state='Suck';h.sipAt=now+V.SIP*.7
  end
 elseif state=='Suck' then
  local goal=h.dust.position+Vector3.yAxis*V.HOVER+Vector3.new(math.sin(now*1.7)*.4,math.sin(now*2.3)*.25,math.cos(now*1.3)*.4)
  self:fly(h,goal,V.SPEED,dt)
  if now>=h.sipAt and self.ctx.healthy(p) then
   h.sipAt=now+V.SIP
   local units,key,color=self.ctx.takeDust(p,h.dust)
   if units>0 and key then
    local slot=h.hopper[#h.hopper]
    if not slot or slot.key~=key then slot={key=key,units=0,color=color};table.insert(h.hopper,slot) end
    slot.units+=units;h.load+=units;h.loadColor=color
    h.serial+=1
   end
   if (h.dust.units or 0)<=0 or not h.dust.part.Parent or h.load>=V.HOPPER then
    self:releasePile(h);state='Follow';h.lookAt=0
   end
  end
 elseif state=='Return' or state=='Deposit' or state=='Wait' then
  local back=self:backOf(p)
  if not back or not root then state='Follow'
  else
   local look=root.CFrame.LookVector
   local flat=Vector3.new(look.X,0,look.Z);flat=flat.Magnitude>.01 and flat.Unit or Vector3.new(0,0,-1)
   local right=flat:Cross(Vector3.yAxis)
   local goal=back-flat*2.4+Vector3.yAxis*3.4-right*(1.1+(h.index-1)*1.6)
   self:fly(h,goal,V.SPEED*1.3,dt)
   if state=='Return' and (goal-h.pos).Magnitude<2.2 then state='Deposit';h.depositAt=now+V.PLUG end
   if state=='Deposit' and now>=h.depositAt and self.ctx.healthy(p) then
    h.depositAt=now+V.DEPOSIT
    local slot=h.hopper[1]
    if not slot then state='Follow';h.load=0
    else
     local took=self.ctx.addCargo(p,slot.key,1)
     if took>0 then
      slot.units-=1;h.load-=1;h.serial+=1;h.deposits=(h.deposits or 0)+1
      if slot.units<=0 then table.remove(h.hopper,1) end
      if h.load<=0 then h.load=0;h.hopper={};state='Follow';h.lookAt=0 end
     else state='Wait';h.waitAt=now+V.WAIT end
    end
   elseif state=='Wait' and now>=(h.waitAt or 0) then state='Deposit';h.depositAt=now end
  end
 end
 if state~=h.state then h.state=state;h.phaseAt=now end
 h.target=(state=='Suck' or state=='Fly') and h.dust and h.dust.position or nil
end

------------------------------------------------------------------ seller
function H:cellUnits(p: any): number
 local capacity=self.ctx.capacity(p)
 return math.clamp(math.ceil(capacity/H.SELL.CELLS),1,H.SELL.MAX_CELL)
end
function H:stepSeller(h: any,root: BasePart?,now: number,dt: number)
 local S=H.SELL
 local p=h.p
 local state=h.state
 local function grapplePoint(): Vector3?
  if not root then return nil end
  local look=root.CFrame.LookVector
  local flat=Vector3.new(look.X,0,look.Z);flat=flat.Magnitude>.01 and flat.Unit or Vector3.new(0,0,-1)
  local right=flat:Cross(Vector3.yAxis)
  return root.Position-flat*S.BACK+Vector3.yAxis*S.HOVER+right*((h.index-1)*2.2-(h.index>1 and 1.1 or 0))
 end
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,S,now),S.SPEED,dt) end
  -- (One seller at a time goes for a cell: the others wait their turn.)
  if root and self.ctx.healthy(p) and now>=(h.lookAt or 0) then
   h.lookAt=now+.5
   local busy=false
   for _,o in ipairs(self.players[p].list) do
    if o~=h and o.kind=='Seller' and (o.state=='Approach' or o.state=='Hook') then busy=true;break end
   end
   if not busy and self.ctx.bagUnits(p)>=self:cellUnits(p) then state='Approach' end
  end
 elseif state=='Approach' or state=='Hook' then
  local goal=grapplePoint()
  if not goal then state='Follow'
  else
   self:fly(h,goal,S.SPEED,dt)
   if state=='Approach' and (goal-h.pos).Magnitude<2.4 then state='Hook' end
   if state=='Hook' and now-h.phaseAt>=S.HOOK then
    -- The hook bites: the cell comes out of the bag here.
    local units=math.min(self:cellUnits(p),self.ctx.bagUnits(p))
    local ok,color=false,nil
    if units>0 and self.ctx.healthy(p) then ok,color=self.ctx.takeCell(p,h,units) end
    if ok then h.cell=units;h.cellColor=color;h.serial+=1;state='Reel' else state='Follow' end
   end
  end
 elseif state=='Reel' then
  local goal=grapplePoint()
  if goal then self:fly(h,goal+Vector3.yAxis*1.5,S.SPEED,dt) end
  if now-h.phaseAt>=S.REEL then
   local best,bestD=nil,math.huge
   for _,at in ipairs(self.ctx.stations()) do
    local d=(at-h.pos).Magnitude
    if d<bestD then best,bestD=at,d end
   end
   h.station=best
   state=best and 'Carry' or 'Follow'
  end
 elseif state=='Carry' then
  local goal=h.station+Vector3.yAxis*S.ABOVE+Vector3.new((h.index-1)*2.2,0,0)
  self:fly(h,goal,S.SPEED,dt)
  if (goal-h.pos).Magnitude<2.2 then state='Drop' end
 elseif state=='Drop' then
  self:fly(h,h.station+Vector3.yAxis*S.ABOVE+Vector3.new((h.index-1)*2.2,0,0),S.SPEED,dt)
  if now-h.phaseAt>=S.DROP and self.ctx.healthy(p) then
   local ok,cash=self.ctx.sellCell(p,h)
   if ok then h.sales+=1;h.saleCash=cash;h.saleAt=now end
   h.cell=nil;h.serial+=1
   state='Back'
  end
 elseif state=='Back' then
  if root then
   local goal=self:followPoint(h,root,S,now)
   self:fly(h,goal,S.SPEED,dt)
   if (goal-h.pos).Magnitude<4 then state='Follow' end
  else state='Follow' end
 end
 if state~=h.state then h.state=state;h.phaseAt=now end
 h.target=(state=='Carry' or state=='Drop') and h.station or nil
end

------------------------------------------------------------------ charger
function H:stepCharger(h: any,root: BasePart?,now: number,dt: number)
 local C=H.CHARGE
 local p=h.p
 local state=h.state
 local d=h.sleeper
 if d and (not d.nap or d.hp<=0 or not d.model.Parent) then
  if state~='Unplug' then state=(state=='Charge' or state=='Plug') and 'Unplug' or 'Follow' end
  if d.chargerKey==h.key then d.chargerKey=nil;d.napBoost=nil end
  h.sleeper=nil;d=nil
 end
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,C,now),C.SPEED,dt) end
  if now>=(h.lookAt or 0) then
   h.lookAt=now+.5
   local best,bestAt=nil,math.huge
   for _,o in ipairs(p.drones) do
    local nap=o.nap
    if nap and (nap.phase=='Sleep' or nap.phase=='Drowsy') and not o.chargerKey and o.hp>0 then
     local at=nap.sleepAt or nap.at or now
     if at<bestAt then best,bestAt=o,at end
    end
   end
   if best then best.chargerKey=h.key;h.sleeper=best;state='Fly' end
  end
 elseif d then
  local spot=d.nap.spot
  local side=Vector3.new(math.cos(h.index*2.1),0,math.sin(h.index*2.1))*C.SIDE
  local goal=spot+Vector3.yAxis*C.HOVER+side+Vector3.yAxis*math.sin(now*1.6)*.25
  self:fly(h,goal,C.SPEED,dt)
  if state=='Fly' and (goal-h.pos).Magnitude<1.8 and d.nap.phase=='Sleep' then state='Plug' end
  if state=='Plug' and now-h.phaseAt>=C.PLUG then state='Charge';d.napBoost=C.BOOST end
  if state=='Charge' and d.nap.phase~='Sleep' then state='Unplug';d.napBoost=nil;d.chargerKey=nil;h.sleeper=nil end
 end
 if state=='Unplug' then
  if root then self:fly(h,self:followPoint(h,root,C,now),C.SPEED*.5,dt) end
  if now-h.phaseAt>=C.UNPLUG then state='Follow' end
 end
 if state~=h.state then h.state=state;h.phaseAt=now end
 local s=h.sleeper
 h.target=s and s.nap and s.nap.spot or nil
 h.charge=s and s.stats and (s.battery or 0)/math.max(1,s.stats.batteryCapacity or 1) or nil
 h.sleeperId=s and s.id or ''
end

------------------------------------------------------------------ step
function H:step(dt: number)
 local ctx=self.ctx
 local now=ctx.now()
 if now>=self.countAt then
  self.countAt=now+H.COUNT_EVERY
  for _,p in pairs(ctx.profiles) do
   if not p.leaving and p.player.Parent and ctx.ready(p) then self:sync(p) end
  end
  for p in pairs(self.players) do
   if p.leaving or not p.player.Parent or ctx.profiles[p.player.UserId]~=p then self:remove(p) end
  end
 end
 local publish=now>=self.publishAt
 if publish then self.publishAt=now+H.PUBLISH end
 for p,rec in pairs(self.players) do
  local root=ctx.root(p)
  for _,h in ipairs(rec.list) do
   if h.kind=='Vacuum' then self:stepVacuum(h,root,now,dt)
   elseif h.kind=='Seller' then self:stepSeller(h,root,now,dt)
   else self:stepCharger(h,root,now,dt) end
   -- Never left far behind (a respawn, a teleport).
   if root and (h.pos-root.Position).Magnitude>400 and not h.station then
    h.pos=root.Position+Vector3.new(0,8,0);h.vel=Vector3.zero
   end
   if publish then self:publish(h,now) end
  end
 end
end

function H:publish(h: any,now: number)
 local values={State=h.state,Pos=h.pos,Vel=h.vel,At=now,PhaseAt=h.phaseAt,Load=h.load,Serial=h.serial,
  LoadColor=h.loadColor or Color3.fromRGB(170,160,150),Target=h.target or false,
  Cell=h.cell or 0,CellColor=h.cellColor or Color3.fromRGB(170,160,150),Station=h.station or false,
  Sales=h.sales,SaleCash=h.saleCash or 0,SaleAt=h.saleAt or 0,Deposits=h.deposits or 0,
  Charge=h.charge or 0,Sleeper=h.sleeperId or ''}
 local published=h.published
 for k,v in pairs(values) do
  -- (Position and velocity always go out: they carry the time stamp.)
  if published[k]~=v then h.conf:SetAttribute(k,v);published[k]=v end
 end
end

return H
