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
-- The machine (owner, Nov 26 later: "lets work on the transfer system and
-- look of teh backpack ui ... there should only be 5 squares. keep the same
-- total backpack storage so the squares, or cells are much larger"). The bag
-- is five cells (H.CELLS), each a fifth of it; the drones move whole cells
-- in and out of it on ropes tied to your backpack, slowly, where you see it:
--  * Vacuum drones (the vacuumer, an upside-down pyramid; everyone starts
--    with one, the Crew shop sells more) look for your rubble piles nobody is
--    vacuuming, hover over one, let a mini vacuum down on a cord and sip the
--    pile (SIP seconds a unit: slower than your own vacuum). With a whole
--    cell of rock (PACK times its price: a packed cell), it flies up behind
--    you, ties its green rope to your backpack and feeds the cell down it
--    into the pack (XFER.FEED seconds): "Feed". Done, the cell is in the bag.
--  * Seller drones (the grabber, a tall slab; everyone starts with one, the
--    Crew shop sells more) wait until your bag holds a whole cell, fly up
--    behind you, shoot a red rope into your backpack and pull one cell
--    (XFER.SLOT, a random full one) slowly out of it ("Pull"). Out, it pops
--    to full size, is reeled up and carried swinging under the drone to the
--    nearest sell counter, dropped in and sold (Appraiser bonus included),
--    then the drone flies back.
--  * While a rope is tied to you the drone is towed (owner: "walking around
--    pulls the drones so make sure the drones feel hefty"): it follows
--    slowly (XFER.DRAG) and is dragged at the rope's end (ROPE * LIMIT); your
--    client slows your walk while the rope is taut (HelperView). Walking away
--    from a grabber pulls the cell out faster (owner: "if you pull the
--    opposite was of a grabber, it comes out faster"; XFER.FAST).
--  * One rope at a time per player (rec.xfer), so the bag's squares always
--    show one cell going or coming (TacticalHUD).
--  * Charger drones (Crew shop) look for a crew drone napping on an empty
--    battery, hover over it, shoot a cable onto it and charge it BOOST times
--    as fast as a nap alone, then reel the cable back in.
-- Each transfer is published (Xfer, XferKind, XferSlot, Progress, Rate,
-- ProgAt, XferResult) so every client draws the same cell sliding out of or
-- into the same place in the pack and the HUD drains or fills that square.
-- A cell on its way to a counter is kept in the profile as a delivery
-- (Profile deliveries, under the seller's emptier id), so leaving mid-flight
-- never loses it: the next join puts it back in the bag.
local H={}
H.__index=H

H.CELLS=5
-- (Owner, Nov 26: the vacuumer "should fly overall higher"; every drone
-- larger and heftier: wider spacing, slower to get going.)
H.VAC={SIP=.6,RANGE=46,NEAR_YOU=10,HOVER=9,SPEED=18,FOLLOW={-4.4,7.6,3.8},STEP=3.2,PACK=3}
H.SELL={SPEED=26,POP=.55,REEL=.8,DROP=.55,MAX_CELL=100000,FOLLOW={4.6,6.6,4},STEP=3.2,ABOVE=9}
-- A rope tied to your backpack: where the drone hangs (above and behind
-- you, a side each), the rope's length, the hook's flight, the pull (PULL
-- seconds standing still, up to 1+FAST times as fast walking away), the
-- feed, letting go, and how heavy the drone is on the rope.
H.XFER={ROPE=7,BEHIND=3.6,ABOVE=5,SIDE=2.6,HOOK=.34,PULL=4.6,FAST=2.2,AWAY=12,FEED=3.6,RELEASE=.45,DRAG=7,LIMIT=1.3}
H.CHARGE={HOVER=5.6,SIDE=3,SPEED=20,PLUG=.42,UNPLUG=.5,BOOST=4,FOLLOW={0,8.2,5.8},STEP=3.2}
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
 -- (A new player has none until their first Mining Drone: Server ctx.starting.)
 if self.ctx.starting and self.ctx.starting(p) then return {Vacuum=0,Seller=0,Charger=0} end
 return {Vacuum=1+gear(p,'vacbot'),Seller=1+gear(p,'seller'),Charger=gear(p,'charger')}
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
  hopper={},load=0,published={},target=nil,lookAt=0,idleSince=nil,serial=0,sales=0,
  xferSerial=0,xfer='',xferKind='',xferSlot=0,progress=0,rate=0,progAt=0,xferResult=''}
end

function H:retire(h: any)
 self:releasePile(h)
 if h.xfer~='' then self:endXfer(h,'cancel') end
 self:unclaim(h)
 if h.sleeper then h.sleeper.napBoost=nil;h.sleeper.chargerKey=nil;h.sleeper=nil end
 -- Units still in a vacuum drone's mini vacuum go into the bag (never lost).
 if h.kind=='Vacuum' and h.load>0 then
  for _,slot in ipairs(h.hopper) do self.ctx.stowCargo(h.p,slot.key,slot.units) end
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
 -- (Heavy: it takes a moment to get going and to stop.)
 h.vel=h.vel:Lerp(want,1-math.exp(-dt*3))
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
------------------------------------------------------------------ ropes
-- Where a drone hangs while its rope is tied to your backpack: above and
-- behind you, the grabber on one side and the vacuumer on the other.
function H:xferPoint(h: any,root: BasePart): Vector3
 local X=H.XFER
 local look=root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z);flat=flat.Magnitude>.01 and flat.Unit or Vector3.new(0,0,-1)
 local right=flat:Cross(Vector3.yAxis)
 local side=(h.kind=='Seller' and 1 or -1)*(X.SIDE+(h.index-1)*1.2)
 return root.Position-flat*X.BEHIND+Vector3.yAxis*X.ABOVE+right*side
end
-- Tied to you: it follows slowly and is dragged at the rope's end, so
-- walking tows it (the client slows your walk while the rope is taut).
function H:tow(h: any,goal: Vector3,dt: number)
 local X=H.XFER
 self:fly(h,goal,X.DRAG,dt)
 local back=self:backOf(h.p)
 if not back then return end
 local d=h.pos-back
 local limit=X.ROPE*X.LIMIT
 if d.Magnitude>limit then
  local out=d.Unit
  h.pos=back+out*limit
  local o=h.vel:Dot(out)
  if o>0 then h.vel-=out*o end
 end
end
-- One rope at a time per player: the bag's squares show one cell moving.
function H:claim(h: any): boolean
 local rec=self.players[h.p]
 if not rec or (rec.xfer and rec.xfer~=h.key) then return false end
 rec.xfer=h.key
 return true
end
function H:unclaim(h: any)
 local rec=self.players[h.p]
 if rec and rec.xfer==h.key then rec.xfer=nil end
end
function H:startXfer(h: any,kind: string,slot: number)
 h.xferSerial+=1
 h.xfer=h.key..'#'..h.xferSerial;h.xferKind=kind;h.xferSlot=slot
 h.progress=0;h.rate=0;h.progAt=self.ctx.now()
end
function H:endXfer(h: any,result: string)
 if h.xfer~='' then h.xferResult=h.xfer..':'..result end
 h.xfer='';h.xferKind='';h.progress=0;h.rate=0
 self:unclaim(h)
end

------------------------------------------------------------------ vacuum
function H:stepVacuum(h: any,root: BasePart?,now: number,dt: number)
 local V,X=H.VAC,H.XFER
 local p=h.p
 local state=h.state
 local cell=self:cellUnits(p)
 local healthy=self.ctx.healthy(p)
 if state=='Follow' or state=='Fly' or state=='Suck' then
  if h.dust and not self:pileOk(h,h.dust,root,now) then self:releasePile(h);state='Follow' end
  if (state=='Fly' or state=='Suck') and not h.dust then state='Follow' end
 end
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,V,now),V.SPEED,dt) end
  local full=h.load>=cell
  if not full and now>=h.lookAt then
   h.lookAt=now+.4
   local dust=self:pickPile(h,root,now)
   if dust then h.dust=dust;h.pile.Value=dust.part;state='Fly' end
  end
  -- A whole cell in the mini vacuum: up behind you to feed it into the
  -- pack, once a cell fits and no other rope is on you.
  if state=='Follow' and full and root and healthy and now>=h.lookAt
   and self.ctx.bagUnits(p)+cell<=self.ctx.capacity(p) and self:claim(h) then state='Approach' end
  if state=='Follow' and full and now>=h.lookAt then h.lookAt=now+.5 end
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
  if now>=h.sipAt and healthy then
   h.sipAt=now+V.SIP
   local units,key,color,packed=self.ctx.takeDust(p,h.dust,V.PACK)
   if units>0 and key then
    local slot=h.hopper[#h.hopper]
    if not slot or slot.key~=key then slot={key=key,packed=packed or key,units=0,color=color};table.insert(h.hopper,slot) end
    slot.units+=units;h.load+=units;h.loadColor=color
    h.serial+=1
   end
   if (h.dust.units or 0)<=0 or not h.dust.part.Parent or h.load>=cell then
    self:releasePile(h);state='Follow';h.lookAt=0
   end
  end
 elseif state=='Approach' or state=='Hook' or state=='Feed' then
  local room=self.ctx.bagUnits(p)+cell<=self.ctx.capacity(p)
  if not root or not healthy then
   self:endXfer(h,'cancel');self:unclaim(h);state='Release'
  elseif state=='Approach' then
   local goal=self:xferPoint(h,root)
   self:fly(h,goal,V.SPEED*1.2,dt)
   if not room then self:unclaim(h);state='Follow';h.lookAt=now+1
   elseif (goal-h.pos).Magnitude<2.4 then
    state='Hook'
    -- The square it fills: the one after the bag's whole cells.
    self:startXfer(h,'In',math.min(H.CELLS,math.floor(self.ctx.bagUnits(p)/cell)+1))
   end
  else
   self:tow(h,self:xferPoint(h,root),dt)
   if state=='Hook' and now-h.phaseAt>=X.HOOK then
    state='Feed';h.progress=0;h.rate=1/X.FEED;h.progAt=now
   elseif state=='Feed' then
    h.progress=math.min(1,h.progress+dt/X.FEED);h.progAt=now
    if h.progress>=1 then
     -- In: the packed cell goes into the bag (only whole: if your own
     -- rock filled it meanwhile, the cell waits in the drone).
     if self.ctx.bagUnits(p)+math.min(cell,h.load)<=self.ctx.capacity(p) then
      self:feedCell(h,cell)
      self:endXfer(h,'ok')
     else
      self:endXfer(h,'cancel')
      if now>=(h.fullAt or 0) then h.fullAt=now+4;self.ctx.notice(p,'Backpack full. Sell to fit the cell.') end
     end
     state='Release';h.lookAt=now+1
    end
   end
  end
 elseif state=='Release' then
  if root then self:fly(h,self:followPoint(h,root,V,now),V.SPEED*.6,dt) end
  if now-h.phaseAt>=X.RELEASE then state='Follow' end
 end
 if state~=h.state then h.state=state;h.phaseAt=now end
 h.target=(state=='Suck' or state=='Fly') and h.dust and h.dust.position or nil
end
-- One cell of the hopper (packed rock) into the bag.
function H:feedCell(h: any,cell: number)
 local left=math.min(cell,h.load)
 while left>0 and h.hopper[1] do
  local slot=h.hopper[1]
  local n=math.min(left,slot.units)
  self.ctx.stowCargo(h.p,slot.packed or slot.key,n)
  slot.units-=n;left-=n;h.load-=n
  if slot.units<=0 then table.remove(h.hopper,1) end
 end
 if h.load<=0 then h.load=0;h.hopper={} end
 h.serial+=1;h.deposits=(h.deposits or 0)+1
 h.p.player:SetAttribute('MA_CellIn',(h.p.player:GetAttribute('MA_CellIn') or 0)+1)
end

------------------------------------------------------------------ seller
-- One cell: a fifth of the bag (owner, Nov 26: "only be 5 squares").
function H:cellUnits(p: any): number
 local capacity=self.ctx.capacity(p)
 return math.clamp(math.ceil(capacity/H.CELLS),1,H.SELL.MAX_CELL)
end
function H:stepSeller(h: any,root: BasePart?,now: number,dt: number)
 local S,X=H.SELL,H.XFER
 local p=h.p
 local state=h.state
 local cell=self:cellUnits(p)
 local healthy=self.ctx.healthy(p)
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,S,now),S.SPEED,dt) end
  if root and healthy and now>=(h.lookAt or 0) then
   h.lookAt=now+.5
   if self.ctx.bagUnits(p)>=cell and self:claim(h) then state='Approach' end
  end
 elseif state=='Approach' or state=='Hook' or state=='Pull' then
  local has=self.ctx.bagUnits(p)
  if not root or not healthy or has<cell then
   -- Sold or emptied under it: the rope lets go.
   self:endXfer(h,'cancel');self:unclaim(h);state='Release'
  elseif state=='Approach' then
   local goal=self:xferPoint(h,root)
   self:fly(h,goal,S.SPEED,dt)
   if (goal-h.pos).Magnitude<2.4 then
    state='Hook'
    -- Which square comes out: any whole one, at random.
    self:startXfer(h,'Out',math.random(1,math.max(1,math.min(H.CELLS,math.floor(has/cell)))))
   end
  else
   self:tow(h,self:xferPoint(h,root),dt)
   if state=='Hook' and now-h.phaseAt>=X.HOOK then
    state='Pull';h.progress=0;h.progAt=now
   elseif state=='Pull' then
    -- Slowly out; faster while you walk away from the drone.
    local back=self:backOf(p) or root.Position
    local d=Vector3.new(back.X-h.pos.X,0,back.Z-h.pos.Z)
    local away=0
    if d.Magnitude>.1 then
     local v=root.AssemblyLinearVelocity
     away=math.clamp(Vector3.new(v.X,0,v.Z):Dot(d.Unit)/X.AWAY,0,1)
    end
    h.rate=(1+X.FAST*away)/X.PULL
    h.progress=math.min(1,h.progress+h.rate*dt);h.progAt=now
    if h.progress>=1 then
     -- All the way out: the cell leaves the bag here.
     local ok,color=self.ctx.takeCell(p,h,cell)
     if ok then
      h.cell=cell;h.cellColor=color;h.serial+=1
      self:endXfer(h,'ok');state='Pop'
     else self:endXfer(h,'cancel');state='Release' end
    end
   end
  end
 elseif state=='Pop' then
  -- It pops to full size on the end of the rope.
  if root then self:fly(h,self:xferPoint(h,root)+Vector3.yAxis*.6,S.SPEED*.5,dt) end
  if now-h.phaseAt>=S.POP then state='Reel' end
 elseif state=='Reel' then
  if root then self:fly(h,self:xferPoint(h,root)+Vector3.yAxis*2,S.SPEED*.6,dt) end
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
  if now-h.phaseAt>=S.DROP and healthy then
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
 elseif state=='Release' then
  if root then self:fly(h,self:followPoint(h,root,S,now),S.SPEED*.5,dt) end
  if now-h.phaseAt>=X.RELEASE then state='Follow';h.lookAt=now+1 end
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
  Charge=h.charge or 0,Sleeper=h.sleeperId or '',
  Xfer=h.xfer,XferKind=h.xferKind,XferSlot=h.xferSlot,Progress=h.progress,Rate=h.rate,ProgAt=h.progAt,XferResult=h.xferResult,
  RopeLen=H.XFER.ROPE}
 local published=h.published
 for k,v in pairs(values) do
  -- (Position and velocity always go out: they carry the time stamp.)
  if published[k]~=v then h.conf:SetAttribute(k,v);published[k]=v end
 end
end

return H
