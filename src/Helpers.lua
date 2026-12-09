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
--  * Lines, not tow ropes (owner, Nov 29: "no more pulling or pushing in
--    with these ropes"): a drone on a line flies at its spot behind you;
--    nothing is dragged and your walk is never slowed. Any number of lines
--    at once (additive: H:coming, H:going), each published as Line 'In' or
--    'Out' for the bar's segments (TacticalHUD BagCells) and the drawn
--    fishing lines (HelperView).
--  * Research drones are fed rock down a line (stepResearch): a copy eats a
--    cell of your bag over its study time; with the bag empty they wait.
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
-- larger and heftier.) HEIGHT: how high over you each kind follows.
H.VAC={SIP=.6,RANGE=46,NEAR_YOU=10,HOVER=9,HEIGHT=7.6,PACK=3,
 -- (Owner, Dec 6: "vacuum drones should be reworked. they should fly really
 -- slowly while vacuuming instead of moving around really fast". It used to
 -- dash to a pile at cruise speed, stop dead over it, and dash back to you
 -- between piles. Now it works a patch like a slow sweep: it starts to sip
 -- a pile from REACH studs off and only drifts on over it (DRIFT studs/s);
 -- done, it goes straight on to the nearest next pile without coming home,
 -- at NEXT studs/s when that is within NEAR and TRAVEL when it is farther.)
 REACH=6,DRIFT=2.6,NEXT=6,NEAR=26,TRAVEL=13}
H.SELL={POP=.55,REEL=.8,DROP=.55,MAX_CELL=100000,HEIGHT=6.6,ABOVE=9}
-- Flight (owner, Nov 27: "the mining drones have the correct weight and
-- feel. the other drones are far too floaty and never sleep. standardize
-- this."). These drones used to ease their velocity toward a target three
-- times faster than their position (an underdamped spring that overshot),
-- bob on their goal and swing round with your facing. They now fly exactly
-- like a mining drone (Server move): Feel.inertialApproach with the miners'
-- MASS, cruise (Feel.droneCruiseStep) and response, steering round the crew
-- and each other in the same swarm grid, in the miners' flock round you
-- (Feel.boidFollow, scaled FLOCK). Errands (catching you up for a rope, a
-- seller's haul to the counter and back) go ERRAND times the cruise, with
-- the same weight: the miners' cruise is slower than you walk.
H.MASS=1.4
H.ERRAND=1.35
H.FLOCK=.8
-- A rope tied to your backpack: where the drone hangs (above and behind
-- you, a side each), the rope's length, the hook's flight, the pull (PULL
-- seconds standing still, up to 1+FAST times as fast walking away), the
-- feed, letting go, and how heavy the drone is on the rope.
-- (Nov 29 later still: drones on lines "hover higher and further so you
-- mainly see the lines".)
H.XFER={ROPE=14,BEHIND=9,ABOVE=10,SIDE=4,HOOK=.34,PULL=4.6,FAST=2.2,AWAY=12,FEED=3.6,RELEASE=.45,DRAG=7,LIMIT=1.3}
H.CHARGE={HOVER=5.6,SIDE=3,PLUG=.42,UNPLUG=.5,BOOST=4,HEIGHT=8.2}
-- A research drone (the item loop, Items; docs/ITEM_LOOP.md): it keeps you
-- company holding one formula, and every Items.RESEARCH seconds of study it
-- drops down over your head (ABOVE) and lets the item fall into your hands
-- (DROP seconds there). With your toolbar full it waits, done, until there
-- is room.
-- (Nov 29 later: it eats one cell, a meal, quickly down its line in TAKE
-- seconds, then studies with no line; done, it dips DIP studs and lets the
-- item fall to the ground beside you after DROP seconds.)
H.RESEARCH={HEIGHT=8.8,ABOVE=3.2,DROP=.7,TAKE=1.3,DIP=1.6} -- (TAKE halved with the study: "2x faster")
H.PUBLISH=.1
H.COUNT_EVERY=1
-- Batteries and naps, the miners' own (Server scene.napStep, scene.NAP, via
-- ctx.nap): a battery drains only while the drone works (NAP.WORK seconds
-- of work times its own stamina); empty, it finishes what it holds, drifts
-- down to a quiet spot (Drowsy), sleeps (the client drops it with physics
-- and z's float up; a Charger drone can cable it) and wakes with a hop.
H.WORKING={Vacuum={Fly=true,Suck=true,Approach=true,Hook=true,Feed=true},
 Seller={Approach=true,Hook=true,Pull=true,Pop=true,Reel=true,Carry=true,Drop=true,Back=true},
 Charger={Fly=true,Plug=true,Charge=true},
 Research={Take=true,Study=true,Drop=true},
 Bare={}}

function H.new(ctx: any)
 local self=setmetatable({ctx=ctx,players={},publishAt=0,countAt=0},H)
 local folder=Instance.new('Folder');folder.Name='Helpers';folder.Parent=ctx.net
 self.folder=folder
 return self
end

-- One helper per body (the drone bay, Items.bodies; owner, Nov 29: "all
-- drones are just one body. but you buy them shells"): its shell is its
-- kind; a body with no shell is 'Bare' and only keeps you company. A body
-- whose shell changes is a new helper (it drops in over you).
function H:wanted(p: any): {string}
 -- (A new player has none until their first Mining Drone: Server ctx.starting.)
 if self.ctx.starting and self.ctx.starting(p) then return {} end
 return self.ctx.bodies(p)
end
function H:sync(p: any)
 local rec=self.players[p]
 if not rec then rec={p=p,list={}};self.players[p]=rec end
 local want=self:wanted(p)
 local kept={}
 for i=#rec.list,1,-1 do
  local h=rec.list[i]
  -- (A merged drone, its core another colour, is a new helper too.)
  local core=self.ctx.bodyCore and self.ctx.bodyCore(p,h.index) or 1
  if want[h.index]~=h.shell or h.core~=core or kept[h.index] then self:retire(h);table.remove(rec.list,i) else kept[h.index]=true end
 end
 -- (A Roller shell makes no helper: its body is your ride, Shops.RollerMount,
 -- one however many you wear.)
 local rollers=0
 for index,shell in ipairs(want) do
  local def=self.ctx.shellDef and self.ctx.shellDef(shell)
  if def and def.job=='Roller' then rollers+=1
  elseif not kept[index] then table.insert(rec.list,self:spawn(p,shell,index)) end
 end
 if self.ctx.rollers then self.ctx.rollers(p,rollers) end

 table.sort(rec.list,function(a,b) return a.index<b.index end)
end

-- `shell`: what the body wears (Items.SHELL; 'Bare' for none). Its kind is
-- the shell's job; a stronger shell does the same job `power` times as fast
-- and wears its own model (Shape).
function H:spawn(p: any,shell: string,index: number): any
 -- (Its core's colour, Items.CORES: a merged drone's is yellow or red.)
 local core=self.ctx.bodyCore and self.ctx.bodyCore(p,index) or 1
 local def=self.ctx.shellDef and self.ctx.shellDef(shell) or nil
 local kind=def and def.job or shell
 local power=def and def.power or 1
 local root=self.ctx.root(p)
 local at=(self.ctx.spawnAt and self.ctx.spawnAt(p,shell,index)) or (root and root.Position+Vector3.new(0,6,0)) or self.ctx.home()+Vector3.new(0,8,0)
 local key=tostring(p.player.UserId)..':'..kind..':'..index
 local conf=Instance.new('Configuration');conf.Name=key
 conf:SetAttribute('Owner',p.player.UserId);conf:SetAttribute('Kind',kind);conf:SetAttribute('Index',index)
 conf:SetAttribute('Shell',shell);conf:SetAttribute('Core',core)
 if def and def.variant then conf:SetAttribute('Shape',def.model) end
 -- (Its nap voice and the hull a Charger's cable finds: DroneNap, by DroneId.)
 conf:SetAttribute('DroneId',key)
 local pile=Instance.new('ObjectValue');pile.Name='Pile';pile.Parent=conf
 conf.Parent=self.folder
 -- Its own stamina, picked by its key as a miner's is by its slot.
 local stamina=self.ctx.nap and self.ctx.nap.STAMINA or {1}
 local n=0
 for i=1,#key do n=(n*31+string.byte(key,i))%1000003 end
 return {p=p,kind=kind,shell=shell,power=power,core=core,index=index,rank=index,key=key,conf=conf,pile=pile,pos=at,vel=Vector3.zero,state='Follow',phaseAt=0,
  hopper={},load=0,published={},target=nil,lookAt=0,idleSince=nil,serial=0,sales=0,
  xferSerial=0,xfer='',xferKind='',xferSlot=0,progress=0,rate=0,progAt=0,xferResult='',
  traits=self.ctx.feel.swarmTraits(key),steer=Vector3.zero,battery=.35+.65*math.random(),stamina=stamina[n%#stamina+1],
  swarm={id=key,pos=at,velocity=Vector3.zero,owner='helpers:'..tostring(p.player.UserId)}}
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

-- Dying (owner, Dec 8: "your dones should also fall to the ground to
-- signify you need to reprint (this is a bug where they dont actually go
-- away"). Only the miners died with you before; these kept following. Now
-- every automation drone dies too: it lets go of what it held (rock in a
-- mini vacuum goes into your bag, a cell on its way to the counter back
-- into your pack), drops where it is (HelperView draws its wreck) and
-- waits, State 'Dead', until it is paid for at your printer kiosk with the
-- crew (Server scene.printPay sets dead.readyAt). Then it is printed on its
-- own printer (ctx.printSpot) and flies to you from there. cost(h): its print price.
function H:kill(p: any,cost: (any)->number): number
 local rec=self.players[p]
 if not rec then return 0 end
 local now=self.ctx.now()
 local n=0
 for _,h in ipairs(rec.list) do
  if not h.dead then
   self:releasePile(h)
   if h.xfer~='' then self:endXfer(h,'cancel') end
   if h.sleeper then h.sleeper.napBoost=nil;h.sleeper.chargerKey=nil;h.sleeper=nil end
   if h.kind=='Vacuum' and h.load>0 then
    for _,slot in ipairs(h.hopper) do self.ctx.stowCargo(h.p,slot.key,slot.units) end
   end
   h.hopper={};h.load=0
   if h.cell and self.ctx.returnCell then self.ctx.returnCell(p,h) end
   h.cell=nil;h.station=nil;h.target=nil;h.dropIn=nil;h.nap=nil;h.charge=0;h.sleeperId=nil
   h.geode=nil;h.geodeRope='';h.geodeWait=''
   h.dead={at=now,readyAt=math.huge,cost=cost(h)}
   h.state='Dead';h.phaseAt=now;h.vel=Vector3.zero;h.steer=Vector3.zero;h.goal=h.pos
   n+=1
  end
 end
 return n
end
-- Your automation drones, in order (their printers follow the miners').
function H:list(p: any): {any}
 local rec=self.players[p]
 return rec and rec.list or {}
end
-- Dead: still where it fell; printed (dead.readyAt) it starts again from
-- its printer, charged.
function H:deadStep(h: any,now: number)
 local q=h.dead
 h.vel=Vector3.zero;h.steer=Vector3.zero;h.goal=h.pos
 if now<q.readyAt then h.state='Dead';return end
 h.dead=nil
 local at=self.ctx.printSpot and self.ctx.printSpot(h.p,h)
 if at then h.pos=at;h.goal=at end
 h.battery=1;h.state='Follow';h.phaseAt=now;h.lookAt=0
end

function H:remove(p: any)
 local rec=self.players[p]
 if not rec then return end
 for _,h in ipairs(rec.list) do self:retire(h) end
 self.players[p]=nil
 if self.ctx.rollers then self.ctx.rollers(p,0) end
end

------------------------------------------------------------------ geodes
-- (Owner, Dec 6: "all drones should be able to 'pull' not just mining
-- drones".) While its owner pulls a geode, a helper drone that is free (not
-- dropping in, napping, carrying a cell, on a line to your bag or cabled to
-- a sleeper) lets go of its pile and joins the crew's fan: it waits there
-- for its clover, then shoots its rope into the geode and hauls with them
-- (Server scene.geodeHelper gives its place; GeodeRope draws its rope from
-- GeodeRope / GeodeWait, as for a mining drone). When the geode flies it
-- goes back to following you and its own job.
H.PULL_STATES={Follow=true,Fly=true,Suck=true,Hungry=true,Study=true,Rope=true}
function H:canPull(h: any): boolean
 return self.ctx.geode~=nil and not h.dropIn and not h.nap and not h.cell and h.xfer=='' and not h.sleeper and H.PULL_STATES[h.state]==true
end
function H:pullers(p: any): number
 local rec=self.players[p]
 if not rec then return 0 end
 local n=0
 for _,h in ipairs(rec.list) do if self:canPull(h) then n+=1 end end
 return n
end
function H:geodeStep(h: any,index: number,now: number,dt: number): boolean
 local goal,id,roped=self.ctx.geode(h.p,index)
 if not goal then
  if h.geode then h.geode=nil;h.geodeRope='';h.geodeWait='';h.state='Follow';h.phaseAt=now;h.lookAt=0 end
  return false
 end
 if not h.geode then
  -- Its own job waits: a pile it was sipping is let go.
  if h.kind=='Vacuum' then self:releasePile(h) end
  h.target=nil
 end
 h.geode=id
 h.geodeRope=roped and id or '';h.geodeWait=roped and '' or id
 if h.state~='Rope' then h.state='Rope';h.phaseAt=now end
 self:fly(h,goal,dt,H.ERRAND,true)
 return true
end

------------------------------------------------------------------ motion
-- Its place in your flock: the miners' boid follow (a slowly turning
-- spiral round you, trailing as you walk; Feel.boidFollow), drawn in a
-- little (FLOCK), at its kind's height over you. No bob on the goal and no
-- turning with your facing: the client adds the miners' slow hover.
function H:followPoint(h: any,root: BasePart,spec: any,now: number): Vector3
 local at=self.ctx.feel.boidFollow(root.Position,root.AssemblyLinearVelocity,h.traits,now,h.rank,H.FLOCK,root)
 return Vector3.new(at.X,root.Position.Y+spec.HEIGHT,at.Z)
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
-- Flies to goal the way a mining drone does (Server move): `escort` while it
-- keeps you company (soft thrust at its own pace, calm flocking), otherwise
-- a job (full thrust; `work` eases it onto a station). `pace` scales the
-- miners' cruise; `fixed` (studs/s) replaces it, with no steering (towed).
function H:fly(h: any,goal: Vector3,dt: number,pace: number?,work: boolean?,escort: boolean?,fixed: number?)
 local F=self.ctx.feel
 if self.ctx.clear and not fixed then goal=self.ctx.clear(goal) end
 local gap=(goal-h.pos).Magnitude
 local step=fixed and fixed/60 or F.droneCruiseStep(h.traits,gap)*(pace or 1)
 local response=escort and .34+.56*(h.traits.rate-.68)/.64 or 1
 -- Steering round the crew and the other helpers (one swarm grid, Server);
 -- it fades out over the last studs to a station, so it settles exactly.
 local weight=fixed and 0 or escort and 1 or math.clamp((gap-1)/5,0,1)
 local desired=weight>0 and self.ctx.swarm(h.pos,h.key,weight,escort and 1 or .45)*F.SwarmForce*(escort and 1.1 or 1.27) or Vector3.zero
 desired=Vector3.new(desired.X,0,desired.Z)
 h.steer=weight==0 and Vector3.zero or F.smoothSwarm(h.steer,desired,dt)
 h.pos,h.vel=F.inertialApproach(h.pos,goal,h.vel,step,dt,work==true,nil,response,H.MASS,h.steer)
 -- (Not into a rock folk: Server scene.clearOfFolk. Not when towed.)
 if self.ctx.clear and not fixed then h.pos=self.ctx.clear(h.pos) end
 h.goal=goal;h.step=step;h.response=response;h.work=work==true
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
 local side=(h.kind=='Seller' and 1 or h.kind=='Research' and (h.index%2==0 and 1 or -1) or -1)*(X.SIDE+(h.index-1)*2)
 return root.Position-flat*X.BEHIND+Vector3.yAxis*X.ABOVE+right*side
end
-- Tied to you: it follows slowly and is dragged at the rope's end, so
-- walking tows it (the client slows your walk while the rope is taut).
function H:tow(h: any,goal: Vector3,dt: number)
 local X=H.XFER
 self:fly(h,goal,dt,nil,true,false,X.DRAG)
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
-- Lines are additive (owner, Nov 29: "if there are two drones going in,
-- then there are two segments. this removes the reserving squares
-- system"): any number tie on at once. Room is counted with the cells
-- already on their way in, and a seller only goes for a cell no other
-- seller is already pulling.
function H:claim(h: any): boolean return self.players[h.p]~=nil end
function H:unclaim(_h: any) end
local IN={Approach=true,Hook=true,Feed=true}
local OUT={Approach=true,Hook=true,Pull=true}
function H:coming(h: any): number
 local rec=self.players[h.p]
 local n=0
 for _,o in ipairs(rec and rec.list or {}) do
  if o~=h and o.kind=='Vacuum' and IN[o.state] then n+=o.load end
 end
 return n
end
-- Its place among its owner's sellers (1, 2, ...), for where it hovers at the
-- counter (its index is its body's place among every drone).
function H:sellerSlot(h: any): number
 local rec=self.players[h.p]
 local n=1
 for _,o in ipairs(rec and rec.list or {}) do if o~=h and o.kind=='Seller' and o.index<h.index then n+=1 end end
 return n
end
function H:going(h: any): number
 local rec=self.players[h.p]
 local n=0
 for _,o in ipairs(rec and rec.list or {}) do
  if o~=h and o.kind=='Seller' and OUT[o.state] then n+=1 end
 end
 return n
end
-- What the drone's line is doing, for every client's rope and bar: 'In'
-- (green, rock going into the pack), 'Out' (red, rock coming out) or ''.
-- How much rock its line moves (the bar marks a chunk that size).
function H:chunk(h: any): number
 if h.kind=='Vacuum' then return h.load end
 if h.kind=='Seller' then return self:cellUnits(h.p) end
 if h.kind=='Research' then return h.meal or 0 end
 return 0
end
function H:line(h: any): string
 local s=h.state
 if h.kind=='Vacuum' and (s=='Hook' or s=='Feed') then return 'In' end
 if h.kind=='Seller' and (s=='Hook' or s=='Pull') then return 'Out' end
 if h.kind=='Research' and s=='Take' then return 'Out' end
 return ''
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
  if root then self:fly(h,self:followPoint(h,root,V,now),dt,1,false,true) end
  local full=h.load>=cell
  if not full and now>=h.lookAt then
   h.lookAt=now+.4
   local dust=self:pickPile(h,root,now)
   if dust then h.dust=dust;h.pile.Value=dust.part;state='Fly' end
  end
  -- A whole cell in the mini vacuum: up behind you to feed it into the
  -- pack, once a cell fits and no other rope is on you.
  if state=='Follow' and full and root and healthy and now>=h.lookAt
   and self.ctx.bagUnits(p)+self:coming(h)+cell<=self.ctx.capacity(p) and self:claim(h) then state='Approach' end
  if state=='Follow' and full and now>=h.lookAt then h.lookAt=now+.5 end
 elseif state=='Fly' then
  local goal=h.dust.position+Vector3.yAxis*V.HOVER
  local gap=(goal-h.pos).Magnitude
  self:fly(h,goal,dt,1,true,false,gap>V.NEAR and V.TRAVEL or V.NEXT)
  if gap<V.REACH then
   h.dust.helper=h.key;h.dust.part:SetAttribute('HelperVac',h.key)
   state='Suck';h.sipAt=math.max(h.sipAt or 0,now+V.SIP/h.power*.5)
  end
 elseif state=='Suck' then
  -- Drifting on over the pile while it sips (V.DRIFT).
  self:fly(h,h.dust.position+Vector3.yAxis*V.HOVER,dt,1,true,false,V.DRIFT)
  if now>=h.sipAt and healthy then
   h.sipAt=now+V.SIP/h.power
   local units,key,color,packed=self.ctx.takeDust(p,h.dust,V.PACK)
   if units>0 and key then
    local slot=h.hopper[#h.hopper]
    if not slot or slot.key~=key then slot={key=key,packed=packed or key,units=0,color=color};table.insert(h.hopper,slot) end
    slot.units+=units;h.load+=units;h.loadColor=color
    h.serial+=1
   end
   if (h.dust.units or 0)<=0 or not h.dust.part.Parent or h.load>=cell then
    self:releasePile(h);state='Follow';h.lookAt=0
    -- (straight on to the next pile from here, not home first)
    if h.load<cell then
     local nextPile=self:pickPile(h,root,now)
     if nextPile then h.dust=nextPile;h.pile.Value=nextPile.part;state='Fly' end
    end
   end
  end
 elseif state=='Approach' or state=='Hook' or state=='Feed' then
  local room=self.ctx.bagUnits(p)+self:coming(h)+cell<=self.ctx.capacity(p)
  if not root or not healthy then
   self:endXfer(h,'cancel');self:unclaim(h);state='Release'
  elseif state=='Approach' then
   -- (An errand's pace, so it can catch you while you walk.)
   local goal=self:xferPoint(h,root)
   self:fly(h,goal,dt,H.ERRAND,true)
   if not room then self:unclaim(h);state='Follow';h.lookAt=now+1+math.random()
   elseif (goal-h.pos).Magnitude<2.4 then
    state='Hook'
    -- The square it fills: the one after the bag's whole cells.
    self:startXfer(h,'In',math.min(H.CELLS,math.floor(self.ctx.bagUnits(p)/cell)+1))
   end
  else
   -- (No towing: the line pulls nothing, owner Nov 29.)
   self:fly(h,self:xferPoint(h,root),dt,H.ERRAND,true)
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
      if now>=(h.fullAt or 0) then h.fullAt=now+4;self.ctx.notice(p,'Bag full  ·  sell to fit the cell') end
     end
     state='Release';h.lookAt=now+1
    end
   end
  end
 elseif state=='Release' then
  if root then self:fly(h,self:followPoint(h,root,V,now),dt,1,false,true) end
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
  if root then self:fly(h,self:followPoint(h,root,S,now),dt,1,false,true) end
  if root and healthy and now>=(h.lookAt or 0) then
   h.lookAt=now+.5
   if self.ctx.bagUnits(p)>=cell*(self:going(h)+1) and self:claim(h) then state='Approach' end
  end
 elseif state=='Approach' or state=='Hook' or state=='Pull' then
  local has=self.ctx.bagUnits(p)
  if not root or not healthy or has<cell then
   -- Sold or emptied under it: the rope lets go.
   self:endXfer(h,'cancel');self:unclaim(h);state='Release'
  elseif state=='Approach' then
   local goal=self:xferPoint(h,root)
   self:fly(h,goal,dt,H.ERRAND*(1+(h.power-1)*.5),true)
   if (goal-h.pos).Magnitude<2.4 then
    state='Hook'
    -- Which square comes out: any whole one, at random.
    self:startXfer(h,'Out',math.random(1,math.max(1,math.min(H.CELLS,math.floor(has/cell)))))
   end
  else
   self:fly(h,self:xferPoint(h,root),dt,H.ERRAND*(1+(h.power-1)*.5),true)
   if state=='Hook' and now-h.phaseAt>=X.HOOK then
    state='Pull';h.progress=0;h.progAt=now
   elseif state=='Pull' then
    -- Slowly out, at one pace (no more pulling: owner, Nov 29).
    h.rate=h.power/X.PULL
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
  if root then self:fly(h,self:xferPoint(h,root)+Vector3.yAxis*.6,dt,.5,true) end
  if now-h.phaseAt>=S.POP then state='Reel' end
 elseif state=='Reel' then
  if root then self:fly(h,self:xferPoint(h,root)+Vector3.yAxis*2,dt,.6,true) end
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
  local goal=h.station+Vector3.yAxis*S.ABOVE+Vector3.new((self:sellerSlot(h)-1)*2.2,0,0)
  self:fly(h,goal,dt,H.ERRAND*(1+(h.power-1)*.5),true)
  if (goal-h.pos).Magnitude<2.2 then state='Drop' end
 elseif state=='Drop' then
  self:fly(h,h.station+Vector3.yAxis*S.ABOVE+Vector3.new((self:sellerSlot(h)-1)*2.2,0,0),dt,1,true)
  if now-h.phaseAt>=S.DROP and healthy then
   local ok,cash=self.ctx.sellCell(p,h)
   if ok then h.sales+=1;h.saleCash=cash;h.saleAt=now end
   h.cell=nil;h.serial+=1
   state='Back'
  end
 elseif state=='Back' then
  if root then
   local goal=self:followPoint(h,root,S,now)
   self:fly(h,goal,dt,H.ERRAND*(1+(h.power-1)*.5))
   if (goal-h.pos).Magnitude<4 then state='Follow';h.station=nil end
  else state='Follow' end
 elseif state=='Release' then
  if root then self:fly(h,self:followPoint(h,root,S,now),dt,1,false,true) end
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
 if d and (not d.nap or not H.napper(d)) then
  if state~='Unplug' then state=(state=='Charge' or state=='Plug') and 'Unplug' or 'Follow' end
  if d.chargerKey==h.key then d.chargerKey=nil;d.napBoost=nil end
  h.sleeper=nil;d=nil
 end
 if state=='Follow' then
  if root then self:fly(h,self:followPoint(h,root,C,now),dt,1,false,true) end
  if now>=(h.lookAt or 0) then
   h.lookAt=now+.5
   -- The longest asleep of your crew and your other helpers (they nap too).
   local best,bestAt=nil,math.huge
   local function consider(o)
    local nap=o.nap
    if o~=h and nap and (nap.phase=='Sleep' or nap.phase=='Drowsy') and not o.chargerKey and H.napper(o) then
     local at=nap.sleepAt or nap.at or now
     if at<bestAt then best,bestAt=o,at end
    end
   end
   for _,o in ipairs(p.drones) do consider(o) end
   local rec=self.players[p]
   for _,o in ipairs(rec and rec.list or {}) do consider(o) end
   if best then best.chargerKey=h.key;h.sleeper=best;state='Fly' end
  end
 elseif d then
  local spot=d.nap.spot
  local side=Vector3.new(math.cos(h.index*2.1),0,math.sin(h.index*2.1))*C.SIDE
  local goal=spot+Vector3.yAxis*C.HOVER+side
  self:fly(h,goal,dt,1,true)
  if state=='Fly' and (goal-h.pos).Magnitude<1.8 and d.nap.phase=='Sleep' then state='Plug' end
  if state=='Plug' and now-h.phaseAt>=C.PLUG then state='Charge';d.napBoost=C.BOOST end
  if state=='Charge' and d.nap.phase~='Sleep' then state='Unplug';d.napBoost=nil;d.chargerKey=nil;h.sleeper=nil end
 end
 if state=='Unplug' then
  if root then self:fly(h,self:followPoint(h,root,C,now),dt,1,false,true) end
  if now-h.phaseAt>=C.UNPLUG then state='Follow' end
 end
 if state~=h.state then h.state=state;h.phaseAt=now end
 local s=h.sleeper
 h.target=s and s.nap and s.nap.spot or nil
 -- (A crew drone's battery is in charge units; a helper's is 0..1.)
 h.charge=s and (s.stats and (s.battery or 0)/math.max(1,s.stats.batteryCapacity or 1) or s.battery) or nil
 h.sleeperId=s and (s.id or s.key) or ''
end
-- Still there to charge: a crew drone alive with its model, or a helper
-- still in the game.
function H.napper(o: any): boolean
 if o.conf then return o.conf.Parent~=nil end
 return (o.hp or 0)>0 and o.model~=nil and o.model.Parent~=nil
end

------------------------------------------------------------------ naps
-- The miners' nap (Server scene.napStep), for a helper. True while it naps:
-- its own step waits.
function H:napStep(h: any,root: BasePart?,now: number,dt: number): boolean
 local N=self.ctx.nap
 local nap=h.nap
 if not N then return false end
 if not nap then
  if H.WORKING[h.kind][h.state] then h.battery=math.max(0,h.battery-dt/(N.WORK*h.stamina)) end
  if h.battery>0 or not root then return false end
  -- Empty: it stops where it is, mid job (owner, Nov 29 later: "make sure
  -- that they can sleep mid job. i had a dead carrier carry all the way to
  -- shop and back on a dead battery. it should be able to stop"). Its line
  -- lets go (a transfer is cancelled; nothing is lost), a pile is left, a
  -- cable unplugged; what it holds it keeps (the hopper, a seller's cell in
  -- flight) and after the nap it picks the job up again (resume).
  local resume=nil
  local s=h.state
  if h.kind=='Vacuum' then
   if s=='Fly' or s=='Suck' then self:releasePile(h) end
   if h.xfer~='' then self:endXfer(h,'cancel') end
  elseif h.kind=='Seller' then
   if h.xfer~='' then self:endXfer(h,'cancel') end
   if h.cell then resume=h.station and 'Carry' or 'Reel' end
  elseif h.kind=='Research' then
   if s=='Take' then h.progress=0;h.rate=0;h.meal=0 end
  elseif h.kind=='Charger' then
   local d=h.sleeper
   if d then if d.chargerKey==h.key then d.chargerKey=nil;d.napBoost=nil end;h.sleeper=nil end
  end
  h.target=nil;h.resume=resume
  -- Near you, a quiet spot by you; out on an errand, the ground under it.
  local away=(h.pos-root.Position).Magnitude>30
  local spot=away and self.ctx.groundBelow and self.ctx.groundBelow(h.pos) or self.ctx.napSpot(h)
  nap={phase='Drowsy',spot=spot,at=now};h.nap=nap
  h.state='Drowsy';h.phaseAt=now
 end
 h.target=nil;h.steer=Vector3.zero;h.work=true;h.response=1
 if nap.phase=='Drowsy' then
  -- A slow, sleepy drift down to just above the spot.
  local goal=nap.spot+Vector3.yAxis*N.HOVER
  local offset=goal-h.pos;local distance=offset.Magnitude
  local step=math.min(distance,N.SPEED*dt)
  h.vel=distance>.01 and offset.Unit*(step/math.max(dt,1e-3)) or Vector3.zero
  h.pos+=distance>.01 and offset.Unit*step or Vector3.zero
  h.goal=goal;h.step=N.SPEED/60
  if distance<.35 or now-nap.at>14 then
   nap.phase='Sleep';nap.sleepAt=now;h.state='Sleep';h.phaseAt=now
   h.pos=nap.spot+Vector3.yAxis*N.REST;h.goal=h.pos;h.vel=Vector3.zero
  end
 elseif nap.phase=='Sleep' then
  -- (A Charger drone's cable on it charges it napBoost times as fast.)
  h.battery=math.min(1,h.battery+dt/N.SLEEP*(h.napBoost or 1));h.vel=Vector3.zero
  if h.battery>=1 then nap.phase='Wake';nap.wakeAt=now;h.state='Wake';h.phaseAt=now end
 else
  h.vel=Vector3.zero
  if now-nap.wakeAt>=N.WAKE then
   h.nap=nil;h.state=h.resume or 'Follow';h.resume=nil;h.phaseAt=now;h.lookAt=now+.3
   h.pos+=Vector3.yAxis*2;h.goal=h.pos
   return false
  end
 end
 return true
end
-- Its pose in the shared swarm grid (Server builds it with the crew's), so
-- miners and helpers steer round each other. Helpers flock only with their
-- own kind of company ('helpers:<owner>'), never pulling on the crew.
function H:swarmRecords(into: {any}): {any}
 for _,rec in pairs(self.players) do
  for _,h in ipairs(rec.list) do
   if not h.dead then
    local r=h.swarm
    r.pos=h.pos;r.velocity=h.vel
    table.insert(into,r)
   end
  end
 end
 return into
end

------------------------------------------------------------------ research
-- Owner, Nov 29 later: "it should no suck forever. instead, it should mark
-- what it needs to take, and suck it out pretty quick, in a few seconds,
-- EXANDING up a NEW thinner progress bar above that drone. as soon as that
-- bar is materialized, the rope detaches and the bar starts to fill for the
-- formulatng the thing it will give you. it should also drop it instead of
-- like putting it into your inventory". So: Hungry (waits for a meal, one
-- cell, in your bag) -> Take (its line on, the meal marked on your bar and
-- sucked out over TAKE seconds; eaten at the end) -> Study (no line, the
-- copy) -> Drop (it dips and the item falls to the ground under it, a
-- loose item you walk over) -> Hungry. With your toolbar full it waits
-- (Ready) before the drop.
function H:stepResearch(h: any,root: BasePart?,now: number,dt: number)
 local R=H.RESEARCH
 local ctx=self.ctx
 local p=h.p
 local source=ctx.sourceFor and ctx.sourceFor(p,h.index) or nil
 -- (A new formula in its slot starts afresh.)
 if source~=h.source then h.research=0;h.fed=false;if h.state~='Follow' then h.state='Hungry';h.phaseAt=now end end
 h.source=source
 h.research=h.research or 0;h.drops=h.drops or 0
 local function idle() h.progress=0;h.rate=0;h.progAt=now;h.meal=0 end
 if not h.source or not root then
  idle()
  h.state='Follow'
  if root then self:fly(h,self:followPoint(h,root,R,now),dt,1,false,true) end
  return
 end
 local meal=self:cellUnits(p)
 if h.state=='Drop' then
  -- Down a little where it is; the item falls from it to the ground.
  local at=h.dropAt or h.pos
  self:fly(h,at-Vector3.yAxis*R.DIP,dt,1,true)
  if now-h.phaseAt>=R.DROP then
   if ctx.dropItem(p,h.source,h.pos) then h.drops+=1 end
   h.research=0;h.fed=false;h.dropAt=nil
   h.state='Hungry';h.phaseAt=now
  end
  return
 end
 -- (Out on its line while it takes, high and behind like the others.)
 if h.state=='Take' then self:fly(h,self:xferPoint(h,root),dt,H.ERRAND,true)
 else self:fly(h,self:followPoint(h,root,R,now),dt,1,false,true) end
 if not h.fed then
  if h.state=='Take' then
   if ctx.bagUnits(p)<meal then
    -- The bag was emptied under it: the line lets go.
    idle();h.state='Hungry';h.phaseAt=now
   else
    h.meal=meal;h.rate=1/R.TAKE
    h.progress=math.min(1,h.progress+dt/R.TAKE);h.progAt=now
    if h.progress>=1 then
     ctx.eatCargo(p,meal)
     idle();h.fed=true;h.research=0
     h.state='Study';h.phaseAt=now
    end
   end
  elseif ctx.bagUnits(p)>=meal and ctx.healthy(p) then
   h.state='Take';h.phaseAt=now;h.progress=0;h.rate=1/R.TAKE;h.progAt=now;h.meal=meal
  elseif h.state~='Hungry' then
   idle();h.state='Hungry';h.phaseAt=now
  end
  return
 end
 if h.research<1 then
  if h.state~='Study' then h.state='Study';h.phaseAt=now end
  h.research=math.min(1,h.research+dt*h.power/ctx.researchTime(p,h.source))
 elseif ctx.itemRoom(p,h.source) then
  h.state='Drop';h.phaseAt=now;h.dropAt=h.pos
 elseif h.state~='Ready' then
  -- Done, and your toolbar is full: it waits (no battery spent) for room.
  h.state='Ready';h.phaseAt=now
 end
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
  local pulling=0
  for rank,h in ipairs(rec.list) do
   h.rank=rank
   local pullIndex
   if self:canPull(h) then pulling+=1;pullIndex=pulling end
   if h.dead then self:deadStep(h,now)
   elseif self:dropStep(h,now) then
   elseif self:napStep(h,root,now,dt) then
   elseif pullIndex and self:geodeStep(h,pullIndex,now,dt) then
   elseif h.kind=='Vacuum' then self:stepVacuum(h,root,now,dt)
   elseif h.kind=='Seller' then self:stepSeller(h,root,now,dt)
   elseif h.kind=='Research' then self:stepResearch(h,root,now,dt)
   elseif h.kind=='Bare' then
    -- A body with no shell: it only keeps you company.
    if h.state~='Follow' then h.state='Follow';h.phaseAt=now end
    if root then self:fly(h,self:followPoint(h,root,H.RESEARCH,now),dt,1,false,true) end
   else self:stepCharger(h,root,now,dt) end
   -- Never left far behind (a respawn, a lift, a fall): H:catchUp.
   if root and not h.station and not h.dead then self:catchUp(h,root,now,p) end
   if publish then self:publish(h,now) end
  end
 end
end

-- A helper a long way from its player (owner, Dec 4: "some drones dont
-- behave like drones: they teleport to you, dont fall when dropping"). It
-- was moved to just over your head once 400 studs away, in the middle of
-- your fall. Now it does what the crew does (Server scene.crewCatchUp): up
-- on the station it joins you (the lift draws it going up with you); while
-- you fall it stays where it is; once you stand on the ground it is given a
-- spot 5 to 13 studs round you and dropped onto it from ctx.drop.height
-- (h.dropIn, H:dropStep; DropAt / DropTo for HelperView's fall and thud).
function H:catchUp(h: any,root: BasePart,now: number,p: any)
 local ctx=self.ctx
 if h.dropIn or (h.pos-root.Position).Magnitude<=(ctx.catchUp or 260) then return end
 local pos=root.Position
 local low=ctx.inSky==nil or not ctx.inSky(pos.Y)
 if not low then
  local a=((h.rank or 1)+3)*2.39996
  h.pos=pos+Vector3.new(math.cos(a)*7,7,math.sin(a)*7);h.vel=Vector3.zero;h.steer=Vector3.zero
 elseif ctx.drop and math.abs(root.AssemblyLinearVelocity.Y)<4 then
  local x,z,at,rest
  if ctx.dropPlan and p then x,z,at,rest=ctx.dropPlan(p,pos)
  else
   local a=math.random()*math.pi*2
   local r=9+math.random()*20
   x,z,at,rest=pos.X+math.cos(a)*r,pos.Z+math.sin(a)*r,now+.5+(h.rank or 1)*.4,1+math.random()*1.5
  end
  local hit=ctx.groundBelow and ctx.groundBelow(Vector3.new(x,pos.Y+12,z))
  local to=Vector3.new(x,(hit and hit.Y or pos.Y-3)+1.5,z)
  -- (Paragliders, Shops 'glide1': it glides in on its wing, SkyStation.GLIDE.)
  if ctx.sky and ctx.gliding and ctx.gliding(p) then
   h.dropIn={at=at,to=to,rest=ctx.sky.GLIDE.rest,glide=true,seed=math.random()*100}
   h.pos=ctx.sky.glidePath(to,now-at,h.dropIn.seed)
  else
   h.dropIn={at=at,to=to,rest=rest}
   h.pos=to+Vector3.yAxis*ctx.drop.height
  end
  h.vel=Vector3.zero;h.steer=Vector3.zero
 else
  return
 end
 h.goal=h.pos
 -- (a nap there is cut short; a pile or a line it was on is let go)
 if h.nap then h.nap=nil end
 if h.kind=='Vacuum' then self:releasePile(h) end
 if h.xfer and h.xfer~='' then self:endXfer(h,'cancel') end
 if not h.cell then h.state='Follow';h.phaseAt=now end
end
-- Dropping in: held over its spot, down in drop.fall seconds, drop.rest on
-- the ground, then back to work. True while it holds the helper.
function H:dropStep(h: any,now: number): boolean
 local q=h.dropIn
 if not q then return false end
 local DR=self.ctx.drop
 if not DR then h.dropIn=nil;return false end
 local fall=DR.fall
 if q.glide and self.ctx.sky then
  fall=self.ctx.sky.GLIDE.time
  h.pos=self.ctx.sky.glidePath(q.to,now-q.at,q.seed)
 else
  local u=math.clamp((now-q.at)/DR.fall,0,1)
  h.pos=q.to+Vector3.yAxis*(DR.height*(1-u*u))
 end
 h.vel=Vector3.zero;h.steer=Vector3.zero;h.goal=h.pos
 if now<q.at+fall+(q.rest or 1) then return true end
 h.dropIn=nil
 return false
end

function H:publish(h: any,now: number)
 local values={State=h.state,Pos=h.pos,Vel=h.vel,At=now,PhaseAt=h.phaseAt,Load=h.load,Serial=h.serial,
  LoadColor=h.loadColor or Color3.fromRGB(170,160,150),Target=h.target or false,
  Cell=h.cell or 0,CellColor=h.cellColor or Color3.fromRGB(170,160,150),Station=h.station or false,
  Sales=h.sales,SaleCash=h.saleCash or 0,SaleAt=h.saleAt or 0,Deposits=h.deposits or 0,
  Charge=h.charge or 0,Sleeper=h.sleeperId or '',
  Xfer=h.xfer,XferKind=h.xferKind,XferSlot=h.xferSlot,Progress=h.progress,Rate=h.rate,ProgAt=h.progAt,XferResult=h.xferResult,
  RopeLen=H.XFER.ROPE,
  -- Its flight, for the client to fly it the miners' way between snapshots
  -- (HelperView:move, as Client does a crew drone's).
  Goal=h.goal or h.pos,Step=h.step or 0,Response=h.response or 1,Mass=H.MASS,Work=h.work==true,Steer=h.steer or Vector3.zero,
  Battery=math.floor(h.battery*100+.5)/100,MaxBattery=1,Line=self:line(h),Chunk=self:chunk(h),
  -- (A research drone: its formula, how far along its copy is, and a count
  -- of the items it has dropped, which HelperView pulses on.)
  -- (A geode pull it is in: GeodeRope draws its rope, as a crew drone's.)
  GeodeRope=h.geodeRope or '',GeodeWait=h.geodeWait or '',
  Source=h.source or '',Research=math.floor((h.research or 0)*50+.5)/50,Drops=h.drops or 0,
  DropAt=h.dropIn and h.dropIn.at or 0,DropTo=h.dropIn and h.dropIn.to or Vector3.zero,
  DropWake=h.dropIn and h.dropIn.at+(h.dropIn.glide and self.ctx.sky and self.ctx.sky.GLIDE.time or self.ctx.drop and self.ctx.drop.fall or 0)+(h.dropIn.rest or 1) or 0,
  DropGlide=h.dropIn~=nil and h.dropIn.glide==true,DropSeed=h.dropIn and h.dropIn.seed or 0,
  -- (dead: when it is paid for and prints, 0 while it waits; H:kill)
  PrintAt=h.dead and h.dead.readyAt<math.huge and h.dead.readyAt or 0}
 local published=h.published
 for k,v in pairs(values) do
  -- (Position and velocity always go out: they carry the time stamp.)
  if published[k]~=v then h.conf:SetAttribute(k,v);published[k]=v end
 end
end

return H
